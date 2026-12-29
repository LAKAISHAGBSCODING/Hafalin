import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/browser.dart';
import 'core/providers.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'features/study/study_service.dart';
import 'features/sync/sync_controller.dart';

class HafalinApp extends ConsumerStatefulWidget {
  const HafalinApp({super.key});

  @override
  ConsumerState<HafalinApp> createState() => _HafalinAppState();
}

class _HafalinAppState extends ConsumerState<HafalinApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: _onResume,
      onHide: () => ref.read(syncProvider.notifier).pause(),
    );
    // Perbarui jadwal pengingat saat aplikasi dibuka.
    Future.microtask(() => ref.read(studyServiceProvider).refreshReminders());
    Future.microtask(() => ref.read(syncProvider.notifier).start());
  }

  /// Hitungan "waktunya diulas" bergantung pada jam: hitung ulang saat
  /// aplikasi kembali dibuka.
  void _onResume() {
    // Juga memeriksa ulang suara bahasa yang mungkin baru dipasang.
    ref.read(refreshTickProvider.notifier).bump();
    ref.read(syncProvider.notifier).resume();
    // iPhone bisa menutup penyimpanan browser selama Hafalin ditinggalkan.
    if (kIsWeb) reopenIfClosed(ref.read(databaseProvider));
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
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: appRouter,
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
