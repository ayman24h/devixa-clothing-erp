import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/printing/print_data_models.dart';
import '../../../../core/printing/manager/print_manager.dart';
import '../../../../core/printing/printer/print_types.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../database/app_database.dart';
import '../../../../database/daos/products_dao.dart' show ProductListItem;
import '../../../../database/daos/serials_dao.dart' show SerialListItem;
import '../../../../shared/responsive_utils.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../../customers/presentation/providers/customers_providers.dart';
import '../../domain/entities/sale.dart';
import '../../domain/repositories/sales_repository.dart';
import '../providers/sales_providers.dart';

class SalesPage extends ConsumerStatefulWidget {
  const SalesPage({super.key});
  @override
  ConsumerState<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends ConsumerState<SalesPage> {
  final _barcode = TextEditingController();
  final _barcodeFocus = FocusNode();
  bool _saving = false;

  @override
  void dispose() {
    _barcode.dispose();
    _barcodeFocus.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = _barcode.text.trim();
    if (code.isEmpty) {
      _openProductSerialPicker();
      return;
    }
    final repo = ref.read(salesRepositoryProvider);
    final res = await repo.scan(code);
    if (!mounted) return;
    res.when(
      success: (scan) {
        _barcode.clear();
        _barcodeFocus.requestFocus();
        if (!scan.isAvailable) {
          _snack('السيريال غير متاح للبيع (${scan.status})', error: true);
          return;
        }
        final added = ref
            .read(posControllerProvider.notifier)
            .addLine(
              CartLine(
                serialId: scan.serialId,
                serialNumber: scan.serialNumber,
                productId: scan.productId,
                productName: scan.productName,
                cashPrice: scan.cashPrice,
                purchasePrice: scan.purchasePrice,
                warrantyMonths: scan.warrantyMonths,
              ),
            );
        if (!added) {
          _snack('السيريال مضاف بالفعل', error: true);
        } else {
          _snack('تمت إضافة "${scan.productName}" إلى السلة');
        }
      },
      failure: (f) {
        // إذا لم يكن سيريالاً أو باركوداً مباشراً، نفتح البحث باسم المنتج
        _openProductSerialPicker(code);
      },
    );
  }

  Future<void> _openProductSerialPicker([String? initialQuery]) async {
    await showDialog(
      context: context,
      builder: (_) => _ProductSerialPickerDialog(
        initialSearch: initialQuery,
        onSerialSelected: (product, serial) {
          final added = ref
              .read(posControllerProvider.notifier)
              .addLine(
                CartLine(
                  serialId: serial.id,
                  serialNumber: serial.serialNumber,
                  productId: product.id,
                  productName: product.name,
                  cashPrice: product.cashPrice,
                  purchasePrice: product.purchasePrice,
                  warrantyMonths: product.warrantyMonths,
                ),
              );
          if (added) {
            _snack('تمت إضافة "${product.name}" (سيريال: ${serial.serialNumber})');
          } else {
            _snack('السيريال مضاف بالفعل في السلة', error: true);
          }
        },
      ),
    );
    if (mounted) {
      _barcode.clear();
      _barcodeFocus.requestFocus();
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.danger : null,
      ),
    );
  }

  Future<void> _checkout() async {
    final state = ref.read(posControllerProvider);
    if (state.lines.isEmpty) {
      _snack('السلة فارغة', error: true);
      return;
    }
    if (state.isInstallment && state.customerId == null) {
      _snack('الفاتورة الآجلة تتطلب اختيار عميل', error: true);
      return;
    }
    if (state.isInstallment && state.downPayment > state.total) {
      _snack('المبلغ المدفوع لا يمكن أن يتجاوز إجمالي الفاتورة', error: true);
      return;
    }
    if (state.isDiscountExceeded) {
      _snack(
        'لا يمكن إتمام البيع: سعر البيع بعد الخصم لا يمكن أن يقل عن سعر الشراء + 10% (الحد الأدنى: ${Formatters.currency(state.minSellingPrice)})',
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(salesRepositoryProvider);
    final user = ref.read(authControllerProvider).user;
    final res = await repo.createSale(
      SaleInput(
        customerId: state.customerId,
        branchId: user?.branchId,
        employeeId: user?.id,
        isInstallment: state.isInstallment,
        discount: state.discount,
        downPayment: state.downPayment,
        installmentCount: state.installmentCount,
        installmentPercentage: state.installmentPercentage,
        lines: state.lines,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    await res.when(
      success: (invoiceId) async {
        _snack('تم حفظ الفاتورة بنجاح');
        final data = await repo.invoiceForPrint(invoiceId);
        final settings = await ref.read(appSettingsProvider.future);
        await _printInvoice(data, settings);
        ref.read(posControllerProvider.notifier).clear();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).maybePop();
        }
        _barcodeFocus.requestFocus();
      },
      failure: (f) async => _snack(f.message, error: true),
    );
  }

  Future<void> _printInvoice(Map<String, dynamic> d, dynamic settings) async {
    final companyName = AppConstants.companyDisplayName(settings?.companyName);
    final items = (d['items'] as List)
        .map<PrintLineItem>(
          (it) => PrintLineItem(
            product: it['product'] as String,
            serial: it['serial'] as String?,
            price: Formatters.currency(it['price'] as double),
            total: Formatters.currency(it['total'] as double),
          ),
        )
        .toList();
    final result = await sl<PrintManager>().printInvoice(
      InvoicePrintData(
        companyName: companyName,
        invoiceNumber: d['number'] as String,
        date: Formatters.dateTime(d['date'] as DateTime),
        customer: d['customer'] as String,
        type: (d['type'] as String?) ?? 'cash',
        items: items,
        subtotal: Formatters.currency(d['subtotal'] as double),
        discount: Formatters.currency(d['discount'] as double),
        total: Formatters.currency(d['total'] as double),
        paid: Formatters.currency(d['paid'] as double),
        remaining: Formatters.currency(d['remaining'] as double),
      ),
      context: context,
      appSettings: settings,
      destination: PrintDestination.directPrint,
    );
    if (mounted && !result.success) {
      _snack(result.message ?? 'فشل الطباعة', error: true);
    }
  }

  void _openMobileCartSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final state = ref.watch(posControllerProvider);
          return Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E2D) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'خيارات الدفع والفاتورة',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    child: _CheckoutPanel(
                      state: state,
                      saving: _saving,
                      onPickCustomer: _pickCustomer,
                      onCheckout: _checkout,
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(posControllerProvider);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f1): () {
          ref.read(posControllerProvider.notifier).clear();
          _barcode.clear();
          _barcodeFocus.requestFocus();
          _snack('تم بدء فاتورة جديدة (F1)');
        },
        const SingleActivator(LogicalKeyboardKey.f2): () {
          _barcodeFocus.requestFocus();
          _snack('التركيز على حقل الباركود (F2)');
        },
        const SingleActivator(LogicalKeyboardKey.f3): () {
          _pickCustomer();
        },
        const SingleActivator(LogicalKeyboardKey.f12): () {
          if (!_saving && state.lines.isNotEmpty) {
            _checkout();
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
          if (!_saving && state.lines.isNotEmpty) {
            _checkout();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: AppScaffold(
          selectedIndex: 1,
          title: 'نقطة البيع',
          actions: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('F1: جديدة', style: TextStyle(fontSize: 11, color: Colors.white)),
                  SizedBox(width: 8),
                  Text('F2: باركود', style: TextStyle(fontSize: 11, color: Colors.white)),
                  SizedBox(width: 8),
                  Text('F3: عميل', style: TextStyle(fontSize: 11, color: Colors.white)),
                  SizedBox(width: 8),
                  Text('F12: حفظ وطباعة', style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isMobileLayout = constraints.maxWidth < Breakpoints.mobileMaxWidth;

          final cartItemsList = state.lines.isEmpty
              ? const EmptyState(
                  message: 'امسح سيريال لإضافته للفاتورة',
                  icon: Icons.shopping_cart_outlined,
                )
              : ListView.separated(
                  itemCount: state.lines.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final l = state.lines[index];
                    final price = l.priceFor(
                      state.isInstallment,
                      state.installmentPercentage,
                    );
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      title: Text(
                        l.productName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Text(
                        'سيريال: ${l.serialNumber}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            Formatters.currency(price),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.danger,
                              size: 20,
                            ),
                            onPressed: () => ref
                                .read(posControllerProvider.notifier)
                                .removeLine(l.serialId),
                          ),
                        ],
                      ),
                    );
                  },
                );

          final scannerInput = TextField(
            controller: _barcode,
            focusNode: _barcodeFocus,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'امسح الباركود أو اكتب اسم المنتج/السيريال ثم Enter',
              prefixIcon: const Icon(Icons.qr_code_scanner),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: 'بحث بالمنتجات والسيريالات المتاحة',
                    onPressed: () => _openProductSerialPicker(_barcode.text.trim()),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    tooltip: 'إضافة / مسح',
                    onPressed: _scan,
                  ),
                ],
              ),
              isDense: true,
            ),
            onSubmitted: (_) => _scan(),
          );

          if (isMobileLayout) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: scannerInput,
                ),
                Expanded(
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    child: cartItemsList,
                  ),
                ),
                // Sticky bottom mobile bar
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'العناصر: ${state.lines.length}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              Text(
                                Formatters.currency(state.total),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: state.lines.isEmpty ? null : _openMobileCartSheet,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          ),
                          icon: const Icon(Icons.shopping_cart_checkout),
                          label: const Text('إتمام البيع'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // السلة
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      scannerInput,
                      const SizedBox(height: 12),
                      Expanded(
                        child: Card(
                          child: cartItemsList,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // لوحة الدفع
                SizedBox(
                  width: 340,
                  child: SingleChildScrollView(
                    child: _CheckoutPanel(
                      state: state,
                      saving: _saving,
                      onPickCustomer: _pickCustomer,
                      onCheckout: _checkout,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  ),
);
}

  Future<void> _pickCustomer() async {
    final picked = await showDialog<(int, String)?>(
      context: context,
      builder: (_) => const _CustomerPickerDialog(),
    );
    if (picked != null) {
      ref
          .read(posControllerProvider.notifier)
          .setCustomer(picked.$1, picked.$2);
    }
  }
}

class _CheckoutPanel extends ConsumerStatefulWidget {
  const _CheckoutPanel({
    required this.state,
    required this.saving,
    required this.onPickCustomer,
    required this.onCheckout,
  });
  final PosState state;
  final bool saving;
  final VoidCallback onPickCustomer;
  final VoidCallback onCheckout;

  @override
  ConsumerState<_CheckoutPanel> createState() => _CheckoutPanelState();
}

class _CheckoutPanelState extends ConsumerState<_CheckoutPanel> {
  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(posControllerProvider.notifier);
    final state = widget.state;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: widget.onPickCustomer,
              icon: const Icon(Icons.person_outline),
              label: Text(
                state.customerName ??
                    (state.isInstallment
                        ? 'اختيار عميل (إجباري للآجل)'
                        : 'اختيار عميل (اختياري للكاش)'),
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('كاش'),
                  icon: Icon(Icons.payments),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('آجل / دفعات'),
                  icon: Icon(Icons.account_balance_wallet),
                ),
              ],
              selected: {state.isInstallment},
              onSelectionChanged: (s) => notifier.setInstallment(s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: InputDecoration(
                labelText: 'الخصم',
                isDense: true,
                errorText: state.isDiscountExceeded
                    ? 'الخصم يتجاوز الحد المسموح (سعر الشراء + 10%)'
                    : null,
                helperText: state.totalPurchasePrice > 0
                    ? 'أقصى خصم: ${Formatters.currency(state.maxAllowedDiscount)} (الحد الأدنى للبيع: ${Formatters.currency(state.minSellingPrice)})'
                    : null,
                helperMaxLines: 2,
              ),
              keyboardType: TextInputType.number,
              onChanged: (v) => notifier.setDiscount(double.tryParse(v) ?? 0),
            ),
            if (state.isDiscountExceeded) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppColors.danger, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تنبيه: سعر الفاتورة (${Formatters.currency(state.total)}) أقل من سعر التكلفة + 10% (${Formatters.currency(state.minSellingPrice)})',
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (state.isInstallment) ...[
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'المدفوع مقدماً / الدفعة الأولى',
                  hintText: '0',
                  isDense: true,
                  prefixIcon: Icon(Icons.payment, size: 18),
                ),
                keyboardType: TextInputType.number,
                onChanged: (v) =>
                    notifier.setDownPayment(double.tryParse(v) ?? 0),
              ),
            ],
            const Divider(height: 24),
            _row('المجموع', Formatters.currency(state.subtotal)),
            _row('الخصم', Formatters.currency(state.discount)),
            _row('الإجمالي', Formatters.currency(state.total), bold: true),
            if (state.isInstallment) ...[
              _row('المدفوع الآن', Formatters.currency(state.downPayment)),
              _row(
                'المتبقي على الحساب (آجل)',
                Formatters.currency(state.remaining),
                bold: true,
                color: state.remaining > 0 ? AppColors.danger : AppColors.success,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: widget.saving ? null : widget.onCheckout,
              icon: widget.saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.print),
              label: const Text('حفظ و طباعة'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: widget.saving ? null : notifier.clear,
              icon: const Icon(Icons.clear_all),
              label: const Text('مسح السلة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text(
              value,
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                fontSize: bold ? 16 : 14,
                color: color,
              ),
            ),
          ],
        ),
      );
}

class _CustomerPickerDialog extends ConsumerStatefulWidget {
  const _CustomerPickerDialog();
  @override
  ConsumerState<_CustomerPickerDialog> createState() =>
      _CustomerPickerDialogState();
}

class _CustomerPickerDialogState extends ConsumerState<_CustomerPickerDialog> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(customersFilterProvider.notifier).setSearch('');
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(customersListProvider);
    return Dialog(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 600;
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isMobile ? constraints.maxWidth * 0.92 : 520,
              maxHeight: 560,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'بحث عن عميل...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) =>
                        ref.read(customersFilterProvider.notifier).setSearch(v),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('$e')),
                      data: (list) => list.isEmpty
                          ? const EmptyState(message: 'لا يوجد عملاء')
                          : ListView.separated(
                              itemCount: list.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, i) {
                                final c = list[i];
                                return ListTile(
                                  dense: true,
                                  title: Text(c.fullName),
                                  subtitle: Text('${c.code} • ${c.phone}'),
                                  onTap: () =>
                                      Navigator.pop(context, (c.id, c.fullName)),
                                );
                              },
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

class _ProductSerialPickerDialog extends ConsumerStatefulWidget {
  const _ProductSerialPickerDialog({
    this.initialSearch,
    required this.onSerialSelected,
  });

  final String? initialSearch;
  final void Function(ProductListItem product, SerialListItem serial) onSerialSelected;

  @override
  ConsumerState<_ProductSerialPickerDialog> createState() =>
      _ProductSerialPickerDialogState();
}

class _ProductSerialPickerDialogState
    extends ConsumerState<_ProductSerialPickerDialog> {
  late final TextEditingController _searchCtrl;
  List<ProductListItem> _products = [];
  bool _loadingProducts = false;
  ProductListItem? _selectedProduct;
  List<SerialListItem> _serials = [];
  bool _loadingSerials = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.initialSearch ?? '');
    _loadProducts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() => _loadingProducts = true);
    try {
      final db = sl<AppDatabase>();
      final list = await db.productsDao.list(
        search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
        status: 'active',
        limit: 50,
      );
      if (!mounted) return;
      setState(() {
        _products = list;
        _loadingProducts = false;
        if (_selectedProduct != null) {
          final found = list.where((p) => p.id == _selectedProduct!.id).firstOrNull;
          _selectedProduct = found;
        } else if (list.length == 1 && _searchCtrl.text.trim().isNotEmpty) {
          _selectProduct(list.first);
        }
      });
    } catch (_) {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  Future<void> _selectProduct(ProductListItem product) async {
    setState(() {
      _selectedProduct = product;
      _loadingSerials = true;
    });
    try {
      final db = sl<AppDatabase>();
      final serials = await db.serialsDao.list(
        productId: product.id,
        status: 'available',
        limit: 100,
      );
      if (!mounted) return;
      setState(() {
        _serials = serials;
        _loadingSerials = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingSerials = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartLines = ref.watch(posControllerProvider).lines;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 700;
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isMobile ? constraints.maxWidth * 0.95 : 850,
              maxHeight: 650,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Text(
                        'البحث عن المنتجات والسيريالات المتاحة',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'اكتب اسم المنتج أو الكود للبحث...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                _loadProducts();
                              },
                            )
                          : null,
                      isDense: true,
                    ),
                    onChanged: (_) => _loadProducts(),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: isMobile
                        ? _buildMobileView(cartLines)
                        : _buildDesktopView(cartLines, isDark),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDesktopView(List<CartLine> cartLines, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'المنتجات المطابقة (${_products.length})',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _loadingProducts
                    ? const Center(child: CircularProgressIndicator())
                    : _products.isEmpty
                        ? const EmptyState(
                            message: 'لا توجد منتجات مطابقة للبحث',
                            icon: Icons.search_off,
                          )
                        : ListView.separated(
                            itemCount: _products.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 6),
                            itemBuilder: (context, i) {
                              final p = _products[i];
                              final isSelected = _selectedProduct?.id == p.id;
                              return Card(
                                elevation: isSelected ? 3 : 0.5,
                                color: isSelected
                                    ? AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.1)
                                    : null,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: isSelected
                                        ? AppColors.primary
                                        : Colors.grey.withValues(alpha: 0.2),
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: ListTile(
                                  dense: true,
                                  title: Text(
                                    p.name,
                                    style: TextStyle(
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${p.code} • ${p.brandName ?? ''} ${p.categoryName ?? ''}'.trim(),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        Formatters.currency(p.cashPrice),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: p.available > 0
                                              ? AppColors.success.withValues(alpha: 0.15)
                                              : AppColors.danger.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          p.available > 0 ? '${p.available} متاح' : 'غير متوفر',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: p.available > 0 ? AppColors.success : AppColors.danger,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  onTap: () => _selectProduct(p),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 24),
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_selectedProduct == null)
                const Expanded(
                  child: Center(
                    child: Text(
                      'اختر منتجاً من القائمة لعرض سيريالاته المتاحة',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'سيريالات: ${_selectedProduct!.name}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      'سعر الكاش: ${Formatters.currency(_selectedProduct!.cashPrice)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _loadingSerials
                      ? const Center(child: CircularProgressIndicator())
                      : _serials.isEmpty
                          ? const EmptyState(
                              message: 'لا توجد سيريالات متاحة حالياً لهذا المنتج',
                              icon: Icons.qr_code_2,
                            )
                          : ListView.separated(
                              itemCount: _serials.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 6),
                              itemBuilder: (context, i) {
                                final s = _serials[i];
                                final inCart = cartLines.any((l) => l.serialId == s.id);
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: inCart
                                        ? AppColors.success.withValues(alpha: 0.1)
                                        : Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: inCart
                                          ? AppColors.success
                                          : Colors.grey.withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.qr_code, size: 20, color: AppColors.primary),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s.serialNumber,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                            ),
                                            if (s.barcode.isNotEmpty && s.barcode != s.serialNumber)
                                              Text(
                                                'باركود: ${s.barcode}',
                                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (inCart)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppColors.success.withValues(alpha: 0.2),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.check, size: 14, color: AppColors.success),
                                              SizedBox(width: 4),
                                              Text(
                                                'مضاف للسلة',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.success,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      else
                                        FilledButton.icon(
                                          onPressed: () => widget.onSerialSelected(_selectedProduct!, s),
                                          style: FilledButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                            visualDensity: VisualDensity.compact,
                                          ),
                                          icon: const Icon(Icons.add_shopping_cart, size: 16),
                                          label: const Text('إضافة للسلة', style: TextStyle(fontSize: 12)),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileView(List<CartLine> cartLines) {
    if (_selectedProduct != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _selectedProduct = null),
              ),
              Expanded(
                child: Text(
                  _selectedProduct!.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                Formatters.currency(_selectedProduct!.cashPrice),
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const Divider(height: 8),
          Expanded(
            child: _loadingSerials
                ? const Center(child: CircularProgressIndicator())
                : _serials.isEmpty
                    ? const EmptyState(
                        message: 'لا توجد سيريالات متاحة حالياً',
                        icon: Icons.qr_code_2,
                      )
                    : ListView.separated(
                        itemCount: _serials.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, i) {
                          final s = _serials[i];
                          final inCart = cartLines.any((l) => l.serialId == s.id);
                          return ListTile(
                            dense: true,
                            tileColor: inCart ? AppColors.success.withValues(alpha: 0.1) : null,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: inCart ? AppColors.success : Colors.grey.withValues(alpha: 0.2),
                              ),
                            ),
                            leading: const Icon(Icons.qr_code),
                            title: Text(s.serialNumber, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: s.barcode.isNotEmpty ? Text('باركود: ${s.barcode}') : null,
                            trailing: inCart
                                ? const Chip(
                                    label: Text('مضاف للسلة', style: TextStyle(fontSize: 10, color: AppColors.success)),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                  )
                                : IconButton(
                                    icon: const Icon(Icons.add_shopping_cart, color: AppColors.primary),
                                    onPressed: () => widget.onSerialSelected(_selectedProduct!, s),
                                  ),
                          );
                        },
                      ),
          ),
        ],
      );
    }

    return _loadingProducts
        ? const Center(child: CircularProgressIndicator())
        : _products.isEmpty
            ? const EmptyState(message: 'لا توجد منتجات مطابقة')
            : ListView.separated(
                itemCount: _products.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final p = _products[i];
                  return ListTile(
                    dense: true,
                    title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${p.code} • ${p.available} متاح'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          Formatters.currency(p.cashPrice),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right, size: 20),
                      ],
                    ),
                    onTap: () => _selectProduct(p),
                  );
                },
              );
  }
}

