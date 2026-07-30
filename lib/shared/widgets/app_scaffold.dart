import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:provider/provider.dart' as p;

import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/theme_provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../features/authentication/presentation/providers/auth_providers.dart';
import '../../features/dashboard/presentation/providers/dashboard_providers.dart';
import '../../features/dashboard/presentation/widgets/app_sidebar.dart';
import '../../features/dashboard/presentation/widgets/notifications_panel.dart';

/// هيكل عام (شريط جانبي + شريط علوي + محتوى) يُستخدم في كل الوحدات.
class AppScaffold extends ConsumerStatefulWidget {
  const AppScaffold({
    super.key,
    required this.selectedIndex,
    required this.title,
    required this.body,
    this.actions,
  });

  final int selectedIndex;
  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  ConsumerState<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends ConsumerState<AppScaffold> {
  bool _showNotifications = false;

  void _navigate(BuildContext context, int index, String label) {
    final route = sidebarRouteForIndex(index);
    if (route != null) {
      context.go(route);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('«$label» ستُتاح في مرحلة لاحقة')));
    }
  }

  void _toggleNotifications() {
    setState(() {
      _showNotifications = !_showNotifications;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dashboardAsync = ref.watch(dashboardDataProvider);

    final overdueCount = dashboardAsync.value?.overdueInstallments.length ?? 0;
    final dueTodayCount = dashboardAsync.value?.todayInstallments.length ?? 0;
    final lowStockCount = dashboardAsync.value?.lowStock.length ?? 0;
    final totalAlerts = overdueCount + dueTodayCount + lowStockCount;

    return Scaffold(
      body: Stack(
        children: [
          Row(
            children: [
              Expanded(
                flex: 22,
                child: AppSidebar(
                  selectedIndex: widget.selectedIndex,
                  onSelect: (i, label) => _navigate(context, i, label),
                  permissions: user?.permissions ?? const [],
                ),
              ),
              Expanded(
                flex: 78,
                child: Column(
                  children: [
                    Material(
                      color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                      elevation: isDark ? 0 : 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: isDark
                                  ? Colors.white10
                                  : AppColors.border.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              widget.title,
                              style: TextStyle(
                                color: isDark ? Colors.white : AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 24),
                            Text(
                              Formatters.dateTime(DateTime.now()),
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white70
                                    : AppColors.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(width: 8),

                            // Theme Toggle Button
                            IconButton(
                              tooltip: isDark
                                  ? 'تفعيل الوضع الفاتح'
                                  : 'تفعيل الوضع الداكن',
                              icon: Icon(
                                isDark
                                    ? Icons.light_mode_outlined
                                    : Icons.dark_mode_outlined,
                                color: isDark
                                    ? Colors.amber
                                    : AppColors.textSecondary,
                              ),
                              onPressed: () {
                                p.Provider.of<ThemeProvider>(context,
                                        listen: false)
                                    .toggleTheme();
                              },
                            ),
                            const SizedBox(width: 4),

                            // Notification Toggle Button with Badge
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                IconButton(
                                  tooltip: _showNotifications
                                      ? 'إغلاق الإشعارات'
                                      : 'التنبيهات والإشعارات',
                                  icon: Icon(
                                    _showNotifications
                                        ? Icons.notifications_active
                                        : Icons.notifications_outlined,
                                    color: _showNotifications
                                        ? AppColors.primary
                                        : (isDark
                                            ? Colors.white70
                                            : AppColors.textSecondary),
                                  ),
                                  onPressed: _toggleNotifications,
                                ),
                                if (totalAlerts > 0)
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AppColors.danger,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      child: Text(
                                        totalAlerts > 99
                                            ? '99+'
                                            : '$totalAlerts',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(width: 8),
                            CircleAvatar(
                              radius: 16,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.15),
                              child: Text(
                                (user?.fullName.isNotEmpty ?? false)
                                    ? user!.fullName[0]
                                    : '؟',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              user?.fullName ?? '',
                              style: TextStyle(
                                color: isDark ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            IconButton(
                              tooltip: 'تسجيل الخروج',
                              icon: Icon(
                                Icons.logout,
                                color: isDark
                                    ? Colors.white70
                                    : AppColors.textSecondary,
                              ),
                              onPressed: () {
                                ref.read(authControllerProvider.notifier).logout();
                                context.go(AppRoutes.login);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (widget.actions != null && widget.actions!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF232035)
                              : const Color(0xFFF5EEFE),
                          border: Border(
                            bottom: BorderSide(
                              color: isDark
                                  ? Colors.white10
                                  : const Color(0xFFE9DDFD),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_outlined,
                                  size: 16,
                                  color: isDark
                                      ? const Color(0xFFB18CFE)
                                      : const Color(0xFF7C3AED),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'إجراءات الصفحة:',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white70
                                        : const Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: widget.actions!,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(child: widget.body),
                  ],
                ),
              ),
            ],
          ),

          // Dropdown Notification Panel Overlay
          if (_showNotifications)
            Positioned(
              top: 55,
              left: 20,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 360,
                  height: 420,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF252538) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.white12 : AppColors.border,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: dashboardAsync.when(
                      data: (data) => NotificationsPanel(
                        overdue: data.overdueInstallments,
                        dueToday: data.todayInstallments,
                        lowStock: data.lowStock,
                      ),
                      loading: () => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      error: (err, stack) => Center(
                        child: Text(
                          'خطأ في تحميل التنبيهات: $err',
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// تسمية حالة العميل بالعربي + لون.
({String label, Color color}) customerStatusBadge(String status) {
  switch (status) {
    case 'active':
      return (label: 'نشط', color: AppColors.success);
    case 'inactive':
      return (label: 'غير نشط', color: AppColors.textSecondary);
    case 'archived':
      return (label: 'مؤرشف', color: AppColors.warning);
    case 'blacklisted':
      return (label: 'قائمة سوداء', color: AppColors.danger);
    case 'completed':
      return (label: 'مكتمل', color: AppColors.info);
    default:
      return (label: status, color: AppColors.textSecondary);
  }
}

const String kAppName = AppConstants.appName;
