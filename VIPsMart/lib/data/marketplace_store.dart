// The admin console mirrors this file at admin_web/lib/data/marketplace_store.dart.
// Keep the models, JSON shape, and storage key in sync with that copy.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mock_data.dart';

/// Who owns a catalog item.
///
/// Food is always owned by a shop partner. Every other category
/// (groceries, vegetables, fruits, eggs, meat, fish) is owned by the admin.
enum ProductOwner { admin, shop }

/// Mutably tracked product used by every role.
class MarketProduct {
  MarketProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.unit,
    required this.image,
    required this.tag,
    required this.owner,
    this.shop = '',
    this.stock = 40,
    this.available = true,
    this.rating = 4.8,
    this.vegetarian = true,
    this.minutes = 25,
    this.description = '',
    this.menuCategory = 'Main course',
    this.custom = false,
  });

  /// Stable identifier. Never changes even when price/stock/availability do.
  final String id;
  final String name;
  String category;
  final String image;
  final ProductOwner owner;
  final bool custom;

  /// Shop partner that sells this item. Food items carry the shop name;
  /// admin-managed categories stay empty.
  String shop;

  int price;
  String unit;
  String tag;
  int stock;
  bool available;
  double rating;
  bool vegetarian;
  int minutes;
  String description;
  String menuCategory;

  bool get isFood => category == 'Food';
  bool get isAdminManaged => owner == ProductOwner.admin;

  MockProduct toMockProduct() => MockProduct(
    name: name,
    category: category,
    price: price,
    unit: unit,
    image: image,
    tag: tag,
    rating: rating,
    vegetarian: vegetarian,
    minutes: minutes,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'price': price,
    'unit': unit,
    'image': image,
    'tag': tag,
    'owner': owner.name,
    'shop': shop,
    'stock': stock,
    'available': available,
    'rating': rating,
    'vegetarian': vegetarian,
    'minutes': minutes,
    'description': description,
    'menuCategory': menuCategory,
    'custom': custom,
  };

  /// Column-style row for Supabase (snake_case keys).
  Map<String, Object?> toRow() => {
    'id': id,
    'name': name,
    'category': category,
    'price': price,
    'unit': unit,
    'image': image,
    'tag': tag,
    'owner': owner.name,
    'shop': shop,
    'stock': stock,
    'available': available,
    'rating': rating,
    'vegetarian': vegetarian,
    'minutes': minutes,
    'description': description,
    'menu_category': menuCategory,
    'custom': custom,
  };

  factory MarketProduct.fromRow(Map<String, Object?> row) => MarketProduct(
    id: row['id'] as String? ?? '',
    name: row['name'] as String? ?? '',
    category: row['category'] as String? ?? 'Groceries',
    price: (row['price'] as num?)?.toInt() ?? 0,
    unit: row['unit'] as String? ?? 'each',
    image: row['image'] as String? ?? '',
    tag: row['tag'] as String? ?? 'Fresh',
    owner: row['owner'] == ProductOwner.shop.name
        ? ProductOwner.shop
        : ProductOwner.admin,
    shop: row['shop'] as String? ?? '',
    stock: (row['stock'] as num?)?.toInt() ?? 0,
    available: row['available'] as bool? ?? true,
    rating: (row['rating'] as num?)?.toDouble() ?? 4.8,
    vegetarian: row['vegetarian'] as bool? ?? true,
    minutes: (row['minutes'] as num?)?.toInt() ?? 25,
    description: row['description'] as String? ?? '',
    menuCategory: row['menu_category'] as String? ?? 'Main course',
    custom: row['custom'] as bool? ?? true,
  );

  factory MarketProduct.fromJson(Map<String, Object?> json) => MarketProduct(
    id: json['id'] as String,
    name: json['name'] as String,
    category: json['category'] as String? ?? 'Groceries',
    price: (json['price'] as num?)?.toInt() ?? 0,
    unit: json['unit'] as String? ?? 'each',
    image: json['image'] as String? ?? '',
    tag: json['tag'] as String? ?? 'Fresh',
    owner: json['owner'] == ProductOwner.shop.name
        ? ProductOwner.shop
        : ProductOwner.admin,
    shop: json['shop'] as String? ?? '',
    stock: (json['stock'] as num?)?.toInt() ?? 0,
    available: json['available'] as bool? ?? true,
    rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
    vegetarian: json['vegetarian'] as bool? ?? true,
    minutes: (json['minutes'] as num?)?.toInt() ?? 25,
    description: json['description'] as String? ?? '',
    menuCategory: json['menuCategory'] as String? ?? 'Main course',
    custom: json['custom'] as bool? ?? false,
  );
}

/// Where a banner comes from and who may edit it.
enum BannerOwner { admin, shop }

/// Kind of banner: admin promo strips on the dashboard, or shop special-item
/// highlights ("today's special", offers) surfaced to customers.
enum BannerKind { promo, special }

/// Promotional artwork shown on the customer dashboard. Admin promo banners
/// and shop special-item banners share this record.
class MarketBanner {
  MarketBanner({
    required this.id,
    required this.title,
    required this.image,
    required this.owner,
    required this.kind,
    this.subtitle = '',
    this.shop = '',
    this.productName = '',
    this.active = true,
  });

  final String id;
  final String title;
  final String image;
  final BannerOwner owner;
  final BannerKind kind;
  String subtitle;

  /// Shop name for special banners so customers see who runs the offer.
  String shop;

  /// Optional product the banner points at; tapping opens its details.
  String productName;
  bool active;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'image': image,
    'owner': owner.name,
    'kind': kind.name,
    'shop': shop,
    'productName': productName,
    'active': active,
  };

  factory MarketBanner.fromJson(Map<String, Object?> json) => MarketBanner(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    subtitle: json['subtitle'] as String? ?? '',
    image: json['image'] as String? ?? '',
    owner: json['owner'] == BannerOwner.shop.name
        ? BannerOwner.shop
        : BannerOwner.admin,
    kind: json['kind'] == BannerKind.special.name
        ? BannerKind.special
        : BannerKind.promo,
    shop: json['shop'] as String? ?? '',
    productName: json['productName'] as String? ?? '',
    active: json['active'] as bool? ?? true,
  );

  /// Column-style row for Supabase.
  Map<String, Object?> toRow() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'image': image,
    'owner': owner.name,
    'kind': kind.name,
    'shop': shop,
    'product_name': productName,
    'active': active,
  };

  factory MarketBanner.fromRow(Map<String, Object?> row) => MarketBanner(
    id: row['id'] as String? ?? '',
    title: row['title'] as String? ?? '',
    subtitle: row['subtitle'] as String? ?? '',
    image: row['image'] as String? ?? '',
    owner: row['owner'] == BannerOwner.shop.name
        ? BannerOwner.shop
        : BannerOwner.admin,
    kind: row['kind'] == BannerKind.special.name
        ? BannerKind.special
        : BannerKind.promo,
    shop: row['shop'] as String? ?? '',
    productName: row['product_name'] as String? ?? '',
    active: row['active'] as bool? ?? true,
  );
}

/// Customer-facing catalog category, managed by the admin (name + image).
/// The Food category is special: it browses shop partners instead of items.
class MarketCategory {
  MarketCategory({required this.name, required this.image});

  final String name;
  String image;

  Map<String, Object?> toJson() => {'name': name, 'image': image};

  factory MarketCategory.fromJson(Map<String, Object?> json) =>
      MarketCategory(
        name: json['name'] as String? ?? '',
        image: json['image'] as String? ?? '',
      );

  /// Column-style row for Supabase.
  Map<String, Object?> toRow() => {'name': name, 'image': image};

  factory MarketCategory.fromRow(Map<String, Object?> row) => MarketCategory(
    name: row['name'] as String? ?? '',
    image: row['image'] as String? ?? '',
  );
}

/// A registered food shop as customers see it. Shop partners own their
/// listing; the admin console can see every shop.
/// Admin verification state of a shop partner listing. New shops register as
/// pending and only reach their dashboard once the admin approves them.
enum ShopVerificationStatus { pending, approved, rejected }

class MarketShop {
  MarketShop({
    required this.name,
    required this.cuisine,
    required this.location,
    required this.hours,
    required this.image,
    this.open = true,
    this.ownerUid = '',
    this.verificationStatus = ShopVerificationStatus.pending,
  });

  final String name;
  String cuisine;
  String location;
  String hours;
  String image;
  bool open;

  /// Auth uid of the shop partner who owns this listing.
  String ownerUid;
  ShopVerificationStatus verificationStatus;

  bool get isVerified => verificationStatus == ShopVerificationStatus.approved;

  Map<String, Object?> toJson() => {
    'name': name,
    'cuisine': cuisine,
    'location': location,
    'hours': hours,
    'image': image,
    'open': open,
    'ownerUid': ownerUid,
    'verificationStatus': verificationStatus.name,
  };

  /// Column-style row for Supabase.
  Map<String, Object?> toRow() => {
    'name': name,
    'cuisine': cuisine,
    'location': location,
    'hours': hours,
    'image': image,
    'open': open,
    'owner_uid': ownerUid,
    'verification_status': verificationStatus.name,
  };

  factory MarketShop.fromJson(Map<String, Object?> json) => MarketShop(
    name: json['name'] as String? ?? '',
    cuisine: json['cuisine'] as String? ?? '',
    location: json['location'] as String? ?? '',
    hours: json['hours'] as String? ?? '',
    image: json['image'] as String? ?? '',
    open: json['open'] as bool? ?? true,
    ownerUid: json['ownerUid'] as String? ?? '',
    verificationStatus: ShopVerificationStatus.values.firstWhere(
      (status) => status.name == json['verificationStatus'],
      orElse: () => ShopVerificationStatus.pending,
    ),
  );

  factory MarketShop.fromRow(Map<String, Object?> row) => MarketShop(
    name: row['name'] as String? ?? '',
    cuisine: row['cuisine'] as String? ?? '',
    location: row['location'] as String? ?? '',
    hours: row['hours'] as String? ?? '',
    image: row['image'] as String? ?? '',
    open: row['open'] as bool? ?? true,
    ownerUid: row['owner_uid'] as String? ?? '',
    verificationStatus: ShopVerificationStatus.values.firstWhere(
      (status) => status.name == row['verification_status'],
      orElse: () => ShopVerificationStatus.pending,
    ),
  );
}

class OrderEvent {
  OrderEvent({required this.label, required this.actor, required this.at});

  final String label;
  final String actor;
  final String at;

  Map<String, Object?> toJson() => {'label': label, 'actor': actor, 'at': at};

  factory OrderEvent.fromJson(Map<String, Object?> json) => OrderEvent(
    label: json['label'] as String? ?? '',
    actor: json['actor'] as String? ?? '',
    at: json['at'] as String? ?? '',
  );
}

/// Shared order record. Admin sees every order; a shop only sees its own food
/// orders; a delivery partner sees jobs assigned to them.
class MarketOrder {
  MarketOrder({
    required this.id,
    required this.customer,
    required this.shop,
    required this.amount,
    required this.time,
    required this.status,
    required this.food,
    required this.items,
    this.partner,
    this.customerId,
    this.deliveryPin,
    List<OrderEvent>? timeline,
  }) : timeline =
           timeline ??
           [OrderEvent(label: 'Order placed', actor: 'Customer', at: time)];

  final String id;
  final String customer;
  final String shop;
  final String amount;
  final String time;
  final bool food;
  final List<String> items;
  String status;
  String? partner;

  /// Auth user id of the customer who placed the order — verified against
  /// the Supabase session when the order is synced upstream.
  final String? customerId;

  /// Delivery PIN the order was placed for — the backend refuses orders
  /// outside serviceable, active locations.
  final String? deliveryPin;
  final List<OrderEvent> timeline;

  bool get isFood => food;
  bool get isClosed => status == 'Delivered' || status == 'Cancelled';
  String get managedBy => food ? 'Shop-managed' : 'Admin-managed';
  String get ownershipLabel =>
      food ? 'Food · Shop-managed' : 'Non-food · Admin-managed';

  int get progressIndex => switch (status) {
    'New' => 0,
    'Accepted' => 1,
    'Preparing' => 2,
    'Ready' => 2,
    'Picked up' => 3,
    'On the way' => 4,
    'Delivered' => 5,
    _ => 0,
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'customer': customer,
    'shop': shop,
    'amount': amount,
    'time': time,
    'status': status,
    'food': food,
    'partner': partner,
    if (customerId != null) 'customerId': customerId,
    if (deliveryPin != null) 'deliveryPin': deliveryPin,
    'items': items,
    'timeline': timeline.map((event) => event.toJson()).toList(),
  };

  /// Row for Supabase (full JSON payload in one column).
  Map<String, Object?> toRow() => {'id': id, 'payload': toJson()};

  factory MarketOrder.fromRow(Map<String, Object?> row) {
    final payload = row['payload'];
    if (payload is Map) {
      return MarketOrder.fromJson(
        Map<String, Object?>.from(payload),
      );
    }
    return MarketOrder.fromJson(
      Map<String, Object?>.from(row),
    );
  }

  factory MarketOrder.fromJson(Map<String, Object?> json) => MarketOrder(
    id: json['id'] as String,
    customer: json['customer'] as String? ?? '',
    shop: json['shop'] as String? ?? '',
    amount: json['amount'] as String? ?? '',
    time: json['time'] as String? ?? '',
    status: json['status'] as String? ?? '',
    food: json['food'] as bool? ?? false,
    partner: json['partner'] as String?,
    customerId: json['customerId'] as String?,
    deliveryPin: json['deliveryPin'] as String?,
    items: (json['items'] as List<Object?>? ?? const [])
        .map((item) => item.toString())
        .toList(),
    timeline: (json['timeline'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(OrderEvent.fromJson)
        .toList(),
  );
}

/// Shared, persisted local marketplace. The customer app, shop partner app and
/// admin console all read and write the same records so ownership changes are
/// visible across roles.
class MarketplaceStore extends ChangeNotifier {
  MarketplaceStore._(
    this._preferences,
    this._products,
    this._orders, [
    List<MarketBanner>? banners,
    List<MarketCategory>? categories,
    List<MarketShop>? shops,
  ]) : _banners = banners ?? [],
       _categories = categories ?? [],
       _shops = shops ?? [];

  static const storageKey = 'vipsmart_marketplace_v3';

  final SharedPreferences? _preferences;
  final List<MarketProduct> _products;
  final List<MarketOrder> _orders;
  final List<MarketBanner> _banners;
  final List<MarketCategory> _categories;
  final List<MarketShop> _shops;

  /// Categories the customer dashboard starts with. The admin can add more
  /// (with an image) or remove these; Food browses shops and is implicit.
  static const defaultCategories = <(String, String)>[
    (
      'Groceries',
      'https://images.unsplash.com/photo-1542838132-92c53300491e?w=700',
    ),
    (
      'Meat',
      'https://images.unsplash.com/photo-1607623814075-e51df1bdc82f?w=700',
    ),
    (
      'Fish',
      'https://images.unsplash.com/photo-1534604973900-c43ab4c2e0ab?w=700',
    ),
    (
      'Vegetables',
      'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=700',
    ),
    (
      'Fruits',
      'https://images.unsplash.com/photo-1610832958506-aa56368176cf?w=700',
    ),
    (
      'Eggs',
      'https://images.unsplash.com/photo-1506976785307-8732e854ad03?w=700',
    ),
    (
      'Medicines',
      'https://images.unsplash.com/photo-1587854692152-cbe660dbde88?w=700',
    ),
  ];

  List<MarketProduct> get products => List.unmodifiable(_products);
  List<MarketProduct> get foodProducts =>
      _products.where((product) => product.isFood).toList();
  List<MarketProduct> get nonFoodProducts =>
      _products.where((product) => !product.isFood).toList();
  List<MarketOrder> get orders => List.unmodifiable(_orders);
  List<MarketOrder> get foodOrders =>
      _orders.where((order) => order.food).toList();
  List<MarketOrder> get nonFoodOrders =>
      _orders.where((order) => order.food == false).toList();

  List<String> get categories => _products
      .map((product) => product.category)
      .where((category) => category != 'Food')
      .toSet()
      .toList();

  List<MarketBanner> get banners => List.unmodifiable(_banners);

  /// Admin-managed promo strips for the dashboard top.
  List<MarketBanner> get promoBanners => _banners
      .where((banner) => banner.kind == BannerKind.promo && banner.active)
      .toList();

  /// Shop-uploaded "today's special" banners.
  List<MarketBanner> get specialBanners => _banners
      .where((banner) => banner.kind == BannerKind.special && banner.active)
      .toList();

  /// Customer-facing category tiles, admin managed.
  List<MarketCategory> get shopCategories => List.unmodifiable(_categories);

  /// Registered food shops customers can browse.
  List<MarketShop> get shops => List.unmodifiable(_shops);

  static Future<MarketplaceStore> load({
    SharedPreferences? preferences,
    bool usePersistence = true,
  }) async {
    final prefs =
        preferences ??
        (usePersistence ? await SharedPreferences.getInstance() : null);
    await prefs?.remove('vipsmart_marketplace_v2');
    final raw = prefs?.getString(storageKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, Object?>) {
          final products = (decoded['products'] as List<Object?>? ?? const [])
              .whereType<Map<String, Object?>>()
              .map(MarketProduct.fromJson)
              .toList();
          final orders = (decoded['orders'] as List<Object?>? ?? const [])
              .whereType<Map<String, Object?>>()
              .map(MarketOrder.fromJson)
              .toList();
          final banners = (decoded['banners'] as List<Object?>? ?? const [])
              .whereType<Map<String, Object?>>()
              .map(MarketBanner.fromJson)
              .toList();
          final categories =
              (decoded['categories'] as List<Object?>? ?? const [])
                  .whereType<Map<String, Object?>>()
                  .map(MarketCategory.fromJson)
                  .toList();
          final shops = (decoded['shops'] as List<Object?>? ?? const [])
              .whereType<Map<String, Object?>>()
              .map(MarketShop.fromJson)
              .toList();
          if (categories.isEmpty) {
            categories.addAll(
              defaultCategories.map(
                (entry) => MarketCategory(name: entry.$1, image: entry.$2),
              ),
            );
          }
          return MarketplaceStore._(
            prefs,
            products,
            orders,
            banners,
            categories,
            shops,
          );
        }
      } on FormatException {
        // Invalid stored JSON is ignored; the store starts empty.
      }
    }
    return MarketplaceStore._(
      prefs,
      [],
      [],
      [],
      defaultCategories
          .map((entry) => MarketCategory(name: entry.$1, image: entry.$2))
          .toList(),
      [],
    );
  }

  factory MarketplaceStore.inMemory() {
    return MarketplaceStore._(
      null,
      [],
      [],
      [],
      defaultCategories
          .map((entry) => MarketCategory(name: entry.$1, image: entry.$2))
          .toList(),
      [],
    );
  }

  MarketProduct? findById(String? id) {
    if (id == null) return null;
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  MarketProduct? findByName(String name) {
    for (final product in _products) {
      if (product.name == name) return product;
    }
    return null;
  }

  MarketOrder? orderById(String? id) {
    if (id == null) return null;
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  MarketOrder? activeOrderForCustomer(String customer) {
    for (final order in _orders) {
      if (order.customer == customer && !order.isClosed) return order;
    }
    return null;
  }

  /// Food availability always combines the shop switch with the shop's menu
  /// toggle. Non-food availability is fully admin controlled.
  bool isAvailable(MarketProduct product, {required bool shopOpen}) =>
      product.available && (!product.isFood || shopOpen);

  void setProductAvailability(MarketProduct product, bool value) {
    if (product.available == value) return;
    product.available = value;
    _commit();
  }

  void setShopMenuItemAvailability(String name, bool value) {
    final product = findByName(name);
    if (product == null) return;
    setProductAvailability(product, value);
  }

  void updateProduct(
    MarketProduct product, {
    int? price,
    String? unit,
    String? tag,
    int? stock,
    bool? available,
    String? category,
    String? description,
    String? menuCategory,
  }) {
    if (price != null) product.price = price;
    if (unit != null) product.unit = unit;
    if (tag != null) product.tag = tag;
    if (stock != null) product.stock = stock;
    if (available != null) product.available = available;
    if (category != null) product.category = category;
    if (description != null) product.description = description;
    if (menuCategory != null) product.menuCategory = menuCategory;
    _commit();
  }

  MarketProduct addProduct({
    required String name,
    required String category,
    required int price,
    required String unit,
    required ProductOwner owner,
    String shop = '',
    int stock = 20,
    bool available = true,
    String image = '',
    String tag = 'Fresh',
    bool vegetarian = true,
    String description = '',
    String menuCategory = 'Main course',
  }) {
    final product = MarketProduct(
      id: 'custom-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      category: category,
      price: price,
      unit: unit,
      image: image,
      tag: tag,
      owner: owner,
      shop: shop,
      stock: stock,
      available: available,
      vegetarian: vegetarian,
      description: description,
      menuCategory: menuCategory,
      custom: true,
    );
    _products.add(product);
    _commit();
    return product;
  }

  void removeProduct(MarketProduct product) {
    _products.removeWhere((item) => item.id == product.id);
    _commit();
  }

  void acceptOrder(String id, {String actor = 'Administrator'}) {
    final order = orderById(id);
    if (order == null || order.isClosed) return;
    _setStatus(order, 'Accepted', actor);
  }

  void cancelOrder(
    String id, {
    String actor = 'Administrator',
    String? reason,
  }) {
    final order = orderById(id);
    if (order == null || order.isClosed) return;
    order.status = 'Cancelled';
    order.timeline.add(
      OrderEvent(
        label: reason == null || reason.isEmpty
            ? 'Order cancelled'
            : 'Order cancelled · $reason',
        actor: actor,
        at: 'Just now',
      ),
    );
    _commit();
  }

  void setStatus(String id, String status, {String actor = 'Administrator'}) {
    final order = orderById(id);
    if (order == null || order.isClosed) return;
    _setStatus(order, status, actor);
  }

  void advanceOrder(String id, {String actor = 'Administrator'}) {
    final order = orderById(id);
    if (order == null || order.isClosed) return;
    final next = switch (order.status) {
      'New' => 'Accepted',
      'Accepted' => 'Preparing',
      'Preparing' => 'Ready',
      'Ready' => 'Picked up',
      'Picked up' => 'On the way',
      'On the way' => 'Delivered',
      _ => order.status,
    };
    if (next == order.status) return;
    _setStatus(order, next, actor);
  }

  void assignPartner(
    String id,
    String partner, {
    String actor = 'Administrator',
  }) {
    final order = orderById(id);
    if (order == null) return;
    order.partner = partner;
    if (order.status == 'New') {
      order.status = 'Accepted';
    }
    order.timeline.add(
      OrderEvent(
        label: 'Delivery partner assigned · $partner',
        actor: actor,
        at: 'Just now',
      ),
    );
    _commit();
  }

  MarketOrder placeOrder({
    required String customer,
    required List<String> items,
    required String amount,
    required bool food,
    String? shop,
    String? partner,
    String? customerId,
    String? deliveryPin,
  }) {
    final order = MarketOrder(
      id: '#FD-${2500 + _orders.length}',
      customer: customer,
      shop: shop ?? '',
      amount: amount,
      time: 'Just now',
      status: 'New',
      food: food,
      items: items,
      partner: partner,
      customerId: customerId,
      deliveryPin: deliveryPin,
    );
    _orders.insert(0, order);
    _commit();
    return order;
  }

  void _setStatus(MarketOrder order, String status, String actor) {
    order.status = status;
    order.timeline.add(OrderEvent(label: status, actor: actor, at: 'Just now'));
    _commit();
  }

  void _commit() {
    _save();
    notifyListeners();
    // Fire-and-forget cloud sync; local state always wins offline.
    if (_cloudSync != null) {
      _cloudSync!();
    }
  }

  /// Optional upstream sync hook (set by the Supabase backend layer).
  void Function()? _cloudSync;

  void bindCloudSync(void Function()? sync) => _cloudSync = sync;

  /// Replaces the local snapshot with rows pulled from Supabase.
  void restoreRemote({
    List<Map<String, Object?>> products = const [],
    List<Map<String, Object?>> banners = const [],
    List<Map<String, Object?>> categories = const [],
    List<Map<String, Object?>> shops = const [],
  }) {
    var changed = false;
    if (products.isNotEmpty) {
      _products
        ..clear()
        ..addAll(products.map(MarketProduct.fromRow));
      changed = true;
    }
    if (banners.isNotEmpty) {
      _banners
        ..clear()
        ..addAll(banners.map(MarketBanner.fromRow));
      changed = true;
    }
    if (categories.isNotEmpty) {
      _categories
        ..clear()
        ..addAll(categories.map(MarketCategory.fromRow));
      changed = true;
    }
    if (shops.isNotEmpty) {
      _shops
        ..clear()
        ..addAll(shops.map(MarketShop.fromRow));
      changed = true;
    }
    if (changed) {
      _save();
      notifyListeners();
    }
  }

  void _save() {
    final prefs = _preferences;
    if (prefs == null) return;
    prefs.setString(
      storageKey,
      jsonEncode({
        'products': _products.map((product) => product.toJson()).toList(),
        'orders': _orders.map((order) => order.toJson()).toList(),
        'banners': _banners.map((banner) => banner.toJson()).toList(),
        'categories': _categories.map((category) => category.toJson()).toList(),
        'shops': _shops.map((shop) => shop.toJson()).toList(),
      }),
    );
  }

  MarketBanner? bannerById(String? id) {
    if (id == null) return null;
    for (final banner in _banners) {
      if (banner.id == id) return banner;
    }
    return null;
  }

  MarketBanner addBanner({
    required String title,
    required String image,
    BannerOwner owner = BannerOwner.admin,
    BannerKind kind = BannerKind.promo,
    String subtitle = '',
    String shop = '',
    String productName = '',
  }) {
    final banner = MarketBanner(
      id: 'banner-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      subtitle: subtitle,
      image: image,
      owner: owner,
      kind: kind,
      shop: shop,
      productName: productName,
    );
    _banners.add(banner);
    _commit();
    return banner;
  }

  void removeBanner(MarketBanner banner) {
    _banners.removeWhere((item) => item.id == banner.id);
    _commit();
  }

  void setBannerActive(MarketBanner banner, bool value) {
    if (banner.active == value) return;
    banner.active = value;
    _commit();
  }

  /// Adds a customer-facing category. Names are unique case-insensitively;
  /// returns null when the name is already used.
  MarketCategory? addCategory({
    required String name,
    required String image,
  }) {
    final clean = name.trim();
    if (clean.isEmpty) return null;
    final exists = _categories.any(
      (category) => category.name.toLowerCase() == clean.toLowerCase(),
    );
    if (exists) return null;
    final category = MarketCategory(name: clean, image: image);
    _categories.add(category);
    _commit();
    return category;
  }

  void removeCategory(MarketCategory category) {
    _categories.removeWhere((item) => item.name == category.name);
    _commit();
  }

  MarketShop? shopByName(String? name) {
    if (name == null || name.isEmpty) return null;
    for (final shop in _shops) {
      if (shop.name.toLowerCase() == name.toLowerCase()) return shop;
    }
    return null;
  }

  /// Creates or refreshes the customer-facing listing of a shop partner.
  void upsertShop({
    required String name,
    String cuisine = '',
    String location = '',
    String hours = '',
    String image = '',
    String ownerUid = '',
    bool? open,
    ShopVerificationStatus? verificationStatus,
  }) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final existing = shopByName(clean);
    if (existing == null) {
      _shops.add(
        MarketShop(
          name: clean,
          cuisine: cuisine,
          location: location,
          hours: hours,
          image: image,
          open: open ?? true,
          ownerUid: ownerUid,
          verificationStatus:
              verificationStatus ?? ShopVerificationStatus.pending,
        ),
      );
    } else {
      if (cuisine.isNotEmpty) existing.cuisine = cuisine;
      if (location.isNotEmpty) existing.location = location;
      if (hours.isNotEmpty) existing.hours = hours;
      if (image.isNotEmpty) existing.image = image;
      if (ownerUid.isNotEmpty) existing.ownerUid = ownerUid;
      if (open != null) existing.open = open;
      if (verificationStatus != null) {
        existing.verificationStatus = verificationStatus;
      }
    }
    _commit();
  }

  /// Admin verification decision for a shop partner listing.
  void setShopVerification(String name, ShopVerificationStatus status) {
    final shop = shopByName(name);
    if (shop == null || shop.verificationStatus == status) return;
    shop.verificationStatus = status;
    _commit();
  }

  /// Shops waiting for admin verification, in registration order.
  List<MarketShop> get pendingShops => _shops
      .where((shop) => shop.verificationStatus == ShopVerificationStatus.pending)
      .toList();

  void removeShop(String name) {
    _shops.removeWhere(
      (shop) => shop.name.toLowerCase() == name.toLowerCase(),
    );
    _commit();
  }

  /// Food items sold by the given shop, in menu order.
  List<MarketProduct> productsForShop(String shopName) => _products
      .where(
        (product) =>
            product.isFood &&
            product.shop.toLowerCase() == shopName.toLowerCase(),
      )
      .toList();

  /// Admin-managed items for a customer category, excluding food.
  List<MarketProduct> productsInCategory(String category) => _products
      .where(
        (product) =>
            !product.isFood &&
            product.category.toLowerCase() == category.toLowerCase(),
      )
      .toList();
}
