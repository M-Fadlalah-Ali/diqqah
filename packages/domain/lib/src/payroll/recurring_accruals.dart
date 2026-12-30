/// الرواتب والاستحقاقات المتكررة (س454 — الوحدة الثانية من موجة
/// الوحدات بأمر المالك): تنفيذ القرار D-221 المؤجل بقالبه الخفيف
/// المعروض بالنص («سطر استحقاق متكرر» — قياس شهري خفيف لا نظام
/// رواتب كامل).
///
/// عقد الوحدة النقي:
/// - الاستحقاق قيد عام شهري متكرر: مدين حساب المصروف (541 الرواتب
///   أو أخوته) / دائن 213 «مصروفات مستحقة» — بلا صندوق ولا رقم
///   سند: استحقاقٌ لا دفع (الدفع لاحقاً بسند دفع عادي على 213).
/// - الوحدة تُفعّل الحسابين عند أول استحقاق (213 كان معطلاً بلا آلية
///   — D-221: «يبقى بحالته حتى التنفيذ»؛ 541 كان يدوياً بحصر).
/// - الدفع يسدد الاستحقاق: سند دفع على 213 من صندوق (المحرك القائم)
///   فتنكسر ذمة 213 بالسداد لا بالاستحقاق — والقيدان متوازنان حرفاً.
/// - الشهر مرة واحدة: تكرار الشهر نفسه مرفوض بفهرس فريد؛ والفترة
///   مفتوحة حارساً (عرف الفواتير والسندات).
library;

import '../common/dates.dart' show isValidIsoDate;

/// مسودة استحقاق متكرر كما تخرج من نموذج الواجهة قبل التحقق —
/// قيم بلسان الإنسان بوحدات الصغرى (المجال لا يعرف العملة — أساس
/// حصراً).
class RecurringAccrualDraft {
  final String name;

  /// حساب المصروف المستحق (541 الرواتب أو أخوه مصروف) — المدين.
  final String expenseAccountCode;

  /// شهر الاستحقاق «YYYY-MM-01» — قسط الشهر كله مرة واحدة.
  final String monthText;

  final int amountMinor;

  const RecurringAccrualDraft({
    required this.name,
    required this.expenseAccountCode,
    required this.monthText,
    required this.amountMinor,
  });
}

/// أخطاء مدقق الاستحقاق النوعية — الواجهة تصيغ لسانها لكل جنس
/// (عرف العملات والسندات القائم).
sealed class RecurringAccrualValidationError {
  const RecurringAccrualValidationError();
}

class RecurringAccrualNameInvalid
    extends RecurringAccrualValidationError {
  const RecurringAccrualNameInvalid();
}

class RecurringAccrualAccountInvalid
    extends RecurringAccrualValidationError {
  const RecurringAccrualAccountInvalid();
}

class RecurringAccrualMonthInvalid
    extends RecurringAccrualValidationError {
  const RecurringAccrualMonthInvalid();
}

class RecurringAccrualAmountInvalid
    extends RecurringAccrualValidationError {
  const RecurringAccrualAmountInvalid();
}

/// مدقق مسودة الاستحقاق النقي — يعود بكل الأخطاء دفعة واحدة (عرف
/// المجال القائم). الشهر «YYYY-MM-01» حرفاً (يومه الأول حصراً —
/// عرف الأقساط بس453) وغير مستقبلي (لا استحقاق لشهر لم يبدأ).
List<RecurringAccrualValidationError> validateRecurringAccrualDraft(
    {required String name,
    required String expenseAccountCode,
    required String monthText,
    required int amountMinor,
    required String todayIso}) {
  final errors = <RecurringAccrualValidationError>[];
  final trimmed = name.trim();
  if (trimmed.length < 3 || trimmed.length > 80) {
    errors.add(const RecurringAccrualNameInvalid());
  }
  final code = expenseAccountCode.trim();
  if (code.length < 2 || code.length > 6) {
    errors.add(const RecurringAccrualAccountInvalid());
  }
  if (!_isMonthStart(monthText)) {
    errors.add(const RecurringAccrualMonthInvalid());
  } else if (todayIso.length >= 7 &&
      monthText.substring(0, 7).compareTo(todayIso.substring(0, 7)) > 0) {
    errors.add(const RecurringAccrualMonthInvalid());
  }
  if (amountMinor <= 0 || amountMinor > 1000000000000000) {
    errors.add(const RecurringAccrualAmountInvalid());
  }
  return errors;
}

/// الشهر بصيغة «YYYY-MM-01» (يومه الأول) — عرف الأقساط بس453.
bool _isMonthStart(String monthText) =>
    monthText.length == 10 &&
    monthText.endsWith('-01') &&
    isValidIsoDate(monthText);
