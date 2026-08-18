import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../domain/entities/supplier.dart';
import '../providers/suppliers_providers.dart';

class SupplierDetailsPage extends ConsumerWidget {
  const SupplierDetailsPage({super.key, required this.supplierId});
  final int supplierId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfile = ref.watch(supplierProfileProvider(supplierId));

    return AppScaffold(
      selectedIndex: 8,
      title: 'بيانات المورد',
      actions: [
        IconButton(
          tooltip: 'تعديل',
          icon: const Icon(Icons.edit),
          onPressed: () async {
            await context.push('/suppliers/$supplierId/edit');
            ref.invalidate(supplierProfileProvider(supplierId));
          },
        ),
      ],
      body: asyncProfile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (profile) => _ProfileBody(profile: profile),
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.profile});
  final SupplierProfile profile;

  @override
  Widget build(BuildContext context) {
    final s = profile.supplier;
    final badge = _supplierStatusBadge(s.status);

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
                      Text(s.name,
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
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      _infoField('الكود', s.code),
                      _infoField('الهاتف', s.phone ?? '-'),
                      _infoField('العنوان', s.address ?? '-'),
                    ],
                  ),
                  if (s.notes != null && s.notes!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('ملاحظات: ${s.notes}',
                        style: const TextStyle(color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Supplied products
          const Text('المنتجات الموردة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Expanded(
            flex: 2,
            child: Card(
              child: profile.suppliedProducts.isEmpty
                  ? const EmptyState(
                      message: 'لا توجد منتجات موردة',
                      icon: Icons.inventory_outlined)
                  : SingleChildScrollView(
                      child: SizedBox(
                        width: double.infinity,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('الكود')),
                            DataColumn(label: Text('المنتج')),
                            DataColumn(label: Text('المتاح')),
                            DataColumn(label: Text('الإجمالي')),
                          ],
                          rows: profile.suppliedProducts.map((p) {
                            return DataRow(cells: [
                              DataCell(Text(p.code)),
                              DataCell(Text(p.name)),
                              DataCell(Text('${p.available}')),
                              DataCell(Text('${p.total}')),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          // Purchase history
          const Text('سجل المشتريات',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Expanded(
            flex: 3,
            child: Card(
              child: profile.purchaseHistory.isEmpty
                  ? const EmptyState(
                      message: 'لا يوجد سجل مشتريات',
                      icon: Icons.history)
                  : SingleChildScrollView(
                      child: SizedBox(
                        width: double.infinity,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('التاريخ')),
                            DataColumn(label: Text('المنتج')),
                            DataColumn(label: Text('السيريال')),
                            DataColumn(label: Text('الكمية')),
                            DataColumn(label: Text('المرجع')),
                          ],
                          rows: profile.purchaseHistory.map((h) {
                            return DataRow(cells: [
                              DataCell(Text(Formatters.date(h.date))),
                              DataCell(Text(h.productName)),
                              DataCell(Text(h.serialNumber ?? '-')),
                              DataCell(Text('${h.quantity}')),
                              DataCell(Text(h.reference ?? '-')),
                            ]);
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
}

({String label, Color color}) _supplierStatusBadge(String status) {
  switch (status) {
    case 'active':
      return (label: 'نشط', color: AppColors.success);
    case 'archived':
      return (label: 'مؤرشف', color: AppColors.warning);
    default:
      return (label: status, color: AppColors.textSecondary);
  }
}
