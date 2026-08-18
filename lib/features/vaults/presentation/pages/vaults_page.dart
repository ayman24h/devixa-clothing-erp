import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/responsive_utils.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../database/app_database.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../providers/vaults_providers.dart';
import '../widgets/add_vault_dialog.dart';
import '../widgets/close_shift_dialog.dart';
import '../widgets/open_shift_dialog.dart';
import '../widgets/vault_transfer_dialog.dart';
import '../widgets/z_report_printer.dart';

class VaultsPage extends ConsumerStatefulWidget {
  const VaultsPage({super.key});

  @override
  ConsumerState<VaultsPage> createState() => _VaultsPageState();
}

class _VaultsPageState extends ConsumerState<VaultsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeShiftAsync = ref.watch(activeShiftProvider);
    final vaultsAsync = ref.watch(vaultsListProvider);
    final shiftsAsync = ref.watch(recentShiftsProvider);
    final transfersAsync = ref.watch(recentTransfersProvider);

    return AppScaffold(
      selectedIndex: 11, // Vaults and Shifts
      title: 'إدارة الخزائن والورديات',
      actions: [
        OutlinedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const VaultTransferDialog(),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(Icons.swap_horiz, size: 18),
          label: const Text('تحويل نقدية'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const AddVaultDialog(),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
          ),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('خزينة / حساب جديد'),
        ),
        const SizedBox(width: 8),
      ],
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < Breakpoints.mobileMaxWidth;

          return Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top shift status banner
                activeShiftAsync.when(
                  data: (shift) => _buildShiftBanner(context, shift),
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),

                // Tabs header
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    labelColor: AppColors.primary,
                    indicatorColor: AppColors.primary,
                    unselectedLabelColor: AppColors.textSecondary,
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.account_balance, size: 18),
                        text: 'الخزائن والحسابات',
                      ),
                      Tab(
                        icon: Icon(Icons.history_toggle_off, size: 18),
                        text: 'سجل الورديات (Z-Reports)',
                      ),
                      Tab(
                        icon: Icon(Icons.sync_alt, size: 18),
                        text: 'سجل التحويلات النقدية',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Tabs view
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // 1) Vaults Tab
                      vaultsAsync.when(
                        data: (vaults) => _buildVaultsList(context, vaults),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(child: Text('خطأ: $e')),
                      ),

                      // 2) Shifts Tab
                      shiftsAsync.when(
                        data: (shifts) => _buildShiftsList(context, shifts),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(child: Text('خطأ: $e')),
                      ),

                      // 3) Transfers Tab
                      transfersAsync.when(
                        data: (transfers) =>
                            _buildTransfersList(context, transfers),
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(child: Text('خطأ: $e')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildShiftBanner(BuildContext context, Shift? activeShift) {
    if (activeShift == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_clock, color: AppColors.warning, size: 28),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'لا توجد وردية مفتوحة للكاشير حالياً',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  Text(
                    'ابدأ وردية جديدة لتسجيل العهدة وحساب مبيعات اليوم بدقة',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const OpenShiftDialog(),
              ),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              icon: const Icon(Icons.play_arrow, size: 18),
              label: const Text('بدء الوردية الآن'),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.success, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'الوردية نشطة: ${activeShift.shiftNumber}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'مفتوحة',
                        style: TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'بدأت: ${Formatters.dateTime(activeShift.startTime)} | العهدة الافتتاحية: ${Formatters.currency(activeShift.startingCash)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => CloseShiftDialog(shift: activeShift),
            ),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            icon: const Icon(Icons.stop_circle_outlined, size: 18),
            label: const Text('تقفيل الوردية (Z-Report)'),
          ),
        ],
      ),
    );
  }

  Widget _buildVaultsList(BuildContext context, List<Vault> vaults) {
    if (vaults.isEmpty) {
      return const EmptyState(
        icon: Icons.account_balance,
        message: 'لا توجد خزائن أو حسابات مسجلة',
      );
    }

    final totalBalance = vaults.fold(0.0, (sum, v) => sum + v.balance);

    return Column(
      children: [
        // Summary bar
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'إجمالي الأرصدة النقدية والبنكية: ${Formatters.currency(totalBalance)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              Text(
                'عدد الحسابات: ${vaults.length}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 360,
              mainAxisExtent: 160,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: vaults.length,
            itemBuilder: (context, index) {
              final v = vaults[index];
              final icon = switch (v.type) {
                'bank' => Icons.account_balance,
                'e_wallet' => Icons.phone_android,
                'main_safe' => Icons.security,
                _ => Icons.point_of_sale,
              };

              final typeName = switch (v.type) {
                'bank' => 'حساب بنكي',
                'e_wallet' => 'محفظة إلكترونية',
                'main_safe' => 'خزينة عامة',
                _ => 'درج كاشير',
              };

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              icon,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  v.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  typeName,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (v.isDefault)
                            const Chip(
                              label: Text(
                                'افتراضي',
                                style: TextStyle(fontSize: 10),
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'الرصيد الحالي:',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            Formatters.currency(v.balance),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildShiftsList(BuildContext context, List<Shift> shifts) {
    if (shifts.isEmpty) {
      return const EmptyState(
        icon: Icons.history_toggle_off,
        message: 'لا توجد ورديات سابقة مسجلة',
      );
    }

    return Card(
      child: ListView.separated(
        itemCount: shifts.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final s = shifts[index];
          final isClosed = s.status == 'closed';
          final diff = s.difference ?? 0;

          return ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  (isClosed ? AppColors.primary : AppColors.success).withValues(
                    alpha: 0.1,
                  ),
              child: Icon(
                isClosed ? Icons.receipt_long : Icons.access_time_filled,
                color: isClosed ? AppColors.primary : AppColors.success,
              ),
            ),
            title: Row(
              children: [
                Text(
                  s.shiftNumber,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isClosed
                        ? Colors.grey.shade200
                        : AppColors.success.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    isClosed ? 'مغلقة' : 'نشطة الآن',
                    style: TextStyle(
                      fontSize: 11,
                      color: isClosed
                          ? Colors.grey.shade700
                          : AppColors.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            subtitle: Text(
              'البدء: ${Formatters.dateTime(s.startTime)} ${s.endTime != null ? '| الإغلاق: ${Formatters.dateTime(s.endTime!)}' : ''}\nالعهدة: ${Formatters.currency(s.startingCash)} | مبيعات: ${Formatters.currency(s.totalSalesCash)} | مصروفات: ${Formatters.currency(s.totalExpensesCash)}',
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
            trailing: isClosed
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'الفعلي: ${Formatters.currency(s.actualCash ?? 0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            diff == 0
                                ? 'مطابق'
                                : (diff > 0
                                      ? '+${Formatters.currency(diff)} زيادة'
                                      : '-${Formatters.currency(diff.abs())} عجز'),
                            style: TextStyle(
                              fontSize: 12,
                              color: diff == 0
                                  ? AppColors.success
                                  : (diff > 0
                                        ? Colors.green
                                        : AppColors.danger),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.print_outlined, size: 20),
                        tooltip: 'طباعة تقرير Z-Report',
                        onPressed: () {
                          final settings = ref.read(appSettingsProvider).value;
                          ZReportPrinter.printZReport(
                            context,
                            shift: s,
                            companyName: settings?.companyName ?? '',
                          );
                        },
                      ),
                    ],
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _buildTransfersList(
    BuildContext context,
    List<VaultTransfer> transfers,
  ) {
    if (transfers.isEmpty) {
      return const EmptyState(
        icon: Icons.sync_alt,
        message: 'لا توجد عمليات تحويل نقدية مسجلة',
      );
    }

    return Card(
      child: ListView.separated(
        itemCount: transfers.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final t = transfers[index];

          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              child: const Icon(Icons.swap_horiz, color: AppColors.primary),
            ),
            title: Text(
              'تحويل نقدية بقيمة: ${Formatters.currency(t.amount)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'التاريخ: ${Formatters.dateTime(t.date)}${t.notes != null ? '\nالبيان: ${t.notes}' : ''}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'مكتمل',
                style: TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
