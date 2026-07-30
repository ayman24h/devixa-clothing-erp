import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_initializer.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/backup_service.dart';
import '../../../../core/utils/formatters.dart';
import '../../../settings/domain/entities/settings_entities.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/entities/dashboard_data.dart';
import '../providers/dashboard_providers.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../widgets/collection_donut_chart.dart';
import '../widgets/due_installments_list.dart';
import '../widgets/low_stock_list.dart';
import '../widgets/quick_actions_bar.dart';
import '../widgets/recent_sales_list.dart';
import '../widgets/sales_line_chart.dart';
import '../widgets/stat_card.dart';

/// لوحة التحكم - المرحلة 4 (نسخة معدلة ومحسنة للواجهات المتجاوبة).
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  @override
  void dispose() {
    super.dispose();
  }

  void _refresh() => ref.invalidate(dashboardDataProvider);

  void _notImplemented(String label) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('«$label» ستُتاح في مرحلة لاحقة')));
  }

  Future<void> _takeBackup() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text('جاري إنشاء النسخة الاحتياطية...'),
          ],
        ),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );

    try {
      final backupService = sl<BackupService>();
      final repo = ref.read(settingsRepositoryProvider);
      final settings = await repo.getSettings();
      final backupBasePath =
          settings.when(success: (s) => s?.backupPath, failure: (_) => null);
      final now = DateTime.now();
      final backupName =
          'backup_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour}${now.minute}.sqlite';
      final file = await backupService.createBackup(
        backupName,
        backupBasePath: backupBasePath,
      );
      await repo.addBackup(
        BackupEntity(
          name: backupName,
          path: file.path,
          size: await file.length(),
          status: 'completed',
        ),
      );

      if (mounted) {
        ref.invalidate(backupsProvider);
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم إنشاء النسخة الاحتياطية بنجاح: $backupName'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(16),
            action: SnackBarAction(
              label: 'عرض',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                context.go('/settings?tab=backup');
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل إنشاء النسخة الاحتياطية: $e'),
            backgroundColor: AppColors.danger,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _handleQuickAction(String label) async {
    if (label == 'فاتورة جديدة') {
      context.go(AppRoutes.sales);
    } else if (label == 'تحصيل قسط') {
      context.go(AppRoutes.installments);
    } else if (label == 'عميل جديد') {
      await context.push(AppRoutes.customerNew);
      _refresh();
    } else if (label == 'إضافة منتج') {
      await context.push(AppRoutes.productNew);
      _refresh();
    } else if (label == 'تسجيل مصروف') {
      await context.push('/expenses/new');
      _refresh();
    } else if (label == 'نسخة احتياطية') {
      await _takeBackup();
    } else {
      _notImplemented(label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(dashboardDataProvider);

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.f5): _refresh},
      child: Focus(
        autofocus: true,
        child: AppScaffold(
          selectedIndex: 0,
          title: 'لوحة التحكم',
          body: _DashboardBody(
            asyncData: asyncData,
            onQuickAction: _handleQuickAction,
            onRefresh: _refresh,
          ),
        ),
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.asyncData,
    required this.onQuickAction,
    required this.onRefresh,
  });

  final AsyncValue<DashboardData> asyncData;
  final void Function(String) onQuickAction;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return asyncData.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorState(message: '$e', onRetry: onRefresh),
      data: (data) => _MainContent(data: data, onQuickAction: onQuickAction),
    );
  }
}

/// المحتوى الرئيسي للوحة التحكم مع معالجة المساحات المتجاوبة.
class _MainContent extends StatelessWidget {
  const _MainContent({required this.data, required this.onQuickAction});
  final DashboardData data;
  final void Function(String) onQuickAction;

  @override
  Widget build(BuildContext context) {
    final s = data.stats;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // الإجراءات السريعة
          QuickActionsBar(
            actions: [
              QuickAction(
                Icons.add_shopping_cart,
                'فاتورة جديدة',
                () => onQuickAction('فاتورة جديدة'),
              ),
              QuickAction(
                Icons.payments,
                'تحصيل قسط',
                () => onQuickAction('تحصيل قسط'),
              ),
              QuickAction(
                Icons.person_add_alt,
                'عميل جديد',
                () => onQuickAction('عميل جديد'),
              ),
              QuickAction(
                Icons.add_box_outlined,
                'إضافة منتج',
                () => onQuickAction('إضافة منتج'),
              ),
              QuickAction(
                Icons.money_off,
                'تسجيل مصروف',
                () => onQuickAction('تسجيل مصروف'),
              ),
              QuickAction(
                Icons.backup_outlined,
                'نسخة احتياطية',
                () => onQuickAction('نسخة احتياطية'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // بطاقات الإحصائيات - تم تعديل الحسابات لمنع الـ Overflow تماماً
          LayoutBuilder(
            builder: (context, c) {
              int crossCount;
              double aspectRatio;

              if (c.maxWidth > 1200) {
                crossCount = 4;
                aspectRatio = 2.8;
              } else if (c.maxWidth > 850) {
                crossCount = 3;
                aspectRatio = 2.5;
              } else if (c.maxWidth > 550) {
                crossCount = 2;
                aspectRatio = 2.2;
              } else {
                crossCount = 2;
                aspectRatio =
                    1.6; // الشاشات الصغيرة تزيد المساحة الرأسية للبطاقة
              }

              return GridView.count(
                crossAxisCount: crossCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: aspectRatio,
                children: [
                  StatCard(
                    title: 'مبيعات اليوم',
                    value: Formatters.currency(s.todaySales),
                    icon: Icons.attach_money,
                    color: AppColors.success,
                  ),
                  StatCard(
                    title: 'المرتجعات اليوم',
                    value: '${s.todayReturnsCount}',
                    subtitle: Formatters.currency(s.todayReturnsAmount),
                    icon: Icons.assignment_return_outlined,
                    color: AppColors.warning,
                  ),
                  StatCard(
                    title: 'محصّل اليوم',
                    value: Formatters.currency(s.todayCollected),
                    icon: Icons.payments_outlined,
                    color: AppColors.accent,
                  ),
                  StatCard(
                    title: 'أقساط مستحقة اليوم',
                    value: '${s.dueTodayCount}',
                    subtitle: Formatters.currency(s.dueTodayAmount),
                    icon: Icons.event_available,
                    color: AppColors.warning,
                  ),
                  StatCard(
                    title: 'أقساط متأخرة',
                    value: '${s.overdueCount}',
                    subtitle: Formatters.currency(s.overdueAmount),
                    icon: Icons.warning_amber,
                    color: AppColors.danger,
                  ),
                  StatCard(
                    title: 'العملاء',
                    value: '${s.customerCount}',
                    icon: Icons.people_outline,
                    color: AppColors.info,
                  ),
                  StatCard(
                    title: 'المنتجات',
                    value: '${s.productCount}',
                    icon: Icons.inventory_2_outlined,
                    color: AppColors.primary,
                  ),
                  StatCard(
                    title: 'قيمة المخزون',
                    value: Formatters.currency(s.inventoryValue),
                    icon: Icons.warehouse_outlined,
                    color: AppColors.primaryDark,
                  ),
                  StatCard(
                    title: 'مصروفات الشهر',
                    value: Formatters.currency(s.monthlyExpenses),
                    icon: Icons.money_off_outlined,
                    color: AppColors.danger,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          // الرسوم البيانية - معالجة تداخل المخطط الخطي ومخطط الدونات
          LayoutBuilder(
            builder: (context, c) {
              final wide =
                  c.maxWidth > 950; // رفع نقطة التحول لحماية محاذاة الخرائط
              final sales = SalesLineChart(points: data.salesTrend);
              final donut = CollectionDonutChart(data: data.collection);
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: sales),
                        const SizedBox(width: 16),
                        Expanded(flex: 3, child: donut),
                      ],
                    )
                  : Column(
                      children: [sales, const SizedBox(height: 16), donut],
                    );
            },
          ),
          const SizedBox(height: 16),
          // الأقساط
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 950;
              final today = DueInstallmentsList(
                title: 'أقساط اليوم',
                items: data.todayInstallments,
                onReceive: (_) => onQuickAction('تحصيل قسط'),
              );
              final overdue = DueInstallmentsList(
                title: 'أقساط متأخرة',
                items: data.overdueInstallments,
                overdue: true,
                onReceive: (_) => onQuickAction('تحصيل قسط'),
              );
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: today),
                        const SizedBox(width: 16),
                        Expanded(child: overdue),
                      ],
                    )
                  : Column(
                      children: [today, const SizedBox(height: 16), overdue],
                    );
            },
          ),
          const SizedBox(height: 16),
          // المخزون المنخفض + أحدث المبيعات
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 950;
              final low = LowStockList(items: data.lowStock);
              final recent = RecentSalesList(items: data.recentSales);
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: low),
                        const SizedBox(width: 16),
                        Expanded(child: recent),
                      ],
                    )
                  : Column(children: [low, const SizedBox(height: 16), recent]);
            },
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 56, color: AppColors.danger),
          const SizedBox(height: 12),
          const Text('تعذّر تحميل لوحة التحكم'),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }
}
