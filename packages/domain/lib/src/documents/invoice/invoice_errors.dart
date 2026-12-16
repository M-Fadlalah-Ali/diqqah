part of 'invoice.dart';

/// أخطاء التحقق — أنواع محمولة بيانات لا رسائل جاهزة (نمط الأطراف
/// والقيود): الواجهة وحدها تقرر الصياغة المعروضة، و
/// [describeInvoiceValidationError] تخدم الاختبارات وصفوف الفشل حصراً.
sealed class InvoiceValidationError {
  const InvoiceValidationError();
}

/// تاريخ ليس ISO «YYYY-MM-DD» صالحاً (D-077 المعتمد).
class InvoiceDateInvalid extends InvoiceValidationError {
  final String dateText;

  const InvoiceDateInvalid(this.dateText);
}

/// مرجع أمر غير موجود (س121) — الأمر المحذوف لا يُرجه فاتورة.
class InvoiceOrderNotFound extends InvoiceValidationError {
  final int orderId;

  const InvoiceOrderNotFound(this.orderId);
}

/// مرجع أمر غير مؤكد — التحويل من المؤكد حصراً (DQ-0707 عرفاً).
class InvoiceOrderNotConfirmed extends InvoiceValidationError {
  final int orderId;
  final String stateLabel;

  const InvoiceOrderNotConfirmed(this.orderId, this.stateLabel);
}

/// سطر فاتورة يتجاوز متبقي الأمر (س121 — الوفاء لا يتجاوز الالتزام)
/// — بنمط مردود «يتجاوز المتبقي من الأصل» حرفاً.
class InvoiceOrderQtyExceedsRemaining extends InvoiceValidationError {
  final int lineIndex;
  final String label;
  final int remainingQtyBase;

  const InvoiceOrderQtyExceedsRemaining(
      this.lineIndex, this.label, this.remainingQtyBase);
}

/// لا صندوق ولا طرف — «نقدي يطلب صندوقاً والآجل يطلب طرفاً»
/// (س-03/س-06/س-07/F-050).
class InvoiceMissingPaymentSide extends InvoiceValidationError {
  const InvoiceMissingPaymentSide();
}

/// عملة غير معرفة — المعروفة في م1: 1 الأساسية و2 الدولار (D-070).
class InvoiceCurrencyInvalid extends InvoiceValidationError {
  final int currencyId;

  const InvoiceCurrencyInvalid(this.currencyId);
}

/// لقطة سعر غير سالبة موجبة، أو عملة الأساسية بلقطة غير محايدة
/// (D-082 معروض: الأساسية دائماً 1,000,000).
class InvoiceFxRateInvalid extends InvoiceValidationError {
  final int fxRate;

  const InvoiceFxRateInvalid(this.fxRate);
}

/// فاتورة بلا أسطر (05 §7-1 روح «قيدان فأكثر» على مستوى المستند).
class InvoiceNoLines extends InvoiceValidationError {
  const InvoiceNoLines();
}

/// كمية سطر صفر أو سالبة (س-03: «كمية غير صحيحة صفر أو سالبة»).
class InvoiceLineQtyInvalid extends InvoiceValidationError {
  final int lineIndex;
  final int qtyBase;

  const InvoiceLineQtyInvalid(this.lineIndex, this.qtyBase);
}

/// سعر سطر سالب (س-06: «سعر أو خصم سالب» — والصفر مشروع «هدية»).
class InvoiceLinePriceInvalid extends InvoiceValidationError {
  final int lineIndex;

  const InvoiceLinePriceInvalid(this.lineIndex);
}

/// ن-54 (م8-4): تاريخ استحقاق ليس ISO صالحاً بتقويم حقيقي (ن-66:
/// dates الموحد) — كان أي نص يمر فأفسد مرساة تنبيهات السداد
/// وأعمار الذمم (F-065)؛ والفراغ مشروع «بلا استحقاق» كما كان.
class InvoiceDueDateInvalid extends InvoiceValidationError {
  final String raw;

  const InvoiceDueDateInvalid(this.raw);
}

/// ن-70 (م8-4): سعر سطر فوق السقف — حارس الخانة الزائدة (15000
/// بدل 1500 لا مقياس معنى اقتصادي) يضيّق نافذة تجاوز الأعداد
/// الضخمة قبل ن-32 أصلاً: بسط السطر (كمية × سعر) دون 10^18
/// فلا يبلغ مدار BigInt الموثق أبداً بالسليم من المدخلات.
class InvoiceLinePriceAboveCeiling extends InvoiceValidationError {
  final int lineIndex;
  final int priceMinor;

  const InvoiceLinePriceAboveCeiling(this.lineIndex, this.priceMinor);
}

/// ن-70 (م8-4): كمية سطر فوق السقف — الحارس ذاته على الكمية
/// (مليون وحدة أساسية للسطر الواحد: فوق أسعار الجملة اليومية
/// بمراحل وبعيد عن أي قصد).
class InvoiceLineQtyAboveCeiling extends InvoiceValidationError {
  final int lineIndex;
  final int qtyBase;

  const InvoiceLineQtyAboveCeiling(this.lineIndex, this.qtyBase);
}

/// خصم سطر سالب أو يتجاوز قيمة السطر (س-06).
/// س237: وصف السطر الحر إلزامي (D-235 — المرحلة ج).
class InvoiceLineDescriptionRequired extends InvoiceValidationError {
  final int lineIndex;

  const InvoiceLineDescriptionRequired(this.lineIndex);
}

/// س237: سعر السطر الحر اليدوي موجب إلزاماً (بيان بلا قيمة لا قيد له).
class InvoiceFreeLinePriceRequired extends InvoiceValidationError {
  final int lineIndex;

  const InvoiceFreeLinePriceRequired(this.lineIndex);
}

class InvoiceLineDiscountInvalid extends InvoiceValidationError {
  final int lineIndex;

  const InvoiceLineDiscountInvalid(this.lineIndex);
}

/// نسبة ضريبة السطر خارج 0..100 (الموجة 6 الدفعة 3/ب — D-306:
/// النسبة المخزنة ×100 في مجال 0..10000) — لقطة السطر تُدقق قبل
/// أي كتابة كنظرتها خصم السطر.
class InvoiceLineTaxRateInvalid extends InvoiceValidationError {
  final int lineIndex;
  final int rate100;

  const InvoiceLineTaxRateInvalid(this.lineIndex, this.rate100);
}

/// نسبة خصم الفاتورة خارج 0..100 (س-06: «يتجاوز إجماليها أو يجعله
/// سالباً» — النسبة المقيَّدة تحقق المنع حسابياً).
class InvoiceDiscountRateInvalid extends InvoiceValidationError {
  final int rate;

  const InvoiceDiscountRateInvalid(this.rate);
}

/// خصم الفاتورة المبلغ سالب أو يتجاوز مجموع الفاتورة، أو اجتمع مع
/// نسبة (D-298/س275 — أحدهما حصراً: المكتوب بالمبلغ يُقيَّد به حرفاً).
class InvoiceDiscountFixedInvalid extends InvoiceValidationError {
  final int? fixedDocMinor;
  final int discountRate;

  const InvoiceDiscountFixedInvalid(this.fixedDocMinor, this.discountRate);
}

/// فاتورة صافيها صفر — لا قيد بلا مبالغ (سطر القيد بصفر مرفوض أصلاً:
/// MoveLineAmountInvalid) فتُرفض المستند قبل أن تولد قيداً مستحيلاً.
class InvoiceZeroTotal extends InvoiceValidationError {
  const InvoiceZeroTotal();
}

/// ─── أخطاء المحرك (تحتاج بيانات القاعدة — تبنيها التخزين من الحقل
/// والسياق): ───

/// فترة التاريخ مقفلة — لا ترحيل فيها (07 §1.5/س-03).
class InvoiceClosedPeriod extends InvoiceValidationError {
  final String dateText;

  const InvoiceClosedPeriod(this.dateText);
}

/// التاريخ خارج كل الفترات — فجوة زمنية (07 §1.5).
class InvoiceNoPeriod extends InvoiceValidationError {
  final String dateText;

  const InvoiceNoPeriod(this.dateText);
}

/// سطر بصنف غير موجود بالمعرف.
class InvoiceItemNotFound extends InvoiceValidationError {
  final int lineIndex;
  final int itemId;

  const InvoiceItemNotFound(this.lineIndex, this.itemId);
}

/// سطر بصنف معطل — «صنف معطل» مرفوض (س-03/س-06) ويحمل عرضه.
class InvoiceItemInactive extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceItemInactive(this.lineIndex, this.itemLabel);
}

/// وحدة السطر ليست الوحدة الأساسية للصنف — الوحدة المرجعية للسطر
/// الأساسية دائماً (س-10: مستوى التعبئة يحمله [InvoiceUnitLevelInvalid]
/// والوحدة المرجعية تبقى للعرض والدمج بالواحدة).
class InvoiceUnitMismatch extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceUnitMismatch(this.lineIndex, this.itemLabel);
}

/// مستوى تعبئة غير صالح بالسطر — لا مستوى بهذا المعرف أو معطل، أو لا
/// يعود لمجموعة الصنف المختارة، أو الصنف بلا مجموعة أصلاً (س-10:
/// التعبئة من مجموعة الصنف حصراً).
class InvoiceUnitLevelInvalid extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceUnitLevelInvalid(this.lineIndex, this.itemLabel);
}

/// الكمية بالأساسية لا تساوي كمية المستوى × عامل المستوى المخزن —
/// اتساق اللقطة س-10: القيمة والتحويل والمخزون على qtyBase والسعر
/// لوحدة الاختيار فلا يمر رقمٌ لا يلتقي حواملُه.
class InvoiceUnitFactorMismatch extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;
  final int qty;
  final int factor;
  final int qtyBase;

  const InvoiceUnitFactorMismatch(
      this.lineIndex, this.itemLabel, this.qty, this.factor, this.qtyBase);
}

/// بضاعة بلا مستودع، أو مستودع غير معرف — «بضاعة بلا مستودع» مرفوضة
/// (س-03).
class InvoiceWarehouseMissing extends InvoiceValidationError {
  final int? warehouseId;

  const InvoiceWarehouseMissing(this.warehouseId);
}

/// طرف غير معرف للآجل (س-04: «بلا طرف مرفوضة»).
class InvoicePartyMissing extends InvoiceValidationError {
  final int partyId;

  const InvoicePartyMissing(this.partyId);
}

/// صندوق غير معرف للنقدي — «صندوق غير معرف» مرفوض (س-03).
class InvoiceBoxMissing extends InvoiceValidationError {
  final int cashBoxId;

  const InvoiceBoxMissing(this.cashBoxId);
}

/// عملة الصندوق لا تطابق عملة الفاتورة — كل صندوق عملته واحدة
/// (05 §3.3) فلا خلط عملات في صندوق ولا حركة بعملة غير عملة صندوقها.
class InvoiceBoxCurrencyMismatch extends InvoiceValidationError {
  final String boxLabel;
  final int boxCurrencyId;
  final int invoiceCurrencyId;

  const InvoiceBoxCurrencyMismatch(
      this.boxLabel, this.boxCurrencyId, this.invoiceCurrencyId);
}

/// مرجع مردود لأصل غير موجود.
class InvoiceOriginalNotFound extends InvoiceValidationError {
  final int originalInvoiceId;

  const InvoiceOriginalNotFound(this.originalInvoiceId);
}

/// مرجع مردود لأصل غير مرحّل — الأصل مستند مالي حي (س-05: الفاتورة
/// الأصلية تبقى مرحّلة كما هي).
class InvoiceOriginalNotPosted extends InvoiceValidationError {
  final int originalInvoiceId;
  final String originalState;

  const InvoiceOriginalNotPosted(this.originalInvoiceId, this.originalState);
}

/// نوع المردود لا يطابق نوع أصله: مردود بيع لأصل بيع ومردود شراء لأصل
/// شراء حصراً.
class InvoiceOriginalKindMismatch extends InvoiceValidationError {
  final int originalInvoiceId;
  final String expectedKindLabel;

  const InvoiceOriginalKindMismatch(this.originalInvoiceId, this.expectedKindLabel);
}

/// كمية مردود تتجاوز المتبقي من الأصل بعد مردوداته المرحّلة
/// (س-05/س-11/F-056: «لا يتجاوز المتبقي»).
class InvoiceReturnQtyExceedsRemaining extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;
  final int remainingQty;

  const InvoiceReturnQtyExceedsRemaining(
      this.lineIndex, this.itemLabel, this.remainingQty);
}

/// كمية خروج تتجاوز رصيد الصنف في مستودعه — منع السالب يفحص قبل الحفظ
/// وقبل الترحيل (س-06/F-042).
class InvoiceStockInsufficient extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;
  final int availableQty;

  const InvoiceStockInsufficient(
      this.lineIndex, this.itemLabel, this.availableQty);
}

/// رد نقدي أو شراء نقدي يفرغ الصندوق تحت الصفر — منع السالب الموحد
/// (05 §7-2/س-11 «منع السالب الموحد — س8»).
class InvoiceBoxInsufficient extends InvoiceValidationError {
  final String boxLabel;
  final int availableBaseMinor;

  const InvoiceBoxInsufficient(this.boxLabel, this.availableBaseMinor);
}

/// فاتورة شراء بسطر خدمة — خريطة العمليات (05 §6/03 §4) تحدد حسابات
/// شراء البضاعة حصراً، وشراء الخدمات يحتاج اختيار حساب مصروف فيُعرض
/// مع دفعة لاحقة (إفصاح نطاق D-079 معروض).
class InvoiceServiceInPurchase extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceServiceInPurchase(this.lineIndex, this.itemLabel);
}

/// بيع تجميعي يزيد على الجاهز بلا وصفة — لا نقص يُفكك بلا مكونات
/// (س-09 روحاً: «وصفة فارغة مرفوضة» / F-034).
class InvoiceBundleRecipeRequired extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;

  const InvoiceBundleRecipeRequired(this.lineIndex, this.itemLabel);
}

/// مكوّن بضاعة رصيده لا يكفي الكمية المفككة — منع السالب على المكونات
/// يُفحص كل المكونات قبل القبول (س-09/F-042).
class InvoiceBundleComponentInsufficient extends InvoiceValidationError {
  final int lineIndex;
  final String componentLabel;
  final int neededQty;
  final int availableQty;

  const InvoiceBundleComponentInsufficient(
      this.lineIndex, this.componentLabel, this.neededQty, this.availableQty);
}

/// وصفة تجميعي غير صالحة للاستعمال عند البيع — مكوّن معطل أو مفقود
/// أو وصفة مرفوضة بمدققها (السبب نصي يحمله).
class InvoiceBundleInvalid extends InvoiceValidationError {
  final int lineIndex;
  final String itemLabel;
  final String reason;

  const InvoiceBundleInvalid(this.lineIndex, this.itemLabel, this.reason);
}

/// ترحيل فاتورة ليست مسودة — آلة الحالة (05 §4.1/F-052).
class InvoiceStateNotDraft extends InvoiceValidationError {
  final String currentState;

  const InvoiceStateNotDraft(this.currentState);
}
