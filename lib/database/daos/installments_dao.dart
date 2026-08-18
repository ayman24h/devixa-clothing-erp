import 'package:drift/drift.dart';

import '../../core/enums/enums.dart';
import '../app_database.dart';

part 'installments_dao.g.dart';

class DueInstallmentRow2 {
  DueInstallmentRow2({
    required this.installmentId,
    required this.contractId,
    required this.contractNumber,
    required this.installmentNumber,
    required this.customerId,
    required this.customerName,
    required this.customerCode,
    required this.phone,
    required this.amount,
    required this.paidAmount,
    required this.dueDate,
    required this.status,
  });
  final int installmentId;
  final int contractId;
  final String contractNumber;
  final int installmentNumber;
  final int customerId;
  final String customerName;
  final String customerCode;
  final String phone;
  final double amount;
  final double paidAmount;
  final DateTime dueDate;
  final String status;
}

class ScheduleRow {
  ScheduleRow({
    required this.installmentNumber,
    required this.dueDate,
    required this.amount,
    required this.paidAmount,
    required this.status,
    required this.paymentDate,
  });
  final int installmentNumber;
  final DateTime dueDate;
  final double amount;
  final double paidAmount;
  final String status;
  final DateTime? paymentDate;
}

@DriftAccessor()
class InstallmentsDao extends DatabaseAccessor<AppDatabase>
    with _$InstallmentsDaoMixin {
  InstallmentsDao(super.db);

  int _sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

  Future<List<DueInstallmentRow2>> due({
    String? search,
    bool overdueOnly = false,
  }) async {
    final where = <String>["i.status IN ('pending','late')"];
    final vars = <Variable>[];
    if (overdueOnly) {
      final now = DateTime.now();
      final t = DateTime(now.year, now.month, now.day);
      where.add('i.due_date < ?');
      vars.add(Variable.withInt(_sec(t)));
    }
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      where.add(
          '(c.full_name LIKE ? OR c.phone LIKE ? OR c.code LIKE ? OR c.national_id LIKE ?)');
      vars.addAll(List.filled(4, Variable.withString(like)));
    }
    final rows = await customSelect(
      "SELECT i.id AS iid, i.installment_number AS num, i.due_date AS due, "
      "i.amount, i.paid_amount AS paid, i.status, "
      "ct.id AS cid, ct.contract_number AS cnum, "
      "c.id AS custid, c.full_name AS name, c.code AS code, c.phone "
      "FROM installments i "
      "JOIN installment_contracts ct ON ct.id=i.contract_id "
      "JOIN customers c ON c.id=ct.customer_id "
      "WHERE ${where.join(' AND ')} ORDER BY i.due_date ASC LIMIT 300",
      variables: vars,
    ).get();
    return rows
        .map((r) => DueInstallmentRow2(
              installmentId: r.read<int>('iid'),
              contractId: r.read<int>('cid'),
              contractNumber: r.read<String>('cnum'),
              installmentNumber: r.read<int>('num'),
              customerId: r.read<int>('custid'),
              customerName: r.read<String>('name'),
              customerCode: r.read<String>('code'),
              phone: r.read<String>('phone'),
              amount: r.read<double>('amount'),
              paidAmount: r.read<double>('paid'),
              dueDate: r.read<DateTime>('due'),
              status: r.read<String>('status'),
            ))
        .toList();
  }

  /// Returns contract installment payment schedule items for display.
  Future<List<ScheduleRow>> contractSchedule(int contractId) async {
    final rows = await (select(db.installments)
          ..where((i) => i.contractId.equals(contractId))
          ..orderBy([(i) => OrderingTerm.asc(i.installmentNumber)]))
        .get();
    return rows
        .map((i) => ScheduleRow(
              installmentNumber: i.installmentNumber,
              dueDate: i.dueDate,
              amount: i.amount,
              paidAmount: i.paidAmount,
              status: i.status,
              paymentDate: i.paymentDate,
            ))
        .toList();
  }

  Future<String> _nextReceipt() async {
    final row = await customSelect(
            "SELECT COALESCE(MAX(id),0)+1 AS n FROM installment_payments")
        .getSingle();
    return 'RCP-${row.read<int>('n').toString().padLeft(6, '0')}';
  }

  /// Processes installment payment collection with support for partial payments, overpayments, and automatic contract rescheduling.
  Future<String> receivePayment({
    required int installmentId,
    required double amount,
    int? employeeId,
    int? branchId,
    String? notes,
  }) async {
    if (amount <= 0) throw Exception('Amount must be greater than zero');
    return transaction(() async {
      final target = await (select(db.installments)
            ..where((i) => i.id.equals(installmentId)))
          .getSingleOrNull();
      if (target == null) throw Exception('Installment record not found');
      if (target.status == 'paid') throw Exception('This installment is already paid');

      final now = DateTime.now();
      final contractId = target.contractId;
      final targetRemaining = target.amount - target.paidAmount;

      // Log payment receipt
      final receipt = await _nextReceipt();
      await db.into(db.installmentPayments).insert(
            InstallmentPaymentsCompanion.insert(
              installmentId: installmentId,
              amount: amount,
              employeeId: Value(employeeId),
              receiptNumber: Value(receipt),
              notes: Value(notes),
            ),
          );

      if (amount < targetRemaining - 0.001) {
        // ---- Partial Payment ----
        await (db.update(db.installments)
              ..where((i) => i.id.equals(installmentId)))
            .write(InstallmentsCompanion(
          paidAmount: Value(target.paidAmount + amount),
        ));
      } else {
        // ---- Full Payment & Surplus Distribution ----
        final extra = amount - targetRemaining;
        await (db.update(db.installments)
              ..where((i) => i.id.equals(installmentId)))
            .write(InstallmentsCompanion(
          paidAmount: Value(target.amount),
          status: Value(InstallmentStatus.paid.value),
          paymentDate: Value(now),
        ));

        if (extra > 0.001) {
          // Remaining unpaid installments
          final others = await (select(db.installments)
                ..where((i) =>
                    i.contractId.equals(contractId) &
                    i.id.equals(installmentId).not() &
                    i.status.equals('paid').not())
                ..orderBy([(i) => OrderingTerm.asc(i.installmentNumber)]))
              .get();
          if (others.isNotEmpty) {
            final oldBalance =
                others.fold<double>(0, (a, o) => a + (o.amount - o.paidAmount));
            final newBalance =
                (oldBalance - extra).clamp(0, double.infinity).toDouble();
            if (newBalance <= 0.001) {
              // Surplus covered all remaining installments -> complete contract
              for (final o in others) {
                await (db.update(db.installments)
                      ..where((i) => i.id.equals(o.id)))
                    .write(InstallmentsCompanion(
                  paidAmount: Value(o.amount),
                  status: Value(InstallmentStatus.paid.value),
                  paymentDate: Value(now),
                ));
              }
            } else {
              // Reschedule: distribute remaining balance equally across remaining installments
              final share = newBalance / others.length;
              for (final o in others) {
                await (db.update(db.installments)
                      ..where((i) => i.id.equals(o.id)))
                    .write(InstallmentsCompanion(
                  amount: Value(o.paidAmount + share),
                ));
              }
            }
          }
        }
      }

      // تحديث رصيد و حالة العقد.
      final all = await (select(db.installments)
            ..where((i) => i.contractId.equals(contractId)))
          .get();
      final remainingBalance = all.fold<double>(
          0, (a, i) => a + (i.amount - i.paidAmount));
      final anyUnpaid = all.any((i) => i.status != 'paid');
      final newRemaining = (remainingBalance < 0 ? 0 : remainingBalance).toDouble();

      await (db.update(db.installmentContracts)
            ..where((c) => c.id.equals(contractId)))
          .write(InstallmentContractsCompanion(
        remainingAmount: Value(newRemaining),
        status: Value(anyUnpaid
            ? ContractStatus.active.value
            : ContractStatus.completed.value),
      ));

      // تحديث الفاتورة المرتبطة إن وجدت
      final contractRow = await (select(db.installmentContracts)
            ..where((c) => c.id.equals(contractId)))
          .getSingleOrNull();
      if (contractRow != null && contractRow.invoiceId != null) {
        final inv = await (select(db.invoices)
              ..where((i) => i.id.equals(contractRow.invoiceId!)))
            .getSingleOrNull();
        if (inv != null) {
          final newPaid = inv.paid + amount;
          await (db.update(db.invoices)
                ..where((i) => i.id.equals(inv.id)))
              .write(InvoicesCompanion(
            paid: Value(newPaid),
            remaining: Value(newRemaining),
            updatedAt: Value(now),
          ));
        }
      }

      // الخزينة.
      await db.into(db.cashTransactions).insert(
            CashTransactionsCompanion.insert(
              type: CashTransactionType.installment.value,
              amount: amount,
              reference: Value(receipt),
              employeeId: Value(employeeId),
              branchId: Value(branchId),
            ),
          );

      return receipt;
    });
  }

  Future<Map<String, dynamic>> receiptInfo(String receiptNumber) async {
    final row = await customSelect(
      "SELECT p.receipt_number AS rcpt, p.payment_date AS date, p.amount, "
      "c.full_name AS customer, ct.contract_number AS contract "
      "FROM installment_payments p "
      "JOIN installments i ON i.id=p.installment_id "
      "JOIN installment_contracts ct ON ct.id=i.contract_id "
      "JOIN customers c ON c.id=ct.customer_id "
      "WHERE p.receipt_number=?",
      variables: [Variable.withString(receiptNumber)],
    ).getSingle();
    return {
      'receipt': row.read<String>('rcpt'),
      'date': row.read<DateTime>('date'),
      'amount': row.read<double>('amount'),
      'customer': row.read<String>('customer'),
      'contract': row.read<String>('contract'),
    };
  }
}
