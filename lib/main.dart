import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'app/app.dart';
import 'app/providers/app_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Load persisted preferences before first frame so the correct
  // theme/locale is applied immediately (no visual flash).
  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('isDarkMode') ?? false;
  final language = prefs.getString('language') ?? 'en';

  // Initialize Firebase. If it fails (e.g. not configured yet) the app
  // still starts and can run in offline/demo mode.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization skipped: $e');
  }

  // Enable Firestore offline persistence (enabled by default on mobile)
  // FirebaseFirestore.instance.settings = const Settings(
  //   persistenceEnabled: true,
  // );

  runApp(
    ProviderScope(
      overrides: [
        themeModeProvider.overrideWith(
          () => ThemeModeNotifier.withInitial(
            isDarkMode ? ThemeMode.dark : ThemeMode.light,
          ),
        ),
        localeProvider.overrideWith(
          () => LocaleNotifier.withInitial(Locale(language)),
        ),
      ],
      child: const HisaabBookApp(),
    ),
  );
}
