import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../core/printing/print_data_models.dart';
import '../../../../../core/printing/printer/print_types.dart';
import '../../providers/printing_providers.dart';
import '../settings_common.dart';

enum _TestType { text, invoice, barcode, alignment }

/// مركز اختبار الطباعة — اختيار طابعة ونوع اختبار ثم طباعة عيّنة حقيقية.
class TestPrintingPanel extends ConsumerStatefulWidget {
  const TestPrintingPanel({super.key});
  @override
  ConsumerState<TestPrintingPanel> createState() => _TestPrintingPanelState();
}

class _TestPrintingPanelState extends ConsumerState<TestPrintingPanel> {
  int? _profileId; // null = auto
  _TestType _type = _TestType.text;
  bool _printing = false;

  Future<void> _print() async {
    setState(() => _printing = true);
    final manager = ref.read(printManagerProvider);
    PrintResult result;
    try {
      switch (_type) {
        case _TestType.barcode:
          result = await manager.printLabels(
            const [
              BarcodeLabelData(
                productName: 'منتج تجريبي',
                barcode: '1234567890128',
                sellingPrice: '100 ج.م',
              ),
            ],
            context: context,
            profileId: _profileId,
          );
          break;
        case _TestType.invoice:
          result = await manager.printInvoice(
            _sampleInvoice(),
            context: context,
            profileId: _profileId,
          );
          break;
        case _TestType.text:
          result = await manager.printInvoice(
            _sampleText(),
            context: context,
            profileId: _profileId,
          );
          break;
        case _TestType.alignment:
          result = await manager.printInvoice(
            _sampleAlignment(),
            context: context,
            profileId: _profileId,
          );
          break;
      }
    } catch (e) {
      result = PrintResult.failure('$e');
    }
    if (!mounted) return;
    setState(() => _printing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.success
            ? 'تم إرسال صفحة الاختبار للطابعة'
            : (result.message ?? 'فشلت الطباعة')),
        backgroundColor: result.success ? AppColors.success : AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(printerProfilesListProvider);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SettingsSectionHeader(
                title: 'اختبار الطباعة',
                subtitle: 'اطبع صفحة اختبار للتأكد من إعدادات الطابعة والقالب',
                icon: Icons.print,
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('الطابعة',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                      const SizedBox(height: 6),
                      profiles.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('خطأ: $e'),
                        data: (list) {
                          final ids = list.map((p) => p.id).toSet();
                          final value =
                              ids.contains(_profileId) ? _profileId : null;
                          return DropdownButtonFormField<int?>(
                            value: value,
                            isExpanded: true,
                            decoration:
                                const InputDecoration(isDense: true),
                            items: [
                              const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('تلقائي (حسب الإسناد)')),
                              ...list.map((p) => DropdownMenuItem<int?>(
                                  value: p.id, child: Text(p.name))),
                            ],
                            onChanged: (v) => setState(() => _profileId = v),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text('نوع الاختبار',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _chip('اختبار نصي', _TestType.text),
                          _chip('اختبار فاتورة', _TestType.invoice),
                          _chip('اختبار باركود', _TestType.barcode),
                          _chip('اختبار المحاذاة', _TestType.alignment),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _printing ? null : _print,
                icon: _printing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.print),
                label: const Text('طباعة صفحة اختبار'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, _TestType type) {
    final selected = _type == type;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _type = type),
    );
  }

  // ---- Sample documents -----------------------------------------------------

  InvoicePrintData _sampleInvoice() => const InvoicePrintData(
        companyName: 'AM Tech ERP',
        invoiceNumber: 'TEST-0001',
        date: '2024/01/01 12:00',
        customer: 'عميل تجريبي',
        type: 'cash',
        items: [
          PrintLineItem(
              product: 'منتج تجريبي أول',
              serial: 'SN-0001',
              price: '150.00 ج.م',
              quantity: 1,
              total: '150.00 ج.م'),
          PrintLineItem(
              product: 'منتج تجريبي ثانٍ',
              price: '75.50 ج.م',
              quantity: 2,
              total: '151.00 ج.م'),
        ],
        subtotal: '301.00 ج.م',
        discount: '1.00 ج.م',
        total: '300.00 ج.م',
        paid: '300.00 ج.م',
        remaining: '0.00 ج.م',
        notes: 'هذه فاتورة اختبار — ليست عملية بيع حقيقية',
      );

  InvoicePrintData _sampleText() => const InvoicePrintData(
        companyName: 'AM Tech ERP',
        invoiceNumber: 'TEXT-TEST',
        date: '2024/01/01 12:00',
        customer: 'اختبار الطباعة النصية',
        type: 'cash',
        items: [
          PrintLineItem(
              product: 'سطر نص تجريبي للتأكد من وضوح الأحرف العربية',
              price: '—',
              total: '—'),
          PrintLineItem(
              product: 'ABCDEFG abcdefg 0123456789',
              price: '—',
              total: '—'),
        ],
        subtotal: '—',
        discount: '',
        total: '—',
        paid: '—',
        remaining: '—',
        notes: 'إذا ظهر هذا النص واضحًا فالطابعة تعمل بشكل صحيح',
      );

  InvoicePrintData _sampleAlignment() => const InvoicePrintData(
        companyName: '| اختبار المحاذاة |',
        invoiceNumber: '<<< يمين',
        date: 'يسار >>>',
        customer: '==================',
        type: 'cash',
        items: [
          PrintLineItem(
              product: '################################',
              price: 'L', total: 'R'),
          PrintLineItem(
              product: '||||||||||||||||||||||||||||||||',
              price: 'L', total: 'R'),
        ],
        subtotal: '----------------',
        discount: '',
        total: '================',
        paid: '----------------',
        remaining: '================',
        notes: 'تأكد أن الحواف اليمنى واليسرى غير مقصوصة',
      );
}
