/// الأصول الثابتة والإهلاك (س453 — موجة الوحدات الجديدة بأمر المالك
/// «سننقل موجة الوحدات الجديدة كاملة إلى التنفيذ»): تنفيذ القرار
/// D-220 المؤجل — بطاقة الأصل (كلفته وقيمته المتبقية وعمره بالأشهر)
/// وخطة الإهلاك بالقسط الثابت (الصرامة: طريقة واحدة — القسط الثابت).
///
/// عقد الوحدة النقي:
/// - الشراء يسجَّل سند دفع على حساب 121 (المحرك القائم — لا محرك
///   موازٍ)، والحسابات 121/122/599 تُفعَّل عند أول أصل (D-220: الحساب
///   121 «يُفعَّل عند أول شراء أصل» — والكود هو العقد).
/// - الإهلاك الشهري قسطٌ كامل أول الشهر التالي للشراء (لا تنسيب جزئي —
///   صرامة صادقة موثقة)، والباقي بالقسط الأخير فمجموع الأقساط = الكلفة
///   ناقص الإنقاذ حرفاً (لا فقدان وحدة صغرى).
/// - الأصل بالعملة الأساسية حصراً (حد صادق: لا لقطة صرف للأصل v1).
library;

import '../common/dates.dart' show isValidIsoDate, todayIsoDate;

/// مسودة أصل ثابت كما تخرج من نموذج الواجهة قبل التحقق — قيم بلسان
/// الإنسان بوحدات الصغرى (المجال لا يعرف العملة — أساس حصراً).
class FixedAssetDraft {
  final String name;
  final String purchaseDateText;
  final int costMinor;
  final int salvageValueMinor;
  final int usefulLifeMonths;

  /// صندوق الدفع عند الشراء — الشراء سند دفع على 121 من هذا الصندوق
  /// (محرك السند القائم — لا محرك موازٍ).
  final int cashBoxId;

  /// وصف السند — يقترح «شراء أصل: …» والقيد حره.
  final String? narration;

  const FixedAssetDraft({
    required this.name,
    required this.purchaseDateText,
    required this.costMinor,
    this.salvageValueMinor = 0,
    required this.usefulLifeMonths,
    required this.cashBoxId,
    this.narration,
  });
}

/// أخطاء مدقق الأصل النوعية — الواجهة تصيغ لسانها لكل جنس (عرف
/// العملات والسندات القائم).
sealed class FixedAssetValidationError {
  const FixedAssetValidationError();
}

class FixedAssetNameInvalid extends FixedAssetValidationError {
  const FixedAssetNameInvalid();
}

class FixedAssetCostInvalid extends FixedAssetValidationError {
  const FixedAssetCostInvalid();
}

class FixedAssetSalvageInvalid extends FixedAssetValidationError {
  const FixedAssetSalvageInvalid();
}

class FixedAssetLifeInvalid extends FixedAssetValidationError {
  const FixedAssetLifeInvalid();
}

class FixedAssetDateInvalid extends FixedAssetValidationError {
  const FixedAssetDateInvalid();
}

class FixedAssetDateFuture extends FixedAssetValidationError {
  const FixedAssetDateFuture();
}

/// مدقق مسودة الأصل — النقي الصارم: الاسم غير الفارغ (3..80)، والكلفة
/// موجبة، والإنقاذ 0..الكلفة (أقل منها — لا يساويها فلا عمر بلا
/// إهلاك)، والعمر بالأشهر 1..600 (خمسون سنة سقفاً)، والتاريخ ISO
/// صالح غير مستقبلي.
List<FixedAssetValidationError> validateFixedAssetDraft({
  required String name,
  required int costMinor,
  required int salvageValueMinor,
  required int usefulLifeMonths,
  required String purchaseDateText,
  required String todayIso,
}) {
  final errors = <FixedAssetValidationError>[];
  final n = name.trim();
  if (n.length < 3 || n.length > 80) {
    errors.add(const FixedAssetNameInvalid());
  }
  if (costMinor <= 0) {
    errors.add(const FixedAssetCostInvalid());
  }
  if (salvageValueMinor < 0 || salvageValueMinor >= costMinor) {
    errors.add(const FixedAssetSalvageInvalid());
  }
  if (usefulLifeMonths < 1 || usefulLifeMonths > 600) {
    errors.add(const FixedAssetLifeInvalid());
  }
  if (!isValidIsoDate(purchaseDateText)) {
    errors.add(const FixedAssetDateInvalid());
  } else if (purchaseDateText.compareTo(todayIso) > 0) {
    errors.add(const FixedAssetDateFuture());
  }
  return errors;
}

/// خطة الإهلاك بالقسط الثابت: القسط الشهري والقسط الأخير الحامل
/// الباقي — وعدد الأقساط = العمر بالأشهر حرفاً فمجموعها = الكلفة
/// ناقص الإنقاذ (برهان حسابي لا تقريب).
class StraightLinePlan {
  final int monthlyMinor;

  /// القسط الأخير = الشهري + الباقي (توزيع وحدات الصغرى بلا فقدان).
  final int lastMonthlyMinor;
  final int installments;
  final int totalMinor;

  const StraightLinePlan({
    required this.monthlyMinor,
    required this.lastMonthlyMinor,
    required this.installments,
    required this.totalMinor,
  });

  /// قسط الشهر (1-محسوب): الأخير يحمل الباقي.
  int installmentMinor(int monthIndex) =>
      monthIndex == installments ? lastMonthlyMinor : monthlyMinor;
}

/// خطة القسط الثابت: (الكلفة − الإنقاذ) على أشهر العمر — الباقي
/// (المودول) يضاف للقسط الأخير فالمجموع دقيق حرفاً.
StraightLinePlan straightLinePlan({
  required int costMinor,
  required int salvageValueMinor,
  required int usefulLifeMonths,
}) {
  final depreciable = costMinor - salvageValueMinor;
  final monthly = depreciable ~/ usefulLifeMonths;
  final remainder = depreciable % usefulLifeMonths;
  return StraightLinePlan(
    monthlyMinor: monthly,
    lastMonthlyMinor: monthly + remainder,
    installments: usefulLifeMonths,
    totalMinor: depreciable,
  );
}

/// أول شهر إهلاك: الشهر التالي للشراء بيومه الأول — القسط كامل لا
/// منسَّب (عقد الصرامة الموثق أعلاة المكتبة).
String firstDepreciationMonth(String purchaseIso) {
  final d = DateTime.parse(purchaseIso);
  final next = DateTime(d.year, d.month + 1, 1);
  return '${next.year}-${next.month.toString().padLeft(2, '0')}-01';
}

/// شهر بعد شهر إهلاك بيومه الأول — تسلسل الأقساط.
String nextDepreciationMonth(String monthIso) {
  final d = DateTime.parse(monthIso);
  final next = DateTime(d.year, d.month + 1, 1);
  return '${next.year}-${next.month.toString().padLeft(2, '0')}-01';
}

/// اليوم الحالي ISO — للمدقق (تُمرَّر حاقناً لا تُقرأ عشوائياً).
String fixedAssetTodayIso() => todayIsoDate();
