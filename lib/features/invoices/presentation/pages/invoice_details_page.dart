import 'invoices_list_page.dart';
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
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/entities/invoice.dart';
import '../providers/invoices_providers.dart';

class InvoiceDetailsPage extends ConsumerWidget {
  const InvoiceDetailsPage({super.key, required this.invoiceId});
  final int invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(invoiceDetailsProvider(invoiceId));
    return AppScaffold(
      selectedIndex: 2,
      title: 'تفاصيل الفاتورة',
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (inv) => _Body(invoice: inv),
      ),
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.invoice});
  final InvoiceDetails invoice;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  bool _editing = false;
  bool _saving = false;
  late final _discountCtrl = TextEditingController(
    text: widget.invoice.discount.toStringAsFixed(0),
  );
  late final _notesCtrl = TextEditingController(
    text: widget.invoice.notes ?? '',
  );

  @override
  void dispose() {
    _discountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _print() async {
    final repo = ref.read(invoicesRepositoryProvider);
    final data = await repo.invoiceForPrint(widget.invoice.id);
    final settings = await ref.read(appSettingsProvider.future);
    final companyName = AppConstants.companyDisplayName(settings?.companyName);
    final items = (data['items'] as List)
        .map<PrintLineItem>(
          (it) => PrintLineItem(
            product: it['product'] as String,
            serial: it['serial'] as String?,
            price: Formatters.currency(it['price'] as double),
            quantity: (it['quantity'] as int?) ?? 1,
            total: Formatters.currency(it['total'] as double),
          ),
        )
        .toList();
    final result = await sl<PrintManager>().printInvoice(
      InvoicePrintData(
        companyName: companyName,
        invoiceNumber: data['number'] as String,
        date: Formatters.dateTime(data['date'] as DateTime),
        customer: data['customer'] as String,
        type: (data['type'] as String?) ?? 'cash',
        items: items,
        subtotal: Formatters.currency(
          data['subtotal'] as double? ?? data['total'] as double,
        ),
        discount: Formatters.currency(data['discount'] as double? ?? 0),
        total: Formatters.currency(data['total'] as double),
        paid: Formatters.currency(data['paid'] as double? ?? 0),
        remaining: Formatters.currency(data['remaining'] as double? ?? 0),
      ),
      context: context,
      appSettings: settings,
      destination: PrintDestination.preview,
    );
    if (mounted && !result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message ?? 'فشل الطباعة')),
      );
    }
  }

  Future<void> _saveEdit() async {
    setState(() => _saving = true);
    final repo = ref.read(invoicesRepositoryProvider);
    final res = await repo.updateHeader(
      id: widget.invoice.id,
      customerId: widget.invoice.customerId,
      discount: double.tryParse(_discountCtrl.text) ?? 0,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    res.when(
      success: (_) {
        ref.invalidate(invoiceDetailsProvider(widget.invoice.id));
        ref.invalidate(invoicesListProvider);
        setState(() => _editing = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم تعديل الفاتورة')));
      },
      failure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
      ),
    );
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد إلغاء الفاتورة'),
        content: Text(
          'سيتم إرجاع السيريالات للمخزون و عكس الحركات المالية. هل أنت متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إلغاء الفاتورة'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final repo = ref.read(invoicesRepositoryProvider);
    final user = ref.read(authControllerProvider).user;
    final res = await repo.cancelInvoice(
      widget.invoice.id,
      userId: user?.id,
      branchId: user?.branchId,
    );
    if (!mounted) return;
    res.when(
      success: (_) {
        ref.invalidate(invoiceDetailsProvider(widget.invoice.id));
        ref.invalidate(invoicesListProvider);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم إلغاء الفاتورة')));
      },
      failure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
      ),
    );
  }

  Future<void> _recordPayment() async {
    final inv = widget.invoice;
    final amountCtrl = TextEditingController(
      text: inv.remaining.toStringAsFixed(0),
    );
    final notesCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تسديد دفعة للفاتورة ${inv.number}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('العميل: ${inv.customer}'),
            const SizedBox(height: 4),
            Text(
              'المبلغ المتبقي: ${Formatters.currency(inv.remaining)}',
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'مبلغ الدفعة',
                isDense: true,
                prefixIcon: Icon(Icons.attach_money),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(
                labelText: 'ملاحظات (اختياري)',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد السداد'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      amountCtrl.dispose();
      notesCtrl.dispose();
      return;
    }

    final amount = double.tryParse(amountCtrl.text) ?? 0;
    if (amount <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('المبلغ يجب أن يكون أكبر من الصفر'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      amountCtrl.dispose();
      notesCtrl.dispose();
      return;
    }

    final user = ref.read(authControllerProvider).user;
    final repo = ref.read(invoicesRepositoryProvider);
    final res = await repo.addPayment(
      invoiceId: inv.id,
      amount: amount,
      employeeId: user?.id,
      branchId: user?.branchId,
      notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
    );

    amountCtrl.dispose();
    notesCtrl.dispose();

    if (!mounted) return;
    res.when(
      success: (receipt) {
        ref.invalidate(invoiceDetailsProvider(inv.id));
        ref.invalidate(invoicePaymentsProvider(inv.id));
        ref.invalidate(invoicesListProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم تسجيل الدفعة بنجاح (سند: $receipt)'),
            backgroundColor: AppColors.success,
          ),
        );
      },
      failure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    final badge = invoiceStatusBadge(inv.status);
    final paymentsAsync = ref.watch(invoicePaymentsProvider(inv.id));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // الهيدر
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  inv.number,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badge.color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    badge.label,
                                    style: TextStyle(
                                      color: badge.color,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 16,
                              children: [
                                _info(Icons.person_outline, inv.customer),
                                _info(
                                  Icons.calendar_today,
                                  Formatters.dateTime(inv.date),
                                ),
                                _info(
                                  Icons.payments_outlined,
                                  invoiceTypeLabel(inv.type),
                                ),
                                if (inv.employee.isNotEmpty)
                                  _info(Icons.badge_outlined, inv.employee),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (inv.isActive && inv.remaining > 0)
                            FilledButton.icon(
                              onPressed: _recordPayment,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.payments, size: 18),
                              label: const Text('تسديد دفعة'),
                            ),
                          if (inv.isActive)
                            OutlinedButton.icon(
                              onPressed: () =>
                                  setState(() => _editing = !_editing),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text(_editing ? 'إلغاء التعديل' : 'تعديل'),
                            ),
                          OutlinedButton.icon(
                            onPressed: _print,
                            icon: const Icon(Icons.print_outlined, size: 18),
                            label: const Text('طباعة'),
                          ),
                          if (inv.isActive)
                            OutlinedButton.icon(
                              onPressed: _cancel,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                              ),
                              icon: const Icon(Icons.cancel_outlined, size: 18),
                              label: const Text('إلغاء الفاتورة'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // الملخص المالي
              if (_editing) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'تعديل الفاتورة',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const Divider(),
                        Row(
                          children: [
                            SizedBox(
                              width: 200,
                              child: TextField(
                                controller: _discountCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'الخصم',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextField(
                                controller: _notesCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'ملاحظات',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            FilledButton.icon(
                              onPressed: _saving ? null : _saveEdit,
                              icon: _saving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save),
                              label: const Text('حفظ'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ] else
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _sumCard('المجموع', Formatters.currency(inv.subtotal)),
                    _sumCard('الخصم', Formatters.currency(inv.discount)),
                    _sumCard(
                      'الإجمالي',
                      Formatters.currency(inv.total),
                      color: AppColors.primary,
                    ),
                    _sumCard(
                      'المدفوع',
                      Formatters.currency(inv.paid),
                      color: AppColors.success,
                    ),
                    _sumCard(
                      'المتبقي',
                      Formatters.currency(inv.remaining),
                      color: inv.remaining > 0
                          ? AppColors.danger
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              // بنود الفاتورة
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الأصناف (${inv.items.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const Divider(),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('الصنف')),
                            DataColumn(label: Text('السيريال')),
                            DataColumn(label: Text('السعر')),
                            DataColumn(label: Text('الإجمالي')),
                          ],
                          rows: inv.items
                              .map(
                                (it) => DataRow(
                                  cells: [
                                    DataCell(Text(it.product)),
                                    DataCell(Text(it.serial ?? '-')),
                                    DataCell(
                                      Text(Formatters.currency(it.price)),
                                    ),
                                    DataCell(
                                      Text(Formatters.currency(it.total)),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // سجل الدفعات المسددة
              paymentsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (payments) {
                  if (payments.isEmpty) return const SizedBox.shrink();
                  return Column(
                    children: [
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.history,
                                      size: 20, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'سجل دفعات السداد (${payments.length})',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const Divider(),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  columns: const [
                                    DataColumn(label: Text('رقم السند')),
                                    DataColumn(label: Text('التاريخ')),
                                    DataColumn(label: Text('المبلغ')),
                                    DataColumn(label: Text('المحصل')),
                                    DataColumn(label: Text('ملاحظات')),
                                  ],
                                  rows: payments
                                      .map(
                                        (p) => DataRow(
                                          cells: [
                                            DataCell(Text(
                                                p.receiptNumber ?? '-')),
                                            DataCell(Text(
                                                Formatters.dateTime(p.date))),
                                            DataCell(
                                              Text(
                                                Formatters.currency(p.amount),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.success,
                                                ),
                                              ),
                                            ),
                                            DataCell(Text(p.employee)),
                                            DataCell(Text(p.notes ?? '-')),
                                          ],
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ],
                          ),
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
    );
  }

  Widget _info(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AppColors.textSecondary),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(color: AppColors.textSecondary)),
    ],
  );

  Widget _sumCard(String title, String value, {Color? color}) => SizedBox(
    width: 180,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color ?? AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
