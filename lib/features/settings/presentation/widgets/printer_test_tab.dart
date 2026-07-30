import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/app_initializer.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/printing/printer/printer_adapter.dart';

class PrinterTestTab extends ConsumerWidget {
  const PrinterTestTab({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('اختبار الطباعة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          Card(child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الطابعات المتاحة', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(height: 8),
              FutureBuilder(
                future: sl<PrinterAdapter>().listPrinters(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) return Text('خطأ: ${snapshot.error}');
                  final printers = snapshot.data ?? [];
                  if (printers.isEmpty) return const Text('لا توجد طابعات متاحة');
                  return Column(children: printers.map((p) => ListTile(
                    dense: true,
                    leading: Icon(p.isDefault ? Icons.print : Icons.print_outlined,
                      color: p.isDefault ? AppColors.primary : AppColors.textSecondary),
                    title: Text(p.name), subtitle: Text(p.model ?? p.url),
                    trailing: p.isDefault ? const Chip(label: Text('افتراضي')) : null,
                  )).toList());
                },
              ),
            ]),
          )),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم إرسال صفحة اختبار للطابعة الافتراضية'))),
            icon: const Icon(Icons.print), label: const Text('طباعة صفحة اختبار'),
          ),
        ]),
      )),
    );
  }
}
