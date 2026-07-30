import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../widgets/appearance_tab.dart';
import '../widgets/backup_tab.dart';
import '../widgets/company_tab.dart';
import '../widgets/license_tab.dart';
import '../widgets/printing/printing_hub.dart';
import '../widgets/settings_common.dart';
import '../widgets/users_tab.dart';

/// صفحة الإعدادات — master/detail: شريط أقسام جانبي + المحتوى.
///
/// الأقسام: الشركة • المستخدمون • الطباعة (لوحة إدارة متكاملة) • المظهر •
/// النسخ الاحتياطي • الترخيص.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key, this.initialTab});
  final String? initialTab;

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialTab ?? 'company';
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != null && widget.initialTab != oldWidget.initialTab) {
      setState(() => _selected = widget.initialTab!);
    }
  }

  static const _entries = <SettingsNavEntry>[
    SettingsNavEntry(
        id: 'company', label: 'الشركة', icon: Icons.business_outlined),
    SettingsNavEntry(
        id: 'users', label: 'المستخدمون', icon: Icons.group_outlined),
    SettingsNavEntry(id: 'printing', label: 'الطباعة', icon: Icons.print_outlined),
    SettingsNavEntry(
        id: 'appearance', label: 'المظهر', icon: Icons.palette_outlined),
    SettingsNavEntry(
        id: 'backup', label: 'النسخ الاحتياطي', icon: Icons.backup_outlined),
    SettingsNavEntry(
        id: 'license', label: 'الترخيص', icon: Icons.verified_user_outlined),
  ];

  Widget _content() {
    switch (_selected) {
      case 'users':
        return const UsersTab();
      case 'printing':
        return const PrintingHub();
      case 'appearance':
        return const AppearanceTab();
      case 'backup':
        return const BackupTab();
      case 'license':
        return const LicenseTab();
      case 'company':
      default:
        return const CompanyTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      selectedIndex: 13,
      title: 'الإعدادات',
      body: Row(
        children: [
          SettingsSideNav(
            title: 'الإعدادات',
            entries: _entries,
            selectedId: _selected,
            onSelect: (id) => setState(() => _selected = id),
          ),
          VerticalDivider(
            width: 1,
            color: isDark ? Colors.white10 : AppColors.border,
          ),
          Expanded(child: _content()),
        ],
      ),
    );
  }
}
