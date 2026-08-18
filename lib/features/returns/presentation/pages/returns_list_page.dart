import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/responsive_table_container.dart';
import '../../domain/entities/return_entity.dart';
import '../providers/returns_providers.dart';

class ReturnsListPage extends ConsumerWidget {
  const ReturnsListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(returnsListProvider);
    final filter = ref.watch(returnsFilterProvider);
    final notifier = ref.read(returnsFilterProvider.notifier);

    return AppScaffold(
      selectedIndex: 3,
      title: 'المرتجعات',
      actions: [
        FilledButton.icon(
          onPressed: () => context.push('/returns/new'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('طلب مرتجع جديد'),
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
                      hintText: 'بحث برقم المرتجع، الفاتورة، أو العميل...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: notifier.setSearch,
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: 'تحديث',
                  onPressed: () => ref.invalidate(returnsListProvider),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ChipFilter(label: 'الكل', value: 'all', current: filter.status ?? 'all', notifier: notifier),
                  const SizedBox(width: 8),
                  _ChipFilter(label: 'قيد الانتظار', value: 'pending', current: filter.status ?? 'all', notifier: notifier),
                  const SizedBox(width: 8),
                  _ChipFilter(label: 'موافق عليه', value: 'approved', current: filter.status ?? 'all', notifier: notifier),
                  const SizedBox(width: 8),
                  _ChipFilter(label: 'مرفوض', value: 'rejected', current: filter.status ?? 'all', notifier: notifier),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                child: asyncList.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('خطأ: $e')),
                  data: (list) => list.isEmpty
                      ? const EmptyState(message: 'لا توجد طلبات مرتجع', icon: Icons.assignment_return_outlined)
                      : _ReturnsTable(list: list),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipFilter extends StatelessWidget {
  const _ChipFilter({
    required this.label,
    required this.value,
    required this.current,
    required this.notifier,
  });
  final String label;
  final String value;
  final String current;
  final ReturnsFilterNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: current == value,
      onSelected: (_) => notifier.setStatus(value),
    );
  }
}

class _ReturnsTable extends ConsumerWidget {
  const _ReturnsTable({required this.list});
  final List<ReturnListEntry> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ResponsiveTableContainer(
      minWidth: 700,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('رقم المرتجع')),
          DataColumn(label: Text('التاريخ')),
          DataColumn(label: Text('رقم الفاتورة')),
          DataColumn(label: Text('العميل')),
          DataColumn(label: Text('الأصناف')),
          DataColumn(label: Text('السبب')),
          DataColumn(label: Text('الحالة')),
          DataColumn(label: Text('إجراءات')),
        ],
        rows: list.map((r) {
          final badge = _returnStatusBadge(r.status);
          return DataRow(
            cells: [
              DataCell(Text(r.returnNumber)),
              DataCell(Text(Formatters.date(r.returnDate))),
              DataCell(Text(r.invoiceNumber)),
              DataCell(Text(r.customerName)),
              DataCell(Text('${r.itemsCount}')),
              DataCell(Text(r.reason ?? '-')),
              DataCell(Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: badge.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(badge.label, style: TextStyle(color: badge.color, fontSize: 12)),
              )),
              DataCell(IconButton(
                tooltip: 'عرض التفاصيل',
                icon: const Icon(Icons.visibility_outlined, size: 20),
                onPressed: () => context.push('/returns/${r.id}'),
              )),
            ],
          );
        }).toList(),
      ),
    );
  }
}

({String label, Color color}) _returnStatusBadge(String status) {
  switch (status) {
    case 'pending':
      return (label: 'قيد الانتظار', color: AppColors.warning);
    case 'approved':
      return (label: 'موافق عليه', color: AppColors.success);
    case 'rejected':
      return (label: 'مرفوض', color: AppColors.danger);
    default:
      return (label: status, color: AppColors.textSecondary);
  }
}
