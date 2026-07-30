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
    (Icons.group_outlined, 'المستخدمون', AppPermissions.usersView),
    (Icons.settings_outlined, 'الإعدادات', AppPermissions.settingsView),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settingsAsync = ref.watch(appSettingsProvider);
    // تصفية العناصر حسب الصلاحيات
    final visibleItems = <int>[];
    for (var i = 0; i < items.length; i++) {
      final hasPermission = permissions.isEmpty ||
          permissions.contains(items[i].$3) ||
          AppPermissions.isAdmin(permissions);
      final shouldAlwaysShow = i == 2 || i == 9; // الفواتير والمشتريات
      if (hasPermission || shouldAlwaysShow) {
        visibleItems.add(i);
      }
    }

    final textStyle = TextStyle(
      color: isDark ? Colors.white : AppColors.textPrimary,
      fontWeight: FontWeight.bold,
      fontSize: 16,
    );

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
        border: Border(
          left: BorderSide(
            color: isDark ? Colors.white10 : AppColors.border,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  blurRadius: 10,
                  spreadRadius: 1,
                  offset: const Offset(0, 2),
                ),
              ],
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
                        errorBuilder: (_, __, ___) => Image.asset(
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
          const SizedBox(height: 8),
          settingsAsync.when(
            loading: () => Text(
              AppConstants.appName,
              style: textStyle,
            ),
            error: (_, __) => Text(
              AppConstants.appName,
              style: textStyle,
            ),
            data: (settings) => Text(
              settings != null
                  ? AppConstants.companyDisplayName(settings.companyName)
                  : AppConstants.appName,
              style: textStyle,
            ),
          ),
          const Divider(height: 24),
          Expanded(
            child: ListView.builder(
              itemCount: visibleItems.length,
              itemBuilder: (context, idx) {
                final i = visibleItems[idx];
                final selected = i == selectedIndex;
                return ListTile(
                  leading: Icon(
                    items[i].$1,
                    color: selected
                        ? AppColors.primary
                        : (isDark ? Colors.white70 : AppColors.textSecondary),
                    size: 22,
                  ),
                  title: Text(
                    items[i].$2,
                    style: TextStyle(
                      color: selected
                          ? AppColors.primary
                          : (isDark ? Colors.white70 : AppColors.textPrimary),
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  selected: selected,
                  selectedTileColor: AppColors.primary.withValues(alpha: 0.12),
                  onTap: () => onSelect?.call(i, items[i].$2),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
