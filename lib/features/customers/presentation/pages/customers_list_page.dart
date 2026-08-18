import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/responsive_utils.dart';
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobileLayout = constraints.maxWidth < Breakpoints.mobileMaxWidth;

          return Padding(
            padding: EdgeInsets.all(isMobileLayout ? 12 : 20),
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
                  runSpacing: 8,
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
                  child: asyncList.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('خطأ: $e')),
                    data: (list) => list.isEmpty
                        ? const EmptyState(
                            message: 'لا يوجد عملاء',
                            icon: Icons.people_outline)
                        : isMobileLayout
                            ? _CustomersMobileCards(list: list)
                            : Card(child: _CustomersTable(list: list)),
                  ),
                ),
              ],
            ),
          );
        },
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

class _CustomersMobileCards extends ConsumerWidget {
  const _CustomersMobileCards({required this.list});
  final List<CustomerListEntry> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, index) {
        final c = list[index];
        final badge = customerStatusBadge(c.status);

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
                    Expanded(
                      child: Text(
                        c.fullName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: badge.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badge.label,
                        style: TextStyle(color: badge.color, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'كود: ${c.code} • هاتف: ${c.phone}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                if (c.nationalId != null && c.nationalId!.isNotEmpty)
                  Text(
                    'الرقم القومي: ${c.nationalId}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'عقود نشطة: ${c.activeContracts}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          'المتبقي: ${Formatters.currency(c.remaining)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: c.remaining > 0 ? AppColors.danger : AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => context.push('/customers/${c.id}'),
                          icon: const Icon(Icons.visibility_outlined, size: 16),
                          label: const Text('الملف'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'تعديل',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () async {
                            await context.push('/customers/${c.id}/edit');
                            ref.invalidate(customersListProvider);
                          },
                        ),
                      ],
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
