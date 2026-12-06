import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'package:dashboard/core/app_prefs.dart';
import 'package:dashboard/core/constants.dart';
import 'package:dashboard/core/router.dart';
import 'package:dashboard/core/theme.dart';

/// Root widget. Material 3 theme + routing deklaratif (go_router).
class SmartFoodApp extends StatefulWidget {
  const SmartFoodApp({super.key});

  @override
  State<SmartFoodApp> createState() => _SmartFoodAppState();
}

class _SmartFoodAppState extends State<SmartFoodApp> {
  @override
  void initState() {
    super.initState();
    // Frame pertama (Dashboard/Login) sudah tergambar -> lepas splash native.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppPrefs.instance.themeMode,
      builder: (context, mode, _) => MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: appMessengerKey,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: mode,
        routerConfig: appRouter,
      ),
    );
  }
}
