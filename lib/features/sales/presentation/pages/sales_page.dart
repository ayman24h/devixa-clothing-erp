import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/printing/print_data_models.dart';
import '../../../../core/printing/manager/print_manager.dart';
import '../../../../core/printing/printer/print_types.dart';
import '../../../../core/utils/formatters.dart';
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
    if (code.isEmpty) return;
    final repo = ref.read(salesRepositoryProvider);
    final res = await repo.scan(code);
    if (!mounted) return;
    _barcode.clear();
    _barcodeFocus.requestFocus();
    res.when(
      success: (scan) {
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
                warrantyMonths: scan.warrantyMonths,
              ),
            );
        if (!added) _snack('السيريال مضاف بالفعل', error: true);
      },
      failure: (f) => _snack(f.message, error: true),
    );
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
      _snack('فاتورة التقسيط تتطلب اختيار عميل', error: true);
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(posControllerProvider);
    return AppScaffold(
      selectedIndex: 1,
      title: 'نقطة البيع',
      body: Padding(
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
                  TextField(
                    controller: _barcode,
                    focusNode: _barcodeFocus,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'امسح الباركود أو اكتب السيريال ثم Enter',
                      prefixIcon: const Icon(Icons.qr_code_scanner),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: _scan,
                      ),
                    ),
                    onSubmitted: (_) => _scan(),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Card(
                      child: state.lines.isEmpty
                          ? const EmptyState(
                              message: 'امسح سيريال لإضافته للفاتورة',
                              icon: Icons.shopping_cart_outlined,
                            )
                          : SingleChildScrollView(
                              child: SizedBox(
                                width: double.infinity,
                                child: DataTable(
                                  columns: const [
                                    DataColumn(label: Text('الصنف')),
                                    DataColumn(label: Text('السيريال')),
                                    DataColumn(label: Text('السعر')),
                                    DataColumn(label: Text('')),
                                  ],
                                  rows: state.lines
                                      .map(
                                        (l) => DataRow(
                                          cells: [
                                            DataCell(Text(l.productName)),
                                            DataCell(Text(l.serialNumber)),
                                            DataCell(
                                              Text(
                                                Formatters.currency(
                                                  l.priceFor(
                                                    state.isInstallment,
                                                    state.installmentPercentage,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  color: AppColors.danger,
                                                  size: 20,
                                                ),
                                                onPressed: () => ref
                                                    .read(
                                                      posControllerProvider
                                                          .notifier,
                                                    )
                                                    .removeLine(l.serialId),
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // لوحة الدفع
            SizedBox(
              width: 340,
              child: _CheckoutPanel(
                state: state,
                saving: _saving,
                onPickCustomer: _pickCustomer,
                onCheckout: _checkout,
              ),
            ),
          ],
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
  late final _installmentCountCtrl = TextEditingController(
    text: '${widget.state.installmentCount}',
  );

  @override
  void dispose() {
    _installmentCountCtrl.dispose();
    super.dispose();
  }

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
              label: Text(state.customerName ?? 'اختيار عميل (اختياري للكاش)'),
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
                  label: Text('تقسيط'),
                  icon: Icon(Icons.calendar_month),
                ),
              ],
              selected: {state.isInstallment},
              onSelectionChanged: (s) => notifier.setInstallment(s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                labelText: 'الخصم',
                isDense: true,
              ),
              keyboardType: TextInputType.number,
              onChanged: (v) => notifier.setDiscount(double.tryParse(v) ?? 0),
            ),
            if (state.isInstallment) ...[
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'المقدم',
                  isDense: true,
                ),
                keyboardType: TextInputType.number,
                onChanged: (v) =>
                    notifier.setDownPayment(double.tryParse(v) ?? 0),
              ),
              const SizedBox(height: 12),
              // نسبة التقسيط
              Wrap(
                spacing: 6,
                children: [10, 15, 20, 25].map((p) {
                  return ChoiceChip(
                    label: Text('$p%'),
                    selected: state.installmentPercentage == p,
                    onSelected: (_) =>
                        notifier.setInstallmentPercentage(p.toDouble()),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'نسبة مخصصة (%)',
                  isDense: true,
                ),
                keyboardType: TextInputType.number,
                onChanged: (v) =>
                    notifier.setInstallmentPercentage(double.tryParse(v) ?? 15),
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'عدد الأقساط',
                  isDense: true,
                ),
                keyboardType: TextInputType.number,
                controller: _installmentCountCtrl,
                onChanged: (v) =>
                    notifier.setInstallmentCount(int.tryParse(v) ?? 1),
              ),
            ],
            const Divider(height: 24),
            _row('المجموع', Formatters.currency(state.subtotal)),
            _row('الخصم', Formatters.currency(state.discount)),
            _row('الإجمالي', Formatters.currency(state.total), bold: true),
            if (state.isInstallment) ...[
              _row('المقدم', Formatters.currency(state.downPayment)),
              _row('المتبقي', Formatters.currency(state.remaining)),
              _row('القسط الشهري', Formatters.currency(state.monthly)),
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

  Widget _row(String label, String value, {bool bold = false}) => Padding(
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
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 560),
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
      ),
    );
  }
}
