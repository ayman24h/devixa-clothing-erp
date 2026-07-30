import 'package:equatable/equatable.dart';

/// عنصر قسط مستحق أو متأخر.
class DueInstallment extends Equatable {
  const DueInstallment({
    required this.installmentId,
    required this.contractId,
    required this.customerId,
    required this.customerName,
    required this.customerCode,
    required this.phone,
    required this.remainingAmount,
    required this.dueDate,
    this.daysLate = 0,
  });

  final int installmentId;
  final int contractId;
  final int customerId;
  final String customerName;
  final String customerCode;
  final String phone;
  final double remainingAmount;
  final DateTime dueDate;
  final int daysLate;

  @override
  List<Object?> get props => [installmentId, customerId, dueDate];
}

/// منتج منخفض المخزون.
class LowStockItem extends Equatable {
  const LowStockItem({
    required this.productId,
    required this.name,
    required this.code,
    required this.available,
    required this.minimum,
  });

  final int productId;
  final String name;
  final String code;
  final int available;
  final int minimum;

  @override
  List<Object?> get props => [productId];
}

/// فاتورة حديثة.
class RecentSale extends Equatable {
  const RecentSale({
    required this.invoiceNumber,
    required this.customerName,
    required this.total,
    required this.type,
    required this.date,
  });

  final String invoiceNumber;
  final String customerName;
  final double total;
  final String type; // cash | installment
  final DateTime date;

  @override
  List<Object?> get props => [invoiceNumber];
}

/// نقطة بيانات لرسم المبيعات.
class SalesPoint extends Equatable {
  const SalesPoint(this.date, this.value);
  final DateTime date;
  final double value;
  @override
  List<Object?> get props => [date, value];
}

/// تفصيل التحصيل (للرسم الدائري).
class CollectionBreakdown extends Equatable {
  const CollectionBreakdown({
    required this.collected,
    required this.pending,
    required this.overdue,
  });
  final double collected;
  final double pending;
  final double overdue;

  double get total => collected + pending + overdue;

  @override
  List<Object?> get props => [collected, pending, overdue];
}

/// الإحصائيات الرئيسية للوحة التحكم.
class DashboardStats extends Equatable {
  const DashboardStats({
    required this.todaySales,
    required this.todayCollected,
    required this.todayReturnsCount,
    required this.todayReturnsAmount,
    required this.dueTodayCount,
    required this.dueTodayAmount,
    required this.overdueCount,
    required this.overdueAmount,
    required this.customerCount,
    required this.productCount,
    required this.inventoryValue,
    required this.monthlyExpenses,
    required this.unreadNotifications,
  });

  final double todaySales;
  final double todayCollected;
  final int todayReturnsCount;
  final double todayReturnsAmount;
  final int dueTodayCount;
  final double dueTodayAmount;
  final int overdueCount;
  final double overdueAmount;
  final int customerCount;
  final int productCount;
  final double inventoryValue;
  final double monthlyExpenses;
  final int unreadNotifications;

  @override
  List<Object?> get props => [
    todaySales,
    todayCollected,
    todayReturnsCount,
    todayReturnsAmount,
    dueTodayCount,
    overdueCount,
    customerCount,
    productCount,
  ];
}

/// حزمة بيانات لوحة التحكم الكاملة.
class DashboardData extends Equatable {
  const DashboardData({
    required this.stats,
    required this.todayInstallments,
    required this.overdueInstallments,
    required this.lowStock,
    required this.recentSales,
    required this.salesTrend,
    required this.collection,
  });

  final DashboardStats stats;
  final List<DueInstallment> todayInstallments;
  final List<DueInstallment> overdueInstallments;
  final List<LowStockItem> lowStock;
  final List<RecentSale> recentSales;
  final List<SalesPoint> salesTrend;
  final CollectionBreakdown collection;

  @override
  List<Object?> get props => [stats, salesTrend, collection];
}
