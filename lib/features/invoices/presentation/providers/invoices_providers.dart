import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/invoices_repository_impl.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoices_repository.dart';

final invoicesRepositoryProvider = Provider<InvoicesRepository>((ref) {
  return InvoicesRepositoryImpl(sl<AppDatabase>());
});

class InvoicesFilter {
  const InvoicesFilter({this.search = '', this.type, this.status});
  final String search;
  final String? type;
  final String? status;
  InvoicesFilter copyWith(
          {String? search,
          String? type,
          String? status,
          bool clearType = false,
          bool clearStatus = false}) =>
      InvoicesFilter(
        search: search ?? this.search,
        type: clearType ? null : (type ?? this.type),
        status: clearStatus ? null : (status ?? this.status),
      );
}

class InvoicesFilterNotifier extends Notifier<InvoicesFilter> {
  @override
  InvoicesFilter build() => const InvoicesFilter();
  void setSearch(String v) => state = state.copyWith(search: v);
  void setType(String? v) =>
      state = v == null ? state.copyWith(clearType: true) : state.copyWith(type: v);
  void setStatus(String? v) => state =
      v == null ? state.copyWith(clearStatus: true) : state.copyWith(status: v);
}

final invoicesFilterProvider =
    NotifierProvider<InvoicesFilterNotifier, InvoicesFilter>(
        InvoicesFilterNotifier.new);

final invoicesListProvider =
    FutureProvider.autoDispose<List<InvoiceListEntry>>((ref) async {
  final repo = ref.watch(invoicesRepositoryProvider);
  final f = ref.watch(invoicesFilterProvider);
  final res =
      await repo.getInvoices(search: f.search, type: f.type, status: f.status);
  return res.when(success: (l) => l, failure: (e) => throw Exception(e.message));
});

final invoiceDetailsProvider =
    FutureProvider.autoDispose.family<InvoiceDetails, int>((ref, id) async {
  final repo = ref.watch(invoicesRepositoryProvider);
  final res = await repo.getDetails(id);
  return res.when(success: (d) => d, failure: (e) => throw Exception(e.message));
});

final invoicePaymentsProvider =
    FutureProvider.autoDispose.family<List<InvoicePaymentEntry>, int>((ref, id) async {
  final repo = ref.watch(invoicesRepositoryProvider);
  final res = await repo.getPayments(id);
  return res.when(success: (d) => d, failure: (e) => throw Exception(e.message));
});
