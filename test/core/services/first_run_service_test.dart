import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:devixa_erp_system/core/services/first_run_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FirstRunService', () {
    test('isFirstRunCompleted returns false initially', () async {
      final result = await FirstRunService.isFirstRunCompleted();
      expect(result, isFalse);
    });

    test('setFirstRunCompleted sets the flag to true', () async {
      // Verify initially false
      expect(await FirstRunService.isFirstRunCompleted(), isFalse);

      // Set completed
      await FirstRunService.setFirstRunCompleted();

      // Verify now true
      expect(await FirstRunService.isFirstRunCompleted(), isTrue);
    });

    test('resetFirstRun removes the flag', () async {
      // Set completed first
      await FirstRunService.setFirstRunCompleted();
      expect(await FirstRunService.isFirstRunCompleted(), isTrue);

      // Reset
      await FirstRunService.resetFirstRun();

      // Verify back to false
      expect(await FirstRunService.isFirstRunCompleted(), isFalse);
    });

    test(
      'setFirstRunCompleted then resetFirstRun then setFirstRunCompleted works correctly',
      () async {
        expect(await FirstRunService.isFirstRunCompleted(), isFalse);

        await FirstRunService.setFirstRunCompleted();
        expect(await FirstRunService.isFirstRunCompleted(), isTrue);

        await FirstRunService.resetFirstRun();
        expect(await FirstRunService.isFirstRunCompleted(), isFalse);

        await FirstRunService.setFirstRunCompleted();
        expect(await FirstRunService.isFirstRunCompleted(), isTrue);
      },
    );
  });
}
