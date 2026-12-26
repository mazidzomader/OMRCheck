import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/app_settings.dart';
import 'l10n/app_localizations.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/theme/app_theme.dart';
import 'ui/widgets/lock_gate.dart';

class OmrCheckApp extends StatelessWidget {
  const OmrCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    return MaterialApp(
      title: 'OMRCheck',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      builder: (context, child) => LockGate(child: child!),
      home: settings.onboarded ? const HomeScreen() : const OnboardingScreen(),
    );
  }
}
