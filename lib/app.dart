import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/sync/sync_service.dart';
import 'features/settings/data/app_settings.dart';

class ObsidianApp extends ConsumerStatefulWidget {
  const ObsidianApp({super.key});

  @override
  ConsumerState<ObsidianApp> createState() => _ObsidianAppState();
}

class _ObsidianAppState extends ConsumerState<ObsidianApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Sincroniza ao voltar para o app e ao sair dele.
    if (state == AppLifecycleState.resumed || state == AppLifecycleState.paused) {
      ref.read(syncControllerProvider.notifier).syncNow();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(appSettingsProvider.select((s) => s.themeMode));
    return MaterialApp.router(
      title: 'Obsidian Body',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Respeita a fonte grande do celular, mas até um limite: acima disso
      // títulos e botões começam a ser cortados nas telas pequenas.
      builder: (context, child) {
        final phone = MediaQuery.sizeOf(context).width < 600;
        final scaled = MediaQuery.withClampedTextScaling(maxScaleFactor: phone ? 1.1 : 1.15, child: child!);
        if (!phone) return scaled;
        final theme = Theme.of(context);
        return Theme(data: theme.copyWith(textTheme: AppTheme.compact(theme.textTheme)), child: scaled);
      },
    );
  }
}
