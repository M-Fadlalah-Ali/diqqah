/// الشرائح السعرية (الموجة 6 الدفعة 3/ج — D-308 بجولات المالك
/// س279/س281 2026-12-08): منطق نقي حصراً بلا Flutter ولا Drift (F-010).
///
/// القرار الحاكم حرفاً (D-308 بكلماته الثلاث):
/// - «نعم، الشرائح السعرية ضرورية كما أشرت لك سابقاً»
/// - «أشرت لك أيضاً إلى وجود الشرائح السعرية في بطاقة الصنف،
///   وتحديد الافتراضي من الإعدادات»
/// - «في الإعدادات نحدد سعر البيع الافتراضي، مع إمكانية تغييره
///   في الفاتورة من الترويسة»
///
/// والوضع المختلط المعروض عليه بعرف الصناعة (QuickBeans/Odoo
/// وقوائم جملة/نصف جملة/تجزئة بالأنظمة العربية — جواب سؤاله
/// «هل يوجد من يبني الشرائح السعرية وفق نسب ثابتة معدة مسبقاً؟»):
/// شرائح مسماة حرة بالإعدادات لكلٍّ نسبة افتراضية من سعر الأساس
/// تولّد أسعارها آلياً، والبطاقة تتجاوز بسعر مطلق لصنفٍ بعينه.
///
/// اصطلاح النسبة: مخزنة ×100 كما الضريبة والخصم (س-117/D-112
/// وس304/D-306) — 90% = 9000 و110% = 11000 — والقسمة بمقام 10,000
/// بالتقريب نصف بعيداً عن الصفر (س7) بمحرك roundHalfAwayFromZeroRatio
/// ذاته — فلا محرك ثانٍ.
///
/// حدود الصدق: النسبة فوق المئة جائزة (شريحة «خاص» فوق المفرق عرف
/// السوق) إلى سقف 1000% حرساً من العبث — والصفر ليس شريحة تسعير
/// (سعرٌ صفر لا يباع به) فالحد الأدنى 0.01% — والشريحة أساس البيع
/// حصراً: الشراء ببطاقته كما كان (بطاقة الشراء ليست شريحة تسعير).
///
/// د4 (س312 — طابور ما بعد الهوية المعتمد 2026-12-10): التقريب لكل
/// شريحة بحقل حر واتجاه مختار (أقرب/أعلى/أدنى/بلا) — عمودان
/// بالشريحة (الخطوة والاتجاه) يطبقهما المحرك ذاته بعد نسبته فلا
/// محرك ثانٍ — وبذور الشرائح الخمس الشائعة (مفرق بدل تجزئة/جملة/
/// نصف جملة/خاص/عرض خاص) بزر «إدراج البذور الشائعة» بالإعدادات
/// — والناقص حصراً بلا مساس بولادة الجداول الفارغة (D-306 باقٍ).
library;

import '../documents/invoice/invoice.dart' show roundHalfAwayFromZeroRatioProduct;

/// بذرة شريحة سعرية (D-308) — الاسم لسانها والنسبة المخزنة ×100 —
/// ود4 (س312): التقريب خطوةً واتجاهاً (الخطوة بوحدات الصغرى للعملة
/// — 500 = خمس وحدات كبرى بعملة المئتين — والاتجاه 0 بلا و1 أقرب
/// و2 أعلى و3 أدنى) — والصفر بلا تقريب.
class PriceTierDraft {
  final String name;
  final int rate100;

  /// خطوة التقريب بوحدات الصغرى — صفر بلا تقريب (الاتجاه «بلا»).
  final int roundStepMinor;

  /// اتجاه التقريب — 0 بلا و1 أقرب و2 أعلى و3 أدنى (د4 — س312).
  final int roundMode;

  const PriceTierDraft({
    required this.name,
    required this.rate100,
    this.roundStepMinor = 0,
    this.roundMode = 0,
  });
}

/// أخطاء مدقق الشريحة (D-308) — بنية صادقة قبل أي كتابة.
sealed class PriceTierValidationError {
  const PriceTierValidationError();
}

/// الاسم الفارغ أو الأبيض — لسان الشريحة إلزام.
class PriceTierNameRequired extends PriceTierValidationError {
  const PriceTierNameRequired();

  @override
  String toString() => 'اسم الشريحة إلزام';
}

/// النسبة خارج النطاق — صفر ليس شريحة (سفرٌ لا يُباع به) وفوق
/// 1000% عبثٌ لا تسعير — وما بينهما جائز (فوق المئة «خاص» عرف السوق).
class PriceTierRateOutOfRange extends PriceTierValidationError {
  final int rate100;

  const PriceTierRateOutOfRange(this.rate100);

  @override
  String toString() => 'نسبة الشريحة خارج النطاق: $rate100';
}

/// اتجاه التقريب خارج أصنافه الأربعة (0..3) — د4 (س312).
class PriceTierRoundModeInvalid extends PriceTierValidationError {
  final int roundMode;

  const PriceTierRoundModeInvalid(this.roundMode);

  @override
  String toString() => 'اتجاه تقريب الشريحة غير معروف: $roundMode';
}

/// خطوة التقريب فاسدة — الاتجاه «بلا» لا يشترط خطوة، وما سواه يشترط
/// خطوة موجبة (اتجاه تقريب بخطوة صفر أو سالبة: تناقض صريح) — د4
/// (س312).
class PriceTierRoundStepInvalid extends PriceTierValidationError {
  final int roundStepMinor;

  const PriceTierRoundStepInvalid(this.roundStepMinor);

  @override
  String toString() => 'خطوة تقريب الشريحة فاسدة: $roundStepMinor';
}

/// مدقق الشريحة (D-308 ود4 س312) — الاسم لساناً غير فارغ، والنسبة
/// 1..100000 (0.01%..1000% — فوق المئة جائز والصفر ليس تسعيراً)،
/// والاتجاه 0..3، وخطوة التقريب موجبةً حين يقوم الاتجاه وحرّةً حين
/// «بلا» (السالب مرفوض في الحالين — لا خطوة سالبة أصلاً).
List<PriceTierValidationError> validatePriceTierDraft(
    PriceTierDraft draft) {
  final errors = <PriceTierValidationError>[];
  if (draft.name.trim().isEmpty) {
    errors.add(const PriceTierNameRequired());
  }
  if (draft.rate100 < 1 || draft.rate100 > 100000) {
    errors.add(PriceTierRateOutOfRange(draft.rate100));
  }
  if (draft.roundMode < 0 || draft.roundMode > 3) {
    errors.add(PriceTierRoundModeInvalid(draft.roundMode));
  }
  if (draft.roundMode != 0
      ? draft.roundStepMinor <= 0
      : draft.roundStepMinor < 0) {
    errors.add(PriceTierRoundStepInvalid(draft.roundStepMinor));
  }
  return errors;
}

/// سعر الشريحة المشتق من سعر الأساس (D-308 — الوضع المختلط:
/// «لكلٍّ نسبة افتراضية من سعر الأساس تولّد أسعارها آلياً») —
/// `base × rate100 / 10000` بالنصف بعيداً عن الصفر (س7 — محرك
/// roundHalfAwayFromZeroRatio ذاته — 20,000 × 90% = 18,000) —
/// ود4 (س312): التقريب بعده إلى مضاعفات الخطوة باتجاهها حين تقوم
/// (الخطوة صفر أو الاتجاه «بلا»: السعر المشتق كما هو حرفاً).
int tierPriceMinor({
  required int basePriceMinor,
  required int rate100,
  int roundStepMinor = 0,
  int roundMode = 0,
}) {
  assert(basePriceMinor >= 0, 'سعر الأساس غير سالب (س6)');
  assert(rate100 > 0, 'نسبة الشريحة فوق الصفر (D-308: الصفر ليس شريحة)');
  if (basePriceMinor == 0) return 0;
  final derived =
      roundHalfAwayFromZeroRatioProduct(basePriceMinor, rate100, 10000);
  if (roundMode == 0 || roundStepMinor <= 0) return derived;
  return _roundToStepMinor(derived, roundStepMinor, roundMode);
}

/// د4 (س312): تقريب سعر الشريحة إلى مضاعفات الخطوة باتجاهها —
/// «أقرب» بنصف بعيداً عن الصفر (عرف س7 ذاته بالصيغة المضاعفة
/// ((2x+خطوة)÷2خطوة)×خطوة فالنصف الصحيح لا يُخسر)، و«أعلى» سقفَ
/// المضاعف التالي، و«أدنى» أرضَ المضاعف السابق — وما عداها السعر
/// كما هو (الاتجاه «بلا» حرساً أعلى).
int _roundToStepMinor(int minor, int step, int mode) {
  switch (mode) {
    case 1:
      return ((2 * minor + step) ~/ (2 * step)) * step;
    case 2:
      return ((minor + step - 1) ~/ step) * step;
    case 3:
      return (minor ~/ step) * step;
  }
  return minor;
}

/// د4 (س312): بذور الشرائح الخمس الشائعة (زر «إدراج البذور الشائعة»
/// بالإعدادات — الطابور المعتمد 2026-12-10 بترتيبه حرفاً): مفرق بدل
/// تجزئة (لسان المالك) فجملة فنصف جملة فخاص فعرض خاص. النسب:
/// مفرق أساس المئة، وجملة 90% (مثال المحرك ولسان الواجهة الموثقان
/// بس305)، وخاص 110% فوق المفرق (عرف السوق الموثق بس305) — ونصف
/// جملة 95% وعرض خاص 85% اجتهادُ الدفعة بين المراسي الموثقة
/// (تصويبه بيد المالك تعديلاً من الإعدادات ذاتها — قيم مرجعية لا
/// قيد) — والتقريب بلا (بيد المالك لكل شريحة وحده).
const List<PriceTierDraft> kCommonPriceTierSeeds = [
  PriceTierDraft(name: 'مفرق', rate100: 10000),
  PriceTierDraft(name: 'جملة', rate100: 9000),
  PriceTierDraft(name: 'نصف جملة', rate100: 9500),
  PriceTierDraft(name: 'خاص', rate100: 11000),
  PriceTierDraft(name: 'عرض خاص', rate100: 8500),
];
