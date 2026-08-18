import 'package:drift/drift.dart';

import '../../core/enums/enums.dart';
import '../app_database.dart';

part 'sales_dao.g.dart';

/// DTO representing barcode scanning resolution for POS sales line items.
class ScanResult {
  ScanResult({
    required this.serialId,
    required this.serialNumber,
    required this.productId,
    required this.productName,
    required this.cashPrice,
    required this.warrantyMonths,
    required this.status,
    this.purchasePrice = 0.0,
  });
  final int serialId;
  final String serialNumber;
  final int productId;
  final String productName;
  final double cashPrice;
  final int warrantyMonths;
  final String status;
  final double purchasePrice;
}

/// DTO representing individual item line in sales invoice creation.
class SaleLine {
  SaleLine({
    required this.serialId,
    required this.productId,
    required this.price,
    required this.warrantyMonths,
  });
  final int serialId;
  final int productId;
  final double price;
  final int warrantyMonths;
}

/// Data Access Object handling POS sales transactions, serial item status transition, and financial ledger posting.
@DriftAccessor()
class SalesDao extends DatabaseAccessor<AppDatabase> with _$SalesDaoMixin {
  SalesDao(super.db);

  Future<ScanResult?> scan(String barcode) async {
    final serial = await db.serialsDao.findByBarcode(barcode);
    if (serial == null) return null;
    final product = await db.productsDao.findById(serial.productId);
    if (product == null) return null;
    return ScanResult(
      serialId: serial.id,
      serialNumber: serial.serialNumber,
      productId: product.id,
      productName: product.name,
      cashPrice: product.cashPrice,
      purchasePrice: product.purchasePrice,
      warrantyMonths: product.warrantyMonths,
      status: serial.status,
    );
  }

  Future<String> nextInvoiceNumber() async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0)+1 AS n FROM invoices")
        .getSingle();
    return 'INV-${row.read<int>('n').toString().padLeft(6, '0')}';
  }

  Future<String> _nextContractNumber() async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0)+1 AS n FROM installment_contracts")
        .getSingle();
    return 'CON-${row.read<int>('n').toString().padLeft(6, '0')}';
  }

  /// Creates a complete sales invoice inside an atomic database transaction (Invoice + Line Items + Serial transition + Stock movement + Cash entry + Installment Contract).
  Future<int> createSale({
    int? customerId,
    int? branchId,
    int? employeeId,
    required bool isInstallment,
    required double discount,
    required double downPayment,
    required int installmentCount,
    required List<SaleLine> lines,
  }) async {
    if (lines.isEmpty) throw Exception('No items in invoice');
    if (isInstallment && customerId == null) {
      throw Exception('Installment sales require selecting a customer');
    }

    return transaction(() async {
      // Validate serial availability to prevent double sales
      for (final line in lines) {
        final s = await db.serialsDao.findById(line.serialId);
        if (s == null) throw Exception('Serial number not found');
        if (s.status != SerialStatus.available.value) {
          throw Exception('Serial ${s.serialNumber} is not available (${s.status})');
        }
      }

      final subtotal = lines.fold<double>(0, (a, b) => a + b.price);
      final total = subtotal - discount;
      final paid = isInstallment ? downPayment : total;
      final remaining = total - paid;
      final now = DateTime.now();
      final invoiceNumber = await nextInvoiceNumber();

      final invoiceId = await db.into(db.invoices).insert(
            InvoicesCompanion.insert(
              invoiceNumber: invoiceNumber,
              customerId: Value(customerId),
              branchId: Value(branchId),
              employeeId: Value(employeeId),
              type: isInstallment
                  ? InvoiceType.installment.value
                  : InvoiceType.cash.value,
              subtotal: Value(subtotal),
              discount: Value(discount),
              paid: Value(paid),
              remaining: Value(remaining),
              total: Value(total),
              status: const Value('active'),
            ),
          );

      // Save line items, mark serials as sold, and record stock movement
      for (final line in lines) {
        await db.into(db.invoiceItems).insert(
              InvoiceItemsCompanion.insert(
                invoiceId: invoiceId,
                serialId: Value(line.serialId),
                productId: line.productId,
                price: line.price,
                quantity: const Value(1),
                total: line.price,
              ),
            );
        final warrantyExp = line.warrantyMonths > 0
            ? DateTime(now.year, now.month + line.warrantyMonths, now.day)
            : null;
        await (db.update(db.productSerials)
              ..where((s) => s.id.equals(line.serialId)))
            .write(ProductSerialsCompanion(
          status: Value(SerialStatus.sold.value),
          saleDate: Value(now),
          invoiceId: Value(invoiceId),
          customerId: Value(customerId),
          warrantyExpiration: Value(warrantyExp),
          updatedAt: Value(now),
        ));
        await db.into(db.stockMovements).insert(
              StockMovementsCompanion.insert(
                type: StockMovementType.sale.value,
                serialId: Value(line.serialId),
                productId: Value(line.productId),
                quantity: const Value(1),
                userId: Value(employeeId),
                branchId: Value(branchId),
                reference: Value(invoiceNumber),
              ),
            );
      }

      // Credit / Deferred sale contract and open-balance ledger entry
      if (isInstallment) {
        final contractNumber = await _nextContractNumber();
        final effectiveCount = installmentCount > 0 ? installmentCount : 1;
        final monthly = remaining > 0 ? (remaining / effectiveCount) : 0.0;
        final firstDue = DateTime(now.year, now.month + 1, now.day);
        final lastDue =
            DateTime(now.year, now.month + effectiveCount, now.day);
        final isFullySettled = remaining <= 0.001;
        final contractId = await db.into(db.installmentContracts).insert(
              InstallmentContractsCompanion.insert(
                contractNumber: contractNumber,
                invoiceId: invoiceId,
                customerId: customerId!,
                downPayment: Value(downPayment),
                remainingAmount: Value(remaining),
                installmentCount: effectiveCount,
                monthlyAmount: monthly,
                firstDueDate: firstDue,
                lastDueDate: lastDue,
                branchId: Value(branchId),
                status: Value(isFullySettled ? 'completed' : 'active'),
              ),
            );
        for (var i = 1; i <= effectiveCount; i++) {
          final instAmount = (effectiveCount == 1) ? remaining : monthly;
          await db.into(db.installments).insert(
                InstallmentsCompanion.insert(
                  contractId: contractId,
                  installmentNumber: i,
                  dueDate: DateTime(now.year, now.month + i, now.day),
                  amount: instAmount,
                  paidAmount: Value(isFullySettled ? instAmount : 0),
                  status: Value(isFullySettled ? 'paid' : 'pending'),
                ),
              );
        }
      }

      // Cash transaction log for initial payment
      if (paid > 0) {
        await db.into(db.cashTransactions).insert(
              CashTransactionsCompanion.insert(
                type: CashTransactionType.income.value,
                amount: paid,
                reference: Value(invoiceNumber),
                employeeId: Value(employeeId),
                branchId: Value(branchId),
              ),
            );
      }

      return invoiceId;
    });
  }

  /// Retrieves structured sales invoice data formatted for print template rendering.
  Future<Map<String, dynamic>> invoiceForPrint(int invoiceId) async {
    final inv = await customSelect(
      "SELECT i.invoice_number AS num, i.invoice_date AS date, i.type, "
      "i.subtotal, i.discount, i.total, i.paid, i.remaining, "
      "COALESCE(c.full_name,'Cash Customer') AS customer "
      "FROM invoices i LEFT JOIN customers c ON c.id=i.customer_id "
      "WHERE i.id=?",
      variables: [Variable.withInt(invoiceId)],
    ).getSingle();
    final items = await customSelect(
      "SELECT p.name AS product, s.serial_number AS serial, it.price, it.total "
      "FROM invoice_items it "
      "JOIN products p ON p.id=it.product_id "
      "LEFT JOIN product_serials s ON s.id=it.serial_id "
      "WHERE it.invoice_id=?",
      variables: [Variable.withInt(invoiceId)],
    ).get();
    return {
      'number': inv.read<String>('num'),
      'date': inv.read<DateTime>('date'),
      'type': inv.read<String>('type'),
      'customer': inv.read<String>('customer'),
      'subtotal': inv.read<double>('subtotal'),
      'discount': inv.read<double>('discount'),
      'total': inv.read<double>('total'),
      'paid': inv.read<double>('paid'),
      'remaining': inv.read<double>('remaining'),
      'items': items
          .map((r) => {
                'product': r.read<String>('product'),
                'serial': r.read<String?>('serial') ?? '-',
                'price': r.read<double>('price'),
                'total': r.read<double>('total'),
              })
          .toList(),
    };
  }
}

