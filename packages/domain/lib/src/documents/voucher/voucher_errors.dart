part of 'voucher.dart';

/// أخطاء التحقق — أنواع محمولة بيانات لا رسائل جاهزة (نمط الأطراف
/// والفواتير): الواجهة وحدها تقرر الصياغة المعروضة، و
/// [describeVoucherValidationError] تخدم الاختبارات وصفوف الفشل حصراً.
sealed class VoucherValidationError {
  const VoucherValidationError();
}

/// تاريخ السند ليس ISO «YYYY-MM-DD» صالحاً (D-077).
class VoucherDateInvalid extends VoucherValidationError {
  final String dateText;

  const VoucherDateInvalid(this.dateText);
}

/// مبلغ السند صفر أو سالب — الصفر لا قيمة له بمستند نقدي.
class VoucherAmountInvalid extends VoucherValidationError {
  const VoucherAmountInvalid();
}

/// لقطة السعر غير موجبة (D-082).
class VoucherFxRateInvalid extends VoucherValidationError {
  const VoucherFxRateInvalid();
}

/// سند بلا طرف وبلا حساب مباشر معاً، أو بالاثنين معاً — أحدهما حصراً
/// (س-12..س-15).
class VoucherPartyAndAccountExclusive extends VoucherValidationError {
  const VoucherPartyAndAccountExclusive();
}

/// المطابقات على سند بغير طرف — المطابقة صفة الطرفي حصراً.
class VoucherAllocationWithDirectAccount extends VoucherValidationError {
  const VoucherAllocationWithDirectAccount();
}

/// صف مطابقة بمبلغ صفر أو سالب.
class VoucherAllocationAmountInvalid extends VoucherValidationError {
  final int invoiceId;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره، والغائب
  /// يُبقي المعرف الخام كما كان (عقد الجولات القائمة).
  final String? invoiceNumber;

  const VoucherAllocationAmountInvalid(this.invoiceId,
      {this.invoiceNumber});
}

/// فاتورة واحدة في صفين بمطابقات السند — الصف الواحد لكل فاتورة.
class VoucherAllocationDuplicated extends VoucherValidationError {
  final int invoiceId;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره.
  final String? invoiceNumber;

  const VoucherAllocationDuplicated(this.invoiceId, {this.invoiceNumber});
}

/// مجموع المطابقات تجاوز مبلغ السند — الفائض نتيجة السند لا المطابقة.
class VoucherAllocationsExceedAmount extends VoucherValidationError {
  final int appliedDocMinor;
  final int amountDocMinor;

  const VoucherAllocationsExceedAmount(this.appliedDocMinor, this.amountDocMinor);
}

/// ─── الأنواع المحركية — تفحصها معاملة التخزين على ما خُزّن (نمط الفواتير) ───

/// لا فترة حاضنة للتاريخ (07 §1.5).
class VoucherNoPeriod extends VoucherValidationError {
  final String dateText;

  const VoucherNoPeriod(this.dateText);
}

/// الفترة الحاضنة مقفلة — الترحيل فيها مجمد.
class VoucherClosedPeriod extends VoucherValidationError {
  final String dateText;

  const VoucherClosedPeriod(this.dateText);
}

/// صندوق السند غير معروف (س-03: «صندوق غير معرف»).
class VoucherBoxMissing extends VoucherValidationError {
  const VoucherBoxMissing();
}

/// حساب الصندوق معطل (03 §6-3) — يختفي من الاختيار ولا يقيد عليه.
class VoucherBoxInactive extends VoucherValidationError {
  final String boxLabel;

  const VoucherBoxInactive(this.boxLabel);
}

/// عملة السند تخالف عملة صندوقه — سند كل صندوق بعملته (D-086 معروض).
class VoucherBoxCurrencyMismatch extends VoucherValidationError {
  const VoucherBoxCurrencyMismatch();
}

/// ن-73 (م9): سند بعملة الأساسية يحمل لقطة سعر أجنبية — التحويل
/// المحايد هو عقد الأساسية (D-082: لقطتها 1,000,000 دائماً) فلقطة
/// أخرى تضخم مكافئه الأساسي أضعافاً فيولّد فرق صرف وهمياً عند
/// المطابقة (المطبّق يصفو بلقطة فاتورته والسند بلقطته المخالفة)،
/// ويكفي السند بالأساسية لقطة الأساس حرفاً.
class VoucherBaseCurrencyFxRateInvalid extends VoucherValidationError {
  final int fxRate;

  const VoucherBaseCurrencyFxRateInvalid(this.fxRate);
}

/// الحساب المباشر غير موجود أو غير ورقي أو معطل (03 §1-2/§1-3).
class VoucherDirectAccountNotLedgerable extends VoucherValidationError {
  final String accountLabel;

  const VoucherDirectAccountNotLedgerable(this.accountLabel);
}

/// الحساب المباشر حساب صندوق — تحويل الصناديق مستنده لا سند (س-16).
class VoucherDirectAccountIsBox extends VoucherValidationError {
  final String accountLabel;

  const VoucherDirectAccountIsBox(this.accountLabel);
}

/// مطابقة على فاتورة غير موجودة.
class VoucherAllocationInvoiceUnknown extends VoucherValidationError {
  final int invoiceId;

  /// ن-78 (م10): الرقم الظاهر الذي ادّعته المسودة — والصف غير موجود
  /// فالمعرف يبقى الجواب الصادق عند غيابه.
  final String? invoiceNumber;

  const VoucherAllocationInvoiceUnknown(this.invoiceId,
      {this.invoiceNumber});
}

/// مطابقة على فاتورة مسودة — المطابقة للمرحّلة حصراً.
class VoucherAllocationInvoiceNotCommitted extends VoucherValidationError {
  final int invoiceId;
  final String stateLabel;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره.
  final String? invoiceNumber;

  const VoucherAllocationInvoiceNotCommitted(this.invoiceId, this.stateLabel,
      {this.invoiceNumber});
}

/// مطابقة على فاتورة مغطاة كلياً — مدفوعة أصلاً (F-063).
class VoucherAllocationInvoicePaid extends VoucherValidationError {
  final int invoiceId;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره.
  final String? invoiceNumber;

  const VoucherAllocationInvoicePaid(this.invoiceId, {this.invoiceNumber});
}

/// مطابقة على فاتورة لطرف آخر.
class VoucherAllocationWrongParty extends VoucherValidationError {
  final int invoiceId;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره.
  final String? invoiceNumber;

  const VoucherAllocationWrongParty(this.invoiceId, {this.invoiceNumber});
}

/// مطابقة خاطئة الاتجاه: قبض على شراء أو دفع على بيع (س-12/س-14).
class VoucherAllocationWrongKind extends VoucherValidationError {
  final int invoiceId;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره.
  final String? invoiceNumber;

  const VoucherAllocationWrongKind(this.invoiceId, {this.invoiceNumber});
}

/// مطابقة على فاتورة بعملة تخالف عملة السند (D-084 معروض).
class VoucherAllocationCurrencyMismatch extends VoucherValidationError {
  final int invoiceId;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره.
  final String? invoiceNumber;

  const VoucherAllocationCurrencyMismatch(this.invoiceId,
      {this.invoiceNumber});
}

/// المطبَّق تجاوز متبقي الفاتورة بعد مطابقات السندات المرحّلة.
class VoucherAllocationExceedsRemaining extends VoucherValidationError {
  final int invoiceId;
  final String invoiceLabel;
  final int remainingDocMinor;

  const VoucherAllocationExceedsRemaining(
      this.invoiceId, this.invoiceLabel, this.remainingDocMinor);
}

/// السند مرحّل أصلاً — الآلة مسودة ← مرحّل بلا رجوع (07 §1.2).
class VoucherStateNotDraft extends VoucherValidationError {
  final String stateLabel;

  const VoucherStateNotDraft(this.stateLabel);
}

// ═════════════════════════════════════════════════════════════════
// س104: أخطاء القبض المعلق بحساب الطريق — كلمة المالك: «ابدأ بدفعة
// المندوب 3» — أنواع محمولة بيانات لا رسائل (عرف المدقق) والوصف العربي
// في describeVoucherValidationError كما أخواتها.
// ═════════════════════════════════════════════════════════════════

/// تعليق غير القبض — قبض المندوب المعلق قبضٌ حصراً: سند الدفع خروج نقد
/// من صندوق المنشأة وليس من عهدة المندوب فلا يُعلَّق بيده أصلاً.
class VoucherHoldKindInvalid extends VoucherValidationError {
  final String kindLabel;

  const VoucherHoldKindInvalid(this.kindLabel);
}

/// تعليق قبض بغير طرف — التحصيل من عميل (ذمة تصفو بوقوع القبض) فلا
/// معنى لحساب مباشر على حساب الطريق، والقبض بغير طرف يبقى بيد أصحاب
/// الصلاحية بمسارهم المباشر حصراً.
class VoucherHoldRequiresParty extends VoucherValidationError {
  const VoucherHoldRequiresParty();
}

/// العملية على سند ليس معلقاً — الاعتماد والرفض على المعلق حصراً
/// (المرحّل لا يُعاد والمسودة تُرحَّل بمسارها العادي).
class VoucherStateNotHeld extends VoucherValidationError {
  final String stateLabel;

  const VoucherStateNotHeld(this.stateLabel);
}

/// تجاوز سقف العهدة (س105 — دفعة المندوب الرابعة) — إعداد منشأة
/// «سقف ما يحمله المندوب الواحد من تحصيلات معلقة»: عهدة المانِح
/// الحالية زائد التحصيل الجديد (بالوحدات الصغرى من العملة الأساسية)
/// تجاوزت السقف فرُفض التحصيل قبل أي كتابة — فلا يتراكم نقد المنشأة
/// بيد مندوبٍ بلا حدّ يعرفه المالك، والخلاص تسليم المعلَّق (اعتماد
/// صاحب الصلاحية أو رفضه).
class VoucherCustodyCapExceeded extends VoucherValidationError {
  /// عهدة المانِح الحالية (مجموع قبعاته المعلقة بالعملة الأساسية).
  final int custodyBaseMinor;

  /// السقف المفروض بالمنشأة (بالوحدات الصغرى من العملة الأساسية).
  final int capBaseMinor;

  /// التحصيل الجديد المرفوض محوَّلاً إلى العملة الأساسية.
  final int incomingBaseMinor;

  const VoucherCustodyCapExceeded({
    required this.custodyBaseMinor,
    required this.capBaseMinor,
    required this.incomingBaseMinor,
  });
}

/// ─── سلسلة السندات (س403 ب-2) — أنواع محمولة بيانات لا ألسنا (س369) ───

/// خطأ على مستوى السلسلة كلها — لا على سطر بعينه.
sealed class VoucherChainError {
  const VoucherChainError();
}

/// سلسلة بلا أسطر — لا ترحيل لفراغ.
class VoucherChainEmpty extends VoucherChainError {
  const VoucherChainEmpty();
}

/// سطر يخالف مشترك السلسلة (النوع أو التاريخ الواحد أو الصندوق الواحد
/// أو عملته أو لقطته) — الأسطر تشترك في مشتركاتها حرفاً (قرار (4)
/// «التاريخ الواحد» وضمان (هـ) «الصندوق بسقوط مغلق»).
class VoucherChainSharedMismatch extends VoucherChainError {
  /// موضع السطر المخالف (صفري الأصل — الواجهة تعرضه بواحد).
  final int line;

  /// اسم الحقل المشترك المخالف: kind/dateText/cashBoxId/currencyId/fxRate.
  final String field;

  const VoucherChainSharedMismatch(this.line, this.field);
}

/// مجموع سلسلة الدفع يتجاوز رصيد صندوقها المشترك — فحص المجموع مرة
/// واحدة (س392 (هـ)): كل سطر وحده قد يصح والمجموع هو الذي يحرس.
class VoucherChainBoxInsufficient extends VoucherChainError {
  /// رصيد الصندوق الآن بالوحدات الصغرى من العملية الأساسية.
  final int balanceBaseMinor;

  /// مجموع السلسلة كلها بالأساسية.
  final int totalBaseMinor;

  const VoucherChainBoxInsufficient({
    required this.balanceBaseMinor,
    required this.totalBaseMinor,
  });
}

/// أخطاء سطر بعينه من أسطر السلسلة — فحوص السند القائمة نفسها للسطر
/// نفسه، بموضعه لتسمّيه الواجهة (الإشارة إلى السطر المعطوب — قرار (ج)).
class VoucherChainLineErrors {
  /// موضع السطر (صفري الأصل — الواجهة تعرضه بواحد).
  final int line;

  /// أخطاء فحوص السند القائمة للسطر المعني.
  final List<VoucherValidationError> errors;

  const VoucherChainLineErrors({required this.line, required this.errors});
}

/// رفض ترحيل السلسلة — يحمل أخطاء مستوييها: مستوى السلسلة (مشتركاتها
/// ورصيد مجموعها) ومستوى السطر (فحوص السند لكل سطر بموضعه)، فلا سكوت
/// عن موضع الخطأ (نمط VoucherValidationException نفسه).
class VoucherChainException implements Exception {
  final List<VoucherChainError> chainErrors;
  final List<VoucherChainLineErrors> lineErrors;

  const VoucherChainException({
    this.chainErrors = const [],
    this.lineErrors = const [],
  });
}

/// ─── سلسلة التحويلات (س404 ب-3) — أنواع محمولة بيانات لا ألسنا (س369) ───

/// خطأ على مستوى سلسلة التحويلات كلها — لا على سطر بعينه.
sealed class TransferChainError {
  const TransferChainError();
}

/// سلسلة تحويلات بلا أسطر — لا ترحيل لفراغ.
class TransferChainEmpty extends TransferChainError {
  const TransferChainEmpty();
}

/// سطر يخالف مشترك سلسلة التحويلات (التاريخ الواحد أو صندوق المصدر
/// الواحد أو عملته أو لقطته) — س393: «الصندوق المصدر أعلى النموذج
/// وأسطره صناديق الاستقبال» فالمشتركات الأربعة رأس النموذج وحده.
class TransferChainSharedMismatch extends TransferChainError {
  /// موضع السطر المخالف (صفري الأصل — الواجهة تعرضه بواحد).
  final int line;

  /// اسم الحقل المشترك المخالف: dateText/fromBoxId/currencyId/fxRate.
  final String field;

  const TransferChainSharedMismatch(this.line, this.field);
}

/// مجموع سلسلة التحويلات يتجاوز رصيد صندوق مصدرها — فحص المجموع مرة
/// واحدة (س393: «وفحص الرصيد على المجموع»): كل سطر وحده قد يصح
/// والمجموع هو الذي يحرس.
class TransferChainBoxInsufficient extends TransferChainError {
  /// رصيد صندوق المصدر الآن بالوحدات الصغرى من العملة الأساسية.
  final int balanceBaseMinor;

  /// مجموع السلسلة كلها بالأساسية.
  final int totalBaseMinor;

  const TransferChainBoxInsufficient({
    required this.balanceBaseMinor,
    required this.totalBaseMinor,
  });
}

/// أخطاء سطر بعينه من أسطر سلسلة التحويلات — فحوص التحويل القائمة
/// نفسها للسطر نفسه، بموضعه لتسمّيه الواجهة (الإشارة إلى السطر
/// المعطوب — قرار (ج) بعرف ب-2).
class TransferChainLineErrors {
  /// موضع السطر (صفري الأصل — الواجهة تعرضه بواحد).
  final int line;

  /// أخطاء فحوص التحويل القائمة للسطر المعني.
  final List<CashTransferValidationError> errors;

  const TransferChainLineErrors({required this.line, required this.errors});
}

/// رفض ترحيل سلسلة التحويلات — يحمل أخطاء مستوييها: مستوى السلسلة
/// (مشتركاتها ورصيد مجموع مصدرها) ومستوى السطر (فحوص التحويل لكل
/// سطر بموضعه)، فلا سكوت عن موضع الخطأ (نمط VoucherChainException
/// نفسه بعرف ب-2).
class TransferChainException implements Exception {
  final List<TransferChainError> chainErrors;
  final List<TransferChainLineErrors> lineErrors;

  const TransferChainException({
    this.chainErrors = const [],
    this.lineErrors = const [],
  });
}
