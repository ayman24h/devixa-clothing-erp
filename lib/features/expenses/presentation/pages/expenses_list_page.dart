import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/responsive_utils.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/expense.dart';
import '../providers/expenses_providers.dart';
import '../widgets/manage_categories_dialog.dart';

class ExpensesListPage extends ConsumerWidget {
  const ExpensesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(expensesListProvider);
    final asyncSummary = ref.watch(expenseMonthlySummaryProvider);
    final asyncCategories = ref.watch(expenseCategoriesProvider);
    final filter = ref.watch(expensesFilterProvider);
    final notifier = ref.read(expensesFilterProvider.notifier);

    return AppScaffold(
      selectedIndex: 10,
      title: 'المصروفات',
      actions: [
        OutlinedButton.icon(
          onPressed: () => context.push(AppRoutes.vaults),
          style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.border)),
          icon: const Icon(Icons.account_balance_outlined, size: 18),
          label: const Text('الخزائن والورديات'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const ManageCategoriesDialog(),
          ),
          style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.border)),
          icon: const Icon(Icons.category_outlined, size: 18),
          label: const Text('التصنيفات'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () async {
            await context.push('/expenses/new');
            ref.invalidate(expensesListProvider);
            ref.invalidate(expenseMonthlySummaryProvider);
          },
          style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary),
          icon: const Icon(Icons.money_off, size: 18),
          label: const Text('مصروف جديد'),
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
                // Monthly summary card
                asyncSummary.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (summary) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.account_balance_wallet,
                              color: AppColors.danger, size: 28),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('مصروفات الشهر الحالي',
                                  style: TextStyle(
                                      color: AppColors.textSecondary, fontSize: 12)),
                              Text(Formatters.currency(summary.total),
                                  style: const TextStyle(
                                      fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          if (!isMobileLayout && summary.byCategory.isNotEmpty) ...[
                            const Spacer(),
                            Expanded(
                              child: Wrap(
                                spacing: 12,
                                children: summary.byCategory.take(3).map((c) {
                                  return Chip(
                                    label: Text(
                                        '${c.categoryName}: ${Formatters.currency(c.amount)}',
                                        style: const TextStyle(fontSize: 11)),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Search + filters
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'بحث برقم المصروف، التصنيف، الموظف، ملاحظات...',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                        ),
                        onChanged: notifier.setSearch,
                      ),
                    ),
                    const SizedBox(width: 12),
                    asyncCategories.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (cats) => DropdownButton<int?>(
                        value: filter.categoryId,
                        hint: const Text('التصنيف'),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('الكل'),
                          ),
                          ...cats.map((c) => DropdownMenuItem<int?>(
                                value: c.id,
                                child: Text(c.name),
                              )),
                        ],
                        onChanged: (v) => notifier.setCategory(v),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.filledTonal(
                      tooltip: 'تحديث',
                      onPressed: () {
                        ref.invalidate(expensesListProvider);
                        ref.invalidate(expenseMonthlySummaryProvider);
                      },
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: asyncList.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('خطأ: $e')),
                    data: (list) => list.isEmpty
                        ? const EmptyState(
                            message: 'لا توجد مصروفات',
                            icon: Icons.money_off_outlined)
                        : isMobileLayout
                            ? _ExpensesMobileCards(list: list)
                            : Card(child: _ExpensesTable(list: list)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ExpensesMobileCards extends ConsumerWidget {
  const _ExpensesMobileCards({required this.list});
  final List<ExpenseListEntry> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, index) {
        final e = list[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'كود: ${e.code}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      Formatters.date(e.date),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'التصنيف: ${e.categoryName ?? '-'}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                if (e.notes != null && e.notes!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'ملاحظات: ${e.notes}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      Formatters.currency(e.amount),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.danger,
                      ),
                    ),
                    Text(
                      'الموظف: ${e.employeeName}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ExpensesTable extends ConsumerWidget {
  const _ExpensesTable({required this.list});
  final List<ExpenseListEntry> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('رقم المصروف')),
            DataColumn(label: Text('التاريخ')),
            DataColumn(label: Text('التصنيف')),
            DataColumn(label: Text('المبلغ')),
            DataColumn(label: Text('الموظف')),
            DataColumn(label: Text('ملاحظات')),
          ],
          rows: list.map((e) {
            return DataRow(
              cells: [
                DataCell(Text(e.code)),
                DataCell(Text(Formatters.date(e.date))),
                DataCell(Text(e.categoryName ?? '-')),
                DataCell(Text(Formatters.currency(e.amount),
                    style: const TextStyle(
                        color: AppColors.danger, fontWeight: FontWeight.w600))),
                DataCell(Text(e.employeeName)),
                DataCell(Text(e.notes ?? '-')),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
