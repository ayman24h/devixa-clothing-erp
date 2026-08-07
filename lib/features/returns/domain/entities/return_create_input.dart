import 'package:equatable/equatable.dart';

import 'return_selected_item.dart';

/// Domain DTO containing payload data for submitting a new sales return request.
class ReturnCreateInput extends Equatable {
  const ReturnCreateInput({
    required this.invoiceId,
    this.customerId,
    this.employeeId,
    this.reason,
    required this.selectedItems,
  });

  final int invoiceId;
  final int? customerId;
  final int? employeeId;
  final String? reason;
  final List<ReturnSelectedItem> selectedItems;

  @override
  List<Object?> get props => [invoiceId, selectedItems];
}
