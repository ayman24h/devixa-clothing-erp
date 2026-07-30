import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/dashboard_data.dart';

class RecentSalesList extends StatelessWidget {
  const RecentSalesList({super.key, required this.items});
  final List<RecentSale> items;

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
                const Icon(Icons.receipt_long_outlined,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text('أحدث المبيعات',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: EmptyState(
                    message: 'لا توجد مبيعات بعد',
                    icon: Icons.point_of_sale_outlined),
              )
            else
              ...items.map(
                (s) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        s.type == 'installment'
                            ? Icons.calendar_month
                            : Icons.payments_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${s.invoiceNumber} • ${s.customerName}',
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(
                              '${s.type == 'installment' ? 'تقسيط' : 'كاش'} • ${Formatters.dateTime(s.date)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(Formatters.currency(s.total),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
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
