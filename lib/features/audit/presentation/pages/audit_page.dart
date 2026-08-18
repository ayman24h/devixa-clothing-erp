import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/responsive_utils.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../providers/audit_providers.dart';

class AuditPage extends ConsumerWidget {
  final bool isEmbedded;

  const AuditPage({super.key, this.isEmbedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncLogs = ref.watch(auditLogsProvider);
    final filter = ref.watch(auditFilterProvider);
    final notifier = ref.read(auditFilterProvider.notifier);

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < Breakpoints.mobileMaxWidth;

        return Padding(
          padding: EdgeInsets.all(isMobile ? 12 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filter bar
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Icon(Icons.filter_alt_outlined, color: AppColors.primary),
                      const Text('تصفية حسب:', style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(
                        width: 200,
                        child: DropdownButtonFormField<String?>(
                          value: filter.module,
                          decoration: const InputDecoration(
                            labelText: 'القسم / الوحدة',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          items: const [
                            DropdownMenuItem(value: null, child: Text('جميع الأقسام')),
                            DropdownMenuItem(value: 'المبيعات والفواتير', child: Text('المبيعات والفواتير')),
                            DropdownMenuItem(value: 'المشتريات والموردين', child: Text('المشتريات والموردين')),
                            DropdownMenuItem(value: 'المخزون والجرد', child: Text('المخزون والجرد')),
                            DropdownMenuItem(value: 'الخزينة والورديات', child: Text('الخزينة والورديات')),
                            DropdownMenuItem(value: 'المصروفات', child: Text('المصروفات')),
                            DropdownMenuItem(value: 'العملاء والتقسيط', child: Text('العملاء والتقسيط')),
                            DropdownMenuItem(value: 'إعدادات النظام', child: Text('إعدادات النظام')),
                          ],
                          onChanged: (val) {
                            notifier.setModule(val);
                            ref.invalidate(auditLogsProvider);
                          },
                        ),
                      ),
                      if (filter.module != null || filter.userId != null || filter.fromDate != null)
                        TextButton.icon(
                          onPressed: () {
                            notifier.reset();
                            ref.invalidate(auditLogsProvider);
                          },
                          icon: const Icon(Icons.clear, size: 16),
                          label: const Text('إعادة ضبط'),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Table / List
              Expanded(
                child: asyncLogs.when(
                  data: (logs) {
                    if (logs.isEmpty) {
                      return const EmptyState(
                        icon: Icons.history_edu,
                        message: 'لا توجد أنشطة مسجلة مطابقة للبحث',
                      );
                    }

                    return Card(
                      child: ListView.separated(
                        itemCount: logs.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = logs[index];
                          final log = item.log;
                          final user = item.user;

                          final actionIcon = switch (log.action) {
                            var a when a.contains('حذف') => Icons.delete_outline,
                            var a when a.contains('إلغاء') => Icons.cancel_outlined,
                            var a when a.contains('تعديل') => Icons.edit_outlined,
                            var a when a.contains('إضافة') || a.contains('فتح') => Icons.add_circle_outline,
                            _ => Icons.info_outline,
                          };

                          final actionColor = switch (log.action) {
                            var a when a.contains('حذف') || a.contains('إلغاء') => AppColors.danger,
                            var a when a.contains('تعديل') => AppColors.warning,
                            var a when a.contains('إضافة') || a.contains('فتح') => AppColors.success,
                            _ => AppColors.primary,
                          };

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: actionColor.withValues(alpha: 0.1),
                              child: Icon(actionIcon, color: actionColor, size: 20),
                            ),
                            title: Row(
                              children: [
                                Text(log.action, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(log.module, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                ),
                                if (log.affectedRecord != null) ...[
                                  const SizedBox(width: 8),
                                  Text('(${log.affectedRecord})', style: const TextStyle(fontSize: 12, color: AppColors.primary)),
                                ],
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (log.newValue != null)
                                    Text(log.newValue!, style: const TextStyle(fontSize: 12)),
                                  Text(
                                    'المستخدم: ${user?.fullName ?? 'النظام'} | ${Formatters.dateTime(log.createdAt)}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('حدث خطأ في تحميل السجل: $e')),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (isEmbedded) {
      return content;
    }

    return AppScaffold(
      selectedIndex: 13, // Settings / System
      title: 'سجل النشاط والتدقيق',
      actions: [
        IconButton(
          tooltip: 'تحديث السجل',
          onPressed: () => ref.invalidate(auditLogsProvider),
          icon: const Icon(Icons.refresh),
        ),
        const SizedBox(width: 8),
      ],
      body: content,
    );
  }
}
