import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

class QuickAction {
  const QuickAction(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// شريط الإجراءات السريعة - متجاوب مع الوضع الفاتح والداكن.
class QuickActionsBar extends StatelessWidget {
  const QuickActionsBar({super.key, required this.actions});
  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final a in actions)
              OutlinedButton.icon(
                onPressed: a.onTap,
                icon: Icon(
                  a.icon,
                  size: 18,
                  color: isDark ? const Color(0xFF64B5F6) : AppColors.primary,
                ),
                label: Text(
                  a.label,
                  style: TextStyle(
                    color: isDark ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? Colors.white : AppColors.textPrimary,
                  backgroundColor:
                      isDark ? const Color(0xFF252538) : Colors.transparent,
                  side: BorderSide(
                    color: isDark ? Colors.white24 : AppColors.border,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
