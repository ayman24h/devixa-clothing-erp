import '../../database/app_database.dart';

/// محرّك الإشعارات و التذكيرات (أقساط مستحقة، مخزون منخفض، ضمان...).
class NotificationService {
  NotificationService(this._db);
  // ignore: unused_field
  final AppDatabase _db;

  /// يفحص الأقساط المستحقة اليوم/المتأخرة و يولّد الإشعارات.
  Future<void> generateInstallmentReminders() async {
    // TODO(Phase16): قراءة الأقساط المستحقة و إنشاء سجلات إشعارات.
  }

  /// يفحص الأصناف منخفضة المخزون.
  Future<void> generateLowStockAlerts() async {
    // TODO(Phase16): فحص المخزون مقابل الحد الأدنى.
  }
}
