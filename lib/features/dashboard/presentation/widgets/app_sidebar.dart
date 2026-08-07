import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/permissions/app_permissions.dart';
import '../../../settings/presentation/providers/settings_providers.dart';

/// الشريط الجانبي الأيمن (قائمة الوحدات) — أبيض مع نص أسود، مع تصفية حسب الصلاحيات.
class AppSidebar extends ConsumerWidget {
  const AppSidebar({
    super.key,
    this.selectedIndex = 0,
    this.onSelect,
    this.permissions = const [],
  });

  final int selectedIndex;
  final void Function(int index, String label)? onSelect;
  final List<String> permissions;

  /// عناصر القائمة: (أيقونة, عنوان, صلاحية مطلوبة)
  static const items = <(IconData, String, String)>[
    (Icons.dashboard_outlined, 'الرئيسية', AppPermissions.dashboardView),
    (Icons.point_of_sale_outlined, 'المبيعات', AppPermissions.salesView),
    (Icons.receipt_long_outlined, 'الفواتير', AppPermissions.invoicesView),
    (Icons.assignment_return_outlined, 'المرتجعات', AppPermissions.returnsView),
    (Icons.calendar_month_outlined, 'الأقساط', AppPermissions.installmentsView),
    (Icons.people_outline, 'العملاء', AppPermissions.customersView),
    (Icons.inventory_2_outlined, 'المنتجات', AppPermissions.productsView),
    (Icons.warehouse_outlined, 'المخزون', AppPermissions.inventoryView),
    (Icons.local_shipping_outlined, 'الموردون', AppPermissions.suppliersView),
    (Icons.shopping_bag_outlined, 'المشتريات', AppPermissions.purchasesView),
    (Icons.money_off_outlined, 'المصروفات', AppPermissions.expensesView),
    (Icons.bar_chart_outlined, 'التقارير', AppPermissions.reportsView),
    (Icons.settings_outlined, 'الإعدادات', AppPermissions.settingsView),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsAsync = ref.watch(appSettingsProvider);
    // تصفية العناصر حسب الصلاحيات
    final visibleItems = <int>[];
    for (var i = 0; i < items.length; i++) {
      final hasPermission =
          permissions.isEmpty ||
          permissions.contains(items[i].$3) ||
          AppPermissions.isAdmin(permissions);
      final shouldAlwaysShow = i == 2 || i == 9; // الفواتير والمشتريات
      if (hasPermission || shouldAlwaysShow) {
        visibleItems.add(i);
      }
    }

    final textStyle = TextStyle(
      color: isDark ? Colors.white : AppColors.textPrimary,
      fontWeight: FontWeight.w800,
      fontSize: 16,
    );

    final sidebarBg = isDark ? AppColors.darkSurface : Colors.white;
    final borderBg = isDark
        ? AppColors.darkBorder
        : AppColors.border.withValues(alpha: 0.8);

    return Container(
      decoration: BoxDecoration(
        color: sidebarBg,
        border: Border(left: BorderSide(color: borderBg, width: 1)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 20),
          // Logo & Branding Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF00E676)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 12,
                        spreadRadius: 1,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: ClipOval(
                      child: Builder(
                        builder: (context) {
                          final logoPath = settingsAsync.value?.logo;
                          if (logoPath != null && logoPath.trim().isNotEmpty) {
                            final logoFile = File(logoPath);
                            if (logoFile.existsSync()) {
                              return Image.file(
                                logoFile,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Image.asset(
                                  'assets/images/app_icon.png',
                                  fit: BoxFit.cover,
                                ),
                              );
                            }
                          }
                          return Image.asset(
                            'assets/images/app_icon.png',
                            fit: BoxFit.cover,
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: settingsAsync.when(
                              loading: () => Text(
                                AppConstants.appName,
                                style: textStyle,
                                overflow: TextOverflow.ellipsis,
                              ),
                              error: (_, _) => Text(
                                AppConstants.appName,
                                style: textStyle,
                                overflow: TextOverflow.ellipsis,
                              ),
                              data: (settings) => Text(
                                settings != null
                                    ? AppConstants.companyDisplayName(
                                        settings.companyName,
                                      )
                                    : AppConstants.appName,
                                style: textStyle,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.neonAccent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'ERP',
                              style: TextStyle(
                                color: Colors.black87,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'إدارة متكاملة',
                        style: TextStyle(
                          color: isDark
                              ? Colors.white54
                              : AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: borderBg),
          const SizedBox(height: 12),
          // Sidebar Items Navigation
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              itemCount: visibleItems.length,
              itemBuilder: (context, idx) {
                final i = visibleItems[idx];
                final selected = i == selectedIndex;
                final item = items[i];

                return Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelect?.call(i, item.$2),
                      hoverColor: AppColors.primary.withValues(alpha: 0.06),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: selected
                              ? AppColors.primary.withValues(
                                  alpha: isDark ? 0.2 : 0.1,
                                )
                              : null,
                          border: selected
                              ? Border.all(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.3,
                                  ),
                                )
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.$1,
                              color: selected
                                  ? AppColors.primary
                                  : (isDark
                                        ? Colors.white70
                                        : AppColors.textSecondary),
                              size: 21,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.$2,
                                style: TextStyle(
                                  color: selected
                                      ? AppColors.primary
                                      : (isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.9,
                                              )
                                            : AppColors.textPrimary),
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (selected)
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
