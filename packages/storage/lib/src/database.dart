import 'dart:convert';
import 'dart:io';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:uuid/uuid.dart';

import 'db_encryption.dart';
import 'migrations/ddl.dart';
import 'schema/schema.dart';

export 'schema/schema.dart';

import 'engines/vouchers.dart';

import 'engines/trade.dart';

import 'reports/rows.dart';
import 'reports/statement_rows.dart';
export 'reports/rows.dart';
export 'reports/statement_rows.dart';

import 'reports/reports.dart';

part 'database.g.dart';

/// س218 (علّة b72 الحيّة المالِفية — أول فتح قاعدة مشفرة برمز البوابة
/// DQ-0999): «Invalid argument in isolate message: object is unsendable
/// — dart:async _AsyncCompleter». الجذر توثيق drift حرفاً (native.dart
/// لسطري 141–145): «دوال setup وisolateSetup وsqlite3 تُرسَل إلى عزلات
/// أخرى وتُنفَّذ هناك — فاحذر ألا تلتقط حالة غير مقصودة للإرسال».
/// وإغلاقُ الإعداد المشفر كان مبنِياً بنطاق المُصنعية داخل إغلاق
/// LazyDatabase فيحمل عند التسلسل سلسلة سياقه اللفظية كاملة: سياقُه
/// يلتقط keyHex النصي فحسب لكن سياقَ الأب يلتقط `late final db` —
/// كائن قاعدة البيانات ذاته — وفيه DatabaseConnection بLazyDatabase
/// تسبِيغُه _AsyncCompleter من dart:async وكائنات async الحيّة لا
/// تُرسَل بين العزلات إطلاقاً — فرفض Dart الرسالة كلها (Isolate.spawn
/// برسالة _NativeIsolateStartup لحظة أول افتتاح) قبل فتح ملف SQLite
/// بحال: لا قراءة ولا كتابة ولا ترحيلة — البيانات سليمة والعللة
/// حتمية كل تشغيل. والفرع النصي سلم محضاً لأن إغلاقه بلا أي التقاط
/// (واختبارات CI الخضراء على المصنعية النصية خير شاهد).
///
/// القانون المعماري بعد س218: أي دالة تُمرَّر إلى
/// [NativeDatabase.createInBackground] (setup/isolateSetup/sqlite3)
/// يُبنى نطاقها علوياً حصراً — دالة علوية أو بنّاءة علوية تلتقط قيماً
/// بسيطة قابلة للإرسال (String/int/bool/مسار) حصراً — ولا `this` ولا
/// كائن قاعدة ولا اتصال ولا مستقبل أو مكتمل async إطلاقاً. والحرس
/// البنيوي باختبار s218 يمنع عودة الإغلاق المضمّن بنطاق المُصنعية.

/// س218: إعداد الفرع النصي — إغلاق بلا أي التقاط فقابل للإرسال
/// بنيوياً. مشترك بنطاقٍ علوي بين الإنتاج الخلفي وتوأم الاختبار
/// المتزامن فنص البراغمات متطابق ببنية الشيفرة لا بالنسخ اليدوي.
final DatabaseSetup _applyPlainPragmas = (rawDb) {
  rawDb.execute('PRAGMA synchronous = NORMAL');
};

/// س218: بنّاءة إعداد الفرع المشفر — النطاق العلوي يقطع سلسلة السياق
/// عن المُصنعية فالإغلاق يلتقط المفتاح النصي حصراً (قيمة بسيطة قابلة
/// للإرسال) ولا يحمل قاعدة البيانات ولا الاتصال إطلاقاً. علنية كي
/// يرسلها اختبار الانحدار s218 عبر حدود عزل فعلاً (العلة لا تظهر إلا
/// بعبور العزل — والفرع المشفر لا يُفتح ببيئة الاختبار بلا دمج MC
/// فحارس debug يرمي هناك).
DatabaseSetup cipherSetupFor(String keyHex) {
  return (rawDb) {
    // فحص debug بـ`PRAGMA cipher` — توثيق drift حرفاً:
    // بلا دمج MC الصوت عالٍ ولا نص صريح صامت أبداً.
    assert(debugCheckHasCipher(rawDb));
    // النمط المعتمد د-٢ يُثبَّت قبل المفتاح (توثيق MC).
    rawDb.execute("PRAGMA cipher = '$kDbCipherScheme'");
    rawDb.execute(dbKeyPragmaRaw(keyHex));
    // س216: بالوضع اللوحي — Normal آمنة ومكسبها موثق بالمُصنعية.
    rawDb.execute('PRAGMA synchronous = NORMAL');
  };
}

/// س218: الفرع النصي الإنتاجي — المحرك بعزل الخلفية (س216) بإغلاق
/// إعداد بلا التقاط (بنّاءة علوية بعقد س218).
QueryExecutor _openPlainInBackground(String filePath) =>
    NativeDatabase.createInBackground(
      File(filePath),
      setup: _applyPlainPragmas,
    );

/// س218: الفرع المشفر الإنتاجي — ذات البناء بإعداد البنّاءة العلوية
/// [cipherSetupFor] القابلة للإرسال.
QueryExecutor _openCipherInBackground(String filePath, String keyHex) =>
    NativeDatabase.createInBackground(
      File(filePath),
      setup: cipherSetupFor(keyHex),
    );

/// حامل مفتاح القاعدة النسبي — قابل للتغيير من داخل اختام الفتح (درس
/// المصرّف: حقول النسخة لا تُلمس من قائمة البواني فحامل مستقل يُضبط وقت
/// الفتح الفعلي ويقرأه backup.dart عبر dbKeyHex).
class _DbKeyHolder {
  String? hex;
}

/// يُرمى عند فتح قاعدة أحدث مخططاً من التطبيق (F-156: «حدّث التطبيق»).
class DiqqahNewerSchemaException implements Exception {
  const DiqqahNewerSchemaException();

  String toString() => 'القاعدة أحدث مخططاً من التطبيق — حدّث التطبيق';
}

/// F-033: محاولة تعديل عامل تحويل بعد وجود حركات على أصناف المجموعة —
/// مرفوضة، والمسار الوحيد إنشاء وحدة جديدة (D-026). الواجهة تفحص
/// التجمد سلفاً فتعطّل الخانة — وهذا الاستثناء حرس ثانوي للمسار
/// المباشر.
class UnitGroupFactorFrozenException implements Exception {
  const UnitGroupFactorFrozenException();

  String toString() =>
      'عامل التحويل يتجمد بعد وجود حركات على أصناف المجموعة (F-033) — '
      'والمسار الوحيد إنشاء وحدة جديدة';
}

/// علامة «لا مساس» لمعامل الاختياري في updateItemDetails — الواجهة
/// التي لا تعرف المجموعة أصلاً لا تمسحها بالمرور (Presence absent
/// بنمط F-165).
const Object _keepCurrent = Object();

/// قاعدة دِقَّة — نسخة المخطط 7.
///
/// 1 = items فقط (جلسة م0 الأولى). 2 = التهيئة: roles / app_users / app_meta
/// (س-01: F-014/F-015). 3 = اصطلاح «كل جدول» (05 §2، D-055): uuid عالمي +
/// created_at/updated_at + is_deleted على items وroles وapp_users — app_meta
/// مفاتيح نظام معفاة قراراً موثقاً. 4 = جدول الأطراف (05 §3.1 — دفعة م1
/// الأولى: D-062..D-066، س-29..س-35). 5 = دفعة م1 الثانية (الأصناف:
/// D-073..D-075، س-36..س-41): إضافة `id` التلقائي لجدول items بإعادة
/// بناء آمنة موثقة (الدرس الموكول من ملاحظة الجدول نفسه)، وجدولا units
/// وitem_barcodes جديدان خالصان (F-031/F-035). 6 = دفعة م1 الثالثة (قلب
/// الدفتر: D-076..D-078 معروضة، س-42..س-50): ثمانية جداول جديدة خالصة
/// (accounts/journals/fiscal_years/periods/moves/move_lines/sequences/
/// events — 05 §3.4/§5) + ستة مُشغِّلات حواجز (توازن الترحيل وتجميد
/// المرحّل — 07 §2.2) + بذر الدليل الافتراضي (03 §3) والدفاتر الخمسة
/// وسنة «الآن» بفتراتها الشهرية. كل تغيير مخطط قادم يضيف إصداراً
/// وترحيلة — لا تعديل رجعي على إصدار منشور (F-011). 7 = دفعة م1
/// الرابعة (الفواتير: D-079..D-082 معروضة، س-51..س-60): ثمانية جداول
/// جديدة خالصة (currencies/warehouses/cash_boxes/invoices/
/// invoice_lines/stock_moves/stock_balances/cash_movements —
/// 05 §3.3/§4/§5) تُدار SQL خاماً بنمط المُشغِّلات المجرَّب (D-079) +
/// مُشغِّلات حواجز (منع سالب المخزون والصندوق، تجميد حركات المخزون
/// والصندوق، تجميد الفاتورة المرحّلة وأسطرها، منع حذفها) + بذر
/// العملتين SYP/USD (D-070/F-120) والمستودع الافتراضي والصندوق
/// والصندوق الرئيسي على 1111.
///
/// v8 (دفعة السندات والصندوق — س-61..س-70/D-083..D-087 معروضة):
/// أربعة جداول جديدة خالصة (vouchers/voucher_allocations/
/// box_transfers/cash_adjustments — 05 §4.2 + س-16/س-17) تُدار SQL
/// خاماً بنمط D-079 + مُشغِّلات حواجزها (تجميد السند المرحّل
/// ومطابقاته ومستندَي التحويل والتسوية، ومنع حذف المرحّل، ومنع
/// مطابقة فاتورة مسودة، وتوسعة حاجز سالب الصندوق للخروج بالتحويل)
/// + بذر تفعيل حسابَي فروق العملة 44/55 (F-123/D-085 معروضان) —
/// ومحرك السندات والتحويل والتسوية كامل الفحص خلفياً.
/// v9 (دفعة 6): حواجز الإقفال D-088. v10 (س37): صلاحيات الشاشات
/// F-080/D-100. v11 (س40): الخصم العشري ×100 D-112. v12 (دفعة 10:
/// الصور والباركود س-123..س-132/D-118..D-126): عمودا الصورة على
/// items (image_file/image_thumb مساران نسبيان لمجلد بجوار القاعدة)
/// بـADD COLUMN بحرس pragma (درس v3/v10 المجرّب) — وجدول الباركود
/// الجاهز من اليوم الأول (F-035) لا يُمسّ بل يُفتح مساره: لا جداول
/// جديدة ولا أعمدة عليه.
/// v13 (دفعة 12 — متابعة التسليم س-137..س-142/D-131..D-134 بأمر
/// المالك «ابدأ» وتصديقه على زر «تسليم الكل» بـ«لا بأس»، س43):
/// عمودان على invoice_lines بـADD COLUMN بحرس pragma (نمط v12):
/// `delivered` (0/1 — افتراضه 0 بلفظ المالك «ما ليس محدد يكون غير
/// مستلم») و`supplier_party_id` (nullable — المورد المسؤول بلا
/// مفروض) — علم عمل لا محاسبة: لا قيد ولا حركة مخزون ولا ذمة.
/// ومعها حرس تجميد أسطر المرحّل يُعاد بصيغته المحدّثة (درس v11 في
/// طرحه وإعادته): يجمّد الحقول المالية والبنيوية حصراً فيسمح تحديث
/// علم التسليم والمورد على السطر المرحّل بلا فك إقفال (D-131:
/// تحديث جزئي موثق لعلم عمل).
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


@DriftDatabase(tables: [
  Items,
  Roles,
  AppUsers,
  AppMeta,
  Parties,
  Units,
  UnitGroups,
  UnitGroupLevels,
  ItemLevelPrices,
  BundleComponents,
  ItemBarcodes,
  Accounts,
  Journals,
  FiscalYears,
  Periods,
  Moves,
  MoveLines,
  Sequences,
  Events,
])
class DiqqahDatabase extends _$DiqqahDatabase {
  /// مفتاح القاعدة الخام بالصيغة الست عشرية — يُضبط داخل LazyDatabase بعد
  /// تحميله من الخزنة، ويقرأه backup.dart لتصدير صورة صريحة للنسخ (P0-ج).
  /// null = قاعدة بلا خزنة (الاختبارات والقواعد في الذاكرة — نص صريح
  /// بذاكرة العمل لا ملف جهاز فلا مساس بF-150).
  final _DbKeyHolder _key = _DbKeyHolder();

  /// عتبة ترقية هاش الدخول (P2 — 09 §40): عند التحقق الناجح، السجل
  /// بتكرارات أدنى من هذه يُعاد تجزئته بملح جديد وعند هذه العتبة —
  /// الترقية آلية عند أول دخول ناجح (نمط «الترحيل عند أول فتح» P0/P1).
  /// الاختبارات تحقن قيمة صغيرة أو [PasswordHasher.legacyIterations]
  /// لتعطيل الترقية (نمط hasherIterations الموثق).
  final int passwordUpgradeIterations;

  String? get dbKeyHex => _key.hex;

  /// التشغيل العادي: ملف القاعدة الوحيد (أساس النسخ الاحتياطي الكامل F-012).
  /// ملف الجيل السابق «heseb.db» يتبنّى آلياً عند أول فتح (D-053 —
  /// adoptLegacyHesebDatabase في backup.dart).
  ///
  /// F-150/D-210 P0 (س148): [keyVault] خزنة الجهاز — عند تمريرها يُحمل
  /// المفتاح العشوائي 256-bit ويُرحَّل النص الصريح عند أول فتح (لقطة
  /// preenc ثم VACUUM INTO ثم rekey ثم إعادة تسمية — فشل آمن) ثم يُفتح
  /// الاتصال المشفر بحارس debug بـ`PRAGMA cipher` (توثيق drift). بحذفه
  /// يبقى الفتح النصي القديم حرفاً (الاختبارات).
  ///
  /// مصنعية لا بانية مباشرة — الاختام والترحيل والمفتاح بجسم المصنعية
  /// كي تُضبط حقول النسخة وقت الفتح الفعلي (الاختام في قائمة البواني
  /// لا تلمس هذا — درس المصرّف بالجولة الأولى).
  /// س216 (معالجة ثقل الدقائق الأولى — قرار المالك «أريد الانتهاء من
  /// ثقل التطبيق أولاً»): المحرك يعمل بعزل خلفي حصراً
  /// [NativeDatabase.createInBackground] فكل عمل SQLite الثقيل (ترحيلة
  /// v35 و16 فهرساً على قاعدة كبيرة، وVACUUM INTO للنسخ، والفحص
  /// الافتتاحي، واستعلامات الرئيسية) يجري خارج عزل الواجهة فلا تجميد
  /// إطارات ولا تحذير ANR من أندرويد عند أول فتح بعد ترقية.
  /// الافتراض القديم NativeDatabase على عزل الواجهة كان جذر الثقل:
  /// أثقل عمل القاعدة كان يحجب الخيط الواجهي نفسه (درس b71 الحي:
  /// رسالة توقف من أندرويد في الدقائق الأولى ثم سلاسة بعد الإغلاق
  /// لأن الفهارس أُنشئت مرة واحدة على العزل المحجوب نفسه).
  /// PRAGMA synchronous=NORMAL بWAL (اللقطات تنسخ -wal/-shm فالوضع
  /// اللوحي قائم) — عقد SQLite الموثق: فوضى الطاقة المفاجئة قد تُسقط
  /// آخر معاملات حديثة ولا تفسد القاعدة أبداً، ومكسبه عدد أقل من
  /// المزامات القرصية عند البناء الكبير والكتابة.
  /// س218 (علّة b72 الحيّة — أول فتح قاعدة مشفرة برمز البوابة
  /// DQ-0999 «object is unsendable — _AsyncCompleter»): بناء المحرك
  /// كله ببنّاءتين علويتين [_openPlainInBackground] و
  /// [_openCipherInBackground] فإغلاقُ الإعداد المرسل لعزل الخلفية
  /// لا يحمل سياق المُصنعية إطلاقاً (درس العلة وتفصيل القانون فوق
  /// البنّاءتين — والحرس البنيوي باختبار s218).
  factory DiqqahDatabase(
      {String filePath = 'diqqah.db',
      DatabaseKeyVault? keyVault,
      List<int>? logRootKey,
      int passwordUpgradeIterations = PasswordHasher.secureIterations}) {
    late final DiqqahDatabase db;
    db = DiqqahDatabase._crypto(LazyDatabase(() async {
      if (keyVault == null) {
        // س218: البناء ببنّاءة علوية — الإغلاق المرسل لعزل الخلفية
        // بلا سياق المُصنعية إطلاقاً (درس b72).
        return _openPlainInBackground(filePath);
      }
      final keyHex = dbKeyHexOf(await keyVault.loadOrCreateKey());
      db._key.hex = keyHex;
      // لقطة الأمان قبل التشفير (نمط D-197) — أقصى جهد لا حاجز.
      await snapshotBeforeEncryption(filePath);
      // ترحيل النص الصريح عند أول فتح — فشل آمن: الأصل لا يُمس
      // حتى إعادة التسمية الأخيرة، والشاشة الحارسة تعرض الخطأ.
      await migratePlainToEncrypted(filePath, keyHex);
      return _openCipherInBackground(filePath, keyHex);
    }),
        passwordUpgradeIterations: passwordUpgradeIterations,
        logRootKey: logRootKey);
    return db;
  }

  DiqqahDatabase._crypto(QueryExecutor executor,
      {this.passwordUpgradeIterations = PasswordHasher.secureIterations,
      List<int>? logRootKey})
      : _p3LogCipher = LogCipher(logRootKey),
        super(executor);

  /// للاختبارات: قاعدة في الذاكرة — لا أثر على ملف المستخدم أبداً.
  /// س230: [logRootKey] جذر سجلات الجهاز للاتصال (لاختبارات الخزنة) —
  /// والغائب الجذر الإرثي المضمّن.
  DiqqahDatabase.inMemory(
      {int passwordUpgradeIterations = PasswordHasher.secureIterations,
      List<int>? logRootKey})
      : passwordUpgradeIterations = passwordUpgradeIterations,
        _p3LogCipher = LogCipher(logRootKey),
        super(NativeDatabase.memory());

  /// اتصال اختباري بإغلاق التدفقات فوراً بلا مؤقتات — الخيار الموثق في
  /// drift نفسها (DatabaseConnection.closeStreamsSynchronously) «لبيئات
  /// الاختبار التي ترمي استثناءات على المؤقتات المتبقية بعد الاختبارات»
  /// (علّة CI 2026-10-29/30 — س24/س25/س26): drift يؤجل تنظيف تدفق watch
  /// مؤقتاً زائفاً بعد آخر إلغاء اشتراك كي لا يعيد الاستعلام عند إعادة
  /// الاتصال السريع، وفحص ثوابت flutter_test («مؤقت ما زال معلقاً بعد
  /// تفكيك الشجرة») يسبق teardowns فلا سبيل لإطلاقه بعد التفكيك —
  /// والخيار هنا يقطع الطريق من مصدره: لا مؤقت يُجدول أصلاً عند إلغاء
  /// أي اشتراك. للاختبارات حصراً — المنتج لا يستعمله.
  /// ملاحظة مصدرية: DatabaseConnectionUser الرئيسي يمرر DatabaseConnection
  /// كما هو بلا إعادة غلاف (`executor is DatabaseConnection ? executor`)
  /// فتبقى مخزنة التدفقات المخصصة هنا هي الفاعلة.
  factory DiqqahDatabase.inMemorySyncClose(
          {int passwordUpgradeIterations =
              PasswordHasher.secureIterations,
          List<int>? logRootKey}) =>
      DiqqahDatabase._syncClose(
          DatabaseConnection(
            NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
          passwordUpgradeIterations: passwordUpgradeIterations,
          logRootKey: logRootKey);

  /// س217 (توأم الاختبار للملف الحقيقي — درس الجولة #436): مصنعية
  /// اختبارية لمسارات الملف الحقيقي (النسخ والاستعادة والتشفير) بمحرك
  /// متزامن داخل عزل المستدعي حصراً، بنمط [inMemorySyncClose] الموثق.
  /// لماذا لا الإنتاجية [DiqqahDatabase] في اختبارات الواجهة؟ بيئة
  /// widget tests الزائفة (FakeAsync) لا تُكمل عمليات العزل الخلفي
  /// حصراً: إكمال السلسلة يتطلب تفريغ microtasks الزائفة التي لا تجري
  /// إلا في pump بينما رسائل المنافذ لا تُسلَّم إلا بنوافذ runAsync
  /// الواقعية — والتركيبان معاً ميتان دورياً بالحالتين (انتظار داخل
  /// runAsync أو خارجه — المسبار المحلي س217 بالجلسة: IO واقعي يعمل
  /// وIsolate.run يعمل بالنمطين وVACUUM على العزل الخلفي لا يكتمل
  /// إطلاقاً) فتعلق الجناح الواجهي كله وتفسد قناة بروتوكول الاختبار
  /// («Cannot close sink while adding stream») فتتجمد الجولة بملفاتها
  /// المتزامنة (الجولة #436: صمت 26.5 دقيقة حتى حصاد السقف).
  /// الإنتاج لا يمسه شيء: المصنعية الإنتاجية بعزلها الخلفي هي وجه
  /// الإنتاج حصراً وحماية الثقل الموثقة س216 باقية، والتغطية البنيوية
  /// للعزل الخلفي باقية باختبارات التخزين (dart test بمنطقه الواقعي
  /// لا زائف). وإغلاق التدفقات فوراً بعقد inMemorySyncClose ذاته كي
  /// لا تعلق الإغلاقات بعد الاختبار (درس CI 2026-10-29/30).
  /// PRAGMA synchronous=NORMAL بمساواة الإنتاجية كي يظل سلوك الملف
  /// (WAL واللقطات) مطابقاً.
  /// س218: البراغمات بالإغلاقات العلوية المشتركة ذاتها مع الإنتاج
  /// ([_applyPlainPragmas] و[cipherSetupFor]) فالتطابق ببنية الشيفرة
  /// لا بالنسخ — والمحرك المتزامن هنا لا يعبُر عزلاً فالإغلاقان لا
  /// يُرسَلان أصلاً (العقد الإرسالي للإنتاج الخلفي حصراً).
  factory DiqqahDatabase.fileSyncClose(
      {String filePath = 'diqqah.db',
      DatabaseKeyVault? keyVault,
      List<int>? logRootKey,
      int passwordUpgradeIterations = PasswordHasher.secureIterations}) {
    late final DiqqahDatabase db;
    db = DiqqahDatabase._syncClose(DatabaseConnection(
      LazyDatabase(() async {
        if (keyVault == null) {
          return NativeDatabase(File(filePath), setup: _applyPlainPragmas);
        }
        final keyHex = dbKeyHexOf(await keyVault.loadOrCreateKey());
        db._key.hex = keyHex;
        // لقطة الأمان قبل التشفير وترحيل النص الصريح — بنص المصنعية
        // الإنتاجية حرفاً (نمط D-197 والفشل الآمن) لا إعادة كتابته.
        await snapshotBeforeEncryption(filePath);
        await migratePlainToEncrypted(filePath, keyHex);
        return NativeDatabase(File(filePath), setup: cipherSetupFor(keyHex));
      }),
      closeStreamsSynchronously: true,
    ),
        passwordUpgradeIterations: passwordUpgradeIterations,
        logRootKey: logRootKey);
    return db;
  }

  DiqqahDatabase._syncClose(DatabaseConnection connection,
      {this.passwordUpgradeIterations = PasswordHasher.secureIterations,
      List<int>? logRootKey})
      : _p3LogCipher = LogCipher(logRootKey),
        super(connection);

  /// D-197 (دفعة التحصين الافتتاحي — س96): إصدار المخطط الثابت الوحيد —
  /// يقرأه المتجدد والفتح واللقطة الأمانة (snapshotBeforeUpgrade) من
  /// مصدر واحد فلا تفرّق أرقام تُنسى في تعديل قادم.
  /// v28 (س146 — p3 خط التشفير): إحكام سجلي الأحداث والأخطاء — لا
  /// جداول ولا أعمدة جديدة: ملح اشتقاق بـapp_meta وختم القائمة
  /// وشرائب الحاجز حصراً (نمط ترحيلات «بلا مخطط» المجرّبة).
  /// v29 (س160 — د0 أولى خارطة م4 09 §46): فهرس `ix_move_lines_move_id`
  /// على `move_lines (move_id)` — المرشح الموثق س156 صار مخططاً: بلا
  /// فهرس يصعد ترحيل العينة الكبيرة O(N²) بمجموعَي زناد التوازن لكل
  /// صف، والفهرس يخفض فحص التوازن لكل قيد إلى O(log N). ترحيلة
  /// مخططية واحدة بلا جداول ولا أعمدة ولا إعادة بناء (قرار م-٤:
  /// د0 تسبق فكل دفعة تُقاس على أداء معلوم).
  /// v30 (س164 — إلغاء التعليق وبوابة «ترحيل مسودات الآخرين»): ترحيلة
  /// بيانات لا مخطط — إلحاق مفتاح البوابة الفرعية `invoices.post_others`
  /// بكل دور قائم كان يعتمد سلفاً (ليس النجمة ولا بائعاً ولا مندوباً
  /// ومعه وحدة الفواتير) عرف «من كان يعتمد يبقى يعتمد» فلا يفقد
  /// معتمِدُ قائمةٍ قدرتَه بالترقية، والنجمة تشمل البوابة أصلاً،
  /// ومنحُ البوابة لمن سواه بيد المالك من شاشة الصلاحيات
  /// (كلمة المالك: «حتى البائع يمكن منحه صلاحية ترحيل فاتورة مندوب»).
  /// v31 (س170 — د3 الترقيم متعدد الأجهزة وتعدد الشركات بموضع م-٥/D-188
  /// بكلمة المالك «تابع د1 و3 و4»): كل حدث يحمل company_id — عمود واحد
  /// بdefault الشركة الافتراضية الواحدة 'main' (F-111) بADD COLUMN
  /// بحرس pragma (درس v3) فالقاعدة الجديدة تولد بالعمود (default drift)
  /// والقديمة ترقى بلا إعادة بناء ولا مساس بالصفوف، والحزمة تحملها
  /// ترويسةً وصفاً بعقد §10 ود1/د3 والعزل يمتد للخادم مع أول مهايئ (د4) —
  /// وإدارة التعدد النشطة (F-112/F-113) بموضعها الموثق دفعتها الخاصة.
  /// إصدار المخطط — الحاكم الوحيد (درس v14): أحدثه د6 (س175) v32:
  /// المتابعات اليومية (س74/D-184) عمودا الحد الأدنى على الأصناف
  /// ومدة السداد على الأطراف بADD COLUMN بحرس pragma — بلا إعادة
  /// بناء ولا مساس بالقيم القائمة — وأحدثته س181 (إعادة تأسيس تنظيف
  /// الرموز، وأصله س166 المفقودة على قاعدة قديمة) v33: ترحيلة بيانات
  /// لا مخطط — إعادة تعريف موثقة لنصوص الحواجز (درس v9/v21/v22/س107):
  /// نزع الإحالات الداخلية (س-x/F-xxx/§) من الرسائل التي يراها
  /// المستخدم وبقاؤها بتعليقات الشيفرة، وترميز حواجز الإلحاق الرباعية
  /// للسجلين أول ترقيم لها (DQ-1119..1122 بعد أن حجزت دفعات م4
  /// الرقميةَ السابقة) — فكل رسالة رفض تحمل رمزها حصراً بعقد مرجع
  /// الأخطاء 08، ودوال الإنشاء كلها بـDROP داخلي فإعادة الاستدعاء
  /// آمنة التكرار أي كان مسار الوصول.
  /// وأحدثتها س211 v34: عمود `must_change_password` بADD COLUMN
  /// بحرس pragma بنمط v31/v32.
  /// وأحدثتها س215 (أمر المالك «أرى بدء البند 7 المعماري «نواة واحدة
  /// قشرة لكل منصة»، ومعالجة الثقل الجذري للبيانات الضخمة (فهارس
  /// واستعلامات الرئيسية) ثم التوثيق والدفع والبناء») v35 — ترحيلة
  /// مخططية خالصة بلا جداول ولا أعمدة ولا إعادة بناء ولا مساس بالبيانات:
  /// فهارس طرق الوصول الحارة التي كشفها اختبار قاعدة المالك التجريبية
  /// الكبيرة (س214: 3,863 فاتورة و11,378 سطراً و997 سنداً و4,650 حركة
  /// و18,814 حدثاً — فحص الثوابت الافتتاحي T4/M1/M3 وأرصدة الحسابات
  /// والصناديق وأسطر الفواتير والأحداث) كلها CREATE INDEX IF NOT
  /// EXISTS آمنة التكرار أي كان مسار الوصول (onCreate زرعها سلفاً
  /// بعرف v29) — والدليل البنيوي كامل بسجل الدفعة والاختبار s215.
  /// وأحدثتها س227 (المرحلة صفر بخارطة طريق التقرير الاستشاري بأمر
  /// المالك «ابدأ التنفيذ»): v36 — عمودا قفل الدخول المتدرج
  /// (failed_login_attempts وlocked_until) على app_users بADD COLUMN
  /// بحرس pragma بنمط v31/v32/v34، وv37 — ترحيلة بيانات بنمط v30
  /// حرفاً: إلحاق بوابة القوائم المالية الفرعية reports.financials
  /// بكل دور قائم يعتمد التقارير (لا النجمة ولا أمين المستودع
  /// المخصوص بالاسم — «تقارير المخزون حصراً» بقرار المالك) عرف
  /// «من كان يعتمد يبقى يعتمد».
  /// وأحدثتها س236 (د10 البنوك D-224 بأمر المالك «نفذ د10»): v38 —
  /// ثلاثة أعمدة على cash_boxes بADD COLUMN بحرس pragma بنمط v31/v36
  /// (kind نقدي/جارٍ بنكي وbank_name وaccount_number لصناديق البنوك)
  /// وجدول bank_reconciliations خالصاً لمستند التسوية البنكية بنمط
  /// cash_adjustments حرفاً (مع رصيدي الكشف والدفتري اللقطة).
  /// وأحدثتها س237 (المرحلة ج D-235): v39 — ثلاثة أعمدة على
  /// invoice_lines بADD COLUMN بحرس pragma (is_free للسطر الحر
  /// وdescription وصفه وnote ملاحظة السطر القصيرة).
  /// وأحدثتها س246 (عروض الأسعار — docs/21 §4/3 بعرف F-011 «الترحيلات
  /// جاهزة من أول يوم»): v40 — جدولا العروض quotation_lines وquotations
  /// خالصان بنمط الطلبات (آمنا التكرار بIF NOT EXISTS) وعمود
  /// orders.quotation_id لمرجع التحويل المزدوج بحرس pragma.
  ///
  /// وأحدثتها س272 (الإضافة الفورية D-286 بعرف الترحيلات الجاهزة):
  /// v41 — عمودا quick_created على items وparties (وسم البطاقات
  /// المُنشأة عاجلاً من مستند للمتابعة) بحرس pragma ذاته.
  ///
  /// وأحدثتها س275 (خصم الفاتورة بالنسبة وبالمبلغ D-298): v42 — عمود
  /// discount_fixed_doc_minor على invoices (NULL للنسبة القائمة كلها)
  /// بحرس pragma ذاته، وحرس تجميد الفاتورة المرحّلة يعاد بناؤه ليكلأ
  /// العمود الجديد (نمط v9/v21).
  ///
  /// وأحدثتها الموجة الرابعة (G-10 — المفاتيح الأجنبية بدفعة مخطط
  /// مستقلة بقرار المالك الموثق س279/س280 — وثيقة 17 §5): v43 —
  /// **مسح اليتامى أولاً ثم ترحيلة واحدة بلا حذف متسلسل والمزامنة
  /// أحداث مرتبة لا تتغير**: مفاتيح FOREIGN KEY على علاقات الآباء/
  /// الأبناء الصريحة (95 علاقة: 20 بمكتبة المخطط و75 بجداول DDL
  /// الخام) بلا ON DELETE CASCADE (حماية لا تدميراً)، والمراجع
  /// متعددة الأشكال وقيم الصفر الحارسة خارجها بإرادة موثقة
  /// (item_id/unit_id بسطر الفاتورة: السطر الحر س237/v39 يكتب صفراً
  /// معلناً — عين عائلة default_tax_id وباركود الوحدة) —
  /// 37 جدولاً تُعاد بناءها بنسخ أعمدتها الكامل (نمط v5) والمحفزات
  /// والفهارس تُسقط أولاً وتُعاد كاملة بالدوال الموحدة — واليتامى
  /// القائمة (إن وجدت) تُوثق بسجل الأخطاء DQ-1126 ولا تُحذف —
  /// والتطبيق الحي بـPRAGMA foreign_keys=ON عند beforeOpen (عرف
  /// درِفت) — والأحداث وsequences وapp_meta لم تُمس (المزامنة أحداث
  /// مرتبة لا تتغير).
  // ن-28 (م7 قبل المزامنة — س332): v49 — بوابتا القبض المعلق بمعرّفات
  // لا أسماء: إلحاق الأدوار القائمة بواباتها بعقد سلوكها القديم نفسه.
  // س404 (ب-3 — وسم التعقب): v51 — حقل السلسلة chain_uuid بسجلي السند
  // والتحويل (NULL للمفرد والقديم — وسم تعقب حصراً لا عقد محاسبي).
  // س405 (ب-4 — قوالب السندات): v52 — جدول القوالب الصغير
  // voucher_templates (سند نصف جاهز محفوظ باسمه يتكرر عبر الزمن —
  // والمبلغ خاوٍ افتراضاً بخيار حفظ صريح [قرر]).
  // س408 (ج-1 — كتالوق المرحلة الأولى): v53 — عمود علم القراءة
  // فقط على صف الدور (is_read_only صفراً لكل قائم فلا مساس) وجدول
  // سجل الرقابة permission_audit_log بحارسيه الإلحاقيين (عرف «يغلق
  // فوراً» — لا تعديل ولا حذف أبداً).
  // س409 (ج-2 — كتالوق المرحلة الثانية): v54 — جدول استثناءات
  // المستخدم user_permission_exceptions فوق الدور (مستخدم/بند/حالة
  // بفهرس فريد — هجرة نظيفة لا تمس الأدوار القائمة ولا بياناتها).
  // س410 (ج-3 — كتالوق المرحلة الثالثة): v55 — عمود سقف اعتماد الدور
  // (approval_limit_minor) وجدولا نطاق البيانات (المستودعات بقراره
  // س2 ثم أطراف المندوب) بفهرسيهما الفريدين.
  // س421 (ب — ترحيلة v56): لقطة الصرف للعروض والأوامر (عمود fx_rate
  // بالجدولين — NULL خالص: القديم لا لقطة له فلا تُدّعى له لقطة لم
  // تُخذ، والجديد يكتبها بالإنشاء والتعديل) — عين الفاتورة F-122/D-082
  // فيسافر بالجسر عرض→أمر→فاتورة بالسعر الموعود لا الأحدث (قسم
  // 7-11 المؤجل نفّذ).
  // س439: رِجل استقبال التحويل بين عملتين (v57) — وس441 (بند
  // الدولرة الثاني): سجل إعادة التقييم وحاجز الرصيد الموسع (v58).
  static const int schemaVersionValue = 58;

  @override
  int get schemaVersion => schemaVersionValue;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          // د0 (س160): فهرس move_id من أول إنشاء — فالقاعدة الجديدة
          // تولد بأدائها النهائي لا بفجوة س156 (الفهرس كان محلياً
          // بالاختبار حصراً) — والترحيلة v29 تضمن القائمة.
          await createMoveLinesIndex(this);
          await createLedgerTriggers(this);
          await createInvoiceTables(this);
          await createInvoiceTriggers(this);
          await createVoucherTables(this);
          // س405 (ب-4): جدول القوالب الصغير — من زارعته الواحدة مع
          // جداول السندات (ومساره المعلن بترحيلة v52 للقديم).
          await createVoucherTemplateTable(this);
          // س408 (ج-1): جدول سجل الرقابة وحارساه — من زارعته الواحدة
          // (ومساره المعلن بترحيلة v53 للقديم).
          await createPermissionAuditTable(this);
          // س409 (ج-2): جدول استثناءات المستخدم فوق الدور — من زارعته
          // الواحدة (ومساره المعلن بترحيلة v54 للقديم).
          await createUserPermissionExceptionsTable(this);
          // س410 (ج-3): سقف الاعتماد وجدولا النطاق — من زارعتها الواحدة
          // (ومسارها المعلن بترحيلة v55 للقديم).
          await createUserDataScopeTables(this);
          await createVoucherTriggers(this);
          await createTransferTables(this);
          await createCountTables(this);
          await createMovementDocTables(this);
          await createOrderTables(this);
          await createOrderTriggers(this);
          await createQuotationTables(this);
          await createQuotationTriggers(this);
          await createAssemblyTables(this);
          await createExchangeRateTables(this);
          // س441 (بند الدولرة الثاني): سجل إعادة تقييم العملات — من
          // زارعته الواحدة (ومساره المعلن بترحيلة v58 للقديم).
          await createFxRevaluationTable(this);
          await createErrorLogTable(this);
          // v44 (الموجة 6 الدفعة 3/ب): جدول نسب الضريبة — يولد فارغاً
          // حرفاً (D-306: بلا بذر ولا افتراضات مسبقة).
          await createTaxTables(this);
          // v45 (الموجة 6 الدفعة 3/ج): جداول الشرائح السعرية — تولد
          // فارغة حرفاً (عين عرف D-306: حتى يعرّفها المالك بيده).
          await createTierTables(this);
          // س215 (الثقل الجذري): الفهارس الحارة بعد إنشاء الجداول كلها
          // — درس الجولة #426 الموثق: الاستدعاء الأول كان بعد فهرس
          // move_id وقبل دوال إنشاء جداول المستندات الخام ففشل كل
          // قاعدة جديدة بـ«no such table» — فوالقاعدة الجديدة تولد
          // بأدائها النهائي لا بفجوة بعد إنشاء كل ما تفهرسه.
          await createHotDataIndexes(this);
          // p3: الملح يُزرع عند الإنشاء لا عند أول كتابة — فحالة
          // الإحكام صادقة من أول فتح (القاعدة الجديدة تُبلّغ مفعّلاً
          // بملحها المزروع وصفار أحداثها المختومة لا «الملح غائب»).
          await p3LogSalt();
          await _createLogGuards();
          await createClosingTriggers(this);
          await _seedAccountingBaseline();
          await _seedInvoiceBaseline();
          await _seedVoucherBaseline();
          await _seedDefaultRoles();
        },
        onUpgrade: (m, from, to) async {
          // جدول الترحيلات أدناه — كل فهرس ترحيلة مسماة، والغائب
          // بلا خطة (عقد سلسلة if القائمة نفسها حرفاً — نقلاً 2026-12-07).
          for (var version = from + 1; version <= to; version++) {
            final step = _migrationSteps[version];
            if (step != null) {
              await step(m);
            }
          }
        },
        // F-156: التطبيق الأقدم يرفض قاعدة أحدث مخططاً برسالة «حدّث التطبيق»
        // — باب الاستعادة يفحصها قبل الاستبدال (prepareRestore)، وهذا باب
        // الفتح نفسه. drift يمرر التراجع (9→2) في onUpgrade نفسه فلا
        // تنفذ حلقتنا — والحرس أدناه يرفض قبل أي استخدام.
        // وس101 تضيف بعده ضمان الأدوار النمطية (بذرُ صفوفٍ بيانٌ لا
        // مخطط، فاحصُ الفراغ بالاسم آمنُ التكرار): أي دور نمطي يُضاف
        // إلى defaultRolesPermissions مستقبلاً يُزرع أول فتح لأي قاعدة
        // قائمة بلا ترحيلة — وv24 تبقى محجوزة لأساس الأخطاء بقرار
        // المالك (خريطة الحالة §١).
        beforeOpen: (details) async {
          if ((details.versionBefore ?? 0) > schemaVersion) {
            throw const DiqqahNewerSchemaException();
          }
          // G-10 (v43 — الموجة الرابعة): تفعيل التحقق الحي بالمفاتيح
          // الأجنبية عند كل افتتاح (عرف درِفت الموثق — القرار الأول قبل
          // أي كتابة): الكتابات الجديدة محكومة بالمراجع، واليتامى
          // القائمة الموثقة (DQ-1126) لا يفحصها التطبيق إلا عند مس
          // عمود المرجع نفسه — حماية صريحة لا حذف متسلسل.
          await customStatement('PRAGMA foreign_keys = ON');
          await ensureDefaultRoles();
          // س104: الحساب الوسيط «تحصيلات في الطريق» (116) — بذرُ بيانٍ لا
          // مخطط بعرف الأدوار س101: فاحص الفراغ بالكود آمن التكرار، وأي
          // قاعدة قائمة (أو جديدة) تضمن حسابَها أول فتح بلا ترحيلة،
          // وv24 تبقى محجوزة لأساس الأخطاء بقرار المالك.
          await ensureTransitAccount();
        },
      );

  /// ترحيلة v2 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
// 1→2: جداول التهيئة جديدة خالصة — createAll يبني الناقص بـ
// IF NOT EXISTS ولا يمس جدول items الموجود. الترقيات التي تغيّر
// أعمدة قائمة ستحتاج SQL صريحاً — لا createAll (قاعدة التغيير، س1).
  Future<void> _migrateV2(Migrator m) async {
    await m.createAll();
  }

  /// ترحيلة v3 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 2→3 (ومن 1 مباشرة): اصطلاح «كل جدول» (D-055). أعمدة جديدة
  // خالصة بـ ADD COLUMN — لا تعديل لأعمدة قائمة، فلا إعادة بناء.
  // uuid NOT NULL DEFAULT '' ثم تعبئة فورية أدناه — الصفر القائم
  // لا يبقى سوى لأجزاء من الثانية داخل الترحيلة نفسها.
  // حارس التكرار (علة CI 2026-10-28): خطوة v2 تبني الجداول
  // الناقصة بـ createAll بشكلتها الحالية — أي بأعمدة الاصطلاح
  // أصلاً عند الترقية من v1 — فالإضافة العمياء تصطدم بـ
  // «duplicate column». فحص pragma_table_info يجعل الترحيلة
  // آمنة التكرار أي كان مسار الوصول (v1→3 أو v2→3).
  Future<void> _migrateV3(Migrator m) async {
    const convention = <String, String>{
      'uuid': "TEXT NOT NULL DEFAULT ''",
      'created_at': 'INTEGER NOT NULL DEFAULT 0',
      'updated_at': 'INTEGER NOT NULL DEFAULT 0',
      'is_deleted': 'INTEGER NOT NULL DEFAULT 0',
    };
    for (final table in const ['items', 'roles', 'app_users']) {
      final existing = (await customSelect(
              "SELECT name FROM pragma_table_info('$table')")
            .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      for (final col in convention.entries) {
        if (!existing.contains(col.key)) {
          await customStatement(
              'ALTER TABLE $table ADD COLUMN ${col.key} ${col.value}');
        }
      }
    }
    // تعبئة uuid وأزمنة السجلات القائمة — م0 صغيرة فالحلقة
    // صف بأصفار كلفة، والكبيرة لما تأتي ستكون مختبرة.
    final ts = DateTime.now().millisecondsSinceEpoch;
    const keyed = [('items', 'sku'), ('roles', 'id'), ('app_users', 'id')];
    for (final (table, pk) in keyed) {
      final rows = await customSelect('SELECT $pk AS pk FROM $table').get();
      for (final row in rows) {
        await customStatement(
          'UPDATE $table SET uuid = ?, created_at = ?, updated_at = ? '
          'WHERE $pk = ?',
          [const Uuid().v4(), ts, ts, row.data['pk'] as Object],
        );
      }
    }
  }

  /// ترحيلة v4 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 3→4 (ومن إصدار أدنى مباشرة): جدول الأطراف جديد خالص —
  // createAll يبني الناقص بـ IF NOT EXISTS ولا يمس الجداول
  // القائمة (نمط v2 المجرّب)، ولا أعمدة على جداول قائمة هنا
  // أصلاً فلا يلحق درس علة «duplicate column» في v3.
  Future<void> _migrateV4(Migrator m) async {
    await m.createAll();
  }

  /// ترحيلة v5 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 4→5 (ومن إصدار أدنى مباشرة): دفعة الأصناف (D-073..D-075).
  // (أ) الجدولان الجديدان خالصان — createAll يبني الناقص ولا
  // يمس القائم (النمط المجرّب). (ب) items الحامل لإضافة id:
  // إعادة بناء آمنة موكولة من ملاحظة م0 في الجدول نفسه («تُدرس
  // عند أول تطوير تشغيلي للأصناف في m1») — الحكم من
  // pragma_table_info كي تكون الترحيلة آمنة التكرار أي كان
  // مسار الوصول (v4→5 يعيد البناء؛ v≤3 وصلت بitems الجديد
  // من createAll فالفحص يقفز)، والنسخ كامل الأعمدة حصراً:
  // بلا id قديم فيعاد ترقيمه آلياً وهذا لا مساس بأي مرجع
  // لأن جدولا items حتى اليوم بلا حواف أجنبية تُشير إليه
  // (المتطلبات التشغيلية للصنف كله في هذه الدفعة).
  Future<void> _migrateV5(Migrator m) async {
    await m.createAll();
    final itemCols = (await customSelect(
            "SELECT name FROM pragma_table_info('items')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!itemCols.contains('id')) {
      await customStatement(
          'CREATE TABLE "items_new_v5" ('
          '  "id" INTEGER PRIMARY KEY AUTOINCREMENT,'
          '  "sku" TEXT NOT NULL UNIQUE,'
          '  "name" TEXT NOT NULL,'
          '  "category" TEXT NULL,'
          '  "kind" TEXT NOT NULL,'
          '  "base_unit_id" INTEGER NOT NULL,'
          '  "purchase_price_minor" INTEGER NOT NULL,'
          '  "sale_price_minor" INTEGER NOT NULL,'
          '  "price_currency_id" INTEGER NOT NULL,'
          '  "default_tax_id" INTEGER NULL,'
          '  "is_active" INTEGER NOT NULL DEFAULT 0,'
          '  "uuid" TEXT NOT NULL,'
          '  "created_at" INTEGER NOT NULL DEFAULT 0,'
          '  "updated_at" INTEGER NOT NULL DEFAULT 0,'
          '  "is_deleted" INTEGER NOT NULL DEFAULT 0'
          ')');
      await customStatement(
        'INSERT INTO "items_new_v5" '
        '("sku", "name", "category", "kind", "base_unit_id", '
        '"purchase_price_minor", "sale_price_minor", '
        '"price_currency_id", "default_tax_id", "is_active", '
        '"uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "sku", "name", "category", "kind", "base_unit_id", '
        '"purchase_price_minor", "sale_price_minor", '
        '"price_currency_id", "default_tax_id", "is_active", '
        '"uuid", "created_at", "updated_at", "is_deleted" '
        'FROM "items"',
      );
      await customStatement('DROP TABLE "items"');
      await customStatement(
          'ALTER TABLE "items_new_v5" RENAME TO "items"');
    }
  }

  /// ترحيلة v6 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 5→6 (ومن إصدار أدنى مباشرة): دفعة القلب — جداول الدفتر
  // الثمانية جديدة خالصة فـcreateAll يبنيها (نمط v2/v4 المجرّب)
  // بلا أي مساس بجداول قائمة، ثم المُشغِّلات الحواجز (07 §2.2
  // نمط D-067) ثم بذر خط القاعدة المحاسبي (03 §3 + الدفاتر +
  // سنة «الآن»). البذر فاحص الفراغ ذاته فآمنة التكرار أي كان
  // مسار الوصول (5→6 أو 1→6 مباشرة حيث onCreate زرعها سلفاً).
  Future<void> _migrateV6(Migrator m) async {
    await m.createAll();
    await createLedgerTriggers(this);
    await _seedAccountingBaseline();
  }

  /// ترحيلة v7 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 6→7 (ومن إصدار أدنى مباشرة): دفعة الفواتير (D-079..D-082
  // معروضة) — جداول ثمانية جديدة خالصة SQL خاماً (بنمط
  // المُشغِّلات: آمنة التكرار بـ IF NOT EXISTS ولا مساس بجداول
  // قائمة) ثم مُشغِّلاتها الحواجز ثم بذر العملتين والمستودع
  // والصندوق الرئيسي. البذر فاحص الفراغ ذاته فآمنة التكرار
  // أي كان مسار الوصول (onCreate زرعها سلفاً).
  Future<void> _migrateV7(Migrator m) async {
    await m.createAll();
    await createLedgerTriggers(this);
    await createInvoiceTables(this);
    await createInvoiceTriggers(this);
    await _seedAccountingBaseline();
    await _seedInvoiceBaseline();
  }

  /// ترحيلة v8 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 7→8 (ومن إصدار أدنى مباشرة): دفعة السندات والصندوق
  // (D-083..D-087 معروضة) — أربعة جداول جديدة خالصة SQL
  // خاماً (نمط v7 المجرَّب: آمنة التكرار بـIF NOT EXISTS ولا
  // مساس بجداول قائمة) ثم مُشغِّلات حواجزها — وتوسعة حاجز
  // سالب الصندوق للخروج بالتحويل — ثم بذر تفعيل حسابَي
  // فروق العملة (44/55 — F-123/D-085). البذر فاحص الحالة
  // ذاته فآمن التكرار أي كان مسار الوصول.
  Future<void> _migrateV8(Migrator m) async {
    await m.createAll();
    await createLedgerTriggers(this);
    await createInvoiceTables(this);
    await createInvoiceTriggers(this);
    await createVoucherTables(this);
    await createVoucherTriggers(this);
    await _seedAccountingBaseline();
    await _seedInvoiceBaseline();
    await _seedVoucherBaseline();
  }

  /// ترحيلة v9 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 8→9 (ومن إصدار أدنى مباشرة): دفعة (6) حواجز الإقفال حصراً
  // (D-088 معروض) — بلا جداول ولا أعمدة جديدة، والبناة DROP+CREATE
  // فآمنة التكرار أي كان مسار الوصول. وجداول الجرد تُبنى قبلها
  // إلزاماً منذ الدفعة 25 (س-19/D-186): حاجز الفترة صار يشمل
  // stock_counts فلا حاجز قبل جدوله — والبنية IF NOT EXISTS
  // فلا مساس بمسارات الترقية الأدنى ولا خطوة v16 بعدها.
  Future<void> _migrateV9(Migrator m) async {
    // الدفعة 26 (F-209/F-210): جدولا الإذنين يُبنيان هنا أيضاً
    // قبل الحواجز — درس الجرد الموثق (س-19/D-186): حاجز
    // المستند القيدي لا يسبق جدوله، والبنية IF NOT EXISTS
    // فلا مساس بمسارات أعلى ولا تكرار ضار.
    await createCountTables(this);
    await createMovementDocTables(this);
    await createClosingTriggers(this);
  }

  /// ترحيلة v10 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 9→10 (ومن إصدار أدنى مباشرة): دفعة إغلاق النواة (س37) —
  // صلاحيات الشاشات الكاملة (F-080/D-100 معروض): عمود واحد
  // جديد على roles بـADD COLUMN بحرس pragma (درس v3 المجرّب:
  // الترقيات من إصدار أدنى تكون قد بنته createAll بشكله الحالي
  // فالإضافة العمياء تصطدم بـduplicate column) — ثم بذر الأدوار
  // النمطية الأربعة بأذوناتها الافتراضية (بذر فاحص الفراغ فآمن
  // التكرار)، والأدوار القائمة تبقى بأذوناتها («*» افتراضياً).
  Future<void> _migrateV10(Migrator m) async {
    final roleCols = (await customSelect(
            "SELECT name FROM pragma_table_info('roles')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!roleCols.contains('permissions')) {
      await customStatement(
          "ALTER TABLE roles ADD COLUMN permissions TEXT "
          "NOT NULL DEFAULT '*'");
    }
    await _seedDefaultRoles();
  }

  /// ترحيلة v11 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 10→11 (س-117/D-112): الخصم العشري — النسبة تُخزن ×100
  // (350 = 3.5%) فتقبل الفاصلة العشرية حتى خانتين، وترحيلة
  // القيم القائمة تضربها 100 بلا مساس بالمخطط (العمود INTEGER
  // كما هو — لا إعادة بناء). حارس المشغل الثابت:
  // trg_invoices_posted_frozen يمنع تغيير discount_rate على
  // المرحّلة فيُطرح قبل التحديث ويُعاد بعده بالدالة ذاتها
  // (كل مشغلاتها IF NOT EXISTS فآمنة التكرار — درس v10).
  Future<void> _migrateV11(Migrator m) async {
    await customStatement(
        'DROP TRIGGER IF EXISTS trg_invoices_posted_frozen');
    await customStatement(
        'UPDATE invoices SET discount_rate = discount_rate * 100');
    await createInvoiceTriggers(this);
  }

  /// ترحيلة v12 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 11→12 (ومن إصدار أدنى مباشرة): دفعة (10) الصور والباركود
  // (س-123..س-132/D-118..D-126) — عمودا الصورة على items
  // بـADD COLUMN بحرس pragma (درس v3/v10: الترقيات من إصدار
  // أدنى تكون قد بنته createAll بشكله الحالي فالإضافة العمياء
  // تصطدم بـduplicate column). مساران nullable فلا إعادة بناء
  // ولا قيم تُهجّر: الصنف بلا صورة null طبيعياً والنائب
  // البصري يعرضه (س-125). جدول الباركود جاهز من اليوم الأول
  // (F-035) فلا حاجة لأي بنية جديدة.
  Future<void> _migrateV12(Migrator m) async {
    final itemCols = (await customSelect(
            "SELECT name FROM pragma_table_info('items')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!itemCols.contains('image_file')) {
      await customStatement(
          'ALTER TABLE items ADD COLUMN image_file TEXT NULL');
    }
    if (!itemCols.contains('image_thumb')) {
      await customStatement(
          'ALTER TABLE items ADD COLUMN image_thumb TEXT NULL');
    }
  }

  /// ترحيلة v13 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 12→13 (ومن إصدار أدنى مباشرة): دفعة (12) متابعة التسليم
  // (س-137..س-142/D-131..D-134) — عمودا علم التسليم والمورد
  // المسؤول على invoice_lines بـADD COLUMN بحرس pragma (نمط
  // v12 المجرّب): `delivered` افتراضه 0 بلفظ المالك «ما ليس
  // محدد يكون غير مستلم» فكل السطور القائمة تولد غير مستلمة
  // بلا تهجير قيم، و`supplier_party_id` nullable فلا إعادة
  // بناء ولا إعادة ترقيم. وعلم العمل يُحدَّث على المرحّلة
  // فيُعاد حرس تجميد الأسطر بصيغته المحدّثة (درس v11:
  // طرح المُشغِّل وإعادته — وكل مُشغِّلاتها IF NOT EXISTS
  // فآمنة التكرار).
  Future<void> _migrateV13(Migrator m) async {
    final lineCols = (await customSelect(
            "SELECT name FROM pragma_table_info('invoice_lines')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!lineCols.contains('delivered')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN '
          'delivered INTEGER NOT NULL DEFAULT 0');
    }
    if (!lineCols.contains('supplier_party_id')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN '
          'supplier_party_id INTEGER NULL');
    }
    await customStatement(
        'DROP TRIGGER IF EXISTS trg_invoice_lines_frozen_update');
    await createInvoiceTriggers(this);
  }

  /// ترحيلة v14 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 13→14 (ومن إصدار أدنى مباشرة): دفعة (15) «ما قبل إغلاق
  // م1» (س-153/D-151) — خانة «ملاحظة التسليم» القصيرة على
  // السطر غير المستلم: عمود `delivery_note` نصي nullable
  // بـADD COLUMN بحرس pragma (نمط v12/v13 المجرّب) — فلا
  // إعادة بناء ولا قيم تُهجّر (كل القائمة بلا ملاحظة null
  // طبيعياً). وعلم عمل لا محاسبة نمط D-131: الحرس يجمّد
  // المال والبنية حصراً فملاحظة السطر تُحدّث على المرحّلة
  // بلا فك إقفال — ولا مساس بالقيود والمخزون والذمم.
  Future<void> _migrateV14(Migrator m) async {
    final lineCols14 = (await customSelect(
            "SELECT name FROM pragma_table_info('invoice_lines')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!lineCols14.contains('delivery_note')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN '
          'delivery_note TEXT NULL');
    }
  }

  /// ترحيلة v15 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 14→15 (ومن إصدار أدنى مباشرة): الدفعة 24 — أولى م2
  // «تعدد المستودعات والتحويل بينها» (D-184/D-185، س-77):
  // جدولان جديدان خالصان SQL خاماً بنمط v7/v8 المجرّب
  // (آمنة التكرار بـIF NOT EXISTS ولا مساس بجداول قائمة) —
  // رأس تحويل بلا مسودة (يُنشأ مرحّلاً — س-18: الرفض قبل
  // الكتابة حصراً) وأسطره، ومُشغّلات تجميدهما (نمط F-140:
  // لقطة تاريخية لا تعدل ولا تحذف). بنية تعدد المستودعات
  // جاهزة منذ البداية (warehouses/stock_moves/stock_balances
  // بv7) فلا أعمدة على جداول قائمة هنا أصلاً.
  Future<void> _migrateV15(Migrator m) async {
    await createTransferTables(this);
  }

  /// ترحيلة v16 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 15→16 (ومن إصدار أدنى مباشرة): الدفعة 25 — الجرد وتسوياته
  // (س-19/F-046، س79/D-186): جدولان جديدان خالصان SQL خاماً
  // بنمط v7/v8/v15 المجرّب (آمنة التكرار بـIF NOT EXISTS ولا
  // مساس بجداول قائمة) — رأس جلسة جرد بحالة جارٍ/مرحّل وأسطره
  // بعدّاتها ولقطة الترحيل، ومُشغّلات تجميد المرحّل نمط F-140
  // وفهرس تفرد الصنف بالجلسة. وإعادة بناء حواجز الإقفال إلزامية
  // هنا: الجلسة تُرحّل قيداً محاسبياً فتاريخها تحكمه الفترة،
  // وحاجز stock_counts الجديد لا يولد إلا بـcreateClosingTriggers
  // التي لا تستدعى بالترقيات إلا بخطوتها (v9) — والبناء DROP+
  // CREATE فآمن التكرار أي كان مسار الوصول (درس v9 ذاته).
  Future<void> _migrateV16(Migrator m) async {
    await createCountTables(this);
    await createClosingTriggers(this);
  }

  /// ترحيلة v17 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 16→17 (من إصدار أدنى مباشرة): الدفعة 26 — إذنا المخزون
  // (F-209/F-210، س85/D-189): أربعة جداول جديدة خالصة SQL
  // خاماً بنمط v15/v16 المجرّب (آمنة التكرار بـIF NOT EXISTS
  // ولا مساس بجداول قائمة) — رأس إذن إدخال وإذن إخراج بحالة
  // مرحّل فوراً (بلا مسودة — نمط س-18) وسبب نصي إلزامي وحساب
  // مقابل قابل للتغيير، وأسطرهما، ومُشغّلات تجميد المرحّل
  // نمط F-140. وإعادة بناء حواجز الإقفال إلزامية هنا: الإذن
  // يُرحّل قيداً محاسبياً فتاريخه تحكمه الفترة، وحاجزا
  // stock_receipts/stock_issues الجديدان لا يولدان إلا
  // بـcreateClosingTriggers — والبناء DROP+CREATE فآمن
  // التكرار أي كان مسار الوصول (درس v9 ذاته).
  Future<void> _migrateV17(Migrator m) async {
    await createMovementDocTables(this);
    await createClosingTriggers(this);
  }

  /// ترحيلة v18 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 17→18 (ومن إصدار أدنى مباشرة): الدفعة 27 — مجموعات
  // التعبئة وأسعارها آلي (F-032/F-033/F-208، D-026/D-187):
  // ثلاثة جداول جديدة خالصة (المجموعات ومستوياتها وأسعار
  // الأصناف بالمستوى) يبنيها createAll بـIF NOT EXISTS ولا
  // مساس بجداول قائمة، وعمودا items الجديدان بحرس pragma
  // (درس v3 — آمن التكرار أي مسار وصول): unit_group_id NULL
  // وprice_auto NOT NULL DEFAULT 1 — فالقائمة القائمة تولد
  // آلياً مفعلاً (افتراض D-187) وبلا مجموعة.
  Future<void> _migrateV18(Migrator m) async {
    await m.createAll();
    final itemCols18 = (await customSelect(
            "SELECT name FROM pragma_table_info('items')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!itemCols18.contains('unit_group_id')) {
      await customStatement(
          'ALTER TABLE items ADD COLUMN unit_group_id INTEGER NULL');
    }
    if (!itemCols18.contains('price_auto')) {
      await customStatement(
          'ALTER TABLE items ADD COLUMN price_auto INTEGER NOT NULL DEFAULT 1');
    }
  }

  /// ترحيلة v19 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 18→19 (من إصدار أدنى مباشرة): الدفعة 28 — التجميعي الجاهز
  // والفكك (F-034/F-212): جدول الوصفة خالص يبنيه createAll
  // بـIF NOT EXISTS ولا مساس بجداول قائمة (نمط v18)، وعمود
  // «جاهز/فُكِّك» (F-034: التفصيل بعلم في الحركات) على
  // stock_moves بـADD COLUMN بحرس pragma (درس v3 — آمن
  // التكرار أي مسار وصول): NULL للحركات العادية و«ready»
  // لخروج الجاهز و«broken» لحركات مكونات الفكك.
  Future<void> _migrateV19(Migrator m) async {
    await m.createAll();
    final moveCols19 = (await customSelect(
            "SELECT name FROM pragma_table_info('stock_moves')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!moveCols19.contains('move_detail')) {
      await customStatement(
          'ALTER TABLE stock_moves ADD COLUMN move_detail TEXT NULL');
    }
  }

  /// ترحيلة v20 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 19→20 (من إصدار أدنى مباشرة): الدفعة 29 — مستند التجميع
  // (F-211، س88): جدولان جديدان خالصان SQL خاماً بنمط
  // v15/v16/v17 المجرّب (آمنة التكرار بـIF NOT EXISTS ولا مساس
  // بجداول قائمة) — رأس تجميع مرحّل فوراً (بلا مسودة — نمط
  // س-18) بكمية الناتج وقيمتها الإجمالية، وأسطر مكوناته بلقطة
  // الكلفة، ومُشغّلات تجميد المرحّل نمط F-140. وبلا حاجز فترة
  // جديد إطلاقاً: التجميع بلا قيد محاسبي (F-211) فأرصدته حالية
  // لا تاريخية — عين قرار التحويل الموثق D-185 (س78) — فلا
  // إعادة بناء حواجز ولا بذر بخطوة v9 (درس v16 لا يُستدعى إلا
  // لحاجزٍ جديد).
  Future<void> _migrateV20(Migrator m) async {
    await createAssemblyTables(this);
  }

  /// ترحيلة v21 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 20→21 (من إصدار أدنى مباشرة): الدفعة 30 — لقطة الوحدة
  // والعامل (س-10/D-031، F-032): عمود unit_level_id على
  // invoice_lines بـADD COLUMN بحرس pragma (درس v3 — آمن
  // التكرار أي مسار وصول): NULL للإدخال بالوحدة الأساسية (كل
  // القائم) ومعرف مستوى التعبئة عند الإدخال بها، واللقطة
  // الثلاثية (unit_id للأساسية المرجعية + unit_level_id +
  // factor_at_entry بعامل المستوى وقت الإنشاء) مجمّدة بحرس
  // تجميد أسطر المرحّل المحدث — إعادة بناؤه DROP+CREATE
  // إلزامية هنا لأن CREATE IF NOT EXISTS لا تستبدل المشغل
  // القائم (نمط v9: البناء DROP+CREATE آمن التكرار أي مسار
  // وصول).
  Future<void> _migrateV21(Migrator m) async {
    final lineCols21 = (await customSelect(
            "SELECT name FROM pragma_table_info('invoice_lines')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!lineCols21.contains('unit_level_id')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN unit_level_id INTEGER NULL');
    }
    await customStatement(
        'DROP TRIGGER IF EXISTS trg_invoice_lines_frozen_update');
    await createInvoiceTriggers(this);
  }

  /// ترحيلة v22 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 21→22 (ومن إصدار أدنى مباشرة): الدفعة 32 — الإقفال السنوي
  // (س-21/F-077/D-068) بلا جداول ولا أعمدة جديدة: إعادة بناء
  // حواجز الإقفال DROP+CREATE بإعفاء قيود fiscal_year على
  // moves حصراً (نمط إعادة التعريف الموثق آمنة التكرار —
  // درس v9/v21). وCREATE IF NOT EXISTS لا يستبدل القائم
  // (درس v9 الموثق) فالـDROP إلزامي قبله.
  Future<void> _migrateV22(Migrator m) async {
    await createClosingTriggers(this);
  }

  /// ترحيلة v23 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 22→23 (ومن إصدار أدنى مباشرة): الدفعة 34 — تعدد العملات
  // الفعلي (F-120/F-121/F-124، D-194): جدول أسعار الصرف
  // التاريخية جديد خالص SQL خاماً بنمط v15..v20 (آمن التكرار
  // بـIF NOT EXISTS وتفرد (العملة، اليوم) داخل DDL — درس س86)
  // ومشغلات تجميد نمط F-140 — لا تعديل لسعر محفوظ أبداً.
  // وبلا أعمدة جديدة على جداول قائمة — بنية اللقطات على
  // المستندات قائمة من م1 (F-122/D-070) — ولا بذر بخطوة v9
  // إلزاماً (لا حاجز فترة جديد: الأسعار مرجع عملة لا مستند
  // قيدي — درس v16 لا يُستدعى إلا لحاجزٍ جديد).
  Future<void> _migrateV23(Migrator m) async {
    await createExchangeRateTables(this);
  }

  /// ترحيلة v24 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 23→24 (من إصدار أدنى مباشرة): أساس الأخطاء (قرار المالك
  // الخامس، س107) — (1) جدول error_log جديد خالص SQL خاماً
  // بنمط v15..v23 (آمن التكرار بـIF NOT EXISTS) معفًى من
  // اصطلاح «كل جدول» بعرف app_meta (D-055) — سجل تشخيص
  // append-only لا سجل أعمال. (2) تحديث نصوص حواجز القاعدة
  // القائمة برموزها DQ-xxxx: إعادة تعريف موثقة DROP+CREATE
  // (درس v9/v21/v22) بدوال الإنشاء ذاتها بترتيب onCreate
  // نفسه — فالحاجز الأخير هو النافذ. والترتيب حرصٌ لا
  // رفاهية: trg_cash_no_negative تُعرف بدالّتين (الفواتير
  // ثم السندات الأوسع) فالخاتمة يجب أن تبقى نسخة السندات.
  Future<void> _migrateV24(Migrator m) async {
    await createErrorLogTable(this);
    await createLedgerTriggers(this);
    await createInvoiceTriggers(this);
    await createVoucherTriggers(this);
    await createTransferTables(this);
    await createCountTables(this);
    await createMovementDocTables(this);
    await createAssemblyTables(this);
    await createExchangeRateTables(this);
    await createClosingTriggers(this);
  }

  /// ترحيلة v25 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 24→25 (ومن إصدار أدنى مباشرة): س113 — لقطة الإدخال
  // بالتعبئة على أسطر الإذنين والتحويل (نمط v21 للفواتير):
  // ثلاثة أعمدة خالصة بـADD COLUMN بحرس pragma (درس v3 —
  // آمنة التكرار أي مسار وصول) وDDL الإنشاء نفسه حُدّث فقاعدة
  // الجديدة تولد بالأعمدة والقديمة ترقى بلا إعادة بناء —
  // والغائب إدخال بالأساسية كما اعتاد (NULL بلا مساس).
  Future<void> _migrateV25(Migrator m) async {
    for (final table in const [
      'stock_transfer_lines',
      'stock_receipt_lines',
      'stock_issue_lines',
    ]) {
      final cols = (await customSelect(
              "SELECT name FROM pragma_table_info('$table')")
            .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      if (!cols.contains('unit_level_id')) {
        await customStatement(
            'ALTER TABLE $table ADD COLUMN unit_level_id INTEGER NULL');
      }
      if (!cols.contains('qty_doc')) {
        await customStatement(
            'ALTER TABLE $table ADD COLUMN qty_doc INTEGER NULL');
      }
      if (!cols.contains('factor_at_entry')) {
        await customStatement(
            'ALTER TABLE $table ADD COLUMN factor_at_entry INTEGER NULL');
      }
    }
  }

  /// ترحيلة v26 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 25→26 (ومن إصدار أدنى مباشرة): س115 — الشطر الثاني من
  // حدّا الدفعة 30: لقطة العدّ بالتعبئة على أسطر الجرد ولقطة
  // الناتج بالتعبئة على رأس التجميع (الوصفة بالأساسية نص
  // F-211 ثابت) — نمط v25/v21 حرفاً: ثلاثة أعمدة خالصة
  // بـADD COLUMN بحرس pragma (درس v3 — آمنة التكرار أي مسار
  // وصول) وDDL الإنشاء نفسه حُدّث فقاعدة الجديدة تولد
  // بالأعمدة والقديمة ترقى بلا إعادة بناء — والغائب إدخال
  // بالأساسية كما اعتاد (NULL بلا مساس).
  Future<void> _migrateV26(Migrator m) async {
    for (final table in const [
      'stock_count_lines',
      'assemblies',
    ]) {
      final cols = (await customSelect(
              "SELECT name FROM pragma_table_info('$table')")
            .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      if (!cols.contains('unit_level_id')) {
        await customStatement(
            'ALTER TABLE $table ADD COLUMN unit_level_id INTEGER NULL');
      }
      if (!cols.contains('qty_doc')) {
        await customStatement(
            'ALTER TABLE $table ADD COLUMN qty_doc INTEGER NULL');
      }
      if (!cols.contains('factor_at_entry')) {
        await customStatement(
            'ALTER TABLE $table ADD COLUMN factor_at_entry INTEGER NULL');
      }
    }
  }

  /// ترحيلة v27 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 26→27 (ومن إصدار أدنى مباشرة): س121 — تفعيل طلبات البيع
  // والشراء (07 §3.2/D-026 بأمر المالك «أريد تفعيل طلبات
  // البيع والشراء»): جدولان جديدان خالصان بنمط دفعة الفواتير
  // (آمنة التكرار بـIF NOT EXISTS عبر createAll) — القلب
  // المحاسبي باقٍ لا مساس (نص 07 §3.2 الحاكم) — وعمود
  // المرجع `order_id` على الفواتير بـADD COLUMN بحرس pragma
  // (درس v3 — آمنة التكرار أي مسار وصول) فالغائب فاتورة حرة
  // كما كانت كلها قبل س121، وDDL الإنشاء نفسه حُدّث فقاعدة
  // الجديدة تولد بالعمود والقديمة ترقى بلا إعادة بناء،
  // والمُشغِّلات الحواجز تُبنى هنا لأي مسار وصول.
  Future<void> _migrateV27(Migrator m) async {
    await m.createAll();
    final invoiceCols = (await customSelect(
            "SELECT name FROM pragma_table_info('invoices')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!invoiceCols.contains('order_id')) {
      await customStatement(
          'ALTER TABLE invoices ADD COLUMN order_id INTEGER NULL');
    }
    await createOrderTables(this);
    await createOrderTriggers(this);
  }

  /// ترحيلة v28 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 27→28 (ومن إصدار أدنى مباشرة): p3 (س146 — خط التشفير
  // المرحلة الثالثة بجدول المستند الخامس): إحكام سجلي الأحداث
  // والأخطاء — بلا جداول ولا أعمدة جديدة فلا إعادة بناء:
  // (1) ملح اشتقاق مفتاح السجلات يُزرع أول مرة (16 بايتة
  // عشوائية hex بالSQL randomblob — عتاد القاعدة ذاتها لا
  // دارت)، (2) سجلات ما قبل v28 تُختَم موقعياً (حمولة الأحداث
  // ورسائل الأخطاء وسياقها) قبل إنشاء الحواجز — فالترحيلة
  // تستعمل UPDATE بلا مساس ثم يقفل الباب بعدها، (3) شرائب
  // الحاجز الرباعي: BEFORE UPDATE/DELETE على السجلين يرفضان
  // بأمر صريح فانضباط append-only الموثق (D-067/07 §2.3)
  // يصير عتاداً لا عادة كود.
  Future<void> _migrateV28(Migrator m) async {
    await customStatement(
        "INSERT OR IGNORE INTO app_meta (key, value) "
        "VALUES ('$p3LogSaltMetaKey', lower(hex(randomblob(16))))");
    // مسار الوصول الهجين: حاجزٌ قائم من جلسة سابقة لا يسد
    // ختم القائمة — الدروب قبل الختم حصراً (نمط س107).
    await _dropLogGuards();
    await _sealLegacyLogRows();
    await _createLogGuards();
  }

  /// ترحيلة v29 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 28→29 (ومن إصدار أدنى مباشرة): د0 (س160 — أولى خارطة م4
  // 09 §46): فهرس move_id على move_lines — المرشح الموثق س156
  // يصير مخططاً بترحيلة مخططية واحدة: CREATE INDEX آمن
  // التكرار بـIF NOT EXISTS فأي مسار وصول يعمل، ولا جداول
  // ولا أعمدة ولا إعادة بناء ولا مساس بالبيانات — والفهرس
  // يخفض فحص توازن كل قيد (زنادا DQ-0101/0102) من مسح كامل
  // للجدول إلى بحث بالمؤشر، فهو شرط قياس عينة م4 الكاملة
  // (م-٤: «كل دفعة تُقاس على أداء معلوم»).
  Future<void> _migrateV29(Migrator m) async {
    await createMoveLinesIndex(this);
  }

  /// ترحيلة v30 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 29→30 (س164): إلحاق بوابة «ترحيل مسودات الآخرين» بمن كان
  // يعتمد سلفاً — ترحيلة بيانات لا مخطط: دورٌ قائم غير النجمة
  // وحامل وحدة الفواتير وغير الأدوار البيعية بالاسم (بائع/
  // مندوب — كان حجبُهما بالاسم س101 ولا بوابة لهما) يُلحق
  // مفتاحُها فرعياً بقائمة أذوناته، والحامل للبوابة أصلاً
  // يُسقط بـNOT LIKE فآمنة التكرار أي كان مسار الوصول
  // (v29→30 أو أصغر مباشرة). والقائمة الفارغة والنجمة لا
  // تُمسان: النجمة تشمل البوابة أصلاً، والفارغة بلا فواتير.
  Future<void> _migrateV30(Migrator m) async {
    await customStatement(
      "UPDATE roles SET permissions = permissions "
      "|| ',invoices.post_others', updated_at = ? "
      'WHERE is_deleted = 0 AND permissions <> \'*\' '
      "AND permissions LIKE '%invoices%' "
      "AND permissions NOT LIKE '%invoices.post_others%' "
      "AND name NOT IN ('بائع', 'مندوب')",
      [DateTime.now().millisecondsSinceEpoch],
    );
  }

  /// ترحيلة v31 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 30→31 (ومن إصدار أدنى مباشرة): د3 (س170/D-188) — كل حدث
  // يحمل company_id: عمود واحد بdefault الشركة الافتراضية
  // الواحدة 'main' بADD COLUMN بحرس pragma (درس v3 — آمنة
  // التكرار أي مسار وصول) فالصفوف القائمة تملأ بلا كتابة
  // ولا إعادة بناء ولا مساس، والقاعدة الجديدة تولد بالعمود
  // من DDL drift ذاته، والكتابة بقيم غير الافتراضية مع
  // إدارة التعدد (F-112) والعزل للخادم مع أول مهايئ (د4).
  Future<void> _migrateV31(Migrator m) async {
    final eventCols = (await customSelect(
            "SELECT name FROM pragma_table_info('events')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!eventCols.contains('company_id')) {
      await customStatement(
          "ALTER TABLE events ADD COLUMN company_id TEXT NOT NULL "
          "DEFAULT 'main'");
    }
  }

  /// ترحيلة v32 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 31→32 (ومن إصدار أدنى مباشرة بحلقة الترقية): د6 (س175) —
  // المتابعات اليومية (س74/D-184 بلفظ المالك): عمودا الحد
  // الأدنى على الأصناف ومدة السداد على الأطراف، كلٌّ بADD
  // COLUMN nullable بحرس pragma (نمط v31 — آمنة التكرار أي
  // مسار وصول) فالصفوف القائمة تملأ null بلا كتابة ولا إعادة
  // بناء ولا مساس، والغائب مصدر صامت بالمتابعات، والكتابة
  // بقيم غير الافتراضية من النموذجين الجديدين.
  Future<void> _migrateV32(Migrator m) async {
    final itemCols = (await customSelect(
            "SELECT name FROM pragma_table_info('items')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!itemCols.contains('min_qty')) {
      await customStatement(
          'ALTER TABLE items ADD COLUMN min_qty INTEGER NULL');
    }
    final partyCols = (await customSelect(
            "SELECT name FROM pragma_table_info('parties')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!partyCols.contains('payment_term_days')) {
      await customStatement(
          'ALTER TABLE parties ADD COLUMN '
          'payment_term_days INTEGER NULL');
    }
  }

  /// ترحيلة v33 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 32→33 (ومن إصدار أدنى مباشرة بحلقة الترقية) (س181 —
  // إعادة تأسيس تنظيف الرموز، أصله س166 المفقودة على قاعدة
  // قديمة): إعادة تعريف موثقة لنصوص الحواجز بلا مخطط ولا
  // بيانات — دوال الإنشاء كلها بـDROP داخلي (درس س107)
  // فالاستدعاء يستبدل النصوص القديمة بنصوصها المرقّمة
  // المنزّعة الإحالات ويرمّز حواجز الإلحاق الرباعية
  // (DQ-1119..1122) على أي قاعدة قائمة أي كان مسار وصولها.
  Future<void> _migrateV33(Migrator m) async {
    await createInvoiceTriggers(this);
    await createVoucherTriggers(this);
    await createTransferTables(this);
    await createCountTables(this);
    await createExchangeRateTables(this);
    await createMovementDocTables(this);
    await _createLogGuards();
  }

  /// ترحيلة v34 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 33→34 (ومن إصدار أدنى مباشرة بحلقة الترقية) (س211/D-216):
  // راية إلزام تغيير الكلمة على المستخدمين — ADD COLUMN بحرس
  // pragma (نمط v31/v32 — آمنة التكرار أي مسار وصول) والافتراضي
  // صفر فالصفوف القائمة (المدير البذري ومن قبله) باقية كما هي
  // بلا كتابة ولا إعادة بناء، والراية تُرفع عند الولادة بcreateUser
  // حصراً وفنجانها بchangeOwnPassword عند النجاح حصراً.
  Future<void> _migrateV34(Migrator m) async {
    final userCols = (await customSelect(
            "SELECT name FROM pragma_table_info('app_users')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!userCols.contains('must_change_password')) {
      await customStatement(
          'ALTER TABLE app_users ADD COLUMN '
          'must_change_password INTEGER NOT NULL DEFAULT 0');
    }
  }

  /// ترحيلة v35 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 34→35 (ومن إصدار أدنى مباشرة بحلقة الترقية) (س215 —
  // الثقل الجذري للبيانات الضخمة): فهارس طرق الوصول الحارة
  // دفعة واحدة — CREATE INDEX آمن التكرار بـIF NOT EXISTS
  // فأي مسار وصول يعمل، ولا جداول ولا أعمدة ولا إعادة
  // بناء ولا مساس بالبيانات — وعرف v29 (د0): كل فهرس
  // يستبدل مسحاً كاملاً للجدول بحثاً بالمؤشر في مسارات
  // فحص الثوابت الافتتاحي وأرصدة الحسابات والصناديق
  // وقوائم المستندات وقراءة أسطرها.
  Future<void> _migrateV35(Migrator m) async {
    await createHotDataIndexes(this);
  }

  /// ترحيلة v36 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 35→36 (ومن إصدار أدنى مباشرة): س227 (المرحلة صفر د3 —
  // قفل محاولات الدخول المتدرج): عمودان على app_users بADD
  // COLUMN بحرس pragma (درس v3 — آمنة التكرار أي كان مسار
  // الوصول) فالصفوف القائمة تملأ بالافتراضي صفراً ولا إعادة
  // بناء ولا مساس بالبيانات، والقاعدة الجديدة تولد بهما من
  // DDL drift ذاته.
  Future<void> _migrateV36(Migrator m) async {
    final userCols = (await customSelect(
            "SELECT name FROM pragma_table_info('app_users')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!userCols.contains('failed_login_attempts')) {
      await customStatement(
          'ALTER TABLE app_users ADD COLUMN '
          'failed_login_attempts INTEGER NOT NULL DEFAULT 0');
    }
    if (!userCols.contains('locked_until')) {
      await customStatement(
          'ALTER TABLE app_users ADD COLUMN '
          'locked_until INTEGER NOT NULL DEFAULT 0');
    }
  }

  /// ترحيلة v37 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 36→37 (ومن إصدار أدنى مباشرة): س227 (المرحلة صفر د4 —
  // بوابة القوائم المالية الفرعية): ترحيلة بيانات بنمط v30
  // حرفاً — إلحاق reports.financials بكل دور قائم يعتمد
  // التقارير (لا النجمة ولا أمين المستودع المخصوص بالاسم
  // «تقارير المخزون حصراً» بقرار المالك — وحجبه بالاسم
  // سابقة v30 بالبائع والمندوب) عرف «من كان يعتمد يبقى
  // يعتمد» فلا يفقد محاسبٌ قائمةً بترقية البوابة، والنجمة
  // تشمل البوابة أصلاً، والحامل لها يُسقط بNOT LIKE فآمنة
  // التكرار أي كان مسار الوصول.
  Future<void> _migrateV37(Migrator m) async {
    await customStatement(
      "UPDATE roles SET permissions = permissions "
      "|| ',reports.financials', updated_at = ? "
      'WHERE is_deleted = 0 AND permissions <> \'*\' '
      "AND permissions LIKE '%reports%' "
      "AND permissions NOT LIKE '%reports.financials%' "
      "AND name <> 'أمين مستودع'",
      [DateTime.now().millisecondsSinceEpoch],
    );
  }

  /// ترحيلة v38 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 37→38 (ومن إصدار أدنى مباشرة): س236 (د10 البنوك D-224):
  // أعمدة النوع والبنك على الصناديق بحرس pragma (آمنة التكرار
  // أي كان مسار الوصول) وجدول التسويات البنكية الخالص.
  Future<void> _migrateV38(Migrator m) async {
    final boxCols = (await customSelect(
            "SELECT name FROM pragma_table_info('cash_boxes')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!boxCols.contains('kind')) {
      await customStatement(
          "ALTER TABLE cash_boxes ADD COLUMN "
          "kind TEXT NOT NULL DEFAULT 'cash'");
    }
    if (!boxCols.contains('bank_name')) {
      await customStatement(
          'ALTER TABLE cash_boxes ADD COLUMN '
          'bank_name TEXT NULL');
    }
    if (!boxCols.contains('account_number')) {
      await customStatement(
          'ALTER TABLE cash_boxes ADD COLUMN '
          'account_number TEXT NULL');
    }
    await createBankReconciliationTableTx(this);
  }

  /// ترحيلة v39 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 38→39 (ومن إصدار أدنى مباشرة): س237 (المرحلة ج D-235):
  // أعمدة السطر الحر والملاحظة على أسطر الفواتير بحرس
  // pragma (آمنة التكرار أي كان مسار الوصول).
  Future<void> _migrateV39(Migrator m) async {
    final lineCols = (await customSelect(
            "SELECT name FROM pragma_table_info('invoice_lines')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!lineCols.contains('is_free')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN '
          "is_free INTEGER NOT NULL DEFAULT 0");
    }
    if (!lineCols.contains('description')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN '
          'description TEXT NULL');
    }
    if (!lineCols.contains('note')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN '
          'note TEXT NULL');
    }
  }

  /// ترحيلة v40 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 39→40 (ومن إصدار أدنى مباشرة): س246 (عروض الأسعار —
  // docs/21): جدولا العروض وأسطرها خالصان وعمود مرجع التحويل
  // على الأوامر بحرس pragma (آمن التكرار أي كان مسار الوصول —
  // بنمط v38 للبنوك ذاته).
  Future<void> _migrateV40(Migrator m) async {
    final orderCols = (await customSelect(
            "SELECT name FROM pragma_table_info('orders')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!orderCols.contains('quotation_id')) {
      await customStatement(
          'ALTER TABLE orders ADD COLUMN quotation_id INTEGER NULL');
    }
    await createQuotationTables(this);
    await createQuotationTriggers(this);
  }

  /// ترحيلة v41 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 40→41 (ومن إصدار أدنى مباشرة): س272 (D-286 — الإضافة
  // الفورية): عمودا وسم العجالة على الأصناف والأطراف بحرس
  // pragma (آمن التكرار أي كان مسار الوصول — بنمط v40 ذاته).
  Future<void> _migrateV41(Migrator m) async {
    final itemCols = (await customSelect(
            "SELECT name FROM pragma_table_info('items')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!itemCols.contains('quick_created')) {
      await customStatement(
          'ALTER TABLE items ADD COLUMN quick_created INTEGER NOT NULL DEFAULT 0');
    }
    final partyCols = (await customSelect(
            "SELECT name FROM pragma_table_info('parties')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!partyCols.contains('quick_created')) {
      await customStatement(
          'ALTER TABLE parties ADD COLUMN quick_created INTEGER NOT NULL DEFAULT 0');
    }
  }

  /// ترحيلة v42 — جسدها منقول حرفاً من سلسلة if القائمة
  /// (وثيقة الخطة 17/تحويل 2026-12-07)، تُفهرس بالخريطة أدناه.
  // 41→42 (ومن إصدار أدنى مباشرة): س275 (D-298 — خصم الفاتورة
  // بالنسبة وبالمبلغ): عمود discount_fixed_doc_minor على
  // invoices بـADD COLUMN بحرس pragma (درس v3 — آمن التكرار أي
  // مسار وصول) — NULL للنسبة القائمة (كل القائم قبل الدفعة)
  // — وحرس تجميد الفاتورة المرحّلة يعاد بناؤه DROP+CREATE
  // ليكفل العمود الجديد (درس v9/v21: CREATE IF NOT EXISTS لا
  // يستبدل المشغل القائم).
  Future<void> _migrateV42(Migrator m) async {
    final invoiceCols = (await customSelect(
            "SELECT name FROM pragma_table_info('invoices')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!invoiceCols.contains('discount_fixed_doc_minor')) {
      await customStatement(
          'ALTER TABLE invoices ADD COLUMN discount_fixed_doc_minor INTEGER NULL');
    }
    await customStatement(
        'DROP TRIGGER IF EXISTS trg_invoices_posted_frozen');
    await createInvoiceTriggers(this);
  }

  /// ترحيلة v43 — G-10 المفاتيح الأجنبية بدفعة مخطط مستقلة (الموجة
  /// الرابعة — قرار المالك الموثق س279/س280 بوثيقة 17 §5: تنفذ بعد
  /// اكتمال دفعات التقسيم الخمس): **مسح اليتامى أولاً ثم ترحيلة واحدة
  /// بلا حذف متسلسل والمزامنة أحداث مرتبة لا تتغير** —
  ///
  /// 1. المسح أولاً (g10ScanOrphans — LEFT JOIN لكل علاقة من خريطة
  ///    المفاتيح الـ95): ما وجد يُوثق بسجل الأخطاء DQ-1126 (تشخيص لا
  ///    رفض — لا حذف في الدفعة إطلاقاً واليتيم القائم يبقى كما هو).
  /// 2. المحفزات تُسقط كافة أولاً (دليل المحاكاة الموثق: ALTER TABLE
  ///    RENAME يعيد تحقق محفز آخر ويسقط على جدول مُسقط للتو) — وتُعاد
  ///    كاملة بنهاية الترحيلة بدعوة دوال DDL الموحدة ذاتها (آمنة
  ///    التكرار بعرفها).
  /// 3. إعادة بناء 37 جدولاً بالفهرات (g10RebuildTable — نمط v5: جسد
  ///    جديد + نسخ أعمدة كامل + إسقاط + تسمية) بتسلسل AUTOINCREMENT
  ///    محفوظ حرفياً (لا يُستهلك معرف صف حُذف فيزيائياً قطعاً).
  /// 4. الالتزام الحي: PRAGMA foreign_keys=ON عند beforeOpen أدناه —
  ///    والترحيلة ذاتها تجري والأ enforcement مطفأ (افتراض SQLite في
  ///    الدرِفت حتى تفعيله) فنسخ اليتامى القائمة لا يعطلها.
  /// 5. الأحداث وsequences وapp_meta لم تُمس: لا يحيلون ولا يُحال
  ///    إليهم — فالمزامنة أحداث مرتبة لا تتغير (قرار المالك حرفاً).
  Future<void> _migrateV43(Migrator m) async {
    final orphans = await g10ScanOrphans(this);
    for (final (table, column, count) in orphans) {
      await logError(
          code: 'DQ-1126',
          message: 'صفوف يتيمة بمرجع مكسور — مسح مفاتيح v43 '
              '(لا حذف بالترحيلة والقائم يبقى)',
          context: '$table.$column=$count');
    }
    await g10DropAllTriggers(this);
    for (final table in g10RebuildOrder) {
      await g10RebuildTable(this, table);
    }
    await createMoveLinesIndex(this);
    await createLedgerTriggers(this);
    await createInvoiceTables(this);
    await createInvoiceTriggers(this);
    await createVoucherTables(this);
    await createVoucherTriggers(this);
    await createTransferTables(this);
    await createCountTables(this);
    await createMovementDocTables(this);
    await createOrderTables(this);
    await createOrderTriggers(this);
    await createQuotationTables(this);
    await createQuotationTriggers(this);
    await createAssemblyTables(this);
    await createExchangeRateTables(this);
    await createErrorLogTable(this);
    await createHotDataIndexes(this);
    await createClosingTriggers(this);
    // حارسا سجلي الأحداث والأخطاء (p3 — _createLogGuards) يسقطان مع
    // المحفزات أولاً (هم محفزات أحداث الجهاز لا جسد DDL الموحد)
    // فيُعادان هنا — آمن التكرار بعرفهم (DROP ثم CREATE).
    await _createLogGuards();
  }

  /// ترحيلة v44 — الموجة 6 الدفعة 3/ب: الضريبة بحسابها الرئيسي
  /// الواحد (D-304..D-307/D-314 بجولات المالك س279/س281):
  ///
  /// 1. جدول نسب الضريبة `taxes` خالص بنمط v15+ (مرجع ضريبة لا
  ///    مستند قيدي: بلا حاجز فترة — عرف v23) — **يولد فارغاً حرفاً**
  ///    (D-306: بلا بذر ولا افتراضات مسبقة).
  /// 2. عمودا ضريبة المستند بجملته على `invoices` (tax_doc_minor/
  ///    tax_base_minor) بـADD COLUMN بحرس pragma (درس v3 — آمنة
  ///    التكرار أي مسار وصول): الإجمالي المستحق (total) صار يشملها
  ///    ومجموع الأسطر الصافي كما كان — فالقائم كله صفراً باقٍ صادقاً.
  /// 3. عمودا ضريبة السطر على `invoice_lines` كذلك — لقطة مبلغ السطر
  ///    الخاضع (D-307) يقرؤها كشف الضريبة فتطابق الدفتر حرفاً.
  /// 4. حارسا تجميد الفاتورة وأسطرها يُعادان DROP+CREATE بمقولة
  ///    العمودين الجديدين (درس v9/v21: CREATE IF NOT EXISTS لا
  ///    يستبدل المشغل القائم).
  /// 5. حساب الضريبة الرئيسي الواحد 215 «الضريبة المستحقة» (D-314)
  ///    يُبذر بالكود فحصَ الفراغ — نمط 116 الوسيط ذاته (البذر آمن
  ///    التكرار وإن وجد المالك صفّاً بالكود ذاته لم يُمس).
  Future<void> _migrateV44(Migrator m) async {
    await createTaxTables(this);
    final invoiceCols = (await customSelect(
            "SELECT name FROM pragma_table_info('invoices')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!invoiceCols.contains('tax_doc_minor')) {
      await customStatement(
          'ALTER TABLE invoices ADD COLUMN '
          'tax_doc_minor INTEGER NOT NULL DEFAULT 0');
    }
    if (!invoiceCols.contains('tax_base_minor')) {
      await customStatement(
          'ALTER TABLE invoices ADD COLUMN '
          'tax_base_minor INTEGER NOT NULL DEFAULT 0');
    }
    final lineCols = (await customSelect(
            "SELECT name FROM pragma_table_info('invoice_lines')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!lineCols.contains('tax_doc_minor')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN '
          'tax_doc_minor INTEGER NOT NULL DEFAULT 0');
    }
    if (!lineCols.contains('tax_base_minor')) {
      await customStatement(
          'ALTER TABLE invoice_lines ADD COLUMN '
          'tax_base_minor INTEGER NOT NULL DEFAULT 0');
    }
    // درس v42: حارسا التجميد يعادان كليهما بمقولتهما المحدثة
    // بالعمودين الجديدين (الفاتورة وأسطرها).
    await customStatement(
        'DROP TRIGGER IF EXISTS trg_invoices_posted_frozen');
    await createInvoiceTriggers(this);
    // س60 (D-314): الحساب الرئيسي الواحد — بذر فاحص الفراغ بالكود.
    final acc215 = await customSelect(
        "SELECT id FROM accounts WHERE code = '215' AND is_deleted = 0",
    ).get();
    if (acc215.isEmpty) {
      final parent21 = await customSelect(
          "SELECT id FROM accounts WHERE code = '21' AND is_deleted = 0",
      ).get();
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        'INSERT INTO accounts (code, name, type, normal_side, parent_id, '
        'is_leaf, is_active, uuid, created_at, updated_at, is_deleted) '
        "VALUES ('215', 'الضريبة المستحقة', 'liability', 'credit', "
        '${parent21.isEmpty ? 'NULL' : parent21.first.data['id']}, '
        '1, 1, ?, ?, ?, 0)',
        [const Uuid().v4(), now, now],
      );
    }
  }

  /// ترحيلة v45 — الموجة 6 الدفعة 3/ج: الشرائح السعرية (D-308 بجولات
  /// المالك س279/س281 — «الشرائح السعرية ضرورية ببطاقة الصنف والافتراضي
  /// من الإعدادات وتبديله بترويسة الفاتورة»):
  ///
  /// 1. جدولا الشرائح (price_tiers المرجع وitem_tier_prices تجاوز الصنف
  ///    المطلق) خالصان بنمط v15+ — **يولدان فارغين حرفاً** (عين عرف
  ///    D-306: بلا بذر ولا افتراضات — حتى يعرّف المالك شرائحه بالإعدادات).
  /// 2. عمود شريحة التسعير على `invoices` (price_tier_id NULL) بـADD COLUMN
  ///    بحرس pragma (درس v3 — آمنة التكرار أي مسار وصول) — سجلُّ المستند
  ///    أيُّ شريحة سعّرته (D-308: التبديل «في الفاتورة من الترويسة») بلا
  ///    أي أثر حسابي (الأسطر أسعارها لقطاتها كما كانت دائماً).
  /// 3. حارس تجميد الفاتورة المرحّلة يُعاد DROP+CREATE بمقولته موسّعاً
  ///    بالعمود الجديد (درس v9/v21/v44: CREATE IF NOT EXISTS لا يستبدل
  ///    المشغل القائم).
  Future<void> _migrateV45(Migrator m) async {
    await createTierTables(this);
    final invoiceCols = (await customSelect(
            "SELECT name FROM pragma_table_info('invoices')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!invoiceCols.contains('price_tier_id')) {
      await customStatement(
          'ALTER TABLE invoices ADD COLUMN price_tier_id INTEGER NULL');
    }
    // درس v44 ذاته: الحارس يعاد بمقولته المحدثة بالعمود الجديد.
    await customStatement(
        'DROP TRIGGER IF EXISTS trg_invoices_posted_frozen');
    await createInvoiceTriggers(this);
  }

  /// ترحيلة v46 — د4 (س312 — طابور ما بعد الهوية المعتمد 2026-12-10):
  /// تقريب الشريحة بحقل حر واتجاه مختار (أقرب/أعلى/أدنى/بلا) —
  /// عمودان على price_tiers بـADD COLUMN بحرس pragma (درس v3 —
  /// آمنة التكرار أي مسار وصول): الخطوة بوحدات الصغرى للعملة (NULL
  /// بلا تقريب) والاتجاه 0..3 (صفر «بلا» فالشرائح القائمة بلا
  /// تقريب كما كانت حرفاً) — وبلا مساس بولادة الجدول الفارغ (D-306
  /// باقٍ): البذور الشائعة فعلُ مالكٍ بالزر لا وليدة ترحيلة.
  Future<void> _migrateV46(Migrator m) async {
    final tierCols = (await customSelect(
            "SELECT name FROM pragma_table_info('price_tiers')")
          .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!tierCols.contains('round_step_minor')) {
      await customStatement(
          'ALTER TABLE price_tiers ADD COLUMN round_step_minor INTEGER NULL');
    }
    if (!tierCols.contains('round_mode')) {
      await customStatement(
          'ALTER TABLE price_tiers ADD COLUMN round_mode INTEGER NOT NULL '
          'DEFAULT 0');
    }
  }

  /// ترحيلة v47 — ن-08/ن-10 (س322 — حاجزا الإدراج): سد فجوة الدفاع
  /// في مساري الإدراج الأول: رصيد مخزون سالب يُدرج خاماً (كان محرساً
  /// على UPDATE حصراً فمسار الصف الأول بلا أي حاجز — عرف «الدفاع
  /// عتاداً» المعلن)، وقيد يُدرج مباشرة بحالة مرحّلة (يتجاوز فحصي
  /// التوازن والأسطر معاً فيبقى فارغاً «متوازناً» يمر من T1 كذلك).
  /// إعادة تعريف عائلتَي حواجز الدفتر والفواتير DROP+CREATE (عرف
  /// س107/v24) فتُحدَّث نصوصها على أي قاعدة قائمة — بلا جداول ولا
  /// أعمدة ولا مساس للبيانات.
  Future<void> _migrateV47(Migrator m) async {
    await createLedgerTriggers(this);
    await createInvoiceTriggers(this);
  }

  /// ترحيلة v48 — ن-36 (س324 — ج): جدول بنود التسوية البنكية المعلقة
  // (إيداع في الطريق/شيك لم يُصرف بعد) — جدول جديد خالص بلا أعمدة
  // تُمس ولا بذر بيانات: القاعدة القائمة تكسبه عند إعادة الفتح، والجديد
  // يولده onCreate بمسار createMovementDocTables ذاته — آمن التكرار
  // بIF NOT EXISTS (عرف v15+).
  Future<void> _migrateV48(Migrator m) async {
    await createBankReconPendingItemsTableTx(this);
  }

  /// ترحيلة v49 — ن-28 (م7 قبل المزامنة — س332): بوابتا القبض المعلق
  /// بمعرّفات لا أسماء. كانت بوابة التعليق تُقرأ باسم الدور «مندوب»
  /// (س104) وبوابة الاعتماد تنفي باسمي «بائع» و«مندوب» — واليوم كل
  /// دور يحمل بوابته الصريحة. الأدوار القائمة تُلحق بواباتها بعقد
  /// سلوكها القديم نفسه (الجسر الأخير بالأسماء لا حكماً بعدها):
  /// من كان يعلق (اسمه «مندوب») تلحق بوابة التعليق، ومن كان يعتمد
  /// (يمتلك السندات وليس من الأدوار البيعية) تلحق بوابة الاعتماد —
  /// والنجمة لا تُلحق بشيء (تشمل البوابات كلها) ولا البائع (لم يكن
  /// يعتمد) — والأدوار القائمة الأخرى بلا سندات لا تُلمس.
  Future<void> _migrateV49(Migrator m) async {
    final rows = await customSelect(
        'SELECT id, name, permissions FROM roles WHERE is_deleted = 0').get();
    for (final r in rows) {
      final name = ((r.data['name'] as String?) ?? '').trim();
      final stored = (r.data['permissions'] as String?) ?? '';
      if (stored == allModulesToken) continue;
      final perms = RolePermissions(stored);
      final add = <String>[];
      if (name == kSalesRepRoleName && !perms.allowsSub(kHoldReceiptsKey)) {
        add.add(kHoldReceiptsKey);
      }
      final salesSide = name == 'بائع' || name == kSalesRepRoleName;
      if (!salesSide &&
          perms.allows('vouchers') &&
          !perms.allowsSub(kApproveHeldReceiptsKey)) {
        add.add(kApproveHeldReceiptsKey);
      }
      if (add.isEmpty) continue;
      final next =
          stored.isEmpty ? add.join(',') : '$stored,${add.join(',')}';
      await customStatement(
          'UPDATE roles SET permissions = ?, updated_at = ? WHERE id = ?',
          [
            next,
            DateTime.now().millisecondsSinceEpoch,
            r.data['id'] as int,
          ]);
    }
  }

  /// س366 (الموجة المجمّعة — دفعة الأمان نقطة 1): ترحيلة الجد v50 —
  /// «من كان يرى يبقى يرى»: إلحاق بوابة حركة المادة (items.moves) بكل
  /// دور يحمل وحدة الأصناف، وبوابة كشف حساب الطرف (parties.statement)
  /// بكل دور يحمل وحدة الأطراف. بيانات لا بنية (نمط v30/v37/v49): بلا
  /// مساس بالنجمة (تشملهما بنيوياً) ولا بدور بلا الوحدة أصلاً، وبلا
  /// تكرار بشرط «لا يحملها» حارساً — فمن كان يرى الوجه قبل البوابة
  /// يبقى يراه بعدها حرفاً، والتنقيح دوراً دوراً بعدها بأمر المالك.
  Future<void> _migrateV50(Migrator m) async {
    final rows = await customSelect(
        'SELECT id, permissions FROM roles WHERE is_deleted = 0').get();
    for (final r in rows) {
      final stored = (r.data['permissions'] as String?) ?? '';
      if (stored == allModulesToken) continue;
      final perms = RolePermissions(stored);
      final add = <String>[];
      if (perms.allows('items') && !perms.allowsSub(kItemMovesKey)) {
        add.add(kItemMovesKey);
      }
      if (perms.allows('parties') &&
          !perms.allowsSub(kPartyStatementKey)) {
        add.add(kPartyStatementKey);
      }
      if (add.isEmpty) continue;
      final next =
          stored.isEmpty ? add.join(',') : '$stored,${add.join(',')}';
      await customStatement(
          'UPDATE roles SET permissions = ?, updated_at = ? WHERE id = ?',
          [
            next,
            DateTime.now().millisecondsSinceEpoch,
            r.data['id'] as int,
          ]);
    }
  }

  /// ترحيلة v51 — س404 (ب-3): حقل السلسلة `chain_uuid` بسجلي السند
  /// والتحويل — وسم تعقب حصراً (س392 (5): بعد الحفظ السلسلة وسم تعقب
  /// فقط — كل سند مستقل يُعدَّل ويُلغى وحده ولا تحرير جماعي، وكشف
  /// السلسلة للطباعة): إلحاق عمود خالص بـADD COLUMN بحرس pragma
  /// (درس v3/v44 — آمنة التكرار أي مسار وصول)، وNULL للمسار المفرد
  /// وللقديم كله فالقائم صادقاً باقٍ بلا مساس — والتسويات لم تُمس
  /// (فردية — لا طرف ثاني لها أصلاً فلا سلسلة لها).
  Future<void> _migrateV51(Migrator m) async {
    for (final table in const ['vouchers', 'box_transfers']) {
      final cols = (await customSelect(
              "SELECT name FROM pragma_table_info('$table')")
            .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      if (!cols.contains('chain_uuid')) {
        await customStatement(
            'ALTER TABLE $table ADD COLUMN chain_uuid TEXT NULL');
      }
    }
  }

  /// ترحيلة v52 — س405 (ب-4 — قوالب السندات): جدول القوالب الصغير
  /// `voucher_templates` (س392: سند نصف جاهز محفوظ باسمه — النوع
  /// والصندوق والطرف الثاني والملاحظة، والمبلغ بلا تخزين افتراضاً مع
  /// خيار صريح [قرر]): إنشاء بـCREATE TABLE IF NOT EXISTS آمنة التكرار
  /// أي مسار وصول (درس v51 — والجدول باب مستقل يخلق كله دفعة واحدة
  /// لا أعمدة تلحق، وonCreate زرعه سلفاً فالترحيلة مسار القديم حده).
  Future<void> _migrateV52(Migrator m) async {
    await createVoucherTemplateTable(this);
  }

  /// ترحيلة v53 — س408 (ج-1 — كتالوق المرحلة الأولى): عمود علم
  /// القراءة فقط على صف الدور (ALTER TABLE خالصة بADD COLUMN — لا
  /// إعادة بناء بعرف الأعمدة الجديدة) وجدول سجل الرقابة بحارسَيه
  /// الإلحاقيين — كلاهما آمن التكرار (pragma فحص العمود للدور
  /// درس v3 — والجدول باب مستخلق كله دفعة واحدة بعرف v52 حرفاً
  /// فالترحيلة مسار القديم حده فقط).
  Future<void> _migrateV53(Migrator m) async {
    final roleCols = (await customSelect(
            "SELECT name FROM pragma_table_info('roles')")
        .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!roleCols.contains('is_read_only')) {
      await customStatement(
          'ALTER TABLE roles ADD COLUMN is_read_only '
          'INTEGER NOT NULL DEFAULT 0');
    }
    await createPermissionAuditTable(this);
  }

  /// ترحيلة v54 — س409 (ج-2 — كتالوق المرحلة الثانية): جدول
  /// استثناءات المستخدم فوق الدور — باب مستخلق كله دفعة واحدة بعرف
  /// v52/v53 (CREATE IF NOT EXISTS آمنة التكرار أي مسار وصول فالترحيلة
  /// مسار القديم حده فقط) — هجرة نظيفة: لا عمود يعدل ولا صف يمس
  /// ولا دور قائم يتغير (القاعدة الفوقية حساب لحظي لا تخزين).
  Future<void> _migrateV54(Migrator m) async {
    await createUserPermissionExceptionsTable(this);
  }

  /// ترحيلة v55 — س410 (ج-3 — كتالوق المرحلة الثالثة): عمود سقف اعتماد
  /// الدور (ALTER خالصة بADD COLUMN — لا إعادة بناء) وجدولا نطاق
  /// البيانات بفهرسيهما — كله آمن التكرار (pragma فحص العمود للدور درس
  // v3 — والجدولان باب مستخلص كله دفعة واحدة بعرف v52/v54) فالترحيلة
  /// مسار القديم حده فقط.
  Future<void> _migrateV55(Migrator m) async {
    final roleCols = (await customSelect(
            "SELECT name FROM pragma_table_info('roles')")
        .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!roleCols.contains('approval_limit_minor')) {
      await customStatement(
          'ALTER TABLE roles ADD COLUMN approval_limit_minor INTEGER');
    }
    await createUserDataScopeTables(this);
  }

  /// ترحيلة v56 — س421 (ب — لقطة الصرف للعروض والأوامر): عمودان
  /// خالصان بALTER TABLE بلا إعادة بناء (نمط v55 حرفاً) — NULL بلا
  /// DEFAULT صادقة: القديم قبل الترحيلة لا لقطة له فلا تُدّعى له
  /// (فبذرة التحويل لا تعبّئ من لا لقطة له فيبقى الجلب الأحدث واليد
  /// الآدمية كما كانا) — والعمودان آمنا التكرار بفحص pragma بعرف
  /// v55/v21 (الإطار دُوّر فقاعدة القديم قد تحمل العمود بسطر سابق).
  Future<void> _migrateV56(Migrator m) async {
    final orderCols = (await customSelect(
            "SELECT name FROM pragma_table_info('orders')")
        .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!orderCols.contains('fx_rate')) {
      await customStatement(
          'ALTER TABLE orders ADD COLUMN fx_rate INTEGER NULL');
    }
    final quotationCols = (await customSelect(
            "SELECT name FROM pragma_table_info('quotations')")
        .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!quotationCols.contains('fx_rate')) {
      await customStatement(
          'ALTER TABLE quotations ADD COLUMN fx_rate INTEGER NULL');
    }
    // س421 (ب — الجذر المكتشف): الزناد المصحح للقواعد القائمة —
    // بند المسودة المعيب في زناد الانتقال كان يرفض البقاء مسودة
    // (DQ-0903) فيكسر تعديل المسودة كله خلافاً لقاعدة 2 (docs/21
    // §2) — فتتلقى القواعد القائمة الزناد المصحح بذات الترحيلة
    // (إعادة تعريف موثقة DROP قبل CREATE بعرف س107/v40).
    await createQuotationTriggers(this);
  }
  /// س439 (بأمر المالك — «الموافقة الأربعة»/بند الدولرة الأول): رِجل
  /// استقبال التحويل بين عملتين — ثلاثة أعمدة بجدول box_transfers
  /// (المبلغ المستلَم بعملة صندوق الاستقبال ولقطة صرفه ومكافئه
  /// الأساسي) — ALTER خالصة عين نمط v56: NULL خالص بلا DEFAULT،
  /// فالقديم لا رِجل له فالتحويل بعملة واحدة كما كان حرفاً، والجديد
  /// بعملتين يكتب رِجله مع فحص المحرك وفرق الصرف على 44/55.
  Future<void> _migrateV57(Migrator m) async {
    final cols = (await customSelect(
            "SELECT name FROM pragma_table_info('box_transfers')")
        .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    if (!cols.contains('to_amount_doc_minor')) {
      await customStatement(
          'ALTER TABLE box_transfers ADD COLUMN to_amount_doc_minor '
          'INTEGER NULL');
    }
    if (!cols.contains('to_fx_rate')) {
      await customStatement(
          'ALTER TABLE box_transfers ADD COLUMN to_fx_rate INTEGER NULL');
    }
    if (!cols.contains('to_amount_base_minor')) {
      await customStatement(
          'ALTER TABLE box_transfers ADD COLUMN to_amount_base_minor '
          'INTEGER NULL');
    }
  }

  /// س441 (بند الدولرة الثاني): سجل إعادة تقييم العملات جدولاً،
  /// وحاجز السالب الموسع (تعديل التقييم الداخل عين الداخل في
  /// ميزان الرصيد) يُعاد تعريفه للقواعد القائمة — عين عرف س107
  /// (DROP قبل CREATE) ودرس v56 ذاته.
  Future<void> _migrateV58(Migrator m) async {
    await createFxRevaluationTable(this);
    await customStatement('DROP TRIGGER IF EXISTS trg_cash_no_negative');
    await createVoucherTriggers(this);
  }

  /// جدول الترحيلات — خريطة الفهرس ← الترحيلة المسماة (س228/تحويل
  /// 2026-12-07): الفهرس غائب فلا خطوة — عقد سلسلة if القائمة
  /// نفسها حرفاً، وبلا فهرس مكرر قطعاً (بنية الخريطة ترفضه بنائها).
  Map<int, Future<void> Function(Migrator)> get _migrationSteps => {
        2: _migrateV2,
        3: _migrateV3,
        4: _migrateV4,
        5: _migrateV5,
        6: _migrateV6,
        7: _migrateV7,
        8: _migrateV8,
        9: _migrateV9,
        10: _migrateV10,
        11: _migrateV11,
        12: _migrateV12,
        13: _migrateV13,
        14: _migrateV14,
        15: _migrateV15,
        16: _migrateV16,
        17: _migrateV17,
        18: _migrateV18,
        19: _migrateV19,
        20: _migrateV20,
        21: _migrateV21,
        22: _migrateV22,
        23: _migrateV23,
        24: _migrateV24,
        25: _migrateV25,
        26: _migrateV26,
        27: _migrateV27,
        28: _migrateV28,
        29: _migrateV29,
        30: _migrateV30,
        31: _migrateV31,
        32: _migrateV32,
        33: _migrateV33,
        34: _migrateV34,
        35: _migrateV35,
        36: _migrateV36,
        37: _migrateV37,
        38: _migrateV38,
        39: _migrateV39,
        40: _migrateV40,
        41: _migrateV41,
        42: _migrateV42,
        43: _migrateV43,
        44: _migrateV44,
        45: _migrateV45,
        46: _migrateV46,
        47: _migrateV47,
        48: _migrateV48,
        49: _migrateV49,
        50: _migrateV50,
        51: _migrateV51,
        52: _migrateV52,
        53: _migrateV53,
        54: _migrateV54, // س409 (ج-2): جدول استثناءات المستخدم فوق الدور
        55: _migrateV55, // س410 (ج-3): سقف الاعتماد وجدولا نطاق البيانات
        56: _migrateV56, // س421 (ب): لقطة الصرف للعروض والأوامر
        57: _migrateV57, // س439: رِجل استقبال التحويل بين عملتين
        58: _migrateV58, // س441: سجل إعادة التقييم وحاجز الرصيد الموسع
      };

  /// F-015: `device_id` يتولد مرة واحدة ويعود ثابتاً في كل الاستدعاءات
  /// وبعد الترقيات — يعيش في القاعدة (بقاء تام فوق نفس القاعدة، DoD).

  /// س107 (أساس الأخطاء): تسجيل خطأ بالسجل التشخيصي — أقصى جهد لا
  /// حاجز: فشل التسجيل ذاته (قاعدة مقفلة/قرص ممتلئ) لا يفشل التدفق
  /// الذي استدعاه أبداً، فالتسجيل خدمة التشخيص لا شرط العمل.
  /// الرمز DQ-xxxx من سلطة الترقيم بالمجال (error_codes.dart) عبر
  /// خرائط التحقق، والرسالة نص الاستثناء الحقيقي كما ظهر.
  /// p3 (س146): الرسالة والسياق يُختمان قبل الكتابة (AES-256-GCM
  /// لكل سجل) — فسجل الأخطاء نص صريحَه النصُ الأخطر (سياق التشغيل
  /// وقد يحمل بيانات مالية)، والرمز DQ-xxxx يبقى خاماً للفهرسة
  /// والعرض بلا فك.
  Future<void> logError({
    required String code,
    required String message,
    String? context,
  }) async {
    try {
      await customStatement(
        'INSERT INTO error_log (code, message, context, created_at) '
        'VALUES (?, ?, ?, ?)',
        [
          code,
          await sealLogText(message),
          context == null ? null : await sealLogText(context),
          DateTime.now().millisecondsSinceEpoch,
        ],
      );
    } catch (_) {
      // أقصى جهد — لا حاجز (تعاقد الدالة الموثق أعلاه).
    }
  }

  /// س107: آخر سجلات الأخطاء — الأحدث أولاً (فهرس created_at DESC).
  /// صفوف خاماً (code/message/context/created_at/id) لشاشة التشخيص.
  /// p3: الرسالة والسياق يُفكّان للعرض — والخام بلا بادئة يمر كما
  /// هو (توافق سجلات ما قبل الإحكام)، والعابث يكسر وسم GCM فالصف
  /// يُعرض برسالة DQ-1108 بدل نصه — فالفاسد كالغائب (D-169) لا
  /// فساد صامت ولا انهيار شاشة.
  Future<List<Map<String, Object?>>> recentErrors({int limit = 50}) async {
    final rows = await customSelect(
      'SELECT id, code, message, context, created_at FROM error_log '
      'ORDER BY id DESC LIMIT ?',
      variables: [Variable.withInt(limit)],
    ).get();
    return [
      for (final r in rows)
        {
          ...r.data,
          'message': await _openLogTextOrIntegrity(r.data['message'] as String),
          'context': r.data['context'] == null
              ? null
              : await _openLogTextOrIntegrity(r.data['context'] as String),
        },
    ];
  }

  /// p3: فك نص سجل للعرض — التلف يعرض برسالة DQ-1108 لا استثناء.
  Future<String> _openLogTextOrIntegrity(String text) async {
    try {
      return await openLogText(text);
    } on LogCipherIntegrityException {
      return 'سجل مشفر تالف أو مُعبث به (DQ-1108)';
    }
  }

  /// س107: عدد سجلات الأخطاء الحالي — بطاقة شاشة التشخيص.
  Future<int> errorLogCount() async {
    final rows =
        await customSelect('SELECT COUNT(*) AS c FROM error_log').get();
    return (rows.first.data['c'] as int? ?? 0);
  }

  /// F-014: هل التهيئة منتهية؟ (وُجد مستخدم على الأقل)
  Future<bool> hasAnyUser() async {
    final rows = await select(appUsers).get();
    return rows.isNotEmpty;
  }

  /// س-01: إنشاء المستخدم الأول بدور «مدير» — يزرع الدور إن لم يوجد
  /// ويعيد استخدامه إن وُجد (لا تكرار أدوار)، ويتولد device_id مع التهيئة
  /// حرفاً من «عند التنفيذ» (F-015) حتى لو لم يقرأه أحد بعدها.
  Future<int> createManager(
      {required String name,
      required String login,
      required String passwordHash}) async {
    await deviceId();
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = await (select(roles)
          ..where((t) => t.name.equals('مدير')))
        .getSingleOrNull();
    final roleId = existing != null
        ? existing.id
        : await into(roles).insert(
            RolesCompanion.insert(
              name: 'مدير',
              uuid: const Uuid().v4(),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    return into(appUsers).insert(
      AppUsersCompanion.insert(
        name: name,
        login: login,
        passwordHash: passwordHash,
        roleId: roleId,
        isActive: true,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  /// س211 (D-216 — الضابط الخامس «أقل امتياز عند الولادة»): إنشاء
  /// مستخدم جديد بيد صاحب بوابة «users.create» — الوليد أعري بنيوياً:
  /// دور «مستخدم» (kBareUserRoleName) القائم بلا أي وحدة فالسقف الإذني
  /// صفر لا بالثقة، والراية must_change_password مرفوعة فتُلزَم بتغيير
  /// كلمته عند أول جلسة، وتعيين أدواره لاحقاً بباب «الصلاحيات» القائم
  /// بحدوده — فلا تصعيد بالإنشاء أصلاً. دور الولادة يُضمن هنا فاحص
  /// الفراغ بالاسم (نمط createManager/ensureDefaultRoles — آمن التكرار
  /// أي مسار وصول)، وتفرد الدخول قيد قاعدة البيانات ذاته (UNIQUE)
  /// فيُرفض التكرار استثناءً تلتقطه الواجهة. والحدث بنظام الأحداث
  /// (عرف p3) بهوية الفاعل من الجلسة وحمولة الوليد.
  Future<int> createUser({
    required String name,
    required String login,
    required String passwordHash,
  }) async {
    // ن-28 (م7/س332): حرس محركي — بوابة users.create بدور الجلسة.
    await requireSessionSubGate(kCreateUsersKey, 'إنشاء مستخدم جديد');
    final now = DateTime.now().millisecondsSinceEpoch;
    final bare = await (select(roles)
          ..where((t) => t.name.equals(kBareUserRoleName)))
        .getSingleOrNull();
    final roleId = bare != null
        ? bare.id
        : await into(roles).insert(
            RolesCompanion.insert(
              name: kBareUserRoleName,
              permissions: const Value(''),
              uuid: const Uuid().v4(),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    final id = await into(appUsers).insert(
      AppUsersCompanion.insert(
        name: name,
        login: login,
        passwordHash: passwordHash,
        roleId: roleId,
        isActive: true,
        mustChangePassword: const Value(true),
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await recordSystemEvent(
      'user_created',
      userId: await currentUserId(),
      payload: <String, Object?>{
        'new_user_id': id,
        'login': login,
        'role': kBareUserRoleName,
      },
    );
    return id;
  }

  /// س408 (ج-1): النص المشترك للمستخدم المطلوب غيابه — ثابت واحد
  /// لاستعمالين (تعطيل/تفعيل س211 وإعادة تعيين الكلمة س408) فلا
  /// تتكرر الحرفية بتعداد حارس عربية المحرك (س369: لا نمو).
  static const String _userTargetMissingText =
      'المستخدم المطلوب غير موجود';

  /// س211 (D-216): التعطيل والتفعيل بطي is_active حصراً — لا حذف
  /// فيزيائي (عرف س-33) وأرشفةُ المستخدم تعقب أثريه القيدي. الحمايات
  /// الثلاثة المعتمدة: الجلسة الحالية لا تُعطَّل بيدها (التبديل هو
  /// الخروج المعتمد)، وآخر مستخدم نشط لا يُعطَّل فلا إقفال خارجي للبرنامج
  /// كله، ومستخدمُ دورٍ كامل الوحدات لا يُمس بيدٍ غير كاملة الوحدات
  /// (سقف التصعيد) — والحدث بنظام الأحداث بهوية الفاعل وحالته الهدف.
  Future<void> setUserActive(int userId, bool active) async {
    // ن-28 (م7/س332): حرس محركي — بوابة users.deactivate بدور الجلسة.
    await requireSessionSubGate(kDeactivateUsersKey, 'تعطيل مستخدم وفعّله');
    final target = await (select(appUsers)
          ..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    if (target == null) {
      throw StateError(_userTargetMissingText);
    }
    if (!active) {
      if (userId == await currentUserId()) {
        throw StateError('لا تعطيل للجلسة الحالية — بدّل المستخدم أولاً');
      }
      final actives = await (select(appUsers)
            ..where((t) =>
                t.isActive.equals(true) & t.isDeleted.equals(false)))
          .get();
      if (actives.length <= 1 && actives.any((u) => u.id == userId)) {
        throw StateError('آخر مستخدم نشط لا يُعطّل');
      }
      final targetRole = await roleOf(target);
      if (targetRole != null &&
          RolePermissions(targetRole.permissions).isAll) {
        final actor = await currentUser();
        final actorRole = actor == null ? null : await roleOf(actor);
        if (actorRole == null ||
            !RolePermissions(actorRole.permissions).isAll) {
          throw StateError('تعطيل مستخدم بكامل الوحدات بيدٍ غير كاملة '
              'الوحدات مرفوض');
        }
      }
    }
    await (update(appUsers)..where((t) => t.id.equals(userId))).write(
      AppUsersCompanion(
        isActive: Value(active),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    final actor = await currentUser();
    await recordSystemEvent(
      'user_active_toggled',
      userId: actor?.id,
      payload: <String, Object?>{'target': userId, 'active': active},
    );
  }

  /// س211 (D-216 — الضابط الثالث تكملة): تغيير الكلمة الذاتي — التحقق
  /// بالكلمة الحالية حصراً (لا جلسة بلا تحقق D-100) وفنجانُ الراية
  /// must_change_password عند النجاح حصراً فلا إلزام يتيمة، والهاش
  /// الجديد بالصيغة الذاتية الوصف (UI يصوغه بPasswordHasher بنمط
  /// first_run) والحدث بنظام الأحداث.
  Future<void> changeOwnPassword({
    required int userId,
    required String currentPassword,
    required String newPasswordHash,
  }) async {
    final user = await (select(appUsers)
          ..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    if (user == null || !user.isActive) {
      throw StateError('المستخدم غير موجود أو معطل');
    }
    // س219: التحقق بعزل الخلفية — 600,000 تكراراً بنوى دارت الخالصة
    // كانت تجمّد خيط الواجهة كاملاً مهما كانت الشاشة (القياس الحي
    // b73: 4.69 ثانية على الجهاز المنخفض)، والعقد الإرسالي س218
    // بالمدار ذاته: الإغلاق قيم بسيطة قابلة للإرسال حصراً.
    if (!await PasswordHasher.verifyStoredInBackground(
        user.passwordHash, currentPassword)) {
      throw StateError('كلمة المرور الحالية غير صحيحة');
    }
    await (update(appUsers)..where((t) => t.id.equals(userId))).write(
      AppUsersCompanion(
        passwordHash: Value(newPasswordHash),
        mustChangePassword: const Value(false),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    await recordSystemEvent('user_password_changed', userId: user.id);
  }

  /// س408 (ج-1 — كتالوق §5/§11-8: «إعادة تعيين كلمة المرور بيد
  /// المدير» — سلوك فقط بلا ترحيلة): المدير يضبط كلمة مؤقتة لمستخدم
  /// نسي كلمته (الحساب المعطّل بنسيانها كان عطلاً بلا سبيل — والشيفرة
  /// القائمة كانت تضبط الكلمة عند الإنشاء حصراً) — فتُكتب الجديدة
  /// بصيغتها المصوغة بالواجهة (PasswordHasher بنمط first_run) وترفع
  /// راية «إلزام التغيير عند أول دخول» (س211) فلا تبقى كلمة المدير
  /// كلمة العمل — والحدث بنظام الأحداث (لا سجل الرقابة — س4: المرحلة
  /// الأولى له «تغييرات الصلاحيات حصراً» فإعادة التعيين ليس منها).
  /// الباب وحدة المستخدمين بدور الجلسة (المدير الافتراضي حاملها —
  /// «زر بيد المدير بشاشة المستخدمين»).
  Future<void> resetUserPassword({
    required int userId,
    required String newPasswordHash,
  }) async {
    // ن-28 (م7/س332): حرس محركي — وحدة المستخدمين بدور الجلسة
    // (تسمية الفعل من خريطة المجال — لا لسان جديد محركياً عرف س369).
    await requireSessionModule('users', moduleLabels['users']!);
    final target = await (select(appUsers)
          ..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    if (target == null) {
      throw StateError(_userTargetMissingText);
    }
    await (update(appUsers)..where((t) => t.id.equals(userId))).write(
      AppUsersCompanion(
        passwordHash: Value(newPasswordHash),
        mustChangePassword: const Value(true),
        failedLoginAttempts: const Value(0),
        lockedUntil: const Value(0),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    final actor = await currentUser();
    await recordSystemEvent(
      'user_password_reset',
      userId: actor?.id,
      payload: <String, Object?>{'target_user_id': userId},
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // س212 (دفعة 2 من خطة الجلسة والمستخدمين — D-215/U-005): آلة
  // الحالتين وبوابة الجهاز — الراية المحفوظة في app_meta.
  // ═══════════════════════════════════════════════════════════════

  /// راية حالة الجلسة بمفتاح app_meta — الحالتان المعتمدتان لا ثلاثة:
  /// الغائب «نشط داخل الجلسة» (توافق تثبيتات س211 السابقة بلا راية
  /// فلا إقلاع مقفلاً بعد الترقية)، والمكتوبة '1' «مقفلة خارج الجلسة»
  /// فالإقلاع يعرض بوابة الجهاز لا الرئيسية. الراية بالقاعدة نفسها
  /// فلا ثقب عودة مفتوحة بعد موت العملية — إعادة التشغيل تجدها مقفلة
  /// بعرف ق-ن1-أ (نمط مفتاح بوابة الاستعادة restore.gate).
  static const String sessionLockedMetaKey = 'session_locked';

  /// الحالة الحالية للجلسة — true: مقفلة خارج الجلسة (بوابة الجهاز
  /// هي الوجه)، false: نشطة داخل الجلسة (الرئيسية كما كانت).
  Future<bool> sessionLocked() async =>
      (await metaValueOf(sessionLockedMetaKey)) == '1';

  /// مصدر القفل في حمل الحدث — يدويًا بزر الشارة («manual»)، أو
  /// خمولاً بعد انقضاء مدة D-217 («idle»)، أو قفلًا فوريًا عند
  /// مغادرة التطبيق («app_left»)، أو عند الإقلاع البارد («boot» —
  /// س240/D-244 بأمر المالك «كل إقلاع بارد يمر عبر شاشة الدخول»:
  /// الراية الغائبة عند الإقلاع مع مستخدمين معناها أن العملية
  /// السابقة ماتت وجلستها حية — ثقب الموت الشاذ — فتقفلها بوابة
  /// الافتتاح قبل أي كشف وجه): تتبّع تدقيق يفرّق فعل صاحب الجلسة
  /// عن فعلَي الحارس الآلي والافتتاح.
  static const List<String> sessionLockVias = ['manual', 'idle', 'app_left', 'boot'];

  /// الفعل الأول «القفل» — الانتقال نشطة→مقفلة بفتح سريع لنفس
  /// المستخدم: الراية تُكتب أولاً (فأي موت للعملية بعد هنا يفتح
  /// بوابة الجهاز لا الرئيسية) والمستخدم الحالي يبقى مستأنفاً فبلاطته
  /// بالبوابة مختارة بلسان الفتح السريع، والحدث بهوية الفاعل. القفل
  /// وجهة الفعلَين «القفل» و«التبديل» معاً (D-215: التبديل قفلٌ ثم
  /// بلاطة أخرى تُختار بالبوابة ذاتها).
  Future<void> lockSession({String via = 'manual'}) async {
    final actor = await currentUser();
    await upsertMetaValue(sessionLockedMetaKey, '1');
    await recordSystemEvent(
      'session_locked',
      userId: actor?.id,
      payload: <String, Object?>{'resumable_user_id': actor?.id, 'via': via},
    );
  }

  /// الفعل الثالث «الخروج» — قفل بلا مستخدم مستأنف: الراية تُكتب
  /// أولاً ثم يُمسى المستخدم الحالي فبوابة الجهاز بلا بلاطة فتح
  /// سريع ولا جلسة مستأنفة، والحدث بهوية الفاعل المنصرف.
  Future<void> logoutSession() async {
    final actor = await currentUser();
    await upsertMetaValue(sessionLockedMetaKey, '1');
    await setCurrentUserId(null);
    await recordSystemEvent('session_logged_out', userId: actor?.id);
  }

  /// الانتقال مقفلة→نشطة نصفه الأول: التحقق بكلمة البلاطة المختارة
  /// حصراً (لا جلسة بلا تحقق D-100) وتعيين صاحب الجلسة القادم.
  /// المعطل والكلمة الخاطئة يُرفضان بعقد verifyUserPassword ذاته.
  /// **والراية باقية مقفلة** فلا ثقب عودة إن ماتت العملية قبل اكتمال
  /// إلزام تغيير الكلمة لصاحب الراية (must_change_password) —
  /// الواجهة تُكمل الانتقال بopenSession بعد الحوار الإلزامي حصراً
  /// (ولمَن لا راية عليه فوراً) فيُعاد عند أي موت للبوابة لا لرئيسية.
  Future<AppUser> resumeSession({
    required int userId,
    required String password,
  }) async {
    // س227 — الفحص قبل التحقق (قفل المحاولات المتدرج): المستخدم
    // المقفل يفشل فوراً بموازنة توقيت (س219) فلا قناة توقيتية تكشف
    // حالة القفل قبل كلفة التحقق.
    final lock = await loginLockoutRemaining(userId);
    if (lock != null) {
      await PasswordHasher.equalizingWorkInBackground(
          iterations: passwordUpgradeIterations);
      throw StateError(
          'الدخول مقفل مؤقتاً بعد محاولات فاشلة — أعد المحاولة بعد '
          '${loginLockoutMinutesText(lock)}');
    }
    final user = await verifyUserPassword(userId, password);
    if (user == null) {
      await bumpFailedLoginAttempts(userId);
      throw StateError('كلمة المرور غير صحيحة أو المستخدم معطل');
    }
    await resetFailedLoginAttempts(user.id);
    await setCurrentUserId(user.id);
    await recordSystemEvent(
      'session_resumed',
      userId: user.id,
      payload: <String, Object?>{'via': 'device_gate'},
    );
    return user;
  }

  /// س216 (بند الدخول اليدوي بأمر المالك «قائمة أسماء المستخدمين التي
  /// لا زالت موجودة» ثانياً): الانتقال مقفلة→نشطة بمن يدخل اسمَ دخوله
  /// بنفسه حصراً — لا تعداد أسماء على البوابة عرف تطبيقات المصادقة
  /// الكبيرة (OWASP: لا معرفة حساباتٍ من شاشة الدخول). البحث بlogin
  /// (العمود فريد بالمخطط) مطابقةً غير حساسة لحالة اللاتينية، وكل
  /// الفشل (اسم مجهول/معطل/كلمة خاطئة) يُرمى برسالة واحدة عامة
  /// «بيانات الدخول غير صحيحة» حصراً فلا تمييز معلوماتي يغري تجريب
  /// الأسماء — والتفصيل الحقيقي في سجل الأخطاء المحلي بيد صاحب الجهاز
  /// (الواجهة تعرض العامة لا الاستثناء الخام بنمط dqTag السابق).
  /// النجاح بعقد resumeSession ذاته: تعيين صاحب الجلسة وحدث
  /// session_resumed والراية باقية مقفلة حتى openSession حصراً.
  Future<AppUser> resumeSessionByLogin({
    required String login,
    required String password,
  }) async {
    const generic = 'بيانات الدخول غير صحيحة';
    final user = await (select(appUsers)
          ..where((t) => t.login.lower().equals(login.trim().toLowerCase())))
        .getSingleOrNull();
    // س227 — الفحص قبل التحقق (قفل المحاولات المتدرج بموازنة توقيت
    // س219): القفل الوحيد الذي يخرق الرسالة الموحدة س216 — فهو لا
    // يكشف وجود حسابٍ غيبه المجهول بل حالة حسابٍ عرفه صاحبه دخولاً
    // ويحتاج إخبار مدته المتنقية، وهذا قرار المالك الموثق.
    if (user == null) {
      // س219 — موازنة التوقيت: الفشل بلا حساب كان يُرد بالملي ثانية
      // بينما كلمة خاطئة بحساب قائم بثوانٍ (600,000 تكراراً) فالرسالة
      // الموحدة س216 كانت تُكسر بالساعة — قناة تعداد توقيتية رغم النص
      // الموحد. عمل الموازنة بكلفة تكرارات الجيل الحالي قبل الرمي
      // يجعل الفشلين بكلفة واحدة فلا تمييز توقيتي يغري تجريب الأسماء
      // (الحكم الصادق: سجلات الإرث غير المرقّى أسرع حلم موثق يُرقّى
      // آلياً عند أول دخول ناجح بعقد verifyUserPassword).
      await PasswordHasher.equalizingWorkInBackground(
          iterations: passwordUpgradeIterations);
      throw StateError(generic);
    }
    // س227 — الفحص قبل التحقق (قفل المحاولات المتدرج بموازنة توقيت
    // س219): القفل الوحيد الذي يخرق الرسالة الموحدة س216 — فهو لا
    // يكشف وجود حسابٍ غيبه المجهول بل حالة حسابٍ عرفه صاحبه دخولاً
    // ويحتاج إخبار مدته المتنقية، وهذا قرار المالك الموثق.
    final lock = await loginLockoutRemaining(user.id);
    if (lock != null) {
      await PasswordHasher.equalizingWorkInBackground(
          iterations: passwordUpgradeIterations);
      throw StateError(
          'الدخول مقفل مؤقتاً بعد محاولات فاشلة — أعد المحاولة بعد '
          '${loginLockoutMinutesText(lock)}');
    }
    final verified = await verifyUserPassword(user.id, password);
    if (verified == null) {
      // س227 — الفشل يرفع عداد القفل المتدرج (المجهول أعلاه بلا
      // عداد فلا قفل بحساب وهمي) والرسالة الموحدة س216 باقية حرفاً.
      await bumpFailedLoginAttempts(user.id);
      throw StateError(generic);
    }
    await resetFailedLoginAttempts(verified.id);
    await setCurrentUserId(verified.id);
    await recordSystemEvent(
      'session_resumed',
      userId: verified.id,
      payload: <String, Object?>{'via': 'device_gate'},
    );
    return verified;
  }

  /// الانتقال مقفلة→نشطة نصفه الثاني — إزالة الراية بعد اكتمال شروط
  /// بدء الجلسة (والحوار الإلزامي لصاحب الراية قبله حصراً بعقد
  /// D-216 الضابط الثالث) فتعود الرئيسية بصاحبها الجديد.
  Future<void> openSession() async {
    await (delete(appMeta)
          ..where((t) => t.key.equals(sessionLockedMetaKey)))
        .go();
  }

  // ═════════════════════════════════════════════════════════════
  // س213 (دفعة 3 من خطة الجلسة والمستخدمين — D-217): الخمول إعداد
  // جهاز في قسم «البيانات والأمان» والبيومتري للفتح السريع للمعلق
  // فقط — إعداد وفتح بلا ترحيلة (v34 الباقية) بعرف س212.
  // ═════════════════════════════════════════════════════════════

  /// مدة الخمول قبل القفل الآلي — مفتاح app_meta (إعداد جهاز لا
  /// ترحيلة: القاعدة نفسها تحمله فلا ينجو بموت العملية بنمط الراية).
  /// المستويات المغلقة الموثقة بD-217 حصراً فلا حقل حر ولا «أبداً»
  /// (حدّا F-147 السابقان انتقلا بعقد D-217 الأحدث — الحد الصادق
  /// موثق بسجل العمل)، والافتراض 10 دقائق حسمُ F-147 الموثق.
  static const String sessionIdleMinutesMetaKey = 'session_idle_minutes';
  static const List<int> sessionIdleMinuteChoices = [1, 5, 10, 15, 30];
  static const int sessionIdleMinutesDefault = 10;

  /// مدة الخمول النافذة — الغائب أو الفاسد يعود الافتراض 10 (نمط
  /// القراءات المحمية الموثقة: الفاسد يعيد الافتراضي لا يكسر).
  Future<int> sessionIdleMinutes() async {
    final raw = await metaValueOf(sessionIdleMinutesMetaKey);
    final parsed = raw == null ? null : int.tryParse(raw);
    if (parsed == null ||
        !sessionIdleMinuteChoices.contains(parsed)) {
      return sessionIdleMinutesDefault;
    }
    return parsed;
  }

  /// كتابة المدة — المستويات المغلقة حصراً فلا قيمة يخترعها
  /// منوّب، والرفض برسالة عربية بعرف الحمايات الموثقة.
  Future<void> setSessionIdleMinutes(int minutes) async {
    if (!sessionIdleMinuteChoices.contains(minutes)) {
      throw StateError(
          'مدة الخمول من المستويات المعتمدة حصراً — 1 أو 5 أو 10 أو 15 أو 30 دقيقة');
    }
    await upsertMetaValue(
        sessionIdleMinutesMetaKey, minutes.toString());
  }

  // ═════════════════════════════════════════════════════════
  // س227 (المرحلة صفر د3 من خارطة طريق التقرير الاستشاري — بأمر
  // المالك «ابدأ التنفيذ» وباستثناء صريح لحد أدنى لكلمة المرور):
  // قفل محاولات الدخول المتدرج بالقاعدة — الحال على صف المستخدم
  // (app_users) فتنجو بموت العملية بعقد آلة الحالتين (س212)،
  // والمستويات مغلقة بنمط مستويات الخمول (D-217)، والفحص قبل
  // التحقق من الكلمة بموازنة توقيت (س219) فلا قناة تعداد
  // توقيتية تكشف حالة القفل، وverifyUserPassword نفسه بلا مساس
  // فبوابة الاستعادة (تستدعيه) لا يقفلها عدّاد الدخول.
  // ═════════════════════════════════════════════════════════

  /// عتبة القفل ودرجاته المغلقة — كل خمس محاولات فاشلة عتبة تقفل
  /// بمدة مستواها من القائمة، وكل عتبة تالية ترفع المدة درجة حتى
  /// سقف 30 دقيقة (متدرج لا نهائي التكرار).
  static const int loginLockoutMaxAttempts = 5;
  static const List<int> loginLockoutMinuteSteps = [1, 5, 15, 30];

  /// المدة المتبقية للقفل — صفر يعني غير مقفل، والمستخدم المجهول
  /// يعود صفراً فلا قفل لمجهول (الرسالة العامة س216 تحرسه).
  Future<Duration?> loginLockoutRemaining(int userId) async {
    final user = await (select(appUsers)
          ..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    if (user == null) return null;
    final remainingMs =
        user.lockedUntil - DateTime.now().millisecondsSinceEpoch;
    if (remainingMs <= 0) return null;
    return Duration(milliseconds: remainingMs);
  }

  /// محاولة فاشلة — يزيد العداد ويقفل عند العتبات بمستواها المتدرج
  /// ويسجل حدث التدقيق (login_lockout) بحمولة العدد والمدة — سجل
  /// الأحداث ملحق فقط فالعداد على صف المستخدم حصراً.
  Future<void> bumpFailedLoginAttempts(int userId) async {
    final user = await (select(appUsers)
          ..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    if (user == null) return;
    final attempts = user.failedLoginAttempts + 1;
    var lockedUntil = user.lockedUntil;
    final level = attempts ~/ loginLockoutMaxAttempts;
    if (attempts % loginLockoutMaxAttempts == 0 && level >= 1) {
      final step = level - 1 < loginLockoutMinuteSteps.length
          ? level - 1
          : loginLockoutMinuteSteps.length - 1;
      final lockedMinutes = loginLockoutMinuteSteps[step];
      lockedUntil = DateTime.now().millisecondsSinceEpoch +
          lockedMinutes * 60 * 1000;
      await recordSystemEvent(
        'login_lockout',
        userId: userId,
        payload: <String, Object?>{
          'attempts': attempts,
          'minutes': lockedMinutes,
        },
      );
    }
    await (update(appUsers)..where((t) => t.id.equals(userId))).write(
        AppUsersCompanion(
      failedLoginAttempts: Value(attempts),
      lockedUntil: Value(lockedUntil),
    ));
  }

  /// نجاح الدخول — يصفّر العداد والقفل معاً فلا قفل يتيم بعد نجاح.
  Future<void> resetFailedLoginAttempts(int userId) async {
    await (update(appUsers)..where((t) => t.id.equals(userId))).write(
        const AppUsersCompanion(
      failedLoginAttempts: Value(0),
      lockedUntil: Value(0),
    ));
  }

  /// صيغة الدقائق لرسالة القفل — عربية سليمة الجمع بتقريب صاعد.
  static String loginLockoutMinutesText(Duration remaining) {
    final minutes = (remaining.inSeconds / 60).ceil();
    if (minutes <= 1) return 'دقيقة واحدة';
    if (minutes == 2) return 'دقيقتين';
    if (minutes <= 10) return '$minutes دقائق';
    return '$minutes دقيقة';
  }

  /// نصف الاستئناف الأول بالبصمة — **للمعلق حصراً** (س213): التحقق
  /// البيومتري على الجهاز يُثبت أنّ صاحب الجلسة المعلقة هو نفسه،
  /// فالتخزين يُحصّن البوابة الأربعة: المستخدم موجوداً ونشطاً
  /// (المعطل ليس مهيأً على الجهاز عرف U-005)، والمطلوب هو المستأنف
  /// ذاته فلا بصة تفتح جلسة غيره ولا تُبدّل مستخدماً (D-215:
  /// التبديل بلاطته بكلمته حصراً)، وصاحب راية الإلزام لا يدخل
  /// بها (حواره الإلزامي يحتاج كلمة متحققة — راجع الحد الصادق
  /// بسجل العمل)، وتعيين صاحب الجلسة والراية باقية مقفلة
  /// بنفس عقد resumeSession فلا ثقب عودة بكل خطوة، والحدث بهوية
  /// الفاعل وحمله يفرّق مسار البصمة عن الكلمة.
  Future<AppUser> resumeSessionBiometric({required int userId}) async {
    final resumableId = await currentUserId();
    if (resumableId == null || resumableId != userId) {
      throw StateError(
          'الفتح بالبصمة لصاحب الجلسة المعلقة حصراً — أدخل كلمة المرور');
    }
    final user = await (select(appUsers)
          ..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    if (user == null || user.isDeleted || !user.isActive) {
      throw StateError('المستخدم معطل أو غير مهيأ على هذا الجهاز');
    }
    if (user.mustChangePassword) {
      throw StateError(
          'صاحب الإلزام يدخل بتحقق الكلمة حصراً');
    }
    await setCurrentUserId(user.id);
    await recordSystemEvent(
      'session_resumed',
      userId: user.id,
      payload: <String, Object?>{'via': 'device_gate_biometric'},
    );
    return user;
  }

  /// بذر الأدوار النمطية بأذوناتها الافتراضية (F-080، D-100 معروض؛
  /// والدور الخامس «مندوب» س101 بكلمة المالك) — فاحص الفراغ بالاسم فآمن
  /// التكرار أي كان مسار الوصول (onCreate أو ترحيلة 9→10 أو قبل الفتح
  /// ensureDefaultRoles)، والأدوار القائمة لا تُمسّ أبداً.
  Future<void> _seedDefaultRoles() => ensureDefaultRoles();

  /// الضمان العلني للأدوار النمطية — بذر صفوف بيان لا مخطط: يُستدعى قبل
  /// كل فتح قاعدة (beforeOpen س101) فكل دور نمطي جديد في
  /// defaultRolesPermissions يُزرع أول فتح لأي قاعدة قائمة بلا ترحيلة،
  /// والأدوار القائمة بأذوناتها كما عدّلها المالك لا تُمسّ.
  Future<void> ensureDefaultRoles() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final entry in defaultRolesPermissions.entries) {
      final existing = await (select(roles)
            ..where((t) => t.name.equals(entry.key)))
          .getSingleOrNull();
      if (existing != null) continue;
      await into(roles).insert(
        RolesCompanion.insert(
          name: entry.key,
          permissions: Value(entry.value),
          uuid: const Uuid().v4(),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    }
  }

  /// ضمان الحساب الوسيط «تحصيلات في الطريق» (س104) — بذرُ بيانٍ لا مخطط
  /// بعرف ensureDefaultRoles: فاحصُ الفراغ بالكود (`transitAccountCode`
  /// — الكود هو العقد) آمنُ التكرار أي كان مسار الوصول (بذرة الدليل
  /// الجديدة تضمه وbeforeOpen يضمنه لقواعد v23 القائمة)، والقائم بالكود
  /// ذاته لا يُمسُّ ولو غيّر المالك اسمَه (عرف الأدوار القائمة).
  Future<void> ensureTransitAccount() async {
    final existing = await (select(accounts)
          ..where((t) => t.code.equals(transitAccountCode)))
        .getSingleOrNull();
    if (existing != null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    // الأب 11 «الأصول المتداولة» من بذرة الدليل حصراً — وغيابه حالة
    // دليل مقصوص يُرفض صادقاً لا يُخترع أب.
    final parent = await (select(accounts)
          ..where((t) => t.code.equals('11')))
        .getSingleOrNull();
    if (parent == null) {
      throw StateError(
          'لا يمكن بذر «تحصيلات في الطريق»: حساب الأب 11 (الأصول المتداولة) غائب');
    }
    await into(accounts).insert(
      AccountsCompanion.insert(
        code: transitAccountCode,
        name: 'تحصيلات في الطريق (عهدة المندوبين)',
        type: AccountType.asset.name,
        normalSide: NormalSide.debit.name,
        parentId: Value(parent.id),
        isLeaf: true,
        isActive: true,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  /// المستخدم الحالي (F-080/D-100 معروض) — يُخزَّن في app_meta ويبقى
  /// بين الجلسات، والواجهة تفاضله صاحب الرئيسية (فرض الصلاحيات عليه).
  /// الفراغ مشروع: قبل أول تبديل تقع الواجهة على أول مستخدم نشط.
  static const String currentUserMetaKey = 'current_user_id';

  Future<void> setCurrentUserId(int? userId) async {
    if (userId == null) {
      await (delete(appMeta)..where((t) => t.key.equals(currentUserMetaKey)))
          .go();
      return;
    }
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(currentUserMetaKey)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)..where((t) => t.key.equals(currentUserMetaKey)))
          .write(AppMetaCompanion(value: Value('$userId')));
    } else {
      await into(appMeta).insert(AppMetaCompanion.insert(
        key: currentUserMetaKey,
        value: '$userId',
      ));
    }
  }

  Future<int?> currentUserId() async {
    final row = await (select(appMeta)
          ..where((t) => t.key.equals(currentUserMetaKey)))
        .getSingleOrNull();
    return row == null ? null : int.tryParse(row.value);
  }

  // ═══ ن-28 (م7 قبل المزامنة — س332): الحرس المحركي بهوية الجلسة ═══
  // إنفاذ الصلاحيات كان واجهياً حصراً — وهذا مقبول بالجهاز الواحد
  // (من يمسك الجهاز يملك القاعدة أصلاً) لكنه يصير ثغرة مع أول تزامن
  // متعدد الأجهزة (عرف F-136) — فالبوابات الحساسة صارت حرساً محركياً
  // يستقبل هوية الجلسة: من يسجل الدخول يُفحص دوره ووحداته وبواباته
  // قبل تنفيذ الفعل بالقاعدة ذاتها لا بالواجهة وحدها. وبلا جلسة
  // (الإقلاع الأول والاستعادة التأسيسية والاختبارات) يمر الحرس —
  // الجهاز الواحد بيد من يمسكه، والحرس لجلسات المستخدمين حصراً.

  /// س386 (الدفعة الآلية للصلاحيات 3/4 — SS-1): مستخدم الجلسة المخزنة
  /// حصراً — لا ارتداد «أول مستخدم نشط» (ذلك ارتداد عرضٍ للجهاز
  /// الواحد بعرف F-080 يبقى للرئيسية وحدها): من لم يسجّل الدخول لا
  /// جلسة له، فلا تُحمّل جلسة المدير بترتيب الصفوف على بوابات
  /// الاستعادة والنسخ والإعدادات — والمعطّل لا جلسة له وإن بقي
  /// معرّفه مخزناً. عرف الجلسة الخالية (س332) باقٍ: null معناه الجهاز
  /// الواحد بلا أبواب.
  Future<AppUser?> sessionUser() async {
    final storedId = await currentUserId();
    if (storedId == null) return null;
    final user = await (select(appUsers)..where((t) => t.id.equals(storedId)))
        .getSingleOrNull();
    if (user == null || !user.isActive) return null;
    return user;
  }

  /// صلاحيات دور مستخدم الجلسة — null بلا جلسة أو بلا دور. يتبع
  /// معرّف الجلسة المخزن حصراً لا ارتداد currentUser() لأول مستخدم
  /// نشط (ذلك ارتداد عرضٍ للجهاز الواحد — والحرس يتبع الجلسة
  /// الصريحة فلا يخترع صلاحية من لم يسجّل). س386/SS-1: صار يقرأ
  /// مستخدم الجلسة بsessionUser ذاتها فلا مساران لواقع واحد.
  ///
  /// س409 (ج-2 — كتالوق §9): صارت الصلاحية الفعّالة — الدور +
  /// المنح − المنع (قرار المالك س6 الثالثة: الجمع ثم الطرح) — تُحسب
  /// لحظة قراءتها من جدول الاستثناءات فلا تخزَّن صيغة جديدة ولا تمس
  /// الأدوار القائمة أبداً؛ النوع ابنٌ شرعي للصيغة (EffectivePermissions)
  /// فيقرأه كل مستعمليه كما كان (allows/allowsSub/isAll) — وبلا
  /// استثناءات يعود الدور بحرفه (سلوكه القائم بعينه).
  Future<RolePermissions?> sessionPermissions() async =>
      await sessionEffectivePermissions();

  /// س409 (ج-2): الصلاحية الفعّالة لمستخدم الجلسة — null بلا جلسة
  /// أو بلا دور (عرف الجلسة الخالية س332) — وعلم القراءة فقط على
  /// الدور يرافقها (الحرس يقرأهما معاً).
  Future<EffectivePermissions?> sessionEffectivePermissions() async {
    final user = await sessionUser();
    if (user == null) return null;
    final role = await roleOf(user);
    if (role == null) return null;
    final rows = await customSelect(
        'SELECT item_key, state FROM user_permission_exceptions '
        'WHERE user_id = ? ORDER BY id',
        variables: [Variable.withInt(user.id)]).get();
    final granted = <String>{};
    final denied = <String>{};
    for (final row in rows) {
      final key = row.data['item_key'] as String;
      final state = row.data['state'] as String;
      if (state == 'grant') {
        granted.add(key);
      } else if (state == 'deny') {
        denied.add(key);
      }
    }
    return EffectivePermissions(RolePermissions(role.permissions),
        readOnly: role.isReadOnly,
        approvalLimitMinor: role.approvalLimitMinor,
        granted: granted, denied: denied);
  }

  /// س410 (ج-3 — كتالوق §11-2): حرس سقف الاعتماد — المبلغ فوق سقف دور
  /// الجلسة يُرفض ترحيله (DQ-1133) فيعلق للاعتماد: مسودته باقية بيد
  /// ثانٍ أعلى (صاحب سقف أوسع أو النجمة) — والصفر صانع-مدقق صرف
  /// (كل ترحيله بيد ثانٍ) وبلا سقف فالعرف القائم. الجلسة الخالية تمر
  /// بعرفها (س332 — الجهاز الواحد).
  Future<void> requireSessionApprovalAmount(int amountDocMinor) async {
    final eff = await sessionEffectivePermissions();
    if (eff == null) return;
    final limit = eff.approvalLimitMinor;
    if (limit != null && amountDocMinor > limit) {
      throw ApprovalLimitException(amountDocMinor, limit);
    }
  }

  /// س410 (ج-3 — كتالوق §11-7 بقراره س2): نطاق مستودعات مستخدم الجلسة
  /// — null بمعنى «غير محصور» (لا صفوف أو النجمة فوق النطاق كله —
  /// لا تُقيّد بمنع عرف س6 الثانية)، ومجموعة معرّفات فمعناه حصره بها.
  Future<Set<int>?> sessionWarehouseScope() async {
    final eff = await sessionEffectivePermissions();
    if (eff == null || eff.isAll) return null;
    final rows = await customSelect(
        'SELECT warehouse_id FROM user_warehouse_scope '
        'WHERE user_id = ?',
        variables: [Variable.withInt(
            (await sessionUser())!.id)]).get();
    if (rows.isEmpty) return null;
    return {for (final r in rows) r.data['warehouse_id'] as int};
  }

  /// س410 (ج-3): نطاق أطراف مستخدم الجلسة — أطراف المندوب (بعين عرف
  /// المستودعات).
  Future<Set<int>?> sessionPartyScope() async {
    final eff = await sessionEffectivePermissions();
    if (eff == null || eff.isAll) return null;
    final rows = await customSelect(
        'SELECT party_id FROM user_party_scope WHERE user_id = ?',
        variables: [Variable.withInt(
            (await sessionUser())!.id)]).get();
    if (rows.isEmpty) return null;
    return {for (final r in rows) r.data['party_id'] as int};
  }

  /// س410 (ج-3): حرس مستودع داخل النطاق — الغاوب والغير محصور يمران
  /// والخارج عن نطاق الجلسة يُرفض (DQ-1134).
  Future<void> requireWarehouseInScope(int? warehouseId) async {
    if (warehouseId == null) return;
    final scope = await sessionWarehouseScope();
    if (scope == null || scope.contains(warehouseId)) return;
    throw WarehouseScopeException(warehouseId);
  }

  /// س410 (ج-3): حرس طرف داخل النطاق (DQ-1135).
  Future<void> requirePartyInScope(int? partyId) async {
    if (partyId == null) return;
    final scope = await sessionPartyScope();
    if (scope == null || scope.contains(partyId)) return;
    throw PartyScopeException(partyId);
  }

  /// س408 (ج-1 — كتالوق §6/§7): هل دور الجلسة الحية للقراءة فقط؟
  /// بلا جلسة أو بلا دور يعود صفراً (عرف الجلسة الخالية س332 —
  /// الجهاز الواحد بلا أبواب) — وقراءته استعلامان صغيران حسب الجلسة.
  Future<bool> sessionReadOnly() async {
    final user = await sessionUser();
    if (user == null) return false;
    final role = await roleOf(user);
    return role?.isReadOnly ?? false;
  }

  /// س408 (ج-1): رفض كتابة جلسة القراءة فقط — نداء محركي صريح
  /// بمسارات مستندات الموجة (إنشاء/ترحيل/إقفال الفاتورة والسند
  /// والأمر والعرض والتحويل والتسوية والقوالب والصناديق) — الآلية
  /// المزدوجة للكتالوق §6: الواجهة تخفي أزرار الكتابة والمحرك يرفض
  /// الطلب ولو جاء بطريق التفافي (نفس عرف حارس المجال القائم ث-12).
  Future<void> requireSessionNotReadOnly(String actionLabel) async {
    if (await sessionReadOnly()) {
      throw ReadOnlySessionException(actionLabel);
    }
  }

  /// حرس محركي: اشتراط وحدة بدور الجلسة — رسالة تسمّي الفعل ووحدته.
  /// س408 (ج-1): وصاحب الدور للقراءة فقط يُرفض كتابته هنا أيضاً
  /// (المسهر الأصغر قبل رسالة الوحدة — فترتيب الرفض: الوحدة أولاً
  /// لأنها الأدق، فالقراءة فقط فوق حاملها).
  Future<void> requireSessionModule(
      String moduleKey, String actionLabel) async {
    final perms = await sessionPermissions();
    if (perms == null) return;
    if (!perms.allows(moduleKey)) {
      throw StateError(
          '$actionLabel بيد وحدة «${moduleLabels[moduleKey] ?? moduleKey}» '
          '— وليست بصلاحية جلسة المستخدم');
    }
    await requireSessionNotReadOnly(actionLabel);
  }

  /// حرس محركي: اشتراط بوابة فرعية بدور الجلسة.
  /// س408 (ج-1): والقراءة فقط تُرفض كتابتها هنا كذلك.
  Future<void> requireSessionSubGate(
      String subGateKey, String actionLabel) async {
    final perms = await sessionPermissions();
    if (perms == null) return;
    if (!perms.allowsSub(subGateKey)) {
      throw StateError(
          '$actionLabel ببوابة «${subGateLabels[subGateKey] ?? subGateKey}» '
          '— وليست بصلاحية جلسة المستخدم');
    }
    await requireSessionNotReadOnly(actionLabel);
  }

  /// حرس محركي: اشتراط النجمة (كامل الوحدات) بدور الجلسة — بوابة
  /// النسخ والاستعادة (ث-12: الواجهة تستدعيه والمحرك يستقيم به معاً).
  /// س408 (ج-1): والقراءة فقط كذلك — فدور قارئ كامل الوحدات ممكن
  /// بيد المالك (نجمة مع علم) فحارس الاستعادة يوقفه.
  Future<void> requireSessionAllModules(String actionLabel) async {
    final perms = await sessionPermissions();
    if (perms == null) return;
    if (!perms.isAll) {
      throw StateError('$actionLabel بيد كامل الوحدات حصراً — ودور جلسة '
          'المستخدم ليس كاملاً');
    }
    await requireSessionNotReadOnly(actionLabel);
  }

  /// س409 (ج-2 — كتالوق §10 بقرار المالك س1 الشامل): حرس الفعل داخل
  /// الوحدة — تدرج الإجراء: حامل الوحدة يملك من أفعالها ما مُدرج
  /// بصيغة دوره (أو كُلَّها إن لم يدرج منها شيئاً — «من كان يعتمد
  /// يبقى يعتمد») فيُرفض فعله الناقص بمسودة مهيكلة (DQ-1130 بلسان
  /// الشل ومرجع الأخطاء — س369)؛ والقراءة فقط تُرفض هنا كإخوتها؛
  /// ومنعُ الاستثناء يمرّس فوقه بالحساب الفعّال (الدور + المنح −
  /// المنع) فيمنع الفعلَ أو الوحدةَ بذاتها؛ ومن لم يملك وحدة دوره
  /// أصلاً يبقى على عرفه القائم (باب توسعة حراس ج-3 المعلوم بمسارات
  /// الكتابة غير المحروسة — لا يُستبق هنا). الجلسة الخالية تمر
  /// بعرفها (س332 — الجهاز الواحد).
  Future<void> requireSessionAction(
      String moduleKey, String actionKey) async {
    final eff = await sessionEffectivePermissions();
    if (eff == null) return;
    if (eff.readOnly) {
      throw ReadOnlySessionException(actionKey);
    }
    if (eff.role.allows(moduleKey) &&
        !eff.allowsAction(moduleKey, actionKey)) {
      throw MissingActionException(moduleKey, actionKey);
    }
  }

  /// س409 (ج-2 — كتالوق §9 «الاستثناءات فوق الدور»): قراءة استثناءات
  /// مستخدم — قائمة (البند، الحالة) بترتيب كتابتها: 'grant' منح و
  /// 'deny' منع — والبند الغائب «مثل دوره» الافتراضي فلا صف له.
  Future<List<(String, String)>> userPermissionExceptions(int userId) async {
    final rows = await customSelect(
        'SELECT item_key, state FROM user_permission_exceptions '
        'WHERE user_id = ? ORDER BY id',
        variables: [Variable.withInt(userId)]).get();
    return [
      for (final row in rows)
        (row.data['item_key'] as String, row.data['state'] as String),
    ];
  }

  /// س409 (ج-2 — كتالوق §9): ضبط استثناءات مستخدم دفعة واحدة بيد
  /// حامل وحدة الأدوار («يد المدير على كل مستخدم» — وبجلسة خاملة
  /// للجهاز الواحد عرف س332). [states]: مفتاح البند (وحدة/بوابة/فعل)
  /// إلى 'grant' أو 'deny' — ما عاد «مثل دوره» من الخريطة يُحذف صفه.
  ///
  /// القواعد الصلدة (قرار المالك س6 — الثلاثة المُقرّة):
  /// 1. لا أحد يعدّل صلاحيات نفسه ولو كان المدير (DQ-1131).
  /// 2. صاحب النجمة (كامل الوحدات) لا يُقيَّد بمنع أبداً — حارس
  ///    الاستعادة (ث-12) لا يُنقض (DQ-1132) — والمنح عليه مقبول.
  /// 3. التعارض محسوم بالبنية: حالة واحدة للبند (الفهرس الفريد)
  ///    والحساب الفعّال «الجمع ثم الطرح» — المنع أقوى.
  /// والمفاتيح المجهولة تُسقط صامتاً (عرف المفاتيح القائم) — وكل
  /// تغيير حدثٌ رقابي صادق (من/متى/ماذا/لمن بقبل/بعد) وحدثٌ بنظام
  /// الأحداث (لا فعل بلا أثر — عرف س385/س408).
  Future<void> setUserPermissionExceptions(
      int userId, Map<String, String> states) async {
    // حرس الوحدة: إدارة الصلاحيات بيد حامل وحدة الأدوار.
    await requireSessionModule('roles', 'roles.exceptions');
    final target = await (select(appUsers)..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    if (target == null) {
      throw StateError(_userTargetMissingText);
    }
    // القاعدة الصلدة الأولى: لا أحد يعدّل استثناءاته — ولو كان المدير.
    if (userId == await currentUserId()) {
      throw SelfEditException(target.login);
    }
    // تنقية المدخلات: مفاتيح معرَّفة حصراً وحالتاها الصالحتان.
    final universe = <String>{
      ...moduleKeys,
      ...subGateKeys,
      ...allActionKeys,
    };
    final clean = <String, String>{
      for (final entry in states.entries)
        if (universe.contains(entry.key) &&
            (entry.value == 'grant' || entry.value == 'deny'))
          entry.key: entry.value,
    };
    // القاعدة الصلدة الثانية: صاحب النجمة لا يُقيَّد بمنع أبداً.
    final targetRole = await roleOf(target);
    if (targetRole != null &&
        RolePermissions(targetRole.permissions).isAll &&
        clean.values.contains('deny')) {
      throw StarDenyException(target.login);
    }
    final before = await userPermissionExceptions(userId);
    final now = DateTime.now().millisecondsSinceEpoch;
    // الكتابة: حذف من عاد «مثل دوره»، وإدراج الجديد، وضبط الباقي.
    await customStatement(
        'DELETE FROM user_permission_exceptions WHERE user_id = ?',
        [userId]);
    for (final entry in clean.entries) {
      await customStatement(
          'INSERT INTO user_permission_exceptions '
              '(user_id, item_key, state, uuid, created_at, updated_at) '
              'VALUES (?, ?, ?, ?, ?, ?)',
          [userId, entry.key, entry.value, const Uuid().v4(), now, now]);
    }
    // الحدثان: الرقابي (من/متى/ماذا/لمن بقبل/بعد) والنظامي.
    final grants = [
      for (final e in clean.entries)
        if (e.value == 'grant') e.key,
    ]..sort();
    final denies = [
      for (final e in clean.entries)
        if (e.value == 'deny') e.key,
    ]..sort();
    final beforeText = _exceptionsSnapshot(before);
    final afterText = 'grant=[${grants.join(' ')}]; '
        'deny=[${denies.join(' ')}]';
    await _auditPermissionChange(
      action: 'user_exceptions_set',
      target: '${target.login}#${target.id}',
      details: 'from=$beforeText; to=$afterText',
    );
    await recordSystemEvent(
      'user_exceptions_set',
      userId: await currentUserId(),
      payload: <String, Object?>{
        'target_id': userId,
        'target_login': target.login,
        'granted': grants,
        'denied': denies,
      },
    );
  }

  /// س410 (ج-3 — كتالوق §11-7 بقراره س2): قراءة مستخدمي نطاق مستودع —
  /// من يرى هذا المستودع حصراً (الغياب: الجميع — توافق قائم).
  Future<List<int>> userWarehouseScope(int warehouseId) async {
    final rows = await customSelect(
        'SELECT user_id FROM user_warehouse_scope '
        'WHERE warehouse_id = ? ORDER BY user_id',
        variables: [Variable.withInt(warehouseId)]).get();
    return [for (final r in rows) r.data['user_id'] as int];
  }

  /// س410 (ج-3): ضبط نطاق رؤية مستودع — [userIds] من يراه حصراً (فارغة
  /// فالجميع). بيد حامل وحدة الأدوار (حرسها ذاته)، وذات الفاعل خارج
  /// القائمة أصلاً (قاعدة س6 الأولى: لا أحد يعدّل صلاحيات نفسه —
  /// DQ-1131)، والنجمة فوق النطاق فصفوفها عليه لا تعمل (محركها
  /// يتخطى النجمة — قاعدة س6 الثانية). حدث رقابي وحدث نظام معاً.
  Future<void> setUserWarehouseScope(
      int warehouseId, Set<int> userIds) async {
    await requireSessionModule('roles', 'roles.warehouse_scope');
    if (userIds.contains(await currentUserId())) {
      throw SelfEditException((await currentUser())?.login ?? 'self');
    }
    final before = await userWarehouseScope(warehouseId);
    final now = DateTime.now().millisecondsSinceEpoch;
    await customStatement(
        'DELETE FROM user_warehouse_scope WHERE warehouse_id = ?',
        [warehouseId]);
    for (final userId in userIds) {
      await customStatement(
          'INSERT INTO user_warehouse_scope '
              '(user_id, warehouse_id, uuid, created_at, updated_at) '
              'VALUES (?, ?, ?, ?, ?)',
          [userId, warehouseId, const Uuid().v4(), now, now]);
    }
    final sorted = userIds.toList()..sort();
    await _auditPermissionChange(
      action: 'user_warehouse_scope_set',
      target: 'warehouse#$warehouseId',
      details: 'from=${before.join(',')}; to=${sorted.join(',')}',
    );
    await recordSystemEvent(
      'user_warehouse_scope_set',
      userId: await currentUserId(),
      payload: <String, Object?>{
        'warehouse_id': warehouseId,
        'user_ids': sorted,
      },
    );
  }

  /// س410 (ج-3): قراءة مستخدمي نطاق طرف (أطراف المندوب).
  Future<List<int>> userPartyScope(int partyId) async {
    final rows = await customSelect(
        'SELECT user_id FROM user_party_scope '
        'WHERE party_id = ? ORDER BY user_id',
        variables: [Variable.withInt(partyId)]).get();
    return [for (final r in rows) r.data['user_id'] as int];
  }

  /// س410 (ج-3): ضبط نطاق رؤية طرف — بعين عرف المستودعات أعلاه.
  Future<void> setUserPartyScope(int partyId, Set<int> userIds) async {
    await requireSessionModule('roles', 'roles.party_scope');
    if (userIds.contains(await currentUserId())) {
      throw SelfEditException((await currentUser())?.login ?? 'self');
    }
    final before = await userPartyScope(partyId);
    final now = DateTime.now().millisecondsSinceEpoch;
    await customStatement(
        'DELETE FROM user_party_scope WHERE party_id = ?', [partyId]);
    for (final userId in userIds) {
      await customStatement(
          'INSERT INTO user_party_scope '
              '(user_id, party_id, uuid, created_at, updated_at) '
              'VALUES (?, ?, ?, ?, ?)',
          [userId, partyId, const Uuid().v4(), now, now]);
    }
    final sorted = userIds.toList()..sort();
    await _auditPermissionChange(
      action: 'user_party_scope_set',
      target: 'party#$partyId',
      details: 'from=${before.join(',')}; to=${sorted.join(',')}',
    );
    await recordSystemEvent(
      'user_party_scope_set',
      userId: await currentUserId(),
      payload: <String, Object?>{
        'party_id': partyId,
        'user_ids': sorted,
      },
    );
  }

  /// س409 (ج-2): نص اللقطة الرقابية للاستثناءات — بيانٌ مهيكل (لا
  /// ألسن — س369).
  String _exceptionsSnapshot(List<(String, String)> rows) {
    final grants = [
      for (final (k, v) in rows)
        if (v == 'grant') k,
    ]..sort();
    final denies = [
      for (final (k, v) in rows)
        if (v == 'deny') k,
    ]..sort();
    return 'grant=[${grants.join(' ')}]; deny=[${denies.join(' ')}]';
  }

  /// س203: قراءة قيمة نصية من app_meta بمفتاحها — والغائب null.
  /// KV عام لمفاتيح الهوية (بيانات المنشأة س203) على نمط
  /// setCurrentUserId القائم، وجدول app_meta من v2 فلا ترحيلة.
  Future<String?> metaValueOf(String key) async {
    final row = await (select(appMeta)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  /// س203: زرع/تحديث قيمة app_meta — نمط setCurrentUserId حرفاً.
  Future<void> upsertMetaValue(String key, String value) async {
    final existing = await (select(appMeta)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)..where((t) => t.key.equals(key)))
          .write(AppMetaCompanion(value: Value(value)));
    } else {
      await into(appMeta).insert(AppMetaCompanion.insert(
        key: key,
        value: value,
      ));
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // تكليف النسخ الاحتياطي 2026-11-13 — أحداث نظام وبوابة الاستعادة
  // واسم الجهاز وحقائق ملخص ما بعد الاستعادة (§5/§6/§8-7).
  // ═══════════════════════════════════════════════════════════════

  /// حدث نظام عام (entityType='system') — أحداث التدقيق: تنفيذ استعادة،
  /// عرض ملخص الاستعادة — بالنمط ذاته الذي تكتب به أحداث المستندات
  /// (لقطة JSON كاملة ب07 §2.3) بلا أي مستخدم إلزامي.
  Future<void> recordSystemEvent(
    String action, {
    int? userId,
    Map<String, Object?> payload = const <String, Object?>{},
  }) async {
    await into(events).insert(
      EventsCompanion.insert(
        eventAt: DateTime.now().millisecondsSinceEpoch,
        userId: userId == null ? const Value.absent() : Value(userId),
        deviceId: await deviceId(),
        entityType: 'system',
        action: action,
        payload: await sealLogText(jsonEncode(payload)),
        uuid: const Uuid().v4(),
      ),
    );
  }

  /// اسم الجهاز المعروض (تكليف §8-6 «الجهاز») — مفتاح app_meta يُملأ
  /// أول مرة ويحرَّر من الإعدادات؛ الفراغ يُسقط إلى null.
  static const String deviceNameMetaKey = 'device_name';

  Future<String?> deviceName() async {
    final row = await (select(appMeta)
          ..where((t) => t.key.equals(deviceNameMetaKey)))
        .getSingleOrNull();
    final v = row?.value.trim() ?? '';
    return v.isEmpty ? null : v;
  }

  Future<void> setDeviceName(String name) async {
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(deviceNameMetaKey)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)..where((t) => t.key.equals(deviceNameMetaKey)))
          .write(AppMetaCompanion(value: Value(name)));
    } else {
      await into(appMeta).insert(
          AppMetaCompanion.insert(key: deviceNameMetaKey, value: name));
    }
  }

  /// حالة بوابة الاستعادة — يزرعها applyRestore ويستهلكها الإقلاع
  /// (ق-ن1-أ): null = لا بوابة؛ غير null = دخول إلزامي بمدير نشط
  /// من النسخة المستعادة قبل أي بيانات.
  static const String restoreGateMetaKey = 'restore.gate';

  Future<RestoreGateState?> restoreGate() async {
    final row = await (select(appMeta)
          ..where((t) => t.key.equals(restoreGateMetaKey)))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      final map = jsonDecode(row.value);
      if (map is! Map<String, Object?>) return null;
      return RestoreGateState(
        at: DateTime.tryParse('${map['at']}'),
        source: '${map['source']}',
        attempts: (map['attempts'] as num?)?.toInt() ?? 0,
        locked: map['locked'] == true,
        snapshot:
            map['snapshot'] == null ? null : '${map['snapshot']}',
      );
    } catch (_) {
      return null; // تالف كالغائب — البوابة لا تنغلق بملف عطب.
    }
  }

  Future<void> _writeRestoreGate(RestoreGateState state) async {
    final value = jsonEncode(<String, Object?>{
      'at': state.at?.toIso8601String(),
      'source': state.source,
      'attempts': state.attempts,
      'locked': state.locked,
      if (state.snapshot != null) 'snapshot': state.snapshot,
    });
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(restoreGateMetaKey)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)..where((t) => t.key.equals(restoreGateMetaKey)))
          .write(AppMetaCompanion(value: Value(value)));
    } else {
      await into(appMeta).insert(
          AppMetaCompanion.insert(key: restoreGateMetaKey, value: value));
    }
  }

  /// محاولة دخول فاشلة — يعيد العدد الجديد، وعند الخامسة يقفل (§5-5).
  Future<int> bumpRestoreGateAttempts() async {
    final gate = await restoreGate();
    if (gate == null) return 0;
    final attempts = gate.attempts + 1;
    await _writeRestoreGate(RestoreGateState(
      at: gate.at,
      source: gate.source,
      attempts: attempts,
      locked: attempts >= 5 || gate.locked,
      snapshot: gate.snapshot,
    ));
    return attempts;
  }

  /// إعادة المحاولة لاحقاً (§5-5) — تفتح القفل وترجّع المحاولات صفراً.
  Future<void> resetRestoreGateAttempts() async {
    final gate = await restoreGate();
    if (gate == null) return;
    await _writeRestoreGate(RestoreGateState(
      at: gate.at,
      source: gate.source,
      attempts: 0,
      locked: false,
      snapshot: gate.snapshot,
    ));
  }

  /// اجتياز البوابة — يمسح المفتاح كله فلا إقلاع قادم يسأل ثانية.
  Future<void> clearRestoreGate() async {
    await (delete(appMeta)..where((t) => t.key.equals(restoreGateMetaKey)))
        .go();
  }

  // ── نافذة التراجع عن الاستعادة (د-3 — §25.7، س136) ──────────────
  //
  // بعد كل استعادة تُسلَّح نافذة تراجع عند اجتياز البوابة (بعد أحداث
  // التدقيق فخط الأساس يسبق أول كتابة حقيقية)، وتُغلق بأول حدث جديد
  // يتجاوز خط الأساس — الحارس سجل الأحداث — فيُسجل حدث الإغلاق مرة
  // واحدة. الاستعادة الجديدة تستبدل النافذة فتعود لآخر استعادة حصراً.

  /// مفتاح حالة النافذة — مفاتيح نظام معفاة من اصطلاح المزامنة (D-055).
  static const String rollbackWindowMetaKey = 'restore.rollback_window';

  /// آخر معرّف حدث بسجل الأحداث — صفر على سجل فارغ (خط أساس التسليح).
  Future<int> maxEventId() async {
    final rows = await customSelect(
      'SELECT COALESCE(MAX(id), 0) AS m FROM events',
    ).get();
    return (rows.first.data['m'] as int? ?? 0);
  }

  /// تسليح النافذة: خط الأساس هو آخر حدث لحظة التسليح — فأول كتابة
  /// تَبعُد الحدثَ عنه وتُغلق. الاستدعاء يستبدل أي حالة سابقة (تعود
  /// لآخر استعادة).
  Future<void> armRollbackWindow(
      {required String snapshotFileName}) async {
    final state = RollbackWindowState(
      snapshotFileName: snapshotFileName,
      openedAtUtc: DateTime.now().toUtc(),
      baselineEventId: await maxEventId(),
      closed: false,
    );
    await _writeRollbackWindow(state);
  }

  Future<void> _writeRollbackWindow(RollbackWindowState state) async {
    final value = state.toJson();
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(rollbackWindowMetaKey)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)
            ..where((t) => t.key.equals(rollbackWindowMetaKey)))
          .write(AppMetaCompanion(value: Value(value)));
    } else {
      await into(appMeta).insert(AppMetaCompanion.insert(
          key: rollbackWindowMetaKey, value: value));
    }
  }

  /// قراءة النافذة مع الحارس: المفتوحة التي تجاوز خط أساسها حدثٌ جديد
  /// تُغلق هنا (كتابة الحالة + تسجيل حدث الإغلاق مرة واحدة) وتُعاد
  /// مغلقة. الفاسد كالغائب — null بلا سحر.
  Future<RollbackWindowState?> rollbackWindow() async {
    final row = await (select(appMeta)
          ..where((t) => t.key.equals(rollbackWindowMetaKey)))
        .getSingleOrNull();
    if (row == null) return null;
    final state = RollbackWindowState.tryParse(row.value);
    if (state == null) return null;
    if (!state.closed &&
        rollbackWindowClosedByWrite(state, await maxEventId())) {
      final closed = state.withClosed();
      await _writeRollbackWindow(closed);
      await recordSystemEvent('rollback_window_closed', payload: {
        'reason': 'first_write',
        'snapshot': state.snapshotFileName,
      });
      return closed;
    }
    return state;
  }

  /// حقائق ملخص ما بعد الاستعادة (§6) — تشغيلية غير حساسة للجميع:
  /// آخر مستند وعدد المستخدمين وعدد الفواتير — يستدعيها من اجتاز
  /// البوابة فقط.
  Future<RestoreSummaryFacts> restoreSummaryFacts() async {
    final rows = await customSelect(
      'SELECT '
      '(SELECT COUNT(*) FROM app_users WHERE is_deleted = 0) AS users, '
      '(SELECT COUNT(*) FROM invoices WHERE is_deleted = 0) AS invoices, '
      '(SELECT MAX(d) FROM ('
      "  SELECT MAX(invoice_date) AS d FROM invoices WHERE is_deleted = 0 "
      '  UNION ALL '
      "  SELECT MAX(voucher_date) FROM vouchers WHERE is_deleted = 0 "
      '  UNION ALL '
      "  SELECT MAX(date_text) FROM moves WHERE is_deleted = 0"
      ')) AS last_doc',
    ).get();
    final row = rows.isEmpty ? null : rows.first.data;
    return RestoreSummaryFacts(
      usersCount: (row?['users'] as num?)?.toInt() ?? 0,
      invoicesCount: (row?['invoices'] as num?)?.toInt() ?? 0,
      lastDocumentDateText: row?['last_doc'] == null
          ? null
          : '${row!['last_doc']}',
    );
  }

  /// عرض عدّاد الترقيم (D-169 — س56 بلفظ المالك) — يُخزَّن في app_meta
  /// (مفاتيح نظام معفاة من اصطلاح المزامنة D-055) ويقرؤه التوليد عند
  /// كل ترحيل فتسري الخانة على كل أنواع المستندات واحدة. الغائب أو
  /// التالف يعود الافتراضي 6 — القاعدة الموثقة: التالف كالغياب بلا
  /// سحر ولا استثناء.
  static const String counterWidthMetaKey = 'numbering.counter_width';

  /// القراءة المعلنة للواجهة (بطاقة الإعدادات تعرض القيمة النافذة).
  Future<int> counterWidth() => _counterWidth();

  // ═══════════════════════════════════════════════════════════
  // س386 (الدفعة الآلية للصلاحيات 3/4 — SE-1): سياسات المنشأة
  // الحساسة بيد المدير حصراً — محركاً كالواجهة معاً (نمط ث-12).
  // كانت البطاقات البيعية والترقيم وترتيب البحث تُبدَّل بنقرة بيد
  // كل من يحمل وحدة الإعدادات (سقف العهدة ضابط فصل مهام والمسودة
  // فوق المتاح والسطر الحر وتبنّي آخر سعر وحجز المسودات وآلية
  // الكلفة وعرض خانات الترقيم) — فصار للفعلين حرسان: الواجهة تعطّل
  // القلم لغير المدير (إظهار الواقع F-016) والمحرك يرفض الكتابة
  // بيدٍ غير كاملة الوحدات فلا سبيل لمن يبلغه من درب آخر، والجلسة
  // الخالية تمر بعرفها (س332 — الجهاز الواحد والاختبارات).
  // وكل تغيير يكتب حدث تدقيق (لا فعل بلا أثر — عرف س385) بهوية
  // الجلسة المخزنة الصادقة (currentUserId — لا ارتداد عرض).
  // والتسمية الخام ASCII بعرف س374 (الواجهة تسبق المحرك برسائلها
  // الودية — خام الرمز للسجل).
  // ═══════════════════════════════════════════════════════════

  /// حرس سياسات المنشأة الحساسة (س386/SE-1): نجمة الجلسة حصراً —
  /// يُستدعى أول كل ضابط حساس قبل أي كتابة.
  Future<void> _guardSensitiveSetting() async {
    await requireSessionAllModules('settings.sensitive_policy');
  }

  /// حدث تدقيق تغيير سياسة حساسة (س386/SE-1) — بهوية الجلسة المخزنة
  /// ومفتاح السياسة ASCII وقيمتها الجديدة نصاً.
  Future<void> _recordSettingChanged(String settingKey, String value) async {
    await recordSystemEvent(
      'setting_changed',
      userId: await currentUserId(),
      payload: <String, Object?>{
        'setting': settingKey,
        'value': value,
      },
    );
  }

  /// ضبط عرض العدّاد (D-169) — خارج النطاق 3..8 يُرفض بلا كتابة،
  /// والواجهة تدقق قبل هذا الحرس الثانوي. س386/SE-1: حرس المدير
  /// وحدث التدقيق على هذا الضابط الحساس.
  Future<void> setCounterWidth(int width) async {
    await _guardSensitiveSetting();
    if (!isValidCounterWidth(width)) {
      throw ArgumentError(
          'عرض عدّاد الترقيم خارج النطاق المسموح '
          '($kCounterWidthMin..$kCounterWidthMax): $width');
    }
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(counterWidthMetaKey)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)..where((t) => t.key.equals(counterWidthMetaKey)))
          .write(AppMetaCompanion(value: Value('$width')));
    } else {
      await into(appMeta).insert(AppMetaCompanion.insert(
        key: counterWidthMetaKey,
        value: '$width',
      ));
    }
    await _recordSettingChanged('ops.counter_width', '$width');
  }

  /// ── س102 ثم س164: خيار المالك «بيع المندوب يحجز الكمية أم مسودة فقط» ──
  /// بكلمة المالك: «أريد أن يكون الخيار بيد المستخدم إما أن يكون بيع
  /// المندوب يحجز الكمية أم فقط مسودة». يُخزَّن في app_meta (نمط عرض
  /// العدّاد D-169 — مفاتيح نظام معفاة من اصطلاح المزامنة D-055) فيكون
  /// قرارَ منشأةٍ لا جهازاً: كل من يفتح القاعدة يرى الخيار نفسه.
  ///
  /// وبنقاط المالك س164 صار الحجز بتابع المسودة لا «التعليق» (أُلغي):
  /// مفتاح التخزين باقٍ حرفاً (القائم لا يُمس — القواعد القائمة بقيمها)
  /// ومعناه الحيّ اليوم: مسودات البيع تحجز كمياتها عند تفعيله — كلها
  /// لا المعلقات وحدها. والغائب يعني مطفأً — مسودة فقط لا مساس
  /// بالكمية (السلوك القائم افتراضاً). والحجز محسوبٌ لحظة كل فحص من
  /// المسودات لا مخزّن في عمود، فتفعيل الخيار يحجز المسودات القائمة
  /// فوراً وتعطيله يفكّها كلها — بلا ترحيلة ولا ترحيل بيانات ولا حالة
  /// محجوزة تُنسى.
  static const String heldReserveQtyMetaKey = 'invoices.held_reserve_qty';

  /// D-283 (س272): خيار ترتيب نتائج البحث الموحد (الأقرب مطابقة/الاسم/
  /// الرقم) — مفتاح عالمي واحد للأطراف والأصناف معاً.
  static const String searchResultOrderMetaKey = 'search.result_order';

  /// D-287 (س272): خيار «تبنّي آخر سعر للطرف» في إدراج سطور الفواتير.
  static const String adoptLastPriceMetaKey = 'invoices.adopt_last_price';

  /// D-312 (س281 — الموجة 6 الدفعة 3): آلية الكلفة المشتقة — مفتاح
  /// إعداد المنشأة الواحد (يُفتح من الإعدادات حصراً — لا زر إعادة
  /// احتساب): القيمة مفتاح CostMechanism النصي ('avg'/'last'/'high'/
  /// 'low') والغريب كالغائب يعيد الافتراضي الوسطي (D-310 —
  /// التفسير بCostMechanism.fromStorage في المجال بنمط ترتيب البحث
  /// ذاته: التخزين يحفظ ولا يفسّر).
  static const String costMechanismMetaKey = 'cost.mechanism';

  /// القراءة المعلنة — هل مسودات البيع تحجز كمية أسطرها (س164)؟
  /// القيمة الفاسدة كالغائب (D-169): لا '1' تعني مطفأً بلا سحر.
  Future<bool> heldInvoicesReserveQty() async {
    final row = await (select(appMeta)
          ..where((t) => t.key.equals(heldReserveQtyMetaKey)))
        .getSingleOrNull();
    return row?.value.trim() == '1';
  }

  /// س237: هل السطر الحر نافذ؟ (يقرأه محرر الفاتورة وبوابة
  /// «إدراج صنف حر» بنافذة الصنف غير الموجود).
  Future<bool> invoiceFreeLineAllowed() async {
    final row = await (select(appMeta)
          ..where((t) => t.key.equals(freeLineAllowedMetaKey)))
        .getSingleOrNull();
    return row?.value.trim() == '1';
  }

  /// س237: ضبط السطر الحر — '1'/'0' حرفاً كأخوته. س386/SE-1: حرس
  /// المدير وحدث التدقيق (سياسة بيع حساسة).
  Future<void> setInvoiceFreeLineAllowed(bool enabled) async {
    await _guardSensitiveSetting();
    await _setAppMetaFlag(freeLineAllowedMetaKey, enabled);
    await _recordSettingChanged('sales.free_line', enabled ? '1' : '0');
  }

  /// س237: هل ملاحظات السطور نافذة؟ (حقلها الصغير قابل للتوسيع).
  Future<bool> invoiceLineNotesEnabled() async {
    final row = await (select(appMeta)
          ..where((t) => t.key.equals(lineNotesMetaKey)))
        .getSingleOrNull();
    return row?.value.trim() == '1';
  }

  /// س237: ضبط ملاحظات السطور — '1'/'0' حرفاً. س386/SE-1: حرس
  /// المدير وحدث التدقيق (بطاقة سياسات البيع بأسرها بيد المدير).
  Future<void> setInvoiceLineNotesEnabled(bool enabled) async {
    await _guardSensitiveSetting();
    await _setAppMetaFlag(lineNotesMetaKey, enabled);
    await _recordSettingChanged('sales.line_notes', enabled ? '1' : '0');
  }

  /// D-283 (س272): ترتيب نتائج البحث الموحد — مفتاح خيار عالمي واحد
  /// (يسري على الأطراف والأصناف معاً بقرار المالك): القيمة مفتاح
  /// SearchResultOrder النصي والغائب «closest» الافتراضي المعتمد.
  Future<String?> searchResultOrderKey() async {
    return _readAppMetaValue(searchResultOrderMetaKey);
  }

  /// D-283: ضبط ترتيب نتائج البحث — القيمة النصية حرفاً كما قرئت
  /// (التفسير بSearchResultOrder.fromStorage في المجال).
  /// س386/SE-1: حرس المدير وحدث التدقيق (ضابط عمليات حساس).
  Future<void> setSearchResultOrderKey(String key) async {
    await _guardSensitiveSetting();
    await _writeAppMetaValue(searchResultOrderMetaKey, key);
    await _recordSettingChanged('ops.search_order', key);
  }

  /// D-287 (س272): خيار «تبنّي آخر سعر للطرف» — هل يُقترض آخر سعر
  /// فعلي بذلك الطرف عند إدراج السطر؟ الافتراضي المعتمد (بكلمة
  /// المالك) سعر البطاقة دائماً — فالخيار استثناء يفعله من شاء.
  Future<bool> adoptLastPartyPrice() async {
    final v = await _readAppMetaValue(adoptLastPriceMetaKey);
    return v == '1';
  }

  /// D-287: ضبط «تبنّي آخر سعر» — '1'/'0' حرفاً كأخوته.
  /// س386/SE-1: حرس المدير وحدث التدقيق (سياسة بيع حساسة).
  Future<void> setAdoptLastPartyPrice(bool enabled) async {
    await _guardSensitiveSetting();
    await _setAppMetaFlag(adoptLastPriceMetaKey, enabled);
    await _recordSettingChanged('sales.adopt_last_price', enabled ? '1' : '0');
  }

  /// D-312 (س281): آلية الكلفة المشتقة المعتمدة — قراءة خامّة نصية
  /// (التفسير بCostMechanism.fromStorage بالمجال) والغياب الوسطي
  /// الافتراضي المعتمد (D-310).
  Future<String?> costMechanismKey() async {
    return _readAppMetaValue(costMechanismMetaKey);
  }

  /// D-312: ضبط آلية الكلفة — القيمة النصية حرفاً كما كُتبت (يحفظها
  /// المنتقي بالإعدادات حصراً — لا مسار ضبط آخر بوجهٍ من الواجهات).
  /// س386/SE-1: حرس المدير وحدث التدقيق — آلية الكلفة سرّ التكلفة
  /// نفسه (IS-7 عائلته) فبيدها حصراً.
  Future<void> setCostMechanismKey(String key) async {
    await _guardSensitiveSetting();
    await _writeAppMetaValue(costMechanismMetaKey, key);
    await _recordSettingChanged('sales.cost_mechanism', key);
  }

  /// D-286 (س272): عدد بطاقات الأصناف الموسومة «عجلة من مستند» ولم
  /// تُستكمل — يغذي متابعة «بطاقات غير مكتملة» (قراءة خالصة).
  Future<int> incompleteItemCardsCount() async {
    final row = await customSelect(
            'SELECT COUNT(*) AS c FROM items '
            'WHERE quick_created = 1 AND is_deleted = 0')
        .getSingle();
    return row.data['c'] as int? ?? 0;
  }

  /// D-286: عدد بطاقات الأطراف الموسومة «عجلة من مستند» ولم تُستكمل.
  Future<int> incompletePartyCardsCount() async {
    final row = await customSelect(
            'SELECT COUNT(*) AS c FROM parties '
            'WHERE quick_created = 1 AND is_deleted = 0')
        .getSingle();
    return row.data['c'] as int? ?? 0;
  }

  /// س238 (D-241/2): لغة الواجهة المعتمدة على هذا الجهاز (يكتبها مبدّل
  /// بوابة الدخول قبل أي مستخدم) — null حين لم تُختر قط فتسقط سلسلة
  /// الحسم على محلية الجهاز ثم العربية. القيمة 'ar'/'en' حرفاً فحسب.
  Future<String?> uiLanguageGlobal() async {
    final v = await _readAppMetaValue(uiLanguageGlobalMetaKey);
    return (v == 'ar' || v == 'en') ? v : null;
  }

  /// س238: كتابة لغة الجهاز المعتمدة — كل قيمة غير 'en' عربية (الانحراف
  /// يعود لغة المنشأ بلا استثناء، بنمط themeModeOf الموثق).
  Future<void> setUiLanguageGlobal(String code) => _writeAppMetaValue(
      uiLanguageGlobalMetaKey, code == 'en' ? 'en' : 'ar');

  /// س238: لغة مستخدم بعينه (اختياره الصريح من بطاقة الإعدادات) — null
  /// بلا اختيار فتحسم السلسلة بغيره (لغة لكل مستخدم D-241/2).
  Future<String?> uiLanguageOfUser(int userId) async {
    final v = await _readAppMetaValue('$uiLanguageUserMetaKeyPrefix$userId');
    return (v == 'ar' || v == 'en') ? v : null;
  }

  /// س238: كتابة لغة المستخدم — 'ar'/'en' حرفاً بلا غير.
  Future<void> setUiLanguageOfUser(int userId, String code) =>
      _writeAppMetaValue('$uiLanguageUserMetaKeyPrefix$userId',
          code == 'en' ? 'en' : 'ar');

  /// س237: ضبط علم app_meta موحداً بنمط أخيه حرفاً ('1'/'0').
  Future<void> _setAppMetaFlag(String key, bool enabled) async {
    final value = enabled ? '1' : '0';
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)..where((t) => t.key.equals(key)))
          .write(AppMetaCompanion(value: Value(value)));
    } else {
      await into(appMeta).insert(AppMetaCompanion.insert(
        key: key,
        value: value,
      ));
    }
  }

  /// ضبط الخيار — قيمته '1'/'0' حرفاً كأخوته في app_meta.
  /// س386/SE-1: حرس المدير وحدث التدقيق (حجز المسودات سياسة حساسة).
  Future<void> setHeldInvoicesReserveQty(bool enabled) async {
    await _guardSensitiveSetting();
    final value = enabled ? '1' : '0';
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(heldReserveQtyMetaKey)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)
            ..where((t) => t.key.equals(heldReserveQtyMetaKey)))
          .write(AppMetaCompanion(value: Value(value)));
    } else {
      await into(appMeta).insert(AppMetaCompanion.insert(
        key: heldReserveQtyMetaKey,
        value: value,
      ));
    }
    await _recordSettingChanged('sales.drafts_hold_stock', value);
  }

  // ═════════════════════════════════════════════════════════════
  // س164: خيار «مسودة أكبر من المتاح» — نقطة المالك الخامسة
  // بتفاعلها مع الحجز. المسودة التزام غير معلن لا حركة (عرف
  // الأوامر 07 §3.2) فحفظُها فوق المتاح يقبل بنص الخيار، والحجز
  // عند تفعيله يحجز كميتها كاملة (الإفراط حجزٌ لا بيع — اتجاه
  // أمان س102 ذاته)، والحاكم لحظة الترحيل حصراً: «من رحّل أولاً
  // غلب» (F-042 بالمتاح بعد الحجز). مفتاحٌ بإصلاح الكيان
  // «invoices.» أخو س102، والغائب والفاسد مطفأً — سلوك القائم
  // افتراضاً: الإنشاء يفحص فلا مسودة فوق المتاح إلا بيد الخيار.
  // ═════════════════════════════════════════════════════════════

  /// مفتاح خيار حفظ مسودة فوق المتاح (س164).
  static const String draftOverStockMetaKey = 'invoices.draft_over_stock';

  /// س237 (المرحلة ج — D-235): خانتا سياسات البيع — السطر الحر
  /// وملاحظات السطور (نافذتاها بالإعدادات وتقرؤهما شاشة التحرير).
  static const String freeLineAllowedMetaKey = 'invoices.free_line_allowed';
  static const String lineNotesMetaKey = 'invoices.line_notes';

  /// القراءة المعلنة — هل يُسمح بحفظ مسودة بيع كمياتها فوق المتاح؟
  /// الغائب والفاسد مطفأً (D-169 كالغائب).
  Future<bool> invoiceDraftOverStock() async {
    final row = await (select(appMeta)
          ..where((t) => t.key.equals(draftOverStockMetaKey)))
        .getSingleOrNull();
    return row?.value.trim() == '1';
  }

  /// ضبط الخيار — قيمته '1'/'0' حرفاً كأخوته في app_meta.
  /// س386/SE-1: حرس المدير وحدث التدقيق (المسودة فوق المتاح سياسة
  /// حساسة تمس فحص الترحيل).
  Future<void> setInvoiceDraftOverStock(bool enabled) async {
    await _guardSensitiveSetting();
    final value = enabled ? '1' : '0';
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(draftOverStockMetaKey)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)
            ..where((t) => t.key.equals(draftOverStockMetaKey)))
          .write(AppMetaCompanion(value: Value(value)));
    } else {
      await into(appMeta).insert(AppMetaCompanion.insert(
        key: draftOverStockMetaKey,
        value: value,
      ));
    }
    await _recordSettingChanged('sales.draft_over_stock', value);
  }

  // ═══════════════════════════════════════════════════════════════
  // س105: سقف عهدة المندوبين — إعداد منشأة في app_meta (عرف س102
  // بعدّاد D-169): أقصى ما يُسمح لحامل تحصيل واحد بتراكمه من القبض
  // المعلق «في الطريق» بوحدات صغرى من العملة الأساسية. الغائب أو
  // الفاسد أو الصفر يعني بلا سقف (سلوك س104 القائم افتراضاً — الفاسد
  // كالغائب D-169). الفرض عند التعليق حصراً (createHeldVoucher) —
  // فلا يمنع السقفُ الاعتمادَ ولا الرفض ولا قراءات العهدة وأعمارها.
  // ═══════════════════════════════════════════════════════════════

  /// مفتاح سقف العهدة — بإصلاح الكيان «vouchers.» بعرف المفاتيح
  /// المعفاة من اصطلاح المزامنة D-055 (أخو مفاتيح الفواتير س102).
  static const String custodyCapMetaKey = 'vouchers.custody_cap_minor';

  /// قراءة السقف — الصفر بلا سقف (الغائب والفاسد والسالب الشاذ صفراً
  /// كذلك بلا سحر — القراءة الصادقة لا تخترع حداً من فساد).

  /// ضبط السقف — والصفر يُكتب قيمةً ظاهرة («0») فيرى المالك أنه بلا
  /// سقف لا مفتاحاً يتيماً، والسالب رفضٌ صادق قبل أي كتابة.
  /// س386/SE-1: حرس المدير وحدث التدقيق — سقف العهدة ضابط فصل
  /// مهام فلا يُكتب بيد غير كاملة الوحدات.
  Future<void> setHeldReceiptCustodyCap(int capBaseMinor) async {
    await _guardSensitiveSetting();
    if (capBaseMinor < 0) {
      throw ArgumentError.value(
          capBaseMinor, 'capBaseMinor', 'سقف العهدة لا يكون سالباً');
    }
    final value = '$capBaseMinor';
    final existing = await (select(appMeta)
          ..where((t) => t.key.equals(custodyCapMetaKey)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(appMeta)
            ..where((t) => t.key.equals(custodyCapMetaKey)))
          .write(AppMetaCompanion(value: Value(value)));
    } else {
      await into(appMeta).insert(AppMetaCompanion.insert(
        key: custodyCapMetaKey,
        value: value,
      ));
    }
    await _recordSettingChanged('sales.custody_cap', value);
  }

  /// المستخدم صاحب الجلسة الحالية — الحالي المخزن إن كان نشطاً، وإلا
  /// أول مستخدم نشط، وإلا أي مستخدم (قاعدة فيها معطلون حصراً)، وإلا
  /// null (قاعدة قبل التهيئة — لا يصلها الواجهة أصلاً ببوابة F-014).
  Future<AppUser?> currentUser() async {
    final users = await select(appUsers).get();
    if (users.isEmpty) return null;
    final storedId = await currentUserId();
    for (final u in users) {
      if (u.id == storedId && u.isActive) return u;
    }
    for (final u in users) {
      if (u.isActive) return u;
    }
    return users.first;
  }

  /// دور المستخدم الحالي وصلاحياته — والواجهة تفاضل بها الرئيسية.
  Future<Role?> roleOf(AppUser user) =>
      (select(roles)..where((t) => t.id.equals(user.roleId)))
          .getSingleOrNull();

  /// س409 (ج-2): الدور بمعرّفه — قراءة الشاشات (الاستثناءات تُظهر قيد
  /// «كامل الوحدات لا يُقيَّد» لصاحب النجمة بقاعدة س6 الثانية).
  Future<Role?> roleById(int roleId) =>
      (select(roles)..where((t) => t.id.equals(roleId)))
          .getSingleOrNull();

  /// تحقق كلمة مرور مستخدم قائم (F-080/D-100 معروض: تبديل المستخدم
  /// بكلمة المرور — لا جلسة بلا تحقق). يعيد صف المستخدم عند النجاح.
  ///
  /// P2 (09 §40) — الترقية الآلية عند أول دخول ناجح: السجل الإرث
  /// «salt:hash» (تكراراته 50,000 ضمنياً) أو أي سجل بتكرارات أدنى من
  /// [passwordUpgradeIterations] يُعاد تجزئته بملح جديد وعند العتبة
  /// وتُحدَّث صفته فلا سجل أدنى يبقى بعد دخوله مرة واحدة (نمط «الترحيل
  /// عند أول فتح» الموثق P0/P1) — والفشل في الترقية لا يرفض الدخول
  /// ولا يوقفه (يُعاد الاحتمال عند الدخول التالي) والسجل الذي بلغ
  /// العتبة لا يُمس. الترقية الناجحة تُسجل حدثاً بنظام الأحداث
  /// (بذرة m4) بحمولتها من وإلى.
  ///
  /// س219 (قياس b73 الحي): النواة الحسابية بعزل الخلفية حصراً
  /// ([PasswordHasher.verifyStoredInBackground] و[hashInBackground]
  /// — 600,000 تكراراً بنوى دارت كانت تجمّد خيط الواجهة كاملاً كل
  /// محاولة بالقياس الحي 4.69 ثانية وعتبة ANR الإدخالية أندرويد 5
  /// ثوانٍ)، ومسارات الرفض الثلاثة (مفقود/معطل/كلمة خاطئة) بكلفة
  /// حسابية واحدة بعمل الموازنة فلا قناة تعداد توقيتية — الرسالة
  /// الموحدة س216 تكتمل توقيتاً لا نصاً حصراً (عقد الموازنة فوق
  /// [resumeSessionByLogin] و[PasswordHasher.equalizingWorkInBackground]
  /// — والمفتاح الواحد تكرارات الجيل الحالي passwordUpgradeIterations).
  Future<AppUser?> verifyUserPassword(int userId, String password) async {
    final user = await (select(appUsers)
          ..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    // س219 — موازنة التوقيت بالمسارات الثلاثة: المفقود يأخذ عمل
    // الموازنة، والمعطل حساباً حقيقياً بسجله ذاته (فاسد السجل عمل
    // الموازنة) — كلفة الرفض كلفة كلمة خاطئة بالضبط فلا ساعة تميّز
    // معطلاً من كلمة خاطئة من اسم مجهول، والرسالة الموحدة س216
    // تكتمل توقيتاً لا نصاً حصراً.
    if (user == null) {
      await PasswordHasher.equalizingWorkInBackground(
          iterations: passwordUpgradeIterations);
      return null;
    }
    if (!user.isActive) {
      if (PasswordHasher.parseStored(user.passwordHash) == null) {
        await PasswordHasher.equalizingWorkInBackground(
            iterations: passwordUpgradeIterations);
      } else {
        await PasswordHasher.verifyStoredInBackground(
            user.passwordHash, password);
      }
      return null;
    }
    // س219: التحقق بعزل الخلفية — عقد قابلية الإرسال س218 بالمدار
    // ذاته: الإغلاق قيم بسيطة قابلة للإرسال حصراً فلا تجميد واجهة
    // (القياس الحي b73: 4.69 ثانية تجميداً كل محاولة).
    final ok = await PasswordHasher.verifyStoredInBackground(
        user.passwordHash, password);
    if (!ok) {
      return null;
    }
    try {
      final parsed = PasswordHasher.parseStored(user.passwordHash);
      if (parsed != null &&
          parsed.iterations < passwordUpgradeIterations) {
        final salt = PasswordHasher.newSalt();
        // س219: الترقية أيضاً بعزل الخلفية — 600,000 تكراراً أخرى
        // كانت تجميداً ثانياً بعزل الواجهة عند أول دخول ناجح بإرث.
        final hash = await PasswordHasher.hashInBackground(
            password, salt,
            iterations: passwordUpgradeIterations);
        final stored = PasswordHasher.formatStored(
            salt, hash, passwordUpgradeIterations);
        await (update(appUsers)..where((t) => t.id.equals(user.id))).write(
          AppUsersCompanion(
            passwordHash: Value(stored),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
        );
        await recordSystemEvent(
          'password_hash_iterations_upgraded',
          userId: user.id,
          payload: <String, Object?>{
            'from_iterations': parsed.iterations,
            'to_iterations': passwordUpgradeIterations,
          },
        );
      }
    } catch (_) {
      // الترقية أفضل جهد بعقد الدفعة: فشلها لا يرفض الدخول الناجح —
      // والسجل يبقى مؤهلاً للترقية عند الدخول التالي.
    }
    return user;
  }

  /// س408 (ج-1 — كتالوق §5 بقرار س4 «يغلق فوراً»): كتابة حدث رقابي
  /// واحد بسجل الصلاحيات — من (جلسة الفاعل لحظة الفعل — نص دخوله
  /// صادقاً لا معرّفه الذي قد يغيّب) ومتى وماذا (الفعل برمزه وحمولته)
  /// ولمن (الهدف). الإلحاق بعد نجاح الفعل ذاته — فشل الإلحاق يظهر
  /// خطأً معللاً فلا فعل صامت بلا أثر أبداً (عكس logError الأقصى
  /// الجهد — هذا سجل رقابة لا تشخيص).
  Future<void> _auditPermissionChange({
    required String action,
    required String target,
    String details = '',
  }) async {
    final user = await currentUser();
    await customStatement(
        'INSERT INTO permission_audit_log '
        '(at, actor_user_id, actor_login, action, target, details) '
        'VALUES (?, ?, ?, ?, ?, ?)',
        [
          DateTime.now().millisecondsSinceEpoch,
          user?.id,
          user?.login,
          action,
          target,
          details,
        ],
    );
  }

  /// س408 (ج-1): قراءة سجل الرقابة — الأحدث أولاً — لشاشته من الشاشة
  /// الموحدة (خلف وحدة الأدوار — عرضٌ صرفٌ لا مسار كتابة).
  Future<List<Map<String, Object?>>> permissionAuditLog({int limit = 200}) async {
    final rows = await customSelect(
        'SELECT id, at, actor_login, action, target, details '
        'FROM permission_audit_log ORDER BY id DESC LIMIT ?',
        variables: [Variable.withInt(limit)],
    ).get();
    return [for (final r in rows) r.data];
  }

  /// س408 (ج-1 — كتالوق §6/§7 بقرار س3): زرع دور مسمى بعلمه —
  /// بذر بيانٍ لا مخطط بعرف ensureDefaultRoles (فاحص الفراغ بالاسم
  /// آمن التكرار أي مسار وصول — والأدوار القائمة بأذوناتها لا تُمسّ)،
  /// والنداء بلسان الشل عند الإقلاع (بذرة «مراجع» — الاسم بلسانه لا
  /// مصنوعاً محركياً عرف س369 فلا تسميه الشيفرة أبداً).
  Future<void> ensureRoleSeed({
    required String name,
    required String permissions,
    bool readOnly = false,
  }) async {
    final existing = await (select(roles)
          ..where((t) => t.name.equals(name)))
        .getSingleOrNull();
    if (existing != null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(roles).insert(
      RolesCompanion.insert(
        name: name,
        permissions: Value(permissions),
        isReadOnly: Value(readOnly),
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  /// إنشاء دور مخصص بأذوناته (F-080: «إنشاء أدوار مخصصة») — الاسم
  /// الفريد قيد قاعدة البيانات ذاته (UNIQUE) والتكرار يُرفض استثناءً
  /// تلتقطه الواجهة وتعرضه برسالته.
  /// س408 (ج-1 — س3: علم القراءة فقط من حوار الأذونات نفسه فتصنع
  /// «مراجع مخزون» بيديك بضغطة — والحدث الرقابي يوثق إنشاءه بعلمه).
  Future<int> createRole({
    required String name,
    required String permissions,
    bool readOnly = false,
    int? approvalLimitMinor,
  }) async {
    // ن-28 (م7/س332): حرس محركي — وحدة الأدوار بدور الجلسة.
    await requireSessionModule('roles', 'roles.create');
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل وحدة الأدوار.
    await requireSessionAction('roles', kRolesCreateKey);
    // س385 (UR-2 — الدفعة الآلية للصلاحيات 2/4): «لا يُمَس كامل
    // الصلاحيات بيد ناقصة» — إنشاء دور بالنجمة بيد كامل الوحدات
    // حصراً (حارس المجال تستدعيه الواجهة ويستقيم به المحرك معاً —
    // نمط ث-12، والحارس النقي roleCanManageFullPermissions).
    if (RolePermissions(permissions).isAll) {
      await requireSessionAllModules('roles.create_full');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await into(roles).insert(
      RolesCompanion.insert(
        name: name,
        permissions: Value(permissions),
        isReadOnly: Value(readOnly),
        approvalLimitMinor: Value(approvalLimitMinor),
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    // س385 (UR-2): حدث تدقيق — لا فعل أدوار بلا أثر (عرف recordSystemEvent).
    await recordSystemEvent(
      'role_created',
      userId: await currentUserId(),
      payload: <String, Object?>{
        'role_id': id,
        'name': name,
        'permissions': permissions,
        'read_only': readOnly,
        'approval_limit_minor': approvalLimitMinor,
      },
    );
    // س408 (ج-1): سجل الرقابة — «يغلق فوراً» (من/متى/ماذا/لمن).
    await _auditPermissionChange(
      action: 'role_created',
      target: name,
      details: 'permissions=$permissions; read_only=$readOnly; '
          'approval_limit_minor=$approvalLimitMinor',
    );
    return id;
  }

  /// تحديث أذونات دور قائم — الاسم لا يُمسّ (هوية الدور، والسندات
  /// المرجعية به تظل صحيحة). س408 (ج-1): والعلم يُحدّث معها بنداء
  /// واحد من الحوار ذاته (قرار س3) والحدث الرقابي يوثق قبل/بعد
  /// الأذون والعلم معاً.
  Future<void> updateRolePermissions(
      int roleId, String permissions,
      {bool? readOnly, Object? approvalLimitMinor = _keepCurrent}) async {
    // ن-28 (م7/س332): حرس محركي — وحدة الصلاحيات بدور الجلسة.
    await requireSessionModule('roles', 'تعديل الصلاحيات');
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعديل داخل وحدة الأدوار.
    await requireSessionAction('roles', kRolesEditKey);
    // س385 (UR-2): لا يُمَس كامل الصلاحيات بيد ناقصة — منح النجمة أو
    // المساس بدور قائم عليها (منحاً أو تجريداً) بيد كامل الوحدات
    // حصراً، ودور الجلسة نفسه كذلك (دورك ليس ذراعك — أخت حمايات س211
    // للمستخدمين لحقت بالأدوار).
    final target =
        await (select(roles)..where((t) => t.id.equals(roleId)))
            .getSingleOrNull();
    final sessionUser = await currentUser();
    final touchesFull = RolePermissions(permissions).isAll ||
        (target != null && RolePermissions(target.permissions).isAll);
    final touchesOwn = sessionUser != null &&
        target != null &&
        sessionUser.roleId == roleId;
    if (touchesFull) {
      await requireSessionAllModules('roles.touch_full');
    } else if (touchesOwn) {
      await requireSessionAllModules('roles.own_role_edit');
    }
    final newReadOnly = readOnly ?? target?.isReadOnly ?? false;
    // س410 (ج-3): السقف يحدَّث معها — الغائب يبقي القائم وnull يسقطه
    // (بلا سقف) — عرف _keepCurrent ذاته.
    final newLimit = approvalLimitMinor == _keepCurrent
        ? target?.approvalLimitMinor
        : approvalLimitMinor as int?;
    await (update(roles)..where((t) => t.id.equals(roleId))).write(
      RolesCompanion(
        permissions: Value(permissions),
        isReadOnly: Value(newReadOnly),
        approvalLimitMinor: Value(newLimit),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    // س385 (UR-2): حدث تدقيق بصيغة قبل/بعد — لا فعل أدوار بلا أثر.
    await recordSystemEvent(
      'role_permissions_updated',
      userId: await currentUserId(),
      payload: <String, Object?>{
        'role_id': roleId,
        'from': target?.permissions ?? '',
        'to': permissions,
        'read_only_from': target?.isReadOnly ?? false,
        'read_only_to': newReadOnly,
      },
    );
    // س408 (ج-1): سجل الرقابة — قبل/بعد الأذون والعلم معاً.
    await _auditPermissionChange(
      action: 'role_permissions_updated',
      target: target?.name ?? 'role#$roleId',
      details: 'from=${target?.permissions ?? ''}; to=$permissions; '
          'read_only=${target?.isReadOnly ?? false}>$newReadOnly',
    );
  }

  /// تعيين دور لمستخدم — تعديل الدور وحده، والحالة والبقية لا تُمسّ.
  Future<void> updateUserRole(int userId, int roleId) async {
    // ن-28 (م7/س332): حرس محركي — وحدة الصلاحيات بدور الجلسة.
    await requireSessionModule('roles', 'تعيين دور مستخدم');
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعيين داخل وحدة الأدوار.
    await requireSessionAction('roles', kRolesAssignKey);
    // س385 (UR-2): تغيير المستخدم دوره هو، أو إسناد دور قائم على
    // النجمة — بيد كامل الوحدات حصراً (دورك ليس ذراعك، والنجمة ليست
    // مما يوزع بيد ناقصة).
    final target =
        await (select(roles)..where((t) => t.id.equals(roleId)))
            .getSingleOrNull();
    final previousUser = await (select(appUsers)
          ..where((t) => t.id.equals(userId)))
        .getSingleOrNull();
    final previousRole = previousUser == null
        ? null
        : await (select(roles)
                  ..where((t) => t.id.equals(previousUser.roleId)))
            .getSingleOrNull();
    final sessionUser = await currentUser();
    final self = sessionUser != null && sessionUser.id == userId;
    final assignsFull =
        target != null && RolePermissions(target.permissions).isAll;
    if (self) {
      await requireSessionAllModules('roles.self_assign');
    } else if (assignsFull) {
      await requireSessionAllModules('roles.assign_full');
    }
    await (update(appUsers)..where((t) => t.id.equals(userId))).write(
      AppUsersCompanion(
        roleId: Value(roleId),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    // س385 (UR-2): حدث تدقيق — لا إسناد بلا أثر.
    await recordSystemEvent(
      'user_role_assigned',
      userId: await currentUserId(),
      payload: <String, Object?>{
        'target_user_id': userId,
        'role_id': roleId,
      },
    );
    // س408 (ج-1): سجل الرقابة — التعيين حدث رقابي صادق (لمن: المستخدم
    // بدخوله — ماذا: الدورين باسميهما قبل/بعد).
    await _auditPermissionChange(
      action: 'user_role_assigned',
      target: previousUser?.login ?? 'user#$userId',
      details: 'from=${previousRole?.name ?? ''}; to=${target?.name ?? ''}',
    );
  }

  /// إدراج طرف جديد بأعمدة الاصطلاح (D-055) — يعيد معرّف الصف (س-29).
  ///
  /// العملة تُستلم معبأة من الواجهة ولا تُقبل صفراً هنا حرساً ثانوياً بعد
  /// مدقق المجال (D-066). الهاتف والعنوان الفارغان يسجلان null — اختياريان
  /// (س-29). حد الائتمان null فراغ مشروع «بلا سقف» (س-34).
  Future<int> insertParty({
    required String number,
    required String name,
    required String kind,
    String? phone,
    String? address,
    required int defaultCurrencyId,
    int? creditLimitBaseMinor,
    int? paymentTermDays,

    /// D-286 (س272): الأطراف المُنشأة عاجلةً من مستند تُوسم للمتابعة
    /// (البطاقة الكاملة تُنشأ من شاشتها بلا وسم — الغائب صفر حرفاً).
    bool quickCreated = false,
  }) async {
    // س368 (الموجة المجمّعة دفعة الأمان 4): حرس محركي — إنشاء الطرف
    // بيد وحدة الأطراف بدور الجلسة (والجلسة الخالية تمر — عرف س332).
    await requireSessionModule('parties', 'إنشاء طرف جديد');
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل الوحدة.
    await requireSessionAction('parties', kPartiesCreateKey);
    assert(defaultCurrencyId > 0, 'D-066: عملة الطرف لا تصل فارغة أبداً');
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await into(parties).insert(
      PartiesCompanion.insert(
        number: number,
        name: sanitizeFreeName(name),
        kind: kind,
        // ن-42 (س322): الهاتف والعنوان يمران بالتنقية كالاسم — العلامات
        // غير المرئية (ومنها معزولات U+2066-2069) لا تخفى في حقول
        // الاتصال ما تخفيه في الأسماء (البحث والمطابقة).
        phone: Value(_nullIfBlank(sanitizeFreeName(phone ?? ''))),
        address: Value(_nullIfBlank(sanitizeFreeName(address ?? ''))),
        defaultCurrencyId: defaultCurrencyId,
        creditLimitBaseMinor: Value(creditLimitBaseMinor),
        paymentTermDays: Value(_positiveOrNull(paymentTermDays)),
        quickCreated: Value(quickCreated),
        isActive: true,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    // س410 (ج-3 — §11-7 أطراف المندوب): المحصور بأطرافه ما ينشئه يصير
    // طرفه (المندوب يفتح عميلاً فيلحق بنطاقه تلقائياً — بلا يد ثانية)
    // — والغير محصور والنجمة فلا صفوف أصلاً.
    final scope = await sessionPartyScope();
    if (scope != null) {
      final owner = (await sessionUser())!.id;
      await customStatement(
          'INSERT OR IGNORE INTO user_party_scope '
              '(user_id, party_id, uuid, created_at, updated_at) '
              'VALUES (?, ?, ?, ?, ?)',
          [owner, id, const Uuid().v4(), now, now]);
    }
    return id;
  }

  /// تحديث بيانات طرف — الرقم قابل للتعديل الآن بلفظ المالك (س50/1:
  /// «تمام» على عرض س50، س-155/D-153): المعاملات ترتبط بالمعرف الخفي
  /// `id` لا بالرقم الظاهر فتعديله آمن على التاريخ والذمم والتقارير،
  /// والتفرد محروس بالمدقق قبل الكتابة (نمط س-29 بالاستثناء النفس)
  /// وقيد UNIQUE حرس ثانوي من القاعدة. والاسم يعدل بحرية مع بقاء
  /// قاعدة المنع الحرفي (س-32/D-065). تخزينه null لحد الائتمان
  /// يعني إزالة السقف عمداً (س-34).
  Future<void> updatePartyDetails(
    Party party, {
    required String number,
    required String name,
    required String kind,
    String? phone,
    String? address,
    required int defaultCurrencyId,
    int? creditLimitBaseMinor,
    int? paymentTermDays,
  }) async {
    // س368: حرس محركي — تعديل بيانات الطرف بيد وحدة الأطراف.
    await requireSessionModule('parties', 'تعديل بيانات الطرف');
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعديل داخل الوحدة.
    await requireSessionAction('parties', kPartiesEditKey);
    assert(defaultCurrencyId > 0, 'D-066: عملة الطرف لا تصل فارغة أبداً');
    await (update(parties)..where((t) => t.id.equals(party.id))).write(
      PartiesCompanion(
        number: Value(number),
        name: Value(sanitizeFreeName(name)),
        kind: Value(kind),
        phone: Value(_nullIfBlank(sanitizeFreeName(phone ?? ''))),
        address: Value(_nullIfBlank(sanitizeFreeName(address ?? ''))),
        defaultCurrencyId: Value(defaultCurrencyId),
        creditLimitBaseMinor: Value(creditLimitBaseMinor),
        paymentTermDays: Value(_positiveOrNull(paymentTermDays)),
        // D-286 (س272): فتح البطاقة وحفظها استكمال — يسقط وسم العجالة.
        quickCreated: const Value(false),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// س-33: التعطيل والتفعيل بطي is_active حصراً — لا حذف فيزيائي ولا
  /// منطقي هنا: المستندات القائمة تبقى سليمة والطرف يبقى في كشفه
  /// وتقاريره، وإعادة التفعيل ممكنة متى شئت.
  Future<void> setPartyActive(int id, {required bool active}) async {
    // س409 (ج-2 — تدرج الإجراء س1): تفعيل الطرف وتعطيله فعل التعديل
    // داخل الوحدة — والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('parties', kPartiesEditKey);
    await (update(parties)..where((t) => t.id.equals(id))).write(
      PartiesCompanion(
        isActive: Value(active),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// اقتراح الرقم التالي آلياً (D-063/س-29): القراءة من هنا والحساب في
  /// المجال النقي (suggestNextPartyNumber) — مقترح قابل للتعديل قبل
  /// الحفظ حصراً.
  Future<String> nextPartyNumberSuggestion() async {
    final rows = await select(parties).get();
    return suggestNextPartyNumber(rows.map((r) => r.number));
  }

  String? _nullIfBlank(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();

  /// د6 (س175): الصفر والسالب يُخزَّنان null — الحد الأدنى ومدة
  /// السداد معناهما الحد الموجب حصراً، والفراغ مصدر صامت بالمتابعات
  /// فلا حد أدنى صفر يولد متابعة بلا معنى.
  int? _positiveOrNull(int? v) =>
      (v == null || v <= 0) ? null : v;

  /// إضافة وحدة قياس أساسية جديدة (F-031/س-41) — الاسم مقلم غير فارغ
  /// وفريد حرفياً (D-074، وقيد UNIQUE حرس ثانوي من القاعدة). إضافة حصراً
  /// في م1: لا تعديل ولا حذف ولا تعطيل (D-075). `is_base` ثابتة true
  /// بقيمتها الافتراضية حتى م2 (D-075).
  Future<int> insertUnit({required String name}) async {
    final clean = name.trim();
    assert(clean.isNotEmpty, 'اسم الوحدة إلزامي (F-031)');
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل وحدة القياس —
    // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('units', kUnitsCreateKey);
    final now = DateTime.now().millisecondsSinceEpoch;
    return into(units).insert(
      UnitsCompanion.insert(
        name: clean,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  /// إدراج صنف جديد بأعمدة الاصطلاح (D-055) — يعيد معرّف الصف (س-36).
  ///
  /// الكود والاسم مقلَّمان، والوحدة إلزامية (F-031) وعملة السعر معبأة من
  /// الواجهة ولا تُقبل صفراً حرساً ثانوياً بعد مدقق المجال (D-066
  /// الاصطلاح)، والأسعار بوحدات صغرى صحيحة لا تصل سالبة (س6). الكود لا
  /// يعدل بعد الحفظ (D-073) فلا مسار تحديث له أصلاً.
  Future<int> insertItem({
    required String sku,
    required String name,
    String? category,
    required String kind,
    required int baseUnitId,
    required int purchasePriceMinor,
    required int salePriceMinor,
    required int priceCurrencyId,

    /// الموجة 6 الدفعة 3/ب (D-305): تخصيص الضريبة للصنف — يتجاوز
    /// افتراض المنشأة (null = افتراضها) — مرجع نسبة معرّفة.
    int? defaultTaxId,
    int? unitGroupId,
    bool priceAuto = true,
    int? minQty,

    /// D-286 (س272): الصنوف المُنشأة عاجلةً من مستند تُوسم للمتابعة
    /// (البطاقة الكاملة تُنشأ من شاشتها بلا وسم — الغائب صفر حرفاً).
    bool quickCreated = false,
  }) async {
    // س368: حرس محركي — إنشاء الصنف بيد وحدة الأصناف بدور الجلسة.
    await requireSessionModule('items', 'إنشاء صنف جديد');
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل الوحدة.
    await requireSessionAction('items', kItemsCreateKey);
    assert(baseUnitId > 0, 'F-031: الوحدة الأساسية إلزامية');
    assert(priceCurrencyId > 0, 'D-066: عملة السعر لا تصل فارغة أبداً');
    assert(purchasePriceMinor >= 0 && salePriceMinor >= 0,
        'س6: لا سعر سالب — والصفر مشروع');
    final now = DateTime.now().millisecondsSinceEpoch;
    return into(items).insert(
      ItemsCompanion.insert(
        sku: sku.trim(),
        name: sanitizeFreeName(name),
        // IT-3 (س345 — م8-2): الفئة تنقّى كالاسم بالتخزين — حرس الحدود
        // (العلامات غير المرئية D-170) لا ينتظر الواجهة.
        category: Value(_nullIfBlank(sanitizeFreeName(category ?? ''))),
        kind: kind,
        baseUnitId: baseUnitId,
        purchasePriceMinor: purchasePriceMinor,
        salePriceMinor: salePriceMinor,
        priceCurrencyId: priceCurrencyId,
        // الموجة 6 الدفعة 3/ب (D-305): تخصيص الصنف مع إدراجه.
        defaultTaxId: Value(defaultTaxId),
        unitGroupId: Value(unitGroupId),
        priceAuto: Value(priceAuto),
        minQty: Value(_positiveOrNull(minQty)),
        quickCreated: Value(quickCreated),
        isActive: true,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  /// تحديث بيانات صنف — الكود قابل للتعديل الآن بلفظ المالك (س50/1:
  /// «تمام» على عرض س50، س-155/D-153): الفواتير ترتبط بمعرّفه الخفي
  /// `id` فتعديل الكود الظاهر آمن، والتفرد الحرفي بعد تقليم الفراغات
  /// محروس بالمدقق (س-39) وقيد UNIQUE حرس ثانوي. والبقية تعدل بحرية.
  Future<void> updateItemDetails(
    Item item, {
    required String sku,
    required String name,
    String? category,
    required String kind,
    required int baseUnitId,
    required int purchasePriceMinor,
    required int salePriceMinor,
    required int priceCurrencyId,

    /// الموجة 6 الدفعة 3/ب (D-305): تخصيص الضريبة — ب sentinel
    /// _keepCurrent عرف هذه الدالة (الغائب يبقي القائم وnull يرفعه).
    Object? defaultTaxId = _keepCurrent,
    Object? unitGroupId = _keepCurrent,
    bool? priceAuto,
    int? minQty,
  }) async {
    // س368: حرس محركي — تعديل بيانات الصنف بيد وحدة الأصناف.
    await requireSessionModule('items', 'تعديل بيانات الصنف');
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعديل داخل الوحدة.
    await requireSessionAction('items', kItemsEditKey);
    assert(baseUnitId > 0, 'F-031: الوحدة الأساسية إلزامية');
    assert(priceCurrencyId > 0, 'D-066: عملة السعر لا تصل فارغة أبداً');
    assert(purchasePriceMinor >= 0 && salePriceMinor >= 0,
        'س6: لا سعر سالب — والصفر مشروع');
    await (update(items)..where((t) => t.id.equals(item.id))).write(
      ItemsCompanion(
        sku: Value(sku.trim()),
        name: Value(sanitizeFreeName(name)),
        category: Value(_nullIfBlank(category)),
        kind: Value(kind),
        baseUnitId: Value(baseUnitId),
        purchasePriceMinor: Value(purchasePriceMinor),
        salePriceMinor: Value(salePriceMinor),
        priceCurrencyId: Value(priceCurrencyId),
        // الموجة 6 الدفعة 3/ب (D-305): تخصيص الصنف — الحارس نفسه
        // عرف unitGroupId (الغياب يبقي القائم وnull يرفعه).
        defaultTaxId: defaultTaxId == _keepCurrent
            ? const Value.absent()
            : Value(defaultTaxId as int?),
        unitGroupId: unitGroupId == _keepCurrent
            ? const Value.absent()
            : Value(unitGroupId as int?),
        priceAuto:
            priceAuto == null ? const Value.absent() : Value(priceAuto),
        minQty: Value(_positiveOrNull(minQty)),
        // D-286 (س272): فتح البطاقة وحفظها استكمال — يسقط وسم العجالة
        // فتخرج من متابعة «بطاقات غير مكتملة» بقلم من أكملها بيده.
        quickCreated: const Value(false),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// س-40: التعطيل والتفعيل بطي is_active حصراً — لا حذف فيزيائي ولا
  /// منطقي هنا: الصنف يبقى بكشفه وتقاريره والفواتير القائمة سليمة
  /// بإحالتها إلى معرفه، وإعادة التفعيل ممكنة متى شئت.
  Future<void> setItemActive(int id, {required bool active}) async {
    // س409 (ج-2 — تدرج الإجراء س1): تفعيل الصنف وتعطيله فعل التعديل
    // داخل الوحدة — والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('items', kItemsEditKey);
    await (update(items)..where((t) => t.id.equals(id))).write(
      ItemsCompanion(
        isActive: Value(active),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────
  // مجموعات التعبئة وأسعارها آلي — الدفعة 27 (F-032/F-033/F-208،
  // D-026/D-187). المرجع يُضاف ويُسمّى ولا يُحذف ولا يُعطّل (نمط
  // المراجع 03 §6-3 — الصنف قد يحيل)، والعامل يتجمد بعد الحركات
  // (F-033) والمسار الوحيد وحدة جديدة، والآلي يُشتق واليدوي يُكتب
  // (D-187) — والتخزين يحفظ ولا يحسب (الاشتقاق بمحرك المجال حصراً).
  // ─────────────────────────────────────────────────────────────────

  /// إدراج مجموعة تعبئة بمستوياتها الأولية — الاسم مقلم فريد حرفياً
  /// (D-074، قيد UNIQUE حرس ثانوي) والمستويات بفهرس التفرد (المجموعة،
  /// الاسم). العوامل الصحيحة من مدقق المجال (parseUnitGroupFactor)
  /// وحرساً ثانوياً هنا.
  Future<int> insertUnitGroup({
    required String name,
    List<({String name, int factor})> levels = const [],
  }) async {
    final clean = name.trim();
    assert(clean.isNotEmpty, 'اسم مجموعة التعبئة إلزامي (F-032)');
    assert(
        levels.every((l) => l.name.trim().isNotEmpty && l.factor >= 2),
        'F-032: المستوى باسمه وعامله ≥2');
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل وحدة القياس —
    // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('units', kUnitsCreateKey);
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      final id = await into(unitGroups).insert(
        UnitGroupsCompanion.insert(
          name: clean,
          uuid: const Uuid().v4(),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      for (final level in levels) {
        await _insertUnitGroupLevelRow(
            groupId: id, name: level.name, factor: level.factor, now: now);
      }
      return id;
    });
  }

  Future<int> _insertUnitGroupLevelRow({
    required int groupId,
    required String name,
    required int factor,
    required int now,
  }) {
    return into(unitGroupLevels).insert(
      UnitGroupLevelsCompanion.insert(
        groupId: groupId,
        name: name.trim(),
        factor: factor,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  /// إعادة تسمية مجموعة — التفرد الحرفي بالمدقق قبل الاستدعاء وقيد
  /// UNIQUE حرساً ثانوياً. التسمية لا تمس التاريخ فلا تجميد لها.
  Future<void> renameUnitGroup(int groupId, {required String name}) async {
    final clean = name.trim();
    assert(clean.isNotEmpty, 'الاسم إلزامي (F-032)');
    await (update(unitGroups)..where((t) => t.id.equals(groupId))).write(
      UnitGroupsCompanion(
        name: Value(clean),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// المجموعات مرتبة معجمياً بالاسم (D-074 نمط القوائم).
  Future<List<UnitGroup>> allUnitGroups() async {
    final rows = await select(unitGroups).get();
    return [...rows]..sort((a, b) => a.name.compareTo(b.name));
  }

  /// مستويات مجموعة مرتبة بالعامل تصاعدياً — ترتيب العرض الطبيعي.
  Future<List<UnitGroupLevel>> levelsOfGroup(int groupId) async {
    return (select(unitGroupLevels)
          ..where((t) => t.groupId.equals(groupId))
          ..orderBy([(t) => OrderingTerm.asc(t.factor)]))
        .get();
  }

  /// مستويات كل المجموعات دفعةً — خريطة شاشات الأصناف والترقية.
  Future<Map<int, List<UnitGroupLevel>>> allUnitGroupLevels() async {
    final rows = await (select(unitGroupLevels)
          ..orderBy([(t) => OrderingTerm.asc(t.factor)]))
        .get();
    final map = <int, List<UnitGroupLevel>>{};
    for (final r in rows) {
      (map[r.groupId] ??= []).add(r);
    }
    return map;
  }

  /// F-033 المسار الوحيد: وحدة جديدة تُضاف لمجموعة قائمة — في أي وقت
  /// (الإضافة لا تمس التاريخ فلا تجميد لها).
  Future<int> insertUnitGroupLevel({
    required int groupId,
    required String name,
    required int factor,
  }) async {
    assert(name.trim().isNotEmpty, 'اسم المستوى إلزامي');
    assert(factor >= 2, 'العامل ≥2 (الأساسية 1 بذاتها)');
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل وحدة القياس —
    // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('units', kUnitsCreateKey);
    return _insertUnitGroupLevelRow(
        groupId: groupId,
        name: name,
        factor: factor,
        now: DateTime.now().millisecondsSinceEpoch);
  }

  /// F-033: هل توجد حركات على أصناف المجموعة؟ الحركة حقيقية لا مسودة:
  /// حركة مخزون أو سطر فاتورة مرحّل — والمسودات لا تجمد، وجلسة العد
  /// الجارية بلا أثر لا تجمد (ترحيلها يصنع حركة تجمّد).
  Future<bool> unitGroupHasMovements(int groupId) async {
    final row = await customSelect(
      "SELECT ("
      "EXISTS(SELECT 1 FROM stock_moves sm "
      "JOIN items i ON i.id = sm.item_id WHERE i.unit_group_id = ?) "
      "OR EXISTS(SELECT 1 FROM invoice_lines il "
      "JOIN invoices inv ON inv.id = il.invoice_id "
      "JOIN items i ON i.id = il.item_id "
      "WHERE i.unit_group_id = ? AND inv.state = 'posted')"
      ") AS frozen",
      variables: [Variable.withInt(groupId), Variable.withInt(groupId)],
    ).getSingle();
    return (row.data['frozen'] as int) == 1;
  }

  /// تعديل مستوى قائم — التسمية حرة، والعامل بالحرس الوحيد (F-033):
  /// تجميد بعد الحركات برمي [UnitGroupFactorFrozenException] والمسار
  /// الوحيد وحدة جديدة. الواجهة تفحص التجمد سلفاً فتعطّل الخانة —
  /// والاستثناء حرس ثانوي للمسار المباشر.
  Future<void> updateUnitGroupLevel(
    int levelId, {
    String? name,
    int? factor,
  }) async {
    assert(name != null || factor != null, 'لا تعديل بلا تغيير');
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعديل داخل وحدة القياس —
    // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('units', kUnitsEditKey);
    if (factor != null) {
      final row = await (select(unitGroupLevels)
            ..where((t) => t.id.equals(levelId)))
          .getSingle();
      if (factor != row.factor && await unitGroupHasMovements(row.groupId)) {
        throw const UnitGroupFactorFrozenException();
      }
    }
    await (update(unitGroupLevels)..where((t) => t.id.equals(levelId)))
        .write(
      UnitGroupLevelsCompanion(
        name: name == null ? const Value.absent() : Value(name.trim()),
        factor: factor == null ? const Value.absent() : Value(factor),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// أسعار مستويات صنف — خريطة (معرّف المستوى) ← (بيع، شراء).
  /// (الاسم مُبعَّد عن getter الجدول المولد `itemLevelPrices` — درس
  /// تصادم الأسماء المولدة، نمط س78).
  Future<Map<int, (int, int)>> itemLevelPriceMap(int itemId) async {
    final rows = await (select(itemLevelPrices)
          ..where((t) => t.itemId.equals(itemId)))
        .get();
    return {
      for (final r in rows)
        r.levelId: (r.salePriceMinor, r.purchasePriceMinor),
    };
  }

  /// أسعار مستويات أصناف متعددة دفعةً — معاينة الرفع الجماعي (F-165).
  Future<Map<int, Map<int, (int, int)>>> itemLevelPricesForItems(
      List<int> itemIds) async {
    if (itemIds.isEmpty) return {};
    final rows = await (select(itemLevelPrices)
          ..where((t) => t.itemId.isIn(itemIds)))
        .get();
    final map = <int, Map<int, (int, int)>>{};
    for (final r in rows) {
      (map[r.itemId] ??= {})[r.levelId] =
          (r.salePriceMinor, r.purchasePriceMinor);
    }
    return map;
  }

  /// حفظ أسعار مستويات صنف — استبدال كامل بمعاملة واحدة (نمط اللقطة
  /// الموثق): الآلي يكتب الاشتقاقَ المحسوبَ بمحرك المجال، واليدوي يكتب
  /// المُدخل — ولقطة السعر في سطر المستند كما هي بلا مساس (D-187).
  Future<void> saveItemLevelPrices(
    int itemId,
    List<({int levelId, int salePriceMinor, int purchasePriceMinor})> rows,
  ) async {
    assert(
        rows.every((r) =>
            r.salePriceMinor >= 0 && r.purchasePriceMinor >= 0),
        'س6: لا سعر سالب — والصفر مشروع');
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      await (delete(itemLevelPrices)
            ..where((t) => t.itemId.equals(itemId)))
          .go();
      for (final r in rows) {
        await into(itemLevelPrices).insert(
          ItemLevelPricesCompanion.insert(
            itemId: itemId,
            levelId: r.levelId,
            salePriceMinor: r.salePriceMinor,
            purchasePriceMinor: r.purchasePriceMinor,
            uuid: const Uuid().v4(),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  // ─────────────────────────────────────────────────────────────────
  // وصفة التجميعي — الدفعة 28 (F-034/F-212): حفظ وقراءة بمدققين
  // (المجال ثم القاعدة) والرفض قبل الكتابة حصراً.
  // ─────────────────────────────────────────────────────────────────

  /// حفظ وصفة تجميعي — الاستبدال الكامل داخل معاملة (نمط
  /// saveItemLevelPrices) بعد مدققين: مدقق المجال (البنية والكميات
  /// والتكاليف والتكرار والذاتية — س-09) ثم مدقق القاعدة (الوجود
  /// والتفعيل والنوع: التجميعي صاحبها ومكوناتها بضاعة أو خدمة حصراً —
  /// لا تداخل) — فلا وصفة ناقصة تُخزن ولا استبدال جزئي.
  Future<void> saveBundleRecipe(
    int bundleItemId,
    List<BundleComponentDraft> components,
  ) async {
    final structural = validateBundleRecipeStructure(
      BundleRecipeDraft(bundleItemId: bundleItemId, components: components),
    );
    if (structural.isNotEmpty) {
      throw BundleValidationException(structural);
    }
    final errors = <BundleValidationError>[];
    final owner = await _itemByIdTx(bundleItemId);
    if (owner == null) {
      errors.add(BundleOwnerNotFound(bundleItemId));
    } else {
      final ownerLabel =
          itemDisplayLabel(owner['name'] as String, owner['sku'] as String);
      if ((owner['is_active'] as int) == 0) {
        errors.add(BundleOwnerInactive(ownerLabel));
      }
      if ((owner['kind'] as String) != 'bundle') {
        errors.add(BundleOwnerNotBundle(ownerLabel));
      }
    }
    for (var i = 0; i < components.length; i++) {
      final comp = await _itemByIdTx(components[i].componentItemId);
      if (comp == null) {
        errors.add(
            BundleComponentNotFound(i, components[i].componentItemId));
        continue;
      }
      final compLabel =
          itemDisplayLabel(comp['name'] as String, comp['sku'] as String);
      if ((comp['is_active'] as int) == 0) {
        errors.add(BundleComponentInactive(i, compLabel));
      }
      if ((comp['kind'] as String) == 'bundle') {
        errors.add(BundleComponentIsBundle(i, compLabel));
      }
      // خانة التكلفة للخدمة بالخيارين حصراً (F-212) — والبضاعة كلفتها
      // من مخزونها الحاكم لحظة الفك (F-034) فلا خانة تكلفة لها أبداً.
      if ((comp['kind'] as String) == 'good' &&
          components[i].costMinor != null) {
        errors.add(BundleComponentCostInvalid(i, components[i].costMinor));
      }
    }
    if (errors.isNotEmpty) throw BundleValidationException(errors);

    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      await (delete(bundleComponents)
            ..where((t) => t.bundleItemId.equals(bundleItemId)))
          .go();
      for (final c in components) {
        await into(bundleComponents).insert(
          BundleComponentsCompanion.insert(
            bundleItemId: bundleItemId,
            componentItemId: c.componentItemId,
            qtyBase: c.qtyBase,
            costMinor: Value(c.costMinor),
            uuid: const Uuid().v4(),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  /// وصفة تجميعي بمكوناتها — عرض محرر الوصفة ببطاقة الصنف: المكوّن
  /// باسمه وكوده ونوعه وكميته الوصفية وتكلفته الخدمية إن قُيمت (F-212).
  Future<List<BundleRecipeRow>> bundleRecipeByItem(int bundleItemId) async {
    final rows = await customSelect(
      'SELECT bc.component_item_id, bc.qty_base, bc.cost_minor, '
      'i.kind, i.sku, i.name '
      'FROM bundle_components bc '
      'JOIN items i ON i.id = bc.component_item_id '
      'WHERE bc.bundle_item_id = ?1 AND bc.is_deleted = 0 '
      'ORDER BY bc.id',
      variables: [Variable.withInt(bundleItemId)],
    ).get();
    return [
      for (final r in rows)
        BundleRecipeRow(
          componentItemId: r.data['component_item_id'] as int,
          qtyBase: r.data['qty_base'] as int,
          costMinor: r.data['cost_minor'] as int?,
          kind: r.data['kind'] as String,
          sku: r.data['sku'] as String,
          name: r.data['name'] as String,
        ),
    ];
  }

  // ─────────────────────────────────────────────────────────────────
  // صورة الصنف والباركود — دفعة (10) «الصور والباركود»
  // (س-123..س-132، D-118..D-126). الملفات نفسها تديرها الواجهة
  // (كتابة/حذف في مجلد بجوار القاعدة D-125) — والتخزين هنا يحمل
  // المسارين النسبيين وقراءات الباركود حصراً.
  // ─────────────────────────────────────────────────────────────────

  /// تثبيت مسارَي صورة صنف بعد كتابة الملفين (س-123) — المسارات نسبية
  /// لمجلد القاعدة كي تعمل بعد الاستعادة على أي جهاز بلا هجرة مسارات.
  Future<void> setItemImages(
    int itemId, {
    required String imageFile,
    required String imageThumb,
  }) async {
    await (update(items)..where((t) => t.id.equals(itemId))).write(
      ItemsCompanion(
        imageFile: Value(imageFile),
        imageThumb: Value(imageThumb),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// حذف صورة صنف بمطابقة (س-124: الحذف بمطابقة يمسح الحقل والملفين
  /// — ملفات المجلد بيد الواجهة).
  Future<void> clearItemImages(int itemId) async {
    await (update(items)..where((t) => t.id.equals(itemId))).write(
      ItemsCompanion(
        imageFile: const Value(null),
        imageThumb: const Value(null),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// س-131: إضافة رمز باركود لصنف — التفرد مضمون بالفهرس القائم
  /// (F-035) وholderBarcode قبل الاستدعاء يحمي برسالة الصنف الحامل
  /// بدل استثناء خام. أكثر من رمز للصنف مشروع تمهيداً لوحدات التعبئة
  /// (م2 — F-035).
  Future<int> insertItemBarcode({
    required int itemId,
    required String barcode,
  }) async {
    final clean = barcode.trim();
    assert(clean.isNotEmpty, 'الرمز إلزامي (س-131)');
    final now = DateTime.now().millisecondsSinceEpoch;
    return into(itemBarcodes).insert(
      ItemBarcodesCompanion.insert(
        itemId: itemId,
        barcode: clean,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  /// س-131: حذف رمز من بطاقة صنف — حذف فيزيائي لارتباط عرض لا حاجة
  /// لتاريخه (لا محاسبة على رمز)، والرمز الوحيد المتأثر هو هذا الصف.
  Future<void> deleteItemBarcode(int barcodeId) async {
    await (delete(itemBarcodes)..where((t) => t.id.equals(barcodeId))).go();
  }

  /// رموز صنف مرتبة — عرض قسم الباركود في البطاقة (س-131).
  Future<List<ItemBarcode>> barcodesOfItem(int itemId) async {
    return (select(itemBarcodes)
          ..where((t) => t.itemId.equals(itemId))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// صف حامل رمز مكرر — رسالة س-131 الحرفية: «الرمز مستخدم للصنف:
  /// <الاسم (الكود)>» — الاسم والكود من صنفه الحي (المعطل ما زال
  /// حاجزاً فاسمه وكوده محجوزان).
  ///
  /// س2 (موجة م8-1): الفرادة مطبَّعة والباركود كذلك — فالمطابقة
  /// الحرفية أولاً (مسار القارئ السريع)، وإن خلت فمسح مطبَّع واحد
  /// يوحد الأرقام العربية-الهندية واللاتينية (D-297) واللاتيني
  /// الصغير: الرمز المكتوب بأي لوحة يجد حامله، ولا صنفان برمز واحد
  /// بعد التوحيد.
  Future<BarcodeHolderRow?> barcodeHolder(String barcode) async {
    final rows = await customSelect(
      'SELECT b.id AS barcode_id, b.item_id AS item_id, '
      'i.sku AS sku, i.name AS name '
      'FROM item_barcodes b JOIN items i ON i.id = b.item_id '
      'WHERE b.barcode = ?1 AND b.is_deleted = 0 AND i.is_deleted = 0 '
      'LIMIT 1',
      variables: [Variable.withString(barcode.trim())],
    ).get();
    if (rows.isNotEmpty) {
      final r = rows.first;
      return BarcodeHolderRow(
        barcodeId: r.data['barcode_id'] as int,
        itemId: r.data['item_id'] as int,
        sku: r.data['sku'] as String,
        name: r.data['name'] as String,
      );
    }
    // المسار المطبَّع (س2): رموز الأحياء كلها تُقارن بعد التوحيد —
    // جدول الباركود صغير بحكمه (رموز عرض لا دفاتر) فالمسح الواحد
    // أدق وأرخص من فهرس مطبَّع يخزن ما لا يحتاج تخزيناً.
    final key = normalizedUniquenessKey(barcode);
    if (key.isEmpty) return null;
    final all = await customSelect(
      'SELECT b.id AS barcode_id, b.item_id AS item_id, '
      'i.sku AS sku, i.name AS name, b.barcode AS barcode '
      'FROM item_barcodes b JOIN items i ON i.id = b.item_id '
      'WHERE b.is_deleted = 0 AND i.is_deleted = 0 '
      'ORDER BY b.id',
    ).get();
    for (final r in all) {
      if (normalizedUniquenessKey(r.data['barcode'] as String) == key) {
        return BarcodeHolderRow(
          barcodeId: r.data['barcode_id'] as int,
          itemId: r.data['item_id'] as int,
          sku: r.data['sku'] as String,
          name: r.data['name'] as String,
        );
      }
    }
    return null;
  }

  /// س-132: فهرس الرموز كلها بمعرفات أصنافها — خانة بحث البنود
  /// (المطابقة الكاملة قارئ البلوتوث) وخانة اقتراحاتها.
  Future<Map<int, List<String>>> barcodeIndexByItem() async {
    final rows = await customSelect(
      'SELECT item_id, barcode FROM item_barcodes '
      'WHERE is_deleted = 0 ORDER BY id',
    ).get();
    final out = <int, List<String>>{};
    for (final r in rows) {
      out.putIfAbsent(r.data['item_id'] as int, () => []).add(
            r.data['barcode'] as String,
          );
    }
    return out;
  }

  /// س-132: صنف رمز كامل — الطريق المباشر للقارئ. null = رمز غير
  /// مرتبط بأي صنف (رسالة السيناريو الحرفية).
  Future<int?> itemIdByBarcode(String barcode) async {
    final rows = await customSelect(
      'SELECT item_id FROM item_barcodes '
      'WHERE barcode = ?1 AND is_deleted = 0 LIMIT 1',
      variables: [Variable.withString(barcode.trim())],
    ).get();
    return rows.isEmpty ? null : rows.first.data['item_id'] as int;
  }

  // ── س2 (موجة م8-1): فحص سلامة البيانات وإصلاح غير المنقّى بها ──

  /// فحص سلامة البيانات القائم (س2 — م8-1): الأصناف والوحدات
  /// والباركود الحية تُحقن للفحص النقي كما بالمخزون حرفاً — قراءة
  /// خالصة بلا أي كتابة؛ التقرير وصفي والقرار بعده للمالك.
  Future<DataIntegrityReport> dataIntegrityCheck() async {
    final itemRows = await customSelect(
      'SELECT id, sku, name, category FROM items WHERE is_deleted = 0',
    ).get();
    final unitRows = await customSelect(
      'SELECT id, name FROM units WHERE is_deleted = 0',
    ).get();
    final barcodeRows = await customSelect(
      'SELECT id, barcode FROM item_barcodes WHERE is_deleted = 0',
    ).get();
    return auditDataIntegrity(
      items: [
        for (final r in itemRows)
          IntegrityItemRow(
            id: r.data['id'] as int,
            sku: r.data['sku'] as String,
            name: r.data['name'] as String,
            category: r.data['category'] as String?,
          ),
      ],
      units: [
        for (final r in unitRows)
          IntegrityUnitRow(
            id: r.data['id'] as int,
            name: r.data['name'] as String,
          ),
      ],
      barcodes: [
        for (final r in barcodeRows)
          IntegrityBarcodeRow(
            id: r.data['id'] as int,
            barcode: r.data['barcode'] as String,
          ),
      ],
    );
  }

  /// إصلاح البيانات غير المنقّاة (س2 — م8-1) — **بموافقة المالك**
  /// (بوابة الواجهة حرساً أول): كل حقل وصفه الفحص يُكتب منقّى
  /// بـ[deepCleanStoredName] ذاتها — فلا يُصلَح ما لم يُفتَّش ولا
  /// يُفتَّش ما لا يُصلَح. معاملة واحدة كل-أو-لا شيء، وحدث نظام
  /// يوثق العدادات.
  ///
  /// المكرر بعد التوحيد لا يُمس هنا: دمج الأصناف والوحدات والرموز
  /// مساس بتاريخها المالي فقراره بيد المالك بطاقةً بطاقة — والحقول
  /// التي كانت تنقيتها ستطابق قيمة قائمة (فهرس فريد حرفي) تُترك
  /// وتُعد [DataIntegrityFixResult.skippedCollisions] فلا يُصنع
  /// تصادم آلياً.
  Future<DataIntegrityFixResult> dataIntegrityFix({
    int? userId,
  }) {
    return transaction(() async {
      var itemFields = 0;
      var unitNames = 0;
      var barcodes = 0;
      var skipped = 0;

      // الأصناف — الاسم والفئة والكود حقلًا حقلًا؛ الكود ينقّى أيضاً
      // لأن ما يُجرَّد علاماتٌ لا تُرى أصلاً وما يبقى هو ما كان
      // يراه صاحبه دائماً (D-073 يحفظ هوية الكود لا غبار لصق به).
      // (المتغير itemRows لا يظلل جدول items — عرف التنفيذ القائم.)
      final itemRows = await customSelect(
        'SELECT id, sku, name, category FROM items WHERE is_deleted = 0',
      ).get();
      final liveSkus = <String>{
        for (final r in itemRows) r.data['sku'] as String,
      };
      // أسماء قائمة خام — حارس اسم الصنف: تنقية تخلق تطابقاً حرفياً
      // مع اسم قائم تُترك (لا فهرس فريد حرفي للاسم بالجدول فالحارس
      // هنا يمنع صناعة تكرار حرفي جديد — رفيقها بالمكرر قرار المالك).
      final liveItemNames = <String>{
        for (final r in itemRows) r.data['name'] as String,
      };
      for (final r in itemRows) {
        final id = r.data['id'] as int;
        final rawSku = r.data['sku'] as String;
        final rawName = r.data['name'] as String;
        final rawCategory = r.data['category'] as String?;
        final cleanSku = deepCleanStoredName(rawSku);
        final cleanName = deepCleanStoredName(rawName);
        final cleanCategory =
            rawCategory == null ? null : deepCleanStoredName(rawCategory);
        // تصادم الكود المنقّى مع كود قائم حرفي: يُترك بقرار المالك
        // (رفيقه بالمكرر) — فهرس sku الفريد الحرفي حارس.
        final skuCollides = cleanSku != rawSku && liveSkus.contains(cleanSku);
        if (skuCollides) skipped++;
        // وتصادم الاسم المنقّى مع اسم قائم خام يُترك كذلك — فلا يُصنع
        // تكرار حرفي جديد آلياً (س2/م8-1: المكرر بقرار المالك).
        final nameCollides =
            cleanName != rawName && liveItemNames.contains(cleanName);
        if (nameCollides) skipped++;
        final skuChanged = cleanSku != rawSku && !skuCollides;
        final nameChanged = cleanName != rawName && !nameCollides;
        // الفئة: rawCategory غير الفارغ يضمن cleanCategory غير فارغ (التنقية
        // لا تفرّغ إلا فراغاً) فاختبار الفراغ بالشرط نفسه — بلا تأكيد !
        // يبتغي التحذير unnecessary_non_null_assertion بمحلل SDK 3.14.4.
        final categoryChanged =
            rawCategory != null && cleanCategory != rawCategory;
        if (skuChanged) itemFields++;
        if (nameChanged) itemFields++;
        if (categoryChanged) itemFields++;
        if (skuChanged || nameChanged || categoryChanged) {
          await (update(items)..where((t) => t.id.equals(id))).write(
            ItemsCompanion(
              sku: skuChanged ? Value(cleanSku) : const Value.absent(),
              name: nameChanged ? Value(cleanName) : const Value.absent(),
              category: categoryChanged && cleanCategory != null
                  ? Value(cleanCategory)
                  : const Value.absent(),
              updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
            ),
          );
        }
      }

      // الوحدات — الاسم وحده؛ اسم units فريد حرفياً بالمخطط.
      final unitRows = await customSelect(
        'SELECT id, name FROM units WHERE is_deleted = 0',
      ).get();
      final liveUnitNames = <String>{
        for (final r in unitRows) r.data['name'] as String,
      };
      for (final r in unitRows) {
        final id = r.data['id'] as int;
        final raw = r.data['name'] as String;
        final clean = deepCleanStoredName(raw);
        if (clean == raw) continue;
        if (liveUnitNames.contains(clean)) {
          skipped++;
          continue;
        }
        await (update(units)..where((t) => t.id.equals(id))).write(
          UnitsCompanion(
            name: Value(clean),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
        );
        unitNames++;
      }

      // الباركود — الرمز وحده؛ فهرس barcode الفريد الحرفي حارس.
      final barcodeRows = await customSelect(
        'SELECT id, barcode FROM item_barcodes WHERE is_deleted = 0',
      ).get();
      final liveBarcodes = <String>{
        for (final r in barcodeRows) r.data['barcode'] as String,
      };
      for (final r in barcodeRows) {
        final id = r.data['id'] as int;
        final raw = r.data['barcode'] as String;
        final clean = deepCleanStoredName(raw);
        if (clean == raw) continue;
        if (liveBarcodes.contains(clean)) {
          skipped++;
          continue;
        }
        await (update(itemBarcodes)..where((t) => t.id.equals(id))).write(
          ItemBarcodesCompanion(
            barcode: Value(clean),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
        );
        barcodes++;
      }

      final result = DataIntegrityFixResult(
        itemFields: itemFields,
        unitNames: unitNames,
        barcodes: barcodes,
        skippedCollisions: skipped,
      );
      // الحدث يوثق كتابةً وقعت — فالإصلاح الفارغ (فحص بلا مخالفات)
      // لا يسجل حدثاً فارغاً.
      if (result.total > 0 || result.skippedCollisions > 0) {
        await recordSystemEvent('data_integrity_fixed', userId: userId,
            payload: <String, Object?>{
              'item_fields': result.itemFields,
              'unit_names': result.unitNames,
              'barcodes': result.barcodes,
              'skipped_collisions': result.skippedCollisions,
            });
      }
      return result;
    });
  }

  // ── الدفعة 23 (D-183): F-146 اقتراحات الإدخال وF-165 الترقية
  // الجماعية — قراءتا اقتراح بنمط customSelect القائم، وكتابة ترقية
  // معاملة واحدة. بلا أحداث اتفاقاً مع updateItemDetails: تفاصيل
  // الأصناف بلا أحداث حتى مرحلة المزامنة (08).

  /// عدادات تداول الأطراف لاقتراح «الأكثر تداولاً» (F-146): فواتير
  /// مرحّلة من عائلة الجهة كاملة (المردود تداول حقيقي) منذ تاريخ ISO
  /// حصراً، والأطراف وحدها من لها طرف أصلاً.
  Future<Map<int, int>> partyUsageCounts({
    required bool salesSide,
    required String sinceIso,
  }) async {
    final kinds = salesSide
        ? "('sale','sale_return')"
        : "('purchase','purchase_return')";
    final rows = await customSelect(
      'SELECT party_id AS pid, COUNT(*) AS c FROM invoices '
      // «المرحّل» بلسان batch22 الموثق: ليس مسودة — فالتوزيع يغيّر
      // الحالة إلى paid/partially_paid (س-156/D-154) وكلها مرحّلة.
      "WHERE state <> 'draft' AND party_id IS NOT NULL AND is_deleted = 0 "
      'AND kind IN $kinds AND invoice_date >= ?1 '
      'GROUP BY party_id',
      variables: [Variable.withString(sinceIso)],
    ).get();
    return {
      for (final r in rows)
        if (r.data['pid'] != null) r.data['pid'] as int: r.data['c'] as int,
    };
  }

  /// أسعار الصنف مع طرف (F-146 → D-287 بس272 → D-293 بس274 → D-296
  /// بس275): من فواتير عائلة الجهة المرحّلة بأسعار موجبة حصراً، والأحدث
  /// فوزاً (أول ظهور بعد الترتيب التنازلي) — **آخر ثلاثة حصراً للعرض**
  /// (بكلمة المالك بس272 «يمكن عرض آخر 3 أسعار مع كمياتها وتواريخها
  /// فقط» — وأما «كل التاريخ» فكان جوابه لاحتساب أسعار الشراء أساساً
  /// للربح التقديري (D-296) لا لعرض أسعار البيع تحت السطر: «فهذا قتل
  /// للشاشة وهدر للوظيفة التي وضعت لأجلها» بلفظه) — وأحدثها أولاً.
  /// قراءة لا كتابة — الافتراضي الآن سعر البطاقة (D-287) والاختيار من
  /// القائمة بنقرة صريحة أو بخيار التبنّي.
  Future<Map<int, List<LastPriceSuggestion>>> lastPricesForParty({
    required int partyId,
    required bool salesSide,
  }) async {
    // ن-69 (م8-4) — «تبنّي آخر سعر» يُصلَح وهو مطفأ (D-287 بس272:
    // الافتراضي سعر البطاقة والتفعيل بكلمة المالك):
    // (1) لا مردودات — سعر المردود سعرُ أصله المردود لا صفقة
    // سعرة جديدة، فالقائمة من البيع/الشراء حصراً (كانت تدخلهما
    // بلسان س-108/D-107 القديم «بيع ومردوده ← اتجاه البيع»);
    // (2) الأحدث بالتاريخ لا بالمعرف — فاتورة دخلت بعد أخرى أحدث
    // تاريخاً لا تصير «الأحدث» (الترتيب التاريخ فالمعرف عاصم
    // للتزامن)؛
    // (3) الاقتراح يحمل عملة مستنده وعامل تعبئة سطره — فلا يُلصق
    // رقم الليرة في فاتورة دولار ولا سعر الكرتونة في سطر أساسي
    // (الحارس بمنع التبنّي عند اختلاف اللسان — أدناه بالواجهة —
    // والقائمة اليدوية للعرض والاختيار الصريح كما كانت D-278).
    final kinds = salesSide ? "('sale')" : "('purchase')";
    final rows = await customSelect(
      // س251/D-278 (بكلمة المالك «أوافق مع استبدال رقم الفاتورة
      // بالكمية»): الكمية تجلب بدل الرقم — بوحدة الإدخال وقت السطر
      // (عامل المستوى مجمّد بسطره — والقديم قبله بلا عامل فعامله
      // الواحد الأصيل) فوحدة الكمية ووحدة السعر واحدة.
      'SELECT il.item_id AS item_id, il.unit_price_minor AS price_minor, '
      'il.qty_base AS qty_base, '
      'COALESCE(il.factor_at_entry, 1) AS factor, '
      'inv.currency_id AS currency_id, '
      'inv.invoice_date AS doc_date '
      'FROM invoice_lines il JOIN invoices inv ON inv.id = il.invoice_id '
      // «المرحّل» = ليس مسودة (درس البذرة: التوزيع يغيّر الحالة).
      "WHERE inv.party_id = ?1 AND inv.state <> 'draft' AND inv.kind IN $kinds "
      'AND il.unit_price_minor > 0 '
      'AND inv.is_deleted = 0 AND il.is_deleted = 0 '
      'ORDER BY inv.invoice_date DESC, inv.id DESC, il.id DESC',
      variables: [Variable.withInt(partyId)],
    ).get();
    final out = <int, List<LastPriceSuggestion>>{};
    for (final r in rows) {
      final itemId = r.data['item_id'] as int;
      final list = out.putIfAbsent(itemId, () => []);
      // D-296 (س275): سقف «آخر ثلاثة» يعود للعرض — ناسخ فتح D-293
      // (الصفوف بعده تتخطى فلا تُجمع — والتاريخ كله بلا سقف صار لأساس
      // احتساب أسعار الشراء بمجاميع تاريخ الشراء لا للعرض هنا).
      if (list.length >= 3) continue;
      final factor = (r.data['factor'] as int) > 0
          ? (r.data['factor'] as int)
          : 1;
      final qtyBase = r.data['qty_base'] as int;
      final qty = qtyBase ~/ factor;
      final date = (r.data['doc_date'] as String?) ?? '';
      list.add(LastPriceSuggestion(
        itemId: itemId,
        priceMinor: r.data['price_minor'] as int,
        qty: qty,
        currencyId: r.data['currency_id'] as int,
        factor: factor,
        date: date,
        docLabel: 'الكمية $qty بتاريخ $date',
      ));
    }
    return out;
  }

  /// س275 (D-296 — بكلمة المالك «عندما كنت أتحدث عن التاريخ بلا سقف كنت
/// أقصد احتساب أسعار الشراء، وهو محور تلك المحادثة») وس276 (D-300 —
/// بجوابه على تجربة 0.308 «أعرض أربعة أرقام: حسب التكلفة الوسطي/آخر
/// شراء/أعلى شراء/أدنى شراء»): مجاميع تاريخ الشراء لكل صنف من المرحّل
/// **كله بلا سقف** — الشراء يُخصم منه مردوده (الصافي ما دُفع فعلاً)
/// بصافي قيمة الأسطر المرحّلة بالأساسية (line_total_base_minor بعد
/// الخصومات كافة) وكميته الأساسية (**الوسطي** — أساس D-296 بعرفه)،
/// وأسس «آخر/أعلى/أدنى شراء» من أسطر الشراء حصراً: قيمة سطر الشراء
/// الأحدث وكميته الأساسية خامَّين (التقريب بيد المجال)، وأقصى/أدنى كلفة
/// وحدة فعلية بين الأسطر (صافي قيمة السطر ÷ كميته الأساسية — كسر
/// حقيقي يقرّبه المجال وحده). السطر الحر والسطري بسعر صفري خارجان
/// (س6 «بلا سعر بعد» لا يُحتسب سعر شراء — عرف D-287 بالقائمة ذاته)
/// والمسودة خارج حصتها. قراءة لا كتابة — والحساب بمحرك المجال
/// (purchaseCostBasesMinor) لا هنا: التخزين يجمع ولا يقرر.
  Future<Map<int, PurchaseHistoryTotals>> purchaseHistoryTotalsByItem(
      {int? itemId}) async {
    // D-310/D-312 (الموجة 6 الدفعة 3): الصنف الواحد اختيارٌ اختياري —
    // بطاقة الصنف تقرأ كلفيتها المشتقة الحية لنفسها بلا مسح التاريخ
    // كله (والغيابُ كلُّ الأصناف كما كان لمحرر الفاتورة حرفاً).
    final itemFilter = itemId == null ? '' : 'AND il.item_id = ? ';
    final itemVar =
        itemId == null ? const <Variable<int>>[] : [Variable.withInt(itemId)];
    final rows = await customSelect(
      'SELECT il.item_id AS item_id, '
      "SUM(CASE WHEN inv.kind = 'purchase' THEN il.line_total_base_minor "
      "ELSE -il.line_total_base_minor END) AS spend, "
      "SUM(CASE WHEN inv.kind = 'purchase' THEN il.qty_base "
      "ELSE -il.qty_base END) AS qty "
      'FROM invoice_lines il JOIN invoices inv ON inv.id = il.invoice_id '
      "WHERE inv.state <> 'draft' AND inv.kind IN ('purchase','purchase_return') "
      'AND il.unit_price_minor > 0 AND il.is_free = 0 '
      'AND inv.is_deleted = 0 AND il.is_deleted = 0 '
      '$itemFilter'
      'GROUP BY il.item_id',
      variables: itemVar,
    ).get();
    final out = {
      for (final r in rows)
        r.data['item_id'] as int: PurchaseHistoryTotals(
          spendBaseMinor: r.data['spend'] as int,
          qtyBase: r.data['qty'] as int,
        ),
    };
    // D-300 (س276): أسس «آخر/أعلى/أدنى شراء» من أسطر الشراء حصراً —
    // كلفة الوحدة الفعلية لكل سطر (صافي قيمته ÷ كميته الأساسية)، وآخر
    // سطر بترتيب الأحدث المعتمد (inv.id DESC ثم il.id DESC — عرف
    // lastPricesForParty ذاته)، فأقصى الكلف وأدناها بين الأسطر —
    // والتخزين يجمع الخام ولا يقرر تقريباً (المجال يقربه بس7).
    final basisRows = await customSelect(
      'SELECT item_id, MAX(unit_cost) AS max_cost, MIN(unit_cost) AS min_cost, '
      'MAX(CASE WHEN rn = 1 THEN line_total END) AS last_total, '
      'MAX(CASE WHEN rn = 1 THEN qty_base END) AS last_qty '
      'FROM ('
      'SELECT il.item_id AS item_id, il.line_total_base_minor AS line_total, '
      'il.qty_base AS qty_base, '
      'CAST(il.line_total_base_minor AS REAL) / il.qty_base AS unit_cost, '
      'ROW_NUMBER() OVER (PARTITION BY il.item_id '
      'ORDER BY inv.id DESC, il.id DESC) AS rn '
      'FROM invoice_lines il JOIN invoices inv ON inv.id = il.invoice_id '
      "WHERE inv.state <> 'draft' AND inv.kind = 'purchase' "
      'AND il.unit_price_minor > 0 AND il.is_free = 0 '
      'AND inv.is_deleted = 0 AND il.is_deleted = 0 '
      'AND il.qty_base > 0 AND il.line_total_base_minor > 0 '
      '$itemFilter'
      ') GROUP BY item_id',
      variables: itemVar,
    ).get();
    for (final r in basisRows) {
      final basisItemId = r.data['item_id'] as int;
      out.update(
        basisItemId,
        (t) => t.copyWithBases(
          lastLineTotalBaseMinor: r.data['last_total'] as int?,
          lastLineQtyBase: (r.data['last_qty'] as int?) ?? 0,
          highestLineUnitCostBase: r.data['max_cost'] as double?,
          lowestLineUnitCostBase: r.data['min_cost'] as double?,
        ),
        ifAbsent: () => PurchaseHistoryTotals(
          spendBaseMinor: 0,
          qtyBase: 0,
          lastLineTotalBaseMinor: r.data['last_total'] as int?,
          lastLineQtyBase: (r.data['last_qty'] as int?) ?? 0,
          highestLineUnitCostBase: r.data['max_cost'] as double?,
          lowestLineUnitCostBase: r.data['min_cost'] as double?,
        ),
      );
    }
    return out;
  }

/// تنفيذ الترقية الجماعية (F-165) — معاملة واحدة تُحدّث الحقول
  /// المستهدفة بقيمها المحسوبة سلفاً بالمعاينة. الحساب في المجال
  /// والكتابة هنا حصراً — التخزين يحفظ ولا يقرر — والحقل غير المستهدف
  /// بلا Presence فلا يُمس إطلاقاً. ومستويات التعبئة (تقاطع
  /// F-165/D-187) تُكتب بقيمها المحسوبة ذاتها مع صيانة الحقل غير
  /// المستهدف لكل مستوى من صفه القائم فلا يضيع يدويٌّ محفوظ.
  Future<void> applyBulkPriceUpdates(
      List<BulkPriceUpdateRow> updates) async {
    assert(updates.every((u) =>
        (u.newSalePriceMinor == null || u.newSalePriceMinor! >= 0) &&
        (u.newPurchasePriceMinor == null || u.newPurchasePriceMinor! >= 0)),
        'س6: لا سعر سالب');
    assert(
        updates.every((u) => u.levels.every((l) =>
            (l.newSalePriceMinor == null || l.newSalePriceMinor! >= 0) &&
            (l.newPurchasePriceMinor == null ||
                l.newPurchasePriceMinor! >= 0))),
        'س6: لا سعر سالب بالمستويات');
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      await batch((b) {
        for (final u in updates) {
          b.update(
            items,
            ItemsCompanion(
              salePriceMinor: u.newSalePriceMinor == null
                  ? const Value.absent()
                  : Value(u.newSalePriceMinor!),
              purchasePriceMinor: u.newPurchasePriceMinor == null
                  ? const Value.absent()
                  : Value(u.newPurchasePriceMinor!),
              updatedAt: Value(now),
            ),
            where: ($ItemsTable t) => t.id.equals(u.itemId),
          );
        }
      });
      // مستويات التعبئة — استبدال الصفوف المستهدفة حصراً، والحقل غير
      // المستهدف لكل مستوى يُحفظ من صفه القائم فلا قيمة يدوية تضيع.
      for (final u in updates) {
        for (final l in u.levels) {
          final existing = await (select(itemLevelPrices)
                ..where((t) =>
                    t.itemId.equals(u.itemId) & t.levelId.equals(l.levelId)))
              .getSingleOrNull();
          final sale = l.newSalePriceMinor ??
              existing?.salePriceMinor ??
              0;
          final purchase = l.newPurchasePriceMinor ??
              existing?.purchasePriceMinor ??
              0;
          await (delete(itemLevelPrices)..where((t) =>
                  t.itemId.equals(u.itemId) & t.levelId.equals(l.levelId)))
              .go();
          await into(itemLevelPrices).insert(
            ItemLevelPricesCompanion.insert(
              itemId: u.itemId,
              levelId: l.levelId,
              salePriceMinor: sale,
              purchasePriceMinor: purchase,
              uuid: const Uuid().v4(),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
      }
    });
  }

  // ─────────────────────────────────────────────────────────────────
  // قلب الدفتر — دفعة م1 الثالثة (س-42..س-50، D-076..D-078 معروضة):
  // المُشغِّلات الحواجز + البذر + المحرك (مسودة/ترحيل/عكس/حذف مسودة)
  // + القارئات النقية التي تمرر الحساب للمجال (التخزين يحفظ ولا يقرر).
  // ─────────────────────────────────────────────────────────────────

  /// بذر خط القاعدة المحاسبي (س-42): الدليل الافتراضي حرفاً من 03 §3
  /// («الدليل إعداد لا كود» — 07 §1.6)، والدفاتر الخمسة بنيةً جاهزة
  /// (D-076)، وسنة «الآن» بفتراتها الشهرية الافتراضية المفتوحة (D-027).
  /// كل شطر فاحص الفراغ ذاته فالبذر آمن التكرار، والترتيب الهرمي للدليل
  /// (كل أب يسبق أبناءه — كما في 03) هو ما يجعل خريطة الأكواد تصلح أباً.
  Future<void> _seedAccountingBaseline() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final existingAccounts = await select(accounts).get();
    if (existingAccounts.isEmpty) {
      final codeToId = <String, int>{};
      for (final spec in defaultChartOfAccounts) {
        assert(
            spec.parentCode == null || codeToId.containsKey(spec.parentCode),
            'ترتيب الدليل الهرمي: كل أب يسبق أبناءه (${spec.code})');
        final id = await into(accounts).insert(
          AccountsCompanion.insert(
            code: spec.code,
            name: spec.name,
            type: spec.type.name,
            normalSide: spec.effectiveNormalSide.name,
            parentId:
                Value(spec.parentCode == null ? null : codeToId[spec.parentCode!]),
            isLeaf: spec.isLeaf,
            isActive: spec.isActive,
            uuid: const Uuid().v4(),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
        codeToId[spec.code] = id;
      }
    }
    final existingJournals = await select(journals).get();
    if (existingJournals.isEmpty) {
      for (final spec in defaultJournals) {
        await into(journals).insert(
          JournalsCompanion.insert(
            code: spec.code,
            name: spec.name,
            kind: spec.kind.name,
            uuid: const Uuid().v4(),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }
    }
    final existingYears = await select(fiscalYears).get();
    if (existingYears.isEmpty) {
      final year = DateTime.now().year;
      final yearId = await into(fiscalYears).insert(
        FiscalYearsCompanion.insert(
          name: year.toString(),
          startDateText: '$year-01-01',
          endDateText: '$year-12-31',
          state: 'open',
          uuid: const Uuid().v4(),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      for (var month = 1; month <= 12; month++) {
        final mm = month.toString().padLeft(2, '0');
        final lastDay = DateTime(year, month + 1, 0).day;
        await into(periods).insert(
          PeriodsCompanion.insert(
            fiscalYearId: yearId,
            startDateText: '$year-$mm-01',
            endDateText: '$year-$mm-${lastDay.toString().padLeft(2, '0')}',
            state: 'open',
            uuid: const Uuid().v4(),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }
    }
  }



  /// س-43: إنشاء قيد مسودة متوازن — المدقق حرس التخزين الثاني بعد مدقق
  /// الواجهة: لا مسار يكتب قيداً غير مدقق (07 §1.1). القيد وأسطره وحدثه
  /// («created» بلقطته) معاملة واحدة (07 §2.4).
  Future<int> createMoveDraft({
    required int journalId,
    required String dateText,
    String? narration,
    String? refDocType,
    int? refDocId,
    required List<MoveLineDraft> lines,
  }) async {
    // ن-28 (م7/س332): حرس محركي — القيد اليدوي بوحدة الدفتر حصراً
    // (مسار المستندات الداخلي بالشطر الخاص داخل معاملاتها لا يمر
    // من هنا فلا يتأثر).
    await requireSessionModule('ledger', 'القيد اليدوي');
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل وحدة الدفتر.
    await requireSessionAction('ledger', kLedgerCreateKey);
    final draft = MoveDraft(
      journalId: journalId,
      dateText: dateText,
      narration: narration,
      refDocType: refDocType,
      refDocId: refDocId,
      lines: lines,
    );
    final errors =
        validateMoveDraft(draft, index: LedgerAccountIndex.build(
            await allLedgerAccounts()));
    if (errors.isNotEmpty) {
      throw LedgerValidationException(errors);
    }
    return transaction(() => _insertMoveDraftWithinTx(draft));
  }

  /// الشطر الداخلي لإدراج مسودة قيد — يُستدعى داخل معاملة قائمة حصراً:
  /// محرك الفواتير (دفعة 4) يعيد استخدامه داخل معاملة الترحيل الواحدة
  /// فلا مسار يكتب قيداً خارج هذا الشطر (D-079). حقول العملات (F-174)
  /// تُملأ من مستنداتها واليدوية تتركها فارغة.

  /// س-46/س-47: ترحيل المسودة — المحرك الحاكم (07 §1.1): المدقق الحاكم
  /// (قواعد المسودة + الفترة المفتوحة — 07 §1.5)، والترقيم المركزي داخل
  /// المعاملة ذاتها فلا رقم يُصدر بلا قيد مكتوب (07 §1.9/§2.4)، والحاجز
  /// الثاني مُشغِّلات القاعدة تتحقق عند كتابة الحالة، وأي رفض يتراجع كل
  /// شيء. والحدث «posted» بلقطة القيد المرحّل في المعاملة نفسها.
  Future<int> postMove(int moveId) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل الترحيل داخل وحدة الدفتر —
    // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('ledger', kLedgerPostKey);
    return transaction(() => _postMoveWithinTx(moveId,
        sequenceKind: ledgerMoveSequenceKind));
  }

  /// تقدّم عدّاد تسلسل مركزي داخل معاملة قائمة — يعيد الرقم التالي
  /// ويكتبه في المعاملة ذاتها فلا رقم يُصدر بلا قيد مكتوب ولا عدّاد
  /// يُلمس بلا ترحيل ناجح (07 §1.9/§2.4). مشترك بين القيود اليدوية
  /// وقيود المستندات المولدة (D-080 معروض).

  /// الشطر الداخلي للترحيل — داخل معاملة قائمة حصراً (المرجع نفسه):
  /// [sequenceKind] نوع التسلسل المركزي (قيود يدوية move_general وقيود
  /// المستندات من دفتر جهتها — D-080 معروض).
  ///
  /// [bypassClosedPeriod] استثناءٌ محركي موثق حصراً لقيود الإقفال
  /// السنوي الثلاثة (الدفعة 32/س-21): تُرحَّل بتاريخ ذي الحجة داخل
  /// فترتها المقفلة لأنها جزء من عملية الإقفال ذاتها — فلا مسار موازٍ
  /// ولا قيد يُكتب خارج المحرك، والحاجز الباقي كاملٌ: الفترة يجب أن
  /// توجد أصلاً (MoveNoPeriod باقٍ) والتوازن والترقيم والتجميد
  /// والمُشغِّلات كما هي. القيود العادية لا تلمسه أبداً.

  /// س-48: مسودة العكس لقيد مرحّل (07 §1.3) — الأسطر نفسها بجانبين
  /// متقابلين، والوصف الافتراضي «عكس قيد …» بالرقم المخزن كما هو (قديم
  /// «2026/000001» أو جديد «26000001» — D-169) والمرجع محفوظ
  /// (ref_doc_type='move'). تُنشأ مسودةً بكل حواجز الإنشاء ثم يرحّلها
  /// المحرك نفسه (postMove) فلا مسار عكس بلا فحص. وأي محاولة عكس قيد
  /// غير مرحّل رفض صريح — العكس للمرحّل وحده.
  Future<int> createReversalDraft(
    int postedMoveId, {
    required String reversalDateText,
    String? narration,
  }) async {
    // س409 (ج-2 — تدرج الإجراء س1): مسودة العكس إنشاء قيد (باب الدفتر).
    await requireSessionAction('ledger', kLedgerCreateKey);
    final original = await (select(moves)
          ..where((t) => t.id.equals(postedMoveId)))
        .getSingleOrNull();
    if (original == null) {
      throw StateError('لا قيد بالمعرف $postedMoveId');
    }
    if (original.state != 'posted') {
      throw StateError('العكس يقتصر على قيد مرحّل (07 §1.3)');
    }
    final lineRows = await (select(moveLines)
          ..where((t) => t.moveId.equals(postedMoveId)))
        .get();
    final reversal = buildReversalMoveDraft(
      journalId: original.journalId,
      originalLines: [
        // ن-29 (س323): الصف الأصلي يُمرَّر كاملاً — الطرف والعملة
        // والمبلغ ولقطة السعر — فلا يسقطها العكس بعد اليوم.
        for (final l in lineRows)
          LedgerLine(
            moveId: l.moveId,
            accountId: l.accountId,
            debitMinor: l.debitMinor,
            creditMinor: l.creditMinor,
            partyId: l.partyId,
            currencyId: l.currencyId,
            amountMinor: l.amountMinor,
            fxRate: l.fxRate,
          )
      ],
      originalLabel: original.number,
      reversalDateText: reversalDateText,
      originalMoveId: postedMoveId,
      narration: narration,
    );
    final moveId = await createMoveDraft(
      journalId: reversal.journalId,
      dateText: reversal.dateText,
      narration: reversal.narration,
      refDocType: reversal.refDocType,
      refDocId: reversal.refDocId,
      lines: reversal.lines,
    );
    await _recordMoveEvent(moveId: moveId, action: 'reversal_created');
    return moveId;
  }

  /// حذف مسودة (07 §1.3: «حذف المسودات مسموح») — باللقطة كاملة في سجل
  /// الأحداث (السجل يوثق حتى إلغاء المسودات) والمرحّل مستحيل الحذف
  /// حرساً هنا ومشغلاً في القاعدة (05 §7-4).
  Future<void> deleteMoveDraft(int moveId) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل الحذف داخل وحدة الدفتر —
    // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('ledger', kLedgerDeleteKey);
    return transaction(() async {
      final moveRow = await (select(moves)
            ..where((t) => t.id.equals(moveId)))
          .getSingleOrNull();
      if (moveRow == null) return;
      if (moveRow.state == 'posted') {
        throw StateError(
            'حذف القيد المرحّل مستحيل — التصحيح بقيد عكس (07 §1.3)');
      }
      final snapshot = await _moveSnapshot(moveId);
      await (delete(moveLines)..where((t) => t.moveId.equals(moveId))).go();
      await (delete(moves)..where((t) => t.id.equals(moveId))).go();
      await into(events).insert(
        EventsCompanion.insert(
          eventAt: DateTime.now().millisecondsSinceEpoch,
          deviceId: await deviceId(),
          entityType: 'move',
          entityId: Value(moveId),
          action: 'draft_deleted',
          payload: await sealLogText(snapshot),
          uuid: const Uuid().v4(),
        ),
      );
    });
  }

  /// قراءة الحسابات بترتيب أكوادها (1، 11، 111، 1111 — فرز الدليل
  /// المعجمي الصحيح) بصورتها النقية — التخزين يقرأ ولا يحسب.
  Future<List<AccountInfo>> allLedgerAccounts() async {
    final rows = await (select(accounts)
          ..orderBy([(t) => OrderingTerm(expression: t.code)]))
        .get();
    return [
      for (final r in rows)
        AccountInfo(
          id: r.id,
          code: r.code,
          name: r.name,
          type: AccountType.values.byName(r.type),
          normalSide: NormalSide.values.byName(r.normalSide),
          parentId: r.parentId,
          isLeaf: r.isLeaf,
          isActive: r.isActive,
        )
    ];
  }

  /// أسطر القيود المرحّلة (واختيارياً حساب واحد) — المواد الخام للرصيد
  /// والميزان، والحساب للمجال (computeAccountBalance/trialBalanceTotals).
  Future<List<LedgerLine>> postedLedgerLines({int? accountId}) async {
    final rows = await customSelect(
      "SELECT l.move_id AS move_id, l.account_id AS account_id, "
      "l.debit_minor AS debit_minor, l.credit_minor AS credit_minor "
      "FROM move_lines l JOIN moves m ON m.id = l.move_id "
      "WHERE m.state = 'posted'" +
          (accountId == null ? '' : ' AND l.account_id = ?'),
      variables: accountId == null
          ? const <Variable>[]
          : <Variable>[Variable.withInt(accountId)],
    ).get();
    return [
      for (final r in rows)
        LedgerLine(
          moveId: r.data['move_id'] as int,
          accountId: r.data['account_id'] as int,
          debitMinor: r.data['debit_minor'] as int,
          creditMinor: r.data['credit_minor'] as int,
        )
    ];
  }

  /// رصيد حساب ورقي بالاتجاه الطبيعي من المرحّل حصراً (س-50) — القراءة
  /// هنا والحساب بدالة المجال النقية ذاتها المستعملة بالاختبارات.
  Future<int> accountBalanceOf(int accountId) async {
    final accountRow = await (select(accounts)
          ..where((t) => t.id.equals(accountId)))
        .getSingle();
    final accountInfo = AccountInfo(
      id: accountRow.id,
      code: accountRow.code,
      name: accountRow.name,
      type: AccountType.values.byName(accountRow.type),
      normalSide: NormalSide.values.byName(accountRow.normalSide),
      parentId: accountRow.parentId,
      isLeaf: accountRow.isLeaf,
      isActive: accountRow.isActive,
    );
    return computeAccountBalance(
      await postedLedgerLines(accountId: accountId),
      accountInfo,
    );
  }

  /// مجاميع ميزان المراجعة الافتراضي من المرحّل حصراً (س-50) — والحساب
  /// بدالة المجال النقية ذاتها.
  Future<(int, int)> trialBalanceTotalsOf() async {
    return trialBalanceTotals(await postedLedgerLines());
  }

  /// فحص الثوابت الآلي الكامل (F-006، 07 §1.10، D-067) — دفعة إغلاق
  /// النواة (س37). سبعة فحوص قراءةً خالصة لا تكتب شيئاً ولا ترمي
  /// استثناءً: الخرق يُجمع في التقرير ولا يُعالج هنا (الخرق يعالجه
  /// المالك بيد المحاسب، والفحص صاحب الإيقاف هو مدققات المحرك
  /// ومُشغِّلات الحواجز أثناء الكتابة). يُستدعى من بطاقة الإعدادات
  /// بيد المالك ومن الرئيسية افتتاحياً صامتاً (D-099 معروض).
  Future<IntegrityReport> integrityCheckReport() async {
    final violations = <IntegrityViolation>[];

    // T1 — توازن القيود المرحّلة: مجموع المدين يساوي الدائن في كل
    // قيد مرحّل (المُشغِّل يحرس الانتقال والفحص يكشف أي طعن خارجي).
    final unbalanced = await customSelect(
      'SELECT m.number AS number, '
      'SUM(l.debit_minor) AS d, SUM(l.credit_minor) AS c '
      'FROM moves m JOIN move_lines l ON l.move_id = m.id '
      "WHERE m.state = 'posted' AND m.is_deleted = 0 "
      'GROUP BY m.id HAVING d <> c',
    ).get();
    for (final r in unbalanced) {
      violations.add(IntegrityViolation(
        checkCode: 'T1',
        detail: 'القيد ${r.data['number']} — مدين ${r.data['d']} '
            'لا يساوي دائن ${r.data['c']}',
      ));
    }

    // T2 — عدم سالبية المخزون: كمية أو قيمة سالبة في أرصدة المخزون.
    final negativeStock = await customSelect(
      'SELECT item_id, warehouse_id, qty_base, total_value_minor '
      'FROM stock_balances WHERE qty_base < 0 OR total_value_minor < 0',
    ).get();
    for (final r in negativeStock) {
      violations.add(IntegrityViolation(
        checkCode: 'T2',
        detail: 'صنف #${r.data['item_id']} بمستودع '
            '#${r.data['warehouse_id']} — كمية ${r.data['qty_base']} '
            'وقيمة ${r.data['total_value_minor']}',
      ));
    }

    // T3 — لا حركة صندوق يتيمة: كل حركة صندوق بمستند مرحّل (فاتورة أو
    // سند أو تحويل أو تسوية) — الحركة اليتيمة بلا مستند مرحّل خرق N-009.
    final orphanMoves = await customSelect(
      'SELECT COUNT(*) AS n FROM cash_movements cm '
      'WHERE cm.is_deleted = 0 AND NOT ('
      "  (cm.ref_doc_type = 'invoice' AND EXISTS ("
      '    SELECT 1 FROM invoices i WHERE i.id = cm.ref_doc_id '
      "    AND i.state IN ('posted', 'paid', 'partially_paid'))) OR "
      "  (cm.ref_doc_type = 'voucher' AND EXISTS ("
      '    SELECT 1 FROM vouchers v WHERE v.id = cm.ref_doc_id '
      "    AND v.state = 'posted')) OR "
      "  (cm.ref_doc_type = 'box_transfer' AND EXISTS ("
      '    SELECT 1 FROM box_transfers b WHERE b.id = cm.ref_doc_id '
      "    AND b.state = 'posted')) OR "
      "  (cm.ref_doc_type = 'cash_adjustment' AND EXISTS ("
      '    SELECT 1 FROM cash_adjustments a WHERE a.id = cm.ref_doc_id '
      "    AND a.state = 'posted')))",
    ).get();
    final orphanCount = orphanMoves.first.data['n'] as int;
    if (orphanCount > 0) {
      violations.add(IntegrityViolation(
        checkCode: 'T3',
        detail: '$orphanCount حركة صندوق بلا مستند مرحّل',
      ));
    }

    // T4 — كل فاتورة مرحّلة لها قيد مرتبط (ref_doc_type/ref_doc_id).
    final unlinkedInvoices = await customSelect(
      'SELECT i.number AS number FROM invoices i '
      "WHERE i.state IN ('posted', 'paid', 'partially_paid') "
      'AND NOT EXISTS ('
      '  SELECT 1 FROM moves m WHERE m.ref_doc_type = \'invoice\' '
      '  AND m.ref_doc_id = i.id AND m.state = \'posted\')',
    ).get();
    for (final r in unlinkedInvoices) {
      violations.add(IntegrityViolation(
        checkCode: 'T4',
        detail: 'الفاتورة ${r.data['number']} مرحّلة بلا قيد مرتبط',
      ));
    }

    // M1 — مطابقة D-067 الأولى: رصيد كل حساب صندوق (111x) في الدفتر =
    // رصيد الصندوق المحسوب (الافتتاحي + الداخل − الخارج).
    final boxes = await customSelect(
      'SELECT b.id AS box_id, b.name AS name, b.account_id AS account_id '
      'FROM cash_boxes b WHERE b.is_deleted = 0 ORDER BY b.id',
    ).get();
    for (final r in boxes) {
      final boxId = r.data['box_id'] as int;
      final ledger = await accountBalanceOf(r.data['account_id'] as int);
      final box = await _cashBoxBalanceTx(boxId);
      if (ledger != box) {
        violations.add(IntegrityViolation(
          checkCode: 'M1',
          detail: 'الصندوق «${r.data['name']}» — الدفتر $ledger '
              'لا يساوي الصندوق $box',
        ));
      }
    }

    // M2 — مطابقة D-067 الثانية: رصيد حساب المخزون 113 = قيمة المخزون
    // المحسوبة من stock_balances (total_value_minor).
    final stock113 = await customSelect(
      "SELECT id FROM accounts WHERE code = '113'",
    ).get();
    if (stock113.isNotEmpty) {
      final ledger = await accountBalanceOf(stock113.first.data['id'] as int);
      final inventoryRow = await customSelect(
        'SELECT COALESCE(SUM(total_value_minor), 0) AS v FROM stock_balances',
      ).get();
      final inventory = inventoryRow.first.data['v'] as int;
      if (ledger != inventory) {
        violations.add(IntegrityViolation(
          checkCode: 'M2',
          detail: 'حساب 113 في الدفتر $ledger لا يساوي قيمة المخزون $inventory',
        ));
      }
    }

    // M3 — مطابقة D-067 الثالثة: رصيدا حسابَي السيطرة 112/211 في
    // الدفتر = مجموع أرصدة الأطراف عليهما — وبحث الحوامل اليتيمة:
    // سطر ذمة بلا طرف أو بطرف غائب ينكسر به التجميع فخرق قائم.
    final orphanPartyLines = await customSelect(
      'SELECT COUNT(*) AS n FROM move_lines ml '
      'JOIN moves m ON m.id = ml.move_id '
      'JOIN accounts a ON a.id = ml.account_id '
      "WHERE m.state = 'posted' AND a.code IN ('112', '211') "
      'AND (ml.party_id IS NULL OR NOT EXISTS ('
      '  SELECT 1 FROM parties p WHERE p.id = ml.party_id))',
    ).get();
    final orphanPartyCount = orphanPartyLines.first.data['n'] as int;
    if (orphanPartyCount > 0) {
      violations.add(IntegrityViolation(
        checkCode: 'M3',
        detail: '$orphanPartyCount سطر ذمة بلا طرف صحيح على 112/211',
      ));
    }
    final controlCodes = <String>['112', '211'];
    for (final code in controlCodes) {
      // المجموع الخام (مدين − دائن) على الجهتين — موحّد الصيغة حتى لا
      // يرفع حساب 211 (دائن الطبيعة) خرقاً كاذباً بالاتجاه الطبيعي.
      final ledgerRow = await customSelect(
        'SELECT COALESCE(SUM(l.debit_minor) - SUM(l.credit_minor), 0) AS s '
        'FROM move_lines l '
        'JOIN moves m ON m.id = l.move_id '
        'JOIN accounts a ON a.id = l.account_id '
        "WHERE m.state = 'posted' AND a.code = ?",
        variables: [Variable.withString(code)],
      ).get();
      final ledger = ledgerRow.first.data['s'] as int;
      final partySum = await customSelect(
        'SELECT COALESCE(SUM(net), 0) AS s FROM ('
        'SELECT SUM(ml.debit_minor) - SUM(ml.credit_minor) AS net '
        'FROM move_lines ml '
        'JOIN moves m ON m.id = ml.move_id '
        'JOIN accounts a ON a.id = ml.account_id '
        "WHERE m.state = 'posted' AND a.code = ? "
        'AND ml.party_id IS NOT NULL '
        'GROUP BY ml.party_id)',
        variables: [Variable.withString(code)],
      ).get();
      final parties = partySum.first.data['s'] as int;
      if (ledger != parties) {
        violations.add(IntegrityViolation(
          checkCode: 'M3',
          detail: 'حساب $code في الدفتر $ledger لا يساوي مجموع الأطراف '
              '$parties',
        ));
      }
    }

    return IntegrityReport(violations);
  }

/// بذر دفعة الفواتير (س-51): العملتان ببنيتهما (F-120/D-070 — الأساسية
/// SYP والدولار بجانبها لا غير قبل م3)، والمستودع الواحد (05 §3.3)،
/// والصندوق الرئيسي على حساب 1111 (03 §3). كل شطر فاحص الفراغ ذاته
/// فالبذر آمن التكرار.
Future<void> _seedInvoiceBaseline() async {
  final now = DateTime.now().millisecondsSinceEpoch;
  if ((await customSelect('SELECT id FROM currencies').get()).isEmpty) {
    for (final spec in const [
      ('SYP', 'ليرة سورية', 2, 1),
      ('USD', 'دولار أمريكي', 2, 0),
    ]) {
      await customStatement(
        'INSERT INTO currencies (code, name, minor_units, is_base, uuid, '
        'created_at, updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, 0)',
        [spec.$1, spec.$2, spec.$3, spec.$4, const Uuid().v4(), now, now],
      );
    }
  }
  if ((await customSelect('SELECT id FROM warehouses').get()).isEmpty) {
    await customStatement(
      'INSERT INTO warehouses (name, is_active, uuid, created_at, '
      'updated_at, is_deleted) VALUES (?, 1, ?, ?, ?, 0)',
      ['المستودع الرئيسي', const Uuid().v4(), now, now],
    );
  }
  if ((await customSelect('SELECT id FROM cash_boxes').get()).isEmpty) {
    final mainAccount = await customSelect(
      "SELECT id FROM accounts WHERE code = '1111'",
    ).get();
    assert(mainAccount.isNotEmpty, 'حساب الصندوق الرئيسي 1111 من البذر');
    if (mainAccount.isNotEmpty) {
      await customStatement(
        'INSERT INTO cash_boxes (name, currency_id, account_id, '
        'opening_balance_base_minor, uuid, created_at, updated_at, '
        'is_deleted) VALUES (?, 1, ?, 0, ?, ?, ?, 0)',
        [
          'الصندوق الرئيسي',
          mainAccount.first.data['id'] as int,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
  }
}

/// الحساب بالكود من الدليل المزروع (03 §4: أكواد خريطة العمليات) —
/// الغياب يرمي صريحاً لأن الدليل إعداد والكود المعتمد مرجع الخريطة.



// ═══════════════════════════════════════════════════════════════
// p3 (س146 — خط التشفير المرحلة الثالثة): إحكام سجلي الأحداث والأخطاء
// ═══════════════════════════════════════════════════════════════

/// p3: مفتاح ملح اشتقاق مفتاح سجلات هذه القاعدة — app_meta بعرف
/// مفاتيح النظام المعفى (D-055). قيمة القاعدة تُولد عشوائياً أول
/// مرة فتختلف بين الأجهزة (نسختا قاعدة لا تتطابقا بايتات حتى لو
/// تطابقت أحداثهما)، وهي بيانات نظام لا سر عمومي.
static const String p3LogSaltMetaKey = 'p3_log_salt';

/// p3: مشفر السجلات الوحيد — الجذر والسياق والذاكرة بداخله
/// (منبع واحد لا تكرار، عرف المنبع الموحد الموثق).
///
/// د11 الجزء الثاني (س230/D-225): الجذر بجذر الجهاز من الخزنة —
/// يُحقن من بواني القاعدة ([logRootKey]: الإنتاج يحمله من LogRootVault
/// بخزنة الجهاز عند الافتتاح قبل أي ترحيلة أو كتابة، والاختبارات
/// بجذورها الخاصة)، وغائبه الجذر الإرثي المضمّن انخفاضاً موثقاً
/// (نمط مواد النسخ عينه) — ختماً وقراءةً كالقائم قبل س230، والقراءة
/// الإرثية تبقى بجذرها المضمّن إلى الأبد (LogCipher.open).
final LogCipher _p3LogCipher;

/// p3: ملح هذه القاعدة — يُزرع أول نداء (randomblob بالSQL) ويُقرأ
/// بعده؛ الغائب يُزرع والقائم يُعاد كما هو (آمن التكرار).
Future<String> p3LogSalt() async {
  final existing = await (select(appMeta)
        ..where((t) => t.key.equals(p3LogSaltMetaKey)))
      .get();
  if (existing.isNotEmpty && existing.first.value.isNotEmpty) {
    return existing.first.value;
  }
  await customStatement(
      "INSERT OR IGNORE INTO app_meta (key, value) "
      "VALUES ('$p3LogSaltMetaKey', lower(hex(randomblob(16))))");
  final grown = await (select(appMeta)
        ..where((t) => t.key.equals(p3LogSaltMetaKey)))
      .get();
  return grown.first.value;
}

/// p3: ختم نص سجل (حمولة JSON حدث أو رسالة/سياق خطأ) بالغلاف
/// المعتمد `dq3log1:` — AES-256-GCM لكل سجل بنونس عشوائي فلا نمط
/// يتكرر بين سجلات حكما متشابهة. يُستدعى قبل كل كتابة بالسجلين.
Future<String> sealLogText(String text) async {
  return _p3LogCipher.seal(text, await p3LogSalt());
}

/// p3: فك غلاف نص سجل — النص الخام بلا بادئة يمر كما هو (سجلات ما
/// قبل الإحكام عرف التوافق الرجعي)، والعبث يكسر وسم GCM فترمى
/// LogCipherIntegrityException (DQ-1108) قبل تسليم أي نص.
Future<String> openLogText(String text) async {
  return _p3LogCipher.open(text, await p3LogSalt());
}

/// p3: ختم سجلات ما قبل v28 عند الترقية — الأحداث القائمة حمولاتها
/// JSON صريح وسجل الأخطاء رسائله وسياقه نص صريح، فتُختم كلها هنا
/// قبل إنشاء الحواجز (الترحيلة تستعمل UPDATE بلا مساس ثم يقفل
/// الباب). آمنة التكرار: المختوم بالبادئة يُتخطى بلا تمييز ثانٍ.
Future<void> _sealLegacyLogRows() async {
  final salt = await p3LogSalt();
  final eventRows =
      await customSelect('SELECT id, payload FROM events').get();
  for (final r in eventRows) {
    final payload = r.data['payload'] as String;
    if (payload.startsWith(LogCipher.envelopePrefix)) continue;
    await customStatement(
        'UPDATE events SET payload = ? WHERE id = ?',
        [await _p3LogCipher.seal(payload, salt), r.data['id'] as int]);
  }
  final errorRows = await customSelect(
      'SELECT id, message, context FROM error_log').get();
  for (final r in errorRows) {
    final id = r.data['id'] as int;
    final message = r.data['message'] as String;
    final context = r.data['context'] as String?;
    if (!message.startsWith(LogCipher.envelopePrefix)) {
      await customStatement(
          'UPDATE error_log SET message = ? WHERE id = ?',
          [await _p3LogCipher.seal(message, salt), id]);
    }
    if (context != null && !context.startsWith(LogCipher.envelopePrefix)) {
      await customStatement(
          'UPDATE error_log SET context = ? WHERE id = ?',
          [await _p3LogCipher.seal(context, salt), id]);
    }
  }
}

/// p3/س230 (د11 الجزء الثاني): عبارات سقوط حواجز السجلين — منبع واحد
/// تستهلكه ترحيلات drift (بالأصناف أدناه) ومسار إعادة ختم السجلات
/// الخام بالنسخ الاحتياطية (sqlite3 خام بapplyRestore) فلا تفرّق
/// كلمتان عن الحاجز ذاته مهما تعددت الواجهات.
static const List<String> logGuardsDropSql = [
  'DROP TRIGGER IF EXISTS trg_events_no_update',
  'DROP TRIGGER IF EXISTS trg_events_no_delete',
  'DROP TRIGGER IF EXISTS trg_error_log_no_update',
  'DROP TRIGGER IF EXISTS trg_error_log_no_delete',
];

/// p3/س230: عبارات إنشاء حاجزي الإلحاق الرباعي — المنبع الموحد ذاته
/// (الرسائل برموز خريطة الأخطاء DQ-1119..DQ-1122 حرفاً).
static const List<String> logGuardsCreateSql = [
  'CREATE TRIGGER IF NOT EXISTS trg_events_no_update '
      'BEFORE UPDATE ON events BEGIN '
      "SELECT RAISE(ABORT, 'سجل الأحداث إلحاقي — التعديل مرفوض (DQ-1119)'); END",
  'CREATE TRIGGER IF NOT EXISTS trg_events_no_delete '
      'BEFORE DELETE ON events BEGIN '
      "SELECT RAISE(ABORT, 'سجل الأحداث إلحاقي — الحذف مرفوض (DQ-1120)'); END",
  'CREATE TRIGGER IF NOT EXISTS trg_error_log_no_update '
      'BEFORE UPDATE ON error_log BEGIN '
      "SELECT RAISE(ABORT, 'سجل الأخطاء إلحاقي — التعديل مرفوض (DQ-1121)'); END",
  'CREATE TRIGGER IF NOT EXISTS trg_error_log_no_delete '
      'BEFORE DELETE ON error_log BEGIN '
      "SELECT RAISE(ABORT, 'سجل الأخطاء إلحاقي — الحذف مرفوض (DQ-1122)'); END",
];

/// p3: سقوط الحواجز — تستدعيها الترحيلة قبل الختم (الوصول الهجين:
/// حاجزٌ من جلسة سابقة لا يسد ختم القائمة) وبناة الحاجز أولاً
/// (نمط س107: الدروب قبل CREATE فالإعادة تعريف موثقة لا تخمين).
Future<void> _dropLogGuards() async {
  for (final sql in logGuardsDropSql) {
    await customStatement(sql);
  }
}

/// p3: حاجزا الإلحاق الرباعي — BEFORE UPDATE/DELETE على السجلين
/// يرفضان بأمر صريح: سجل الأحداث append-only بعقده الموثق (D-067:
/// لا يُعدل ولا يُحذف ولا يُعاد بناؤه) وسجل الأخطاء بعرف س107 نفسه.
/// الانضباط كان عادة كود — وبهذا يصير عتاد القاعدة ذاته: أي أداة
/// خارجية أو شيفرة مستقبلية تصطدم بالرفض قبل أن تمس بايتاً. آمنة
/// التكرار أي مسار وصول (createAll أو الترقية أو جلسة سابقة): الدروب
/// أولاً بنمط س107 الموثق (إعادة تعريف موثقة لا تخمين) ثم الإنشاء.
Future<void> _createLogGuards() async {
  await _dropLogGuards();
  for (final sql in logGuardsCreateSql) {
    await customStatement(sql);
  }
}

/// العملات المزروعة (F-120/D-070: الأساسية والدولار قبل م3).
Future<List<CurrencyRow>> currenciesOf() async {
  final rows = await customSelect(
    'SELECT id, code, name, minor_units, is_base FROM currencies '
    'WHERE is_deleted = 0 ORDER BY id',
  ).get();
  return [
    for (final r in rows)
      CurrencyRow(
        id: r.data['id'] as int,
        code: r.data['code'] as String,
        name: r.data['name'] as String,
        minorUnits: r.data['minor_units'] as int,
        isBase: (r.data['is_base'] as int) == 1,
      ),
  ];
}

/// ن-91 (م10): كود العملة الأساسية الحية — لسان عمود العملة المستقل
/// بتصدير التقارير (المبالغ أرقام الشاشة حرفاً F-166 والعملة تُسمّى
/// بصفها) — ويعود null بلا أساسية فالعمود «—» صادق. مصدر واحد لا
/// تكراراً (روح ن-40: من يطلب كود الأساسية يقرؤه من هنا).
Future<String?> baseCurrencyCode() async {
  final rows = await customSelect(
    'SELECT code FROM currencies WHERE is_base = 1 AND is_deleted = 0 '
    'ORDER BY id LIMIT 1',
  ).get();
  return rows.isEmpty ? null : rows.first.data['code'] as String;
}

// ═══ الدفعة 34 — تعدد العملات الفعلي (F-120/F-121/F-124، D-194) ═══
// الإدارة الكاملة بلا مساس بالبنية القائمة من م1 (D-070/F-122/F-123):
// إضافة عملات جديدة حصراً — لا تعديل بعد الحفظ — والتعطيل بحرستيه
// (الأساسية محمية والمرجعية مرفوضة)، وأسعار الصرف التاريخية مجمدة
// بطبقة القاعدة (لا تعديل لسعر محفوظ أبداً — F-121)، وتقرير مراكز
// العملات بقيمه المخزنة حصراً بلا أي حساب صرف جديد (F-124).

/// إضافة عملة جديدة (F-120/D-194) — المدقق البنيوي في المجال
/// (validateCurrencySpec) والفحص هنا على ما خُزّن: تفرد الكود مطلق
/// بالحي والمعطل معاً لأن اللقطات التاريخية تحيل إلى الكود لا إلى
/// الصف، والحقول محفوظة كما كتبت أول مرة فلا تعديل بعد الحفظ
/// (نمط المرجع الدائم 03 §6-3).
Future<int> currenciesAdd({
  required String code,
  required String name,
  required int minorUnits,
}) async {
  // س410 (ج-3 — §11-9): كتابة العملة بباب وحدتها — والقراءة فقط
  // ترفض كتابتها (امتداد حرس س408 لمسارها).
  await requireSessionModule('currencies', moduleLabels['currencies']!);
  final existingCodes = <String>{
    for (final r in (await customSelect('SELECT code FROM currencies').get()))
      normalizeCurrencyCode(r.data['code'] as String),
  };
  final errors = validateCurrencySpec(
    CurrencySpec(code: code, name: name, minorUnits: minorUnits),
    existingCodes: existingCodes,
  );
  if (errors.isNotEmpty) {
    throw StateError('عملة غير سليمة — ${errors.first.runtimeType}');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await customStatement(
    'INSERT INTO currencies (code, name, minor_units, is_base, uuid, '
    'created_at, updated_at, is_deleted) VALUES (?, ?, ?, 0, ?, ?, ?, 0)',
    [
      normalizeCurrencyCode(code),
      name.trim(),
      minorUnits,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  return (await customSelect('SELECT last_insert_rowid() AS id').getSingle())
      .data['id'] as int;
}

/// عدّ مراجع العملة القائمة (س383 — م-0-4/CR-5): كل جدول يحمل
/// معرفها يحسب مرجعاً — والفواتير والسندات والصناديق والأطراف
/// والقيود وأسعار الأصناف **والعروض والأوامر** (كانت الأخيرتان خارج
/// الفحص فكانت عملة عليها عرض مفتوح تُعطَّل بنقرة عمياء). باب عمومي
/// يقرأه حوار التعطيل فيذكر المراجع قبل أي التزام.
Future<int> currenciesReferenceCount(int currencyId) async {
  var refs = 0;
  for (final (table, column) in _currencyReferenceTables) {
    final r = await customSelect(
      'SELECT COUNT(*) AS c FROM "$table" WHERE "$column" = ?',
      variables: [Variable.withInt(currencyId)],
    ).getSingle();
    refs += r.data['c'] as int;
  }
  return refs;
}

/// جداول مراجع العملة (س383 — م-0-4/CR-5): العروض والأوامر دخلت
/// الفحص — مستند حي بعملتها مرجع قائم كالفاتورة سواء بسواء.
static const List<(String, String)> _currencyReferenceTables = [
  ('invoices', 'currency_id'),
  ('vouchers', 'currency_id'),
  ('cash_boxes', 'currency_id'),
  ('parties', 'default_currency_id'),
  ('move_lines', 'currency_id'),
  ('items', 'price_currency_id'),
  ('quotations', 'currency_id'),
  ('orders', 'currency_id'),
];

/// تعطيل عملة (F-120/D-194) — بحرستيه: الأساسية لا تُعطَّل (هي مقياس
/// الكل)، والعملة عليها مرجع قائم — ولو في صف معطَّل — لا تُعطَّل
/// لأن اللقطات التاريخية تحيل إليها. والتعطيل علامة is_deleted لا
/// حذف أبداً (نمط 03 §6-3).
Future<void> currenciesDeactivate(int currencyId) async {
  // س410 (ج-3 — §11-9): تعطيل العملة بباب وحدتها.
  await requireSessionModule('currencies', moduleLabels['currencies']!);
  final cur = await customSelect(
    'SELECT id, is_base FROM currencies WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(currencyId)],
  ).get();
  if (cur.isEmpty) {
    throw StateError('لا عملة حية بالمعرف $currencyId');
  }
  if ((cur.first.data['is_base'] as int) == 1) {
    throw StateError('عملة الأساسية لا تُعطَّل — هي مقياس الكل (D-194)');
  }
  final refs = await currenciesReferenceCount(currencyId);
  if (refs > 0) {
    throw StateError(
      'العملة عليها $refs مرجع قائم — التعطيل للعملات غير المستخدمة '
      'حصراً (اللقطات التاريخية تحيل إليها — D-194)',
    );
  }
  await customStatement(
    'UPDATE currencies SET is_deleted = 1, updated_at = ? WHERE id = ?',
    [DateTime.now().millisecondsSinceEpoch, currencyId],
  );
}

/// المعطَّلات حية للعرض (س383 — م-0-4/CR-5): كنّ يختفين بلا طريق
/// للعودة من الشاشة — فقسم المعطَّلات يقرأهن من هنا.
Future<List<CurrencyRow>> currenciesDisabled() async {
  final rows = await customSelect(
    'SELECT id, code, name, minor_units, is_base FROM currencies '
    'WHERE is_deleted = 1 ORDER BY id',
  ).get();
  return [
    for (final r in rows)
      CurrencyRow(
        id: r.data['id'] as int,
        code: r.data['code'] as String,
        name: r.data['name'] as String,
        minorUnits: r.data['minor_units'] as int,
        isBase: (r.data['is_base'] as int) == 1,
      ),
  ];
}

/// إعادة تفعيل عملة معطَّلة (س383 — م-0-4/CR-5): رفع علامة is_deleted
/// وحدها — بلا مساس بحقل محفوظ (نمط 03 §6-3: لا تعديل بعد الحفظ
/// للكود والاسم والخانات — والإعادة لا تمسهن). حرستها: صف معطَّل
/// حي (الأساسية لا تُعطَّل أصلاً فلا تُعاد)، ولا تحتاج فحص تفرد —
/// الصف لم يغادر الجدول قط وكودها محسوب بالموجود والمعطل معاً
/// (currenciesAdd) فلا تنازع ممكن.
Future<void> currenciesReactivate(int currencyId) async {
  // س410 (ج-3 — §11-9): تفعيل العملة بباب وحدتها.
  await requireSessionModule('currencies', moduleLabels['currencies']!);
  final cur = await customSelect(
    'SELECT id FROM currencies WHERE id = ? AND is_deleted = 1',
    variables: [Variable.withInt(currencyId)],
  ).get();
  if (cur.isEmpty) {
    // س369 (حارس عربية المحرك): النصوص العربية القائمة دين مجمَّد
    // «لا تنمو أبداً» — فالرمي الجديد برمز مهيكل لا لسان (فرع أمان
    // لا يُرى في الاستعمال السليم: الشاشة لا تناديه إلا على صف قرأته
    // من currenciesDisabled ذاتها).
    throw StateError('currency.reactivate.missing $currencyId');
  }
  await customStatement(
    'UPDATE currencies SET is_deleted = 0, updated_at = ? WHERE id = ?',
    [DateTime.now().millisecondsSinceEpoch, currencyId],
  );
}

/// تسجيل سعر صرف يومي (F-121/D-194) — المدقق في المجال (السعر
/// المكبَّر موجب والتاريخ ISO صالح غير مستقبل والعملة ليست الأساسية)
/// والفحص هنا على ما خُزّن: العملة حية واليوم بلا سجل سابق — فاليوم
/// المسجل لا يقبل ثانية والسجل المحفوظ لا يُعدل ولا يُحذف إطلاقاً
/// (التجميد نمط F-140 بطبقة القاعدة).
Future<int> exchangeRateRecord({
  required int currencyId,
  required String date,
  required int rateToBase,
}) async {
  // س410 (ج-3 — §11-9): تسجيل سعر الصرف بباب وحدة العملات — والقراءة
  // فقط ترفضه (امتداد حرس س408 لمساره).
  await requireSessionModule('currencies', moduleLabels['currencies']!);
  final cur = await customSelect(
    'SELECT is_base FROM currencies WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(currencyId)],
  ).get();
  if (cur.isEmpty) {
    throw StateError('لا عملة حية بالمعرف $currencyId');
  }
  // CU-3 (م10): آخر سعر مسجّل للعملة — به يَحرس المدققُ خطأَ الخانة
  // (15000 بدل 1500) فلا يدخل الدفتر سعرٌ ينزاح بعشرة أضعاف عن آخره.
  final prev = await customSelect(
    'SELECT rate_to_base FROM exchange_rate '
    'WHERE currency_id = ? AND is_deleted = 0 '
    'ORDER BY date DESC, id DESC LIMIT 1',
    variables: [Variable.withInt(currencyId)],
  ).get();
  final errors = validateExchangeRateRecord(
    rateToBase: rateToBase,
    date: date,
    todayIso: todayIsoDate(),
    isBase: (cur.first.data['is_base'] as int) == 1,
    previousRateToBase:
        prev.isEmpty ? null : prev.first.data['rate_to_base'] as int,
  );
  if (errors.isNotEmpty) {
    throw StateError('سعر غير سليم — ${errors.first.runtimeType}');
  }
  final day = date.trim();
  final dup = await customSelect(
    'SELECT id FROM exchange_rate WHERE currency_id = ? AND date = ?',
    variables: [Variable.withInt(currencyId), Variable.withString(day)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError(
      'سعر هذا اليوم محفوظ سابقاً — لا تعديل لسعر محفوظ أبداً (F-121)',
    );
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await customStatement(
    'INSERT INTO exchange_rate (currency_id, date, rate_to_base, uuid, '
    'created_at, updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, 0)',
    [currencyId, day, rateToBase, const Uuid().v4(), now, now],
  );
  return (await customSelect('SELECT last_insert_rowid() AS id').getSingle())
      .data['id'] as int;
}

/// أسعار عملة محفوظة — الأحدث أولاً (F-121).
Future<List<ExchangeRateEntry>> exchangeRatesOf(int currencyId) async {
  final rows = await customSelect(
    'SELECT currency_id, date, rate_to_base FROM exchange_rate '
    'WHERE currency_id = ? ORDER BY date DESC, id DESC',
    variables: [Variable.withInt(currencyId)],
  ).get();
  return [
    for (final r in rows)
      ExchangeRateEntry(
        currencyId: r.data['currency_id'] as int,
        date: r.data['date'] as String,
        rateToBase: r.data['rate_to_base'] as int,
      ),
  ];
}

/// آخر سعر مسجل لعملة — يملأ الافتراض بلقطة المستند فحسب (D-070:
/// اللقطة اليدوية باقية) — ويعود null بلا سجل.
Future<ExchangeRateEntry?> latestExchangeRate(int currencyId) async {
  final rows = await exchangeRatesOf(currencyId);
  return rows.isEmpty ? null : rows.first;
}

// ═══ الموجة 6 الدفعة 3/ب — الضريبة بحسابها الرئيسي الواحد
// (D-304..D-307/D-314 بجولات المالك س279/س281) ═══
// نسب معرّفة بالإعدادات بلا بذر ولا افتراضات (D-306)، وافتراض
// المنشأة نسبةً تختار (D-305 — والصنف يتجاوزها بمعرفه على
// items.default_tax_id القائم من م1)، والسطر لقطته (D-307) —
// والحساب الرئيسي الواحد 215 (D-314) يتكفل به المحرك.

/// النسب الحية — المفعلة أولاً ثم المعطلة (ترتيب العرض بالإعدادات)،
/// وكل نسبة بمعرفها واسمها ونسبتها المخزنة ×100.
Future<List<TaxRateRow>> taxesOf() async {
  final rows = await customSelect(
    'SELECT id, name, rate_100, is_active FROM taxes '
    'WHERE is_deleted = 0 ORDER BY is_active DESC, id',
  ).get();
  return [
    for (final r in rows)
      TaxRateRow(
        id: r.data['id'] as int,
        name: r.data['name'] as String,
        rate100: r.data['rate_100'] as int,
        isActive: (r.data['is_active'] as int) == 1,
      ),
  ];
}

/// إضافة نسبة (D-306) — المدقق النقي (validateTaxRateDraft) والفحص
/// هنا على ما خُزّن: تفرّد الاسم بين الحي والمعطل معاً (لسان النسبة
/// لا يتكرر — عرف الدليل D-074 للمراجع)، والإدراج مفعلاً.
Future<int> taxesAdd({required String name, required int rate100}) async {
  final errors = validateTaxRateDraft(TaxRateDraft(
    name: name,
    rate100: rate100,
  ));
  if (errors.isNotEmpty) {
    throw StateError('نسبة غير سليمة — ${errors.first.runtimeType}');
  }
  final dup = await customSelect(
    'SELECT id FROM taxes WHERE name = ? AND is_deleted = 0',
    variables: [Variable.withString(name.trim())],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم النسبة محفوظ سابقاً — لسان النسبة لا يتكرر');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await customStatement(
    'INSERT INTO taxes (name, rate_100, is_active, uuid, created_at, '
    'updated_at, is_deleted) VALUES (?, ?, 1, ?, ?, ?, 0)',
    [name.trim(), rate100, const Uuid().v4(), now, now],
  );
  return (await customSelect('SELECT last_insert_rowid() AS id').getSingle())
      .data['id'] as int;
}

/// تعديل نسبة (اسمها ونسبتها) — المرجع نفسه يُعدّل (الأسطر المرحّلة
/// لقطتها على أسطرها فلا يمسها التعديل — عكس أسعار الصرف المجمدة)،
/// والاسم الجديد يتفرّد كإضافة جديدة (بلا صفه هو).
Future<void> taxesUpdate({
  required int taxId,
  required String name,
  required int rate100,
}) async {
  final errors = validateTaxRateDraft(TaxRateDraft(
    name: name,
    rate100: rate100,
  ));
  if (errors.isNotEmpty) {
    throw StateError('نسبة غير سليمة — ${errors.first.runtimeType}');
  }
  final dup = await customSelect(
    'SELECT id FROM taxes WHERE name = ? AND is_deleted = 0 AND id <> ?',
    variables: [Variable.withString(name.trim()), Variable.withInt(taxId)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم النسبة محفوظ سابقاً — لسان النسبة لا يتكرر');
  }
  await customStatement(
    'UPDATE taxes SET name = ?, rate_100 = ?, updated_at = ? '
    'WHERE id = ? AND is_deleted = 0',
    [name.trim(), rate100, DateTime.now().millisecondsSinceEpoch, taxId],
  );
}

/// د4 (س312): إدراج بذور النسب الضريبية الشائعة (زر «إدراج البذور
/// الشائعة» بالإعدادات — الطابور المعتمد 2026-12-10) — الناقص حصراً
/// داخل معاملة واحدة (الموجود باسمه الحي لا يُمس: لا تبديل ولا
/// تكرار) — والجدول يولد فارغاً كما ولد (عرف D-306 باقٍ) — ولا يلمس
/// افتراض المنشأة (الصدق الأول: بلا افتراض حتى يختار).
Future<int> taxesInsertCommonSeeds() async {
  return transaction(() async {
    var inserted = 0;
    for (final seed in kCommonTaxRateSeeds) {
      final existing = await customSelect(
        'SELECT id FROM taxes WHERE name = ? AND is_deleted = 0',
        variables: [Variable.withString(seed.name)],
      ).get();
      if (existing.isNotEmpty) continue;
      final errors = validateTaxRateDraft(seed);
      if (errors.isNotEmpty) {
        throw StateError('بذرة نسبة غير سليمة — ${errors.first.runtimeType}');
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        'INSERT INTO taxes (name, rate_100, is_active, uuid, created_at, '
        'updated_at, is_deleted) VALUES (?, ?, 1, ?, ?, ?, 0)',
        [seed.name, seed.rate100, const Uuid().v4(), now, now],
      );
      inserted++;
    }
    return inserted;
  });
}

/// تعطيل/تفعيل نسبة (D-306) — التعطيل يخفيها من الاختيار الجديد
/// (بطاقة الصنف وافتراض المنشأة) ولا يمس لقطات الأسطر المرحّلة —
/// **والافتراض الجاري للمنشأة لا يُعطَّل** (يرفع أولاً أو يبدَّل) فلا
/// يبقى افتراضٌ معطل يُبنى عليه السطر الجديد صمتاً.
Future<void> taxesSetActive({
  required int taxId,
  required bool active,
}) async {
  final row = await customSelect(
    'SELECT id FROM taxes WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(taxId)],
  ).get();
  if (row.isEmpty) {
    throw StateError('لا نسبة حية بالمعرف $taxId');
  }
  if (!active) {
    final def = await taxDefaultRateId();
    if (def == taxId) {
      throw StateError(
          'النسبة افتراض المنشأة الجاري — ارفع الافتراض أو بدّله قبل تعطيلها');
    }
  }
  await customStatement(
    'UPDATE taxes SET is_active = ?, updated_at = ? WHERE id = ?',
    [active ? 1 : 0, DateTime.now().millisecondsSinceEpoch, taxId],
  );
}

/// مفتاح افتراض المنشأة (D-305) — app_meta: 'tax.default_rate_id'.
static const String taxDefaultRateMetaKey = 'tax.default_rate_id';

/// افتراض المنشأة الجاري — null بلا افتراض (البدء الصادق D-306:
/// لا شيء حتى يختار) — ويعيد نسبة حية مفعلة فقط (الافتراض المعطل
/// يسقط كالغائب إن عُطّل خارقه).
Future<int?> taxDefaultRateId() async {
  final v = await _readAppMetaValue(taxDefaultRateMetaKey);
  final id = v == null ? null : int.tryParse(v);
  if (id == null) return null;
  final live = await customSelect(
    'SELECT id FROM taxes WHERE id = ? AND is_deleted = 0 AND is_active = 1',
    variables: [Variable.withInt(id)],
  ).get();
  return live.isEmpty ? null : id;
}

/// ضبط/رفع افتراض المنشأة (D-305) — null يرفعه (رجوع الصدق الأول) —
/// والوضع يرفض غير الحي المفعل (اختيار معطل أو غائب مرفوض صراحة).
Future<void> setTaxDefaultRateId(int? taxId) async {
  if (taxId != null) {
    final live = await customSelect(
      'SELECT id FROM taxes WHERE id = ? AND is_deleted = 0 AND is_active = 1',
      variables: [Variable.withInt(taxId)],
    ).get();
    if (live.isEmpty) {
      throw StateError('لا نسبة حية مفعلة بالمعرف $taxId');
    }
    await _writeAppMetaValue(
        taxDefaultRateMetaKey, taxId.toString());
    return;
  }
  // رفع الافتراض — حذف المفتاح إن قام (المفتاح الغائب بلا افتراض).
  await customStatement(
    'DELETE FROM app_meta WHERE key = ?',
    [taxDefaultRateMetaKey],
  );
}

/// نسبة الصنف الفاعلة (D-305) — تخصيص الصنف يتجاوز افتراض المنشأة:
/// يعيد نسبة الصنف الحية المفعلة، وإلا الافتراض، وإلا null (الغائب
/// الصادق — السطر يولد بنسبة صفر كما كان القائم D-306).
Future<int?> itemEffectiveTaxId({required int itemId}) async {
  final own = await customSelect(
    "SELECT t.id AS id FROM items i JOIN taxes t ON t.id = i.default_tax_id "
    'WHERE i.id = ? AND i.is_deleted = 0 '
    'AND t.is_deleted = 0 AND t.is_active = 1',
    variables: [Variable.withInt(itemId)],
  ).get();
  if (own.isNotEmpty) return own.first.data['id'] as int;
  return taxDefaultRateId();
}

/// معلومات النسبة بمعرفها — لسان البطاقة والسطر (null للغائب).
Future<TaxRateRow?> taxRateById(int taxId) async {
  final rows = await customSelect(
    'SELECT id, name, rate_100, is_active FROM taxes '
    'WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(taxId)],
  ).get();
  if (rows.isEmpty) return null;
  final r = rows.first;
  return TaxRateRow(
    id: r.data['id'] as int,
    name: r.data['name'] as String,
    rate100: r.data['rate_100'] as int,
    isActive: (r.data['is_active'] as int) == 1,
  );
}

// ── س305 (الموجة 6 الدفعة 3/ج — D-308): الشرائح السعرية ──
// مرجع تسعير مسمى بالإعدادات (بلا بذر — عين عرف D-306) وتجاوز الصنف
// المطلق (item_tier_prices) والافتراض من الإعدادات (app_meta) — وكل
// الأسطر أسعارها لقطاتها فالشريحة مولّد البذر لا محرك القيد.

/// الشرائح الحية — المفعلة أولاً ثم المعطلة (ترتيب العرض بالإعدادات)،
/// وكل شريحة بمعرفها واسمها ونسبتها المخزنة ×100 من سعر الأساس
/// وتقريبها (د4 س312: الخطوة والاتجاه — صفر بلا تقريب).
Future<List<PriceTierRow>> tiersOf() async {
  final rows = await customSelect(
    'SELECT id, name, rate_100, is_active, COALESCE(round_step_minor, 0) '
    'AS round_step_minor, COALESCE(round_mode, 0) AS round_mode '
    'FROM price_tiers '
    'WHERE is_deleted = 0 ORDER BY is_active DESC, id',
  ).get();
  return [
    for (final r in rows)
      PriceTierRow(
        id: r.data['id'] as int,
        name: r.data['name'] as String,
        rate100: r.data['rate_100'] as int,
        isActive: (r.data['is_active'] as int) == 1,
        roundStepMinor: r.data['round_step_minor'] as int,
        roundMode: r.data['round_mode'] as int,
      ),
  ];
}

/// إضافة شريحة (D-308 ود4 س312) — المدقق النقي (validatePriceTierDraft
/// بنسبته وتقريبه معاً) والفحص هنا على ما خُزّن: تفرّد الاسم بين الحي
/// والمعطل معاً (لسان الشريحة لا يتكرر — عرف الدليل D-074 للمراجع)،
/// والإدراج مفعلاً — والتقريب بالسطر ذاته: الخطوة بوحدات الصغرى
/// والاتجاه 0..3 (صفر بلا).
Future<int> tiersAdd({
  required String name,
  required int rate100,
  int roundStepMinor = 0,
  int roundMode = 0,
}) async {
  final errors = validatePriceTierDraft(PriceTierDraft(
    name: name,
    rate100: rate100,
    roundStepMinor: roundStepMinor,
    roundMode: roundMode,
  ));
  if (errors.isNotEmpty) {
    throw StateError('شريحة غير سليمة — ${errors.first.runtimeType}');
  }
  final dup = await customSelect(
    'SELECT id FROM price_tiers WHERE name = ? AND is_deleted = 0',
    variables: [Variable.withString(name.trim())],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم الشريحة محفوظ سابقاً — لسان الشريحة لا يتكرر');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await customStatement(
    'INSERT INTO price_tiers (name, rate_100, round_step_minor, '
    'round_mode, is_active, uuid, created_at, updated_at, is_deleted) '
    'VALUES (?, ?, ?, ?, 1, ?, ?, ?, 0)',
    [name.trim(), rate100, roundStepMinor, roundMode, const Uuid().v4(), now, now],
  );
  return (await customSelect('SELECT last_insert_rowid() AS id').getSingle())
      .data['id'] as int;
}

/// تعديل شريحة (اسمها ونسبتها) — المرجع نفسه يُعدّل (أسطر الفواتير
/// أسعارها لقطاتها فلا يمسها التعديل — «مرجع يُعرَّف لا يجمَّد» عين
/// عرف الضريبة)، والاسم الجديد يتفرّد كإضافة جديدة (بلا صفه هو).
Future<void> tiersUpdate({
  required int tierId,
  required String name,
  required int rate100,
  int roundStepMinor = 0,
  int roundMode = 0,
}) async {
  final errors = validatePriceTierDraft(PriceTierDraft(
    name: name,
    rate100: rate100,
    roundStepMinor: roundStepMinor,
    roundMode: roundMode,
  ));
  if (errors.isNotEmpty) {
    throw StateError('شريحة غير سليمة — ${errors.first.runtimeType}');
  }
  final dup = await customSelect(
    'SELECT id FROM price_tiers WHERE name = ? AND is_deleted = 0 '
    'AND id <> ?',
    variables: [Variable.withString(name.trim()), Variable.withInt(tierId)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم الشريحة محفوظ سابقاً — لسان الشريحة لا يتكرر');
  }
  await customStatement(
    'UPDATE price_tiers SET name = ?, rate_100 = ?, round_step_minor = ?, '
    'round_mode = ?, updated_at = ? WHERE id = ? AND is_deleted = 0',
    [name.trim(), rate100, roundStepMinor, roundMode,
     DateTime.now().millisecondsSinceEpoch, tierId],
  );
}

/// د4 (س312): إدراج بذور الشرائح الخمس الشائعة (الطابور المعتمد
/// 2026-12-10: مفرق بدل تجزئة/جملة/نصف جملة/خاص/عرض خاص) —
/// الناقص من الخمس حصراً داخل معاملة واحدة (الموجود باسمه الحي لا
/// يُمس شيئاً: لا تبديل ولا تكرار ولا تفعيل) — والجدول يولد فارغاً
/// كما ولد (عرف D-306 باقٍ): البذر فعلُ مالكٍ بالزر لا وليدة ترحيلة
/// — ولا يلمس الافتراض (الصدق الأول: بلا شريحة افتراض حتى يختار).
Future<int> tiersInsertCommonSeeds() async {
  return transaction(() async {
    var inserted = 0;
    for (final seed in kCommonPriceTierSeeds) {
      final existing = await customSelect(
        'SELECT id FROM price_tiers WHERE name = ? AND is_deleted = 0',
        variables: [Variable.withString(seed.name)],
      ).get();
      if (existing.isNotEmpty) continue;
      final errors = validatePriceTierDraft(seed);
      if (errors.isNotEmpty) {
        throw StateError('بذرة شريحة غير سليمة — ${errors.first.runtimeType}');
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        'INSERT INTO price_tiers (name, rate_100, round_step_minor, '
        'round_mode, is_active, uuid, created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, ?, 1, ?, ?, ?, 0)',
        [seed.name, seed.rate100, seed.roundStepMinor, seed.roundMode,
         const Uuid().v4(), now, now],
      );
      inserted++;
    }
    return inserted;
  });
}

/// تعطيل/تفعيل شريحة (D-308) — التعطيل يخفيها من الاختيار الجديد
/// (الافتراض والفاتورة) ولا يمس لقطات الأسطر — **والافتراض الجاري
/// للمنشأة لا يُعطَّل** (يرفع أولاً أو يبدَّل) — عين حارس الضريبة.
Future<void> tiersSetActive({
  required int tierId,
  required bool active,
}) async {
  final row = await customSelect(
    'SELECT id FROM price_tiers WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(tierId)],
  ).get();
  if (row.isEmpty) {
    throw StateError('لا شريحة حية بالمعرف $tierId');
  }
  if (!active) {
    final def = await priceTierDefaultId();
    if (def == tierId) {
      throw StateError(
          'الشريحة افتراض المنشأة الجاري — ارفع الافتراض أو بدّله قبل تعطيلها');
    }
  }
  await customStatement(
    'UPDATE price_tiers SET is_active = ?, updated_at = ? WHERE id = ?',
    [active ? 1 : 0, DateTime.now().millisecondsSinceEpoch, tierId],
  );
}

/// مفتاح افتراض المنشأة (D-308 — «وتحديد الافتراضي من الإعدادات»):
/// app_meta 'price.tier.default_id'.
static const String priceTierDefaultMetaKey = 'price.tier.default_id';

/// افتراض المنشأة الجاري — null بلا افتراض (البدء الصادق: لا شيء حتى
/// يختار) — ويعيد شريحة حية مفعلة فقط (الافتراض المعطل يسقط كالغائب).
Future<int?> priceTierDefaultId() async {
  final v = await _readAppMetaValue(priceTierDefaultMetaKey);
  final id = v == null ? null : int.tryParse(v);
  if (id == null) return null;
  final live = await customSelect(
    'SELECT id FROM price_tiers WHERE id = ? AND is_deleted = 0 '
    'AND is_active = 1',
    variables: [Variable.withInt(id)],
  ).get();
  return live.isEmpty ? null : id;
}

/// ضبط/رفع افتراض المنشأة (D-308) — null يرفعه (رجوع الصدق الأول) —
/// والوضع يرفض غير الحي المفعل (اختيار معطل أو غائب مرفوض صراحة).
Future<void> setPriceTierDefaultId(int? tierId) async {
  if (tierId != null) {
    final live = await customSelect(
      'SELECT id FROM price_tiers WHERE id = ? AND is_deleted = 0 '
      'AND is_active = 1',
      variables: [Variable.withInt(tierId)],
    ).get();
    if (live.isEmpty) {
      throw StateError('لا شريحة حية مفعلة بالمعرف $tierId');
    }
    await _writeAppMetaValue(
        priceTierDefaultMetaKey, tierId.toString());
    return;
  }
  // رفع الافتراض — حذف المفتاح إن قام (المفتاح الغائب بلا افتراض).
  await customStatement(
    'DELETE FROM app_meta WHERE key = ?',
    [priceTierDefaultMetaKey],
  );
}

/// تجاوزات صنف بعينه (الوضع المختلط D-308: «والبطاقة تتجاوز بسعر
/// مطلق لصنفٍ بعينه») — خريطة tierId ← السعر المطلق للصنف الواحد.
Future<Map<int, int>> itemTierPriceOverridesOf({required int itemId}) async {
  final rows = await customSelect(
    'SELECT tier_id, price_minor FROM item_tier_prices '
    'WHERE item_id = ? AND is_deleted = 0 AND price_minor > 0',
    variables: [Variable.withInt(itemId)],
  ).get();
  return {
    for (final r in rows) r.data['tier_id'] as int: r.data['price_minor'] as int,
  };
}

/// التجاوزات كلها (جدول صغير) — لمحرر الفاتورة يعيد تسعير أسطره
/// عند تبديل الشريحة بالترويسة (D-308): خريطة itemId ← (tierId ← سعر).
Future<Map<int, Map<int, int>>> itemTierPriceOverrides() async {
  final rows = await customSelect(
    'SELECT item_id, tier_id, price_minor FROM item_tier_prices '
    'WHERE is_deleted = 0 AND price_minor > 0',
  ).get();
  final byItem = <int, Map<int, int>>{};
  for (final r in rows) {
    final itemId = r.data['item_id'] as int;
    (byItem[itemId] ??= {})[r.data['tier_id'] as int] =
        r.data['price_minor'] as int;
  }
  return byItem;
}

/// كتابة تجاوز الصنف لشريحته (بطاقة الصنف — D-308): السعر المطلق
/// يُكتب حياً (الشريحة موجودة حية والصنف حي)، والصفر أو الغائب
/// يمحو التجاوز فيعود الاشتقاق من سعر الأساس (محرك المجال) —
/// والمفتاح الواحد (item_id, tier_id) الحي يُستبدل لا يتكرر.
Future<void> setItemTierPrice({
    required int itemId,
    required int tierId,
    int? priceMinor,
}) async {
  final liveTier = await customSelect(
    'SELECT id FROM price_tiers WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(tierId)],
  ).get();
  if (liveTier.isEmpty) {
    throw StateError('لا شريحة حية بالمعرف $tierId');
  }
  final liveItem = await customSelect(
    'SELECT id FROM items WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(itemId)],
  ).get();
  if (liveItem.isEmpty) {
    throw StateError('لا صنف حي بالمعرف $itemId');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  if (priceMinor == null || priceMinor <= 0) {
    // محو التجاوز — الاشتقاق من الأساس يعود (البطاقة تُخلي سبيلها).
    await customStatement(
      'UPDATE item_tier_prices SET is_deleted = 1, updated_at = ? '
      'WHERE item_id = ? AND tier_id = ? AND is_deleted = 0',
      [now, itemId, tierId],
    );
    return;
  }
  final existing = await customSelect(
    'SELECT id FROM item_tier_prices WHERE item_id = ? AND tier_id = ? '
    'AND is_deleted = 0',
    variables: [Variable.withInt(itemId), Variable.withInt(tierId)],
  ).get();
  if (existing.isEmpty) {
    await customStatement(
      'INSERT INTO item_tier_prices (item_id, tier_id, price_minor, '
      'uuid, created_at, updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, 0)',
      [itemId, tierId, priceMinor, const Uuid().v4(), now, now],
    );
  } else {
    await customStatement(
      'UPDATE item_tier_prices SET price_minor = ?, updated_at = ? '
      'WHERE item_id = ? AND tier_id = ? AND is_deleted = 0',
      [priceMinor, now, itemId, tierId],
    );
  }
}

/// السعر الفاعل للصنف بشريحته (D-308) — تجاوز الصنف المطلق أولى
/// (الوضع المختلط)، وإلا اشتقاق سعر الأساس بالنسبة بمحرك المجال
/// (tierPriceMinor) — null بالشريحة الغائبة أو صنف غائب (الصدق:
/// لا تخمين — المتصل يقرر عودته لسعر البطاقة).
Future<int?> itemTierPriceMinor({
    required int itemId,
    required int tierId,
}) async {
  final rows = await customSelect(
    'SELECT i.sale_price_minor AS base, p.price_minor AS own '
    'FROM items i LEFT JOIN item_tier_prices p '
    'ON p.item_id = i.id AND p.tier_id = ? AND p.is_deleted = 0 '
    'WHERE i.id = ? AND i.is_deleted = 0',
    variables: [Variable.withInt(tierId), Variable.withInt(itemId)],
  ).get();
  if (rows.isEmpty) return null;
  final r = rows.first;
  final own = r.data['own'] as int?;
  if (own != null && own > 0) return own;
  final tier = await customSelect(
    'SELECT rate_100, round_step_minor, round_mode FROM price_tiers '
    'WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(tierId)],
  ).get();
  if (tier.isEmpty) return null;
  final base = r.data['base'] as int? ?? 0;
  if (base <= 0) return null;
  final t = tier.first.data;
  return tierPriceMinor(
      basePriceMinor: base,
      rate100: t['rate_100'] as int,
      roundStepMinor: (t['round_step_minor'] as int?) ?? 0,
      roundMode: (t['round_mode'] as int?) ?? 0);
}

/// مراكز العملات (F-124/D-194 + ن-37 س324): لكل عملة حية: صناديقها
/// بعددها ومجموع أرصدتها بالأساسية من الدفتر (نمط تقرير الصناديق ذاته)،
/// وفواتيرها المفتوحة المرحّلة **مفكّكة باتجاه الذمة**: المستحق لك
/// (بيع متبقٍ يخصم منه مردود البيع) والمستحق عليك (شراء متبقٍ يخصم منه
/// مردود الشراء) — كلٌّ بعملة الفاتورة وبأساسه المخزن بلقطة الفاتورة
/// ذاتها (لا حساب صرف جديد — القيم المخزنة حصراً؛ الصندوق الدولاري
/// رصيده الدفتري بالأساسية)، وآخر سعر مسجل بتاريخه. التجميع النهائي
/// بالمجال النقي (currencyPositionsCompute) بثلاثته الصادقة.
Future<List<CurrencyPositionInput>> currencyPositions() async {
  final currencies = await customSelect(
    'SELECT id, code, name, is_base FROM currencies '
    'WHERE is_deleted = 0 ORDER BY id',
  ).get();
  final rows = <CurrencyPositionInput>[];
  for (final c in currencies) {
    final cid = c.data['id'] as int;
    final boxes = await customSelect(
      'SELECT id FROM cash_boxes WHERE currency_id = ? '
      'AND is_deleted = 0 ORDER BY id',
      variables: [Variable.withInt(cid)],
    ).get();
    var boxesBase = 0;
    for (final b in boxes) {
      boxesBase += await _cashBoxBalanceTx(b.data['id'] as int);
    }
    // ن-37 (س324 — كلود 23/CU-1): لا جمع المدين مع الدائن مع النقد —
    // الاستعلام يفكّ المفتوح باتجاهه: البيع ومردوده للمستحق لك (مطروداً
    // منه) والشراء ومردوده للمستحق عليك (مطروداً منه) — فالمردود يخصم
    // لا يضاف (كان يُضاف بإشارة موجبة مع الجميع فسد الرقم).
    final open = await customSelect(
      'SELECT COUNT(*) AS cnt, '
      "COALESCE(SUM(CASE i.kind WHEN 'sale' THEN "
      '(i.total_doc_minor - COALESCE(a.applied, 0)) '
      "WHEN 'sale_return' THEN -(i.total_doc_minor - "
      'COALESCE(a.applied, 0)) ELSE 0 END), 0) AS rec_doc, '
      "COALESCE(SUM(CASE i.kind WHEN 'sale' THEN "
      '(i.total_base_minor - COALESCE(a.applied_base, 0)) '
      "WHEN 'sale_return' THEN -(i.total_base_minor - "
      'COALESCE(a.applied_base, 0)) ELSE 0 END), 0) AS rec_base, '
      "COALESCE(SUM(CASE i.kind WHEN 'purchase' THEN "
      '(i.total_doc_minor - COALESCE(a.applied, 0)) '
      "WHEN 'purchase_return' THEN -(i.total_doc_minor - "
      'COALESCE(a.applied, 0)) ELSE 0 END), 0) AS pay_doc, '
      "COALESCE(SUM(CASE i.kind WHEN 'purchase' THEN "
      '(i.total_base_minor - COALESCE(a.applied_base, 0)) '
      "WHEN 'purchase_return' THEN -(i.total_base_minor - "
      'COALESCE(a.applied_base, 0)) ELSE 0 END), 0) AS pay_base '
      'FROM invoices i '
      'LEFT JOIN (SELECT invoice_id, SUM(applied_doc_minor) AS applied, '
      'SUM(applied_base_minor) AS applied_base FROM voucher_allocations '
      'GROUP BY invoice_id) a ON a.invoice_id = i.id '
      'WHERE i.currency_id = ? AND i.is_deleted = 0 '
      "AND i.state IN ('posted', 'partially_paid') "
      'AND (i.total_doc_minor - COALESCE(a.applied, 0)) > 0',
      variables: [Variable.withInt(cid)],
    ).getSingle();
    final rate = await latestExchangeRate(cid);
    rows.add(CurrencyPositionInput(
      currencyId: cid,
      code: c.data['code'] as String,
      name: c.data['name'] as String,
      isBase: (c.data['is_base'] as int) == 1,
      boxesCount: boxes.length,
      boxesBaseMinor: boxesBase,
      openInvoicesCount: open.data['cnt'] as int,
      openReceivableDocMinor: open.data['rec_doc'] as int,
      openReceivableBaseMinor: open.data['rec_base'] as int,
      openPayableDocMinor: open.data['pay_doc'] as int,
      openPayableBaseMinor: open.data['pay_base'] as int,
      latestRateToBase: rate?.rateToBase,
      latestRateDate: rate?.date,
    ));
  }
  return rows;
}

// ═══ س441 (بأمر المالك — «الموافقة الأربعة»/بند الدولرة الثاني): ═══
// إعادة تقييم العملات غير المحققة — الصناديق والذمم المفتوحة معاً
// بمعاينة ثم قيد — محركها هنا وعرضها المحسوب بالمجال النقي
// (fx_reval.dart).

/// خام صندوق بعملة أجنبية: موضعه الأصلي بحركاته الداخلة والخارجة
/// بلسان عملته (تعديلات التقييم خارجة منه) وقيمته الدفترية بالأساس
/// (حركاته كلها متضمنة التعديلات) — والافتتاحي بالأساس حصراً خارج
/// الحساب (لا أصلي له — حدٌّ صادق موثق بسجل العمل).
Future<List<FxRevalBoxInput>> _fxRevalBoxInputs(int currencyId) async {
  final rows = await customSelect(
    "SELECT cb.id AS box_id, cb.account_id AS account_id, "
    "COALESCE((SELECT SUM(CASE WHEN cm.kind IN ('in', 'transfer_in') "
    "THEN cm.amount_minor ELSE -cm.amount_minor END) "
    "FROM cash_movements cm WHERE cm.cash_box_id = cb.id "
    "AND cm.is_deleted = 0 "
    "AND cm.kind NOT IN ('reval_in', 'reval_out')), 0) AS native_doc, "
    "COALESCE((SELECT SUM(CASE WHEN cm.kind IN ('in', 'transfer_in', "
    "'reval_in') THEN cm.amount_base_minor "
    "ELSE -cm.amount_base_minor END) "
    "FROM cash_movements cm WHERE cm.cash_box_id = cb.id "
    "AND cm.is_deleted = 0), 0) AS movement_base "
    "FROM cash_boxes cb WHERE cb.currency_id = ? AND cb.is_deleted = 0 "
    "ORDER BY cb.id",
    variables: [Variable.withInt(currencyId)],
  ).get();
  return [
    for (final r in rows)
      FxRevalBoxInput(
        boxId: r.data['box_id'] as int,
        accountId: r.data['account_id'] as int,
        nativeDocMinor: r.data['native_doc'] as int,
        movementBaseMinor: r.data['movement_base'] as int,
      ),
  ];
}

/// خام الأطراف بفاتورة أجنبية مفتوحة — عين تفكيك مراكز العملات
/// (ن-37/س324) مجمَّعاً بالطرف: المستند بعملته وقيمته المخزنة
/// بلقطة فاتورته.
Future<List<FxRevalPartyInput>> _fxRevalPartyInputs(int currencyId) async {
  final rows = await customSelect(
    "SELECT i.party_id AS pid, "
    "COALESCE(SUM(CASE i.kind WHEN 'sale' THEN "
    '(i.total_doc_minor - COALESCE(a.applied, 0)) '
    "WHEN 'sale_return' THEN -(i.total_doc_minor - "
    'COALESCE(a.applied, 0)) ELSE 0 END), 0) AS rec_doc, '
    "COALESCE(SUM(CASE i.kind WHEN 'sale' THEN "
    '(i.total_base_minor - COALESCE(a.applied_base, 0)) '
    "WHEN 'sale_return' THEN -(i.total_base_minor - "
    'COALESCE(a.applied_base, 0)) ELSE 0 END), 0) AS rec_base, '
    "COALESCE(SUM(CASE i.kind WHEN 'purchase' THEN "
    '(i.total_doc_minor - COALESCE(a.applied, 0)) '
    "WHEN 'purchase_return' THEN -(i.total_doc_minor - "
    'COALESCE(a.applied, 0)) ELSE 0 END), 0) AS pay_doc, '
    "COALESCE(SUM(CASE i.kind WHEN 'purchase' THEN "
    '(i.total_base_minor - COALESCE(a.applied_base, 0)) '
    "WHEN 'purchase_return' THEN -(i.total_base_minor - "
    'COALESCE(a.applied_base, 0)) ELSE 0 END), 0) AS pay_base '
    'FROM invoices i '
    'LEFT JOIN (SELECT invoice_id, SUM(applied_doc_minor) AS applied, '
    'SUM(applied_base_minor) AS applied_base FROM voucher_allocations '
    'GROUP BY invoice_id) a ON a.invoice_id = i.id '
    'WHERE i.currency_id = ? AND i.is_deleted = 0 '
    'AND i.party_id IS NOT NULL '
    "AND i.state IN ('posted', 'partially_paid') "
    'AND (i.total_doc_minor - COALESCE(a.applied, 0)) > 0 '
    'GROUP BY i.party_id',
    variables: [Variable.withInt(currencyId)],
  ).get();
  final inputs = <FxRevalPartyInput>[];
  for (final r in rows) {
    final pid = r.data['pid'] as int;
    final recDoc = r.data['rec_doc'] as int;
    final recBase = r.data['rec_base'] as int;
    final payDoc = r.data['pay_doc'] as int;
    final payBase = r.data['pay_base'] as int;
    if (recDoc != 0 || recBase != 0) {
      inputs.add(FxRevalPartyInput(
          partyId: pid, isReceivable: true, openDocMinor: recDoc, openBaseMinor: recBase));
    }
    if (payDoc != 0 || payBase != 0) {
      inputs.add(FxRevalPartyInput(
          partyId: pid, isReceivable: false, openDocMinor: payDoc, openBaseMinor: payBase));
    }
  }
  return inputs;
}

/// استيراد أسعار عملة من ملف CSV (س444 — تحسين معتمد): الصف كله أو
/// لا شيء — أي مرفوض واحد يمنع الكل (معاملة واحدة ترجع بلا كتابة)
/// وتقرير المرفوضات يسمّي الصف وسببه — والسعر المحفوظ لا يُعدل
/// (F-121) فاليوم المسجل سلفاً مرفوض صادق. وبحراسة التسجيل اليدوي
/// ذاتها حرفاً (exchangeRateRecord): عملة حية غير الأساس، لا تاريخ
/// مستقبلي، وحارس الخانة CU-3 مع آخر سعر محفوظ (فلا يدخل الدفتر
/// سعرٌ ينزاح بعشرة أضعاف عن آخره) — فلا مسار موازٍ أضعف من اليد.
Future<int> importExchangeRates({
  required int currencyId,
  required List<ExchangeRateCsvRow> rows,
}) async {
  // باب وحدة العملات ذاته (س410 — ج-3): القراءة فقط ترفض الاستيراد.
  await requireSessionModule('currencies', moduleLabels['currencies']!);
  final cur = await customSelect(
    'SELECT is_base FROM currencies WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(currencyId)],
  ).get();
  if (cur.isEmpty) {
    throw StateError('لا عملة حية بالمعرف $currencyId');
  }
  final isBase = (cur.first.data['is_base'] as int) == 1;
  // CU-3 (م10): آخر سعر محفوظ حرساً واحداً لكل الصفوف — كما يفعل
  // التسجيل اليدوي بلقطته (نفس عين السابق لا «أحدث صف بالملف»).
  final prev = await latestExchangeRate(currencyId);
  return transaction(() async {
    final rejects = <ExchangeRateCsvReject>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final n = i + 1;
      final errors = validateExchangeRateRecord(
        rateToBase: r.rateToBase,
        date: r.date,
        todayIso: todayIsoDate(),
        isBase: isBase,
        previousRateToBase: prev?.rateToBase,
      );
      if (errors.isNotEmpty) {
        rejects.add(ExchangeRateCsvReject(
            rowNumber: n,
            reason: _describeRateRowReject(n, errors.first)));
        continue;
      }
      final dup = await customSelect(
        'SELECT id FROM exchange_rate WHERE currency_id = ? AND date = ?',
        variables: [Variable.withInt(currencyId), Variable.withString(r.date)],
      ).get();
      if (dup.isNotEmpty) {
        rejects.add(ExchangeRateCsvReject(
            rowNumber: n,
            reason: 'الصف $n: التاريخ ${r.date} محفوظ سلفاً — '
                'لا تعديل لسعر محفوظ'));
      }
    }
    if (rejects.isNotEmpty) {
      throw ExchangeRatesImportException(rejects);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final r in rows) {
      await customStatement(
        'INSERT INTO exchange_rate (currency_id, date, rate_to_base, uuid, '
        'created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, ?, ?, ?, 0)',
        [currencyId, r.date, r.rateToBase, const Uuid().v4(), now, now],
      );
    }
    return rows.length;
  });
}

/// لسان مرفوض صف الأسعار عند حرس التسجيل اليدوي ذاته (س444) — بأسباب
/// مسماة كلسان التسجيل في الواجهة (describeCurrencyError) لا بجنس
/// الاستثناء الجاف — فالمستورد يرى ما رُفض ولماذا.
String _describeRateRowReject(int n, CurrencyValidationError e) {
  if (e is CurrencyRateDateFuture) {
    return 'الصف $n: التاريخ مستقبلي — لا يسجل سعر مستقبلي';
  }
  if (e is CurrencyRateDateInvalid) {
    return 'الصف $n: التاريخ غير سليم';
  }
  if (e is CurrencyRateImplausible) {
    if (e.previousRateToBase != null) {
      return 'الصف $n: السعر ${displayRateToBase(e.rateToBase)} ينزاح بعشرة '
          'أضعاف عن آخر سعر محفوظ ${displayRateToBase(e.previousRateToBase!)} '
          '— تحقق من الخانة (15000 بدل 1500)';
    }
    return 'الصف $n: السعر ${displayRateToBase(e.rateToBase)} فوق السقف '
        'المطلق — تحقق من الخانة';
  }
  if (e is CurrencyRateInvalid) {
    return 'الصف $n: السعر غير سليم';
  }
  if (e is CurrencyBaseProtected) {
    return 'الصف $n: عملة الأساس بلا أسعار';
  }
  return 'الصف $n: سعر غير سليم';
}

/// معاينة إعادة تقييم العملات — لكل عملة أجنبية حية بآخر سعر مسجل:
/// أسطر صناديقها وأطرافها المفتوحة وأهدافها وفروقها وصافيها — بلا
/// كتابة شيء (عرض الزر بيد المالك — قرار الجلسة التاسعة/السؤال 3).
Future<List<FxRevalCurrencyReport>> fxRevaluationPreview() async {
  final currencies = await customSelect(
      'SELECT id, code FROM currencies WHERE is_base = 0 AND is_deleted = 0 '
      'ORDER BY id').get();
  final reports = <FxRevalCurrencyReport>[];
  for (final c in currencies) {
    final cid = c.data['id'] as int;
    final rate = await latestExchangeRate(cid);
    reports.add(computeFxRevalCurrency(FxRevalCurrencyInput(
      currencyId: cid,
      code: c.data['code'] as String,
      rateToBase: rate?.rateToBase,
      rateDate: rate?.date,
      boxes: await _fxRevalBoxInputs(cid),
      parties: await _fxRevalPartyInputs(cid),
    )));
  }
  return reports;
}

/// ترحيل إعادة تقييم العملات — قيد واحد لكل عملة أجنبية بصافٍ غير
/// صفري: تعديلات الصناديق (بحركات reval_in/reval_out بعملتها
/// الأصلية صفراً ومكافئها الأساسي بالفرق) وأسطر الأطراف بمعرفها على
/// 112/211 — والصافي على 44 ربحاً أو 55 خسارة (عين D-085) — وسجل
/// بالترحيلة الجديدة لكل تقييم بتاريخه ولقطته وقيده. التاريخ اليوم
/// بفترة مفتوحة حارساً (عرف الفواتير والسندات).
Future<List<int>> postFxRevaluation() async {
  return transaction(() async {
    final dateText = todayIsoDate();
    final period = findPeriodForDate(await ledgerPeriods(), dateText);
    if (period == null) {
      throw StateError('لا فترة حاضنة لتاريخ إعادة التقييم $dateText');
    }
    if (!period.isOpen) {
      throw StateError('فترة تاريخ إعادة التقييم $dateText مقفلة');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final journalId = await v_journalIdByCodeTx(this, 'cash');
    final acc44 = await v_accountIdByCodeTx(this, '44');
    final acc55 = await v_accountIdByCodeTx(this, '55');
    final acc112 = await v_accountIdByCodeTx(this, '112');
    final acc211 = await v_accountIdByCodeTx(this, '211');
    final posted = <int>[];
    for (final r in await fxRevaluationPreview()) {
      if (!r.hasRate || r.netDebitMinor == 0) continue;
      final lines = <MoveLineDraft>[];
      for (final b in r.boxLines) {
        lines.add(MoveLineDraft(
          accountId: b.accountId,
          debitMinor: b.diffMinor > 0 ? b.diffMinor : 0,
          creditMinor: b.diffMinor < 0 ? -b.diffMinor : 0,
          currencyId: 1,
          amountMinor: b.diffMinor.abs(),
        ));
      }
      for (final p in r.partyLines) {
        lines.add(MoveLineDraft(
          accountId: p.isReceivable ? acc112 : acc211,
          partyId: p.partyId,
          debitMinor: p.isReceivable
              ? (p.diffMinor > 0 ? p.diffMinor : 0)
              : (p.diffMinor < 0 ? -p.diffMinor : 0),
          creditMinor: p.isReceivable
              ? (p.diffMinor < 0 ? -p.diffMinor : 0)
              : (p.diffMinor > 0 ? p.diffMinor : 0),
          currencyId: 1,
          amountMinor: p.diffMinor.abs(),
        ));
      }
      if (r.netDebitMinor > 0) {
        lines.add(MoveLineDraft(
            accountId: acc44,
            creditMinor: r.netDebitMinor,
            currencyId: 1,
            amountMinor: r.netDebitMinor));
      } else {
        lines.add(MoveLineDraft(
            accountId: acc55,
            debitMinor: -r.netDebitMinor,
            currencyId: 1,
            amountMinor: -r.netDebitMinor));
      }
      // السجل أولاً (قیده NULL) فيحمل القيد والحركات مرجعه الصحيح
      // من ولادتهما — لا تحديث لمرحّل (حواجز التجميد تحرسه).
      await customStatement(
        'INSERT INTO fx_revaluations (currency_id, reval_date, rate_to_base, '
        'move_id, uuid, created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, NULL, ?, ?, ?, 0)',
        [r.currencyId, dateText, r.rateToBase!, const Uuid().v4(), now, now],
      );
      final revalId =
          (await customSelect('SELECT last_insert_rowid() AS id').getSingle())
              .data['id'] as int;
      final moveId = await v_insertMoveDraftWithinTx(this, MoveDraft(
        journalId: journalId,
        dateText: dateText,
        narration: 'إعادة تقييم ${r.code} بلقطة ${r.rateDate}',
        refDocType: 'fx_reval',
        refDocId: revalId,
        lines: lines,
      ));
      await v_postMoveWithinTx(this, moveId, sequenceKind: 'move_cash');
      await customStatement(
          'UPDATE fx_revaluations SET move_id = ? WHERE id = ?',
          [moveId, revalId]);
      // حركات تعديل الصناديق: الأصلي صفرٌ (لا نقد أصلي تحرك — تقييم
      // لا مال) والمكافئ الأساسي هو الفرق ذاته — بمرجع السجل.
      for (final b in r.boxLines) {
        await customStatement(
          "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
          "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
          "uuid, created_at, updated_at, is_deleted) "
          "VALUES (?, ?, 0, ?, ?, 'fx_reval', ?, NULL, ?, ?, ?, 0)",
          [
            b.boxId,
            b.diffMinor > 0 ? 'reval_in' : 'reval_out',
            b.diffMinor.abs(),
            baseCurrencyFxRate,
            revalId,
            const Uuid().v4(),
            now,
            now,
          ],
        );
      }
      await v_recordDocEventTx(this,
          entityType: 'fx_reval',
          table: 'fx_revaluations',
          entityId: revalId,
          action: 'posted');
      posted.add(revalId);
    }
    return posted;
  });
}

/// بذر دفعة السندات (س-61): تفعيل حسابَي فروق العملة الجاهزين معطلين
/// (44 أرباحها و55 خسائرها — F-123/D-085 معروضان: تفعيل إعداداً بلا
/// واجهة إعدادات بعد، نتيجة تقديم D-070 لتعدد العملات إلى م1-نواة).
/// البذر فاحص الحالة ذاته فآمن التكرار.
Future<void> _seedVoucherBaseline() async {
  await customStatement(
      "UPDATE accounts SET is_active = 1 "
      "WHERE code IN ('44', '55') AND is_active = 0");
}

// ═══════════════════════════════════════════════════════════════════
// دفعة (6) التقارير والإغلاق — الدفعة السادسة والأخيرة من م1-نواة
// (س-71..س-78، D-088..D-090 معروضة): التقارير الخمسة قراءات من المرحّل
// حصراً بلا جداول تجميع مخزنة (D-089 معروض — السجل مصدراً D-067)،
// والإقفال حالة الفترة وحدها بحدثَي سجل موثقين (D-090 معروض)، وحاجز
// الإقفال الثالث مُشغِّلات v9 فوق حاجزَي المجال والمحرك (نمط D-067).
// ═══════════════════════════════════════════════════════════════════

/// صف الفترة (المدى والحالة) — حرس قراءة المستندات والإقفال.
Future<(String, String, String)?> _periodRowTx(int periodId) async {
  final rows = await customSelect(
    'SELECT start_date_text, end_date_text, state FROM periods '
    'WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(periodId)],
  ).get();
  if (rows.isEmpty) return null;
  final data = rows.first.data;
  return (
    data['start_date_text'] as String,
    data['end_date_text'] as String,
    data['state'] as String,
  );
}

/// مسودات فترة قائمة بكل المستندات القيدية الخمسة (س-20: «تظهر قائمة
/// المستندات المفتوحة (المسودات) في الفترة لطلب حسمها أولاً») — والمسودة
/// بلا رقم فتلقب «مسودة #المعرف» (الترقيم لحظة الترحيل حصراً — 07 §1.9).
Future<List<PeriodDraftInfo>> periodOpenDrafts(int periodId) async {
  final row = await _periodRowTx(periodId);
  if (row == null) return const <PeriodDraftInfo>[];
  final (startDateText, endDateText, _) = row;
  final rows = await customSelect(
    "SELECT 'move' AS doc_type, id, '' AS number, date_text AS doc_date "
    'FROM moves WHERE is_deleted = 0 AND state = '
    "'draft' AND date_text BETWEEN ?1 AND ?2 "
    'UNION ALL '
    "SELECT 'invoice', id, number, invoice_date FROM invoices "
    "WHERE is_deleted = 0 AND state = 'draft' "
    'AND invoice_date BETWEEN ?1 AND ?2 '
    'UNION ALL '
    "SELECT 'voucher', id, number, voucher_date FROM vouchers "
    "WHERE is_deleted = 0 AND state = 'draft' "
    'AND voucher_date BETWEEN ?1 AND ?2 '
    'UNION ALL '
    "SELECT 'box_transfer', id, number, transfer_date FROM box_transfers "
    "WHERE is_deleted = 0 AND state = 'draft' "
    'AND transfer_date BETWEEN ?1 AND ?2 '
    'UNION ALL '
    "SELECT 'cash_adjustment', id, number, adjustment_date "
    'FROM cash_adjustments '
    "WHERE is_deleted = 0 AND state = 'draft' "
    'AND adjustment_date BETWEEN ?1 AND ?2',
    variables: [
      Variable.withString(startDateText),
      Variable.withString(endDateText),
    ],
  ).get();
  return [
    for (final r in rows)
      PeriodDraftInfo(
        docType: r.data['doc_type'] as String,
        docId: r.data['id'] as int,
        label: (r.data['number'] as String).isEmpty
            ? 'مسودة #${r.data['id']}'
            : r.data['number'] as String,
        dateText: r.data['doc_date'] as String,
      ),
  ];
}

/// إقفال فترة (س-20): مسوداتها تُعرض وتُطلب حسمها بتأكيد صريح — رحّلها
/// أو أكّد تركها معلقة لا تُرحَّل حتى الفك — ثم الحالة «مقفلة» وحدث
/// سجل موثق بلقطة المسودات عند القفل (لا مستندات تُمسّ هنا إطلاقاً:
/// المرحّل مجمد أصلاً — 07 §1.3).
Future<void> closePeriod(int periodId, {required bool draftsConfirmed}) {
  return transaction(() async {
    final row = await _periodRowTx(periodId);
    if (row == null) {
      throw StateError('الفترة $periodId غير موجودة');
    }
    final (startDateText, endDateText, state) = row;
    final drafts = await periodOpenDrafts(periodId);
    final errors = validatePeriodClose(
      periodId: periodId,
      startDateText: startDateText,
      endDateText: endDateText,
      isOpen: state == 'open',
      openDraftsCount: drafts.length,
      draftsConfirmed: draftsConfirmed,
    );
    if (errors.isNotEmpty) {
      throw PeriodClosingException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(periods)..where((t) => t.id.equals(periodId))).write(
      PeriodsCompanion(
        state: const Value('closed'),
        updatedAt: Value(now),
      ),
    );
    await into(events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await deviceId(),
        entityType: 'period',
        entityId: Value(periodId),
        action: 'period_closed',
        payload: await sealLogText(jsonEncode(<String, Object?>{
          'period_id': periodId,
          'start_date_text': startDateText,
          'end_date_text': endDateText,
          'open_drafts': [
            for (final d in drafts)
              <String, Object?>{
                'doc_type': d.docType,
                'doc_id': d.docId,
                'label': d.label,
                'date_text': d.dateText,
              },
          ],
        })),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

/// فكُّ الإقفال (س-20/س2): طارئ بسبب نصي إلزامي يوثق في السجل بلقطة
/// «لماذا فُتح» — والتقارير التاريخية لا تتأثر إطلاقاً فمصدرها المرحّل
/// المجمد (D-090 معروض: لقطة «كما قُفل» الختامية مع الإقفال السنوي م2).
Future<void> openPeriod(int periodId, {required String reason}) {
  return transaction(() async {
    final row = await _periodRowTx(periodId);
    if (row == null) {
      throw StateError('الفترة $periodId غير موجودة');
    }
    final (startDateText, endDateText, state) = row;
    final errors = validatePeriodOpen(
      periodId: periodId,
      isClosed: state == 'closed',
      reason: reason,
    );
    if (errors.isNotEmpty) {
      throw PeriodClosingException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(periods)..where((t) => t.id.equals(periodId))).write(
      PeriodsCompanion(state: const Value('open'), updatedAt: Value(now)),
    );
    await into(events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await deviceId(),
        entityType: 'period',
        entityId: Value(periodId),
        action: 'period_opened',
        payload: await sealLogText(jsonEncode(<String, Object?>{
          'period_id': periodId,
          'start_date_text': startDateText,
          'end_date_text': endDateText,
          'reopen_reason': reason,
        })),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

// ═══ الدفعة 32 (تاسعة م2): الإقفال السنوي (س-21/F-077/D-068) ═══
// ثلاثة قيود إغلاق ثم افتتاحية السنة الجديدة — كلها عبر المحرك الموحد
// حصراً (07 §1.1) بترقيم move_general من دفتر القيد العام، وقيودُ
// الإغلاق الثلاثة وحدها تُرحَّل بتاريخ ذي الحجة داخل فترتها المقفلة
// (استثناء محركي موثق على _postMoveWithinTx — جزء من عملية الإقفال
// ذاتها). السنة تُقفل «مقفلة» ولا ترحيل فيها أبداً والافتتاحية بسنة
// جديدة شطرها الشهري مفتوح. حاضنتا المعاينة والنتيجة (YearClosePreview/
// YearCloseResult) بالمجال النقي — التخزين يملؤها من قراءاته.

/// قراءة أرصدة الحسابات الورقية حتى تاريخ ما (مجمّعةً من المرحّل) —
/// مصدر الخطة النقية، والصياغة بالمجال لا هنا (نمط س-50).
Future<List<YearCloseAccountBalance>> _yearCloseBalancesUntil(
    String endDateText) async {
  // ن-01 (س321): الرصيد من المرحّل الصافي حصراً — الشرطان داخل
  // تجميع فرعي يرشّح قبل الجمع (posted + غير محذوف + داخل النطاق)
  // لا داخل ON لـ LEFT JOIN فلا يُرشِّحان شيئاً (علة الأصل).
  final rows = await customSelect(
    'SELECT a.id AS id, a.code AS code, a.name AS name, a.type AS type, '
    'a.normal_side AS normal_side, a.is_leaf AS is_leaf, '
    'COALESCE(b.debit_minor, 0) AS debit_minor, '
    'COALESCE(b.credit_minor, 0) AS credit_minor '
    'FROM accounts a '
    'LEFT JOIN ('
    'SELECT l.account_id AS account_id, '
    'SUM(l.debit_minor) AS debit_minor, '
    'SUM(l.credit_minor) AS credit_minor '
    'FROM move_lines l '
    'JOIN moves m ON m.id = l.move_id '
    'WHERE m.state = \'posted\' AND m.is_deleted = 0 '
    'AND l.is_deleted = 0 AND m.date_text <= ?1 '
    'GROUP BY l.account_id'
    ') b ON b.account_id = a.id '
    'ORDER BY a.code',
    variables: [Variable.withString(endDateText)],
  ).get();
  return [
    for (final r in rows)
      YearCloseAccountBalance(
        accountId: r.data['id'] as int,
        code: r.data['code'] as String,
        name: r.data['name'] as String,
        type: AccountType.values.byName(r.data['type'] as String),
        normalSide: NormalSide.values.byName(r.data['normal_side'] as String),
        isLeaf: (r.data['is_leaf'] as int) != 0,
        debitMinor: r.data['debit_minor'] as int,
        creditMinor: r.data['credit_minor'] as int,
      ),
  ];
}

/// ن-30 (س323): أرصدة الأطراف على حسابات السيطرة حتى تاريخ الإقفال —
/// مجمّعةً من المرحّل الصافي حصراً (عرف ن-01 نفسه) بالتجميع المركّب
/// (حساب، طرف، عملة): الأساسي بجانبيه وصافي عملة السطر الموقَّع
/// (موجب مدين وسالب دائن). المجموعة بلا طرف (party_id IS NULL) تحمل
/// البقايا فلا يضيع متبقٍ على حساب السيطرة، وتُفتح سطراً مجملًا.
Future<List<YearClosePartyBalance>> _yearClosePartyBalancesUntil(
    String endDateText) async {
  final rows = await customSelect(
    'SELECT l.account_id AS account_id, l.party_id AS party_id, '
    'l.currency_id AS currency_id, '
    'SUM(l.debit_minor) AS debit_minor, '
    'SUM(l.credit_minor) AS credit_minor, '
    'SUM(CASE WHEN l.debit_minor > 0 THEN 1 ELSE -1 END * '
    'COALESCE(l.amount_minor, l.debit_minor + l.credit_minor)) '
    'AS doc_net_minor '
    'FROM move_lines l '
    'JOIN moves m ON m.id = l.move_id '
    "WHERE m.state = 'posted' AND m.is_deleted = 0 "
    'AND l.is_deleted = 0 AND m.date_text <= ?1 '
    'AND l.party_id IS NOT NULL '
    'AND l.account_id IN (SELECT id FROM accounts WHERE code IN '
    "('112', '211')) "
    'GROUP BY l.account_id, l.party_id, l.currency_id '
    'UNION ALL '
    'SELECT l.account_id AS account_id, NULL AS party_id, '
    'l.currency_id AS currency_id, '
    'SUM(l.debit_minor) AS debit_minor, '
    'SUM(l.credit_minor) AS credit_minor, '
    'SUM(CASE WHEN l.debit_minor > 0 THEN 1 ELSE -1 END * '
    'COALESCE(l.amount_minor, l.debit_minor + l.credit_minor)) '
    'AS doc_net_minor '
    'FROM move_lines l '
    'JOIN moves m ON m.id = l.move_id '
    "WHERE m.state = 'posted' AND m.is_deleted = 0 "
    'AND l.is_deleted = 0 AND m.date_text <= ?1 '
    'AND l.party_id IS NULL '
    'AND l.account_id IN (SELECT id FROM accounts WHERE code IN '
    "('112', '211')) "
    'GROUP BY l.account_id, l.currency_id',
    variables: [Variable.withString(endDateText)],
  ).get();
  return [
    for (final r in rows)
      YearClosePartyBalance(
        accountId: r.data['account_id'] as int,
        partyId: r.data['party_id'] as int?,
        currencyId: r.data['currency_id'] as int,
        baseDebitMinor: r.data['debit_minor'] as int,
        baseCreditMinor: r.data['credit_minor'] as int,
        docNetMinor: r.data['doc_net_minor'] as int,
      ),
  ];
}

/// جمع أخطاء الإقفال السنوي — مشترك بين المعاينة والتنفيذ فلا يُرى
/// ما لا يُنفذ ولا يُنفذ ما لم يُرَ (نمط المعاينة D-183).
Future<(List<YearCloseValidationError>, FiscalYear, List<Period>)>
    _collectYearCloseErrors(int fiscalYearId) async {
  final yearRows = await (select(fiscalYears)
        ..where((t) => t.id.equals(fiscalYearId)))
      .get();
  if (yearRows.isEmpty) {
    throw StateError('لا سنة مالية بالمعرف $fiscalYearId');
  }
  final year = yearRows.single;
  final yearPeriods = await (select(periods)
        ..where((t) => t.fiscalYearId.equals(fiscalYearId))
        ..orderBy([(t) => OrderingTerm.asc(t.startDateText)]))
      .get();
  final errors = <YearCloseValidationError>[];
  if (year.state == 'closed') {
    errors.add(FiscalYearAlreadyClosed(year.name));
  }
  final openCount = yearPeriods.where((p) => p.state == 'open').length;
  if (openCount > 0) {
    errors.add(YearHasOpenPeriods(year.name, openCount));
  }
  final nextName =
      (int.parse(year.name) + 1).toString();
  final nextRows = await (select(fiscalYears)
        ..where((t) => t.name.equals(nextName)))
      .get();
  if (nextRows.isNotEmpty) {
    errors.add(NextFiscalYearExists(nextName));
  }
  final index = LedgerAccountIndex.build(await allLedgerAccounts());
  if (index.byCode('332') == null) {
    errors.add(const YearCloseAccountMissing('332'));
  }
  if (index.byCode('331') == null) {
    errors.add(const YearCloseAccountMissing('331'));
  }
  return (errors, year, yearPeriods);
}

/// معاينة الإقفال السنوي — قراءة خالصة: الحالة والفترات والميزان
/// والخطة الكاملة (س-21: «مراجعة ميزان المراجعة والنتيجة قبلية») —
/// والخطة تُحسب دائماً ولو كانت الفترات مفتوحة فالمراجعة قبلية أول
/// خطوة، أما الجاهزية فأخطاء الرفض هي التي تحكمها ([YearClosePreview.isReady]).
Future<YearClosePreview> fiscalYearClosePreview(int fiscalYearId) async {
  final (errors, year, yearPeriods) =
      await _collectYearCloseErrors(fiscalYearId);
  final balances = await _yearCloseBalancesUntil(year.endDateText);
  final index = LedgerAccountIndex.build(await allLedgerAccounts());
  final plan = buildYearClosePlan(
    balances: balances,
    resultAccountId: index.byCode('332')!.id,
    retainedAccountId: index.byCode('331')!.id,
    // ن-48 (س-أ2): المسحوبات تُقفل سنوياً إلى 331 (لا رصيداً دائراً).
    drawingsAccountId: index.byCode('321')?.id,
    // ن-30: أسطر الأطراف بعملاتها بدل السطر المجمل على 112/211.
    partyBalances:
        await _yearClosePartyBalancesUntil(year.endDateText),
  );
  return YearClosePreview(
    yearName: year.name,
    startDateText: year.startDateText,
    endDateText: year.endDateText,
    yearClosed: year.state == 'closed',
    periodsCount: yearPeriods.length,
    openPeriodsCount: yearPeriods.where((p) => p.state == 'open').length,
    trialTotals: await trialBalanceTotalsOf(),
    plan: plan,
  );
}

/// تنفيذ الإقفال السنوي (س-21/F-077) — معاملة ذرية واحدة:
/// (1) قيد إغلاق الإيرادات: كل إيرادٍ يُصفَّر بالجانب المعاكس لرصيده /
/// 332 يقابله. (2) قيد إغلاق المصروفات: 332 مدين / كل مصروفٍ يُصفَّر.
/// (3) قيد الصافي: ربح 332 مدين / 331 دائن (خسارة بالعكس، صفر بلا
/// قيد). (4) بذر السنة التالية بفتراتها الشهرية المفتوحة. (5) قيد
/// الافتتاحية عليها بأرصدة الحسابات الميزانية — والنتيجة قدمت إلى
/// 331 فدخلت ضمنها. (6) السنة «مقفلة» وحدث سجل موثق باللقطة الكاملة.
Future<YearCloseResult> fiscalYearClose(int fiscalYearId) {
  return transaction(() async {
    final (errors, year, yearPeriods) =
        await _collectYearCloseErrors(fiscalYearId);
    if (errors.isNotEmpty) {
      throw YearCloseException(errors);
    }
    final index = LedgerAccountIndex.build(await allLedgerAccounts());
    final resultAccount = index.byCode('332')!;
    final retainedAccount = index.byCode('331')!;
    final plan = buildYearClosePlan(
      balances: await _yearCloseBalancesUntil(year.endDateText),
      resultAccountId: resultAccount.id,
      retainedAccountId: retainedAccount.id,
      // ن-48 (س-أ2): المسحوبات تُقفل سنوياً إلى 331 (لا رصيداً دائراً).
      drawingsAccountId: index.byCode('321')?.id,
      // ن-30: أسطر الأطراف بعملاتها بدل السطر المجمل على 112/211.
      partyBalances:
          await _yearClosePartyBalancesUntil(year.endDateText),
    );
    final generalRows = await (select(journals)
          ..where((t) => t.code.equals('general')))
        .get();
    if (generalRows.isEmpty) {
      throw StateError('دفتر القيد العام غائب عن البذر');
    }
    final generalJournalId = generalRows.single.id;
    final now = DateTime.now().millisecondsSinceEpoch;

    Future<int> postEngineMove({
      required String dateText,
      required String narration,
      required List<YearCloseLine> accountLines,
      required YearCloseLine? resultLine,
      bool bypass = false,
      String refType = 'fiscal_year',
    }) async {
      // ن-30 (س323): أسطر التفصيل تحمل طرفها وعملتها ومبلغها بلقطة
      // سعرها الفعّالة — فتنتقل ذمم الأطراف إلى السنة الجديدة قائمة.
      final lines = <MoveLineDraft>[
        for (final l in accountLines)
          MoveLineDraft(
            accountId: l.accountId,
            debitMinor: l.debitMinor,
            creditMinor: l.creditMinor,
            partyId: l.partyId,
            currencyId: l.currencyId,
            amountMinor: l.amountMinor,
            fxRate: l.fxRate,
          ),
        if (resultLine != null)
          MoveLineDraft(
            accountId: resultLine.accountId,
            debitMinor: resultLine.debitMinor,
            creditMinor: resultLine.creditMinor,
          ),
      ];
      final moveId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: generalJournalId,
        dateText: dateText,
        narration: narration,
        refDocType: refType,
        refDocId: fiscalYearId,
        lines: lines,
      ));
      return _postMoveWithinTx(
        moveId,
        sequenceKind: ledgerMoveSequenceKind,
        bypassClosedPeriod: bypass,
      );
    }

    // (1) إغلاق الإيرادات — 332 يستقبل صافيها دائناً (وبالنادر مديناً
    // إن غلبته العكسية 42)، وصفرُ الصافي مع وجود أسطرٍ يعني تعادلها
    // داخلياً فلا سطر لـ332 أصلاً — والقيد متوازن بالبناء في الحالين.
    YearCloseLine? incomeCounterpart;
    if (plan.incomeTotalMinor > 0) {
      incomeCounterpart = YearCloseLine(
          accountId: resultAccount.id, creditMinor: plan.incomeTotalMinor);
    } else if (plan.incomeTotalMinor < 0) {
      incomeCounterpart = YearCloseLine(
          accountId: resultAccount.id,
          debitMinor: -plan.incomeTotalMinor);
    }
    final incomeMoveId = plan.incomeLines.isEmpty
        ? null
        : await postEngineMove(
            dateText: year.endDateText,
            narration: 'إغلاق إيرادات سنة ${year.name}',
            accountLines: plan.incomeLines,
            resultLine: incomeCounterpart,
            bypass: true,
          );

    // (2) إغلاق المصروفات — 332 مدين بصافيها (ودائناً إن غلبت العكسية
    // 53) — والقيد متوازن بالبناء.
    YearCloseLine? expenseCounterpart;
    if (plan.expenseTotalMinor > 0) {
      expenseCounterpart = YearCloseLine(
          accountId: resultAccount.id, debitMinor: plan.expenseTotalMinor);
    } else if (plan.expenseTotalMinor < 0) {
      expenseCounterpart = YearCloseLine(
          accountId: resultAccount.id,
          creditMinor: -plan.expenseTotalMinor);
    }
    final expenseMoveId = plan.expenseLines.isEmpty
        ? null
        : await postEngineMove(
            dateText: year.endDateText,
            narration: 'إغلاق مصروفات سنة ${year.name}',
            accountLines: plan.expenseLines,
            resultLine: expenseCounterpart,
            bypass: true,
          );

    // (3) الصافي إلى 331 — ربح 332 مدين/331 دائن والخسارة بالعكس.
    int? netMoveId;
    if (plan.netResultMinor != 0) {
      final isProfit = plan.netResultMinor > 0;
      final amount = plan.netResultMinor.abs();
      netMoveId = await postEngineMove(
        dateText: year.endDateText,
        narration:
            'نقل نتيجة سنة ${year.name} (${isProfit ? 'ربح' : 'خسارة'}) '
            'إلى الأرباح المحتجزة',
        accountLines: [
          isProfit
              ? YearCloseLine(
                  accountId: retainedAccount.id, creditMinor: amount)
              : YearCloseLine(
                  accountId: retainedAccount.id, debitMinor: amount),
        ],
        resultLine: isProfit
            ? YearCloseLine(
                accountId: resultAccount.id, debitMinor: amount)
            : YearCloseLine(
                accountId: resultAccount.id, creditMinor: amount),
        bypass: true,
      );
    }

    // (3-ب) ن-48 (س-أ2 — قرار المالك): إقفال المسحوبات إلى الأرباح
    // المحتجزة — رصيد المسحوبات يُصفَّر دائناً و331 مدينٌ مقابله، فلا
    // تدخل الافتتاحية رصيداً دائراً ولا يُقفل شططاً في رأس المال
    // (ترجيحه المحاسبي المعروض عليه: الإقفال السنوي العرف في 331).
    int? drawingsMoveId;
    if (plan.drawingsLines.isNotEmpty) {
      final drawingsLine = plan.drawingsLines.single;
      final amount = plan.drawingsTotalMinor.abs();
      drawingsMoveId = await postEngineMove(
        dateText: year.endDateText,
        narration: 'إقفال مسحوبات سنة ${year.name} إلى الأرباح المحتجزة',
        accountLines: [drawingsLine],
        resultLine: plan.drawingsTotalMinor > 0
            ? YearCloseLine(
                accountId: retainedAccount.id, debitMinor: amount)
            : YearCloseLine(
                accountId: retainedAccount.id, creditMinor: amount),
        bypass: true,
      );
    }

    // (4) بذر السنة التالية بفتراتها الشهرية المفتوحة (D-068).
    final nextYear = int.parse(year.name) + 1;
    final nextYearId = await into(fiscalYears).insert(
      FiscalYearsCompanion.insert(
        name: nextYear.toString(),
        startDateText: '$nextYear-01-01',
        endDateText: '$nextYear-12-31',
        state: 'open',
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    for (var month = 1; month <= 12; month++) {
      final mm = month.toString().padLeft(2, '0');
      final lastDay = DateTime(nextYear, month + 1, 0).day;
      await into(periods).insert(
        PeriodsCompanion.insert(
          fiscalYearId: nextYearId,
          startDateText: '$nextYear-$mm-01',
          endDateText: '$nextYear-$mm-${lastDay.toString().padLeft(2, '0')}',
          state: 'open',
          uuid: const Uuid().v4(),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    }

    // (5) افتتاحية السنة الجديدة — بسنة مفتوحة فترحَّل بالمسار العادي
    // بلا أي استثناء، و332 مستبعدة (صفر بعد الصافي) — ومرجعها المميز
    // fiscal_year_opening كي تعرفه قراءة الميزانية وتتأسس منه بعد
    // الإقفال (قيود الإغلاق الثلاثة بمرجع fiscal_year وحدها لا تُعتبر
    // افتتاحاً).
    int? openingMoveId;
    if (plan.openingLines.isNotEmpty) {
      openingMoveId = await postEngineMove(
        dateText: '$nextYear-01-01',
        narration: 'قيد افتتاح سنة $nextYear',
        accountLines: plan.openingLines,
        resultLine: null,
        refType: 'fiscal_year_opening',
      );
    }

    // (6) السنة «مقفلة» وحدث سجل موثق باللقطة الكاملة (07 §2.3).
    await (update(fiscalYears)..where((t) => t.id.equals(fiscalYearId)))
        .write(FiscalYearsCompanion(
      state: const Value('closed'),
      updatedAt: Value(now),
    ));
    await into(events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await deviceId(),
        entityType: 'fiscal_year',
        entityId: Value(fiscalYearId),
        action: 'fiscal_year_closed',
        payload: await sealLogText(jsonEncode(<String, Object?>{
          'year_name': year.name,
          'start_date_text': year.startDateText,
          'end_date_text': year.endDateText,
          'income_total_minor': plan.incomeTotalMinor,
          'expense_total_minor': plan.expenseTotalMinor,
          'net_result_minor': plan.netResultMinor,
          'income_move_id': incomeMoveId,
          'expense_move_id': expenseMoveId,
          'net_move_id': netMoveId,
          'drawings_move_id': drawingsMoveId,
          'opening_move_id': openingMoveId,
          'next_year_id': nextYearId,
          'periods_closed': yearPeriods.length,
        })),
        uuid: const Uuid().v4(),
      ),
    );
    return YearCloseResult(
      yearName: year.name,
      nextYearName: nextYear.toString(),
      closingMoveIds: [
        if (incomeMoveId != null) incomeMoveId,
        if (expenseMoveId != null) expenseMoveId,
        if (netMoveId != null) netMoveId,
        // ن-48 (س-أ2): قيد إقفال المسحوبات رابع قيود الإغلاق.
        if (drawingsMoveId != null) drawingsMoveId,
      ],
      openingMoveId: openingMoveId,
      netResultMinor: plan.netResultMinor,
      nextYearId: nextYearId,
    );
  });
}

// ═══════════════════════════════════════════════════════════════
// استيراد البيانات — النواة (D-208/§25.11 — الدفعة الأولى من ثلاث):
// التخطيط من قراءات القاعدة الحية ثم التنفيذ بمعاملة واحدة كل-أو-لا
// شيء (07 §2.4) وحدث الاستيراد بنفس المعاملة (لا حدث بلا عملية ولا
// عملية بلا حدث — D-076) والنسخة الحدثية شرط اعتماد (§25.6).
// ═══════════════════════════════════════════════════════════════


/// مرجع العملات الحية للاستيراد — المعطل لا يُستورد إليه: عملة
/// الاستيراد يجب أن تكون حية بجدول العملات (فحص المرجع §25.5).
Future<Map<String, ImportCurrencyRef>> importCurrencyIndex() async {
  final index = <String, ImportCurrencyRef>{};
  for (final r in await currenciesOf()) {
    index[normalizeCurrencyCode(r.code)] = ImportCurrencyRef(
      id: r.id,
      code: r.code,
      minorUnits: r.minorUnits,
      // ن-39 (س324): أساسيّتها تُحمل معها فيتحوّل حد الائتمان
      // للمقياس الصحيح (الأساسية كما هي والأجنبية بآخر سعر).
      isBase: r.isBase,
    );
  }
  return index;
}

/// تخطيط استيراد الأطراف من القاعدة — الفهارس من قراءاتها الحية
/// (المعطل يبقى بالفهرس: اسمه ورقمه محجوزان ما دام الصف حياً — س-33)
/// ثم التخطيط النقي بأكمله.
Future<PartiesImportPlan> planPartiesImportFromDb(
  PartiesFileParse parse, {
  required ImportExistingPolicy policy,
}) async {
  final rows = await customSelect(
    'SELECT id, number, name, is_active FROM parties WHERE is_deleted = 0',
  ).get();
  final index = PartyUniquenessIndex.build([
    for (final r in rows)
      ExistingParty(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        name: r.data['name'] as String,
        isActive: (r.data['is_active'] as int) == 1,
      ),
  ]);
  return planPartiesImport(
    parse,
    currencies: await importCurrencyIndex(),
    existing: index,
    policy: policy,
    // ن-39 (س324): آخر أسعار الأجنبية — بها يتحوّل حد الائتمان
    // إلى المقياس الأساسي الواحد.
    latestRateByCurrency: await latestImportRatesByCurrency(),
  );
}

/// تخطيط استيراد الأصناف من القاعدة — وحدات وتفاصيل الأصناف القائمة
/// (الوحدة والأسعار وعملتها) للفروق الحقيقية ولحارس وحدة الصنف.
Future<ItemsImportPlan> planItemsImportFromDb(
  ItemsFileParse parse, {
  required ImportExistingPolicy policy,
}) async {
  final unitRows = await customSelect(
    'SELECT id, name FROM units WHERE is_deleted = 0',
  ).get();
  final unitIndex = UnitUniquenessIndex.build([
    for (final r in unitRows)
      ExistingUnit(
        id: r.data['id'] as int,
        name: r.data['name'] as String,
        isActive: true,
      ),
  ]);
  final itemRows = await customSelect(
    'SELECT i.id, i.sku, i.name, i.purchase_price_minor, '
    'i.sale_price_minor, i.price_currency_id, i.min_qty, '
    'u.name AS unit_name '
    'FROM items i LEFT JOIN units u ON u.id = i.base_unit_id '
    'WHERE i.is_deleted = 0',
  ).get();
  final details = <int, ExistingItemImportRef>{};
  final forIndex = <ExistingItem>[];
  for (final r in itemRows) {
    final id = r.data['id'] as int;
    forIndex.add(ExistingItem(
      id: id,
      sku: r.data['sku'] as String,
      name: r.data['name'] as String,
      isActive: true,
    ));
    details[id] = ExistingItemImportRef(
      id: id,
      sku: r.data['sku'] as String,
      name: r.data['name'] as String,
      unitName: (r.data['unit_name'] as String?) ?? '',
      purchasePriceMinor: r.data['purchase_price_minor'] as int,
      salePriceMinor: r.data['sale_price_minor'] as int,
      priceCurrencyId: r.data['price_currency_id'] as int,
      // س351 (خاتمة IC-11): الحد الأدنى القائم للفرق الصادق وحكم
      // المساوي (IC-10) — بوحدة الأساسية كما خُزّن (د6).
      minQty: r.data['min_qty'] as int?,
    );
  }
  // IC-11 (ن-87 — م8-3): فهرس الباركودات القائمة بالمفتاح
  // المطبَّع (م8-2) — حارس رمز لصنفين بالمعاينة والتنفيذ جميعاً.
  final barcodeRows = await customSelect(
    'SELECT b.item_id AS item_id, b.barcode AS barcode '
    'FROM item_barcodes b JOIN items i ON i.id = b.item_id '
    'WHERE b.is_deleted = 0 AND i.is_deleted = 0',
  ).get();
  final existingBarcodes = <String, int>{};
  for (final r in barcodeRows) {
    final key =
        normalizedUniquenessKey(r.data['barcode'] as String);
    if (key.isNotEmpty) {
      existingBarcodes.putIfAbsent(key, () => r.data['item_id'] as int);
    }
  }
  return planItemsImport(
    parse,
    currencies: await importCurrencyIndex(),
    existing: ItemUniquenessIndex.build(forIndex),
    units: unitIndex,
    existingDetails: details,
    policy: policy,
    existingBarcodes: existingBarcodes,
  );
}

/// تنفيذ استيراد الأطراف — معاملة واحدة: إعادة تحقق حية ثم الإدراج
/// والتحديث ثم حدث الاستيراد بنفس المعاملة. أي اصطدام بالحية يرفع
/// [ImportExecutionException] فترجع المعاملة كلها بلا أي كتابة.
///
/// [eventBackupName] اسم النسخة الحدثية قبل الاعتماد — لا اعتماد
/// بلا نسخة (§25.6) حرساً ثانوياً بعد بوابة الواجهة.
Future<ImportExecutionResult> executePartiesImport(
  PartiesImportPlan plan, {
  required String eventBackupName,
  int? userId,
}) {
  assert(eventBackupName.trim().isNotEmpty,
      'لا اعتماد بلا نسخة حدثية (§25.6)');
  return transaction(() async {
    final live = await customSelect(
      'SELECT id, number, name, is_active FROM parties WHERE is_deleted = 0',
    ).get();
    final liveIndex = PartyUniquenessIndex.build([
      for (final r in live)
        ExistingParty(
          id: r.data['id'] as int,
          number: r.data['number'] as String,
          name: r.data['name'] as String,
          isActive: (r.data['is_active'] as int) == 1,
        ),
    ]);
    for (final c in plan.creates) {
      final byNumber = liveIndex.byNumberKey(c.number);
      if (byNumber != null) {
        throw ImportExecutionException(
            'الكود ${c.number} مستخدم للطرف: ${byNumber.displayLabel} '
            '— القاعدة تغيرت بين المعاينة والاعتماد.');
      }
      final byName = liveIndex.byLiteralName(c.name);
      if (byName != null) {
        throw ImportExecutionException('الاسم «${c.name}» مستخدم '
            'للطرف: ${byName.displayLabel}.');
      }
    }
    var created = 0;
    for (final c in plan.creates) {
      await insertParty(
        number: c.number,
        name: c.name,
        kind: c.kindStorage,
        defaultCurrencyId: c.currencyId,
        creditLimitBaseMinor: c.creditLimitBaseMinor,
      );
      created++;
    }
    var updated = 0;
    for (final u in plan.updates) {
      final row = await (select(parties)..where((t) =>
          t.id.equals(u.partyId) & t.isDeleted.equals(false)))
          .getSingleOrNull();
      if (row == null) {
        throw const ImportExecutionException('الطرف المزمع تحديثه غاب '
            'عن القاعدة بين المعاينة والاعتماد.');
      }
      // التحديث وصفيّات v1 حصراً: الاسم (د-2) — لا مساس بالرقم ولا
      // بالنوع ولا بالعملة ولا بحد الائتمان من هذا المسار.
      await (update(parties)..where((t) => t.id.equals(u.partyId))).write(
        PartiesCompanion(
          name: Value(sanitizeFreeName(u.newName)),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );
      updated++;
    }
    await recordSystemEvent('import_performed', userId: userId, payload: {
      'unit': 'parties',
      'template': 'parties,1',
      'separator': plan.semicolonUsed ? '؛' : ',',
      'policy': importPolicyLabel(plan.policy),
      'rows': plan.totalDataRows,
      'created': created,
      'updated': updated,
      'skipped': plan.skipped.length,
      'event_backup': eventBackupName,
      if (plan.overSoftLimit) 'warning': 'over_soft_limit',
    });
    return ImportExecutionResult(
      created: created,
      updated: updated,
      skipped: plan.skipped.length,
    );
  });
}

/// تنفيذ استيراد الأصناف — معاملة واحدة: وحدات الخطة الآلية أولاً
/// (القائمة بمعرّفها والغائب يُنشأ بوحدة أساسية بعامل 1 — §25.4)
/// ثم الأصناف الجديدة بالبضاعة حصراً (حد موثق v1) ثم التحديثات
/// الوصفية (الاسم والسعران — د-2) ثم حدث الاستيراد.
Future<ImportExecutionResult> executeItemsImport(
  ItemsImportPlan plan, {
  required String eventBackupName,
  int? userId,
}) {
  assert(eventBackupName.trim().isNotEmpty,
      'لا اعتماد بلا نسخة حدثية (§25.6)');
  return transaction(() async {
    // س2/م8-1: مفاتيح الوحدات والأسماء الحية مطبَّعة — التخطيط
    // والتنفيذ بعين واحدة (توحيد الكتابة قبل فحص التكرار).
    final unitIdByName = <String, int>{};
    for (final r
        in await customSelect('SELECT id, name FROM units WHERE is_deleted = 0')
            .get()) {
      unitIdByName[normalizedUniquenessKey(r.data['name'] as String)] =
          r.data['id'] as int;
    }
    for (final name in plan.unitCreates) {
      final plannedKey = normalizedUniquenessKey(name);
      if (unitIdByName.containsKey(plannedKey)) {
        // أُنشئت بين المعاينة والاعتماد (أو قامت قائمة بصيغة أخرى
        // لنفس المفتاح) — تُعاد بمعرّفها لا تكرار.
        continue;
      }
      unitIdByName[plannedKey] = await insertUnit(name: name);
    }
    final liveRows = await customSelect(
      'SELECT id, sku, name FROM items WHERE is_deleted = 0',
    ).get();
    final liveBySku = <String, ExistingItem>{};
    final liveByName = <String, ExistingItem>{};
    for (final r in liveRows) {
      final it = ExistingItem(
        id: r.data['id'] as int,
        sku: r.data['sku'] as String,
        name: r.data['name'] as String,
        isActive: true,
      );
      liveBySku.putIfAbsent(it.skuKey, () => it);
      final nameKey = normalizedUniquenessKey(it.name);
      if (nameKey.isNotEmpty) liveByName.putIfAbsent(nameKey, () => it);
    }
    // IC-11 (ن-87 — م8-3): فهرس الباركود الحي بالمفتاح المطبَّع —
    // حارس رمز لصنفين بين المعاينة والاعتماد (القاعدة تتغير بينهما).
    final liveBarcodeOwner = <String, int>{};
    for (final r in await customSelect(
            'SELECT b.item_id AS item_id, b.barcode AS barcode '
            'FROM item_barcodes b JOIN items i ON i.id = b.item_id '
            'WHERE b.is_deleted = 0 AND i.is_deleted = 0')
        .get()) {
      final key = normalizedUniquenessKey(r.data['barcode'] as String);
      if (key.isNotEmpty) {
        liveBarcodeOwner.putIfAbsent(
            key, () => r.data['item_id'] as int);
      }
    }
    var barcodesWritten = 0;
    for (final c in plan.creates) {
      final skuHolder = liveBySku[itemSkuKey(c.sku)];
      if (skuHolder != null) {
        throw ImportExecutionException('الكود ${c.sku} مستخدم للصنف: '
            '${skuHolder.displayLabel} — القاعدة تغيرت بين المعاينة '
            'والاعتماد.');
      }
      final nameHolder = liveByName[normalizedUniquenessKey(c.name)];
      if (nameHolder != null) {
        throw ImportExecutionException('الاسم «${c.name}» مستخدم '
            'للصنف: ${nameHolder.displayLabel}.');
      }
      final unitId = c.baseUnitId != -1
          ? c.baseUnitId
          : unitIdByName[normalizedUniquenessKey(c.unitName)];
      if (unitId == null) {
        throw ImportExecutionException('وحدة الصنف ${c.sku} غابت بين '
            'المعاينة والاعتماد.');
      }
      final newItemId = await insertItem(
        sku: c.sku,
        name: c.name,
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: c.purchasePriceMinor,
        salePriceMinor: c.salePriceMinor,
        priceCurrencyId: c.priceCurrencyId,
        // س351 (خاتمة IC-11): الحد الأدنى مع صنفه الجديد — بحرس
        // الموجب القائم (د6) فلا حد بلا معنى.
        minQty: c.minQty,
      );
      // IC-11 (ن-87 — م8-3): رمز الصنف الجديد يُنشأ معه — بعد حارس
      // الحي (رمزٌ لصنف آخر قائم رفضٌ كله لا انتحال).
      final cBarcode = c.barcode;
      if (cBarcode != null) {
        final key = normalizedUniquenessKey(cBarcode);
        if (key.isNotEmpty && liveBarcodeOwner.containsKey(key)) {
          throw ImportExecutionException('الباركود «$cBarcode» مستخدم '
              'لصنف آخر — القاعدة تغيرت بين المعاينة والاعتماد.');
        }
        await insertItemBarcode(itemId: newItemId, barcode: cBarcode);
        if (key.isNotEmpty) liveBarcodeOwner[key] = newItemId;
        barcodesWritten++;
      }
    }
    var updated = 0;
    for (final u in plan.updates) {
      final row = await (select(items)..where((t) =>
          t.id.equals(u.itemId) & t.isDeleted.equals(false)))
          .getSingleOrNull();
      if (row == null) {
        throw const ImportExecutionException('الصنف المزمع تحديثه غاب '
            'عن القاعدة بين المعاينة والاعتماد.');
      }
      await (update(items)..where((t) => t.id.equals(u.itemId))).write(
        ItemsCompanion(
          name: u.newName == null
              ? const Value.absent()
              : Value(sanitizeFreeName(u.newName!)),
          purchasePriceMinor: u.newPurchasePriceMinor == null
              ? const Value.absent()
              : Value(u.newPurchasePriceMinor!),
          salePriceMinor: u.newSalePriceMinor == null
              ? const Value.absent()
              : Value(u.newSalePriceMinor!),
          // س351 (خاتمة IC-11): الحد الأدنى — null «لا مساس»، والصفر
          // «إزالة صريحة» يخزّنها الحرس الموجب القائم (د6) null كما
          // بطاقة الصنف سواء.
          minQty: u.newMinQty == null
              ? const Value.absent()
              : Value(_positiveOrNull(u.newMinQty!)),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );
      updated++;
    }
    // IC-11 (ن-87 — م8-3): رموز تُلحق بأصناف قائمة — بعد حارس الحي:
    // رمزٌ لغير صاحبه رفضٌ كله، ورمزه الذاتي القائم يُمرَّر (أُلحق
    // من قبل)، والصنف الغائب رفضٌ (القاعدة تغيرت بينهما).
    for (final a in plan.barcodeAttaches) {
      final key = normalizedUniquenessKey(a.barcode);
      final owner = key.isEmpty ? null : liveBarcodeOwner[key];
      if (owner != null && owner != a.itemId) {
        throw ImportExecutionException('الباركود «${a.barcode}» مستخدم '
            'لصنف آخر — القاعدة تغيرت بين المعاينة والاعتماد.');
      }
      if (owner != null) continue;
      final row = await (select(items)..where((t) =>
              t.id.equals(a.itemId) & t.isDeleted.equals(false)))
          .getSingleOrNull();
      if (row == null) {
        throw const ImportExecutionException('الصنف المزمع إلحاق رمز به '
            'غاب عن القاعدة بين المعاينة والاعتماد.');
      }
      await insertItemBarcode(itemId: a.itemId, barcode: a.barcode);
      if (key.isNotEmpty) liveBarcodeOwner[key] = a.itemId;
      barcodesWritten++;
    }
    await recordSystemEvent('import_performed', userId: userId, payload: {
      'unit': 'items',
      'template': 'items,3',
      'separator': plan.semicolonUsed ? '؛' : ',',
      'policy': importPolicyLabel(plan.policy),
      'rows': plan.totalDataRows,
      'unit_created': plan.unitCreates.length,
      'created': plan.creates.length,
      'updated': updated,
      'barcodes_attached': barcodesWritten,
      'skipped': plan.skipped.length,
      'event_backup': eventBackupName,
      if (plan.overSoftLimit) 'warning': 'over_soft_limit',
    });
    return ImportExecutionResult(
      created: plan.creates.length,
      updated: updated,
      skipped: plan.skipped.length,
    );
  });
}

// ═══════════════════════════════════════════════════════════════
// استيراد أرصدة أول المدة (D-208/§25.11 — الدفعة الثانية س141):
// الوحدتان 4 و5 — التخطيط من قراءات القاعدة الحية والتنفيذ بمعاملة
// واحدة كل-أو-لا شيء عبر المحرك الموحد حصراً (07 §1.1): قيد الذمم
// 112/211 بأسطر طرف + مقابل 332 آلي (د-1/د-6)، وإذن إدخال واحد
// للكميات بقيمها الصريحة، والنقد يفتح صناديق عملاته بمعاملته
// (05 §3.3)، وحدث الاستيراد بنفس المعاملة (D-076).
// ═══════════════════════════════════════════════════════════════

/// أقدم قيد مرحّل بتاريخه — «الافتتاحي أول مستند مرحّل» (د-6) يفحصه.
Future<String?> earliestPostedMoveDateText() async {
  final rows = await customSelect(
    "SELECT MIN(date_text) AS d FROM moves WHERE state = 'posted'",
  ).get();
  final d = rows.first.data['d'];
  return d == null ? null : d as String;
}

/// بداية أقدم فترة مفتوحة — الافتراض الموثق لتاريخ الافتتاحي بالواجهة
/// وللمتابعة سادسة (§25.9: للإقرار أو التعديل قبل الترحيل).
Future<String?> earliestOpenPeriodStartText() async {
  PeriodInfo? earliest;
  for (final p in await ledgerPeriods()) {
    if (!p.isOpen) continue;
    if (earliest == null ||
        p.startDateText.compareTo(earliest.startDateText) < 0) {
      earliest = p;
    }
  }
  return earliest?.startDateText;
}

/// آخر سعر مسجل لكل عملة أجنبية مكبَّراً — لتحذير انحراف المعاينة
/// (§25.4): قيم مخزنة حقيقة لا حساب جديد.
Future<Map<String, int>> latestImportRatesByCurrency() async {
  final rows = await customSelect(
    "SELECT c.code AS code, e.rate_to_base AS rate FROM currencies c "
    "JOIN exchange_rate e ON e.currency_id = c.id "
    "WHERE c.is_deleted = 0 AND c.is_base = 0 AND e.is_deleted = 0 "
    "AND e.date = (SELECT MAX(e2.date) FROM exchange_rate e2 "
    "WHERE e2.currency_id = c.id AND e2.is_deleted = 0)",
  ).get();
  return {
    for (final r in rows)
      normalizeCurrencyCode(r.data['code'] as String):
          r.data['rate'] as int,
  };
}

/// سياق التاريخ الافتتاحي الحي — يُبنى لحظة التخطيط (د-6).
Future<OpeningImportDateContext> _openingDateContextNow(
    String openingDateText) async {
  return OpeningImportDateContext(
    openingDateText: openingDateText,
    periods: await ledgerPeriods(),
    earliestPostedDateText: await earliestPostedMoveDateText(),
  );
}

/// تخطيط أرصدة الذمم من القاعدة الحية — فهرس الأطراف بأنواعها
/// (لفرق النوع المعروض) ومرجع العملات وآخر أسعارها المسجلة.
Future<PartyBalancesImportPlan> planPartyBalancesImportFromDb(
  PartyBalancesFileParse parse, {
  required String openingDateText,
}) async {
  final partyRows = await customSelect(
    'SELECT id, number, name, kind, is_active FROM parties '
    'WHERE is_deleted = 0',
  ).get();
  return planPartyBalancesImport(
    parse,
    currencies: await importCurrencyIndex(),
    existing: PartyUniquenessIndex.build([
      for (final r in partyRows)
        ExistingParty(
          id: r.data['id'] as int,
          number: r.data['number'] as String,
          name: r.data['name'] as String,
          isActive: (r.data['is_active'] as int) == 1,
        ),
    ]),
    dateContext: await _openingDateContextNow(openingDateText),
    existingKindByNumberKey: {
      for (final r in partyRows)
        partyNumberKey(r.data['number'] as String):
            r.data['kind'] as String,
    },
    latestRateByCurrency: await latestImportRatesByCurrency(),
  );
}

/// تخطيط الأرصدة الكاملة من القاعدة الحية — فهارس الأطراف والأصناف
/// بوحداتها وتفاصيلها ومرجع العملات وآخر أسعارها المسجلة.
Future<OpeningFullImportPlan> planOpeningFullImportFromDb(
  OpeningFullFileParse parse, {
  required String openingDateText,
}) async {
  final partyRows = await customSelect(
    'SELECT id, number, name, kind, is_active FROM parties '
    'WHERE is_deleted = 0',
  ).get();
  final unitRows = await customSelect(
    'SELECT id, name FROM units WHERE is_deleted = 0',
  ).get();
  final itemRows = await customSelect(
    'SELECT i.id, i.sku, i.name, i.purchase_price_minor, '
    'i.sale_price_minor, i.price_currency_id, u.name AS unit_name '
    'FROM items i LEFT JOIN units u ON u.id = i.base_unit_id '
    'WHERE i.is_deleted = 0',
  ).get();
  final details = <int, ExistingItemImportRef>{};
  final forIndex = <ExistingItem>[];
  for (final r in itemRows) {
    final id = r.data['id'] as int;
    forIndex.add(ExistingItem(
      id: id,
      sku: r.data['sku'] as String,
      name: r.data['name'] as String,
      isActive: true,
    ));
    details[id] = ExistingItemImportRef(
      id: id,
      sku: r.data['sku'] as String,
      name: r.data['name'] as String,
      unitName: (r.data['unit_name'] as String?) ?? '',
      purchasePriceMinor: r.data['purchase_price_minor'] as int,
      salePriceMinor: r.data['sale_price_minor'] as int,
      priceCurrencyId: r.data['price_currency_id'] as int,
    );
  }
  return planOpeningFullImport(
    parse,
    currencies: await importCurrencyIndex(),
    existingParties: PartyUniquenessIndex.build([
      for (final r in partyRows)
        ExistingParty(
          id: r.data['id'] as int,
          number: r.data['number'] as String,
          name: r.data['name'] as String,
          isActive: (r.data['is_active'] as int) == 1,
        ),
    ]),
    existingPartyKindByNumberKey: {
      for (final r in partyRows)
        partyNumberKey(r.data['number'] as String):
            r.data['kind'] as String,
    },
    existingItems: ItemUniquenessIndex.build(forIndex),
    existingItemDetails: details,
    units: UnitUniquenessIndex.build([
      for (final r in unitRows)
        ExistingUnit(
          id: r.data['id'] as int,
          name: r.data['name'] as String,
          isActive: true,
        ),
    ]),
    dateContext: await _openingDateContextNow(openingDateText),
    latestRateByCurrency: await latestImportRatesByCurrency(),
  );
}

/// لقطة أسعار الملف بالسجل التاريخي بتاريخ الافتتاحي (07 §1.7 — س141):
/// المحفوظ ليومٍ بعينه لا يُعدل أبداً (F-121)، والأساسية لا يقيس لها
/// سعر، والمستقبلية تحملها سطور القيد حصراً فالتسجيل لليوم أو الماضي.
Future<void> _recordOpeningFxRatesWithinTx({
  required List<({int currencyId, int rateToBase})> rates,
  required String openingDateText,
}) async {
  final day = openingDateText.trim();
  if (!isValidIsoDate(day)) return;
  if (day.compareTo(todayIsoDate()) > 0) return;
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final r in rates) {
    if (r.currencyId <= 1 || r.rateToBase <= 0) continue;
    final dup = await customSelect(
      'SELECT id FROM exchange_rate WHERE currency_id = ? AND date = ?',
      variables: [Variable.withInt(r.currencyId), Variable.withString(day)],
    ).get();
    if (dup.isNotEmpty) continue;
    await customStatement(
      'INSERT INTO exchange_rate (currency_id, date, rate_to_base, uuid, '
      'created_at, updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, 0)',
      [r.currencyId, day, r.rateToBase, const Uuid().v4(), now, now],
    );
  }
}

/// تنفيذ استيراد أرصدة الذمم — الوحدة 4: معاملة واحدة كل-أو-لا شيء،
/// الطرف الغائب يُنشأ آلياً، والقيد يمر بالمحرك الموحد (112/211 بأسطر
/// طرف party_id بلقطة عملتها وسعرها + مقابل 332 آلياً بجهته — د-1/د-6)
/// وحدث الاستيراد بنفس المعاملة (D-076).
Future<ImportOpeningResult> executePartyBalancesImport(
  PartyBalancesImportPlan plan, {
  required String eventBackupName,
  int? userId,
}) {
  assert(eventBackupName.trim().isNotEmpty,
      'لا اعتماد بلا نسخة حدثية (§25.6)');
  return transaction(() async {
    // إعادة تحقق حية بالتاريخ أولاً (د-6): القاعدة قد تُرحّل بين
    // المعاينة والاعتماد فالافتتاحي يظل أول المرحّل حرفاً.
    final dateErrors = validateOpeningDateForImport(
        await _openingDateContextNow(plan.openingDateText));
    if (dateErrors.isNotEmpty) {
      throw ImportExecutionException(
          'تاريخ الافتتاحي لم يعد صالحاً: '
          '${dateErrors.first.description}');
    }
    final live = await customSelect(
      'SELECT id, number, name, is_active FROM parties '
      'WHERE is_deleted = 0',
    ).get();
    final liveIndex = PartyUniquenessIndex.build([
      for (final r in live)
        ExistingParty(
          id: r.data['id'] as int,
          number: r.data['number'] as String,
          name: r.data['name'] as String,
          isActive: (r.data['is_active'] as int) == 1,
        ),
    ]);
    final liveIds = <int>{for (final r in live) r.data['id'] as int};
    final currenciesById = {
      for (final ref in (await importCurrencyIndex()).values) ref.id: ref,
    };
    final acc112 = await _accountIdByCodeTx('112');
    final acc211 = await _accountIdByCodeTx('211');
    final acc332 = await _accountIdByCodeTx('332');

    var partiesCreated = 0;
    final moveLines = <MoveLineDraft>[];
    var debitTotal = 0;
    var creditTotal = 0;
    final fxSnapshots = <({int currencyId, int rateToBase})>{};
    // ن-41 (س324 — كلود 25/IC-4): الأطراف المنشأة بهذه المعاملة بمفتاح
    // كودها — فالسطر الثاني بذاك الكود (وجهه الآخر: عميل ومورد معاً)
    // يُرفق بها ولا يكرر إنشاءها ولا يصطدم بفرادة الرقم — ونوعها
    // يُرقّى إلى «both» عند وجهيه معاً.
    final createdPartyIdByCode = <String, int>{};
    final createdPartyKindsByCode = <String, Set<String>>{};
    for (final line in plan.lines) {
      if (currenciesById[line.currencyId] == null) {
        throw ImportExecutionException('العملة (المعرف ${line.currencyId}) '
            'غابت عن القاعدة بين المعاينة والاعتماد.');
      }
      fxSnapshots.add(
          (currencyId: line.currencyId, rateToBase: line.fxRate));
      int partyId;
      if (line.partyId != null) {
        if (!liveIds.contains(line.partyId)) {
          throw ImportExecutionException('الطرف ${line.code} غاب عن '
              'القاعدة بين المعاينة والاعتماد.');
        }
        partyId = line.partyId!;
      } else {
        final codeKey = partyNumberKey(line.code);
        final created = createdPartyIdByCode[codeKey];
        if (created != null) {
          // ن-41 (س324): الوجه الثاني للطرف ذاته — إرفاق لا تكرار
          // (ورقيّة النوع إلى «both» إن اختلف وجهاه).
          final kinds = createdPartyKindsByCode[codeKey]!;
          if (kinds.add(line.kindStorage) && kinds.length > 1) {
            await customStatement(
              "UPDATE parties SET kind = 'both', updated_at = ? "
              'WHERE id = ?',
              [DateTime.now().millisecondsSinceEpoch, created],
            );
          }
          partyId = created;
        } else {
          final byNumber = liveIndex.byNumberKey(line.code);
          if (byNumber != null) {
            throw ImportExecutionException('الكود ${line.code} مستخدم '
                'للطرف: ${byNumber.displayLabel} — القاعدة تغيرت بين '
                'المعاينة والاعتماد.');
          }
          final byName = liveIndex.byLiteralName(line.name);
          if (byName != null) {
            throw ImportExecutionException('الاسم «${line.name}» مستخدم '
                'للطرف: ${byName.displayLabel}.');
          }
          partyId = await insertParty(
            number: line.code,
            name: line.name,
            kind: line.kindStorage,
            defaultCurrencyId: line.currencyId,
          );
          createdPartyIdByCode[codeKey] = partyId;
          createdPartyKindsByCode[codeKey] = {line.kindStorage};
          partiesCreated++;
        }
      }
      moveLines.add(MoveLineDraft(
        accountId: line.debit ? acc112 : acc211,
        partyId: partyId,
        debitMinor: line.debit ? line.baseMinor : 0,
        creditMinor: line.debit ? 0 : line.baseMinor,
        currencyId: line.currencyId,
        amountMinor: line.docMinor,
        fxRate: line.fxRate,
      ));
      if (line.debit) {
        debitTotal += line.baseMinor;
      } else {
        creditTotal += line.baseMinor;
      }
    }
    if (moveLines.isEmpty) {
      throw const ImportExecutionException('لا أسطر رصص بالخطة — لا '
          'استيراد بلا أثر محاسبي.');
    }
    // مقابل 332 الآلي (د-1/د-6) — سطر واحد بالجهة التي تمسك التوازن.
    final counterpart = debitTotal - creditTotal;
    if (counterpart > 0) {
      moveLines.add(MoveLineDraft(
        accountId: acc332,
        creditMinor: counterpart,
        currencyId: 1,
        amountMinor: counterpart,
      ));
    } else if (counterpart < 0) {
      moveLines.add(MoveLineDraft(
        accountId: acc332,
        debitMinor: -counterpart,
        currencyId: 1,
        amountMinor: -counterpart,
      ));
    }
    final moveId = await _insertMoveDraftWithinTx(MoveDraft(
      journalId: await _journalIdByCodeTx('general'),
      dateText: plan.openingDateText,
      narration: 'قيد أرصدة أول المدة — الذمم (استيراد)',
      refDocType: 'import_opening',
      lines: moveLines,
    ));
    await _postMoveWithinTx(moveId, sequenceKind: ledgerMoveSequenceKind);
    final moveNumber = (await customSelect(
      'SELECT number FROM moves WHERE id = ?',
      variables: [Variable.withInt(moveId)],
    ).getSingle()).data['number'] as String;

    await _recordOpeningFxRatesWithinTx(
      rates: fxSnapshots.toList(),
      openingDateText: plan.openingDateText,
    );
    await recordSystemEvent('import_performed', userId: userId, payload: {
      'unit': 'party_balances',
      'template': 'party_balances,1',
      'separator': plan.semicolonUsed ? '؛' : ',',
      'rows': plan.totalDataRows,
      'parties_created': partiesCreated,
      'move_number': moveNumber,
      'opening_date': plan.openingDateText,
      'debit_base': debitTotal,
      'credit_base': creditTotal,
      'event_backup': eventBackupName,
      if (plan.overSoftLimit) 'warning': 'over_soft_limit',
    });
    return ImportOpeningResult(
      partiesCreated: partiesCreated,
      itemsCreated: 0,
      unitsCreated: 0,
      boxesCreated: 0,
      moveNumber: moveNumber,
      receiptNumber: null,
      debitBaseMinor: debitTotal,
      creditBaseMinor: creditTotal,
    );
  });
}

/// تنفيذ استيراد الأرصدة الكاملة — الوحدة 5: معاملة واحدة كل-أو-لا
/// شيء: وحدات وأصناف وأطراف تنشأ آلياً، ثم إذن إدخال واحد للكميات
/// بقيم ملفها الصريحة ومقابله 332 (د-1)، والنقد يفتح صناديق عملاته
/// بمعاملته (05 §3.3 — _createCashBoxWithinTx)، ثم قيد الذمم والنقد
/// بمقابل 332 — وبمجموع القيدين يمسك الميزان (07 §1.1).
Future<ImportOpeningResult> executeOpeningFullImport(
  OpeningFullImportPlan plan, {
  required String eventBackupName,
  int? userId,
}) {
  assert(eventBackupName.trim().isNotEmpty,
      'لا اعتماد بلا نسخة حدثية (§25.6)');
  return transaction(() async {
    final dateErrors = validateOpeningDateForImport(
        await _openingDateContextNow(plan.openingDateText));
    if (dateErrors.isNotEmpty) {
      throw ImportExecutionException(
          'تاريخ الافتتاحي لم يعد صالحاً: '
          '${dateErrors.first.description}');
    }
    final currenciesById = {
      for (final ref in (await importCurrencyIndex()).values) ref.id: ref,
    };

    // الوحدات: القائمة بمعرفها والغائب ينشأ آلياً مرة واحدة (§25.4) —
    // وبمفاتيح مطبَّعة (س2/م8-1): «قطعة» و«قطعه» القائمة واحدة.
    final unitIdByName = <String, int>{};
    for (final r in await customSelect(
            'SELECT id, name FROM units WHERE is_deleted = 0')
        .get()) {
      unitIdByName[normalizedUniquenessKey(r.data['name'] as String)] =
          r.data['id'] as int;
    }
    var unitsCreated = 0;
    for (final name in plan.unitCreates) {
      final plannedKey = normalizedUniquenessKey(name);
      if (unitIdByName.containsKey(plannedKey)) continue;
      unitIdByName[plannedKey] = await insertUnit(name: name);
      unitsCreated++;
    }

    // الأصناف: القائمة تُرفق، والغائب ينشأ بضاعة بلا أسعار (حد موثق —
    // قيمة الافتتاحي من الملف لا من سعر الصنف).
    final liveItems = await customSelect(
      'SELECT id, sku, name FROM items WHERE is_deleted = 0',
    ).get();
    final liveItemBySku = <String, int>{};
    final liveItemByName = <String, int>{};
    for (final r in liveItems) {
      liveItemBySku[itemSkuKey(r.data['sku'] as String)] =
          r.data['id'] as int;
      final nameKey = normalizedUniquenessKey(r.data['name'] as String);
      if (nameKey.isNotEmpty) {
        liveItemByName.putIfAbsent(nameKey, () => r.data['id'] as int);
      }
    }
    var itemsCreated = 0;
    final itemIdBySku = <String, int>{};
    for (final c in plan.itemCreates) {
      final skuHolder = liveItemBySku[itemSkuKey(c.sku)];
      if (skuHolder != null) {
        // أُنشئ بين المعاينة والاعتماد — يُرفق به لا يكرر.
        itemIdBySku[itemSkuKey(c.sku)] = skuHolder;
        continue;
      }
      if (liveItemByName.containsKey(normalizedUniquenessKey(c.name))) {
        throw ImportExecutionException('الاسم «${c.name}» مستخدم لصنف '
            'قائم — القاعدة تغيرت بين المعاينة والاعتماد.');
      }
      final unitId = c.baseUnitId != -1
          ? c.baseUnitId
          : unitIdByName[normalizedUniquenessKey(c.unitName)];
      if (unitId == null) {
        throw ImportExecutionException('وحدة الصنف ${c.sku} غابت بين '
            'المعاينة والاعتماد.');
      }
      final id = await insertItem(
        sku: c.sku,
        name: c.name,
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: c.purchasePriceMinor,
        salePriceMinor: c.salePriceMinor,
        priceCurrencyId: c.priceCurrencyId,
      );
      itemIdBySku[itemSkuKey(c.sku)] = id;
      itemsCreated++;
    }

    // الأطراف: القائمة تُرفق والغائب ينشأ آلياً (§25.2).
    final liveParties = await customSelect(
      'SELECT id, number, name, is_active FROM parties '
      'WHERE is_deleted = 0',
    ).get();
    final livePartyIndex = PartyUniquenessIndex.build([
      for (final r in liveParties)
        ExistingParty(
          id: r.data['id'] as int,
          number: r.data['number'] as String,
          name: r.data['name'] as String,
          isActive: (r.data['is_active'] as int) == 1,
        ),
    ]);
    final livePartyIds = <int>{
      for (final r in liveParties) r.data['id'] as int
    };
    var partiesCreated = 0;
    final partyIdByCode = <String, int>{};
    for (final c in plan.partyCreates) {
      final byNumber = livePartyIndex.byNumberKey(c.number);
      if (byNumber != null) {
        partyIdByCode[partyNumberKey(c.number)] = byNumber.id;
        continue;
      }
      final byName = livePartyIndex.byLiteralName(c.name);
      if (byName != null) {
        throw ImportExecutionException('الاسم «${c.name}» مستخدم للطرف: '
            '${byName.displayLabel} — القاعدة تغيرت بين المعاينة '
            'والاعتماد.');
      }
      partyIdByCode[partyNumberKey(c.number)] = await insertParty(
        number: c.number,
        name: c.name,
        kind: c.kindStorage,
        defaultCurrencyId: c.currencyId,
      );
      partiesCreated++;
    }

    // إذن الإدخال الواحد — بقيم الملف الصريحة ومقابله 332 (د-1).
    String? receiptNumber;
    if (plan.inventoryLines.isNotEmpty) {
      final wh = await customSelect(
        "SELECT id FROM warehouses WHERE is_deleted = 0 AND is_active = 1 "
        "ORDER BY id LIMIT 1",
      ).get();
      if (wh.isEmpty) {
        throw const ImportExecutionException(
            'لا مستودع نشط لإذن إدخال الأرصدة الافتتاحية.');
      }
      final acc332 = await _accountIdByCodeTx('332');
      final receiptId = await _stockReceiptPostWithinTx(StockReceiptDraft(
        dateText: plan.openingDateText,
        warehouseId: wh.first.data['id'] as int,
        reason: 'استيراد أرصدة أول المدة',
        counterAccountId: acc332,
        narration: 'إذن إدخال الأرصدة الافتتاحية — بقيم الملف',
        lines: [
          for (final line in plan.inventoryLines)
            StockDocLineDraft(
              itemId: line.itemId ??
                  itemIdBySku[itemSkuKey(line.sku)] ??
                  (liveItemBySku[itemSkuKey(line.sku)] ?? -1),
              qtyBase: line.qtyBase,
              valueBaseMinor: line.valueBaseMinor,
            ),
        ],
      ));
      receiptNumber = (await customSelect(
        'SELECT number FROM stock_receipts WHERE id = ?',
        variables: [Variable.withInt(receiptId)],
      ).getSingle()).data['number'] as String;
    }

    // النقد يفتح صناديق عملاته بمعاملته (05 §3.3) — والصندوق القائم
    // بحسابه هو المستقر، وحركة الصندوق تكتب مع قيمه فلا يكفي الدفتر
    // (05 §4.2 نمط الفواتير: الرصيد المُدار بحركاته هو رصيد الصندوق).
    final boxIdByCurrency = <int, int>{};
    final boxAccountIdByCurrency = <int, int>{};
    for (final r in await customSelect(
            'SELECT id, currency_id, account_id FROM cash_boxes '
            'WHERE is_deleted = 0 ORDER BY id')
        .get()) {
      boxIdByCurrency.putIfAbsent(
          r.data['currency_id'] as int, () => r.data['id'] as int);
      boxAccountIdByCurrency.putIfAbsent(
          r.data['currency_id'] as int, () => r.data['account_id'] as int);
    }
    var boxesCreated = 0;
    for (final line in plan.cashLines) {
      if (boxAccountIdByCurrency.containsKey(line.currencyId)) continue;
      if (currenciesById[line.currencyId] == null) {
        throw ImportExecutionException('عملة النقد (المعرف '
            '${line.currencyId}) غابت عن القاعدة بين المعاينة والاعتماد.');
      }
      final boxId = await _createCashBoxWithinTx(
        name: 'صندوق ${line.currencyCode}',
        currencyId: line.currencyId,
      );
      final accountId = (await customSelect(
        'SELECT account_id FROM cash_boxes WHERE id = ?',
        variables: [Variable.withInt(boxId)],
      ).getSingle()).data['account_id'] as int;
      boxIdByCurrency[line.currencyId] = boxId;
      boxAccountIdByCurrency[line.currencyId] = accountId;
      boxesCreated++;
    }

    // قيد الذمم والنقد — 112/211 بأسطر طرف + صناديق النقد مدينة
    // بلقطات عملاتها وأسعارها + مقابل 332 بجهته (07 §1.7/د-1).
    final acc112 = await _accountIdByCodeTx('112');
    final acc211 = await _accountIdByCodeTx('211');
    final acc332 = await _accountIdByCodeTx('332');
    final moveLines = <MoveLineDraft>[];
    var debitTotal = 0;
    var creditTotal = 0;
    final fxSnapshots = <({int currencyId, int rateToBase})>{};
    for (final line in plan.partyLines) {
      if (currenciesById[line.currencyId] == null) {
        throw ImportExecutionException('العملة (المعرف ${line.currencyId}) '
            'غابت عن القاعدة بين المعاينة والاعتماد.');
      }
      fxSnapshots.add(
          (currencyId: line.currencyId, rateToBase: line.fxRate));
      final int partyId;
      if (line.partyId != null) {
        if (!livePartyIds.contains(line.partyId)) {
          throw ImportExecutionException('الطرف ${line.code} غاب عن '
              'القاعدة بين المعاينة والاعتماد.');
        }
        partyId = line.partyId!;
      } else {
        partyId = partyIdByCode[partyNumberKey(line.code)] ??
            (livePartyIndex.byNumberKey(line.code)?.id ?? -1);
        if (partyId <= 0) {
          throw ImportExecutionException('الطرف ${line.code} غاب عن '
              'القاعدة بين المعاينة والاعتماد.');
        }
      }
      moveLines.add(MoveLineDraft(
        accountId: line.debit ? acc112 : acc211,
        partyId: partyId,
        debitMinor: line.debit ? line.baseMinor : 0,
        creditMinor: line.debit ? 0 : line.baseMinor,
        currencyId: line.currencyId,
        amountMinor: line.docMinor,
        fxRate: line.fxRate,
      ));
      if (line.debit) {
        debitTotal += line.baseMinor;
      } else {
        creditTotal += line.baseMinor;
      }
    }
    for (final line in plan.cashLines) {
      fxSnapshots.add(
          (currencyId: line.currencyId, rateToBase: line.fxRate));
      final accountId = boxAccountIdByCurrency[line.currencyId]!;
      moveLines.add(MoveLineDraft(
        accountId: accountId,
        debitMinor: line.baseMinor,
        currencyId: line.currencyId,
        amountMinor: line.docMinor,
        fxRate: line.fxRate,
      ));
      debitTotal += line.baseMinor;
    }
    String? moveNumber;
    int? openingMoveId;
    if (moveLines.isNotEmpty) {
      final counterpart = debitTotal - creditTotal;
      if (counterpart > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc332,
          creditMinor: counterpart,
          currencyId: 1,
          amountMinor: counterpart,
        ));
      } else if (counterpart < 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc332,
          debitMinor: -counterpart,
          currencyId: 1,
          amountMinor: -counterpart,
        ));
      }
      final moveId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: await _journalIdByCodeTx('general'),
        dateText: plan.openingDateText,
        narration: 'قيد الأرصدة الافتتاحية — الذمم والنقد (استيراد)',
        refDocType: 'import_opening',
        lines: moveLines,
      ));
      await _postMoveWithinTx(moveId, sequenceKind: ledgerMoveSequenceKind);
      openingMoveId = moveId;
      moveNumber = (await customSelect(
        'SELECT number FROM moves WHERE id = ?',
        variables: [Variable.withInt(moveId)],
      ).getSingle()).data['number'] as String;
    }

    // حركات الصناديق للنقد الافتتاحي — بمصدره (ref_doc_type =
    // import_opening بقيمه) فالرصيد المُدار بالحركات هو ما تعرضه
    // الواجهة ويرعاه مُشغّل الرصيد (05 §4.2 — 05 §3.3).
    if (plan.cashLines.isNotEmpty && openingMoveId != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final line in plan.cashLines) {
        await customStatement(
          "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
          "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
          "uuid, created_at, updated_at, is_deleted) "
          "VALUES (?, 'in', ?, ?, ?, 'import_opening', ?, ?, ?, ?, ?, 0)",
          [
            boxIdByCurrency[line.currencyId]!,
            line.docMinor,
            line.baseMinor,
            line.fxRate,
            openingMoveId,
            userId,
            const Uuid().v4(),
            now,
            now,
          ],
        );
      }
    }

    await _recordOpeningFxRatesWithinTx(
      rates: fxSnapshots.toList(),
      openingDateText: plan.openingDateText,
    );
    await recordSystemEvent('import_performed', userId: userId, payload: {
      'unit': 'opening_full',
      'template': 'opening_full,1',
      'separator': plan.semicolonUsed ? '؛' : ',',
      'rows': plan.totalDataRows,
      'parties_created': partiesCreated,
      'items_created': itemsCreated,
      'units_created': unitsCreated,
      'boxes_created': boxesCreated,
      if (receiptNumber != null) 'receipt_number': receiptNumber,
      if (moveNumber != null) 'move_number': moveNumber,
      'opening_date': plan.openingDateText,
      'inventory_value_base': plan.receiptValueBaseMinor,
      'event_backup': eventBackupName,
      if (plan.overSoftLimit) 'warning': 'over_soft_limit',
    });
    return ImportOpeningResult(
      partiesCreated: partiesCreated,
      itemsCreated: itemsCreated,
      unitsCreated: unitsCreated,
      boxesCreated: boxesCreated,
      moveNumber: moveNumber,
      receiptNumber: receiptNumber,
      debitBaseMinor: debitTotal,
      creditBaseMinor: creditTotal,
    );
  });
}

// ═══════════════════════════════════════════════════════════════
// الوحدة 3: كميات المخزون الافتتاحية (§25.2 — س142 التشطيب) — إذن
// إدخال مخزون قياسي (F-209) بمقابله 43 الافتراضي لا 332 الافتتاحي.
// ═══════════════════════════════════════════════════════════════

/// تخطيط استيراد كميات المخزون الافتتاحية من القاعدة — فهارس الحي:
/// الأصناف والوحدات والعملات وسياق التاريخ وأسعار آخر مسجل.
Future<OpeningQtyImportPlan> planOpeningQtyImportFromDb(
  OpeningQtyFileParse parse, {
  required String openingDateText,
}) async {
  final unitRows = await customSelect(
    'SELECT id, name FROM units WHERE is_deleted = 0',
  ).get();
  final itemRows = await customSelect(
    'SELECT i.id, i.sku, i.name, i.purchase_price_minor, '
    'i.sale_price_minor, i.price_currency_id, u.name AS unit_name '
    'FROM items i LEFT JOIN units u ON u.id = i.base_unit_id '
    'WHERE i.is_deleted = 0',
  ).get();
  final details = <int, ExistingItemImportRef>{};
  final forIndex = <ExistingItem>[];
  for (final r in itemRows) {
    final id = r.data['id'] as int;
    forIndex.add(ExistingItem(
      id: id,
      sku: r.data['sku'] as String,
      name: r.data['name'] as String,
      isActive: true,
    ));
    details[id] = ExistingItemImportRef(
      id: id,
      sku: r.data['sku'] as String,
      name: r.data['name'] as String,
      unitName: (r.data['unit_name'] as String?) ?? '',
      purchasePriceMinor: r.data['purchase_price_minor'] as int,
      salePriceMinor: r.data['sale_price_minor'] as int,
      priceCurrencyId: r.data['price_currency_id'] as int,
    );
  }
  return planOpeningQtyImport(
    parse,
    currencies: await importCurrencyIndex(),
    existingItems: ItemUniquenessIndex.build(forIndex),
    existingItemDetails: details,
    units: UnitUniquenessIndex.build([
      for (final r in unitRows)
        ExistingUnit(
          id: r.data['id'] as int,
          name: r.data['name'] as String,
          isActive: true,
        ),
    ]),
    dateContext: await _openingDateContextNow(openingDateText),
    latestRateByCurrency: await latestImportRatesByCurrency(),
  );
}

/// تنفيذ استيراد كميات المخزون الافتتاحية — الوحدة 3: معاملة واحدة
/// كل-أو-لا شيء، الوحدات والأصناف تنشأ آلياً، ثم إذن إدخال مخزون قياسي
/// (F-209) بقيم الملف الصريحة ومقابله 43 الافتراضي القابل للتغيير من
/// المفعّل — لا 332 (هذا إذنُ مخزونٍ لا قيدُ افتتاحِ ذمم ونقد)، وتاريخه
/// الافتتاحي المعاد التحقق منه حياً، وحدث الاستيراد بنفس المعاملة
/// (D-076)، ولقطة أسعار القيم بسجلها بتاريخ الافتتاحي (§25.4).
Future<ImportOpeningResult> executeOpeningQtyImport(
  OpeningQtyImportPlan plan, {
  required String eventBackupName,
  int? userId,
}) {
  assert(eventBackupName.trim().isNotEmpty,
      'لا اعتماد بلا نسخة حدثية (§25.6)');
  return transaction(() async {
    final dateErrors = validateOpeningDateForImport(
        await _openingDateContextNow(plan.openingDateText));
    if (dateErrors.isNotEmpty) {
      throw ImportExecutionException(
          'تاريخ الافتتاحي لم يعد صالحاً: '
          '${dateErrors.first.description}');
    }

    // الوحدات: القائمة بمعرفها والغائب ينشأ آلياً مرة واحدة (§25.4) —
    // وبمفاتيح مطبَّعة (س2/م8-1): «قطعة» و«قطعه» القائمة واحدة.
    final unitIdByName = <String, int>{};
    for (final r in await customSelect(
            'SELECT id, name FROM units WHERE is_deleted = 0')
        .get()) {
      unitIdByName[normalizedUniquenessKey(r.data['name'] as String)] =
          r.data['id'] as int;
    }
    var unitsCreated = 0;
    for (final name in plan.unitCreates) {
      final plannedKey = normalizedUniquenessKey(name);
      if (unitIdByName.containsKey(plannedKey)) continue;
      unitIdByName[plannedKey] = await insertUnit(name: name);
      unitsCreated++;
    }

    // الأصناف: القائمة تُرفق، والغائب ينشأ بضاعة بلا أسعار (حد موثق —
    // قيمة الافتتاحي من الملف لا من سعر الصنف).
    final liveItems = await customSelect(
      'SELECT id, sku, name FROM items WHERE is_deleted = 0',
    ).get();
    final liveItemBySku = <String, int>{};
    final liveItemByName = <String, int>{};
    for (final r in liveItems) {
      liveItemBySku[itemSkuKey(r.data['sku'] as String)] =
          r.data['id'] as int;
      final nameKey = normalizedUniquenessKey(r.data['name'] as String);
      if (nameKey.isNotEmpty) {
        liveItemByName.putIfAbsent(nameKey, () => r.data['id'] as int);
      }
    }
    var itemsCreated = 0;
    final itemIdBySku = <String, int>{};
    for (final c in plan.itemCreates) {
      final skuHolder = liveItemBySku[itemSkuKey(c.sku)];
      if (skuHolder != null) {
        // أُنشئ بين المعاينة والاعتماد — يُرفق به لا يكرر.
        itemIdBySku[itemSkuKey(c.sku)] = skuHolder;
        continue;
      }
      if (liveItemByName.containsKey(normalizedUniquenessKey(c.name))) {
        throw ImportExecutionException('الاسم «${c.name}» مستخدم لصنف '
            'قائم — القاعدة تغيرت بين المعاينة والاعتماد.');
      }
      final unitId = c.baseUnitId != -1
          ? c.baseUnitId
          : unitIdByName[normalizedUniquenessKey(c.unitName)];
      if (unitId == null) {
        throw ImportExecutionException('وحدة الصنف ${c.sku} غابت بين '
            'المعاينة والاعتماد.');
      }
      final id = await insertItem(
        sku: c.sku,
        name: c.name,
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: c.purchasePriceMinor,
        salePriceMinor: c.salePriceMinor,
        priceCurrencyId: c.priceCurrencyId,
      );
      itemIdBySku[itemSkuKey(c.sku)] = id;
      itemsCreated++;
    }

    // إذن الإدخال القياسي (F-209) — بقيم الملف الصريحة ومقابله 43
    // الافتراضي، والمستودع الأول النشط عرف الافتتاحي (نمط الوحدة 5).
    final wh = await customSelect(
      "SELECT id FROM warehouses WHERE is_deleted = 0 AND is_active = 1 "
      "ORDER BY id LIMIT 1",
    ).get();
    if (wh.isEmpty) {
      throw const ImportExecutionException(
          'لا مستودع نشط لإذن إدخال كميات المخزون الافتتاحية.');
    }
    final acc43 = await _accountIdByCodeTx('43');
    final receiptId = await _stockReceiptPostWithinTx(StockReceiptDraft(
      dateText: plan.openingDateText,
      warehouseId: wh.first.data['id'] as int,
      reason: 'استيراد كميات المخزون الافتتاحية',
      counterAccountId: acc43,
      narration: 'إذن إدخال كميات المخزون الافتتاحية — بقيم الملف',
      lines: [
        for (final line in plan.inventoryLines)
          StockDocLineDraft(
            itemId: line.itemId ??
                itemIdBySku[itemSkuKey(line.sku)] ??
                (liveItemBySku[itemSkuKey(line.sku)] ?? -1),
            qtyBase: line.qtyBase,
            valueBaseMinor: line.valueBaseMinor,
          ),
      ],
    ));
    final receiptNumber = (await customSelect(
      'SELECT number FROM stock_receipts WHERE id = ?',
      variables: [Variable.withInt(receiptId)],
    ).getSingle()).data['number'] as String;

    // لقطة أسعار القيم بسجلها بتاريخ الافتتاحي — المحفوظ ليومٍ بعينه
    // لا يُعدل (F-121)، والأساسية لا يقيس لها سعر (07 §1.7/§25.4).
    await _recordOpeningFxRatesWithinTx(
      rates: [
        for (final l in plan.inventoryLines)
          (currencyId: l.currencyId, rateToBase: l.fxRate),
      ],
      openingDateText: plan.openingDateText,
    );
    await recordSystemEvent('import_performed', userId: userId, payload: {
      'unit': 'opening_qty',
      'template': 'opening_qty,1',
      'separator': plan.semicolonUsed ? '؛' : ',',
      'rows': plan.totalDataRows,
      'items_created': itemsCreated,
      'units_created': unitsCreated,
      'receipt_number': receiptNumber,
      'opening_date': plan.openingDateText,
      'inventory_value_base': plan.receiptValueBaseMinor,
      'event_backup': eventBackupName,
      if (plan.overSoftLimit) 'warning': 'over_soft_limit',
    });
    return ImportOpeningResult(
      partiesCreated: 0,
      itemsCreated: itemsCreated,
      unitsCreated: unitsCreated,
      boxesCreated: 0,
      moveNumber: null,
      receiptNumber: receiptNumber,
      debitBaseMinor: plan.receiptValueBaseMinor,
      creditBaseMinor: plan.receiptValueBaseMinor,
    );
  });
}

// ═══════════════════════════════════════════════════════════════
// المتابعات (د-7/§25.9 — س141): مصادرها من القاعدة وعلامات إقرارها —
// تجميع عرض فوق المصادر لا كائن بيانات جديد (البناء النقي بالمجال).
// ═══════════════════════════════════════════════════════════════

/// مفتاحا العلامتين بمفاتيح نظام app_meta (معفاة من اصطلاح المزامنة
/// D-055): آخر حدث استيراد رُوجع، وتاريخ البداية المُقَرّ.
static const String followUpsReviewedThroughMetaKey =
    'follow_ups.reviewed_through';
static const String fiscalStartAckMetaKey =
    'follow_ups.fiscal_start_ack';

Future<void> _writeAppMetaValue(String key, String value) async {
  final existing = await (select(appMeta)
        ..where((t) => t.key.equals(key)))
      .getSingleOrNull();
  if (existing != null) {
    await (update(appMeta)..where((t) => t.key.equals(key)))
        .write(AppMetaCompanion(value: Value(value)));
  } else {
    await into(appMeta)
        .insert(AppMetaCompanion.insert(key: key, value: value));
  }
}

/// رصيد «جاري النتيجة (الافتتاح والإقفال)» 332 غير الموزَّع — null إن
/// لا حركة عليه أصلاً (لا قيد افتتاحي فلا متابعة).
Future<int?> openingUndistributedBaseMinor() async {
  final acc = await customSelect(
    "SELECT id FROM accounts WHERE code = '332' AND is_deleted = 0",
  ).get();
  if (acc.isEmpty) return null;
  final rows = await customSelect(
    "SELECT COALESCE(SUM(l.debit_minor), 0) - "
    "COALESCE(SUM(l.credit_minor), 0) AS bal "
    "FROM move_lines l JOIN moves m ON m.id = l.move_id "
    "WHERE l.account_id = ? AND m.state = 'posted' AND l.is_deleted = 0",
    variables: [Variable.withInt(acc.first.data['id'] as int)],
  ).get();
  return rows.first.data['bal'] as int;
}

/// أحداث الاستيراد بعد [afterEventId] — بعداداتها الموحدة لأمر
/// المتابعة (الإنشاء الآلي والتخطي — بنود §25.9 الثانية والثالثة).
Future<List<ImportEventSummary>> importEventsSince(int afterEventId) async {
  final rows = await customSelect(
    "SELECT id, payload FROM events WHERE action = 'import_performed' "
    "AND id > ? ORDER BY id",
    variables: [Variable.withInt(afterEventId)],
  ).get();
  final result = <ImportEventSummary>[];
  for (final r in rows) {
    Map<String, Object?> payload = const {};
    try {
      final decoded =
          jsonDecode(await openLogText(r.data['payload'] as String));
      if (decoded is Map<String, Object?>) payload = decoded;
    } catch (_) {
      // الحمولة الفاسدة كالغائبة — لا سحر (عرف D-169)، والعابث
      // يكسر وسم GCM فيقع هنا بعده (DQ-1108 لا فساد صامت).
    }
    final unit = '${payload['unit'] ?? ''}';
    int? toInt(Object? v) => v is num ? v.toInt() : null;
    result.add(ImportEventSummary(
      eventId: r.data['id'] as int,
      unit: unit,
      rows: toInt(payload['rows']) ?? 0,
      partiesCreated: toInt(payload['parties_created']) ??
          (unit == 'parties' ? toInt(payload['created']) ?? 0 : 0),
      itemsCreated: toInt(payload['items_created']) ??
          (unit == 'items' ? toInt(payload['created']) ?? 0 : 0),
      unitsCreated: toInt(payload['units_created']) ??
          toInt(payload['unit_created']) ??
          0,
      partiesSkipped:
          unit == 'parties' ? toInt(payload['skipped']) ?? 0 : 0,
      itemsSkipped: unit == 'items' ? toInt(payload['skipped']) ?? 0 : 0,
    ));
  }
  return result;
}

/// آخر حدث رُوجعت متابعاته — صفر قبل أول تأكيد.
Future<int> followUpsReviewedThrough() async {
  final row = await (select(appMeta)
        ..where((t) => t.key.equals(followUpsReviewedThroughMetaKey)))
      .getSingleOrNull();
  if (row == null) return 0;
  return int.tryParse(row.value.trim()) ?? 0;
}

/// تأكيد مراجعة المتابعات — علامة app_meta بآخر معرف حدث + حدث موثق
/// (بنود §25.9 الثانية والثالثة: راجع ثم أكّد).
Future<void> markFollowUpsReviewed({int? userId}) async {
  // س409 (ج-2 — تدرج الإجراء س1): فعل التعديل داخل وحدة المتابعات —
  // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
  await requireSessionAction('followups', kFollowupsEditKey);
  final through = await maxEventId();
  await _writeAppMetaValue(followUpsReviewedThroughMetaKey, '$through');
  await recordSystemEvent('follow_ups_reviewed', userId: userId, payload: {
    'through_event': through,
  });
}

/// آخر تاريخ بداية مُقَرّ — null قبل أول إقرار.
Future<String?> fiscalStartAcknowledged() async {
  final row = await (select(appMeta)
        ..where((t) => t.key.equals(fiscalStartAckMetaKey)))
      .getSingleOrNull();
  if (row == null) return null;
  final v = row.value.trim();
  return v.isEmpty ? null : v;
}

/// إقرار تاريخ بداية السنة المالية (§25.4: قبل الترحيل لا بعده) —
/// علامة app_meta بقيمة أقدم فترة مفتوحة + حدث موثق.
Future<void> acknowledgeFiscalYearStart({int? userId}) async {
  final start = await earliestOpenPeriodStartText();
  if (start == null) {
    throw StateError('لا فترة مفتوحة لإقرار بدايتها');
  }
  await _writeAppMetaValue(fiscalStartAckMetaKey, start);
  await recordSystemEvent('fiscal_start_acknowledged',
      userId: userId, payload: {'fiscal_year_start': start});
}

// ═══════════════════════════════════════════════════════════════
// د6 (س175) — المتابعات اليومية (س74/D-184) ولوحة «يحتاج انتباهك»
// (F-146 إحالة م4–م5) ومفاتيح سجلات العمل الجماعي: استعلامات عرض
// فوق المصادر القائمة حصراً والصياغة بالمجال النقي (follow_ups.dart)
// — والتخزين يقرأ ويجمع ولا يقرر (عرف المطابقة المخزونية س-56).
// ═══════════════════════════════════════════════════════════════

/// مصادر المتابعات اليومية — عتبة العرض الأقصى للفهرسة الأولية؛
/// اللوحة تعرض كل الصفوف والعدّ بالبني النقي.
static const int dailyFollowUpsRowLimit = 200;

/// الأصناف التي انخفضت عن الحد الأدنى المحدد عليها (س74/D-184 بلفظ
/// المالك حرفاً): السلع حصراً (الخدمات بلا مخزون أصلاً) بحد أدنى
/// موجب مخزّن، والمتاح مجموع المخزون الحي عبر المستودعات كلها —
/// ون-35 (س323): بالإعداد المعتمد يُخصم محجوز مسودات البيع (بكل
/// مستودعاته) فالتنبيه على المتاح الصادق لا الرصيد الخام —
/// والترتيب بالنقص الأشد ثم الاسم.
Future<List<BelowMinimumItemRow>> itemsBelowMinimum() async {
  // ن-35: خريطة الحجز (كل المستودعات) بالإعداد الحاكم حصراً.
  final reserveOn = await heldInvoicesReserveQty();
  final reservedJoin = reserveOn
      ? 'LEFT JOIN (SELECT il.item_id AS item_id, SUM(il.qty_base) AS qty '
          'FROM invoice_lines il '
          'JOIN invoices inv ON inv.id = il.invoice_id '
          'JOIN items it2 ON it2.id = il.item_id '
          "WHERE inv.kind = 'sale' AND inv.state = 'draft' "
          'AND inv.is_deleted = 0 AND il.is_deleted = 0 '
          "AND it2.kind <> 'service' "
          'GROUP BY il.item_id) rv ON rv.item_id = i.id '
      : '';
  final reservedExpr = reserveOn ? ' - COALESCE(rv.qty, 0)' : '';
  final rows = await customSelect(
    'SELECT i.id AS item_id, i.sku AS sku, i.name AS name, '
    'i.min_qty AS min_qty, '
    '(COALESCE(sb.qty, 0)$reservedExpr) AS available '
    'FROM items i '
    'LEFT JOIN (SELECT item_id, SUM(qty_base) AS qty '
    'FROM stock_balances WHERE is_deleted = 0 '
    'GROUP BY item_id) sb ON sb.item_id = i.id '
    '$reservedJoin'
    'WHERE i.is_deleted = 0 AND i.kind = \'good\' '
    'AND i.min_qty IS NOT NULL '
    'AND (COALESCE(sb.qty, 0)$reservedExpr) < i.min_qty '
    'ORDER BY ((COALESCE(sb.qty, 0)$reservedExpr) - i.min_qty) ASC, '
    'i.name ASC '
    'LIMIT ?1',
    variables: [Variable.withInt(dailyFollowUpsRowLimit)],
  ).get();
  return [
    for (final r in rows)
      BelowMinimumItemRow(
        itemId: r.data['item_id'] as int,
        sku: r.data['sku'] as String,
        name: r.data['name'] as String,
        availableQty: (r.data['available'] as int?) ?? 0,
        minimumQty: r.data['min_qty'] as int,
      ),
  ];
}

/// الأرصدة التي تجاوزت سقفها الأعلى مبلغاً — حد الائتمان المعرف
/// (F-023) بلسان F-164 ذاته: الصافي المرحّل الطرفي أشدُّ من السقف
/// والدين قائم موجب (السقف الفراغي س-34 لا يُرسل أصلاً).
Future<List<OverCapPartyRow>> partiesOverCreditCap() async {
  final rows = await customSelect(
    'SELECT p.id AS party_id, p.name AS party_name, '
    'p.credit_limit_base_minor AS cap_minor, '
    'COALESCE(SUM(l.debit_minor), 0) - COALESCE(SUM(l.credit_minor), 0) '
    'AS net_minor '
    'FROM parties p '
    'JOIN move_lines l ON l.party_id = p.id '
    'JOIN moves m ON m.id = l.move_id '
    'WHERE p.is_deleted = 0 '
    'AND p.credit_limit_base_minor IS NOT NULL '
    "AND m.state = 'posted' "
    'GROUP BY p.id '
    'HAVING (COALESCE(SUM(l.debit_minor), 0) - '
    'COALESCE(SUM(l.credit_minor), 0)) > p.credit_limit_base_minor '
    'AND (COALESCE(SUM(l.debit_minor), 0) - '
    'COALESCE(SUM(l.credit_minor), 0)) > 0 '
    'LIMIT ?1',
    variables: [Variable.withInt(dailyFollowUpsRowLimit)],
  ).get();
  return [
    for (final r in rows)
      OverCapPartyRow(
        partyId: r.data['party_id'] as int,
        partyName: r.data['party_name'] as String,
        netDebitBaseMinor: (r.data['net_minor'] as int?) ?? 0,
        capBaseMinor: r.data['cap_minor'] as int,
      ),
  ];
}

/// الأرصدة التي تجاوزت سقفها الأعلى زمناً — مدة السداد المحددة على
/// الطرف (س74/D-184 «أو الزمن»): أقدم فاتورة بيع مفتوحة عمرها من
/// مرساتها (الاستحقاق وإلا التاريخ) تجاوز مدة السداد — والفاتورة
/// المفتوحة هي المصدر حصراً (عرف الأعمار) فلا فلتر رصيد يكتم متأخراً
/// مشروعاً.
///
/// ن-79 (م9) ثلاثتها الموثقة هنا: (أ) **المردودات تُطرح** — مردود
/// البيع المفتوح المربوط بأصله يخصم من متبقي أصله (فتسقط الفاتورة
/// المسدودة مردوداً من المرساة الصحيحة) واليتيمة (بلا أصل) تخصم من
/// صافي الطرف بعرف مصالحة ن-37/CU-1 (البيع ومردوده للمستحق لك
/// مطروداً منه) فلا يُنبَّه على من سدد بضاعته عائدة. (ب) **المدة
/// تُحسب مرة** داخل الاستعلام بتقويم يولياني فلا تعدادان (استعلام
/// ثم دارت) يختلفان — وهي عين عدّ التقويم بن-63 فلا يزيح التوقيت
/// الصيفي العمر يوماً. (ج) **الترتيب بالأقدم قبل الحد** فلا يستهلك
/// السقفُ الصفوفِ غيرَ المتجاوزة ويُسقط الأشد تجاوزاً صامتاً (كان
/// LIMIT قبل أي فرز). والتغطية السندية هنا بعرف المصالحة ن-02/س104
/// حرفاً: المرحّلة والمعلقة معاً (المعلق يحجز الذمة كالمرحّل — كانت
/// هنا المرحّلة وحدها فتُنبَّه على من ماله بعهدة المندوب).
Future<List<OverTermPartyRow>> partiesOverPaymentTerm(
    {DateTime? nowLocal}) async {
  final today = nowLocal ?? DateTime.now();
  final todayText = todayIsoDate(now: today);
  final rows = await customSelect(
    'SELECT p.id AS party_id, p.name AS party_name, '
    'p.payment_term_days AS term_days, '
    'MIN(COALESCE(inv.due_date, inv.invoice_date)) AS oldest_anchor, '
    'CAST(julianday(?2) - julianday(MIN(COALESCE(inv.due_date, '
    'inv.invoice_date))) AS INTEGER) AS age_days '
    'FROM parties p '
    'JOIN invoices inv ON inv.party_id = p.id '
    "AND inv.kind = 'sale' "
    "AND inv.state IN ('posted', 'partially_paid') "
    'AND inv.is_deleted = 0 '
    // ن-79 (أ): المتبقي بعد التغطية السندية (بعرف المصالحة ن-02:
    // مرحّلة ومعلقة معاً) ومردودات هذا الأصل المفتوحة حصراً.
    'AND (inv.total_doc_minor - COALESCE(sale_cov.covered, 0) '
    '- COALESCE(linked_rets.of_original, 0)) > 0 '
    'LEFT JOIN (SELECT va.invoice_id AS iid, '
    'SUM(va.applied_doc_minor) AS covered '
    'FROM voucher_allocations va '
    'JOIN vouchers v ON v.id = va.voucher_id '
    "WHERE v.state IN ('posted', 'held') AND v.is_deleted = 0 "
    'AND va.is_deleted = 0 GROUP BY va.invoice_id) sale_cov '
    'ON sale_cov.iid = inv.id '
    // ن-79 (أ): مردودات البيع المفتوحة المربوطة بأصلها — متبقي
    // المردود بعد تغطيته السندية يخصم من متبقي أصله.
    'LEFT JOIN (SELECT r.original_invoice_id AS oid, '
    'SUM(r.total_doc_minor - COALESCE(ret_cov.covered, 0)) AS of_original '
    'FROM invoices r '
    'LEFT JOIN (SELECT va2.invoice_id AS iid2, '
    'SUM(va2.applied_doc_minor) AS covered '
    'FROM voucher_allocations va2 '
    'JOIN vouchers v2 ON v2.id = va2.voucher_id '
    "WHERE v2.state IN ('posted', 'held') AND v2.is_deleted = 0 "
    'AND va2.is_deleted = 0 GROUP BY va2.invoice_id) ret_cov '
    'ON ret_cov.iid2 = r.id '
    "WHERE r.kind = 'sale_return' "
    "AND r.state IN ('posted', 'partially_paid') "
    "AND r.is_deleted = 0 AND r.original_invoice_id IS NOT NULL "
    'GROUP BY r.original_invoice_id) linked_rets '
    'ON linked_rets.oid = inv.id '
    // ن-79 (أ): مردودات البيع المفتوحة اليتيمة (بلا أصل مربوط) —
    // صافي الطرف لا متبقي فاتورة بعينها.
    'LEFT JOIN (SELECT r.party_id AS pid, '
    'SUM(r.total_doc_minor - COALESCE(un_cov.covered, 0)) AS unlinked_doc '
    'FROM invoices r '
    'LEFT JOIN (SELECT va3.invoice_id AS iid3, '
    'SUM(va3.applied_doc_minor) AS covered '
    'FROM voucher_allocations va3 '
    'JOIN vouchers v3 ON v3.id = va3.voucher_id '
    "WHERE v3.state IN ('posted', 'held') AND v3.is_deleted = 0 "
    'AND va3.is_deleted = 0 GROUP BY va3.invoice_id) un_cov '
    'ON un_cov.iid3 = r.id '
    "WHERE r.kind = 'sale_return' "
    "AND r.state IN ('posted', 'partially_paid') "
    "AND r.is_deleted = 0 AND r.original_invoice_id IS NULL "
    'GROUP BY r.party_id) unlinked_rets '
    'ON unlinked_rets.pid = p.id '
    'WHERE p.is_deleted = 0 '
    'AND p.payment_term_days IS NOT NULL '
    'GROUP BY p.id '
    // ن-79 (أ/ب): صافي الطرف موجب بعد يتيمة المردودات، والعمر تجاوز
    // المدة — كلاهما داخل الاستعلام فالحد لا يلمس إلا المتجاوزين.
    'HAVING (SUM(inv.total_doc_minor - COALESCE(sale_cov.covered, 0) '
    '- COALESCE(linked_rets.of_original, 0)) '
    '- COALESCE(MAX(unlinked_rets.unlinked_doc), 0)) > 0 '
    'AND CAST(julianday(?2) - julianday(MIN(COALESCE(inv.due_date, '
    'inv.invoice_date))) AS INTEGER) > p.payment_term_days '
    // ن-79 (ج): الأقدم مرساةً أولاً قبل الحد — فلا يسقط الأشد.
    'ORDER BY oldest_anchor ASC '
    'LIMIT ?1',
    variables: [
      Variable.withInt(dailyFollowUpsRowLimit),
      Variable.withString(todayText),
    ],
  ).get();
  final result = <OverTermPartyRow>[];
  for (final r in rows) {
    // ن-79 (ب): المدة حُسبت مرة بالاستعلام — الدارت قراءة لا إعادة
    // عدّ (فلا يختلف العددان بحدود التوقيت الصيفي — ن-63 عينها).
    result.add(OverTermPartyRow(
      partyId: r.data['party_id'] as int,
      partyName: r.data['party_name'] as String,
      oldestAnchorText: '${r.data['oldest_anchor']}',
      oldestAgeDays: r.data['age_days'] as int,
      termDays: r.data['term_days'] as int,
    ));
  }
  result.sort((a, b) => b.oldestAgeDays.compareTo(a.oldestAgeDays));
  return result;
}

// ── مفاتيح سجلات العمل الجماعي (مفاتيح نظام app_meta معفاة من
//    اصطلاح المزامنة D-055 نمط علامتي المتابعات): كتاب رموز
//    الانضمام وسجل الأجهزة بحكمهما «يفشلان مقفلاً» فالنص يُحفظ
//    كما هو والفساد يحسمه البني النقي منعاً لا إسقاطاً، وحالة
//    الأرشفة السحابية فاسدها عودة فارغة قابلة لإعادة البناء.

static const String joinCodeBookMetaKey = 'sync.join_code_book';
static const String deviceRegistryMetaKey = 'sync.device_registry';
static const String cloudArchiveStateMetaKey =
    'sync.cloud_archive.state';

// س238 (D-241/2): مفتاحا اللغة — العام (مبدّل بوابة الدخول) والشخصي
// بلاحقة معرف المستخدم (اختياره من الإعدادات) — app_meta لا تُزامن
// فهي خيار الجهاز/المستخدم المحلي لا بيانات الأعمال.
static const String uiLanguageGlobalMetaKey = 'ui_language';
static const String uiLanguageUserMetaKeyPrefix = 'ui_language_u_';

Future<String?> _readAppMetaValue(String key) async {
  final row = await (select(appMeta)
        ..where((t) => t.key.equals(key)))
      .getSingleOrNull();
  if (row == null) return null;
  final v = row.value.trim();
  return v.isEmpty ? null : v;
}

/// نص كتاب رموز الانضمام — null قبل أول إصدار.
Future<String?> joinCodeBookText() =>
    _readAppMetaValue(joinCodeBookMetaKey);

Future<void> saveJoinCodeBookText(String text) =>
    _writeAppMetaValue(joinCodeBookMetaKey, text);

/// نص سجل الأجهزة — null قبل أول انضمام.
Future<String?> deviceRegistryText() =>
    _readAppMetaValue(deviceRegistryMetaKey);

Future<void> saveDeviceRegistryText(String text) =>
    _writeAppMetaValue(deviceRegistryMetaKey, text);

/// نص حالة الأرشفة السحابية (آخر محاولة ونجاح وخطأ والكتالوج).
Future<String?> cloudArchiveStateText() =>
    _readAppMetaValue(cloudArchiveStateMetaKey);

Future<void> saveCloudArchiveStateText(String text) =>
    _writeAppMetaValue(cloudArchiveStateMetaKey, text);

  // ═══ جسور ج3 (دفعة 2026-12-08 — وثيقة 17 §3-ب): تفويض
  // بنفس الأسماء والتواقيع الحرفية لدوال محرك النقدية
  // العلوية بمكتبته engines/vouchers.dart (المستوردة أعلاه)
  // — فالواجهة العامة لا تتغير حرفاً (بوابة السطح بخط
  // أساس v43) والخلطتان الباقيتان تُشبع متطلباتها من هذه
  // الجسور، والوصول للقاعدة بمعامل واحد: كل جسر يمرر this. ═══

  Future<String> deviceId() async => vDeviceId(this);

  Future<int> heldReceiptCustodyCap() async => vHeldReceiptCustodyCap(this);

  /// قراءة الفترات بصورتها النقية — فحص الترحيل للمجال.
  Future<List<PeriodInfo>> ledgerPeriods() async => vLedgerPeriods(this);

  Future<int> _counterWidth() async => v_counterWidth(this);

  Future<int> _accountIdByCodeTx(String code) async => v_accountIdByCodeTx(this, code);

  Future<int> _journalIdByCodeTx(String code) async => v_journalIdByCodeTx(this, code);

  /// س400 (ب-1): معرف الدفتر بالكود — قراءة خالصة لشاشة قيد اليومية
  /// (دفتر القيد العام 'general' هو دفتر القيود اليدوية — 05 §5) —
  /// استعلام موجود بوجهه العام فوق الشطر المحركي نفسه (لا محرك جديد
  /// ولا ترحيلة).
  Future<int> journalIdByCode(String code) async =>
      v_journalIdByCodeTx(this, code);

  Future<int> _postMoveWithinTx( int moveId, { required String sequenceKind, bool bypassClosedPeriod = false, }) async => v_postMoveWithinTx(this, moveId, sequenceKind: sequenceKind, bypassClosedPeriod: bypassClosedPeriod);

  Future<int> _insertMoveDraftWithinTx(MoveDraft draft) async => v_insertMoveDraftWithinTx(this, draft);

  Future<void> _recordMoveEvent({ required int moveId, required String action, String? payload, }) async => v_recordMoveEvent(this, moveId: moveId, action: action, payload: payload);

  Future<String> _moveSnapshot(int moveId) async => v_moveSnapshot(this, moveId);

  Future<int> _cashBoxBalanceTx(int boxId) async => v_cashBoxBalanceTx(this, boxId);


  Future<int> cashBoxBalanceOf(int boxId) => vCashBoxBalanceOf(this, boxId);

  Future<CashBoxRow?> cashBoxById(int id) => vCashBoxById(this, id);

  Future<int> createCashBox({ required String name, required int currencyId, String kind = 'cash', String? bankName, String? accountNumber, }) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء الصناديق (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['boxes']!);
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل وحدة الصناديق.
    await requireSessionAction('boxes', kBoxesCreateKey);
    return vCreateCashBox(this, name: name, currencyId: currencyId, kind: kind, bankName: bankName, accountNumber: accountNumber);
  }

  // ═══ جسور ج4 (دفعة 2026-12-08 — وثيقة 17 §3-ب): تفويض
  // بنفس الأسماء والتواقيع الحرفية لدوال محرك التجارة
  // العلوية بمكتبته engines/trade.dart (المستوردة أعلاه)
  // — فالواجهة العامة لا تتغير حرفاً، والخلطتان
  // الباقيتان تُشبع متطلباتها من هذه الجسور، والوصول
  // للقاعدة بمعامل واحد: كل جسر يمرر this. ═══

  Future<Map<String, Object?>?> _itemByIdTx(int id) async => t_itemByIdTx(this, id);

  Future<Map<int, int>> orderFulfilledQtyByItem(int orderId, {int? excludeInvoiceId}) async => tOrderFulfilledQtyByItem(this, orderId, excludeInvoiceId: excludeInvoiceId);

  Future<int> createOrderDraft(OrderDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء الطلبات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['orders']!);
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل الوحدة.
    await requireSessionAction('orders', kOrdersCreateKey);
    return tCreateOrderDraft(this, draft);
  }

  Future<void> updateOrderDraft(int orderId, OrderDraft draft) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعديل داخل الوحدة.
    await requireSessionAction('orders', kOrdersEditKey);
    return tUpdateOrderDraft(this, orderId, draft);
  }

  Future<void> deleteOrderDraft(int orderId) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل الحذف داخل الوحدة.
    await requireSessionAction('orders', kOrdersDeleteKey);
    return tDeleteOrderDraft(this, orderId);
  }

  Future<String> confirmOrder(int orderId) async {
    // س409 (ج-2 — تدرج الإجراء س1): التأكيد ترحيل الطلب.
    await requireSessionAction('orders', kOrdersPostKey);
    return tConfirmOrder(this, orderId);
  }

  Future<void> cancelOrder(int orderId) async {
    // س408 (ج-1): القراءة فقط ترفض إلغاء الطلبات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['orders']!);
    // س409 (ج-2 — تدرج الإجراء س1): الإلغاء ترحيل الطلب (بابه).
    await requireSessionAction('orders', kOrdersPostKey);
    return tCancelOrder(this, orderId);
  }

  Future<void> closeOrder(int orderId) async {
    // س409 (ج-2 — تدرج الإجراء س1): الإغلاق ترحيل الطلب (بابه).
    await requireSessionAction('orders', kOrdersPostKey);
    return tCloseOrder(this, orderId);
  }

  // ن-75 (س358): الإغلاق الجزئي — عفى المتبقي صراحةً لأمر نُفِّذ بعضه.
  Future<void> closeOrderPartially(int orderId) async {
    // س409 (ج-2 — تدرج الإجراء س1): الإغلاق ترحيل الطلب (بابه).
    await requireSessionAction('orders', kOrdersPostKey);
    return tCloseOrderPartially(this, orderId);
  }

  Future<List<OrderListRow>> listOrders({ OrderDirection? direction, OrderState? state, String? dateFrom, String? dateTo, int limit = 200, }) async => tListOrders(this, direction: direction, state: state, dateFrom: dateFrom, dateTo: dateTo, limit: limit);

  Future<Map<int, List<(int, String)>>> orderQtyPairsByOrder( List<int> orderIds) async => tOrderQtyPairsByOrder(this, orderIds);

  Future<(OrderListRow, List<OrderLineRow>)?> getOrderWithLines( int orderId) async => tGetOrderWithLines(this, orderId);

  Future<OrderConversionPreview> prepareOrderConversion( int orderId) async => tPrepareOrderConversion(this, orderId);

  Future<int> createQuotationDraft(QuotationDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء العروض (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['quotations']!);
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل الوحدة.
    await requireSessionAction('quotations', kQuotationsCreateKey);
    return tCreateQuotationDraft(this, draft);
  }

  Future<void> updateQuotationDraft( int quotationId, QuotationDraft draft) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعديل داخل الوحدة.
    await requireSessionAction('quotations', kQuotationsEditKey);
    return tUpdateQuotationDraft(this, quotationId, draft);
  }

  Future<void> deleteQuotationDraft(int quotationId) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل الحذف داخل الوحدة.
    await requireSessionAction('quotations', kQuotationsDeleteKey);
    return tDeleteQuotationDraft(this, quotationId);
  }

  Future<String> sendQuotation(int quotationId) async {
    // س409 (ج-2 — تدرج الإجراء س1): الإرسال ترحيل العرض (بابه).
    await requireSessionAction('quotations', kQuotationsPostKey);
    return tSendQuotation(this, quotationId);
  }

  Future<void> acceptQuotation(int quotationId) async {
    // س409 (ج-2 — تدرج الإجراء س1): القبول ترحيل العرض (بابه).
    await requireSessionAction('quotations', kQuotationsPostKey);
    return tAcceptQuotation(this, quotationId);
  }

  Future<void> rejectQuotation(int quotationId) async {
    // س409 (ج-2 — تدرج الإجراء س1): الرفض ترحيل العرض (بابه).
    await requireSessionAction('quotations', kQuotationsPostKey);
    return tRejectQuotation(this, quotationId);
  }

  Future<Map<int, int>> quotationConvertedQtyByItem(int quotationId) async => tQuotationConvertedQtyByItem(this, quotationId);

  Future<void> syncQuotationConvertedState(int quotationId) async => tSyncQuotationConvertedState(this, quotationId);

  Future<void> markQuotationConverted(int quotationId) async => tMarkQuotationConverted(this, quotationId);

  Future<List<QuotationListRow>> listQuotations({ QuotationDirection? direction, QuotationState? state, String? dateFrom, String? dateTo, int limit = 200, }) async => tListQuotations(this, direction: direction, state: state, dateFrom: dateFrom, dateTo: dateTo, limit: limit);

  Future<(QuotationListRow, List<QuotationLineRow>)?> getQuotationWithLines( int quotationId) async => tGetQuotationWithLines(this, quotationId);

  Future<QuotationConversionPreview> prepareQuotationConversion( int quotationId) async => tPrepareQuotationConversion(this, quotationId);

  Future<List<QuotationChildOrder>> quotationChildOrders( int quotationId) async => tQuotationChildOrders(this, quotationId);

  Future<String?> quotationNumberOf(int quotationId) async => tQuotationNumberOf(this, quotationId);

  Future<int> createInvoiceDraft(InvoiceDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء الفواتير (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['invoices']!);
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل الوحدة.
    await requireSessionAction('invoices', kInvoicesCreateKey);
    // س410 (ج-3 — §11-7): مستودع الفاتورة وطرفها داخل نطاق الجلسة
    // (المحصور وحده — والنجمة فوق النطاق).
    await requireWarehouseInScope(draft.warehouseId);
    await requirePartyInScope(draft.partyId);
    return tCreateInvoiceDraft(this, draft);
  }

  Future<int> postInvoice(int invoiceId) async {
    // س408 (ج-1): القراءة فقط ترفض ترحيل الفواتير (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['invoices']!);
    // س409 (ج-2 — تدرج الإجراء س1): فعل الترحيل داخل الوحدة.
    await requireSessionAction('invoices', kInvoicesPostKey);
    // س410 (ج-3 — §11-2): المجموع فوق سقف اعتماد دور الجلسة يُرفض
    // (DQ-1133) فتعلق المسودة للاعتماد بيد أعلى.
    final totalRow = await customSelect(
        'SELECT total_doc_minor FROM invoices WHERE id = ?',
        variables: [Variable.withInt(invoiceId)]).getSingle();
    await requireSessionApprovalAmount(totalRow.data['total_doc_minor'] as int);
    return tPostInvoice(this, invoiceId);
  }

  Future<void> deleteInvoiceDraft(int invoiceId) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل الحذف داخل الوحدة — والقراءة
    // فقط ترفضه كإنشائه وترحيله (امتداد حرس س408 لمساره).
    await requireSessionAction('invoices', kInvoicesDeleteKey);
    return tDeleteInvoiceDraft(this, invoiceId);
  }

  Future<List<InvoiceLineDocument>> invoiceLines(int invoiceId) => tInvoiceLines(this, invoiceId);

  Future<void> recordInvoiceSubmission( int invoiceId, { required int userId, required String userName, required String roleName, }) async => tRecordInvoiceSubmission(this, invoiceId, userId: userId, userName: userName, roleName: roleName);

  Future<InvoiceSubmissionInfo?> invoiceSubmissionOf(int invoiceId) async => tInvoiceSubmissionOf(this, invoiceId);

  Future<Map<int, int>> heldSaleReservationsByItem({ required int warehouseId, int? excludeInvoiceId, }) async => tHeldSaleReservationsByItem(this, warehouseId: warehouseId, excludeInvoiceId: excludeInvoiceId);

  Future<void> setInvoiceLineDelivered( int lineId, { required bool delivered, }) async {
    // س409 (ج-2 — تدرج الإجراء س1): تعديل أسطر المسودة فعل التعديل.
    await requireSessionAction('invoices', kInvoicesEditKey);
    return tSetInvoiceLineDelivered(this, lineId, delivered: delivered);
  }

  Future<void> setInvoiceLineSupplier( int lineId, { required int? supplierPartyId, }) async {
    // س409 (ج-2 — تدرج الإجراء س1): تعديل أسطر المسودة فعل التعديل.
    await requireSessionAction('invoices', kInvoicesEditKey);
    return tSetInvoiceLineSupplier(this, lineId, supplierPartyId: supplierPartyId);
  }

  Future<void> setInvoiceLineDeliveryNote( int lineId, { required String? note, }) async {
    // س409 (ج-2 — تدرج الإجراء س1): تعديل أسطر المسودة فعل التعديل.
    await requireSessionAction('invoices', kInvoicesEditKey);
    return tSetInvoiceLineDeliveryNote(this, lineId, note: note);
  }

  Future<int?> latestSupplierPartyIdForItem(int itemId) async => tLatestSupplierPartyIdForItem(this, itemId);

  Future<List<UndeliveredLineRow>> undeliveredSaleLinesReport() async => tUndeliveredSaleLinesReport(this);

  Future<(int, int)> stockBalanceOf({ required int itemId, required int warehouseId, }) => tStockBalanceOf(this, itemId: itemId, warehouseId: warehouseId);

  Future<Map<int, int>> stockQuantitiesByItem({required int warehouseId}) async => tStockQuantitiesByItem(this, warehouseId: warehouseId);

  Future<String?> earliestDocumentDate() async => tEarliestDocumentDate(this);

  Future<int> warehouseCreate({required String name}) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل وحدة المستودعات —
    // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
    await requireSessionAction('warehouses', kWarehousesCreateKey);
    return tWarehouseCreate(this, name: name);
  }

  Future<void> warehouseRename({ required int id, required String name, }) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعديل داخل وحدة المستودعات.
    await requireSessionAction('warehouses', kWarehousesEditKey);
    return tWarehouseRename(this, id: id, name: name);
  }

  Future<void> warehouseSetActive({ required int id, required bool active, }) async {
    // س409 (ج-2 — تدرج الإجراء س1): تفعيل المستودع وتعطيله فعل
    // التعديل داخل وحدته.
    await requireSessionAction('warehouses', kWarehousesEditKey);
    return tWarehouseSetActive(this, id: id, active: active);
  }

  Future<int> stockTransferPost(StockTransferDraft draft) async {
    // س410 (ج-3 — §11-9): تحويل المخزن بباب وحدتها — و طرفاه معاً داخل
    // نطاق الجلسة (المصدر والمستقبِل).
    await requireSessionModule('warehouses', moduleLabels['warehouses']!);
    await requireWarehouseInScope(draft.fromWarehouseId);
    await requireWarehouseInScope(draft.toWarehouseId);
    return tStockTransferPost(this, draft);
  }

  // ن-75 (س358): عكس تحويل مرحّل — مستند معاكس كامل الأركان بحراس
  // المحرك ذاته، وعكسٌ واحد لكل تحويل (حرس الحدث).
  Future<int> stockTransferReverse({ required int transferId, required String dateText, }) async =>
      tStockTransferReverse(this, transferId: transferId, dateText: dateText);

  Future<List<StockTransferListRow>> stockTransfersOf() async => tStockTransfersOf(this);

  Future<List<StockTransferLineRow>> stockTransferLinesOf( int transferId) async => tStockTransferLinesOf(this, transferId);

  Future<int> stockCountStart(StockCountStartDraft draft) async => tStockCountStart(this, draft);

  Future<void> stockCountSaveCounts( int sessionId, Map<int, int> countsByItemId, {Map<int, StockCountLevelSnapshot> levelsByItemId = const {}}) async => tStockCountSaveCounts(this, sessionId, countsByItemId, levelsByItemId: levelsByItemId);

  Future<void> stockCountAddFoundItem( int sessionId, StockCountLineDraft line) async => tStockCountAddFoundItem(this, sessionId, line);

  Future<void> stockCountCancel(int sessionId) async => tStockCountCancel(this, sessionId);

  Future<void> stockCountPost(int sessionId) async {
    // س410 (ج-3 — §11-9): جرد المخزن بباب وحدتها — ومستودعه في النطاق.
    await requireSessionModule('warehouses', moduleLabels['warehouses']!);
    final countRow = await customSelect(
        'SELECT warehouse_id FROM stock_counts WHERE id = ?',
        variables: [Variable.withInt(sessionId)]).getSingleOrNull();
    await requireWarehouseInScope(
        countRow?.data['warehouse_id'] as int?);
    return tStockCountPost(this, sessionId);
  }

  Future<List<StockCountListRow>> stockCountsOf() async => tStockCountsOf(this);

  Future<List<StockCountLineRow>> stockCountLinesOf(int sessionId) async => tStockCountLinesOf(this, sessionId);

  Future<int> stockReceiptPost(StockReceiptDraft draft) async {
    // س410 (ج-3 — §11-9): مستندات المخزن بباب وحدتها (المستودعات —
    // أبوابها من شاشة المستودعات) — والقراءة فقط ترفض كتابتها.
    await requireSessionModule('warehouses', moduleLabels['warehouses']!);
    // س410 (ج-3 — §11-7): إدخاله بمستودع داخل نطاق الجلسة.
    await requireWarehouseInScope(draft.warehouseId);
    return tStockReceiptPost(this, draft);
  }

  Future<int> _stockReceiptPostWithinTx(StockReceiptDraft draft) async => t_stockReceiptPostWithinTx(this, draft);

  Future<int> stockIssuePost(StockIssueDraft draft) async {
    // س410 (ج-3 — §11-9): مستندات المخزن بباب وحدتها — والنطاق كإدخاله.
    await requireSessionModule('warehouses', moduleLabels['warehouses']!);
    await requireWarehouseInScope(draft.warehouseId);
    return tStockIssuePost(this, draft);
  }

  Future<List<StockDocListRow>> stockReceiptsOf() => tStockReceiptsOf(this);

  Future<List<StockDocListRow>> stockIssuesOf() => tStockIssuesOf(this);

  Future<List<StockDocLineRow>> stockReceiptLinesOf(int docId) => tStockReceiptLinesOf(this, docId);

  Future<List<StockDocLineRow>> stockIssueLinesOf(int docId) => tStockIssueLinesOf(this, docId);

  Future<AssemblyPreviewResult> assemblyPreview({ required String dateText, required int warehouseId, required int bundleItemId, required int qtyBundles, int? unitLevelId, int? qtyDoc, int? factorAtEntry, }) async => tAssemblyPreview(this, dateText: dateText, warehouseId: warehouseId, bundleItemId: bundleItemId, qtyBundles: qtyBundles, unitLevelId: unitLevelId, qtyDoc: qtyDoc, factorAtEntry: factorAtEntry);

  Future<int> assemblyPost(AssemblyDraft draft) async {
    // س410 (ج-3 — §11-9): تجميع المخزن بباب وحدتها — ومستودعه في النطاق.
    await requireSessionModule('warehouses', moduleLabels['warehouses']!);
    await requireWarehouseInScope(draft.warehouseId);
    return tAssemblyPost(this, draft);
  }

  // ن-75 (س358): عكس تجميع مرحّل — فكُّ الجاهز وعودة المكونات
  // بمرآة نسبية تحفظ ثابت 113، وعكسٌ واحد لكل مستند (حرس الحدث).
  Future<int> assemblyReverse({ required int assemblyId, required String dateText, }) async {
    // س410 (ج-3 — §11-9): عكس التجميع بباب وحدتها — ومستودعه في النطاق.
    await requireSessionModule('warehouses', moduleLabels['warehouses']!);
    final asmRow = await customSelect(
        'SELECT warehouse_id FROM assemblies WHERE id = ?',
        variables: [Variable.withInt(assemblyId)]).getSingleOrNull();
    await requireWarehouseInScope(asmRow?.data['warehouse_id'] as int?);
    return tAssemblyReverse(this, assemblyId: assemblyId, dateText: dateText);
  }

  Future<List<AssemblyListRow>> assembliesOf() async => tAssembliesOf(this);

  Future<List<AssemblyLineRow>> assemblyLinesOf(int assemblyId) async => tAssemblyLinesOf(this, assemblyId);

  Future<InvoiceDocument?> invoiceById(int id) => v_invoiceRowTx(this, id);

  Future<WarehouseRow?> warehouseById(int id) => t_warehouseByIdTx(this, id);

  // س373 (الموجة المجمّعة دفعة الصقل 6 — استعلام الثِّقال): قراءة الصف
  // الواحد بمفتاحه بجملة واحدة — بلاطات التعديل بأوراق التفرّع وجسم
  // كشف حساب الطرف كانت تقرأ الجدول كاملاً لانتقاء صف واحد فثقلت كل
  // نقرة على بيانات كبيرة. بنمط القراءات القائمة (invoiceById
  // وwarehouseById) — والمفقود معدوم لا استثناء (ندرة مشروعة: حذف
  // من جلسة أخرى — عرف س372).
  Future<Item?> itemById(int id) =>
      (select(items)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Party?> partyById(int id) =>
      (select(parties)..where((t) => t.id.equals(id))).getSingleOrNull();


  Future<int> _createCashBoxWithinTx({ required String name, required int currencyId, String kind = 'cash', String? bankName, String? accountNumber, }) async => v_createCashBoxWithinTx(this, name: name, currencyId: currencyId, kind: kind, bankName: bankName, accountNumber: accountNumber);

  Future<void> disableCashBox(int boxId) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل التعطيل داخل وحدة الصناديق —
    // والقراءة فقط ترفضه كإنشائها (امتداد حرس س408 لمساره).
    await requireSessionAction('boxes', kBoxesDisableKey);
    return vDisableCashBox(this, boxId);
  }

  Future<int> createVoucherDraft(VoucherDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء السندات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل الوحدة.
    await requireSessionAction('vouchers', kVouchersCreateKey);
    // س410 (ج-3): طرف السند داخل نطاق الجلسة (أطراف المندوب).
    await requirePartyInScope(draft.partyId);
    return vCreateVoucherDraft(this, draft);
  }

  // ═══ س405 (ب-4 — قوالب السندات): سند نصف جاهز محفوظ باسمه يتكرر عبر
  // الزمن (س392) — إنشاء وتحديث وحذف ناعم وقراءة بفلتر الباب، بمدقق
  // المجال قبل أي كتابة وحدث توثيقي مع كل تغيير بعرف المستندات. ═══
  Future<int> createVoucherTemplate(VoucherTemplateDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء القوالب (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): إنشاء القالب فعل الإنشاء (بابه).
    await requireSessionAction('vouchers', kVouchersCreateKey);
    return vCreateVoucherTemplate(this, draft);
  }

  Future<void> updateVoucherTemplate(
          int id, VoucherTemplateDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض تحديث القوالب (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): تحديث القالب فعل التعديل (بابه).
    await requireSessionAction('vouchers', kVouchersEditKey);
    return vUpdateVoucherTemplate(this, id, draft);
  }

  Future<void> deleteVoucherTemplate(int id) async {
    // س408 (ج-1): القراءة فقط ترفض حذف القوالب (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): حذف القالب فعل الحذف (بابه).
    await requireSessionAction('vouchers', kVouchersDeleteKey);
    return vDeleteVoucherTemplate(this, id);
  }

  Future<List<VoucherTemplateRow>> voucherTemplatesOf(
          {VoucherTemplateDoor? door}) async =>
      vListVoucherTemplates(this, door: door);

  Future<int> postVoucher(int voucherId) async {
    // س408 (ج-1): القراءة فقط ترفض ترحيل السندات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): فعل الترحيل داخل الوحدة.
    await requireSessionAction('vouchers', kVouchersPostKey);
    // س410 (ج-3 — §11-2): المبلغ فوق سقف الاعتماد يُرفض كالسند.
    final amountRow = await customSelect(
        'SELECT amount_doc_minor FROM vouchers WHERE id = ?',
        variables: [Variable.withInt(voucherId)]).getSingle();
    await requireSessionApprovalAmount(
        amountRow.data['amount_doc_minor'] as int);
    return vPostVoucher(this, voucherId);
  }

  /// س403 (ب-2): ترحيل سلسلة السندات — كل سطر سند تام برقم مستقل
  /// بمعاملة ذرّ واحدة (كله أو لا شيء) — يرجع الحصيلة بأرقامها المتتالية.
  Future<VoucherChainPosted> postVoucherChain(List<VoucherDraft> drafts) async {
    // س408 (ج-1): القراءة فقط ترفض ترحيل سلاسل السندات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): ترحيل السلسلة فعل الترحيل (بابه).
    await requireSessionAction('vouchers', kVouchersPostKey);
    // س410 (ج-3): كل سطر سند تام — أعلى مبلغه هو الحاكم (كله أو لا شيء).
    for (final draft in drafts) {
      await requireSessionApprovalAmount(draft.amountDocMinor);
    }
    return vPostVoucherChain(this, drafts);
  }

  /// س404 (ب-3): ترحيل سلسلة التحويلات — الصندوق المصدر أعلى النموذج
  /// وأسطره صناديق الاستقبال بمعاملة ذرّ واحدة — يرجع الحصيلة بأرقامها
  /// المتتالية — ووسم تعقب واحد لأسطرها كلها (حقل chain_uuid بترحيلة
  /// v51).
  Future<TransferChainPosted> postTransferChain(
          List<CashTransferDraft> drafts) async {
    // س409 (ج-2 — تدرج الإجراء س1): ترحيل سلسلة التحويلات فعل الترحيل
    // بسنداته (بابه) — والقراءة فقط ترفضه كترحيل السندات (امتداد حرس
    // س408 لمساره).
    await requireSessionAction('vouchers', kVouchersPostKey);
    return vPostTransferChain(this, drafts);
  }

  /// س404 (ب-3): كشف السلسلة للطباعة — صفوف سلسلة سند ما بترتيب
  /// أسطرها (بوسمها المشترك) — والسند المفرد بلا وسم فلا كشف له.
  Future<List<VoucherListRow>> voucherChainListReport(int voucherId) async =>
      r_voucherChainListReport(this, voucherId);

  /// س404 (ب-3): كشف سلسلة التحويلات — صفوفها بترتيب أسطرها (بوسمها
  /// المشترك) — والتحويل المفرد بلا وسم فلا كشف له.
  Future<List<BoxTransferListRow>> transferChainListReport(int transferId) async =>
      r_transferChainListReport(this, transferId);

  Future<void> deleteVoucherDraft(int voucherId) async {
    // س409 (ج-2 — تدرج الإجراء س1): فعل الحذف داخل الوحدة — والقراءة
    // فقط ترفضه كإنشائه وترحيله (امتداد حرس س408 لمساره).
    await requireSessionAction('vouchers', kVouchersDeleteKey);
    return vDeleteVoucherDraft(this, voucherId);
  }

  Future<int> createHeldVoucher( VoucherDraft draft, { required int userId, required String userName, required String roleName, }) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء المعلق (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): إنشاء المعلق فعل الإنشاء (بابه).
    await requireSessionAction('vouchers', kVouchersCreateKey);
    // س410 (ج-3): طرف المعلق داخل نطاق الجلسة كالسند.
    await requirePartyInScope(draft.partyId);
    return vCreateHeldVoucher(this, draft, userId: userId, userName: userName, roleName: roleName);
  }

  /// س104/س386 (VC-1): اعتماد التحصيل المعلق — صار بهوية المعتمِب
  /// كأخيه الرفض (حدث posted بلقطة السند وبهويته معاً وحركة الصندوق
  /// بصاحبها) فلا اعتماد بلا صاحب.
  Future<int> approveHeldVoucher(
    int voucherId, {
    required int userId,
    required String userName,
    required String roleName,
  }) async => vApproveHeldVoucher(this, voucherId,
      userId: userId, userName: userName, roleName: roleName);

  Future<void> rejectHeldVoucher( int voucherId, { required int userId, required String userName, required String roleName, String? reason, }) async => vRejectHeldVoucher(this, voucherId, userId: userId, userName: userName, roleName: roleName, reason: reason);

  Future<VoucherSubmissionInfo?> voucherSubmissionOf(int voucherId) async => vVoucherSubmissionOf(this, voucherId);

  Future<List<HeldCollectionCustodyRow>> heldReceiptCustody() async => vHeldReceiptCustody(this);

  Future<List<HeldCustodyEntry>> heldReceiptCustodyEntries() async => vHeldReceiptCustodyEntries(this);

  Future<Set<int>> voucherIdsSubmittedBy(int userId) async => vVoucherIdsSubmittedBy(this, userId);

  Future<int> heldCustodyTotalOf(int userId) async => vHeldCustodyTotalOf(this, userId);

  Future<List<VoucherAllocationDraft>> proposeVoucherAllocations({ required VoucherKind kind, required int partyId, required int currencyId, required int amountDocMinor, }) async => vProposeVoucherAllocations(this, kind: kind, partyId: partyId, currencyId: currencyId, amountDocMinor: amountDocMinor);

  Future<List<OpenInvoiceCandidate>> openInvoicesForParty({ required VoucherKind kind, required int partyId, required int currencyId, }) async => vOpenInvoicesForParty(this, kind: kind, partyId: partyId, currencyId: currencyId);

  Future<int> createCashTransferDraft(CashTransferDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء التحويلات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): إنشاء التحويل فعل الإنشاء (بابه).
    await requireSessionAction('vouchers', kVouchersCreateKey);
    return vCreateCashTransferDraft(this, draft);
  }

  Future<int> postCashTransfer(int transferId) async {
    // س408 (ج-1): القراءة فقط ترفض ترحيل التحويلات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['vouchers']!);
    // س409 (ج-2 — تدرج الإجراء س1): ترحيل التحويل فعل الترحيل (بابه).
    await requireSessionAction('vouchers', kVouchersPostKey);
    return vPostCashTransfer(this, transferId);
  }

  Future<int> createCashAdjustmentDraft(CashAdjustmentDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء التسويات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['boxes']!);
    return vCreateCashAdjustmentDraft(this, draft);
  }

  Future<int> postCashAdjustment(int adjustmentId) async {
    // س408 (ج-1): القراءة فقط ترفض ترحيل التسويات (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['boxes']!);
    return vPostCashAdjustment(this, adjustmentId);
  }

  Future<VoucherDocument?> voucherById(int id) async => vVoucherById(this, id);

  Future<List<VoucherAllocationDocument>> voucherAllocationsOf( int voucherId) async => vVoucherAllocationsOf(this, voucherId);

  Future<int> invoiceCoveredDocMinor(int invoiceId) async => vInvoiceCoveredDocMinor(this, invoiceId);

  Future<int> createBankReconciliationDraft( BankReconciliationDraft draft) async {
    // س408 (ج-1): القراءة فقط ترفض إنشاء مطابقات البنوك (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['boxes']!);
    return vCreateBankReconciliationDraft(this, draft);
  }

  Future<int> postBankReconciliation(int bankReconId) async {
    // س408 (ج-1): القراءة فقط ترفض ترحيل مطابقات البنوك (labels من خريطة المجال).
    await requireSessionNotReadOnly(moduleLabels['boxes']!);
    return vPostBankReconciliation(this, bankReconId);
  }

  Future<int> bankBoxBookBalanceDocMinor(int boxId,
          {int? fxRate, String? asOfText}) async =>
      vBankBoxBookBalanceDocMinor(this, boxId,
          fxRate: fxRate, asOfText: asOfText);

  Future<List<BankReconciliationListRow>> bankReconciliationsOf( {int? cashBoxId}) async => vBankReconciliationsOf(this, cashBoxId: cashBoxId);

  // ═══ جسور ج5 (دفعة 2026-12-09 — وثيقة 17 §3-ب): تفويض
  // بنفس الأسماء والتواقيع الحرفية لدوال مكتبة التقارير
  // العلوية reports/reports.dart (المستوردة أعلاه) — فالواجهة
  // العامة لا تتغير حرفاً (بوابة السطح بخط أساس v47)،
  // والوصول للقاعدة بمعامل واحد: كل جسر يمرر this. ═══

  Future<TrialBalanceReport> trialBalanceReport() async => r_trialBalanceReport(this);
  Future<IncomeStatement> incomeStatementReport({ required String fromText, required String toText, }) async => r_incomeStatementReport(this, fromText: fromText, toText: toText);
  Future<BalanceSheet> balanceSheetReport({required String asOfText}) async => r_balanceSheetReport(this, asOfText: asOfText);
  Future<AccountStatementReport> accountStatementReport(int accountId) async => r_accountStatementReport(this, accountId);
  Future<PartyStatementReport> partyStatementReport(int partyId) async => r_partyStatementReport(this, partyId);
  Future<List<ItemStockMoveRow>> itemStockMovesReport(int itemId) async => r_itemStockMovesReport(this, itemId);
  Future<List<CashBoxReportRow>> cashBoxesReport() async => r_cashBoxesReport(this);
  Future<List<ReceivablesPayablesRow>> receivablesPayablesReport() async => r_receivablesPayablesReport(this);
  Future<TaxStatementReport> taxStatementReport() async => r_taxStatementReport(this);
  Future<List<InvoiceReturnCandidate>> invoiceReturnCandidatesOf( String originalKindStorageValue) async => r_invoiceReturnCandidatesOf(this, originalKindStorageValue);
  Future<InvoiceReturnSeed?> invoiceReturnSeedOf({ required int originalInvoiceId, required InvoiceKind returnKind, }) async => r_invoiceReturnSeedOf(this, originalInvoiceId: originalInvoiceId, returnKind: returnKind);
  Future<AgingReport> agingReport({ required List<int> thresholds, String? kindStorageValue, }) async => r_agingReport(this, thresholds: thresholds, kindStorageValue: kindStorageValue);
  Future<JournalBookReport> journalBookReport({ String? fromText, String? toText, String? journalKind, }) async => r_journalBookReport(this, fromText: fromText, toText: toText, journalKind: journalKind);
  Future<List<InventoryReportRow>> inventoryReport() async => r_inventoryReport(this);
  Future<InventoryReconciliationReport> inventoryLedgerReconciliation() async => r_inventoryLedgerReconciliation(this);
  Future<List<SalesMovementRow>> salesMovementReport({ required String fromText, required String toText, }) async => r_salesMovementReport(this, fromText: fromText, toText: toText);
  Future<List<PurchasesMovementRow>> purchasesMovementReport({ required String fromText, required String toText, }) async => r_purchasesMovementReport(this, fromText: fromText, toText: toText);
  Future<List<WarehouseRow>> warehousesOf() async => r_warehousesOf(this);
  Future<List<InvoiceListRow>> invoicesListReport({ String? fromText, String? toText, String? kindStorageValue, int? partyId, String? receiptFilter, String? stateFilter, String? sideFilter, }) async => r_invoicesListReport(this, fromText: fromText, toText: toText, kindStorageValue: kindStorageValue, partyId: partyId, receiptFilter: receiptFilter, stateFilter: stateFilter, sideFilter: sideFilter);
  Future<List<VoucherListRow>> vouchersListReport({ String? fromText, String? toText, int? partyId, String? stateFilter, }) async => r_vouchersListReport(this, fromText: fromText, toText: toText, partyId: partyId, stateFilter: stateFilter);
  Future<List<BoxTransferListRow>> boxTransfersListReport({ String? fromText, String? toText, }) async => r_boxTransfersListReport(this, fromText: fromText, toText: toText);
  Future<List<CashAdjustmentListRow>> cashAdjustmentsListReport({ String? fromText, String? toText, }) async => r_cashAdjustmentsListReport(this, fromText: fromText, toText: toText);

  // س331 (كشفا الصندوق والمستودع — قرار المالك بس330): جسران
  // بنمط ج5 القائم حرفاً — الاسم والتوقيع يحملان this وحده.
  Future<BoxStatementReport> boxStatementReport(int boxId) async => r_boxStatementReport(this, boxId);
  Future<WarehouseStatementReport> warehouseStatementReport(int warehouseId) async => r_warehouseStatementReport(this, warehouseId);

}

/// مرفوضات الاستيراد — تقرير مسمّى بالصف والسبب (عرف الاستيراد القائم).
/// خارج الصنف العملاق درس س43 (جسيمات صغيرة على السطح).
class ExchangeRatesImportException implements Exception {
  final List<ExchangeRateCsvReject> rejects;

  const ExchangeRatesImportException(this.rejects);

  @override
  String toString() =>
      'مرفوضات استيراد الأسعار: ${rejects.map((r) => r.reason).join('؛ ')}';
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

/// صورة عملة قائمة (05 §3.5/F-120/D-070).
class CurrencyRow {
  final int id;
  final String code;
  final String name;
  final int minorUnits;
  final bool isBase;

  const CurrencyRow({
    required this.id,
    required this.code,
    required this.name,
    required this.minorUnits,
    required this.isBase,
  });
}

/// صورة نسبة ضريبية معرّفة (الموجة 6 الدفعة 3/ب — D-305/D-306):
/// النسبة المخزنة ×100 (0..10000 — عين اصطلاح الخصم س-117/D-112).
class TaxRateRow {
  final int id;
  final String name;
  final int rate100;
  final bool isActive;

  const TaxRateRow({
    required this.id,
    required this.name,
    required this.rate100,
    required this.isActive,
  });
}

/// شريحة سعرية حية (س305 — الموجة 6 الدفعة 3/ج: D-308 — ود4 س312:
/// التقريب) — معرفها واسمها ونسبتها المخزنة ×100 من سعر الأساس وعلم
/// فعاليتها وتقريبها (الخطوة بوحدات الصغرى والاتجاه 0..3 — صفر بلا
/// تقريب) (لسان البطاقة والمحرك والمحرر — نمط TaxRateRow ذاته).
class PriceTierRow {
  final int id;
  final String name;
  final int rate100;
  final bool isActive;

  /// د4 (س312): خطوة التقريب بوحدات الصغرى — صفر بلا تقريب.
  final int roundStepMinor;

  /// د4 (س312): اتجاه التقريب — 0 بلا و1 أقرب و2 أعلى و3 أدنى.
  final int roundMode;

  const PriceTierRow({
    required this.id,
    required this.name,
    required this.rate100,
    required this.isActive,
    this.roundStepMinor = 0,
    this.roundMode = 0,
  });
}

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

// ═══ صفوف قوائم المستندات — دفعة (6-ج): صور عرض للتصفح لا للقرار،
// والتسميات من دوال المجال الجاهزة حصراً (لا صياغة مخزنة — D-089).

/// حقيقة تقديم فاتورة للاعتماد (س101) — أرقام وأسماء جاهزة للعرض لا
/// حسابات: من قدّم المسودة بأي دور ومتى، من حدث
/// «submitted_for_approval» الأخير.
class InvoiceSubmissionInfo {
  final int invoiceId;
  final int userId;
  final String userName;
  final String roleName;
  final int submittedAtMs;

  const InvoiceSubmissionInfo({
    required this.invoiceId,
    required this.userId,
    required this.userName,
    required this.roleName,
    required this.submittedAtMs,
  });
}

/// صف حامل رمز باركود مكرر (س-131، دفعة 10) — يحمل عرض الصنف الحامل
/// بصيغة «الاسم (الكود)» المعتمدة كما تحمله رسائل الأصناف.
class BarcodeHolderRow {
  final int barcodeId;
  final int itemId;
  final String sku;
  final String name;

  const BarcodeHolderRow({
    required this.barcodeId,
    required this.itemId,
    required this.sku,
    required this.name,
  });

  /// العرض المعتمد «الاسم (الكود)» — صياغة رسالة الرفض تري صاحبها.
  String get displayLabel => itemDisplayLabel(name, sku);
}

/// صف وصفة تجميعي للعرض — الدفعة 28 (F-034/F-212): المكوّن بمعرفه
/// ونوعه وكميته الوصفية وتكلفته الخدمية إن قُيمت.
class BundleRecipeRow {
  final int componentItemId;
  final int qtyBase;
  final int? costMinor;
  final String kind;
  final String sku;
  final String name;

  const BundleRecipeRow({
    required this.componentItemId,
    required this.qtyBase,
    required this.kind,
    required this.sku,
    required this.name,
    this.costMinor,
  });

  /// العرض المعتمد «الاسم (الكود)».
  String get displayLabel => itemDisplayLabel(name, sku);

  bool get isService => kind == 'service';
}

/// صف قائمة تسويات الصناديق للتصفح (س-17) — والسبب نصي إلزامي ظاهر.
/// س236 (د10): صف قائمة تسوية بنكية — لسان قائمة الصندوق البنكي —
/// وعدد بنوده المعلقة (ن-36 — ج: ما فسّره البنود لا يُقيد على 57).
class BankReconciliationListRow {
  final int id;
  final String number;
  final String dateText;
  final String boxName;
  final CashAdjustmentDirection direction;
  final int statementBalanceDocMinor;
  final int bookBalanceDocMinor;
  final int amountDocMinor;
  final int pendingItemsCount;
  final String reason;
  final String state;
  final String currencyCode;

  const BankReconciliationListRow({
    required this.id,
    required this.number,
    required this.dateText,
    required this.boxName,
    required this.direction,
    required this.statementBalanceDocMinor,
    required this.bookBalanceDocMinor,
    required this.amountDocMinor,
    this.pendingItemsCount = 0,
    required this.reason,
    required this.state,
    required this.currencyCode,
  });

  // س369: التسمية والحالة بلسانهما الثنائي عند الشل — doc_labels.dart.
}


/// ─── س104: صفوف القبض المعلق (دفتر الصفوف آخر الملف — درس س101) ───

/// معلومات تقديم سند معلق بهوية مقدمه — مرآة InvoiceSubmissionInfo
/// (س101) بكيان السند، من أحداث التقديم بالأحدث فوزاً.
class VoucherSubmissionInfo {
  final int voucherId;
  final int userId;
  final String userName;
  final String roleName;
  final int submittedAtMs;

  const VoucherSubmissionInfo({
    required this.voucherId,
    required this.userId,
    required this.userName,
    required this.roleName,
    required this.submittedAtMs,
  });
}

/// صف عهدة مندوب — تحصيلاته المعلقة (في الطريق) مجمعة بهوية مقدمها:
/// العدد والمجموع الأساسي، وطابعا أقدم تقديم وأحدثه (أعمار العهدة
/// س105)، ولسان العرض في بطاقة العهدة.
class HeldCollectionCustodyRow {
  /// معرف مقدم التحصيل — و-1 لمن لا حدث تقديم له (حالة فاسدة مستحيلة
  /// بالمسار المعتمد يجتمع أصحابها تحت «غير معروف» صادقاً لا صامتاً).
  final int userId;
  final String userName;
  final String roleName;
  final int count;
  final int totalBaseMinor;

  /// طابع أقدم تحصيلاته المعلقة (ميلي ثانية) — وnull لمن لا حدث
  /// تقديم له (مجموعة «غير معروف»)، فلغة الأعمار من التطبيق لا نصاً
  /// مخزناً (نمط القلب — عرف س104).
  final int? oldestSubmittedAtMs;

  /// طابع أحدث تحصيلاته المعلقة (ميلي ثانية) — مع الأقدم يرى المعتمد
  /// امتداد العهدة لا مجموعها وحده.
  final int? newestSubmittedAtMs;

  const HeldCollectionCustodyRow({
    required this.userId,
    required this.userName,
    required this.roleName,
    required this.count,
    required this.totalBaseMinor,
    this.oldestSubmittedAtMs,
    this.newestSubmittedAtMs,
  });
  // لسان العهدة يصوغه التطبيق بمهيّئه المعتمد (formatMinorAmount) —
  // التخزين يقرأ ولا يزخرف (نمط القلب).
}

/// مدخل عهدة واحد (س162 — بقية فكرة المندوب: شرائح الأعمار) — تحصيل
/// معلق واحد بهوية آخر مقدمه وطابعه، والتوزيع النقي بالتطبيق
/// (custodyAgeSliceDistribution بالمجال) فلا شرائح مخزنة ولا إعداد.
class HeldCustodyEntry {
  final int voucherId;
  final int amountBaseMinor;

  /// و-1 لمن لا حدث تقديم له (مجموعة «غير معروف» — نمط الصف المجمّع).
  final int userId;
  final String userName;

  /// وnull لمن لا حدث تقديم له فلا شريحة عمر له.
  final int? submittedAtMs;

  const HeldCustodyEntry({
    required this.voucherId,
    required this.amountBaseMinor,
    required this.userId,
    required this.userName,
    required this.submittedAtMs,
  });
}

/// حالة بوابة الاستعادة (تكليف 2026-11-13 §5/ق-ن1-أ) — يزرعها
/// applyRestore بمفتاح app_meta 'restore.gate' وتستهلكها بوابة الإقلاع:
/// دخول إلزامي بمدير نشط من النسخة المستعادة، 5 محاولات ثم قفل
/// بمخرج اختيار نسخة أخرى أو إعادة محاولة لاحقاً.
class RestoreGateState {
  final DateTime? at;
  final String source;
  final int attempts;
  final bool locked;

  /// د-3 (§25.7، س136): اسم ملف لقطة ما قبل الاستعادة التي أنشأتها
  /// applyRestore لهذه الاستعادة — عينها التي تثبتها نافذة التراجع
  /// وتستعيدها بمر المسار ذاته. الفارغ (بوابات الجيل القديم) = لا زر.
  final String? snapshot;

  const RestoreGateState({
    required this.at,
    required this.source,
    required this.attempts,
    required this.locked,
    this.snapshot,
  });
}

/// حقائق ملخص ما بعد الاستعادة (تكليف §6) — تشغيلية غير حساسة:
/// سطر واحد يكشف الاستعادة الخطأ فوراً بلا كشف مالي.
class RestoreSummaryFacts {
  final int usersCount;
  final int invoicesCount;
  final String? lastDocumentDateText;

  const RestoreSummaryFacts({
    required this.usersCount,
    required this.invoicesCount,
    required this.lastDocumentDateText,
  });
}
