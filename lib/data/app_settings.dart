import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_lock.dart';

/// Settings kept on this device. They are not part of a backup.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs);

  static Future<AppSettings> load() async => AppSettings._(await SharedPreferences.getInstance());

  static const supportedLanguages = ['en', 'bn'];

  static const _language = 'settings.language';
  static const _lowEnd = 'settings.lowEnd';
  static const _checkEach = 'settings.checkEach';
  static const _onboarded = 'settings.onboarded';
  static const _pin = 'settings.pin';
  static const _biometric = 'settings.biometric';

  final SharedPreferences _prefs;

  /// Interface language; null follows the phone.
  Locale? get locale {
    final code = _prefs.getString(_language);
    return code == null || !supportedLanguages.contains(code) ? null : Locale(code);
  }

  Future<void> setLanguage(String? code) async {
    code == null ? await _prefs.remove(_language) : await _prefs.setString(_language, code);
    notifyListeners();
  }

  /// Lighter processing for old phones (FEATURES.md §3.8).
  bool get lowEndMode => _prefs.getBool(_lowEnd) ?? false;

  Future<void> setLowEndMode(bool on) async {
    await _prefs.setBool(_lowEnd, on);
    notifyListeners();
  }

  /// Show every sheet for checking before it is saved. When off, sheets are
  /// marked in a batch and only doubtful ones wait for the teacher.
  bool get checkEachSheet => _prefs.getBool(_checkEach) ?? true;

  Future<void> setCheckEachSheet(bool on) async {
    await _prefs.setBool(_checkEach, on);
    notifyListeners();
  }

  /// Whether the first-run introduction has been seen.
  bool get onboarded => _prefs.getBool(_onboarded) ?? false;

  Future<void> setOnboarded() async {
    await _prefs.setBool(_onboarded, true);
    notifyListeners();
  }

  // App lock (optional PIN, with fingerprint or face when the phone has it).

  bool get lockEnabled => _prefs.getString(_pin) != null;
  bool get biometricEnabled => lockEnabled && (_prefs.getBool(_biometric) ?? false);

  bool checkPin(String pin) {
    final stored = _prefs.getString(_pin);
    return stored != null && PinHash.parse(stored).matches(pin);
  }

  Future<void> setPin(String pin) async {
    await _prefs.setString(_pin, PinHash.create(pin).toString());
    notifyListeners();
  }

  Future<void> setBiometric(bool on) async {
    await _prefs.setBool(_biometric, on);
    notifyListeners();
  }

  Future<void> removeLock() async {
    await _prefs.remove(_pin);
    await _prefs.remove(_biometric);
    notifyListeners();
  }
}
