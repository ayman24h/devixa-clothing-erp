import 'package:devixa_erp_system/shared/widgets/app_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../providers/reports_providers.dart';
import '../widgets/report_charts.dart';

import '../../../purchases/presentation/providers/purchases_providers.dart';
import '../../../../shared/widgets/responsive_table_container.dart';

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppScaffold(
      selectedIndex: 12,
      title: 'التقارير',
      actions: [
        IconButton(
          tooltip: 'رجوع',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.dashboard),
        ),
      ],
      body: DefaultTabController(
        length: 12,
        child: Column(
          children: [
            Material(
              color: Theme.of(context).cardColor,
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.primary,
                unselectedLabelColor:
                    isDark ? Colors.white70 : AppColors.textSecondary,
                tabs: const [
                  Tab(text: 'المبيعات'),
                  Tab(text: 'الأرباح'),
                  Tab(text: 'المصروفات'),
                  Tab(text: 'الآجل والمديونيات'),
                  Tab(text: 'العملاء'),
                  Tab(text: 'المخزون'),
                  Tab(text: 'حركة المشتريات'),
                  Tab(text: 'الأكثر مبيعاً'),
                  Tab(text: 'الأكثر ربحية'),
                  Tab(text: 'نواقص المخزون'),
                  Tab(text: 'الأصناف الراكدة'),
                  Tab(text: 'الموظفون'),
                ],
              ),
            ),
            // Filter bar
            const _FilterBar(),
            const Expanded(
              child: TabBarView(
                children: [
                  _SalesTab(),
                  _ProfitTab(),
                  _ExpensesTab(),
                  _InstallmentsTab(),
                  _CustomersTab(),
                  _InventoryTab(),
                  _PurchasesMovementTab(),
                  _BestSellingTab(),
                  _TopProfitableTab(),
                  _LowStockTab(),
                  _DeadStockTab(),
                  _BestEmployeesTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Filter Bar ----

class _FilterBar extends ConsumerWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(reportsFilterProvider);
    final notifier = ref.read(reportsFilterProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF191928) : const Color(0xFFEFEFEF),
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.white10 : AppColors.border,
          ),
        ),
      ),
      child: Row(
        children: [
          Text(
            'من: ${filter.dateFrom != null ? Formatters.date(filter.dateFrom!) : '-'}',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white70 : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.calendar_today, size: 16),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: filter.dateFrom ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (d != null) notifier.setDateFrom(d);
            },
          ),
          const SizedBox(width: 8),
          Text(
            'إلى: ${filter.dateTo != null ? Formatters.date(filter.dateTo!) : '-'}',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white70 : AppColors.textSecondary,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today, size: 16),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: filter.dateTo ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (d != null) notifier.setDateTo(d);
            },
          ),
          const Spacer(),
          IconButton(
            tooltip: 'إعادة تعيين',
            icon: const Icon(Icons.refresh, size: 18),
            onPressed: () => notifier.reset(),
          ),
        ],
      ),
    );
  }
}

// ---- Sales Tab ----

class _SalesTab extends ConsumerWidget {
  const _SalesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(salesReportProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (d) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              children: [
                _statCard(
                  'إجمالي المبيعات',
                  Formatters.currency(d.totalSales),
                  Icons.point_of_sale,
                  AppColors.primary,
                ),
                _statCard(
                  'عدد الفواتير',
                  '${d.salesCount}',
                  Icons.receipt_long,
                  AppColors.info,
                ),
                _statCard(
                  'متوسط الفاتورة',
                  Formatters.currency(d.avgSale),
                  Icons.trending_up,
                  AppColors.accent,
                ),
                _statCard(
                  'المرتجعات',
                  Formatters.currency(d.returnAmount),
                  Icons.assignment_return_outlined,
                  AppColors.warning,
                ),
                _statCard(
                  'صافي المبيعات',
                  Formatters.currency(d.netSales),
                  Icons.account_balance_wallet,
                  AppColors.primary,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ReportBarChart(
              title: 'المبيعات حسب النوع',
              bars: [
                (label: 'كاش', value: d.cashSales, color: AppColors.success),
                (
                  label: 'تقسيط',
                  value: d.installmentSales,
                  color: AppColors.info,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Profit Tab ----

class _ProfitTab extends ConsumerWidget {
  const _ProfitTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(profitReportProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (d) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              children: [
                _statCard(
                  'الإيرادات',
                  Formatters.currency(d.revenue),
                  Icons.attach_money,
                  AppColors.primary,
                ),
                _statCard(
                  'تكلفة البضاعة',
                  Formatters.currency(d.cogs),
                  Icons.money_off,
                  AppColors.warning,
                ),
                _statCard(
                  'مصروفات',
                  Formatters.currency(d.expenses),
                  Icons.payments_outlined,
                  AppColors.danger,
                ),
                _statCard(
                  'المرتجعات',
                  Formatters.currency(d.returnAmount),
                  Icons.assignment_return_outlined,
                  AppColors.warning,
                ),
                _statCard(
                  'صافي الربح',
                  Formatters.currency(d.netProfit),
                  Icons.trending_up,
                  d.netProfit >= 0 ? AppColors.success : AppColors.danger,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'تفاصيل الأرباح',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(),
                    _row('الإيرادات', Formatters.currency(d.revenue)),
                    _row(
                      'تكلفة البضاعة المباعة (COGS)',
                      Formatters.currency(d.cogs),
                    ),
                    _row(
                      'إجمالي الربح',
                      Formatters.currency(d.grossProfit),
                      bold: true,
                    ),
                    _row('المصروفات', Formatters.currency(d.expenses)),
                    _row(
                      'صافي الربح',
                      Formatters.currency(d.netProfit),
                      bold: true,
                      color: d.netProfit >= 0
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                    _row('هامش الربح', '${d.profitMargin.toStringAsFixed(1)}%'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Expenses Tab ----

class _ExpensesTab extends ConsumerWidget {
  const _ExpensesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(expensesReportProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (d) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statCard(
              'إجمالي المصروفات',
              Formatters.currency(d.totalExpenses),
              Icons.money_off,
              AppColors.danger,
            ),
            const SizedBox(height: 16),
            if (d.byCategory.isNotEmpty)
              ReportDonutChart(
                title: 'المصروفات حسب التصنيف',
                segments: d.byCategory.asMap().entries.map((e) {
                  final colors = [
                    AppColors.danger,
                    AppColors.warning,
                    AppColors.info,
                    AppColors.primary,
                    AppColors.accent,
                    AppColors.textSecondary,
                  ];
                  return (
                    label: e.value.categoryName,
                    value: e.value.amount,
                    color: colors[e.key % colors.length],
                  );
                }).toList(),
              ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'تفصيل التصنيفات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(),
                    for (final c in d.byCategory)
                      _row(c.categoryName, Formatters.currency(c.amount)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Installments Tab ----

class _InstallmentsTab extends ConsumerWidget {
  const _InstallmentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(installmentsReportProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (d) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              children: [
                _statCard(
                  'إجمالي المحصل',
                  Formatters.currency(d.totalCollected),
                  Icons.check_circle,
                  AppColors.success,
                ),
                _statCard(
                  'مستحق',
                  Formatters.currency(d.totalPending),
                  Icons.event_available,
                  AppColors.warning,
                ),
                _statCard(
                  'متأخر',
                  Formatters.currency(d.totalOverdue),
                  Icons.warning,
                  AppColors.danger,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ReportDonutChart(
              title: 'توزيع مديونيات الآجل',
              segments: [
                (
                  label: 'محصل (${d.collectedCount})',
                  value: d.totalCollected,
                  color: AppColors.success,
                ),
                (
                  label: 'مستحق (${d.pendingCount})',
                  value: d.totalPending,
                  color: AppColors.warning,
                ),
                (
                  label: 'متأخر (${d.overdueCount})',
                  value: d.totalOverdue,
                  color: AppColors.danger,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Customers Tab ----

class _CustomersTab extends ConsumerWidget {
  const _CustomersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(customersReportProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (d) => Wrap(
          spacing: 12,
          children: [
            _statCard(
              'إجمالي العملاء',
              '${d.totalCustomers}',
              Icons.people,
              AppColors.primary,
            ),
            _statCard(
              'عملاء جدد هذا الشهر',
              '${d.newThisMonth}',
              Icons.person_add,
              AppColors.success,
            ),
            _statCard(
              'عملاء نشطون',
              '${d.activeCustomers}',
              Icons.person,
              AppColors.info,
            ),
            _statCard(
              'إجمالي المشتريات',
              Formatters.currency(d.totalPurchases),
              Icons.shopping_cart,
              AppColors.accent,
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Inventory Tab ----

class _InventoryTab extends ConsumerWidget {
  const _InventoryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(inventoryReportProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (d) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              children: [
                _statCard(
                  'قيمة المخزون',
                  Formatters.currency(d.totalValue),
                  Icons.inventory,
                  AppColors.primary,
                ),
                _statCard(
                  'متاح',
                  '${d.available}',
                  Icons.check_circle,
                  AppColors.success,
                ),
                _statCard('مباع', '${d.sold}', Icons.sell, AppColors.info),
                _statCard(
                  'تالف/مفقود',
                  '${d.damaged}',
                  Icons.dangerous,
                  AppColors.danger,
                ),
                _statCard(
                  'مخزون منخفض',
                  '${d.lowStockCount}',
                  Icons.warning,
                  AppColors.warning,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Best Selling Tab ----

class _BestSellingTab extends ConsumerWidget {
  const _BestSellingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(bestSellingProductsProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('لا توجد بيانات'))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ReportBarChart(
                    title: 'أعلى المنتجات مبيعاً',
                    bars: list
                        .map(
                          (p) => (
                            label: p.productName.length > 10
                                ? '${p.productName.substring(0, 10)}...'
                                : p.productName,
                            value: p.totalRevenue,
                            color: AppColors.primary,
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ResponsiveTableContainer(
                        minWidth: 500,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('المنتج')),
                            DataColumn(label: Text('الكود')),
                            DataColumn(label: Text('الكمية')),
                            DataColumn(label: Text('الإيراد')),
                          ],
                          rows: list
                              .map(
                                (p) => DataRow(
                                  cells: [
                                    DataCell(Text(p.productName)),
                                    DataCell(Text(p.code)),
                                    DataCell(Text('${p.quantitySold}')),
                                    DataCell(
                                      Text(Formatters.currency(p.totalRevenue)),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ---- Best Employees Tab ----

class _BestEmployeesTab extends ConsumerWidget {
  const _BestEmployeesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(bestEmployeesProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('لا توجد بيانات'))
            : Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ResponsiveTableContainer(
                    minWidth: 450,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('الموظف')),
                        DataColumn(label: Text('عدد المبيعات')),
                        DataColumn(label: Text('إجمالي المبيعات')),
                      ],
                      rows: list
                          .map(
                            (e) => DataRow(
                              cells: [
                                DataCell(Text(e.employeeName)),
                                DataCell(Text('${e.salesCount}')),
                                DataCell(Text(Formatters.currency(e.totalSales))),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

// ---- Helpers ----

Widget _statCard(String title, String value, IconData icon, Color color) {
  return SizedBox(
    width: 220,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(title, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _row(String label, String value, {bool bold = false, Color? color}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: color,
            fontSize: bold ? 16 : 14,
          ),
        ),
      ],
    ),
  );
}

// ---- Purchases Movement Tab ----

class _PurchasesMovementTab extends ConsumerWidget {
  const _PurchasesMovementTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchasesAsync = ref.watch(purchasesListProvider);
    final summaryAsync = ref.watch(purchasesSummaryProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Action Bar
          Row(
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('طباعة تقرير المشتريات')),
                  );
                },
                icon: const Icon(Icons.print, size: 18),
                label: const Text('طباعة التقرير'),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'تحديث',
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  ref.invalidate(purchasesListProvider);
                  ref.invalidate(purchasesSummaryProvider);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Summary Cards
          summaryAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => const SizedBox(),
            data: (summary) => Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _statCard(
                  'عدد فواتير الشراء',
                  '${summary.totalCount}',
                  Icons.receipt_long,
                  AppColors.info,
                ),
                _statCard(
                  'إجمالي المشتريات',
                  Formatters.currency(summary.totalAmount),
                  Icons.shopping_bag_outlined,
                  AppColors.primary,
                ),
                _statCard(
                  'المدفوع كاش',
                  Formatters.currency(summary.cashAmount),
                  Icons.payments_outlined,
                  AppColors.success,
                ),
                _statCard(
                  'المتبقي (أجل)',
                  Formatters.currency(summary.creditAmount),
                  Icons.assignment_outlined,
                  AppColors.danger,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Purchases Table
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: AppColors.border),
            ),
            child: purchasesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Text('خطأ: $e'),
              ),
              data: (invoices) {
                if (invoices.isEmpty) {
                  return const Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text('لا توجد فواتير شراء في هذه الفترة',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  );
                }
                return ResponsiveTableContainer(
                  minWidth: 700,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('رقم الفاتورة', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('التاريخ', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('المورد', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('طريقة الدفع', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('المدفوع', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('المتبقي', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    rows: invoices.map<DataRow>((inv) {
                      return DataRow(cells: [
                        DataCell(Text(inv.invoiceNumber, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary))),
                        DataCell(Text(Formatters.date(inv.invoiceDate))),
                        DataCell(Text(inv.supplierName.isNotEmpty ? inv.supplierName : 'غير محدد')),
                        DataCell(Text(inv.paymentMethod == 'cash' || inv.paymentMethod == 'كاش' ? 'كاش' : 'أجل')),
                        DataCell(Text(Formatters.currency(inv.total))),
                        DataCell(Text(Formatters.currency(inv.paid))),
                        DataCell(Text(Formatters.currency(inv.remaining))),
                      ]);
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Top Profitable Tab ----

class _TopProfitableTab extends ConsumerWidget {
  const _TopProfitableTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(topProfitableProductsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('المنتجات الأكثر تحقيقاً للأرباح الصافية',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('تحليل المنتجات التي تدر أعلى هامش وصافي ربح مالي',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          Card(
            child: asyncData.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
              error: (e, _) => Center(child: Padding(padding: EdgeInsets.all(24), child: Text('خطأ: $e'))),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text('لا توجد مبيعات مسجلة في هذه الفترة لحساب الأرباح',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  );
                }

                return ResponsiveTableContainer(
                  minWidth: 700,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('اسم المنتج', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('الكود', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('الكمية المباعة', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('إجمالي الإيراد', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('إجمالي التكلفة', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('صافي الربح', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('نسبة الربح', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    rows: items.map((p) {
                      return DataRow(cells: [
                        DataCell(Text(p.productName, style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text(p.code)),
                        DataCell(Text('${p.quantitySold}')),
                        DataCell(Text(Formatters.currency(p.totalRevenue))),
                        DataCell(Text(Formatters.currency(p.totalCost))),
                        DataCell(Text(Formatters.currency(p.totalProfit),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success))),
                        DataCell(Text('${p.profitMargin.toStringAsFixed(1)}%')),
                      ]);
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Low Stock Tab ----

class _LowStockTab extends ConsumerWidget {
  const _LowStockTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(lowStockProductsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('تنبيهات نواقص المخزون وحد الطلب',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('الأصناف التي وصل رصيدها الفعلي إلى أو أقل من الحد الأدنى للطلب',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          Card(
            child: asyncData.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
              error: (e, _) => Center(child: Padding(padding: EdgeInsets.all(24), child: Text('خطأ: $e'))),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text('المخزون ممتاز! لا توجد نواقص تحت حد الطلب حالياً',
                          style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                    ),
                  );
                }

                return ResponsiveTableContainer(
                  minWidth: 700,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('اسم المنتج', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('الكود', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('الرصيد المتبقي', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('حد الأمان', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('سعر الشراء', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('سعر البيع', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('الحالة', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    rows: items.map((p) {
                      final isOut = p.currentStock == 0;
                      return DataRow(cells: [
                        DataCell(Text(p.productName, style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text(p.code)),
                        DataCell(Text('${p.currentStock}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isOut ? AppColors.danger : AppColors.warning,
                            ))),
                        DataCell(Text('${p.minStock}')),
                        DataCell(Text(Formatters.currency(p.costPrice))),
                        DataCell(Text(Formatters.currency(p.sellingPrice))),
                        DataCell(Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: (isOut ? AppColors.danger : AppColors.warning).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isOut ? 'نفذ من المخزن' : 'أوشك على النفاد',
                            style: TextStyle(
                              fontSize: 11,
                              color: isOut ? AppColors.danger : AppColors.warning,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )),
                      ]);
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---- Dead Stock Tab ----

class _DeadStockTab extends ConsumerWidget {
  const _DeadStockTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(deadStockProductsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('تقرير الأصناف الراكدة والبطيئة الحركة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('الأصناف الموجودة في المخزن ولم تُباع منذ أكثر من 60 يوماً وتجمد رأس المال',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          Card(
            child: asyncData.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
              error: (e, _) => Center(child: Padding(padding: EdgeInsets.all(24), child: Text('خطأ: $e'))),
              data: (items) {
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text('ممتاز! لا توجد بضاعة راكدة في المخزون',
                          style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                    ),
                  );
                }

                return ResponsiveTableContainer(
                  minWidth: 700,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('اسم المنتج', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('الكود', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('الكمية الراكدة', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('قيمة رأس المال المجمد', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('آخر تاريخ بيع', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('أيام الركود', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    rows: items.map((p) {
                      return DataRow(cells: [
                        DataCell(Text(p.productName, style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text(p.code)),
                        DataCell(Text('${p.currentStock}')),
                        DataCell(Text(Formatters.currency(p.totalValue),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.danger))),
                        DataCell(Text(p.lastSaleDate != null ? Formatters.date(p.lastSaleDate!) : 'لم يباع أبداً')),
                        DataCell(Text('${p.daysInactive} يوم',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.warning))),
                      ]);
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
