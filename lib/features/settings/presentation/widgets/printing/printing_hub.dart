import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../settings_common.dart';
import 'assignments_panel.dart';
import 'printers_panel.dart';
import 'templates_panel.dart';
import 'test_printing_panel.dart';

/// مركز إدارة الطباعة — master/detail: شريط جانبي فرعي + اللوحة المحددة.
///
/// الأقسام: الطابعات • القوالب • الإسنادات • اختبار الطباعة.
class PrintingHub extends StatefulWidget {
  const PrintingHub({super.key});
  @override
  State<PrintingHub> createState() => _PrintingHubState();
}

class _PrintingHubState extends State<PrintingHub> {
  String _selected = 'printers';

  static const _entries = <SettingsNavEntry>[
    SettingsNavEntry(
        id: 'printers', label: 'الطابعات', icon: Icons.print_outlined),
    SettingsNavEntry(
        id: 'templates', label: 'القوالب', icon: Icons.description_outlined),
    SettingsNavEntry(
        id: 'assignments', label: 'الإسنادات', icon: Icons.link_outlined),
    SettingsNavEntry(id: 'test', label: 'اختبار الطباعة', icon: Icons.print),
  ];

  Widget _panel() {
    switch (_selected) {
      case 'templates':
        return const TemplatesPanel();
      case 'assignments':
        return const AssignmentsPanel();
      case 'test':
        return const TestPrintingPanel();
      case 'printers':
      default:
        return const PrintersPanel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Horizontal Segmented Bar for Printing Sub-Tabs
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            border: Border(
              bottom: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.border,
              ),
            ),
          ),
          child: Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.print_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'إدارة الطباعة',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _entries.map((entry) {
                      final selected = entry.id == _selected;
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => setState(() => _selected = entry.id),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.05)
                                        : AppColors.background),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : (isDark
                                          ? AppColors.darkBorder
                                          : AppColors.border),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    entry.icon,
                                    size: 18,
                                    color: selected
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white70
                                            : AppColors.textSecondary),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    entry.label,
                                    style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : (isDark
                                              ? Colors.white
                                              : AppColors.textPrimary),
                                      fontWeight: selected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Active Sub-panel
        Expanded(child: _panel()),
      ],
    );
  }
}
