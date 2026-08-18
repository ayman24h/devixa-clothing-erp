import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/responsive_utils.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../providers/stocktaking_providers.dart';

class StocktakingPage extends ConsumerStatefulWidget {
  const StocktakingPage({super.key});

  @override
  ConsumerState<StocktakingPage> createState() => _StocktakingPageState();
}

class _StocktakingPageState extends ConsumerState<StocktakingPage> {
  final _barcodeController = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(activeStocktakeProvider.notifier).initializeStocktake();
    });
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleBarcodeSubmit(String val) {
    if (val.trim().isEmpty) return;
    final found = ref.read(activeStocktakeProvider.notifier).scanCode(val.trim());
    _barcodeController.clear();
    _focusNode.requestFocus();

    if (!found) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('الصنف "$val" غير موجود في قائمة الجرد'),
          backgroundColor: AppColors.warning,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _finalize() async {
    final state = ref.read(activeStocktakeProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اعتماد وتسوية الجرد المخزني'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('هل أنت متأكد من حفظ نتائج الجرد المخزني الحالية؟'),
            const SizedBox(height: 12),
            Text('• إجمالي الفعلي: ${state.totalActual} قطعة'),
            Text('• إجمالي الدفتري: ${state.totalExpected} قطعة'),
            Text(
              '• الفارق الإجمالي: ${state.totalDifferenceQty} قطعة (القيمة: ${Formatters.currency(state.totalDifferenceValue)})',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: state.totalDifferenceQty == 0
                    ? AppColors.success
                    : (state.totalDifferenceQty > 0 ? Colors.green : AppColors.danger),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('تأكيد واعتماد')),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await ref.read(activeStocktakeProvider.notifier).finalizeStocktake();
      if (mounted && success) {
        ref.read(activeStocktakeProvider.notifier).initializeStocktake();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم اعتماد وتوثيق جلسة الجرد المخزني بنجاح'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(activeStocktakeProvider);

    return AppScaffold(
      selectedIndex: 7, // Inventory / Stocktaking
      title: 'جرد وتسوية المخزون التفاعلي (Stocktaking)',
      actions: [
        FilledButton.icon(
          onPressed: state.items.isEmpty || state.isLoading ? null : _finalize,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
          ),
          icon: const Icon(Icons.check_circle, size: 18),
          label: const Text('اعتماد وحفظ الجرد'),
        ),
        const SizedBox(width: 8),
      ],
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < Breakpoints.mobileMaxWidth;

          return Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 20),
            child: Column(
              children: [
                // Top Bar: Barcode Scanner & Quick Stats
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _barcodeController,
                                focusNode: _focusNode,
                                autofocus: true,
                                onSubmitted: _handleBarcodeSubmit,
                                decoration: InputDecoration(
                                  hintText: 'امسح الباركود أو ابحث عن كود/اسم الصنف ثم اضغط Enter...',
                                  prefixIcon: const Icon(Icons.qr_code_scanner, color: AppColors.primary),
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: () => _handleBarcodeSubmit(_barcodeController.text),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _buildStatItem('إجمالي المتوقع (دفتري)', '${state.totalExpected} قطعة', Colors.blueGrey),
                            const SizedBox(width: 16),
                            _buildStatItem('إجمالي الفعلي (المحصور)', '${state.totalActual} قطعة', AppColors.primary),
                            const SizedBox(width: 16),
                            _buildStatItem(
                              'صافي الفرق',
                              '${state.totalDifferenceQty} قطعة',
                              state.totalDifferenceQty == 0
                                  ? AppColors.success
                                  : (state.totalDifferenceQty > 0 ? Colors.green : AppColors.danger),
                            ),
                            const SizedBox(width: 16),
                            _buildStatItem(
                              'قيمة الفروقات',
                              Formatters.currency(state.totalDifferenceValue),
                              state.totalDifferenceValue == 0
                                  ? AppColors.success
                                  : (state.totalDifferenceValue > 0 ? Colors.green : AppColors.danger),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Table
                Expanded(
                  child: state.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : state.items.isEmpty
                          ? const EmptyState(
                              icon: Icons.inventory_2_outlined,
                              message: 'لا توجد أصناف في المخزن لبدء الجرد',
                            )
                          : Card(
                              child: ListView.separated(
                                itemCount: state.items.length,
                                separatorBuilder: (_, _) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final item = state.items[index];
                                  final diff = item.difference;

                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: (diff == 0
                                              ? Colors.grey.shade200
                                              : (diff > 0 ? Colors.green.shade50 : Colors.red.shade50)),
                                      child: Icon(
                                        diff == 0
                                            ? Icons.inventory
                                            : (diff > 0 ? Icons.add_circle : Icons.remove_circle),
                                        color: diff == 0
                                            ? Colors.grey.shade600
                                            : (diff > 0 ? Colors.green : AppColors.danger),
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                        const SizedBox(width: 10),
                                        Text('(${item.productCode})', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                      ],
                                    ),
                                    subtitle: Text(
                                      'المتوقع: ${item.expectedQty} | سعر التكلفة: ${Formatters.currency(item.purchasePrice)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // Counter buttons
                                        IconButton(
                                          icon: const Icon(Icons.remove_circle_outline),
                                          onPressed: item.actualQty > 0
                                              ? () {
                                                  ref.read(activeStocktakeProvider.notifier).updateActualQty(
                                                        item.productId,
                                                        item.actualQty - 1,
                                                      );
                                                }
                                              : null,
                                        ),
                                        Container(
                                          width: 50,
                                          padding: const EdgeInsets.symmetric(vertical: 6),
                                          decoration: BoxDecoration(
                                            border: Border.all(color: AppColors.border),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '${item.actualQty}',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.add_circle_outline),
                                          color: AppColors.primary,
                                          onPressed: () {
                                            ref.read(activeStocktakeProvider.notifier).updateActualQty(
                                                  item.productId,
                                                  item.actualQty + 1,
                                                );
                                          },
                                        ),
                                        const SizedBox(width: 16),
                                        SizedBox(
                                          width: 100,
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                diff == 0
                                                    ? 'مطابق'
                                                    : (diff > 0 ? '+$diff زيادة' : '$diff عجز'),
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: diff == 0
                                                      ? AppColors.success
                                                      : (diff > 0 ? Colors.green : AppColors.danger),
                                                ),
                                              ),
                                              if (diff != 0)
                                                Text(
                                                  Formatters.currency(item.differenceValue),
                                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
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

  Widget _buildStatItem(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
