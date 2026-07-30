import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';

/// بطاقة إحصائية مرنة تمنع الـ Overflow وتتجاوب مع المساحات الضيقة.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // إذا كان عرض الكارت ضيقاً جداً (أقل من 150 بكسل) نقوم بترتيب العناصر رأسياً أو إخفاء الأيقونة لتوفير مساحة
          final isNarrow = constraints.maxWidth < 160;

          return Padding(
            // تقليل الـ padding في الشاشات الضيقة لمنع الأوفر فلو
            padding: EdgeInsets.all(isNarrow ? 10 : 14),
            child: Row(
              children: [
                // إخفاء الأيقونة أو تصغيرها إذا كانت المساحة حرجة جداً
                if (!isNarrow) ...[
                  CircleAvatar(
                    radius: 20, // تصغير الـ radius قليلاً من 22
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment:
                        MainAxisAlignment.center, // توسيط المحتوى رأسيًا
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // استخدام FittedBox لمنع الأرقام الكبيرة (مثل المبالغ المالية) من إحداث Overflow
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment:
                            Alignment.centerRight, // محاذاة النص لليمين (عربي)
                        child: Text(
                          value,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium // استخدام titleMedium بدلاً من Large ليكون أكثر أماناً
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 1),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            subtitle!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 10,
                                ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
