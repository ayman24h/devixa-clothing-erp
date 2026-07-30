import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../domain/entities/purchase.dart';
import '../providers/purchases_providers.dart';

class PurchasesListPage extends ConsumerWidget {
  const PurchasesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchasesAsync = ref.watch(purchasesListProvider);
    final filter = ref.watch(purchasesFilterProvider);
    final filterNotifier = ref.read(purchasesFilterProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      selectedIndex: 9,
      title: 'فواتير الشراء',
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            onPressed: () => context.push('/purchases/new'),
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'فاتورة شراء جديدة',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Search & Filter controls
            Card(
              elevation: isDark ? 2 : 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'بحث برقم الفاتورة أو المورد...',
                        prefixIcon: Icon(Icons.search, size: 20),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (val) {
                        filterNotifier.setSearch(val);
                      },
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterChip(
                            context: context,
                            label: 'الكل',
                            selected: filter.paymentMethod == 'all' && filter.status == 'all',
                            onTap: () {
                              filterNotifier.setFilter(filter.copyWith(paymentMethod: 'all', status: 'all'));
                            },
                          ),
                          const SizedBox(width: 8),
                          _filterChip(
                            context: context,
                            label: 'كاش',
                            selected: filter.paymentMethod == 'cash',
                            onTap: () {
                              filterNotifier.setFilter(filter.copyWith(paymentMethod: 'cash'));
                            },
                          ),
                          const SizedBox(width: 8),
                          _filterChip(
                            context: context,
                            label: 'أجل',
                            selected: filter.paymentMethod == 'credit',
                            onTap: () {
                              filterNotifier.setFilter(filter.copyWith(paymentMethod: 'credit'));
                            },
                          ),
                          const SizedBox(width: 8),
                          _filterChip(
                            context: context,
                            label: 'نشطة',
                            selected: filter.status == 'active',
                            onTap: () {
                              filterNotifier.setFilter(filter.copyWith(status: 'active'));
                            },
                          ),
                          const SizedBox(width: 8),
                          _filterChip(
                            context: context,
                            label: 'ملغاة',
                            selected: filter.status == 'cancelled',
                            onTap: () {
                              filterNotifier.setFilter(filter.copyWith(status: 'cancelled'));
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Table content
            Expanded(
              child: Card(
                elevation: isDark ? 2 : 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: purchasesAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, stack) => Center(child: Text('حدث خطأ: $err')),
                  data: (invoices) {
                    if (invoices.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shopping_bag_outlined,
                              size: 64,
                              color: isDark ? Colors.white38 : AppColors.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'لا توجد فواتير شراء',
                              style: TextStyle(
                                color: isDark ? Colors.white60 : AppColors.textSecondary,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: 24,
                          headingRowHeight: 44,
                          dataRowMaxHeight: 52,
                          columns: const [
                            DataColumn(label: SizedBox(width: 24, child: Icon(Icons.check_box_outline_blank, size: 18))),
                            DataColumn(label: Text('رقم الفاتورة', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('التاريخ', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('المورد', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('طريقة الدفع', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('المدفوع', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('المتبقي', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('الحالة', style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(label: Text('إجراءات', style: TextStyle(fontWeight: FontWeight.bold))),
                          ],
                          rows: invoices.map<DataRow>((PurchaseInvoice inv) {
                            final isCash = inv.paymentMethod == 'cash' || inv.paymentMethod == 'كاش';
                            final statusActive = inv.status == 'active';

                            return DataRow(
                              cells: [
                                DataCell(Icon(
                                  Icons.check_box_outline_blank,
                                  size: 18,
                                  color: isDark ? Colors.white38 : AppColors.textSecondary,
                                )),
                                DataCell(
                                  Text(
                                    inv.invoiceNumber,
                                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary),
                                  ),
                                ),
                                DataCell(Text(Formatters.date(inv.invoiceDate))),
                                DataCell(Text(inv.supplierName.isNotEmpty ? inv.supplierName : 'غير محدد')),
                                DataCell(Text(isCash ? 'كاش' : 'أجل')),
                                DataCell(Text(Formatters.currency(inv.total))),
                                DataCell(Text(Formatters.currency(inv.paid))),
                                DataCell(Text(Formatters.currency(inv.remaining))),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusActive ? AppColors.success.withValues(alpha: 0.15) : AppColors.danger.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      statusActive ? 'نشطة' : 'ملغاة',
                                      style: TextStyle(
                                        color: statusActive ? AppColors.success : AppColors.danger,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  IconButton(
                                    icon: Icon(
                                      Icons.chevron_left,
                                      color: isDark ? Colors.white60 : AppColors.textSecondary,
                                    ),
                                    onPressed: () => context.push('/purchases/${inv.id}'),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip({
    required BuildContext context,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: isDark ? AppColors.primary.withValues(alpha: 0.3) : const Color(0xFFEDE9FE),
      labelStyle: TextStyle(
        color: selected
            ? (isDark ? Colors.white : const Color(0xFF7C3AED))
            : (isDark ? Colors.white70 : AppColors.textPrimary),
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? AppColors.primary : (isDark ? Colors.white12 : AppColors.border),
        ),
      ),
    );
  }
}
