import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for theme mode (persisted to SharedPreferences)
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Provider for locale (persisted to SharedPreferences)
final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  /// Optional pre-loaded value injected at startup (see main.dart) so the
  /// correct theme is used on the very first frame.
  final ThemeMode? _initial;

  ThemeModeNotifier() : _initial = null;

  ThemeModeNotifier.withInitial(ThemeMode initial) : _initial = initial;

  @override
  ThemeMode build() {
    if (_initial != null) return _initial;
    _loadTheme();
    return ThemeMode.light;
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkMode') ?? false;
    state = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggle() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = state == ThemeMode.dark;
    state = isDark ? ThemeMode.light : ThemeMode.dark;
    await prefs.setBool('isDarkMode', !isDark);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    state = mode;
    await prefs.setBool('isDarkMode', mode == ThemeMode.dark);
  }
}

class LocaleNotifier extends Notifier<Locale> {
  /// Optional pre-loaded value injected at startup (see main.dart) so the
  /// correct locale is used on the very first frame.
  final Locale? _initial;

  LocaleNotifier() : _initial = null;

  LocaleNotifier.withInitial(Locale initial) : _initial = initial;

  @override
  Locale build() {
    if (_initial != null) return _initial;
    _loadLocale();
    return const Locale('en');
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('language') ?? 'en';
    state = Locale(langCode);
  }

  Future<void> setLocale(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    state = locale;
    await prefs.setString('language', locale.languageCode);
  }

  Future<void> toggleLanguage() async {
    final newLocale = state.languageCode == 'en'
        ? const Locale('hi')
        : const Locale('en');
    await setLocale(newLocale);
  }
}
