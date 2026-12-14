/// د10 البنوك (D-224 — س236): مستند التسوية البنكية **بنمط تسوية
/// الصندوق** (س-17/F-067 حرفاً) — الصندوق هنا جارٍ بنكي (نوع الصندوق
/// الجارٍ من الترحيلة v38)، ورصيد كشف البنك المدخل يقارن بالرصيد
/// الدفتري للصندوق فالفرق عجزاً أو زيادة يقيد على 57 (س8 — الحساب
/// الواحد للعجز والزيادة)، وسبب نصي إلزامي للفرق، والفرق صفر لا يولّد
/// تسوية أصلاً (فالصندوقان يتطابقان دفترياً فلا مستند).
///
/// ن-36 (س324 — كلود 31/BR-1/BR-2): ثلاثة تصويبات على العقد ذاته:
/// (أ) الرصيد الدفتري اللقطة هو رصيد **بتاريخ الكشف** لا رصيد اليوم
/// — فكشف نهاية الشهر الماضي يُقارن برصيد لحظة نهاية الشهر، والفروق
/// الزمنية اللاحقة ليست فرق تسوية. (ب) صندوق بعملة أجنبية لقطة سعر
/// عملته هي مقياس رصيده الدفتري (سعر الأساس لا يُسمّى بعملة الصندوق).
/// (ج) بنود معلقة (إيداعات في الطريق/شيكات لم تُصرف بعد) تفسّر الفرق
/// الزمني فما طابقته البنود لا يُقيد على 57 أصلاً — لا يُقيد إلا ما
/// بقي بعد البنود عجزاً أو زيادة.
library;

import '../common/dates.dart' show isValidIsoDate;
import '../documents/voucher/voucher.dart';

/// بند تسوية معلق (ن-36 — ج): ما دفترنا ولم يظهر بكشف البنك بعد —
/// إما إيداع في الطريق (سجلناه دخولاً والبنك لم يظفره بعد فيزيد كشف
/// البنك المعدّل) أو شيك/سحب معلق (سجلناه خروجاً والمستفيد لم يصرفه
/// بعد فينقص كشف البنك المعدّل). البنود تفسّر الفرق الزمني فلا يُقيد
/// على 57 إلا ما بقي بعد البنود.
enum BankReconPendingKind {
  depositInTransit('deposit_in_transit', 'إيداع في الطريق'),
  outstanding('outstanding', 'شيك/سحب معلق');

  final String storageValue;
  final String label;

  const BankReconPendingKind(this.storageValue, this.label);

  static BankReconPendingKind fromStorage(String value) {
    for (final k in BankReconPendingKind.values) {
      if (k.storageValue == value) return k;
    }
    throw ArgumentError('نوع بند معلق غير معروف: $value');
  }
}

/// بند معلق واحد — وصفه الإلزامي ومقداره الموجب بعملة الصندوق.
class BankReconPendingItem {
  final BankReconPendingKind kind;
  final String label;
  final int amountDocMinor;

  const BankReconPendingItem({
    required this.kind,
    required this.label,
    required this.amountDocMinor,
  });
}

/// مسودة التسوية البنكية — الرصيدان بلقطة إنشاء المسودة (F-122/D-082:
/// عملة الصندوق هي عملة التسوية)، والاتجاه والمبلغ محسوبان من الفرق
/// لا مُدخلين (عقد «بنمط تسوية الصندوق»: العدد الفعلي يقارن بالدفتري).
class BankReconciliationDraft {
  final String dateText;
  final int cashBoxId;

  /// عملة الصندوق البنكي هي عملة التسوية.
  final int currencyId;
  final int fxRate;

  /// رصيد كشف البنك كما في الكشف (المدخل).
  final int statementBalanceDocMinor;

  /// الرصيد الدفتري للصندوق **بتاريخ الكشف** (اللقطة — ن-36 أ).
  final int bookBalanceDocMinor;

  /// البنود المعلقة المفسّرة للفرق الزمني (ن-36 ج) — فارغة افتراضاً.
  final List<BankReconPendingItem> pendingItems;

  /// سبب الفرق نصي إلزامي (س-17 عينه).
  final String reason;

  const BankReconciliationDraft({
    required this.dateText,
    required this.cashBoxId,
    this.currencyId = 1,
    this.fxRate = baseCurrencyFxRate,
    required this.statementBalanceDocMinor,
    required this.bookBalanceDocMinor,
    this.pendingItems = const [],
    required this.reason,
  });

  /// الفرق الخام = الكشف ناقص الدفتري قبل البنود (للعرض حصراً —
  /// ما طابقته البنود ليس عجزاً ولا زيادة).
  int get rawDifferenceDocMinor =>
      statementBalanceDocMinor - bookBalanceDocMinor;

  /// إجمالي الإيداعات في الطريق (تُضاف للكشف — البنك لم يظفرها بعد).
  int get pendingDepositsDocMinor => sumPending(BankReconPendingKind.depositInTransit);

  /// إجمالي الشيكات/السحب المعلق (تُنقص من الكشف — لم تُصرف بعد).
  int get pendingOutstandingDocMinor =>
      sumPending(BankReconPendingKind.outstanding);

  int sumPending(BankReconPendingKind kind) {
    var total = 0;
    for (final item in pendingItems) {
      if (item.kind == kind) total += item.amountDocMinor;
    }
    return total;
  }

  /// الكشف المعدّل = الكشف + إيداعات الطريق − المعلق لمصلحة البنك
  /// (ن-36 ج): ما دفترناه ولم يظهر بالكشف بعد يُستوفى قبل المقارنة.
  int get adjustedStatementDocMinor =>
      statementBalanceDocMinor +
      pendingDepositsDocMinor -
      pendingOutstandingDocMinor;

  /// فرق التسوية = الكشف المعدّل ناقص الدفتري — البنود استوفت ما
  /// استوفت فما بقي هو القابل للقيد حصراً (موجب: البنك أكثر فزيادة).
  int get differenceDocMinor =>
      adjustedStatementDocMinor - bookBalanceDocMinor;

  /// الاتجاه محسوب لا مُدخل — زيادة إن كان كشف البنك المعدّل أكثر.
  CashAdjustmentDirection get direction => differenceDocMinor >= 0
      ? CashAdjustmentDirection.overage
      : CashAdjustmentDirection.shortage;

  /// المبلغ موجب ببنية المسودة (قيمة الفرق المتبقي المطلقة).
  int get amountDocMinor => differenceDocMinor.abs();
}

/// أخطاء التسوية البنكية البنيوية — والمحركية في محرك التخزين.
sealed class BankReconciliationValidationError {
  const BankReconciliationValidationError();
}

class BankReconDateInvalid extends BankReconciliationValidationError {
  final String dateText;

  const BankReconDateInvalid(this.dateText);
}

class BankReconStatementBalanceInvalid extends BankReconciliationValidationError {
  const BankReconStatementBalanceInvalid();
}

class BankReconReasonRequired extends BankReconciliationValidationError {
  const BankReconReasonRequired();
}

/// الفرق المتبقي صفر بلا بنود معلقة لا يولّد تسوية (الصندوقان
/// متطابقان دفترياً) — ومع بنودٍ معلقة تستوفي الفرق كله تبقى التسوية
/// مستنداً يثبت المطابقة (ن-36 ج) بلا قيد على 57.
class BankReconNoDifference extends BankReconciliationValidationError {
  const BankReconNoDifference();
}

/// بند معلق بلا وصف — الوصف إلزامي إثباتاً للمراجعة (ن-36 ج).
class BankReconPendingLabelRequired extends BankReconciliationValidationError {
  final int itemIndex;

  const BankReconPendingLabelRequired(this.itemIndex);
}

/// بند معلق بمبلغ غير موجب — البنود تفسّر فروقاً حقيقية لا أصفاراً
/// (ن-36 ج).
class BankReconPendingAmountInvalid extends BankReconciliationValidationError {
  final int itemIndex;

  const BankReconPendingAmountInvalid(this.itemIndex);
}

/// الرصيد الدفتري اللقطة سالب (لا يحدث لصندوق سليم) — حرس بنية.
class BankReconBookBalanceInvalid extends BankReconciliationValidationError {
  const BankReconBookBalanceInvalid();
}

/// ─── الأنواع المحركية — تفحصها معاملة التخزين ───

class BankReconNoPeriod extends BankReconciliationValidationError {
  final String dateText;

  const BankReconNoPeriod(this.dateText);
}

class BankReconClosedPeriod extends BankReconciliationValidationError {
  final String dateText;

  const BankReconClosedPeriod(this.dateText);
}

class BankReconBoxMissing extends BankReconciliationValidationError {
  const BankReconBoxMissing();
}

/// الصندوق ليس جارياً بنكياً — التسوية البنكية للبنوك حصراً (نوع
/// الصندوق الجارٍ — الترحيلة v38).
class BankReconBoxNotBank extends BankReconciliationValidationError {
  final String boxName;

  const BankReconBoxNotBank(this.boxName);
}

class BankReconBoxInactive extends BankReconciliationValidationError {
  final String boxLabel;

  const BankReconBoxInactive(this.boxLabel);
}

class BankReconBoxCurrencyMismatch extends BankReconciliationValidationError {
  const BankReconBoxCurrencyMismatch();
}

/// صندوق بعملة أجنبية بلقطة سعر الأساس المحايدة (ن-36 ب) — الرصيد
/// الأساسي لا يُسمّى بعملة الصندوق: سجّل سعر عملتها أولاً فتُلتقط
/// لقطة صادقة بمقياسها.
class BankReconForeignRateMissing extends BankReconciliationValidationError {
  final String currencyCode;

  const BankReconForeignRateMissing(this.currencyCode);
}

class BankReconStateNotDraft extends BankReconciliationValidationError {
  final String stateLabel;

  const BankReconStateNotDraft(this.stateLabel);
}

class BankReconciliationValidationException implements Exception {
  final List<BankReconciliationValidationError> errors;

  const BankReconciliationValidationException(this.errors);

  @override
  String toString() =>
      'رفض مدقق التسوية البنكية: '
      '${errors.map(describeBankReconValidationError).join('؛ ')}';
}

/// المدقق البنيوي لمسودة التسوية البنكية (س-17 عينه بقواعد الرصيدين).
List<BankReconciliationValidationError> validateBankReconciliationStructure(
    BankReconciliationDraft draft) {
  final errors = <BankReconciliationValidationError>[];
  if (!isValidIsoDate(draft.dateText)) {
    errors.add(BankReconDateInvalid(draft.dateText));
  }
  if (draft.statementBalanceDocMinor < 0) {
    errors.add(const BankReconStatementBalanceInvalid());
  }
  if (draft.bookBalanceDocMinor < 0) {
    errors.add(const BankReconBookBalanceInvalid());
  }
  if (draft.amountDocMinor == 0 && draft.pendingItems.isEmpty) {
    errors.add(const BankReconNoDifference());
  }
  for (var i = 0; i < draft.pendingItems.length; i++) {
    final item = draft.pendingItems[i];
    if (item.label.trim().isEmpty) {
      errors.add(BankReconPendingLabelRequired(i));
    }
    if (item.amountDocMinor <= 0) {
      errors.add(BankReconPendingAmountInvalid(i));
    }
  }
  if (draft.reason.trim().isEmpty) {
    errors.add(const BankReconReasonRequired());
  }
  return errors;
}

/// وصف خطأ التسوية البنكية بلسان المستخدم (عقد رسائل المجال 08).
String describeBankReconValidationError(BankReconciliationValidationError e) {
  switch (e) {
    case BankReconDateInvalid(:final dateText):
      return 'تاريخ التسوية فاسد «$dateText» — الصيغة المعتمدة YYYY-MM-DD';
    case BankReconStatementBalanceInvalid():
      return 'رصيد كشف البنك لا يكون سالباً';
    case BankReconBookBalanceInvalid():
      return 'الرصيد الدفتري للصندوق البنكي لا يكون سالباً';
    case BankReconNoDifference():
      return 'لا فرق بين كشف البنك والدفتري فلا تسوية تُنشأ';
    case BankReconPendingLabelRequired(:final itemIndex):
      return 'وصف البند المعلق رقم ${itemIndex + 1} إلزامي — إثباتاً '
          'للمراجعة';
    case BankReconPendingAmountInvalid(:final itemIndex):
      return 'مبلغ البند المعلق رقم ${itemIndex + 1} يجب أن يكون موجباً';
    case BankReconReasonRequired():
      return 'سبب الفرق نصي إلزامي';
    case BankReconNoPeriod(:final dateText):
      return 'لا فترة مالية حاضنة للتاريخ $dateText';
    case BankReconClosedPeriod(:final dateText):
      return 'الفترة الحاضنة للتاريخ $dateText مقفلة';
    case BankReconBoxMissing():
      return 'الصندوق البنكي غير معروف (س-03)';
    case BankReconBoxNotBank(:final boxName):
      return 'الصندوق «$boxName» ليس جارياً بنكياً — التسوية البنكية للبنوك حصراً';
    case BankReconBoxInactive(:final boxLabel):
      return 'حساب الصندوق البنكي «$boxLabel» معطل (03 §6-3)';
    case BankReconBoxCurrencyMismatch():
      return 'عملة التسوية تخالف عملة صندوقها (D-086 معروض)';
    case BankReconForeignRateMissing(:final currencyCode):
      return 'صندوق بعملة أجنبية ($currencyCode) بلا سعر صرف مسجل — '
          'سجّل سعرها من شاشة العملات أولاً فتُلتقط لقطة بمقياسها '
          '(ن-36: سعر الأساس لا يُسمّى بعملة الصندوق)';
    case BankReconStateNotDraft(:final stateLabel):
      return 'التسوية البنكية مرحّلة أصلاً ($stateLabel) — بلا رجوع ولا تعديل (07 §1.2)';
  }
}
