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
    this.category,
  });
  final String id;
  final String label;
  final IconData icon;
  final String? category;
}

/// Reusable master/detail side navigation rail (used by the Settings shell).
class SettingsSideNav extends StatelessWidget {
  const SettingsSideNav({
    super.key,
    this.title,
    required this.entries,
    required this.selectedId,
    required this.onSelect,
    this.width = 240,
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
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        border: Border(
          left: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.border.withValues(alpha: 0.8),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.settings_suggest_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title!,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final e = entries[index];
                final selected = e.id == selectedId;
                final prevCategory = index > 0 ? entries[index - 1].category : null;
                final showCategory = e.category != null && e.category != prevCategory;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showCategory)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                        child: Text(
                          e.category!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white38 : AppColors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => onSelect(e.id),
                          hoverColor: AppColors.primary.withValues(alpha: 0.06),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: selected
                                  ? AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1)
                                  : null,
                              border: selected
                                  ? Border.all(
                                      color: AppColors.primary.withValues(alpha: 0.3),
                                    )
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  e.icon,
                                  size: 20,
                                  color: selected
                                      ? AppColors.primary
                                      : (isDark
                                          ? Colors.white70
                                          : AppColors.textSecondary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    e.label,
                                    style: TextStyle(
                                      color: selected
                                          ? AppColors.primary
                                          : (isDark
                                              ? Colors.white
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
                    ),
                  ],
                );
              },
            ),
          ),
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
