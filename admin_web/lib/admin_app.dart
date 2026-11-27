import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:vipsmart_admin/core/app_constants.dart';
import 'package:vipsmart_admin/core/admin_backend.dart';
import 'package:vipsmart_admin/data/marketplace_store.dart';
import 'package:vipsmart_admin/ui/locations_admin.dart';
import 'package:vipsmart_admin/ui/motion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await MarketplaceStore.load();
  await AdminBackend.init(store);
  runApp(VIPsMartAdminApp(store: store));
}

class VIPsMartAdminApp extends StatefulWidget {
  const VIPsMartAdminApp({
    this.store,
    this.allowOfflinePreview = kDebugMode,
    super.key,
  });

  /// Shared marketplace state. Tests may inject an isolated in-memory store.
  final MarketplaceStore? store;
  final bool allowOfflinePreview;

  @override
  State<VIPsMartAdminApp> createState() => _VIPsMartAdminAppState();
}

class _VIPsMartAdminAppState extends State<VIPsMartAdminApp> {
  late final MarketplaceStore _store =
      widget.store ?? MarketplaceStore.inMemory();
  late final GoRouter _router = GoRouter(
    initialLocation: '/admin',
    refreshListenable: AdminBackend.authVersion,
    redirect: (context, state) {
      // The whole console sits behind a verified admin sign-in. Session
      // presence plus the server-side `is_current_admin()` check decides;
      // a stale saved session that is no longer an admin is bounced out.
      final path = state.uri.path;
      if (path == '/login') return null;
      if (!AdminBackend.available) {
        return widget.allowOfflinePreview ? null : '/login';
      }
      return AdminBackend.currentUser != null ? null : '/login';
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/admin'),
      GoRoute(path: '/login', builder: (_, _) => AdminLoginScreen(store: _store)),
      for (final entry in _adminPaths.entries)
        GoRoute(
          path: entry.key,
          builder: (_, _) => AdminShell(
            key: ValueKey(entry.value),
            section: entry.value,
            store: _store,
          ),
        ),
    ],
    errorBuilder: (_, state) => AdminNotFound(path: state.uri.path),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: '$appName Admin',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AdminPageTransitionsBuilder(),
          TargetPlatform.iOS: AdminPageTransitionsBuilder(),
          TargetPlatform.macOS: AdminPageTransitionsBuilder(),
          TargetPlatform.windows: AdminPageTransitionsBuilder(),
          TargetPlatform.linux: AdminPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AdminPageTransitionsBuilder(),
        },
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFB08B2E),
        brightness: Brightness.dark,
        surface: const Color(0xFF15130D),
      ),
      scaffoldBackgroundColor: const Color(0xFF0F0D0A),
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
        headlineLarge: GoogleFonts.poppins(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
        ),
        titleLarge: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          color: const Color(0xFF26352D),
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 12,
          color: const Color(0xFF748078),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF15130D),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFF2C2618)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFF2C2618)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFB08B2E), width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
          backgroundColor: const Color(0xFFB08B2E),
          foregroundColor: const Color(0xFF15130D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF15130D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF2C2618)),
        ),
      ),
    ),
    routerConfig: _router,
  );
}

class AdminNotFound extends StatelessWidget {
  const AdminNotFound({required this.path, super.key});
  final String path;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4F6F3),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 44,
            color: Color(0xFF137A58),
          ),
          const SizedBox(height: 14),
          const Text(
            'Admin page not found',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'No VIPsMart control center page exists at $path.',
            style: const TextStyle(color: Color(0xFF748078)),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => context.go('/admin'),
            child: const Text('Go to dashboard'),
          ),
        ],
      ),
    ),
  );
}

class _AdminSection {
  const _AdminSection(this.label, this.icon, this.group, this.path);

  final String label;
  final IconData icon;
  final String group;
  final String path;
}

/// Only fully working, Supabase-backed sections stay in the sidebar.
const _sections = [
  _AdminSection(
    'Dashboard',
    Icons.space_dashboard_rounded,
    'Overview',
    '/admin',
  ),
  _AdminSection(
    'Orders',
    Icons.receipt_long_rounded,
    'Operations',
    '/admin/orders',
  ),
  _AdminSection(
    'Serviceable locations',
    Icons.location_on_rounded,
    'Operations',
    '/admin/locations',
  ),
  _AdminSection(
    'Categories & products',
    Icons.category_rounded,
    'Marketplace',
    '/admin/catalog/products',
  ),
  _AdminSection(
    'Marketplace categories',
    Icons.grid_view_rounded,
    'Marketplace',
    '/admin/catalog/categories',
  ),
  _AdminSection(
    'Banners & promotions',
    Icons.campaign_rounded,
    'Marketplace',
    '/admin/promotions',
  ),
  _AdminSection(
    'Shop listings',
    Icons.store_mall_directory_rounded,
    'Marketplace',
    '/admin/catalog/shops',
  ),
];

final Map<String, String> _adminPaths = {
  for (final item in _sections) item.path: item.label,
};
final Map<String, String> _adminStatusOverrides = {};
bool _adminMaintenanceMode = false;
bool _adminRequireTwoFactor = true;
int _adminDeliveryFee = 29;
int _adminFreeDeliveryThreshold = 499;
final Map<String, List<_ManagementRow>> _adminAddedRecords = {};
final List<_ManagementRow> _adminActivity = [];

class AdminShell extends StatefulWidget {
  const AdminShell({required this.section, required this.store, super.key});
  final String section;
  final MarketplaceStore store;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late final String _selected = widget.section;
  String _query = '';
  String _statusFilter = 'All statuses';
  String _dateFilter = 'Last 30 days';
  DateTimeRange? _customDateRange;
  int _page = 0;
  bool _sortAscending = true;
  String _notificationTitle = '';
  String _notificationMessage = '';
  String _notificationAudience = 'Customers';
  int _notificationFormVersion = 0;
  late final Set<String> _expandedGroups = {
    'Overview',
    'Operations',
    _sections.firstWhere((section) => section.label == widget.section).group,
  };

  MarketplaceStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    store.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  _AdminSection get _current =>
      _sections.firstWhere((section) => section.label == _selected);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1050;
        final medium = constraints.maxWidth >= 760;
        return Scaffold(
          drawer: wide
              ? null
              : Drawer(width: medium ? 276 : 300, child: _sidebar(context)),
          body: Row(
            children: [
              if (wide) SizedBox(width: 258, child: _sidebar(context)),
              Expanded(
                child: Column(
                  children: [
                    _topBar(context, wide),
                    Expanded(
                      child: _selected == 'Dashboard'
                          ? _dashboard(context, wide)
                          : _selected == 'Serviceable locations'
                          ? LocationsAdminPanel(store: store)
                          : _managementPage(context, wide),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sidebar(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF15130D), Color(0xFF0F0D0A)],
      ),
      border: Border(
        right: BorderSide(color: Color(0xFF2C2618)),
      ),
    ),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(22, 24, 18, 22),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.white12)),
          ),
          child: Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF5C96E), Color(0xFFB08B2E)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFB08B2E).withValues(alpha: .28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.local_mall_rounded,
                  color: Color(0xFF15130D),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appName,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                        letterSpacing: -.3,
                      ),
                    ),
                    Text(
                      'ADMIN CONTROL CENTER',
                      style: TextStyle(
                        color: Color(0xFFB9B09A),
                        fontSize: 9,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Text(
                  'WORKSPACE',
                  style: TextStyle(
                    color: const Color(0xFF82988D).withValues(alpha: .85),
                    letterSpacing: 1.3,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              for (final group in _sections.map((e) => e.group).toSet())
                _navGroup(group),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFF397D62),
                child: Text(
                  'A',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin account',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Super administrator',
                      style: TextStyle(color: Color(0xFF90A39A), fontSize: 9),
                    ),
                  ],
                ),
              ),
              Icon(Icons.more_vert_rounded, color: Color(0xFF90A39A), size: 18),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _navGroup(String group) {
    final items = _sections.where((section) => section.group == group).toList();
    final expanded = _expandedGroups.contains(group);
    final active = items.any((section) => section.label == _selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Material(
            color: active
                ? Colors.white.withValues(alpha: .055)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() {
                if (expanded) {
                  _expandedGroups.remove(group);
                } else {
                  _expandedGroups.add(group);
                }
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        group,
                        style: TextStyle(
                          color: active
                              ? Colors.white
                              : const Color(0xFFA8B8AF),
                          fontSize: 12,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${items.length}',
                      style: const TextStyle(
                        color: Color(0xFF82988D),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: expanded ? .5 : 0,
                      duration: Motion.standard,
                      curve: Motion.emphasized,
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF82988D),
                        size: 17,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (expanded)
          for (final item in items) _navItem(item),
      ],
    );
  }

  Widget _navItem(_AdminSection item) {
    final selected = _selected == item.label;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(
          end: selected ? const Color(0xFF26483A) : Colors.transparent,
        ),
        duration: Motion.standard,
        curve: Motion.emphasized,
        builder: (context, color, child) => Material(
          color: color,
          borderRadius: BorderRadius.circular(11),
          child: child,
        ),
        child: ListTile(
          dense: true,
          minLeadingWidth: 23,
          minVerticalPadding: 8,
          visualDensity: const VisualDensity(vertical: 0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          leading: Icon(
            item.icon,
            color: selected ? const Color(0xFFB9E3C9) : const Color(0xFFAABBB2),
            size: 19,
          ),
          title: Text(
            item.label,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFFD1DBD5),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12,
            ),
          ),
          trailing: item.label == 'Orders'
              ? const _CountBadge('18')
              : item.label == 'Support tickets'
              ? const _CountBadge('4')
              : null,
          onTap: () {
            context.go(item.path);
            if (MediaQuery.sizeOf(context).width < 1050) {
              Navigator.pop(context);
            }
          },
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, bool wide) => Container(
    height: 82,
    padding: const EdgeInsets.symmetric(horizontal: 28),
    decoration: const BoxDecoration(
      color: Color(0xFF15130D),
      border: Border(bottom: BorderSide(color: Color(0xFF2C2618))),
    ),
    child: Row(
      children: [
        if (!wide)
          Builder(
            builder: (context) => IconButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu_rounded),
            ),
          ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedSwitcher(
                duration: Motion.standard,
                switchInCurve: Motion.curve,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .16),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Text(
                  _current.label,
                  key: ValueKey(_current.label),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _selected == 'Dashboard'
                    ? 'Workspace  /  Overview'
                    : '${_current.group}  /  $_selected',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF839087), fontSize: 11),
              ),
            ],
          ),
        ),
        if (wide)
          SizedBox(
            width: 260,
            height: 43,
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search anything…',
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                filled: true,
                fillColor: const Color(0xFFF5F7F4),
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        const SizedBox(width: 10),
        IconButton(
          tooltip: 'Sign out',
          onPressed: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Sign out?'),
                content: const Text(
                  'You will need to sign in again to manage VIPsMart.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            );
            if (confirmed == true) {
              await AdminBackend.signOut();
              if (context.mounted) context.go('/login');
            }
          },
          icon: const Icon(Icons.logout_rounded, size: 20),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => _notice('You’re all caught up.'),
          icon: const Icon(Icons.notifications_none_rounded, size: 21),
        ),
        const SizedBox(width: 8),
        const CircleAvatar(
          radius: 17,
          backgroundColor: Color(0xFFE2F0E7),
          child: Text(
            'A',
            style: TextStyle(
              color: Color(0xFF137A58),
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _dashboard(BuildContext context, bool wide) => SingleChildScrollView(
    padding: EdgeInsets.all(wide ? 28 : 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StaggeredEntrance(index: 0, child: _dashboardWelcome(wide)),
        const SizedBox(height: 22),
        _dashboardSectionHeading(
          'Today at a glance',
          'The key numbers to help you understand how VIPsMart is doing.',
          icon: Icons.insights_rounded,
        ),
        const SizedBox(height: 12),
        _metricGrid(wide),
        const SizedBox(height: 24),
        _dashboardSectionHeading(
          'Orders and sales',
          'Track revenue trends and see which categories customers order most.',
          icon: Icons.query_stats_rounded,
        ),
        const SizedBox(height: 12),
        if (wide)
          StaggeredEntrance(
            index: 4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: _revenueCard()),
                const SizedBox(width: 15),
                Expanded(flex: 4, child: _orderMixCard()),
              ],
            ),
          )
        else ...[
          StaggeredEntrance(index: 4, child: _revenueCard()),
          const SizedBox(height: 15),
          StaggeredEntrance(index: 5, child: _orderMixCard()),
        ],
        const SizedBox(height: 24),
        _dashboardSectionHeading(
          'Order operations',
          'Check recent orders and jump into the work that needs attention.',
          icon: Icons.local_shipping_outlined,
        ),
        const SizedBox(height: 12),
        StaggeredEntrance(index: 6, child: _dashboardQuickActions(context)),
        const SizedBox(height: 14),
        StaggeredEntrance(index: 7, child: _liveOrders(context, wide)),
        const SizedBox(height: 14),
        StaggeredEntrance(index: 8, child: _attentionCard(context)),
      ],
    ),
  );

  Widget _dashboardSectionHeading(
    String title,
    String subtitle, {
    required IconData icon,
  }) => Row(
    children: [
      Container(
        width: 35,
        height: 35,
        decoration: BoxDecoration(
          color: const Color(0xFFE7F2EB),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 18, color: const Color(0xFF237858)),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E3027),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF748078), fontSize: 11),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _dashboardQuickActions(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      _quickAction(
        context,
        label: 'Manage orders',
        icon: Icons.receipt_long_rounded,
        path: '/admin/orders',
      ),
      _quickAction(
        context,
        label: 'Review shops',
        icon: Icons.storefront_rounded,
        path: '/admin/shop-partners',
      ),
      _quickAction(
        context,
        label: 'Delivery team',
        icon: Icons.delivery_dining_rounded,
        path: '/admin/delivery-partners',
      ),
      _quickAction(
        context,
        label: 'View reports',
        icon: Icons.bar_chart_rounded,
        path: '/admin/analytics',
      ),
    ],
  );

  Widget _quickAction(
    BuildContext context, {
    required String label,
    required IconData icon,
    required String path,
  }) => HoverLift(
    child: OutlinedButton.icon(
      onPressed: () => context.go(path),
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF295B43),
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFDCE7DF)),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    ),
  );

  Widget _dashboardWelcome(bool wide) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(wide ? 26 : 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF176B4B), Color(0xFF104B39)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF176B4B).withValues(alpha: .18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showAction = constraints.maxWidth >= 500;
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .13),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'PLATFORM OVERVIEW',
                        style: TextStyle(
                          color: Color(0xFFD8F4E4),
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '$greeting, Administrator',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: wide ? 25 : 21,
                        letterSpacing: -.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'A clear view of orders, partners and your marketplace today.',
                      style: TextStyle(
                        color: Color(0xFFD2E7DA),
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (showAction) ...[
                const SizedBox(width: 16),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      _notice('Report export is not connected yet.'),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Export report'),
                  style: FilledButton.styleFrom(
                    foregroundColor: const Color(0xFF15563D),
                    backgroundColor: Colors.white,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _metricGrid(bool wide) {
    final grossRevenue = store.orders.fold<int>(0, (total, order) {
      final digits = order.amount.replaceAll(RegExp(r'[^0-9]'), '');
      return total + (int.tryParse(digits) ?? 0);
    });
    final activeCustomers = store.orders
        .map((order) => order.customer)
        .where((customer) => customer.isNotEmpty)
        .toSet()
        .length;
    final metrics = [
      (
        'Total orders',
        '${store.orders.length}',
        '${store.orders.where((order) => !order.isClosed).length} active',
        Icons.receipt_long_rounded,
        const Color(0xFF237858),
      ),
      (
        'Gross revenue',
        '₹$grossRevenue',
        'From recorded orders',
        Icons.currency_rupee_rounded,
        const Color(0xFFB78B36),
      ),
      (
        'Active customers',
        '$activeCustomers',
        'Customers with orders',
        Icons.people_alt_rounded,
        const Color(0xFF4B79A7),
      ),
      (
        'Delivery partners',
        '0',
        'No partner records',
        Icons.delivery_dining_rounded,
        const Color(0xFF805BA1),
      ),
      (
        'Platform revenue',
        '₹0',
        'No commission records',
        Icons.trending_up_rounded,
        const Color(0xFF237858),
      ),
      (
        'Pending shop approvals',
        '0',
        'No shop applications',
        Icons.fact_check_outlined,
        const Color(0xFFB47B23),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 850
            ? 3
            : constraints.maxWidth > 520
            ? 2
            : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: metrics.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 132,
          ),
          itemBuilder: (context, index) {
            final metric = metrics[index];
            return StaggeredEntrance(
              index: index,
              step: const Duration(milliseconds: 30),
              child: HoverLift(
                child: _MetricCard(
                  title: metric.$1,
                  value: metric.$2,
                  trend: metric.$3,
                  icon: metric.$4,
                  color: metric.$5,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _revenueCard() => _Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Revenue overview',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '₹${store.orders.fold<int>(0, (total, order) {
                      final digits = order.amount.replaceAll(RegExp(r'[^0-9]'), '');
                      return total + (int.tryParse(digits) ?? 0);
                    })} · Recorded orders',
                    style: TextStyle(color: Color(0xFF7B8880), fontSize: 12),
                  ),
                ],
              ),
            ),
            _smallDropdown('Last 30 days'),
          ],
        ),
        const SizedBox(height: 19),
        Text(
          store.orders.isEmpty
              ? 'Revenue trends will appear after order data is available.'
              : 'Revenue is based on the orders currently in the store.',
          style: const TextStyle(color: Color(0xFF7B8880), fontSize: 12),
        ),
      ],
    ),
  );

  Widget _orderMixCard() {
    final foodCount = store.foodOrders.length;
    final nonFoodCount = store.nonFoodOrders.length;
    final total = store.orders.isEmpty ? 1 : store.orders.length;
    final foodShare = foodCount / total;
    final nonFoodShare = nonFoodCount / total;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Orders by ownership',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          Text(
            '${store.orders.length} orders · shop-managed food and admin-managed non-food',
            style: const TextStyle(color: Color(0xFF7B8880), fontSize: 12),
          ),
          const SizedBox(height: 17),
          _ProgressRow(
            label: 'Food · Shop-managed',
            value: foodShare,
            color: const Color(0xFF237858),
            trailing: '${(foodShare * 100).round()}%',
          ),
          const SizedBox(height: 12),
          _ProgressRow(
            label: 'Non-food · Admin-managed',
            value: nonFoodShare,
            color: const Color(0xFFE9A04B),
            trailing: '${(nonFoodShare * 100).round()}%',
          ),
        ],
      ),
    );
  }

  Widget _liveOrders(BuildContext context, bool wide) => _Panel(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 15, 17, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Live orders',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Recent activity across the platform',
                      style: TextStyle(color: Color(0xFF7B8880), fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.go('/admin/orders'),
                child: const Text('View all orders'),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 980),
            child: DataTable(
              horizontalMargin: 16,
              columnSpacing: 32,
              headingRowColor: const WidgetStatePropertyAll(Color(0xFFF7F9F6)),
              headingTextStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF77837C),
                fontSize: 11,
              ),
              dataTextStyle: const TextStyle(fontSize: 12),
              columns: const [
                DataColumn(label: Text('ORDER ID')),
                DataColumn(label: Text('CUSTOMER')),
                DataColumn(label: Text('SHOP')),
                DataColumn(label: Text('TOTAL')),
                DataColumn(
                  label: Text('STATUS'),
                  columnWidth: FixedColumnWidth(104),
                ),
                DataColumn(label: Text('ACTION')),
              ],
              rows: [
                for (final order in store.orders.take(6))
                  _orderRow(order, context),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  DataRow _orderRow(MarketOrder order, BuildContext context) {
    final status = order.status;
    final color = status == 'Delivered'
        ? const Color(0xFF237858)
        : status == 'Cancelled'
        ? const Color(0xFFD94848)
        : status == 'New'
        ? const Color(0xFFB47B23)
        : const Color(0xFF4776A5);
    return DataRow(
      cells: [
        DataCell(
          Text(order.id, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        DataCell(Text(order.customer)),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(order.shop),
              Text(
                order.ownershipLabel,
                style: const TextStyle(color: Color(0xFF7B8880), fontSize: 9),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            order.amount,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        DataCell(_Pill(status, color: color)),
        DataCell(
          IconButton(
            onPressed: () =>
                _showRecordDetails(_orderManagementRow(order), status),
            icon: const Icon(Icons.more_horiz_rounded, size: 18),
          ),
        ),
      ],
    );
  }

  Widget _attentionCard(BuildContext context) => _Panel(
    child: Row(
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF1DB),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.pending_actions_rounded,
            color: Color(0xFFB47B23),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Items need your attention',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                '${store.orders.where((order) => order.status == 'New').length} new orders need attention',
                style: TextStyle(color: Color(0xFF7B8880), fontSize: 12),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => context.go('/admin/shop-partners'),
          child: const Text('Review queue'),
        ),
      ],
    ),
  );

  String _currentStatus(_ManagementRow row) =>
      (row.orderId != null || row.productId != null)
      ? row.status
      : (_adminStatusOverrides[row.title] ?? row.status);

  Widget _managementPage(BuildContext context, bool wide) {
    final tableRows = _managementRows(_selected)
        .map((row) {
          final detail = _adminStatusOverrides['${row.title}::detail'];
          return detail == null
              ? row
              : _ManagementRow(
                  row.title,
                  row.subtitle,
                  detail,
                  row.status,
                  row.icon,
                  ageInDays: row.ageInDays,
                  productId: row.productId,
                  orderId: row.orderId,
                  food: row.food,
                  ownership: row.ownership,
                );
        })
        .where((row) {
          final queryMatches =
              _query.isEmpty ||
              '${row.title} ${row.subtitle} ${row.detail}'
                  .toLowerCase()
                  .contains(_query.toLowerCase());
          final status = _currentStatus(row);
          final statusMatches =
              _statusFilter == 'All statuses' ||
              status.toLowerCase() == _statusFilter.toLowerCase();
          return queryMatches && statusMatches && _matchesDateFilter(row);
        })
        .toList();
    tableRows.sort(
      (a, b) => _sortAscending
          ? a.title.compareTo(b.title)
          : b.title.compareTo(a.title),
    );
    const pageSize = 8;
    final pageCount = (tableRows.length / pageSize)
        .ceil()
        .clamp(1, 999)
        .toInt();
    _page = _page.clamp(0, pageCount - 1).toInt();
    final pageRows = tableRows.skip(_page * pageSize).take(pageSize).toList();
    return SingleChildScrollView(
      padding: EdgeInsets.all(wide ? 28 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StaggeredEntrance(
            index: 0,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _current.group.toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF34815C),
                          letterSpacing: 1.1,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _selected,
                        style: const TextStyle(
                          color: Color(0xFF1E3027),
                          fontSize: 25,
                          letterSpacing: -.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _description(_selected),
                        style: const TextStyle(
                          color: Color(0xFF748078),
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                if (wide)
                  Padding(
                    padding: const EdgeInsets.only(top: 23, left: 16),
                    child: FilledButton.icon(
                      onPressed: _openCreateDialog,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(_primaryAction(_selected)),
                    ),
                  ),
              ],
            ),
          ),
          if (!wide)
            StaggeredEntrance(
              index: 1,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 13),
                  child: FilledButton.icon(
                    onPressed: _openCreateDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(_primaryAction(_selected)),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 22),
          if (_selected == 'Reports & analytics')
            StaggeredEntrance(index: 2, child: _reportsCard()),
          if (_selected == 'Reports')
            StaggeredEntrance(index: 2, child: _reportsCard()),
          if (_selected == 'Delivery zones & fees')
            StaggeredEntrance(index: 2, child: _zoneSettings()),
          if (_selected == 'Admin roles & settings')
            StaggeredEntrance(index: 2, child: _adminSettings()),
          if (_selected == 'Roles & permissions')
            StaggeredEntrance(index: 2, child: _adminSettings()),
          if (_selected == 'General settings')
            StaggeredEntrance(index: 2, child: _generalSettings()),
          if (_selected == 'Notifications')
            StaggeredEntrance(index: 2, child: _broadcastCard()),
          if (_selected == 'Categories & products' ||
              _selected == 'Marketplace categories')
            StaggeredEntrance(index: 2, child: _categoryChips()),
          if (_selected == 'Marketplace categories')
            StaggeredEntrance(index: 3, child: _storeCategoriesCard()),
          if (_selected == 'Banners & promotions')
            StaggeredEntrance(index: 3, child: _storeBannersCard()),
          if (_selected == 'Shop listings')
            StaggeredEntrance(index: 3, child: _shopVerificationsCard()),
          if (_selected == 'Categories & products')
            StaggeredEntrance(index: 3, child: _catalogOwnershipCard()),
          StaggeredEntrance(index: 4, child: _filters(context)),
          const SizedBox(height: 13),
          StaggeredEntrance(
            index: 5,
            child: _Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Records',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Text(
                          '${tableRows.length} total',
                          style: const TextStyle(
                            color: Color(0xFF748078),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Refresh records',
                          onPressed: () => _notice('Mock data refreshed.'),
                          icon: const Icon(Icons.refresh_rounded, size: 19),
                        ),
                      ],
                    ),
                  ),
                  for (var index = 0; index < pageRows.length; index++)
                    _managementRow(context, pageRows[index], index),
                  if (pageRows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 30,
                            color: Color(0xFF829087),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No matching records',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Try changing your search or status filter.',
                            style: TextStyle(
                              color: Color(0xFF7B8880),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${tableRows.isEmpty ? 0 : _page * pageSize + 1}–${(_page * pageSize + pageRows.length)} of ${tableRows.length}',
                            style: const TextStyle(
                              color: Color(0xFF7B8880),
                              fontSize: 10,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Previous page',
                          onPressed: _page > 0
                              ? () => setState(() => _page--)
                              : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Text(
                          '${_page + 1} / $pageCount',
                          style: const TextStyle(fontSize: 10),
                        ),
                        IconButton(
                          tooltip: 'Next page',
                          onPressed: _page + 1 < pageCount
                              ? () => setState(() => _page++)
                              : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      SizedBox(
        width: 240,
        height: 41,
        child: TextField(
          onChanged: (value) => setState(() {
            _query = value;
            _page = 0;
          }),
          decoration: InputDecoration(
            hintText: 'Search ${_selected.toLowerCase()}',
            prefixIcon: const Icon(Icons.search_rounded, size: 17),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Color(0xFFE4EAE4)),
            ),
          ),
        ),
      ),
      _filterDropdown(
        _statusFilter,
        [
          'All statuses',
          ..._managementRows(_selected).map(_currentStatus).toSet(),
        ],
        (value) => setState(() {
          _statusFilter = value;
          _page = 0;
        }),
      ),
      _filterDropdown(
        _dateFilter,
        ['Today', 'Last 7 days', 'Last 30 days', 'This month', 'Custom range'],
        (value) async {
          if (value == 'Custom range') {
            final range = await showDateRangePicker(
              context: context,
              firstDate: DateTime.now().subtract(const Duration(days: 365)),
              lastDate: DateTime.now(),
            );
            if (range == null || !mounted) return;
            setState(() {
              _customDateRange = range;
              _dateFilter = value;
              _page = 0;
            });
          } else {
            setState(() {
              _dateFilter = value;
              _page = 0;
            });
          }
        },
      ),
      OutlinedButton.icon(
        onPressed: () => setState(() => _sortAscending = !_sortAscending),
        icon: const Icon(Icons.sort_by_alpha_rounded, size: 16),
        label: const Text('Sort'),
      ),
      OutlinedButton.icon(
        onPressed: () => _notice('Report export is not connected yet.'),
        icon: const Icon(Icons.download_rounded, size: 16),
        label: const Text('Export'),
      ),
    ],
  );

  /// Live, store-backed customer categories. Adds and removes here are
  /// visible in the mobile customer dashboard after a reload.
  Widget _storeCategoriesCard() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: _Panel(
      child: AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Customer category tiles',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _addCategoryDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Add category'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Shown on the customer dashboard. Food always browses shops and '
              'is not listed here.',
              style: TextStyle(color: Color(0xFF748078), fontSize: 12),
            ),
            const SizedBox(height: 12),
            for (final category in widget.store.shopCategories)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: _catalogImage(category.image, width: 46, height: 46, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        category.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove ${category.name}',
                      onPressed: () {
                        widget.store.removeCategory(category);
                        _notice('${category.name} removed from the catalog.');
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFD94848),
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

  Future<void> _addCategoryDialog(BuildContext context) async {
    final name = TextEditingController();
    var imageUrl = '';
    var uploading = false;
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Add category'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Category name',
                    hintText: 'Medicines',
                  ),
                  validator: (value) => value?.trim().isEmpty == true
                      ? 'Enter a category name.'
                      : null,
                ),
                const SizedBox(height: 11),
                _ImagePickField(
                  imageUrl: imageUrl,
                  uploading: uploading,
                  label: 'Category image',
                  onPicked: (url) => setDialogState(() => imageUrl = url),
                  onUploading: (value) =>
                      setDialogState(() => uploading = value),
                ),
              ],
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
              child: const Text('Add category'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final added = widget.store.addCategory(
      name: name.text.trim(),
      image: imageUrl,
    );
    _notice(
      added == null
          ? 'A category with that name already exists.'
          : '${added.name} is now live on the customer dashboard.',
    );
  }

  /// Live, store-backed banners. Admin promo banners appear at the top of
  /// the customer dashboard; shop specials appear in the offers section.
  Widget _storeBannersCard() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: _Panel(
      child: AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Dashboard banners',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _addBannerDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Add banner'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Uploaded banners appear on the customer dashboard. Shop '
              'partners add their own special-item banners.',
              style: TextStyle(color: Color(0xFF748078), fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (widget.store.banners.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'No banners uploaded yet.',
                  style: TextStyle(color: Color(0xFF748078)),
                ),
              )
            else
              for (final banner in widget.store.banners)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: _catalogImage(banner.image, width: 74, height: 46, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              banner.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              banner.kind == BannerKind.special
                                  ? 'Shop special${banner.shop.isEmpty ? '' : ' · ${banner.shop}'}'
                                  : 'Admin promo',
                              style: const TextStyle(
                                color: Color(0xFF748078),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove ${banner.title}',
                        onPressed: () {
                          widget.store.removeBanner(banner);
                          _notice('${banner.title} banner removed.');
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFD94848),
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

  Future<void> _addBannerDialog(BuildContext context) async {
    final title = TextEditingController();
    final subtitle = TextEditingController();
    var imageUrl = '';
    var uploading = false;
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Add banner'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: title,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Banner title',
                    hintText: 'Fresh weekend sale',
                  ),
                  validator: (value) => value?.trim().isEmpty == true
                      ? 'Enter a banner title.'
                      : null,
                ),
                const SizedBox(height: 11),
                TextFormField(
                  controller: subtitle,
                  decoration: const InputDecoration(
                    labelText: 'Subtitle (optional)',
                  ),
                ),
                const SizedBox(height: 11),
                _ImagePickField(
                  imageUrl: imageUrl,
                  uploading: uploading,
                  label: 'Banner image',
                  onPicked: (url) => setDialogState(() => imageUrl = url),
                  onUploading: (value) =>
                      setDialogState(() => uploading = value),
                ),
              ],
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
              child: const Text('Add banner'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    widget.store.addBanner(
      title: title.text.trim(),
      subtitle: subtitle.text.trim(),
      image: imageUrl,
      owner: BannerOwner.admin,
      kind: BannerKind.promo,
    );
    _notice('Banner is live on the customer dashboard.');
  }

  /// Live shop-partner verification queue. Approving a shop here unlocks its
  /// dashboard in the mobile app and lists it to customers.
  Widget _shopVerificationsCard() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: _Panel(
      child: AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Shop partner verification',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 4),
            const Text(
              'Approve or reject registered food shops. Rejected shops can '
              'register again from the mobile app.',
              style: TextStyle(color: Color(0xFF748078), fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (widget.store.shops.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  'No shop partners have registered yet.',
                  style: TextStyle(color: Color(0xFF748078)),
                ),
              )
            else
              for (final shop in widget.store.shops)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shop.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              [
                                if (shop.cuisine.isNotEmpty) shop.cuisine,
                                if (shop.location.isNotEmpty) shop.location,
                              ].join(' · '),
                              style: const TextStyle(
                                color: Color(0xFF748078),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Pill(
                        switch (shop.verificationStatus) {
                          ShopVerificationStatus.pending => 'PENDING',
                          ShopVerificationStatus.approved => 'VERIFIED',
                          ShopVerificationStatus.rejected => 'REJECTED',
                        },
                        color: switch (shop.verificationStatus) {
                          ShopVerificationStatus.pending =>
                            const Color(0xFFF4B942),
                          ShopVerificationStatus.approved =>
                            const Color(0xFF15966A),
                          ShopVerificationStatus.rejected =>
                            const Color(0xFFD94848),
                        },
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Approve ${shop.name}',
                        onPressed: shop.isVerified
                            ? null
                            : () {
                                widget.store.setShopVerification(
                                  shop.name,
                                  ShopVerificationStatus.approved,
                                );
                                _notice(
                                  '${shop.name} verified — dashboard access '
                                  'granted.',
                                );
                              },
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          color: Color(0xFF15966A),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Reject ${shop.name}',
                        onPressed: () {
                          widget.store.setShopVerification(
                            shop.name,
                            ShopVerificationStatus.rejected,
                          );
                          _notice(
                            '${shop.name} rejected — the partner must '
                            'register again.',
                          );
                        },
                        icon: const Icon(
                          Icons.block_rounded,
                          color: Color(0xFFD94848),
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

  Widget _catalogOwnershipCard() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: _Panel(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE7F2EB),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.admin_panel_settings_rounded,
              color: Color(0xFF237858),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Admin-managed marketplace catalog',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                SizedBox(height: 3),
                Text(
                  'Manage grocery, vegetables, fruits, eggs, meat and fish products here. Food menus and shop details are managed by shop owners.',
                  style: TextStyle(
                    color: Color(0xFF748078),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  bool _matchesDateFilter(_ManagementRow row) {
    final now = DateTime.now();
    final date = now.subtract(Duration(days: row.ageInDays));
    final range = _customDateRange;
    return switch (_dateFilter) {
      'Today' =>
        date.year == now.year && date.month == now.month && date.day == now.day,
      'Last 7 days' =>
        !date.isBefore(now.subtract(const Duration(days: 6))) &&
            !date.isAfter(now),
      'Last 30 days' =>
        !date.isBefore(now.subtract(const Duration(days: 29))) &&
            !date.isAfter(now),
      'This month' =>
        date.year == now.year && date.month == now.month && !date.isAfter(now),
      'Custom range' when range != null =>
        !DateTime(date.year, date.month, date.day).isBefore(
              DateTime(range.start.year, range.start.month, range.start.day),
            ) &&
            !DateTime(
              date.year,
              date.month,
              date.day,
            ).isAfter(DateTime(range.end.year, range.end.month, range.end.day)),
      _ => true,
    };
  }

  Widget _filterDropdown(
    String value,
    List<String> options,
    ValueChanged<String> onChanged,
  ) => Container(
    height: 41,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE4EAE4)),
      borderRadius: BorderRadius.circular(11),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: value,
        isDense: true,
        items: options
            .map(
              (option) => DropdownMenuItem(
                value: option,
                child: Text(option, style: const TextStyle(fontSize: 10)),
              ),
            )
            .toList(),
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    ),
  );

  Widget _managementRow(BuildContext context, _ManagementRow row, int index) {
    final currentStatus = _currentStatus(row);
    final showReviewActions = {
      'Delivery partners',
      'Shop partners',
      'Customers',
      'Orders',
      'Coupons',
      'Banners & promotions',
      'Payments & payouts',
      'Payouts',
      'Refunds',
      'Reviews & complaints',
      'Complaints',
      'Support tickets',
      'Notifications',
      'Categories & products',
      'Marketplace categories',
      'Shop listings',
    }.contains(_selected);
    final actions = _actionsForRow(currentStatus, row);
    final item = HoverLift(
      lift: .004,
      cursor: SystemMouseCursors.basic,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: _rowColor(index).withValues(alpha: .11),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(row.icon, color: _rowColor(index), size: 20),
            ),
            const SizedBox(width: 11),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    row.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF7B8880),
                      fontSize: 9,
                    ),
                  ),
                  if (row.ownership != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      row.ownership!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: row.food
                            ? const Color(0xFF8A5A2B)
                            : const Color(0xFF237858),
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (row.detail.isNotEmpty && MediaQuery.sizeOf(context).width > 650)
              Expanded(
                flex: 2,
                child: Text(
                  row.detail,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF6D7972),
                  ),
                ),
              ),
            _Pill(currentStatus, color: _statusColor(currentStatus)),
            const SizedBox(width: 8),
            if (showReviewActions)
              PopupMenuButton<String>(
                tooltip: 'Review actions',
                onSelected: (action) {
                  if (action == 'View details') {
                    _showRecordDetails(row, currentStatus);
                  } else if (action == 'Assign delivery partner') {
                    _assignDeliveryPartner(row);
                  } else if (action == 'Update stock') {
                    _updateProductStock(row);
                  } else if (action == 'Edit details') {
                    _editProduct(row);
                  } else if (action == 'Delete product') {
                    _deleteProduct(row);
                  } else {
                    _confirmAndApply(row, action);
                  }
                },
                itemBuilder: (context) => [
                  for (final action in actions)
                    PopupMenuItem(value: action, child: Text(action)),
                ],
                child: const Icon(Icons.more_horiz_rounded, size: 19),
              )
            else
              IconButton(
                tooltip: 'View details',
                onPressed: () => _showRecordDetails(row, currentStatus),
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
              ),
          ],
        ),
      ),
    );
    return Column(
      children: [
        if (index > 0) const Divider(height: 1, indent: 16, endIndent: 16),
        item,
      ],
    );
  }

  List<String> _actionsForRow(
    String status,
    _ManagementRow row,
  ) => switch (_selected) {
    'Delivery partners' || 'Shop partners' || 'Shop listings' => switch (status
        .toLowerCase()) {
      'pending' || 'review' || 'rejected' => [
        'Approve',
        'Reject',
        'Request information',
        'View details',
      ],
      'suspended' => ['Reactivate', 'View details'],
      _ => ['Suspend', 'View details'],
    },
    'Customers' => [
      'Block / unblock',
      if (status.toLowerCase() == 'suspended' ||
          status.toLowerCase() == 'blocked')
        'Reactivate'
      else
        'Suspend',
      'View details',
    ],
    'Orders' =>
      row.food
          // Food orders belong to the shop partner. Admin has read-only visibility
          // plus an override cancel, and can never change food order state.
          ? [
              'View details',
              if (!{'Delivered', 'Cancelled'}.contains(status))
                'Override cancel',
            ]
          : [
              if (status == 'New') 'Accept',
              if (status == 'Accepted') 'Preparing',
              if (status == 'Preparing') 'Ready',
              if ({'Ready', 'Picked up', 'On the way'}.contains(status))
                'Delivered',
              if (!{'Delivered', 'Cancelled'}.contains(status)) 'Cancel',
              if (!{'Delivered', 'Cancelled'}.contains(status))
                'Assign delivery partner',
              'View details',
            ],
    'Complaints' || 'Reviews & complaints' || 'Support tickets' => [
      'Resolve',
      'Mark for review',
      'Escalate',
      'View details',
    ],
    'Payments & payouts' || 'Payouts' || 'Refunds' => [
      'Approve',
      'Reject',
      'Mark paid',
      'Mark for review',
      'View details',
    ],
    'Banners & promotions' ||
    'Coupons' ||
    'Marketplace categories' ||
    'Notifications' => ['Publish', 'Deactivate', 'View details'],
    'Categories & products' => [
      if (status.toLowerCase() == 'active' ||
          status.toLowerCase() == 'published')
        'Mark unavailable'
      else
        'Mark available',
      'Update stock',
      'Edit details',
      'Delete product',
      'View details',
    ],
    _ => ['View details'],
  };

  Widget _reportsCard() => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: _revenueCard(),
  );

  Widget _zoneSettings() => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Delivery configuration',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 13),
          TextFormField(
            initialValue: '$_adminDeliveryFee',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Standard delivery fee (₹)',
            ),
            onChanged: (value) =>
                _adminDeliveryFee = int.tryParse(value) ?? _adminDeliveryFee,
          ),
          const SizedBox(height: 9),
          TextFormField(
            initialValue: '$_adminFreeDeliveryThreshold',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Free delivery threshold (₹)',
            ),
            onChanged: (value) => _adminFreeDeliveryThreshold =
                int.tryParse(value) ?? _adminFreeDeliveryThreshold,
          ),
          const _SettingLine(label: 'Active delivery zones', value: '12 zones'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              setState(
                () => _adminActivity.insert(
                  0,
                  _ManagementRow(
                    'Delivery fees updated',
                    'Administrator · Delivery zones',
                    '₹$_adminDeliveryFee base · ₹$_adminFreeDeliveryThreshold free threshold',
                    'Updated',
                    Icons.map_rounded,
                  ),
                ),
              );
              _notice('Delivery fees saved for this session.');
            },
            child: const Text('Edit zones & fees'),
          ),
        ],
      ),
    ),
  );

  Widget _adminSettings() => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Admin access',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 12),
          const _SettingLine(label: 'Super administrators', value: '2 admins'),
          const _SettingLine(label: 'Operations managers', value: '4 admins'),
          const _SettingLine(label: 'Support agents', value: '8 admins'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _adminRequireTwoFactor,
            onChanged: (value) =>
                setState(() => _adminRequireTwoFactor = value),
            title: const Text('Require two-step verification'),
          ),
        ],
      ),
    ),
  );

  Widget _generalSettings() => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Platform configuration',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 10),
          const _SettingLine(label: 'Platform name', value: 'VIPsMart'),
          const _SettingLine(
            label: 'Currency & locale',
            value: 'INR · English (India)',
          ),
          const _SettingLine(label: 'Tax configuration', value: 'GST · 5%'),
          const _SettingLine(
            label: 'Support contact',
            value: 'support@vipsmart.test',
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _adminMaintenanceMode,
            onChanged: (value) => setState(() => _adminMaintenanceMode = value),
            title: const Text('Maintenance mode'),
          ),
          FilledButton(
            onPressed: () =>
                _notice('Platform settings saved for this session.'),
            child: const Text('Save settings'),
          ),
        ],
      ),
    ),
  );

  Widget _broadcastCard() => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Compose a broadcast',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            key: ValueKey('notification-title-$_notificationFormVersion'),
            onChanged: (value) => setState(() => _notificationTitle = value),
            decoration: const InputDecoration(labelText: 'Notification title'),
          ),
          const SizedBox(height: 9),
          TextField(
            key: ValueKey('notification-message-$_notificationFormVersion'),
            onChanged: (value) => setState(() => _notificationMessage = value),
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Message'),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            children:
                ['Customers', 'Delivery partners', 'Shop partners', 'Everyone']
                    .map(
                      (value) => FilterChip(
                        label: Text(value),
                        selected: value == _notificationAudience,
                        onSelected: (_) =>
                            setState(() => _notificationAudience = value),
                      ),
                    )
                    .toList(),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _previewNotification,
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Preview announcement'),
          ),
        ],
      ),
    ),
  );

  Future<void> _previewNotification() async {
    final title = _notificationTitle.trim();
    final message = _notificationMessage.trim();
    if (title.isEmpty || message.isEmpty) {
      _notice('Add a title and message before previewing.');
      return;
    }
    final publish = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            const SizedBox(height: 12),
            Text(
              'Audience: $_notificationAudience',
              style: const TextStyle(color: Color(0xFF748078)),
            ),
            const SizedBox(height: 8),
            const Text(
              'Preview only. No push, email, or SMS will be sent.',
              style: TextStyle(fontSize: 11, color: Color(0xFF748078)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep draft'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save local preview'),
          ),
        ],
      ),
    );
    if (publish != true || !mounted) return;
    setState(() {
      _adminAddedRecords
          .putIfAbsent('Notifications', () => [])
          .insert(
            0,
            _ManagementRow(
              title,
              'Audience · $_notificationAudience',
              'Saved locally · not sent',
              'Preview',
              Icons.notifications_active_rounded,
            ),
          );
      _adminActivity.insert(
        0,
        _ManagementRow(
          'Announcement preview saved · $title',
          'Administrator · Notifications · $_notificationAudience',
          'Saved locally · not sent',
          'Preview',
          Icons.notifications_active_rounded,
        ),
      );
      _notificationTitle = '';
      _notificationMessage = '';
      _notificationFormVersion++;
    });
    _notice('Announcement preview saved locally; no message was sent.');
  }

  Widget _categoryChips() => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Wrap(
      spacing: 7,
      runSpacing: 7,
      children: ['Groceries', 'Eggs', 'Meat', 'Fish', 'Vegetables', 'Fruits']
          .map(
            (value) => ChoiceChip(
              label: Text(value),
              selected: value == 'Groceries',
              onSelected: (_) => _notice('$value category selected'),
            ),
          )
          .toList(),
    ),
  );

  _ManagementRow _orderManagementRow(MarketOrder order) => _ManagementRow(
    order.id,
    '${order.customer} · ${order.shop}',
    '${order.amount} · ${order.time}',
    order.status,
    Icons.receipt_long_rounded,
    orderId: order.id,
    food: order.food,
    ownership: order.ownershipLabel,
  );

  IconData _productIcon(String category) => switch (category) {
    'Vegetables' => Icons.eco_rounded,
    'Fruits' => Icons.apple_rounded,
    'Eggs' => Icons.egg_alt_rounded,
    'Meat' => Icons.kebab_dining_rounded,
    'Fish' => Icons.set_meal_rounded,
    _ => Icons.shopping_basket_rounded,
  };

  List<_ManagementRow> _managementRows(String section) {
    final rows = switch (section) {
      'Orders' => [
        for (final order in store.orders) _orderManagementRow(order),
      ],
      'Categories & products' => [
        for (final product in store.nonFoodProducts)
          _ManagementRow(
            product.name,
            '${product.category} ? ${product.isAdminManaged ? 'Admin-managed' : 'Shop-managed'}',
            '?${product.price} / ${product.unit} ? Stock ${product.stock}',
            product.available ? 'Active' : 'Inactive',
            _productIcon(product.category),
            productId: product.id,
            ownership: 'Non-food ? Admin-managed',
          ),
      ],
      'Audit activity' => List<_ManagementRow>.of(_adminActivity),
      _ => <_ManagementRow>[],
    };
    rows.addAll(_adminAddedRecords[section] ?? const <_ManagementRow>[]);
    return rows;
  }

  Widget _smallDropdown(String value) => SizedBox(
    height: 36,
    child: PopupMenuButton<String>(
      tooltip: 'Select date range',
      initialValue: _dateFilter,
      onSelected: (range) => setState(() {
        _dateFilter = range;
        _customDateRange = null;
      }),
      itemBuilder: (context) => [
        for (final range in [
          'Today',
          'Last 7 days',
          'Last 30 days',
          'This month',
        ])
          PopupMenuItem(value: range, child: Text(range)),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE4EAE4)),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _dateFilter.isEmpty ? value : _dateFilter,
              style: const TextStyle(fontSize: 10, color: Colors.black87),
            ),
            const SizedBox(width: 5),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
          ],
        ),
      ),
    ),
  );

  String _description(String section) => switch (section) {
    'Customers' =>
      'A clear view of customer accounts, activity and order history.',
    'Delivery partners' =>
      'Review partner applications, documents and account status.',
    'Shop partners' =>
      'Approve food shops, verify licences and manage shop access.',
    'Orders' =>
      'Monitor order status and assign or reassign a delivery partner.',
    'Categories & products' =>
      'Manage non-food marketplace listings and availability for groceries, produce, meat, fish and eggs.',
    'Delivery zones & fees' =>
      'Configure service areas, delivery fees and order thresholds.',
    'Payments & payouts' =>
      'Review settlements, partner payouts and customer refunds.',
    'Reviews & complaints' =>
      'Keep an eye on customer feedback and resolve complaints.',
    'Support tickets' =>
      'Track and assign incoming customer and partner support.',
    'Reports & analytics' =>
      'Explore trends across operations, revenue and customer growth.',
    _ => 'Manage platform-wide ${section.toLowerCase()} and settings.',
  };

  String _primaryAction(String section) => switch (section) {
    'Customers' => 'Add customer',
    'Delivery partners' => 'Invite partner',
    'Shop partners' => 'Add food shop',
    'Orders' => 'Create order',
    'Categories & products' => 'Add product',
    'Banners & promotions' => 'Create promotion',
    'Coupons' => 'Create coupon',
    'Support tickets' => 'New ticket',
    _ => 'Add new',
  };

  Color _rowColor(int index) => [
    const Color(0xFF237858),
    const Color(0xFF4B79A7),
    const Color(0xFFB78B36),
  ][index % 3];

  Color _statusColor(String status) => switch (status.toLowerCase()) {
    'active' ||
    'approved' ||
    'delivered' ||
    'paid' ||
    'resolved' ||
    'sent' ||
    'ready' => const Color(0xFF237858),
    'pending' ||
    'review' ||
    'new' ||
    'scheduled' ||
    'open' => const Color(0xFFB47B23),
    'on the way' ||
    'accepted' ||
    'processing' ||
    'preparing' => const Color(0xFF4776A5),
    _ => const Color(0xFF737F77),
  };

  Future<void> _showRecordDetails(
    _ManagementRow row,
    String currentStatus,
  ) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(row.title),
      content: SizedBox(
        width: MediaQuery.sizeOf(dialogContext).width < 500
            ? MediaQuery.sizeOf(dialogContext).width - 72
            : 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(row.subtitle),
            const SizedBox(height: 14),
            _SettingLine(label: 'Reference / activity', value: row.detail),
            _SettingLine(label: 'Current status', value: currentStatus),
            if (_selected == 'Orders') ...[
              const Divider(height: 22),
              Builder(
                builder: (context) {
                  final order = store.orderById(row.orderId);
                  if (order == null) {
                    return const Text(
                      'Order details are not available for this record.',
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SettingLine(
                        label: 'Ownership',
                        value: order.food
                            ? '${order.ownershipLabel} · read-only for admin'
                            : order.ownershipLabel,
                      ),
                      const _SettingLine(
                        label: 'Payment status',
                        value: 'Not recorded',
                      ),
                      _SettingLine(
                        label: 'Delivery partner',
                        value: order.partner ?? 'Not assigned yet',
                      ),
                      _SettingLine(
                        label: 'Items',
                        value: order.items.isEmpty
                            ? 'No items recorded'
                            : order.items.join(', '),
                      ),
                      _SettingLine(label: 'Order total', value: order.amount),
                      _SettingLine(
                        label: 'Latest update',
                        value: order.timeline.isEmpty
                            ? order.status
                            : '${order.timeline.last.label} · ${order.timeline.last.actor} · ${order.timeline.last.at}',
                      ),
                    ],
                  );
                },
              ),
            ],
            if (_selected == 'Categories & products' && row.productId != null)
              Builder(
                builder: (context) {
                  final product = store.findById(row.productId);
                  if (product == null) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Divider(height: 22),
                      const _SettingLine(
                        label: 'Ownership',
                        value: 'Non-food · Admin-managed',
                      ),
                      _SettingLine(label: 'Category', value: product.category),
                      _SettingLine(
                        label: 'Price',
                        value: '₹${product.price} / ${product.unit}',
                      ),
                      _SettingLine(
                        label: 'Stock',
                        value: '${product.stock} units',
                      ),
                      _SettingLine(
                        label: 'Availability',
                        value: product.available ? 'Available' : 'Unavailable',
                      ),
                    ],
                  );
                },
              ),
            if (_selected == 'Customers') ...[
              const Divider(height: 22),
              const Text('Customer profiles are not connected.'),
            ],
            if (_selected == 'Delivery partners') ...[
              const Divider(height: 22),
              const Text('Delivery partner profiles are not connected.'),
            ],
            if (_selected == 'Shop partners' ||
                _selected == 'Shop listings') ...[
              const Divider(height: 22),
              const Text('Shop partner profiles are not connected.'),
              const _SettingLine(
                label: 'Menu',
                value: '6 active dishes · 1 unavailable',
              ),
            ],
            if (_selected == 'Support tickets') ...[
              const Divider(height: 22),
              const Text(
                'Conversation',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Customer: Could you check the refund status for my order?',
              ),
              const SizedBox(height: 6),
              const Text(
                'Support: We are reviewing the payment and will update you shortly.',
              ),
              const SizedBox(height: 12),
              const _SettingLine(
                label: 'Internal note',
                value: 'Payment provider response pending',
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> _assignDeliveryPartner(_ManagementRow row) async {
    if (row.food) {
      _notice('Food orders are shop-managed. Admin cannot assign a partner.');
      return;
    }
    _notice('Delivery partner accounts are not connected.');
  }

  Future<void> _confirmAndApply(_ManagementRow row, String action) async {
    final reasonController = TextEditingController();
    final needsReason = action == 'Reject' || action == 'Suspend';
    final reasonFormKey = GlobalKey<FormState>();
    final order = store.orderById(row.orderId);
    final product = store.findById(row.productId);
    final isOverrideCancel = action == 'Override cancel';
    final guidance = order != null && order.food
        ? 'Food orders are owned by the shop partner. As admin you can only '
              'override-cancel this order; the shop manages acceptance, '
              'preparation and fulfilment.'
        : product != null
        ? 'This updates the admin-managed ${product.category.toLowerCase()} '
              'listing and syncs instantly with the customer app.'
        : 'This updates the record for ${row.title}.';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isOverrideCancel
              ? 'Override-cancel ${row.title}?'
              : '$action ${row.title}?',
        ),
        content: Form(
          key: reasonFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(guidance),
              if (needsReason || isOverrideCancel) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: isOverrideCancel
                        ? 'Override reason'
                        : '$action reason',
                    hintText: 'Add an internal note',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'A reason is required.'
                      : null,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep as is'),
          ),
          FilledButton(
            onPressed: () {
              if (!needsReason && !isOverrideCancel ||
                  reasonFormKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: Text(isOverrideCancel ? 'Override cancel' : action),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true || !mounted) return;

    if (order != null) {
      if (order.food && !isOverrideCancel) {
        _notice(
          'Food orders are shop-managed. Admin can only override-cancel them.',
        );
        return;
      }
      if (order.isClosed) {
        _notice('${order.id} is already closed.');
        return;
      }
      final nextStatus = switch (action) {
        'Accept' => 'Accepted',
        'Preparing' => 'Preparing',
        'Ready' => 'Ready',
        'Delivered' => 'Delivered',
        _ => order.status,
      };
      if (isOverrideCancel || action == 'Cancel') {
        store.cancelOrder(
          order.id,
          actor: isOverrideCancel
              ? 'Administrator · override'
              : 'Administrator',
          reason: reason.isEmpty ? 'Cancelled by admin' : reason,
        );
      } else if (action == 'Accept') {
        store.acceptOrder(order.id, actor: 'Administrator');
      } else if (nextStatus != order.status) {
        store.setStatus(order.id, nextStatus, actor: 'Administrator');
      }
      setState(() {
        _adminActivity.insert(
          0,
          _ManagementRow(
            '${isOverrideCancel ? 'Override-cancelled' : action} · ${row.title}',
            'Administrator · $_selected${reason.isEmpty ? '' : ' · $reason'}',
            'Just now',
            store.orderById(order.id)?.status ?? row.status,
            Icons.history_rounded,
          ),
        );
      });
      _notice(
        '${row.title} ${isOverrideCancel ? 'override-cancelled' : 'updated to ${store.orderById(order.id)?.status}'}.',
      );
      return;
    }

    if (product != null) {
      if (action == 'Mark available' || action == 'Mark unavailable') {
        final available = action == 'Mark available';
        store.updateProduct(
          product,
          available: available,
          stock: available && product.stock == 0 ? 1 : null,
        );
        setState(() {
          _adminActivity.insert(
            0,
            _ManagementRow(
              '${available ? 'Availability on' : 'Availability off'} · ${product.name}',
              'Administrator · Categories & products · Admin-managed',
              available ? 'Available in customer app' : 'Shown as SOLD OUT',
              available ? 'Active' : 'Inactive',
              Icons.inventory_2_rounded,
            ),
          );
        });
        _notice(
          '${product.name} is now ${available ? 'available' : 'unavailable'}.',
        );
        return;
      }
    }

    final status = switch (action) {
      'Approve' => 'Approved',
      'Accept' => 'Accepted',
      'Reject' => 'Rejected',
      'Request information' => 'Information requested',
      'Suspend' => 'Suspended',
      'Reactivate' => 'Active',
      'Resolve' => 'Resolved',
      'Mark for review' => 'Review',
      'Preparing' => 'Preparing',
      'Ready' => 'Ready',
      'Delivered' => 'Delivered',
      'Cancel' => 'Cancelled',
      'Publish' => 'Published',
      'Mark paid' => 'Paid',
      'Deactivate' => 'Inactive',
      'Mark unavailable' => 'Inactive',
      'Mark available' => 'Active',
      'Escalate' => 'Escalated',
      'Block / unblock' =>
        _adminStatusOverrides[row.title] == 'Blocked' ? 'Active' : 'Blocked',
      _ => action,
    };
    setState(() {
      _adminStatusOverrides[row.title] = status;
      _adminActivity.insert(
        0,
        _ManagementRow(
          '$action · ${row.title}',
          'Administrator · $_selected${reason.isEmpty ? '' : ' · $reason'}',
          'Just now',
          status,
          Icons.history_rounded,
        ),
      );
    });
    _notice('${row.title} updated to $status.');
  }

  Future<void> _openCreateDialog() async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final summary = TextEditingController();
    final detail = TextEditingController();
    final price = TextEditingController();
    final stock = TextEditingController();
    var category = 'Groceries';
    var unit = 'each';
    var productImage = '';
    var uploadingImage = false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(_primaryAction(_selected)),
          content: SizedBox(
            width: MediaQuery.sizeOf(dialogContext).width < 500
                ? MediaQuery.sizeOf(dialogContext).width - 72
                : 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Name or title',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'A name is required.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: summary,
                    decoration: const InputDecoration(
                      labelText: 'Description or summary',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Add a short description.'
                        : null,
                  ),
                  if (_selected == 'Categories & products') ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items:
                          const [
                                'Groceries',
                                'Vegetables',
                                'Fruits',
                                'Eggs',
                                'Meat',
                                'Fish',
                              ]
                              .map(
                                (v) =>
                                    DropdownMenuItem(value: v, child: Text(v)),
                              )
                              .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => category = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    _ImagePickField(
                      imageUrl: productImage,
                      uploading: uploadingImage,
                      label: 'Product photo',
                      onPicked: (url) =>
                          setDialogState(() => productImage = url),
                      onUploading: (value) =>
                          setDialogState(() => uploadingImage = value),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: price,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Price (₹)',
                            ),
                            validator: (v) => int.tryParse(v ?? '') == null
                                ? 'Enter a price.'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: stock,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Stock quantity',
                            ),
                            validator: (v) => int.tryParse(v ?? '') == null
                                ? 'Enter stock.'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: unit,
                      decoration: const InputDecoration(labelText: 'Unit'),
                      items:
                          const [
                                'each',
                                '250 g',
                                '500 g',
                                '1 kg',
                                'pack',
                                'box',
                              ]
                              .map(
                                (v) =>
                                    DropdownMenuItem(value: v, child: Text(v)),
                              )
                              .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => unit = v);
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: detail,
                    decoration: const InputDecoration(
                      labelText: 'Reference or amount (optional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(
                _selected == 'Categories & products'
                    ? 'Add product'
                    : 'Create record',
              ),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      final title = name.text.trim();
      if (_selected == 'Categories & products') {
        store.addProduct(
          name: title,
          category: category,
          price: int.parse(price.text.trim()),
          unit: unit,
          owner: ProductOwner.admin,
          stock: int.parse(stock.text.trim()),
          description: summary.text.trim().isEmpty
              ? category
              : summary.text.trim(),
          tag: 'Admin listed',
          image: productImage,
        );
        setState(() {
          _adminActivity.insert(
            0,
            _ManagementRow(
              'Created $title',
              'Administrator · Categories & products · Admin-managed',
              '₹${price.text.trim()} / $unit · Stock ${stock.text.trim()}',
              'Active',
              Icons.add_task_rounded,
            ),
          );
        });
        _notice('$title was added to the shared catalog.');
      } else {
        setState(() {
          _adminAddedRecords
              .putIfAbsent(_selected, () => [])
              .insert(
                0,
                _ManagementRow(
                  title,
                  summary.text.trim(),
                  detail.text.trim().isEmpty
                      ? 'Created just now'
                      : detail.text.trim(),
                  'Active',
                  _current.icon,
                ),
              );
          _adminActivity.insert(
            0,
            _ManagementRow(
              'Created $title',
              'Administrator · $_selected',
              'Just now',
              'Active',
              Icons.add_task_rounded,
            ),
          );
        });
        _notice('$title was added to this session.');
      }
    }
    name.dispose();
    summary.dispose();
    detail.dispose();
    price.dispose();
    stock.dispose();
  }

  Future<void> _updateProductStock(_ManagementRow row) async {
    final product = store.findById(row.productId);
    final controller = TextEditingController(
      text:
          '${product?.stock ?? RegExp(r'Stock\s+(\d+)').firstMatch(row.detail)?.group(1) ?? '0'}',
    );
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update ${row.title} stock'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Available quantity'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save stock'),
          ),
        ],
      ),
    );
    controller.dispose();
    final quantity = int.tryParse(value ?? '');
    if (quantity == null || !mounted) return;
    if (product != null) {
      store.updateProduct(
        product,
        stock: quantity,
        available: quantity > 0 ? true : product.available,
      );
      setState(() {
        _adminActivity.insert(
          0,
          _ManagementRow(
            'Stock updated · ${product.name}',
            'Administrator · Categories & products · Admin-managed',
            'Stock $quantity',
            'Updated',
            Icons.inventory_2_rounded,
          ),
        );
      });
      _notice('${product.name} stock updated to $quantity.');
      return;
    }
    final updated = _ManagementRow(
      row.title,
      row.subtitle,
      row.detail.replaceFirst(RegExp(r'Stock\s+\d+'), 'Stock $quantity'),
      row.status,
      row.icon,
      ageInDays: row.ageInDays,
    );
    setState(() {
      final rows = _adminAddedRecords['Categories & products'];
      if (rows != null) {
        final index = rows.indexWhere((item) => item.title == row.title);
        if (index >= 0) rows[index] = updated;
      }
      _adminStatusOverrides['${row.title}::detail'] = updated.detail;
      _adminActivity.insert(
        0,
        _ManagementRow(
          'Stock updated · ${row.title}',
          'Administrator · Categories & products',
          'Stock $quantity',
          'Updated',
          Icons.inventory_2_rounded,
        ),
      );
    });
    _notice('${row.title} stock updated to $quantity.');
  }

  Future<void> _editProduct(_ManagementRow row) async {
    final product = store.findById(row.productId);
    if (product == null) {
      _notice('This product is no longer in the catalog.');
      return;
    }
    final priceController = TextEditingController(text: '${product.price}');
    final stockController = TextEditingController(text: '${product.stock}');
    final unitController = TextEditingController(text: product.unit);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit ${product.name}'),
        content: SizedBox(
          width: MediaQuery.sizeOf(dialogContext).width < 500
              ? MediaQuery.sizeOf(dialogContext).width - 72
              : 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Price (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: unitController,
                decoration: const InputDecoration(labelText: 'Unit'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: stockController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Stock'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save changes'),
          ),
        ],
      ),
    );
    final price = int.tryParse(priceController.text.trim());
    final stock = int.tryParse(stockController.text.trim());
    final unit = unitController.text.trim();
    priceController.dispose();
    stockController.dispose();
    unitController.dispose();
    if (saved != true || !mounted) return;
    if (price == null || stock == null || unit.isEmpty) {
      _notice('Enter a valid price, stock and unit.');
      return;
    }
    store.updateProduct(product, price: price, stock: stock, unit: unit);
    setState(() {
      _adminActivity.insert(
        0,
        _ManagementRow(
          'Product updated · ${product.name}',
          'Administrator · Categories & products · Admin-managed',
          '₹$price / $unit · Stock $stock',
          'Updated',
          Icons.edit_rounded,
        ),
      );
    });
    _notice('${product.name} updated in the shared catalog.');
  }

  Future<void> _deleteProduct(_ManagementRow row) async {
    final product = store.findById(row.productId);
    if (product == null) {
      _notice('This product is no longer in the catalog.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${product.name}?'),
        content: const Text(
          'This removes the admin-managed listing from the customer catalog. '
          'Existing orders keep their history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete product'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    store.removeProduct(product);
    setState(() {
      _adminActivity.insert(
        0,
        _ManagementRow(
          'Product deleted · ${product.name}',
          'Administrator · Categories & products · Admin-managed',
          product.category,
          'Deleted',
          Icons.delete_rounded,
        ),
      );
    });
    _notice('${product.name} was removed from the catalog.');
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }
}

class _ManagementRow {
  const _ManagementRow(
    this.title,
    this.subtitle,
    this.detail,
    this.status,
    this.icon, {
    this.ageInDays = 0,
    this.productId,
    this.orderId,
    this.food = false,
    this.ownership,
  });

  final String title;
  final String subtitle;
  final String detail;
  final String status;
  final IconData icon;
  final int ageInDays;
  final String? productId;
  final String? orderId;
  final bool food;
  final String? ownership;
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(17)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE4EAE5)),
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF173B2D).withValues(alpha: .035),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.trend,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String trend;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => _Panel(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF6F7D74),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              AnimatedValueText(
                value: value,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                ),
              ),
              Text(
                trend,
                style: const TextStyle(
                  color: Color(0xFF237858),
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.label,
    required this.value,
    required this.color,
    required this.trailing,
  });

  final String label;
  final double value;
  final Color color;
  final String trailing;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF56625B), fontSize: 10),
            ),
          ),
          AnimatedValueText(
            value: trailing,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 10),
          ),
        ],
      ),
      const SizedBox(height: 6),
      AnimatedProgressBar(value: value, color: color, height: 6),
    ],
  );
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, {required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Motion.standard,
    curve: Motion.emphasized,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(20),
    ),
    child: AnimatedDefaultTextStyle(
      duration: Motion.standard,
      curve: Motion.emphasized,
      style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800),
      child: Text(label),
    ),
  );
}

class _CountBadge extends StatelessWidget {
  const _CountBadge(this.value);

  final String value;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 380),
    curve: Motion.curve,
    builder: (context, grow, child) =>
        Transform.scale(scale: .7 + .3 * grow, child: child),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFB47B23),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 8,
        ),
      ),
    ),
  );
}

class _SettingLine extends StatelessWidget {
  const _SettingLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF78847C), fontSize: 11),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          ),
        ),
      ],
    ),
  );
}

/// Image upload field used by the banner, category and product dialogs.
///
/// Replaces the old "paste an image URL" field with a real upload: pick a
/// file, it goes to Supabase Storage and the public URL is stored.
class _ImagePickField extends StatelessWidget {
  const _ImagePickField({
    required this.imageUrl,
    required this.uploading,
    required this.label,
    required this.onPicked,
    required this.onUploading,
  });

  final String imageUrl;
  final bool uploading;
  final String label;
  final ValueChanged<String> onPicked;
  final ValueChanged<bool> onUploading;

  Future<void> _pick() async {
    onUploading(true);
    final url = await AdminBackend.pickAndUploadImage(folder: 'catalog');
    onUploading(false);
    if (url != null) onPicked(url);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Container(
              width: 64,
              height: 64,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F3E7),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFFE4EAE4)),
              ),
              child: imageUrl.isEmpty
                  ? const Icon(
                      Icons.image_outlined,
                      color: Color(0xFF137A58),
                    )
                  : _catalogImage(imageUrl, width: 64, height: 64),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: uploading ? null : _pick,
                    icon: uploading
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_rounded, size: 17),
                    label: Text(
                      imageUrl.isEmpty ? 'Upload image' : 'Replace image',
                    ),
                  ),
                  if (imageUrl.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    const Text(
                      'Uploaded ✓',
                      style: TextStyle(
                        color: Color(0xFF237858),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Renders a catalog image from either an http(s) URL or a base64 data URI
/// (`data:image/<ext>;base64,...`). Falls back to a placeholder on error so a
/// missing Supabase connection never breaks the UI.
Widget _catalogImage(String url,
    {double? width, double? height, BoxFit fit = BoxFit.cover}) {
  if (url.startsWith('data:')) {
    try {
      return Image.memory(
        base64Decode(url.split(',').last),
        width: width,
        height: height,
        fit: fit,
      );
    } catch (_) {
      return _imagePlaceholder(width: width, height: height);
    }
  }
  return Image.network(
    url,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (_, _, _) => _imagePlaceholder(width: width, height: height),
  );
}

Widget _imagePlaceholder({double? width, double? height}) => Container(
  width: width,
  height: height,
  color: const Color(0xFFE8F3E7),
  child: const Center(
    child: Icon(Icons.image_outlined, color: Color(0xFF137A58)),
  ),
);
