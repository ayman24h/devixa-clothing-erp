import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/returns_repository_impl.dart';
import '../../domain/entities/return_entity.dart';
import '../../domain/repositories/returns_repository.dart';

final returnsRepositoryProvider = Provider<ReturnsRepository>((ref) {
  return ReturnsRepositoryImpl(sl<AppDatabase>());
});

// ---- Filter ----

class ReturnsFilter {
  const ReturnsFilter({this.search = '', this.status});
  final String search;
  final String? status;

  ReturnsFilter copyWith({
    String? search,
    String? status,
    bool clearStatus = false,
  }) {
    return ReturnsFilter(
      search: search ?? this.search,
      status: clearStatus ? null : (status ?? this.status),
    );
  }
}

class ReturnsFilterNotifier extends Notifier<ReturnsFilter> {
  @override
  ReturnsFilter build() => const ReturnsFilter();

  void setSearch(String v) => state = state.copyWith(search: v);
  void setStatus(String? v) => state =
      v == null ? state.copyWith(clearStatus: true) : state.copyWith(status: v);
}

final returnsFilterProvider =
    NotifierProvider<ReturnsFilterNotifier, ReturnsFilter>(
        ReturnsFilterNotifier.new);

// ---- List ----

final returnsListProvider =
    FutureProvider.autoDispose<List<ReturnListEntry>>((ref) async {
  final repo = ref.watch(returnsRepositoryProvider);
  final filter = ref.watch(returnsFilterProvider);
  final result =
      await repo.getReturns(search: filter.search, status: filter.status);
  return result.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});

// ---- Details ----

final returnDetailsProvider =
    FutureProvider.autoDispose.family<ReturnDetails, int>((ref, id) async {
  final repo = ref.watch(returnsRepositoryProvider);
  final result = await repo.getDetails(id);
  return result.when(
    success: (d) => d,
    failure: (f) => throw Exception(f.message),
  );
});

// ---- Invoice items for return creation ----

final invoiceItemsForReturnProvider =
    FutureProvider.autoDispose.family<List<InvoiceItemForReturn>, int>(
        (ref, invoiceId) async {
  final repo = ref.watch(returnsRepositoryProvider);
  final result = await repo.getInvoiceItemsForReturn(invoiceId);
  return result.when(
    success: (items) => items,
    failure: (f) => throw Exception(f.message),
  );
});

// ---- Invoice search ----

final invoiceSearchProvider =
    FutureProvider.autoDispose<List<InvoiceSearchEntry>>((ref) async {
  final search = ref.watch(_invoiceSearchQueryProvider);
  if (search.trim().isEmpty) return [];
  final repo = ref.watch(returnsRepositoryProvider);
  final result = await repo.searchInvoices(search);
  return result.when(
    success: (list) => list,
    failure: (f) => throw Exception(f.message),
  );
});

final _invoiceSearchQueryProvider = NotifierProvider<_InvoiceSearchQ, String>(
    _InvoiceSearchQ.new);

class _InvoiceSearchQ extends Notifier<String> {
  @override
  String build() => '';
  void set(String v) => state = v;
}

// ---- Create return controller ----

class ReturnCreateState {
  const ReturnCreateState({
    this.selectedInvoiceId,
    this.selectedInvoiceNumber,
    this.selectedCustomerId,
    this.selectedCustomerName,
    this.selectedItems = const [],
    this.reason = '',
    this.isSubmitting = false,
    this.error,
  });

  final int? selectedInvoiceId;
  final String? selectedInvoiceNumber;
  final int? selectedCustomerId;
  final String? selectedCustomerName;
  final List<ReturnSelectedItem> selectedItems;
  final String reason;
  final bool isSubmitting;
  final String? error;

  bool get canSubmit =>
      selectedInvoiceId != null && selectedItems.isNotEmpty && !isSubmitting;

  ReturnCreateState copyWith({
    int? selectedInvoiceId,
    String? selectedInvoiceNumber,
    int? selectedCustomerId,
    String? selectedCustomerName,
    List<ReturnSelectedItem>? selectedItems,
    String? reason,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
    bool clearInvoice = false,
  }) {
    return ReturnCreateState(
      selectedInvoiceId:
          clearInvoice ? null : (selectedInvoiceId ?? this.selectedInvoiceId),
      selectedInvoiceNumber: clearInvoice
          ? null
          : (selectedInvoiceNumber ?? this.selectedInvoiceNumber),
      selectedCustomerId:
          clearInvoice ? null : (selectedCustomerId ?? this.selectedCustomerId),
      selectedCustomerName: clearInvoice
          ? null
          : (selectedCustomerName ?? this.selectedCustomerName),
      selectedItems: selectedItems ?? this.selectedItems,
      reason: reason ?? this.reason,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ReturnCreateController extends Notifier<ReturnCreateState> {
  @override
  ReturnCreateState build() => const ReturnCreateState();

  void selectInvoice(int id, String number, int? customerId, String customer) {
    state = ReturnCreateState(
      selectedInvoiceId: id,
      selectedInvoiceNumber: number,
      selectedCustomerId: customerId,
      selectedCustomerName: customer,
    );
  }

  void toggleItem(ReturnSelectedItem item) {
    final exists =
        state.selectedItems.any((i) => i.invoiceItemId == item.invoiceItemId);
    if (exists) {
      state = state.copyWith(
          selectedItems: state.selectedItems
              .where((i) => i.invoiceItemId != item.invoiceItemId)
              .toList());
    } else {
      state = state.copyWith(selectedItems: [...state.selectedItems, item]);
    }
  }

  void updateItemReason(int invoiceItemId, String reason) {
    state = state.copyWith(
      selectedItems: state.selectedItems
          .map((i) => i.invoiceItemId == invoiceItemId
              ? ReturnSelectedItem(
                  invoiceItemId: i.invoiceItemId,
                  serialId: i.serialId,
                  productId: i.productId,
                  productName: i.productName,
                  serialNumber: i.serialNumber,
                  itemReason: reason,
                  condition: i.condition,
                )
              : i)
          .toList(),
    );
  }

  void updateItemCondition(int invoiceItemId, String condition) {
    state = state.copyWith(
      selectedItems: state.selectedItems
          .map((i) => i.invoiceItemId == invoiceItemId
              ? ReturnSelectedItem(
                  invoiceItemId: i.invoiceItemId,
                  serialId: i.serialId,
                  productId: i.productId,
                  productName: i.productName,
                  serialNumber: i.serialNumber,
                  itemReason: i.itemReason,
                  condition: condition,
                )
              : i)
          .toList(),
    );
  }

  void setReason(String v) => state = state.copyWith(reason: v);

  void reset() => state = const ReturnCreateState();

  Future<int?> submit() async {
    if (!state.canSubmit) return null;
    state = state.copyWith(isSubmitting: true, clearError: true);
    final repo = ref.read(returnsRepositoryProvider);
    final input = ReturnCreateInput(
      invoiceId: state.selectedInvoiceId!,
      customerId: state.selectedCustomerId,
      reason: state.reason.isEmpty ? null : state.reason,
      selectedItems: state.selectedItems,
    );
    final result = await repo.createReturn(input);
    return result.when(
      success: (id) {
        state = const ReturnCreateState();
        return id;
      },
      failure: (f) {
        state = state.copyWith(isSubmitting: false, error: f.message);
        return null;
      },
    );
  }
}

final returnCreateControllerProvider =
    NotifierProvider<ReturnCreateController, ReturnCreateState>(
        ReturnCreateController.new);

// ---- Invoice search query setter ----

void setInvoiceSearchQuery(WidgetRef ref, String query) {
  ref.read(_invoiceSearchQueryProvider.notifier).set(query);
}
