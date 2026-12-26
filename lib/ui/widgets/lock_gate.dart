import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/app_lock.dart';
import '../../data/app_settings.dart';
import '../screens/settings_screen.dart' show askBiometric;
import '../theme/app_theme.dart';
import 'common.dart';

/// Covers the whole app until the PIN is entered (FEATURES.md §3.8: optional
/// app lock). It locks at launch and after [relockAfter] in the background,
/// long enough to pick a file or share a result without locking.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child, this.relockAfter = const Duration(minutes: 1)});
  final Widget child;
  final Duration relockAfter;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  late bool _locked = context.read<AppSettings>().lockEnabled;
  DateTime? _leftAt;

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
    if (state == AppLifecycleState.paused) {
      _leftAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (left == null || _locked || !context.read<AppSettings>().lockEnabled) return;
      if (DateTime.now().difference(left) >= widget.relockAfter) setState(() => _locked = true);
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // Kept alive underneath, so nothing being checked is lost.
      ExcludeSemantics(
        excluding: _locked,
        child: ExcludeFocus(excluding: _locked, child: widget.child),
      ),
      if (_locked)
        Positioned.fill(
          child: HeroControllerScope.none(
            child: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => _UnlockScreen(onUnlocked: () => setState(() => _locked = false)),
              ),
            ),
          ),
        ),
    ],
  );
}

class _UnlockScreen extends StatefulWidget {
  const _UnlockScreen({required this.onUnlocked});
  final VoidCallback onUnlocked;

  @override
  State<_UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<_UnlockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
  }

  Future<void> _biometric() async {
    if (!context.read<AppSettings>().biometricEnabled) return;
    if (await askBiometric(context.l.unlockReason) && mounted) widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _PinForm(
      title: 'OMRCheck',
      message: context.l.enterPin,
      action: context.l.unlock,
      onPin: (pin) {
        if (!context.read<AppSettings>().checkPin(pin)) return context.l.wrongPin;
        widget.onUnlocked();
        return null;
      },
      extra: context.watch<AppSettings>().biometricEnabled
          ? TextButton(onPressed: _biometric, child: Text(context.l.useBiometric))
          : null,
    ),
  );
}

/// Asks for the current PIN; pops with true when it is right.
class ConfirmPinScreen extends StatelessWidget {
  const ConfirmPinScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l.appLock)),
    body: _PinForm(
      message: context.l.enterPinToTurnOff,
      action: context.l.turnOff,
      onPin: (pin) {
        if (!context.read<AppSettings>().checkPin(pin)) return context.l.wrongPin;
        Navigator.of(context).pop(true);
        return null;
      },
    ),
  );
}

/// Chooses a PIN, typed twice; pops with it.
class NewPinScreen extends StatefulWidget {
  const NewPinScreen({super.key});

  @override
  State<NewPinScreen> createState() => _NewPinScreenState();
}

class _NewPinScreenState extends State<NewPinScreen> {
  String? _first;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(title: Text(l.appLock)),
      body: _PinForm(
        key: ValueKey(_first == null),
        message: _first == null ? l.choosePin(PinHash.minDigits, PinHash.maxDigits) : l.repeatPin,
        warning: _first == null ? l.pinWarning : null,
        action: _first == null ? l.continueLabel : l.turnOn,
        onPin: (pin) {
          if (_first == null) {
            setState(() => _first = pin);
          } else if (pin == _first) {
            Navigator.of(context).pop(pin);
          } else {
            return l.pinsDiffer;
          }
          return null;
        },
      ),
    );
  }
}

class _PinForm extends StatefulWidget {
  const _PinForm({
    super.key,
    this.title,
    required this.message,
    this.warning,
    required this.action,
    required this.onPin,
    this.extra,
  });

  final String? title;
  final String message;
  final String? warning;
  final String action;

  /// Returns a message when the PIN isn't accepted.
  final String? Function(String pin) onPin;
  final Widget? extra;

  @override
  State<_PinForm> createState() => _PinFormState();
}

class _PinFormState extends State<_PinForm> {
  static const _triesBeforeWait = 5;
  static const _wait = Duration(seconds: 30);

  final _pin = TextEditingController();
  String? _error;
  int _wrong = 0;
  Timer? _waiting;

  @override
  void dispose() {
    _waiting?.cancel();
    _pin.dispose();
    super.dispose();
  }

  bool get _complete => _pin.text.length >= PinHash.minDigits;

  void _submit() {
    if (!_complete || _waiting != null) return;
    final error = widget.onPin(_pin.text);
    if (error == null || !mounted) return;
    _pin.clear();
    setState(() {
      _error = error;
      if (++_wrong % _triesBeforeWait == 0) {
        _error = context.l.tooManyTries(_wait.inSeconds);
        _waiting = Timer(_wait, () {
          setState(() {
            _waiting = null;
            _error = null;
          });
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 24, AppTheme.gutter, 24),
      children: [
        if (widget.title != null) ...[
          const SizedBox(height: 48),
          Text(widget.title!, style: context.text.displaySmall),
          const SizedBox(height: 12),
        ],
        Text(widget.message, style: context.text.bodyLarge),
        if (widget.warning != null) Padding(padding: const EdgeInsets.only(top: 12), child: CheckNote(widget.warning!)),
        const SizedBox(height: 20),
        TextField(
          controller: _pin,
          autofocus: true,
          enabled: _waiting == null,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(PinHash.maxDigits),
          ],
          style: context.text.headlineMedium?.copyWith(letterSpacing: 6),
          decoration: InputDecoration(labelText: context.l.pin, errorText: _error, errorMaxLines: 2),
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(onPressed: _complete && _waiting == null ? _submit : null, child: Text(widget.action)),
        ),
        if (widget.extra != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(padding: const EdgeInsets.only(top: 8), child: widget.extra),
          ),
      ],
    ),
  );
}
