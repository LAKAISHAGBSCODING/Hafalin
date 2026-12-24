import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/providers.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'features/study/study_service.dart';

class HafalinApp extends ConsumerStatefulWidget {
  const HafalinApp({super.key});

  @override
  ConsumerState<HafalinApp> createState() => _HafalinAppState();
}

class _HafalinAppState extends ConsumerState<HafalinApp> {
  late final AppLifecycleListener _lifecycle;
  DateTime _lastDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    // Perbarui jadwal pengingat saat aplikasi dibuka.
    Future.microtask(
      () => ref.read(studyServiceProvider).refreshReminders(),
    );
  }

  /// Hitungan "waktunya diulas" bergantung pada jam: hitung ulang saat
  /// aplikasi kembali dibuka.
  void _onResume() {
    final now = DateTime.now();
    if (now.day != _lastDay.day || now.difference(_lastDay).inMinutes > 10) {
      _lastDay = now;
      ref.read(refreshTickProvider.notifier).bump();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode =
        ref.watch(settingsProvider).value?.themeMode ?? ThemeMode.system;
    return MaterialApp.router(
      title: 'HAFALIN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      routerConfig: appRouter,
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
