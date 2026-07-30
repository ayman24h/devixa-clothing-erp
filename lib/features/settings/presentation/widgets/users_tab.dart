import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../users/presentation/providers/users_providers.dart';

class UsersTab extends ConsumerWidget {
  const UsersTab({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(usersListProvider);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('إدارة المستخدمين', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          FilledButton.icon(
            onPressed: () async { await context.push('/users/new'); ref.invalidate(usersListProvider); },
            icon: const Icon(Icons.person_add, size: 18), label: const Text('مستخدم جديد'),
          ),
        ]),
        const SizedBox(height: 16),
        Expanded(child: Card(child: asyncList.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('خطأ: $e')),
          data: (list) => list.isEmpty
            ? const EmptyState(message: 'لا يوجد مستخدمون', icon: Icons.group_outlined)
            : SingleChildScrollView(child: SizedBox(width: double.infinity, child: DataTable(
              columns: const [
                DataColumn(label: Text('الاسم')), DataColumn(label: Text('اسم المستخدم')),
                DataColumn(label: Text('الدور')), DataColumn(label: Text('الحالة')),
                DataColumn(label: Text('إجراءات')),
              ],
              rows: list.map((u) => DataRow(cells: [
                DataCell(Text(u.fullName)), DataCell(Text(u.username)),
                DataCell(Text(u.roleName ?? '-')),
                DataCell(Text(u.isActive ? 'نشط' : 'غير نشط')),
                DataCell(Row(children: [
                  IconButton(tooltip: 'تعديل', icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () async { await context.push('/users/${u.id}/edit'); ref.invalidate(usersListProvider); }),
                  IconButton(tooltip: 'أرشفة', icon: const Icon(Icons.archive_outlined, size: 20, color: AppColors.danger),
                    onPressed: () async { await ref.read(usersRepositoryProvider).archiveUser(u.id); ref.invalidate(usersListProvider); }),
                ])),
              ])).toList(),
            ))),
        ))),
      ]),
    );
  }
}
