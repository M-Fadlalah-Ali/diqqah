part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// الأعداد البشرية — تحليل بنيوي صارم ثم تحويل برياضة أعداد صحيحة
// ═══════════════════════════════════════════════════════════════

/// أجزاء عدد بشري مقروء: الجزء الصحيح وخانات الكسر — بلا أي تحويل
/// عائم. القاعدة الموثقة: أرقام لاتينية أو عربية-هندية (تحويل محدد
/// المعنى لا تخمين)، فاصلة عشرية واحدة «.» أو «٫» (ن-68/IC-13 —
/// م8-3: الفاصلة العربية العشرية تُقرأ «.» بعين توحيد الأرقام
/// الهندية — تحويل صريح لا رفض صامت ولا تفسير خاطئ)، بلا فواصل
/// آلاف، بلا إشارة سالبة (لا سعر سالب — س6).
class DecimalParts {
  /// خانات الجزء الصحيح كسلسلة أرقام — «0» للكسري الصرف.
  final String intPart;

  /// عدد خانات الكسر المكتوبة.
  final int fracDigits;

  /// الخانات الكسرية كسلسلة أرقام (فارغة إن لم تُكتب).
  final String fracPart;

  const DecimalParts(this.intPart, this.fracDigits, this.fracPart);
}

/// طول أقصى للجزء الصحيح — أي رقم أكبر خارج مدى العدد الصحيح الآمن
/// مرفوض بلا صمت («الرقم أكبر من المدى المدعوم»).
const int _maxIntegerDigits = 15;

/// تحليل بنيوي صارم لعدد بشري. يعيد null عند الفراغ (يقرر المستدعي
/// سياسة الفراغ: سعر فارغ = صفر «بلا سعر بعد»، حد ائتمان فارغ = بلا
/// سقف) وعند الفساد.
DecimalParts? parseHumanDecimal(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return null;
  // الأرقام العربية-الهندية تحويلٌ محدد المعنى (٠-٩ ← 0-9) — مثل
  // ابتلاع BOM لا تخمين معنى.
  final digits = <int>[];
  for (final ch in s.runes) {
    if (ch >= 0x0660 && ch <= 0x0669) {
      digits.add(0x30 + (ch - 0x0660));
    } else if (ch >= 0x06F0 && ch <= 0x06F9) {
      digits.add(0x30 + (ch - 0x06F0));
    } else {
      digits.add(ch);
    }
  }
  s = String.fromCharCodes(digits);
  var dot = false;
  var intPart = StringBuffer();
  var fracPart = StringBuffer();
  for (final c in s.codeUnits) {
    // ن-68 (م8-3): «٫» (U+066B) فاصلة عشرية عربية صريحة — تُوحّد إلى
    // موضع الفاصلة ذاته بعين تحويل الأرقام الهندية أعلاه (تقبل أي
    // لوحة مفاتيح عربية)، والفاصلة الثانية فسادٌ كالقائم.
    if (c == 0x2E || c == 0x066B) {
      if (dot) return null; // فاصلة عشرية ثانية
      dot = true;
      continue;
    }
    if (c < 0x30 || c > 0x39) return null; // ما ليس رقماً — فساد
    if (dot) {
      fracPart.writeCharCode(c);
    } else {
      intPart.writeCharCode(c);
    }
  }
  // قيادة الأصفار مقبولة («007») — القيمة بنت الرياضة لا الظاهر.
  final finalInt = intPart.isEmpty ? '0' : intPart.toString();
  if (finalInt.length > _maxIntegerDigits) return null;
  return DecimalParts(finalInt, fracPart.length, fracPart.toString());
}

/// التحويل النهائي إلى الوحدة الصغرى بدقة العملة — خانة كسرية تفوق
/// دقة العملة رفضٌ صريح لا تقريب صامت، والرياضة أعداد صحيحة حصراً.
/// يعيد null عند تجاوز الدقة أو الطفح.
int? decimalPartsToMinor(DecimalParts p, int minorUnits) {
  if (p.fracDigits > minorUnits) return null;
  final scale = _pow10(minorUnits);
  final intMinor = _intFromDigits(p.intPart) * scale;
  final fracMinor = p.fracDigits == 0
      ? 0
      : _intFromDigits(p.fracPart) * _pow10(minorUnits - p.fracDigits);
  final total = intMinor + fracMinor;
  if (total < 0) return null; // طفح صحيح — رفض صريح
  return total;
}

int _pow10(int n) {
  var v = 1;
  for (var i = 0; i < n; i++) {
    v *= 10;
  }
  return v;
}

int _intFromDigits(String digits) {
  if (digits.isEmpty) return 0;
  var v = 0;
  for (final c in digits.codeUnits) {
    v = v * 10 + (c - 0x30);
  }
  return v;
}
