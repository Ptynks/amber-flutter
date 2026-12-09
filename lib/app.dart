import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/settings/settings_controller.dart';
import 'router/app_router.dart';

class AmberApp extends ConsumerWidget {
  const AmberApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp.router(
      title: 'Amber',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(settings.preset),
      darkTheme: AppTheme.dark(settings.preset),
      themeMode: settings.themeMode,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
