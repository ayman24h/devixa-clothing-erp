import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Shared, reusable Settings UI primitives — used across every settings panel
/// so spacing, headers and empty states never get duplicated.

/// Arabic label for a document-type token.
String documentTypeLabelAr(String token) {
  switch (token) {
    case 'sales_invoice':
      return 'فاتورة مبيعات';
    case 'installment_receipt':
      return 'إيصال تقسيط';
    case 'customer_statement':
      return 'كشف حساب عميل';
    case 'barcode_label':
      return 'ملصق باركود';
    case 'purchase_invoice':
      return 'فاتورة شراء';
    case 'payment_receipt':
      return 'إيصال دفع';
    default:
      return token;
  }
}

/// Arabic label for a paper-size token.
String paperSizeLabelAr(String token) {
  switch (token) {
    case 'receipt_80':
      return 'حراري 80mm';
    case 'receipt_58':
      return 'حراري 58mm';
    case 'a4':
    case 'a4_portrait':
      return 'A4';
    case 'a4_landscape':
      return 'A4 أفقي';
    case 'a5':
      return 'A5';
    case 'label_40x30':
      return 'ملصق 40×30';
    case 'label_50x40':
      return 'ملصق 50×40';
    case 'label_60x40':
      return 'ملصق 60×40';
    case 'label_100x150':
      return 'ملصق 100×150';
    case 'custom':
      return 'مخصص';
    default:
      return token;
  }
}

/// Section header: title + optional subtitle + trailing actions.
class SettingsSectionHeader extends StatelessWidget {
  const SettingsSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.icon,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        ...actions,
      ],
    );
  }
}

/// Small pill badge (e.g. "افتراضي", "نشط").
class SettingsBadge extends StatelessWidget {
  const SettingsBadge(this.label, {super.key, this.color = AppColors.primary});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// A single entry in a [SettingsSideNav].
class SettingsNavEntry {
  const SettingsNavEntry({
    required this.id,
    required this.label,
    required this.icon,
  });
  final String id;
  final String label;
  final IconData icon;
}

/// Reusable master/detail side navigation rail (used by the Settings shell and
/// by the Printing hub). Keeps nav styling in ONE place — no duplication.
class SettingsSideNav extends StatelessWidget {
  const SettingsSideNav({
    super.key,
    this.title,
    required this.entries,
    required this.selectedId,
    required this.onSelect,
    this.width = 232,
  });

  final String? title;
  final List<SettingsNavEntry> entries;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final double width;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: width,
      color: isDark ? const Color(0xFF1E1E2C) : AppColors.surface,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(
                title!,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ...entries.map((e) {
            final selected = e.id == selectedId;
            return InkWell(
              onTap: () => onSelect(e.id),
              child: Container(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : null,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 22,
                      color: selected ? AppColors.primary : Colors.transparent,
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      e.icon,
                      size: 20,
                      color: selected
                          ? AppColors.primary
                          : (isDark ? Colors.white70 : AppColors.textSecondary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        e.label,
                        style: TextStyle(
                          color: selected
                              ? AppColors.primary
                              : (isDark ? Colors.white70 : AppColors.textPrimary),
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Simple empty-state placeholder for panels.
class SettingsEmpty extends StatelessWidget {
  const SettingsEmpty({super.key, required this.message, required this.icon});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 48,
            color: isDark
                ? Colors.white38
                : AppColors.textSecondary.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              color: isDark ? Colors.white70 : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
