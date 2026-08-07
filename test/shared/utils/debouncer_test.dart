import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/shared/utils/debouncer.dart';

void main() {
  group('Debouncer Utility Tests', () {
    test('should execute action after specified delay', () async {
      final debouncer = Debouncer(milliseconds: 50);
      bool executed = false;

      debouncer.run(() {
        executed = true;
      });

      expect(executed, isFalse);

      await Future.delayed(const Duration(milliseconds: 80));
      expect(executed, isTrue);

      debouncer.dispose();
    });

    test('should reset timer when called multiple times rapidly', () async {
      final debouncer = Debouncer(milliseconds: 100);
      int executionCount = 0;

      debouncer.run(() => executionCount++);
      await Future.delayed(const Duration(milliseconds: 40));
      expect(executionCount, equals(0));

      debouncer.run(() => executionCount++);
      await Future.delayed(const Duration(milliseconds: 40));
      expect(executionCount, equals(0));

      await Future.delayed(const Duration(milliseconds: 80));
      expect(executionCount, equals(1));

      debouncer.dispose();
    });

    test('should cancel timer when dispose is called', () async {
      final debouncer = Debouncer(milliseconds: 50);
      bool executed = false;

      debouncer.run(() {
        executed = true;
      });

      debouncer.dispose();
      await Future.delayed(const Duration(milliseconds: 80));
      expect(executed, isFalse);
    });
  });
}
