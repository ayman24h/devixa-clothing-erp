import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/features/reports/presentation/providers/reports_providers.dart';
import 'package:devixa_erp_system/features/reports/domain/entities/report_entities.dart';

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  group('ReportsFilterNotifier', () {
    test(
      'initial state has dateFrom as first day of current month and dateTo as now',
      () {
        final filter = container.read(reportsFilterProvider);
        final now = DateTime.now();

        expect(filter.dateFrom, isNotNull);
        expect(filter.dateFrom, DateTime(now.year, now.month, 1));
        expect(filter.dateTo, isNotNull);
        // dateTo should be close to now (within a few seconds)
        expect(filter.dateTo!.year, now.year);
        expect(filter.dateTo!.month, now.month);
        expect(filter.dateTo!.day, now.day);
      },
    );

    test('initial state has null type and categoryId', () {
      final filter = container.read(reportsFilterProvider);

      expect(filter.type, isNull);
      expect(filter.categoryId, isNull);
      expect(filter.branchId, isNull);
    });

    test('setDateFrom updates dateFrom', () {
      final notifier = container.read(reportsFilterProvider.notifier);
      final newDate = DateTime(2025, 6, 15);

      notifier.setDateFrom(newDate);

      final filter = container.read(reportsFilterProvider);
      expect(filter.dateFrom, newDate);
    });

    test('setDateFrom(null) clears dateFrom', () {
      final notifier = container.read(reportsFilterProvider.notifier);
      // First set a value
      notifier.setDateFrom(DateTime(2025, 6, 15));
      expect(container.read(reportsFilterProvider).dateFrom, isNotNull);

      // Then clear it
      notifier.setDateFrom(null);

      expect(container.read(reportsFilterProvider).dateFrom, isNull);
    });

    test('setDateTo updates dateTo', () {
      final notifier = container.read(reportsFilterProvider.notifier);
      final newDate = DateTime(2025, 12, 31);

      notifier.setDateTo(newDate);

      final filter = container.read(reportsFilterProvider);
      expect(filter.dateTo, newDate);
    });

    test('setDateTo(null) clears dateTo', () {
      final notifier = container.read(reportsFilterProvider.notifier);
      // First set a value
      notifier.setDateTo(DateTime(2025, 12, 31));
      expect(container.read(reportsFilterProvider).dateTo, isNotNull);

      // Then clear it
      notifier.setDateTo(null);

      expect(container.read(reportsFilterProvider).dateTo, isNull);
    });

    test('setType updates type', () {
      final notifier = container.read(reportsFilterProvider.notifier);

      notifier.setType('sales');

      final filter = container.read(reportsFilterProvider);
      expect(filter.type, 'sales');
    });

    test('setType(null) clears type', () {
      final notifier = container.read(reportsFilterProvider.notifier);
      // First set a value
      notifier.setType('sales');
      expect(container.read(reportsFilterProvider).type, isNotNull);

      // Then clear it
      notifier.setType(null);

      expect(container.read(reportsFilterProvider).type, isNull);
    });

    test('setCategory updates categoryId', () {
      final notifier = container.read(reportsFilterProvider.notifier);

      notifier.setCategory(5);

      final filter = container.read(reportsFilterProvider);
      expect(filter.categoryId, 5);
    });

    test('setCategory(null) clears categoryId', () {
      final notifier = container.read(reportsFilterProvider.notifier);
      // First set a value
      notifier.setCategory(5);
      expect(container.read(reportsFilterProvider).categoryId, isNotNull);

      // Then clear it
      notifier.setCategory(null);

      expect(container.read(reportsFilterProvider).categoryId, isNull);
    });

    test('reset restores to initial state (first of month, now)', () {
      final notifier = container.read(reportsFilterProvider.notifier);

      // Modify all fields
      notifier.setDateFrom(DateTime(2020, 1, 1));
      notifier.setDateTo(DateTime(2020, 12, 31));
      notifier.setType('sales');
      notifier.setCategory(99);

      // Reset
      notifier.reset();

      final filter = container.read(reportsFilterProvider);
      final now = DateTime.now();

      expect(filter.dateFrom, DateTime(now.year, now.month, 1));
      expect(filter.dateTo, isNotNull);
      expect(filter.dateTo!.year, now.year);
      expect(filter.dateTo!.month, now.month);
      expect(filter.dateTo!.day, now.day);
      expect(filter.type, isNull);
      expect(filter.categoryId, isNull);
    });
  });

  group('ReportsFilter copyWith', () {
    test('copyWith with clearDateFrom sets dateFrom to null', () {
      const filter = ReportsFilter(dateFrom: null, dateTo: null);

      final updated = filter.copyWith(dateFrom: DateTime(2025, 1, 1));
      expect(updated.dateFrom, DateTime(2025, 1, 1));

      final cleared = updated.copyWith(clearDateFrom: true);
      expect(cleared.dateFrom, isNull);
    });

    test('copyWith with clearDateTo sets dateTo to null', () {
      const filter = ReportsFilter();

      final updated = filter.copyWith(dateTo: DateTime(2025, 12, 31));
      expect(updated.dateTo, DateTime(2025, 12, 31));

      final cleared = updated.copyWith(clearDateTo: true);
      expect(cleared.dateTo, isNull);
    });

    test('copyWith with clearType sets type to null', () {
      const filter = ReportsFilter(type: 'sales');

      final cleared = filter.copyWith(clearType: true);
      expect(cleared.type, isNull);
    });

    test('copyWith with clearCategory sets categoryId to null', () {
      const filter = ReportsFilter(categoryId: 5);

      final cleared = filter.copyWith(clearCategory: true);
      expect(cleared.categoryId, isNull);
    });

    test('copyWith preserves unmodified fields', () {
      final filter = ReportsFilter(
        dateFrom: DateTime(2025, 1, 1),
        dateTo: DateTime(2025, 12, 31),
        type: 'sales',
        categoryId: 3,
      );

      final updated = filter.copyWith(type: 'expenses');

      expect(updated.dateFrom, DateTime(2025, 1, 1));
      expect(updated.dateTo, DateTime(2025, 12, 31));
      expect(updated.type, 'expenses');
      expect(updated.categoryId, 3);
    });
  });
}
