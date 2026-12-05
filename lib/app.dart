import 'package:material_ui/material_ui.dart';

import 'ui/screens/home_screen.dart';
import 'ui/theme/app_theme.dart';

class OmrCheckApp extends StatelessWidget {
  const OmrCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OMRCheck',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
