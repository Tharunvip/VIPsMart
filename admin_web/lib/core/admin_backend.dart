import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/marketplace_store.dart';

/// Supabase connection + image uploads for the admin console.
///
/// Every catalog change the admin makes is mirrored into the same Supabase
/// tables the mobile app reads, so the customer app updates instantly.
class AdminBackend {
  AdminBackend._();

  static const _bucket = 'vipsmart-media';
  static bool _ready = false;
  static MarketplaceStore? _store;

  /// Bumped whenever the admin session changes so the router can re-evaluate
  /// its auth redirect.
  static final ValueNotifier<int> authVersion = ValueNotifier(0);

  static bool get available => _ready;

  /// Connect once at startup and bind live cloud sync to the shared store.
  static Future<void> init(MarketplaceStore? store) async {
    _store = store;
    if (_ready) return;
    const url = String.fromEnvironment(
      'SUPABASE_URL',
      defaultValue: 'https://fyoizmrzweetgscptjgv.supabase.co',
    );
    const key = String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: 'sb_publishable_XEGl0c9xGhK2CeC1w3UM5g_JaW1L2Pm',
    );
    try {
      if (url.isEmpty || key.isEmpty || url.contains('YOUR-PROJECT-REF')) {
        debugPrint('AdminBackend: set SUPABASE_URL to your project URL.');
        return;
      }
      await Supabase.initialize(url: url, publishableKey: key);
      _ready = true;
      // Keep the admin console in sync with everything partners add.
      _store?.bindCloudSync(() => pushAll(_store!));
      await pullInto(_store!);
    } catch (error) {
      debugPrint('AdminBackend init failed: $error');
    }
  }

  static SupabaseClient get _client => Supabase.instance.client;

  // -------------------------------------------------------------------
  // Admin authentication — Supabase email/password + the admin_roles table.
  // The client NEVER decides who is an admin: `is_current_admin()` runs in
  // Postgres against admin_roles, and every privileged RLS policy checks it.
  // -------------------------------------------------------------------

  static User? get currentUser {
    if (!_ready) return null;
    try {
      return _client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  /// True when a live session exists AND Postgres confirms the user is in
  /// admin_roles. Never trust role info from the client side.
  static Future<bool> isSignedInAsAdmin() async {
    if (!_ready) return false;
    if (_client.auth.currentUser == null) return false;
    try {
      final result = await _client.rpc('is_current_admin');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  /// Signs an administrator in. Throws [AuthException] on bad credentials
  /// and [StateError] when the account has no admin role.
  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    if (!_ready) {
      throw StateError('Supabase is not configured for the admin console.');
    }
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (!await isSignedInAsAdmin()) {
      await _client.auth.signOut();
      throw const AuthException(
        'This account does not have administrator permissions.',
      );
    }
    authVersion.value++;
  }

  static Future<void> signOut() async {
    if (!_ready) return;
    try {
      await _client.auth.signOut();
    } finally {
      authVersion.value++;
    }
  }

  // -------------------------------------------------------------------
  // Serviceable locations — the admin-managed delivery areas.
  // -------------------------------------------------------------------

  /// Loads every serviceable location with its PIN codes.
  static Future<List<AdminLocation>> fetchLocations() async {
    if (!available) return [];
    final rows = _cast(await _client
        .from('serviceable_locations')
        .select()
        .order('name'));
    final pins = _cast(await _client.from('location_pin_codes').select());
    final pinsByLocation = <String, List<String>>{};
    for (final pin in pins) {
      pinsByLocation
          .putIfAbsent(pin['location_id'] as String, () => [])
          .add((pin['pin_code'] as String? ?? '').trim());
    }
    return rows
        .map((row) => AdminLocation.fromRow(row, pinsByLocation))
        .toList();
  }

  static Future<void> upsertLocation(AdminLocation location) async {
    final row = location.toRow();
    if (location.id.isEmpty) {
      row.remove('id');
      await _client.from('serviceable_locations').insert(row);
    } else {
      await _client
          .from('serviceable_locations')
          .update(row)
          .eq('id', location.id);
    }
  }

  static Future<void> deleteLocation(String locationId) async {
    await _client
        .from('serviceable_locations')
        .delete()
        .eq('id', locationId);
  }

  /// Replaces the whole PIN-code set for a location.
  static Future<void> setPinCodes(
    String locationId,
    List<String> pinCodes,
  ) async {
    await _client
        .from('location_pin_codes')
        .delete()
        .eq('location_id', locationId);
    final valid = pinCodes
        .map((pin) => pin.trim())
        .where((pin) => RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin))
        .toSet();
    if (valid.isNotEmpty) {
      await _client.from('location_pin_codes').insert([
        for (final pin in valid) {'location_id': locationId, 'pin_code': pin},
      ]);
    }
  }

  /// Replaces the category enable-list for a location.
  static Future<void> setCategories(
    String locationId,
    List<String> categories,
  ) async {
    await _client
        .from('location_categories')
        .delete()
        .eq('location_id', locationId);
    if (categories.isNotEmpty) {
      await _client.from('location_categories').insert([
        for (final category in categories)
          {'location_id': locationId, 'category': category},
      ]);
    }
  }

  /// Replaces the product enable-list for a location.
  static Future<void> setProducts(
    String locationId,
    List<String> productIds,
  ) async {
    await _client
        .from('location_products')
        .delete()
        .eq('location_id', locationId);
    if (productIds.isNotEmpty) {
      await _client.from('location_products').insert([
        for (final productId in productIds)
          {'location_id': locationId, 'product_id': productId},
      ]);
    }
  }

  /// Replaces the shop coverage list for a location.
  static Future<void> setShops(
    String locationId,
    List<String> shopNames,
  ) async {
    await _client.from('shop_locations').delete().eq('location_id', locationId);
    if (shopNames.isNotEmpty) {
      await _client.from('shop_locations').insert([
        for (final shopName in shopNames)
          {'location_id': locationId, 'shop_name': shopName},
      ]);
    }
  }

  /// The mapping rows for one location (categories / products / shops).
  static Future<AdminLocationCoverage> fetchCoverage(String locationId) async {
    final categories = _cast(await _client
        .from('location_categories')
        .select()
        .eq('location_id', locationId));
    final products = _cast(await _client
        .from('location_products')
        .select()
        .eq('location_id', locationId));
    final shops = _cast(
      await _client
          .from('shop_locations')
          .select()
          .eq('location_id', locationId),
    );
    return AdminLocationCoverage(
      categories: categories.map((row) => row['category'] as String).toList(),
      productIds: products.map((row) => row['product_id'] as String).toList(),
      shopNames: shops.map((row) => row['shop_name'] as String).toList(),
    );
  }

  /// Open "notify me" requests from customers in uncovered areas.
  static Future<List<Map<String, Object?>>> fetchAreaRequests() async {
    if (!available) return [];
    return _cast(
      await _client
          .from('delivery_area_requests')
          .select()
          .order('created_at', ascending: false)
          .limit(200),
    );
  }

  /// Saved customer addresses in a given location (customer counts).
  static Future<List<Map<String, Object?>>> fetchCustomersAt(
    String locationId,
  ) async {
    if (!available) return [];
    return _cast(
      await _client
          .from('customer_addresses')
          .select()
          .eq('location_id', locationId)
          .order('created_at', ascending: false)
          .limit(200),
    );
  }

  static List<Map<String, Object?>> _cast(List<dynamic> rows) => rows
      .whereType<Map>()
      .map((row) => Map<String, Object?>.from(row))
      .toList();

  /// Pulls the server catalog into the admin store (products, banners,
  /// categories and shops).
  static Future<void> pullInto(MarketplaceStore? store) async {
    if (!available || store == null) return;
    try {
      store.restoreRemote(
        products: _cast(await _client.from('products').select()),
        banners: _cast(await _client.from('banners').select()),
        categories: _cast(await _client.from('categories').select()),
        shops: _cast(await _client.from('shops').select()),
      );
    } catch (error) {
      debugPrint('AdminBackend.pullInto failed: $error');
    }
  }

  /// Pushes the full admin snapshot upstream.
  static Future<void> pushAll(MarketplaceStore store) async {
    if (!available) return;
    try {
      final productRows = store.products.map((e) => e.toRow()).toList();
      if (productRows.isNotEmpty) {
        await _client.from('products').upsert(productRows);
      }
      final bannerRows = store.banners.map((e) => e.toRow()).toList();
      if (bannerRows.isNotEmpty) {
        await _client.from('banners').upsert(bannerRows);
      }
      final categoryRows = store.shopCategories.map((e) => e.toRow()).toList();
      if (categoryRows.isNotEmpty) {
        await _client.from('categories').upsert(categoryRows);
      }
      final shopRows = store.shops.map((e) => e.toRow()).toList();
      if (shopRows.isNotEmpty) {
        await _client.from('shops').upsert(shopRows);
      }
    } catch (error) {
      debugPrint('AdminBackend.pushAll failed: $error');
    }
  }

  /// Opens a file dialog, uploads the picked image to Supabase Storage and
  /// returns its public URL. When Supabase is not configured it falls back to
  /// embedding the image as a base64 data URI, so banner / category / product
  /// uploads keep working without a Supabase connection. Returns null on
  /// cancel / failure.
  static Future<String?> pickAndUploadImage({String folder = 'catalog'}) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = result?.files.single;
    if (file == null) return null;
    final bytes = file.bytes ?? Uint8List(0);
    final ext = file.extension?.toLowerCase();
    final safeExt = (ext == null || ext.isEmpty) ? 'jpg' : ext;

    if (available) {
      try {
        final objectPath =
            '$folder/${DateTime.now().millisecondsSinceEpoch}.$safeExt';
        await _client.storage
            .from(_bucket)
            .uploadBinary(
              objectPath,
              bytes,
              fileOptions: const FileOptions(upsert: true),
            );
        return _client.storage.from(_bucket).getPublicUrl(objectPath);
      } catch (error) {
        debugPrint('AdminBackend image upload failed: $error');
        // Fall through to the offline fallback below.
      }
    }

    // Offline fallback: embed the image as a base64 data URI. It is persisted
    // in the local store (shared_preferences) and rendered with Image.memory.
    final mime = _mimeType(safeExt);
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  static String _mimeType(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }
}

/// One admin-managed serviceable delivery location.
class AdminLocation {
  const AdminLocation({
    this.id = '',
    required this.name,
    this.state = '',
    this.district = '',
    this.city = '',
    this.isActive = true,
    this.deliveryFee = 29,
    this.minOrderValue = 0,
    this.estDeliveryMinutes = 35,
    this.pinCodes = const [],
  });

  factory AdminLocation.fromRow(
    Map<String, Object?> row,
    Map<String, List<String>> pinsByLocation,
  ) => AdminLocation(
    id: row['id'] as String? ?? '',
    name: row['name'] as String? ?? '',
    state: row['state'] as String? ?? '',
    district: row['district'] as String? ?? '',
    city: row['city'] as String? ?? '',
    isActive: row['is_active'] as bool? ?? true,
    deliveryFee: (row['delivery_fee'] as num?)?.toDouble() ?? 29,
    minOrderValue: (row['min_order_value'] as num?)?.toDouble() ?? 0,
    estDeliveryMinutes: (row['est_delivery_minutes'] as num?)?.toInt() ?? 35,
    pinCodes: pinsByLocation[row['id']] ?? const [],
  );

  final String id;
  final String name;
  final String state;
  final String district;
  final String city;
  final bool isActive;
  final double deliveryFee;
  final double minOrderValue;
  final int estDeliveryMinutes;
  final List<String> pinCodes;

  Map<String, Object?> toRow() => {
    if (id.isNotEmpty) 'id': id,
    'name': name,
    'state': state,
    'district': district,
    'city': city,
    'is_active': isActive,
    'delivery_fee': deliveryFee,
    'min_order_value': minOrderValue,
    'est_delivery_minutes': estDeliveryMinutes,
  };

  String get regionLabel => [
    city,
    if (district.isNotEmpty && district != city) district,
    state,
  ].where((part) => part.isNotEmpty).join(', ');
}

/// The catalog coverage assigned to a location.
class AdminLocationCoverage {
  const AdminLocationCoverage({
    required this.categories,
    required this.productIds,
    required this.shopNames,
  });

  final List<String> categories;
  final List<String> productIds;
  final List<String> shopNames;
}
