// مكتبة DDL جداول المستندات — جزء من مكتبة migrations/ddl.dart
// (دفعة ج2 من الطبقة ب — وثيقة 17 §2-2/§3-ب — تنفيذ 2026-12-08):
// نقل وتنظيم حصراً، لا سلوك جديد ولا تغيير مخطط ولا تغيير
// بالواجهة العامة. كانت خلطة خاصة جزءاً من مكتبة database.dart
// منذ ب2، واليوم جزء من مكتبة ddl.dart الحقيقية المستوردة من
// database.dart حصراً (بلا تصدير — فكل مستورِد لdatabase.dart
// لا يرى شيئاً). دوال هذه المكتبة علوية عامة بمكتبتها بمعامل
// واحد db (DatabaseConnectionUser) — أضيق نقطة وصول تقدم
// customStatement اعتمادها الوحيد.
part of 'ddl.dart';

/// دوال إنشاء جداول المستندات التجارية والنظام بالDDL الخام
/// (IF NOT EXISTS آمنة التكرار أي مسار وصول) — منقولة حرفاً
/// من جسد DiqqahDatabase بدفعة ب2 ثم بموضعها هذا بدفعة ج2:
/// الجسد ذاته حرفاً، والفرق الوحيد معامل db الصريح وdb. على
/// customStatement.
Future<void> createInvoiceTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "currencies" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"code" TEXT NOT NULL UNIQUE, '
        '"name" TEXT NOT NULL, '
        '"minor_units" INTEGER NOT NULL, '
        '"is_base" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "warehouses" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL UNIQUE, '
        '"is_active" INTEGER NOT NULL DEFAULT 1, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "cash_boxes" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL UNIQUE, '
        '"currency_id" INTEGER NOT NULL REFERENCES currencies(id), '
        '"account_id" INTEGER NOT NULL REFERENCES accounts(id), '
        // س236 (د10): النوع الجارٍ وبيتا البنك — النقدي افتراضاً
        // فالقائمة القديمة كلها نقدي بلا مساس.
        '"kind" TEXT NOT NULL DEFAULT \'cash\', '
        '"bank_name" TEXT NULL, '
        '"account_number" TEXT NULL, '
        '"opening_balance_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "invoices" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"kind" TEXT NOT NULL, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"party_id" INTEGER NULL REFERENCES parties(id), '
        '"cash_box_id" INTEGER NULL REFERENCES cash_boxes(id), '
        '"warehouse_id" INTEGER NULL REFERENCES warehouses(id), '
        '"invoice_date" TEXT NOT NULL, '
        '"due_date" TEXT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        '"fx_rate" INTEGER NOT NULL, '
        '"discount_rate" INTEGER NOT NULL DEFAULT 0, '
        // v42 (س275/D-298): خصم الفاتورة مبلغاً — NULL للنسبة القائمة.
        '"discount_fixed_doc_minor" INTEGER NULL, '
        '"subtotal_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"discount_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        // v44 (الموجة 6 الدفعة 3/ب — D-314): ضريبة المستند بجملته —
        // الإجمالي المستحق (total) يشملها ومجموع الأسطر الصافي لا يشملها.
        '"tax_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"tax_base_minor" INTEGER NOT NULL DEFAULT 0, '
        // v45 (الموجة 6 الدفعة 3/ج — D-308): شريحة التسعير المختارة
        // بترويسة الفاتورة — سجلّ أيُّ شريحة سعّرت المستند (بلا أي
        // أثر حسابي: أسطر الفاتورة أسعارها لقطاتها).
        '"price_tier_id" INTEGER NULL, '
        '"total_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"total_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"original_invoice_id" INTEGER NULL REFERENCES invoices(id), '
        // v27 (س121): مرجع الأمر المولّدة منه — طبقة الطلبات التشغيلية
        // فوق الفاتورة (07 §3.2) بلا مساس بالقلب المحاسبي.
        '"order_id" INTEGER NULL REFERENCES orders(id), '
        '"narration" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // س237 (المرحلة ج): أعمدة السطر الحر وملاحظته.
    'CREATE TABLE IF NOT EXISTS "invoice_lines" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"invoice_id" INTEGER NOT NULL REFERENCES invoices(id), '
        '"item_id" INTEGER NOT NULL, '
        '"unit_id" INTEGER NOT NULL, '
        '"factor_at_entry" INTEGER NOT NULL DEFAULT 1, '
        // v21 (الدفعة 30/س-10/D-031): لقطة الوحدة — معرف مستوى التعبئة،
        // NULL للإدخال بالوحدة الأساسية (كل القائم قبل الدفعة).
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty" INTEGER NOT NULL, '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_price_minor" INTEGER NOT NULL DEFAULT 0, '
        '"discount_minor" INTEGER NOT NULL DEFAULT 0, '
        '"tax_rate" INTEGER NOT NULL DEFAULT 0, '
        '"is_free" INTEGER NOT NULL DEFAULT 0, '
        '"description" TEXT NULL, '
        '"note" TEXT NULL, '
        '"line_total_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"line_total_base_minor" INTEGER NOT NULL DEFAULT 0, '
        // v44 (الموجة 6 الدفعة 3/ب — D-307): مبلغا ضريبة السطر لقطةً
        // — الأساس الخاضع صافي السطر والنسبة ×100 محرك المجال.
        '"tax_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"tax_base_minor" INTEGER NOT NULL DEFAULT 0, '
        // v13 (دفعة 12/D-131/D-132): علم التسليم والمورد المسؤول —
        // علم عمل لا محاسبة، والافتراضي غير مستلم بلفظ المالك.
        '"delivered" INTEGER NOT NULL DEFAULT 0, '
        '"supplier_party_id" INTEGER NULL REFERENCES parties(id), '
        // v14 (دفعة 15/D-151): خانة «ملاحظة التسليم» القصيرة على السطر
        // غير المستلم — علم عمل لا محاسبة، والافتراضي بلا ملاحظة.
        '"delivery_note" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "stock_moves" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"from_warehouse_id" INTEGER NULL REFERENCES warehouses(id), '
        '"to_warehouse_id" INTEGER NULL REFERENCES warehouses(id), '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"state" TEXT NOT NULL DEFAULT \'posted\', '
        '"ref_doc_type" TEXT NOT NULL, '
        '"ref_doc_id" INTEGER NOT NULL, '
        // v19 (الدفعة 28/F-034): علم «جاهز/فُكِّك» — NULL للحركات
        // العادية و«ready» لخروج التجميعي الجاهز و«broken» لحركات
        // مكونات الفكك، بقيم إنجليزية مخزنة والعرض ترجمتها الواجهة.
        '"move_detail" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "stock_balances" ('
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"qty_base" INTEGER NOT NULL DEFAULT 0, '
        '"total_value_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'PRIMARY KEY ("item_id", "warehouse_id"))',
    'CREATE TABLE IF NOT EXISTS "cash_movements" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"cash_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
        '"kind" TEXT NOT NULL, '
        '"amount_minor" INTEGER NOT NULL, '
        '"amount_base_minor" INTEGER NOT NULL, '
        '"fx_rate" INTEGER NOT NULL, '
        '"ref_doc_type" TEXT NOT NULL, '
        '"ref_doc_id" INTEGER NOT NULL, '
        '"user_id" INTEGER NULL REFERENCES app_users(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// جدول الدفعة 34 — أسعار الصرف التاريخية (F-121، D-194): سجل واحد
/// لكل (العملة، اليوم) بالتفرّد داخل DDL الجدول ذاته (درس س86:
/// القيد يولد مع جدوله مرة واحدة آمناً أي مسار وصول)، ومُشغّلات
/// تجميد نمط F-140 — «لا تعديل لسعر محفوظ أبداً» — بلا حاجز فترة
/// (الأسعار مرجع عملة لا مستند قيدي، ولا بذر بخطوة v9 إلزاماً —
/// درس v16 لا يُستدعى إلا لحاجزٍ جديد). والسعر عدد صحيح مكبَّر
/// باصطلاح fxRateScale الموحد (invoice.dart).
Future<void> createExchangeRateTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    // س107: إعادة تعريف موثقة — DROP قبل CREATE لتحديث الرموز DQ.
    'DROP TRIGGER IF EXISTS trg_exchange_rate_frozen_update',
    'DROP TRIGGER IF EXISTS trg_exchange_rate_frozen_delete',
    'CREATE TABLE IF NOT EXISTS "exchange_rate" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"currency_id" INTEGER NOT NULL REFERENCES currencies(id), '
        '"date" TEXT NOT NULL, '
        '"rate_to_base" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'UNIQUE("currency_id", "date"))',
    'CREATE TRIGGER trg_exchange_rate_frozen_update '
        'BEFORE UPDATE ON exchange_rate FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'سعر الصرف المحفوظ لا يُعدل أبداً (DQ-0509)'); "
        'END',
    'CREATE TRIGGER trg_exchange_rate_frozen_delete '
        'BEFORE DELETE ON exchange_rate FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'سعر الصرف المحفوظ لا يُحذف أبداً (DQ-0510)'); "
        'END',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// س107 (أساس الأخطاء — قرار المالك الخامس): جدول سجل الأخطاء —
/// مرساة شاشة التشخيص. جدول نظام تشخيصي لا سجل أعمال: معفى من
/// اصطلاح «كل جدول» بعرف app_meta الموثق (D-055) — لا مزامنة ولا
/// حذف منطقي ولا uuid؛ append-only بحت (لا تعديل ولا حذف — عرف
/// الأحداث المصيرة 07 §2.3) والرمز DQ-xxxx هو عقد التفسير (سلطة
/// الترقيم بالمجال: error_codes.dart).
/// آمن التكرار بـIF NOT EXISTS بنمط v15..v23، وبلا حاجز فترة:
/// سجل تشخيص لا مستند قيدي — درس v16 لا يُستدعى إلا لحاجزٍ جديد.
Future<void> createErrorLogTable(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "error_log" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"code" TEXT NOT NULL, '
        '"message" TEXT NOT NULL, '
        '"context" TEXT NULL, '
        '"created_at" INTEGER NOT NULL)',
    'CREATE INDEX IF NOT EXISTS ix_error_log_created '
        'ON error_log (created_at DESC)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// جداول طلبات البيع والشراء (س121 — 07 §3.2/D-026 بأمر المالك
/// «أريد تفعيل طلبات البيع والشراء»): طبقة تشغيلية فوق الفاتورة
/// «دون أي تغيير في القلب المحاسبي» نصاً — فالأمر لا يُقيد ولا يحرك
/// مخزوناً ولا صندوقاً أبداً (ما يُقيد الفاتورة وحدها)، وهو وثيقة
/// التزام تُحوَّل لفاتورة تحمل مرجعها (invoices.order_id). جدولان
/// خالصان بنمط دفعة الفواتير (آمنة التكرار بـIF NOT EXISTS) وباصطلاح
/// «كل جدول» (D-055) وسلسلة «أمر ← تسليم/استلام ← فاتورة» بقرار n.
Future<void> createOrderTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "orders" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"direction" TEXT NOT NULL, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"party_id" INTEGER NULL REFERENCES parties(id), '
        '"warehouse_id" INTEGER NULL REFERENCES warehouses(id), '
        '"order_date" TEXT NOT NULL, '
        '"expected_date" TEXT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        // س421 (ب — ترحيلة v56): لقطة الصرف — عين الفاتورة F-122/D-082
        // لكن NULL خالص (لا NOT NULL كالفاتورة: الإدراج الجديد يكتبها
        // دائماً — الأساسية 1,000,000 والأجنبية يدوياً — والقديم المفترض
        // بالترقية لا لقطة له فلا تُدّعى).
        '"fx_rate" INTEGER NULL, '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"narration" TEXT NULL, '
        '"quotation_id" INTEGER NULL REFERENCES quotations(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // فهرسا القائمة بالأحدث والذمم — والقائمة تُقرأ بالاتجاه والحالة
    'CREATE INDEX IF NOT EXISTS ix_orders_recent '
        'ON orders (is_deleted, direction, state, id DESC)',
    'CREATE INDEX IF NOT EXISTS ix_orders_party ON orders (party_id)',
    'CREATE TABLE IF NOT EXISTS "order_lines" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"order_id" INTEGER NOT NULL REFERENCES orders(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        // لقطة الوحدة ثلاثية الأركان بنمط v21 الموحد — الغائب إدخال
        // بالوحدة الأساسية كما اعتاد
        '"unit_id" INTEGER NOT NULL REFERENCES units(id), '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"factor_at_entry" INTEGER NOT NULL DEFAULT 1, '
        '"qty" INTEGER NOT NULL, '
        '"qty_base" INTEGER NOT NULL, '
        // السعر المرجعي وقت الأمر — تسعير معلوم لا سعر إلزام
        '"unit_price_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE INDEX IF NOT EXISTS ix_order_lines_order '
        'ON order_lines (order_id)',
    'CREATE INDEX IF NOT EXISTS ix_order_lines_item '
        'ON order_lines (item_id)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// س246 — جدولا عروض الأسعار وأسطرها (docs/21 §4/1 — بنية أسلافها
/// الطلبات): العرض وعد لا التزام فلا أعمدة قيد ولا مخزون، والصلاحية
/// لقطة تاريخ انتهاء محسوبة من مدخل الأيام (D-264)، والمجموع بعملة
/// العرض، والتمييز بين الجهتين بعمود الاتجاه (D-263). آمنة التكرار
/// بIF NOT EXISTS (بنمط س107 — إعادة تعريف موثقة DROP قبل CREATE
/// للمحفزات أدناه).
Future<void> createQuotationTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "quotations" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"direction" TEXT NOT NULL, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"party_id" INTEGER NULL REFERENCES parties(id), '
        '"quote_date" TEXT NOT NULL, '
        '"valid_until" TEXT NOT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        // س421 (ب — ترحيلة v56): لقطة الصرف — عين الأوامر حرفاً: NULL
        // خالص (الإدراج يكتبها دائماً والقديم المفترض لا لقطة له).
        '"fx_rate" INTEGER NULL, '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"total_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"narration" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // فهرسا القائمة بالأحدث والطرف — القائمة تُقرأ بالاتجاه والحالة.
    'CREATE INDEX IF NOT EXISTS ix_quotations_recent '
        'ON quotations (is_deleted, direction, state, id DESC)',
    'CREATE INDEX IF NOT EXISTS ix_quotations_party ON quotations (party_id)',
    'CREATE TABLE IF NOT EXISTS "quotation_lines" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"quotation_id" INTEGER NOT NULL REFERENCES quotations(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        // لقطة الوحدة ثلاثية الأركان بنمط v21 الموحد — ببنية أسطر
        // الطلبات ذاتها (docs/21 §4/1).
        '"unit_id" INTEGER NOT NULL REFERENCES units(id), '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"factor_at_entry" INTEGER NOT NULL DEFAULT 1, '
        '"qty" INTEGER NOT NULL, '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_price_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE INDEX IF NOT EXISTS ix_quotation_lines_quotation '
        'ON quotation_lines (quotation_id)',
    'CREATE INDEX IF NOT EXISTS ix_quotation_lines_item '
        'ON quotation_lines (item_id)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// جداول الدفعة 29 — مستند التجميع (F-211، س88): رأس تجميع مرحّل فوراً
/// (بلا مسودة — نمط س-18: الرفض قبل الكتابة حصراً) بكمية الناتج
/// وقيمتها الإجمالية (مجموع كلف المكونات المسحوبة حصراً — F-211)،
/// وأسطر مكوناته بلقطة الكلفة المخزنية، ومُشغّلات تجميد المرحّل نمط
/// F-140 (لا تعديل ولا حذف — لقطة تاريخية والعكس بمستند عكسي إن حاج
/// المالك إليه مستقبلاً). وبلا حاجز فترة: التجميع بلا قيد محاسبي
/// فأرصدته حالية لا تاريخية — عين قرار التحويل الموثق D-185 (س78).
Future<void> createAssemblyTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "assemblies" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"assembly_date" TEXT NOT NULL, '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"bundle_item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        // س115: لقطة الناتج بالتعبئة (نمط v25/v21) — والغائب إدخال
        // بالأساسية، والوصفة بالأساسية نص F-211 ثابت.
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty_doc" INTEGER NULL, '
        '"factor_at_entry" INTEGER NULL, '
        '"total_value_minor" INTEGER NOT NULL DEFAULT 0, '
        '"state" TEXT NOT NULL DEFAULT \'posted\', '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "assembly_lines" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"assembly_id" INTEGER NOT NULL REFERENCES assemblies(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // الحاجز — تجميد المرحّل (نمط trg_stock_transfers_frozen/F-140):
    // لا تعديل ولا حذف أبداً — التجميع حدث تاريخي، وعلاج أي خطأ
    // بمستند عكسي لا بالمساس بالتاريخ.
    // س107: إعادة تعريف موثقة — DROP قبل CREATE لتحديث الرموز DQ.
    'DROP TRIGGER IF EXISTS trg_assemblies_frozen_update',
    'DROP TRIGGER IF EXISTS trg_assemblies_frozen_delete',
    'DROP TRIGGER IF EXISTS trg_assembly_lines_frozen_update',
    'DROP TRIGGER IF EXISTS trg_assembly_lines_frozen_delete',
    'CREATE TRIGGER trg_assemblies_frozen_update '
        'BEFORE UPDATE ON assemblies FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'مستند التجميع لقطة تاريخية — لا تعديل "
        "(DQ-0505)'); "
        'END',
    'CREATE TRIGGER trg_assemblies_frozen_delete '
        'BEFORE DELETE ON assemblies FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'مستند التجميع لا يُحذف — لقطة تاريخية "
        'والعلاج بمستند عكسي حصراً (DQ-0506)\'); '
        'END',
    'CREATE TRIGGER trg_assembly_lines_frozen_update '
        'BEFORE UPDATE ON assembly_lines FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'سطر التجميع لقطة تاريخية — لا تعديل (DQ-0507)'); "
        'END',
    'CREATE TRIGGER trg_assembly_lines_frozen_delete '
        'BEFORE DELETE ON assembly_lines FOR EACH ROW '
        'BEGIN '
        "SELECT RAISE(ABORT, 'سطر التجميع لا يُحذف — لقطة تاريخية (DQ-0508)'); "
        'END',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// س405 (ب-4 — قوالب السندات): جدول القوالب الصغير — سند نصف جاهز
/// محفوظ باسمه يتكرر عبر الزمن (س392): بابه الأربعة برمز إنجليزي صغير،
/// والصندوق لكل باب (مصدر التحويل)، والجهة للقبض والدفع، والحساب
/// المباشر للصرف، وصندوق الاستقبال للتحويل — والمبلغ خاوٍ NULL
/// افتراضاً (خيار الحفظ الصريح [قرر] — فالخلو لا الصفر علامة عدم
/// التخزين) — والحذف ناعم بعرف المستودع — وonCreate يزرعه من هنا
/// وترحيلة v52 تزرعه للقديم بالمنظومة ذاتها (CREATE IF NOT EXISTS
/// آمنة التكرار أي مسار وصول).
/// س441 (بأمر المالك — «الموافقة الأربعة»/بند الدولرة الثاني): سجل
/// إعادة تقييم العملات — صفٌّ لكل عملة أجنبية بكل تقييم: تاريخه
/// ولقطته وقیده المرتبط — فالتاريخ يعاد زيارته والفرق لا يتكرر
/// (الموضع الأصلي والدفتري يحسمان كلَّ تقييم تالٍ). آمن التكرار
/// بIF NOT EXISTS بنمط v15..v23.
Future<void> createFxRevaluationTable(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "fx_revaluations" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"currency_id" INTEGER NOT NULL REFERENCES currencies(id), '
        '"reval_date" TEXT NOT NULL, '
        '"rate_to_base" INTEGER NOT NULL, '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

Future<void> createVoucherTemplateTable(DatabaseConnectionUser db) async {
  await db.customStatement(
      'CREATE TABLE IF NOT EXISTS "voucher_templates" ('
      '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
      '"door" TEXT NOT NULL, '
      '"name" TEXT NOT NULL, '
      '"cash_box_id" INTEGER NULL REFERENCES cash_boxes(id), '
      '"party_id" INTEGER NULL REFERENCES parties(id), '
      '"direct_account_id" INTEGER NULL REFERENCES accounts(id), '
      '"dest_box_id" INTEGER NULL REFERENCES cash_boxes(id), '
      '"narration" TEXT NULL, '
      '"amount_doc_minor" INTEGER NULL, '
      '"uuid" TEXT NOT NULL, '
      '"created_at" INTEGER NOT NULL DEFAULT 0, '
      '"updated_at" INTEGER NOT NULL DEFAULT 0, '
      '"is_deleted" INTEGER NOT NULL DEFAULT 0)');
}

/// جداول دفعة السندات (05 §4.2 + س-16/س-17): السند وصفوف مطابقته
/// (تشغيلية جزء لا يتجزأ من السند — م-21/D-042) ومستندا التحويل
/// والتسوية برقمهما المستقل (D-083 معروض). الأعمدة التنفيذية:
/// `applied_doc_minor` على المطابقة بعملة الفاتورة (D-084 معروض)
/// و`number`/`state`/`move_id` على المستندات الأربعة بنمط الفواتير.
Future<void> createVoucherTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "vouchers" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"kind" TEXT NOT NULL, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"party_id" INTEGER NULL REFERENCES parties(id), '
        '"direct_account_id" INTEGER NULL REFERENCES accounts(id), '
        '"cash_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
        '"voucher_date" TEXT NOT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        '"fx_rate" INTEGER NOT NULL, '
        '"amount_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"amount_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"narration" TEXT NULL, '
        '"chain_uuid" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "voucher_allocations" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"voucher_id" INTEGER NOT NULL REFERENCES vouchers(id), '
        '"invoice_id" INTEGER NOT NULL REFERENCES invoices(id), '
        '"applied_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"applied_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "box_transfers" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"from_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
        '"to_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
        '"transfer_date" TEXT NOT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        '"fx_rate" INTEGER NOT NULL, '
        '"amount_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"amount_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"to_amount_doc_minor" INTEGER NULL, '
        '"to_fx_rate" INTEGER NULL, '
        '"to_amount_base_minor" INTEGER NULL, '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"narration" TEXT NULL, '
        '"chain_uuid" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "cash_adjustments" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"cash_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
        '"adjustment_date" TEXT NOT NULL, '
        '"direction" TEXT NOT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        '"fx_rate" INTEGER NOT NULL, '
        '"amount_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"amount_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"reason" TEXT NOT NULL DEFAULT \'\', '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // س236 (د10 — التسوية البنكية بنمط تسوية الصندوق حرفاً): برصيدي
    // الكشف والدفتري اللقطة والاتجاه والمبلغ محسوبين من الفرق.
    'CREATE TABLE IF NOT EXISTS "bank_reconciliations" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"cash_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
        '"reconciliation_date" TEXT NOT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        '"fx_rate" INTEGER NOT NULL, '
        '"statement_balance_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"book_balance_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"direction" TEXT NOT NULL, '
        '"amount_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"amount_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"reason" TEXT NOT NULL DEFAULT \'\', '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // ن-36 (س324 — ج): بنود التسوية المعلقة — ما دفترناه ولم يظهر
    // بالكشف بعد (إيداع في الطريق/شيك لم يُصرف) فما فسّرته البنود لا
    // يُقيد على 57 — بلا مُشغّلات ولا حواجز (ملحق مستند عرض لا يمس
    // رصيداً بنفسه).
    'CREATE TABLE IF NOT EXISTS "bank_recon_pending_items" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"bank_recon_id" INTEGER NOT NULL REFERENCES bank_reconciliations(id), '
        '"kind" TEXT NOT NULL, '
        '"label" TEXT NOT NULL, '
        '"amount_doc_minor" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

  /// إنشاء جدول التسويات البنكية (عند الإنشاء والترقية معاً — آمن
  /// التكرار بIF NOT EXISTS).
  Future<void> createBankReconciliationTableTx(DatabaseConnectionUser db) async {
    await db.customStatement(
      'CREATE TABLE IF NOT EXISTS "bank_reconciliations" ('
      '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
      '"number" TEXT NOT NULL DEFAULT \'\', '
      '"cash_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
      '"reconciliation_date" TEXT NOT NULL, '
      '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
      '"fx_rate" INTEGER NOT NULL, '
      '"statement_balance_doc_minor" INTEGER NOT NULL DEFAULT 0, '
      '"book_balance_doc_minor" INTEGER NOT NULL DEFAULT 0, '
      '"direction" TEXT NOT NULL, '
      '"amount_doc_minor" INTEGER NOT NULL DEFAULT 0, '
      '"amount_base_minor" INTEGER NOT NULL DEFAULT 0, '
      '"reason" TEXT NOT NULL DEFAULT \'\', '
      '"state" TEXT NOT NULL DEFAULT \'draft\', '
      '"move_id" INTEGER NULL REFERENCES moves(id), '
      '"uuid" TEXT NOT NULL, '
      '"created_at" INTEGER NOT NULL DEFAULT 0, '
      '"updated_at" INTEGER NOT NULL DEFAULT 0, '
      '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    );
    // ن-36 (س324 — ج): بنود التسوية المعلقة مع جدول تسوياته (الإنشاء
    // والترقية معاً — آمن التكرار بIF NOT EXISTS).
    await createBankReconPendingItemsTableTx(db);
  }

  /// ن-36 (س324 — ج): جدول بنود التسوية المعلقة (إيداع في الطريق /
  /// شيك معلق) — ملحق مستند العرض للتسوية البنكية: ما فسّرته البنود
  /// من الفرق لا يُقيد على 57 (ترحيلة v48).
  Future<void> createBankReconPendingItemsTableTx(
      DatabaseConnectionUser db) async {
    await db.customStatement(
      'CREATE TABLE IF NOT EXISTS "bank_recon_pending_items" ('
      '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
      '"bank_recon_id" INTEGER NOT NULL REFERENCES bank_reconciliations(id), '
      '"kind" TEXT NOT NULL, '
      '"label" TEXT NOT NULL, '
      '"amount_doc_minor" INTEGER NOT NULL, '
      '"uuid" TEXT NOT NULL, '
      '"created_at" INTEGER NOT NULL DEFAULT 0, '
      '"updated_at" INTEGER NOT NULL DEFAULT 0, '
      '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    );
  }

/// جدول نسب الضريبة (الموجة 6 الدفعة 3/ب — D-304..D-307/D-314 بجولات
/// المالك س279/س281): الطبقة المبنية بتفاصيلها بعد أن كانت بنية معطلة
/// بقيم صفرية (09 §6/D-028) — جدول مرجعي خالص بنمط v15+ (آمن التكرار
/// بـIF NOT EXISTS) واصطلاح «كل جدول» (D-055)، النسبة مخزنة ×100
/// (0..10000 — س-117/D-112 عين اصطلاح الخصم) — **وبلا بذر ولا
/// افتراضات مسبقة حرفاً (D-306 بكلمته)**: الجدول يولد فارغاً فالضريبة
/// الغائبة صفر كما كان القائم الأوسع، حتى يعرّف المالك نسبه بالإعدادات
/// ويختار افتراض المنشأة (D-305) — وبلا حاجز فترة (مرجع ضريبة لا
/// مستند قيدي — عين عرف v23 لأسعار الصرف) وبلا مفتاح أجنبي على
/// items.default_tax_id (العمود قائم من م1 قيمة حارسة خارج مفاتيح
/// v43 بإرادة موثقة — المسار يكتب معرفاً صالحاً أو NULL حصراً فتكفل
/// الكتابة التكامل، والحاجز القوي لم يُطلب بجولته).
Future<void> createTaxTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "taxes" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL, '
        '"rate_100" INTEGER NOT NULL, '
        '"is_active" INTEGER NOT NULL DEFAULT 1, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE INDEX IF NOT EXISTS ix_taxes_active '
        'ON taxes (is_deleted, is_active, id)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// جداول الشرائح السعرية (الموجة 6 الدفعة 3/ج — D-308 بجولات المالك
/// س279/س281): جدولان مرجعيان خالصان بنمط v15+ (آمنا التكرار بـIF NOT
/// EXISTS) واصطلاح «كل جدول» (D-055):
///
/// 1. `price_tiers` — الشرائح المسماة الحرة بالنسبة المخزنة ×100 من
///    سعر الأساس (1..100000 — فوق المئة جائز «خاص» والصفر ليس
///    تسعيراً) — **وبلا بذر ولا افتراضات مسبقة حرفاً (عين عرف
///    D-306 للضريبة)**: يولد فارغاً حتى يعرّف المالك شرائحه بالإعدادات
///    ويختار افتراضه (D-308) — وبلا حاجز فترة (مرجع تسعير لا مستند
///    قيدي — عرف v23) وبلا مفاتيح أجنبية (المسار يكتب معرفاً صالحاً
///    أو NULL حصراً فتكفل الكتابة التكامل — عائلة default_tax_id
///    ذاتها).
/// 2. `item_tier_prices` — تجاوز الصنف المطلق لشريحته (الوضع المختلط
///    المعروض على المالك: «والبطاقة تتجاوز بسعر مطلق لصنفٍ بعينه»):
///    صف للصنف بشريحته بسعره المطلق — والغائب اشتقاق آلي من سعر
///    الأساس بالنسبة (محرك المجال tierPriceMinor) — والمفتاح الوحيد
///    (item_id, tier_id) الحي حارسُ تفرّده بالكود.
Future<void> createTierTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "price_tiers" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL, '
        '"rate_100" INTEGER NOT NULL, '
        '"is_active" INTEGER NOT NULL DEFAULT 1, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        '"round_step_minor" INTEGER NULL, '
        '"round_mode" INTEGER NOT NULL DEFAULT 0)',
    'CREATE INDEX IF NOT EXISTS ix_price_tiers_active '
        'ON price_tiers (is_deleted, is_active, id)',
    'CREATE TABLE IF NOT EXISTS "item_tier_prices" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"item_id" INTEGER NOT NULL, '
        '"tier_id" INTEGER NOT NULL, '
        '"price_minor" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE INDEX IF NOT EXISTS ix_item_tier_prices_item '
        'ON item_tier_prices (is_deleted, item_id, tier_id)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// س453 (تنفيذ D-220 بأمر المالك — موجة الوحدات): جدولا الأصول
/// الثابتة — بطاقة الأصل (كلفته وإنقاذه وعمره بالأشهر — بالأساس حصراً)
/// وسجل أقساطه (قسط لكل شهر بقيده — لا قسط مكرر بنية القيد الواحد).
Future<void> createFixedAssetTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "fixed_assets" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL, '
        '"purchase_date_text" TEXT NOT NULL, '
        '"cost_minor" INTEGER NOT NULL, '
        '"salvage_value_minor" INTEGER NOT NULL DEFAULT 0, '
        '"useful_life_months" INTEGER NOT NULL, '
        '"purchase_voucher_id" INTEGER NULL REFERENCES vouchers(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE TABLE IF NOT EXISTS "fixed_asset_depreciations" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"fixed_asset_id" INTEGER NOT NULL REFERENCES fixed_assets(id), '
        '"dep_month_text" TEXT NOT NULL, '
        '"amount_minor" INTEGER NOT NULL, '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE UNIQUE INDEX IF NOT EXISTS "idx_fixed_asset_dep_unique" ON '
        '"fixed_asset_depreciations" ("fixed_asset_id", "dep_month_text") '
        'WHERE "is_deleted" = 0',
    'CREATE INDEX IF NOT EXISTS "idx_fixed_assets_active" ON '
        '"fixed_assets" ("is_deleted")',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

Future<void> createRecurringAccrualTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "recurring_accruals" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL, '
        '"expense_account_code" TEXT NOT NULL, '
        '"month_text" TEXT NOT NULL, '
        '"amount_minor" INTEGER NOT NULL, '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE UNIQUE INDEX IF NOT EXISTS "idx_recurring_accrual_month" ON '
        '"recurring_accruals" ("expense_account_code", "month_text") '
        'WHERE "is_deleted" = 0',
    'CREATE INDEX IF NOT EXISTS "idx_recurring_accruals_active" ON '
        '"recurring_accruals" ("is_deleted")',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

Future<void> createBudgetTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "budget_lines" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"account_code" TEXT NOT NULL, '
        '"year_name" TEXT NOT NULL, '
        '"period_kind" TEXT NOT NULL DEFAULT \'year\', '
        '"period_index" INTEGER NOT NULL DEFAULT 0, '
        '"amount_minor" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    // س463: الفهرس الفريد بالحساب×السنة×الدورة (وعنصرها) — ونسخة
    // الاسم القديم تُسقط بالترحيلة v63 للقواعد القائمة.
    'CREATE UNIQUE INDEX IF NOT EXISTS "idx_budget_line_period_unique" ON '
        '"budget_lines" ("account_code", "year_name", "period_kind", '
        '"period_index") '
        'WHERE "is_deleted" = 0',
    'CREATE INDEX IF NOT EXISTS "idx_budget_lines_active" ON '
        '"budget_lines" ("is_deleted")',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// س458 (سدّ فجوة D-219 المسمّاة — «ولا سجل شيكات»): جدول سجل
/// الشيكات — رقم الجهة والاتجاه (وارد/صادر) والصندوق الجاري البنكي
/// وتاريخا التحرير والاستحقاق والمبلغ والحالة (قيد الانتظار
/// فمحصّل/مسدد أو مرتجع وتاريخ حسمه). لقطة اسم الجهة يوم التسجيل —
/// السجل يعرض ما سُجّل وإن غابت الجهة لاحقاً (السجل أثر لا عدّاد).
Future<void> createChequeTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "cheques" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL, '
        '"direction" TEXT NOT NULL, '
        '"party_id" INTEGER NOT NULL, '
        '"party_name" TEXT NOT NULL, '
        '"cash_box_id" INTEGER NOT NULL, '
        '"issue_date_text" TEXT NOT NULL, '
        '"due_date_text" TEXT NOT NULL, '
        '"amount_minor" INTEGER NOT NULL, '
        '"status" TEXT NOT NULL DEFAULT \'pending\', '
        '"settled_date_text" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0)',
    'CREATE INDEX IF NOT EXISTS "idx_cheques_status" ON '
        '"cheques" ("status") WHERE "is_deleted" = 0',
    'CREATE INDEX IF NOT EXISTS "idx_cheques_due" ON '
        '"cheques" ("due_date_text") WHERE "is_deleted" = 0',
    'CREATE INDEX IF NOT EXISTS "idx_cheques_active" ON '
        '"cheques" ("is_deleted")',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}
