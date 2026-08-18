import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Contained horizontal scroll container for complex multi-column tables on mobile & tablet.
/// Ensures the entire page never scrolls horizontally, only the internal table container.
class ResponsiveTableContainer extends StatelessWidget {
  const ResponsiveTableContainer({
    super.key,
    required this.child,
    this.minWidth = 650,
  });

  final Widget child;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final needsHorizontalScroll = constraints.maxWidth < minWidth;

        final tableContent = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: needsHorizontalScroll ? minWidth : constraints.maxWidth,
            ),
            child: child,
          ),
        );

        if (!needsHorizontalScroll) {
          return tableContent;
        }

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              tableContent,
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : const Color(0xFFF8FAFC),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.swipe_left_rounded,
                      size: 14,
                      color: isDark ? Colors.white54 : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'اسحب أفقياً لرؤية بقية البيانات',
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? Colors.white54 : AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
