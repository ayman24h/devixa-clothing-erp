import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../widgets/appearance_tab.dart';
import '../widgets/backup_tab.dart';
import '../widgets/company_tab.dart';
import '../widgets/developer_support_tab.dart';
import '../widgets/license_tab.dart';
import '../widgets/printing/printing_hub.dart';
import '../widgets/settings_common.dart';
import '../widgets/users_tab.dart';
import '../../../audit/presentation/pages/audit_page.dart';

/// صفحة الإعدادات — master/detail: شريط أقسام جانبي + المحتوى.
///
/// الأقسام: الشركة • المستخدمون • الطباعة • المظهر • النسخ الاحتياطي • الترخيص • المطور والدعم الفني.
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
      id: 'company',
      label: 'بيانات الشركة',
      icon: Icons.business_outlined,
      category: 'عامة',
    ),
    SettingsNavEntry(
      id: 'users',
      label: 'المستخدمون والأدوار',
      icon: Icons.group_outlined,
      category: 'عامة',
    ),
    SettingsNavEntry(
      id: 'printing',
      label: 'إدارة الطباعة',
      icon: Icons.print_outlined,
      category: 'النظام والمخرجات',
    ),
    SettingsNavEntry(
      id: 'appearance',
      label: 'المظهر والألوان',
      icon: Icons.palette_outlined,
      category: 'النظام والمخرجات',
    ),
    SettingsNavEntry(
      id: 'backup',
      label: 'النسخ الاحتياطي',
      icon: Icons.backup_outlined,
      category: 'البيانات والترخيص',
    ),
    SettingsNavEntry(
      id: 'audit',
      label: 'سجل التدقيق والأمان',
      icon: Icons.security_outlined,
      category: 'البيانات والترخيص',
    ),
    SettingsNavEntry(
      id: 'license',
      label: 'الترخيص والنظام',
      icon: Icons.verified_user_outlined,
      category: 'البيانات والترخيص',
    ),
    SettingsNavEntry(
      id: 'developer',
      label: 'المطور والدعم الفني',
      icon: Icons.code_rounded,
      category: 'الدعم والمساعدة',
    ),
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
      case 'audit':
        return const AuditPage(isEmbedded: true);
      case 'license':
        return const LicenseTab();
      case 'developer':
        return const DeveloperSupportTab();
      case 'company':
      default:
        return const CompanyTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      selectedIndex: 13,
      title: 'الإعدادات',
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSideNav(
            title: 'الإعدادات',
            width: 230,
            entries: _entries,
            selectedId: _selected,
            onSelect: (id) => setState(() => _selected = id),
          ),
          Expanded(child: _content()),
        ],
      ),
    );
  }
}
