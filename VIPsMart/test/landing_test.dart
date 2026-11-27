import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vipsmart/core/app_state.dart';
import 'package:vipsmart/features/auth_role/auth_screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('landing slides page through and finish on a compact screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      MaterialApp(home: OnboardingScreen(appState: appState)),
    );
    await tester.pump();
    expect(find.text('Good things, closer.'), findsOneWidget);
    expect(find.text('01 / 03'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Freshness on your time.'), findsOneWidget);
    expect(find.text('02 / 03'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Your neighbourhood, thriving.'), findsOneWidget);
    expect(find.text('03 / 03'), findsOneWidget);
    expect(find.text('Enter VIPsMart'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
