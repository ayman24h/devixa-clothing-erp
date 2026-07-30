import 'package:drift/drift.dart';

import '../app_database.dart';

part 'dashboard_dao.g.dart';

/// نتيجة عنصر قسط مستحق/متأخر (صف خام من الاستعلام).
class DueInstallmentRow {
  DueInstallmentRow({
    required this.installmentId,
    required this.contractId,
    required this.customerId,
    required this.customerName,
    required this.customerCode,
    required this.phone,
    required this.amount,
    required this.paidAmount,
    required this.dueDate,
  });

  final int installmentId;
  final int contractId;
  final int customerId;
  final String customerName;
  final String customerCode;
  final String phone;
  final double amount;
  final double paidAmount;
  final DateTime dueDate;
}

class LowStockRow {
  LowStockRow({
    required this.productId,
    required this.name,
    required this.code,
    required this.available,
  });
  final int productId;
  final String name;
  final String code;
  final int available;
}

class RecentSaleRow {
  RecentSaleRow({
    required this.invoiceNumber,
    required this.customerName,
    required this.total,
    required this.type,
    required this.date,
  });
  final String invoiceNumber;
  final String customerName;
  final double total;
  final String type;
  final DateTime date;
}

/// DAO خاص بلوحة التحكم - استعلامات تجميعية محسّنة للأداء.
@DriftAccessor()
class DashboardDao extends DatabaseAccessor<AppDatabase>
    with _$DashboardDaoMixin {
  DashboardDao(super.db);

  // ملاحظة: Drift يخزّن DateTime كـ Unix timestamp بالثواني (INTEGER).
  int _sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

  String _branchClause(String alias, int? branchId) =>
      branchId == null ? '' : ' AND $alias.branch_id = $branchId';

  Future<double> _scalar(String sql, List<Variable> vars) async {
    final row = await customSelect(sql, variables: vars).getSingle();
    final v = row.data.values.first;
    return (v is num) ? v.toDouble() : 0.0;
  }

  Future<int> _count(String sql, List<Variable> vars) async {
    final row = await customSelect(sql, variables: vars).getSingle();
    final v = row.data.values.first;
    return (v is num) ? v.toInt() : 0;
  }

  /// إجمالي مبيعات اليوم.
  Future<double> todaySales(DateTime start, DateTime end, int? branchId) {
    return _scalar(
      "SELECT COALESCE(SUM(total),0) AS v FROM invoices "
      "WHERE invoice_date >= ? AND invoice_date < ? "
      "AND status = 'active' AND deleted_at IS NULL"
      "${_branchClause('invoices', branchId)}",
      [Variable.withInt(_sec(start)), Variable.withInt(_sec(end))],
    );
  }

  /// إجمالي مبيعات اليوم بعد خصم المرتجعات المعتمدة.
  Future<double> todayNetSales(DateTime start, DateTime end, int? branchId) async {
    final gross = await todaySales(start, end, branchId);
    final (_, returnAmount) = await todayReturns(start, end, branchId: branchId);
    return gross - returnAmount;
  }

  /// أقساط محصّلة اليوم.
  Future<double> todayCollected(DateTime start, DateTime end) {
    return _scalar(
      "SELECT COALESCE(SUM(amount),0) AS v FROM installment_payments "
      "WHERE payment_date >= ? AND payment_date < ?",
      [Variable.withInt(_sec(start)), Variable.withInt(_sec(end))],
    );
  }

  /// مصروفات الشهر.
  Future<double> monthExpenses(
    DateTime monthStart,
    DateTime monthEnd,
    int? branchId,
  ) {
    return _scalar(
      "SELECT COALESCE(SUM(amount),0) AS v FROM expenses "
      "WHERE date >= ? AND date < ? AND deleted_at IS NULL"
      "${_branchClause('expenses', branchId)}",
      [Variable.withInt(_sec(monthStart)), Variable.withInt(_sec(monthEnd))],
    );
  }

  /// المرتجعات المعتمدة اليوم (العدد + القيمة).
  Future<(int, double)> todayReturns(
    DateTime start,
    DateTime end, {
    int? branchId,
  }) async {
    final branch = branchId == null ? '' : ' AND inv.branch_id = $branchId';
    final row = await customSelect(
      "SELECT COUNT(*) AS c, COALESCE(SUM(return_amount),0) AS s "
      "FROM ("
      "SELECT r.id AS id, COALESCE(SUM(it.total),0) AS return_amount "
      "FROM returns r "
      "JOIN invoices inv ON inv.id = r.invoice_id "
      "LEFT JOIN return_items ri ON ri.return_id = r.id "
      "LEFT JOIN invoice_items it ON ("
      "(ri.serial_id IS NOT NULL AND it.serial_id = ri.serial_id) "
      "OR (ri.serial_id IS NULL AND it.invoice_id = r.invoice_id AND it.product_id = ri.product_id)"
      ") "
      "WHERE r.status = 'approved' AND r.return_date >= ? AND r.return_date < ?$branch "
      "GROUP BY r.id"
      ") sub",
      variables: [Variable.withInt(_sec(start)), Variable.withInt(_sec(end))],
    ).getSingle();
    return (row.read<int>('c'), row.read<double>('s'));
  }

  /// قيمة المخزون (سعر الشراء للسيريالات المتاحة).
  Future<double> inventoryValue(int? branchId) {
    return _scalar(
      "SELECT COALESCE(SUM(p.purchase_price),0) AS v "
      "FROM product_serials s JOIN products p ON p.id = s.product_id "
      "WHERE s.status = 'available' AND s.deleted_at IS NULL"
      "${_branchClause('s', branchId)}",
      [],
    );
  }

  Future<int> customerCount(int? branchId) => _count(
    "SELECT COUNT(*) AS v FROM customers WHERE deleted_at IS NULL"
    "${_branchClause('customers', branchId)}",
    [],
  );

  Future<int> productCount() =>
      _count("SELECT COUNT(*) AS v FROM products WHERE deleted_at IS NULL", []);

  /// إجمالي الأقساط المستحقة اليوم (عدد + مبلغ متبقي).
  Future<(int, double)> dueToday(DateTime start, DateTime end) async {
    final row = await customSelect(
      "SELECT COUNT(*) AS c, COALESCE(SUM(amount - paid_amount),0) AS s "
      "FROM installments WHERE status IN ('pending','late') "
      "AND due_date >= ? AND due_date < ?",
      variables: [Variable.withInt(_sec(start)), Variable.withInt(_sec(end))],
    ).getSingle();
    return (row.read<int>('c'), row.read<double>('s'));
  }

  /// إجمالي الأقساط المتأخرة (قبل اليوم).
  Future<(int, double)> overdue(DateTime todayStart) async {
    final row = await customSelect(
      "SELECT COUNT(*) AS c, COALESCE(SUM(amount - paid_amount),0) AS s "
      "FROM installments WHERE status IN ('pending','late') AND due_date < ?",
      variables: [Variable.withInt(_sec(todayStart))],
    ).getSingle();
    return (row.read<int>('c'), row.read<double>('s'));
  }

  /// تفصيل التحصيل (للرسم الدائري): محصّل / مستحق / متأخر.
  Future<(double, double, double)> collectionBreakdown(
    DateTime todayStart,
  ) async {
    final collected = await _scalar(
      "SELECT COALESCE(SUM(paid_amount),0) AS v FROM installments WHERE status='paid'",
      [],
    );
    final pending = await _scalar(
      "SELECT COALESCE(SUM(amount - paid_amount),0) AS v FROM installments "
      "WHERE status IN ('pending','late') AND due_date >= ?",
      [Variable.withInt(_sec(todayStart))],
    );
    final overdueAmt = await _scalar(
      "SELECT COALESCE(SUM(amount - paid_amount),0) AS v FROM installments "
      "WHERE status IN ('pending','late') AND due_date < ?",
      [Variable.withInt(_sec(todayStart))],
    );
    return (collected, pending, overdueAmt);
  }

  /// مبيعات آخر 7 أيام (لرسم خط) - قيمة لكل يوم.
  Future<List<(DateTime, double)>> salesLast7Days(int? branchId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = <(DateTime, double)>[];
    for (var i = 6; i >= 0; i--) {
      final dayStart = today.subtract(Duration(days: i));
      final dayEnd = dayStart.add(const Duration(days: 1));
      final v = await todaySales(dayStart, dayEnd, branchId);
      result.add((dayStart, v));
    }
    return result;
  }

  Future<List<DueInstallmentRow>> dueInstallments({
    required DateTime start,
    required DateTime end,
    bool overdueMode = false,
    DateTime? overdueBefore,
    int limit = 50,
  }) async {
    final String where;
    final List<Variable> vars;
    if (overdueMode) {
      where = "i.status IN ('pending','late') AND i.due_date < ?";
      vars = [Variable.withInt(_sec(overdueBefore!))];
    } else {
      where =
          "i.status IN ('pending','late') AND i.due_date >= ? AND i.due_date < ?";
      vars = [Variable.withInt(_sec(start)), Variable.withInt(_sec(end))];
    }
    final rows = await customSelect(
      "SELECT i.id AS iid, i.contract_id AS cid, i.amount AS amount, "
      "i.paid_amount AS paid, i.due_date AS due, "
      "c.id AS custid, c.full_name AS name, c.code AS code, c.phone AS phone "
      "FROM installments i "
      "JOIN installment_contracts ct ON ct.id = i.contract_id "
      "JOIN customers c ON c.id = ct.customer_id "
      "WHERE $where ORDER BY i.due_date ASC LIMIT $limit",
      variables: vars,
    ).get();
    return rows
        .map(
          (r) => DueInstallmentRow(
            installmentId: r.read<int>('iid'),
            contractId: r.read<int>('cid'),
            customerId: r.read<int>('custid'),
            customerName: r.read<String>('name'),
            customerCode: r.read<String>('code'),
            phone: r.read<String>('phone'),
            amount: r.read<double>('amount'),
            paidAmount: r.read<double>('paid'),
            dueDate: r.read<DateTime>('due'),
          ),
        )
        .toList();
  }

  Future<List<LowStockRow>> lowStock(int threshold, int? branchId) async {
    final branchSub = branchId == null ? '' : ' AND s.branch_id = $branchId';
    final rows = await customSelect(
      "SELECT p.id AS pid, p.name AS name, p.code AS code, "
      "(SELECT COUNT(*) FROM product_serials s WHERE s.product_id = p.id "
      "AND s.status = 'available' AND s.deleted_at IS NULL$branchSub) AS qty "
      "FROM products p WHERE p.deleted_at IS NULL "
      "AND (SELECT COUNT(*) FROM product_serials s WHERE s.product_id = p.id "
      "AND s.status = 'available' AND s.deleted_at IS NULL$branchSub) <= ? "
      "ORDER BY qty ASC LIMIT 20",
      variables: [Variable.withInt(threshold)],
    ).get();
    return rows
        .map(
          (r) => LowStockRow(
            productId: r.read<int>('pid'),
            name: r.read<String>('name'),
            code: r.read<String>('code'),
            available: r.read<int>('qty'),
          ),
        )
        .toList();
  }

  Future<List<RecentSaleRow>> recentSales(
    int? branchId, {
    int limit = 8,
  }) async {
    final rows = await customSelect(
      "SELECT inv.invoice_number AS num, inv.total AS total, inv.type AS type, "
      "inv.invoice_date AS date, COALESCE(c.full_name,'عميل نقدي') AS name "
      "FROM invoices inv LEFT JOIN customers c ON c.id = inv.customer_id "
      "WHERE inv.deleted_at IS NULL${_branchClause('inv', branchId)} "
      "ORDER BY inv.invoice_date DESC LIMIT $limit",
      variables: [],
    ).get();
    return rows
        .map(
          (r) => RecentSaleRow(
            invoiceNumber: r.read<String>('num'),
            customerName: r.read<String>('name'),
            total: r.read<double>('total'),
            type: r.read<String>('type'),
            date: r.read<DateTime>('date'),
          ),
        )
        .toList();
  }

  Future<int> unreadNotifications(int? branchId) => _count(
    "SELECT COUNT(*) AS v FROM notifications WHERE is_read = 0"
    "${_branchClause('notifications', branchId)}",
    [],
  );
}
