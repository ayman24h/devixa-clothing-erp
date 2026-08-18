import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../domain/entities/inventory.dart';
import '../providers/inventory_providers.dart';
import '../../../../shared/widgets/responsive_table_container.dart';

String movementTypeLabel(String t) {
  switch (t) {
    case 'purchase':
      return 'شراء';
    case 'sale':
      return 'بيع';
    case 'returned':
      return 'مرتجع';
    case 'transfer':
      return 'تحويل';
    case 'adjustment':
      return 'تسوية';
    case 'damage':
      return 'تلف';
    case 'loss':
      return 'فقد';
    default:
      return t;
  }
}

class InventoryPage extends ConsumerWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppScaffold(
      selectedIndex: 7,
      title: 'المخزون',
      actions: [
        OutlinedButton.icon(
          onPressed: () => context.push(AppRoutes.stocktaking),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.qr_code_scanner, size: 18),
          label: const Text('جرد المخزون التفاعلي'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () =>
              showDialog(context: context, builder: (_) => const _AdjustDialog()),
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary, foregroundColor: Colors.white),
          icon: const Icon(Icons.tune, size: 18),
          label: const Text('تسوية مخزون'),
        ),
        const SizedBox(width: 8),
      ],
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            Material(
              color: Theme.of(context).cardColor,
              child: TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor:
                    isDark ? Colors.white70 : AppColors.textSecondary,
                tabs: const [
                  Tab(text: 'نظرة عامة'),
                  Tab(text: 'حركات المخزون'),
                ],
              ),
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _OverviewTab(),
                  _MovementsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(stockOverviewProvider);
    final filter = ref.watch(inventoryFilterProvider);
    final notifier = ref.read(inventoryFilterProvider.notifier);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'بحث بالمنتج أو الكود...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: notifier.setSearch,
                ),
              ),
              const SizedBox(width: 12),
              FilterChip(
                label: const Text('نقص المخزون فقط'),
                selected: filter.onlyLow,
                onSelected: (_) => notifier.toggleLow(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Card(
              child: async.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('خطأ: $e')),
                data: (list) => list.isEmpty
                    ? const EmptyState(
                        message: 'لا توجد بيانات مخزون',
                        icon: Icons.warehouse_outlined)
                    : _OverviewTable(list: list),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewTable extends StatelessWidget {
  const _OverviewTable({required this.list});
  final List<StockOverview> list;

  @override
  Widget build(BuildContext context) {
    return ResponsiveTableContainer(
      minWidth: 700,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('الكود')),
          DataColumn(label: Text('المنتج')),
          DataColumn(label: Text('متاح')),
          DataColumn(label: Text('محجوز')),
          DataColumn(label: Text('مباع')),
          DataColumn(label: Text('تالف/مفقود')),
          DataColumn(label: Text('الإجمالي')),
          DataColumn(label: Text('قيمة المخزون')),
        ],
        rows: list.map((s) {
          return DataRow(cells: [
            DataCell(Text(s.code)),
            DataCell(Text(s.name)),
            DataCell(Text('${s.available}',
                style: TextStyle(
                    color: s.isLow ? AppColors.danger : AppColors.success,
                    fontWeight: FontWeight.bold))),
            DataCell(Text('${s.reserved}')),
            DataCell(Text('${s.sold}')),
            DataCell(Text('${s.damaged}')),
            DataCell(Text('${s.total}')),
            DataCell(Text(Formatters.currency(s.inventoryValue))),
          ]);
        }).toList(),
      ),
    );
  }
}

class _MovementsTab extends ConsumerWidget {
  const _MovementsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(stockMovementsProvider);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'بحث بالمنتج أو السيريال...',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onChanged: (v) => ref.read(movementsSearchProvider.notifier).set(v),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Card(
              child: async.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('خطأ: $e')),
                data: (list) => list.isEmpty
                    ? const EmptyState(
                        message: 'لا توجد حركات مخزون',
                        icon: Icons.swap_vert)
                    : ResponsiveTableContainer(
                        minWidth: 680,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('التاريخ')),
                            DataColumn(label: Text('النوع')),
                            DataColumn(label: Text('المنتج')),
                            DataColumn(label: Text('السيريال')),
                            DataColumn(label: Text('الكمية')),
                            DataColumn(label: Text('الموظف')),
                            DataColumn(label: Text('السبب')),
                          ],
                          rows: list
                              .map((m) => DataRow(cells: [
                                    DataCell(Text(Formatters.dateTime(m.date))),
                                    DataCell(Text(movementTypeLabel(m.type))),
                                    DataCell(Text(m.productName)),
                                    DataCell(Text(m.serialNumber ?? '-')),
                                    DataCell(Text('${m.quantity}')),
                                    DataCell(Text(m.employee)),
                                    DataCell(Text(m.reason ?? '-')),
                                  ]))
                              .toList(),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdjustDialog extends ConsumerStatefulWidget {
  const _AdjustDialog();
  @override
  ConsumerState<_AdjustDialog> createState() => _AdjustDialogState();
}

class _AdjustDialogState extends ConsumerState<_AdjustDialog> {
  final _barcode = TextEditingController();
  final _reason = TextEditingController();
  SerialStatus _status = SerialStatus.damaged;
  bool _busy = false;

  @override
  void dispose() {
    _barcode.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_barcode.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final repo = ref.read(inventoryRepositoryProvider);
    final user = ref.read(authControllerProvider).user;
    final res = await repo.adjust(
      barcode: _barcode.text.trim(),
      newStatus: _status,
      reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
      userId: user?.id,
      branchId: user?.branchId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    res.when(
      success: (sn) {
        ref.invalidate(stockOverviewProvider);
        ref.invalidate(stockMovementsProvider);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تمت تسوية السيريال $sn')));
      },
      failure: (f) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message), backgroundColor: AppColors.danger)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تسوية مخزون'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _barcode,
              autofocus: true,
              decoration: const InputDecoration(
                  labelText: 'باركود / سيريال', isDense: true),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SerialStatus>(
              value: _status,
              decoration:
                  const InputDecoration(labelText: 'الحالة الجديدة', isDense: true),
              items: const [
                DropdownMenuItem(
                    value: SerialStatus.damaged, child: Text('تالف')),
                DropdownMenuItem(value: SerialStatus.lost, child: Text('مفقود')),
                DropdownMenuItem(
                    value: SerialStatus.available, child: Text('متاح')),
                DropdownMenuItem(
                    value: SerialStatus.reserved, child: Text('محجوز')),
              ],
              onChanged: (v) =>
                  setState(() => _status = v ?? SerialStatus.damaged),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              decoration:
                  const InputDecoration(labelText: 'السبب', isDense: true),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('إلغاء')),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('تطبيق'),
        ),
      ],
    );
  }
}
