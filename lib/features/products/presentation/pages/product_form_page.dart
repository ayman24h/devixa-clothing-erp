import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/validators/validators.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../suppliers/domain/entities/supplier.dart';
import '../../../suppliers/presentation/providers/suppliers_providers.dart';
import '../../domain/entities/product.dart';
import '../providers/products_providers.dart';

class ProductFormPage extends ConsumerStatefulWidget {
  const ProductFormPage({super.key, this.productId});
  final int? productId;
  bool get isEdit => productId != null;

  @override
  ConsumerState<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends ConsumerState<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _supplierName = TextEditingController();
  final _purchase = TextEditingController(text: '0');
  final _cash = TextEditingController(text: '0');
  final _warrantyVal = TextEditingController(text: '12');
  final _minStock = TextEditingController(text: '5');
  final _desc = TextEditingController();

  int? _categoryId;
  int? _brandId;
  int? _supplierId;
  String _warrantyUnit = 'months'; // 'months' | 'years'
  String _status = 'active';
  String _code = '...';
  bool _loading = true;
  bool _saving = false;

  void _popOrGo() {
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(AppRoutes.dashboard);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = ref.read(productsRepositoryProvider);
    if (widget.isEdit) {
      final res = await repo.getProduct(widget.productId!);
      await res.when(
        success: (p) async {
          _code = p.code;
          _name.text = p.name;
          _purchase.text = p.purchasePrice.toStringAsFixed(0);
          _cash.text = p.cashPrice.toStringAsFixed(0);
          _minStock.text = '${p.minStock}';
          _desc.text = p.description ?? '';
          _categoryId = p.categoryId;
          _brandId = p.brandId;
          _supplierId = p.supplierId;
          _status = p.status;

          if (p.warrantyMonths > 0 && p.warrantyMonths % 12 == 0) {
            _warrantyUnit = 'years';
            _warrantyVal.text = '${p.warrantyMonths ~/ 12}';
          } else {
            _warrantyUnit = 'months';
            _warrantyVal.text = '${p.warrantyMonths}';
          }

          if (_supplierId != null) {
            final supRes = await ref
                .read(suppliersRepositoryProvider)
                .getSupplier(_supplierId!);
            supRes.when(
              success: (s) => _supplierName.text = s.name,
              failure: (_) {},
            );
          }
        },
        failure: (_) {},
      );
    } else {
      _code = await repo.nextCode();
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _supplierName,
      _purchase,
      _cash,
      _warrantyVal,
      _minStock,
      _desc
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    int? finalSupplierId = _supplierId;
    final typedSupplierName = _supplierName.text.trim();

    if (typedSupplierName.isNotEmpty) {
      final suppliersAsync = ref.read(suppliersListProvider);
      final currentSuppliers = suppliersAsync.value ?? [];
      final match = currentSuppliers
          .where((s) => s.name.trim().toLowerCase() == typedSupplierName.toLowerCase())
          .firstOrNull;

      if (match != null) {
        finalSupplierId = match.id;
      } else {
        // Auto-create new supplier
        final suppliersRepo = ref.read(suppliersRepositoryProvider);
        final user = ref.read(authControllerProvider).user;
        final newCode = await suppliersRepo.nextCode();
        final newSupplier = Supplier(
          code: newCode,
          name: typedSupplierName,
          status: 'active',
          branchId: user?.branchId,
        );
        final addRes = await suppliersRepo.addSupplier(newSupplier);
        final createdId = addRes.when(
          success: (id) {
            ref.invalidate(suppliersListProvider);
            return id;
          },
          failure: (f) {
            if (mounted) {
              setState(() => _saving = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('فشل إنشاء المورد الجديد: ${f.message}'),
                  backgroundColor: AppColors.danger,
                ),
              );
            }
            return null;
          },
        );

        if (createdId == null) return;
        finalSupplierId = createdId;
      }
    } else {
      finalSupplierId = null;
    }

    final rawWarranty = int.tryParse(_warrantyVal.text) ?? 0;
    final totalWarrantyMonths =
        _warrantyUnit == 'years' ? rawWarranty * 12 : rawWarranty;

    final repo = ref.read(productsRepositoryProvider);
    final draft = Product(
      id: widget.productId,
      code: _code,
      name: _name.text.trim(),
      categoryId: _categoryId,
      brandId: _brandId,
      supplierId: finalSupplierId,
      purchasePrice: double.tryParse(_purchase.text) ?? 0,
      cashPrice: double.tryParse(_cash.text) ?? 0,
      warrantyMonths: totalWarrantyMonths,
      minStock: int.tryParse(_minStock.text) ?? 5,
      description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      status: _status,
    );

    final Result result = widget.isEdit
        ? await repo.updateProduct(draft)
        : await repo.addProduct(draft);

    if (!mounted) return;
    setState(() => _saving = false);
    result.when(
      success: (_) {
        ref.invalidate(productsListProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isEdit ? 'تم تعديل المنتج' : 'تم إضافة المنتج بنجاح',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        _popOrGo();
      },
      failure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    final brands = ref.watch(brandsProvider);
    final suppliersAsync = ref.watch(suppliersListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return AppScaffold(
        selectedIndex: 6,
        title: widget.isEdit ? 'تعديل منتج' : 'منتج جديد',
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return AppScaffold(
      selectedIndex: 6,
      title: widget.isEdit ? 'تعديل منتج' : 'منتج جديد',
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Card 1: البيانات الأساسية
                    Card(
                      elevation: isDark ? 2 : 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.inventory_2_outlined,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'البيانات الأساسية للمنتج',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        Text(
                                          'حدد اسم المنتج والتصنيف والماركة والمورد',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: isDark
                                                    ? Colors.white60
                                                    : AppColors.textSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF252538)
                                        : const Color(0xFFE8EEF5),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'كود: $_code',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            TextFormField(
                              controller: _name,
                              decoration: const InputDecoration(
                                labelText: 'اسم المنتج *',
                                isDense: true,
                                prefixIcon: Icon(Icons.edit_outlined, size: 20),
                              ),
                              validator: (v) =>
                                  Validators.required(v, field: 'اسم المنتج'),
                            ),
                            const SizedBox(height: 16),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth > 550;
                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  children: [
                                    SizedBox(
                                      width: isWide
                                          ? (constraints.maxWidth - 16) / 2
                                          : constraints.maxWidth,
                                      child: categories.maybeWhen(
                                        data: (cats) =>
                                            DropdownButtonFormField<int?>(
                                          value: _categoryId,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'التصنيف',
                                            isDense: true,
                                            prefixIcon: Icon(
                                                Icons.category_outlined,
                                                size: 20),
                                          ),
                                          items: [
                                            const DropdownMenuItem<int?>(
                                              value: null,
                                              child: Text('بدون تصنيف'),
                                            ),
                                            ...cats.map(
                                              (c) => DropdownMenuItem<int?>(
                                                value: c.id,
                                                child: Text(c.name),
                                              ),
                                            ),
                                          ],
                                          onChanged: (v) =>
                                              setState(() => _categoryId = v),
                                        ),
                                        orElse: () =>
                                            const LinearProgressIndicator(),
                                      ),
                                    ),
                                    SizedBox(
                                      width: isWide
                                          ? (constraints.maxWidth - 16) / 2
                                          : constraints.maxWidth,
                                      child: brands.maybeWhen(
                                        data: (bs) =>
                                            DropdownButtonFormField<int?>(
                                          value: _brandId,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'الماركة',
                                            isDense: true,
                                            prefixIcon: Icon(
                                                Icons
                                                    .branding_watermark_outlined,
                                                size: 20),
                                          ),
                                          items: [
                                            const DropdownMenuItem<int?>(
                                              value: null,
                                              child: Text('بدون ماركة'),
                                            ),
                                            ...bs.map(
                                              (b) => DropdownMenuItem<int?>(
                                                value: b.id,
                                                child: Text(b.name),
                                              ),
                                            ),
                                          ],
                                          onChanged: (v) =>
                                              setState(() => _brandId = v),
                                        ),
                                        orElse: () =>
                                            const LinearProgressIndicator(),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            _buildSupplierField(suppliersAsync),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Card 2: الأسعار والمخزون
                    Card(
                      elevation: isDark ? 2 : 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.payments_outlined,
                                    color: AppColors.accent,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'التسعير وسياسة المخزون',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Text(
                                      'حدد سعر الشراء والنقدي والحد الأدنى للكمية للتنبيهات',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: isDark
                                                ? Colors.white60
                                                : AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth > 550;
                                final itemWidth = isWide
                                    ? (constraints.maxWidth - 32) / 3
                                    : constraints.maxWidth;
                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  children: [
                                    SizedBox(
                                      width: itemWidth,
                                      child: _num(
                                        _purchase,
                                        'سعر الشراء (ج.م)',
                                        prefixIcon:
                                            Icons.arrow_downward_outlined,
                                      ),
                                    ),
                                    SizedBox(
                                      width: itemWidth,
                                      child: _num(
                                        _cash,
                                        'السعر النقدي (ج.م)',
                                        prefixIcon: Icons.arrow_upward_outlined,
                                      ),
                                    ),
                                    SizedBox(
                                      width: itemWidth,
                                      child: _num(
                                        _minStock,
                                        'الحد الأدنى للمخزون',
                                        prefixIcon:
                                            Icons.warning_amber_outlined,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Card 3: الضمان والمواصفات والحالة
                    Card(
                      elevation: isDark ? 2 : 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.info.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.verified_outlined,
                                    color: AppColors.info,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'الضمان والمواصفات',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    Text(
                                      'معلومات الضمان والوصف وحالة المنتج بالنظام',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: isDark
                                                ? Colors.white60
                                                : AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth > 550;
                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  children: [
                                    SizedBox(
                                      width: isWide
                                          ? (constraints.maxWidth - 16) / 2
                                          : constraints.maxWidth,
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child:
                                                DropdownButtonFormField<String>(
                                              value: _warrantyUnit,
                                              decoration: const InputDecoration(
                                                labelText: 'وحدة الضمان',
                                                isDense: true,
                                                prefixIcon: Icon(
                                                    Icons.shield_outlined,
                                                    size: 20),
                                              ),
                                              items: const [
                                                DropdownMenuItem(
                                                  value: 'months',
                                                  child: Text('بالشهر (شهور)'),
                                                ),
                                                DropdownMenuItem(
                                                  value: 'years',
                                                  child: Text('بالسنة (سنوات)'),
                                                ),
                                              ],
                                              onChanged: (v) {
                                                if (v != null) {
                                                  setState(
                                                      () => _warrantyUnit = v);
                                                }
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            flex: 2,
                                            child: TextFormField(
                                              controller: _warrantyVal,
                                              keyboardType:
                                                  TextInputType.number,
                                              decoration: const InputDecoration(
                                                labelText: 'العدد',
                                                isDense: true,
                                              ),
                                              validator: (v) =>
                                                  Validators.positiveNumber(v,
                                                      field: 'مدة الضمان'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(
                                      width: isWide
                                          ? (constraints.maxWidth - 16) / 2
                                          : constraints.maxWidth,
                                      child: DropdownButtonFormField<String>(
                                        value: _status,
                                        decoration: const InputDecoration(
                                          labelText: 'حالة المنتج',
                                          isDense: true,
                                          prefixIcon: Icon(
                                              Icons.toggle_on_outlined,
                                              size: 20),
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                              value: 'active',
                                              child: Text('نشط (متاح)')),
                                          DropdownMenuItem(
                                              value: 'archived',
                                              child: Text('مؤرشف')),
                                        ],
                                        onChanged: (v) => setState(
                                            () => _status = v ?? 'active'),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _desc,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'ملاحظات / وصف المنتج',
                                isDense: true,
                                prefixIcon:
                                    Icon(Icons.notes_outlined, size: 20),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Action buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: _saving ? null : _popOrGo,
                          child: const Text('إلغاء'),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: const Text('حفظ البيانات'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSupplierField(
      AsyncValue<List<SupplierListEntry>> suppliersAsync) {
    final suppliers = suppliersAsync.value ?? [];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final currentText = _supplierName.text.trim();
    final hasExistingMatch = currentText.isNotEmpty &&
        suppliers.any((s) =>
            s.name.trim().toLowerCase() == currentText.toLowerCase());
    final isNewSupplier = currentText.isNotEmpty && !hasExistingMatch;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RawAutocomplete<SupplierListEntry>(
          textEditingController: _supplierName,
          focusNode: FocusNode(),
          optionsBuilder: (TextEditingValue textEditingValue) {
            if (textEditingValue.text.trim().isEmpty) {
              return suppliers;
            }
            final query = textEditingValue.text.toLowerCase();
            return suppliers.where((s) =>
                s.name.toLowerCase().contains(query) ||
                s.code.toLowerCase().contains(query));
          },
          displayStringForOption: (SupplierListEntry option) => option.name,
          onSelected: (SupplierListEntry selection) {
            setState(() {
              _supplierId = selection.id;
              _supplierName.text = selection.name;
            });
          },
          fieldViewBuilder:
              (context, controller, focusNode, onFieldSubmitted) {
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              onChanged: (val) {
                setState(() {
                  final match = suppliers
                      .where((s) => s.name.trim().toLowerCase() == val.trim().toLowerCase())
                      .firstOrNull;
                  _supplierId = match?.id;
                });
              },
              decoration: InputDecoration(
                labelText: 'اسم المورد (اختياري)',
                hintText: 'اختر مورد أو اكتب اسم مورد جديد',
                isDense: true,
                prefixIcon: const Icon(Icons.business_outlined, size: 20),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          setState(() {
                            controller.clear();
                            _supplierId = null;
                          });
                        },
                      )
                    : const Icon(Icons.arrow_drop_down),
              ),
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topRight,
              child: Material(
                elevation: 6,
                color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints:
                      const BoxConstraints(maxHeight: 220, maxWidth: 360),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 12, endIndent: 12),
                    itemBuilder: (BuildContext context, int index) {
                      final option = options.elementAt(index);
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.business_outlined, size: 18),
                        title: Text(
                          option.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'الكود: ${option.code}',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.white60
                                : AppColors.textSecondary,
                          ),
                        ),
                        onTap: () => onSelected(option),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
        if (isNewSupplier) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome,
                    size: 15, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  'سيتم إنشاء مورد جديد باسم "$currentText" تلقائياً عند الحفظ',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _num(TextEditingController c, String label, {IconData? prefixIcon}) {
    return TextFormField(
      controller: c,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20) : null,
      ),
      validator: (v) => Validators.positiveNumber(v, field: label),
    );
  }
}
