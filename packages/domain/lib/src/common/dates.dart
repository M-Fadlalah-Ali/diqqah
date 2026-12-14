/// التواريخ الموحدة (مقترح كلود — ملحق أ §م: «dates موحدة» بcommon):
/// مدقق التاريخ الواحد للنواة كلها، يستدعي التقويم الحقيقي
/// [isRealGregorianDate] من حجر — فلا يمر «2026-02-31» بعد اليوم
/// بأي باب (ن-66: كان سبعة مدققين متناثرين يقبلونه).
///
/// D-077 معروض: نص ISO «YYYY-MM-DD» حصراً — فرزها المعجمي زمني
/// صحيح، والميلادي أساس التخزين والإدخال حصراً (F-167).
library;

import 'hijri.dart' show isRealGregorianDate;

/// صيغة تواريخ العملية (D-077): عشرة محارف بموضعي الشرطتين، أرقام
/// حصراً — ثم التقويم الحقيقي: السنة الكبيسة بقاعدتها وشهره بطوله.
bool isValidIsoDate(String value) {
  if (value.length != 10 || value[4] != '-' || value[7] != '-') return false;
  for (var i = 0; i < 10; i++) {
    if (i == 4 || i == 7) continue;
    final c = value.codeUnitAt(i);
    if (c < 0x30 || c > 0x39) return false;
  }
  final year = int.parse(value.substring(0, 4));
  final month = int.parse(value.substring(5, 7));
  final day = int.parse(value.substring(8, 10));
  return isRealGregorianDate(year, month, day);
}

/// السنة الميلادية من تاريخ ISO — مفتاح التسلسل السنوي (07 §1.9).
int yearOfIsoDate(String value) => int.parse(value.substring(0, 4));

/// تاريخ اليوم بصيغة ISO المحلية للتعبئة الافتراضية (D-108، دفعة 8 س39
/// — س-111): «حقل التاريخ في الفواتير أو السندات أو التقارير يملأ
/// افتراضاً بتاريخ اليوم» — نقية بتاريخ الجهاز وقابلة للتعديل دائماً،
/// والمدقق يمنع التاريخ خارج الدورة المفتوحة كما هو.
String todayIsoDate({DateTime? now}) {
  final t = now ?? DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)}';
}
