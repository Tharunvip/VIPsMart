import 'package:flutter/material.dart';

import 'package:vipsmart_admin/admin_app.dart';
import 'package:vipsmart_admin/data/marketplace_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await MarketplaceStore.load();
  runApp(VIPsMartAdminApp(store: store));
}
