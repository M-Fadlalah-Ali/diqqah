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
library;

import 'invoice.dart' show roundHalfAwayFromZeroRatio;

/// بذرة شريحة سعرية (D-308) — الاسم لسانها والنسبة المخزنة ×100.
class PriceTierDraft {
  final String name;
  final int rate100;

  const PriceTierDraft({required this.name, required this.rate100});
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

/// مدقق الشريحة (D-308) — الاسم لساناً غير فارغ، والنسبة 1..100000
/// (0.01%..1000% — فوق المئة جائز والصفر ليس تسعيراً).
List<PriceTierValidationError> validatePriceTierDraft(
    PriceTierDraft draft) {
  final errors = <PriceTierValidationError>[];
  if (draft.name.trim().isEmpty) {
    errors.add(const PriceTierNameRequired());
  }
  if (draft.rate100 < 1 || draft.rate100 > 100000) {
    errors.add(PriceTierRateOutOfRange(draft.rate100));
  }
  return errors;
}

/// سعر الشريحة المشتق من سعر الأساس (D-308 — الوضع المختلط:
/// «لكلٍّ نسبة افتراضية من سعر الأساس تولّد أسعارها آلياً») —
/// `base × rate100 / 10000` بالنصف بعيداً عن الصفر (س7 — محرك
/// roundHalfAwayFromZeroRatio ذاته — 20,000 × 90% = 18,000).
int tierPriceMinor({required int basePriceMinor, required int rate100}) {
  assert(basePriceMinor >= 0, 'سعر الأساس غير سالب (س6)');
  assert(rate100 > 0, 'نسبة الشريحة فوق الصفر (D-308: الصفر ليس شريحة)');
  if (basePriceMinor == 0) return 0;
  return roundHalfAwayFromZeroRatio(basePriceMinor * rate100, 10000);
}
