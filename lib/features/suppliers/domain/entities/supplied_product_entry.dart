import 'package:equatable/equatable.dart';

/// Domain entity representing a product supplied by a supplier.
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
