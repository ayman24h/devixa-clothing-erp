import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/printing/model/printer_profile.dart';
import '../../providers/printing_providers.dart';
import '../settings_common.dart';
import 'printer_form_dialog.dart';

/// لوحة الطابعات: كشف طابعات ويندوز + إدارة ملفات تعريف الطابعات (CRUD).
class PrintersPanel extends ConsumerWidget {
  const PrintersPanel({super.key});

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    PrinterProfile? existing,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => PrinterFormDialog(existing: existing),
    );
    if (saved == true) ref.invalidate(printerProfilesListProvider);
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, PrinterProfile p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الطابعة'),
        content: Text('حذف «${p.name}»؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف')),
        ],
      ),
    );
    if (ok == true && p.id != null) {
      await ref.read(printerProfilesRepoProvider).delete(p.id!);
      ref.invalidate(printerProfilesListProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final installed = ref.watch(installedPrintersProvider);
    final profiles = ref.watch(printerProfilesListProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionHeader(
            title: 'الطابعات',
            subtitle: 'الطابعات المكتشفة وملفات التعريف المهيّأة',
            icon: Icons.print_outlined,
            actions: [
              FilledButton.icon(
                onPressed: () => _openForm(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('ملف طابعة جديد'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // ---- Detected Windows printers ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('الطابعات المثبّتة على ويندوز',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(
                        tooltip: 'تحديث',
                        icon: const Icon(Icons.refresh, size: 20),
                        onPressed: () =>
                            ref.invalidate(installedPrintersProvider),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  installed.when(
                    loading: () => const Center(
                        child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    )),
                    error: (e, _) => Text('تعذّر جلب الطابعات: $e',
                        style: const TextStyle(color: AppColors.danger)),
                    data: (list) => list.isEmpty
                        ? const Text('لا توجد طابعات مثبّتة',
                            style: TextStyle(color: AppColors.textSecondary))
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: list
                                .map((p) => Chip(
                                      avatar: Icon(
                                        p.isDefault
                                            ? Icons.star
                                            : Icons.print_outlined,
                                        size: 16,
                                        color: p.isDefault
                                            ? AppColors.warning
                                            : AppColors.textSecondary,
                                      ),
                                      label: Text(p.name),
                                    ))
                                .toList(),
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('ملفات تعريف الطابعات',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          Expanded(
            child: profiles.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
              data: (list) => list.isEmpty
                  ? const SettingsEmpty(
                      message: 'لا توجد ملفات طابعات — أضف واحدة للبدء',
                      icon: Icons.print_disabled_outlined,
                    )
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final p = list[i];
                        return Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.1),
                              child: const Icon(Icons.print,
                                  color: AppColors.primary),
                            ),
                            title: Row(
                              children: [
                                Flexible(child: Text(p.name)),
                                if (p.isDefault) ...[
                                  const SizedBox(width: 8),
                                  SettingsBadge('افتراضي',
                                      color: AppColors.warning),
                                ],
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${p.printerName} • ${paperSizeLabelAr(p.paperFormat.id)} • ${p.dpi}dpi'),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    if (p.capabilities.invoiceSupported)
                                      _capChip('فواتير'),
                                    if (p.capabilities.receiptSupported)
                                      _capChip('إيصالات'),
                                    if (p.capabilities.barcodeSupported)
                                      _capChip('باركود'),
                                    if (p.capabilities.statementSupported)
                                      _capChip('كشوف'),
                                  ],
                                ),
                              ],
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!p.isDefault)
                                  IconButton(
                                    tooltip: 'تعيين كافتراضي',
                                    icon: const Icon(Icons.star_border,
                                        size: 20),
                                    onPressed: () async {
                                      if (p.id != null) {
                                        await ref
                                            .read(printerProfilesRepoProvider)
                                            .setDefault(p.id!);
                                        ref.invalidate(
                                            printerProfilesListProvider);
                                      }
                                    },
                                  ),
                                IconButton(
                                  tooltip: 'تعديل',
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () =>
                                      _openForm(context, ref, existing: p),
                                ),
                                IconButton(
                                  tooltip: 'حذف',
                                  icon: const Icon(Icons.delete_outline,
                                      size: 20, color: AppColors.danger),
                                  onPressed: () => _delete(context, ref, p),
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

  Widget _capChip(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label,
            style: const TextStyle(fontSize: 10, color: AppColors.accent)),
      );
}
