import 'package:local_auth/local_auth.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/app_settings.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/lock_gate.dart';
import 'printed_sheets_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _hasBiometrics = false;

  @override
  void initState() {
    super.initState();
    biometricsAvailable().then((v) {
      if (mounted) setState(() => _hasBiometrics = v);
    });
  }

  Future<void> _toggleLock(AppSettings s, bool on) async {
    if (on) {
      final pin = await push<String>(context, const NewPinScreen());
      if (pin != null) await s.setPin(pin);
    } else {
      final ok = await push<bool>(context, const ConfirmPinScreen());
      if (ok ?? false) await s.removeLock();
    }
  }

  Future<void> _toggleBiometric(AppSettings s, bool on) async {
    if (!on) return s.setBiometric(false);
    if (await askBiometric(context.l.unlockReason)) await s.setBiometric(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final l = context.l;
    const padding = EdgeInsets.symmetric(horizontal: AppTheme.gutter);
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 8, AppTheme.gutter, 20),
            child: DropdownButtonFormField<String?>(
              initialValue: s.locale?.languageCode,
              isExpanded: true,
              style: context.text.bodyLarge,
              decoration: InputDecoration(labelText: l.language),
              items: [
                DropdownMenuItem(value: null, child: Text(l.languageSystem)),
                // Each language is named in itself, so it can always be found.
                const DropdownMenuItem(value: 'en', child: Text('English')),
                const DropdownMenuItem(value: 'bn', child: Text('বাংলা')),
              ],
              onChanged: s.setLanguage,
            ),
          ),
          const Divider(),
          ListTile(
            contentPadding: padding,
            title: Text(l.printedSheets),
            subtitle: Text(l.printedSheetsHelp),
            trailing: const Icon(Symbols.chevron_right),
            onTap: () => push<void>(context, const PrintedSheetsScreen()),
          ),
          const Divider(),
          SwitchListTile(
            contentPadding: padding,
            title: Text(l.lowEndMode),
            subtitle: Text(l.lowEndModeHelp),
            value: s.lowEndMode,
            onChanged: s.setLowEndMode,
          ),
          const Divider(),
          SwitchListTile(
            contentPadding: padding,
            title: Text(l.appLock),
            subtitle: Text(l.appLockHelp),
            value: s.lockEnabled,
            onChanged: (v) => _toggleLock(s, v),
          ),
          if (s.lockEnabled && _hasBiometrics)
            SwitchListTile(
              contentPadding: padding,
              title: Text(l.useBiometric),
              value: s.biometricEnabled,
              onChanged: (v) => _toggleBiometric(s, v),
            ),
          const Divider(),
        ],
      ),
    );
  }
}

/// True when the phone has a fingerprint or face enrolled.
Future<bool> biometricsAvailable() async {
  try {
    return (await LocalAuthentication().getAvailableBiometrics()).isNotEmpty;
  } catch (_) {
    return false;
  }
}

Future<bool> askBiometric(String reason) async {
  try {
    return await LocalAuthentication().authenticate(localizedReason: reason, biometricOnly: true);
  } catch (_) {
    return false;
  }
}
