import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:vipsmart/core/app_constants.dart';
import 'package:vipsmart/core/app_router.dart';
import 'package:vipsmart/core/app_state.dart';
import 'package:vipsmart/data/marketplace_store.dart';
import 'package:vipsmart/data/mock_data.dart';
import 'package:vipsmart/features/auth_role/auth_screens.dart';
import 'package:vipsmart/features/dashboard/app_shell.dart';
import 'package:vipsmart/features/dashboard/feature_screen.dart';
import 'package:vipsmart/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('VIPsMart advances from splash to first-run onboarding', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();

    await tester.pumpWidget(VIPsMartApp(appState: appState));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Good things, closer.'), findsOneWidget);
  });

  testWidgets('onboarding and account screens fit compact mobile layouts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sizes = [
      const Size(320, 568),
      const Size(360, 640),
      const Size(740, 360),
    ];

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MaterialApp(home: OnboardingScreen(appState: appState)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'onboarding at $size');

      await tester.pumpWidget(
        MaterialApp(home: RoleSelectionScreen(appState: appState)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'role selection at $size');

      appState.role = AppRole.customer;
      await tester.pumpWidget(
        MaterialApp(home: LoginScreen(appState: appState)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'login at $size');

      appState.beginRegistration(AppRole.customer);
      await tester.pumpWidget(
        MaterialApp(home: RegistrationWizard(appState: appState)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'registration at $size');
    }
  });

  test('marketplace starts without seeded products, shops, or orders', () {
    final store = MarketplaceStore.inMemory();

    expect(store.products, isEmpty);
    expect(store.orders, isEmpty);
    expect(mockShops, isEmpty);
  });

  test('user-added catalog ownership keeps food with shops', () {
    final store = MarketplaceStore.inMemory();
    final food = store.addProduct(
      name: 'Test Bowl',
      category: 'Food',
      price: 250,
      unit: 'portion',
      owner: ProductOwner.shop,
    );
    final groceries = store.addProduct(
      name: 'Test Produce',
      category: 'Vegetables',
      price: 45,
      unit: '200 g',
      owner: ProductOwner.admin,
    );

    expect(food.category, 'Food');
    expect(groceries.category, 'Vegetables');
    expect(store.foodProducts, hasLength(1));
    expect(store.nonFoodProducts, hasLength(1));
    expect(
      store.foodProducts.every((product) => product.owner == ProductOwner.shop),
      isTrue,
    );
    expect(
      store.nonFoodProducts.every(
        (product) => product.owner == ProductOwner.admin,
      ),
      isTrue,
    );
    expect(
      store.nonFoodProducts.any((product) => product.category == 'Food'),
      isFalse,
    );
    expect(
      store.orders.length,
      store.foodOrders.length + store.nonFoodOrders.length,
    );
    expect(store.foodOrders.any((order) => !order.food), isFalse);
    expect(store.nonFoodOrders.any((order) => order.food), isFalse);
  });

  test('shop and admin availability drive customer sold-out state', () {
    final store = MarketplaceStore.inMemory();
    final food = store.addProduct(
      name: 'Test Bowl',
      category: 'Food',
      price: 250,
      unit: 'portion',
      owner: ProductOwner.shop,
    );
    final nonFood = store.addProduct(
      name: 'Test Produce',
      category: 'Vegetables',
      price: 45,
      unit: '200 g',
      owner: ProductOwner.admin,
    );

    expect(food.owner, ProductOwner.shop);
    expect(nonFood.owner, ProductOwner.admin);
    expect(store.isAvailable(food, shopOpen: true), isTrue);
    expect(store.isAvailable(food, shopOpen: false), isFalse);

    store.setProductAvailability(food, false);
    store.setProductAvailability(nonFood, false);
    expect(store.isAvailable(food, shopOpen: true), isFalse);
    expect(store.isAvailable(nonFood, shopOpen: true), isFalse);

    store.setProductAvailability(food, true);
    expect(store.isAvailable(food, shopOpen: true), isTrue);
  });

  test('shop accepts food orders while admin manages non-food orders', () {
    final store = MarketplaceStore.inMemory();
    final foodOrder = store.placeOrder(
      customer: 'Test Customer',
      items: const ['Test Bowl'],
      amount: '₹250',
      food: true,
      shop: 'Test Shop',
    );
    expect(foodOrder.food, isTrue);
    expect(foodOrder.status, 'New');

    store.acceptOrder(foodOrder.id, actor: 'Test Shop');
    expect(foodOrder.status, 'Accepted');
    expect(foodOrder.timeline.last.actor, 'Test Shop');

    store.cancelOrder(
      foodOrder.id,
      actor: 'Administrator · override',
      reason: 'Ingredient unavailable',
    );
    expect(foodOrder.status, 'Cancelled');
    expect(foodOrder.timeline.last.label, contains('Ingredient unavailable'));

    final nonFoodOrder = store.placeOrder(
      customer: 'Test Customer',
      items: const ['Test Produce'],
      amount: '₹45',
      food: false,
    );
    expect(nonFoodOrder.food, isFalse);
    store.acceptOrder(nonFoodOrder.id);
    expect(nonFoodOrder.status, 'Accepted');

    store.assignPartner(nonFoodOrder.id, 'Test Partner');
    expect(nonFoodOrder.partner, 'Test Partner');
    store.setStatus(nonFoodOrder.id, 'Delivered');
    expect(nonFoodOrder.status, 'Delivered');

    final overrideTarget = store.placeOrder(
      customer: 'Test Customer',
      items: const ['Test Bowl'],
      amount: '₹250',
      food: true,
    );
    expect(overrideTarget.food, isTrue);
    store.cancelOrder(overrideTarget.id, actor: 'Administrator · override');
    expect(overrideTarget.status, 'Cancelled');
  });

  test('admin can add, edit and remove non-food products', () {
    final store = MarketplaceStore.inMemory();
    final added = store.addProduct(
      name: 'Test Paneer',
      category: 'Groceries',
      price: 99,
      unit: '200 g',
      owner: ProductOwner.admin,
      stock: 0,
      available: false,
    );

    expect(
      store.nonFoodProducts.where((item) => item.id == added.id),
      hasLength(1),
    );
    expect(store.isAvailable(added, shopOpen: true), isFalse);

    store.updateProduct(added, price: 120, stock: 12, available: true);
    expect(added.price, 120);
    expect(added.stock, 12);
    expect(store.isAvailable(added, shopOpen: true), isTrue);

    store.removeProduct(added);
    expect(store.findById(added.id), isNull);
  });

  test(
    'app state shares live catalog and availability with the store',
    () async {
      SharedPreferences.setMockInitialValues({});
      final appState = await AppState.load();
      final product = appState.marketplace.addProduct(
        name: 'Test Produce',
        category: 'Vegetables',
        price: 45,
        unit: '200 g',
        owner: ProductOwner.admin,
      );

      expect(
        appState.catalogProducts.any((item) => item.name == 'Test Produce'),
        isTrue,
      );
      expect(appState.isProductAvailable('Test Produce'), isTrue);

      appState.marketplace.setProductAvailability(product, false);
      expect(appState.isProductAvailable('Test Produce'), isFalse);

      appState.marketplace.setProductAvailability(product, true);
      expect(appState.isProductAvailable('Test Produce'), isTrue);
    },
  );

  test(
    'shop and delivery controls update shared session-local mock state',
    () async {
      SharedPreferences.setMockInitialValues({});
      final appState = await AppState.load();
      appState.marketplace.addProduct(
        name: 'Garden Pesto Bowl',
        category: 'Food',
        price: 289,
        unit: 'portion',
        owner: ProductOwner.shop,
      );
      appState.marketplace.placeOrder(
        customer: 'Test Customer',
        items: const ['Garden Pesto Bowl'],
        amount: '₹289',
        food: true,
        shop: 'Test Shop',
      );

      appState.setShopOpen(false);
      expect(appState.shopOpen, isFalse);

      appState.updateShopProfile(
        name: 'Garden Table',
        cuisine: 'Plant-based bowls',
        location: 'Koramangala',
        hours: 'Daily · 8:00 am – 9:00 pm',
      );
      expect(appState.shopName, 'Garden Table');
      expect(appState.shopCuisine, 'Plant-based bowls');
      expect(appState.shopLocation, 'Koramangala');
      expect(appState.shopHours, 'Daily · 8:00 am – 9:00 pm');

      appState.setShopMenuItemAvailability('Garden Pesto Bowl', false);
      expect(appState.isShopMenuItemAvailable('Garden Pesto Bowl'), isFalse);
      appState.addShopMenuItem(
        name: 'Roasted Veg Bowl',
        price: 289,
        category: 'Main course',
        description: 'Seasonal roasted vegetables',
        vegetarian: true,
      );
      // Seeded shop products and shop-added menu items both count as custom.
      expect(
        appState.addedShopMenuItems.any((item) => item.name == 'Garden Pesto Bowl'),
        isTrue,
      );
      final added = appState.addedShopMenuItems.firstWhere(
        (item) => item.name == 'Roasted Veg Bowl',
      );
      expect(added.category, 'Main course');
      expect(appState.isShopMenuItemAvailable('Roasted Veg Bowl'), isTrue);
    },
  );

  testWidgets('shop partners can edit only food and shop details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();
    appState.marketplace.addProduct(
      name: 'Garden Pesto Bowl',
      category: 'Food',
      price: 289,
      unit: 'portion',
      owner: ProductOwner.shop,
    );
    appState.marketplace.placeOrder(
      customer: 'Test Customer',
      items: const ['Garden Pesto Bowl'],
      amount: '₹289',
      food: true,
      shop: 'Test Shop',
    );
    appState.role = AppRole.shop;
    appState.isAuthenticated = true;
    // The shop orders screen only lists orders placed with this shop.
    appState.shopName = 'Test Shop';
    final router = createAppRouter(appState);
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.go('/screen/shop-orders');
    await tester.pump(const Duration(milliseconds: 400));
    expect(router.routeInformationProvider.value.uri.path, '/app/home');

    router.go('/screen/orders');
    await tester.pump(const Duration(milliseconds: 400));
    expect(router.routeInformationProvider.value.uri.path, '/screen/orders');
    expect(find.text('Accept'), findsWidgets);

    router.go('/screen/groceries');
    await tester.pump(const Duration(milliseconds: 400));
    expect(router.routeInformationProvider.value.uri.path, '/app/home');

    router.go('/screen/availability');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Quick availability'), findsOneWidget);
    expect(find.text('Garden Pesto Bowl'), findsOneWidget);
    expect(AppRole.shop.tabs, [
      'Dashboard',
      'Orders',
      'Food menu',
      'Shop profile',
    ]);
    expect(tester.takeException(), isNull);

    router.go('/screen/shop-profile');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.scrollUntilVisible(
      find.text('Edit shop details'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Edit shop details'));
    await tester.pump(const Duration(milliseconds: 400));
    // Scope to the dialog: the page beneath also has text fields, and the
    // shop profile starts empty, so every dialog field needs a value.
    final dialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(dialogFields.at(0), 'Garden Table');
    await tester.enterText(dialogFields.at(1), 'Plant-based bowls');
    await tester.enterText(dialogFields.at(2), 'Koramangala');
    await tester.enterText(dialogFields.at(3), 'Daily · 8:00 am – 9:00 pm');
    await tester.tap(find.text('Save details'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(appState.shopName, 'Garden Table');

    appState.role = AppRole.customer;
    // Customers pick a delivery location before browsing; the shops screen
    // is gated on it.
    await appState.setDeliveryLocation(pinCode: '560038', title: 'Test Area');
    // Only admin-approved shops reach the customer listing.
    appState.marketplace.setShopVerification(
      'Garden Table',
      ShopVerificationStatus.approved,
    );
    router.go('/screen/shops');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Garden Table'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shop dashboard fits mobile and tablet widths', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();
    appState.userDisplayName = 'Alexandra Longer Registered Name';
    appState.shopName = 'Test Shop';
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [
      const Size(320, 568),
      const Size(390, 844),
      const Size(768, 1024),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ShopDashboard(appState: appState)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('TEST SHOP'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'shop dashboard at $size');
    }
  });

  testWidgets('customer greeting stays compact with a long registered name', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();
    appState.marketplace.addProduct(
      name: 'Baby Spinach',
      category: 'Vegetables',
      price: 39,
      unit: '200 g',
      owner: ProductOwner.admin,
      stock: 20,
      tag: 'Fresh',
    );
    appState.userDisplayName = 'Alexandra Longer Registered Name';
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CustomerHome(appState: appState)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Alexandra Longer Registered Name'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product details calculate selected weight and item quantity', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();
    appState.marketplace.addProduct(
      name: 'Baby Spinach',
      category: 'Vegetables',
      price: 39,
      unit: '200 g',
      owner: ProductOwner.admin,
      stock: 20,
      tag: 'Fresh',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeatureBody(
            appState: appState,
            slug: 'product-detail',
            productName: 'Baby Spinach',
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Choose size or weight'), findsOneWidget);
    expect(find.text('200 g · ₹39'), findsOneWidget);
    await tester.ensureVisible(find.text('400 g · ₹78'));
    await tester.tap(find.text('400 g · ₹78'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('1 × 400 g · ₹78 each'));
    expect(find.text('1 × 400 g · ₹78 each'), findsOneWidget);

    await tester.ensureVisible(find.byIcon(Icons.add_rounded).first);
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('2 × 400 g · ₹78 each'));
    expect(find.text('2 × 400 g · ₹78 each'), findsOneWidget);
    expect(find.text('Add to cart · ₹156'), findsOneWidget);
    await tester.ensureVisible(find.text('Add to cart · ₹156'));
    await tester.tap(find.text('Add to cart · ₹156'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(appState.cartItems['Baby Spinach · 400 g'], 2);
    expect(appState.cartItemPrices['Baby Spinach · 400 g'], 78);
  });

  testWidgets('category product cards open the selected product showcase', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.load();
    appState.marketplace.addProduct(
      name: 'Baby Spinach',
      category: 'Vegetables',
      price: 39,
      unit: '200 g',
      owner: ProductOwner.admin,
      tag: 'Fresh',
    );
    final router = GoRouter(
      initialLocation: '/vegetables',
      routes: [
        GoRoute(
          path: '/vegetables',
          builder: (_, _) => Scaffold(
            body: FeatureBody(appState: appState, slug: 'vegetables'),
          ),
        ),
        GoRoute(
          path: '/screen/product-detail',
          builder: (_, state) => Scaffold(
            body: FeatureBody(
              appState: appState,
              slug: 'product-detail',
              productName: state.uri.queryParameters['product'],
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Baby Spinach'));
    await tester.tap(find.text('Baby Spinach'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Choose size or weight'), findsOneWidget);
    expect(find.text('Baby Spinach'), findsOneWidget);
  });
}
