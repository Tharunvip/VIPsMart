import 'package:flutter/material.dart';

const appName = 'VIPsMart';

enum AppRole { customer, shop }

extension AppRoleDetails on AppRole {
  String get label => switch (this) {
    AppRole.customer => 'Customer',
    AppRole.shop => 'Shop Partner',
  };

  String get shortLabel => switch (this) {
    AppRole.customer => 'Customer',
    AppRole.shop => 'Shop',
  };

  String get subtitle => switch (this) {
    AppRole.customer => 'Fresh finds, at your door.',
    AppRole.shop => 'Grow your food business with us.',
  };

  Color get color => switch (this) {
    AppRole.customer => AppColors.emerald,
    AppRole.shop => const Color(0xFF633A3F),
  };

  Color get accent => switch (this) {
    AppRole.customer => const Color(0xFFFF9B54),
    AppRole.shop => const Color(0xFFE8BD68),
  };

  IconData get icon => switch (this) {
    AppRole.customer => Icons.shopping_basket_rounded,
    AppRole.shop => Icons.storefront_rounded,
  };

  List<String> get tabs => switch (this) {
    AppRole.customer => ['Home', 'Categories', 'Orders', 'Cart', 'Profile'],
    AppRole.shop => ['Dashboard', 'Orders', 'Food menu', 'Shop profile'],
  };

  List<IconData> get tabIcons => switch (this) {
    AppRole.customer => [
      Icons.home_rounded,
      Icons.grid_view_rounded,
      Icons.receipt_long_rounded,
      Icons.shopping_cart_rounded,
      Icons.person_rounded,
    ],
    AppRole.shop => [
      Icons.space_dashboard_rounded,
      Icons.receipt_long_rounded,
      Icons.restaurant_menu_rounded,
      Icons.storefront_rounded,
    ],
  };

  static AppRole? parse(String? value) {
    for (final role in AppRole.values) {
      if (role.name == value) return role;
    }
    return null;
  }
}

abstract final class AppColors {
  // Light, clean palette — standard white surfaces.
  // Dark tokens map to white/near-white so the whole app stays light.
  static const obsidian = Colors.white;
  static const obsidianSoft = Color(0xFFF4F5F3);
  static const onyx = Colors.white;
  static const gold = Color(0xFF15966A);
  static const goldBright = Color(0xFF15966A);
  static const goldPale = Color(0xFFE5F5EC);
  static const ivory = Color(0xFF182A24);

  static const forest = Color(0xFF123C32);
  static const emerald = Color(0xFF15966A);
  static const mint = Color(0xFFE5F5EC);
  static const citrus = Color(0xFFF4B942);
  static const dark = Color(0xFF101C19);
  static const ink = Color(0xFF182A24);
  static const muted = Color(0xFF6E7A72);
  static const canvas = Colors.white;
  static const line = Color(0xFFE3EAE4);
  static const success = Color(0xFF15966A);
  static const warning = Color(0xFFF4B942);
  static const error = Color(0xFFD94848);
}
