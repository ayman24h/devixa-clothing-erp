import 'package:equatable/equatable.dart';

/// DTO representing a list entry row for a supplier.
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
