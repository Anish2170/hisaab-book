# Hisaab Book

A Flutter bookkeeping app for small shop owners, with Hindi and English screens for customer balances, supplier payments, expenses, price history and daily reports.

## Run locally

Use Flutter with Dart 3.11.1 or later and an Android SDK.

1. Run `flutter pub get` and `flutter gen-l10n`.
2. For cloud features, run `flutterfire configure --platforms=android` with your own Firebase project. Allow the CLI to replace the placeholder in `lib/firebase_options.dart`. Set up Authentication and Firestore with access rules appropriate for your users.
3. Run `flutter run` on an Android device or emulator.
4. Run `flutter test` for the product module tests.

Firebase configuration, local data and signing material are excluded. Keep generated credentials and local configuration out of commits.
