import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_service.dart';
import '../../data/marketplace_store.dart';

/// Cloud backup for the marketplace catalog.
///
/// Every mutation the admin or shop partners make is mirrored into Supabase
/// tables (`products`, `banners`, `categories`, `shops`, `orders`) so all
/// devices see the same catalog. Reads fall back to the local snapshot when
/// Supabase is unavailable or not configured.
class MarketplaceBackend {
  MarketplaceBackend._();

  static const _bucket = 'vipsmart-media';
  static final _picker = ImagePicker();

  static bool get available => AuthService.available;

  static SupabaseClient get _client => Supabase.instance.client;

  /// Pulls the server catalog and merges it into the local store.
  ///
  /// Returns true when fresh rows were applied.
  static Future<bool> pull(MarketplaceStore store) async {
    if (!available) return false;
    try {
      final products = await _client.from('products').select();
      final banners = await _client.from('banners').select();
      final categories = await _client.from('categories').select();
      final shops = await _client.from('shops').select();

      store.restoreRemote(
        products: _castList(products),
        banners: _castList(banners),
        categories: _castList(categories),
        shops: _castList(shops),
      );
      return true;
    } catch (error) {
      debugPrint('MarketplaceBackend.pull failed: $error');
      return false;
    }
  }

  /// Pulls the location-scoped catalog: only the shops, categories and
  /// products the admin enabled for [locationId] (via the
  /// `get_location_catalog` RPC). Returns true when fresh rows were applied.
  static Future<bool> pullForLocation(
    MarketplaceStore store,
    String locationId,
  ) async {
    if (!available || locationId.isEmpty) return false;
    try {
      final result = await _client.rpc(
        'get_location_catalog',
        params: {'p_location_id': locationId},
      );
      final catalog = Map<String, dynamic>.from(result as Map);
      store.restoreRemote(
        products: _castList(catalog['products']),
        categories: _castList(catalog['categories']),
        shops: _castList(catalog['shops']),
      );
      return true;
    } catch (error) {
      debugPrint('MarketplaceBackend.pullForLocation failed: $error');
      return false;
    }
  }

  /// Mirrors the full local snapshot upstream (fire-and-forget friendly).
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
      final orderRows = store.orders.map((e) => e.toRow()).toList();
      if (orderRows.isNotEmpty) {
        await _client.from('orders').upsert(orderRows);
      }
    } catch (error) {
      debugPrint('MarketplaceBackend.pushAll failed: $error');
    }
  }

  static Future<void> upsertProduct(MarketProduct product) =>
      _upsert('products', product.toRow());

  static Future<void> deleteProduct(String id) => _delete('products', id);

  static Future<void> upsertBanner(MarketBanner banner) =>
      _upsert('banners', banner.toRow());

  static Future<void> deleteBanner(String id) => _delete('banners', id);

  static Future<void> upsertCategory(MarketCategory category) =>
      _upsert('categories', category.toRow());

  static Future<void> deleteCategory(String name) => _delete('categories', name);

  static Future<void> upsertShop(MarketShop shop) =>
      _upsert('shops', shop.toRow());

  static Future<void> deleteShop(String name) => _delete('shops', name);

  /// Mirrors an order upstream. When the customer's delivery PIN is known
  /// the order goes through the `create_order` RPC, which revalidates
  /// serviceability server-side before accepting it — a suspended or
  /// unserviceable location can never receive an order, even if the app is
  /// tampered with. Without a PIN (shop/admin flows) it falls back to a
  /// plain upsert.
  static Future<void> upsertOrder(MarketOrder order, {String? pinCode}) async {
    if (!available) return;
    final pin = pinCode?.trim() ?? '';
    if (pin.isNotEmpty) {
      try {
        await _client.rpc(
          'create_order',
          params: {'p_payload': order.toJson(), 'p_pin': pin},
        );
        return;
      } catch (error) {
        debugPrint('create_order failed: $error');
        // Rethrow so the checkout UI can surface the backend's verdict
        // instead of pretending the order was placed.
        rethrow;
      }
    }
    await _upsert('orders', order.toRow());
  }

  static Future<void> _upsert(String table, Map<String, Object?> row) async {
    if (!available) return;
    try {
      await _client.from(table).upsert(row);
    } catch (error) {
      debugPrint('MarketplaceBackend.$table.upsert failed: $error');
    }
  }

  static Future<void> _delete(String table, String id) async {
    if (!available) return;
    try {
      await _client.from(table).delete().eq(
        table == 'categories' || table == 'shops' ? 'name' : 'id',
        id,
      );
    } catch (error) {
      debugPrint('MarketplaceBackend.$table.delete failed: $error');
    }
  }

  static List<Map<String, Object?>> _castList(List<dynamic> rows) => rows
      .whereType<Map>()
      .map((row) => Map<String, Object?>.from(row))
      .toList();

  /// Picks an image and uploads it to Supabase Storage, returning the public
  /// URL. When Supabase is not configured it falls back to embedding the image
  /// as a base64 data URI, so uploads keep working without a connection.
  /// Returns null when the user cancels.
  static Future<String?> pickAndUploadImage({String folder = 'catalog'}) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 2048,
      maxHeight: 2048,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final ext = p.extension(file.path).toLowerCase();

    if (available) {
      try {
        final rawName = file.name.isEmpty ? 'upload.jpg' : p.basename(file.path);
        final objectPath =
            '$folder/${DateTime.now().millisecondsSinceEpoch}_$rawName';
        await _client.storage.from(_bucket).uploadBinary(
          objectPath,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(upsert: true),
        );
        return _client.storage.from(_bucket).getPublicUrl(objectPath);
      } catch (error) {
        debugPrint('MarketplaceBackend image upload failed: $error');
        // Fall through to the offline fallback below.
      }
    }

    // Offline fallback: embed the image as a base64 data URI. It is persisted
    // in the local store (shared_preferences) and rendered with Image.memory.
    final mime = _mimeType(ext);
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  static String _mimeType(String ext) {
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }

}
