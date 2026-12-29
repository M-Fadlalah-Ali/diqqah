/// تعدد العملات الفعلي — F-120/F-121/F-124 (الدفعة 34، D-194).
///
/// القرارات الحاكمة الموثقة:
/// - D-070 «الدولار من اليوم الأول»: الليرة أساساً والدولار بجانبها
///   منذ م1-نواة — عملة المستند ولقطة سعر يدوية لحظة العملية وصندوق
///   دولاري مستقل وفرق الصرف المحقق عند السداد (F-122/F-123 منفذة
///   بم1). البنية القائمة لا تُمس.
/// - D-194 (كلمة المالك «أريد إضافة تعدد العملات ل م2»): بنود م3
///   المنقولة إلى م2 وتنفذ هنا حصراً — إدارة العملات الكاملة (F-120)
///   وأسعار الصرف التاريخية (F-121) وتقرير مراكز العملات (F-124).
/// - F-120: تعريف عملات بعدد خانات الوحدة الصغرى لكل منها (SYP=2
///   معتمد D-017)؛ الأساسية واحدة لا ثانية لها أبداً. الإضافة تشريع
///   جديد والتعطيل بلا حذف (نمط المرجع الدائم 03 §6-3) بلا تعديل
///   بعد الحفظ.
/// - F-121: أسعار صرف تاريخية بعدد صحيح مكبَّر (اصطلاح fxRateScale
///   في invoice.dart) — «لا تعديل لسعر محفوظ أبداً»: اليوم المسجل
///   لا يقبل ثانية والسجل المحفوظ لا يُعدل ولا يُحذف (تجميد نمط
///   F-140 بطبقة قاعدة البيانات). ولقطة المستند اليدوية باقية
///   (D-070) — الجدول يملأ الافتراض فحسب لا يلغي الكتابة.
/// - F-124: تقرير مراكز العملات — كل عملة بصناديقها وفواتيرها
///   المفتوحة ومكافئها الأساسي المُخزَّن وآخر سعر مسجل. لا حساب
///   صرف جديد في التقرير: كل مكافئ معروض قيمة مخزنة حقيقة.
/// - الحد الصادق الموثق (D-194): لا تسعير مرجعي آلي ولا تعديل سعر
///   ولا حذف سجل — والأسعار المستقبلية مرفوضة (السعر يسجل لليوم
///   أو الماضي حصراً).
library;

import 'money.dart' show fxRateScale;
import '../common/dates.dart' show isValidIsoDate;

/// أخطاء التحقق — أنواع محمولة بيانات لا رسائل جاهزة: الواجهة وحدها
/// تقرر الصياغة المعروضة (فصل المجال عن العرض — نمط unit_group.dart
/// وitem.dart). البادئة Currency تُسبق الأنواع كالعادة (درس تصادم
/// الأسماء المولدة الموثق س78).
sealed class CurrencyValidationError {
  const CurrencyValidationError();
}

/// كود العملة ليس ثلاثة أحرف لاتينية A-Z (صيغة ISO 4217 الصارمة) —
/// يحمل النص الخام ليُعرض بلسانه.
class CurrencyCodeInvalid extends CurrencyValidationError {
  final String raw;

  const CurrencyCodeInvalid(this.raw);
}

/// كود عملة محفوظ سابقاً (بما فيه المعطل) — تفرد الكود مطلق مهما
/// كان مصيره لاحقاً لأن اللقطات التاريخية تحيل إليه.
class CurrencyCodeTaken extends CurrencyValidationError {
  final String code;

  const CurrencyCodeTaken(this.code);
}

/// بلا اسم للعملة — الاسم إلزامي.
class CurrencyNameRequired extends CurrencyValidationError {
  const CurrencyNameRequired();
}

/// عدد خانات الوحدة الصغرى خارج المدى 0..3 — الصفر عملة بلا كسور
/// (نمط عملات كاملة القيمة) والثلاث سقف العملات الحقيقية (قرار
/// المالك 2026-12-22 «يكفي 3 خانات عشرية»: لا عملة متداولة تحتاج
/// أكثر من ثلاث — الكويت والبحرين وعُمان = 3، ومعظم العالم = 2،
/// والين والوون = 0 — فلا فائدة بفتح المجال أوسع).
class CurrencyMinorUnitsInvalid extends CurrencyValidationError {
  final int value;

  const CurrencyMinorUnitsInvalid(this.value);
}

/// سعر الصرف ليس عدداً مكبَّراً موجباً — الصفر والسالب بلا معنى صرفي.
class CurrencyRateInvalid extends CurrencyValidationError {
  const CurrencyRateInvalid();
}

/// CU-3 (م10): السعر خارج المعقول — فوق سقف الخانة المطلق، أو
/// يخالف آخر سعر مسجّل بعشرة أضعاف أو أكثر (خطأ خانة زائدة أو
/// زائلة: 15000 بدل 1500). يحمل السعر المسجّل وآخر سعر سابقه
/// حين وجد، واللسان بلسانهما المقروء عند الواجهة — والتخفيف بيد
/// المالك بكلمة (بوابة موثقة بالسجل المؤقت) لا استثناء خفيا.
class CurrencyRateImplausible extends CurrencyValidationError {
  final int rateToBase;
  final int? previousRateToBase;

  const CurrencyRateImplausible(this.rateToBase, {this.previousRateToBase});
}

/// تاريخ السعر ليس ISO «YYYY-MM-DD» صالحاً (D-077 الاصطلاح الموحد).
class CurrencyRateDateInvalid extends CurrencyValidationError {
  final String raw;

  const CurrencyRateDateInvalid(this.raw);
}

/// تاريخ سعر مستقبلي — السعر يُسجل لليوم أو الماضي حصراً (D-194:
/// الحد الصادق — الجدول تاريخي ما بعد واقعي).
class CurrencyRateDateFuture extends CurrencyValidationError {
  final String raw;

  const CurrencyRateDateFuture(this.raw);
}

/// عملة الأساسية لا تُعطَّل ولا يُسجل لها سعر — هي مقياس الكل.
class CurrencyBaseProtected extends CurrencyValidationError {
  const CurrencyBaseProtected();
}

/// عملة محالة للتعطيل عليها مراجع قائمة — تحمل عدد المراجع ليعرضه
/// اللفظ، والعملة المرجعية تظل حية (نمط 03 §6-3 بلا حذف أبداً).
class CurrencyInUse extends CurrencyValidationError {
  final int references;

  const CurrencyInUse(this.references);
}

/// سعر صرف محفوظ كما يقرأ من الجدول — (العملة، اليوم) واحد لا
/// ثانية لهما والسعر المكبَّر باصطلاح fxRateScale الموحد.
class ExchangeRateEntry {
  final int currencyId;
  final String date;
  final int rateToBase;

  const ExchangeRateEntry({
    required this.currencyId,
    required this.date,
    required this.rateToBase,
  });
}

/// مسودة عملة جديدة كما تخرج من نموذج الإضافة قبل التحقق.
class CurrencySpec {
  final String code;
  final String name;
  final int minorUnits;

  const CurrencySpec({
    required this.code,
    required this.name,
    required this.minorUnits,
  });
}

/// تطبيع كود العملة: نزع الفراغات ورفع الحالة — يعود نصاً قد لا
/// يكون صالحاً (التحقق بعدُ هو الحكم).
String normalizeCurrencyCode(String raw) => raw.trim().toUpperCase();

/// كود العملة الأساسية (D-017: الليرة السورية SYP أساساً ومقياس الكل)
/// — **ن-40 (م8-3): المصدر الواحد** لنص الكود بمنطق الاستيراد بدل
/// تسعة مواضع حرفية كانت تتفرق فتنحدر وحدها؛ وما عدا هذا الثابت من
/// «SYP» بالشيفرة بياناتٌ لا منطق (كتالوج ISO وبذرة التخزين ولسان
/// العرض) فلا تجمعها هنا.
const String baseCurrencyCode = 'SYP';

/// صورة تاريخ ISO «YYYY-MM-DD» صالحة تقويماً حقيقياً — المدقق
/// الموحد (ن-66: dates) بتقويم [isRealGregorianDate] لا فحصاً
/// بنيوياً يقبل «2026-02-31» — ثم مدى سعر الصرف 2000..2100 حكر
/// هذا المدقق وحده.
bool currencyDateValid(String raw) {
  final text = raw.trim();
  if (!isValidIsoDate(text)) return false;
  final year = int.parse(text.substring(0, 4));
  return year >= 2000 && year <= 2100;
}

/// هل التاريخ [raw] (ISO صالح) بعد يوم [todayIso]؟ المقارنة نصية
/// سليمة لأن الصيغة الموحدة مرتبة معجمياً (D-077).
bool currencyDateAfter(String raw, String todayIso) =>
    raw.trim().compareTo(todayIso.trim()) > 0;

/// التحقق قبل الحفظ — يعيد قائمة الأخطاء (فارغة = سليم).
///
/// - [existingCodes] أكواد العملات القائمة (الحي منها والمعطل)
///   مطبَّعة بnormalizeCurrencyCode — التفرد مطلق لا استثناء للمعطل.
List<CurrencyValidationError> validateCurrencySpec(
  CurrencySpec spec, {
  required Set<String> existingCodes,
}) {
  final errors = <CurrencyValidationError>[];
  final code = normalizeCurrencyCode(spec.code);
  final name = spec.name.trim();
  if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) {
    errors.add(CurrencyCodeInvalid(spec.code));
  } else if (existingCodes.contains(code)) {
    errors.add(CurrencyCodeTaken(code));
  }
  if (name.isEmpty) errors.add(const CurrencyNameRequired());
  if (spec.minorUnits < 0 || spec.minorUnits > 3) {
    errors.add(CurrencyMinorUnitsInvalid(spec.minorUnits));
  }
  return errors;
}

/// التحقق قبل تسجيل سعر صرف (F-121): السعر مكبَّر موجب والتاريخ ISO
/// صالح ليس مستقبلاً والعملة ليست الأساسية (مقياس الكل لا يقاس).
List<CurrencyValidationError> validateExchangeRateRecord({
  required int rateToBase,
  required String date,
  required String todayIso,
  required bool isBase,
  int? previousRateToBase,
}) {
  final errors = <CurrencyValidationError>[];
  if (rateToBase <= 0) errors.add(const CurrencyRateInvalid());
  // CU-3 (م10): سقف الخانة المطلق — مليون وحدة أساس لكل وحدة العملة
  // (مكبّراً: 10^12) فوق أعلى سعر حقيقي (الريال الإيراني بأضعافه)،
  // وتحته يمر كل شيء.
  if (rateToBase > manualFxRateCeiling) {
    errors.add(CurrencyRateImplausible(rateToBase));
  } else if (previousRateToBase != null &&
      (rateToBase >= previousRateToBase * 10 ||
          rateToBase * 10 <= previousRateToBase)) {
    // CU-3 (م10): حارس الخانة مع السابق — الزيادة أو النقص بعشرة
    // أضعاد فأكثر خطأُ خانة حتى يثبت غيره (15000 بدل 1500).
    errors.add(CurrencyRateImplausible(rateToBase,
        previousRateToBase: previousRateToBase));
  }
  if (!currencyDateValid(date)) {
    errors.add(CurrencyRateDateInvalid(date));
  } else if (currencyDateAfter(date, todayIso)) {
    errors.add(CurrencyRateDateFuture(date));
  }
  if (isBase) errors.add(const CurrencyBaseProtected());
  return errors;
}

/// سطر إدخال مركز عملة كما يخرج من التخزين — قيم مخزنة حقيقة لا
/// حساب جديد: رصيد الصندوق بالأساسية (من الدفتر) والمتبقي المفتوح
/// بعملة الفاتورة وبأساسها المخزن بلقطة الفاتورة ذاتها — **مفكّكاً
/// باتجاه الذمة (ن-37 — س324 — كلود 23/CU-1)**: المدين (مستحق لك:
/// بيع ومردوده يخصمه) والدائن (مستحق عليك: شراء ومردوده يخصمه)
/// رقماً منفصلين — فالمدين والدائن لا يُجمعان في رقم واحد موجب مع
/// النقد أبداً (الرقم الواحد المجموع لم يكن له معنى محاسبي).
class CurrencyPositionInput {
  final int currencyId;
  final String code;
  final String name;
  final bool isBase;
  final int boxesCount;
  final int boxesBaseMinor;

  /// عدد الفواتير المفتوحة بالاتجاهين معاً.
  final int openInvoicesCount;

  /// المستحق لك — بيع متبقٍ مطروحاً منه مردود البيع (بعملة الفاتورة
  /// وبأساسه المخزن بلقطته).
  final int openReceivableDocMinor;
  final int openReceivableBaseMinor;

  /// المستحق عليك — شراء متبقٍ مطروحاً منه مردود الشراء (بعملة
  /// الفاتورة وبأساسه المخزن بلقطته).
  final int openPayableDocMinor;
  final int openPayableBaseMinor;

  final int? latestRateToBase;
  final String? latestRateDate;

  const CurrencyPositionInput({
    required this.currencyId,
    required this.code,
    required this.name,
    required this.isBase,
    required this.boxesCount,
    required this.boxesBaseMinor,
    required this.openInvoicesCount,
    required this.openReceivableDocMinor,
    required this.openReceivableBaseMinor,
    required this.openPayableDocMinor,
    required this.openPayableBaseMinor,
    this.latestRateToBase,
    this.latestRateDate,
  });
}

/// سطر مركز عملة معروض — **ثلاثة أرقام صادقة (ن-37 — س324)**: النقد
/// والمستحق لك والمستحق عليك، لا «مكافئاً إجمالياً» واحداً يجمع النقد
/// مع مدين دائنين معاً — القيم المخزنة حصراً بلا أي تحويل جديد
/// (F-124: القيم المخزنة — والإصلاح باتجاه التجميع لا بمبدأ القيم).
class CurrencyPositionRow {
  final int currencyId;
  final String code;
  final String name;
  final bool isBase;
  final int boxesCount;
  final int boxesBaseMinor;
  final int openInvoicesCount;
  final int openReceivableDocMinor;
  final int openReceivableBaseMinor;
  final int openPayableDocMinor;
  final int openPayableBaseMinor;
  final int? latestRateToBase;
  final String? latestRateDate;

  const CurrencyPositionRow({
    required this.currencyId,
    required this.code,
    required this.name,
    required this.isBase,
    required this.boxesCount,
    required this.boxesBaseMinor,
    required this.openInvoicesCount,
    required this.openReceivableDocMinor,
    required this.openReceivableBaseMinor,
    required this.openPayableDocMinor,
    required this.openPayableBaseMinor,
    this.latestRateToBase,
    this.latestRateDate,
  });

  /// س443 (تحسين معتمد — الجواب 7): الإجمالي التقديري بالأساس =
  /// النقد + المستحق لك − المستحق عليك — تقديرٌ مسمًّى يجمع وجوه
  /// الأساس الثلاثة كما هي (قيم الصناديق الدفترية وقيود الذمم بلقطات
  /// فواتيرها) — لا رقم محاسبي معتمد بل عون قرار سريع.
  int get estimatedNetBaseMinor =>
      boxesBaseMinor + openReceivableBaseMinor - openPayableBaseMinor;
}

/// س443 (تحسين معتمد — الجواب 5): هل آخر سعر مسجل متقادم؟ أقدم من
/// [maxAgeDays] يوماً عن اليوم (المعتمد ثلاثة) — وبلا سعر شأن آخر
/// (لسان «بلا سعر» القائم) فالتحذير للقديم لا للغائب.
bool isRateStale(ExchangeRateEntry? latest, {int maxAgeDays = 3}) {
  if (latest == null) return false;
  final d = DateTime.tryParse(latest.date);
  if (d == null) return false;
  final today = DateTime.now();
  return today.difference(d).inDays >= maxAgeDays;
}

/// حساب مراكز العملات (F-124) — دالة نقية تختبر بلا قاعدة ولا قنوات:
/// لكل عملة صفها بأرقامه الثلاثة (نقد ومدين ودائن — ن-37)، والأرقام
/// السالبة المرتّبة من الدفتر تمر كما هي (رصيد صندوق سالب واقع موثق
/// بتقرير الصناديق) — وبلا رقم إجمالي مجموع: ما يُجمع يُعرض بوجهيه.
List<CurrencyPositionRow> currencyPositionsCompute(
  List<CurrencyPositionInput> inputs,
) {
  return [
    for (final i in inputs)
      CurrencyPositionRow(
        currencyId: i.currencyId,
        code: i.code,
        name: i.name,
        isBase: i.isBase,
        boxesCount: i.boxesCount,
        boxesBaseMinor: i.boxesBaseMinor,
        openInvoicesCount: i.openInvoicesCount,
        openReceivableDocMinor: i.openReceivableDocMinor,
        openReceivableBaseMinor: i.openReceivableBaseMinor,
        openPayableDocMinor: i.openPayableDocMinor,
        openPayableBaseMinor: i.openPayableBaseMinor,
        latestRateToBase: i.latestRateToBase,
        latestRateDate: i.latestRateDate,
      ),
  ];
}

/// عرض سعر مخزَّن مكبَّر كنص حقيقي مقرؤاً — 15000000000 → «15000»
/// و1000000 → «1» و15000000 → «15» بلا كسور زائدة؛ والفاصل نقطة
/// إن وجد كسر نصف خانة. البديل يعود فارغاً بلا قيمة.
String displayRateToBase(int? scaledRate) {
  if (scaledRate == null) return '';
  final whole = scaledRate ~/ fxRateScaleConst;
  final frac = scaledRate - whole * fxRateScaleConst;
  if (frac == 0) return '$whole';
  final fracText = frac
      .toString()
      .padLeft(6, '0')
      .replaceAll(RegExp(r'0+$'), '');
  return '$whole.$fracText';
}

/// ثابت المكبَّر — الاسم القائم للعقد الواحد بمصدره الواحد (ن-66):
/// كان تكراراً موثقاً لتجنب دورة استيراد، والآن مصدره money.dart
/// (fxRateScale) وهذا اسمه القديم الباقي بوجهه الواجهة.
const int fxRateScaleConst = fxRateScale;

/// س418 (جولة العلاج الثانية — الدولرة): خانات الصرف العشرية
/// للإدخال الإنساني — أسّ المقياس [fxRateScaleConst] (10⁶ → ستّ
/// خانات) فالمكبَّر والإنساني وجهان لقيمة واحدة: parseMoneyMinor
/// بهذا العدد يرفع نصّ السعر الإنساني إلى قيمته المخزنة المكبَّرة
/// (15000 → 15,000×10⁶) وMoneyInputFormatter به يقبل عشريته.
const int fxRateMinorDigits = 6;

/// CU-3 (م10): سقف سعر الصرف اليدوي المطلق — مليون وحدة أساس لكل
/// وحدة العملة (مكبَّراً بمقياس F-121: 10^6 × 10^6 = 10^12). فوقه
/// لا زوج عملات حقيقي (أعلاها قريب من نصف المليون بالواقع) فما
/// تجاوزه خانةٌ زائدة بيقين، وتخفيفه بيد المالك بكلمة لا استثناء
/// خفياً (بوابة موثقة بالسجل المؤقت).
const int manualFxRateCeiling = 1000000 * fxRateScale;
