import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../database/app_database.dart';
import '../../../../database/daos/stocktakes_dao.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';

class StocktakeScannedItem {
  final int productId;
  final String productCode;
  final String productName;
  final double purchasePrice;
  final int expectedQty;
  int actualQty;

  StocktakeScannedItem({
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.purchasePrice,
    required this.expectedQty,
    this.actualQty = 0,
  });

  int get difference => actualQty - expectedQty;
  double get differenceValue => difference * purchasePrice;
}

class ActiveStocktakeState {
  final List<StocktakeScannedItem> items;
  final bool isLoading;
  final String? error;
  final String notes;

  const ActiveStocktakeState({
    this.items = const [],
    this.isLoading = false,
    this.error,
    this.notes = '',
  });

  int get totalExpected => items.fold(0, (sum, i) => sum + i.expectedQty);
  int get totalActual => items.fold(0, (sum, i) => sum + i.actualQty);
  int get totalDifferenceQty => totalActual - totalExpected;
  double get totalDifferenceValue => items.fold(0.0, (sum, i) => sum + i.differenceValue);

  ActiveStocktakeState copyWith({
    List<StocktakeScannedItem>? items,
    bool? isLoading,
    String? error,
    String? notes,
  }) {
    return ActiveStocktakeState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      notes: notes ?? this.notes,
    );
  }
}

final activeStocktakeProvider =
    NotifierProvider<ActiveStocktakeNotifier, ActiveStocktakeState>(ActiveStocktakeNotifier.new);

class ActiveStocktakeNotifier extends Notifier<ActiveStocktakeState> {
  @override
  ActiveStocktakeState build() => const ActiveStocktakeState();

  AppDatabase get _db => sl<AppDatabase>();

  /// Load all available products from database into stocktake sheet
  Future<void> initializeStocktake() async {
    state = state.copyWith(isLoading: true);
    try {
      final productList = await _db.productsDao.list(limit: 1000);

      final items = <StocktakeScannedItem>[];
      for (final p in productList) {
        items.add(
          StocktakeScannedItem(
            productId: p.id,
            productCode: p.code,
            productName: p.name,
            purchasePrice: p.purchasePrice,
            expectedQty: p.available,
            actualQty: 0,
          ),
        );
      }

      state = ActiveStocktakeState(items: items, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Scan or increment product count by barcode or serial number
  bool scanCode(String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return false;

    final index = state.items.indexWhere(
      (item) =>
          item.productCode.toLowerCase() == trimmed.toLowerCase() ||
          item.productName.toLowerCase().contains(trimmed.toLowerCase()),
    );

    if (index != -1) {
      final updated = List<StocktakeScannedItem>.from(state.items);
      updated[index].actualQty += 1;
      state = state.copyWith(items: updated);
      return true;
    }
    return false;
  }

  void updateActualQty(int productId, int newQty) {
    final index = state.items.indexWhere((item) => item.productId == productId);
    if (index != -1) {
      final updated = List<StocktakeScannedItem>.from(state.items);
      updated[index].actualQty = newQty;
      state = state.copyWith(items: updated);
    }
  }

  void setNotes(String notes) {
    state = state.copyWith(notes: notes);
  }

  Future<bool> finalizeStocktake() async {
    state = state.copyWith(isLoading: true);
    try {
      final user = ref.read(authControllerProvider).user;
      final companions = state.items.map((i) {
        return StocktakeItemsCompanion(
          productId: drift.Value(i.productId),
          expectedQty: drift.Value(i.expectedQty),
          actualQty: drift.Value(i.actualQty),
          differenceQty: drift.Value(i.difference),
          costPrice: drift.Value(i.purchasePrice),
          differenceValue: drift.Value(i.differenceValue),
        );
      }).toList();

      final stocktakeId = await _db.stocktakesDao.createStocktake(
        branchId: user?.branchId,
        userId: user?.id,
        notes: state.notes,
        items: companions,
      );

      await AuditService.log(
        userId: user?.id,
        branchId: user?.branchId,
        action: 'إجراء وتسجيل جرد مخزني',
        module: 'المخزون والجرد',
        affectedRecord: 'جلسة جرد #$stocktakeId',
        newValue: 'إجمالي الفرق: ${state.totalDifferenceQty} قطع (قيمة الفرق: ${state.totalDifferenceValue})',
      );

      state = const ActiveStocktakeState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final stocktakesListProvider = FutureProvider<List<Stocktake>>((ref) async {
  final db = sl<AppDatabase>();
  final user = ref.watch(authControllerProvider).user;
  return db.stocktakesDao.getAllStocktakes(branchId: user?.branchId);
});

final stocktakeDetailsProvider =
    FutureProvider.family<List<StocktakeItemDetail>, int>((ref, id) async {
  final db = sl<AppDatabase>();
  return db.stocktakesDao.getStocktakeItems(id);
});
