import 'package:equatable/equatable.dart';

class SalesReportData extends Equatable {
  const SalesReportData({
    required this.totalSales,
    required this.salesCount,
    required this.avgSale,
    required this.cashSales,
    required this.installmentSales,
    required this.returnAmount,
    required this.netSales,
  });
  final double totalSales;
  final int salesCount;
  final double avgSale;
  final double cashSales;
  final double installmentSales;
  final double returnAmount;
  final double netSales;

  @override
  List<Object?> get props => [totalSales, salesCount];
}

class ProfitReportData extends Equatable {
  const ProfitReportData({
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
  final double returnCogs; // Cost of returned products - deducted from COGS
  final double grossProfit;
  final double expenses;
  final double netProfit;
  final double returnAmount;

  double get profitMargin => revenue > 0 ? (netProfit / revenue) * 100 : 0;

  @override
  List<Object?> get props => [revenue, netProfit, returnCogs];
}

class CategoryExpenseData extends Equatable {
  const CategoryExpenseData({required this.categoryName, required this.amount});
  final String categoryName;
  final double amount;

  @override
  List<Object?> get props => [categoryName, amount];
}

class ExpensesReportData extends Equatable {
  const ExpensesReportData({
    required this.totalExpenses,
    required this.byCategory,
  });
  final double totalExpenses;
  final List<CategoryExpenseData> byCategory;

  @override
  List<Object?> get props => [totalExpenses, byCategory];
}

class InstallmentsReportData extends Equatable {
  const InstallmentsReportData({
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

  @override
  List<Object?> get props => [totalCollected, totalPending, totalOverdue];
}

class CustomersReportData extends Equatable {
  const CustomersReportData({
    required this.totalCustomers,
    required this.newThisMonth,
    required this.activeCustomers,
    required this.totalPurchases,
  });
  final int totalCustomers;
  final int newThisMonth;
  final int activeCustomers;
  final double totalPurchases;

  @override
  List<Object?> get props => [totalCustomers, totalPurchases];
}

class InventoryReportData extends Equatable {
  const InventoryReportData({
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

  @override
  List<Object?> get props => [totalValue, available];
}

class BestSellingProductData extends Equatable {
  const BestSellingProductData({
    required this.productName,
    required this.code,
    required this.quantitySold,
    required this.totalRevenue,
  });
  final String productName;
  final String code;
  final int quantitySold;
  final double totalRevenue;

  @override
  List<Object?> get props => [productName, totalRevenue];
}

class BestEmployeeData extends Equatable {
  const BestEmployeeData({
    required this.employeeName,
    required this.salesCount,
    required this.totalSales,
  });
  final String employeeName;
  final int salesCount;
  final double totalSales;

  @override
  List<Object?> get props => [employeeName, totalSales];
}

class PeriodProfitData extends Equatable {
  const PeriodProfitData({
    required this.label,
    required this.revenue,
    required this.expenses,
    required this.profit,
  });
  final String label;
  final double revenue;
  final double expenses;
  final double profit;

  @override
  List<Object?> get props => [label, profit];
}

/// فلتر التقارير.
class ReportsFilter extends Equatable {
  const ReportsFilter({
    this.dateFrom,
    this.dateTo,
    this.branchId,
    this.type,
    this.categoryId,
  });
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final int? branchId;
  final String? type;
  final int? categoryId;

  ReportsFilter copyWith({
    DateTime? dateFrom,
    DateTime? dateTo,
    int? branchId,
    String? type,
    int? categoryId,
    bool clearDateFrom = false,
    bool clearDateTo = false,
    bool clearType = false,
    bool clearCategory = false,
  }) {
    return ReportsFilter(
      dateFrom: clearDateFrom ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDateTo ? null : (dateTo ?? this.dateTo),
      branchId: branchId ?? this.branchId,
      type: clearType ? null : (type ?? this.type),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    );
  }

  @override
  List<Object?> get props => [dateFrom, dateTo, branchId, type, categoryId];
}
