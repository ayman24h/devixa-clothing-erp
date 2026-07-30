import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/dashboard_data.dart';

/// لوحة التنبيهات الجانبية: أقساط متأخرة أولاً ثم مخزون منخفض.
class NotificationsPanel extends StatelessWidget {
  const NotificationsPanel({
    super.key,
    required this.overdue,
    required this.dueToday,
    required this.lowStock,
  });

  final List<DueInstallment> overdue;
  final List<DueInstallment> dueToday;
  final List<LowStockItem> lowStock;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasAny =
        overdue.isNotEmpty || dueToday.isNotEmpty || lowStock.isNotEmpty;

    return Container(
      color: isDark ? const Color(0xFF1E1E2C) : AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: isDark ? const Color(0xFF14141F) : const Color(0xFFF5F6FA),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'التنبيهات',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                ),
              ],
            ),
          ),
          Expanded(
            child: !hasAny
                ? const EmptyState(
                    message: 'لا توجد تنبيهات',
                    icon: Icons.notifications_off_outlined,
                  )
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      // الأقساط المتأخرة (أولوية حرجة)
                      for (final o in overdue.take(5))
                        _tile(
                          context: context,
                          color: AppColors.danger,
                          icon: Icons.warning_amber,
                          title: 'قسط متأخر — ${o.customerName}',
                          subtitle:
                              'متأخر ${o.daysLate} يوم • ${Formatters.currency(o.remainingAmount)}',
                        ),
                      // أقساط اليوم
                      for (final d in dueToday.take(5))
                        _tile(
                          context: context,
                          color: AppColors.warning,
                          icon: Icons.event_available,
                          title: 'قسط مستحق اليوم — ${d.customerName}',
                          subtitle: Formatters.currency(d.remainingAmount),
                        ),
                      // مخزون منخفض
                      for (final l in lowStock.take(5))
                        _tile(
                          context: context,
                          color: AppColors.info,
                          icon: Icons.inventory_2_outlined,
                          title: 'مخزون منخفض — ${l.name}',
                          subtitle: 'متاح: ${l.available}',
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tile({
    required BuildContext context,
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? color.withValues(alpha: 0.15)
            : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border(right: BorderSide(color: color, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
