import 'package:drift/drift.dart' show Variable, Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../database/app_database.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../providers/vaults_providers.dart';
import 'z_report_printer.dart';

class CloseShiftDialog extends ConsumerStatefulWidget {
  final Shift shift;

  const CloseShiftDialog({super.key, required this.shift});

  @override
  ConsumerState<CloseShiftDialog> createState() => _CloseShiftDialogState();
}

class _CloseShiftDialogState extends ConsumerState<CloseShiftDialog> {
  final _formKey = GlobalKey<FormState>();
  final _actualCashController = TextEditingController();
  final _notesController = TextEditingController();

  double _salesCash = 0;
  double _expensesCash = 0;
  bool _loadingStats = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _calculateShiftTotals();
  }

  @override
  void dispose() {
    _actualCashController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _calculateShiftTotals() async {
    final db = sl<AppDatabase>();
    try {
      final startTimeSec = widget.shift.startTime.millisecondsSinceEpoch ~/ 1000;
      
      // Calculate sales cash during shift
      final salesResult = await db.customSelect(
        "SELECT COALESCE(SUM(paid), 0) AS total FROM invoices "
        "WHERE status = 'active' AND deleted_at IS NULL "
        "AND payment_method = 'cash' "
        "AND invoice_date >= ? "
        "${widget.shift.userId != null ? "AND employee_id = ${widget.shift.userId}" : ""}",
        variables: [Variable.withInt(startTimeSec)],
      ).getSingle();
      
      // Calculate expenses paid in cash during shift
      final expensesResult = await db.customSelect(
        "SELECT COALESCE(SUM(amount), 0) AS total FROM expenses "
        "WHERE deleted_at IS NULL "
        "AND date >= ? "
        "${widget.shift.userId != null ? "AND employee_id = ${widget.shift.userId}" : ""}",
        variables: [Variable.withInt(startTimeSec)],
      ).getSingle();

      final s = (salesResult.data.values.first as num).toDouble();
      final e = (expensesResult.data.values.first as num).toDouble();

      if (mounted) {
        setState(() {
          _salesCash = s;
          _expensesCash = e;
          _loadingStats = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  double get expectedCash => widget.shift.startingCash + _salesCash - _expensesCash;
  double? get actualCash => double.tryParse(_actualCashController.text.trim());
  double? get difference => actualCash != null ? actualCash! - expectedCash : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final success = await ref.read(vaultsControllerProvider.notifier).closeShift(
      shiftId: widget.shift.id,
      actualCash: actualCash ?? 0,
      expectedCash: expectedCash,
      totalSalesCash: _salesCash,
      totalExpensesCash: _expensesCash,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    setState(() => _isSubmitting = false);
    if (mounted && success) {
      final closedShift = widget.shift.copyWith(
        actualCash: Value(actualCash ?? 0.0),
        expectedCash: expectedCash,
        totalSalesCash: _salesCash,
        totalExpensesCash: _expensesCash,
        difference: Value((actualCash ?? 0.0) - expectedCash),
        notes: Value(_notesController.text.trim().isEmpty ? null : _notesController.text.trim()),
        endTime: Value(DateTime.now()),
        status: 'closed',
      );

      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تقفيل الوردية وإصدار تقرير Z-Report بنجاح'),
          backgroundColor: AppColors.success,
        ),
      );

      // Offer printing
      try {
        final settings = ref.read(appSettingsProvider).value;
        await ZReportPrinter.printZReport(
          context,
          shift: closedShift,
          companyName: settings?.companyName ?? '',
        );
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 520,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.receipt_long, color: AppColors.warning, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تقفيل الوردية (${widget.shift.shiftNumber})',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('بدأت في: ${Formatters.dateTime(widget.shift.startTime)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 28),
              if (_loadingStats)
                const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
              else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _buildRow('العهدة الافتتاحية:', Formatters.currency(widget.shift.startingCash), Colors.blueGrey),
                      const SizedBox(height: 8),
                      _buildRow('+ مبيعات نقدية خلال الوردية:', Formatters.currency(_salesCash), AppColors.success),
                      const SizedBox(height: 8),
                      _buildRow('- مصروفات نقدية مسددة:', Formatters.currency(_expensesCash), AppColors.danger),
                      const Divider(height: 20),
                      _buildRow('المبلغ المتوقع في الدرج:', Formatters.currency(expectedCash), AppColors.primary, isBold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _actualCashController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'النقدية الفعلية بعد الجرد (الموجودة بالدرج حالياً)',
                    prefixIcon: Icon(Icons.inventory),
                    suffixText: 'ج.م',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'يرجى إدخال المبلغ الفعلي في الدرج';
                    if (double.tryParse(val.trim()) == null) return 'قيمة غير صالحة';
                    return null;
                  },
                ),
                if (difference != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: difference == 0
                          ? AppColors.success.withValues(alpha: 0.1)
                          : (difference! > 0 ? Colors.green.withValues(alpha: 0.1) : AppColors.danger.withValues(alpha: 0.1)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          difference == 0
                              ? Icons.check_circle
                              : (difference! > 0 ? Icons.add_circle : Icons.warning),
                          size: 20,
                          color: difference == 0
                              ? AppColors.success
                              : (difference! > 0 ? Colors.green : AppColors.danger),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          difference == 0
                              ? 'المطابقة تامة: لا يوجد عجز أو زيادة'
                              : (difference! > 0
                                  ? 'يوجد زيادة قدرها: ${Formatters.currency(difference!)}'
                                  : 'يوجد عجز قدره: ${Formatters.currency(difference!.abs())}'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: difference == 0
                                ? AppColors.success
                                : (difference! > 0 ? Colors.green : AppColors.danger),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات الإغلاق والتسوية (اختياري)',
                    prefixIcon: Icon(Icons.note_alt_outlined),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                    child: const Text('إلغاء'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                    icon: _isSubmitting
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check_circle_outline),
                    label: const Text('اعتماد وتقفيل الوردية'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, Color color, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, fontSize: isBold ? 14 : 13)),
        Text(value, style: TextStyle(color: color, fontWeight: isBold ? FontWeight.bold : FontWeight.w600, fontSize: isBold ? 15 : 13)),
      ],
    );
  }
}
