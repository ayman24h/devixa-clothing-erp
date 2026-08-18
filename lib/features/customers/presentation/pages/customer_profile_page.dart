import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/printing/print_data_models.dart';
import '../../../../core/printing/manager/print_manager.dart';
import '../../../../core/printing/printer/print_types.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/entities/customer.dart';
import '../providers/customers_providers.dart';

class CustomerProfilePage extends ConsumerWidget {
  const CustomerProfilePage({super.key, required this.customerId});
  final int customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfile = ref.watch(customerProfileProvider(customerId));

    return AppScaffold(
      selectedIndex: 5,
      title: 'ملف العميل',
      actions: [
        IconButton(
          tooltip: 'تحديث',
          icon: const Icon(Icons.refresh),
          onPressed: () => ref.invalidate(customerProfileProvider(customerId)),
        ),
      ],
      body: asyncProfile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (profile) => _Profile(profile: profile),
      ),
    );
  }
}

class _Profile extends ConsumerWidget {
  const _Profile({required this.profile});
  final CustomerProfile profile;

  Future<void> _printStatement(BuildContext context, WidgetRef ref) async {
    final c = profile.customer;
    final s = profile.summary;
    final settings = await ref.read(appSettingsProvider.future);
    final companyName = AppConstants.companyDisplayName(settings?.companyName);
    final result = await sl<PrintManager>().printStatement(
      CustomerStatementPrintData(
        companyName: companyName,
        customerName: c.fullName,
        customerCode: c.code,
        phone: c.phone,
        totalPurchases: Formatters.currency(s.totalPurchases),
        totalPaid: Formatters.currency(s.totalPaid),
        remaining: Formatters.currency(s.remaining),
        invoiceRows: profile.invoices
            .map(
              (i) => StatementInvoiceRow(
                invoiceNumber: i.invoiceNumber,
                date: Formatters.date(i.date),
                type: (i.type == 'installment' ||
                        i.type == 'credit' ||
                        i.type == 'deferred')
                    ? 'آجل'
                    : 'نقدي',
                total: Formatters.currency(i.total),
                remaining: Formatters.currency(i.remaining),
              ),
            )
            .toList(),
        paymentRows: profile.payments
            .map(
              (p) => StatementPaymentRow(
                receiptNumber: p.receiptNumber ?? '-',
                date: Formatters.date(p.date),
                amount: Formatters.currency(p.amount),
                employee: p.employee,
              ),
            )
            .toList(),
      ),
      context: context,
      appSettings: settings,
      destination: PrintDestination.preview,
    );
    if (context.mounted && !result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message ?? 'فشل الطباعة')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = profile.customer;
    final s = profile.summary;
    final badge = customerStatusBadge(c.status);

    return DefaultTabController(
      length: 3,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // الهيدر
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: Text(
                        c.fullName.isNotEmpty ? c.fullName[0] : '؟',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                c.fullName,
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
                              _info(Icons.qr_code, c.code),
                              _info(Icons.phone, c.phone),
                              if (c.nationalId != null)
                                _info(Icons.badge_outlined, c.nationalId!),
                              if (c.registrationDate != null)
                                _info(
                                  Icons.calendar_today,
                                  Formatters.date(c.registrationDate!),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            await context.push('/customers/${c.id}/edit');
                            ref.invalidate(customerProfileProvider(c.id!));
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('تعديل'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _printStatement(context, ref),
                          icon: const Icon(Icons.print_outlined, size: 18),
                          label: const Text('كشف حساب'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              Clipboard.setData(ClipboardData(text: c.phone)),
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('نسخ الهاتف'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // الملخص المالي
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                _sumCard(
                  'إجمالي المشتريات',
                  Formatters.currency(s.totalPurchases),
                  AppColors.primary,
                ),
                _sumCard(
                  'المسدّد',
                  Formatters.currency(s.totalPaid),
                  AppColors.success,
                ),
                _sumCard(
                  'المتبقي على العميل',
                  Formatters.currency(s.remaining),
                  s.remaining > 0 ? AppColors.danger : AppColors.textSecondary,
                ),
                _sumCard(
                  'حسابات آجلة نشطة',
                  '${s.activeContracts}',
                  AppColors.info,
                ),
                _sumCard(
                  'آخر دفعة',
                  s.lastPayment == null ? '-' : Formatters.date(s.lastPayment!),
                  AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // التبويبات
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColors.primary,
              tabs: [
                Tab(text: 'حسابات الآجل'),
                Tab(text: 'الفواتير'),
                Tab(text: 'سجل الدفعات'),
              ],
            ),
            SizedBox(
              height: 360,
              child: TabBarView(
                children: [
                  _contractsTab(),
                  _invoicesTab(context),
                  _paymentsTab(),
                ],
              ),
            ),
          ],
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

  Widget _sumCard(String title, String value, Color color) => SizedBox(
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
                color: color,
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

  Widget _contractsTab() {
    if (profile.contracts.isEmpty) {
      return const EmptyState(
        message: 'لا توجد حسابات آجل',
        icon: Icons.account_balance_wallet_outlined,
      );
    }
    return ListView(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('رقم الحساب/العقد')),
              DataColumn(label: Text('الفاتورة')),
              DataColumn(label: Text('المدفوع مقدماً')),
              DataColumn(label: Text('المتبقي')),
              DataColumn(label: Text('الحالة')),
            ],
            rows: profile.contracts
                .map(
                  (ct) => DataRow(
                    cells: [
                      DataCell(Text(ct.contractNumber)),
                      DataCell(Text(ct.invoiceNumber ?? '-')),
                      DataCell(Text(Formatters.currency(ct.downPayment))),
                      DataCell(
                        Text(
                          Formatters.currency(ct.remainingAmount),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ct.remainingAmount > 0
                                ? AppColors.danger
                                : AppColors.success,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(ct.status == 'completed'
                            ? 'مسدد بالكامل'
                            : (ct.status == 'active' ? 'نشط' : ct.status)),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _invoicesTab(BuildContext context) {
    if (profile.invoices.isEmpty) {
      return const EmptyState(
        message: 'لا توجد فواتير',
        icon: Icons.receipt_long_outlined,
      );
    }
    return ListView(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('رقم الفاتورة')),
              DataColumn(label: Text('التاريخ')),
              DataColumn(label: Text('النوع')),
              DataColumn(label: Text('الإجمالي')),
              DataColumn(label: Text('المتبقي')),
              DataColumn(label: Text('الموظف')),
              DataColumn(label: Text('عرض')),
            ],
            rows: profile.invoices
                .map(
                  (i) => DataRow(
                    cells: [
                      DataCell(Text(i.invoiceNumber)),
                      DataCell(Text(Formatters.date(i.date))),
                      DataCell(Text(
                        (i.type == 'installment' ||
                                i.type == 'credit' ||
                                i.type == 'deferred')
                            ? 'آجل'
                            : 'نقدي',
                      )),
                      DataCell(Text(Formatters.currency(i.total))),
                      DataCell(
                        Text(
                          Formatters.currency(i.remaining),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: i.remaining > 0
                                ? AppColors.danger
                                : AppColors.success,
                          ),
                        ),
                      ),
                      DataCell(Text(i.employee)),
                      DataCell(
                        IconButton(
                          icon: const Icon(Icons.open_in_new, size: 18),
                          tooltip: 'عرض الفاتورة',
                          onPressed: () => context.push('/invoices/${i.id}'),
                        ),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _paymentsTab() {
    if (profile.payments.isEmpty) {
      return const EmptyState(
        message: 'لا توجد دفعات',
        icon: Icons.payments_outlined,
      );
    }
    return ListView(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('الإيصال')),
              DataColumn(label: Text('التاريخ')),
              DataColumn(label: Text('المبلغ')),
              DataColumn(label: Text('الموظف')),
              DataColumn(label: Text('ملاحظات')),
            ],
            rows: profile.payments
                .map(
                  (p) => DataRow(
                    cells: [
                      DataCell(Text(p.receiptNumber ?? '-')),
                      DataCell(Text(Formatters.date(p.date))),
                      DataCell(Text(Formatters.currency(p.amount))),
                      DataCell(Text(p.employee)),
                      DataCell(Text(p.notes ?? '-')),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
