import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/crm_tables.dart';
import '../tables/inventory_tables.dart';
import '../tables/purchase_tables.dart';

part 'purchases_dao.g.dart';

// ---- Row models ----

class PurchaseInvoiceListRow {
  PurchaseInvoiceListRow({
    required this.id,
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.supplierId,
    required this.supplierName,
    required this.paymentMethod,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.paid,
    required this.remaining,
    required this.notes,
    required this.status,
    required this.createdAt,
  });

  final int id;
  final String invoiceNumber;
  final DateTime invoiceDate;
  final int? supplierId;
  final String supplierName;
  final String paymentMethod;
  final double subtotal;
  final double discount;
  final double total;
  final double paid;
  final double remaining;
  final String? notes;
  final String status;
  final DateTime createdAt;
}

class PurchaseItemRow {
  PurchaseItemRow({
    required this.id,
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.quantity,
    required this.purchasePrice,
    required this.total,
  });

  final int id;
  final int productId;
  final String productCode;
  final String productName;
  final int quantity;
  final double purchasePrice;
  final double total;
}

class PurchaseInvoiceDetailRow {
  PurchaseInvoiceDetailRow({
    required this.invoice,
    required this.supplierName,
    required this.items,
  });

  final PurchaseInvoice invoice;
  final String supplierName;
  final List<PurchaseItemRow> items;
}

class PurchaseSummaryRow {
  PurchaseSummaryRow({
    required this.totalCount,
    required this.totalAmount,
    required this.cashAmount,
    required this.creditAmount,
  });

  final int totalCount;
  final double totalAmount;
  final double cashAmount;
  final double creditAmount;
}

// ---- DAO ----

@DriftAccessor(tables: [PurchaseInvoices, PurchaseItems, Suppliers, Products, StockMovements])
class PurchasesDao extends DatabaseAccessor<AppDatabase>
    with _$PurchasesDaoMixin {
  PurchasesDao(super.db);

  /// generate next invoice number: PUR-000001
  Future<String> nextInvoiceNumber() async {
    final row = await customSelect(
      "SELECT COALESCE(MAX(id), 0) + 1 AS n FROM purchase_invoices",
    ).getSingle();
    final n = row.read<int>('n');
    return 'PUR-${n.toString().padLeft(6, '0')}';
  }

  /// List purchase invoices with filtering
  Future<List<PurchaseInvoiceListRow>> list({
    String? search,
    String? status,
    String? paymentMethod,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final where = <String>['p.deleted_at IS NULL'];
    final vars = <Variable>[];

    if (status != null && status.isNotEmpty && status != 'all' && status != 'الكل') {
      where.add('p.status = ?');
      vars.add(Variable.withString(status));
    }

    if (paymentMethod != null && paymentMethod.isNotEmpty && paymentMethod != 'all' && paymentMethod != 'الكل') {
      where.add('p.payment_method = ?');
      vars.add(Variable.withString(paymentMethod));
    }

    if (dateFrom != null) {
      where.add('p.invoice_date >= ?');
      vars.add(Variable.withDateTime(dateFrom));
    }

    if (dateTo != null) {
      final endOfDay = DateTime(dateTo.year, dateTo.month, dateTo.day, 23, 59, 59);
      where.add('p.invoice_date <= ?');
      vars.add(Variable.withDateTime(endOfDay));
    }

    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add('(p.invoice_number LIKE ? OR s.name LIKE ? OR s.code LIKE ?)');
      vars.addAll([
        Variable.withString(like),
        Variable.withString(like),
        Variable.withString(like),
      ]);
    }

    final query = "SELECT p.id, p.invoice_number, p.invoice_date, p.supplier_id, "
        "COALESCE(s.name, 'غير محدد') AS supplier_name, p.payment_method, "
        "p.subtotal, p.discount, p.total, p.paid, p.remaining, p.notes, "
        "p.status, p.created_at "
        "FROM purchase_invoices p "
        "LEFT JOIN suppliers s ON s.id = p.supplier_id "
        "WHERE ${where.join(' AND ')} "
        "ORDER BY p.id DESC LIMIT 300";

    final rows = await customSelect(query, variables: vars).get();

    return rows.map((r) => PurchaseInvoiceListRow(
      id: r.read<int>('id'),
      invoiceNumber: r.read<String>('invoice_number'),
      invoiceDate: r.read<DateTime>('invoice_date'),
      supplierId: r.read<int?>('supplier_id'),
      supplierName: r.read<String>('supplier_name'),
      paymentMethod: r.read<String>('payment_method'),
      subtotal: r.read<double>('subtotal'),
      discount: r.read<double>('discount'),
      total: r.read<double>('total'),
      paid: r.read<double>('paid'),
      remaining: r.read<double>('remaining'),
      notes: r.read<String?>('notes'),
      status: r.read<String>('status'),
      createdAt: r.read<DateTime>('created_at'),
    )).toList();
  }

  /// Get single purchase invoice details
  Future<PurchaseInvoiceDetailRow?> findById(int id) async {
    final inv = await (select(purchaseInvoices)..where((p) => p.id.equals(id))).getSingleOrNull();
    if (inv == null) return null;

    String supplierName = 'غير محدد';
    if (inv.supplierId != null) {
      final s = await (select(suppliers)..where((sup) => sup.id.equals(inv.supplierId!))).getSingleOrNull();
      if (s != null) supplierName = s.name;
    }

    final itemRows = await customSelect(
      "SELECT i.id, i.product_id, COALESCE(pr.code, '') AS product_code, "
      "COALESCE(pr.name, 'منتج غير معروف') AS product_name, i.quantity, i.purchase_price, i.total "
      "FROM purchase_items i "
      "LEFT JOIN products pr ON pr.id = i.product_id "
      "WHERE i.purchase_id = ? "
      "ORDER BY i.id ASC",
      variables: [Variable.withInt(id)],
    ).get();

    final items = itemRows.map((r) => PurchaseItemRow(
      id: r.read<int>('id'),
      productId: r.read<int>('product_id'),
      productCode: r.read<String>('product_code'),
      productName: r.read<String>('product_name'),
      quantity: r.read<int>('quantity'),
      purchasePrice: r.read<double>('purchase_price'),
      total: r.read<double>('total'),
    )).toList();

    return PurchaseInvoiceDetailRow(
      invoice: inv,
      supplierName: supplierName,
      items: items,
    );
  }

  /// Add new purchase invoice with items and stock movements
  Future<int> addInvoice({
    required PurchaseInvoicesCompanion invoice,
    required List<PurchaseItemsCompanion> items,
  }) async {
    return transaction(() async {
      final invId = await into(purchaseInvoices).insert(invoice);

      for (final item in items) {
        final itemCompanion = item.copyWith(purchaseId: Value(invId));
        await into(purchaseItems).insert(itemCompanion);

        final pId = item.productId.value;
        final qty = item.quantity.value;
        final price = item.purchasePrice.value;

        // Add Stock Movement
        await into(stockMovements).insert(StockMovementsCompanion.insert(
          productId: Value(pId),
          type: 'purchase',
          quantity: Value(qty),
          movementDate: Value(DateTime.now()),
          reference: Value(invoice.invoiceNumber.value),
          reason: const Value('فاتورة شراء'),
        ));

        // Update Product purchase price
        if (price > 0) {
          await (update(products)..where((p) => p.id.equals(pId))).write(
            ProductsCompanion(
              purchasePrice: Value(price),
              updatedAt: Value(DateTime.now()),
            ),
          );
        }
      }

      return invId;
    });
  }

  /// Summary stats for reports or dashboard
  Future<PurchaseSummaryRow> getSummary({DateTime? dateFrom, DateTime? dateTo}) async {
    final where = <String>["status = 'active'", 'deleted_at IS NULL'];
    final vars = <Variable>[];

    if (dateFrom != null) {
      where.add('invoice_date >= ?');
      vars.add(Variable.withDateTime(dateFrom));
    }

    if (dateTo != null) {
      final endOfDay = DateTime(dateTo.year, dateTo.month, dateTo.day, 23, 59, 59);
      where.add('invoice_date <= ?');
      vars.add(Variable.withDateTime(endOfDay));
    }

    final query = "SELECT COUNT(*) AS cnt, "
        "COALESCE(SUM(total), 0) AS total_sum, "
        "COALESCE(SUM(paid), 0) AS paid_sum, "
        "COALESCE(SUM(remaining), 0) AS remaining_sum "
        "FROM purchase_invoices "
        "WHERE ${where.join(' AND ')}";

    final row = await customSelect(query, variables: vars).getSingle();

    return PurchaseSummaryRow(
      totalCount: row.read<int>('cnt'),
      totalAmount: row.read<double>('total_sum'),
      cashAmount: row.read<double>('paid_sum'),
      creditAmount: row.read<double>('remaining_sum'),
    );
  }
}
