import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart' hide PurchaseInvoice;
import '../../data/repository_impl/purchases_repository_impl.dart';
import '../../domain/entities/purchase.dart';
import '../../domain/repositories/purchases_repository.dart';

final purchasesRepositoryProvider = Provider<PurchasesRepository>((ref) {
  return PurchasesRepositoryImpl(sl<AppDatabase>());
});

class PurchasesFilter {
  const PurchasesFilter({
    this.search = '',
    this.status = 'all',
    this.paymentMethod = 'all',
    this.dateFrom,
    this.dateTo,
  });

  final String search;
  final String status;
  final String paymentMethod;
  final DateTime? dateFrom;
  final DateTime? dateTo;

  PurchasesFilter copyWith({
    String? search,
    String? status,
    String? paymentMethod,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) {
    return PurchasesFilter(
      search: search ?? this.search,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      dateFrom: dateFrom ?? this.dateFrom,
      dateTo: dateTo ?? this.dateTo,
    );
  }
}

class PurchasesFilterNotifier extends Notifier<PurchasesFilter> {
  @override
  PurchasesFilter build() => const PurchasesFilter();

  void setSearch(String v) => state = state.copyWith(search: v);
  void setStatus(String v) => state = state.copyWith(status: v);
  void setPaymentMethod(String v) => state = state.copyWith(paymentMethod: v);
  void setFilter(PurchasesFilter f) => state = f;
}

final purchasesFilterProvider =
    NotifierProvider<PurchasesFilterNotifier, PurchasesFilter>(
        PurchasesFilterNotifier.new);

final purchasesListProvider = FutureProvider<List<PurchaseInvoice>>((ref) async {
  final repo = ref.watch(purchasesRepositoryProvider);
  final filter = ref.watch(purchasesFilterProvider);

  final res = await repo.getPurchases(
    search: filter.search,
    status: filter.status,
    paymentMethod: filter.paymentMethod,
    dateFrom: filter.dateFrom,
    dateTo: filter.dateTo,
  );

  return res.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});

final purchaseDetailsProvider = FutureProvider.family<PurchaseInvoice, int>((ref, id) async {
  final repo = ref.watch(purchasesRepositoryProvider);
  final res = await repo.getPurchase(id);
  return res.when(
    success: (inv) => inv,
    failure: (f) => throw Exception(f.message),
  );
});

final nextPurchaseInvoiceNumberProvider = FutureProvider<String>((ref) async {
  final repo = ref.watch(purchasesRepositoryProvider);
  final res = await repo.nextInvoiceNumber();
  return res.when(
    success: (num) => num,
    failure: (f) => 'PUR-000001',
  );
});

final purchasesSummaryProvider = FutureProvider<PurchaseSummary>((ref) async {
  final repo = ref.watch(purchasesRepositoryProvider);
  final filter = ref.watch(purchasesFilterProvider);
  final res = await repo.getSummary(
    dateFrom: filter.dateFrom,
    dateTo: filter.dateTo,
  );
  return res.when(
    success: (summary) => summary,
    failure: (f) => const PurchaseSummary(totalCount: 0, totalAmount: 0, cashAmount: 0, creditAmount: 0),
  );
});
