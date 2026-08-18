import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/responsive_utils.dart';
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
      selectedIndex: 13,
      title: 'المستخدمون',
      actions: [
        FilledButton.icon(
          onPressed: () async {
            await context.push('/users/new');
            ref.invalidate(usersListProvider);
          },
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary, foregroundColor: Colors.white),
          icon: const Icon(Icons.person_add, size: 18),
          label: const Text('مستخدم جديد'),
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
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'تحديث',
                      onPressed: () => ref.invalidate(usersListProvider),
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: asyncList.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('خطأ: $e')),
                    data: (list) => list.isEmpty
                        ? const EmptyState(
                            message: 'لا يوجد مستخدمون', icon: Icons.group_outlined)
                        : isMobileLayout
                            ? _UsersMobileCards(list: list)
                            : Card(child: _UsersTable(list: list)),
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

class _UsersMobileCards extends ConsumerWidget {
  const _UsersMobileCards({required this.list});
  final List<UserEntity> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, index) {
        final u = list[index];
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
                        u.fullName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (u.isActive ? AppColors.success : AppColors.textSecondary)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        u.isActive ? 'نشط' : 'غير نشط',
                        style: TextStyle(
                          color: u.isActive ? AppColors.success : AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'اسم المستخدم: ${u.username} • الدور: ${u.roleName ?? '-'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                if (u.phone != null && u.phone!.isNotEmpty)
                  Text(
                    'الهاتف: ${u.phone}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'آخر دخول: ${u.lastLogin != null ? Formatters.dateTime(u.lastLogin!) : '-'}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'تعديل',
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () async {
                            await context.push('/users/${u.id}/edit');
                            ref.invalidate(usersListProvider);
                          },
                        ),
                        IconButton(
                          tooltip: 'أرشفة',
                          icon: const Icon(Icons.archive_outlined, size: 18, color: AppColors.danger),
                          onPressed: () async {
                            await ref.read(usersRepositoryProvider).archiveUser(u.id);
                            ref.invalidate(usersListProvider);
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

class _UsersTable extends ConsumerWidget {
  const _UsersTable({required this.list});
  final List<UserEntity> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('الاسم')),
            DataColumn(label: Text('اسم المستخدم')),
            DataColumn(label: Text('الدور')),
            DataColumn(label: Text('الهاتف')),
            DataColumn(label: Text('آخر دخول')),
            DataColumn(label: Text('الحالة')),
            DataColumn(label: Text('إجراءات')),
          ],
          rows: list.map((u) => DataRow(cells: [
            DataCell(Text(u.fullName)),
            DataCell(Text(u.username)),
            DataCell(Text(u.roleName ?? '-')),
            DataCell(Text(u.phone ?? '-')),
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
        ),
      ),
    );
  }
}
