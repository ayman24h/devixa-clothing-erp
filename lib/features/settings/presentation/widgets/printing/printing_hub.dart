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

    return Row(
      children: [
        Container(
          width: 200,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E2C) : AppColors.background,
            border: Border(
              left: BorderSide(
                color: isDark ? Colors.white10 : AppColors.border,
              ),
            ),
          ),
          child: SettingsSideNav(
            title: 'إدارة الطباعة',
            width: 200,
            entries: _entries,
            selectedId: _selected,
            onSelect: (id) => setState(() => _selected = id),
          ),
        ),
        VerticalDivider(
          width: 1,
          color: isDark ? Colors.white10 : AppColors.border,
        ),
        Expanded(child: _panel()),
      ],
    );
  }
}
