import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/user_entity.dart';
import '../providers/users_providers.dart';

class UsersListPage extends ConsumerWidget {
  const UsersListPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(usersListProvider);
    return AppScaffold(
      selectedIndex: 12, title: 'المستخدمون',
      actions: [
        FilledButton.icon(
          onPressed: () async { await context.push('/users/new'); ref.invalidate(usersListProvider); },
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
          icon: const Icon(Icons.person_add, size: 18), label: const Text('مستخدم جديد'),
        ),
        const SizedBox(width: 8),
      ],
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconButton.filledTonal(
            tooltip: 'تحديث', onPressed: () => ref.invalidate(usersListProvider),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(height: 16),
          Expanded(child: Card(child: asyncList.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('خطأ: $e')),
            data: (list) => list.isEmpty
              ? const EmptyState(message: 'لا يوجد مستخدمون', icon: Icons.group_outlined)
              : _UsersTable(list: list),
          ))),
        ]),
      ),
    );
  }
}

class _UsersTable extends ConsumerWidget {
  const _UsersTable({required this.list});
  final List<UserEntity> list;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(child: SizedBox(width: double.infinity, child: DataTable(
      columns: const [
        DataColumn(label: Text('الاسم')), DataColumn(label: Text('اسم المستخدم')),
        DataColumn(label: Text('الدور')), DataColumn(label: Text('الهاتف')),
        DataColumn(label: Text('آخر دخول')), DataColumn(label: Text('الحالة')),
        DataColumn(label: Text('إجراءات')),
      ],
      rows: list.map((u) => DataRow(cells: [
        DataCell(Text(u.fullName)), DataCell(Text(u.username)),
        DataCell(Text(u.roleName ?? '-')), DataCell(Text(u.phone ?? '-')),
        DataCell(Text(u.lastLogin != null ? Formatters.dateTime(u.lastLogin!) : '-')),
        DataCell(Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: (u.isActive ? AppColors.success : AppColors.textSecondary).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(u.isActive ? 'نشط' : 'غير نشط',
            style: TextStyle(color: u.isActive ? AppColors.success : AppColors.textSecondary, fontSize: 12)),
        )),
        DataCell(Row(children: [
          IconButton(tooltip: 'تعديل', icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: () async { await context.push('/users/${u.id}/edit'); ref.invalidate(usersListProvider); }),
          IconButton(tooltip: 'أرشفة', icon: const Icon(Icons.archive_outlined, size: 20, color: AppColors.danger),
            onPressed: () async { await ref.read(usersRepositoryProvider).archiveUser(u.id); ref.invalidate(usersListProvider); }),
        ])),
      ])).toList(),
    )));
  }
}
