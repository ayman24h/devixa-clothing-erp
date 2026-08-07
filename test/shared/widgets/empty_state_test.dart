import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/shared/widgets/empty_state.dart';

void main() {
  group('EmptyState Widget Tests', () {
    testWidgets('should render message and icon correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmptyState(
              message: 'لا توجد بيانات للعرض',
              icon: Icons.search_off,
            ),
          ),
        ),
      );

      expect(find.text('لا توجد بيانات للعرض'), findsOneWidget);
      expect(find.byIcon(Icons.search_off), findsOneWidget);
    });

    testWidgets('should render default icon when no icon is specified', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmptyState(
              message: 'القائمة فارغة',
            ),
          ),
        ),
      );

      expect(find.text('القائمة فارغة'), findsOneWidget);
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    });
  });
}
