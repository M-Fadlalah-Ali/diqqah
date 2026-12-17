part of 'invoice.dart';

/// المدقق البنيوي (قبل أي كتابة) — يعيد قائمة الأخطاء (فارغة = سليم)
/// بترتيب التسلسل التدريجي المعتمد: التاريخ ثم المرجع (للمردود) ثم جهة
/// الدفع ثم العملة واللقطات ثم الأسطر سطراً سطراً (الكمية ثم السعر ثم
/// الخصم) ثم الخصم الكلي ثم الصافي. فحوص المخزون والصندوق والأصل
/// والفترة شأن المحرك (تحتاج القاعدة) — وأنواعه أعلاه.
List<InvoiceValidationError> validateInvoiceDraftStructure(
  InvoiceDraft draft, {
  bool requireBaseFxIdentity = true,
}) {
  final errors = <InvoiceValidationError>[];
  if (!isValidIsoDate(draft.dateText)) {
    errors.add(InvoiceDateInvalid(draft.dateText));
  }
  // ن-54 (م8-4): استحقاق مكتوب = تاريخ ISO صالح بتقويم حقيقي (ن-66
  // dates الموحد) — كان أي نص يمر وهو مرساة تنبيهات السداد وأعمار
  // الذمم (F-065)، والفراغ «بلا استحقاق» مشروع كما كان.
  final dueDateText = draft.dueDateText;
  if (dueDateText != null &&
      dueDateText.trim().isNotEmpty &&
      !isValidIsoDate(dueDateText.trim())) {
    errors.add(InvoiceDueDateInvalid(dueDateText));
  }
  // D-253 (نسخ س-05/س-11/F-056): مردود بلا أصل جائز بعد اليوم —
  // لا خطأ بنية بغياب الأصل، وقواعد الأصل القائمة (النوع المطابق
  // والمرحّل والمتبقي ولقطة التكلفة) باقية عند وجوده حصراً — والقيمة
  // عند غيابه حكم المحرك المعتمد D-256 (المتوسط المرجح الجاري والفرق
  // على 58 فروق التكلفة).
  if (draft.cashBoxId == null && draft.partyId == null) {
    errors.add(const InvoiceMissingPaymentSide());
  }
  // س-أ1 (س323 — قرار المالك): الفوترة مفتوحة لكل عملات الجدول
  // (F-120/D-194) — البنية تفحص الموجب حصراً، وفحص الوجود بجدول
  // العملات شأن المحرك بالقاعدة (D-070 القديم الذي حصرها بالعملتين
  // 1 و2 مُلغى بتقاطع القرارين وبكلمته).
  if (draft.currencyId <= 0) {
    errors.add(InvoiceCurrencyInvalid(draft.currencyId));
  }
  if (draft.fxRate <= 0 ||
      (requireBaseFxIdentity &&
          draft.currencyId == 1 &&
          draft.fxRate != baseCurrencyFxRate)) {
    errors.add(InvoiceFxRateInvalid(draft.fxRate));
  }
  if (draft.lines.isEmpty) {
    errors.add(const InvoiceNoLines());
  }
  for (var i = 0; i < draft.lines.length; i++) {
    final line = draft.lines[i];
    // س237 (D-235): السطر الحر — وصفه إلزامي وسعره اليدوي موجب فلا
    // سطر حر بلا بيان ولا سعر (وسائر فحوص السطر تجرى عليه كما هي).
    if (line.isFree) {
      if (line.description == null || line.description!.trim().isEmpty) {
        errors.add(InvoiceLineDescriptionRequired(i));
      }
      if (line.unitPriceMinor <= 0) {
        errors.add(InvoiceFreeLinePriceRequired(i));
      }
    }
    if (line.qtyBase <= 0) {
      errors.add(InvoiceLineQtyInvalid(i, line.qtyBase));
      continue;
    }
    // ن-70 (م8-4): سقف كمية السطر — حارس الخانة الزائدة قبل ن-32.
    if (line.qtyBase > kMaxInvoiceLineQtyBase) {
      errors.add(InvoiceLineQtyAboveCeiling(i, line.qtyBase));
      continue;
    }
    // سطر بمستوى تعبئة: كمية المستوى نفسها موجبة حصراً — والتحويل
    // بعامل المستوى فحص مرجعي شأن المحرك (القاعدة حاملة العامل).
    if (line.qty != null && line.qty! <= 0) {
      errors.add(InvoiceLineQtyInvalid(i, line.qty!));
      continue;
    }
    if (line.unitPriceMinor < 0) {
      errors.add(InvoiceLinePriceInvalid(i));
      continue;
    }
    // ن-70 (م8-4): سقف سعر السطر — حارس الخانة الزائدة قبل ن-32
    // (بسط السطر دون 10^18 فلا يدخل مدار BigInt بسليم المدخلات).
    if (line.unitPriceMinor > kMaxInvoiceLinePriceMinor) {
      errors.add(InvoiceLinePriceAboveCeiling(i, line.unitPriceMinor));
      continue;
    }
    // ن-31 (س321): الخصم يقارن بقيمة السطر قبل الخصم — الكمية بوحدة
    // الاختيار × سعر وحدة الاختيار — لا بـgrossDocMinor (القيمة بعده)
    // وإلا رُفض كل خصم فوق 50% وخصم 100% دوماً (علة الأصل).
    if (line.discountMinor < 0 ||
        line.discountMinor > (line.qty ?? line.qtyBase) * line.unitPriceMinor) {
      errors.add(InvoiceLineDiscountInvalid(i));
    }
    // الموجة 6 الدفعة 3/ب (D-306/D-307): لقطة نسبة الضريبة تُدقق
    // كنظيرتها خصم السطر — مجال 0..10000 (×100) قبل أي كتابة.
    if (line.taxRate < 0 || line.taxRate > 10000) {
      errors.add(InvoiceLineTaxRateInvalid(i, line.taxRate));
    }
  }
  if (draft.discountRate < 0 || draft.discountRate > 10000) {
    errors.add(InvoiceDiscountRateInvalid(draft.discountRate));
  }
  // D-298 (س275): خصم الفاتورة مبلغاً — موجب لا يتجاوز المجموع، وحصراً
  // متبادلاً مع النسبة (أحدهما حصراً فمبلغ المالك هو المقيَّد حرفاً).
  final fixedDiscount = draft.discountFixedDocMinor;
  if (fixedDiscount != null) {
    var grossSum = 0;
    for (final l in draft.lines) {
      grossSum += l.grossDocMinor;
    }
    if (fixedDiscount < 0 ||
        fixedDiscount > grossSum ||
        (fixedDiscount > 0 && draft.discountRate > 0)) {
      errors.add(
          InvoiceDiscountFixedInvalid(fixedDiscount, draft.discountRate));
    }
  }
  if (errors.isEmpty) {
    final totals = computeInvoiceTotals(draft);
    if (totals.totalDocMinor <= 0) {
      errors.add(const InvoiceZeroTotal());
    }
  }
  return errors;
}

/// الوصف العربي لأخطاء التحقق — يخدم الاختبارات ورسائل الفشل في جولة
/// التنفيذ حصراً؛ الواجهة حرية صياغتها (نمط س-36: رسالة واحدة أول خطأ).
///
/// ن-78 (م10): [doc] و[base] لسانا عملتي المستند والأساس — بهما
/// تُنسّق مبالغ الرسائل ولقطة السعر بخانات عملتها وكودها، وبغيابهما
/// تبقى خاماً صادقة كما كتبها عقد الجولات القائمة حرفاً (تحرسها
/// الاختبارات المسلّمة).
String describeInvoiceValidationError(InvoiceValidationError error,
    {MessageCurrency? doc, MessageCurrency? base}) {
  switch (error) {
    case InvoiceLineDescriptionRequired(:final lineIndex):
      return 'وصف السطر الحر إلزامي (السطر ${lineIndex + 1})';
    case InvoiceFreeLinePriceRequired(:final lineIndex):
      return 'سعر السطر الحر موجب إلزاماً (السطر ${lineIndex + 1})';
    case InvoiceDateInvalid(:final dateText):
      return 'التاريخ «$dateText» ليس بتاريخ صالح (YYYY-MM-DD)';
    case InvoiceMissingPaymentSide():
      return 'لا صندوق ولا طرف — النقدي يطلب صندوقاً والآجل يطلب طرفاً';
    case InvoiceCurrencyInvalid(:final currencyId):
      // س-أ1 (س323): الرسالة بلسان الجدول المفتوح لا العملتين.
      return 'عملة غير معرفة بجدول العملات (المعرف $currencyId) — '
          'أضفها من شاشة العملات أو اختر عملة قائمة';
    case InvoiceFxRateInvalid(:final fxRate):
      // ن-78 (م10): اللقطة بلسانها المقروء حين حضر لسان عملة —
      // وبالخام الصادق بغيابه (عقد الجولات القائمة).
      return 'لقطة السعر '
          '«${doc == null && base == null ? fxRate : displayRateToBase(fxRate)}» '
          'غير صالحة — موجبة، ولعملة الأساسية 1,000,000 دائماً';
    case InvoiceNoLines():
      return 'الفاتورة بلا أسطر — سطر واحد فأكثر';
    case InvoiceLineQtyInvalid(:final lineIndex, :final qtyBase):
      return 'السطر ${lineIndex + 1}: الكمية «$qtyBase» صفر أو سالبة';
    case InvoiceLineQtyAboveCeiling(:final lineIndex, :final qtyBase):
      // ن-70 (م8-4): السقف بلسان واضح — حارس خانة زائدة لا معنى.
      return 'السطر ${lineIndex + 1}: الكمية «$qtyBase» فوق السقف '
          '(مليون وحدة أساسية للسطر) — راجع خانة زائدة';
    case InvoiceDueDateInvalid(:final raw):
      // ن-54 (م8-4): الاستحقاق مرساة التنبيهات والأعمار فلا يمر نص.
      return 'تاريخ الاستحقاق «$raw» ليس بتاريخ صالح (YYYY-MM-DD) — '
          'أفرغه «بلا استحقاق» أو صحّحه';
    case InvoiceLinePriceAboveCeiling(:final lineIndex, :final priceMinor):
      // ن-70 (م8-4): عين سقف سعر البطاقة (م8-2) فمقياس السعر واحد —
      // ن-78 (م10): والمبلغ بلسان عملة المستند حين تحضر.
      return 'السطر ${lineIndex + 1}: السعر '
          '«${messageMinorAmount(priceMinor, doc)}» فوق السقف '
          '(10^12 وحدة صغرى) — راجع خانة زائدة';
    case InvoiceLinePriceInvalid(:final lineIndex):
      return 'السطر ${lineIndex + 1}: السعر سالب — والصفر مشروع';
    case InvoiceLineDiscountInvalid(:final lineIndex):
      return 'السطر ${lineIndex + 1}: الخصم سالب أو يتجاوز قيمة السطر';
    case InvoiceLineTaxRateInvalid(:final lineIndex, :final rate100):
      // الموجة 6 الدفعة 3/ب — النسبة المخزنة ×100 كنظيرتها خصم الفاتورة.
      return 'السطر ${lineIndex + 1}: نسبة الضريبة $rate100 خارج 0..10000 '
          '(المخزنة ×100)';
    case InvoiceDiscountRateInvalid(:final rate):
      // النسبة مخزنة ×100 (س-117/D-112) فتُعرض مقسومة لقيمتها الإنسانية.
      return 'نسبة خصم الفاتورة «${formatPercentRate(rate)}» خارج 0..100';
    case InvoiceDiscountFixedInvalid(:final fixedDocMinor, :final discountRate):
      if (fixedDocMinor != null && fixedDocMinor < 0) {
        return 'خصم الفاتورة مبلغاً '
            '«${messageMinorAmount(fixedDocMinor, doc)}» سالب';
      }
      if (discountRate > 0) {
        return 'خصم الفاتورة اجتمع مبلغاً ونسبة — أحدهما حصراً';
      }
      return 'خصم الفاتورة مبلغاً '
          '«${messageMinorAmount(fixedDocMinor, doc)}» يتجاوز مجموع الفاتورة';
    case InvoiceZeroTotal():
      return 'صافي الفاتورة صفر — لا قيد بلا مبالغ';
    case InvoiceClosedPeriod(:final dateText):
      return 'فترة التاريخ «$dateText» مقفلة — لا ترحيل فيها';
    case InvoiceNoPeriod(:final dateText):
      return 'التاريخ «$dateText» خارج كل الفترات المالية المفتوحة';
    case InvoiceItemNotFound(:final lineIndex, :final itemId):
      return 'السطر ${lineIndex + 1}: لا صنف بالمعرف $itemId';
    case InvoiceItemInactive(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: الصنف «$itemLabel» معطل';
    case InvoiceUnitMismatch(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: وحدة السطر ليست الوحدة الأساسية للصنف «$itemLabel»';
    case InvoiceUnitLevelInvalid(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: وحدة التعبئة للصنف «$itemLabel» غير صالحة — المستوى لا يعود لمجموعة الصنف';
    case InvoiceUnitFactorMismatch(
        :final lineIndex,
        :final itemLabel,
        :final qty,
        :final factor,
        :final qtyBase
      ):
      return 'السطر ${lineIndex + 1}: كمية «$itemLabel» بالأساسية ($qtyBase) لا تساوي $qty × $factor — التحويل بعامل المستوى';
    case InvoiceServiceInPurchase(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: الخدمة «$itemLabel» لا تُشترى بفاتورة شراء في هذه الدفعة — حساب المصروف يُعرض لاحقاً';
    case InvoiceBundleRecipeRequired(:final lineIndex, :final itemLabel):
      return 'السطر ${lineIndex + 1}: بيع «$itemLabel» يزيد على رصيده '
          'الجاهز بلا وصفة مكونات — النقص يُفكك بوصفة';
    case InvoiceBundleComponentInsufficient(
        :final lineIndex,
        :final componentLabel,
        :final neededQty,
        :final availableQty
      ):
      return 'السطر ${lineIndex + 1}: الفكك يحتاج «$componentLabel» '
          '$neededQty والرصيد $availableQty — منع السالب على المكونات';
    case InvoiceBundleInvalid(:final lineIndex, :final itemLabel, :final reason):
      return 'السطر ${lineIndex + 1}: وصفة «$itemLabel» غير صالحة للاستعمال — $reason';
    case InvoiceWarehouseMissing(:final warehouseId):
      return 'بضاعة بلا مستودع معرف (المعرف ${warehouseId ?? 'فارغ'})';
    case InvoicePartyMissing(:final partyId):
      return 'لا طرف بالمعرف $partyId — الفاتورة الآجلة تولد ذمة لا تعلق على مجهول';
    case InvoiceBoxMissing(:final cashBoxId):
      return 'لا صندوق بالمعرف $cashBoxId — صندوق غير معرف مرفوض';
    case InvoiceBoxCurrencyMismatch(
        :final boxLabel,
        :final boxCurrencyId,
        :final invoiceCurrencyId
      ):
      return 'الصندوق «$boxLabel» عملته ($boxCurrencyId) لا تطابق عملة الفاتورة ($invoiceCurrencyId) — كل صندوق عملته واحدة';
    case InvoiceOriginalNotFound(:final originalInvoiceId):
      return 'لا فاتورة أصل بالمعرف $originalInvoiceId';
    case InvoiceOriginalNotPosted(:final originalInvoiceId, :final originalState):
      return 'الأصل بالمعرف $originalInvoiceId حالته «$originalState» — المرجع لأصل مرحّل حصراً';
    case InvoiceOriginalKindMismatch(
        :final originalInvoiceId,
        :final expectedKindLabel
      ):
      return 'مردود لأصل بالمعرف $originalInvoiceId ليس $expectedKindLabel — نوع المردود يطابق أصله';
    case InvoiceReturnQtyExceedsRemaining(
        :final lineIndex,
        :final itemLabel,
        :final remainingQty
      ):
      return 'السطر ${lineIndex + 1}: كمية «$itemLabel» تتجاوز المتبقي ($remainingQty) بعد مردودات سابقة';
    case InvoiceOrderNotFound(:final orderId):
      return 'الأمر بالمعرف $orderId غير موجود';
    case InvoiceOrderNotConfirmed(:final orderId, :final stateLabel):
      return 'الأمر بالمعرف $orderId حالته «$stateLabel» — التحويل من الأمر المؤكد حصراً';
    case InvoiceOrderQtyExceedsRemaining(
        :final lineIndex,
        :final label,
        :final remainingQtyBase
      ):
      return 'السطر ${lineIndex + 1}: كمية «$label» تتجاوز متبقي الأمر ($remainingQtyBase)';
    case InvoiceStockInsufficient(
        :final lineIndex,
        :final itemLabel,
        :final availableQty
      ):
      return 'السطر ${lineIndex + 1}: كمية «$itemLabel» تتجاوز رصيد المستودع ($availableQty) — منع السالب';
    case InvoiceBoxInsufficient(:final boxLabel, :final availableBaseMinor):
      // ن-78 (م10): الرصيد بلسان عملة الأساس حين تحضر.
      return 'رصيد الصندوق «$boxLabel» '
          '(${messageMinorAmount(availableBaseMinor, base)}) لا يكفي — '
          'منع السالب الموحد';
    case InvoiceStateNotDraft(:final currentState):
      return 'الفاتورة حالتها «$currentState» — الترحيل للمسودة حصراً';
  }
}

/// رفض مدقق الفواتير — يحمل الأخطاء النوعية (نمط LedgerValidationException
/// للقيود) وأوصافها العربية تخدم صفوف فشل التنفيذ حصراً.
class InvoiceValidationException implements Exception {
  final List<InvoiceValidationError> errors;

  const InvoiceValidationException(this.errors);

  @override
  String toString() =>
      'رفض مدقق الفواتير: ${errors.map(describeInvoiceValidationError).join('؛ ')}';
}
