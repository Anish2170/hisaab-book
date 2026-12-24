import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/customers/presentation/customer_list_screen.dart';
import '../../features/customers/presentation/customer_profile_screen.dart';
import '../../features/customers/presentation/add_customer_screen.dart';
import '../../features/customers/presentation/add_transaction_screen.dart';
import '../../features/suppliers/presentation/supplier_list_screen.dart';
import '../../features/suppliers/presentation/supplier_profile_screen.dart';
import '../../features/suppliers/presentation/add_supplier_screen.dart';
import '../../features/suppliers/presentation/add_supplier_transaction_screen.dart';
import '../../features/daily_report/presentation/daily_report_screen.dart';
import '../../features/expenses/presentation/expenses_screen.dart';
import '../../features/expenses/presentation/add_expense_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/activity_log/presentation/activity_log_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/settings/presentation/recycle_bin_screen.dart';
import '../../features/products/presentation/product_list_screen.dart';
import '../../features/products/presentation/add_edit_product_screen.dart';
import '../../features/products/presentation/product_details_screen.dart';
import '../shell/app_shell.dart';

/// Router provider.
/// The GoRouter instance is created once; auth changes are delivered through
/// a [refreshListenable] so the navigation stack is not rebuilt whenever the
/// auth state provider re-emits.
final routerProvider = Provider<GoRouter>((ref) {
  final authListenable = GoRouterAuthListenable(ref);
  ref.onDispose(authListenable.dispose);

  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: authListenable,
    redirect: (context, state) {
      final userId = authListenable.currentUserId;
      final isLoggedIn = userId != null;
      final isLoginRoute = state.matchedLocation == '/login';

      if (!isLoggedIn && !isLoginRoute) return '/login';
      if (isLoggedIn && isLoginRoute) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/customers',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CustomerListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'add',
                builder: (context, state) => const AddCustomerScreen(),
              ),
              GoRoute(
                path: ':customerId',
                builder: (context, state) => CustomerProfileScreen(
                  customerId: state.pathParameters['customerId']!,
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => AddCustomerScreen(
                      customerId: state.pathParameters['customerId'],
                    ),
                  ),
                  GoRoute(
                    path: 'add-udhaar',
                    builder: (context, state) => AddTransactionScreen(
                      customerId: state.pathParameters['customerId']!,
                      isCredit: true,
                    ),
                  ),
                  GoRoute(
                    path: 'record-payment',
                    builder: (context, state) => AddTransactionScreen(
                      customerId: state.pathParameters['customerId']!,
                      isCredit: false,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/suppliers',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SupplierListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'add',
                builder: (context, state) => const AddSupplierScreen(),
              ),
              GoRoute(
                path: ':supplierId',
                builder: (context, state) => SupplierProfileScreen(
                  supplierId: state.pathParameters['supplierId']!,
                ),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => AddSupplierScreen(
                      supplierId: state.pathParameters['supplierId'],
                    ),
                  ),
                  GoRoute(
                    path: 'add-purchase',
                    builder: (context, state) => AddSupplierTransactionScreen(
                      supplierId: state.pathParameters['supplierId']!,
                      isPurchase: true,
                    ),
                  ),
                  GoRoute(
                    path: 'record-payment',
                    builder: (context, state) => AddSupplierTransactionScreen(
                      supplierId: state.pathParameters['supplierId']!,
                      isPurchase: false,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/daily-report',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DailyReportScreen(),
            ),
          ),
          GoRoute(
            path: '/more',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
      // Non-shell routes (full screen)
      GoRoute(
        path: '/reports',
        builder: (context, state) => const ReportsScreen(),
      ),
      GoRoute(
        path: '/expenses',
        builder: (context, state) => const ExpensesScreen(),
      ),
      GoRoute(
        path: '/expenses/add',
        builder: (context, state) => const AddExpenseScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/activity-log',
        builder: (context, state) => const ActivityLogScreen(),
      ),
      GoRoute(
        path: '/recycle-bin',
        builder: (context, state) => const RecycleBinScreen(),
      ),
      GoRoute(
        path: '/products',
        builder: (context, state) => const ProductListScreen(),
        routes: [
          GoRoute(
            path: 'add',
            builder: (context, state) => const AddEditProductScreen(),
          ),
          GoRoute(
            path: ':productId',
            builder: (context, state) => ProductDetailsScreen(
              productId: state.pathParameters['productId']!,
            ),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) => AddEditProductScreen(
                  productId: state.pathParameters['productId'],
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Listenable that notifies the router whenever the auth state changes,
/// without rebuilding the [GoRouter] itself.
class GoRouterAuthListenable extends ChangeNotifier {
  final Ref _ref;
  String? _lastUserId;

  GoRouterAuthListenable(this._ref) {
    _lastUserId = _ref.read(customAuthStateProvider);
    _ref.listen<String?>(customAuthStateProvider, (_, next) {
      if (next != _lastUserId) {
        _lastUserId = next;
        notifyListeners();
      }
    });
  }

  String? get currentUserId => _ref.read(customAuthStateProvider);
}
