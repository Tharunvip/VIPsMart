import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vipsmart/core/app_constants.dart';
import 'package:vipsmart/core/app_state.dart';
import 'package:vipsmart/core/config/app_config.dart';
import 'package:vipsmart/features/auth_role/phone_login_screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'demo phone session can finish registration and restore until sign-out',
    () async {
      SharedPreferences.setMockInitialValues({});
      final appState = await AppState.load();
      appState.beginRegistration(AppRole.customer);
      await appState.startDemoPhoneSession(
        phone: '+919876543210',
        role: AppRole.customer,
      );

      expect(appState.isAuthenticated, isTrue);
      expect(appState.isDemoAuthenticated, isTrue);
      expect(appState.userPhone, '+919876543210');

      await appState.finishRegistration(
        displayName: 'Demo Customer',
        phone: '+919876543210',
        address: 'Demo address',
      );

      final restored = await AppState.load();
      expect(restored.isAuthenticated, isTrue);
      expect(restored.isDemoAuthenticated, isTrue);
      expect(restored.role, AppRole.customer);

      await restored.signOut();
      final signedOut = await AppState.load();
      expect(signedOut.isAuthenticated, isFalse);
      expect(signedOut.isDemoAuthenticated, isFalse);
    },
    skip: !AppConfig.demoPhoneAuthEnabled,
  );

  testWidgets('login creates a demo session without a verification step', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();
    appState.beginRegistration(AppRole.customer);
    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => LoginScreen(appState: appState),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) =>
              const Scaffold(body: Text('Profile setup')),
        ),
        GoRoute(
          path: '/location',
          builder: (context, state) =>
              const Scaffold(body: Text('Location setup')),
        ),
        GoRoute(
          path: '/app/home',
          builder: (context, state) => const Scaffold(body: Text('Home')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Send OTP'), findsNothing);
    expect(find.text('Verify & continue'), findsNothing);

    await tester.enterText(find.byType(TextFormField).first, '9876543210');
    await tester.tap(find.byType(Checkbox));
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Profile setup'), findsOneWidget);
    expect(appState.isDemoAuthenticated, isTrue);
    expect(appState.userPhone, '+919876543210');
  });
}
