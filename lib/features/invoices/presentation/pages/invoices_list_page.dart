import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/responsive_utils.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/responsive_table_container.dart';
import '../../domain/entities/invoice.dart';
import '../providers/invoices_providers.dart';

({String label, Color color}) invoiceStatusBadge(String status) {
  switch (status) {
    case 'active':
      return (label: 'نشطة', color: AppColors.success);
    case 'cancelled':
      return (label: 'ملغاة', color: AppColors.danger);
    case 'returned':
      return (label: 'مرتجعة', color: AppColors.warning);
    default:
      return (label: status, color: AppColors.textSecondary);
  }
}

String invoiceTypeLabel(String t) =>
    (t == 'installment' || t == 'credit' || t == 'deferred') ? 'آجل' : 'نقدي';

class InvoicesListPage extends ConsumerWidget {
  const InvoicesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(invoicesListProvider);
    final filter = ref.watch(invoicesFilterProvider);
    final notifier = ref.read(invoicesFilterProvider.notifier);

    return AppScaffold(
      selectedIndex: 2,
      title: 'الفواتير',
      actions: [
        FilledButton.icon(
          onPressed: () => context.go(AppRoutes.sales),
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary, foregroundColor: Colors.white),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('فاتورة جديدة'),
        ),
        const SizedBox(width: 8),
      ],
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobileLayout = constraints.maxWidth < Breakpoints.mobileMaxWidth;

          return Padding(
            padding: EdgeInsets.all(isMobileLayout ? 12 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'بحث برقم الفاتورة أو العميل...',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                        ),
                        onChanged: notifier.setSearch,
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.filledTonal(
                      tooltip: 'تحديث',
                      onPressed: () => ref.invalidate(invoicesListProvider),
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip('الكل', filter.type == null && filter.status == null, () {
                      notifier.setType(null);
                      notifier.setStatus(null);
                    }),
                    _chip('نقدي', filter.type == 'cash',
                        () => notifier.setType(filter.type == 'cash' ? null : 'cash')),
                    _chip('آجل', filter.type == 'installment' || filter.type == 'credit',
                        () => notifier.setType(
                            (filter.type == 'installment' || filter.type == 'credit')
                                ? null
                                : 'installment')),
                    _chip('نشطة', filter.status == 'active',
                        () => notifier.setStatus(
                            filter.status == 'active' ? null : 'active')),
                    _chip('ملغاة', filter.status == 'cancelled',
                        () => notifier.setStatus(
                            filter.status == 'cancelled' ? null : 'cancelled')),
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
                              message: 'لا توجد فواتير',
                              icon: Icons.receipt_long_outlined)
                          : _InvoicesTable(list: list),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) =>
      ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap());
}

class _InvoicesTable extends StatelessWidget {
  const _InvoicesTable({required this.list});
  final List<InvoiceListEntry> list;

  @override
  Widget build(BuildContext context) {
    return ResponsiveTableContainer(
      minWidth: 720,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('رقم الفاتورة')),
          DataColumn(label: Text('التاريخ')),
          DataColumn(label: Text('العميل')),
          DataColumn(label: Text('النوع')),
          DataColumn(label: Text('الإجمالي')),
          DataColumn(label: Text('المتبقي')),
          DataColumn(label: Text('الحالة')),
          DataColumn(label: Text('')),
        ],
        rows: list.map((inv) {
          final badge = invoiceStatusBadge(inv.status);
          return DataRow(
            onSelectChanged: (_) => context.push('/invoices/${inv.id}'),
            cells: [
              DataCell(Text(inv.number)),
              DataCell(Text(Formatters.date(inv.date))),
              DataCell(Text(inv.customer)),
              DataCell(Text(invoiceTypeLabel(inv.type))),
              DataCell(Text(Formatters.currency(inv.total))),
              DataCell(Text(Formatters.currency(inv.remaining),
                  style: TextStyle(
                      color: inv.remaining > 0
                          ? AppColors.danger
                          : AppColors.textSecondary))),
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
              DataCell(IconButton(
                tooltip: 'التفاصيل',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => context.push('/invoices/${inv.id}'),
              )),
            ],
          );
        }).toList(),
      ),
    );
  }
}
