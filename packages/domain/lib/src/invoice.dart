import 'journal.dart';

/// الفواتير والمردودات في دِقَّة — دفعة م1 الرابعة، منطق نقي حصراً بلا
/// Flutter ولا Drift (F-010، 07 §1.8) — المستهلك الأول لمحرك قلب الدفتر.
///
/// المرجع الحاكم الموثق (README-v2.01 §3 وسيناريوهات 06 المعتمدة):
/// - س-03/س-04 (شراء) وس-06/س-07/س-08 (بيع): النقدي يطلب صندوقاً والآجل
///   يطلب طرفاً؛ الشراء النقدي بمورد اختياري؛ بيع الخدمة بلا مخزون ولا
///   تكلفة؛ ومنع السالب (مخزون وصندوق) يفحص قبل الحفظ وقبل الترحيل.
/// - س-05 (مردود شراء): مرجع الأصل إلزاماً؛ الخروج بالقيمة الدفترية
///   الجارية (المتوسط المرجح الموحد — D-067) والفرق عن ذمة المورد على
///   58 فروق التكلفة (03 §3).
/// - س-11 + تثبيت م-25 (مردود بيع): مرجع الأصل إلزاماً؛ دخول المخزون
///   بلقطة تكلفة خروج الأصل المخزنة في حركته، وأي فرق بينها وبين المتوسط
///   الجاري وقت المردود يقيد على 58.
/// - F-047/D-067: مصدر الترصيد القيمة الإجمالية (`total_value`) وكلفة
///   الوحدة مشتقة للعرض حصراً؛ تكلفة الخروج `round(total_value × qty_out /
///   qty_on_hand)` بالنصف بعيداً عن الصفر، والخروج بكل الكمية يمتص القيمة
///   كلها فلا غبار تقريب.
/// - F-122/D-070/D-082 (معروض): مستند بعملة غير الأساسية يخزن المبلغ
///   والعملة ولقطة السعر والمكافئ بالأساسية؛ اللقطة عدد صحيح مكبَّر بمقياس
///   10^6 للوحدة الصغرى الأساسية لكل وحدة صغرى من عملة المستند، والعملة
///   الأساسية تُخزن لقطتها 1,000,000 دائماً، والتحويل `round(doc × fx /
///   10^6)` بالنصف بعيداً عن الصفر (س7).
/// - س-60 (D-080 معروض): الفاتورة رقمها من تسلسل نوعها السنوي، وقيدُها
///   من تسلسل دفتر جهتها — بلا إعادة استخدام (07 §1.9).
///
/// سيناريوهات الدفعة س-51..س-60 (06 §1-ه): مقترحة من المستشار وبُنيت
/// دفعة الكود عليها بأمر المالك «اعتمد وانتقل إلى التالي» (س32،
/// 2026-10-30) — بانتظار اعتماد المالك أو تعديلها (عرف الدفعات:
/// الصدق أولاً).

/// نوع الفاتورة (05 §4.1) — وعرضه باسمه الكامل العربي (م-44 نفسه).
enum InvoiceKind {
  sale('sale', 'فاتورة بيع'),
  purchase('purchase', 'فاتورة شراء'),
  saleReturn('sale_return', 'مردود بيع'),
  purchaseReturn('purchase_return', 'مردود شراء');

  final String storageValue;
  final String label;

  const InvoiceKind(this.storageValue, this.label);

  static InvoiceKind fromStorage(String value) {
    for (final k in InvoiceKind.values) {
      if (k.storageValue == value) return k;
    }
    throw ArgumentError('نوع فاتورة غير معروف: $value');
  }

  /// مردودان يرجعان لأصل بيع، ومردودان لأصل شراء (س-05/س-11).
  bool get isSalesSide =>
      this == InvoiceKind.sale || this == InvoiceKind.saleReturn;

  /// هل هذا النوع مردوداً بمرجع أصل إلزاماً؟ (س-05/س-11).
  bool get isReturn =>
      this == InvoiceKind.saleReturn || this == InvoiceKind.purchaseReturn;

  /// نوع الأصل المتوقع لهذا النوع (م04 — س205): مردود البيع أصله
  /// بيع ومردود الشراء أصله شراء، وغير المردود لا أصل له — قراءة
  /// نقية بعقد المحرك ذاته (فحص InvoiceOriginalKindMismatch).
  InvoiceKind? get expectedOriginalKind => switch (this) {
        InvoiceKind.saleReturn => InvoiceKind.sale,
        InvoiceKind.purchaseReturn => InvoiceKind.purchase,
        _ => null,
      };
}

/// م04 منتقي المردود (س205 — الدفعة الثالثة من فحص الواجهات وفق M3
/// بأمر المالك «تابع في م06 التكيفي ثم بقية الرابعة»): مرشّح الأصل
/// في نافذة المنتقي — فاتورة أصلية مرحّلة بنوعها المطلوب حصراً،
/// بسطرها الظاهر: رقمها وتاريخها وطرفها وإجمالها بعملة المستند.
/// بيانات عرض لا قرار — والبذرة (أدناه) هي من يبذر النموذج.
class InvoiceReturnCandidate {
  final int id;
  final String invoiceDate;

  /// طرف الأصل — الغائب (نقدي بلا طرف) نصّه البديل بلسان الورقة.
  final int? partyId;
  final String? partyName;
  final int currencyId;
  final int totalDocMinor;

  /// أسماء مواد الأصل مجمّعة بفاصل «·» — بحث المنتقي بالاسم/المادة
  /// (D-253 — س244): بيانات بحث لا قرار.
  final String itemNames;

  const InvoiceReturnCandidate({
    required this.id,
    required this.invoiceDate,
    this.partyId,
    this.partyName,
    required this.currencyId,
    required this.totalDocMinor,
    this.itemNames = '',
  });
}

/// سطر بذرة المردود — صنف الأصل بمتبقيه بعد مردودات المرحّل،
/// **بحساب المحرك ذاته** (المجموع الأصلي − مردودات المرحّل بنوع
/// المردود: عرف _origQtyByItemTx/_returnedQtyByItemTx الموثق
/// بفحص InvoiceReturnQtyExceedsRemaining) فما يُبذر لا يُرفض.
class InvoiceReturnSeedLine {
  final int itemId;
  final String itemSku;
  final String itemName;

  /// كمية الأصل للصنف والمردود منه للمرحّل والمتبقي — بوحدات
  /// الأساسية كما تُحسب (الإدخال بالأساسية عرف النموذج).
  final int origQtyBase;
  final int returnedQtyBase;
  final int remainingQtyBase;

  /// سعر وحدة الأصل المرجعي — قابل للتعديل قبل الحفظ (عرف س123).
  final int unitPriceMinor;

  /// الموجة 6 الدفعة 3/ب (D-307): لقطة نسبة ضريبة سطر الأصل —
  /// المردود يرد ضريبته فبذرته لقطة الأصل (قابلة للتعديل كالسعر).
  final int taxRate;

  const InvoiceReturnSeedLine({
    required this.itemId,
    required this.itemSku,
    required this.itemName,
    required this.origQtyBase,
    required this.returnedQtyBase,
    required this.remainingQtyBase,
    required this.unitPriceMinor,
    this.taxRate = 0,
  });
}

/// بذرة المردود من أصل منتقى (م04 — س205): رأس الأصل المعبأ (المعرف
/// والطرف والمستودع والعملة) وأسطره بالمتبقي — بنمط بذرة التحويل
/// (س123) والنقدية ليست بالبذرة (خيار صاحب النموذج: نقدي بصندوقه
/// أو آجل بذمته). والغالب بلا أسطرٍ أصله موفى بمردودات المرحّل كله.
class InvoiceReturnSeed {
  final int originalId;

  /// نوع الأصل كما قرأ القاعدة — ولسان الورقة منه.
  final InvoiceKind originalKind;
  final int? partyId;
  final String? partyName;
  final int? warehouseId;
  final int currencyId;
  final List<InvoiceReturnSeedLine> lines;

  const InvoiceReturnSeed({
    required this.originalId,
    required this.originalKind,
    this.partyId,
    this.partyName,
    this.warehouseId,
    required this.currencyId,
    required this.lines,
  });
}

/// حالة الفاتورة (05 §4.1): مسودة ← مرحّلة، والنقدية «مدفوعة» فور
/// ترحيلها (س-03/س-06)؛ و«جزئية» تُشتق آلياً بالسندات دفعة (5) — لا ضبط
/// يدوي أبداً (F-063).
enum InvoiceState {
  draft('draft', 'مسودة'),
  posted('posted', 'مرحّلة'),
  paid('paid', 'مدفوعة'),
  partiallyPaid('partially_paid', 'جزئية');

  final String storageValue;
  final String label;

  const InvoiceState(this.storageValue, this.label);

  static InvoiceState fromStorage(String value) {
    for (final s in InvoiceState.values) {
      if (s.storageValue == value) return s;
    }
    throw ArgumentError('حالة فاتورة غير معروفة: $value');
  }

  bool get isCommitted => this == posted || this == paid || this == partiallyPaid;
}

/// مفتاح التسلسل السنوي لترقيم الفواتير (05 §5/D-080 معروض): لكل نوع
/// فاتورة تسلسله — والاسم الكامل في sequenceKindLabels (journal.dart).
String invoiceSequenceKind(InvoiceKind kind) => switch (kind) {
      InvoiceKind.sale => 'invoice_sale',
      InvoiceKind.purchase => 'invoice_purchase',
      InvoiceKind.saleReturn => 'invoice_sale_return',
      InvoiceKind.purchaseReturn => 'invoice_purchase_return',
    };

/// مقياس اللقطة الصرفية المكبَّرة (D-082 معروض): fx_rate يمثل «كم وحدة
/// صغرى من العملة الأساسية مقابل وحدة صغرى واحدة من عملة المستند»
/// مضروباً في 10^6. عملة الأساسية لقطتها 1,000,000 دائماً (تحويل محايد).
const int fxRateScale = 1000000;

/// لقطة عملة الأساسية — تحويل محايد تخزيناً لا حساباً (D-082 معروض).
const int baseCurrencyFxRate = fxRateScale;

/// التقريب لأقرب وحدة صغرى والنصف بعيداً عن الصفر (س7) — بسط ومقام
/// موجبان حصراً (المبالغ والكميات لا تتسالب في هذا المجال).
///
/// ن-32 (س321): بسطٌ قرب سقف int64 (أو مقامٌ فوق نصف السقف) يُحسب
/// بمسار BigInt الدقيق قبل القسمة — لا التفاف صامت (الضربات
/// التوزيعية كانت تُنتج أرقاماً سالبة وهمية في نطاق فواتير الجملة
/// اليومية).
int roundHalfAwayFromZeroRatio(int numerator, int denominator) {
  assert(numerator >= 0, 'البسط غير سالب في قواعد س7');
  assert(denominator > 0, 'المقام موجب في قواعد س7');
  const int64Max = 9223372036854775807;
  if (denominator > int64Max ~/ 2 ||
      numerator > (int64Max - denominator) ~/ 2) {
    return ((BigInt.from(numerator) * BigInt.two +
                BigInt.from(denominator)) ~/
            (BigInt.from(denominator) * BigInt.two))
        .toInt();
  }
  return (2 * numerator + denominator) ~/ (2 * denominator);
}

/// ن-32 (س321): تقريب نصف بعيداً عن الصفر لحاصل (factor × times ÷
/// denominator) بضرب محروس — المسار السريع للضربات الداخلة في نطاق
/// int64 (الغالبية المطلقة فلا كلفة)، ومسار BigInt الدقيق عند تجاوز
/// البسط النطاق: القسمة تُقام على القيمة الحقيقية فيُخرج النصيب
/// الصحيح (الناتج نسبة مبالغ في نطاقها) لا التفافاً سالباً.
int roundHalfAwayFromZeroRatioProduct(
    int factor, int times, int denominator) {
  assert(factor >= 0, 'العامل غير سالب في قواعد س7');
  assert(times >= 0, 'المضاعف غير سالب في قواعد س7');
  assert(denominator > 0, 'المقام موجب في قواعد س7');
  final fast = factor * times;
  if (times == 0 || fast ~/ times == factor) {
    return roundHalfAwayFromZeroRatio(fast, denominator);
  }
  final exact = (BigInt.from(factor) * BigInt.from(times) * BigInt.two +
          BigInt.from(denominator)) ~/
      (BigInt.from(denominator) * BigInt.two);
  return exact.toInt();
}

/// المكافئ بالوحدة الصغرى الأساسية لمبلغ بوحدة صغرى من عملة المستند
/// (F-122/D-082): `round(doc_minor × fx_rate / 10^6)` بالنصف بعيداً عن
/// الصفر. لقطة الأساسية (1,000,000) تعيد المبلغ نفسه.
int convertToBaseMinor(int docMinor, int fxRate) {
  assert(docMinor >= 0, 'مبلغ المستند غير سالب (س6)');
  assert(fxRate > 0, 'لقطة السعر موجبة (D-082)');
  return roundHalfAwayFromZeroRatioProduct(docMinor, fxRate, fxRateScale);
}

/// ضريبة السطر (الموجة 6 الدفعة 3/ب — D-307/D-314): صافي السطر بعد
/// خصمه ونصيبه من خصم الفاتورة هو الأساس الخاضع، والضريبة عليه
/// بنسبته المخزنة ×100 بالمقام 10,000 بالتقريب نصف بعيداً عن الصفر
/// (س7) — عين محرك الخصم القائم فلا محرك ثانٍ ولا تقريب آخر.
int lineTaxMinor({required int netDocMinor, required int rate100}) {
  assert(netDocMinor >= 0, 'الأساس الخاضع غير سالب (س6)');
  assert(rate100 >= 0, 'النسبة غير سالبة (D-306)');
  if (rate100 == 0 || netDocMinor == 0) return 0;
  return roundHalfAwayFromZeroRatioProduct(netDocMinor, rate100, 10000);
}

/// تكلفة الخروج بالقيمة الإجمالية (F-047/D-067): `round(total_value ×
/// qty_out / qty_on_hand)` بالنصف بعيداً عن الصفر؛ والخروج بكل الكمية
/// يمتص القيمة كلها؛ وعلى مخزون فارغ (كمية صفر) لا قيمة تُخرج — صفر
/// كامل والفرق يقيَّد على 58 في مواضعه (س-56).
int wacExitValue(int totalValue, int onHand, int qtyOut) {
  assert(qtyOut >= 0, 'كمية الخروج غير سالبة');
  assert(totalValue >= 0, 'قيمة المخزون غير سالبة');
  if (qtyOut == 0) return 0;
  if (onHand <= 0) return 0;
  if (qtyOut >= onHand) return totalValue;
  return roundHalfAwayFromZeroRatioProduct(totalValue, qtyOut, onHand);
}

/// نص نسبة مخزنة ×100 للعرض (س-117/D-112): 350 → «3.5» و1000 → «10»
/// و275 → «2.75» — بلا أصفار زائدة، والفاصلة نقطة عشرية. السالب
/// سليم تلقائياً (Dart: العلامة مع القسمة الصحيحة والباقي غير السالب).
String formatPercentRate(int rate100) {
  final whole = rate100 ~/ 100;
  final frac = rate100 % 100;
  if (frac == 0) return '$whole';
  if (frac % 10 == 0) return '$whole.${frac ~/ 10}';
  return '$whole.$frac';
}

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

/// أخطاء التحقق — أنواع محمولة بيانات لا رسائل جاهزة (نمط الأطراف
/// والقيود): الواجهة وحدها تقرر الصياغة المعروضة، و
/// [describeInvoiceValidationError] تخدم الاختبارات وصفوف الفشل حصراً.
sealed class InvoiceValidationError {
  const InvoiceValidationError();
}

/// تاريخ ليس ISO «YYYY-MM-DD» صالحاً (D-077 المعتمد).
class InvoiceDateInvalid extends InvoiceValidationError {
  final String dateText;

  const InvoiceDateInvalid(this.dateText);
}

/// مرجع أمر غير موجود (س121) — الأمر المحذوف لا يُرجه فاتورة.
class InvoiceOrderNotFound extends InvoiceValidationError {
  final int orderId;

  const InvoiceOrderNotFound(this.orderId);
}

/// مرجع أمر غير مؤكد — التحويل من المؤكد حصراً (DQ-0707 عرفاً).
class InvoiceOrderNotConfirmed extends InvoiceValidationError {
  final int orderId;
  final String stateLabel;

  const InvoiceOrderNotConfirmed(this.orderId, this.stateLabel);
}

/// سطر فاتورة يتجاوز متبقي الأمر (س121 — الوفاء لا يتجاوز الالتزام)
/// — بنمط مردود «يتجاوز المتبقي من الأصل» حرفاً.
class InvoiceOrderQtyExceedsRemaining extends InvoiceValidationError {
  final int lineIndex;
  final String label;
  final int remainingQtyBase;

  const InvoiceOrderQtyExceedsRemaining(
      this.lineIndex, this.label, this.remainingQtyBase);
}

/// لا صندوق ولا طرف — «نقدي يطلب صندوقاً والآجل يطلب طرفاً»
/// (س-03/س-06/س-07/F-050).
class InvoiceMissingPaymentSide extends InvoiceValidationError {
  const InvoiceMissingPaymentSide();
}

/// عملة غير معرفة — المعروفة في م1: 1 الأساسية و2 الدولار (D-070).
class InvoiceCurrencyInvalid extends InvoiceValidationError {
  final int currencyId;

  const InvoiceCurrencyInvalid(this.currencyId);
}

/// لقطة سعر غير سالبة موجبة، أو عملة الأساسية بلقطة غير محايدة
/// (D-082 معروض: الأساسية دائماً 1,000,000).
class InvoiceFxRateInvalid extends InvoiceValidationError {
  final int fxRate;

  const InvoiceFxRateInvalid(this.fxRate);
}

/// فاتورة بلا أسطر (05 §7-1 روح «قيدان فأكثر» على مستوى المستند).
class InvoiceNoLines extends InvoiceValidationError {
  const InvoiceNoLines();
}

/// كمية سطر صفر أو سالبة (س-03: «كمية غير صحيحة صفر أو سالبة»).
class InvoiceLineQtyInvalid extends InvoiceValidationError {
  final int lineIndex;
  final int qtyBase;

  const InvoiceLineQtyInvalid(this.lineIndex, this.qtyBase);
}

/// سعر سطر سالب (س-06: «سعر أو خصم سالب» — والصفر مشروع «هدية»).
class InvoiceLinePriceInvalid extends InvoiceValidationError {
  final int lineIndex;

  const InvoiceLinePriceInvalid(this.lineIndex);
}

/// خصم سطر سالب أو يتجاوز قيمة السطر (س-06).
/// س237: وصف السطر الحر إلزامي (D-235 — المرحلة ج).
class InvoiceLineDescriptionRequired extends InvoiceValidationError {
  final int lineIndex;

  const InvoiceLineDescriptionRequired(this.lineIndex);
}

/// س237: سعر السطر الحر اليدوي موجب إلزاماً (بيان بلا قيمة لا قيد له).
class InvoiceFreeLinePriceRequired extends InvoiceValidationError {
  final int lineIndex;

  const InvoiceFreeLinePriceRequired(this.lineIndex);
}

class InvoiceLineDiscountInvalid extends InvoiceValidationError {
  final int lineIndex;

  const InvoiceLineDiscountInvalid(this.lineIndex);
}

/// نسبة ضريبة السطر خارج 0..100 (الموجة 6 الدفعة 3/ب — D-306:
/// النسبة المخزنة ×100 في مجال 0..10000) — لقطة السطر تُدقق قبل
/// أي كتابة كنظرتها خصم السطر.
class InvoiceLineTaxRateInvalid extends InvoiceValidationError {
  final int lineIndex;
  final int rate100;

  const InvoiceLineTaxRateInvalid(this.lineIndex, this.rate100);
}

/// نسبة خصم الفاتورة خارج 0..100 (س-06: «يتجاوز إجماليها أو يجعله
/// سالباً» — النسبة المقيَّدة تحقق المنع حسابياً).
class InvoiceDiscountRateInvalid extends InvoiceValidationError {
  final int rate;

  const InvoiceDiscountRateInvalid(this.rate);
}

/// خصم الفاتورة المبلغ سالب أو يتجاوز مجموع الفاتورة، أو اجتمع مع
/// نسبة (D-298/س275 — أحدهما حصراً: المكتوب بالمبلغ يُقيَّد به حرفاً).
class InvoiceDiscountFixedInvalid extends InvoiceValidationError {
  final int? fixedDocMinor;
  final int discountRate;

  const InvoiceDiscountFixedInvalid(this.fixedDocMinor, this.discountRate);
}

/// فاتورة صافيها صفر — لا قيد بلا مبالغ (سطر القيد بصفر مرفوض أصلاً:
/// MoveLineAmountInvalid) فتُرفض المستند قبل أن تولد قيداً مستحيلاً.
class InvoiceZeroTotal extends InvoiceValidationError {
  const InvoiceZeroTotal();
}

/// ─── أخطاء المحرك (تحتاج بيانات القاعدة — تبنيها التخزين من الحقل
/// والسياق): ───

/// فترة التاريخ مقفلة — لا ترحيل فيها (07 §1.5/س-03).
class InvoiceClosedPeriod extends InvoiceValidationError {
  final String dateText;

  const InvoiceClosedPeriod(this.dateText);
}

/// التاريخ خارج كل الفترات — فجوة زمنية (07 §1.5).
class InvoiceNoPeriod extends InvoiceValidationError {
  final String dateText;

  const InvoiceNoPeriod(this.dateText);
}

/// سطر بصنف غير موجود بالمعرف.
class InvoiceItemNotFound extends InvoiceValidationError {
  final int lineIndex;
  final int itemId;

  const InvoiceItemNotFound(this.lineIndex, this.itemId);
}

/// سطر بصنف معطل — «صنف معطل» مرفوض (س-03/س-06) ويحمل عرضه.
class InvoiceItemInactive extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceItemInactive(this.lineIndex, this.itemLabel);
}

/// وحدة السطر ليست الوحدة الأساسية للصنف — الوحدة المرجعية للسطر
/// الأساسية دائماً (س-10: مستوى التعبئة يحمله [InvoiceUnitLevelInvalid]
/// والوحدة المرجعية تبقى للعرض والدمج بالواحدة).
class InvoiceUnitMismatch extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceUnitMismatch(this.lineIndex, this.itemLabel);
}

/// مستوى تعبئة غير صالح بالسطر — لا مستوى بهذا المعرف أو معطل، أو لا
/// يعود لمجموعة الصنف المختارة، أو الصنف بلا مجموعة أصلاً (س-10:
/// التعبئة من مجموعة الصنف حصراً).
class InvoiceUnitLevelInvalid extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceUnitLevelInvalid(this.lineIndex, this.itemLabel);
}

/// الكمية بالأساسية لا تساوي كمية المستوى × عامل المستوى المخزن —
/// اتساق اللقطة س-10: القيمة والتحويل والمخزون على qtyBase والسعر
/// لوحدة الاختيار فلا يمر رقمٌ لا يلتقي حواملُه.
class InvoiceUnitFactorMismatch extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;
  final int qty;
  final int factor;
  final int qtyBase;

  const InvoiceUnitFactorMismatch(
      this.lineIndex, this.itemLabel, this.qty, this.factor, this.qtyBase);
}

/// بضاعة بلا مستودع، أو مستودع غير معرف — «بضاعة بلا مستودع» مرفوضة
/// (س-03).
class InvoiceWarehouseMissing extends InvoiceValidationError {
  final int? warehouseId;

  const InvoiceWarehouseMissing(this.warehouseId);
}

/// طرف غير معرف للآجل (س-04: «بلا طرف مرفوضة»).
class InvoicePartyMissing extends InvoiceValidationError {
  final int partyId;

  const InvoicePartyMissing(this.partyId);
}

/// صندوق غير معرف للنقدي — «صندوق غير معرف» مرفوض (س-03).
class InvoiceBoxMissing extends InvoiceValidationError {
  final int cashBoxId;

  const InvoiceBoxMissing(this.cashBoxId);
}

/// عملة الصندوق لا تطابق عملة الفاتورة — كل صندوق عملته واحدة
/// (05 §3.3) فلا خلط عملات في صندوق ولا حركة بعملة غير عملة صندوقها.
class InvoiceBoxCurrencyMismatch extends InvoiceValidationError {
  final String boxLabel;
  final int boxCurrencyId;
  final int invoiceCurrencyId;

  const InvoiceBoxCurrencyMismatch(
      this.boxLabel, this.boxCurrencyId, this.invoiceCurrencyId);
}

/// مرجع مردود لأصل غير موجود.
class InvoiceOriginalNotFound extends InvoiceValidationError {
  final int originalInvoiceId;

  const InvoiceOriginalNotFound(this.originalInvoiceId);
}

/// مرجع مردود لأصل غير مرحّل — الأصل مستند مالي حي (س-05: الفاتورة
/// الأصلية تبقى مرحّلة كما هي).
class InvoiceOriginalNotPosted extends InvoiceValidationError {
  final int originalInvoiceId;
  final String originalState;

  const InvoiceOriginalNotPosted(this.originalInvoiceId, this.originalState);
}

/// نوع المردود لا يطابق نوع أصله: مردود بيع لأصل بيع ومردود شراء لأصل
/// شراء حصراً.
class InvoiceOriginalKindMismatch extends InvoiceValidationError {
  final int originalInvoiceId;
  final String expectedKindLabel;

  const InvoiceOriginalKindMismatch(this.originalInvoiceId, this.expectedKindLabel);
}

/// كمية مردود تتجاوز المتبقي من الأصل بعد مردوداته المرحّلة
/// (س-05/س-11/F-056: «لا يتجاوز المتبقي»).
class InvoiceReturnQtyExceedsRemaining extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;
  final int remainingQty;

  const InvoiceReturnQtyExceedsRemaining(
      this.lineIndex, this.itemLabel, this.remainingQty);
}

/// كمية خروج تتجاوز رصيد الصنف في مستودعه — منع السالب يفحص قبل الحفظ
/// وقبل الترحيل (س-06/F-042).
class InvoiceStockInsufficient extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;
  final int availableQty;

  const InvoiceStockInsufficient(
      this.lineIndex, this.itemLabel, this.availableQty);
}

/// رد نقدي أو شراء نقدي يفرغ الصندوق تحت الصفر — منع السالب الموحد
/// (05 §7-2/س-11 «منع السالب الموحد — س8»).
class InvoiceBoxInsufficient extends InvoiceValidationError {
  final String boxLabel;
  final int availableBaseMinor;

  const InvoiceBoxInsufficient(this.boxLabel, this.availableBaseMinor);
}

/// فاتورة شراء بسطر خدمة — خريطة العمليات (05 §6/03 §4) تحدد حسابات
/// شراء البضاعة حصراً، وشراء الخدمات يحتاج اختيار حساب مصروف فيُعرض
/// مع دفعة لاحقة (إفصاح نطاق D-079 معروض).
class InvoiceServiceInPurchase extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceServiceInPurchase(this.lineIndex, this.itemLabel);
}

/// بيع تجميعي يزيد على الجاهز بلا وصفة — لا نقص يُفكك بلا مكونات
/// (س-09 روحاً: «وصفة فارغة مرفوضة» / F-034).
class InvoiceBundleRecipeRequired extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceBundleRecipeRequired(this.lineIndex, this.itemLabel);
}

/// مكوّن بضاعة رصيده لا يكفي الكمية المفككة — منع السالب على المكونات
/// يُفحص كل المكونات قبل القبول (س-09/F-042).
class InvoiceBundleComponentInsufficient extends InvoiceValidationError {
  final int lineIndex;
  final String componentLabel;
  final int neededQty;
  final int availableQty;

  const InvoiceBundleComponentInsufficient(
      this.lineIndex, this.componentLabel, this.neededQty, this.availableQty);
}

/// وصفة تجميعي غير صالحة للاستعمال عند البيع — مكوّن معطل أو مفقود
/// أو وصفة مرفوضة بمدققها (السبب نصي يحمله).
class InvoiceBundleInvalid extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;
  final String reason;

  const InvoiceBundleInvalid(this.lineIndex, this.itemLabel, this.reason);
}

/// ترحيل فاتورة ليست مسودة — آلة الحالة (05 §4.1/F-052).
class InvoiceStateNotDraft extends InvoiceValidationError {
  final String currentState;

  const InvoiceStateNotDraft(this.currentState);
}

/// المدقق البنيوي (قبل أي كتابة) — يعيد قائمة الأخطاء (فارغة = سليم)
/// بترتيب التسلسل التدريجي المعتمد: التاريخ ثم المرجع (للمردود) ثم جهة
/// الدفع ثم العملة واللقطات ثم الأسطر سطراً سطراً (الكمية ثم السعر ثم
/// الخصم) ثم الخصم الكلي ثم الصافي. فحوص المخزون والصندوق والأصل
/// والفترة شأن المحرك (تحتاج القاعدة) — وأنواعه أعلاه.
List<InvoiceValidationError> validateInvoiceDraftStructure(
  InvoiceDraft draft, {
  bool requireBaseFxIdentity = true,
}) {
  final errors = <InvoiceValidationError>[];
  if (!isValidIsoDate(draft.dateText)) {
    errors.add(InvoiceDateInvalid(draft.dateText));
  }
  // D-253 (نسخ س-05/س-11/F-056): مردود بلا أصل جائز بعد اليوم —
  // لا خطأ بنية بغياب الأصل، وقواعد الأصل القائمة (النوع المطابق
  // والمرحّل والمتبقي ولقطة التكلفة) باقية عند وجوده حصراً — والقيمة
  // عند غيابه حكم المحرك المعتمد D-256 (المتوسط المرجح الجاري والفرق
  // على 58 فروق التكلفة).
  if (draft.cashBoxId == null && draft.partyId == null) {
    errors.add(const InvoiceMissingPaymentSide());
  }
  // س-أ1 (س323 — قرار المالك): الفوترة مفتوحة لكل عملات الجدول
  // (F-120/D-194) — البنية تفحص الموجب حصراً، وفحص الوجود بجدول
  // العملات شأن المحرك بالقاعدة (D-070 القديم الذي حصرها بالعملتين
  // 1 و2 مُلغى بتقاطع القرارين وبكلمته).
  if (draft.currencyId <= 0) {
    errors.add(InvoiceCurrencyInvalid(draft.currencyId));
  }
  if (draft.fxRate <= 0 ||
      (requireBaseFxIdentity &&
          draft.currencyId == 1 &&
          draft.fxRate != baseCurrencyFxRate)) {
    errors.add(InvoiceFxRateInvalid(draft.fxRate));
  }
  if (draft.lines.isEmpty) {
    errors.add(const InvoiceNoLines());
  }
  for (var i = 0; i < draft.lines.length; i++) {
    final line = draft.lines[i];
    // س237 (D-235): السطر الحر — وصفه إلزامي وسعره اليدوي موجب فلا
    // سطر حر بلا بيان ولا سعر (وسائر فحوص السطر تجرى عليه كما هي).
    if (line.isFree) {
      if (line.description == null || line.description!.trim().isEmpty) {
        errors.add(InvoiceLineDescriptionRequired(i));
      }
      if (line.unitPriceMinor <= 0) {
        errors.add(InvoiceFreeLinePriceRequired(i));
      }
    }
    if (line.qtyBase <= 0) {
      errors.add(InvoiceLineQtyInvalid(i, line.qtyBase));
      continue;
    }
    // سطر بمستوى تعبئة: كمية المستوى نفسها موجبة حصراً — والتحويل
    // بعامل المستوى فحص مرجعي شأن المحرك (القاعدة حاملة العامل).
    if (line.qty != null && line.qty! <= 0) {
      errors.add(InvoiceLineQtyInvalid(i, line.qty!));
      continue;
    }
    if (line.unitPriceMinor < 0) {
      errors.add(InvoiceLinePriceInvalid(i));
      continue;
    }
    // ن-31 (س321): الخصم يقارن بقيمة السطر قبل الخصم — الكمية بوحدة
    // الاختيار × سعر وحدة الاختيار — لا بـgrossDocMinor (القيمة بعده)
    // وإلا رُفض كل خصم فوق 50% وخصم 100% دوماً (علة الأصل).
    if (line.discountMinor < 0 ||
        line.discountMinor > (line.qty ?? line.qtyBase) * line.unitPriceMinor) {
      errors.add(InvoiceLineDiscountInvalid(i));
    }
    // الموجة 6 الدفعة 3/ب (D-306/D-307): لقطة نسبة الضريبة تُدقق
    // كنظيرتها خصم السطر — مجال 0..10000 (×100) قبل أي كتابة.
    if (line.taxRate < 0 || line.taxRate > 10000) {
      errors.add(InvoiceLineTaxRateInvalid(i, line.taxRate));
    }
  }
  if (draft.discountRate < 0 || draft.discountRate > 10000) {
    errors.add(InvoiceDiscountRateInvalid(draft.discountRate));
  }
  // D-298 (س275): خصم الفاتورة مبلغاً — موجب لا يتجاوز المجموع، وحصراً
  // متبادلاً مع النسبة (أحدهما حصراً فمبلغ المالك هو المقيَّد حرفاً).
  final fixedDiscount = draft.discountFixedDocMinor;
  if (fixedDiscount != null) {
    var grossSum = 0;
    for (final l in draft.lines) {
      grossSum += l.grossDocMinor;
    }
    if (fixedDiscount < 0 ||
        fixedDiscount > grossSum ||
        (fixedDiscount > 0 && draft.discountRate > 0)) {
      errors.add(
          InvoiceDiscountFixedInvalid(fixedDiscount, draft.discountRate));
    }
  }
  if (errors.isEmpty) {
    final totals = computeInvoiceTotals(draft);
    if (totals.totalDocMinor <= 0) {
      errors.add(const InvoiceZeroTotal());
    }
  }
  return errors;
}

/// الوصف العربي لأخطاء التحقق — يخدم الاختبارات ورسائل الفشل في جولة
/// التنفيذ حصراً؛ الواجهة حرية صياغتها (نمط س-36: رسالة واحدة أول خطأ).
String describeInvoiceValidationError(InvoiceValidationError error) {
  switch (error) {
    case InvoiceLineDescriptionRequired(:final lineIndex):
      return 'وصف السطر الحر إلزامي (السطر ${lineIndex + 1})';
    case InvoiceFreeLinePriceRequired(:final lineIndex):
      return 'سعر السطر الحر موجب إلزاماً (السطر ${lineIndex + 1})';
    case InvoiceDateInvalid(:final dateText):
      return 'التاريخ «$dateText» ليس بتاريخ صالح (YYYY-MM-DD)';
    case InvoiceMissingPaymentSide():
      return 'لا صندوق ولا طرف — النقدي يطلب صندوقاً والآجل يطلب طرفاً';
    case InvoiceCurrencyInvalid(:final currencyId):
      // س-أ1 (س323): الرسالة بلسان الجدول المفتوح لا العملتين.
      return 'عملة غير معرفة بجدول العملات (المعرف $currencyId) — '
          'أضفها من شاشة العملات أو اختر عملة قائمة';
    case InvoiceFxRateInvalid(:final fxRate):
      return 'لقطة السعر «$fxRate» غير صالحة — موجبة، ولعملة الأساسية 1,000,000 دائماً';
    case InvoiceNoLines():
      return 'الفاتورة بلا أسطر — سطر واحد فأكثر';
    case InvoiceLineQtyInvalid(:final lineIndex, :final qtyBase):
      return 'السطر ${lineIndex + 1}: الكمية «$qtyBase» صفر أو سالبة';
    case InvoiceLinePriceInvalid(:final lineIndex):
      return 'السطر ${lineIndex + 1}: السعر سالب — والصفر مشروع';
    case InvoiceLineDiscountInvalid(:final lineIndex):
      return 'السطر ${lineIndex + 1}: الخصم سالب أو يتجاوز قيمة السطر';
    case InvoiceLineTaxRateInvalid(:final lineIndex, :final rate100):
      // الموجة 6 الدفعة 3/ب — النسبة المخزنة ×100 كنظيرتها خصم الفاتورة.
      return 'السطر ${lineIndex + 1}: نسبة الضريبة $rate100 خارج 0..10000 '
          '(المخزنة ×100)';
    case InvoiceDiscountRateInvalid(:final rate):
      // النسبة مخزنة ×100 (س-117/D-112) فتُعرض مقسومة لقيمتها الإنسانية.
      return 'نسبة خصم الفاتورة «${formatPercentRate(rate)}» خارج 0..100';
    case InvoiceDiscountFixedInvalid(:final fixedDocMinor, :final discountRate):
      if (fixedDocMinor != null && fixedDocMinor < 0) {
        return 'خصم الفاتورة مبلغاً «$fixedDocMinor» سالب';
      }
      if (discountRate > 0) {
        return 'خصم الفاتورة اجتمع مبلغاً ونسبة — أحدهما حصراً';
      }
      return 'خصم الفاتورة مبلغاً «$fixedDocMinor» يتجاوز مجموع الفاتورة';
    case InvoiceZeroTotal():
      return 'صافي الفاتورة صفر — لا قيد بلا مبالغ';
    case InvoiceClosedPeriod(:final dateText):
      return 'فترة التاريخ «$dateText» مقفلة — لا ترحيل فيها';
    case InvoiceNoPeriod(:final dateText):
      return 'التاريخ «$dateText» خارج كل الفترات المالية المفتوحة';
    case InvoiceItemNotFound(:final lineIndex, :final itemId):
      return 'السطر ${lineIndex + 1}: لا صنف بالمعرف $itemId';
    case InvoiceItemInactive(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: الصنف «$itemLabel» معطل';
    case InvoiceUnitMismatch(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: وحدة السطر ليست الوحدة الأساسية للصنف «$itemLabel»';
    case InvoiceUnitLevelInvalid(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: وحدة التعبئة للصنف «$itemLabel» غير صالحة — المستوى لا يعود لمجموعة الصنف';
    case InvoiceUnitFactorMismatch(
        :final lineIndex,
        :final itemLabel,
        :final qty,
        :final factor,
        :final qtyBase
      ):
      return 'السطر ${lineIndex + 1}: كمية «$itemLabel» بالأساسية ($qtyBase) لا تساوي $qty × $factor — التحويل بعامل المستوى';
    case InvoiceServiceInPurchase(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: الخدمة «$itemLabel» لا تُشترى بفاتورة شراء في هذه الدفعة — حساب المصروف يُعرض لاحقاً';
    case InvoiceBundleRecipeRequired(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: بيع «$itemLabel» يزيد على رصيده '
          'الجاهز بلا وصفة مكونات — النقص يُفكك بوصفة';
    case InvoiceBundleComponentInsufficient(
        :final lineIndex,
        :final componentLabel,
        :final neededQty,
        :final availableQty
      ):
      return 'السطر ${lineIndex + 1}: الفكك يحتاج «$componentLabel» '
          '$neededQty والرصيد $availableQty — منع السالب على المكونات';
    case InvoiceBundleInvalid(:final lineIndex, :final itemLabel, :final reason):
      return 'السطر ${lineIndex + 1}: وصفة «$itemLabel» غير صالحة للاستعمال — $reason';
    case InvoiceWarehouseMissing(:final warehouseId):
      return 'بضاعة بلا مستودع معرف (المعرف ${warehouseId ?? 'فارغ'})';
    case InvoicePartyMissing(:final partyId):
      return 'لا طرف بالمعرف $partyId — الفاتورة الآجلة تولد ذمة لا تعلق على مجهول';
    case InvoiceBoxMissing(:final cashBoxId):
      return 'لا صندوق بالمعرف $cashBoxId — صندوق غير معرف مرفوض';
    case InvoiceBoxCurrencyMismatch(
        :final boxLabel,
        :final boxCurrencyId,
        :final invoiceCurrencyId
      ):
      return 'الصندوق «$boxLabel» عملته ($boxCurrencyId) لا تطابق عملة الفاتورة ($invoiceCurrencyId) — كل صندوق عملته واحدة';
    case InvoiceOriginalNotFound(:final originalInvoiceId):
      return 'لا فاتورة أصل بالمعرف $originalInvoiceId';
    case InvoiceOriginalNotPosted(:final originalInvoiceId, :final originalState):
      return 'الأصل بالمعرف $originalInvoiceId حالته «$originalState» — المرجع لأصل مرحّل حصراً';
    case InvoiceOriginalKindMismatch(
        :final originalInvoiceId,
        :final expectedKindLabel
      ):
      return 'مردود لأصل بالمعرف $originalInvoiceId ليس $expectedKindLabel — نوع المردود يطابق أصله';
    case InvoiceReturnQtyExceedsRemaining(
        :final lineIndex,
        :final itemLabel,
        :final remainingQty
      ):
      return 'السطر ${lineIndex + 1}: كمية «$itemLabel» تتجاوز المتبقي ($remainingQty) بعد مردودات سابقة';
    case InvoiceOrderNotFound(:final orderId):
      return 'الأمر بالمعرف $orderId غير موجود';
    case InvoiceOrderNotConfirmed(:final orderId, :final stateLabel):
      return 'الأمر بالمعرف $orderId حالته «$stateLabel» — التحويل من الأمر المؤكد حصراً';
    case InvoiceOrderQtyExceedsRemaining(
        :final lineIndex,
        :final label,
        :final remainingQtyBase
      ):
      return 'السطر ${lineIndex + 1}: كمية «$label» تتجاوز متبقي الأمر ($remainingQtyBase)';
    case InvoiceStockInsufficient(
        :final lineIndex,
        :final itemLabel,
        :final availableQty
      ):
      return 'السطر ${lineIndex + 1}: كمية «$itemLabel» تتجاوز رصيد المستودع ($availableQty) — منع السالب';
    case InvoiceBoxInsufficient(:final boxLabel, :final availableBaseMinor):
      return 'رصيد الصندوق «$boxLabel» ($availableBaseMinor) لا يكفي — منع السالب الموحد';
    case InvoiceStateNotDraft(:final currentState):
      return 'الفاتورة حالتها «$currentState» — الترحيل للمسودة حصراً';
  }
}

/// رفض مدقق الفواتير — يحمل الأخطاء النوعية (نمط LedgerValidationException
/// للقيود) وأوصافها العربية تخدم صفوف فشل التنفيذ حصراً.
class InvoiceValidationException implements Exception {
  final List<InvoiceValidationError> errors;

  const InvoiceValidationException(this.errors);

  @override
  String toString() =>
      'رفض مدقق الفواتير: ${errors.map(describeInvoiceValidationError).join('؛ ')}';
}
