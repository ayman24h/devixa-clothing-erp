import 'package:drift/drift.dart';

import 'auth_tables.dart'; // Branches, Users
import 'printer_tables.dart'; // PrinterProfiles
import 'settings_tables.dart'; // PrintTemplates

/// إسناد الطباعة — يربط كل نوع مستند بقالب طباعة وطابعة فيزيائية.
///
/// العلاقة المطلوبة:  DocumentType  →  PrintTemplate  +  PrinterProfile
///
/// أنواع المستندات المدعومة حاليًا (documentType):
///   sales_invoice | installment_receipt | customer_statement | barcode_label
///
/// قابلية التوسّع المستقبلية (بدون كسر المخطط):
///   • branchId و userId قابلان للـ NULL. القيمة NULL تعني «الإسناد العام
///     الافتراضي» المستخدَم في النسخة الحالية.
///   • لاحقًا يمكن إضافة صفوف بـ branchId / userId غير فارغ لتجاوز الإسناد
///     العام لكل فرع أو لكل مستخدم، دون أي تعديل على المخطط.
///
/// يُفرَض تفرّد الإسناد العام عبر فهرس فريد جزئي يُنشأ في طبقة الهجرة:
///   CREATE UNIQUE INDEX uq_print_assignment_global
///     ON print_assignments(document_type)
///     WHERE branch_id IS NULL AND user_id IS NULL;
class PrintAssignments extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// نوع المستند — مفتاح ثابت snake_case.
  TextColumn get documentType => text().withLength(min: 1, max: 40)();

  /// قالب الطباعة المستخدَم (NULL ⇒ استخدم القالب الافتراضي للنوع).
  IntColumn get printTemplateId =>
      integer().nullable().references(PrintTemplates, #id)();

  /// الطابعة المستخدَمة (NULL ⇒ حلّ تلقائي حسب القدرة/الطابعة الافتراضية).
  IntColumn get printerProfileId =>
      integer().nullable().references(PrinterProfiles, #id)();

  // ---- نطاق مستقبلي (غير مُستخدم في النسخة الحالية؛ NULL = إسناد عام) ----
  IntColumn get branchId => integer().nullable().references(Branches, #id)();
  IntColumn get userId => integer().nullable().references(Users, #id)();

  /// عدد النسخ لكل أمر طباعة (>= 1).
  IntColumn get copies => integer().withDefault(const Constant(1))();

  /// الطباعة المباشرة دون معاينة.
  BoolColumn get autoPrint => boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
}
