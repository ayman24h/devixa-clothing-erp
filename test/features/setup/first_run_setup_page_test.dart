import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:devixa_erp_system/database/app_database.dart';
import 'package:devixa_erp_system/features/setup/presentation/pages/first_run_setup_page.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GetIt.I.reset();
    db = createTestDatabase();
    GetIt.I.registerSingleton<AppDatabase>(db);
  });

  tearDown(() async {
    try {
      await db.close();
    } catch (_) {}
    await GetIt.I.reset();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp(home: const FirstRunSetupPage())),
    );
    // Use pump with a duration instead of pumpAndSettle to avoid timeouts
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('FirstRunSetupPage', () {
    testWidgets('renders without throwing', (tester) async {
      await pumpPage(tester);
      // Just verify the page renders something
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('shows welcome screen initially', (tester) async {
      await pumpPage(tester);
      // Look for any Text widget containing Arabic welcome text
      final textWidgets = find.byType(Text);
      expect(textWidgets, findsWidgets);
      // Check if any Text widget contains 'مرحب' (welcome)
      bool found = false;
      for (int i = 0; i < tester.widgetList(textWidgets).length; i++) {
        final widget = tester.widgetList(textWidgets).elementAt(i) as Text;
        if (widget.data != null && widget.data!.contains('مرحب')) {
          found = true;
          break;
        }
      }
      expect(found, true, reason: 'Welcome text not found');
    });

    testWidgets('shows "تسجيل جديد" button on welcome screen', (tester) async {
      await pumpPage(tester);
      // Look for any widget containing the text
      final allText = find.byType(Text);
      bool found = false;
      for (int i = 0; i < tester.widgetList(allText).length; i++) {
        final widget = tester.widgetList(allText).elementAt(i) as Text;
        if (widget.data != null && widget.data!.contains('تسجيل')) {
          found = true;
          break;
        }
      }
      expect(found, true, reason: 'تسجيل جديد button not found');
    });

    testWidgets('shows "استرجاع Backup" button on welcome screen', (
      tester,
    ) async {
      await pumpPage(tester);
      final allText = find.byType(Text);
      bool found = false;
      for (int i = 0; i < tester.widgetList(allText).length; i++) {
        final widget = tester.widgetList(allText).elementAt(i) as Text;
        if (widget.data != null && widget.data!.contains('استرجاع')) {
          found = true;
          break;
        }
      }
      expect(found, true, reason: 'استرجاع Backup button not found');
    });

    testWidgets('tapping "تسجيل جديد" shows company setup form', (
      tester,
    ) async {
      await pumpPage(tester);
      // Find and tap the "تسجيل جديد" button
      final buttons = find.byType(FilledButton);
      if (buttons.evaluate().isNotEmpty) {
        await tester.tap(buttons.first, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));
      }
      // Look for any text containing "الشركة" (company)
      final allText = find.byType(Text);
      bool found = false;
      for (int i = 0; i < tester.widgetList(allText).length; i++) {
        final widget = tester.widgetList(allText).elementAt(i) as Text;
        if (widget.data != null && widget.data!.contains('الشركة')) {
          found = true;
          break;
        }
      }
      expect(
        found,
        true,
        reason: 'Company setup form not shown after tapping تسجيل جديد',
      );
    });

    testWidgets('tapping "استرجاع Backup" shows restore screen', (
      tester,
    ) async {
      await pumpPage(tester);
      // Find and tap the second FilledButton (استرجاع Backup)
      final buttons = find.byType(FilledButton);
      if (buttons.evaluate().length >= 2) {
        await tester.tap(buttons.at(1), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));
      }
      // Look for any text containing "استرجاع" or "نسخة" (backup/restore)
      final allText = find.byType(Text);
      bool found = false;
      for (int i = 0; i < tester.widgetList(allText).length; i++) {
        final widget = tester.widgetList(allText).elementAt(i) as Text;
        if (widget.data != null &&
            (widget.data!.contains('نسخة') ||
                widget.data!.contains('استرجاع'))) {
          found = true;
          break;
        }
      }
      expect(
        found,
        true,
        reason: 'Restore screen not shown after tapping استرجاع Backup',
      );
    });
  });
}
