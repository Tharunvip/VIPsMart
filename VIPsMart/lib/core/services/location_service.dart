import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_service.dart';

/// Backend-authoritative serviceability for the selected delivery location.
///
/// The Flutter side only renders what [checkServiceability] returns — the
/// `check_serviceability` Postgres function (see
/// `supabase_migrations/0001_locations_and_security.sql`) is the single
/// source of truth for whether VIPsMart delivers to an area.
enum ServiceabilityState { available, inactive, unavailable }

class ServiceableLocation {
  const ServiceableLocation({
    required this.id,
    required this.name,
    this.state = '',
    this.district = '',
    this.city = '',
    this.deliveryFee = 0,
    this.minOrderValue = 0,
    this.estDeliveryMinutes = 35,
  });

  factory ServiceableLocation.fromJson(Map<String, dynamic> json) =>
      ServiceableLocation(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        state: json['state'] as String? ?? '',
        district: json['district'] as String? ?? '',
        city: json['city'] as String? ?? '',
        deliveryFee:
            (json['delivery_fee'] as num?)?.toDouble() ?? 0,
        minOrderValue:
            (json['min_order_value'] as num?)?.toDouble() ?? 0,
        estDeliveryMinutes: (json['est_delivery_minutes'] as num?)?.toInt() ??
            35,
      );

  final String id;
  final String name;
  final String state;
  final String district;
  final String city;
  final double deliveryFee;
  final double minOrderValue;
  final int estDeliveryMinutes;

  String get regionLabel => [
    city,
    if (district.isNotEmpty && district != city) district,
    state,
  ].where((part) => part.isNotEmpty).join(', ');
}

class ServiceabilityResult {
  const ServiceabilityResult({
    required this.state,
    this.location,
    this.locationId,
  });

  factory ServiceabilityResult.fromJson(Map<String, dynamic> json) {
    final rawState = json['state'] as String? ?? 'unavailable';
    final state = ServiceabilityState.values.firstWhere(
      (value) => value.name == rawState,
      orElse: () => ServiceabilityState.unavailable,
    );
    final locationJson = json['location'];
    return ServiceabilityResult(
      state: state,
      locationId: json['location_id'] as String?,
      location: locationJson is Map
          ? ServiceableLocation.fromJson(Map<String, dynamic>.from(locationJson))
          : null,
    );
  }

  final ServiceabilityState state;
  final ServiceableLocation? location;
  final String? locationId;

  bool get isAvailable => state == ServiceabilityState.available;
}

/// A saved customer delivery address (`customer_addresses` table).
class CustomerAddress {
  const CustomerAddress({
    required this.id,
    required this.label,
    required this.pinCode,
    this.receiverName = '',
    this.phone = '',
    this.line1 = '',
    this.line2 = '',
    this.landmark = '',
    this.lat,
    this.lng,
    this.locationId,
    this.isDefault = false,
  });

  factory CustomerAddress.fromRow(Map<String, dynamic> row) =>
      CustomerAddress(
        id: row['id'] as String,
        label: row['label'] as String? ?? 'Home',
        pinCode: (row['pin_code'] as String? ?? '').trim(),
        receiverName: row['receiver_name'] as String? ?? '',
        phone: row['phone'] as String? ?? '',
        line1: row['line1'] as String? ?? '',
        line2: row['line2'] as String? ?? '',
        landmark: row['landmark'] as String? ?? '',
        lat: (row['lat'] as num?)?.toDouble(),
        lng: (row['lng'] as num?)?.toDouble(),
        locationId: row['location_id'] as String?,
        isDefault: row['is_default'] == true,
      );

  final String id;
  final String label;
  final String pinCode;
  final String receiverName;
  final String phone;
  final String line1;
  final String line2;
  final String landmark;
  final double? lat;
  final double? lng;
  final String? locationId;
  final bool isDefault;

  Map<String, Object?> toRow(String userId) => {
    'user_id': userId,
    'label': label,
    'pin_code': pinCode,
    'receiver_name': receiverName,
    'phone': phone,
    'line1': line1,
    'line2': line2,
    'landmark': landmark,
    if (lat != null) 'lat': lat,
    if (lng != null) 'lng': lng,
    'location_id': locationId,
    'is_default': isDefault,
  };

  String get shortLine =>
      [line1, line2].where((part) => part.trim().isNotEmpty).join(', ');
}

/// Supabase-backed location APIs: serviceability checks, the location-scoped
/// catalog, saved addresses and "notify me" area requests.
class LocationService {
  LocationService._();

  static bool get available => AuthService.available;

  static SupabaseClient get _client => Supabase.instance.client;

  /// Asks the backend whether the given PIN code / coordinates are
  /// serviceable. Never fails silently into "available" — any error degrades
  /// to [ServiceabilityState.unavailable] with an error flag.
  static Future<ServiceabilityResult> checkServiceability({
    String? pinCode,
    double? lat,
    double? lng,
  }) async {
    if (!available) return const ServiceabilityResult(state: ServiceabilityState.unavailable);
    final pin = (pinCode ?? '').trim();
    try {
      final result = await _client.rpc(
        'check_serviceability',
        params: {
          'p_pin': pin,
          'p_lat': lat,
          'p_lng': lng,
        },
      );
      return ServiceabilityResult.fromJson(
        Map<String, dynamic>.from(result as Map),
      );
    } catch (error) {
      debugPrint('check_serviceability failed: $error');
      rethrow;
    }
  }

  /// Loads the location-scoped catalog: only shops, categories and products
  /// the admin enabled for [locationId].
  static Future<LocationCatalog> fetchCatalog(String locationId) async {
    final result = await _client.rpc(
      'get_location_catalog',
      params: {'p_location_id': locationId},
    );
    final map = Map<String, dynamic>.from(result as Map);
    return LocationCatalog(
      shops: _castList(map['shops']),
      categories: _castList(map['categories']),
      products: _castList(map['products']),
    );
  }

  /// Records a "notify me when VIPsMart reaches my area" request.
  static Future<void> requestAreaService({
    required String pinCode,
    String rawAddress = '',
    double? lat,
    double? lng,
    String phone = '',
    String? userId,
  }) async {
    if (!available) {
      throw StateError('Saving your request needs a connection to VIPsMart.');
    }
    await _client.from('delivery_area_requests').insert({
      if (userId != null && userId.isNotEmpty) 'user_id': userId,
      'pin_code': pinCode.trim(),
      'raw_address': rawAddress,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      'phone': phone,
    });
  }

  static Future<List<CustomerAddress>> fetchAddresses(String userId) async {
    if (!available) return [];
    final rows = await _client
        .from('customer_addresses')
        .select()
        .eq('user_id', userId)
        .order('is_default', ascending: false)
        .order('created_at');
    return rows
        .map((row) => CustomerAddress.fromRow(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  static Future<CustomerAddress> saveAddress({
    String? addressId,
    required String userId,
    required CustomerAddress address,
  }) async {
    final row = address.toRow(userId);
    if (addressId != null) {
      await _client
          .from('customer_addresses')
          .update(row)
          .eq('id', addressId);
      return CustomerAddress(
        label: address.label,
        pinCode: address.pinCode,
        receiverName: address.receiverName,
        phone: address.phone,
        line1: address.line1,
        line2: address.line2,
        landmark: address.landmark,
        lat: address.lat,
        lng: address.lng,
        locationId: address.locationId,
        isDefault: address.isDefault,
        id: addressId,
      );
    }
    final inserted = await _client
        .from('customer_addresses')
        .insert(row)
        .select()
        .limit(1);
    return CustomerAddress.fromRow(
      Map<String, dynamic>.from(inserted.first as Map),
    );
  }

  static Future<void> deleteAddress(String addressId) async {
    await _client.from('customer_addresses').delete().eq('id', addressId);
  }

  static Future<void> setDefaultAddress({
    required String userId,
    required String addressId,
  }) async {
    await _client
        .from('customer_addresses')
        .update({'is_default': false})
        .eq('user_id', userId);
    await _client
        .from('customer_addresses')
        .update({'is_default': true})
        .eq('id', addressId);
  }

  static List<Map<String, Object?>> _castList(dynamic raw) => raw is List
      ? raw
          .whereType<Map>()
          .map((row) => Map<String, Object?>.from(row))
          .toList()
      : <Map<String, Object?>>[];
}

class LocationCatalog {
  const LocationCatalog({
    required this.shops,
    required this.categories,
    required this.products,
  });

  final List<Map<String, Object?>> shops;
  final List<Map<String, Object?>> categories;
  final List<Map<String, Object?>> products;
}
