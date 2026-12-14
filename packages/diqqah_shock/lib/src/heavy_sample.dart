/// بذور العينة الثقيلة (الفئة 1 — D-211 بند 1) — نقية بلا أي تبعية:
/// 5,500 عميل + 1,000 مورد + 10,000 صنف + 500,000 قيد بحتمية البذرة
/// الثابتة (لا عشوائية فالفشل قابل للإعادة حرفاً).
///
/// س325 (ن-82/SK-1): كانت بالواجهة العامة للنواة وهي بيانات اختبار
/// حصراً (لا مسار إنتاجي يستدعيها) — حزمة أثاث الاختبار المشتركة
/// بيتها الجديد.
library;

// ═══════════════════════════════════════════════════════════════════
// الفئة 1 — ضغط البيانات: مولّد العينة الثقيلة المعتمدة
// (5,500 عميل + 1,000 مورد + 10,000 صنف + 500,000 قيد — D-211 بند 1)
// ═══════════════════════════════════════════════════════════════════

/// مواصفة العينة الثقيلة بأرقام التقرير المعتمدة، وعامل مقياس يقلصها
/// نسبياً (الشطر التخزيني بCI يعمل بمقياس 0.1 موثق — القياسات المطلقة
/// على العينة الكاملة بجهاز حقيقي عند بوابات الإصدار حصراً).
class HeavySampleSpec {
  /// 1.0 = العينة الكاملة بأرقام التقرير حرفاً.
  final double scale;

  const HeavySampleSpec({this.scale = 1.0});

  int get customers => (5500 * scale).round();
  int get suppliers => (1000 * scale).round();
  int get items => (10000 * scale).round();

  /// عدد القيود المزدوجة (كل قيد رجلان: مدين ودائن).
  int get moves => (500000 * scale).round();
}

/// بذرة طرف للعينة — بيانات نقية لا كيانات القاعدة، وأرقامها بقائمة
/// D-174 البيضاء (حروف وأرقام و «- _ .» حصراً).
class HeavyPartySeed {
  final String number;
  final String name;
  final String kindStorage;

  const HeavyPartySeed({
    required this.number,
    required this.name,
    required this.kindStorage,
  });
}

/// بذرة صنف للعينة.
class HeavyItemSeed {
  final String sku;
  final String name;

  const HeavyItemSeed({required this.sku, required this.name});
}

/// قيد مزدوج للعينة — رجلان متوازنتان على حسابين من الدليل المزروع.
class HeavyMoveSeed {
  final String number;
  final String dateText;
  final int debitAccountId;
  final int creditAccountId;
  final int amountMinor;

  const HeavyMoveSeed({
    required this.number,
    required this.dateText,
    required this.debitAccountId,
    required this.creditAccountId,
    required this.amountMinor,
  });
}

/// أطراف العينة: العملاء أولى فالموردون — حتمية بالبذرة ذاتها دائماً.
List<HeavyPartySeed> generateHeavyParties({double scale = 1.0}) {
  final spec = HeavySampleSpec(scale: scale);
  final rows = <HeavyPartySeed>[
    for (var i = 1; i <= spec.customers; i++)
      HeavyPartySeed(
        number: 'C${i.toString().padLeft(6, '0')}',
        name: 'عميل رقم $i',
        kindStorage: 'customer',
      ),
    for (var i = 1; i <= spec.suppliers; i++)
      HeavyPartySeed(
        number: 'S${i.toString().padLeft(6, '0')}',
        name: 'مورد رقم $i',
        kindStorage: 'supplier',
      ),
  ];
  return rows;
}

/// أصناف العينة — حتمية بالبذرة ذاتها.
List<HeavyItemSeed> generateHeavyItems({double scale = 1.0}) {
  final spec = HeavySampleSpec(scale: scale);
  return [
    for (var i = 1; i <= spec.items; i++)
      HeavyItemSeed(
        sku: 'P${i.toString().padLeft(6, '0')}',
        name: 'صنف رقم $i',
      ),
  ];
}

/// قيود العينة المزدوجة — مبلغ كل قيد حتمي من رقمه (لا عشوائية أبداً
/// فالفشل قابل للإعادة حرفاً)، والتواريخ داخل فترة مفتوحة افتراضية.
List<HeavyMoveSeed> generateHeavyMoves({
  double scale = 1.0,
  int debitAccountId = 4,
  int creditAccountId = 5,
  String dateText = '2026-01-15',
}) {
  final spec = HeavySampleSpec(scale: scale);
  return [
    for (var i = 1; i <= spec.moves; i++)
      HeavyMoveSeed(
        number: 'SH-${i.toString().padLeft(7, '0')}',
        dateText: dateText,
        debitAccountId: debitAccountId,
        creditAccountId: creditAccountId,
        amountMinor: 100000 + (i * 137) % 999999,
      ),
  ];
}
