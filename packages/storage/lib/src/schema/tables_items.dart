// نُقل حرفاً من database.dart بدفعة ب1 من خطة التقسيم D-223
// (وثيقة 17 §3 — تنفيذ 2026-12-07): نقل وتنظيم حصراً، لا سلوك
// جديد ولا تغيير مخطط ولا تغيير بالواجهة العامة. هذا الملف جزء
// مكتبة: كان جزء database.dart بدفعة ب1 ثم صار جزء مكتبة schema.dart
// الوحدة الحقيقية بدفعة ج1 من الطبقة ب (تنفيذ 2026-12-08:
// تُستورد وتُصدَّر فلا يرى مستورِد database.dart شيئاً) فلا يُستورد
// منفرداً كأي جزء، وترتيب الجداول هنا وبإخواته = الترتيب الأصلي
// حرفاً (شرط توليد المولَّد ذاته). المحتوى:
//   أصناف التخزين ووحدات التعبئة: الأصناف والوحدات والمجموعات وأسعار المستويات والتجميع والباركود
part of 'schema.dart';

/// جدول الأصناف — انعكاس مباشر لصف `item` في نموذج البيانات (05 §3.2)
/// بقرارات بطاقة الأصناف (D-073/D-074) والسيناريوهات (س-36..س-41):
///
/// - `id` التلقائي هو الهوية الدائمة — الدرس الموكول من ملاحظة م0 في هذا
///   الجدول نفسه: «إعادة بناء الجدول لإضافة id تُدرس عند أول تطوير
///   تشغيلي للأصناف في m1»، وهذه الدفعة هي أول تطوير تشغيلي، والفواتير
///   القادمة تحيل بالمعرف كما تحيل بطرفها (D-073).
/// - `sku` نص فريد **لا يعدل بعد الحفظ** (D-073 — الأساس روح D-062):
///   قيد UNIQUE هنا تفرد حرفي حصراً، والتفرد المطبَّع في المجال نفسه
///   حرفي (itemSkuKey) — بلا نزع أصفار ولا ترتيب رقمي (قرارات أطراف
///   خاصة لا تُسقط على كود متنوع).
/// - الأسعار بوحدات صغرى صحيحة حصراً (س7) — لا عمود عشري في الجدول كله،
///   والصفر مشروع «بلا سعر بعد» والسالب يمنعه المجال حصراً (س6).
/// - `category` اختياري ووُجد أساساً للرفع الجماعي للأسعار (F-165).
/// - `default_tax_id` قيمة صفرية محتملة (05) — بنية معطلة في م1.
/// - `base_unit_id` يحيل إلى جدول units — إلزامي من المجال (F-031).
/// - `kind` يقبل good/service/bundle ببنية 05، والواجهة في م1 تعرض
///   البضاعة والخدمة حصراً (التجميعي م2 — F-034).
class Items extends Table {
  // G-10 (v43 — الموجة الرابعة): مفتاح العملة الخارجي على مستوى الجدول
  // (عرف مكتبة درِفت الموثق بمشكلتها رقم 14 — الدالة customConstraint
  // العمودية لا تفهم REFERENCES فالحدود تعبر بقيود الجدول) — العملة
  // دائماً معرف حقيقي (الاصطلاح D-066: المعرّف 1 هو الأساسية) وجدولها
  // من جداول DDL الخام فلا يُعبر بreferences() (عرف ج1: لا مرجع عبر
  // references لغير جداول المخطط).
  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (price_currency_id) REFERENCES currencies (id)',
  ];

  IntColumn get id => integer().autoIncrement()();

  TextColumn get sku => text().unique()();

  TextColumn get name => text()();

  TextColumn get category => text().nullable()();

  /// good / service / bundle (05 §3.2)
  TextColumn get kind => text()();

  IntColumn get baseUnitId =>
      integer().named('base_unit_id').references(Units, #id)();

  IntColumn get purchasePriceMinor =>
      integer().named('purchase_price_minor')();

  IntColumn get salePriceMinor => integer().named('sale_price_minor')();

  IntColumn get priceCurrencyId => integer().named('price_currency_id')();

  /// قيمة صفرية — ضريبة افتراضية غير معرفة (05)
  IntColumn get defaultTaxId => integer().nullable().named('default_tax_id')();

  /// صورة الصنف — دفعة (10) بترحيلة v12 (س-123/D-120/D-125): مساران
  /// نسبيان لمجلد القاعدة («صور بجوار ملف القاعدة لا مدموغة فيه»)،
  /// الأصل 512 والمشتق المصغر 128 — null يعني الصنف بلا صورة والحالة
  /// طبيعية تُعرض بالنائب البصري (س-125/D-122).
  TextColumn get imageFile => text().nullable().named('image_file')();

  /// المشتق المصغر لسطور الفواتير حصراً (س-126) — لا الأصل.
  TextColumn get imageThumb => text().nullable().named('image_thumb')();

  /// مجموعة تعبئة الصنف — F-032/D-026 (الدفعة 27): null يعني صنفاً
  /// بلا مجموعة تعبئة فلا مستويات ولا اشتقاق.
  IntColumn get unitGroupId =>
      integer().nullable().named('unit_group_id')
          .references(UnitGroups, #id)();

  /// مربع «آلي» — F-208 (اللفظ النهائي س84/D-187): افتراضه مفعل،
  /// مفعّلاً الوحدة الصغرى للكتابة والمستويات للقراءة تُشتق، وتعطيله
  /// يتاح كل الخانات، وإعادة تفعيله تستبدل المستويات بالاشتقاق.
  BoolColumn get priceAuto =>
      boolean().named('price_auto').withDefault(const Constant(true))();

  /// الحد الأدنى المحدد للصنف — د6 (س175) المتابعات اليومية
  /// (س74/D-184 بلفظ المالك «الأصناف التي انخفضت عن الحد الأدنى
  /// المحدد»): null يعني بلا حد أدنى فلا متابعة، والحد بوحدة
  /// الأساسية على السلع حصراً (الخدمات بلا مخزون أصلاً).
  IntColumn get minQty => integer().nullable().named('min_qty')();

  /// D-286 (س272 — الإضافة الفورية): الصنف أُنشئ عاجلاً من مستند
  /// (فاتورة/طلب/عرض) ببطاقته الكاملة — «المستخدم كسول وقد لا يعود»
  /// بلفظ المالك، فيُوسم للمتابعة حتى يُفتح ويُحفظ فيسقط الوسم.
  /// البطاقة المنشأة من شاشتها الأصيلة لا تُوسم أبداً (صفر حرفاً).
  BoolColumn get quickCreated =>
      boolean().named('quick_created').withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().named('is_active')();

  /// اصطلاح «كل جدول» (D-055) — uuid إلزامي عند كل إدراج.
  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  /// حذف منطقي فقط للسجلات غير المرحّلة (05 §2) — المالية بعد الترحيل لا تُمسّ.
  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// جدول الوحدات — انعكاس مباشر لصف `unit` في نموذج البيانات (05 §3.2)
/// مبسطاً لاحتياج م1 (D-075):
///
/// - `name` فريد حرفياً (D-074 — تمديد منع تكرار الأسماء للوحدات) و
///   إضافة حصراً في م1: لا تعديل ولا حذف ولا تعطيل — الصنف يحيل بمعرفها
///   ووحدة بلا صنف هي بضاعة مستقبل لا حاجة لمساره الآن.
/// - `is_base` بنية جاهزة لم2 (05: «الوحدة الأساسية عاملها 1») — قيمتها
///   ثابتة true في م1 لأن كل وحدة يُدخلها المستخدم مرشحة لأن تكون وحدة
///   أساسية لصنف ما؛ مجموعات التعبئة والتحويل م2 (F-032).
class Units extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().unique()();

  /// بنية لم2 — ثابتة true في م1 (D-075).
  BoolColumn get isBase =>
      boolean().named('is_base').withDefault(const Constant(true))();

  /// اصطلاح «كل جدول» (D-055).
  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// مجموعة تعبئة — F-032/D-026 (الدفعة 27): قوالب مقترحة غير حصرية
/// (قطعة/علبة/كرتونة) ويضيف المستخدم ما يشابه ومستوياته الأعلى.
/// الاسم فريد حرفياً (D-074، قيد UNIQUE حرس ثانوي) — إضافة وتسمية
/// حصراً: لا حذف ولا تعطيل فالصنف قد يحيل بها (نمط المراجع 03 §6-3).
class UnitGroups extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().unique()();

  /// اصطلاح «كل جدول» (D-055).
  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// مستوى مجموعة تعبئة — عامل تحويل صحيح ثابت نحو الوحدة الأساسية
/// (≥2: الأساسية عاملها 1 بذاتها ولا تُخزن مستوى — 05). تفرد الاسم
/// داخل المجموعة قيدُ UNIQUE داخل DDL الجدول ذاته (uniqueKeys — درس
/// آمنة التكرار: فهرس @TableIndex مستقل تبنيه createAll بلا IF NOT
/// EXISTS فينكسر مع نداءات createAll المتعددة عبر خطوات الترقية،
/// والقيد داخل الجدول يولد مرة واحدة معه)، والعامل يتجمد بعد
/// الحركات (F-033) بحراسة المسار `updateUnitGroupLevel` لا بقاعدة
/// — القاعدة لا تعرف الحركات، والمسار الوحيد حينها وحدة جديدة.
class UnitGroupLevels extends Table {
  @override
  List<Set<Column>> get uniqueKeys => [
        {groupId, name},
      ];

  IntColumn get id => integer().autoIncrement()();

  IntColumn get groupId =>
      integer().named('group_id').references(UnitGroups, #id)();

  TextColumn get name => text()();

  IntColumn get factor => integer()();

  /// اصطلاح «كل جدول» (D-055).
  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// سعر مستوى تعبئة لصنف — «خانة مستقلة لكل مستوى» (F-208/D-187):
/// الآلي يكتب الاشتقاق عند كل حفظ واليدوي يحفظ ما كتبه المالك،
/// ولقطة السعر في سطر المستند كما هي بلا مساس (D-187). وتفرد
/// (الصنف، المستوى) قيدُ UNIQUE داخل DDL الجدول ذاته (uniqueKeys —
/// درس آمنة التكرار أعلاه).
class ItemLevelPrices extends Table {
  @override
  List<Set<Column>> get uniqueKeys => [
        {itemId, levelId},
      ];

  IntColumn get id => integer().autoIncrement()();

  IntColumn get itemId =>
      integer().named('item_id').references(Items, #id)();

  IntColumn get levelId =>
      integer().named('level_id')
          .references(UnitGroupLevels, #id)();

  IntColumn get salePriceMinor => integer().named('sale_price_minor')();

  IntColumn get purchasePriceMinor =>
      integer().named('purchase_price_minor')();

  /// اصطلاح «كل جدول» (D-055).
  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// وصفة التجميعي — `bundle_component` (05 §3.2/الدفعة 28/F-034/F-212):
/// مكونات الصنف التجميعي بكمياتها الوصفية بالوحدة الأساسية لكل وحدة
/// تجميعية واحدة، وتكلفة المكوّن الخدمي اختيارياً (للخدمة بالخيارين
/// F-212: فارغة = بند بيعي ضمن السعر، بقيمة = تدخل مجموع كلف الوصفة؛
/// للبضاعة null حصراً فكلفة البضاعة من مخزونها الحاكم لا من الخانة).
/// تفرد (التجميعي، المكوّن) قيدُ UNIQUE داخل DDL الجدول ذاته
/// (uniqueKeys — درس آمنة التكرار الموثق س86: فهرس @TableIndex
/// المستقل يكسر نداءات createAll المتعددة عبر خطوات الترقية).
class BundleComponents extends Table {
  @override
  List<Set<Column>> get uniqueKeys => [
        {bundleItemId, componentItemId},
      ];

  IntColumn get id => integer().autoIncrement()();

  IntColumn get bundleItemId =>
      integer().named('bundle_item_id').references(Items, #id)();

  IntColumn get componentItemId =>
      integer().named('component_item_id')
          .references(Items, #id)();

  IntColumn get qtyBase => integer().named('qty_base')();

  /// تكلفة المكوّن الخدمي — null للبضاعة واختيارية للخدمة (F-212).
  IntColumn get costMinor => integer().nullable().named('cost_minor')();

  /// اصطلاح «كل جدول» (D-055).
  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// بنية الباركود — 05: `item_barcode` جاهزة من اليوم الأول (F-035،
/// «بنية الباركود جدول جاهز من اليوم الأول، القراءة الفعلية مؤجلة للمرحلة
/// 5») — لا شاشة قراءة ولا مسار مستخدم في م1، والحقلان `unit_id`
/// (وحدة قراءة الباركود عند التعبئة) قيمة صفرية حتى م2.
class ItemBarcodes extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get itemId =>
      integer().named('item_id').references(Items, #id)();

  TextColumn get barcode => text().unique()();

  /// وحدة القراءة (تعبئة م2) — null في م1 (بنية جاهزة لا مسار استخدام).
  IntColumn get unitId => integer().nullable().named('unit_id')();

  /// اصطلاح «كل جدول» (D-055).
  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

