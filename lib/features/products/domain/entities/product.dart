import 'package:equatable/equatable.dart';

class Product extends Equatable {
  const Product({
    this.id,
    this.code = '',
    required this.name,
    this.categoryId,
    this.brandId,
    this.supplierId,
    this.purchasePrice = 0,
    this.cashPrice = 0,
    this.warrantyMonths = 0,
    this.minStock = 5,
    this.description,
    this.status = 'active',
  });

  final int? id;
  final String code;
  final String name;
  final int? categoryId;
  final int? brandId;
  final int? supplierId;
  final double purchasePrice;
  final double cashPrice;
  final int warrantyMonths;
  final int minStock;
  final String? description;
  final String status;

  @override
  List<Object?> get props => [id, code, name, cashPrice, supplierId];
}

class ProductListEntry extends Equatable {
  const ProductListEntry({
    required this.id,
    required this.code,
    required this.name,
    required this.categoryName,
    required this.brandName,
    this.supplierName,
    required this.purchasePrice,
    required this.cashPrice,
    required this.warrantyMonths,
    required this.minStock,
    required this.status,
    required this.available,
  });

  final int id;
  final String code;
  final String name;
  final String? categoryName;
  final String? brandName;
  final String? supplierName;
  final double purchasePrice;
  final double cashPrice;
  final int warrantyMonths;
  final int minStock;
  final String status;
  final int available;

  bool get isLowStock => available <= minStock;

  @override
  List<Object?> get props => [id, code, available];
}

class Lookup extends Equatable {
  const Lookup(this.id, this.code, this.name);
  final int id;
  final String code;
  final String name;
  @override
  List<Object?> get props => [id];
}
