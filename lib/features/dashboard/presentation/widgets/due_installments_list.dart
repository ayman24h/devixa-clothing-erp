import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/dashboard_data.dart';

/// قائمة الأقساط المستحقة اليوم / المتأخرة.
class DueInstallmentsList extends StatelessWidget {
  const DueInstallmentsList({
    super.key,
    required this.title,
    required this.items,
    this.overdue = false,
    this.onReceive,
    this.onOpenCustomer,
  });

  final String title;
  final List<DueInstallment> items;
  final bool overdue;
  final void Function(DueInstallment)? onReceive;
  final void Function(DueInstallment)? onOpenCustomer;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(overdue ? Icons.warning_amber : Icons.event_available,
                    color: overdue ? AppColors.danger : AppColors.warning,
                    size: 20),
                const SizedBox(width: 8),
                Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: (overdue ? AppColors.danger : AppColors.warning)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${items.length}',
                      style: TextStyle(
                          color:
                              overdue ? AppColors.danger : AppColors.warning,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const Divider(),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: EmptyState(
                    message: 'لا توجد مديونيات مستحقة',
                    icon: Icons.check_circle_outline),
              )
            else
              ...items.take(6).map((it) => _row(context, it)),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, DueInstallment it) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Text(
              it.customerName.isNotEmpty ? it.customerName[0] : '؟',
              style: const TextStyle(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(it.customerName,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  overdue
                      ? 'مستحق منذ ${it.daysLate} يوم • ${it.phone}'
                      : '${it.customerCode} • ${it.phone}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: overdue
                          ? AppColors.danger
                          : AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Formatters.currency(it.remainingAmount),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              TextButton(
                onPressed: onReceive == null ? null : () => onReceive!(it),
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                child: const Text('تحصيل دفعة', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
