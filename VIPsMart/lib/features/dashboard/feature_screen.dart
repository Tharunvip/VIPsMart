import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_constants.dart';
import '../../core/app_state.dart';
import '../../core/services/marketplace_backend.dart';
import '../../data/marketplace_store.dart';
import '../../data/mock_data.dart';
import '../../shared/motion.dart';
import '../../shared/widgets.dart';

class FeatureScreen extends StatelessWidget {
  const FeatureScreen({
    required this.appState,
    required this.slug,
    this.productName,
    this.shopName,
    super.key,
  });

  final AppState appState;
  final String slug;
  final String? productName;
  final String? shopName;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_screenTitle(slug)),
      actions: [
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => context.push('/screen/notifications'),
          icon: const Icon(Icons.notifications_none_rounded),
        ),
      ],
    ),
    body: FeatureBody(
      appState: appState,
      slug: slug,
      productName: productName,
      shopName: shopName,
    ),
  );
}

String _screenTitle(String slug) => switch (slug) {
  'shop-detail' => 'Shop',
  'product-detail' => 'Product',
  'order-details' => 'Order details',
  'new-request' => 'Delivery request',
  'active-delivery' => 'Active delivery',
  'delivery-complete' => 'Delivery complete',
  'add-item' => 'Add menu item',
  'shop-profile' => 'Shop profile',
  'fresh-today' => 'Fresh today',
  'best-offers' => 'Best offers',
  'support' => 'Help & support',
  'documents' => 'Documents',
  'ratings' => 'Ratings & feedback',
  'addresses' => 'Address book',
  'tracking' => 'Track your order',
  'order-placed' => 'Order placed',
  'payouts' => 'Payouts',
  'availability' => 'Daily availability',
  _ =>
    slug
        .split('-')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' '),
};

class FeatureBody extends StatefulWidget {
  const FeatureBody({
    required this.appState,
    required this.slug,
    this.productName,
    this.shopName,
    super.key,
  });

  final AppState appState;
  final String slug;
  final String? productName;
  final String? shopName;

  @override
  State<FeatureBody> createState() => _FeatureBodyState();
}

class _FeatureBodyState extends State<FeatureBody> {
  final _menuItemFormKey = GlobalKey<FormState>();
  final _menuNameController = TextEditingController();
  final _menuPriceController = TextEditingController();
  final _menuDescriptionController = TextEditingController();
  String _filter = 'All';
  String? _detailQuantity;
  int _detailCount = 1;
  String _searchQuery = '';
  String _dietFilter = 'All';
  String _sortOption = 'Recommended';
  double _priceCeiling = 1000;
  String _newItemCategory = 'Main course';
  bool _favorite = false;
  bool _newItemIsVegetarian = true;
  String? _lastOrderId;

  AppRole get role => widget.appState.role ?? AppRole.customer;
  String get slug => widget.slug;
  String get _customerName {
    final name = widget.appState.userDisplayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = widget.appState.userEmail?.trim();
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'Customer';
  }

  String get _customerAddress =>
      widget.appState.userAddress?.trim().isNotEmpty == true
      ? widget.appState.userAddress!.trim()
      : 'Add your delivery address';

  List<MockProduct> get _catalog => widget.appState.catalogProducts;
  int get _checkoutSubtotal =>
      widget.appState.cartItems.entries.fold<int>(0, (total, entry) {
        final product = _firstWhereOrNull(
          _catalog,
          (item) =>
              item.name == entry.key || entry.key.startsWith('${item.name} · '),
        );
        final unitPrice =
            widget.appState.cartItemPrices[entry.key] ?? product?.price ?? 0;
        return total + unitPrice * entry.value;
      });
  @override
  void dispose() {
    _menuNameController.dispose();
    _menuPriceController.dispose();
    _menuDescriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: _buildContent(context).indexed
            .map((entry) => StaggeredEntrance(index: entry.$1, child: entry.$2))
            .toList(),
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context) {
    if (slug == 'settings') return _settings(context);
    if (slug == 'categories') return _categories(context);
    if (slug == 'search') return _search(context);
    if (slug == 'shop-detail') return _shopDetail(context);
    if (slug == 'product-detail') {
      final product = _firstWhereOrNull(
        _catalog,
        (item) => item.name == widget.productName,
      );
      return product == null
          ? [const Text('This product is no longer available.')]
          : _productDetail(context, product);
    }
    if (slug == 'cart') return _cart(context);
    if (slug == 'checkout') return _checkout(context);
    if (slug == 'order-placed') return _orderPlaced(context);
    if (slug == 'tracking') return _tracking(context);
    if (slug == 'orders') return _orders(context);
    if (slug == 'order-details') return _orderDetails(context);
    if (slug == 'favorites') return _favorites(context);
    if (slug == 'offers' || slug == 'best-offers') {
      return _offers(context);
    }
    if (slug == 'wallet') return _wallet(context);
    if (slug == 'notifications') return _notifications(context);
    if (slug == 'help' || slug == 'support') return _support(context);
    if (slug == 'addresses') return _addresses(context);
    if (slug == 'profile') return _profile(context);
    if (slug == 'menu') return _menu(context);
    if (slug == 'add-item') return _addItem(context);
    if (slug == 'availability') return _availability(context);
    if (slug == 'shop-profile') return _shopProfile(context);
    if (slug == 'fresh-today') {
      return _productListing(context, title: 'Fresh picks today');
    }
    if (slug == 'shops' || slug == 'food') return _shops(context);
    // Admin-managed categories are dynamic; resolve the slug against the
    // shared store before falling back to the built-in list.
    final storeCategory = _storeCategory(slug);
    if (storeCategory != null) {
      return _productListing(context, title: storeCategory, category: storeCategory);
    }
    if (categories.any((category) => category.$1.toLowerCase() == slug)) {
      final category = categories
          .firstWhere((value) => value.$1.toLowerCase() == slug)
          .$1;
      return _productListing(context, title: category, category: category);
    }
    return _productListing(context, title: 'Popular near you');
  }

  /// Resolves a URL slug to an admin-managed store category name.
  String? _storeCategory(String slug) {
    for (final category in widget.appState.customerCategories) {
      if (category.name.toLowerCase() == slug) return category.name;
    }
    return null;
  }

  List<Widget> _settings(BuildContext context) => [
    _profileHero(),
    const SectionHeading('Your preferences'),
    if (role == AppRole.customer) ...[
      _linkTile(
        context,
        'Address book',
        'Manage your delivery locations',
        Icons.location_on_outlined,
        'addresses',
      ),
      _linkTile(
        context,
        'Favorites',
        'Your saved shops and fresh finds',
        Icons.favorite_border_rounded,
        'favorites',
      ),
    ],
    if (role == AppRole.shop) ...[
      _linkTile(
        context,
        'Food menu & availability',
        'Manage dishes and today’s stock',
        Icons.restaurant_menu_rounded,
        'menu',
      ),
      _linkTile(
        context,
        'Shop details',
        'Update your food shop listing',
        Icons.storefront_outlined,
        'shop-profile',
      ),
    ],
    if (role == AppRole.customer)
      _linkTile(
        context,
        'Wallet & payments',
        'Balance, cards and UPI',
        Icons.account_balance_wallet_outlined,
        'wallet',
      ),
    const SectionHeading('Account'),
    _linkTile(
      context,
      'Notifications',
      'Orders, offers and account updates',
      Icons.notifications_none_rounded,
      'notifications',
    ),
    _linkTile(
      context,
      'Help & support',
      'We’re here whenever you need us',
      Icons.support_agent_rounded,
      'support',
    ),
    ActionTile(
      title: 'Switch Account / Switch Role',
      subtitle: 'Choose a different $appName experience',
      icon: Icons.swap_horiz_rounded,
      color: role.color,
      onTap: _confirmSwitchRole,
    ),
    const SizedBox(height: 10),
    ActionTile(
      title: 'Log out',
      subtitle: 'Sign out of this account on this device',
      icon: Icons.logout_rounded,
      color: const Color(0xFFB84C47),
      onTap: _confirmLogout,
    ),
    const SizedBox(height: 24),
    const Center(
      child: Text(
        '$appName · UI preview 1.0',
        style: TextStyle(color: AppColors.muted, fontSize: 10),
      ),
    ),
  ];

  Future<void> _confirmSwitchRole() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 7, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.swap_horiz_rounded,
              size: 42,
              color: Color(0xFF137A58),
            ),
            const SizedBox(height: 13),
            Text(
              'Switch your $appName role?',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 7),
            const Text(
              'You’ll move to another role. Your current account will remain saved.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: 'Choose a role',
              onPressed: () => Navigator.pop(context, true),
              icon: Icons.arrow_forward_rounded,
            ),
            const SizedBox(height: 7),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay here'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && mounted) {
      await widget.appState.beginRoleSwitch();
      if (mounted) context.go('/role');
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Your account stays saved on this device. Sign in with your verified account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.appState.signOut();
      if (mounted) context.go('/login');
    }
  }

  List<Widget> _categories(BuildContext context) => [
    const Text(
      'The good stuff, all in one place.',
      style: TextStyle(color: AppColors.muted),
    ),
    const SizedBox(height: 15),
    ActionTile(
      title: 'Food',
      subtitle: 'Browse every registered food shop',
      icon: Icons.restaurant_rounded,
      color: role.color,
      onTap: () => context.push('/screen/shops'),
    ),
    for (final category in widget.appState.customerCategories)
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: ActionTile(
          title: category.name,
          subtitle:
              '${widget.appState.marketplace.productsInCategory(category.name).length} items available',
          icon: Icons.grid_view_rounded,
          color: role.color,
          onTap: () => context.push(
            '/screen/${category.name.toLowerCase()}',
          ),
        ),
      ),
  ];

  List<Widget> _search(BuildContext context) {
    final query = _searchQuery.trim().toLowerCase();
    final matches = _catalog
        .where((product) {
          if (query.isEmpty) return true;
          return '${product.name} ${product.category} ${product.tag}'
              .toLowerCase()
              .contains(query);
        })
        .take(query.isEmpty ? 6 : _catalog.length)
        .toList();
    return [
      TextField(
        autofocus: true,
        onChanged: (value) => setState(() => _searchQuery = value),
        onSubmitted: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'Search food, shops or fresh produce',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: IconButton(
            onPressed: _showFilters,
            icon: const Icon(Icons.tune_rounded),
          ),
        ),
      ),
      SectionHeading(
        query.isEmpty ? 'Popular picks' : '${matches.length} matching picks',
        action: 'Filters',
        onAction: () => _showFilters(),
      ),
      if (matches.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Column(
            children: [
              Icon(Icons.search_off_rounded, size: 36, color: AppColors.muted),
              SizedBox(height: 8),
              Text('No products match that search.'),
            ],
          ),
        )
      else
        ...matches.map(
          (product) =>
              _productRow(product, onTap: () => _openProductDetails(product)),
        ),
    ];
  }

  List<Widget> _productListing(
    BuildContext context, {
    required String title,
    String? category,
  }) {
    var items =
        (category == null
                ? _catalog
                : _catalog.where((product) => product.category == category))
            .where((product) => product.price <= _priceCeiling)
            .where(
              (product) =>
                  _dietFilter == 'All' ||
                  (_dietFilter == 'Vegetarian' && product.vegetarian) ||
                  (_dietFilter == 'Non-vegetarian' && !product.vegetarian),
            )
            .toList();
    items = switch (_filter) {
      'under_200' => items.where((product) => product.price < 200).toList(),
      'rating' => items.where((product) => product.rating >= 4.5).toList(),
      'under_30' => items.where((product) => product.minutes <= 30).toList(),
      'Veg' => items.where((product) => product.vegetarian).toList(),
      'Non-veg' => items.where((product) => !product.vegetarian).toList(),
      _ => items,
    };
    if (_sortOption == 'Price: low to high') {
      items.sort((a, b) => a.price.compareTo(b.price));
    } else if (_sortOption == 'Rating') {
      items.sort((a, b) => b.rating.compareTo(a.rating));
    } else if (_sortOption == 'Fastest') {
      items.sort((a, b) => a.minutes.compareTo(b.minutes));
    }
    return [
      Text(title, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 5),
      const Text(
        'Picked for your neighbourhood · Delivered fresh',
        style: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      const SizedBox(height: 17),
      _filterRow(),
      const SizedBox(height: 13),
      Row(
        children: [
          Text(
            '${items.length} items',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: _showFilters,
            icon: const Icon(Icons.tune_rounded, size: 17),
            label: const Text('Filter & sort'),
          ),
        ],
      ),
      for (final product in items)
        _productRow(product, onTap: () => _openProductDetails(product)),
      if (items.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Text('No products are available yet.'),
        ),
    ];
  }

  void _openProductDetails(MockProduct product) {
    context.push(
      '/screen/product-detail?product=${Uri.encodeQueryComponent(product.name)}',
    );
  }

  Widget _filterRow() => SizedBox(
    height: 41,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children:
          [
                ('All', 'All'),
                ('Under ₹200', 'under_200'),
                ('4.5+ rating', 'rating'),
                ('Under 30 min', 'under_30'),
                ('Veg', 'Veg'),
                ('Non-veg', 'Non-veg'),
              ]
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ChoiceChip(
                    label: Text(item.$1, style: const TextStyle(fontSize: 11)),
                    selected: _filter == item.$2,
                    onSelected: (_) => setState(() => _filter = item.$2),
                  ),
                ),
              )
              .toList(),
    ),
  );
  Future<void> _showFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter & sort',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 18),
            const Text(
              'Sort by',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            Wrap(
              spacing: 7,
              children:
                  ['Recommended', 'Price: low to high', 'Rating', 'Fastest']
                      .map(
                        (value) => ChoiceChip(
                          label: Text(value),
                          selected: _sortOption == value,
                          onSelected: (_) =>
                              setState(() => _sortOption = value),
                        ),
                      )
                      .toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Dietary preference',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            Wrap(
              spacing: 8,
              children: ['All', 'Vegetarian', 'Non-vegetarian']
                  .map(
                    (value) => ChoiceChip(
                      label: Text(value),
                      selected: _dietFilter == value,
                      onSelected: (_) => setState(() => _dietFilter = value),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            Text(
              'Maximum price · ₹${_priceCeiling.round()}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Slider(
              value: _priceCeiling,
              min: 50,
              max: 1000,
              divisions: 19,
              label: '₹${_priceCeiling.round()}',
              onChanged: (value) => setState(() => _priceCeiling = value),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Show results',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _shops(BuildContext context) => [
    Text(
      'Local food, made with care.',
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 7),
    const Text(
      'All food shops on VIPsMart — pick one to browse its menu.',
      style: TextStyle(color: AppColors.muted, fontSize: 12),
    ),
    const SizedBox(height: 15),
    for (final shop in widget.appState.foodShops)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _storeShopRow(context, shop),
      ),
    if (widget.appState.foodShops.isEmpty)
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Text('No shops are available yet.'),
      ),
  ];

  Widget _storeShopRow(BuildContext context, MarketShop shop) => InkWell(
    onTap: () => context.push(
      '/screen/shop-detail?shop=${Uri.encodeComponent(shop.name)}',
    ),
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line.withValues(alpha: .7)),
      ),
      child: Row(
        children: [
          AppImage(
            url: shop.image.isEmpty
                ? 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=700'
                : shop.image,
            height: 66,
            width: 74,
            borderRadius: 14,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    StatusPill(
                      shop.open ? 'OPEN' : 'CLOSED',
                      color: shop.open ? AppColors.success : AppColors.error,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  shop.cuisine.isEmpty
                      ? shop.location
                      : '${shop.cuisine} · ${shop.location}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                if (shop.hours.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      shop.hours,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    ),
  );

  List<Widget> _shopDetail(BuildContext context) {
    // The shop to show: from the URL query, or the signed-in partner's own.
    final requested = widget.shopName;
    final shop = requested == null || requested.isEmpty
        ? widget.appState.foodShops.firstOrNull
        : widget.appState.marketplace.shopByName(requested);
    if (shop == null) {
      return [const Text('No shop information is available yet.')];
    }
    final menu = widget.appState.marketplace.productsForShop(shop.name);
    final nearbyShops = widget.appState.foodShops
        .where((item) => item.name.toLowerCase() != shop.name.toLowerCase())
        .toList();
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          children: [
            AppImage(
              url: shop.image.isEmpty
                  ? 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=700'
                  : shop.image,
              height: 205,
              width: double.infinity,
              borderRadius: 23,
            ),
            Positioned(
              top: 12,
              right: 12,
              child: IconButton.filled(
                onPressed: () => setState(() => _favorite = !_favorite),
                icon: Icon(
                  _favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
                style: IconButton.styleFrom(backgroundColor: Colors.white),
                color: _favorite ? Colors.red : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 15),
      Row(
        children: [
          Expanded(
            child: Text(
              shop.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          StatusPill(
            shop.open ? 'OPEN NOW' : 'CLOSED',
            color: shop.open ? AppColors.success : AppColors.error,
          ),
        ],
      ),
      const SizedBox(height: 6),
      if (shop.cuisine.isNotEmpty || shop.location.isNotEmpty)
        Text(
          [
            if (shop.cuisine.isNotEmpty) shop.cuisine,
            if (shop.location.isNotEmpty) shop.location,
          ].join(' · '),
          style: const TextStyle(color: AppColors.muted),
        ),
      if (shop.hours.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            'Open hours · ${shop.hours}',
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ),
      const SizedBox(height: 10),
      const SectionHeading('Available food items'),
      if (menu.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Text(
            'This shop has not listed any items yet.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        )
      else
        ...menu.map((product) => _menuItem(product.toMockProduct())),
      if (nearbyShops.isNotEmpty) ...[
        const SectionHeading('Nearby shops'),
        for (final nearby in nearbyShops)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _storeShopRow(context, nearby),
          ),
      ],
    ];
  }

  List<(String, int)> _quantityOptions(MockProduct product) {
    final unit = product.unit.toLowerCase();
    final weightMatch = RegExp(
      r'^(\d+(?:\.\d+)?)\s*(g|kg|ml|l|litre)$',
    ).firstMatch(unit);
    if (weightMatch != null) {
      final amount = double.parse(weightMatch.group(1)!);
      final unitName = weightMatch.group(2)!;
      final isWeight = unitName == 'g' || unitName == 'kg';
      final baseAmount =
          amount *
          (unitName == 'kg' || unitName == 'l' || unitName == 'litre'
              ? 1000
              : 1);
      final amounts = <int>{
        (baseAmount / 2).round().clamp(100, 1000),
        baseAmount.round(),
        (baseAmount * 2).round(),
        (baseAmount * 4).round().clamp(1000, 4000),
      }.toList()..sort();
      return amounts.map((value) {
        final label = isWeight
            ? value >= 1000
                  ? '${value ~/ 1000} kg'
                  : '$value g'
            : value >= 1000
            ? '${value ~/ 1000} L'
            : '$value ml';
        final price = (product.price * value / baseAmount).round().clamp(
          1,
          1000000,
        );
        return (label, price);
      }).toList();
    }

    final count = RegExp(r'\d+').firstMatch(unit);
    final baseCount = count == null ? 1 : int.parse(count.group(0)!);
    final descriptor = unit.contains('box') || unit.contains('piece')
        ? 'pieces'
        : unit.contains('pack')
        ? 'pack'
        : unit;
    return [1, 2, 3].map((multiplier) {
      final amount = baseCount * multiplier;
      final label = descriptor == 'each'
          ? '$amount ${amount == 1 ? 'piece' : 'pieces'}'
          : '$amount $descriptor';
      return (label, product.price * multiplier);
    }).toList();
  }

  (String, int) _selectedQuantityOption(MockProduct product) {
    final options = _quantityOptions(product);
    return options.firstWhere(
      (option) => option.$1 == _detailQuantity,
      orElse: () => options.first,
    );
  }

  List<Widget> _productDetail(BuildContext context, MockProduct product) {
    final quantityOption = _selectedQuantityOption(product);
    final unitPrice = quantityOption.$2;
    final totalPrice = unitPrice * _detailCount;
    final isAvailable = widget.appState.isProductAvailable(product.name);
    return [
      Stack(
        children: [
          SlowReveal(
            child: AppImage(
              url: product.image,
              height: 290,
              width: double.infinity,
              borderRadius: 26,
            ),
          ),
          Positioned(
            top: 13,
            left: 13,
            child: const StatusPill('PICKED THIS MORNING'),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: IconButton.filled(
              onPressed: () => setState(() => _favorite = !_favorite),
              icon: Icon(
                _favorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 19),
      Row(
        children: [
          StatusPill(product.tag.toUpperCase()),
          const SizedBox(width: 8),
          _TinyInfo(
            icon: Icons.star_rounded,
            label: '${product.rating} · ${product.minutes} min',
          ),
        ],
      ),
      const SizedBox(height: 11),
      Text(product.name, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 5),
      Text(
        '${product.unit} · ${product.category} · ${product.tag}',
        style: const TextStyle(color: AppColors.muted),
      ),
      if (!isAvailable) ...[
        const SizedBox(height: 10),
        const StatusPill('SOLD OUT', color: AppColors.error),
      ],
      const SizedBox(height: 15),
      Text(
        'Picked with care and packed fresh for your neighbourhood. ${product.name} arrives ready to enjoy.',
        style: TextStyle(height: 1.55),
      ),
      const SectionHeading('Choose size or weight'),
      Wrap(
        spacing: 9,
        runSpacing: 8,
        children: _quantityOptions(product)
            .map(
              (option) => ChoiceChip(
                label: Text('${option.$1} · ₹${option.$2}'),
                selected: quantityOption.$1 == option.$1,
                onSelected: (_) => setState(() {
                  _detailQuantity = option.$1;
                  _detailCount = 1;
                }),
              ),
            )
            .toList(),
      ),
      const SizedBox(height: 17),
      Row(
        children: [
          const Expanded(
            child: Text(
              'How many?',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          _stepper(
            _detailCount,
            (value) => setState(() => _detailCount = value),
            minValue: 1,
          ),
        ],
      ),
      const SizedBox(height: 7),
      Text(
        '$_detailCount × ${quantityOption.$1} · ₹$unitPrice each',
        style: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      const SectionHeading('From your local market'),
      if (mockShops.isNotEmpty) _shopRow(mockShops.first),
      const SizedBox(height: 20),
      PrimaryButton(
        label: isAvailable
            ? 'Add to cart · ₹$totalPrice'
            : 'Currently sold out',
        icon: Icons.add_shopping_cart_rounded,
        onPressed: isAvailable
            ? () {
                _addConfiguredProduct(product, quantityOption);
                _snack(
                  'Added $_detailCount × ${quantityOption.$1} ${product.name} to your cart',
                );
              }
            : null,
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        height: 50,
        child: OutlinedButton(
          onPressed: isAvailable
              ? () {
                  _addConfiguredProduct(product, quantityOption);
                  context.push('/screen/checkout');
                }
              : null,
          child: Text(isAvailable ? 'Buy now · ₹$totalPrice' : 'Unavailable'),
        ),
      ),
    ];
  }

  void _addConfiguredProduct(MockProduct product, (String, int) option) {
    widget.appState.addConfiguredCartItem(
      itemName: product.name,
      quantity: _detailCount,
      unitPrice: option.$2,
      unitLabel: option.$1,
    );
  }

  List<Widget> _cart(BuildContext context) {
    final lines =
        <
          ({
            MockProduct product,
            String key,
            int quantity,
            int unitPrice,
            String unitLabel,
          })
        >[];
    for (final entry in widget.appState.cartItems.entries) {
      final product = _firstWhereOrNull(
        _catalog,
        (item) =>
            item.name == entry.key || entry.key.startsWith('${item.name} · '),
      );
      if (product == null) continue;
      lines.add((
        product: product,
        key: entry.key,
        quantity: entry.value,
        unitPrice: widget.appState.cartItemPrices[entry.key] ?? product.price,
        unitLabel: widget.appState.cartItemUnits[entry.key] ?? product.unit,
      ));
    }
    final subtotal = lines.fold<int>(
      0,
      (total, line) => total + line.unitPrice * line.quantity,
    );
    return [
      const Text(
        'Your basket',
        style: TextStyle(color: AppColors.muted, fontSize: 13),
      ),
      const SizedBox(height: 14),
      if (lines.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(Icons.shopping_bag_outlined, size: 42, color: role.color),
              const SizedBox(height: 9),
              const Text(
                'Your basket is waiting for something fresh.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => context.go('/app/categories'),
                child: const Text('Explore categories'),
              ),
            ],
          ),
        )
      else ...[
        for (final line in lines)
          _cartItem(
            line.product,
            line.key,
            line.quantity,
            unitPrice: line.unitPrice,
            unitLabel: line.unitLabel,
          ),
        const SectionHeading('Bill details'),
        _billRow('Item subtotal', '₹$subtotal', bold: true),
        const Text(
          'Coupons, delivery fees, tips and taxes are not configured.',
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'Continue · ₹$subtotal',
          icon: Icons.arrow_forward_rounded,
          onPressed: () => context.push('/screen/checkout'),
        ),
      ],
    ];
  }

  Widget _cartItem(
    MockProduct product,
    String cartKey,
    int quantity, {
    required int unitPrice,
    required String unitLabel,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          AppImage(url: product.image, height: 68, width: 68, borderRadius: 13),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                Text(
                  unitLabel,
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
                const SizedBox(height: 4),
                CountUpText(
                  value: unitPrice * quantity,
                  prefix: '₹',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                  duration: const Duration(milliseconds: 420),
                ),
              ],
            ),
          ),
          _stepper(
            quantity,
            (value) => widget.appState.setCartItemQuantity(cartKey, value),
          ),
          IconButton(
            tooltip: 'Remove item',
            onPressed: () => widget.appState.setCartItemQuantity(cartKey, 0),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    ),
  );
  List<Widget> _checkout(BuildContext context) {
    final subtotal = _checkoutSubtotal;
    return [
      const SectionHeading('Order summary'),
      _billRow('Items', '₹$subtotal'),
      _billRow('Subtotal', '₹$subtotal', bold: true),
      const Text(
        'Delivery fees and taxes are not configured.',
        style: TextStyle(color: AppColors.muted, fontSize: 11),
      ),
      const SizedBox(height: 8),
      const SectionHeading('Deliver to'),
      _selectCard(
        icon: Icons.home_rounded,
        title: 'Home · $_customerName',
        subtitle: _customerAddress,
        selected: true,
        trailing: 'Change',
        onTap: () => context.push('/screen/addresses'),
      ),
      const SizedBox(height: 8),
      _selectCard(
        icon: Icons.bolt_rounded,
        title: 'Deliver now',
        subtitle: 'The shop will confirm timing after accepting the order.',
        selected: true,
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: role.color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(17),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_outline_rounded, size: 18),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Payments and delivery dispatch are not connected. Orders are saved on this device only.',
                style: TextStyle(fontSize: 11),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 19),
      PrimaryButton(
        label: 'Place order · ₹$subtotal',
        icon: Icons.lock_rounded,
        onPressed: () async {
          final items = widget.appState.cartItems.keys.toList();
          final food =
              items.isNotEmpty &&
              items.every((item) {
                final name = item.split(' · ').first;
                return widget.appState.productByName(name)?.isFood ?? false;
              });
          final deliveryPin =
              widget.appState.deliveryLocation?.pinCode ?? '';
          final order = widget.appState.marketplace.placeOrder(
            customer: _customerName,
            items: items,
            amount: '₹$subtotal',
            food: food,
            shop: food ? 'Food shop' : 'Marketplace',
            customerId: widget.appState.userUid,
            deliveryPin: deliveryPin,
          );
          // The backend re-checks serviceability before accepting the
          // order; a suspended or unserviceable area can never check out.
          try {
            await MarketplaceBackend.upsertOrder(
              order,
              pinCode: deliveryPin,
            );
          } catch (_) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  behavior: SnackBarBehavior.floating,
                  content: Text(
                    'Delivery to your area is unavailable right now, so the '
                    'order was not placed. Please check your delivery '
                    'location and try again.',
                  ),
                ),
              );
            return;
          }
          if (!context.mounted) return;
          setState(() {
            _lastOrderId = order.id;
          });
          widget.appState.clearCart();
          context.go('/screen/order-placed');
        },
      ),
    ];
  }

  List<Widget> _orderPlaced(BuildContext context) {
    final order = widget.appState.marketplace.orderById(_lastOrderId);
    if (order == null) {
      return [const Text('No order confirmation is available.')];
    }
    return [
      const SizedBox(height: 28),
      Center(child: SuccessMark(size: 142, color: role.color)),
      const SizedBox(height: 26),
      Text(
        'Order placed',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 7),
      const Text(
        'Your order is in good hands. We’ll keep you posted every step of the way.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, height: 1.5),
      ),
      const SizedBox(height: 24),
      _selectCard(
        icon: Icons.receipt_long_rounded,
        title: 'Order ${order.id}',
        subtitle: '${order.shop} · ${order.amount}',
        selected: true,
        onTap: () => context.push('/screen/order-details'),
      ),
      const SizedBox(height: 22),
      PrimaryButton(
        label: 'Track your order',
        icon: Icons.location_searching_rounded,
        onPressed: () => context.go('/screen/tracking'),
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: () => context.go('/app/orders'),
        child: const Text('Go to my orders'),
      ),
    ];
  }

  List<Widget> _tracking(BuildContext context) {
    final order = _firstWhereOrNull(
      widget.appState.marketplace.orders,
      (value) => value.customer == _customerName && !value.isClosed,
    );
    if (order == null) {
      return [const Text('There is no active order to track.')];
    }
    return [
      _selectCard(
        icon: Icons.receipt_long_rounded,
        title: 'Order ${order.id}',
        subtitle: '${order.shop} · ${order.amount}',
        selected: true,
      ),
      const SectionHeading('Order updates'),
      for (final event in order.timeline)
        _selectCard(
          icon: Icons.check_circle_outline_rounded,
          title: event.label,
          subtitle: '${event.actor} · ${event.at}',
          selected: true,
        ),
    ];
  }

  List<Widget> _orders(BuildContext context) {
    if (role == AppRole.shop) return _shopOrders(context);
    final myOrders = widget.appState.marketplace.orders
        .where((order) => order.customer == _customerName)
        .toList();
    final active = _firstWhereOrNull(myOrders, (order) => !order.isClosed);
    return [
      _filterRow(),
      const SizedBox(height: 13),
      if (active != null)
        _selectCard(
          icon: Icons.delivery_dining_rounded,
          title: 'Order ${active.id} · ${active.status}',
          subtitle: '${active.shop} · ${active.amount}',
          selected: true,
          trailing: 'TRACK',
          onTap: () => context.push('/screen/tracking'),
        ),
      const SectionHeading('My orders'),
      for (final order in myOrders)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _marketOrderCard(order),
        ),
      const SectionHeading('Good things to try again'),
      ...mockShops
          .take(3)
          .map(
            (shop) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _shopRow(shop),
            ),
          ),
    ];
  }

  List<Widget> _shopOrders(BuildContext context) {
    final shopNames = {widget.appState.shopName};
    final orders =
        widget.appState.marketplace.orders
            .where((order) => order.food && shopNames.contains(order.shop))
            .toList()
          ..sort((a, b) {
            if (a.isClosed != b.isClosed) return a.isClosed ? 1 : -1;
            return a.status == 'New' ? -1 : 1;
          });
    return [
      Text(
        'Accept, prepare or cancel orders placed with ${widget.appState.shopName}. '
        'Admin can see these updates but cannot manage your food menu.',
        style: const TextStyle(color: AppColors.muted, height: 1.45),
      ),
      const SizedBox(height: 14),
      if (orders.isEmpty)
        _selectCard(
          icon: Icons.receipt_long_rounded,
          title: 'No food orders yet',
          subtitle: 'New orders will appear here for you to accept.',
          selected: false,
        )
      else
        for (final order in orders)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _marketOrderCard(order, shopActions: true),
          ),
    ];
  }

  Widget _marketOrderCard(MarketOrder order, {bool shopActions = false}) {
    final closed = order.isClosed;
    final successful = order.status == 'Delivered';
    return AnimatedContainer(
      duration: Motion.standard,
      curve: Motion.emphasized,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: order.status == 'New'
            ? role.color.withValues(alpha: .045)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: order.status == 'New'
              ? role.color.withValues(alpha: .4)
              : AppColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.id,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              StatusPill(
                order.status,
                color: order.status == 'Cancelled'
                    ? AppColors.error
                    : successful
                    ? AppColors.success
                    : AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            '${order.customer} · ${order.shop} · ${order.amount}',
            style: const TextStyle(color: AppColors.muted, fontSize: 10),
          ),
          const SizedBox(height: 4),
          Text(order.items.join(', '), style: const TextStyle(fontSize: 11)),
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusPill(order.ownershipLabel, color: role.color),
              if (order.partner != null)
                StatusPill(order.partner!, color: AppColors.muted),
            ],
          ),
          if (shopActions && !closed) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (order.status == 'New')
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        widget.appState.marketplace.acceptOrder(
                          order.id,
                          actor: widget.appState.shopName,
                        );
                        _snack('${order.id} accepted');
                      },
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text('Accept'),
                    ),
                  ),
                if (order.status == 'New') const SizedBox(width: 9),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      widget.appState.marketplace.cancelOrder(
                        order.id,
                        actor: widget.appState.shopName,
                        reason: 'Cancelled by shop',
                      );
                      _snack('${order.id} cancelled');
                    },
                    icon: const Icon(Icons.close_rounded, size: 17),
                    label: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _orderDetails(BuildContext context) {
    final order = widget.appState.marketplace.orderById(_lastOrderId);
    if (order == null) {
      return [const Text('No order details are available yet.')];
    }
    return [
      _selectCard(
        icon: Icons.receipt_long_rounded,
        title: 'Order ${order.id}',
        subtitle: '${order.status} · ${order.amount}',
        selected: true,
      ),
      const SectionHeading('Items'),
      for (final item in order.items)
        _selectCard(
          icon: Icons.shopping_bag_outlined,
          title: item,
          subtitle: order.shop,
          selected: false,
        ),
    ];
  }

  List<Widget> _favorites(BuildContext context) => [
    const Text(
      'The shops and finds you’ve saved.',
      style: TextStyle(color: AppColors.muted),
    ),
    if (mockShops.isNotEmpty) ...[
      const SectionHeading('Saved shops'),
      ...mockShops.map(
        (shop) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _shopRow(shop),
        ),
      ),
    ],
    if (_catalog.isNotEmpty) ...[
      const SectionHeading('Fresh finds'),
      ..._catalog.map((product) => _productRow(product)),
    ],
    if (mockShops.isEmpty && _catalog.isEmpty)
      const Text('You have no saved shops or products yet.'),
  ];

  List<Widget> _offers(BuildContext context) => [
    const Text('No promotions are available yet.'),
  ];

  List<Widget> _wallet(BuildContext context) => [
    const Text('Wallet and payment history are not available yet.'),
  ];

  List<Widget> _notifications(BuildContext context) => [
    const Text('You have no notifications.'),
  ];

  List<Widget> _support(BuildContext context) => [
    Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: role.color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Icon(Icons.support_agent_rounded, size: 37),
          SizedBox(width: 13),
          Expanded(
            child: Text(
              'Support contact options are not available yet.',
              style: TextStyle(fontWeight: FontWeight.w600, height: 1.4),
            ),
          ),
        ],
      ),
    ),
    const SectionHeading('How can we help?'),
    for (final item in [
      (
        'Order issue',
        'Something not quite right with an order',
        Icons.receipt_long_rounded,
      ),
      ('Payment question', 'A charge or refund query', Icons.payments_outlined),
      (
        'Account & profile',
        'Update your details or preferences',
        Icons.person_outline_rounded,
      ),
      (
        'Partner support',
        'Help with your shop or delivery account',
        Icons.storefront_outlined,
      ),
    ])
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: ActionTile(
          title: item.$1,
          subtitle: item.$2,
          icon: item.$3,
          color: role.color,
          onTap: () => _snack('Support requests are not connected yet.'),
        ),
      ),
    const SectionHeading('Frequently asked'),
    for (final question in [
      'How do I change my delivery address?',
      'Can I schedule an order?',
      'Where can I see a refund?',
    ])
      ExpansionTile(
        title: Text(question, style: const TextStyle(fontSize: 13)),
        children: const [
          Padding(
            padding: EdgeInsets.all(14),
            child: Text('Support services are not connected yet.'),
          ),
        ],
      ),
    const SizedBox(height: 15),
    PrimaryButton(
      label: 'Contact support',
      icon: Icons.chat_bubble_outline_rounded,
      onPressed: () => _snack('Support chat is not connected yet.'),
    ),
  ];

  List<Widget> _addresses(BuildContext context) => [
    const Text(
      'Choose a saved spot for your next delivery.',
      style: TextStyle(color: AppColors.muted),
    ),
    const SizedBox(height: 14),
    _selectCard(
      icon: Icons.home_rounded,
      title: 'Home · $_customerName',
      subtitle: _customerAddress,
      selected: true,
      trailing: 'EDIT',
      onTap: () => _snack('Address editor opened'),
    ),
    const SizedBox(height: 9),
    _selectCard(
      icon: Icons.work_outline_rounded,
      title: 'Work',
      subtitle: '100 Feet Road, Bengaluru',
      selected: false,
      trailing: 'EDIT',
      onTap: () => _snack('Address editor opened'),
    ),
    const SizedBox(height: 14),
    PrimaryButton(
      label: 'Add a new address',
      icon: Icons.add_location_alt_outlined,
      onPressed: () => _snack('Map-style address form opened'),
    ),
  ];

  List<Widget> _profile(BuildContext context) => switch (role) {
    AppRole.customer => [
      _profileHero(),
      SectionHeading('Your $appName'),
      _linkTile(
        context,
        'Orders',
        'Track and reorder',
        Icons.receipt_long_rounded,
        'orders',
      ),
      _linkTile(
        context,
        'Favorites',
        'Shops and products you love',
        Icons.favorite_border_rounded,
        'favorites',
      ),
      _linkTile(
        context,
        'Offers & coupons',
        'Your little extras',
        Icons.local_offer_outlined,
        'offers',
      ),
      _linkTile(
        context,
        'Address book',
        'Saved delivery spots',
        Icons.location_on_outlined,
        'addresses',
      ),
      _linkTile(
        context,
        'Wallet',
        'Balance and payment options',
        Icons.account_balance_wallet_outlined,
        'wallet',
      ),
      _linkTile(
        context,
        'Settings',
        'Theme, account and preferences',
        Icons.tune_rounded,
        'settings',
      ),
    ],
    AppRole.shop => [
      _profileHero(
        name: widget.appState.userDisplayName,
        subtitle:
            '${widget.appState.shopName} · ${widget.appState.shopCuisine} · ${widget.appState.shopLocation}',
      ),
      const SectionHeading('Your food shop'),
      _linkTile(
        context,
        'Food menu',
        'Add and manage your dishes',
        Icons.restaurant_menu_rounded,
        'menu',
      ),
      _linkTile(
        context,
        'Food availability',
        'Update which dishes customers can order',
        Icons.toggle_on_rounded,
        'availability',
      ),
      _linkTile(
        context,
        'Shop profile',
        'Update your food shop details',
        Icons.storefront_outlined,
        'shop-profile',
      ),
      _linkTile(
        context,
        'Settings',
        'Theme, role and account',
        Icons.tune_rounded,
        'settings',
      ),
    ],
  };

  List<Widget> _menu(BuildContext context) => [
    Row(
      children: [
        const Expanded(
          child: Text(
            'Your kitchen, your menu.',
            style: TextStyle(color: AppColors.muted),
          ),
        ),
        FilledButton.icon(
          onPressed: () => context.push('/screen/add-item'),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add item'),
        ),
      ],
    ),
    const SectionHeading('Menu categories'),
    _filterRow(),
    const SizedBox(height: 8),
    for (final product in _catalog.where((p) => p.category == 'Food'))
      _menuManagementItem(product),
  ];

  List<Widget> _addItem(BuildContext context) => [
    InkWell(
      onTap: () => _snack('Photo picker opened · no file uploaded'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: role.color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: role.color.withValues(alpha: .25)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, size: 30),
            SizedBox(height: 8),
            Text('Add a mouth-watering photo'),
            Text(
              'JPG or PNG · 5 MB max',
              style: TextStyle(color: AppColors.muted, fontSize: 10),
            ),
          ],
        ),
      ),
    ),
    const SizedBox(height: 16),
    Form(
      key: _menuItemFormKey,
      child: Column(
        children: [
          TextFormField(
            controller: _menuNameController,
            decoration: const InputDecoration(
              hintText: 'Item name',
              prefixIcon: Icon(Icons.restaurant_menu_rounded),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter a dish name.'
                : null,
          ),
          const SizedBox(height: 11),
          TextFormField(
            controller: _menuPriceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'Price',
              prefixIcon: Icon(Icons.currency_rupee_rounded),
            ),
            validator: (value) {
              final price = int.tryParse(value?.trim() ?? '');
              return price == null || price <= 0
                  ? 'Enter a valid price greater than zero.'
                  : null;
            },
          ),
          const SizedBox(height: 11),
          DropdownButtonFormField<String>(
            initialValue: _newItemCategory,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items: ['Main course', 'Small plates', 'Drinks', 'Desserts']
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _newItemCategory = value);
            },
          ),
          const SizedBox(height: 11),
          TextFormField(
            controller: _menuDescriptionController,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Describe your dish'),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            value: _newItemIsVegetarian,
            onChanged: (value) => setState(() => _newItemIsVegetarian = value),
            title: const Text('Vegetarian'),
            secondary: const Icon(Icons.eco_outlined),
          ),
        ],
      ),
    ),
    const SizedBox(height: 15),
    PrimaryButton(
      label: 'Save menu item',
      icon: Icons.check_rounded,
      onPressed: () {
        if (!_menuItemFormKey.currentState!.validate()) return;
        widget.appState.addShopMenuItem(
          name: _menuNameController.text.trim(),
          price: int.parse(_menuPriceController.text.trim()),
          category: _newItemCategory,
          description: _menuDescriptionController.text.trim(),
          vegetarian: _newItemIsVegetarian,
        );
        _snack('${_menuNameController.text.trim()} added to the menu.');
        context.pop();
      },
    ),
  ];

  List<Widget> _availability(BuildContext context) => [
    const Text(
      'Set availability for the food items listed in your shop menu.',
      style: TextStyle(color: AppColors.muted, height: 1.45),
    ),
    const SectionHeading('Quick availability'),
    for (final product in _catalog.where((p) => p.category == 'Food'))
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: _availabilityItem(product),
      ),
    PrimaryButton(
      label: 'Save today’s availability',
      onPressed: () => _snack('Availability saved locally'),
    ),
  ];

  Widget _availabilityItem(MockProduct product) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Row(
      children: [
        AppImage(url: product.image, height: 49, width: 49, borderRadius: 12),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              Text(
                'Stock · ${widget.appState.isShopMenuItemAvailable(product.name) ? 12 : 0} portions',
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ),
        Switch(
          value: widget.appState.isShopMenuItemAvailable(product.name),
          activeTrackColor: role.color,
          onChanged: (value) =>
              widget.appState.setShopMenuItemAvailability(product.name, value),
        ),
      ],
    ),
  );

  List<Widget> _shopProfile(BuildContext context) => [
    _profileHero(
      name: widget.appState.shopName,
      subtitle:
          '${widget.appState.shopCuisine} · ${widget.appState.shopLocation}',
    ),
    const SectionHeading('Your food shop listing'),
    _selectCard(
      icon: Icons.storefront_outlined,
      title: 'Shop name',
      subtitle: widget.appState.shopName,
      selected: true,
    ),
    const SizedBox(height: 9),
    _selectCard(
      icon: Icons.restaurant_menu_rounded,
      title: 'Cuisine',
      subtitle: widget.appState.shopCuisine,
      selected: true,
    ),
    const SizedBox(height: 9),
    _selectCard(
      icon: Icons.location_on_outlined,
      title: 'Location',
      subtitle: widget.appState.shopLocation,
      selected: true,
    ),
    const SizedBox(height: 9),
    _selectCard(
      icon: Icons.schedule_rounded,
      title: 'Opening hours',
      subtitle: widget.appState.shopHours,
      selected: true,
    ),
    if (mockShops.isNotEmpty) ...[
      const SectionHeading('Shop photos'),
      AppImage(
        url: mockShops.first.image,
        height: 180,
        width: double.infinity,
        borderRadius: 18,
      ),
    ],
    const SizedBox(height: 12),
    ActionTile(
      title: 'Edit shop details',
      subtitle: 'Update your name, cuisine, location and hours',
      icon: Icons.edit_outlined,
      color: role.color,
      onTap: _editShopProfile,
    ),
  ];

  Future<void> _editShopProfile() async {
    final name = TextEditingController(text: widget.appState.shopName);
    final cuisine = TextEditingController(text: widget.appState.shopCuisine);
    final location = TextEditingController(text: widget.appState.shopLocation);
    final hours = TextEditingController(text: widget.appState.shopHours);
    final formKey = GlobalKey<FormState>();

    final values = await showDialog<(String, String, String, String)>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit shop details'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in [
                  (name, 'Shop name'),
                  (cuisine, 'Cuisine'),
                  (location, 'Location'),
                  (hours, 'Opening hours'),
                ]) ...[
                  TextFormField(
                    controller: field.$1,
                    decoration: InputDecoration(labelText: field.$2),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Please enter ${field.$2.toLowerCase()}.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogContext, (
                name.text.trim(),
                cuisine.text.trim(),
                location.text.trim(),
                hours.text.trim(),
              ));
            },
            child: const Text('Save details'),
          ),
        ],
      ),
    );

    name.dispose();
    cuisine.dispose();
    location.dispose();
    hours.dispose();
    if (values == null || !mounted) return;
    widget.appState.updateShopProfile(
      name: values.$1,
      cuisine: values.$2,
      location: values.$3,
      hours: values.$4,
    );
    _snack('Shop details updated.');
  }

  Widget _shopRow(MockShop shop) => InkWell(
    onTap: () => context.push('/screen/shop-detail'),
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          AppImage(url: shop.image, height: 78, width: 84, borderRadius: 13),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.name == 'The Green Table'
                      ? widget.appState.shopName
                      : shop.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  shop.name == 'The Green Table'
                      ? '${widget.appState.shopCuisine} · ${widget.appState.shopLocation}'
                      : shop.cuisine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 7,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Color(0xFFFFB546),
                    ),
                    Text(
                      '${shop.rating} · ${shop.minutes} min',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                    ),
                    StatusPill(shop.offer, color: role.color),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _productRow(
    MockProduct product, {
    bool addButton = true,
    VoidCallback? onTap,
  }) {
    final isAvailable = widget.appState.isProductAvailable(product.name);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: PressScale(
        child: Material(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line.withValues(alpha: .6)),
              ),
              child: Row(
                children: [
                  AppImage(
                    url: product.image,
                    height: 72,
                    width: 72,
                    borderRadius: 13,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${product.unit} · ${product.tag}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '₹${product.price}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        if (!isAvailable) ...[
                          const SizedBox(height: 4),
                          const StatusPill('SOLD OUT', color: AppColors.error),
                        ],
                      ],
                    ),
                  ),
                  if (addButton && onTap == null)
                    IconButton.filledTonal(
                      onPressed: isAvailable
                          ? () {
                              widget.appState.addCartItem(product.name);
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text('${product.name} added'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                            }
                          : null,
                      icon: Icon(
                        isAvailable ? Icons.add_rounded : Icons.remove_rounded,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (onTap != null)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 15,
                        color: AppColors.muted,
                      ),
                    ),
                  if (!addButton)
                    IconButton(
                      onPressed: () => setState(() => _favorite = !_favorite),
                      icon: Icon(
                        _favorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                      ),
                      color: _favorite ? Colors.red : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuItem(MockProduct product) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: _productRow(product),
  );

  Widget _menuManagementItem(MockProduct product) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          AppImage(url: product.image, height: 59, width: 59, borderRadius: 12),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '₹${product.price} · ${product.category}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => context.push('/screen/add-item'),
            icon: const Icon(Icons.edit_outlined),
          ),
          Switch(
            value: widget.appState.isShopMenuItemAvailable(product.name),
            activeTrackColor: role.color,
            onChanged: (value) => widget.appState.setShopMenuItemAvailability(
              product.name,
              value,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _selectCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    String? trailing,
    VoidCallback? onTap,
  }) => PressScale(
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: AnimatedContainer(
          duration: Motion.micro,
          curve: Motion.curve,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected
                  ? role.color.withValues(alpha: .45)
                  : AppColors.line,
            ),
            color: selected
                ? role.color.withValues(alpha: .04)
                : Colors.transparent,
          ),
          child: Row(
            children: [
              AnimatedSwitcher(
                duration: Motion.micro,
                child: Icon(
                  icon,
                  key: ValueKey(selected),
                  color: selected ? role.color : AppColors.muted,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                Text(
                  trailing,
                  style: TextStyle(
                    color: role.color,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              if (trailing == null)
                AnimatedSwitcher(
                  duration: Motion.micro,
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    key: ValueKey(selected),
                    color: selected ? role.color : AppColors.muted,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _billRow(
    String label,
    String value, {
    bool bold = false,
    Color? color,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: color ?? AppColors.muted,
              fontWeight: bold ? FontWeight.w800 : null,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _stepper(int value, ValueChanged<int> onChanged, {int minValue = 1}) =>
      Container(
        decoration: BoxDecoration(
          color: role.color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () =>
                  onChanged(value > minValue ? value - 1 : minValue),
              icon: const Icon(Icons.remove_rounded, size: 16),
              color: Colors.white,
              visualDensity: VisualDensity.compact,
            ),
            PopNumber(
              value: value,
              child: Text(
                '$value',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              onPressed: () => onChanged(value + 1),
              icon: const Icon(Icons.add_rounded, size: 16),
              color: Colors.white,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      );

  Widget _profileHero({String? name, String? subtitle}) {
    final displayName =
        name ??
        widget.appState.userDisplayName ??
        (widget.appState.userEmail?.split('@').first) ??
        'User';
    final customerLocation =
        widget.appState.userAddress?.isNotEmpty == true
        ? widget.appState.userAddress!
        : 'Add your address';
    final displaySubtitle =
        subtitle ??
        '${role.label} · ${role == AppRole.customer ? customerLocation : 'Verified account'}';
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [role.color, role.color.withValues(alpha: .78)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 29,
            backgroundColor: Colors.white.withValues(alpha: .2),
            child: Icon(role.icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                Text(
                  displaySubtitle,
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Profile editor opened'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            },
            icon: const Icon(Icons.edit_outlined, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _linkTile(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    String target,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: ActionTile(
      title: title,
      subtitle: subtitle,
      icon: icon,
      color: role.color,
      onTap: () => context.push('/screen/$target'),
    ),
  );

  T? _firstWhereOrNull<T>(Iterable<T> items, bool Function(T) test) {
    for (final item in items) {
      if (test(item)) return item;
    }
    return null;
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }
}

class _TinyInfo extends StatelessWidget {
  const _TinyInfo({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AppColors.muted),
      const SizedBox(width: 4),
      Text(
        label,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
