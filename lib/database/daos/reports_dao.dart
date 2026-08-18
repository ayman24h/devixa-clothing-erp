import 'package:drift/drift.dart';

import '../app_database.dart';

part 'reports_dao.g.dart';

// ---- Row classes ----

class SalesReportRow {
  SalesReportRow({
    required this.totalSales,
    required this.salesCount,
    required this.cashSales,
    required this.installmentSales,
    required this.avgSale,
    required this.returnAmount,
    required this.netSales,
  });
  final double totalSales;
  final int salesCount;
  final double cashSales;
  final double installmentSales;
  final double avgSale;
  final double returnAmount;
  final double netSales;
}

class ProfitReportRow {
  ProfitReportRow({
    required this.revenue,
    required this.cogs,
    required this.returnCogs,
    required this.grossProfit,
    required this.expenses,
    required this.netProfit,
    required this.returnAmount,
  });
  final double revenue;
  final double cogs;
  final double returnCogs; // تكلفة المنتجات المرتجعة — تُخصم من COGS
  final double grossProfit;
  final double expenses;
  final double netProfit;
  final double returnAmount;
}

class CategoryExpenseRow {
  CategoryExpenseRow({required this.name, required this.amount});
  final String name;
  final double amount;
}

class InstallmentsReportRow {
  InstallmentsReportRow({
    required this.totalCollected,
    required this.totalPending,
    required this.totalOverdue,
    required this.collectedCount,
    required this.pendingCount,
    required this.overdueCount,
  });
  final double totalCollected;
  final double totalPending;
  final double totalOverdue;
  final int collectedCount;
  final int pendingCount;
  final int overdueCount;
}

class CustomersReportRow {
  CustomersReportRow({
    required this.totalCustomers,
    required this.newThisMonth,
    required this.activeCustomers,
    required this.totalPurchases,
  });
  final int totalCustomers;
  final int newThisMonth;
  final int activeCustomers;
  final double totalPurchases;
}

class InventoryReportRow {
  InventoryReportRow({
    required this.totalValue,
    required this.available,
    required this.sold,
    required this.damaged,
    required this.lowStockCount,
  });
  final double totalValue;
  final int available;
  final int sold;
  final int damaged;
  final int lowStockCount;
}

class BestSellingProductRow {
  BestSellingProductRow({
    required this.productName,
    required this.code,
    required this.quantitySold,
    required this.totalRevenue,
  });
  final String productName;
  final String code;
  final int quantitySold;
  final double totalRevenue;
}

class TopProfitableProductRow {
  TopProfitableProductRow({
    required this.productName,
    required this.code,
    required this.quantitySold,
    required this.totalRevenue,
    required this.totalCost,
    required this.totalProfit,
    required this.profitMargin,
  });
  final String productName;
  final String code;
  final int quantitySold;
  final double totalRevenue;
  final double totalCost;
  final double totalProfit;
  final double profitMargin;
}

class DeadStockProductRow {
  DeadStockProductRow({
    required this.productId,
    required this.productName,
    required this.code,
    required this.currentStock,
    required this.costPrice,
    required this.sellingPrice,
    required this.totalValue,
    this.lastSaleDate,
    required this.daysInactive,
  });
  final int productId;
  final String productName;
  final String code;
  final int currentStock;
  final double costPrice;
  final double sellingPrice;
  final double totalValue;
  final DateTime? lastSaleDate;
  final int daysInactive;
}

class LowStockProductRow {
  LowStockProductRow({
    required this.productId,
    required this.productName,
    required this.code,
    required this.currentStock,
    required this.minStock,
    required this.costPrice,
    required this.sellingPrice,
  });
  final int productId;
  final String productName;
  final String code;
  final int currentStock;
  final int minStock;
  final double costPrice;
  final double sellingPrice;
}

class BestEmployeeRow {
  BestEmployeeRow({
    required this.employeeName,
    required this.salesCount,
    required this.totalSales,
  });
  final String employeeName;
  final int salesCount;
  final double totalSales;
}

class PeriodProfitRow {
  PeriodProfitRow({
    required this.label,
    required this.revenue,
    required this.expenses,
    required this.profit,
  });
  final String label;
  final double revenue;
  final double expenses;
  final double profit;
}

// ---- DAO ----

@DriftAccessor()
class ReportsDao extends DatabaseAccessor<AppDatabase> with _$ReportsDaoMixin {
  ReportsDao(super.db);

  int _sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;
  String _branch(String alias, int? branchId) =>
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

  // ---- Sales Report ----

  Future<SalesReportRow> salesReport({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
    String? type,
  }) async {
    final where = <String>["i.status = 'active' AND i.deleted_at IS NULL"];
    final vars = <Variable>[];
    if (dateFrom != null) {
      where.add('i.invoice_date >= ?');
      vars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      where.add('i.invoice_date < ?');
      vars.add(Variable.withInt(_sec(dateTo)));
    }
    if (type != null && type.isNotEmpty) {
      where.add('i.type = ?');
      vars.add(Variable.withString(type));
    }
    final branch = _branch('i', branchId);
    final returnBranch = _branch('inv', branchId);
    final returnDateClause = <String>[];
    final returnVars = <Variable>[];
    if (dateFrom != null) {
      returnDateClause.add('r.return_date >= ?');
      returnVars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      returnDateClause.add('r.return_date < ?');
      returnVars.add(Variable.withInt(_sec(dateTo)));
    }
    final returnDateFilter = returnDateClause.isEmpty
        ? ''
        : ' AND ${returnDateClause.join(' AND ')}';
    final returnAmount = await _scalar(
      "SELECT COALESCE(SUM(return_amount),0) AS v FROM ("
      "SELECT r.id AS id, COALESCE(SUM(it.total),0) AS return_amount "
      "FROM returns r "
      "JOIN invoices inv ON inv.id = r.invoice_id "
      "LEFT JOIN return_items ri ON ri.return_id = r.id "
      "LEFT JOIN invoice_items it ON ("
      "(ri.serial_id IS NOT NULL AND it.serial_id = ri.serial_id) "
      "OR (ri.serial_id IS NULL AND it.invoice_id = r.invoice_id AND it.product_id = ri.product_id)"
      ") "
      "WHERE r.status = 'approved'$returnDateFilter$returnBranch "
      "GROUP BY r.id"
      ") sub",
      returnVars,
    );
    final total = await _scalar(
      "SELECT COALESCE(SUM(total),0) AS v FROM invoices i "
      "WHERE ${where.join(' AND ')}$branch",
      vars,
    );
    final count = await _count(
      "SELECT COUNT(*) AS v FROM invoices i "
      "WHERE ${where.join(' AND ')}$branch",
      vars,
    );
    final cash = await _scalar(
      "SELECT COALESCE(SUM(total),0) AS v FROM invoices i "
      "WHERE ${where.join(' AND ')} AND i.type='cash'$branch",
      vars,
    );
    final installment = await _scalar(
      "SELECT COALESCE(SUM(total),0) AS v FROM invoices i "
      "WHERE ${where.join(' AND ')} AND i.type='installment'$branch",
      vars,
    );
    return SalesReportRow(
      totalSales: total,
      salesCount: count,
      cashSales: cash,
      installmentSales: installment,
      avgSale: count > 0 ? total / count : 0,
      returnAmount: returnAmount,
      netSales: total - returnAmount,
    );
  }

  // ---- Profit Report ----

  Future<ProfitReportRow> profitReport({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
  }) async {
    final dateClause = <String>[];
    final vars = <Variable>[];
    if (dateFrom != null) {
      dateClause.add('i.invoice_date >= ?');
      vars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      dateClause.add('i.invoice_date < ?');
      vars.add(Variable.withInt(_sec(dateTo)));
    }
    final dateFilter = dateClause.isEmpty
        ? ''
        : ' AND ${dateClause.join(' AND ')}';
    final branch = _branch('i', branchId);
    final returnBranch = _branch('inv', branchId);

    final returnDateClause = <String>[];
    final returnVars = <Variable>[];
    if (dateFrom != null) {
      returnDateClause.add('r.return_date >= ?');
      returnVars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      returnDateClause.add('r.return_date < ?');
      returnVars.add(Variable.withInt(_sec(dateTo)));
    }
    final returnDateFilter = returnDateClause.isEmpty
        ? ''
        : ' AND ${returnDateClause.join(' AND ')}';

    final revenue = await _scalar(
      "SELECT COALESCE(SUM(i.total),0) AS v FROM invoices i "
      "WHERE i.status='active' AND i.deleted_at IS NULL$dateFilter$branch",
      vars,
    );
    final returnAmount = await _scalar(
      "SELECT COALESCE(SUM(return_amount),0) AS v FROM ("
      "SELECT r.id AS id, COALESCE(SUM(it.total),0) AS return_amount "
      "FROM returns r "
      "JOIN invoices inv ON inv.id = r.invoice_id "
      "LEFT JOIN return_items ri ON ri.return_id = r.id "
      "LEFT JOIN invoice_items it ON ("
      "(ri.serial_id IS NOT NULL AND it.serial_id = ri.serial_id) "
      "OR (ri.serial_id IS NULL AND it.invoice_id = r.invoice_id AND it.product_id = ri.product_id)"
      ") "
      "WHERE r.status = 'approved'$returnDateFilter$returnBranch "
      "GROUP BY r.id"
      ") sub",
      returnVars,
    );
    // COGS = sum of purchase_price for sold serials in those invoices
    final cogs = await _scalar(
      "SELECT COALESCE(SUM(p.purchase_price),0) AS v "
      "FROM invoice_items it "
      "JOIN invoices i ON i.id=it.invoice_id "
      "JOIN products p ON p.id=it.product_id "
      "WHERE i.status='active' AND i.deleted_at IS NULL$dateFilter$branch",
      vars,
    );
    // خصم تكلفة المنتجات المرتجعة من COGS — الربح يُحسب بناءً على تكلفة الشراء وليس سعر البيع
    final returnCogs = await _scalar(
      "SELECT COALESCE(SUM(p.purchase_price),0) AS v "
      "FROM return_items ri "
      "JOIN returns r ON r.id = ri.return_id "
      "JOIN invoices inv ON inv.id = r.invoice_id "
      "JOIN products p ON p.id = ri.product_id "
      "WHERE r.status = 'approved'$returnDateFilter$returnBranch",
      returnVars,
    );
    final netCogs = cogs - returnCogs;
    // Expenses
    final expVars = <Variable>[];
    final expClause = <String>[];
    if (dateFrom != null) {
      expClause.add('e.date >= ?');
      expVars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      expClause.add('e.date < ?');
      expVars.add(Variable.withInt(_sec(dateTo)));
    }
    final expFilter = expClause.isEmpty
        ? ''
        : ' AND ${expClause.join(' AND ')}';
    final expBranch = _branch('e', branchId);
    final expenses = await _scalar(
      "SELECT COALESCE(SUM(amount),0) AS v FROM expenses e "
      "WHERE e.deleted_at IS NULL$expFilter$expBranch",
      expVars,
    );
    final netRevenue = revenue - returnAmount;
    // الربح الإجمالي = الإيراد الصافي - تكلفة البضاعة المباعة الصافية (بعد خصم المرتجعات)
    final gross = netRevenue - netCogs;
    return ProfitReportRow(
      revenue: netRevenue,
      cogs: netCogs,
      returnCogs: returnCogs,
      grossProfit: gross,
      expenses: expenses,
      netProfit: gross - expenses,
      returnAmount: returnAmount,
    );
  }

  // ---- Expenses Report ----

  Future<(double, List<CategoryExpenseRow>)> expensesReport({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
    int? categoryId,
  }) async {
    final where = <String>['e.deleted_at IS NULL'];
    final vars = <Variable>[];
    if (dateFrom != null) {
      where.add('e.date >= ?');
      vars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      where.add('e.date < ?');
      vars.add(Variable.withInt(_sec(dateTo)));
    }
    if (categoryId != null) {
      where.add('e.category_id = ?');
      vars.add(Variable.withInt(categoryId));
    }
    final branch = _branch('e', branchId);
    final total = await _scalar(
      "SELECT COALESCE(SUM(amount),0) AS v FROM expenses e "
      "WHERE ${where.join(' AND ')}$branch",
      vars,
    );
    final catRows = await customSelect(
      "SELECT COALESCE(cat.name,'Uncategorized') AS name, "
      "COALESCE(SUM(e.amount),0) AS amount "
      "FROM expenses e LEFT JOIN expense_categories cat ON cat.id=e.category_id "
      "WHERE ${where.join(' AND ')}$branch "
      "GROUP BY cat.name ORDER BY amount DESC",
      variables: vars,
    ).get();
    return (
      total,
      catRows
          .map(
            (r) => CategoryExpenseRow(
              name: r.read<String>('name'),
              amount: r.read<double>('amount'),
            ),
          )
          .toList(),
    );
  }

  // ---- Installments Report ----

  Future<InstallmentsReportRow> installmentsReport({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
  }) async {
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);

    // Collection date filter on payment_date
    final collectedWhere = <String>["status='paid'"];
    final collectedVars = <Variable>[];
    if (dateFrom != null) {
      collectedWhere.add('payment_date >= ?');
      collectedVars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      collectedWhere.add('payment_date < ?');
      collectedVars.add(Variable.withInt(_sec(dateTo)));
    }

    // Due & overdue date filter on due_date
    final dueWhere = <String>["status IN ('pending','late')"];
    final dueVars = <Variable>[];
    if (dateFrom != null) {
      dueWhere.add('due_date >= ?');
      dueVars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      dueWhere.add('due_date < ?');
      dueVars.add(Variable.withInt(_sec(dateTo)));
    }

    final collected = await _scalar(
      "SELECT COALESCE(SUM(paid_amount),0) AS v FROM installments WHERE ${collectedWhere.join(' AND ')}",
      collectedVars,
    );
    final collectedCount = await _count(
      "SELECT COUNT(*) AS v FROM installments WHERE ${collectedWhere.join(' AND ')}",
      collectedVars,
    );
    final pending = await _scalar(
      "SELECT COALESCE(SUM(amount - paid_amount),0) AS v "
      "FROM installments WHERE ${dueWhere.join(' AND ')} "
      "AND due_date >= ?",
      [...dueVars, Variable.withInt(_sec(todayStart))],
    );
    final pendingCount = await _count(
      "SELECT COUNT(*) AS v FROM installments "
      "WHERE ${dueWhere.join(' AND ')} AND due_date >= ?",
      [...dueVars, Variable.withInt(_sec(todayStart))],
    );
    final overdue = await _scalar(
      "SELECT COALESCE(SUM(amount - paid_amount),0) AS v "
      "FROM installments WHERE ${dueWhere.join(' AND ')} AND due_date < ?",
      [...dueVars, Variable.withInt(_sec(todayStart))],
    );
    final overdueCount = await _count(
      "SELECT COUNT(*) AS v FROM installments "
      "WHERE ${dueWhere.join(' AND ')} AND due_date < ?",
      [...dueVars, Variable.withInt(_sec(todayStart))],
    );
    return InstallmentsReportRow(
      totalCollected: collected,
      totalPending: pending,
      totalOverdue: overdue,
      collectedCount: collectedCount,
      pendingCount: pendingCount,
      overdueCount: overdueCount,
    );
  }

  // ---- Customers Report ----

  Future<CustomersReportRow> customersReport({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
  }) async {
    final branch = _branch('c', branchId);
    final total = await _count(
      "SELECT COUNT(*) AS v FROM customers c WHERE c.deleted_at IS NULL$branch",
      [],
    );
    final monthStart = DateTime(DateTime.now().year, DateTime.now().month, 1);
    final newCount = await _count(
      "SELECT COUNT(*) AS v FROM customers c "
      "WHERE c.deleted_at IS NULL AND c.registration_date >= ?$branch",
      [Variable.withInt(_sec(monthStart))],
    );
    final active = await _count(
      "SELECT COUNT(*) AS v FROM customers c "
      "WHERE c.deleted_at IS NULL AND c.status='active'$branch",
      [],
    );
    // تطبيق فلتر التاريخ على إجمالي مشتريات العملاء
    final purchaseWhere = <String>["i.status='active' AND i.deleted_at IS NULL"];
    final purchaseVars = <Variable>[];
    if (dateFrom != null) {
      purchaseWhere.add('i.invoice_date >= ?');
      purchaseVars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      purchaseWhere.add('i.invoice_date < ?');
      purchaseVars.add(Variable.withInt(_sec(dateTo)));
    }
    final purchases = await _scalar(
      "SELECT COALESCE(SUM(i.total),0) AS v FROM invoices i "
      "WHERE ${purchaseWhere.join(' AND ')}$branch",
      purchaseVars,
    );
    return CustomersReportRow(
      totalCustomers: total,
      newThisMonth: newCount,
      activeCustomers: active,
      totalPurchases: purchases,
    );
  }

  // ---- Inventory Report ----

  Future<InventoryReportRow> inventoryReport({int? branchId}) async {
    final branchSub = branchId == null ? '' : ' AND s.branch_id = $branchId';
    final totalValue = await _scalar(
      "SELECT COALESCE(SUM(p.purchase_price),0) AS v "
      "FROM product_serials s JOIN products p ON p.id=s.product_id "
      "WHERE s.status='available' AND s.deleted_at IS NULL$branchSub",
      [],
    );
    final available = await _count(
      "SELECT COUNT(*) AS v FROM product_serials s "
      "WHERE s.status='available' AND s.deleted_at IS NULL$branchSub",
      [],
    );
    final sold = await _count(
      "SELECT COUNT(*) AS v FROM product_serials s "
      "WHERE s.status='sold' AND s.deleted_at IS NULL$branchSub",
      [],
    );
    final damaged = await _count(
      "SELECT COUNT(*) AS v FROM product_serials s "
      "WHERE s.status IN ('damaged','lost') AND s.deleted_at IS NULL$branchSub",
      [],
    );
    final lowStock = await _count(
      "SELECT COUNT(*) AS v FROM products p WHERE p.deleted_at IS NULL "
      "AND (SELECT COUNT(*) FROM product_serials s WHERE s.product_id=p.id "
      "AND s.status='available' AND s.deleted_at IS NULL$branchSub) <= p.min_stock",
      [],
    );
    return InventoryReportRow(
      totalValue: totalValue,
      available: available,
      sold: sold,
      damaged: damaged,
      lowStockCount: lowStock,
    );
  }

  // ---- Best Selling Products ----

  Future<List<BestSellingProductRow>> bestSellingProducts({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
    int limit = 10,
  }) async {
    final where = <String>["i.status='active' AND i.deleted_at IS NULL"];
    final vars = <Variable>[];
    if (dateFrom != null) {
      where.add('i.invoice_date >= ?');
      vars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      where.add('i.invoice_date < ?');
      vars.add(Variable.withInt(_sec(dateTo)));
    }
    final branch = _branch('i', branchId);

    // بناء فلتر التاريخ والفرع لاستعلام المرتجعات
    final retWhere = <String>["r.status = 'approved'"];
    final retVars = <Variable>[];
    if (dateFrom != null) {
      retWhere.add('r.return_date >= ?');
      retVars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      retWhere.add('r.return_date < ?');
      retVars.add(Variable.withInt(_sec(dateTo)));
    }
    final retBranch = _branch('inv', branchId);
    final retFilter = retWhere.join(' AND ');

    // خصم الكميات والمبالغ المرتجعة (مرتجعات معتمدة فقط) من الأكثر مبيعاً
    final allVars = [...retVars, ...vars];
    final rows = await customSelect(
      "SELECT p.name AS pname, p.code AS pcode, "
      "COUNT(it.id) - COALESCE(ret.returned_qty, 0) AS qty, "
      "COALESCE(SUM(it.total),0) - COALESCE(ret.returned_amount, 0) AS revenue "
      "FROM invoice_items it "
      "JOIN invoices i ON i.id=it.invoice_id "
      "JOIN products p ON p.id=it.product_id "
      "LEFT JOIN ("
      "  SELECT ri.product_id AS pid, "
      "  COUNT(ri.id) AS returned_qty, "
      "  COALESCE(SUM(it2.total),0) AS returned_amount "
      "  FROM return_items ri "
      "  JOIN returns r ON r.id = ri.return_id "
      "  JOIN invoices inv ON inv.id = r.invoice_id "
      "  LEFT JOIN invoice_items it2 ON ("
      "    (ri.serial_id IS NOT NULL AND it2.serial_id = ri.serial_id) "
      "    OR (ri.serial_id IS NULL AND it2.invoice_id = r.invoice_id AND it2.product_id = ri.product_id)"
      "  ) "
      "  WHERE $retFilter$retBranch "
      "  GROUP BY ri.product_id"
      ") ret ON ret.pid = p.id "
      "WHERE ${where.join(' AND ')}$branch "
      "GROUP BY p.id ORDER BY revenue DESC LIMIT $limit",
      variables: allVars,
    ).get();
    return rows
        .map(
          (r) => BestSellingProductRow(
            productName: r.read<String>('pname'),
            code: r.read<String>('pcode'),
            quantitySold: r.read<int>('qty'),
            totalRevenue: r.read<double>('revenue'),
          ),
        )
        .toList();
  }

  // ---- Best Employees ----

  Future<List<BestEmployeeRow>> bestEmployees({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
    int limit = 10,
  }) async {
    final where = <String>["i.status='active' AND i.deleted_at IS NULL"];
    final vars = <Variable>[];
    if (dateFrom != null) {
      where.add('i.invoice_date >= ?');
      vars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      where.add('i.invoice_date < ?');
      vars.add(Variable.withInt(_sec(dateTo)));
    }
    final branch = _branch('i', branchId);

    // بناء فلتر التاريخ والفرع لاستعلام المرتجعات
    final retWhere = <String>["r.status = 'approved'"];
    final retVars = <Variable>[];
    if (dateFrom != null) {
      retWhere.add('r.return_date >= ?');
      retVars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      retWhere.add('r.return_date < ?');
      retVars.add(Variable.withInt(_sec(dateTo)));
    }
    final retBranch = _branch('inv', branchId);
    final retFilter = retWhere.join(' AND ');

    // خصم المرتجعات المعتمدة من إجمالي مبيعات كل موظف
    final allVars = [...retVars, ...vars];
    final rows = await customSelect(
      "SELECT COALESCE(u.full_name,'Unassigned') AS emp, "
      "COUNT(i.id) AS cnt, "
      "COALESCE(SUM(i.total),0) - COALESCE(ret.returned_total, 0) AS total "
      "FROM invoices i LEFT JOIN users u ON u.id=i.employee_id "
      "LEFT JOIN ("
      "  SELECT inv.employee_id AS eid, "
      "  COALESCE(SUM(it2.total),0) AS returned_total "
      "  FROM return_items ri "
      "  JOIN returns r ON r.id = ri.return_id "
      "  JOIN invoices inv ON inv.id = r.invoice_id "
      "  LEFT JOIN invoice_items it2 ON ("
      "    (ri.serial_id IS NOT NULL AND it2.serial_id = ri.serial_id) "
      "    OR (ri.serial_id IS NULL AND it2.invoice_id = r.invoice_id AND it2.product_id = ri.product_id)"
      "  ) "
      "  WHERE $retFilter$retBranch "
      "  GROUP BY inv.employee_id"
      ") ret ON ret.eid = u.id "
      "WHERE ${where.join(' AND ')}$branch "
      "GROUP BY u.id ORDER BY total DESC LIMIT $limit",
      variables: allVars,
    ).get();
    return rows
        .map(
          (r) => BestEmployeeRow(
            employeeName: r.read<String>('emp'),
            salesCount: r.read<int>('cnt'),
            totalSales: r.read<double>('total'),
          ),
        )
        .toList();
  }

  // ---- Profit by Period (daily) ----

  Future<List<PeriodProfitRow>> profitByPeriod({
    required DateTime dateFrom,
    required DateTime dateTo,
    int? branchId,
  }) async {
    final days = dateTo.difference(dateFrom).inDays;
    final result = <PeriodProfitRow>[];
    for (var i = 0; i <= days && i <= 30; i++) {
      final day = dateFrom.add(Duration(days: i));
      final dayStart = DateTime(day.year, day.month, day.day);
      final dayEnd = dayStart.add(const Duration(days: 1));
      final profit = await profitReport(
        dateFrom: dayStart,
        dateTo: dayEnd,
        branchId: branchId,
      );
      result.add(
        PeriodProfitRow(
          label: FormattersDate.date(dayStart),
          revenue: profit.revenue,
          expenses: profit.expenses,
          profit: profit.netProfit,
        ),
      );
    }
    return result;
  }

  // ---- Top Profitable Products ----

  Future<List<TopProfitableProductRow>> topProfitableProducts({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
    int limit = 10,
  }) async {
    final where = <String>["i.status = 'active' AND i.deleted_at IS NULL"];
    final vars = <Variable>[];
    if (dateFrom != null) {
      where.add('i.invoice_date >= ?');
      vars.add(Variable.withInt(_sec(dateFrom)));
    }
    if (dateTo != null) {
      where.add('i.invoice_date < ?');
      vars.add(Variable.withInt(_sec(dateTo)));
    }
    final branch = _branch('i', branchId);

    final rows = await customSelect(
      "SELECT p.name AS name, p.code AS code, "
      "SUM(it.quantity) AS qty, "
      "SUM(it.total) AS revenue, "
      "SUM(COALESCE(p.purchase_price, 0) * it.quantity) AS cost, "
      "(SUM(it.total) - SUM(COALESCE(p.purchase_price, 0) * it.quantity)) AS profit "
      "FROM invoice_items it "
      "JOIN invoices i ON i.id = it.invoice_id "
      "JOIN products p ON p.id = it.product_id "
      "WHERE ${where.join(' AND ')}$branch "
      "GROUP BY p.id "
      "HAVING profit > 0 "
      "ORDER BY profit DESC LIMIT $limit",
      variables: vars,
    ).get();

    return rows.map((r) {
      final revenue = (r.read<num>('revenue')).toDouble();
      final cost = (r.read<num>('cost')).toDouble();
      final profit = (r.read<num>('profit')).toDouble();
      final margin = revenue > 0 ? (profit / revenue) * 100 : 0.0;

      return TopProfitableProductRow(
        productName: r.read<String>('name'),
        code: r.read<String>('code'),
        quantitySold: (r.read<num>('qty')).toInt(),
        totalRevenue: revenue,
        totalCost: cost,
        totalProfit: profit,
        profitMargin: margin,
      );
    }).toList();
  }

  // ---- Low Stock Products Alert ----

  Future<List<LowStockProductRow>> lowStockProducts({int? branchId}) async {
    final branch = _branch('ps', branchId);
    final rows = await customSelect(
      "SELECT p.id, p.name, p.code, p.min_stock, p.purchase_price, p.cash_price, "
      "COUNT(ps.id) AS current_stock "
      "FROM products p "
      "LEFT JOIN product_serials ps ON ps.product_id = p.id AND ps.status = 'available' AND ps.deleted_at IS NULL$branch "
      "WHERE p.deleted_at IS NULL AND p.status = 'active' "
      "GROUP BY p.id "
      "HAVING current_stock <= p.min_stock "
      "ORDER BY current_stock ASC",
    ).get();

    return rows.map((r) {
      return LowStockProductRow(
        productId: r.read<int>('id'),
        productName: r.read<String>('name'),
        code: r.read<String>('code'),
        currentStock: (r.read<num>('current_stock')).toInt(),
        minStock: (r.read<num>('min_stock')).toInt(),
        costPrice: (r.read<num>('purchase_price')).toDouble(),
        sellingPrice: (r.read<num>('cash_price')).toDouble(),
      );
    }).toList();
  }

  // ---- Dead Stock (Stagnant Inventory) ----

  Future<List<DeadStockProductRow>> deadStockProducts({
    int daysThreshold = 60,
    int? branchId,
    int limit = 50,
  }) async {
    final branch = _branch('ps', branchId);
    final now = DateTime.now();

    final rows = await customSelect(
      "SELECT p.id, p.name, p.code, p.purchase_price, p.cash_price, p.created_at, "
      "COUNT(ps.id) AS current_stock, "
      "(SELECT MAX(i.invoice_date) FROM invoice_items ii JOIN invoices i ON i.id = ii.invoice_id WHERE ii.product_id = p.id AND i.status = 'active' AND i.deleted_at IS NULL) AS last_sale_date "
      "FROM products p "
      "JOIN product_serials ps ON ps.product_id = p.id AND ps.status = 'available' AND ps.deleted_at IS NULL$branch "
      "WHERE p.deleted_at IS NULL AND p.status = 'active' "
      "GROUP BY p.id "
      "HAVING current_stock > 0 "
      "LIMIT $limit",
    ).get();

    final result = <DeadStockProductRow>[];
    for (final r in rows) {
      final lastSaleSec = r.readNullable<int>('last_sale_date');
      final lastSaleDate = lastSaleSec != null
          ? DateTime.fromMillisecondsSinceEpoch(lastSaleSec * 1000)
          : null;

      final int daysInactive;
      if (lastSaleDate != null) {
        daysInactive = now.difference(lastSaleDate).inDays;
      } else {
        final createdSec = r.readNullable<int>('created_at');
        final createdDate = createdSec != null
            ? DateTime.fromMillisecondsSinceEpoch(createdSec * 1000)
            : null;
        daysInactive = createdDate != null
            ? now.difference(createdDate).inDays
            : 999;
      }

      if (daysInactive >= daysThreshold) {
        final stock = (r.read<num>('current_stock')).toInt();
        final cost = (r.read<num>('purchase_price')).toDouble();
        final selling = (r.read<num>('cash_price')).toDouble();

        result.add(
          DeadStockProductRow(
            productId: r.read<int>('id'),
            productName: r.read<String>('name'),
            code: r.read<String>('code'),
            currentStock: stock,
            costPrice: cost,
            sellingPrice: selling,
            totalValue: stock * cost,
            lastSaleDate: lastSaleDate,
            daysInactive: daysInactive,
          ),
        );
      }
    }

    result.sort((a, b) => b.daysInactive.compareTo(a.daysInactive));
    return result;
  }
}

// Helper to avoid importing Formatters in DAO
class FormattersDate {
  FormattersDate._();
  static String date(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }
}
