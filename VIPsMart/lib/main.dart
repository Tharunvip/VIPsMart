import 'package:flutter/material.dart';

import 'core/app_router.dart';
import 'core/app_constants.dart';
import 'core/app_state.dart';
import 'core/app_theme.dart';
import 'core/auth/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeSupabase();
  } catch (_) {
    // Continue without Supabase auth if initialization fails.
  }
  final appState = await AppState.load();
  runApp(VIPsMartApp(appState: appState));
}

class VIPsMartApp extends StatefulWidget {
  const VIPsMartApp({required this.appState, super.key});

  final AppState appState;

  @override
  State<VIPsMartApp> createState() => _VIPsMartAppState();
}

class _VIPsMartAppState extends State<VIPsMartApp> {
  late final router = createAppRouter(widget.appState);

  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) => MaterialApp.router(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: VIPsMartTheme.light,
        darkTheme: VIPsMartTheme.dark,
        themeMode: ThemeMode.light,
        routerConfig: router,
      ),
    );
  }
}
