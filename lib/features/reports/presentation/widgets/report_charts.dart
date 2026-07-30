import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// رسم بياني شريطي (Bar Chart) باستخدام CustomPainter.
class ReportBarChart extends StatelessWidget {
  const ReportBarChart({
    super.key,
    required this.title,
    required this.bars,
    this.height = 200,
  });

  final String title;
  final List<({String label, double value, Color color})> bars;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: height,
              width: double.infinity,
              child: bars.isEmpty || bars.every((b) => b.value == 0)
                  ? const Center(
                      child: Text('لا توجد بيانات',
                          style: TextStyle(color: AppColors.textSecondary)))
                  : CustomPaint(painter: _BarPainter(bars)),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.bars);
  final List<({String label, double value, Color color})> bars;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    const padBottom = 28.0;
    const padTop = 8.0;
    final chartH = size.height - padBottom - padTop;
    final maxV = bars.map((b) => b.value).reduce(math.max);
    final maxVal = maxV <= 0 ? 1.0 : maxV;
    final barWidth = (size.width / bars.length) * 0.6;
    final gap = (size.width / bars.length) * 0.4;

    for (var i = 0; i < bars.length; i++) {
      final x = i * (barWidth + gap) + gap / 2;
      final h = chartH * (bars[i].value / maxVal);
      final y = padTop + chartH - h;

      final paint = Paint()
        ..color = bars[i].color
        ..style = PaintingStyle.fill;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, h),
        const Radius.circular(4),
      );
      canvas.drawRRect(rrect, paint);

      // Label
      final tp = TextPainter(textDirection: TextDirection.rtl);
      tp.text = TextSpan(
        text: bars[i].label,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
      );
      tp.layout();
      tp.paint(
          canvas, Offset(x + barWidth / 2 - tp.width / 2, size.height - padBottom + 6));
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.bars != bars;
}

/// رسم دائري (Donut Chart) للأجزاء.
class ReportDonutChart extends StatelessWidget {
  const ReportDonutChart({
    super.key,
    required this.title,
    required this.segments,
    this.height = 180,
  });

  final String title;
  final List<({String label, double value, Color color})> segments;
  final double height;

  @override
  Widget build(BuildContext context) {
    final total = segments.fold<double>(0, (a, s) => a + s.value);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: height,
              child: total <= 0
                  ? const Center(
                      child: Text('لا توجد بيانات',
                          style: TextStyle(color: AppColors.textSecondary)))
                  : Row(
                      children: [
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: CustomPaint(
                            painter: _DonutPainter(
                              segments.map((s) => s.value).toList(),
                              segments.map((s) => s.color).toList(),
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
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(
                                          color: s.color,
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(s.label, maxLines: 1)),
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
    final rect = Rect.fromCircle(center: center, radius: radius - stroke / 2);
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
