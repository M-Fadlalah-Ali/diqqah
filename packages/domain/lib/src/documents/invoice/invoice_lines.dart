part of 'invoice.dart';

/// سطر فاتورة خام كما يخرج من نموذج الإدخال (05 §4.1).
///
/// - الإدخال بالوحدة الأساسية ([unitLevelId] = null): [unitId] وحدة
///   أساسية الصنف و[qtyBase] كمية بها و[qty] كمية بها ذاتها (null =
///   الأساسية فتساوي qtyBase).
/// - الإدخال بمستوى تعبئة (س-10/D-031، الدفعة 30): [unitLevelId] معرف
///   المستوى من مجموعة الصنف و[qty] الكمية بوحدة المستوى و[qtyBase]
///   التحويل بعامل المستوى (qty × العامل) و[unitPriceMinor] سعر وحدة
///   الاختيار من أسعار المستويات (لقطة السعر كما هي بلا مساس — D-187)
///   — والوحدة المرجعية [unitId] تبقى الأساسية للعرض والدمج بالواحدة.
/// - لقطة العامل `factor_at_entry` تُخزن وقت الترحيل بعامل المستوى
///   المخزن (1 للأساسية) فلا يشوّه تغيير العامل لاحقاً التاريخ (05 §2).
/// - [unitPriceMinor] و[discountMinor] بوحدة صغرى من عملة المستند (س7)،
///   والكميات أعداد صحيحة (غرام لا كيلو — 07 §2.1).
class InvoiceLineDraft {
  final int itemId;
  final int unitId;
  final int qtyBase;

  /// الكمية بوحدة الاختيار — null للإدخال بالأساسية فتساوي qtyBase.
  final int? qty;

  /// معرف مستوى التعبئة — null للإدخال بالوحدة الأساسية (س-10).
  final int? unitLevelId;
  final int unitPriceMinor;
  final int discountMinor;

  /// D-304..D-307 (الموجة 6 الدفعة 3/ب): نسبة ضريبة السطر لقطةً —
  /// مخزنة ×100 (0..10000)، ومصدرها الأعم تخصيص الصنف وإلا افتراض
  /// المنشأة (D-305) — والصفر القائم حال الضريبة الغائبة (D-306:
  /// بلا افتراضات مسبقة فالصفر باقٍ حتى تُعرَّف النسب).
  final int taxRate;

  /// س237 (D-235 — المرحلة ج/السطر الحر): سطر بلا صنف — وصفه إلزامي
  /// وسعره يدوي موجب، ولا حركة مخزون له (المحرك يتخطاه فالخطة
  /// والمجاميع تجريانه بلا مخزون) — وitem_id فيه صفر توكيدياً.
  final bool isFree;

  /// وصف السطر الحر (إلزامي له) — وبطاقة الصنف غير الموجود تعبّئه
  /// بالاسم المكتوب.
  final String? description;

  /// س237 (D-235 — ملاحظات السطور): ملاحظة قصيرة لكل سطر بحقل صغير
  /// قابل للتوسيع — لا أثر لها بالقيد (أثرها المخططي البسيط مع
  /// الترحيل الآمن: بيان سطر خالص).
  final String? note;

  const InvoiceLineDraft({
    required this.itemId,
    required this.unitId,
    required this.qtyBase,
    this.qty,
    this.unitLevelId,
    this.unitPriceMinor = 0,
    this.discountMinor = 0,
    this.taxRate = 0,
    this.isFree = false,
    this.description,
    this.note,
  });

  /// قيمة السطر قبل خصم الفاتورة الكلي بوحدة صغرى من عملة المستند —
  /// الكمية بوحدة الاختيار × سعر وحدة الاختيار (س-10: السعر يُدخل
  /// لوحدة الاختيار مع عرض مكافئ الأساسية) — فبالأساسية مطابق القائم.
  int get grossDocMinor =>
      (qty ?? qtyBase) * unitPriceMinor - discountMinor;
}

/// مسودة فاتورة خام — ما يُدقق قبل أي كتابة (نمط القيود: MoveDraft).
class InvoiceDraft {
  final InvoiceKind kind;

  /// تاريخ العملية ISO «YYYY-MM-DD» (D-077 المعتمد).
  final String dateText;

  /// الاستحقاق اختياري (05: due_date?) — يغذي أعمار الذمم (F-065).
  final String? dueDateText;

  /// الطرف للآجل إلزاماً واختياري للنقدي (س-03: شراء نقدي من غير طرف
  /// مسجل ممكن) — وحساب السيطرة 112/211 يحمله في سطر القيد (م-14).
  final int? partyId;

  /// صندوق النقدي — وجوده هو تعريف النقدية (س-03/س-06: «نقدي يطلب
  /// صندوقاً») وغيابه مع وجود الطرف آجل (س-07: «آجل بلا صندوق»).
  final int? cashBoxId;

  /// مستودع البضاعة — المستودع الواحد في م1 (05 §3.3).
  final int? warehouseId;

  /// عملة المستند — أي عملة بجدول العملات (س-أ1/س323: الفوترة مفتوحة
  /// لكل عملات الجدول بقرار المالك على تقاطع F-120/D-194 مع إلغاء حصر
  /// D-070 القديم)؛ الاصطلاح D-066/D-017: 1 الأساسية.
  final int currencyId;

  /// لقطة السعر لحظة العملية (F-122/D-082) — الأساسية 1,000,000 دائماً.
  final int fxRate;

  /// خصم الفاتورة الكلي نسبةً 0..100 (س-06/س7): نسبة على المسودة تُترجم
  /// مبلغاً ويُقيَّد صافياً بلا حساب مستقل ولا يمس كلفة المخزون (05 §4.1).
  /// المخزن ×100 (س-117/D-112 بلفظ المالك «ألا أستطيع إدخال خصم 3.5٪؟»):
  /// 350 = 3.5% — فتقبل الفاصلة العشرية حتى خانتين وتظل الخانة INTEGER
  /// دون ترحيل مخطط (ترحيلة القيم v11 تضرب القديم 100).
  final int discountRate;

  /// D-298 (س275 — بكلمة المالك «يجب إتاحة خصم الفاتورة بالنسبة وبالمبلغ»):
  /// خصم الفاتورة مبلغاً ثابتاً بوحدة صغرى من عملة المستند — null يعني
  /// النسبة القائمة (كل القائم قبل الدفعة). الحصر متبادل: المبلغ الموجب
  /// هو المعتمد والنسبة معه صفر، والمكتوب بالمبلغ يُقيَّد بالمبلغ حرفاً
  /// لا تقريباً بنسبة (المعروض مطابق المؤزر حرفاً) — ويحرسه المدقق
  /// (InvoiceDiscountFixedInvalid: موجب لا يتجاوز المجموع وبلا نسبة معه).
  final int? discountFixedDocMinor;

  /// مرجع الفاتورة الأصلية — للمردودين إلزاماً (س-05/س-11/F-056).
  final int? originalInvoiceId;

  /// سبب المردود نصي اختياري (س-05) والوصف اختياري لبقية الأنواع.
  final String? narration;

  /// مرجع أمر البيع/الشراء المولّدة منه (س121 — 07 §3.2): المردودان
  /// لا يأخذانه أبداً (التحويل ينشئ بيعاً أو شراءً مباشراً) — والغائب
  /// فاتورة حرة كما كانت كلها قبل س121 فلا مساس بالقائم حرفاً.
  final int? orderId;

  /// شريحة التسعير المختارة بترويسة الفاتورة (الموجة 6 الدفعة 3/ج —
  /// D-308 بكلمته «مع إمكانية تغييره في الفاتورة من الترويسة»):
  /// أساس بذور أسعار أسطر جهة البيع (تجاوز الصنف المطلق أولى ثم
  /// سعر الأساس × نسبة الشريحة)، والشراء ببطاقته لا شريحة له —
  /// سجلُ المستند أيَّ شريحة سعّرته (عمود invoices.price_tier_id)
  /// بلا أي أثر حسابي: أسطر الفاتورة أسعارها لقطاتها كما كانت دائماً
  /// والشريحة مولّد البذر لا محرك القيد.
  final int? priceTierId;

  final List<InvoiceLineDraft> lines;

  const InvoiceDraft({
    required this.kind,
    required this.dateText,
    this.dueDateText,
    this.partyId,
    this.cashBoxId,
    this.warehouseId,
    this.currencyId = 1,
    this.fxRate = baseCurrencyFxRate,
    this.discountRate = 0,
    this.discountFixedDocMinor,
    this.originalInvoiceId,
    this.narration,
    this.orderId,
    this.priceTierId,
    required this.lines,
  });

  /// النقدية معرَّفة بوجود الصندوق (س-03/س-06) — لا حقل نوع دفع مستقل:
  /// «نقدي يطلب صندوقاً والآجل يطلب طرفاً» والاستدلال من الحقلين أوضح
  /// من تعداد ثالث قد يخالفهما.
  bool get isCash => cashBoxId != null;
}

/// حصيلة حساب مجاميع فاتورة (05 §4.1 «totals»):
///
/// - [subtotalDocMinor]: مجموع قيم الأسطر قبل خصم الفاتورة.
/// - [discountDocMinor]: ترجمة نسبة الخصم مبلغاً — بالنصف بعيداً عن
///   الصفر (س7).
/// - [taxDocMinor]/[taxBaseMinor]: ضريبة المستند بجملته (الموجة 6
///   الدفعة 3/ب — D-307/D-314): مجموع ضريبة الأسطر — لكل سطر
///   ضريبته على صافيه بنسبته (lineTaxMinor) فلا توزيع ولا امتصاص
///   (الضريبة تجمع لا توزع — مجموع الأسطر هو مجموعها حرفاً).
/// - [totalDocMinor]/[totalBaseMinor]: **الإجمالي المستحق** — الصافي
///   بعد الخصم **مضافاً إليه الضريبة** (ما يُطلب من الطرف وما تجري
///   به حركة الصندوق وأرصدة الذمم والسداد)؛ فبغياب الضريبة (القائم
///   الأوسع) هو الصافي القائم حرفاً.
/// - [lines]: لكل سطر صافيه بعد نصيبه من خصم الفاتورة (doc) ومكافؤه
///   الأساسي (base) — **التوزيع نسبي والسطر الأخير يمتص فارق التقريب**
///   (درس D-067: لا غبار تقريب — مجموع الأسطر يساوي الإجمالي حرفاً
///   فيتوازن القيد من البنية) — وضريبته (doc وbase) لقطةً لكل سطر.
class InvoiceLineResult {
  final InvoiceLineDraft line;
  final int netDocMinor;
  final int baseMinor;

  /// ضريبة السطر بوحدة صغرى من عملة المستند — على صافيه بنسبته
  /// (D-307: الأساس الخاضع صافي السطر بعد خصمه ونصيبه من خصم
  /// الفاتورة) — والصفر لنسبة صفر أو صافي صفر.
  final int taxDocMinor;

  /// مكافؤ ضريبة السطر بالوحدة الصغرى الأساسية (F-122) — تحويل
  /// ضريبته الدقيقة باللقطة نفسها فالضريبة المجمعة مطابقة القيد حرفاً.
  final int taxBaseMinor;

  const InvoiceLineResult({
    required this.line,
    required this.netDocMinor,
    required this.baseMinor,
    required this.taxDocMinor,
    required this.taxBaseMinor,
  });
}

class InvoiceTotals {
  final List<InvoiceLineResult> lines;
  final int subtotalDocMinor;
  final int discountDocMinor;

  /// ضريبة المستند بجملته (D-307/D-314) — مجموع ضريبة الأسطر (doc).
  final int taxDocMinor;

  /// ضريبة المستند بالأساسية — مجموع مكافئات أسطرها (F-122).
  final int taxBaseMinor;

  /// الإجمالي المستحق بوحدة صغرى من عملة المستند — الصافي + الضريبة.
  final int totalDocMinor;

  /// الإجمالي المستحق بوحدة الصغرى الأساسية (F-122).
  final int totalBaseMinor;

  const InvoiceTotals({
    required this.lines,
    required this.subtotalDocMinor,
    required this.discountDocMinor,
    required this.taxDocMinor,
    required this.taxBaseMinor,
    required this.totalDocMinor,
    required this.totalBaseMinor,
  });
}

/// حساب مجاميع مسودة فاتورة — دالة نقية يعيد استخدامها محرك الترحيل
/// وبطاقة الإدخال (المعروض مطابق المؤزر حصراً).
///
/// تشترط مسودة سليمة البنية (كميات وأسعار وخصومات مررت بالمدقق) —
/// وتحصّن داخلياً: مقيام صفر لا يقسم (فاتورة صافيها صفر مرفوضة أصلاً
/// بالمدقق InvoiceZeroTotal).
InvoiceTotals computeInvoiceTotals(InvoiceDraft draft) {
  final gross = <int>[
    for (final l in draft.lines) l.grossDocMinor,
  ];
  var subtotal = 0;
  for (final g in gross) {
    subtotal += g;
  }
  // D-298 (س275): المبلغ المكتوب يُقيَّد بالمبلغ حرفاً لا تقريباً بنسبة
  // — فالمعروض مطابق المؤزر — وبلا مبلغ موجب فالنسبة القائمة (س-06/س7)
  // تُترجم مبلغاً بالنصف بعيداً عن الصفر (النسبة مخزنة ×100 فالمقام 10,000).
  final fixedDiscount = draft.discountFixedDocMinor;
  final discount = (fixedDiscount != null && fixedDiscount > 0)
      ? fixedDiscount
      : roundHalfAwayFromZeroRatioProduct(subtotal, draft.discountRate, 10000);
  final totalDoc = subtotal - discount;
  final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);

  final results = <InvoiceLineResult>[];
  var discountGiven = 0;
  var baseGiven = 0;

  // الموجة 6 الدفعة 3/ب (D-307/D-314): ضريبة الأسطر تجمع بعد
  // توزيع الخصم — لكل سطر ضريبته على صافيه بنسبته (الأساس
  // الخاضع صافي السطر بعد خصم السطر ونصيبه من خصم الفاتورة)،
  // ومجموعها ضريبة المستند بجملته على الإجمالي المستحق — فالضريبة
  // لا تدخل توزيع الخصم ولا قيم الأسطر المخزنية (تكلفة المخزون
  // صافية بلا ضريبة — عرف الصناعة: ضريبة المدخلات ليست تكلفة) —
  // وبغيابها (نسب صفر كما القائم الأوسع) صافي الضريبة صفر والإجمالي
  // المستحق هو الصافي القائم حرفاً.
  var taxDocGiven = 0;
  var taxBaseGiven = 0;
  for (var i = 0; i < draft.lines.length; i++) {
    final last = i == draft.lines.length - 1;
    final int shareDoc;
    final int shareBase;
    if (last) {
      // السطر الأخير يمتص فارق التقريب (D-067) فتستوي المجاميع حرفاً.
      shareDoc = discount - discountGiven;
      shareBase = totalBase - baseGiven;
    } else {
      shareDoc = subtotal == 0
          ? 0
          : roundHalfAwayFromZeroRatioProduct(gross[i], discount, subtotal);
      // نصيب السطر من الصافي الأساسي يوزع بنسبة قيمته الخام على مجموع
      // القيم الخام (subtotal) لا على الصافي — وإلا فليرةً (حيث الأساسي
      // يساوي الصافي) يصير التوزيع محايداً وينزلق الخصم كله للسطر الأخير
      // (علة CI 2026-10-30 — س32).
      shareBase = subtotal == 0
          ? 0
          : roundHalfAwayFromZeroRatioProduct(gross[i], totalBase, subtotal);
    }
    discountGiven += shareDoc;
    baseGiven += shareBase;
    // D-307: ضريبة السطر على صافيه — صافي السطر بعد نصيبه من خصم
    // الفاتورة — بمحرك المجال النقي (lineTaxMinor) فالمعروض مطابق
    // المؤزر حرفاً.
    final lineTaxDoc =
        lineTaxMinor(netDocMinor: gross[i] - shareDoc, rate100: draft.lines[i].taxRate);
    final lineTaxBase = convertToBaseMinor(lineTaxDoc, draft.fxRate);
    taxDocGiven += lineTaxDoc;
    taxBaseGiven += lineTaxBase;
    results.add(InvoiceLineResult(
      line: draft.lines[i],
      netDocMinor: gross[i] - shareDoc,
      baseMinor: shareBase,
      taxDocMinor: lineTaxDoc,
      taxBaseMinor: lineTaxBase,
    ));
  }
  return InvoiceTotals(
    lines: results,
    subtotalDocMinor: subtotal,
    discountDocMinor: discount,
    // D-314: ضريبة المستند بجملته — الإجمالي المستحق = الصافي + الضريبة.
    taxDocMinor: taxDocGiven,
    taxBaseMinor: taxBaseGiven,
    totalDocMinor: totalDoc + taxDocGiven,
    totalBaseMinor: totalBase + taxBaseGiven,
  );
}

/// D-294 (س274) وD-296 (س275 — بكلمة المالك «كنت أقصد احتساب أسعار
/// الشراء»): الربح التقديري لسطر فاتورة البيع — إجمالي السطر
/// (الكمية × السعر − خصم السطر) − الكمية × تكلفة الوحدة، وتكلفة
/// الوحدة أساسُها متوسط أسعار الشراء الفعلية من التاريخ كله بلا سقف
/// فسعر البطاقة عند غياب التاريخ، مشتقاً لوحدة السطر. قراءة
/// تقديرية للعرض حصراً: لا قيد ولا تخزين ولا رقم دفتري — والمشتريات
/// والمردود بلا عرض ربح (جهة تكلفة لا ربح فيها)، والسالب خسارة
/// تُعرض برقمها الصادق لا تُخفى.
int estimatedLineProfitMinor({
  required int lineGrossMinor,
  required int qty,
  required int unitCostMinor,
}) =>
    lineGrossMinor - qty * unitCostMinor;

/// D-296 (س275 — بكلمة المالك «عندما كنت أتحدث عن التاريخ بلا سقف كنت
/// أقصد احتساب أسعار الشراء، وهو محور تلك المحادثة»): أساس تكلفة
/// الوحدة الأساسية للربح التقديري — **متوسط أسعار الشراء الفعلية
/// بمرجحية الكمية من التاريخ كله بلا سقف** (الشراء يُخصم منه مردوده
/// فالصافي ما دُفع فعلاً)، فبلا تاريخ شراء فسعر البطاقة المرجعي،
/// وبلا مصدر معروف فلا تخمين (null). قراءة خالصة للتقدير حصراً —
/// لا قيد ولا عمود ولا ترحيلة، والتقريب نصف بعيداً عن الصفر (س7).
int? purchaseCostBasisMinor({
  required int? purchaseSpendMinor,
  required int purchaseQtyBase,
  required int? cardPurchasePriceMinor,
}) {
  if (purchaseSpendMinor != null && purchaseQtyBase > 0) {
    return roundHalfAwayFromZeroRatio(purchaseSpendMinor, purchaseQtyBase);
  }
  return (cardPurchasePriceMinor != null && cardPurchasePriceMinor > 0)
      ? cardPurchasePriceMinor
      : null;
}

/// D-300 (س276 — بجواب المالك على تجربة 0.308 بكلمته الحرفية «الربح =
/// صافي سعر البيع (سعر البيع − الخصم) − وسطي الكلفة/آخر شراء/أعلى
/// شراء/أدنى شراء» و«أعرض أربعة أرقام»): أسس تكلفة الوحدة الأساسية
/// الأربعة للربح التقديري — قيمة محمولة بيانات خالصة بلا سلوك:
///
/// - **التكلفة الوسطي** ([averageUnitCostMinor]): متوسط أسعار الشراء
///   الفعلية بمرجحية الكمية من التاريخ كله (D-296 بحرفه — الشراء
///   يُخصم منه مردوده فالصافي ما دُفع فعلاً).
/// - **آخر شراء** ([lastPurchaseUnitCostMinor]): كلفة الوحدة الفعلية
///   لسطر الشراء الأحدث (صافي قيمة السطر بعد خصمه ÷ كميته الأساسية).
/// - **أعلى شراء** ([highestPurchaseUnitCostMinor]): أعلى كلفة وحدة
///   فعلية بين أسطر الشراء.
/// - **أدنى شراء** ([lowestPurchaseUnitCostMinor]): أدنى كلفة وحدة
///   فعلية بين أسطر الشراء.
///
/// الأربعة أسس مستقلة الاستقلال: لكل أساس تاريخه فإن غاب فسعر البطاقة
/// المرجعي (احتياط D-294/D-296 ذاته)، وإن غاب المصدران فلا تخمين
/// (null بذلك الأسس وحده) — والمردود لا يدخل أسس «آخر/أعلى/أدنى شراء»
/// فهي من أسطر الشراء حصراً (المتوسط وحده يخصم مردوده بعرف D-296).
/// قراءة خالصة للتقدير حصراً: لا قيد ولا عمود ولا ترحيلة، والتقريب
/// نصف بعيداً عن الصفر (س7) — التخزين يجمع ولا يقرر.
class PurchaseCostBases {
  final int? averageUnitCostMinor;
  final int? lastPurchaseUnitCostMinor;
  final int? highestPurchaseUnitCostMinor;
  final int? lowestPurchaseUnitCostMinor;

  const PurchaseCostBases({
    this.averageUnitCostMinor,
    this.lastPurchaseUnitCostMinor,
    this.highestPurchaseUnitCostMinor,
    this.lowestPurchaseUnitCostMinor,
  });

  /// هل بقي أساس معروف واحد على الأقل؟ — بلا أساس معروف لا ربح يُخمَّن.
  bool get hasAnyKnownBasis =>
      averageUnitCostMinor != null ||
      lastPurchaseUnitCostMinor != null ||
      highestPurchaseUnitCostMinor != null ||
      lowestPurchaseUnitCostMinor != null;
}

/// D-300 (س276): الأسس الأربعة من مجاميع التاريخ الخام — الوسطي
/// بمعادلة D-296 (صافي القيمة ÷ صافي الكمية بعد خصم المردود)، وآخر
/// شراء بقيمة سطره الصافية ÷ كميته، وأعلى/أدنى شراء بأدنى/أقصى كلفة
/// وحدة فعلية بين الأسطر (كسور حقيقية يجمعها التخزين ويقرر التقريبَ
/// هنا المجالُ وحده) — وكل غائب من تاريخه فسعر البطاقة، وبلا مصدرين
/// فلا تخمين (null بذلك الأساس). محرك نقي: بلا تخزين ولا قيد.
PurchaseCostBases purchaseCostBasesMinor({
  required int? purchaseSpendMinor,
  required int purchaseQtyBase,
  required int? lastPurchaseLineTotalMinor,
  required int lastPurchaseLineQtyBase,
  required double? highestPurchaseLineUnitCost,
  required double? lowestPurchaseLineUnitCost,
  required int? cardPurchasePriceMinor,
}) {
  final average = purchaseCostBasisMinor(
    purchaseSpendMinor: purchaseSpendMinor,
    purchaseQtyBase: purchaseQtyBase,
    cardPurchasePriceMinor: cardPurchasePriceMinor,
  );
  final int? last;
  if (lastPurchaseLineTotalMinor != null && lastPurchaseLineQtyBase > 0) {
    last = roundHalfAwayFromZeroRatio(
        lastPurchaseLineTotalMinor, lastPurchaseLineQtyBase);
  } else {
    last = _positiveOrNull(cardPurchasePriceMinor);
  }
  return PurchaseCostBases(
    averageUnitCostMinor: average,
    lastPurchaseUnitCostMinor: last,
    highestPurchaseUnitCostMinor: _roundedBasisOrNull(
        highestPurchaseLineUnitCost, cardPurchasePriceMinor),
    lowestPurchaseUnitCostMinor: _roundedBasisOrNull(
        lowestPurchaseLineUnitCost, cardPurchasePriceMinor),
  );
}

int? _positiveOrNull(int? minor) =>
    (minor != null && minor > 0) ? minor : null;

/// كلفة كسرية تُقرَّب نصف بعداً عن الصفر (س7) — وبلا تاريخ فالبطاقة.
int? _roundedBasisOrNull(double? lineUnitCost, int? cardPurchasePriceMinor) {
  if (lineUnitCost == null) return _positiveOrNull(cardPurchasePriceMinor);
  return lineUnitCost >= 0 ? (lineUnitCost + 0.5).floor() : null;
}

/// D-310/D-312 (س280/س281 — الموجة 6 الدفعة 3): آلية الكلفة المشتقة —
/// أي أسس الشراء الأربعة (D-300) هو «الكلفة» المعتمدة للعرض: بطاقة
/// الصنف وكشف الربح التقديري يقرآنها، **والكلفة مشتقة حية لا محسوبة
/// قيداً** (جواب س280 النافذ: فاتورة الشهر الرابع تُفتح بالشهر الثامن
/// فترى ربحها التقديري بآلية الكلفة السارية وقت العرض والمعطيات
/// القائمة حينه — حتى بلا تغيير آلية فالوسطي يتجدد بكل شراء تالٍ
/// و«آخر شراء» يتحرك مع أحدثه) — **وتعديل آليتها إعدادٌ يُفتح من
/// الإعدادات وحده** (D-312 بكلمة المالك «لا حاجة لزر إعادة احتساب
/// الكلفة، نضع خيار تعديل الكلفة فقط في الإعدادات») فلا زر إعادة
/// احتساب بوجهٍ من الواجهات لأن لا شيء يُعاد احتسابه أصلاً (لا عمود
/// ولا ترحيلة ولا رقم دفتري — D-294/D-310).
enum CostMechanism {
  /// التكلفة الوسطي — متوسط أسعار الشراء الفعلية بمرجحية الكمية من
  /// التاريخ كله (D-296/D-310 بحرفه: **الافتراضي المعتمد**).
  average,

  /// آخر شراء — كلفة الوحدة لسطر الشراء الأحدث (D-300).
  lastPurchase,

  /// أعلى شراء (D-300).
  highestPurchase,

  /// أدنى شراء (D-300).
  lowestPurchase;

  /// مفتاح التخزين (نمط SearchResultOrder.fromStorage ذاته): القيمة
  /// النصية حرفاً كما تُخزن، والغريب يعيد الافتراضي (الوسطي) بلا كسر.
  String get storageKey => switch (this) {
        average => 'avg',
        lastPurchase => 'last',
        highestPurchase => 'high',
        lowestPurchase => 'low',
      };

  /// قراءة آلية الكلفة من قيمة التخزين — الغياب والغريب يعيدان
  /// الافتراضي المعتمد: الوسطي (D-310 «الوسطي المشتق حياً من الشراء»).
  static CostMechanism fromStorage(String? key) => switch (key?.trim()) {
        'last' => lastPurchase,
        'high' => highestPurchase,
        'low' => lowestPurchase,
        _ => average,
      };
}

/// D-310/D-312: أساس الكلفة بالآلية السارية من الأسس الأربعة —
/// قيمة محمولة بيانات خالصة (لا سلوك): البطاقة والكشف يقرآن أساس
/// آليتهما من هنا، والغائب أساسُها null فلا تخمين (عرف D-294).
int? costBasisByMechanismMinor({
  required PurchaseCostBases bases,
  required CostMechanism mechanism,
}) =>
    switch (mechanism) {
      CostMechanism.average => bases.averageUnitCostMinor,
      CostMechanism.lastPurchase => bases.lastPurchaseUnitCostMinor,
      CostMechanism.highestPurchase => bases.highestPurchaseUnitCostMinor,
      CostMechanism.lowestPurchase => bases.lowestPurchaseUnitCostMinor,
    };

/// D-300 (س276 — بصيغة المالك «الربح = صافي سعر البيع (سعر البيع −
/// الخصم) − الكلفة»): هامش الربح على صافي البيع — نسبة مخزنة ×100
/// (عرف س-117/D-112: 6000 → «60» و6409 → «64.09») موجبة أو سالبة
/// بخسارتها الصادقة، وبلا صافي بيع موجب فلا نسبة (null — لا قسمة
/// على صفر ولا صفر أعمى). قراءة خالصة للتقدير حصراً.
int? estimatedProfitMarginRate100({
  required int profitMinor,
  required int netSaleMinor,
}) {
  if (netSaleMinor <= 0) return null;
  final sign = profitMinor < 0 ? -1 : 1;
  return sign *
      roundHalfAwayFromZeroRatioProduct(profitMinor.abs(), 10000, netSaleMinor);
}
