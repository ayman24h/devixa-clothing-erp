import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/product.dart';
import '../providers/products_providers.dart';
import '../widgets/manage_lookups_dialog.dart';

class ProductsListPage extends ConsumerWidget {
  const ProductsListPage({super.key});

  Future<void> _exportProductsToExcel(
    BuildContext context,
    List<ProductListEntry> list,
  ) async {
    try {
      final excel = Excel.createExcel();
      final sheet = excel['المنتجات'];
      excel.delete('Sheet1');

      sheet.appendRow([
        TextCellValue('الكود'),
        TextCellValue('اسم المنتج'),
        TextCellValue('التصنيف'),
        TextCellValue('الماركة'),
        TextCellValue('سعر البيع النقدي'),
        TextCellValue('سعر الشراء'),
        TextCellValue('الضمان (أشهر)'),
        TextCellValue('الكمية المتاحة'),
      ]);

      for (final p in list) {
        sheet.appendRow([
          TextCellValue(p.code),
          TextCellValue(p.name),
          TextCellValue(p.categoryName ?? ''),
          TextCellValue(p.brandName ?? ''),
          DoubleCellValue(p.cashPrice),
          DoubleCellValue(p.purchasePrice),
          IntCellValue(p.warrantyMonths),
          IntCellValue(p.available),
        ]);
      }

      final fileBytes = excel.save();
      if (fileBytes == null) return;

      final String? outputFile = await FilePicker.saveFile(
        dialogTitle: 'تصدير المنتجات إلى ملف Excel',
        fileName:
            'Devixa_Products_${DateTime.now().millisecondsSinceEpoch}.xlsx',
        allowedExtensions: ['xlsx'],
        type: FileType.custom,
      );

      if (outputFile != null) {
        final file = File(outputFile);
        await file.writeAsBytes(fileBytes);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تصدير ${list.length} منتج إلى Excel بنجاح!'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء التصدير: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _importProductsFromExcel(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final bytes = result.files.first.bytes;
      if (bytes == null) {
        final path = result.files.first.path;
        if (path != null) {
          final file = File(path);
          final fileBytes = await file.readAsBytes();
          if (context.mounted) {
            await _processExcelBytes(context, ref, fileBytes);
          }
        }
        return;
      }

      if (context.mounted) {
        await _processExcelBytes(context, ref, bytes);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء قراءة ملف Excel: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _processExcelBytes(
    BuildContext context,
    WidgetRef ref,
    List<int> bytes,
  ) async {
    final excel = Excel.decodeBytes(bytes);
    final repo = ref.read(productsRepositoryProvider);
    int importedCount = 0;

    for (final table in excel.tables.keys) {
      final sheet = excel.tables[table];
      if (sheet == null) continue;

      for (int i = 1; i < sheet.maxRows; i++) {
        final row = sheet.rows[i];
        if (row.isEmpty) continue;

        final nameCell = row.length > 1
            ? row[1]?.value?.toString()
            : row.first?.value?.toString();
        if (nameCell == null || nameCell.trim().isEmpty) continue;

        final codeCell = row.isNotEmpty ? row[0]?.value?.toString() ?? '' : '';
        final cashPriceVal = row.length > 4
            ? double.tryParse(row[4]?.value?.toString() ?? '0') ?? 0.0
            : 0.0;
        final purchasePriceVal = row.length > 5
            ? double.tryParse(row[5]?.value?.toString() ?? '0') ?? 0.0
            : 0.0;
        final warrantyVal = row.length > 6
            ? int.tryParse(row[6]?.value?.toString() ?? '12') ?? 12
            : 12;

        final nextCode = codeCell.isNotEmpty ? codeCell : await repo.nextCode();

        await repo.addProduct(
          Product(
            code: nextCode,
            name: nameCell.trim(),
            cashPrice: cashPriceVal,
            purchasePrice: purchasePriceVal,
            warrantyMonths: warrantyVal,
            minStock: 5,
            status: 'active',
          ),
        );
        importedCount++;
      }
    }

    ref.invalidate(productsListProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم استيراد $importedCount منتج جديد بنجاح!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(productsListProvider);
    final categories = ref.watch(categoriesProvider);
    final filter = ref.watch(productsFilterProvider);
    final notifier = ref.read(productsFilterProvider.notifier);

    return AppScaffold(
      selectedIndex: 6,
      title: 'المنتجات',
      actions: [
        OutlinedButton.icon(
          onPressed: () => _importProductsFromExcel(context, ref),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.success,
            side: const BorderSide(color: AppColors.success),
          ),
          icon: const Icon(Icons.file_upload_outlined, size: 18),
          label: const Text('استيراد إكسيل'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () {
            final currentList = asyncList.value ?? [];
            _exportProductsToExcel(context, currentList);
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.info,
            side: const BorderSide(color: AppColors.info),
          ),
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: const Text('تصدير إكسيل'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () => context.push('/serials'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.qr_code_2, size: 18),
          label: const Text('السيريالات'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const ManageLookupsDialog(),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.category_outlined, size: 18),
          label: const Text('تصنيفات/ماركات'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () async {
            await context.push('/products/new');
            ref.invalidate(productsListProvider);
          },
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
          ),
          icon: const Icon(Icons.add_box_outlined, size: 18),
          label: const Text('منتج جديد'),
        ),
        const SizedBox(width: 8),
      ],
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'بحث بالاسم أو الكود...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: notifier.setSearch,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 220,
                  child: categories.maybeWhen(
                    data: (cats) => DropdownButtonFormField<int?>(
                      value: filter.categoryId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'التصنيف',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('كل التصنيفات'),
                        ),
                        ...cats.map(
                          (c) => DropdownMenuItem<int?>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: notifier.setCategory,
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: 'تحديث',
                  onPressed: () => ref.invalidate(productsListProvider),
                  icon: const Icon(Icons.refresh),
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
                          message: 'لا توجد منتجات',
                          icon: Icons.inventory_2_outlined,
                        )
                      : _ProductsTable(list: list),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductsTable extends ConsumerWidget {
  const _ProductsTable({required this.list});
  final List<ProductListEntry> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('الكود')),
            DataColumn(label: Text('المنتج')),
            DataColumn(label: Text('التصنيف')),
            DataColumn(label: Text('الماركة')),
            DataColumn(label: Text('سعر النقدي')),
            DataColumn(label: Text('الضمان')),
            DataColumn(label: Text('المتاح')),
            DataColumn(label: Text('إجراءات')),
          ],
          rows: list.map((p) {
            return DataRow(
              cells: [
                DataCell(Text(p.code)),
                DataCell(Text(p.name)),
                DataCell(Text(p.categoryName ?? '-')),
                DataCell(Text(p.brandName ?? '-')),
                DataCell(Text(Formatters.currency(p.cashPrice))),
                DataCell(Text('${p.warrantyMonths} شهر')),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (p.isLowStock ? AppColors.danger : AppColors.success)
                              .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${p.available}',
                      style: TextStyle(
                        color: p.isLowStock
                            ? AppColors.danger
                            : AppColors.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                DataCell(
                  IconButton(
                    tooltip: 'تعديل',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () async {
                      await context.push('/products/${p.id}/edit');
                      ref.invalidate(productsListProvider);
                    },
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
