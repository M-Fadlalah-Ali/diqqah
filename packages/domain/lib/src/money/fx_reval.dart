/// إعادة تقييم العملات غير المحققة عند الإقفال (س441 — بأمر المالك
/// «الموافقة الأربعة»/بند الدولرة الثاني: النطاق الصناديق والذمم
/// المفتوحة معاً بزر مع معاينة) — بناء نقي حصراً (F-010): التخزين
/// يجمع الخام والعرض هنا يحسب الهدف والفروق والصافي.
///
/// الحساب الصادق: لكل عملة أجنبية بآخر سعر مسجل —
/// - الصناديق: موضعها الأصلي بعملتها (حركاتها الداخلة والخارجة
///   بلسانها — وتعديلات التقييم السابقة خارجة منه) مقابل قيمتها
///   الدفترية بالأساس (حركاتها المتضمنة التعديلات) — فالفرق يعيد
///   الجزء الأصلي إلى السعر الجديد والافتتاحي (بالأساس حصراً) لا
///   يُمس — حدٌّ صادق موثق.
/// - الذمم المفتوحة: مدينوك وموردوك بفاتورة أجنبية مرحّلة متبقية —
///   المستند بعملته × السعر الجديد مقابل قيمته المخزنة بلقطة
///   فاتورته — لكل طرف سطره بمعرفه.
/// والفرق يقيد 44 ربحاً دائناً أو 55 خسارة مديناً — عين سابقة
/// السندات (D-085) — والمحصلة تجمع صافية بعملة واحدة.
library;

import '../documents/invoice/invoice.dart' show convertToBaseMinor;

/// خام صندوق بعملة أجنبية — يجمعه التخزين ويحسبه المجال.
class FxRevalBoxInput {
  final int boxId;
  final int accountId;
  final int nativeDocMinor;
  final int movementBaseMinor;

  const FxRevalBoxInput({
    required this.boxId,
    required this.accountId,
    required this.nativeDocMinor,
    required this.movementBaseMinor,
  });
}

/// خام طرف بفاتورة أجنبية مفتوحة — مدين (112) أو دائن (211).
class FxRevalPartyInput {
  final int partyId;
  final bool isReceivable;
  final int openDocMinor;
  final int openBaseMinor;

  const FxRevalPartyInput({
    required this.partyId,
    required this.isReceivable,
    required this.openDocMinor,
    required this.openBaseMinor,
  });
}

/// خام عملة كاملة — بلا سعر تسوّى فارغة بصدق (لا تُقيَّم).
class FxRevalCurrencyInput {
  final int currencyId;
  final String code;
  final int? rateToBase;
  final String? rateDate;
  final List<FxRevalBoxInput> boxes;
  final List<FxRevalPartyInput> parties;

  const FxRevalCurrencyInput({
    required this.currencyId,
    required this.code,
    required this.rateToBase,
    required this.rateDate,
    required this.boxes,
    required this.parties,
  });
}

/// سطر صندوق محسوب — الهدف والفرق والحركة المطلوبة.
class FxRevalBoxLine {
  final int boxId;
  final int accountId;
  final int nativeDocMinor;
  final int movementBaseMinor;
  final int targetBaseMinor;

  /// الفرق: هدف − دفتري — موجب: تعديل داخل (مدين الحساب)، سالب: خارج.
  final int diffMinor;

  const FxRevalBoxLine({
    required this.boxId,
    required this.accountId,
    required this.nativeDocMinor,
    required this.movementBaseMinor,
    required this.targetBaseMinor,
    required this.diffMinor,
  });
}

/// سطر طرف محسوب — المدين 112 والدائن 211 والفرق باتجاهه.
class FxRevalPartyLine {
  final int partyId;
  final bool isReceivable;
  final int openDocMinor;
  final int openBaseMinor;
  final int targetBaseMinor;

  /// المدين موجبٌ: أصبحت ذمته أثمن (مدين 112) — والسالب أنقص (دائن).
  /// الدائن موجبٌ: التزام أعلى (دائن 211) — والسالب أدنى (مدين).
  final int diffMinor;

  const FxRevalPartyLine({
    required this.partyId,
    required this.isReceivable,
    required this.openDocMinor,
    required this.openBaseMinor,
    required this.targetBaseMinor,
    required this.diffMinor,
  });
}

/// تقرير عملة كامل — عرض المعاينة وقيد الترحيل كليهما.
class FxRevalCurrencyReport {
  final int currencyId;
  final String code;
  final int? rateToBase;
  final String? rateDate;
  final List<FxRevalBoxLine> boxLines;
  final List<FxRevalPartyLine> partyLines;

  /// صافي التسوية المدين: موجب = صافي زيادة أصول/نقص التزامات (ربح
  /// دائن 44) — وسالب = عكسه (خسارة مدينة 55) — والصفر لا قيد.
  final int netDebitMinor;

  /// هل له سعر يقيَّم به؟ الغائب لا يُقيَّم ويُعرض بصدقه.
  bool get hasRate => rateToBase != null && rateToBase! > 0;

  const FxRevalCurrencyReport({
    required this.currencyId,
    required this.code,
    required this.rateToBase,
    required this.rateDate,
    required this.boxLines,
    required this.partyLines,
    required this.netDebitMinor,
  });
}

/// حساب عملة واحدة — بلا سعر: أسطر فارغة وصافٍ صفر (صدق العرض).
FxRevalCurrencyReport computeFxRevalCurrency(FxRevalCurrencyInput input) {
  final rate = input.rateToBase;
  if (rate == null || rate <= 0) {
    return FxRevalCurrencyReport(
      currencyId: input.currencyId,
      code: input.code,
      rateToBase: rate,
      rateDate: input.rateDate,
      boxLines: const [],
      partyLines: const [],
      netDebitMinor: 0,
    );
  }
  var netDebit = 0;
  final boxLines = <FxRevalBoxLine>[];
  for (final b in input.boxes) {
    final target = convertToBaseMinor(b.nativeDocMinor, rate);
    final diff = target - b.movementBaseMinor;
    if (diff != 0) {
      boxLines.add(FxRevalBoxLine(
        boxId: b.boxId,
        accountId: b.accountId,
        nativeDocMinor: b.nativeDocMinor,
        movementBaseMinor: b.movementBaseMinor,
        targetBaseMinor: target,
        diffMinor: diff,
      ));
      // الصندوق أصل: زيادة قيمته مدين (صافي مدين يرتفع) ونقصها دائن.
      netDebit += diff;
    }
  }
  final partyLines = <FxRevalPartyLine>[];
  for (final p in input.parties) {
    final target = convertToBaseMinor(p.openDocMinor, rate);
    final diff = target - p.openBaseMinor;
    if (diff != 0) {
      partyLines.add(FxRevalPartyLine(
        partyId: p.partyId,
        isReceivable: p.isReceivable,
        openDocMinor: p.openDocMinor,
        openBaseMinor: p.openBaseMinor,
        targetBaseMinor: target,
        diffMinor: diff,
      ));
      // المدين أصل (زيادته مدين) والدائن التزام (زيادته دائن — تنقص
      // الصافي المدين).
      netDebit += p.isReceivable ? diff : -diff;
    }
  }
  return FxRevalCurrencyReport(
    currencyId: input.currencyId,
    code: input.code,
    rateToBase: rate,
    rateDate: input.rateDate,
    boxLines: boxLines,
    partyLines: partyLines,
    netDebitMinor: netDebit,
  );
}
