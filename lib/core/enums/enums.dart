/// تعدادات الحالات في النظام (حسب وثيقة المصطلحات).

/// حالة السيريال (أهم تعداد في النظام).
enum SerialStatus {
  available, // متاح
  reserved, // محجوز
  sold, // مباع
  returned, // مرتجع
  damaged, // تالف
  lost, // مفقود
}

/// نوع الفاتورة.
enum InvoiceType {
  cash, // كاش
  installment, // تقسيط
}

/// حالة الفاتورة.
enum InvoiceStatus {
  active, // نشطة
  cancelled, // ملغاة
  returned, // مرتجعة
}

/// حالة القسط.
enum InstallmentStatus {
  pending, // قيد الاستحقاق
  paid, // مدفوع
  late, // متأخر
  cancelled, // ملغي
}

/// حالة عقد التقسيط.
enum ContractStatus {
  active, // نشط
  completed, // مكتمل
  defaulted, // متعثر
  cancelled, // ملغي
}

/// أنواع حركة المخزون.
enum StockMovementType {
  purchase, // شراء
  sale, // بيع
  returned, // مرتجع
  transfer, // تحويل
  adjustment, // تسوية
  damage, // تلف
  loss, // فقد
}

/// أنواع الحركة النقدية.
enum CashTransactionType {
  income, // إيراد
  expense, // مصروف
  installment, // قسط
  refund, // استرداد
}

/// حالة المستخدم / السجلات العامة.
enum RecordStatus {
  active, // نشط
  inactive, // غير نشط
}

/// أولوية الإشعار.
enum NotificationPriority { low, normal, high, critical }

extension EnumName on Enum {
  String get value => name;
}
