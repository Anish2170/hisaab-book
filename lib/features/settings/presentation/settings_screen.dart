import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hisaab_book/core/l10n/app_localizations.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/providers/app_providers.dart';
import '../../auth/data/auth_repository.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          l10n.settings,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.primaryGradient),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: const Icon(Icons.person, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userAsync.asData?.value?.name ?? l10n.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      userAsync.asData?.value?.email ?? l10n.tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
          const SizedBox(height: 24),

          // Theme toggle
          _SettingsTile(
            icon: Icons.dark_mode_rounded,
            title: l10n.theme,
            subtitle: themeMode == ThemeMode.dark ? l10n.darkMode : l10n.lightMode,
            trailing: Switch(
              value: themeMode == ThemeMode.dark,
              onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
            ),
            isDark: isDark,
          ),
          const SizedBox(height: 8),

          // Language toggle
          _SettingsTile(
            icon: Icons.language_rounded,
            title: l10n.language,
            subtitle: locale.languageCode == 'hi' ? l10n.hindi : l10n.english,
            trailing: Switch(
              value: locale.languageCode == 'hi',
              onChanged: (_) => ref.read(localeProvider.notifier).toggleLanguage(),
            ),
            isDark: isDark,
          ),
          const SizedBox(height: 8),

          // Products & Pricing
          _SettingsTile(
            icon: Icons.inventory_2_rounded,
            title: l10n.productsPricing,
            subtitle: l10n.productsPricingSubtitle,
            isDark: isDark,
            onTap: () => context.push('/products'),
          ),
          const SizedBox(height: 8),

          // Reports
          _SettingsTile(
            icon: Icons.bar_chart_rounded,
            title: l10n.reports,
            isDark: isDark,
            onTap: () => context.push('/reports'),
          ),
          const SizedBox(height: 8),

          // Expenses
          _SettingsTile(
            icon: Icons.money_off_rounded,
            title: l10n.expenses,
            isDark: isDark,
            onTap: () => context.push('/expenses'),
          ),
          const SizedBox(height: 8),

          // Activity Log
          _SettingsTile(
            icon: Icons.history_rounded,
            title: l10n.activityLog,
            isDark: isDark,
            onTap: () => context.push('/activity-log'),
          ),
          const SizedBox(height: 8),

          // Recycle Bin
          _SettingsTile(
            icon: Icons.delete_outline_rounded,
            title: l10n.recycleBin,
            isDark: isDark,
            onTap: () => context.push('/recycle-bin'),
          ),
          const SizedBox(height: 24),

          // Logout
          _SettingsTile(
            icon: Icons.logout_rounded,
            title: l10n.logout,
            iconColor: AppColors.danger,
            titleColor: AppColors.danger,
            isDark: isDark,
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(l10n.logout),
                  content: Text(l10n.logoutConfirm),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(l10n.cancel),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l10n.logout, style: const TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                try {
                  await ref.read(authRepositoryProvider).signOut();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.error)),
                    );
                  }
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool isDark;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.isDark,
    this.onTap,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (iconColor ?? AppColors.primary).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor ?? AppColors.primary, size: 22),
          ),
          title: Text(
            title,
            style: TextStyle(fontWeight: FontWeight.w600, color: titleColor),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                  ),
                )
              : null,
          trailing: trailing ??
              (onTap != null
                  ? Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                    )
                  : null),
          onTap: onTap,
        ),
      ),
    );
  }
}
