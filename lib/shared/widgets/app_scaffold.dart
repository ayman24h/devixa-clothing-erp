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
import '../responsive_utils.dart';
import '../../features/dashboard/presentation/widgets/notifications_panel.dart';

/// Shared layout scaffold combining sidebar, top app bar header, notifications overlay, and content body.
class AppScaffold extends ConsumerStatefulWidget {
  const AppScaffold({
    super.key,
    required this.selectedIndex,
    required this.title,
    required this.body,
    this.actions,
    this.onRefresh,
  });

  final int selectedIndex;
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('«$label» will be available in a future update'),
        ),
      );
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final isMobileWidth = totalWidth < Breakpoints.mobileMaxWidth;
        final isDrawerNavigation = totalWidth < Breakpoints.tabletMaxWidth;
        final sidebarWidth = calculateSidebarWidth(totalWidth);

        final sidebarWidget = AppSidebar(
          selectedIndex: widget.selectedIndex,
          onSelect: (i, label) {
            if (isDrawerNavigation) {
              Navigator.of(context).maybePop();
            }
            _navigate(context, i, label);
          },
          permissions: user?.permissions ?? const [],
        );

        final headerWidget = Material(
          color: isDark ? AppColors.darkSurface : Colors.white,
          elevation: 0,
          child: Container(
            padding: EdgeInsets.only(
              left: 0,
              right: isMobileWidth ? 12 : 20,
              top: 10,
              bottom: 10,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? AppColors.darkBorder
                      : AppColors.border.withValues(alpha: 0.8),
                ),
              ),
            ),
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                // ── LEFT: User action icons ──
                const SizedBox(width: 4),
                // Logout
                IconButton(
                  tooltip: 'تسجيل الخروج',
                  icon: Icon(
                    Icons.logout_rounded,
                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                    size: 20,
                  ),
                  onPressed: () {
                    ref.read(authControllerProvider.notifier).logout();
                    context.go(AppRoutes.login);
                  },
                ),
                // User Profile
                if (isMobileWidth)
                  PopupMenuButton<String>(
                    tooltip: 'حساب المستخدم',
                    onSelected: (val) {
                      if (val == 'logout') {
                        ref.read(authControllerProvider.notifier).logout();
                        context.go(AppRoutes.login);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem<String>(
                        enabled: false,
                        child: Text(
                          user?.fullName ?? '',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem<String>(
                        value: 'logout',
                        child: Row(
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              size: 18,
                              color: AppColors.danger,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'تسجيل الخروج',
                              style: TextStyle(color: AppColors.danger),
                            ),
                          ],
                        ),
                      ),
                    ],
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        (user?.fullName.isNotEmpty ?? false)
                            ? user!.fullName[0]
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          user?.fullName ?? '',
                          style: TextStyle(
                            color: isDark
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            (user?.fullName.isNotEmpty ?? false)
                                ? user!.fullName[0]
                                : '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 4),
                // Notifications
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: _showNotifications
                          ? 'إغلاق التنبيهات'
                          : 'التنبيهات والإشعارات',
                      style: IconButton.styleFrom(
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.background,
                      ),
                      icon: Icon(
                        _showNotifications
                            ? Icons.notifications_active
                            : Icons.notifications_outlined,
                        color: _showNotifications
                            ? AppColors.primary
                            : (isDark
                                  ? Colors.white.withValues(alpha: 0.9)
                                  : AppColors.textPrimary),
                        size: 20,
                      ),
                      onPressed: _toggleNotifications,
                    ),
                    if (totalAlerts > 0)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            totalAlerts > 99 ? '99+' : '$totalAlerts',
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
                const SizedBox(width: 2),
                // Theme
                IconButton(
                  tooltip: isDark ? 'تفعيل الوضع الفاتح' : 'تفعيل الوضع الداكن',
                  style: IconButton.styleFrom(
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : AppColors.background,
                  ),
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    color: isDark ? Colors.amber : AppColors.textPrimary,
                    size: 20,
                  ),
                  onPressed: () {
                    p.Provider.of<ThemeProvider>(
                      context,
                      listen: false,
                    ).toggleTheme();
                  },
                ),
                // Refresh
                if (widget.onRefresh != null) ...[
                  const SizedBox(width: 2),
                  _HeaderRefreshButton(onRefresh: widget.onRefresh!),
                ],

                // ── SPACER ──
                const Spacer(),

                // ── RIGHT: Date/Time + Title ──
                if (!isMobileWidth) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: TextDirection.rtl,
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 14,
                          color: isDark
                              ? Colors.white70
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          Formatters.dateTime(DateTime.now()),
                          style: TextStyle(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.9)
                                : AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
                Flexible(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      color: isDark ? Colors.white : AppColors.textPrimary,
                      fontSize: isMobileWidth ? 16 : 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                  ),
                ),
                if (isDrawerNavigation)
                  Builder(
                    builder: (scaffoldContext) => IconButton(
                      icon: const Icon(Icons.menu_rounded),
                      tooltip: 'القائمة',
                      onPressed: () =>
                          Scaffold.of(scaffoldContext).openDrawer(),
                    ),
                  ),
                SizedBox(width: isMobileWidth ? 12 : 20),
              ],
            ),
          ),
        );

        final mainContent = Column(
          children: [
            headerWidget,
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
                      color: isDark ? Colors.white10 : const Color(0xFFE9DDFD),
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
                          'الإجراءات:',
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
        );

        return Scaffold(
          drawer: isDrawerNavigation
              ? Drawer(width: isMobileWidth ? 270 : 280, child: sidebarWidget)
              : null,
          body: Stack(
            children: [
              if (isDrawerNavigation)
                mainContent
              else
                Row(
                  children: [
                    SizedBox(width: sidebarWidth, child: sidebarWidget),
                    Expanded(child: mainContent),
                  ],
                ),

              // Dropdown Notification Panel Overlay
              if (_showNotifications)
                Positioned(
                  top: 55,
                  left: 20,
                  right: isMobileWidth ? 20 : null,
                  child: Material(
                    elevation: 8,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: isMobileWidth ? null : 360,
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
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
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
      },
    );
  }
}

/// Helper function to map customer status strings to UI badge labels and colors.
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

class _HeaderRefreshButton extends StatefulWidget {
  const _HeaderRefreshButton({required this.onRefresh});
  final Future<void> Function() onRefresh;

  @override
  State<_HeaderRefreshButton> createState() => _HeaderRefreshButtonState();
}

class _HeaderRefreshButtonState extends State<_HeaderRefreshButton>
    with SingleTickerProviderStateMixin {
  bool _loading = false;
  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (_loading) return;
    setState(() => _loading = true);
    _animCtrl.repeat();
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _animCtrl.stop();
        _animCtrl.reset();
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: 'تحديث البيانات (F5)',
      style: IconButton.styleFrom(
        backgroundColor: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : AppColors.background,
      ),
      icon: RotationTransition(
        turns: _animCtrl,
        child: Icon(
          Icons.refresh_rounded,
          color: isDark
              ? Colors.white.withValues(alpha: 0.9)
              : AppColors.textPrimary,
          size: 20,
        ),
      ),
      onPressed: _loading ? null : _handleRefresh,
    );
  }
}
