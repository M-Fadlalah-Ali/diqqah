/// صفوف النماذج والمسودات والمستندات الخالصة (س445 — 8-ج/ج1 بأمر
/// المالك «نعم ابدأ بتنفيذ 8-ج» — الجواب 9): نقل حرفي من database.dart
/// خارج الصنف العملاق (درس س43) — بيانات خالصة بلا قاعدة ولا محرك،
/// والترتيب الداخلي نفسه حرفاً. المخطط مجمّد خلال التقسيم (بوابة
/// السطح: لا تغيير معنى — 749 اختبار تخزين حكماً).
library;

import 'package:diqqah_domain/diqqah_domain.dart';

/// س121 — مسودة سطر أمر كما تخرج من نموذج الواجهة قبل التحقق
/// (لقطة الوحدة ثلاثية الأركان والكمية بوحدة الإدخال ومكافؤها
/// الأساسي محسوبان بالواجهة كما في الفواتير — والسعر المرجعي
/// تسعير وقت الأمر لا سعر إلزام).
class OrderLineDraft {
  final int itemId;
  final int unitId;
  final int? unitLevelId;
  final int factorAtEntry;
  final int qty;
  final int qtyBase;
  final int unitPriceMinor;

  const OrderLineDraft({
    required this.itemId,
    required this.unitId,
    this.unitLevelId,
    this.factorAtEntry = 1,
    required this.qty,
    required this.qtyBase,
    this.unitPriceMinor = 0,
  });
}

/// س121 — مسودة أمر كاملة كما تخرج من نموذج الواجهة قبل التحقق.
class OrderDraft {
  final OrderDirection direction;
  final int? partyId;
  final int? warehouseId;

  /// تاريخ الأمر ISO «YYYY-MM-DD» (D-077 المعتمد) — منه سنة التسلسل.
  final String orderDate;
  final String? expectedDate;

  /// عملة الأسعار المرجعية — لا قيداً عملةً أبداً (الأمر لا يُقيد).
  final int currencyId;

  /// س421 (ب — ترحيلة v56): لقطة الصرف لحظة الأمر — عين الفاتورة
  /// (F-122/D-082): الأساسية 1,000,000 دائماً والأجنبية لقطة يدوية
  /// موجبة، وتسافر بالجسر عرض→أمر→فاتورة فبذرة الفاتورة تعبّئ لقطة
  /// الأمر لا الأحدث (قسم 7-11 المؤجل نفّذ).
  final int fxRate;

  final String? narration;
  final List<OrderLineDraft> lines;

  /// س246 (docs/21 §3/2): عرض السعر الأصل عند التحويل — المرجع المزدوج:
  /// الطلب يحمل رقم عرضه، فالواجهة تفتح النموذج ببذرة العرض المقبول
  /// ويمرر معرف الأصل هنا. غيابه أمر مستقل كما هو عرف السلسلة (لا
  /// إلزام — «نسخ مساعد لا سوط» D-254).
  final int? quotationId;

  const OrderDraft({
    required this.direction,
    required this.orderDate,
    this.partyId,
    this.warehouseId,
    this.expectedDate,
    this.currencyId = 1,
    this.fxRate = baseCurrencyFxRate,
    this.narration,
    this.lines = const [],
    this.quotationId,
  });
}

/// س121 — صف قائمة الطلبات للعرض (الرأس مع عدّ الأسطر ومجموع
/// الكميات الأساسي واسم الطرف للعرض).
class OrderListRow {
  final int id;
  final String direction;
  final String number;
  final int? partyId;
  final String? partyName;
  final int? warehouseId;
  final String orderDate;
  final String? expectedDate;
  final int currencyId;

  /// س421 (ب — v56): لقطة الصرف — NULL للقديم قبل الترحيلة (لا لقطة
  /// له فلا تُدّعى) والأساسية 1,000,000 والأجنبية لقطة الأمر.
  final int? fxRate;

  final String state;
  final String? narration;
  final int linesCount;
  final int totalQtyBase;

  /// س246: عرض السعر الأصل عند التحويل (docs/21 §3/2) — null للأوامر
  /// المستقلة.
  final int? quotationId;

  const OrderListRow({
    required this.id,
    required this.direction,
    required this.number,
    this.partyId,
    this.partyName,
    this.warehouseId,
    required this.orderDate,
    this.expectedDate,
    required this.currencyId,
    this.fxRate,
    required this.state,
    this.narration,
    required this.linesCount,
    required this.totalQtyBase,
    this.quotationId,
  });
}

/// س121 — سطر أمر كما يُقرأ للتفصيل والتحويل (باسم الصنف وكوده
/// للعرض عرف السطور القائمة).
class OrderLineRow {
  final int id;
  final int orderId;
  final int itemId;
  final String? itemSku;
  final String? itemName;
  final int unitId;
  final int? unitLevelId;
  final int factorAtEntry;
  final int qty;
  final int qtyBase;
  final int unitPriceMinor;

  const OrderLineRow({
    required this.id,
    required this.orderId,
    required this.itemId,
    this.itemSku,
    this.itemName,
    required this.unitId,
    this.unitLevelId,
    required this.factorAtEntry,
    required this.qty,
    required this.qtyBase,
    required this.unitPriceMinor,
  });
}

/// س121 — خلاصة التحويل: الأمر وأسطره ومتبقٍّ كل صنف بالمكافئ
/// الأساسي محسوباً من فواتير الأمر الحية (الوفاء محسوب لا مخزن).
class OrderConversionPreview {
  final OrderListRow order;
  final List<OrderLineRow> lines;

  /// لكل صنفٍ بالأمر: المطلوب والمنفَّذ والمتبقي بالمكافئ الأساسي.
  final List<OrderItemFulfilment> fulfilment;

  const OrderConversionPreview({
    required this.order,
    required this.lines,
    required this.fulfilment,
  });

  /// المتبقي لصنف — صفر لمن ليس بالأمر (الأمانة في الحرس: ما ليس
  /// بالأمر لا يمر عبر التحويل).
  int remainingQtyBaseOf(int itemId) {
    for (final f in fulfilment) {
      if (f.itemId == itemId) return f.remainingQtyBase;
    }
    return 0;
  }
}

/// ═══ س246 — عروض الأسعار: صفوف التخزين (docs/21 §4 — بنية أسلافها) ═══

/// س246 — مسودة سطر عرض كما تخرج من نموذج الواجهة قبل التحقق (بنية
/// بنود الطلبات ذاتها حرفاً — لقطة الوحدة ثلاثية الأركان والسعر
/// المعروض وعدٌ لا إلزام).
class QuotationLineDraft {
  final int itemId;
  final int unitId;
  final int? unitLevelId;
  final int factorAtEntry;
  final int qty;
  final int qtyBase;
  final int unitPriceMinor;

  const QuotationLineDraft({
    required this.itemId,
    required this.unitId,
    this.unitLevelId,
    this.factorAtEntry = 1,
    required this.qty,
    required this.qtyBase,
    this.unitPriceMinor = 0,
  });
}

/// س246 — مسودة عرض كاملة كما تخرج من نموذج الواجهة قبل التحقق.
/// الصلاحية لقطة تاريخ انتهاء محسوبة من مدخل الأيام (D-264).
class QuotationDraft {
  final QuotationDirection direction;
  final int? partyId;

  /// تاريخ العرض ISO «YYYY-MM-DD» — منه سنة التسلسل عند الإرسال.
  final String quoteDate;

  /// انتهاء الصلاحية ISO «YYYY-MM-DD» — لقطة محسوبة (المدخل أيام).
  final String validUntil;

  /// عملة الأسعار المعروضة — لا قيداً عملةً أبداً (العرض لا يُقيد).
  final int currencyId;

  /// س421 (ب — ترحيلة v56): لقطة الصرف لحظة العرض — عين الفاتورة
  /// (F-122/D-082): الأساسية 1,000,000 دائماً والأجنبية لقطة يدوية
  /// موجبة، وتسافر بالبذرة فالجسر عرض→أمر→فاتورة بالسعر الموعود لا
  /// الأحدث (قسم 7-11 المؤجل نفّذ).
  final int fxRate;

  final String? narration;
  final List<QuotationLineDraft> lines;

  const QuotationDraft({
    required this.direction,
    required this.quoteDate,
    required this.validUntil,
    this.partyId,
    this.currencyId = 1,
    this.fxRate = baseCurrencyFxRate,
    this.narration,
    this.lines = const [],
  });
}

/// س246 — صف قائمة العروض للعرض (الرأس مع عد الأسطر واسم الطرف
/// ومجموع العرض بعملته). [state] وحدها غير نهائية: الفحص الخامل
/// (قاعدة 4) يحركها عند القراءة من «مُرسَل» إلى «منتهي» فتُرى
/// القائمة واقعها لا ما كان عند الحفظ.
class QuotationListRow {
  final int id;
  final String direction;
  final String number;
  final int? partyId;
  final String? partyName;
  final String quoteDate;
  final String validUntil;
  final int currencyId;

  /// س421 (ب — v56): لقطة الصرف — NULL للقديم قبل الترحيلة (لا لقطة
  /// له فلا تُدّعى) والأساسية 1,000,000 والأجنبية لقطة العرض.
  final int? fxRate;

  /// قابلة للتحريك بالفحص الخامل عند القراءة (قاعدة 4).
  String state;
  final String? narration;
  final int totalDocMinor;
  final int linesCount;

  QuotationListRow({
    required this.id,
    required this.direction,
    required this.number,
    this.partyId,
    this.partyName,
    required this.quoteDate,
    required this.validUntil,
    required this.currencyId,
    this.fxRate,
    required this.state,
    this.narration,
    required this.totalDocMinor,
    required this.linesCount,
  });
}

/// س246 — سطر عرض كما يُقرأ للتفصيل والتحويل (باسم الصنف وكوده
/// للعرض عرف السطور القائمة).
class QuotationLineRow {
  final int id;
  final int quotationId;
  final int itemId;
  final String? itemSku;
  final String? itemName;
  final int unitId;
  final int? unitLevelId;
  final int factorAtEntry;
  final int qty;
  final int qtyBase;
  final int unitPriceMinor;

  const QuotationLineRow({
    required this.id,
    required this.quotationId,
    required this.itemId,
    this.itemSku,
    this.itemName,
    required this.unitId,
    this.unitLevelId,
    required this.factorAtEntry,
    required this.qty,
    required this.qtyBase,
    required this.unitPriceMinor,
  });
}

/// س246 — أمر ابن وُلد من عرض (لعرض روابط الأبناء بالتفصيل) — محسوب
/// من الأوامر المرجعة للعرض لا مخزناً بالعرض (المرجع المخزن واحد
/// بجهة الابن: orders.quotation_id — والتحويل الجزئي يولد أكثر من
/// ابن فيُحسبون كلهم).
class QuotationChildOrder {
  final int orderId;
  final String number;
  final String state;
  final String orderDate;

  const QuotationChildOrder({
    required this.orderId,
    required this.number,
    required this.state,
    required this.orderDate,
  });
}

/// س246 — خلاصة التحويل: العرض وأسطره وحصة التحويل لكل صنف محسوبة
/// من الأوامر الحية المرجعة له (التحويل محسوب لا مخزن — عرف الوفاء
/// المحسوب للطلبات ذاته).
class QuotationConversionPreview {
  final QuotationListRow quotation;
  final List<QuotationLineRow> lines;

  /// لكل صنف بالعرض: المعروض والمحوَّل والمتبقي بالمكافئ الأساسي.
  final List<QuotationItemConversion> conversion;

  const QuotationConversionPreview({
    required this.quotation,
    required this.lines,
    required this.conversion,
  });

  /// المتبقي لصنف — صفر لمن ليس بالعرض.
  int remainingQtyBaseOf(int itemId) {
    for (final c in conversion) {
      if (c.itemId == itemId) return c.remainingQtyBase;
    }
    return 0;
  }
}

// ═══ د6 (س175) — صفوف المتابعات اليومية الثلاثة (خارج الصنف العملاق
// درس س43 فتوليد database.g.dart يبقى سالماً) — التخزين يقرأ ويجمع
// والصياغة والشدّة بالمجال النقي حصراً (follow_ups.dart).

/// صف صنف انخفض عن حد الأدنى المحدد — مصدر بنود اليومية.
class BelowMinimumItemRow {
  final int itemId;
  final String sku;
  final String name;

  /// المتاح المجمّع عبر المستودعات كلها بوحدة الأساسية.
  final int availableQty;

  /// الحد الأدنى المحدد على الصنف (موجب من الحرس).
  final int minimumQty;

  const BelowMinimumItemRow({
    required this.itemId,
    required this.sku,
    required this.name,
    required this.availableQty,
    required this.minimumQty,
  });
}

/// صف طرف تجاوز سقفه المبلغي (حد الائتمان) — مصدر بنود اليومية.
class OverCapPartyRow {
  final int partyId;
  final String partyName;

  /// الصافي المرحّل الطرفي بوحدة الصغرى الأساسية (دين قائم موجب).
  final int netDebitBaseMinor;

  /// سقف الائتمان المعرف على الطرف.
  final int capBaseMinor;

  const OverCapPartyRow({
    required this.partyId,
    required this.partyName,
    required this.netDebitBaseMinor,
    required this.capBaseMinor,
  });
}

/// صف طرف تجاوز سقفه الزمني (مدة السداد) — مصدر بنود اليومية.
class OverTermPartyRow {
  final int partyId;
  final String partyName;

  /// مرساة العمر لأقدم فاتورة بيع مفتوحة (الاستحقاق وإلا التاريخ).
  final String oldestAnchorText;

  /// عمر تلك الفاتورة بالأيام الكاملة من المرساة.
  final int oldestAgeDays;

  /// مدة السداد المحددة على الطرف بالأيام.
  final int termDays;

  const OverTermPartyRow({
    required this.partyId,
    required this.partyName,
    required this.oldestAnchorText,
    required this.oldestAgeDays,
    required this.termDays,
  });
}

/// استثناء تنفيذ الاستيراد — القاعدة تغيرت بين المعاينة والاعتماد
/// أو فشلت كتابة: المعاملة كلها تُرجع فلا يُكتب شيء، والرمز DQ-1106
/// بالعرض (فشل تنفيذ الاستيراد).
class ImportExecutionException implements Exception {
  final String message;

  const ImportExecutionException(this.message);

  String toString() => message;
}

/// نتيجة تنفيذ استيراد — عدادات الكتابة الفعلية لا عدادات الخطة.
class ImportExecutionResult {
  final int created;
  final int updated;
  final int skipped;

  const ImportExecutionResult({
    required this.created,
    required this.updated,
    required this.skipped,
  });
}

/// نتيجة تنفيذ استيراد أرصدة أول المدة (س141 — الوحدتان 4 و5): أرقام
/// المستندين المرحّلين (القيد وإذن الإدخال إن وُجد) وعدادات الإنشاء
/// الآلي والإجماليين بالأساسية — لسان نجاح الواجهة ولوحة الميزان
/// التلقائية بعده (§25.6).
class ImportOpeningResult {
  final int partiesCreated;
  final int itemsCreated;
  final int unitsCreated;

  /// صناديق النقد التي فُتحت بعملاتها (05 §3.3).
  final int boxesCreated;

  /// رقم القيد المرحّل — null إن لا قيد (مخزون حصراً).
  final String? moveNumber;

  /// رقم إذن الإدخال المرحّل — null إن لا مخزون.
  final String? receiptNumber;
  final int debitBaseMinor;
  final int creditBaseMinor;

  const ImportOpeningResult({
    required this.partiesCreated,
    required this.itemsCreated,
    required this.unitsCreated,
    required this.boxesCreated,
    required this.moveNumber,
    required this.receiptNumber,
    required this.debitBaseMinor,
    required this.creditBaseMinor,
  });
}

/// ملخص حدث استيراد واحد كما يقرأ لأمر المتابعة (§25.9 — س141):
/// بعدادات موحدة عبر وحدات الدفعات الثلاث (الأطراف والأصناف
/// بس140 وأرصدة أول المدة بس141).
class ImportEventSummary {
  final int eventId;
  final String unit;
  final int rows;
  final int partiesCreated;
  final int itemsCreated;
  final int unitsCreated;
  final int partiesSkipped;
  final int itemsSkipped;

  const ImportEventSummary({
    required this.eventId,
    required this.unit,
    required this.rows,
    required this.partiesCreated,
    required this.itemsCreated,
    required this.unitsCreated,
    required this.partiesSkipped,
    required this.itemsSkipped,
  });
}
/// رفض مدقق الدفتر — يحمل الأخطاء النوعية المحمولة (نمط الأطراف: أنواع
/// بيانات لا نصوص جاهزة) وأوصافها العربية تخدم صفوف فشل التنفيذ حصراً؛
/// الواجهة حرية صياغتها المعروضة.
/// صف شاشة «متابعة التسليم» (س-139/D-133) — كل سطر بيع غير مستلم
/// بفاتورته وتاريخه وطرفه ومورده، الأقدم أولاً.
class UndeliveredLineRow {
  final int lineId;
  final int invoiceId;
  final String invoiceKind;
  final String invoiceNumber;
  final String invoiceDate;
  final int itemId;
  final String itemSku;
  final String itemName;
  final int qtyBase;
  final String? partyName;
  final int? supplierPartyId;
  final String? supplierName;

  /// س-148/D-138 (دفعة 14): اسم وحدة السطر — «مجموع الكميات بالواحدة»
  /// بقرار المالك يجمع بالوحدة لا رقماً عرياً، والقائمة تعرضها.
  final String unitName;

  /// س-153/D-151 (دفعة 15): خانة «ملاحظة التسليم» مع صف المتابعة —
  /// المواصفات الخاصة أو وعد التسليم، وnull لمن بلا ملاحظة.
  final String? deliveryNote;

  const UndeliveredLineRow({
    required this.lineId,
    required this.invoiceId,
    required this.invoiceKind,
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.itemId,
    required this.itemSku,
    required this.itemName,
    required this.qtyBase,
    required this.partyName,
    required this.supplierPartyId,
    required this.supplierName,
    required this.unitName,
    this.deliveryNote,
  });

}

class LedgerValidationException implements Exception {
  final List<MoveValidationError> errors;

  const LedgerValidationException(this.errors);

  String toString() =>
      'رفض مدقق الدفتر: ${errors.map(describeMoveValidationError).join('؛ ')}';
}

// ═══════════════════════════════════════════════════════════════════
// دفعة الفواتير — دفعة م1 الرابعة (س-51..س-60، D-079..D-082 معروضة):
// جداول v7 تُدار SQL خاماً بنمط المُشغِّلات المجرَّب (D-079) — بلا كود
// مولد: إدراجات صريحة آمنة التكرار، وحواجز القاعدة ثانية بعد فحص
// المحرك (07 §2.2 نمط D-067)، والبذر فاحص الفراغ ذاته.
// ═══════════════════════════════════════════════════════════════════

/// رأس تحويل مخزني بالسجل (الدفعة 24 — س-18): أسماء المستودعين وعدد
/// الأسطر ومجاميعها لقطة من القاعدة لا حساب جديد.
class StockTransferListRow {
  final int id;
  final String number;
  final String transferDate;
  final String state;
  final String? narration;
  final int fromWarehouseId;
  final int toWarehouseId;
  final String? fromName;
  final String? toName;
  final int lineCount;
  final int totalQtyBase;
  final int totalValueMinor;

  const StockTransferListRow({
    required this.id,
    required this.number,
    required this.transferDate,
    required this.state,
    this.narration,
    required this.fromWarehouseId,
    required this.toWarehouseId,
    this.fromName,
    this.toName,
    required this.lineCount,
    required this.totalQtyBase,
    required this.totalValueMinor,
  });
}

/// سطر تحويل مخزني بلقطته — الصنف والكمية وكلفة الوحدة والقيمة كما
/// خُزنت لحظة الترحيل (لا حساب جديد — نمط لقطات الحركات F-140).
class StockTransferLineRow {
  final int itemId;
  final String? itemName;
  final String? sku;
  final int qtyBase;
  final int unitCostBaseMinor;
  final int valueBaseMinor;

  const StockTransferLineRow({
    required this.itemId,
    this.itemName,
    this.sku,
    required this.qtyBase,
    required this.unitCostBaseMinor,
    required this.valueBaseMinor,
  });
}

/// جلسة جرد قائمة للقراءة — الرأس بأسمائه المحسوبة وعدّاداته المجمعية
/// (نمط قراءة التحويل).
class StockCountListRow {
  final int id;
  final String number;
  final String countDate;
  final int warehouseId;
  final String warehouseName;
  final String scope;
  final String? scopeCategory;
  final String? narration;
  final String state;
  final int lineCount;
  final int countedCount;
  final int deficitCount;
  final int surplusCount;
  final int deficitValueMinor;
  final int surplusValueMinor;

  const StockCountListRow({
    required this.id,
    required this.number,
    required this.countDate,
    required this.warehouseId,
    required this.warehouseName,
    required this.scope,
    required this.scopeCategory,
    required this.narration,
    required this.state,
    required this.lineCount,
    required this.countedCount,
    required this.deficitCount,
    required this.surplusCount,
    required this.deficitValueMinor,
    required this.surplusValueMinor,
  });
}

/// سطر جلسة جرد للعرض — ما قبل الترحيل: العدّة ورصيد النظام الآني
/// للشاشة؛ وما بعده: لقطة الترحيل المخزنة حصراً.
class StockCountLineRow {
  final int itemId;
  final String? itemName;
  final String? sku;
  final String? itemCategory;
  final int? countedQtyBase;

  /// س115: لقطة العدّ بالتعبئة (نمط v25/v21) — والغائب عدّ بالأساسية.
  final int? unitLevelId;
  final int? qtyDoc;
  final int? factorAtEntry;
  final int? systemQtyBase;
  final int? diffQtyBase;
  final String? direction;
  final int valueBaseMinor;
  final int unitCostBaseMinor;

  const StockCountLineRow({
    required this.itemId,
    this.itemName,
    this.sku,
    required this.itemCategory,
    required this.countedQtyBase,
    this.unitLevelId,
    this.qtyDoc,
    this.factorAtEntry,
    required this.systemQtyBase,
    required this.diffQtyBase,
    required this.direction,
    required this.valueBaseMinor,
    required this.unitCostBaseMinor,
  });
}

/// صف سجل إذن مخزون (إدخال أو إخراج — الدفعة 26) — الشكل واحد
/// والاتجاه يحدده جدول المنبع، والسبب النصي الإلزامي بجانب الرقم.
class StockDocListRow {
  final int id;
  final String number;
  final String dateText;
  final String state;

  /// السبب النصي الإلزامي (F-209/F-210).
  final String reason;
  final String? narration;
  final int warehouseId;
  final String? warehouseName;
  final int lineCount;
  final int totalQtyBase;
  final int totalValueMinor;

  const StockDocListRow({
    required this.id,
    required this.number,
    required this.dateText,
    required this.state,
    required this.reason,
    this.narration,
    required this.warehouseId,
    this.warehouseName,
    required this.lineCount,
    required this.totalQtyBase,
    required this.totalValueMinor,
  });
}

/// سطر إذن مخزون بتفصيله — الكمية ولقطة كلفة الوحدة وقيمتها (نمط F-140).
class StockDocLineRow {
  final int itemId;
  final String? itemName;
  final String? sku;
  final int qtyBase;
  final int unitCostBaseMinor;
  final int valueBaseMinor;

  const StockDocLineRow({
    required this.itemId,
    this.itemName,
    this.sku,
    required this.qtyBase,
    required this.unitCostBaseMinor,
    required this.valueBaseMinor,
  });
}

/// تجميع قائم بالسجل (الدفعة 29 — F-211): الرأس بأسمائه المحسوبة
/// وكمية الناتج وقيمته الإجمالية وعدد أسطره — لقطة من القاعدة لا حساب
/// جديد (نمط قراءة الإذنين).
class AssemblyListRow {
  final int id;
  final String number;
  final String assemblyDate;
  final String state;

  /// عدد الوحدات المنتجة من الصنف التجميعي (بالمخزونية دائماً).
  final int qtyBase;

  /// س115: لقطة الناتج بالتعبئة (نمط v25/v21) — والغائب إدخال بالأساسية.
  final int? unitLevelId;
  final int? qtyDoc;
  final int? factorAtEntry;
  final int totalValueMinor;
  final int warehouseId;
  final String? warehouseName;
  final int bundleItemId;
  final String? bundleName;
  final String? bundleSku;
  final int lineCount;

  const AssemblyListRow({
    required this.id,
    required this.number,
    required this.assemblyDate,
    required this.state,
    required this.qtyBase,
    this.unitLevelId,
    this.qtyDoc,
    this.factorAtEntry,
    required this.totalValueMinor,
    required this.warehouseId,
    this.warehouseName,
    required this.bundleItemId,
    this.bundleName,
    this.bundleSku,
    required this.lineCount,
  });
}

/// سطر تجميع — لقطة كلفة المكوّن المسحوب (نمط F-140) قراءة خالصة.
class AssemblyLineRow {
  final int itemId;
  final String? itemName;
  final String? sku;

  /// الكمية المسحوبة من المكوّن (الوصفة × عدد الوحدات المنتجة).
  final int qtyBase;
  final int unitCostBaseMinor;
  final int valueBaseMinor;

  const AssemblyLineRow({
    required this.itemId,
    this.itemName,
    this.sku,
    required this.qtyBase,
    required this.unitCostBaseMinor,
    required this.valueBaseMinor,
  });
}

/// سطر معاينة تجميع — المطلوب والمتاح والقيمة التقديرية بالمتوسط
/// الحاكم لحظة النداء (نمط المعاينة هي التنفيذ D-183)، والمكوّن
/// الخدمي ظاهر بعِلمه بلا طلب ولا قيمة (F-212/F-211 — حد صادق).
class AssemblyPreviewLine {
  final int itemId;
  final String label;
  final bool isService;
  final int qtyNeeded;
  final int qtyAvailable;
  final int valueMinor;

  const AssemblyPreviewLine({
    required this.itemId,
    required this.label,
    required this.isService,
    required this.qtyNeeded,
    required this.qtyAvailable,
    required this.valueMinor,
  });
}

/// حصيلة المعاينة — الأسطر والقيمة التقديرية والأخطاء معاً (نمط
/// المدققين: القائمة فارغة = الترحيل سيمر بهذه القيمَ عينَها).
class AssemblyPreviewResult {
  final String? bundleLabel;
  final int totalValueMinor;
  final List<AssemblyPreviewLine> lines;
  final List<AssemblyValidationError> errors;

  const AssemblyPreviewResult({
    required this.bundleLabel,
    required this.totalValueMinor,
    required this.lines,
    required this.errors,
  });
}

/// صورة صندوق نقدي (05 §3.3) — كل صندوق عملته واحدة، وحسابه الورقي
/// تحت 111 (03 §3: الصندوق الرئيسي 1111 وكل صندوق جديد حسابه 111x).
/// `account_id` إضافة تنفيذية لقاعدة 03 نفسها («يُنشأ معه حساب ورقي لكل
/// صندوق») — 05 §3.3 يعدد الحقول الجوهرية لا الحصرية (D-079 معروض).
class CashBoxRow {
  final int id;
  final String name;
  final int currencyId;
  final int accountId;
  final int openingBalanceBaseMinor;

  const CashBoxRow({
    required this.id,
    required this.name,
    required this.currencyId,
    required this.accountId,
    required this.openingBalanceBaseMinor,
  });
}

/// صورة فاتورة قائمة (05 §4.1) — للقراءة والتوثيق لا للقرار.
class InvoiceDocument {
  final int id;
  final String kind;
  final String number;
  final int? partyId;
  final int? cashBoxId;
  final int? warehouseId;
  final String invoiceDate;
  final String? dueDate;
  final int currencyId;
  final int fxRate;
  final int discountRate;

  /// D-298 (س275): خصم الفاتورة مبلغاً — NULL للنسبة القائمة.
  final int? discountFixedDocMinor;
  final int subtotalDocMinor;
  final int discountDocMinor;

  /// الموجة 6 الدفعة 3/ب (D-314): ضريبة المستند بجملته — doc وbase —
  /// والإجمالي (total) المستحق يشملها ومجموع الأسطر الصافي لا يشملها.
  final int taxDocMinor;
  final int taxBaseMinor;
  final int totalDocMinor;
  final int totalBaseMinor;
  final String state;
  final int? moveId;
  final int? originalInvoiceId;
  final String? narration;

  const InvoiceDocument({
    required this.id,
    required this.kind,
    required this.number,
    required this.partyId,
    required this.cashBoxId,
    required this.warehouseId,
    required this.invoiceDate,
    required this.dueDate,
    required this.currencyId,
    required this.fxRate,
    required this.discountRate,
    required this.discountFixedDocMinor,
    required this.subtotalDocMinor,
    required this.discountDocMinor,
    required this.taxDocMinor,
    required this.taxBaseMinor,
    required this.totalDocMinor,
    required this.totalBaseMinor,
    required this.state,
    required this.moveId,
    required this.originalInvoiceId,
    required this.narration,
  });

  bool get isCommitted =>
      state == 'posted' || state == 'paid' || state == 'partially_paid';
}

/// صورة سطر فاتورة قائمة (05 §4.1) — مع مكافئه التوثيقي بعملة المستند
/// (F-122/D-082: `line_total_doc_minor` بجانب `line_total_base_minor`).
/// v13 (دفعة 12/D-131/D-132): مع علم التسليم والمورد المسؤول —
/// علم عمل لا محاسبة يُحدّث على المرحّلة (الحرس يسمح بهذين حصراً).
class InvoiceLineDocument {
  final int id;
  final int invoiceId;
  final int itemId;
  final int unitId;
  final int factorAtEntry;

  /// v21 (الدفعة 30/س-10): لقطة الوحدة — معرف مستوى التعبئة عند
  /// الإدخال بها، وnull للإدخال بالوحدة الأساسية (كل القائم).
  final int? unitLevelId;

  /// الكمية المخزنة بوحدة الاختيار — بالأساسية تساوي qtyBase (القائم).
  final int qty;
  final int qtyBase;
  final int unitPriceMinor;
  final int discountMinor;
  final int taxRate;
  final int lineTotalDocMinor;
  final int lineTotalBaseMinor;

  /// الموجة 6 الدفعة 3/ب (D-307): مبلغا ضريبة السطر لقطةً — الأساس
  /// الخاضع صافي السطر والنسبة ×100 — يقرؤهما كشف الضريبة فالتفصيل
  /// مطابق الدفتر حرفاً.
  final int taxDocMinor;
  final int taxBaseMinor;
  final String uuid;

  /// س237 (المرحلة ج — D-235): السطر الحر — بلا صنف فوصفه بيانه،
  /// وملاحظته القصيرة بيان سطر خالص.
  final bool isFree;
  final String? description;
  final String? note;

  /// س-137/D-131: مربع «مستلم» — غير محدد افتراضاً لكل سطر جديد،
  /// والتحديد يُحفظ فوراً بقاعدة البيانات.
  final bool delivered;

  /// س-138/D-132: المورد المسؤول — اختيار يدوي مع اقتراح من آخر
  /// شراء مرحّل، ويُخزّن على السطر فيظهر بشاشة المتابعة وحده.
  final int? supplierPartyId;

  /// س-153/D-151 (دفعة 15): خانة «ملاحظة التسليم» القصيرة — المواصفات
  /// الخاصة أو وعد التسليم على السطر غير المستلم، وتظهر بشاشة
  /// المتابعة والمطبوع بلفظ البوابة. null لمن بلا ملاحظة.
  final String? deliveryNote;

  const InvoiceLineDocument({
    required this.id,
    required this.invoiceId,
    required this.itemId,
    required this.unitId,
    required this.factorAtEntry,
    this.unitLevelId,
    required this.qty,
    required this.qtyBase,
    required this.unitPriceMinor,
    required this.discountMinor,
    required this.taxRate,
    required this.lineTotalDocMinor,
    required this.lineTotalBaseMinor,
    required this.taxDocMinor,
    required this.taxBaseMinor,
    required this.uuid,
    this.delivered = false,
    this.supplierPartyId,
    this.deliveryNote,
    // س237 (المرحلة ج): الحرة الثلاثة مع سطر المستند.
    this.isFree = false,
    this.description,
    this.note,
  });
}

// ─── محرك الفواتير: القراءة الداخلية والتحقق والتخطيط والترحيل ───



/// اقتراح آخر سعر فعلي لصنف مع طرف (F-146/D-183) — قراءة خالصة.
/// D-287 (س272): القائمة صارت ثلاثة أسعار لكل صنف (بموافقة المالك:
/// «عدد 10 أسعار كثير، يمكن عرض آخر 3 أسعار مع كمياتها وتواريخها
/// فقط») — الكمية والتاريخ حقول صريحة للعرض والاختيار لا لساناً
/// مركباً وحده، واللسان باقٍ لوسم مصدر السعر المختار (D-278 حرفه).
class LastPriceSuggestion {
  final int itemId;
  final int priceMinor;

  /// الكمية بلسان وحدة الإدخال وقت السطر (D-278) — لوحة العرض.
  final int qty;

  /// ن-69 (م8-4): عملة مستند السعر — معها يمتنع التبنّي الآلي عن
  /// رقم بعملة أخرى فلا يُلصق سعر الليرة في فاتورة دولار
  /// (الحارس بواجهة المحرر عند التبنّي).
  final int currencyId;

  /// ن-69 (م8-4): عامل تعبئة سطر المصدر (1 لسطر الأساسية) — معه
  /// يمتنع التبنّي عن سعر وحدة تعبئة في سطر أساسي فلا يُلصق سعر
  /// الكرتونة بوحدة القطعة.
  final int factor;

  /// تاريخ المستند (ISO) — لوحة العرض.
  final String date;

  /// لسان المصدر: «الكمية 5 بتاريخ 2026-03-15» (D-278 بكلمة المالك
  /// «أوافق مع استبدال رقم الفاتورة بالكمية») — يبقى لسان وسم مصدر
  /// السعر المختار من القائمة أو المُقترض بالخيار.
  final String docLabel;

  const LastPriceSuggestion({
    required this.itemId,
    required this.priceMinor,
    required this.qty,
    required this.currencyId,
    required this.factor,
    required this.date,
    required this.docLabel,
  });
}

/// مجاميع تاريخ الشراء لصنف (D-296/س275 ثم D-300/س276) — صافي القيمة
/// الأساسية بعد خصم المردود وكميته الأساسية (أساس **الوسطي** بيد
/// المجال)، وأسس «آخر/أعلى/أدنى شراء» الخام من أسطر الشراء حصراً: قيمة
/// السطر الأحدث وكميته خامَّين والتقريب بيد المجال، وأقصى/أدنى كلفة
/// وحدة فعلية كسرين حقيقيين — التخزين يجمع ولا يقرر
/// (purchaseCostBasesMinor بالمجال).
class PurchaseHistoryTotals {
  final int spendBaseMinor;
  final int qtyBase;
  final int? lastLineTotalBaseMinor;
  final int lastLineQtyBase;
  final double? highestLineUnitCostBase;
  final double? lowestLineUnitCostBase;

  const PurchaseHistoryTotals({
    required this.spendBaseMinor,
    required this.qtyBase,
    this.lastLineTotalBaseMinor,
    this.lastLineQtyBase = 0,
    this.highestLineUnitCostBase,
    this.lowestLineUnitCostBase,
  });

  /// D-300 (س276): إلحاق أسس «آخر/أعلى/أدنى شراء» على مجاميع الوسطي —
  /// قراءة خامّة بلا تقريب (المجال يقرر).
  PurchaseHistoryTotals copyWithBases({
    int? lastLineTotalBaseMinor,
    int lastLineQtyBase = 0,
    double? highestLineUnitCostBase,
    double? lowestLineUnitCostBase,
  }) =>
      PurchaseHistoryTotals(
        spendBaseMinor: spendBaseMinor,
        qtyBase: qtyBase,
        lastLineTotalBaseMinor: lastLineTotalBaseMinor,
        lastLineQtyBase: lastLineQtyBase,
        highestLineUnitCostBase: highestLineUnitCostBase,
        lowestLineUnitCostBase: lowestLineUnitCostBase,
      );
}

/// صف ترقية مستوى تعبئة داخل ترقية صنف — القيم المستهدفة فقط تُكتب
/// (null = لا مساس) بنمط الحقل غير المستهدف (F-165).
class BulkLevelPriceUpdateRow {
  final int levelId;
  final int? newSalePriceMinor;
  final int? newPurchasePriceMinor;

  const BulkLevelPriceUpdateRow({
    required this.levelId,
    this.newSalePriceMinor,
    this.newPurchasePriceMinor,
  });
}

/// صف ترقية جماعية (F-165/D-183) — الحقل غير المستهدف null فلا يُمس
/// إطلاقاً (Presence absent بالكتابة)، والقيم محسوبة سلفاً بالمعاينة
/// بمحرك المجال.
class BulkPriceUpdateRow {
  final int itemId;
  final int? newSalePriceMinor;
  final int? newPurchasePriceMinor;

  /// مستويات التعبئة للصنف — تقاطع F-165/D-187: الآلي بقيمه المشتقة
  /// من الأساس الجديد واليدوي مضروباً بالنسبة نفسها — الحساب بمحرك
  /// المجال حصراً وهنا الكتابة فقط.
  final List<BulkLevelPriceUpdateRow> levels;

  const BulkPriceUpdateRow({
    required this.itemId,
    this.newSalePriceMinor,
    this.newPurchasePriceMinor,
    this.levels = const [],
  });
}

// س369 (نقطة اللغة 3): الصيغة المعروضة «فاتورة بيع » + الرقم
// (م-44/D-071 — «فاتورة بيع 2026/000001» قبل D-169 و
// «فاتورة بيع 26000001» بعده فلا عرض يخالف المخزن) صارت بلسانها
// الثنائي عند الشل — invoiceDisplayLabelOf في lib/doc_labels.dart.

// ═══════════════════════════════════════════════════════════════════
// دفعة السندات والصندوق — دفعة م1 الخامسة (س-61..س-70، D-083..D-087
// معروضة): جداول v8 الأربعة تُدار SQL خاماً بنمط D-079 المجرَّب — بلا
// كود مولد: إدراجات صريحة آمنة التكرار، وحواجز القاعدة ثانية بعد فحص
// المحرك (07 §2.2 نمط D-067) بما فيها توسعة حاجز سالب الصندوق للخروج
// بالتحويل، والبذر فاحص الحالة ذاته.
// ═══════════════════════════════════════════════════════════════════

/// صورة سند قائم للقراءة (05 §4.2) — للقراءة والتوثيق لا للقرار.
class VoucherDocument {
  final int id;
  final String kind;
  final String number;
  final int? partyId;

  /// الحساب المباشر للسند بغير طرف (س-13/س-15).
  final int? directAccountId;
  final int cashBoxId;
  final String voucherDate;
  final int currencyId;
  final int fxRate;
  final int amountDocMinor;
  final int amountBaseMinor;
  final String state;
  final int? moveId;
  final String? narration;

  const VoucherDocument({
    required this.id,
    required this.kind,
    required this.number,
    required this.partyId,
    required this.directAccountId,
    required this.cashBoxId,
    required this.voucherDate,
    required this.currencyId,
    required this.fxRate,
    required this.amountDocMinor,
    required this.amountBaseMinor,
    required this.state,
    required this.moveId,
    required this.narration,
  });
}

/// صورة صف مطابقة قائم (05 §4.2 + D-084 معروض): المطبَّق بعملة الفاتورة
/// وبلقطة الفاتورة فتصفو الذمة حرفاً.
class VoucherAllocationDocument {
  final int id;
  final int voucherId;
  final int invoiceId;
  final int appliedDocMinor;
  final int appliedBaseMinor;

  const VoucherAllocationDocument({
    required this.id,
    required this.voucherId,
    required this.invoiceId,
    required this.appliedDocMinor,
    required this.appliedBaseMinor,
  });
}

// س369: الصيغة المعروضة لرقم السند (م-44/D-071) صارت بلسانها الثنائي
// عند الشل — voucherDisplayLabelOf في lib/doc_labels.dart.

/// صف أصل ثابت للعرض (س453 — تنفيذ D-220): بطاقة الأصل مع أقساطه
/// المحسوبة لحظة القراءة — لا حساب جديد بالعرض (قيم مخزنة حصراً).
class FixedAssetRow {
  final int id;
  final String name;
  final String purchaseDateText;
  final int costMinor;
  final int salvageValueMinor;
  final int usefulLifeMonths;
  final int? purchaseVoucherId;

  /// الأقساط المسددة وعددها — من سجل الأقساط.
  final int postedInstallments;
  final int postedTotalMinor;

  const FixedAssetRow({
    required this.id,
    required this.name,
    required this.purchaseDateText,
    required this.costMinor,
    required this.salvageValueMinor,
    required this.usefulLifeMonths,
    this.purchaseVoucherId,
    required this.postedInstallments,
    required this.postedTotalMinor,
  });

  /// هل اكتمل إهلاكه؟
  bool get fullyDepreciated => postedInstallments >= usefulLifeMonths;
}

/// صف قسط إهلاك مرحّل — لقطة القيد المرحّل حرفاً (نمط لقطات F-140).
class FixedAssetDepreciationRow {
  final int id;
  final int fixedAssetId;
  final String depMonthText;
  final int amountMinor;
  final int? moveId;

  const FixedAssetDepreciationRow({
    required this.id,
    required this.fixedAssetId,
    required this.depMonthText,
    required this.amountMinor,
    this.moveId,
  });
}


/// س454 (تنفيذ D-221 — الوحدة الثانية من موجة الوحدات): صف استحقاق
/// متكرر للعرض — بقيده وشهره وحساب مصروفه.
class RecurringAccrualRow {
  final int id;
  final String name;
  final String expenseAccountCode;
  final String monthText;
  final int amountMinor;
  final int? moveId;

  const RecurringAccrualRow({
    required this.id,
    required this.name,
    required this.expenseAccountCode,
    required this.monthText,
    required this.amountMinor,
    this.moveId,
  });
}


/// س455 (تنفيذ D-222 — الوحدة الثالثة من موجة الوحدات): صف سطر
/// موازنة للعرض — التقديري والفعلي المقارن معاً (المحسوب لحظة
/// القراءة من القيود المُرحّلة).
class BudgetRow {
  final int id;
  final String accountCode;
  final String accountName;
  final String yearName;

  /// س463: دورة السطر — 'year'/'half'/'quarter'/'month' (لسانها
  /// للواجهة).
  final String periodKind;

  /// س463: عنصر الدورة (0 للسنة الكاملة — وإلا رقمه بدورته).
  final int periodIndex;

  final int budgetedMinor;
  final int actualMinor;

  const BudgetRow({
    required this.id,
    required this.accountCode,
    required this.accountName,
    required this.yearName,
    this.periodKind = 'year',
    this.periodIndex = 0,
    required this.budgetedMinor,
    required this.actualMinor,
  });
}
/// س456 (سجل التدقيق — الوحدة السابعة): صف حدث التدقيق للعرض —
/// الحمولة مفتوحة لسانها للعرض حصراً.
class AuditEventRow {
  final int id;
  final int eventAt;
  final int? userId;
  final String entityType;
  final int? entityId;
  final String action;
  final String payloadExcerpt;

  const AuditEventRow({
    required this.id,
    required this.eventAt,
    this.userId,
    required this.entityType,
    this.entityId,
    required this.action,
    required this.payloadExcerpt,
  });
}


/// س458 (سجل الشيكات — الوحدة الخامسة): صف شيك للعرض — الحالة
/// ولسان اتجاهه وحسمه (المحرك صاحب الانتقال والواجهة تصيغ لسانه).
class ChequeRow {
  final int id;

  /// رقم الشيك كما هو على الورقة.
  final String number;

  /// 'received' وارد (نتحصله) أو 'issued' صادر (نسدده).
  final String direction;

  /// اسم الجهة — لقطة يوم التسجيل (السجل أثر).
  final String partyName;

  /// الصندوق الجاري البنكي المعني.
  final int cashBoxId;
  final String boxName;

  final String issueDateText;
  final String dueDateText;
  final int amountMinor;

  /// 'pending' قيد الانتظار — 'settled' محصّل/مسدد — 'returned' مرتجع.
  final String status;

  /// تاريخ الحسم (محصّل/مسدد/مرتجع) — فارغ ما دام قيد الانتظار.
  final String? settledDateText;

  const ChequeRow({
    required this.id,
    required this.number,
    required this.direction,
    required this.partyName,
    required this.cashBoxId,
    required this.boxName,
    required this.issueDateText,
    required this.dueDateText,
    required this.amountMinor,
    required this.status,
    this.settledDateText,
  });
}
