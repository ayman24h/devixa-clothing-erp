import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../providers/products_providers.dart';

/// حوار إدارة التصنيفات و الماركات.
class ManageLookupsDialog extends ConsumerWidget {
  const ManageLookupsDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 600;
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isMobile ? constraints.maxWidth * 0.94 : 640,
              maxHeight: 560,
            ),
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(tabs: [
                    Tab(text: 'التصنيفات'),
                    Tab(text: 'الماركات'),
                  ]),
                  Expanded(
                    child: TabBarView(children: [
                      _LookupTab(isCategory: true),
                      _LookupTab(isCategory: false),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('إغلاق'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LookupTab extends ConsumerStatefulWidget {
  const _LookupTab({required this.isCategory});
  final bool isCategory;

  @override
  ConsumerState<_LookupTab> createState() => _LookupTabState();
}

class _LookupTabState extends ConsumerState<_LookupTab> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    final repo = ref.read(productsRepositoryProvider);
    if (widget.isCategory) {
      await repo.addCategory(name);
      ref.invalidate(categoriesProvider);
    } else {
      await repo.addBrand(name);
      ref.invalidate(brandsProvider);
    }
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final async = widget.isCategory
        ? ref.watch(categoriesProvider)
        : ref.watch(brandsProvider);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: widget.isCategory
                        ? 'اسم التصنيف الجديد'
                        : 'اسم الماركة الجديدة',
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
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('$e')),
              data: (items) => items.isEmpty
                  ? const Center(child: Text('لا توجد عناصر'))
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final it = items[i];
                        return ListTile(
                          dense: true,
                          title: Text(it.name),
                          subtitle: Text(it.code),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.danger, size: 20),
                            onPressed: () async {
                              final repo =
                                  ref.read(productsRepositoryProvider);
                              if (widget.isCategory) {
                                await repo.archiveCategory(it.id);
                                ref.invalidate(categoriesProvider);
                              } else {
                                await repo.archiveBrand(it.id);
                                ref.invalidate(brandsProvider);
                              }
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
