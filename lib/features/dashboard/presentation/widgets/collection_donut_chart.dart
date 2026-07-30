import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/dashboard_data.dart';

/// رسم دائري (Donut) لتفصيل التحصيل: محصّل / مستحق / متأخر.
class CollectionDonutChart extends StatelessWidget {
  const CollectionDonutChart({super.key, required this.data});
  final CollectionBreakdown data;

  @override
  Widget build(BuildContext context) {
    final segments = [
      ('محصّل', data.collected, AppColors.success),
      ('مستحق', data.pending, AppColors.warning),
      ('متأخر', data.overdue, AppColors.danger),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تفصيل التحصيل',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              child: data.total <= 0
                  ? const Center(
                      child: Text('لا توجد بيانات تحصيل',
                          style: TextStyle(color: AppColors.textSecondary)))
                  : Row(
                      children: [
                        SizedBox(
                          width: 140,
                          height: 140,
                          child: CustomPaint(
                            painter: _DonutPainter(
                              segments.map((s) => s.$2).toList(),
                              segments.map((s) => s.$3).toList(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final s in segments)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    children: [
                                      Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                              color: s.$3,
                                              borderRadius:
                                                  BorderRadius.circular(3))),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(s.$1)),
                                      Text(Formatters.currency(s.$2),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.colors);
  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final stroke = radius * 0.32;
    var start = -math.pi / 2;
    final rect = Rect.fromCircle(
        center: center, radius: radius - stroke / 2);
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = 2 * math.pi * values[i] / total;
      final paint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke;
      canvas.drawArc(rect, start, sweep - 0.02, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.values != values || old.colors != colors;
}
