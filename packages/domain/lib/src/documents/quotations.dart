/// عروض الأسعار بيعاً وشراءً — الوعد قبل الالتزام (docs/21 v1.10/D-254).
///
/// تفعيل الوحدة بقرار المالك D-254 («عرض السعر وحدةً كاملة — لا تأجيل»)
/// ثم جلسة التصميم المصغرة docs/21 التي قرأها المالك وأجاب أسئلتها
/// الخمسة (D-263..D-267 س245) ثم كلمته س246 «بالنسبة للمعلق اقترح علي
/// في التنفيذ وأنا أراجعك» — فاعتمد تفصيلا الصلاحية (§2: مدخل أيام
/// والانتهاء محسوب معروض وانتقاء التقويم يعمل عكسه والافتراض 10 أيام)
/// والتحويل الجزئي (§3/1: يبقى «مقبولاً» تُعلَّم بنوده المحوَّلة حتى
/// اكتمال آخر بنده أو إغلاقه بكلمة صريحة) — فكُتبت الشيفرة عليها.
///
/// العرض وعدٌ لا التزام محاسبي: **لا قيد ولا حركة مخزون ولا رقم دفتري
/// أبداً** (docs/21 §1 و§4/4) — الحساب يبدأ من الفاتورة وحدها، والعرض
/// باب الدورة الأنظف: نَعِدُ قبل أن نَلتزم.
///
/// **الجهتان معاً (D-263 — كلمة المالك «البيع والشراء معاً»)**: عرض
/// البيع وثيقة نصدرها إلى الزبون، وعرض الشراء (RFQ — طلب عرض أسعار
/// من الموردين) مرآتها من الجهة الأخرى — آلة الحالات واحدة والبنية
/// واحدة والتمييز بعمود الاتجاه بنمط الطلبات ذاته.
///
/// آلة الحالات الست (docs/21 §2): مسودة ← مُرسَل ← مقبول/مرفوض/منتهي،
/// والمحوَّل من المقبول وحده — بأربع قواعد:
/// 1. لا انتقال إلا أماماً: لا قبول إلا بعد إرسال، ولا تحويل إلا بعد
///    قبول، والطرف النهائي لا يتحرك أبداً.
/// 2. التعديل والحذف للمسودة وحدها: ما خرج للطرف لا يُمسّ (السجل
///    تراكمي — التراجع الصحيح وثيقة جديدة لا كتب فوق القديمة).
/// 3. الرقم عند الإرسال من التسلسل السنوي الواحد داخل المعاملة فلا
///    يُحرق رقم عند الرفض (نمط الطلبات 07 §1.9).
/// 4. الصلاحية بفحص خامل عند القراءة: اجتياز تاريخ الصلاحية ينقل
///    «المُرسَل» إلى «منتهي» لحظة قراءته — لا مؤقتات خلفية (عرف
///    المشروع: لا خلفيات).
///
/// **الفرق بين «مقبول» و«محوَّل» (جواب سؤال المالك س245)**: «مقبول»
/// اتفاقٌ مسجَّل — قال الطرف نعم فيبقى العرض وثيقة الحقيقة الحية تنتظر
/// لحظة إنشاء الطلب التي تختارها أنت؛ و«محوَّل» وثيقةٌ وُلدت — الطلب
/// حقيقة موجودة تحمل البنود والمسؤولية والعرض تقاعد قراءةً. فالأول
/// وعدٌ صُدِّق، والثاني وعدٌ أثمر.
library;

import '../common/dates.dart'
    show isValidIsoDate, addCalendarDays, calendarDaysBetween;
import 'invoice/invoice.dart'
    show kMaxInvoiceLinePriceMinor, baseCurrencyFxRate;
import 'orders.dart';

/// اتجاه العرض — عمود الطلبات ذاته (D-263): عرض بيع لزبون وعرض شراء
/// (RFQ) لمورد، والتحويل يوّلد أمراً بجهته (لا انعكاس اتجاه).
typedef QuotationDirection = OrderDirection;

/// حالة العرض (docs/21 §2 — صريحة لا عامة). القيم التخزينية إنجليزية
/// والعرض بترجمتها العربية — نمط الحالات القائمة.
enum QuotationState {
  draft('draft', 'مسودة'),
  sent('sent', 'مُرسَل'),
  accepted('accepted', 'مقبول'),
  rejected('rejected', 'مرفوض'),
  expired('expired', 'منتهي'),
  converted('converted', 'محوَّل');

  final String storageValue;
  final String label;

  const QuotationState(this.storageValue, this.label);

  static QuotationState fromStorage(String value) {
    for (final s in QuotationState.values) {
      if (s.storageValue == value) return s;
    }
    throw ArgumentError('حالة عرض غير معروفة: $value');
  }

  /// الطرفان... بل الأطراف النهائية الثلاثة — لا انتقال منها أبداً
  /// (docs/21 §2: المرفوض والمنتهي والمحوَّل نهايات قراءة فقط).
  bool get isTerminal =>
      this == rejected || this == expired || this == converted;
}

/// الانتقالات المسموحة — الخريطة هي القانون الوحيد (قاعدة 1: لا انتقال
/// إلا أماماً — ولا تحويل إلا بعد قبول فلا قفزة من «مُرسَل» إلى «محوَّل»).
const Map<QuotationState, Set<QuotationState>> allowedQuotationTransitions =
    <QuotationState, Set<QuotationState>>{
  QuotationState.draft: {QuotationState.sent},
  QuotationState.sent: {
    QuotationState.accepted,
    QuotationState.rejected,
    QuotationState.expired,
  },
  QuotationState.accepted: {QuotationState.converted},
  QuotationState.rejected: {},
  QuotationState.expired: {},
  QuotationState.converted: {},
};

/// هل الانتقال مسموح؟ النقي والقرار الوحيد — الواجهة تعطل زراً لا
/// انتقال له، والتخزين يرفض ما خالفه (حرسان طبقةً طبقة).
bool isQuotationTransitionAllowed(QuotationState from, QuotationState to) =>
    allowedQuotationTransitions[from]?.contains(to) ?? false;

/// ═══ الصلاحية (D-264 — كلمة المالك «قابلة للتعديل، ولنجعلها أسبوعاً
/// أو 10 أيام» وسؤاله عن المدخل) ═══

/// حدا الصلاحية بالأيام — يوماً واحداً أدنى وسنة كاملة أقصى: حرس مدخل
/// صادق بلا سقف مفتوح ولا صفر بلا معنى.
const int kQuotationMinValidityDays = 1;
const int kQuotationMaxValidityDays = 365;

/// الافتراض المقترح المعتمد تنفيذاً — 10 أيام من كلمة المالك «أسبوعاً
/// أو 10 أيام» (docs/21 §2: المقترح 10 بمدخل أيام، وبكلمة المالك س246
/// «اقترح علي في التنفيذ» اعتمد).
const int kQuotationDefaultValidityDays = 10;

/// الانتهاء المحسوب من تاريخ العرض وعدد أيام صلاحيته (D-264: المدخل
/// أيام والانتهاء محسوب معروض لحظياً بجوار المدخل) — تاريخ العرض يومَ
/// الإرسال نفسُه من الصلاحية فاليوم صفر والانتهاء بعد `validityDays`
/// يوماً كاملاً («10 أيام ← ينتهي 2026-12-12»).
String computeValidUntil(String quoteDateIso, int validityDays) {
  // ن-66 (المدقق الثامن): تقويم حقيقي قبل الحساب — و[addCalendarDays]
  // (ن-63): إضافة تقويمية لا جمع Duration ساعات عبر التوقيت الصيفي
  // فلا يزحزح الانتهاء يوماً صامتاً بحدود الساعة.
  if (!isValidIsoDate(quoteDateIso)) {
    throw ArgumentError(
        'تاريخ عرض غير صالح: «$quoteDateIso» — لا اختراع لتاريخ لم يُفهم');
  }
  return addCalendarDays(quoteDateIso, validityDays);
}

/// العكس بابُ التقويم (D-264: انتقاء التقويم يُدخل التاريخ مباشرة
/// فيُحسب عدد الأيام عكسه، فالبابان مفتوحان والاثنان متفقان دائماً):
/// عدد الأيام من تاريخ العرض إلى تاريخ الانتهاء المختار.
int validityDaysBetween(String quoteDateIso, String validUntilIso) {
  // ن-66: الباب العكسي بالمدقق ذاته — ون-63: عدّ تقويمي لا فرق
  // ساعات فلا يزيح التوقيت الصيفي الصلاحية المعروضة يوماً.
  if (!isValidIsoDate(quoteDateIso) || !isValidIsoDate(validUntilIso)) {
    throw ArgumentError(
        'تاريخ غير صالح: «$quoteDateIso»/«$validUntilIso» — لا اختراع لتاريخ لم يُفهم');
  }
  return calendarDaysBetween(quoteDateIso, validUntilIso);
}

/// فحص الانتهاء الخامل عند القراءة (القاعدة 4): المُرسَل الذي مضت
/// صلاحيته بلا جواب يُنقل «منتهياً» لحظة قراءته — المقارنة نصية على
/// الصيغة ISO المخزنة YYYY-MM-DD فلا تقويم بلا حاجة.
bool shouldLazyExpireSent(
        QuotationState state, String validUntilIso, String todayIso) =>
    state == QuotationState.sent && todayIso.compareTo(validUntilIso) > 0;

/// ═══ البنية النقية للنموذج (بنية أسلافها — الطلبات) ═══

/// سطر عرض كما يخرج من النموذج قبل التحقق — لقطة الوحدة ثلاثية
/// الأركان بنمط v21 الموحد والكمية بوحدة الإدخال ومكافؤها الأساسي
/// محسوبان بالواجهة قبل الاستدعاء (المجال يتحقق لا يحسب التحويل).
class QuotationLineSpec {
  final int itemId;
  final int unitId;
  final int? unitLevelId;
  final int factorAtEntry;
  final int qty;
  final int qtyBase;

  /// السعر المعروض بوحدة الإدخال — وعد سعر لا إلزام: التحويل ينسخه
  /// مرجعياً إلى الأمر والفاتورة تقبل تعدله قبل الترحيل.
  final int unitPriceMinor;

  const QuotationLineSpec({
    required this.itemId,
    required this.unitId,
    this.unitLevelId,
    this.factorAtEntry = 1,
    required this.qty,
    required this.qtyBase,
    this.unitPriceMinor = 0,
  });
}

/// مسودة عرض كاملة كما تخرج من النموذج قبل التحقق — الصلاحية لقطة
/// تاريخ انتهاء (المحسوبة من أيام المدخل) تُخزن مع المستند فلا يتزحزح
/// وعده بتعديل تاريخ العرض بعده (المستند لقطة عرف المشروع).
class QuotationSpec {
  final QuotationDirection direction;
  final int? partyId;

  /// تاريخ العرض ISO «YYYY-MM-DD» — منه سنة التسلسل.
  final String quoteDate;

  /// تاريخ انتهاء الصلاحية ISO «YYYY-MM-DD» — لقطة محسوبة من الأيام.
  final String validUntil;

  /// ن-74 (م9): عملة أسعار العرض — خيار صريح لا افتراض صامت،
  /// وفحصها بالمدقق (موجبة) وبالمحرك (معروفة بالجدول) شأن الفواتير.
  final int currencyId;

  /// س421 (ب — ترحيلة v56): لقطة الصرف لحظة العرض (عين الفاتورة
  /// F-122/D-082) — الأساسية 1,000,000 دائماً والأجنبية لقطة موجبة
  /// يدوية — والوعد أصل السلسلة فبذرته يسافر بالجسر عرض→أمر→فاتورة
  /// فبذرة الأمر تعبّئ لقطة عرضه لا الأحدث من الجدول (D-070).
  final int fxRate;

  final List<QuotationLineSpec> lines;

  const QuotationSpec({
    required this.direction,
    required this.quoteDate,
    required this.validUntil,
    this.partyId,
    this.currencyId = 1,
    this.fxRate = baseCurrencyFxRate,
    this.lines = const [],
  });
}

/// أخطاء التحقق — أنواع محمولة بيانات لا رسائل جاهزة: الواجهة وحدها
/// تقرر الصياغة المعروضة (فصل المجال عن العرض).
sealed class QuotationValidationError {
  const QuotationValidationError();
}

/// أسطر العرض فارغة — لا عرض بلا صنف واحد على الأقل.
class QuotationLinesRequired extends QuotationValidationError {
  const QuotationLinesRequired();
}

/// طرف العرض مطلوب — عرض بيع لزبون وعرض شراء لمورد.
class QuotationPartyRequired extends QuotationValidationError {
  const QuotationPartyRequired();
}

/// كمية سطر غير صالحة — صفر أو سالبة أو مكافؤ أساسي غير متسق.
class QuotationQtyInvalid extends QuotationValidationError {
  final int lineIndex;

  const QuotationQtyInvalid(this.lineIndex);
}

/// صلاحية غير صالحة — تاريخ انتهاء قبل تاريخ العرض أو خلاف صيغة
/// ISO أو خارج حدَّي الأيام المقبولين بعد عكس الحساب.
class QuotationValidityInvalid extends QuotationValidationError {
  const QuotationValidityInvalid();
}

/// ن-74 (م9): تاريخ العرض غير حقيقي — كان يُرفض عرضاً بصيغة الصلاحية
/// (رسالة تتهم الصلاحية وهي بريئة) فصار له فحصه ولسانه الصريحان
/// بتقويم ن-66 الحقيقي (ن-66 أغلقت «2026-02-31» للفواتير والسندات
/// وبقي باب العروض والأوامر مفتوحاً — هذا بابه).
class QuotationDateInvalid extends QuotationValidationError {
  final String dateText;

  const QuotationDateInvalid(this.dateText);
}

/// ن-74 (م9): سعر سطر سالب — لا وعد بسعر سالب (روح س6: الصفر مشروع
/// «بلا سعر» والسالب مرفوض)، والوعد أصل الفاتورة فمقياسه مقياسها.
class QuotationPriceInvalid extends QuotationValidationError {
  final int lineIndex;

  const QuotationPriceInvalid(this.lineIndex);
}

/// ن-74 (م9): سعر سطر فوق سقف ن-70 — عين سقف أسطر المستندات فلا
/// وعد برقم يُفلّ نافذة الأعداد إذا صار فاتورة.
class QuotationPriceAboveCeiling extends QuotationValidationError {
  final int lineIndex;

  const QuotationPriceAboveCeiling(this.lineIndex);
}

/// ن-74 (م9): عملة غير معروفة — لا صفر ولا سالب (ومعرفتها بالجدول
/// فحص المحرك شأن الفواتير حرفاً).
class QuotationCurrencyInvalid extends QuotationValidationError {
  const QuotationCurrencyInvalid();
}

/// س421 (ب — ترحيلة v56): لقطة صرف غير صالحة — عين الفاتورة
/// (InvoiceFxRateInvalid/D-082): موجبة حصراً، وعملة الأساس لقطتها
/// 1,000,000 حرفاً لا غيرها (هوية الأساس).
class QuotationFxRateInvalid extends QuotationValidationError {
  final int fxRate;

  const QuotationFxRateInvalid(this.fxRate);
}

/// انتقال حالة غير مسموح (قاعدة 1) — يحمل الطرفين للعرض.
class QuotationTransitionInvalid extends QuotationValidationError {
  final QuotationState from;
  final QuotationState to;

  const QuotationTransitionInvalid(this.from, this.to);
}

/// التحويل للمقبول حصراً (docs/21 §2: لا تحويل إلا بعد قبول) —
/// المسودة وعد غير مُعلن والمُرسَل بانتظار جواب والمرفوض والمنتهي
/// والمحوَّل نهايات.
class QuotationNotConvertible extends QuotationValidationError {
  final QuotationState state;

  const QuotationNotConvertible(this.state);
}

/// عرض ما بعد المسودة مجمّد — أي تعديل غير تغيير الحالة مرفوض
/// (قاعدة 2: ما خرج للطرف لا يُمسّ).
class QuotationFrozen extends QuotationValidationError {
  const QuotationFrozen();
}

/// استثناء التحقق — يحمل الأنواع للواجهة.
class QuotationValidationException implements Exception {
  final List<QuotationValidationError> errors;

  const QuotationValidationException(this.errors);

  @override
  String toString() =>
      'رفض مدقق عروض الأسعار: ${errors.map((e) => e.toString()).join('؛ ')}';
}

/// التحقق النقي لمسودة عرض — يعيد القائمة فارغةً صحةً. القواعد: أسطر
/// غير فارغة وطرف موجود وكمية كل سطر موجبة متسقة المكافئ وصلاحية
/// سليمة (انتهاء بتاريخ العرض أو بعده وبصيغة ISO صحيحة) — ون-74
/// (م9): تاريخ العرض بتقويم حقيقي صريحاً لا عبر الصلاحية وحدها،
/// وسعر كل سطر موجب تحت سقف ن-70، وعملته موجبة.
List<QuotationValidationError> validateQuotationSpec(QuotationSpec spec) {
  final errors = <QuotationValidationError>[];
  if (spec.lines.isEmpty) {
    errors.add(const QuotationLinesRequired());
  }
  if (spec.partyId == null) {
    errors.add(const QuotationPartyRequired());
  }
  // ن-74: التاريخ بتقويم ن-66 الصريح — «2026-02-31» له لسانه لا
  // قناع الصلاحية.
  if (!isValidIsoDate(spec.quoteDate)) {
    errors.add(QuotationDateInvalid(spec.quoteDate));
  }
  // ن-74: عملة موجبة — معرفتها بالجدول فحص المحرك.
  if (spec.currencyId <= 0) {
    errors.add(const QuotationCurrencyInvalid());
  }
  // س421 (ب — v56): لقطة الصرف عين الفاتورة — موجبة حصراً وعملة
  // الأساس بلقطتها الموحدة (لا لقطة أجنبية بعملة الأساس).
  if (spec.fxRate <= 0 ||
      (spec.currencyId == 1 && spec.fxRate != baseCurrencyFxRate)) {
    errors.add(QuotationFxRateInvalid(spec.fxRate));
  }
  for (var i = 0; i < spec.lines.length; i++) {
    final l = spec.lines[i];
    final qtyOk = l.qty > 0;
    final expectedBase =
        l.unitLevelId == null ? l.qty : l.qty * l.factorAtEntry;
    final baseConsistent = l.qtyBase > 0 && l.qtyBase == expectedBase;
    if (!qtyOk || !baseConsistent) {
      errors.add(QuotationQtyInvalid(i + 1));
    }
    // ن-74: لا وعد بسعر سالب (روح س6) ولا فوق سقف ن-70.
    if (l.unitPriceMinor < 0) {
      errors.add(QuotationPriceInvalid(i + 1));
    } else if (l.unitPriceMinor > kMaxInvoiceLinePriceMinor) {
      errors.add(QuotationPriceAboveCeiling(i + 1));
    }
  }
  // الصلاحية: صيغة ISO قويمة وانتهاء بتاريخ العرض أو بعده (أيام >= 1)
  // وفي حدود السنة الكاملة.
  var validityOk = false;
  try {
    final days = validityDaysBetween(spec.quoteDate, spec.validUntil);
    validityOk = days >= kQuotationMinValidityDays &&
        days <= kQuotationMaxValidityDays;
  } catch (_) {
    validityOk = false;
  }
  if (!validityOk) {
    errors.add(const QuotationValidityInvalid());
  }
  return errors;
}

/// مجموع العرض بعملته — عرض أسعار لا قيداً: مجموع قيم الأسطر
/// (كمية × سعر الوحدة) بلا خصم ولا ضريبة (بساطة الوعد — البنود ذات
/// بنود الطلبات فلا خصم عليها).
int computeQuotationTotalMinor(List<QuotationLineSpec> lines) {
  var total = 0;
  for (final l in lines) {
    total += l.qty * l.unitPriceMinor;
  }
  return total;
}

/// ═══ التحويل — نسخ مساعد لا إلزام (D-265: الخياران، الافتراضي كل
/// العرض مع إمكانية تحويل بعضه) ═══

/// خط التحويل لصنف واحد داخل عرض — محسوب لا مخزن (عرف المشروع
/// الموثق: «الوفاء محسوب من المعلقات لا حالة مخزنة») من الأوامر
/// الحية المرجعة للعرض.
class QuotationItemConversion {
  final int itemId;
  final int offeredQtyBase;
  final int convertedQtyBase;
  final int remainingQtyBase;

  const QuotationItemConversion({
    required this.itemId,
    required this.offeredQtyBase,
    required this.convertedQtyBase,
  }) : remainingQtyBase = offeredQtyBase - convertedQtyBase;
}

/// حصة التحويل لأسطر العرض: تجميع المعروض بالمكافئ الأساسي لكل صنف
/// (الصنف نفسه قد يظهر بسطرين — فالمجموع هو الموعود الحقيقي) ثم خفض
/// ما حُوِّل منه من أوامر العرض الحية. المدخلات نقيّة.
List<QuotationItemConversion> computeQuotationConversion(
  List<QuotationLineSpec> lines,
  Map<int, int> convertedQtyBaseByItem,
) {
  final offered = <int, int>{};
  for (final l in lines) {
    offered[l.itemId] = (offered[l.itemId] ?? 0) + l.qtyBase;
  }
  final result = <QuotationItemConversion>[];
  final itemIds = offered.keys.toList()..sort();
  for (final itemId in itemIds) {
    result.add(QuotationItemConversion(
      itemId: itemId,
      offeredQtyBase: offered[itemId]!,
      convertedQtyBase: convertedQtyBaseByItem[itemId] ?? 0,
    ));
  }
  return result;
}

/// هل العرض مكتمل التحويل؟ كل صنفٍ متبقّيه <= صفر والعرض ليس فارغاً —
/// فإذا حُوِّل آخر بنده صار «محوَّلاً» نهائياً (docs/21 §3/1).
bool isQuotationFullyConverted(List<QuotationItemConversion> conversion) =>
    conversion.isNotEmpty &&
    conversion.every((c) => c.remainingQtyBase <= 0);

/// صلاحية تحويل العرض إلى أمر — المقبول حصراً (لا تحويل إلا بعد
/// قبول — docs/21 §2 و§3).
List<QuotationValidationError> validateQuotationConvertible(
    QuotationState state) {
  if (state != QuotationState.accepted) {
    return [QuotationNotConvertible(state)];
  }
  return const [];
}

/// مفتاح التسلسل السنوي الواحد للجهتين (docs/21 §4/2): مفتاح واحد
/// للعرضين معاً — التمييز بالاتجاه لا بالتسلسل — بنمط D-080 (05 §5)
/// والصيغة الجديدة D-169، وسان عرضه بمفاتيح الشل (doc_labels — س369).
const String kQuotationSequenceKind = 'quotation';
