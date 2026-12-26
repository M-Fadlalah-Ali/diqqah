/// السندات والصناديق في دِقَّة — دفعة م1 الخامسة، المنطق النقي حصراً بلا
/// Flutter ولا Drift (F-010، 07 §1.8).
///
/// المرجع الحاكم الموثق (README-v2.01 §3):
/// - 05 §4.2: السند `voucher` kind(receipt/payment) برقمه وصندوقه ومبلغه،
///   وصفوف المطابقة `voucher_allocation` **تشغيلية جزء لا يتجزأ من السند
///   الذي ولّده** (م-21/D-042) — والمطابقة «يدوياً أو آلياً بالأقدمية مع
///   إمكانية التعديل» ويجوز أن يبقى سند بلا مطابقة = «رصيد مقدّم» (س5).
/// - 06 §4 (س-12..س-17): القبض الطرفي 111x مدين / 112 دائن والدفع الطرفي
///   211 مدين / 111x دائن، والقبض بغير طرف على حساب مباشر (311 ضخ رأس
///   مال — س-13) والدفع بغير طرف (321 مسحوبات أو 54x مصروفات — س-15)،
///   والتحويل بين الصناديق (س-16/F-068) وتسوية الصندوق على 57 (س-17/F-067).
/// - D-105 (دفعة 8 س39): مصطلح «سند دفع» في كل إشارة إلى السند بلفظ
///   المالك «تعديل سند الصرف فقط إلى سند دفع، وليس كل كلمة صرف إلى دفع
///   إلا إن كان المقصود بها الإشارة إلى سند الصرف» — والقيمة التخزينية
///   `payment` لا تتغير فلا ترحيل بيانات، والبيانات القديمة كما هي.
/// - 03 §3: كل صندوق جديد يُنشأ معه حساب ورقي (1112, 1113...) — تنفيذ
///   D-086، و03 §4: خريطة عمليات السندات حرفاً.
/// - F-123/D-085: فروق العملة المحققة عند السداد بقيد آلي — 55 خسائر
///   مديناً أو 44 أرباحاً دائناً، فتصفو ذمة الطرف بالأساسية حرفاً.
/// - F-063/D-084: «مدفوعة/جزئية» تُشتق آلياً بالمطابقات حصراً لا ضبطاً
///   يدوياً؛ والمطبَّق بعملة الفاتورة وبلقطتها، وآخر مطابقة لكل فاتورة
///   تمتص فارق التقريب (نمط D-067: لا غبار تقريب).
/// - 07 §1.9: الترقيم متصل بلا إعادة استخدام ولا فجوة — «سند قبض
///   2026/000001» باسم النوع الكامل (م-44) وأنواع تسلسل جديدة للسندات
///   والتحويل والتسوية.
///
/// سيناريوهات الدفعة س-61..س-70 (06 §1-و): مقترحة وبُنيت عليها حصراً —
/// بانتظار اعتماد المالك أو تعديلها (عرف الدفعات: الصدق أولاً).

import '../invoice/invoice.dart' show baseCurrencyFxRate, convertToBaseMinor;
import '../../common/dates.dart' show isValidIsoDate;
import '../../money/money.dart'
    show MessageCurrency, messageMinorAmount;
import '../../money/currencies.dart' show displayRateToBase;

export '../invoice/invoice.dart' show baseCurrencyFxRate, convertToBaseMinor;
// ن-66: المقياس صار من مصدره الواحد لا من الفاتورة — الاسم للعقد لا للملف.
export '../../money/money.dart' show fxRateScale;

// س325 (موجة التنظيم): أجزاء المكتبة الواحدة — الأخطاء منفصلة (نمط IV-11) والمدقق بعده — والسلوك والعقد نفسهما.
part 'voucher_errors.dart';
part 'voucher_validation.dart';
// س405 (ب-4 — قوالب السندات): وحدة مستقلة بمكتبتها الواحدة لا جزءاً —
// فالقالب كيان مستقل عن السند (سند نصف جاهز يتكرر عبر الزمن) لا
// مسودة سند، واجتماع إعلانيهما بمكتبة واحدة يجمع التصدير سطراً واحداً.
part 'voucher_templates.dart';


/// نوع السند (05 §4.2): قبض أو دفع — والاتجاه يحدد أرجل القيد وجهة حركة
/// الصندوق: القبض «داخل» والدفع «خارج» (س-12/س-14).
enum VoucherKind {
  receipt('receipt', 'سند قبض'),
  payment('payment', 'سند دفع');

  final String storageValue;
  final String label;

  const VoucherKind(this.storageValue, this.label);

  static VoucherKind fromStorage(String value) {
    for (final k in VoucherKind.values) {
      if (k.storageValue == value) return k;
    }
    throw ArgumentError('نوع سند غير معروف: $value');
  }

  bool get isReceipt => this == receipt;
}

/// مفتاح التسلسل السنوي لترقيم السندات (05 §5/نمط D-080): لكل نوع سند
/// تسلسله — وسان عرضه بمفاتيح الشل (doc_labels — س369).
String voucherSequenceKind(VoucherKind kind) => switch (kind) {
      VoucherKind.receipt => 'voucher_receipt',
      VoucherKind.payment => 'voucher_payment',
    };

/// اتجاه تسوية الصندوق (س-17/F-067): العجز مدين به على 57 والزيادة دائنة
/// به — الحساب الواحد للعجز والزيادة (س8).
enum CashAdjustmentDirection {
  shortage('shortage', 'عجز'),
  overage('overage', 'زيادة');

  final String storageValue;
  final String label;

  const CashAdjustmentDirection(this.storageValue, this.label);

  static CashAdjustmentDirection fromStorage(String value) {
    for (final d in CashAdjustmentDirection.values) {
      if (d.storageValue == value) return d;
    }
    throw ArgumentError('اتجاه تسوية غير معروف: $value');
  }
}

/// صف مطابقة خام كما يخرج من التوزيع الآلي أو التعديل اليدوي (05 §4.2).
///
/// - [invoiceId] فاتورة الطرف المرحّلة نفسه (سند قبض على بيعاته وسند دفع
///   على مشترياته) — وبعملة السند نفسها (D-084 معروض).
/// - [appliedDocMinor] المطبَّق **بعملة الفاتورة** — عمود تنفيذي
///   `applied_doc_minor` بجانب `applied_base_minor` المفاهيمي (05 §4.2
///   يعدد الجوهرية لا الحصرية — نمط D-079). والمكافئ الأساسي يُحسب
///   بلقطة الفاتورة عند الترحيل فتصفو الذمة حرفاً.
class VoucherAllocationDraft {
  final int invoiceId;
  final int appliedDocMinor;

  /// ن-78 (م10): رقم الفاتورة الظاهر — تحمله المسودة من صف المرشحين
  /// فتذكر رسائل المدقق رقمَ فاتورته لا معرفها الداخلي. والغائب
  /// (بذور الاختبارات القائمة ومسارات بلا مرشحين) يُبقي الرسالة
  /// بالمعرف الخام الصادق كما كانت.
  final String? invoiceNumber;

  const VoucherAllocationDraft({
    required this.invoiceId,
    required this.appliedDocMinor,
    this.invoiceNumber,
  });
}

/// مسودة سند خام — ما يُدقق قبل أي كتابة (نمط الفواتير والقيود).
///
/// السند دائماً على صندوق (05 §4.2: `cash_box_id` إلزامي) وعملته عملة
/// صندوقه (س-03 نفسها)، والطرف والحساب المباشر حصريان: طرفي مطابَق
/// (س-12/س-14) أو بغير طرف على حساب مباشر (س-13/س-15).
class VoucherDraft {
  final VoucherKind kind;

  /// تاريخ العملية ISO «YYYY-MM-DD» (D-077 المعتمد).
  final String dateText;

  /// طرف السند الطرفي — العميل للقبض والمورد للدفع.
  final int? partyId;

  /// الحساب المباشر للسند بغير طرف: 311 ضخ رأس مال، 321 مسحوبات،
  /// 54x مصروف تشغيلي (س-13/س-15) — ويُرفض أن يكون حساب صندوق.
  final int? directAccountId;

  final int cashBoxId;

  /// عملة السند = عملة صندوقه — 1 الأساسية (D-066) و2 الدولار (D-070).
  final int currencyId;

  /// لقطة السعر لحظة السند (F-122/D-082) — الأساسية 1,000,000 دائماً.
  final int fxRate;

  /// المبلغ الكلي بوحدة صغرى من عملة السند — والفائض غير المطابق يبقى
  /// «رصيداً مقدّماً» على ذمة الطرف (س-12/س5).
  final int amountDocMinor;

  /// الوصف اختياري — وسبب التسوية الخاصة به إلزامي في مستند تسوية الصندوق.
  final String? narration;

  /// المطابقات المقترحة آلياً أو المعدلة يدوياً — تُثبت عند الترحيل.
  final List<VoucherAllocationDraft> allocations;

  const VoucherDraft({
    required this.kind,
    required this.dateText,
    this.partyId,
    this.directAccountId,
    required this.cashBoxId,
    this.currencyId = 1,
    this.fxRate = baseCurrencyFxRate,
    required this.amountDocMinor,
    this.narration,
    this.allocations = const [],
  });

  /// مجموع المطبَّق بعملة السند.
  int get appliedDocTotal {
    var total = 0;
    for (final a in allocations) {
      total += a.appliedDocMinor;
    }
    return total;
  }

  /// الفائض غير المطابق — «رصيد مقدّم» على الذمة (س-12/س5).
  int get unappliedDocMinor => amountDocMinor - appliedDocTotal;
}

/// حصيلة ترحيل سلسلة السندات (س403 ب-2): السندات المرحّلة بمعرفاتها
/// وأرقامها المستقلة المتتالية — كل سطر سند تام برقم مستقل (قرار الجولة
/// الثانية (202)) — فالعدد ونطاق الأرقام (من الأول إلى الأخير) لسان
/// رسالة النجاح (ضمان (هـ) «رسالة نجاح تعرض نطاق الأرقام»).
class VoucherChainPosted {
  /// معرفات السندات المرحّلة بترتيب أسطرها.
  final List<int> voucherIds;

  /// أرقام السندات المرحّلة بترتيب أسطرها (متتالية لنوعها الواحد).
  final List<String> numbers;

  const VoucherChainPosted({
    required this.voucherIds,
    required this.numbers,
  });

  /// عدد أسطر السلسلة المرحّلة.
  int get count => numbers.length;

  /// رقم أول سند بالسلسلة (وفي الأحادية هو آخرها كذلك).
  String get firstNumber => numbers.first;

  /// رقم آخر سند بالسلسلة.
  String get lastNumber => numbers.last;
}

/// حصيلة ترحيل سلسلة التحويلات (س404 ب-3 — بأمر المالك «انتقل إلى
/// تنفيذ ب-3»): التحويلات المرحّلة بمعرفاتها وأرقامها المستقلة
/// المتتالية — كل سطر تحويل تام برقم مستقل من تسلسله (box_transfer)،
/// بعرف سلسلة السندات س403 نفسه — فالعدد ونطاق الأرقام لسان رسالة
/// النجاح (ضمان (هـ) بعرف ب-2) — ووسم تعقب واحد لأسطرها كلها
/// (حقل chain_uuid بسجل التحويل — ترحيلة v51).
class TransferChainPosted {
  /// معرفات التحويلات المرحّلة بترتيب أسطرها.
  final List<int> transferIds;

  /// أرقام التحويلات المرحّلة بترتيب أسطرها (متتالية لتسلسلها الواحد).
  final List<String> numbers;

  const TransferChainPosted({
    required this.transferIds,
    required this.numbers,
  });

  /// عدد أسطر السلسلة المرحّلة.
  int get count => numbers.length;

  /// رقم أول تحويل بالسلسلة (وفي الأحادية هو آخرها كذلك).
  String get firstNumber => numbers.first;

  /// رقم آخر تحويل بالسلسلة.
  String get lastNumber => numbers.last;
}
