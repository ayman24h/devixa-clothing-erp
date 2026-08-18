import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/shared/responsive_utils.dart';

void main() {
  group('ResponsiveUtils Tests', () {
    testWidgets('identifies mobile screen width correctly (<= 600)', (tester) async {
      tester.view.physicalSize = const Size(500, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late bool mobile;
      late bool tablet;
      late bool desktop;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              mobile = isMobile(context);
              tablet = isTablet(context);
              desktop = isDesktop(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(mobile, isTrue);
      expect(tablet, isFalse);
      expect(desktop, isFalse);
    });

    testWidgets('identifies tablet screen width correctly (601..1024)', (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late bool mobile;
      late bool tablet;
      late bool desktop;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              mobile = isMobile(context);
              tablet = isTablet(context);
              desktop = isDesktop(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(mobile, isFalse);
      expect(tablet, isTrue);
      expect(desktop, isFalse);
    });

    testWidgets('identifies desktop screen width correctly (> 1024)', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late bool mobile;
      late bool tablet;
      late bool desktop;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              mobile = isMobile(context);
              tablet = isTablet(context);
              desktop = isDesktop(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(mobile, isFalse);
      expect(tablet, isFalse);
      expect(desktop, isTrue);
    });
  });
}
