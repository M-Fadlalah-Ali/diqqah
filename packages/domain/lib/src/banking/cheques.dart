/// سجل الشيكات (س458 — الوحدة الخامسة من موجة الوحدات بأمر المالك
/// «أرى إنهاء تنفيذ موجة الوحدات الجديدة كاملة بخطواتها الثمانية»):
/// سدّ فجوة D-219 المسمّاة — «ولا سجل شيكات — وكل منشأة تتعامل
/// بالتحويلات» — فوق المنفَّذ بس236/د10 (الصندوق الجاري البنكي
/// والتسوية والتحويل).
///
/// عقد الوحدة النقي:
/// - **السجل متابعة لا دفتر**: الشيك وعدٌ بتاريخ — تسجيله وتحصيله
///   وارتداده أرقام تشغيلية لا تمس قيود الدفتر حرفاً (D-219: «لا
///   حساب جديد بدليل الحسابات إلا بقرار لاحق عند التنفيذ» — فلا
///   حساب شيكات برسم التحصيل ولا قيد تلقائي؛ الترحيل المحاسبي بيد
///   المحاسب بسند القبض/الصرف القائم على الحساب الجاري).
/// - الاتجاهان: وارد (نتحصله من عميل) وصادر (نسدده لمورد) — على
///   صندوق جارٍ بنكي حصراً (الشيك أداة بنك).
/// - التاريخان: تحرير واستحقاق — والاستحقاق لا يسبق التحرير.
/// - الحالات: قيد الانتظار فمحصّل/مسدد أو مرتجع — والانتظار لا
///   يعود بعد الحسم (عرف حالات المستندات القائم: انتقال باتجاه
///   واحد).
library;

import '../common/dates.dart' show isValidIsoDate;

/// مسودة شيك كما تخرج من نموذج الواجهة قبل التحقق.
class ChequeDraft {
  /// رقم الشيك كما هو على الورقة.
  final String number;

  /// رقم الجهة (عميل نتحصل منه أو مورّد نسدد له) — يُحلّ بالسجل.
  final String partyNumber;

  /// الاتجاه — [kChequeReceived] وارد أو [kChequeIssued] صادر.
  final String direction;

  /// صندوق الحساب الجاري البنكي المعني (معرفه).
  final int cashBoxId;

  /// تاريخ تحرير الشيك (YYYY-MM-DD).
  final String issueDateText;

  /// تاريخ استحقاق الشيك (YYYY-MM-DD) — لا يسبق التحرير.
  final String dueDateText;

  /// المبلغ بوحدات الصغرى — موجب.
  final int amountMinor;

  const ChequeDraft({
    required this.number,
    required this.partyNumber,
    required this.direction,
    required this.cashBoxId,
    required this.issueDateText,
    required this.dueDateText,
    required this.amountMinor,
  });
}

/// أخطاء مدقق الشيك النوعية — الواجهة تصيغ لسانها لكل جنس (عرف
/// العملات والسندات القائم).
sealed class ChequeValidationError {
  const ChequeValidationError();
}

class ChequeNumberInvalid extends ChequeValidationError {
  const ChequeNumberInvalid();
}

class ChequePartyInvalid extends ChequeValidationError {
  const ChequePartyInvalid();
}

class ChequeDirectionInvalid extends ChequeValidationError {
  const ChequeDirectionInvalid();
}

class ChequeDatesInvalid extends ChequeValidationError {
  const ChequeDatesInvalid();
}

class ChequeAmountInvalid extends ChequeValidationError {
  const ChequeAmountInvalid();
}

/// مدقق مسودة الشيك النقي — يعود بكل الأخطاء دفعة واحدة (عرف المجال
/// القائم). الرقم 2..40 والجهة 1..40 والتاريخان صالحان والاستحقاق لا
/// يسبق التحرير والمبلغ موجب تحت سقف العدد الكبير.
List<ChequeValidationError> validateChequeDraft({
  required String number,
  required String partyNumber,
  required String direction,
  required String issueDateText,
  required String dueDateText,
  required int amountMinor,
}) {
  final errors = <ChequeValidationError>[];
  final num = number.trim();
  if (num.length < 2 || num.length > 40) {
    errors.add(const ChequeNumberInvalid());
  }
  final party = partyNumber.trim();
  if (party.isEmpty || party.length > 40) {
    errors.add(const ChequePartyInvalid());
  }
  if (direction != kChequeReceived && direction != kChequeIssued) {
    errors.add(const ChequeDirectionInvalid());
  }
  final issueOk = isValidIsoDate(issueDateText);
  final dueOk = isValidIsoDate(dueDateText);
  if (!issueOk || !dueOk || dueDateText.compareTo(issueDateText) < 0) {
    errors.add(const ChequeDatesInvalid());
  }
  if (amountMinor <= 0 || amountMinor > 1000000000000000) {
    errors.add(const ChequeAmountInvalid());
  }
  return errors;
}

/// حالات الشيك الثلاث — قيد الانتظار فمحصّل/مسدد أو مرتجع (بمعرفة
/// المحرك عند الانتقال، واللسان للواجهة).
const String kChequeStatusPending = 'pending';
const String kChequeStatusSettled = 'settled';
const String kChequeStatusReturned = 'returned';

/// اتجاهات الشيك — وارد (نتحصله) وصادر (نسدده).
const String kChequeReceived = 'received';
const String kChequeIssued = 'issued';

/// هل الحالة من حالات الشيك المعروفة؟ — حارس انتقال الحسم.
bool chequeStatusKnown(String status) =>
    status == kChequeStatusSettled || status == kChequeStatusReturned;
