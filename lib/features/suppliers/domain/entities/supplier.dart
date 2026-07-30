import 'package:equatable/equatable.dart';

/// كيان المورد (طبقة Domain).
class Supplier extends Equatable {
  const Supplier({
    this.id,
    this.code = '',
    required this.name,
    this.phone,
    this.address,
    this.notes,
    this.status = 'active',
    this.branchId,
  });

  final int? id;
  final String code;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  final String status;
  final int? branchId;

  @override
  List<Object?> get props => [id, code, name, phone, status];
}

/// عنصر قائمة الموردين.
class SupplierListEntry extends Equatable {
  const SupplierListEntry({
    required this.id,
    required this.code,
    required this.name,
    required this.phone,
    required this.address,
    required this.notes,
    required this.status,
    required this.createdAt,
  });

  final int id;
  final String code;
  final String name;
  final String? phone;
  final String? address;
  final String? notes;
  final String status;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, code, status];
}

/// منتج مورد.
class SuppliedProductEntry extends Equatable {
  const SuppliedProductEntry({
    required this.productId,
    required this.code,
    required this.name,
    required this.available,
    required this.total,
  });

  final int productId;
  final String code;
  final String name;
  final int available;
  final int total;

  @override
  List<Object?> get props => [productId];
}

/// سجل شراء.
class PurchaseHistoryEntry extends Equatable {
  const PurchaseHistoryEntry({
    required this.id,
    required this.date,
    required this.productName,
    required this.productCode,
    required this.serialNumber,
    required this.quantity,
    required this.reason,
    required this.reference,
  });

  final int id;
  final DateTime date;
  final String productName;
  final String productCode;
  final String? serialNumber;
  final int quantity;
  final String? reason;
  final String? reference;

  @override
  List<Object?> get props => [id];
}

/// ملف المورد الكامل.
class SupplierProfile extends Equatable {
  const SupplierProfile({
    required this.supplier,
    required this.suppliedProducts,
    required this.purchaseHistory,
  });

  final Supplier supplier;
  final List<SuppliedProductEntry> suppliedProducts;
  final List<PurchaseHistoryEntry> purchaseHistory;

  @override
  List<Object?> get props => [supplier];
}
