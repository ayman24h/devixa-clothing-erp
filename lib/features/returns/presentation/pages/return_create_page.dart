import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/return_entity.dart';
import '../providers/returns_providers.dart';

class ReturnCreatePage extends ConsumerWidget {
  const ReturnCreatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final createState = ref.watch(returnCreateControllerProvider);

    return AppScaffold(
      selectedIndex: 3,
      title: 'إنشاء مرتجع',
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Step indicator
            _StepIndicator(
                hasInvoice: createState.selectedInvoiceId != null,
                hasItems: createState.selectedItems.isNotEmpty),
            const SizedBox(height: 20),
            Expanded(
              child: createState.selectedInvoiceId == null
                  ? _InvoiceSearchStep(ref: ref)
                  : _ItemSelectionStep(ref: ref),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.hasInvoice, required this.hasItems});
  final bool hasInvoice;
  final bool hasItems;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _step(1, 'اختيار الفاتورة', hasInvoice),
        const _Connector(),
        _step(2, 'اختيار الأصناف', hasItems),
        const _Connector(),
        _step(3, 'السبب والاعتماد', hasItems),
      ],
    );
  }

  Widget _step(int n, String label, bool done) {
    return Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: done ? AppColors.success : AppColors.primary,
          child: Text('$n',
              style: const TextStyle(color: Colors.white, fontSize: 14)),
        ),
        const SizedBox(width: 8),
        Text(label,
            style: TextStyle(
                color: done ? AppColors.success : AppColors.textPrimary,
                fontWeight: done ? FontWeight.bold : FontWeight.normal)),
      ],
    );
  }
}

class _Connector extends StatelessWidget {
  const _Connector();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: AppColors.border,
    );
  }
}

// ---- Step 1: Invoice Search ----

class _InvoiceSearchStep extends ConsumerWidget {
  const _InvoiceSearchStep({required this.ref});
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchResults = ref.watch(invoiceSearchProvider);
    final controller = ref.read(returnCreateControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          decoration: const InputDecoration(
            hintText: 'ابحث برقم الفاتورة أو اسم العميل...',
            prefixIcon: Icon(Icons.search),
            isDense: true,
          ),
          onChanged: (v) => setInvoiceSearchQuery(ref, v),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Card(
            child: searchResults.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
              data: (list) => list.isEmpty
                  ? const EmptyState(
                      message: 'ابحث عن فاتورة لبدء المرتجع',
                      icon: Icons.receipt_long_outlined)
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final inv = list[i];
                        return ListTile(
                          leading: const Icon(Icons.receipt_long,
                              color: AppColors.primary),
                          title: Text(inv.invoiceNumber),
                          subtitle: Text(
                              '${inv.customerName} • ${Formatters.date(inv.date)} • ${Formatters.currency(inv.total)}'),
                          trailing: Text('${inv.itemsCount} صنف'),
                          onTap: () {
                            controller.selectInvoice(
                              inv.id,
                              inv.invoiceNumber,
                              null,
                              inv.customerName,
                            );
                          },
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---- Step 2: Item Selection + Reason + Submit ----

class _ItemSelectionStep extends ConsumerWidget {
  const _ItemSelectionStep({required this.ref});
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final createState = ref.watch(returnCreateControllerProvider);
    final controller = ref.read(returnCreateControllerProvider.notifier);
    final invoiceId = createState.selectedInvoiceId!;
    final asyncItems = ref.watch(invoiceItemsForReturnProvider(invoiceId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selected invoice bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(Icons.receipt_long, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text('الفاتورة: ${createState.selectedInvoiceNumber}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 12),
              Text(createState.selectedCustomerName ?? '',
                  style: const TextStyle(color: AppColors.textSecondary)),
              const Spacer(),
              TextButton.icon(
                onPressed: () => controller.reset(),
                icon: const Icon(Icons.change_circle_outlined, size: 18),
                label: const Text('تغيير'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Items list
        Expanded(
          flex: 3,
          child: Card(
            child: asyncItems.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
              data: (items) => items.isEmpty
                  ? const EmptyState(
                      message: 'لا توجد أصناف في هذه الفاتورة',
                      icon: Icons.inventory_outlined)
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final item = items[i];
                        final selected = createState.selectedItems.any(
                            (s) => s.invoiceItemId == item.invoiceItemId);
                        return _ItemTile(
                          item: item,
                          selected: selected,
                          onToggle: () {
                            if (item.alreadyReturned) return;
                            controller.toggleItem(ReturnSelectedItem(
                              invoiceItemId: item.invoiceItemId,
                              serialId: item.serialId,
                              productId: item.productId,
                              productName: item.productName,
                              serialNumber: item.serialNumber,
                            ));
                          },
                        );
                      },
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Reason field
        TextField(
          decoration: const InputDecoration(
            labelText: 'سبب الاسترجاع (اختياري)',
            isDense: true,
          ),
          maxLines: 2,
          onChanged: controller.setReason,
        ),
        const SizedBox(height: 12),
        // Error message
        if (createState.error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(createState.error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 13)),
          ),
        // Submit bar
        Row(
          children: [
            Text('${createState.selectedItems.length} صنف محدد',
                style: const TextStyle(color: AppColors.textSecondary)),
            const Spacer(),
            FilledButton.icon(
              onPressed: createState.canSubmit
                  ? () async {
                      final id = await controller.submit();
                      if (id != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('تم إنشاء المرتجع قيد الانتظار'),
                              backgroundColor: AppColors.success),
                        );
                        context.go('/returns/$id');
                      }
                    }
                  : null,
              icon: createState.isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check, size: 18),
              label: const Text('إنشاء المرتجع'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.item,
    required this.selected,
    required this.onToggle,
  });
  final InvoiceItemForReturn item;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Checkbox(
        value: selected,
        onChanged: item.alreadyReturned ? null : (_) => onToggle(),
      ),
      title: Text(item.productName),
      subtitle: Text(
          'الكود: ${item.productCode} • السيريال: ${item.serialNumber ?? '-'} • ${Formatters.currency(item.price)}'),
      trailing: item.alreadyReturned
          ? const Chip(
              label: Text('تم استرجاعه'),
              avatar: Icon(Icons.block, size: 16),
            )
          : null,
      onTap: onToggle,
    );
  }
}
