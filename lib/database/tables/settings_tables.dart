import 'package:drift/drift.dart';

/// قوالب الطباعة — كل صف يمثل قالب طباعة قابل للاستخدام.
///
/// يحدد كل قالب نوع المستند (فاتورة، إيصال، باركود، QR، كشف حساب)
/// وحجم الورق والمفتاح البرمجي المرتبط بفئة القالب في طبقة الطباعة.
///
/// العلاقة: PrintTemplates 1 ------ * BarcodeTemplates
class PrintTemplates extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get templateKey => text().withLength(min: 1, max: 60)();
  // invoice | receipt | installment_receipt | barcode_label | qr_label | statement
  TextColumn get documentType => text().withLength(min: 1, max: 40)();
  // a4 | a5 | receipt_80 | receipt_58 | label_50x40 | custom
  TextColumn get paperSize => text().withDefault(const Constant('receipt_80'))();
  RealColumn get customWidth => real().nullable()();
  RealColumn get customHeight => real().nullable()();
  RealColumn get margin => real().withDefault(const Constant(3.0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  TextColumn get settings => text().nullable()();
  IntColumn get createdBy => integer().nullable()();
  IntColumn get updatedBy => integer().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {templateKey},
      ];
}

/// قوالب ملصقات الباركود — كل صف يمثل تكوين ملصق باركود محدد.
///
/// مرتبط بجدول PrintTemplates بعلاقة واحد-إلى-متعدد.
class BarcodeTemplates extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get printTemplateId =>
      integer().references(PrintTemplates, #id)();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  RealColumn get width => real()();
  RealColumn get height => real()();
  // code128 | ean13 | qr | code39
  TextColumn get barcodeType =>
      text().withDefault(const Constant('code128'))();
  IntColumn get fontSize => integer().withDefault(const Constant(7))();
  RealColumn get margin => real().withDefault(const Constant(1.5))();
  BoolColumn get showProductName =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get showBarcodeNumber =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get showPrice =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get isActive =>
      boolean().withDefault(const Constant(true))();
  IntColumn get createdBy => integer().nullable()();
  IntColumn get updatedBy => integer().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
}
