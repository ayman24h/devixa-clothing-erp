import 'package:flutter/material.dart';

class Breakpoints {
  static const double mobileMaxWidth = 600; // Mobile: < 600
  static const double tabletMaxWidth = 1024; // Tablet: 600 - 1023
}

/// Returns true if the current screen width is considered mobile.
bool isMobile(BuildContext context) => MediaQuery.of(context).size.width < Breakpoints.mobileMaxWidth;

/// Returns true if the current screen width is considered tablet.
bool isTablet(BuildContext context) {
  final w = MediaQuery.of(context).size.width;
  return w >= Breakpoints.mobileMaxWidth && w < Breakpoints.tabletMaxWidth;
}

/// Returns true if the current screen width is considered desktop/laptop.
bool isDesktop(BuildContext context) => MediaQuery.of(context).size.width >= Breakpoints.tabletMaxWidth;

/// Helper checking if width is mobile (< 600)
bool isMobileWidth(double width) => width < Breakpoints.mobileMaxWidth;

/// Helper checking if width is tablet (600 - 1023)
bool isTabletWidth(double width) => width >= Breakpoints.mobileMaxWidth && width < Breakpoints.tabletMaxWidth;

/// Helper checking if width is desktop/laptop (>= 1024)
bool isDesktopWidth(double width) => width >= Breakpoints.tabletMaxWidth;

/// Dynamic sidebar width calculation (220px to 260px) ensuring content space is prioritized.
double calculateSidebarWidth(double totalWidth) {
  if (totalWidth < 1200) {
    return 220.0;
  } else if (totalWidth < 1440) {
    return 240.0;
  } else {
    return 260.0;
  }
}

/// A responsive widget builder that provides constraints and viewport flags based on LayoutBuilder.
class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    required this.desktop,
  });

  final Widget Function(BuildContext context, BoxConstraints constraints) mobile;
  final Widget Function(BuildContext context, BoxConstraints constraints)? tablet;
  final Widget Function(BuildContext context, BoxConstraints constraints) desktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < Breakpoints.mobileMaxWidth) {
          return mobile(context, constraints);
        } else if (constraints.maxWidth < Breakpoints.tabletMaxWidth) {
          return (tablet ?? mobile)(context, constraints);
        } else {
          return desktop(context, constraints);
        }
      },
    );
  }
}
