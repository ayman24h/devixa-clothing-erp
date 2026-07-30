import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/supplier.dart';
import '../providers/suppliers_providers.dart';

class SuppliersListPage extends ConsumerWidget {
  const SuppliersListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(suppliersListProvider);
    final filter = ref.watch(suppliersFilterProvider);
    final notifier = ref.read(suppliersFilterProvider.notifier);

    return AppScaffold(
      selectedIndex: 8,
      title: 'الموردون',
      actions: [
        FilledButton.icon(
          onPressed: () async {
            await context.push('/suppliers/new');
            ref.invalidate(suppliersListProvider);
          },
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white),
          icon: const Icon(Icons.local_shipping, size: 18),
          label: const Text('مورد جديد'),
        ),
        const SizedBox(width: 8),
      ],
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'بحث بالكود، الاسم، الهاتف...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: notifier.setSearch,
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: 'تحديث',
                  onPressed: () => ref.invalidate(suppliersListProvider),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                _statusChip(notifier, filter.status, null, 'الكل'),
                _statusChip(notifier, filter.status, 'active', 'نشط'),
                _statusChip(notifier, filter.status, 'archived', 'مؤرشف'),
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
                          message: 'لا يوجد موردون',
                          icon: Icons.local_shipping_outlined)
                      : _SuppliersTable(list: list),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(
      SuppliersFilterNotifier notifier, String? current, String? value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: current == value,
      onSelected: (_) => notifier.setStatus(value),
    );
  }
}

class _SuppliersTable extends ConsumerWidget {
  const _SuppliersTable({required this.list});
  final List<SupplierListEntry> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('الكود')),
            DataColumn(label: Text('الاسم')),
            DataColumn(label: Text('الهاتف')),
            DataColumn(label: Text('العنوان')),
            DataColumn(label: Text('التاريخ')),
            DataColumn(label: Text('الحالة')),
            DataColumn(label: Text('إجراءات')),
          ],
          rows: list.map((s) {
            final badge = _supplierStatusBadge(s.status);
            return DataRow(
              cells: [
                DataCell(Text(s.code)),
                DataCell(Text(s.name)),
                DataCell(Text(s.phone ?? '-')),
                DataCell(Text(s.address ?? '-')),
                DataCell(Text(Formatters.date(s.createdAt))),
                DataCell(Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: badge.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(badge.label,
                      style: TextStyle(color: badge.color, fontSize: 12)),
                )),
                DataCell(Row(
                  children: [
                    IconButton(
                      tooltip: 'عرض الملف',
                      icon: const Icon(Icons.visibility_outlined, size: 20),
                      onPressed: () => context.push('/suppliers/${s.id}'),
                    ),
                    IconButton(
                      tooltip: 'تعديل',
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () async {
                        await context.push('/suppliers/${s.id}/edit');
                        ref.invalidate(suppliersListProvider);
                      },
                    ),
                  ],
                )),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

({String label, Color color}) _supplierStatusBadge(String status) {
  switch (status) {
    case 'active':
      return (label: 'نشط', color: AppColors.success);
    case 'archived':
      return (label: 'مؤرشف', color: AppColors.warning);
    default:
      return (label: status, color: AppColors.textSecondary);
  }
}
