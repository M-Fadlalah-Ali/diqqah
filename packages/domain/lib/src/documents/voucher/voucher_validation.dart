part of 'voucher.dart';

/// المدقق البنيوي قبل الحفظ (نمط الفواتير): البنية هنا، والفحوص
/// المحركية (وجود الصندوق ونشاط حسابه وعملته، ومرحّلية فواتير المطابقة
/// وانتماؤها للطرف وبقاؤها مفتوحة، والفترة المفتوحة) في محرك التخزين —
/// ويعيد قائمة الأخطاء فارغةً إذا سلمت المسودة بنيوياً.
List<VoucherValidationError> validateVoucherDraftStructure(VoucherDraft draft) {
  final errors = <VoucherValidationError>[];
  if (!isValidIsoDate(draft.dateText)) {
    errors.add(VoucherDateInvalid(draft.dateText));
  }
  if (draft.amountDocMinor <= 0) {
    errors.add(const VoucherAmountInvalid());
  }
  if (draft.fxRate <= 0) {
    errors.add(const VoucherFxRateInvalid());
  }
  final hasParty = draft.partyId != null;
  final hasDirect = draft.directAccountId != null;
  if (hasParty == hasDirect) {
    errors.add(const VoucherPartyAndAccountExclusive());
  }
  if (!hasParty && draft.allocations.isNotEmpty) {
    errors.add(const VoucherAllocationWithDirectAccount());
  }
  final seen = <int>{};
  for (final a in draft.allocations) {
    if (a.appliedDocMinor <= 0) {
      errors.add(VoucherAllocationAmountInvalid(a.invoiceId,
          invoiceNumber: a.invoiceNumber));
    }
    if (!seen.add(a.invoiceId)) {
      errors.add(VoucherAllocationDuplicated(a.invoiceId,
          invoiceNumber: a.invoiceNumber));
    }
  }
  if (draft.appliedDocTotal > draft.amountDocMinor) {
    errors.add(VoucherAllocationsExceedAmount(
        draft.appliedDocTotal, draft.amountDocMinor));
  }
  return errors;
}

/// مرشح فاتورة مفتوحة للتوزيع الآلي — المتبقي بعملة الفاتورة بعد مطابقات
/// السندات المرحّلة (المسودات مقترحات لا تُحسب).
class OpenInvoiceCandidate {
  final int invoiceId;
  final int remainingDocMinor;
  final String dateText;
  final String? dueDateText;
  final String number;

  const OpenInvoiceCandidate({
    required this.invoiceId,
    required this.remainingDocMinor,
    required this.dateText,
    this.dueDateText,
    required this.number,
  });
}

/// التوزيع الآلي بالأقدمية (02 §8/س-12): المستحق أولاً بتاريخ استحقاقه،
/// وغير المستحق تُؤخَّر به تاريخه (بلا استحقاق آخر ما يكون)، ثم التاريخ
/// ثم الرقم — **اقتراح معدَّل قبل الترحيل لا قرار نهائي** (06 §4)،
/// والمتبقي من السند بلا صفوف = «رصيد مقدّم».
List<VoucherAllocationDraft> proposeOldestAllocations({
  required int amountDocMinor,
  required List<OpenInvoiceCandidate> openInvoices,
}) {
  final sorted = [...openInvoices]..sort((a, b) {
      final dueA = a.dueDateText ?? '9999-12-31';
      final dueB = b.dueDateText ?? '9999-12-31';
      var r = dueA.compareTo(dueB);
      if (r != 0) return r;
      r = a.dateText.compareTo(b.dateText);
      if (r != 0) return r;
      return a.number.compareTo(b.number);
    });
  final out = <VoucherAllocationDraft>[];
  var left = amountDocMinor;
  for (final c in sorted) {
    if (left <= 0) break;
    if (c.remainingDocMinor <= 0) continue;
    final take = left < c.remainingDocMinor ? left : c.remainingDocMinor;
    // ن-78 (م10): المرشح يحمل رقمه الظاهر فتذكره رسائل المدقق.
    out.add(VoucherAllocationDraft(
      invoiceId: c.invoiceId,
      appliedDocMinor: take,
      invoiceNumber: c.number,
    ));
    left -= take;
  }
  return out;
}

/// المكافئ الأساسي للمطبَّق بلقطة فاتورته (D-084/F-122) — الذمة تصفو
/// بالقيمة المسجلة لها لا بقيمة لقطة السند، والفرق بين اللقطتين فرق
/// صرف محقق يقيَّد على 44/55 في موضع القيد (F-123/D-085).
int allocationBaseMinor(int appliedDocMinor, int invoiceFxRate) =>
    convertToBaseMinor(appliedDocMinor, invoiceFxRate);

/// وصف عربي لصفوف الفشل حصراً — الواجهة حرية صياغتها المعروضة (F-162).
///
/// ن-78 (م10): [doc] و[base] لسانا عملتي المستند والأساس — بهما
/// تُنسّق مبالغ الرسائل بخانات عملتها وكودها («4,500.00 USD»)
/// وتُذكر الفواتير بأرقامها الظاهرة، وبغيابهما تبقى الأرقام خاماً
/// صادقة كما كتبها عقد الجولات القائمة حرفاً (الاختبارات تحرسها).
String describeVoucherValidationError(VoucherValidationError error,
        {MessageCurrency? doc, MessageCurrency? base}) =>
    switch (error) {
      VoucherDateInvalid(:final dateText) =>
        'تاريخ السند «$dateText» ليس بتاريخ صالح (YYYY-MM-DD)',
      VoucherAmountInvalid() => 'مبلغ السند يجب أن يكون أكبر من صفر',
      VoucherFxRateInvalid() => 'لقطة سعر السند يجب أن تكون موجبة',
      VoucherPartyAndAccountExclusive() =>
        'السند إما لطرف معروف وإما على حساب مباشر بغير طرف — ولا يجوز الاثنان معاً ولا تفويتهما',
      VoucherAllocationWithDirectAccount() =>
        'المطابقات للسند الطرفي حصراً — والسند بغير طرف يقيد كله على حسابه المباشر',
      VoucherAllocationAmountInvalid(:final invoiceId, :final invoiceNumber) =>
        'مطبَّق الفاتورة رقم ${invoiceNumber ?? invoiceId} يجب أن يكون أكبر من صفر',
      VoucherAllocationDuplicated(:final invoiceId, :final invoiceNumber) =>
        'الفاتورة رقم ${invoiceNumber ?? invoiceId} وردت في صفين — صف واحد لكل فاتورة',
      VoucherAllocationsExceedAmount(
        :final appliedDocMinor,
        :final amountDocMinor,
      ) =>
        'مجموع المطابقات ${messageMinorAmount(appliedDocMinor, doc)} تجاوز '
            'مبلغ السند ${messageMinorAmount(amountDocMinor, doc)}',
      VoucherNoPeriod(:final dateText) =>
        'تاريخ السند $dateText خارج كل الفترات — لا فترة حاضنة له',
      VoucherClosedPeriod(:final dateText) =>
        'فترة السند $dateText مقفلة — الترحيل فيها مجمد',
      VoucherBoxMissing() => 'صندوق السند غير معروف',
      VoucherBoxInactive(:final boxLabel) =>
        'حساب الصندوق «$boxLabel» معطل — يختفي من الاختيار',
      VoucherBoxCurrencyMismatch() =>
        'عملة السند تخالف عملة صندوقه — سند كل صندوق بعملته',
      VoucherBaseCurrencyFxRateInvalid(:final fxRate) =>
        'سند بعملة الأساسية لقطته سعرُ الأساس حصراً — اللقطة المكتوبة '
            '${doc == null && base == null ? fxRate : displayRateToBase(fxRate)} '
            'تخالف التحويل المحايد فتولّد فرق صرف وهمياً عند '
            'المطابقة',
      VoucherDirectAccountNotLedgerable(:final accountLabel) =>
        'الحساب المباشر «$accountLabel» غير صالح للقيد — ورقي مفعّل حصراً',
      VoucherDirectAccountIsBox(:final accountLabel) =>
        'الحساب المباشر «$accountLabel» حساب صندوق — التحويل بين الصناديق مستنده الخاص',
      VoucherAllocationInvoiceUnknown(:final invoiceId, :final invoiceNumber) =>
        'مطابقة على فاتورة غير موجودة (رقم ${invoiceNumber ?? invoiceId})',
      VoucherAllocationInvoiceNotCommitted(
        :final invoiceId,
        :final stateLabel,
        :final invoiceNumber,
      ) =>
        'مطابقة على فاتورة لا تزال مسودة '
            '(رقم ${invoiceNumber ?? invoiceId}، حالتها $stateLabel)',
      VoucherAllocationInvoicePaid(:final invoiceId, :final invoiceNumber) =>
        'الفاتورة رقم ${invoiceNumber ?? invoiceId} مغطاة كلياً — '
            'مطابقة إضافية عليها مرفوضة',
      VoucherAllocationWrongParty(:final invoiceId, :final invoiceNumber) =>
        'الفاتورة رقم ${invoiceNumber ?? invoiceId} لطرف آخر — '
            'المطابقة لفواتير الطرف نفسه',
      VoucherAllocationWrongKind(:final invoiceId, :final invoiceNumber) =>
        'اتجاه المطابقة خاطئ للفاتورة رقم ${invoiceNumber ?? invoiceId} — '
            'القبض على بيعاته والدفع على مشترياته',
      VoucherAllocationCurrencyMismatch(
        :final invoiceId,
        :final invoiceNumber,
      ) =>
        'الفاتورة رقم ${invoiceNumber ?? invoiceId} بعملة تخالف عملة السند',
      VoucherAllocationExceedsRemaining(
        :final invoiceLabel,
        :final remainingDocMinor,
      ) =>
        'مطبَّق الفاتورة «$invoiceLabel» تجاوز متبقيها '
            '${messageMinorAmount(remainingDocMinor, doc)}',
      VoucherStateNotDraft(:final stateLabel) =>
        'السند مرحّل أصلاً (حالته $stateLabel) — بلا رجوع ولا تعديل',
      // س104: أوصاف القبض المعلق — بلسان الواقع لا المصطلح.
      VoucherHoldKindInvalid(:final kindLabel) =>
        'التحصيل المعلق قبض حصراً — «$kindLabel» لا يُعلَّق بيد المندوب '
            'وسند الدفع بمسار أصحاب الصلاحية حصراً',
      VoucherHoldRequiresParty() =>
        'التحصيل المعلق من عميل حصراً — القبض بغير طرف (حساب مباشر) '
            'لا يمر بحساب الطريق',
      VoucherStateNotHeld(:final stateLabel) =>
        'العملية على التحصيل المعلق حصراً (حالة السند $stateLabel)',
      // س105: لسان سقف العهدة — الأرقام بلسان عملة الأساس حين يحمله
      // المستدعي (ن-78 م10)، وبالخام الصادق بدونه.
      VoucherCustodyCapExceeded(
        :final custodyBaseMinor,
        :final capBaseMinor,
        :final incomingBaseMinor,
      ) =>
        'تجاوز سقف العهدة: السقف ${messageMinorAmount(capBaseMinor, base)} '
            'وعهدة المانِح الحالية '
            '${messageMinorAmount(custodyBaseMinor, base)} والتحصيل الجديد '
            '${messageMinorAmount(incomingBaseMinor, base)} — '
            'سلّم التحصيلات المعلقة للصندوق أولاً (الاعتماد بيد صاحب '
            'الصلاحية)',
    };

/// رفض مدقق السند — يحمل الأخطاء النوعية المحمولة (نمط الفواتير).
class VoucherValidationException implements Exception {
  final List<VoucherValidationError> errors;

  const VoucherValidationException(this.errors);

  @override
  String toString() =>
      'رفض مدقق السند: ${errors.map(describeVoucherValidationError).join('؛ ')}';
}

/// ─── التحويل بين الصناديق (س-16/F-068) ───

/// مسودة تحويل بين صندوقين (س-16): بعملة واحدة على الطرفين قيدان
/// متوازنان — وبعملتين مختلفتين (بأمر المالك 2026-12-29 — «الموافقة
/// الأربعة»/بند الدولرة الأول): رِجلان بلسانين — المرسل بعملة صندوقه
/// والمستلَم بعملة صندوق الاستقبال، وفرق الصرف آلياً على 44/55 عين
/// سابقة السندات (D-085). قيدُه من دفتر النقدية بحركة صندوق على كل
/// طرف بمرجعية متبادلة.
class CashTransferDraft {
  final String dateText;
  final int fromBoxId;
  final int toBoxId;
  final int amountDocMinor;
  final int currencyId;
  final int fxRate;
  final String? narration;

  /// رِجل الاستقبال للتحويل بين عملتين: المبلغ المستلَم بعملة صندوق
  /// الاستقبال — غائبة (null) في التحويل بعملة واحدة على الطرفين كما
  /// كان دائماً.
  final int? toAmountDocMinor;

  /// لقطة صرف رِجل الاستقبال (عملة صندوق الاستقبال إلى الأساس) —
  /// مع [toAmountDocMinor] معاً أو خالٍ معه حصراً.
  final int? toFxRate;

  const CashTransferDraft({
    required this.dateText,
    required this.fromBoxId,
    required this.toBoxId,
    required this.amountDocMinor,
    this.currencyId = 1,
    this.fxRate = baseCurrencyFxRate,
    this.narration,
    this.toAmountDocMinor,
    this.toFxRate,
  });
}

/// أخطاء التحويل البنيوية — والمحركية (وجود الصندوقين وعملتهما ورصيد
/// المرسل والفترة) في محرك التخزين.
sealed class CashTransferValidationError {
  const CashTransferValidationError();
}

class TransferDateInvalid extends CashTransferValidationError {
  final String dateText;

  const TransferDateInvalid(this.dateText);
}

class TransferAmountInvalid extends CashTransferValidationError {
  const TransferAmountInvalid();
}

class TransferFxRateInvalid extends CashTransferValidationError {
  const TransferFxRateInvalid();
}

class TransferSameBox extends CashTransferValidationError {
  const TransferSameBox();
}

/// ─── الأنواع المحركية للتحويل — تفحصها معاملة التخزين ───

/// لا فترة حاضنة للتاريخ (07 §1.5).
class TransferNoPeriod extends CashTransferValidationError {
  final String dateText;

  const TransferNoPeriod(this.dateText);
}

/// الفترة الحاضنة مقفلة.
class TransferClosedPeriod extends CashTransferValidationError {
  final String dateText;

  const TransferClosedPeriod(this.dateText);
}

/// أحد الصندوقين غير معروف (س-03).
class TransferBoxMissing extends CashTransferValidationError {
  const TransferBoxMissing();
}

/// حساب أحد الصندوقين معطل (03 §6-3).
class TransferBoxInactive extends CashTransferValidationError {
  final String boxLabel;

  const TransferBoxInactive(this.boxLabel);
}

/// عملتا الصندوقين مختلفتان (س439 — بأمر المالك): التحويل بين عملتين
/// جائز برِجل استقبال تامة — وهذه الأخطاء تحرس شكل الرجل لا الخلط ذاته.
class TransferReceivedLegInvalid extends CashTransferValidationError {
  const TransferReceivedLegInvalid();
}

/// مبلغ الاستقبال (بعملة صندوق الاستقبال) يجب أن يكون أكبر من صفر.
class TransferToAmountInvalid extends CashTransferValidationError {
  const TransferToAmountInvalid();
}

/// لقطة صرف الاستقبال يجب أن تكون موجبة (عين D-082).
class TransferToFxRateInvalid extends CashTransferValidationError {
  const TransferToFxRateInvalid();
}

/// التحويل بين عملتين يتطلب رِجل الاستقبال — المبلغ المستلَم بلغته
/// ولقطة صرفه (فحص محركي: يحتاج عملتي الصندوقين).
class TransferCrossCurrencyLegRequired extends CashTransferValidationError {
  const TransferCrossCurrencyLegRequired();
}

/// الصندوقان بعملة واحدة فلا رِجل استقبال منفصلة — التحويل بعملة
/// واحدة سطراه المتقابلان حرفاً (فحص محركي).
class TransferSameCurrencyLegRedundant extends CashTransferValidationError {
  const TransferSameCurrencyLegRedundant();
}

/// رصيد صندوق المرسل لا يكفي — منع السالب الموحد (05 §7-2/س-16 §10.1).
class TransferSenderInsufficient extends CashTransferValidationError {
  final int balanceBaseMinor;
  final int amountBaseMinor;

  const TransferSenderInsufficient(this.balanceBaseMinor, this.amountBaseMinor);
}

/// التحويل مرحّل أصلاً — بلا رجوع ولا تعديل (07 §1.2).
class TransferStateNotDraft extends CashTransferValidationError {
  final String stateLabel;

  const TransferStateNotDraft(this.stateLabel);
}

/// المدقق البنيوي لمسودة التحويل (س-16: نفس الصندوق على الطرفين مرفوض).
List<CashTransferValidationError> validateCashTransferStructure(
    CashTransferDraft draft) {
  final errors = <CashTransferValidationError>[];
  if (!isValidIsoDate(draft.dateText)) {
    errors.add(TransferDateInvalid(draft.dateText));
  }
  if (draft.amountDocMinor <= 0) {
    errors.add(const TransferAmountInvalid());
  }
  if (draft.fxRate <= 0) {
    errors.add(const TransferFxRateInvalid());
  }
  if (draft.fromBoxId == draft.toBoxId) {
    errors.add(const TransferSameBox());
  }
  // س439: رِجل الاستقبال — معاً أو خالٍ معاً حصراً، وكلٌّ موجب إن حضر.
  final toAmount = draft.toAmountDocMinor;
  final toFx = draft.toFxRate;
  if ((toAmount == null) != (toFx == null)) {
    errors.add(const TransferReceivedLegInvalid());
  }
  if (toAmount != null && toAmount <= 0) {
    errors.add(const TransferToAmountInvalid());
  }
  if (toFx != null && toFx <= 0) {
    errors.add(const TransferToFxRateInvalid());
  }
  return errors;
}

/// ن-78 (م10): [base] لسان عملة الأساس — به يُنسّق رصيد المرسل
/// ومبلغ التحويل بخاناتها وكودها، وبغيابه خاماً صادقاً كما كان.
String describeCashTransferValidationError(CashTransferValidationError error,
        {MessageCurrency? base}) =>
    switch (error) {
      TransferDateInvalid(:final dateText) =>
        'تاريخ التحويل «$dateText» ليس بتاريخ صالح (YYYY-MM-DD)',
      TransferAmountInvalid() => 'مبلغ التحويل يجب أن يكون أكبر من صفر',
      TransferFxRateInvalid() => 'لقطة سعر التحويل يجب أن تكون موجبة',
      TransferSameBox() => 'التحويل من الصندوق إلى نفسه مرفوض — صندوقان مختلفان',
      TransferNoPeriod(:final dateText) =>
        'تاريخ التحويل $dateText خارج كل الفترات — لا فترة حاضنة له',
      TransferClosedPeriod(:final dateText) =>
        'فترة التحويل $dateText مقفلة — الترحيل فيها مجمد',
      TransferBoxMissing() => 'أحد صندوقي التحويل غير معروف',
      TransferBoxInactive(:final boxLabel) =>
        'حساب الصندوق «$boxLabel» معطل — يختفي من الاختيار',
      TransferReceivedLegInvalid() =>
        'رِجل الاستقبال ناقصة — المبلغ المستلَم ولقطة صرفه معاً أو خالٍ معاً',
      TransferToAmountInvalid() =>
        'المبلغ المستلَم بعملة صندوق الاستقبال يجب أن يكون أكبر من صفر',
      TransferToFxRateInvalid() => 'لقطة صرف الاستقبال يجب أن تكون موجبة',
      TransferCrossCurrencyLegRequired() =>
        'التحويل بين عملتين يتطلب مبلغ الاستقبال بلغته ولقطة صرفه',
      TransferSameCurrencyLegRedundant() =>
        'الصندوقان بعملة واحدة — لا مبلغ استقبال منفصلاً',
      TransferSenderInsufficient(:final balanceBaseMinor, :final amountBaseMinor) =>
        'رصيد صندوق المرسل ${messageMinorAmount(balanceBaseMinor, base)} '
            'لا يكفي عن مبلغ التحويل ${messageMinorAmount(amountBaseMinor, base)} '
            '— منع السالب',
      TransferStateNotDraft(:final stateLabel) =>
        'التحويل مرحّل أصلاً (حالته $stateLabel) — بلا رجوع ولا تعديل',
    };

class CashTransferValidationException implements Exception {
  final List<CashTransferValidationError> errors;

  const CashTransferValidationException(this.errors);

  @override
  String toString() =>
      'رفض مدقق التحويل: ${errors.map(describeCashTransferValidationError).join('؛ ')}';
}

/// ─── تسوية الصندوق (س-17/F-067) ───

/// مسودة تسوية صندوق (س-17): إدخال العدد الفعلي يقارن بالدفتري والفرق
/// عجزاً أو زيادة يقيد على 57 (س8) — وسبب نصي إلزامي للفرق، والفرق صفر
/// لا يولّد تسوية أصلاً (فالمبلغ موجب إلزاماً بالبنية).
class CashAdjustmentDraft {
  final String dateText;
  final int cashBoxId;

  /// عملة الصندوق هي عملة التسوية — واللقطة لحظتها (F-122/D-082).
  final int currencyId;
  final int fxRate;
  final CashAdjustmentDirection direction;
  final int amountDocMinor;

  /// سبب الفرق نصي إلزامي (س-17).
  final String reason;

  const CashAdjustmentDraft({
    required this.dateText,
    required this.cashBoxId,
    this.currencyId = 1,
    this.fxRate = baseCurrencyFxRate,
    required this.direction,
    required this.amountDocMinor,
    required this.reason,
  });
}

/// أخطاء التسوية البنيوية — والمحركية في محرك التخزين.
sealed class CashAdjustmentValidationError {
  const CashAdjustmentValidationError();
}

class AdjustmentDateInvalid extends CashAdjustmentValidationError {
  final String dateText;

  const AdjustmentDateInvalid(this.dateText);
}

class AdjustmentAmountInvalid extends CashAdjustmentValidationError {
  const AdjustmentAmountInvalid();
}

class AdjustmentFxRateInvalid extends CashAdjustmentValidationError {
  const AdjustmentFxRateInvalid();
}

class AdjustmentReasonRequired extends CashAdjustmentValidationError {
  const AdjustmentReasonRequired();
}

/// ─── الأنواع المحركية للتسوية — تفحصها معاملة التخزين ───

/// لا فترة حاضنة للتاريخ (07 §1.5).
class AdjustmentNoPeriod extends CashAdjustmentValidationError {
  final String dateText;

  const AdjustmentNoPeriod(this.dateText);
}

/// الفترة الحاضنة مقفلة.
class AdjustmentClosedPeriod extends CashAdjustmentValidationError {
  final String dateText;

  const AdjustmentClosedPeriod(this.dateText);
}

/// صندوق التسوية غير معروف (س-03).
class AdjustmentBoxMissing extends CashAdjustmentValidationError {
  const AdjustmentBoxMissing();
}

/// حساب صندوق التسوية معطل (03 §6-3).
class AdjustmentBoxInactive extends CashAdjustmentValidationError {
  final String boxLabel;

  const AdjustmentBoxInactive(this.boxLabel);
}

/// عملة التسوية تخالف عملة صندوقها (D-086 معروض).
class AdjustmentBoxCurrencyMismatch extends CashAdjustmentValidationError {
  const AdjustmentBoxCurrencyMismatch();
}

/// التسوية مرحّلة أصلاً — بلا رجوع ولا تعديل (07 §1.2).
class AdjustmentStateNotDraft extends CashAdjustmentValidationError {
  final String stateLabel;

  const AdjustmentStateNotDraft(this.stateLabel);
}

/// المدقق البنيوي لمسودة التسوية (س-17: سبب نصي إلزامي للفرق).
List<CashAdjustmentValidationError> validateCashAdjustmentStructure(
    CashAdjustmentDraft draft) {
  final errors = <CashAdjustmentValidationError>[];
  if (!isValidIsoDate(draft.dateText)) {
    errors.add(AdjustmentDateInvalid(draft.dateText));
  }
  if (draft.amountDocMinor <= 0) {
    errors.add(const AdjustmentAmountInvalid());
  }
  if (draft.fxRate <= 0) {
    errors.add(const AdjustmentFxRateInvalid());
  }
  if (draft.reason.trim().isEmpty) {
    errors.add(const AdjustmentReasonRequired());
  }
  return errors;
}

String describeCashAdjustmentValidationError(
        CashAdjustmentValidationError error) =>
    switch (error) {
      AdjustmentDateInvalid(:final dateText) =>
        'تاريخ التسوية «$dateText» ليس بتاريخ صالح (YYYY-MM-DD)',
      AdjustmentAmountInvalid() =>
        'فرق التسوية يجب أن يكون أكبر من صفر — والفرق صفر لا يولّد تسوية',
      AdjustmentFxRateInvalid() => 'لقطة سعر التسوية يجب أن تكون موجبة',
      AdjustmentReasonRequired() => 'سبب تسوية الصندوق إلزامي للفرق',
      AdjustmentNoPeriod(:final dateText) =>
        'تاريخ التسوية $dateText خارج كل الفترات — لا فترة حاضنة له',
      AdjustmentClosedPeriod(:final dateText) =>
        'فترة التسوية $dateText مقفلة — الترحيل فيها مجمد',
      AdjustmentBoxMissing() => 'صندوق التسوية غير معروف',
      AdjustmentBoxInactive(:final boxLabel) =>
        'حساب الصندوق «$boxLabel» معطل — يختفي من الاختيار',
      AdjustmentBoxCurrencyMismatch() =>
        'عملة التسوية تخالف عملة صندوقها',
      AdjustmentStateNotDraft(:final stateLabel) =>
        'التسوية مرحّلة أصلاً (حالتها $stateLabel) — بلا رجوع ولا تعديل',
    };

class CashAdjustmentValidationException implements Exception {
  final List<CashAdjustmentValidationError> errors;

  const CashAdjustmentValidationException(this.errors);

  @override
  String toString() =>
      'رفض مدقق التسوية: ${errors.map(describeCashAdjustmentValidationError).join('؛ ')}';
}

/// ═══ س162 — بقية فكرة المندوب (بكلمة المالك: «والمتبقي من فكرة المندوب
/// (شرائح الأعمار والقصر «تحصيلاتي»…)») ═══
///
/// شرائح أعمار العهدة بنص س105 الموثق «توزيع الأعمار بشرائح
/// (0-7/8-15/…)»: دوال نقية بلا قاعدة ولا حالة مخزنة — عمر كل تحصيل
/// بالأيام الكاملة من طابع آخر تقديم (عرف س105: الأعمار من الطابعين
/// لا نصاً مخزناً) يُحسب بالتطبيق، والتوزيع هنا حصراً.

/// شريحة العمر الحاوية — الحدود الثابتة الأربع بنص التوثيق، واللسان
/// بالعربية كما عرف لسان الأعمار س105.
String custodyAgeSliceLabel(int ageDays) {
  if (ageDays <= 7) return 'حتى 7 أيام';
  if (ageDays <= 15) return '8-15 يوماً';
  if (ageDays <= 30) return '16-30 يوماً';
  return 'فوق 30 يوماً';
}

/// توزيع مدخلات العهدة على الشرائح — الخروج الشرائح غير الخالية فقط
/// بترتيبها الثابت: (الشريحة، العدد، المجموع بوحدات الأساسية)، والفارغ
/// يعود فارغاً فلا سطر شرائح بلا محتوى (نمط F-016 إظهار الواقع).
List<(String, int, int)> custodyAgeSliceDistribution(
    List<({int ageDays, int totalBaseMinor})> entries) {
  const order = <String>[
    'حتى 7 أيام',
    '8-15 يوماً',
    '16-30 يوماً',
    'فوق 30 يوماً',
  ];
  final counts = <String, (int, int)>{
    for (final s in order) s: (0, 0),
  };
  for (final e in entries) {
    final label = custodyAgeSliceLabel(e.ageDays);
    final (c, t) = counts[label]!;
    counts[label] = (c + 1, t + e.totalBaseMinor);
  }
  return [
    for (final s in order)
      if (counts[s]!.$1 > 0) (s, counts[s]!.$1, counts[s]!.$2),
  ];
}

/// ─── مدقق بنية سلسلة السندات (س403 ب-2) — نقي بلا قاعدة ───

/// مشتركات السلسلة الخمسة: أسطر السلسلة الواحدة تشترك في النوع
/// والتاريخ الواحد (قرار (4)) والصندوق الواحد بسقوطه المغلق (ضمان (هـ))
/// وعملته ولقطة سعره — والواجهة تجمعها بحقولها العليا فيحرسها المحرك من
/// الوصول المخالف (المحرك هو الحارس).
const List<String> kVoucherChainSharedFields = [
  'kind',
  'dateText',
  'cashBoxId',
  'currencyId',
  'fxRate',
];

/// مدقق بنية السلسلة الصرف: الفراغ سلسلة مرفوضة، وكل سطر يوافق أولها
/// في مشتركاتها الخمسة — أما فحوص السند لكل سطر بذاته فتسير بمحركها
/// القائم عند الترحيل (لا تُكرر هنا — نمط الفصل القائم).
List<VoucherChainError> validateVoucherChainStructure(
    List<VoucherDraft> lines) {
  if (lines.isEmpty) {
    return const [VoucherChainEmpty()];
  }
  final head = lines.first;
  final errors = <VoucherChainError>[];
  for (var i = 1; i < lines.length; i++) {
    final line = lines[i];
    if (line.kind != head.kind) {
      errors.add(VoucherChainSharedMismatch(i, 'kind'));
    }
    if (line.dateText != head.dateText) {
      errors.add(VoucherChainSharedMismatch(i, 'dateText'));
    }
    if (line.cashBoxId != head.cashBoxId) {
      errors.add(VoucherChainSharedMismatch(i, 'cashBoxId'));
    }
    if (line.currencyId != head.currencyId) {
      errors.add(VoucherChainSharedMismatch(i, 'currencyId'));
    }
    if (line.fxRate != head.fxRate) {
      errors.add(VoucherChainSharedMismatch(i, 'fxRate'));
    }
  }
  return errors;
}

/// س404 (ب-3): مشتركات سلسلة التحويلات — رأس النموذج وحده: التاريخ
/// الواحد وصندوق المصدر الواحد وعملته ولقطته (س393: «الصندوق المصدر
/// أعلى النموذج وأسطره صناديق الاستقبال») — والواجهة تجمعها بحقولها
/// العليا فيحرسها المحرك من الوصول المخالف (المحرك هو الحارس).
const List<String> kTransferChainSharedFields = [
  'dateText',
  'fromBoxId',
  'currencyId',
  'fxRate',
];

/// س404 (ب-3): مدقق بنية سلسلة التحويلات: الفراغ سلسلة مرفوضة، وكل
/// سطر يوافق أولها في مشتركاتها الأربعة — أما فحوص التحويل لكل سطر
/// بذاته فتسير بمحركها القائم عند الترحيل (لا تُكرر هنا — نمط الفصل
/// القائم بعرف ب-2).
List<TransferChainError> validateTransferChainStructure(
    List<CashTransferDraft> lines) {
  if (lines.isEmpty) {
    return const [TransferChainEmpty()];
  }
  final head = lines.first;
  final errors = <TransferChainError>[];
  for (var i = 1; i < lines.length; i++) {
    final line = lines[i];
    if (line.dateText != head.dateText) {
      errors.add(TransferChainSharedMismatch(i, 'dateText'));
    }
    if (line.fromBoxId != head.fromBoxId) {
      errors.add(TransferChainSharedMismatch(i, 'fromBoxId'));
    }
    if (line.currencyId != head.currencyId) {
      errors.add(TransferChainSharedMismatch(i, 'currencyId'));
    }
    if (line.fxRate != head.fxRate) {
      errors.add(TransferChainSharedMismatch(i, 'fxRate'));
    }
  }
  return errors;
}
