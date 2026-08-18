import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/printing/print_data_models.dart';
import '../../../../core/printing/manager/print_manager.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/entities/serial.dart';
import '../providers/serials_providers.dart';
import '../widgets/serial_dialogs.dart';

import '../../../../shared/widgets/responsive_table_container.dart';

({String label, Color color}) serialStatusBadge(String status) {
  switch (status) {
    case 'available':
      return (label: 'متاح', color: AppColors.success);
    case 'reserved':
      return (label: 'محجوز', color: AppColors.info);
    case 'sold':
      return (label: 'مباع', color: AppColors.primary);
    case 'returned':
      return (label: 'مرتجع', color: AppColors.warning);
    case 'damaged':
      return (label: 'تالف', color: AppColors.danger);
    case 'lost':
      return (label: 'مفقود', color: AppColors.danger);
    default:
      return (label: status, color: AppColors.textSecondary);
  }
}

class SerialsListPage extends ConsumerWidget {
  const SerialsListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(serialsListProvider);
    final counts = ref.watch(serialStatusCountsProvider);
    final products = ref.watch(serialsProductsProvider);
    final filter = ref.watch(serialsFilterProvider);
    final notifier = ref.read(serialsFilterProvider.notifier);

    return AppScaffold(
      selectedIndex: 6,
      title: 'سيريالات المنتجات',
      actions: [
        OutlinedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const UpdatePrefixDialog(),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.info,
            side: const BorderSide(color: AppColors.info),
          ),
          icon: const Icon(Icons.edit_note, size: 18),
          label: const Text('تعديل بادئة'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const ScanSerialsDialog(),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.barcode_reader, size: 18),
          label: const Text('مسح المورد'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const ImportSerialsDialog(),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.upload_file, size: 18),
          label: const Text('استيراد'),
        ),
        const SizedBox(width: 8),
        asyncList.maybeWhen(
          data: (list) => OutlinedButton.icon(
            onPressed: list.isEmpty
                ? null
                : () async {
                    final settings = await ref.read(appSettingsProvider.future);
                    if (context.mounted) {
                      await printBarcodesFor(
                        list
                            .map(
                              (s) =>
                                  (serial: s.serialNumber, product: s.productName),
                            )
                            .toList(),
                        context,
                        settings,
                      );
                    }
                  },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.border),
            ),
            icon: const Icon(Icons.print, size: 18),
            label: const Text('طباعة الكل'),
          ),
          orElse: () => const SizedBox.shrink(),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const GenerateSerialsDialog(),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
          ),
          icon: const Icon(Icons.qr_code_2, size: 18),
          label: const Text('توليد سيريالات'),
        ),
        const SizedBox(width: 8),
      ],
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            counts.maybeWhen(
              data: (m) => Wrap(
                spacing: 8,
                children: [
                  _countChip(
                    notifier,
                    filter.status,
                    null,
                    'الكل',
                    m.values.fold(0, (a, b) => a + b),
                  ),
                  for (final st in [
                    'available',
                    'sold',
                    'reserved',
                    'returned',
                    'damaged',
                    'lost',
                  ])
                    _countChip(
                      notifier,
                      filter.status,
                      st,
                      serialStatusBadge(st).label,
                      m[st] ?? 0,
                    ),
                ],
              ),
              orElse: () => const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'بحث بالسيريال أو الباركود...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: notifier.setSearch,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 240,
                  child: products.maybeWhen(
                    data: (list) => DropdownButtonFormField<int?>(
                      value: filter.productId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'المنتج',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('كل المنتجات'),
                        ),
                        ...list.map(
                          (p) => DropdownMenuItem<int?>(
                            value: p.id,
                            child: Text(p.name),
                          ),
                        ),
                      ],
                      onChanged: notifier.setProduct,
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: 'تحديث',
                  onPressed: () {
                    ref.invalidate(serialsListProvider);
                    ref.invalidate(serialStatusCountsProvider);
                  },
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                child: asyncList.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('خطأ: $e')),
                  data: (list) => list.isEmpty
                      ? const EmptyState(
                          message: 'لا توجد سيريالات',
                          icon: Icons.qr_code_2,
                        )
                      : _SerialsTable(list: list),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _countChip(
    SerialsFilterNotifier notifier,
    String? current,
    String? value,
    String label,
    int count,
  ) {
    return ChoiceChip(
      label: Text('$label ($count)'),
      selected: current == value,
      onSelected: (_) => notifier.setStatus(value),
    );
  }
}

class _SerialsTable extends ConsumerWidget {
  const _SerialsTable({required this.list});
  final List<SerialEntry> list;

  Future<void> _printBarcode(BuildContext context, WidgetRef ref, SerialEntry s) async {
    final settings = await ref.read(appSettingsProvider.future);
    await sl<PrintManager>().printLabels([
      BarcodeLabelData(
        productName: s.productName,
        barcode: s.serialNumber,
        serialNumber: s.serialNumber,
        companyName: settings?.companyName,
      ),
    ], context: context, appSettings: settings);
  }

  Future<void> _changeStatus(
    BuildContext context,
    WidgetRef ref,
    SerialEntry s,
  ) async {
    final result = await showDialog<SerialStatus>(
      context: context,
      builder: (context) {
        SerialStatus temp = SerialStatus.values.firstWhere(
          (e) => e.value == s.status,
          orElse: () => SerialStatus.available,
        );
        return AlertDialog(
          title: Text('تغيير حالة: ${s.serialNumber}'),
          content: StatefulBuilder(
            builder: (context, setLocal) => DropdownButton<SerialStatus>(
              value: temp,
              isExpanded: true,
              items: SerialStatus.values
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(serialStatusBadge(e.value).label),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setLocal(() => temp = v ?? temp),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, temp),
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );
    if (result != null) {
      await ref.read(serialsRepositoryProvider).changeStatus(s.id, result);
      ref.invalidate(serialsListProvider);
      ref.invalidate(serialStatusCountsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ResponsiveTableContainer(
      minWidth: 650,
      child: DataTable(
          columns: const [
            DataColumn(label: Text('السيريال')),
            DataColumn(label: Text('الباركود')),
            DataColumn(label: Text('المنتج')),
            DataColumn(label: Text('الحالة')),
            DataColumn(label: Text('تاريخ الإدخال')),
            DataColumn(label: Text('إجراءات')),
          ],
          rows: list.map((s) {
            final badge = serialStatusBadge(s.status);
            return DataRow(
              cells: [
                DataCell(Text(s.serialNumber)),
                DataCell(Text(s.barcode)),
                DataCell(Text(s.productName)),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badge.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badge.label,
                      style: TextStyle(color: badge.color, fontSize: 12),
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    s.purchaseDate == null
                        ? '-'
                        : Formatters.date(s.purchaseDate!),
                  ),
                ),
                DataCell(
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'طباعة باركود',
                        icon: const Icon(Icons.print_outlined, size: 20),
                        onPressed: () => _printBarcode(context, ref, s),
                      ),
                      IconButton(
                        tooltip: 'تغيير الحالة',
                        icon: const Icon(Icons.sync_alt, size: 20),
                        onPressed: () => _changeStatus(context, ref, s),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
    );
  }
}
