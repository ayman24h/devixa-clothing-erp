import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../domain/entities/settings_entities.dart';
import '../../providers/printing_providers.dart';
import '../../providers/settings_providers.dart';
import '../settings_common.dart';
import 'template_form_dialog.dart';

/// لوحة قوالب الطباعة — إدارة ديناميكية (إنشاء/تعديل/حذف/افتراضي).
class TemplatesPanel extends ConsumerWidget {
  const TemplatesPanel({super.key});

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    PrintTemplateEntity? existing,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => TemplateFormDialog(existing: existing),
    );
    if (saved == true) {
      ref.invalidate(printTemplatesProvider);
      ref.invalidate(corePrintTemplatesProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(printTemplatesProvider);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionHeader(
            title: 'قوالب الطباعة',
            subtitle: 'قوالب ديناميكية مخزّنة بقاعدة البيانات لكل نوع مستند',
            icon: Icons.description_outlined,
            actions: [
              FilledButton.icon(
                onPressed: () => _openForm(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('قالب جديد'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
              data: (list) => list.isEmpty
                  ? const SettingsEmpty(
                      message: 'لا توجد قوالب — أضف قالبًا للبدء',
                      icon: Icons.description_outlined,
                    )
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final t = list[i];
                        return Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.1),
                              child: const Icon(Icons.description_outlined,
                                  color: AppColors.primary),
                            ),
                            title: Row(
                              children: [
                                Flexible(child: Text(t.name)),
                                if (t.isDefault) ...[
                                  const SizedBox(width: 8),
                                  SettingsBadge('افتراضي'),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              '${documentTypeLabelAr(t.documentType)} • ${paperSizeLabelAr(t.paperSize)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!t.isDefault)
                                  IconButton(
                                    tooltip: 'تعيين كافتراضي',
                                    icon:
                                        const Icon(Icons.star_border, size: 20),
                                    onPressed: () async {
                                      if (t.id != null) {
                                        await ref
                                            .read(settingsRepositoryProvider)
                                            .setDefaultPrintTemplate(
                                                t.id!, t.documentType);
                                        ref.invalidate(printTemplatesProvider);
                                        ref.invalidate(
                                            corePrintTemplatesProvider);
                                      }
                                    },
                                  ),
                                IconButton(
                                  tooltip: 'تعديل',
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () =>
                                      _openForm(context, ref, existing: t),
                                ),
                                IconButton(
                                  tooltip: 'حذف',
                                  icon: const Icon(Icons.delete_outline,
                                      size: 20, color: AppColors.danger),
                                  onPressed: () async {
                                    if (t.id == null) return;
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('حذف القالب'),
                                        content: Text('حذف «${t.name}»؟'),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('إلغاء')),
                                          FilledButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              child: const Text('حذف')),
                                        ],
                                      ),
                                    );
                                    if (ok == true) {
                                      await ref
                                          .read(settingsRepositoryProvider)
                                          .deletePrintTemplate(t.id!);
                                      ref.invalidate(printTemplatesProvider);
                                      ref.invalidate(corePrintTemplatesProvider);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
