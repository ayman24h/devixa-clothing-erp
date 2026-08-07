import 'package:equatable/equatable.dart';

export 'purchase_history_entry.dart';
export 'supplied_product_entry.dart';
export 'supplier_list_entry.dart';
export 'supplier_profile.dart';

/// Supplier domain entity (Clean Architecture Domain Layer).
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

