/// App-wide constants used throughout HisaabBook
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'Hisaab Book';
  static const String appVersion = '1.0.0';

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String customersCollection = 'customers';
  static const String suppliersCollection = 'suppliers';
  static const String transactionsSubcollection = 'transactions';
  static const String dailyReportsCollection = 'daily_reports';
  static const String expensesCollection = 'expenses';
  static const String activityLogsCollection = 'activity_logs';
  static const String remindersCollection = 'reminders';
  static const String deletedRecordsCollection = 'deleted_records';
  static const String productsCollection = 'products';
  static const String categoriesCollection = 'categories';
  static const String priceHistorySubcollection = 'price_history';

  // Recycle Bin
  static const int recycleBinDays = 30;

  // Risk Score Thresholds
  static const double highRiskThreshold = 0.7;
  static const double mediumRiskThreshold = 0.4;
  static const int paymentDelayDaysWarning = 15;
  static const int paymentDelayDaysDanger = 30;

  // Default Credit Limit
  static const double defaultCreditLimit = 5000.0;

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 350);
  static const Duration longAnimation = Duration(milliseconds: 500);

  // Pagination
  static const int pageSize = 20;
}
