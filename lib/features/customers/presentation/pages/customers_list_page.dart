import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/customer.dart';
import '../providers/customers_providers.dart';

class CustomersListPage extends ConsumerWidget {
  const CustomersListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(customersListProvider);
    final filter = ref.watch(customersFilterProvider);
    final notifier = ref.read(customersFilterProvider.notifier);

    return AppScaffold(
      selectedIndex: 5,
      title: 'العملاء',
      actions: [
        FilledButton.icon(
          onPressed: () async {
            await context.push(AppRoutes.customerNew);
            ref.invalidate(customersListProvider);
          },
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white),
          icon: const Icon(Icons.person_add_alt, size: 18),
          label: const Text('عميل جديد'),
        ),
        const SizedBox(width: 8),
      ],
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // شريط البحث و الفلاتر
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'بحث بالاسم، الهاتف، الرقم القومي، الكود...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: notifier.setSearch,
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: 'تحديث',
                  onPressed: () => ref.invalidate(customersListProvider),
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
                _statusChip(notifier, filter.status, 'inactive', 'غير نشط'),
                _statusChip(notifier, filter.status, 'archived', 'مؤرشف'),
                FilterChip(
                  label: const Text('عليه متأخرات'),
                  selected: filter.onlyOverdue,
                  onSelected: (_) => notifier.toggleOverdue(),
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
                          message: 'لا يوجد عملاء',
                          icon: Icons.people_outline)
                      : _CustomersTable(list: list),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(CustomersFilterNotifier notifier, String? current,
      String? value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: current == value,
      onSelected: (_) => notifier.setStatus(value),
    );
  }
}

class _CustomersTable extends ConsumerWidget {
  const _CustomersTable({required this.list});
  final List<CustomerListEntry> list;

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
            DataColumn(label: Text('الرقم القومي')),
            DataColumn(label: Text('عقود نشطة')),
            DataColumn(label: Text('المتبقي')),
            DataColumn(label: Text('الحالة')),
            DataColumn(label: Text('إجراءات')),
          ],
          rows: list.map((c) {
            final badge = customerStatusBadge(c.status);
            return DataRow(
              cells: [
                DataCell(Text(c.code)),
                DataCell(Text(c.fullName)),
                DataCell(Text(c.phone)),
                DataCell(Text(c.nationalId ?? '-')),
                DataCell(Text('${c.activeContracts}')),
                DataCell(Text(Formatters.currency(c.remaining),
                    style: TextStyle(
                        color: c.remaining > 0
                            ? AppColors.danger
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w600))),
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
                      onPressed: () =>
                          context.push('/customers/${c.id}'),
                    ),
                    IconButton(
                      tooltip: 'تعديل',
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () async {
                        await context.push('/customers/${c.id}/edit');
                        ref.invalidate(customersListProvider);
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
