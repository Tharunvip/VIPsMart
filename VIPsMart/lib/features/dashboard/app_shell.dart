import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_constants.dart';
import '../../core/app_state.dart';
import '../../shared/brand.dart';
import '../../data/marketplace_store.dart';
import '../../shared/motion.dart';
import '../../shared/widgets.dart';
import 'feature_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.appState, required this.initialTab, super.key});

  final AppState appState;
  final String initialTab;

  @override
  Widget build(BuildContext context) {
    final role = appState.role ?? AppRole.customer;
    // Shop partners wait for admin verification before any dashboard access.
    if (role == AppRole.shop &&
        appState.shopVerificationStatus !=
            ShopVerificationStatus.approved) {
      return _ShopVerificationGate(
        status: appState.shopVerificationStatus,
        shopName: appState.shopName,
        appState: appState,
      );
    }
    final index = _tabIndex(role, initialTab);
    final body = switch (role) {
      AppRole.customer when index == 0 => CustomerHome(appState: appState),
      AppRole.shop when index == 0 => ShopDashboard(appState: appState),
      AppRole.customer when index == 1 => FeatureBody(
        appState: appState,
        slug: 'categories',
      ),
      AppRole.customer when index == 2 => FeatureBody(
        appState: appState,
        slug: 'orders',
      ),
      AppRole.customer when index == 3 => FeatureBody(
        appState: appState,
        slug: 'cart',
      ),
      AppRole.customer when index == 4 => FeatureBody(
        appState: appState,
        slug: 'profile',
      ),
      AppRole.shop when index == 1 => FeatureBody(
        appState: appState,
        slug: 'orders',
      ),
      AppRole.shop when index == 2 => FeatureBody(
        appState: appState,
        slug: 'menu',
      ),
      AppRole.shop when index == 3 => FeatureBody(
        appState: appState,
        slug: 'shop-profile',
      ),
      _ => CustomerHome(appState: appState),
    };

    return Scaffold(
      backgroundColor: AppColors.onyx,
      appBar: index == 0
          ? null
          : AppBar(
              backgroundColor: AppColors.onyx,
              foregroundColor: AppColors.ivory,
              title: Row(
                children: [
                  Icon(role.icon, color: role.color, size: 23),
                  const SizedBox(width: 9),
                  Text(role.tabs[index]),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: () => context.push('/screen/notifications'),
                  icon: const Icon(Icons.notifications_none_rounded),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => context.push('/screen/settings'),
                  icon: const Icon(Icons.tune_rounded),
                ),
                const SizedBox(width: 5),
              ],
            ),
      body: AnimatedBuilder(animation: appState, builder: (context, _) => body),
      bottomNavigationBar: AnimatedBuilder(
        animation: appState,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: Motion.standard,
              curve: Motion.emphasized,
              alignment: Alignment.bottomCenter,
              child:
                  role == AppRole.customer &&
                      appState.cartCount > 0 &&
                      index == 0
                  ? _CartBar(
                      count: appState.cartCount,
                      onTap: () => context.push('/screen/cart'),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            NavigationBar(
              backgroundColor: AppColors.obsidian,
              surfaceTintColor: Colors.transparent,
              indicatorColor: AppColors.gold.withValues(alpha: .18),
              labelTextStyle: WidgetStateProperty.resolveWith(
                (states) => TextStyle(
                  fontSize: 11,
                  fontWeight: states.contains(WidgetState.selected)
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: states.contains(WidgetState.selected)
                      ? AppColors.gold
                      : AppColors.muted,
                ),
              ),
              selectedIndex: index,
              onDestinationSelected: (selected) {
                context.go('/app/${role.tabs[selected].toLowerCase()}');
              },
              destinations: List.generate(
                role.tabs.length,
                (item) => NavigationDestination(
                  icon: Icon(role.tabIcons[item], color: AppColors.muted),
                  selectedIcon: Icon(role.tabIcons[item], color: AppColors.gold),
                  label: role.tabs[item],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _tabIndex(AppRole role, String routeTab) {
    final index = role.tabs.indexWhere(
      (tab) => tab.toLowerCase() == routeTab.toLowerCase(),
    );
    return index < 0 ? 0 : index;
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressScale(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 9),
      child: Material(
        color: AppColors.obsidian,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF5C96E), Color(0xFFB08B2E)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.shopping_bag_rounded,
                    color: AppColors.onyx,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 11),
                PopNumber(
                  value: count,
                  child: Text(
                    '$count items in your cart',
                    style: const TextStyle(
                      color: AppColors.ivory,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                const Text(
                  'View cart',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.gold,
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class CustomerHome extends StatelessWidget {
  const CustomerHome({required this.appState, super.key});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final greeting = DateTime.now().hour < 12
        ? 'Good morning'
        : DateTime.now().hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    return Container(
      color: AppColors.canvas,
      child: SafeArea(
        child: RefreshIndicator(
          color: AppColors.gold,
          backgroundColor: AppColors.obsidian,
          onRefresh: () async =>
              Future<void>.delayed(const Duration(milliseconds: 550)),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 11, 20, 24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: .22),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color.alphaBlend(
                                    AppColors.gold.withValues(alpha: .09),
                                    AppColors.obsidian,
                                  ),
                                  AppColors.obsidianSoft,
                                ],
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x52000000),
                                  blurRadius: 20,
                                  spreadRadius: -12,
                                  offset: Offset(0, 12),
                                ),
                              ],
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => context.go('/location-search'),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_rounded,
                                    color: AppColors.gold,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      appState.deliveryLocation?.headerLabel ??
                                          (appState.userAddress?.trim()
                                                  .isNotEmpty ==
                                              true
                                              ? appState.userAddress!.trim()
                                              : 'Set delivery location'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                        color: AppColors.ivory,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 19,
                                    color: AppColors.muted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _CircleAction(
                          icon: Icons.notifications_none_rounded,
                          onTap: () => context.push('/screen/notifications'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _DashboardWelcome(
                      eyebrow: greeting.toUpperCase(),
                      name:
                          appState.userDisplayName ??
                          appState.userEmail?.split('@').first ??
                          'Welcome',
                      color: AppColors.gold,
                      icon: AppRole.customer.icon,
                    ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => context.push('/screen/search'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.gold.withValues(alpha: .2)),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.alphaBlend(
                              AppColors.gold.withValues(alpha: .08),
                              AppColors.obsidian,
                            ),
                            AppColors.obsidianSoft,
                          ],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x4D000000),
                            blurRadius: 18,
                            spreadRadius: -10,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, color: AppColors.gold),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Find strawberries, sourdough…',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.tune_rounded,
                            color: AppColors.gold.withValues(alpha: .9),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 21),
                  if (appState.promoBanners.isEmpty)
                    StaggeredEntrance(
                      index: 1,
                      child: _CustomerHero(
                        onTap: () => context.push('/screen/offers'),
                      ),
                    )
                  else
                    StaggeredEntrance(
                      index: 1,
                      child: SizedBox(
                        height: 146,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: appState.promoBanners.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final banner = appState.promoBanners[index];
                            return PressScale(
                              child: _BannerCard(
                                banner: banner,
                                onTap: () => context.push('/screen/offers'),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const SectionHeading(
                    'Shop by category',
                    titleColor: AppColors.ivory,
                    actionColor: AppColors.gold,
                  ),
                  StaggeredEntrance(
                    index: 2,
                    child: SizedBox(
                      height: 116,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: appState.customerCategories.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return PressScale(
                              scale: .94,
                              child: _CategoryTile(
                                name: 'Food',
                                image: '',
                                icon: Icons.restaurant_rounded,
                                onTap: () => context.push('/screen/shops'),
                              ),
                            );
                          }
                          final category =
                              appState.customerCategories[index - 1];
                          return PressScale(
                            scale: .94,
                            child: _CategoryTile(
                              name: category.name,
                              image: category.image,
                              onTap: () => context.push(
                                '/screen/${category.name.toLowerCase()}',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  SectionHeading(
                    'Food shops',
                    action: 'See all',
                    onAction: () => context.push('/screen/shops'),
                    titleColor: AppColors.ivory,
                    actionColor: AppColors.gold,
                  ),
                  if (appState.foodShops.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'No food shops have registered yet. Check back soon!',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    )
                  else
                    StaggeredEntrance(
                      index: 3,
                      child: SizedBox(
                        height: 218,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: appState.foodShops.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: 13),
                          itemBuilder: (context, index) {
                            final shop = appState.foodShops[index];
                            return PressScale(
                              child: _FoodShopCard(
                                shop: shop,
                                onTap: () => context.push(
                                  '/screen/shop-detail?shop=${Uri.encodeComponent(shop.name)}',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  // Each admin-managed category with its item strip, in the
                  // order the admin arranged: groceries, then meat, fish,
                  // vegetables and so on.
                  for (final (index, category)
                      in appState.customerCategories.indexed) ...[
                    if (appState.marketplace
                        .productsInCategory(category.name)
                        .isNotEmpty) ...[
                      SectionHeading(
                        category.name,
                        action: 'View all',
                        onAction: () => context.push(
                          '/screen/${category.name.toLowerCase()}',
                        ),
                        titleColor: AppColors.ivory,
                        actionColor: AppColors.gold,
                      ),
                      StaggeredEntrance(
                        index: index + 4,
                        child: SizedBox(
                          height: 245,
                          child: Builder(
                            builder: (context) {
                              final items = appState.marketplace
                                  .productsInCategory(category.name);
                              return ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, itemIndex) {
                                  final product = items[itemIndex];
                                  return PressScale(
                                    child: ProductTile(
                                      product: product.toMockProduct(),
                                      onDark: true,
                                      isAvailable: appState.isProductAvailable(
                                        product.name,
                                      ),
                                      onTap: () => context.push(
                                        '/screen/product-detail?product=${Uri.encodeComponent(product.name)}',
                                      ),
                                      onAdd: () {
                                        appState.addCartItem(product.name);
                                        _added(context, product.name);
                                      },
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ],
                  if (appState.specialBanners.isNotEmpty) ...[
                    const SectionHeading(
                    'Today’s specials',
                    titleColor: AppColors.ivory,
                    actionColor: AppColors.gold,
                  ),
                    StaggeredEntrance(
                      index: 5,
                      child: SizedBox(
                        height: 158,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: appState.specialBanners.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final banner = appState.specialBanners[index];
                            return PressScale(
                              child: _SpecialCard(
                                banner: banner,
                                onTap: () {
                                  if (banner.productName.isEmpty) {
                                    context.push('/screen/offers');
                                  } else {
                                    context.push(
                                      '/screen/product-detail?product=${Uri.encodeComponent(banner.productName)}',
                                    );
                                  }
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                  const SectionHeading(
                    'Offers & deals',
                    titleColor: AppColors.ivory,
                    actionColor: AppColors.gold,
                  ),
                  StaggeredEntrance(
                    index: 6,
                    child: _OfferStrip(
                      title: 'A little extra fresh',
                      subtitle: 'Up to 30% off market favourites today',
                      onTap: () => context.push('/screen/offers'),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void _added(BuildContext context, String item) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$item added to your basket'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    onPressed: onTap,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      foregroundColor: AppColors.gold,
      backgroundColor: AppColors.obsidian,
      side: BorderSide(color: AppColors.gold.withValues(alpha: .28)),
    ),
  );
}

class _DashboardWelcome extends StatelessWidget {
  const _DashboardWelcome({
    required this.eyebrow,
    required this.name,
    required this.color,
    required this.icon,
    this.showActions = false,
  });

  final String eyebrow;
  final String name;
  final Color color;
  final IconData icon;
  final bool showActions;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.gold.withValues(alpha: .24)),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.alphaBlend(AppColors.gold.withValues(alpha: .12), AppColors.obsidian),
          AppColors.obsidianSoft,
        ],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x59000000),
          blurRadius: 28,
          spreadRadius: -14,
          offset: Offset(0, 16),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF5C96E), Color(0xFFB08B2E)],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withValues(alpha: .28),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(icon, color: AppColors.onyx, size: 22),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                eyebrow,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.gold,
                  fontSize: 9,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.25,
                  color: AppColors.ivory,
                ),
              ),
            ],
          ),
        ),
        if (showActions) ...[
          const SizedBox(width: 5),
          _WelcomeAction(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            onTap: () => context.push('/screen/notifications'),
          ),
          const SizedBox(width: 3),
          _WelcomeAction(
            icon: Icons.tune_rounded,
            tooltip: 'Settings',
            onTap: () => context.push('/screen/settings'),
          ),
        ],
      ],
    ),
  );
}

class _WelcomeAction extends StatelessWidget {
  const _WelcomeAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    visualDensity: VisualDensity.compact,
    onPressed: onTap,
    icon: Icon(icon, size: 19),
    style: IconButton.styleFrom(
      foregroundColor: AppColors.ivory,
      backgroundColor: AppColors.obsidian,
      side: BorderSide(color: AppColors.gold.withValues(alpha: .2)),
      minimumSize: const Size(36, 36),
      padding: EdgeInsets.zero,
    ),
  );
}

class _CustomerHero extends StatelessWidget {
  const _CustomerHero({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(26),
    child: Container(
      height: 186,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.mint, AppColors.goldPale],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.gold.withValues(alpha: .28)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 34,
            spreadRadius: -18,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: SlowReveal(
              child: AppImage(
                url:
                    'https://images.unsplash.com/photo-1490645935967-10de6ba17061?w=1200',
                height: 176,
                width: double.infinity,
                borderRadius: 0,
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: .56),
                    Colors.transparent,
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),
          ),
          Positioned(
            right: -28,
            top: -28,
            child: Container(
              width: 175,
              height: 175,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white12, width: 25),
              ),
            ),
          ),
          Positioned(
            right: -7,
            bottom: -20,
            child: Icon(
              Icons.eco_rounded,
              color: Colors.white.withValues(alpha: .16),
              size: 145,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 16, 15, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusPill(
                  'THE FRESHER THE BETTER',
                  color: Color(0xFFFFB768),
                ),
                const Spacer(),
                const Text(
                  'Your week,\na little greener.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Explore this week’s picks',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFA75C),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            right: 19,
            bottom: 19,
            child: Transform.rotate(
              angle: -.17,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFA75C),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'UP TO 30% OFF',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}


class _OfferStrip extends StatelessWidget {
  const _OfferStrip({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(22),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gold.withValues(alpha: .28)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(AppColors.gold.withValues(alpha: .16), AppColors.obsidian),
            AppColors.obsidianSoft,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 26,
            spreadRadius: -14,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFFFFD798),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_florist_rounded,
              color: Color(0xFF94601A),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF836B4D),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, size: 18),
        ],
      ),
    ),
  );
}


class ShopDashboard extends StatefulWidget {
  const ShopDashboard({required this.appState, super.key});

  final AppState appState;

  @override
  State<ShopDashboard> createState() => _ShopDashboardState();
}

class _ShopDashboardState extends State<ShopDashboard> {
  /// Publishes a "today's special" banner that customers see on the
  /// dashboard offers section.
  Future<void> _addSpecialBanner(BuildContext context) async {
    final title = TextEditingController();
    final subtitle = TextEditingController();
    final image = TextEditingController();
    final product = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Special banner'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: title,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Banner title',
                    hintText: 'Today’s special · Mango lassi',
                  ),
                  validator: (value) => value?.trim().isEmpty == true
                      ? 'Enter a banner title.'
                      : null,
                ),
                const SizedBox(height: 11),
                TextFormField(
                  controller: subtitle,
                  decoration: const InputDecoration(
                    labelText: 'Offer line (optional)',
                    hintText: '20% off until 9 pm',
                  ),
                ),
                const SizedBox(height: 11),
                TextFormField(
                  controller: image,
                  decoration: const InputDecoration(
                    labelText: 'Image URL',
                    hintText: 'https://…',
                  ),
                  validator: (value) => value?.trim().isEmpty == true
                      ? 'Enter an image URL.'
                      : null,
                ),
                const SizedBox(height: 11),
                TextFormField(
                  controller: product,
                  decoration: const InputDecoration(
                    labelText: 'Linked dish (optional)',
                    hintText: 'Exact dish name from your menu',
                  ),
                ),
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
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Publish banner'),
          ),
        ],
      ),
    );
    if (saved != true || !mounted) return;
    widget.appState.addShopSpecialBanner(
      title: title.text.trim(),
      subtitle: subtitle.text.trim(),
      image: image.text.trim(),
      productName: product.text.trim(),
    );
    final messenger = ScaffoldMessenger.of(this.context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Special banner is live for customers.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final color = AppRole.shop.color;
        final open = widget.appState.shopOpen;
        final catalogFoods = widget.appState.marketplace.foodProducts;
        final availableCount = catalogFoods
            .where((product) => product.available)
            .length;
        final totalFoodCount = catalogFoods.length;
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
                child: _DashboardWelcome(
                  eyebrow: 'SHOP WORKSPACE',
                  name:
                      'Welcome, ${widget.appState.userDisplayName ?? widget.appState.shopName}',
                  color: AppRole.shop.color,
                  icon: AppRole.shop.icon,
                  showActions: true,
                ),
              ),
              StaggeredEntrance(
                index: 0,
                child: _ShopHero(
                  name: widget.appState.shopName,
                  subtitle:
                      '${widget.appState.shopLocation} · ${widget.appState.shopCuisine}',
                  open: open,
                  onStatusChanged: widget.appState.setShopOpen,
                ),
              ),
              const _PartnerSectionHeading(
                title: 'Food menu overview',
                subtitle: 'Manage the dishes listed for your food shop.',
              ),
              StaggeredEntrance(
                index: 1,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      MetricCard(
                        label: 'Menu items',
                        value: '$totalFoodCount',
                        icon: Icons.restaurant_menu_rounded,
                        color: color,
                      ),
                      const SizedBox(width: 11),
                      MetricCard(
                        label: 'Available',
                        value: '$availableCount',
                        icon: Icons.check_circle_outline_rounded,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 11),
                      MetricCard(
                        label: 'Sold out',
                        value: '${totalFoodCount - availableCount}',
                        icon: Icons.remove_circle_outline_rounded,
                        color: AppColors.warning,
                      ),
                    ],
                  ),
                ),
              ),
              const _PartnerSectionHeading(
                title: 'Quick actions',
                subtitle: 'Update your food listings and shop information.',
              ),
              StaggeredEntrance(
                index: 2,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      PressScale(
                        child: _ShopQuickAction(
                          title: 'Food menu',
                          subtitle: 'Add or edit dishes',
                          icon: Icons.restaurant_menu_rounded,
                          color: color,
                          onTap: () => context.push('/screen/menu'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      PressScale(
                        child: _ShopQuickAction(
                          title: 'Availability',
                          subtitle: 'Mark dishes available',
                          icon: Icons.inventory_2_outlined,
                          color: color,
                          onTap: () => context.push('/screen/availability'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      PressScale(
                        child: _ShopQuickAction(
                          title: 'Shop details',
                          subtitle: 'Edit your listing',
                          icon: Icons.storefront_outlined,
                          color: color,
                          onTap: () => context.push('/screen/shop-profile'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      PressScale(
                        child: _ShopQuickAction(
                          title: 'Special banner',
                          subtitle: 'Today’s offers',
                          icon: Icons.campaign_rounded,
                          color: color,
                          onTap: () => _addSpecialBanner(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _PartnerSectionHeading(
                title: 'Your special banners',
                subtitle:
                    'Shown to customers under Today’s specials on the '
                    'dashboard.',
              ),
              for (final banner in widget.appState.specialBanners.where(
                (banner) => banner.shop == widget.appState.shopName,
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Row(
                    children: [
                      Expanded(
                        child: ActionTile(
                          title: banner.title,
                          subtitle: banner.subtitle.isEmpty
                              ? 'Special offer banner'
                              : banner.subtitle,
                          icon: Icons.campaign_rounded,
                          color: color,
                          onTap: () {},
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove ${banner.title}',
                        onPressed: () =>
                            widget.appState.removeShopSpecialBanner(banner),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              _PartnerSectionHeading(
                title: 'Food availability',
                subtitle: 'Changes here apply only to your food menu.',
                action: 'Manage all',
                onAction: () => context.push('/screen/availability'),
              ),
              for (final (index, product) in catalogFoods.indexed)
                StaggeredEntrance(
                  index: index + 3,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _MenuQuickRow(
                      title: product.name,
                      subtitle: '${product.unit} · ₹${product.price}',
                      available: product.available,
                      color: color,
                      onChanged: (value) => widget.appState.marketplace
                          .setProductAvailability(product, value),
                    ),
                  ),
                ),
              const _PartnerSectionHeading(
                title: 'Shop details',
                subtitle: 'Keep your customer-facing information up to date.',
              ),
              StaggeredEntrance(
                index: 4,
                child: PressScale(
                  child: ActionTile(
                    title: 'Edit shop profile',
                    subtitle: 'Shop name, cuisine, location and opening hours',
                    icon: Icons.edit_outlined,
                    color: color,
                    onTap: () => context.push('/screen/shop-profile'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShopHero extends StatelessWidget {
  const _ShopHero({
    required this.name,
    required this.subtitle,
    required this.open,
    required this.onStatusChanged,
  });

  final String name;
  final String subtitle;
  final bool open;
  final ValueChanged<bool> onStatusChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFF3E9E4), Color(0xFFFBEFE7)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(26),
      boxShadow: [
        BoxShadow(
          color: AppRole.shop.color.withValues(alpha: .17),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                color: Color(0xFFE8BD68),
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.toUpperCase(),
                    style: TextStyle(
                      color: Colors.white70,
                      letterSpacing: 1.1,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.star_rounded, color: Color(0xFFE8BD68), size: 17),
            const SizedBox(width: 3),
            const Text(
              '4.8',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 19),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Colors.white.withValues(alpha: .12)),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: Motion.standard,
                curve: Motion.emphasized,
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: open ? const Color(0xFF9BE3A2) : Colors.white54,
                  shape: BoxShape.circle,
                  boxShadow: open
                      ? [
                          BoxShadow(
                            color: const Color(
                              0xFF9BE3A2,
                            ).withValues(alpha: .5),
                            blurRadius: 9,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: Motion.standard,
                      switchInCurve: Motion.curve,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        open ? 'Shop is open' : 'Shop is closed',
                        key: ValueKey(open),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: Motion.standard,
                      switchInCurve: Motion.curve,
                      switchOutCurve: Curves.easeInCubic,
                      child: Text(
                        open
                            ? 'Your food shop is visible to customers'
                            : 'Your food shop is currently unavailable',
                        key: ValueKey(open),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: open,
                activeTrackColor: const Color(0xFFE8BD68),
                onChanged: onStatusChanged,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ShopQuickAction extends StatelessWidget {
  const _ShopQuickAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 148,
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 1,
      shadowColor: color.withValues(alpha: .10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: color.withValues(alpha: .13)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: color),
              ),
              const SizedBox(height: 11),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _MenuQuickRow extends StatelessWidget {
  const _MenuQuickRow({
    required this.title,
    required this.subtitle,
    required this.available,
    required this.color,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool available;
  final Color color;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Motion.standard,
    curve: Motion.emphasized,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(
        color: available
            ? Colors.transparent
            : AppColors.warning.withValues(alpha: .28),
      ),
    ),
    child: Row(
      children: [
        AnimatedContainer(
          duration: Motion.standard,
          curve: Motion.emphasized,
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: available ? AppColors.success : AppColors.warning,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: (available ? AppColors.success : AppColors.warning)
                    .withValues(alpha: .35),
                blurRadius: 6,
                spreadRadius: .5,
              ),
            ],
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
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ),
        Switch(value: available, activeTrackColor: color, onChanged: onChanged),
      ],
    ),
  );
}

/// Eyebrow-style section heading used across the shop partner dashboard.
class _PartnerSectionHeading extends StatelessWidget {
  const _PartnerSectionHeading({
    required this.title,
    required this.subtitle,
    this.action,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 25, bottom: 13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
            if (action != null)
              TextButton(
                onPressed: onAction,
                child: Text(action!, style: const TextStyle(fontSize: 12)),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );
}

/// Admin-uploaded promo banner shown at the top of the customer dashboard.
class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner, required this.onTap});

  final MarketBanner banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: 272,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(url: banner.image, borderRadius: 0),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [
                    Colors.black.withValues(alpha: .72),
                    Colors.black.withValues(alpha: .08),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 15,
              right: 15,
              bottom: 13,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    banner.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  if (banner.subtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        banner.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .82),
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Customer dashboard category tile with the admin-uploaded image.
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.name,
    required this.image,
    required this.onTap,
    this.icon,
  });

  final String name;
  final String image;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasImage = image.isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      AppColors.gold.withValues(alpha: .08),
                      AppColors.obsidian,
                    ),
                    AppColors.obsidianSoft,
                  ],
                ),
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: .26),
                ),
              ),
              child: hasImage
                  ? AppImage(url: image, borderRadius: 0)
                  : Icon(
                      icon ?? Icons.shopping_basket_rounded,
                      color: AppColors.gold,
                      size: 27,
                    ),
            ),
            const SizedBox(height: 7),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.ivory,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Registered food shop card for the customer dashboard strip.
class _FoodShopCard extends StatelessWidget {
  const _FoodShopCard({required this.shop, required this.onTap});

  final MarketShop shop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: 196,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: .24)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              AppColors.gold.withValues(alpha: .06),
              AppColors.obsidian,
            ),
            AppColors.obsidianSoft,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AppImage(
                url: shop.image.isEmpty
                    ? 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=700'
                    : shop.image,
                height: 104,
                width: double.infinity,
                borderRadius: 0,
              ),
              Positioned(
                top: 8,
                right: 8,
                child: StatusPill(
                  shop.open ? 'OPEN' : 'CLOSED',
                  color: shop.open ? AppColors.success : AppColors.error,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.ivory,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  shop.cuisine.isEmpty
                      ? shop.location
                      : '${shop.cuisine} · ${shop.location}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Shop-uploaded special-item banner ("today's special") on the dashboard.
class _SpecialCard extends StatelessWidget {
  const _SpecialCard({required this.banner, required this.onTap});

  final MarketBanner banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: 236,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppImage(url: banner.image, borderRadius: 0),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [
                  Colors.black.withValues(alpha: .74),
                  Colors.black.withValues(alpha: .1),
                ],
              ),
            ),
          ),
          Positioned(
            left: 13,
            right: 13,
            bottom: 11,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (banner.shop.isNotEmpty)
                  Text(
                    banner.shop.toUpperCase(),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .75),
                      
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                Text(
                  banner.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Full-screen hold for shop partners whose listing has not been approved by
/// the admin yet. No dashboard access until verification completes.
class _ShopVerificationGate extends StatelessWidget {
  const _ShopVerificationGate({
    required this.status,
    required this.shopName,
    required this.appState,
  });

  final ShopVerificationStatus status;
  final String shopName;
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final rejected = status == ShopVerificationStatus.rejected;
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: ObsidianBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const BrandMark(size: 72),
                      const SizedBox(height: 24),
                      ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: BrandGradients.gold.createShader,
                        child: Text(
                          rejected
                              ? 'Verification needs another look'
                              : 'Waiting for verification',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        rejected
                            ? 'The $appName team could not verify '
                                '${shopName.isEmpty ? 'your shop' : shopName} '
                                'this time. Register again with the correct '
                                'details, or contact support.'
                            : 'Your shop details are with the $appName team. '
                                'You get full dashboard access as soon as '
                                'verification completes — usually within a '
                                'day.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.ivory.withValues(alpha: .6),
                          fontSize: 13.5,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 26),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: .26),
                          ),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF171C19),
                              AppColors.obsidianSoft,
                            ],
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              rejected
                                  ? Icons.error_outline_rounded
                                  : Icons.hourglass_top_rounded,
                              color: rejected
                                  ? AppColors.error
                                  : AppColors.gold,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                rejected
                                    ? 'Status: rejected — register again'
                                    : 'Status: under review by the admin team',
                                style: const TextStyle(
                                  color: AppColors.ivory,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      OutlinedButton.icon(
                        onPressed: () => appState.signOut(),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Sign out'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ivory,
                          side: BorderSide(
                            color: AppColors.gold.withValues(alpha: .3),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
