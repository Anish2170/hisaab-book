import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';

/// App shell with bottom navigation bar
class AppShell extends StatelessWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  static const _navItems = [
    '/dashboard',
    '/customers',
    '/suppliers',
    '/daily-report',
    '/more',
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    for (int i = 0; i < _navItems.length; i++) {
      if (location.startsWith(_navItems[i])) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentIdx = _currentIndex(context);

    final location = GoRouterState.of(context).matchedLocation;
    final isTopLevel = _navItems.contains(location);
    final isHome = location == '/dashboard';

    return PopScope(
      canPop: !isTopLevel || isHome,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (isTopLevel && !isHome) {
          context.go('/dashboard');
        }
      },
      child: Scaffold(
        body: child,
        // Show the bottom navigation bar only on the five top-level tabs so
        // detail, form and profile screens get the full screen height.
        bottomNavigationBar: isTopLevel
            ? Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: BottomNavigationBar(
                  currentIndex: currentIdx.clamp(0, _navItems.length - 1),
                  onTap: (index) {
                    if (index != currentIdx) {
                      context.go(_navItems[index]);
                    }
                  },
                  items: [
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.dashboard_outlined),
                      activeIcon: const Icon(Icons.dashboard_rounded),
                      label: l10n.dashboard,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.people_outline_rounded),
                      activeIcon: const Icon(Icons.people_rounded),
                      label: l10n.customers,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.local_shipping_outlined),
                      activeIcon: const Icon(Icons.local_shipping_rounded),
                      label: l10n.suppliers,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.receipt_long_outlined),
                      activeIcon: const Icon(Icons.receipt_long_rounded),
                      label: l10n.dailyReport,
                    ),
                    BottomNavigationBarItem(
                      icon: const Icon(Icons.more_horiz_rounded),
                      activeIcon: const Icon(Icons.more_horiz_rounded),
                      label: l10n.more,
                    ),
                  ],
                ),
              )
            : null,
      ),
    );
}
}
