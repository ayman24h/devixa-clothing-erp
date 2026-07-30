import 'package:equatable/equatable.dart';

class SerialEntry extends Equatable {
  const SerialEntry({
    required this.id,
    required this.serialNumber,
    required this.barcode,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.status,
    required this.purchaseDate,
    required this.warrantyExpiration,
  });

  final int id;
  final String serialNumber;
  final String barcode;
  final int productId;
  final String productName;
  final String productCode;
  final String status;
  final DateTime? purchaseDate;
  final DateTime? warrantyExpiration;

  @override
  List<Object?> get props => [id, serialNumber, status];
}
