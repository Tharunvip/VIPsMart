import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vipsmart_admin/admin_app.dart';
import 'package:vipsmart_admin/data/marketplace_store.dart';

void main() {
  testWidgets('production-style app requires admin sign-in offline', (
    tester,
  ) async {
    await tester.pumpWidget(
      VIPsMartAdminApp(
        store: MarketplaceStore.inMemory(),
        allowOfflinePreview: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('admin opens with an empty marketplace', (tester) async {
    // The sidebar only shows at desktop widths; use one so nav taps work.
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MarketplaceStore.inMemory();
    expect(store.products, isEmpty);
    expect(store.orders, isEmpty);

    await tester.pumpWidget(VIPsMartAdminApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsWidgets);

    // Expand the Marketplace nav group, then open Shop listings.
    await tester.tap(find.text('Marketplace').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shop listings').first);
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.text('No matching records'), findsOneWidget);
    expect(find.text('Maya Rao'), findsNothing);
  });

  testWidgets('admin actions update explicitly created marketplace records', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MarketplaceStore.inMemory();
    store.addProduct(
      name: 'Test Spinach',
      category: 'Vegetables',
      price: 39,
      unit: '200 g',
      owner: ProductOwner.admin,
    );
    store.placeOrder(
      customer: 'Test Customer',
      items: const ['Test Bowl'],
      amount: '₹250',
      food: true,
      shop: 'Test Kitchen',
    );
    store.placeOrder(
      customer: 'Test Customer',
      items: const ['Test Spinach'],
      amount: '₹39',
      food: false,
    );

    await tester.pumpWidget(VIPsMartAdminApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Live orders'), findsOneWidget);

    for (final size in [
      const Size(390, 844),
      const Size(1036, 768),
      const Size(1440, 900),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Viewport $size');
    }

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Marketplace').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Categories & products').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Test Spinach');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Review actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark unavailable'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Mark unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Inactive'), findsOneWidget);

    await tester.tap(find.text('Orders').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '#FD-2500');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Review actions').first);
    await tester.pumpAndSettle();
    expect(find.text('Override cancel'), findsOneWidget);
    expect(find.text('Accept'), findsNothing);
    await tester.tap(find.text('View details'));
    await tester.pumpAndSettle();
    expect(
      find.text('Food · Shop-managed · read-only for admin'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '#FD-2501');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Review actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Accept'));
    await tester.pumpAndSettle();
    expect(find.text('Accepted'), findsOneWidget);
  });
}
