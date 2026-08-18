import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_initializer.dart';
import '../../../../database/app_database.dart';
import '../../data/repository_impl/sales_repository_impl.dart';
import '../../domain/entities/sale.dart';
import '../../domain/repositories/sales_repository.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepositoryImpl(sl<AppDatabase>());
});

/// حالة نقطة البيع.
class PosState {
  const PosState({
    this.lines = const [],
    this.customerId,
    this.customerName,
    this.isInstallment = false,
    this.discount = 0,
    this.downPayment = 0,
    this.installmentCount = 1,
    this.installmentPercentage = 0,
  });

  final List<CartLine> lines;
  final int? customerId;
  final String? customerName;
  final bool isInstallment;
  final double discount;
  final double downPayment;
  final int installmentCount;
  final double installmentPercentage;

  double get subtotal =>
      lines.fold(0, (a, b) => a + b.priceFor(isInstallment, installmentPercentage));
  double get total {
    final t = subtotal - discount;
    return t < 0 ? 0 : t;
  }

  /// إجمالي سعر الشراء لكافة الأصناف في السلة
  double get totalPurchasePrice =>
      lines.fold(0.0, (a, b) => a + b.purchasePrice);

  /// الحد الأدنى لسعر البيع بعد الخصم (سعر الشراء + 10% هامش ربح كحد أدنى)
  double get minSellingPrice =>
      totalPurchasePrice > 0 ? (totalPurchasePrice * 1.10) : 0.0;

  /// أقصى خصم مسموح به بحيث لا يقل إجمالي البيع عن الحد الأدنى
  double get maxAllowedDiscount =>
      (subtotal - minSellingPrice).clamp(0.0, subtotal);

  /// هل الخصم المدخل يتجاوز الحد المسموح به؟
  bool get isDiscountExceeded =>
      totalPurchasePrice > 0 && discount > (maxAllowedDiscount + 0.001);

  double get remaining => isInstallment ? (total - downPayment) : 0;
  double get monthly =>
      isInstallment && installmentCount > 0 ? remaining / installmentCount : 0;

  PosState copyWith({
    List<CartLine>? lines,
    int? customerId,
    String? customerName,
    bool? isInstallment,
    double? discount,
    double? downPayment,
    int? installmentCount,
    double? installmentPercentage,
    bool clearCustomer = false,
  }) {
    return PosState(
      lines: lines ?? this.lines,
      customerId: clearCustomer ? null : (customerId ?? this.customerId),
      customerName: clearCustomer ? null : (customerName ?? this.customerName),
      isInstallment: isInstallment ?? this.isInstallment,
      discount: discount ?? this.discount,
      downPayment: downPayment ?? this.downPayment,
      installmentCount: installmentCount ?? this.installmentCount,
      installmentPercentage: installmentPercentage ?? this.installmentPercentage,
    );
  }
}

class PosController extends Notifier<PosState> {
  @override
  PosState build() => const PosState();

  bool addLine(CartLine line) {
    if (state.lines.any((l) => l.serialId == line.serialId)) return false;
    state = state.copyWith(lines: [...state.lines, line]);
    return true;
  }

  void removeLine(int serialId) {
    state = state.copyWith(
        lines: state.lines.where((l) => l.serialId != serialId).toList());
  }

  void setCustomer(int? id, String? name) =>
      state = state.copyWith(customerId: id, customerName: name);

  void setInstallment(bool v) => state = state.copyWith(isInstallment: v);
  void setDiscount(double v) => state = state.copyWith(discount: v);
  void setDownPayment(double v) => state = state.copyWith(downPayment: v);
  void setInstallmentCount(int v) =>
      state = state.copyWith(installmentCount: v < 1 ? 1 : v);
  void setInstallmentPercentage(double v) =>
      state = state.copyWith(installmentPercentage: v);

  void clear() => state = const PosState();
}

final posControllerProvider =
    NotifierProvider<PosController, PosState>(PosController.new);
