/// الموازنات التقديرية (س455 — الوحدة الثالثة من موجة الوحدات بأمر
/// المالك «سننقل موجة الوحدات الجديدة كاملة إلى التنفيذ»): تنفيذ
/// القرار D-222 المؤجل — **بقالبه الخفيف**: ميزانية سطرٍ لكل حساب
/// ورقة بالسنة المالية، والمقارنة الفعلي/التقديري قراءة محسوبة من
/// القيود القائمة (لا أرقام مخزنة — D-089 نفسه).
///
/// عقد الوحدة النقي:
/// - الميزانية دفترَ تقديرٍ سنوياً: لكل حساب ورقة سطرٌ بمبلغ سنوي
///   واحد (لا موازنات شهرية مجزأة — صرامة الدفعة الأولى الصادقة:
///   سنةٌ واحدة ورقٌ واحد بمبلغ واحد).
/// - الحساب الهدف حر (411 المبيعات أو 541 الرواتب أو أخوهما) —
///   القيمة موجبة، والسطر فريد بالحساب×السنة (فهرس فريد حارساً).
/// - **بلا قيود**: الميزانية أرقام تخطيط لا تمس الدفتر حرفاً —
///   والفعلي يقرأ من القيود المُرحّلة القائمة لحظة العرض.
library;

/// مسودة سطر موازنة كما تخرج من نموذج الواجهة قبل التحقق.
class BudgetLineDraft {
  /// الحساب الهدف (ورقة) — تقديره المطلوب.
  final String accountCode;

  /// السنة المالية للموازنة (اسم السنة نصاً كما بالسجل المالي).
  final String yearName;

  /// المبلغ التقديري السنوي بوحدات الصغرى — موجب.
  final int amountMinor;

  const BudgetLineDraft({
    required this.accountCode,
    required this.yearName,
    required this.amountMinor,
  });
}

/// أخطاء مدقق سطر الموازنة النوعية — الواجهة تصيغ لسانها لكل جنس.
sealed class BudgetLineValidationError {
  const BudgetLineValidationError();
}

class BudgetLineAccountInvalid extends BudgetLineValidationError {
  const BudgetLineAccountInvalid();
}

class BudgetLineYearInvalid extends BudgetLineValidationError {
  const BudgetLineYearInvalid();
}

class BudgetLineAmountInvalid extends BudgetLineValidationError {
  const BudgetLineAmountInvalid();
}

/// مدقق سطر الموازنة النقي — يعود بكل الأخطاء دفعة واحدة (عرف
/// المجال القائم). الحساب كودٌ 2..6 والسنة أربعة أرقام والمبلغ
/// موجب تحت سقف العدد الكبير.
List<BudgetLineValidationError> validateBudgetLineDraft({
  required String accountCode,
  required String yearName,
  required int amountMinor,
}) {
  final errors = <BudgetLineValidationError>[];
  final code = accountCode.trim();
  if (code.length < 2 || code.length > 6) {
    errors.add(const BudgetLineAccountInvalid());
  }
  final year = yearName.trim();
  if (year.length != 4 || int.tryParse(year) == null) {
    errors.add(const BudgetLineYearInvalid());
  }
  if (amountMinor <= 0 || amountMinor > 1000000000000000) {
    errors.add(const BudgetLineAmountInvalid());
  }
  return errors;
}

/// انحراف الفعلي عن التقديري — القلب المحسوب للوحدة: موجب إن فاق
/// الفعليُّ التقديرَ (صرف فوق الموازنة) وسالب إن قصر عنه.
int budgetVarianceMinor({required int actualMinor, required int budgetedMinor}) =>
    actualMinor - budgetedMinor;
