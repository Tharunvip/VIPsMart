import 'package:go_router/go_router.dart';

import 'app_constants.dart';
import '../features/auth_role/auth_screens.dart';
import '../features/dashboard/app_shell.dart';
import '../features/dashboard/feature_screen.dart';
import '../features/location/location_screens.dart';
import 'app_state.dart';

GoRouter createAppRouter(AppState appState) => GoRouter(
  initialLocation: '/splash',
  refreshListenable: appState,
  redirect: (context, state) {
    final path = state.uri.path;
    final isRoleFlow = path == '/role' || path == '/register';
    final isProtected = path.startsWith('/app') || path.startsWith('/screen');
    final isLocationFlow =
        path == '/location' ||
        path.startsWith('/location-') ||
        path == '/addresses' ||
        path == '/unavailable';
    if (path == '/login') {
      if (appState.role == null && appState.pendingRole == null) {
        return '/role';
      }
      if (appState.isAuthenticated) return '/app/home';
      return null;
    }
    // Role selection and registration stay reachable while signed out so a
    // stale saved role (e.g. from an earlier demo install) never dead-ends
    // the entry flow on the login screen.
    if (appState.role != null &&
        isRoleFlow &&
        appState.isAuthenticated &&
        appState.pendingRole == null) {
      return '/app/home';
    }
    if (appState.role == null && (isProtected || isLocationFlow)) {
      return appState.pendingRole == null ? '/role' : '/register';
    }
    if (appState.role != null && !appState.isAuthenticated && isProtected) {
      return '/login';
    }
    // Signed-in customers must pick a delivery location before entering the
    // app; the location flow itself stays open once authenticated.
    if (appState.role == AppRole.customer &&
        appState.isAuthenticated &&
        isProtected &&
        !appState.hasDeliveryLocation) {
      return '/location';
    }
    if (path.startsWith('/screen/') && appState.role != null) {
      final slug = state.pathParameters['slug'] ?? '';
      if (!_screenIsAllowed(appState.role!, slug)) return '/app/home';
    }
    if (path == '/register' && appState.pendingRole == null) return '/role';
    return null;
  },
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => SplashScreen(appState: appState),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => OnboardingScreen(appState: appState),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => LoginScreen(appState: appState),
    ),
    GoRoute(
      path: '/role',
      builder: (context, state) => RoleSelectionScreen(appState: appState),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => RegistrationWizard(appState: appState),
    ),
    ...locationRoutes(appState),
    GoRoute(
      path: '/app/:tab',
      builder: (context, state) => AppShell(
        appState: appState,
        initialTab: state.pathParameters['tab'] ?? 'home',
      ),
    ),
    GoRoute(
      path: '/screen/:slug',
      builder: (context, state) => FeatureScreen(
        appState: appState,
        slug: state.pathParameters['slug'] ?? 'settings',
        productName: state.uri.queryParameters['product'],
        shopName: state.uri.queryParameters['shop'],
      ),
    ),
  ],
);

bool _screenIsAllowed(AppRole role, String slug) {
  const common = {'settings', 'profile', 'notifications', 'help', 'support'};
  if (common.contains(slug)) return true;

  // Customers may open any screen slug: category tiles are admin-managed, so
  // the allowed set is dynamic. Unknown slugs fall back to a friendly list.
  if (role == AppRole.customer) return true;

  return switch (role) {
    // Customers may open any slug: category tiles are admin-managed, so the
    // allowed set is dynamic. Unknown slugs fall back to a friendly list.
    AppRole.customer => true,
    AppRole.shop => {
      'orders',
      'menu',
      'add-item',
      'availability',
      'shop-profile',
    }.contains(slug),
  };
}
