import 'package:equatable/equatable.dart';

import 'supplier.dart';

/// Aggregated domain entity representing full profile information for a supplier.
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
