/// خدمة قارئ الباركود (أجهزة USB Keyboard-Wedge على الويندوز).
///
/// قارئات الباركود المكتبية تعمل كلوحة مفاتيح، لذا يتم التقاط
/// الإدخال السريع المنتهي بـ Enter من حقل البحث.
class ScannerService {
  /// يحدد ما إذا كان الإدخال ناتجاً عن قارئ (سرعة عالية بين الأحرف).
  bool isLikelyScan(Duration betweenKeystrokes) {
    return betweenKeystrokes.inMilliseconds < 30;
  }
}
