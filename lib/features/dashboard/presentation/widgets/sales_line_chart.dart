import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/entities/dashboard_data.dart';

/// رسم خطي لمبيعات آخر 7 أيام (بدون مكتبات خارجية - CustomPainter).
class SalesLineChart extends StatelessWidget {
  const SalesLineChart({super.key, required this.points});
  final List<SalesPoint> points;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('مبيعات آخر 7 أيام',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              width: double.infinity,
              child: points.every((p) => p.value == 0)
                  ? const Center(
                      child: Text('لا توجد مبيعات في آخر 7 أيام',
                          style: TextStyle(color: AppColors.textSecondary)))
                  : CustomPaint(painter: _LineChartPainter(points)),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter(this.points);
  final List<SalesPoint> points;

  static const _days = ['أحد', 'إثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت'];

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const padBottom = 24.0;
    const padTop = 8.0;
    final chartH = size.height - padBottom - padTop;
    final maxV = points.map((p) => p.value).reduce((a, b) => a > b ? a : b);
    final maxVal = maxV <= 0 ? 1.0 : maxV;
    final stepX = size.width / (points.length - 1).clamp(1, 999);

    // شبكة أفقية
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = padTop + chartH * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final linePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    final path = Path();
    final fill = Path();
    final dotPaint = Paint()..color = AppColors.primary;
    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = stepX * i;
      final y = padTop + chartH * (1 - points[i].value / maxVal);
      offsets.add(Offset(x, y));
      if (i == 0) {
        path.moveTo(x, y);
        fill.moveTo(x, padTop + chartH);
        fill.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill.lineTo(offsets.last.dx, padTop + chartH);
    fill.close();
    canvas.drawPath(fill, fillPaint);
    canvas.drawPath(path, linePaint);
    for (final o in offsets) {
      canvas.drawCircle(o, 3.5, dotPaint);
    }

    // تسميات الأيام
    final tp = TextPainter(textDirection: TextDirection.rtl);
    for (var i = 0; i < points.length; i++) {
      tp.text = TextSpan(
        text: _days[points[i].date.weekday % 7],
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
      );
      tp.layout();
      tp.paint(canvas,
          Offset(offsets[i].dx - tp.width / 2, size.height - padBottom + 6));
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) => old.points != points;
}
