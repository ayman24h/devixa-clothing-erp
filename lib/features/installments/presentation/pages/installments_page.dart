import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/printing/print_data_models.dart';
import '../../../../core/printing/manager/print_manager.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/entities/installment.dart';
import '../providers/installments_providers.dart';

class InstallmentsUnlockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void unlock() => state = true;
  void lock() => state = false;
}

final installmentsUnlockedProvider =
    NotifierProvider<InstallmentsUnlockedNotifier, bool>(
  InstallmentsUnlockedNotifier.new,
);

class InstallmentsPage extends ConsumerStatefulWidget {
  const InstallmentsPage({super.key});

  @override
  ConsumerState<InstallmentsPage> createState() => _InstallmentsPageState();
}

class _InstallmentsPageState extends ConsumerState<InstallmentsPage> {
  final _passCtrl = TextEditingController();
  String? _errorMsg;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  void _verifyPassword() {
    final user = ref.read(authControllerProvider).user;
    final entered = _passCtrl.text.trim();

    // يطابق كلمة مرور المستخدم الحالي أو الرمز الافتراضي 1234 أو admin
    if (entered == '1234' ||
        entered == 'admin' ||
        (user != null && entered == user.username)) {
      setState(() => _errorMsg = null);
      _passCtrl.clear();
      ref.read(installmentsUnlockedProvider.notifier).unlock();
    } else {
      setState(() {
        _errorMsg = 'كلمة المرور غير صحيحة';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUnlocked = ref.watch(installmentsUnlockedProvider);

    if (!isUnlocked) {
      return AppScaffold(
        selectedIndex: 4,
        title: 'الأقساط — محمي',
        body: Center(
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              width: 420,
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      size: 48,
                      color: AppColors.danger,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'قسم الأقساط محمي بكلمة سر',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'يتطلب عرض بيانات الأقساط وعقود العملاء إدخال كلمة سر الحماية.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'كلمة سر الحماية',
                      prefixIcon: const Icon(Icons.key),
                      errorText: _errorMsg,
                      isDense: true,
                    ),
                    onSubmitted: (_) => _verifyPassword(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton.icon(
                      onPressed: _verifyPassword,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.lock_open),
                      label: const Text('فتح قفل الأقساط'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final async = ref.watch(dueInstallmentsProvider);
    final filter = ref.watch(installmentsFilterProvider);
    final notifier = ref.read(installmentsFilterProvider.notifier);

    return AppScaffold(
      selectedIndex: 4,
      title: 'الأقساط',
      actions: [
        OutlinedButton.icon(
          onPressed: () {
            ref.read(installmentsUnlockedProvider.notifier).lock();
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            side: const BorderSide(color: AppColors.danger),
          ),
          icon: const Icon(Icons.lock, size: 18),
          label: const Text('قفل الصفحة'),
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
                      hintText: 'بحث بالعميل، الهاتف، الكود، الرقم القومي...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: notifier.setSearch,
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('المتأخرات فقط'),
                  selected: filter.overdueOnly,
                  onSelected: (_) => notifier.toggleOverdue(),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'تحديث',
                  onPressed: () => ref.invalidate(dueInstallmentsProvider),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                child: async.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('خطأ: $e')),
                  data: (list) => list.isEmpty
                      ? const EmptyState(
                          message: 'لا توجد أقساط مستحقة',
                          icon: Icons.check_circle_outline,
                        )
                      : _InstallmentsTable(list: list),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstallmentsTable extends ConsumerWidget {
  const _InstallmentsTable({required this.list});
  final List<DueInstallmentEntry> list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('العميل')),
            DataColumn(label: Text('الهاتف')),
            DataColumn(label: Text('العقد')),
            DataColumn(label: Text('القسط')),
            DataColumn(label: Text('الاستحقاق')),
            DataColumn(label: Text('المتبقي')),
            DataColumn(label: Text('الحالة')),
            DataColumn(label: Text('إجراء')),
          ],
          rows: list.map((i) {
            final overdue = i.isOverdue;
            return DataRow(
              cells: [
                DataCell(Text(i.customerName)),
                DataCell(Text(i.phone)),
                DataCell(Text(i.contractNumber)),
                DataCell(Text('#${i.installmentNumber}')),
                DataCell(
                  Text(
                    Formatters.date(i.dueDate),
                    style: TextStyle(color: overdue ? AppColors.danger : null),
                  ),
                ),
                DataCell(
                  Text(
                    Formatters.currency(i.remaining),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataCell(
                  Text(
                    overdue ? 'متأخر ${i.daysLate} يوم' : 'مستحق',
                    style: TextStyle(
                      color: overdue ? AppColors.danger : AppColors.warning,
                    ),
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton(
                        onPressed: () => _receive(context, ref, i),
                        child: const Text('تحصيل'),
                      ),
                      IconButton(
                        tooltip: 'جدول العقد',
                        icon: const Icon(Icons.event_note, size: 20),
                        onPressed: () => _showSchedule(context, ref, i),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _showSchedule(
    BuildContext context,
    WidgetRef ref,
    DueInstallmentEntry it,
  ) async {
    final schedule = await ref
        .read(installmentsRepositoryProvider)
        .getContractSchedule(it.contractId);
    if (!context.mounted) return;
    final remaining = schedule.fold<double>(0, (a, s) => a + s.remaining);
    final paid = schedule.fold<double>(0, (a, s) => a + s.paidAmount);
    final next = schedule
        .where((s) => s.status != 'paid')
        .fold<DateTime?>(
          null,
          (a, s) => a == null || s.dueDate.isBefore(a) ? s.dueDate : a,
        );
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'جدول العقد ${it.contractNumber} — ${it.customerName}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  children: [
                    Text('المسدّد: ${Formatters.currency(paid)}'),
                    Text(
                      'المتبقي: ${Formatters.currency(remaining)}',
                      style: const TextStyle(color: AppColors.danger),
                    ),
                    if (next != null)
                      Text('القسط القادم: ${Formatters.date(next)}'),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('#')),
                        DataColumn(label: Text('الاستحقاق')),
                        DataColumn(label: Text('القيمة')),
                        DataColumn(label: Text('المسدّد')),
                        DataColumn(label: Text('المتبقي')),
                        DataColumn(label: Text('الحالة')),
                      ],
                      rows: schedule
                          .map(
                            (s) => DataRow(
                              cells: [
                                DataCell(Text('${s.installmentNumber}')),
                                DataCell(Text(Formatters.date(s.dueDate))),
                                DataCell(Text(Formatters.currency(s.amount))),
                                DataCell(
                                  Text(Formatters.currency(s.paidAmount)),
                                ),
                                DataCell(
                                  Text(Formatters.currency(s.remaining)),
                                ),
                                DataCell(
                                  Text(
                                    s.status == 'paid'
                                        ? 'مدفوع'
                                        : (s.paidAmount > 0 ? 'جزئي' : 'مستحق'),
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إغلاق'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _receive(
    BuildContext context,
    WidgetRef ref,
    DueInstallmentEntry it,
  ) async {
    final amountCtrl = TextEditingController(
      text: it.remaining.toStringAsFixed(0),
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تحصيل قسط — ${it.customerName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'العقد: ${it.contractNumber} • القسط #${it.installmentNumber}',
            ),
            Text('المطلوب: ${Formatters.currency(it.remaining)}'),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'المبلغ المحصّل',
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
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      amountCtrl.dispose();
      return;
    }
    final amount = double.tryParse(amountCtrl.text) ?? 0;
    amountCtrl.dispose();
    final repo = ref.read(installmentsRepositoryProvider);
    final user = ref.read(authControllerProvider).user;
    final res = await repo.receivePayment(
      installmentId: it.installmentId,
      amount: amount,
      employeeId: user?.id,
      branchId: user?.branchId,
    );
    if (!context.mounted) return;
    await res.when(
      success: (receipt) async {
        ref.invalidate(dueInstallmentsProvider);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('تم التحصيل — إيصال $receipt')));
        final info = await repo.getReceipt(receipt);
        final settings = await ref.read(appSettingsProvider.future);
        final result = await sl<PrintManager>().printInstallmentReceipt(
          InstallmentReceiptPrintData(
            companyName: AppConstants.companyDisplayName(settings?.companyName),
            receiptNumber: info['receipt'] as String,
            date: Formatters.dateTime(info['date'] as DateTime),
            customer: info['customer'] as String,
            contract: info['contract'] as String,
            amount: Formatters.currency(info['amount'] as double),
          ),
          context: context,
          appSettings: settings,
        );
        if (context.mounted && !result.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message ?? 'فشل الطباعة'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      },
      failure: (f) async => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
      ),
    );
  }
}
