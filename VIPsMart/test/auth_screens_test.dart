import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import 'package:vipsmart/core/app_constants.dart';
import 'package:vipsmart/core/app_state.dart';
import 'package:vipsmart/core/auth/auth_service.dart';
import 'package:vipsmart/features/auth_role/auth_screens.dart';
import 'package:vipsmart/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Google provider setup error points to Supabase provider settings', () {
    expect(
      describeAuthError(
        AuthException('Unsupported provider: provider is not enabled'),
      ),
      contains('Authentication → Sign In / Providers → Google'),
    );
  });

  Future<AppState> loadState() async {
    SharedPreferences.setMockInitialValues({});
    return AppState.load();
  }

  test('registration cannot finish without a signed-in session', () async {
    final appState = await loadState();
    appState.beginRegistration(AppRole.customer);

    await expectLater(
      appState.finishRegistration(
        displayName: 'Samira Patel',
        email: 'samira@example.com',
      ),
      throwsStateError,
    );
    final restored = await AppState.load();
    expect(restored.registeredRoles, isEmpty);
    expect(restored.isAuthenticated, isFalse);
  });

  testWidgets(
    'a stale saved role without a session re-enters through role selection',
    (tester) async {
      // Old local role records do not restore a signed-in account.
      AuthService.debugMarkReadyForTests(ready: true);
      addTearDown(() => AuthService.debugMarkReadyForTests(ready: false));
      SharedPreferences.setMockInitialValues({
        'onboarding_complete': true,
        'saved_role': 'customer',
        'registered_roles': ['customer'],
      });
      final appState = await AppState.load();
      expect(appState.isAuthenticated, isFalse);

      await tester.pumpWidget(VIPsMartApp(appState: appState));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Not the login screen — role selection comes first.
      expect(find.text('I am a…'), findsOneWidget);
      expect(find.text('Welcome back'), findsNothing);

      // The registered role routes through sign-in, not directly into the app.
      await tester.tap(find.text('Customer'));
      await tester.pumpAndSettle();
      // A saved role without a session still needs a direct demo sign-in.
      expect(find.text('Mobile number'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Send OTP'), findsNothing);
      expect(appState.isAuthenticated, isFalse);
    },
  );

  testWidgets('unregistered roles open the login step of the wizard', (
    tester,
  ) async {
    final appState = await loadState();
    appState.beginRegistration(AppRole.shop);

    await tester.pumpWidget(
      MaterialApp(home: RegistrationWizard(appState: appState)),
    );
    await tester.pump();

    expect(find.text('Sign in to get started'), findsOneWidget);
  });

  testWidgets('login is mobile-number only with direct demo sign-in', (
    tester,
  ) async {
    final appState = await loadState();
    appState.role = AppRole.customer;

    await tester.pumpWidget(MaterialApp(home: LoginScreen(appState: appState)));
    await tester.pump();

    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    // Email, password, Google, and verification-code steps are not offered.
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('OR'), findsNothing);
    expect(find.text('Email address'), findsNothing);
    expect(find.text('Password'), findsNothing);
    expect(find.text('Send OTP'), findsNothing);
    expect(find.text('Verify & continue'), findsNothing);
  });

  testWidgets('login validates the mobile number before continuing', (
    tester,
  ) async {
    final appState = await loadState();
    appState.role = AppRole.customer;

    await tester.pumpWidget(MaterialApp(home: LoginScreen(appState: appState)));
    await tester.pump();

    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(
      find.text('Enter a valid 10-digit Indian mobile number'),
      findsOneWidget,
    );
    // No session was created.
    expect(appState.isAuthenticated, isFalse);
  });

  testWidgets('registration creates a local demo account directly', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    final appState = await loadState();
    appState.beginRegistration(AppRole.customer);

    await tester.pumpWidget(
      MaterialApp(home: RegistrationWizard(appState: appState)),
    );
    await tester.pump();

    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Send OTP'), findsNothing);
    expect(find.text('Continue with Google'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, '9876543210');
    await tester.tap(find.text('Continue').last);
    await tester.pumpAndSettle();

    expect(appState.isDemoAuthenticated, isTrue);
    expect(appState.userPhone, '+919876543210');
    expect(find.text('A little about you'), findsOneWidget);
    expect(find.text('Send OTP'), findsNothing);
  });
}
