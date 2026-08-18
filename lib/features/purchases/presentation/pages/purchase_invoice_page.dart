import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/presentation/providers/products_providers.dart';
import '../../../suppliers/presentation/providers/suppliers_providers.dart';
import '../../domain/entities/purchase.dart';
import '../providers/purchases_providers.dart';

class PurchaseInvoicePage extends ConsumerStatefulWidget {
  const PurchaseInvoicePage({super.key, this.purchaseId});
  final int? purchaseId;
  bool get isCreate => purchaseId == null;

  @override
  ConsumerState<PurchaseInvoicePage> createState() => _PurchaseInvoicePageState();
}

class _PurchaseInvoicePageState extends ConsumerState<PurchaseInvoicePage> {
  final _formKey = GlobalKey<FormState>();
  final _discountController = TextEditingController(text: '0');
  final _notesController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _priceController = TextEditingController(text: '0');

  String _invoiceNumber = 'PUR-000001';
  DateTime _invoiceDate = DateTime.now();
  String _paymentMethod = 'cash'; // 'cash' | 'credit'
  int? _selectedSupplierId;
  int? _selectedProductId;

  List<PurchaseInvoiceItem> _addedItems = [];
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!widget.isCreate) {
      final repo = ref.read(purchasesRepositoryProvider);
      final res = await repo.getPurchase(widget.purchaseId!);
      res.when(
        success: (inv) {
          _invoiceNumber = inv.invoiceNumber;
          _invoiceDate = inv.invoiceDate;
          _paymentMethod = inv.paymentMethod;
          _selectedSupplierId = inv.supplierId;
          _discountController.text = inv.discount.toStringAsFixed(2);
          _notesController.text = inv.notes ?? '';
          _addedItems = List.from(inv.items);
        },
        failure: (f) {},
      );
    } else {
      final nextNum = await ref.read(nextPurchaseInvoiceNumberProvider.future);
      _invoiceNumber = nextNum;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _discountController.dispose();
    _notesController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  double get _subtotal {
    return _addedItems.fold(0.0, (sum, item) => sum + item.total);
  }

  double get _discount {
    return double.tryParse(_discountController.text) ?? 0.0;
  }

  double get _netTotal {
    final t = _subtotal - _discount;
    return t < 0 ? 0 : t;
  }

  void _addItem(ProductListEntry product) {
    final qty = int.tryParse(_qtyController.text) ?? 1;
    final price = double.tryParse(_priceController.text) ?? product.purchasePrice;
    if (qty <= 0) return;

    setState(() {
      final existingIdx = _addedItems.indexWhere((i) => i.productId == product.id);
      if (existingIdx >= 0) {
        final existing = _addedItems[existingIdx];
        final newQty = existing.quantity + qty;
        _addedItems[existingIdx] = existing.copyWith(
          quantity: newQty,
          purchasePrice: price,
          total: newQty * price,
        );
      } else {
        _addedItems.add(PurchaseInvoiceItem(
          productId: product.id,
          productCode: product.code,
          productName: product.name,
          quantity: qty,
          purchasePrice: price,
          total: qty * price,
        ));
      }
      _qtyController.text = '1';
      _priceController.text = '0';
      _selectedProductId = null;
    });
  }

  void _removeItem(int index) {
    setState(() => _addedItems.removeAt(index));
  }

  Future<void> _save() async {
    if (_addedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إضافة صنف واحد على الأقل'), backgroundColor: AppColors.danger),
      );
      return;
    }

    setState(() => _saving = true);
    final repo = ref.read(purchasesRepositoryProvider);

    final isCash = _paymentMethod == 'cash';
    final paidAmount = isCash ? _netTotal : 0.0;
    final remainingAmount = isCash ? 0.0 : _netTotal;

    final invoice = PurchaseInvoice(
      invoiceNumber: _invoiceNumber,
      invoiceDate: _invoiceDate,
      supplierId: _selectedSupplierId,
      paymentMethod: _paymentMethod,
      subtotal: _subtotal,
      discount: _discount,
      total: _netTotal,
      paid: paidAmount,
      remaining: remainingAmount,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      status: 'active',
      items: _addedItems,
    );

    final res = await repo.createPurchase(invoice);
    if (!mounted) return;
    setState(() => _saving = false);

    res.when(
      success: (id) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ فاتورة الشراء بنجاح')),
        );
        ref.invalidate(purchasesListProvider);
        context.pop();
      },
      failure: (f) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = ref.watch(suppliersListProvider);
    final products = ref.watch(productsListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل فاتورة الشراء'),
        actions: [
          IconButton(
            tooltip: 'طباعة',
            icon: const Icon(Icons.print),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تم إرسال الفاتورة للطباعة')),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Card 1: Header Info
                        Card(
                          elevation: isDark ? 2 : 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'رقم الفاتورة: $_invoiceNumber',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                    Text(
                                      'التاريخ: ${Formatters.date(_invoiceDate)}',
                                      style: TextStyle(
                                        color: isDark ? Colors.white60 : AppColors.textSecondary,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  alignment: WrapAlignment.spaceBetween,
                                  children: [
                                    SizedBox(
                                      width: 380,
                                      child: DropdownButtonFormField<String>(
                                        value: _paymentMethod,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          labelText: 'طريقة الدفع',
                                          isDense: true,
                                          prefixIcon: Icon(Icons.payment, size: 20),
                                        ),
                                        items: const [
                                          DropdownMenuItem(value: 'cash', child: Text('كاش (نقداً)')),
                                          DropdownMenuItem(value: 'credit', child: Text('أجل')),
                                        ],
                                        onChanged: widget.isCreate
                                            ? (v) {
                                                if (v != null) setState(() => _paymentMethod = v);
                                              }
                                            : null,
                                      ),
                                    ),
                                    SizedBox(
                                      width: 380,
                                      child: suppliers.maybeWhen(
                                        data: (sups) => DropdownButtonFormField<int?>(
                                          value: _selectedSupplierId,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'المورد',
                                            isDense: true,
                                            prefixIcon: Icon(Icons.local_shipping_outlined, size: 20),
                                          ),
                                          items: [
                                            const DropdownMenuItem<int?>(value: null, child: Text('اختر المورد...')),
                                            ...sups.map((s) => DropdownMenuItem<int?>(
                                                  value: s.id,
                                                  child: Text(s.name, overflow: TextOverflow.ellipsis),
                                                )),
                                          ],
                                          onChanged: widget.isCreate
                                              ? (v) => setState(() => _selectedSupplierId = v)
                                              : null,
                                        ),
                                        orElse: () => const LinearProgressIndicator(),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Card 2: Added Items
                        Card(
                          elevation: isDark ? 2 : 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'الأصناف المضافة',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                const SizedBox(height: 12),

                                // Product item selector in creation mode
                                if (widget.isCreate) ...[
                                  products.maybeWhen(
                                    data: (prods) => Wrap(
                                      spacing: 12,
                                      runSpacing: 12,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 320,
                                          child: DropdownButtonFormField<int?>(
                                            value: _selectedProductId,
                                            isExpanded: true,
                                            decoration: const InputDecoration(
                                              labelText: 'اختر المنتج لإضافته',
                                              isDense: true,
                                            ),
                                            items: prods.map((p) {
                                              return DropdownMenuItem<int?>(
                                                value: p.id,
                                                child: Text('${p.name} (${p.code})', overflow: TextOverflow.ellipsis),
                                              );
                                            }).toList(),
                                            onChanged: (v) {
                                              setState(() {
                                                _selectedProductId = v;
                                                if (v != null) {
                                                  final selectedProd = prods.firstWhere((p) => p.id == v);
                                                  _priceController.text = selectedProd.purchasePrice.toStringAsFixed(2);
                                                }
                                              });
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: 100,
                                          child: TextFormField(
                                            controller: _qtyController,
                                            keyboardType: TextInputType.number,
                                            decoration: const InputDecoration(labelText: 'الكمية', isDense: true),
                                          ),
                                        ),
                                        SizedBox(
                                          width: 140,
                                          child: TextFormField(
                                            controller: _priceController,
                                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                            decoration: const InputDecoration(labelText: 'سعر الشراء', isDense: true),
                                          ),
                                        ),
                                        ElevatedButton.icon(
                                          onPressed: _selectedProductId == null
                                              ? null
                                              : () {
                                                  final prod = prods.firstWhere((p) => p.id == _selectedProductId);
                                                  _addItem(prod);
                                                },
                                          icon: const Icon(Icons.add_shopping_cart, size: 18),
                                          label: const Text('إضافة'),
                                        ),
                                      ],
                                    ),
                                    orElse: () => const LinearProgressIndicator(),
                                  ),
                                  const SizedBox(height: 16),
                                ],

                                // Items Table
                                _addedItems.isEmpty
                                    ? Container(
                                        padding: const EdgeInsets.all(24),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'لم يتم إضافة أي أصناف بعد',
                                          style: TextStyle(
                                            color: isDark ? Colors.white60 : AppColors.textSecondary,
                                          ),
                                        ),
                                      )
                                    : Table(
                                        border: TableBorder.all(
                                          color: isDark ? Colors.white12 : AppColors.border,
                                          width: 1,
                                        ),
                                        columnWidths: const {
                                          0: FlexColumnWidth(1.2),
                                          1: FlexColumnWidth(3),
                                          2: FlexColumnWidth(1),
                                          3: FlexColumnWidth(1.5),
                                          4: FlexColumnWidth(1.5),
                                        },
                                        children: [
                                          TableRow(
                                            decoration: BoxDecoration(
                                              color: isDark ? const Color(0xFF252538) : const Color(0xFFF8FAFC),
                                            ),
                                            children: const [
                                              Padding(padding: EdgeInsets.all(8), child: Text('الكود', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                                              Padding(padding: EdgeInsets.all(8), child: Text('اسم المنتج', style: TextStyle(fontWeight: FontWeight.bold))),
                                              Padding(padding: EdgeInsets.all(8), child: Text('الكمية', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                                              Padding(padding: EdgeInsets.all(8), child: Text('سعر الشراء', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                                              Padding(padding: EdgeInsets.all(8), child: Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                                            ],
                                          ),
                                          ..._addedItems.asMap().entries.map((entry) {
                                            final idx = entry.key;
                                            final item = entry.value;
                                            return TableRow(
                                              children: [
                                                Padding(padding: const EdgeInsets.all(8), child: Text(item.productCode, textAlign: TextAlign.center)),
                                                Padding(padding: const EdgeInsets.all(8), child: Text(item.productName)),
                                                Padding(padding: const EdgeInsets.all(8), child: Text('${item.quantity}', textAlign: TextAlign.center)),
                                                Padding(padding: const EdgeInsets.all(8), child: Text(Formatters.currency(item.purchasePrice), textAlign: TextAlign.center)),
                                                Padding(
                                                  padding: const EdgeInsets.all(8),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Text(Formatters.currency(item.total)),
                                                      if (widget.isCreate)
                                                        GestureDetector(
                                                          onTap: () => _removeItem(idx),
                                                          child: const Icon(Icons.close, size: 16, color: AppColors.danger),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            );
                                          }),
                                        ],
                                      ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Card 3: Totals and Notes
                        Card(
                          elevation: isDark ? 2 : 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Text('المجموع الفرعي: ', style: TextStyle(fontWeight: FontWeight.bold)),
                                            Text(Formatters.currency(_subtotal), style: const TextStyle(fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Text('الخصم: ', style: TextStyle(fontWeight: FontWeight.bold)),
                                            SizedBox(
                                              width: 100,
                                              child: TextFormField(
                                                controller: _discountController,
                                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                                enabled: widget.isCreate,
                                                textAlign: TextAlign.center,
                                                decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6)),
                                                onChanged: (_) => setState(() {}),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Text('الصافي الإجمالي: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
                                            Text(Formatters.currency(_netTotal), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primary)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                TextFormField(
                                  controller: _notesController,
                                  enabled: widget.isCreate,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    labelText: 'ملاحظات',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                                if (widget.isCreate) ...[
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      OutlinedButton(
                                        onPressed: _saving ? null : () => context.pop(),
                                        child: const Text('إلغاء'),
                                      ),
                                      const SizedBox(width: 12),
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                        ),
                                        onPressed: _saving ? null : _save,
                                        icon: _saving
                                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                            : const Icon(Icons.check),
                                        label: const Text('حفظ الفاتورة'),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
