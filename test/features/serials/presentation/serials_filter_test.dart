import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:devixa_erp_system/features/serials/presentation/providers/serials_providers.dart';

void main() {
  group('SerialsFilter and Notifier Tests', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('initial state should have empty search and null filters', () {
      final filter = container.read(serialsFilterProvider);
      expect(filter.search, equals(''));
      expect(filter.status, isNull);
      expect(filter.productId, isNull);
    });

    test('setStatus should update status state', () {
      final notifier = container.read(serialsFilterProvider.notifier);
      notifier.setStatus('available');

      final filter = container.read(serialsFilterProvider);
      expect(filter.status, equals('available'));

      notifier.setStatus(null);
      expect(container.read(serialsFilterProvider).status, isNull);
    });

    test('setProduct should update productId state', () {
      final notifier = container.read(serialsFilterProvider.notifier);
      notifier.setProduct(42);

      final filter = container.read(serialsFilterProvider);
      expect(filter.productId, equals(42));

      notifier.setProduct(null);
      expect(container.read(serialsFilterProvider).productId, isNull);
    });

    test('SerialsFilter copyWith should preserve unmodified values', () {
      const filter = SerialsFilter(search: 'SN123', status: 'sold', productId: 10);
      final updated = filter.copyWith(search: 'SN456');

      expect(updated.search, equals('SN456'));
      expect(updated.status, equals('sold'));
      expect(updated.productId, equals(10));
    });
  });
}
