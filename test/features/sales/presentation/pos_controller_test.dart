import 'package:devixa_erp_system/features/sales/domain/entities/cart_line.dart';
import 'package:devixa_erp_system/features/sales/presentation/providers/sales_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PosState discount & minimum price calculation', () {
    const line1 = CartLine(
      serialId: 1,
      serialNumber: 'SN001',
      productId: 10,
      productName: 'Item 1',
      cashPrice: 200,
      purchasePrice: 100,
      warrantyMonths: 12,
    );

    const line2 = CartLine(
      serialId: 2,
      serialNumber: 'SN002',
      productId: 20,
      productName: 'Item 2',
      cashPrice: 300,
      purchasePrice: 150,
      warrantyMonths: 6,
    );

    test('calculates totalPurchasePrice and minSellingPrice with 10% margin', () {
      const state = PosState(lines: [line1, line2]);

      expect(state.subtotal, 500);
      // Total purchase price = 100 + 150 = 250
      expect(state.totalPurchasePrice, 250);
      // Min selling price = 250 * 1.10 = 275
      expect(state.minSellingPrice, 275);
      // Max allowed discount = 500 - 275 = 225
      expect(state.maxAllowedDiscount, 225);
      expect(state.isDiscountExceeded, false);
    });

    test('detects when discount exceeds maximum allowed limit (below purchase + 10%)', () {
      const validDiscountState = PosState(
        lines: [line1, line2],
        discount: 220,
      );
      expect(validDiscountState.total, 280);
      expect(validDiscountState.isDiscountExceeded, false);

      const exactLimitState = PosState(
        lines: [line1, line2],
        discount: 225,
      );
      expect(exactLimitState.total, 275);
      expect(exactLimitState.isDiscountExceeded, false);

      const exceededDiscountState = PosState(
        lines: [line1, line2],
        discount: 230,
      );
      expect(exceededDiscountState.total, 270);
      expect(exceededDiscountState.isDiscountExceeded, true);
    });

    test('handles empty cart with zero minSellingPrice and no discount violation', () {
      const emptyState = PosState(lines: [], discount: 10);
      expect(emptyState.totalPurchasePrice, 0);
      expect(emptyState.minSellingPrice, 0);
      expect(emptyState.maxAllowedDiscount, 0);
      expect(emptyState.isDiscountExceeded, false);
    });
  });
}
