import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../providers/expenses_providers.dart';

/// حوار إدارة تصنيفات المصروفات (إضافة / أرشفة).
class ManageCategoriesDialog extends ConsumerWidget {
  const ManageCategoriesDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 600;
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isMobile ? constraints.maxWidth * 0.92 : 480,
              maxHeight: 480,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.category_outlined, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Text('تصنيفات المصروفات',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(child: _CategoriesTab(ref: ref)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CategoriesTab extends ConsumerStatefulWidget {
  const _CategoriesTab({required this.ref});
  final WidgetRef ref;

  @override
  ConsumerState<_CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends ConsumerState<_CategoriesTab> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    final repo = widget.ref.read(expensesRepositoryProvider);
    await repo.addCategory(name);
    widget.ref.invalidate(expenseCategoriesProvider);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final async = widget.ref.watch(expenseCategoriesProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    hintText: 'اسم التصنيف الجديد',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _add, child: const Text('إضافة')),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) => items.isEmpty
                  ? const Center(child: Text('لا توجد تصنيفات'))
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final it = items[i];
                        return ListTile(
                          dense: true,
                          title: Text(it.name),
                          subtitle: Text(it.description ?? '-'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.danger, size: 20),
                            onPressed: () async {
                              final repo =
                                  widget.ref.read(expensesRepositoryProvider);
                              await repo.archiveCategory(it.id);
                              widget.ref.invalidate(expenseCategoriesProvider);
                            },
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
