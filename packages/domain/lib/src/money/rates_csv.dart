/// استيراد أسعار العملات من CSV (س444 — تحسين معتمد من جلسة الإجابات
/// التسعة): ملف (تاريخ، سعر) لعملة مختارة — بناء نقي حصراً (F-010):
/// التحليل هنا والتطبيق بالتخزين.
///
/// عرف الاستيراد القائم حرفاً: الصف كله أو لا شيء، وتقرير مرفوضات
/// يسمّي الصف وسببه — والسعر بلسان الإنسان (15000 لا 15000000 —
/// عين س418) موجب، والتاريخ ISO صالح، واليوم لا يتكرر في الملف —
/// وتكراره في الدفتر يرفضه التخزين (لا تعديل لسعر محفوظ F-121).
library;

import '../common/dates.dart' show isValidIsoDate;
import 'money.dart' show fxRateScale;
import 'currencies.dart' show fxRateMinorDigits;

/// صف سليم من ملف الأسعار — التاريخ وسعره المكبَّر (×10⁶).
class ExchangeRateCsvRow {
  final String date;
  final int rateToBase;

  const ExchangeRateCsvRow({required this.date, required this.rateToBase});
}

/// مرفوض مسمّى: رقم الصف (1-محسوب من أول سطر بيانات) وسببه.
class ExchangeRateCsvReject {
  final int rowNumber;
  final String reason;

  const ExchangeRateCsvReject({required this.rowNumber, required this.reason});
}

/// حصيلة التحليل: الصفوف السليمة والمرفوضات معاً — والمستدعي يقرر.
class ExchangeRatesCsvParse {
  final List<ExchangeRateCsvRow> rows;
  final List<ExchangeRateCsvReject> rejects;

  const ExchangeRatesCsvParse({required this.rows, required this.rejects});
}

/// تحليل نص ملف أسعار: كل سطر صفٌّ بعموديه (التاريخ والسعر) بالفاصل
/// المختار — والفارغ يُتجاوز — والعنوان (إن وجد) يُرفض صادقاً لا
/// يُسكت عنه (سبب مسمّى) فلا ابتلاع صامت لسطر.
ExchangeRatesCsvParse parseExchangeRatesCsv(
  String content, {
  String separator = ',',
}) {
  final rows = <ExchangeRateCsvRow>[];
  final rejects = <ExchangeRateCsvReject>[];
  final seenDates = <String>{};
  // BOM أول الملف (F-166 — ملفات Excel) يُتجاوز لا يفسد أول تاريخ.
  final lines = content
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .split('\n');
  var rowNumber = 0;
  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    rowNumber++;
    final fields = line.split(separator);
    if (fields.length != 2 || fields.any((f) => f.trim().isEmpty)) {
      rejects.add(ExchangeRateCsvReject(
          rowNumber: rowNumber,
          reason: 'الصف $rowNumber: عمودان يتطلبان — التاريخ والسعر'));
      continue;
    }
    final date = fields[0].trim();
    final rateText = fields[1].trim();
    if (!isValidIsoDate(date)) {
      rejects.add(ExchangeRateCsvReject(
          rowNumber: rowNumber,
          reason: 'الصف $rowNumber: التاريخ «$date» ليس بصيغة YYYY-MM-DD'));
      continue;
    }
    // السعر بلسان الإنسان (15000 أو 15000.5) — عين س418: بلا فواصل
    // ألوف وبلا مكبَّر.
    final rate = _parseHumanFx(rateText);
    if (rate == null || rate <= 0) {
      rejects.add(ExchangeRateCsvReject(
          rowNumber: rowNumber,
          reason: 'الصف $rowNumber: السعر «$rateText» ليس رقماً موجباً '
              'بلسان الإنسان — بلا فواصل (15000 لا 15000000)'));
      continue;
    }
    if (seenDates.contains(date)) {
      rejects.add(ExchangeRateCsvReject(
          rowNumber: rowNumber,
          reason: 'الصف $rowNumber: التاريخ $date مكرر في الملف ذاته'));
      continue;
    }
    seenDates.add(date);
    rows.add(ExchangeRateCsvRow(date: date, rateToBase: rate));
  }
  return ExchangeRatesCsvParse(rows: rows, rejects: rejects);
}

/// تحليل سعر بشري عشري إلى مكبَّر ×10⁶ — أو null إن لم يكن رقماً
/// سليماً موجباً (بلا فواصل ألوف: الفاصلة العشرية نقطة).
int? _parseHumanFx(String text) {
  final t = text.trim();
  if (t.isEmpty) return null;
  if (t.contains(',')) return null;
  final dot = t.indexOf('.');
  final whole = dot == -1 ? t : t.substring(0, dot);
  final frac = dot == -1 ? '' : t.substring(dot + 1);
  if (whole.isEmpty && frac.isEmpty) return null;
  if (whole.isNotEmpty && int.tryParse(whole) == null) return null;
  if (frac.isNotEmpty && (frac.length > 6 || int.tryParse(frac) == null)) {
    return null;
  }
  final padded = frac.padRight(fxRateMinorDigits, '0');
  final combined = (whole.isEmpty ? '0' : whole) + padded;
  final value = int.tryParse(combined);
  return value == null ? null : (value <= 0 ? null : value);
}

/// ثابت المرجع للفاصل — من مقياس السعر ذاته (يمنع الاستيراد الخاطئ
/// للاستخدامات الأدوات).
const int kFxRateScale = fxRateScale;
