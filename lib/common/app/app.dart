import 'package:flutter_flavor/flutter_flavor.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../resource/l10n/codegen_loader.g.dart';
import '../resource/resources.dart';
import '../route/app_router.dart';
import '../widget/layout/breakpoint_listener.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return EasyLocalization(
      supportedLocales: AppLocales.supported,
      path: 'assets/translations',
      fallbackLocale: AppLocales.fallback,
      // English unless the user picks another language, whatever the browser is set to.
      startLocale: AppLocales.en,
      assetLoader: const CodegenLoader(),
      saveLocale: true,
      child: const FlavorBanner(child: BreakpointListener(child: AppView())),
    );
  }
}

class AppView extends StatelessWidget {
  const AppView({super.key});

  @override
  Widget build(BuildContext context) {
    final appRouter = GetIt.instance<AppRouter>();

    return MaterialApp.router(
      onGenerateTitle: (context) => context.tr(LocaleKeys.appName),
      theme: AppThemes.appBaseTheme,
      darkTheme: AppThemes.appDarkTheme,
      themeMode: ThemeMode.dark,
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: [
        ...context.localizationDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: appRouter.router,
    );
  }
}
