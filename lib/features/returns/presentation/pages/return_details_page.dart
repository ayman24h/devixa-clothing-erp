import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../domain/entities/return_entity.dart';
import '../providers/returns_providers.dart';

class ReturnDetailsPage extends ConsumerWidget {
  const ReturnDetailsPage({super.key, required this.returnId});
  final int returnId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDetails = ref.watch(returnDetailsProvider(returnId));

    return AppScaffold(
      selectedIndex: 3,
      title: 'تفاصيل المرتجع',
      body: asyncDetails.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (details) => _DetailsBody(details: details, ref: ref),
      ),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.details, required this.ref});
  final ReturnDetails details;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final badge = _returnStatusBadge(details.status);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(details.returnNumber,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: badge.color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(badge.label,
                            style:
                                TextStyle(color: badge.color, fontSize: 12)),
                      ),
                      const Spacer(),
                      if (details.isPending) ...[
                        FilledButton.icon(
                          onPressed: () => _approve(context),
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('موافقة'),
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.success),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => _reject(context),
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text('رفض'),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      _infoField('رقم الفاتورة', details.invoiceNumber),
                      _infoField('التاريخ', Formatters.date(details.returnDate)),
                      _infoField('العميل', details.customerName),
                      _infoField('الموظف', details.employeeName),
                      if (details.approvedByName != null)
                        _infoField('اعتمد بواسطة', details.approvedByName!),
                      if (details.approvedAt != null)
                        _infoField('تاريخ الاعتماد',
                            Formatters.dateTime(details.approvedAt!)),
                    ],
                  ),
                  if (details.reason != null && details.reason!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('السبب: ${details.reason}',
                        style: const TextStyle(color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Items table
          const Text('الأصناف المسترجعة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Expanded(
            child: Card(
              child: details.items.isEmpty
                  ? const EmptyState(
                      message: 'لا توجد أصناف', icon: Icons.inventory_outlined)
                  : SingleChildScrollView(
                      child: SizedBox(
                        width: double.infinity,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('المنتج')),
                            DataColumn(label: Text('الكود')),
                            DataColumn(label: Text('السيريال')),
                            DataColumn(label: Text('السبب')),
                            DataColumn(label: Text('الحالة')),
                          ],
                          rows: details.items.map((item) {
                            return DataRow(
                              cells: [
                                DataCell(Text(item.productName)),
                                DataCell(Text(item.productCode)),
                                DataCell(Text(item.serialNumber ?? '-')),
                                DataCell(Text(item.reason ?? '-')),
                                DataCell(Text(item.condition ?? '-')),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  void _approve(BuildContext context) async {
    final userId = ref.read(authControllerProvider).user?.id;
    final repo = ref.read(returnsRepositoryProvider);
    final result = await repo.approveReturn(details.id, approvedBy: userId);
    result.when(
      success: (_) {
        ref.invalidate(returnDetailsProvider(details.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('تمت الموافقة على المرتجع وتحديث المخزون'),
              backgroundColor: AppColors.success),
        );
      },
      failure: (f) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
        );
      },
    );
  }

  void _reject(BuildContext context) async {
    final repo = ref.read(returnsRepositoryProvider);
    final result = await repo.rejectReturn(details.id);
    result.when(
      success: (_) {
        ref.invalidate(returnDetailsProvider(details.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('تم رفض المرتجع وإعادة السيريالات للمباع'),
              backgroundColor: AppColors.danger),
        );
      },
      failure: (f) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message), backgroundColor: AppColors.danger),
        );
      },
    );
  }
}

({String label, Color color}) _returnStatusBadge(String status) {
  switch (status) {
    case 'pending':
      return (label: 'قيد الانتظار', color: AppColors.warning);
    case 'approved':
      return (label: 'موافق عليه', color: AppColors.success);
    case 'rejected':
      return (label: 'مرفوض', color: AppColors.danger);
    default:
      return (label: status, color: AppColors.textSecondary);
  }
}
