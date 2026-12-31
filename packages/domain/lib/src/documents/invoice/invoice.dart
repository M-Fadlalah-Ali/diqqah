import '../../money/money.dart'
    show fxRateScale, MessageCurrency, messageMinorAmount;
import '../../money/currencies.dart' show displayRateToBase;
import '../../common/dates.dart' show isValidIsoDate;

// س325 (موجة التنظيم): أجزاء المكتبة الواحدة — النموذج هنا والأخطاء المنفصلة (IV-11) والمدقق — والسلوك والعقد نفسهما.
part 'invoice_lines.dart';
part 'invoice_errors.dart';
part 'invoice_validation.dart';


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

  /// س483 (IS-9): رقم المستند الأصلي المعروض — كان معرّف القاعدة
  /// الداخلي يُعرض للبائع فيقرأ رقماً لا يعرفه. الفارغ (أصل بلا رقم
  /// محفوظ) يرجع للمعرّف عرفاً صادقاً.
  final String originalNumber;

  /// نوع الأصل كما قرأ القاعدة — ولسان الورقة منه.
  final InvoiceKind originalKind;
  final int? partyId;
  final String? partyName;
  final int? warehouseId;
  final int currencyId;
  final List<InvoiceReturnSeedLine> lines;

  const InvoiceReturnSeed({
    required this.originalId,
    this.originalNumber = '',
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
/// فاتورة تسلسله — وسان عرضه بمفاتيح الشل (doc_labels — س369).
String invoiceSequenceKind(InvoiceKind kind) => switch (kind) {
      InvoiceKind.sale => 'invoice_sale',
      InvoiceKind.purchase => 'invoice_purchase',
      InvoiceKind.saleReturn => 'invoice_sale_return',
      InvoiceKind.purchaseReturn => 'invoice_purchase_return',
    };

/// مقياس اللقطة الصرفية المكبَّرة (D-082 معروض): fx_rate يمثل «كم وحدة
/// صغرى من العملة الأساسية مقابل وحدة صغرى واحدة من عملة المستند»
/// مضروباً في 10^6. عملة الأساسية لقطتها 1,000,000 دائماً (تحويل محايد).

/// لقطة عملة الأساسية — تحويل محايد تخزيناً لا حساباً (D-082 معروض).
const int baseCurrencyFxRate = fxRateScale;

/// ن-70 (م8-4): السقوف العليا لمدخلات أسطر المستند — حارس الخانة
/// الزائدة (15000 بدل 1500) يضيّق نافذة تجاوز الأعداد الضخمة قبل
/// ن-32 أصلاً: بسط السطر (كمية × سعر) دون 10^18 فلا يبلغ مدار
/// BigInt الموثق بسليم المدخلات. مقترحات موثقة بيد المالك — كلٌّ
/// ثابت سطر واحد يُعدَّل بكلمة:
/// - سعر السطر: 10^12 وحدة صغرى (عين سقف سعر البطاقة بم8-2 فمقياس
///   السعر واحد)،
/// - كمية السطر: 10^6 وحدة أساسية (مليون وحدة بالسطر الواحد)،
/// والمحصّل 10^6 × 10^12 = 10^18 دون سقف int64 (~9.2×10^18).
/// (النسبة والخصم مسدودان من قواعدهما القائمة: نسبة 0..100
/// (س-117/D-112) وخصم السطر ≤ قيمة السطر (ن-31) وخصم الفاتورة
/// ≤ مجموعها (D-298) فسقفاهما أعمال لا أرقام.)
const int kMaxInvoiceLinePriceMinor = 1000000000000;
const int kMaxInvoiceLineQtyBase = 1000000;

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
