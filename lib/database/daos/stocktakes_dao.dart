import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/inventory_tables.dart';

part 'stocktakes_dao.g.dart';

class StocktakeWithDetails {
  final Stocktake stocktake;
  final List<StocktakeItemDetail> items;

  StocktakeWithDetails({required this.stocktake, required this.items});
}

class StocktakeItemDetail {
  final StocktakeItem item;
  final Product product;

  StocktakeItemDetail({required this.item, required this.product});
}

@DriftAccessor(tables: [Stocktakes, StocktakeItems, Products, ProductSerials, StockMovements])
class StocktakesDao extends DatabaseAccessor<AppDatabase> with _$StocktakesDaoMixin {
  StocktakesDao(super.db);

  Future<List<Stocktake>> getAllStocktakes({int? branchId}) {
    final query = select(stocktakes);
    if (branchId != null) {
      query.where((t) => t.branchId.equals(branchId) | t.branchId.isNull());
    }
    query.orderBy([(t) => OrderingTerm.desc(t.date)]);
    return query.get();
  }

  Stream<List<Stocktake>> watchAllStocktakes({int? branchId}) {
    final query = select(stocktakes);
    if (branchId != null) {
      query.where((t) => t.branchId.equals(branchId) | t.branchId.isNull());
    }
    query.orderBy([(t) => OrderingTerm.desc(t.date)]);
    return query.watch();
  }

  Future<Stocktake?> getStocktakeById(int id) =>
      (select(stocktakes)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<StocktakeItemDetail>> getStocktakeItems(int stocktakeId) async {
    final query = select(stocktakeItems).join([
      innerJoin(products, products.id.equalsExp(stocktakeItems.productId)),
    ])..where(stocktakeItems.stocktakeId.equals(stocktakeId));

    final rows = await query.get();
    return rows.map((row) {
      return StocktakeItemDetail(
        item: row.readTable(stocktakeItems),
        product: row.readTable(products),
      );
    }).toList();
  }

  Future<int> createStocktake({
    required int? branchId,
    required int? userId,
    required String notes,
    required List<StocktakeItemsCompanion> items,
  }) async {
    return transaction(() async {
      final count = await (select(stocktakes)..where((t) => t.id.isBiggerThanValue(0))).get();
      final code = 'STK-${DateTime.now().year}${DateTime.now().month.toString().padLeft(2, '0')}-${(count.length + 1).toString().padLeft(4, '0')}';

      int totalExpected = 0;
      int totalActual = 0;
      int totalDiff = 0;
      double totalDiffValue = 0.0;

      for (final item in items) {
        final exp = item.expectedQty.value;
        final act = item.actualQty.value;
        final diff = act - exp;
        final cost = item.costPrice.value;
        totalExpected += exp;
        totalActual += act;
        totalDiff += diff;
        totalDiffValue += (diff * cost);
      }

      final stocktakeId = await into(stocktakes).insert(
        StocktakesCompanion(
          code: Value(code),
          branchId: Value(branchId),
          createdById: Value(userId),
          notes: Value(notes),
          totalExpectedQty: Value(totalExpected),
          totalActualQty: Value(totalActual),
          totalDifferenceQty: Value(totalDiff),
          totalDifferenceValue: Value(totalDiffValue),
          status: const Value('completed'),
          completedAt: Value(DateTime.now()),
          date: Value(DateTime.now()),
        ),
      );

      for (final item in items) {
        await into(stocktakeItems).insert(
          item.copyWith(stocktakeId: Value(stocktakeId)),
        );
      }

      return stocktakeId;
    });
  }
}
