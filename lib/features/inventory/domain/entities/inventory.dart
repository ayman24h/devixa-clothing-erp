import 'package:equatable/equatable.dart';

class StockOverview extends Equatable {
  const StockOverview({
    required this.productId,
    required this.code,
    required this.name,
    required this.minStock,
    required this.available,
    required this.reserved,
    required this.sold,
    required this.damaged,
    required this.total,
    required this.inventoryValue,
  });
  final int productId;
  final String code;
  final String name;
  final int minStock;
  final int available;
  final int reserved;
  final int sold;
  final int damaged;
  final int total;
  final double inventoryValue;

  bool get isLow => available <= minStock;

  @override
  List<Object?> get props => [productId, available];
}

class MovementEntry extends Equatable {
  const MovementEntry({
    required this.id,
    required this.date,
    required this.type,
    required this.quantity,
    required this.productName,
    required this.serialNumber,
    required this.employee,
    required this.reason,
  });
  final int id;
  final DateTime date;
  final String type;
  final int quantity;
  final String productName;
  final String? serialNumber;
  final String employee;
  final String? reason;
  @override
  List<Object?> get props => [id];
}
