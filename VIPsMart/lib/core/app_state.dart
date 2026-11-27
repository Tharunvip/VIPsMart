import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';

import 'auth/auth_service.dart';
import 'config/app_config.dart';
import 'services/location_service.dart';
import 'services/marketplace_backend.dart';
import '../data/marketplace_store.dart';
import '../data/mock_data.dart';
import 'app_constants.dart';

class AppState extends ChangeNotifier {
  AppState._({
    required this.onboardingComplete,
    required this.role,
    required this.registeredRoles,
    required this.isDarkMode,
    required this.isAuthenticated,
    this.isDemoAuthenticated = false,
    required this.marketplace,
    this.userDisplayName,
    this.userEmail,
    this.userPhotoUrl,
    this.userUid,
    this.userAddress,
    this.userPhone,
  }) {
    marketplace.addListener(_onMarketplaceChanged);
  }

  void _onMarketplaceChanged() => notifyListeners();

  @override
  void dispose() {
    marketplace.removeListener(_onMarketplaceChanged);
    super.dispose();
  }

  static const _onboardingKey = 'onboarding_complete';
  static const _roleKey = 'saved_role';
  static const _registeredKey = 'registered_roles';
  static const _themeKey = 'dark_mode';
  static const _deliveryKey = 'delivery_location';
  static const _demoAuthKey = 'demo_phone_authenticated';
  static const _demoPhoneKey = 'demo_phone_number';
  static const _profilePrefix = 'profile_';

  final SharedPreferences _preferences = _preferencesInstance!;
  static SharedPreferences? _preferencesInstance;

  final MarketplaceStore marketplace;

  bool onboardingComplete;
  AppRole? role;
  final Set<AppRole> registeredRoles;
  bool isDarkMode;
  bool isAuthenticated;
  bool isDemoAuthenticated;
  AppRole? pendingRole;
  String? userDisplayName;
  String? userEmail;
  String? userPhotoUrl;
  String? userUid;
  String? userAddress;
  String? userPhone;
  final Map<String, int> cartItems = {};
  final Map<String, int> cartItemPrices = {};
  final Map<String, String> cartItemUnits = {};
  int get cartCount =>
      cartItems.values.fold(0, (total, count) => total + count);
  bool shopOpen = false;
  String shopName = '';
  String shopCuisine = '';
  String shopLocation = '';
  String shopHours = '';

  /// The active delivery location, resolved against the backend
  /// serviceability check. Null until the customer picks a location.
  DeliveryLocation? deliveryLocation;
  bool get hasDeliveryLocation => deliveryLocation != null;

  static Future<AppState> load() async {
    _preferencesInstance = await SharedPreferences.getInstance();
    final preferences = _preferencesInstance!;
    final marketplace = await MarketplaceStore.load(preferences: preferences);
    // Bind the Supabase cloud-sync hook before anything touches the store so
    // every mutation mirrors upstream, then pull the latest server snapshot.
    marketplace.bindCloudSync(() => MarketplaceBackend.pushAll(marketplace));
    unawaited(MarketplaceBackend.pull(marketplace));
    final storedRole = AppRoleDetails.parse(preferences.getString(_roleKey));
    final authUser = AuthService.available ? AuthService().currentUser : null;
    final demoAuthenticated =
        AppConfig.demoPhoneAuthEnabled &&
        (preferences.getBool(_demoAuthKey) ?? false);
    if (!AppConfig.demoPhoneAuthEnabled &&
        (preferences.getBool(_demoAuthKey) ?? false)) {
      await preferences.remove(_demoAuthKey);
      await preferences.remove(_demoPhoneKey);
    }
    // Demo sessions and any pre-existing Supabase sessions both restore.
    final authenticated = authUser != null || demoAuthenticated;
    final savedRole = authenticated ? storedRole : null;
    String? displayName = savedRole == null
        ? null
        : preferences.getString(_profileKey(savedRole, 'name'));
    String? email = savedRole == null
        ? null
        : preferences.getString(_profileKey(savedRole, 'email'));
    final address = savedRole == null
        ? null
        : preferences.getString(_profileKey(savedRole, 'address'));
    final phone = demoAuthenticated
        ? preferences.getString(_demoPhoneKey)
        : savedRole == null
        ? null
        : preferences.getString(_profileKey(savedRole, 'phone'));
    final shopName = savedRole != null && savedRole == AppRole.shop
        ? preferences.getString(_profileKey(savedRole, 'shop_name'))
        : null;
    String? photoUrl;
    String? uid;
    if (demoAuthenticated) {
      uid = 'demo_${phone?.replaceAll(RegExp(r'\D'), '') ?? ''}';
    } else if (authUser != null && authenticated) {
      displayName =
          authUser.userMetadata?['display_name'] as String? ??
          authUser.userMetadata?['name'] as String? ??
          displayName;
      email = authUser.email ?? email;
      photoUrl = authUser.userMetadata?['avatar_url'] as String?;
      uid = authUser.id;
    }
    return AppState._(
        onboardingComplete: preferences.getBool(_onboardingKey) ?? false,
        role: savedRole,
        registeredRoles: authenticated
            ? (preferences.getStringList(_registeredKey) ?? [])
                  .map(AppRoleDetails.parse)
                  .whereType<AppRole>()
                  .toSet()
            : <AppRole>{},
        isDarkMode: preferences.getBool(_themeKey) ?? false,
        isAuthenticated: authenticated,
        isDemoAuthenticated: demoAuthenticated,
        marketplace: marketplace,
        userDisplayName: displayName,
        userEmail: email,
        userPhotoUrl: photoUrl,
        userUid: uid,
        userAddress: address,
        userPhone: phone,
      )
      ..shopName = shopName?.isNotEmpty == true ? shopName! : ''
      ..deliveryLocation = _restoreDeliveryLocation(preferences);
  }

  static String _profileKey(AppRole role, String field) =>
      '$_profilePrefix${role.name}_$field';

  /// Restores the last selected delivery location. A location whose backend
  /// state is stale is re-validated by the location flow on next use.
  static DeliveryLocation? _restoreDeliveryLocation(
    SharedPreferences preferences,
  ) {
    final raw = preferences.getString(_deliveryKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return DeliveryLocation.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  /// Applies the backend serviceability verdict for a selected location.
  ///
  /// [pinCode] is what the customer picked; the rest describes where it
  /// resolves to. Nothing here is trusted by the backend — this only stores
  /// what [LocationService.checkServiceability] reported for display.
  Future<void> setDeliveryLocation({
    required String pinCode,
    required String title,
    String subtitle = '',
    double? lat,
    double? lng,
    String? addressId,
    ServiceabilityState state = ServiceabilityState.available,
    ServiceableLocation? location,
  }) async {
    deliveryLocation = DeliveryLocation(
      pinCode: pinCode,
      title: title,
      subtitle: subtitle,
      lat: lat,
      lng: lng,
      addressId: addressId,
      state: state,
      location: location,
    );
    if (location != null) {
      userAddress = [title, subtitle].where((p) => p.isNotEmpty).join(', ');
    }
    await _preferences.setString(
      _deliveryKey,
      jsonEncode(deliveryLocation!.toJson()),
    );
    // Swap the catalog to the admin-approved selection for this location so
    // the home screen only ever shows shops and products that serve it.
    final locationId = location?.id;
    if (state == ServiceabilityState.available &&
        locationId != null &&
        locationId.isNotEmpty) {
      unawaited(MarketplaceBackend.pullForLocation(marketplace, locationId));
    }
    notifyListeners();
  }

  Future<void> clearDeliveryLocation() async {
    deliveryLocation = null;
    await _preferences.remove(_deliveryKey);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    onboardingComplete = true;
    await _preferences.setBool(_onboardingKey, true);
    notifyListeners();
  }

  void beginRegistration(AppRole selectedRole) {
    pendingRole = selectedRole;
    notifyListeners();
  }

  Future<void> finishRegistration({
    String? displayName,
    String? email,
    String? photoUrl,
    String? uid,
    String? address,
    String? phone,
    String? registeredShopName,
  }) async {
    // A local demo session or an existing Supabase session may finish setup.
    if (!isDemoAuthenticated &&
        (!AuthService.available || AuthService().currentUser == null)) {
      throw StateError(
        'Sign in with your mobile number to finish registration.',
      );
    }
    final selectedRole = pendingRole;
    if (selectedRole == null) return;
    role = selectedRole;
    isAuthenticated = true;
    registeredRoles.add(selectedRole);
    pendingRole = null;
    if (displayName != null && displayName.isNotEmpty) {
      userDisplayName = displayName;
    }
    if (email != null && email.isNotEmpty) {
      userEmail = email;
    }
    if (photoUrl != null && photoUrl.isNotEmpty) {
      userPhotoUrl = photoUrl;
    }
    if (uid != null && uid.isNotEmpty) {
      userUid = uid;
    }
    if (phone != null && phone.isNotEmpty) {
      userPhone = phone;
    }
    if (address != null && address.isNotEmpty) {
      userAddress = address;
      if (selectedRole == AppRole.shop) shopLocation = address;
    }
    if (selectedRole == AppRole.shop &&
        registeredShopName != null &&
        registeredShopName.isNotEmpty) {
      shopName = registeredShopName;
    }
    if (selectedRole == AppRole.shop && shopName.isNotEmpty) {
      // Publish the shop listing so customers can browse it. New listings go
      // to the admin for verification before they appear.
      marketplace.upsertShop(
        name: shopName,
        cuisine: shopCuisine,
        location: shopLocation,
        hours: shopHours,
        ownerUid: userUid ?? '',
        verificationStatus:
            marketplace.shopByName(shopName)?.verificationStatus ??
            ShopVerificationStatus.pending,
      );
    }
    final profile = <String, String>{
      if (userDisplayName?.isNotEmpty == true) 'name': userDisplayName!,
      if (userEmail?.isNotEmpty == true) 'email': userEmail!,
      if (userAddress?.isNotEmpty == true) 'address': userAddress!,
      if (userPhone?.isNotEmpty == true) 'phone': userPhone!,
      if (selectedRole == AppRole.shop && shopName.isNotEmpty)
        'shop_name': shopName,
    };
    for (final entry in profile.entries) {
      await _preferences.setString(
        _profileKey(selectedRole, entry.key),
        entry.value,
      );
    }
    await _preferences.setString(_roleKey, selectedRole.name);
    await _preferences.setStringList(
      _registeredKey,
      registeredRoles.map((value) => value.name).toList(),
    );
    notifyListeners();
  }

  void setUser({
    String? displayName,
    String? email,
    String? photoUrl,
    String? uid,
  }) {
    if (displayName != null && displayName.isNotEmpty) {
      userDisplayName = displayName;
    }
    if (email != null && email.isNotEmpty) {
      userEmail = email;
    }
    if (photoUrl != null && photoUrl.isNotEmpty) {
      userPhotoUrl = photoUrl;
    }
    if (uid != null && uid.isNotEmpty) {
      userUid = uid;
    }
    notifyListeners();
  }

  Future<void> switchToRegisteredRole(AppRole selectedRole) async {
    role = selectedRole;
    isAuthenticated = true;
    pendingRole = null;
    await _preferences.setString(_roleKey, selectedRole.name);
    notifyListeners();
  }

  /// Starts sign-in for a previously registered role.
  Future<void> beginRoleSignIn(AppRole selectedRole) async {
    role = selectedRole;
    pendingRole = selectedRole;
    isAuthenticated = false;
    await _preferences.setString(_roleKey, selectedRole.name);
    notifyListeners();
  }

  Future<void> signOut() async {
    isAuthenticated = false;
    isDemoAuthenticated = false;
    deliveryLocation = null;
    await _preferences.remove(_demoAuthKey);
    await _preferences.remove(_demoPhoneKey);
    if (AuthService.available) {
      try {
        await AuthService().signOut();
      } catch (_) {
        // Supabase sign-out is best-effort; the local session is cleared
        // regardless so the UI never gets stuck signed in.
      }
    }
    await _preferences.remove(_deliveryKey);
    notifyListeners();
  }

  Future<void> beginRoleSwitch() async {
    role = null;
    pendingRole = null;
    await _preferences.remove(_roleKey);
    notifyListeners();
  }

  void restoreSession() {
    isAuthenticated = true;
    notifyListeners();
  }

  Future<void> startDemoPhoneSession({
    required String phone,
    required AppRole role,
  }) async {
    if (!AppConfig.demoPhoneAuthEnabled) {
      throw StateError('Demo phone sign-in is disabled in this build.');
    }
    isDemoAuthenticated = true;
    isAuthenticated = true;
    userPhone = phone;
    userUid = 'demo_${phone.replaceAll(RegExp(r'\D'), '')}';
    this.role = role;
    pendingRole = role;
    await _preferences.setBool(_demoAuthKey, true);
    await _preferences.setString(_demoPhoneKey, phone);
    await _preferences.setString(_roleKey, role.name);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    isDarkMode = !isDarkMode;
    await _preferences.setBool(_themeKey, isDarkMode);
    notifyListeners();
  }

  void addCartItem(String itemName, [int quantity = 1]) {
    _addCartItem(itemName: itemName, quantity: quantity);
  }

  void addConfiguredCartItem({
    required String itemName,
    required int quantity,
    required int unitPrice,
    required String unitLabel,
  }) => _addCartItem(
    itemName: itemName,
    quantity: quantity,
    unitPrice: unitPrice,
    unitLabel: unitLabel,
  );

  void _addCartItem({
    required String itemName,
    required int quantity,
    int? unitPrice,
    String? unitLabel,
  }) {
    if (quantity <= 0) return;
    final cartKey = unitLabel == null ? itemName : '$itemName · $unitLabel';
    cartItems.update(
      cartKey,
      (current) => current + quantity,
      ifAbsent: () => quantity,
    );
    if (unitPrice != null) cartItemPrices[cartKey] = unitPrice;
    if (unitLabel != null) cartItemUnits[cartKey] = unitLabel;
    notifyListeners();
  }

  void setCartItemQuantity(String itemName, int quantity) {
    if (quantity <= 0) {
      cartItems.remove(itemName);
      cartItemPrices.remove(itemName);
      cartItemUnits.remove(itemName);
    } else {
      cartItems[itemName] = quantity;
    }
    notifyListeners();
  }

  void clearCart() {
    cartItems.clear();
    cartItemPrices.clear();
    cartItemUnits.clear();
    notifyListeners();
  }

  void updateShopProfile({
    required String name,
    required String cuisine,
    required String location,
    required String hours,
  }) {
    final previousName = shopName;
    shopName = name;
    shopCuisine = cuisine;
    shopLocation = location;
    shopHours = hours;
    // Keep the customer-facing listing in sync, including renames.
    if (previousName.isNotEmpty && previousName != name) {
      marketplace.removeShop(previousName);
    }
    marketplace.upsertShop(
      name: name,
      cuisine: cuisine,
      location: location,
      hours: hours,
      ownerUid: userUid ?? '',
      open: shopOpen,
    );
    notifyListeners();
  }

  /// Admin promo banners shown at the top of the customer dashboard.
  List<MarketBanner> get promoBanners => marketplace.promoBanners;

  /// Shop-uploaded special-item banners ("today's special", offers).
  List<MarketBanner> get specialBanners => marketplace.specialBanners;

  /// Customer-facing category tiles, managed by the admin.
  List<MarketCategory> get customerCategories => marketplace.shopCategories;

  /// Registered food shops customers can browse — only admin-approved
  /// listings appear.
  List<MarketShop> get foodShops => marketplace.shops
      .where(
        (shop) => shop.verificationStatus == ShopVerificationStatus.approved,
      )
      .toList();

  /// The signed-in shop partner's verification state. Only approved shops get
  /// dashboard access.
  ShopVerificationStatus get shopVerificationStatus =>
      marketplace.shopByName(shopName)?.verificationStatus ??
      ShopVerificationStatus.pending;

  /// True when the signed-in user still needs to complete their post-login
  /// profile (name / mobile / address).
  bool get needsProfileSetup =>
      (userDisplayName?.trim().isEmpty ?? true) ||
      (userAddress?.trim().isEmpty ?? true);

  /// Shop-open state, mirrored onto the shop's customer-facing listing.
  void setShopOpen(bool value) {
    if (shopOpen == value) return;
    shopOpen = value;
    if (shopName.isNotEmpty) {
      marketplace.upsertShop(name: shopName, open: value);
    }
    notifyListeners();
  }

  /// Live catalog shared with the shop partner and admin workspaces.
  List<MockProduct> get catalogProducts =>
      marketplace.products.map((product) => product.toMockProduct()).toList();

  MarketProduct? productByName(String name) => marketplace.findByName(name);

  /// Customer-facing availability. Food is also hidden when the shop is closed;
  /// non-food availability is fully admin managed.
  bool isProductAvailable(String name) {
    final product = marketplace.findByName(name);
    if (product == null) return false;
    return marketplace.isAvailable(product, shopOpen: shopOpen);
  }

  bool isShopMenuItemAvailable(String name) =>
      marketplace.findByName(name)?.available ?? false;

  void setShopMenuItemAvailability(String name, bool value) {
    marketplace.setShopMenuItemAvailability(name, value);
  }

  List<ShopMenuItem> get addedShopMenuItems => marketplace.products
      .where((product) => product.isFood && product.custom)
      .map(
        (product) => ShopMenuItem(
          name: product.name,
          price: product.price,
          category: product.menuCategory,
          description: product.description,
          vegetarian: product.vegetarian,
        ),
      )
      .toList();

  void addShopMenuItem({
    required String name,
    required int price,
    required String category,
    required String description,
    required bool vegetarian,
    String image = '',
  }) {
    marketplace.addProduct(
      name: name,
      category: 'Food',
      price: price,
      unit: 'portion',
      owner: ProductOwner.shop,
      shop: shopName,
      description: description.isEmpty ? category : description,
      vegetarian: vegetarian,
      menuCategory: category,
      tag: 'Shop special',
      image: image,
    );
  }

  /// Publishes a "today's special" banner for the signed-in shop partner.
  void addShopSpecialBanner({
    required String title,
    required String image,
    String subtitle = '',
    String productName = '',
  }) {
    marketplace.addBanner(
      title: title,
      subtitle: subtitle,
      image: image,
      owner: BannerOwner.shop,
      kind: BannerKind.special,
      shop: shopName,
      productName: productName,
    );
  }

  void removeShopSpecialBanner(MarketBanner banner) {
    marketplace.removeBanner(banner);
  }
}

class ShopMenuItem {
  const ShopMenuItem({
    required this.name,
    required this.price,
    required this.category,
    required this.description,
    required this.vegetarian,
  });

  final String name;
  final int price;
  final String category;
  final String description;
  final bool vegetarian;
}

/// The customer's active delivery location plus the backend's serviceability
/// verdict for it. The verdict always comes from the `check_serviceability`
/// Postgres function — the app never decides serviceability locally.
class DeliveryLocation {
  const DeliveryLocation({
    required this.pinCode,
    required this.title,
    this.subtitle = '',
    this.lat,
    this.lng,
    this.addressId,
    this.state = ServiceabilityState.available,
    this.location,
  });

  factory DeliveryLocation.fromJson(Map<String, dynamic> json) {
    final rawState = json['state'] as String? ?? 'available';
    final locationJson = json['location'];
    return DeliveryLocation(
      pinCode: json['pin_code'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      addressId: json['address_id'] as String?,
      state: ServiceabilityState.values.firstWhere(
        (value) => value.name == rawState,
        orElse: () => ServiceabilityState.available,
      ),
      location: locationJson is Map
          ? ServiceableLocation.fromJson(
              Map<String, dynamic>.from(locationJson),
            )
          : null,
    );
  }

  final String pinCode;
  final String title;
  final String subtitle;
  final double? lat;
  final double? lng;

  /// Set when the location was chosen from a saved address.
  final String? addressId;
  final ServiceabilityState state;
  final ServiceableLocation? location;

  bool get isAvailable => state == ServiceabilityState.available;
  bool get isInactive => state == ServiceabilityState.inactive;

  /// Best-effort display name — the admin-defined location name when the
  /// backend confirmed service, otherwise the picked address text.
  String get displayName =>
      (location?.name.isNotEmpty == true ? location!.name : title);

  String get headerLabel {
    final region = location?.regionLabel ?? subtitle;
    return region.isNotEmpty ? '$displayName · $region' : displayName;
  }

  Map<String, Object?> toJson() => {
    'pin_code': pinCode,
    'title': title,
    'subtitle': subtitle,
    if (lat != null) 'lat': lat,
    if (lng != null) 'lng': lng,
    if (addressId != null) 'address_id': addressId,
    'state': state.name,
    if (location != null)
      'location': {
        'id': location!.id,
        'name': location!.name,
        'state': location!.state,
        'district': location!.district,
        'city': location!.city,
        'delivery_fee': location!.deliveryFee,
        'min_order_value': location!.minOrderValue,
        'est_delivery_minutes': location!.estDeliveryMinutes,
      },
  };
}
