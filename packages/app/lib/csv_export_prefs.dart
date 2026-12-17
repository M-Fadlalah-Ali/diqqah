// ن-91 (م10): فاصل ملفات CSV المختار — تفضيل جهاز عرضي بلا ترحيلة
// ولا قاعدة: الفاصلة (RFC 4180) افتراضاً كعقد الملفات القائمة، أو
// المنقوطة العربية («؛») عين فاصل الاستيراد المقبول (importSeparator
// Semicolon بكشف الدفتر الكاشف د-5) فالكتابة والقراءة بلسان واحد —
// ملف كتبه المستخدم بمنقوطة يقرأه محرك الاستيراد بالمنقوطة ذاتها.
//
// النمط: hijri_display.dart حرفاً — ValueNotifier يقرأه مسار المشاركة
// لحظة بناء الملف (لا نسخة بكل شاشة)، والقراءة عند الإقلاع، والغائب
// والفاسد يعيدان الافتراضي ولا يكسران الإقلاع أبداً (حرس D-197: فشل
// المخزن ذاته لا يرمي أبداً) — والمستورد القائم (kCsvExportSeparators
// بالمجال) هو المصدر الواحد للقائمة المسموحة فلا قيمة حرة تدخل ملفاً.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show csvExportSeparatorComma, kCsvExportSeparators;

const String _kCsvSeparatorKey = 'csv_export_separator';

/// الفاصل الفعال — يقرؤه مسار المشاركة لحظة بناء الملف.
final ValueNotifier<String> csvExportSeparator =
    ValueNotifier<String>(csvExportSeparatorComma);

/// قراءة الخيار المخزن عند الإقلاع — نمط loadHijriDisplayPref (D-104):
/// الغائب والفاسد يعيد الافتراضي (الفاصلة) بلا كسر، وكل قيمة خارج
/// القائمة المسموحة تُهمل صامتة إلى الافتراضي فلا فاصل حر أبداً.
Future<void> loadCsvExportSeparatorPref() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_kCsvSeparatorKey);
    if (stored != null && kCsvExportSeparators.contains(stored)) {
      csvExportSeparator.value = stored;
    }
  } catch (_) {
    // الافتراضي باقٍ — بلا كسر.
  }
}

/// حفظ الخيار — القيمة الجارية لحظياً والمخزن فوراً، وما خرج عن
/// القائمة المسموحة يُهمل (حارس المصدر الواحد) بلا كتابة فاسدة.
Future<void> setCsvExportSeparator(String separator) async {
  if (!kCsvExportSeparators.contains(separator)) return;
  csvExportSeparator.value = separator;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCsvSeparatorKey, separator);
  } catch (_) {
    // القيمة الجارية قائمة — فشل المخزن لا يوقف العرض.
  }
}
