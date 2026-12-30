/// الموازنات التقديرية (س455 — الوحدة الثالثة من موجة الوحدات بأمر
/// المالك «سننقل موجة الوحدات الجديدة كاملة إلى التنفيذ»): تنفيذ
/// القرار D-222 المؤجل — **بقالبه الخفيف**: ميزانية سطرٍ لكل حساب
/// ورقة بالسنة المالية، والمقارنة الفعلي/التقديري قراءة محسوبة من
/// القيود القائمة (لا أرقام مخزنة — D-089 نفسه).
///
/// س463 (بأمره «اجعل الموازنات التقديرية شهرية أو ربعية أو نصفية
/// أو سنوية»): السطر صار بدورته — سنةً كاملة أو نصفاً أو ربعاً أو
/// شهراً — فالسطر فريد بالحساب×السنة×الدورة (وعنصرها) والفعلي
/// محسوب داخل مدى الدورة من قيوده المرحّلة. والتسمية الموحدة بأمره
/// «التخطيط والموازنات التقديرية» — وحدة واحدة: التخطيط حين يدخل
/// لاحقاً يدخل تحتها بلا بوابة ثانية (بتراجعه عن إفراد التخطيط
/// ببوابة خاصة).
///
/// عقد الوحدة النقي:
/// - الحساب الهدف حر (411 المبيعات أو 541 الرواتب أو أخوهما) —
///   القيمة موجبة، والسطر فريد بالحساب×السنة×الدورة (فهرس فريد).
/// - **بلا قيود**: الميزانية أرقام تخطيط لا تمس الدفتر حرفاً —
///   والفعلي يقرأ من القيود المُرحّلة القائمة لحظة العرض.
library;

/// دورة سطر الموازنة — السنة كاملة فنصفها فربعها فشهرها.
const String kBudgetPeriodYear = 'year';
const String kBudgetPeriodHalf = 'half';
const String kBudgetPeriodQuarter = 'quarter';
const String kBudgetPeriodMonth = 'month';

/// هل الدورة من دورات الموازنة المعروفة؟
bool budgetPeriodKnown(String kind) =>
    kind == kBudgetPeriodYear ||
    kind == kBudgetPeriodHalf ||
    kind == kBudgetPeriodQuarter ||
    kind == kBudgetPeriodMonth;

/// عنصر الدورة الأعلى الصحيح لدورتها (السنة الكاملة عنصرها صفر —
/// والنصف 1..2 والربع 1..4 والشهر 1..12).
int budgetPeriodMaxIndex(String kind) => switch (kind) {
      kBudgetPeriodHalf => 2,
      kBudgetPeriodQuarter => 4,
      kBudgetPeriodMonth => 12,
      _ => 0,
    };

/// شهور الدورة بترتيبها — القلب المحسوب للمدى: السنة كلها، فالنصف
/// الأول 1..6 فالثاني 7..12، فالربع الثلاثة أشهره، فالشهر وحده.
List<int> budgetPeriodMonths(
    {required String periodKind, required int periodIndex}) {
  switch (periodKind) {
    case kBudgetPeriodHalf:
      return periodIndex == 1
          ? const [1, 2, 3, 4, 5, 6]
          : const [7, 8, 9, 10, 11, 12];
    case kBudgetPeriodQuarter:
      return List.generate(3, (i) => (periodIndex - 1) * 3 + i + 1);
    case kBudgetPeriodMonth:
      return [periodIndex];
    case kBudgetPeriodYear:
    default:
      return List.generate(12, (i) => i + 1);
  }
}

/// مسودة سطر موازنة كما تخرج من نموذج الواجهة قبل التحقق.
class BudgetLineDraft {
  /// الحساب الهدف (ورقة) — تقديره المطلوب.
  final String accountCode;

  /// السنة المالية للموازنة (اسم السنة نصاً كما بالسجل المالي).
  final String yearName;

  /// دورة السطر — [kBudgetPeriodYear] افتراضاً (القائم كله قبل س463).
  final String periodKind;

  /// عنصر الدورة (0 للسنة الكاملة — وإلا رقمه بدورته).
  final int periodIndex;

  /// المبلغ التقديري بوحدات الصغرى — موجب.
  final int amountMinor;

  const BudgetLineDraft({
    required this.accountCode,
    required this.yearName,
    this.periodKind = kBudgetPeriodYear,
    this.periodIndex = 0,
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

class BudgetLinePeriodInvalid extends BudgetLineValidationError {
  const BudgetLinePeriodInvalid();
}

/// مدقق سطر الموازنة النقي — يعود بكل الأخطاء دفعة واحدة (عرف
/// المجال القائم). الحساب كودٌ 2..6 والسنة أربعة أرقام والمبلغ
/// موجب تحت سقف العدد الكبير — والدورة معروفة وعنصرها بدائرته
/// (س463).
List<BudgetLineValidationError> validateBudgetLineDraft({
  required String accountCode,
  required String yearName,
  required int amountMinor,
  String periodKind = kBudgetPeriodYear,
  int periodIndex = 0,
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
  final indexOk = periodIndex >= 0 &&
      periodIndex <= budgetPeriodMaxIndex(periodKind);
  if (!budgetPeriodKnown(periodKind) || !indexOk) {
    errors.add(const BudgetLinePeriodInvalid());
  }
  return errors;
}

/// انحراف الفعلي عن التقديري — القلب المحسوب للوحدة: موجب إن فاق
/// الفعليُّ التقديرَ (صرف فوق الموازنة) وسالب إن قصر عنه.
int budgetVarianceMinor({required int actualMinor, required int budgetedMinor}) =>
    actualMinor - budgetedMinor;
