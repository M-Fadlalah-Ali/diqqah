// G-10 — المفاتيح الأجنبية (الموجة الرابعة — دفعة مخطط مستقلة v43)
// =====================================================================
// جزء من مكتبة migrations/ddl.dart (عرف ج2): دوال علوية عامة بمعامل
// واحد db (DatabaseConnectionUser) — أضيق نقطة وصول تقدم
// customStatement/customSelect اعتمادها الوحيد — والمكتبة
// مستوردة من database.dart حصراً بلا تصدير.
//
// قرار المالك الموثق (س279 جولتها الأولى/س280 — وثيقة 17 §5): G-10
// تُنفّذ بعد اكتمال دفعات التقسيم الخمس بدفعة مخطط مستقلة —
// **مسح اليتامى أولاً ثم ترحيلة واحدة بلا حذف متسلسل والمزامنة
// أحداث مرتبة لا تتغير**:
//
// 1. المفاتيح FOREIGN KEY على علاقات الآباء/الأبناء الصريحة فقط — بلا
//    ON DELETE CASCADE إطلاقاً (حماية لا تدميراً: الأب ذو الأبناء لا
//    يُحذف والابن لا يُكتب بلا أب) — الافتراضي NO ACTION حرفاً.
// 2. المراجع متعددة الأشكال (ref_doc_type/ref_doc_id وentity_id) خارج
//    المفاتيح بإرادة موثقة: لا يُكتب قيد SQL على مرجع متعدد الأشكال —
//    حرسها المجال والمحركات.
// 3. قيم الصفر الحارسة خارج المفاتيح بإرادة موثقة (default_tax_id و
//    item_barcodes.unit_id «صفرية حتى م2» — صفر معطلة لا مرجع).
// 4. الأحداث وsequences وapp_meta بلا مفاتيح: لا يحيلون ولا يُحال
//    إليهم — سجل الأحداث إلحاقي مرتب والمزامنة أحداث مرتبة لا تتغير
//    (قرار المالك حرفاً — لم يُمس منها شيء بهذه الدفعة).
// 5. مسح اليتامى (LEFT JOIN لكل علاقة) قبل أي إعادة بناء — النتيجة
//    إلى سجل الأخطاء برمز DQ-1126 (تشخيص لا رفض: الترحيلة تمضي
//    واليتيم القائم يبقى — لا حذف في الدفعة إطلاقاً).
// 6. الالتزام: PRAGMA foreign_keys=ON عند beforeOpen (عرف درِفت
//    الموثق) — والترحيلة ذاتها تجري والأ enforcement مطفأ (افتراض
//    SQLite في الدرِفت حتى تفعيله) فنسخ اليتامى القائمة لا يعطلها.
// 7. القواعد الجديدة تولد بالمفاتيح من أول يوم (onCreate زرعها سلفاً —
//    DDL الجداول الخام حاملها والمخطط الدرِفتي بreferences() و
//    customConstraint)، والقواعد القائمة تعيد بناء جداولها بترحيلة v43
//    الواحدة (جسد جديد بالفهرات + نسخ الأعمدة + إسقاط + تسمية — نمط
//    v5 الموثق ذاته).
// 8. المحفزات والفهارس تسقط بإسقاط الجدول وتُعاد كاملة بدعوة دوال DDL
//    الموحدة ذاتها (آمنة التكرار بعرفها) — وتسلسل AUTOINCREMENT
//    يُحفظ حرفياً (لا يُعاد استهلاك معرف صف حُذف فيزيائياً قطعاً).
part of 'ddl.dart';

/// علاقات المفاتيح الأجنبية كاملة — (الجدول الابن، العمود، جدول الأب):
/// 97 علاقة (20 بمكتبة المخطط و77 بجداول DDL الخام) —
/// مطابقة حرفية لخريطة القرار أعلاه، وهي ذاتها علاقات مسح اليتامى.
const List<(String, String, String)> g10ForeignKeyMap =
    <(String, String, String)>[
  ('items', 'base_unit_id', 'units'),
  ('items', 'unit_group_id', 'unit_groups'),
  ('accounts', 'parent_id', 'accounts'),
  ('app_users', 'role_id', 'roles'),
  ('periods', 'fiscal_year_id', 'fiscal_years'),
  ('moves', 'journal_id', 'journals'),
  ('moves', 'period_id', 'periods'),
  ('move_lines', 'move_id', 'moves'),
  ('move_lines', 'account_id', 'accounts'),
  ('move_lines', 'party_id', 'parties'),
  ('unit_group_levels', 'group_id', 'unit_groups'),
  ('item_level_prices', 'item_id', 'items'),
  ('item_level_prices', 'level_id', 'unit_group_levels'),
  ('bundle_components', 'bundle_item_id', 'items'),
  ('bundle_components', 'component_item_id', 'items'),
  ('item_barcodes', 'item_id', 'items'),
  ('items', 'price_currency_id', 'currencies'),
  ('parties', 'default_currency_id', 'currencies'),
  ('move_lines', 'currency_id', 'currencies'),
  ('move_lines', 'ref_stock_move_id', 'stock_moves'),
  ('cash_boxes', 'currency_id', 'currencies'),
  ('cash_boxes', 'account_id', 'accounts'),
  ('invoices', 'party_id', 'parties'),
  ('invoices', 'cash_box_id', 'cash_boxes'),
  ('invoices', 'warehouse_id', 'warehouses'),
  ('invoices', 'currency_id', 'currencies'),
  ('invoices', 'move_id', 'moves'),
  ('invoices', 'original_invoice_id', 'invoices'),
  ('invoices', 'order_id', 'orders'),
  ('invoice_lines', 'invoice_id', 'invoices'),
  ('invoice_lines', 'item_id', 'items'),
  ('invoice_lines', 'unit_id', 'units'),
  ('invoice_lines', 'unit_level_id', 'unit_group_levels'),
  ('invoice_lines', 'supplier_party_id', 'parties'),
  ('stock_moves', 'item_id', 'items'),
  ('stock_moves', 'from_warehouse_id', 'warehouses'),
  ('stock_moves', 'to_warehouse_id', 'warehouses'),
  ('stock_balances', 'item_id', 'items'),
  ('stock_balances', 'warehouse_id', 'warehouses'),
  ('cash_movements', 'cash_box_id', 'cash_boxes'),
  ('cash_movements', 'user_id', 'app_users'),
  ('exchange_rate', 'currency_id', 'currencies'),
  ('orders', 'party_id', 'parties'),
  ('orders', 'warehouse_id', 'warehouses'),
  ('orders', 'currency_id', 'currencies'),
  ('orders', 'quotation_id', 'quotations'),
  ('order_lines', 'order_id', 'orders'),
  ('order_lines', 'item_id', 'items'),
  ('order_lines', 'unit_id', 'units'),
  ('order_lines', 'unit_level_id', 'unit_group_levels'),
  ('quotations', 'party_id', 'parties'),
  ('quotations', 'currency_id', 'currencies'),
  ('quotation_lines', 'quotation_id', 'quotations'),
  ('quotation_lines', 'item_id', 'items'),
  ('quotation_lines', 'unit_id', 'units'),
  ('quotation_lines', 'unit_level_id', 'unit_group_levels'),
  ('vouchers', 'party_id', 'parties'),
  ('vouchers', 'direct_account_id', 'accounts'),
  ('vouchers', 'cash_box_id', 'cash_boxes'),
  ('vouchers', 'currency_id', 'currencies'),
  ('vouchers', 'move_id', 'moves'),
  ('voucher_allocations', 'voucher_id', 'vouchers'),
  ('voucher_allocations', 'invoice_id', 'invoices'),
  ('assemblies', 'warehouse_id', 'warehouses'),
  ('assemblies', 'bundle_item_id', 'items'),
  ('assemblies', 'unit_level_id', 'unit_group_levels'),
  ('assembly_lines', 'assembly_id', 'assemblies'),
  ('assembly_lines', 'item_id', 'items'),
  ('box_transfers', 'from_box_id', 'cash_boxes'),
  ('box_transfers', 'to_box_id', 'cash_boxes'),
  ('box_transfers', 'currency_id', 'currencies'),
  ('box_transfers', 'move_id', 'moves'),
  ('cash_adjustments', 'cash_box_id', 'cash_boxes'),
  ('cash_adjustments', 'currency_id', 'currencies'),
  ('cash_adjustments', 'move_id', 'moves'),
  ('bank_reconciliations', 'cash_box_id', 'cash_boxes'),
  ('bank_reconciliations', 'currency_id', 'currencies'),
  ('bank_reconciliations', 'move_id', 'moves'),
  ('stock_counts', 'warehouse_id', 'warehouses'),
  ('stock_count_lines', 'count_id', 'stock_counts'),
  ('stock_count_lines', 'item_id', 'items'),
  ('stock_count_lines', 'unit_level_id', 'unit_group_levels'),
  ('stock_transfers', 'from_warehouse_id', 'warehouses'),
  ('stock_transfers', 'to_warehouse_id', 'warehouses'),
  ('stock_transfer_lines', 'transfer_id', 'stock_transfers'),
  ('stock_transfer_lines', 'item_id', 'items'),
  ('stock_transfer_lines', 'unit_level_id', 'unit_group_levels'),
  ('stock_receipts', 'warehouse_id', 'warehouses'),
  ('stock_receipts', 'counter_account_id', 'accounts'),
  ('stock_receipt_lines', 'doc_id', 'stock_receipts'),
  ('stock_receipt_lines', 'item_id', 'items'),
  ('stock_receipt_lines', 'unit_level_id', 'unit_group_levels'),
  ('stock_issues', 'warehouse_id', 'warehouses'),
  ('stock_issues', 'counter_account_id', 'accounts'),
  ('stock_issue_lines', 'doc_id', 'stock_issues'),
  ('stock_issue_lines', 'item_id', 'items'),
  ('stock_issue_lines', 'unit_level_id', 'unit_group_levels'),
];

/// ترتيب إعادة البناء الطوبولوجي (37 جدولاً — الأب قبل
/// الابن؛ تجميل للسجل فقط إذ الـenforcement مطفأ أثناء الترحيلة).
const List<String> g10RebuildOrder = <String>[
  'items',
  'unit_group_levels',
  'item_level_prices',
  'bundle_components',
  'item_barcodes',
  'parties',
  'accounts',
  'app_users',
  'periods',
  'stock_moves',
  'stock_balances',
  'moves',
  'move_lines',
  'cash_boxes',
  'exchange_rate',
  'cash_movements',
  'quotations',
  'quotation_lines',
  'orders',
  'order_lines',
  'invoices',
  'invoice_lines',
  'assemblies',
  'assembly_lines',
  'vouchers',
  'voucher_allocations',
  'box_transfers',
  'cash_adjustments',
  'bank_reconciliations',
  'stock_counts',
  'stock_count_lines',
  'stock_transfers',
  'stock_transfer_lines',
  'stock_receipts',
  'stock_receipt_lines',
  'stock_issues',
  'stock_issue_lines',
];

/// مسح اليتامى — لكل علاقة: عدّ الصفوف التي تحيل لأب غير موجود.
/// يُستدعى قبل أي إعادة بناء (قرار المالك: مسح اليتامى أولاً) ويعيد
/// ما وجد (الجدول، العمود، العدد) ليُوثق بسجل الأخطاء DQ-1126 — لا
/// حذف ولا تعديل للبيانات القائمة (بلا حذف متسلسل حرفاً).
Future<List<(String, String, int)>> g10ScanOrphans(
    DatabaseConnectionUser db) async {
  final findings = <(String, String, int)>[];
  for (final (table, column, parent) in g10ForeignKeyMap) {
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n FROM "$table" c '
      'LEFT JOIN "$parent" p ON c."$column" = p."id" '
      'WHERE c."$column" IS NOT NULL AND p."id" IS NULL',
    ).getSingle();
    final n = (row.data['n'] as num).toInt();
    if (n > 0) findings.add((table, column, n));
  }
  return findings;
}

/// إسقاط كل المحفزات قبل إعادة البناء — دليل المحاكاة الموثق:
/// ALTER TABLE ... RENAME يعيد تحقق محفزات أخرى ويسقط على جدول
/// مُسقط للتو (no such table) — فالمحفزات كلها تُسقط أولاً وتُعاد
/// كاملة بنهاية الترحيلة بدعوة دوال DDL الموحدة ذاتها.
Future<void> g10DropAllTriggers(DatabaseConnectionUser db) async {
  final rows = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'trigger'")
      .get();
  for (final r in rows) {
    final name = r.data['name'] as String;
    await db.customStatement('DROP TRIGGER IF EXISTS "' + name + '"');
  }
}

/// إعادة بناء جدول واحد بالفهرات (نمط v5: جدول جديد + نسخ + إسقاط +
/// إعادة تسمية) مع حفظ تسلسل AUTOINCREMENT حرفياً. الجدول الغائب يُتخطى
/// بهدوء (آمن التكرار أي مسار وصول — عرف الترحيلات)، ودوال الإنشاء
/// الموحدة تزرعه لاحقاً بمفاتيحه إن كان من جداول DDL الخام.
Future<void> g10RebuildTable(DatabaseConnectionUser db, String table) async {
  final spec = _g10RebuildSpecs[table];
  if (spec == null) return;
  final create = spec.$1;
  final insert = spec.$2;
  final autoinc = spec.$3;
  final exists = await db.customSelect(
    "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
    variables: [Variable.withString(table)],
  ).get();
  if (exists.isEmpty) return;
  int? oldSeq;
  if (autoinc) {
    final seqRow = await db.customSelect(
      'SELECT seq FROM sqlite_sequence WHERE name = ?',
      variables: [Variable.withString(table)],
    ).get();
    if (seqRow.isNotEmpty) oldSeq = (seqRow.first.data['seq'] as num).toInt();
  }
  await db.customStatement(create);
  await db.customStatement(insert);
  await db.customStatement('DROP TABLE "' + table + '"');
  await db.customStatement(
      'ALTER TABLE "' + table + '_v43" RENAME TO "' + table + '"');
  if (oldSeq != null) {
    await db.customStatement(
        'INSERT OR IGNORE INTO sqlite_sequence (name, seq) VALUES (?, 0)',
        [table]);
    await db.customStatement(
        'UPDATE sqlite_sequence SET seq = ? WHERE name = ? AND seq < ?',
        [oldSeq, table, oldSeq]);
  }
}

/// جسدات إعادة البناء — CREATE بالفهرات + INSERT نسخ الأعمدة، لكل جدول
/// يُعاد بناؤه (مكتبة المخطط وجداول DDL الخام معاً) بذات نصوص الجداول
/// المولَّدة بالتيار (فالقاعدة المرقّاة والجديدة توأمان حرفيان).
const Map<String, (String, String, bool)> _g10RebuildSpecs = {
  'items': (
    'CREATE TABLE "items_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"sku" TEXT NOT NULL UNIQUE, '
        '"name" TEXT NOT NULL, '
        '"category" TEXT NULL, '
        '"kind" TEXT NOT NULL, '
        '"base_unit_id" INTEGER NOT NULL REFERENCES units(id), '
        '"purchase_price_minor" INTEGER NOT NULL, '
        '"sale_price_minor" INTEGER NOT NULL, '
        '"price_currency_id" INTEGER NOT NULL, '
        '"default_tax_id" INTEGER NULL, '
        '"image_file" TEXT NULL, '
        '"image_thumb" TEXT NULL, '
        '"unit_group_id" INTEGER NULL REFERENCES unit_groups(id), '
        '"price_auto" INTEGER NOT NULL DEFAULT 1, '
        '"min_qty" INTEGER NULL, '
        '"quick_created" INTEGER NOT NULL DEFAULT 0, '
        '"is_active" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'FOREIGN KEY ("price_currency_id") REFERENCES currencies (id)'
        ')',
    'INSERT INTO "items_v43" ("id", "sku", "name", "category", "kind", "base_unit_id", "purchase_price_minor", "sale_price_minor", "price_currency_id", "default_tax_id", "image_file", "image_thumb", "unit_group_id", "price_auto", "min_qty", "quick_created", "is_active", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "sku", "name", "category", "kind", "base_unit_id", "purchase_price_minor", "sale_price_minor", "price_currency_id", "default_tax_id", "image_file", "image_thumb", "unit_group_id", "price_auto", "min_qty", "quick_created", "is_active", "uuid", "created_at", "updated_at", "is_deleted" FROM "items"',
    true,
  ),
  'unit_group_levels': (
    'CREATE TABLE "unit_group_levels_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"group_id" INTEGER NOT NULL REFERENCES unit_groups(id), '
        '"name" TEXT NOT NULL, '
        '"factor" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'UNIQUE ("group_id", "name")'
        ')',
    'INSERT INTO "unit_group_levels_v43" ("id", "group_id", "name", "factor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "group_id", "name", "factor", "uuid", "created_at", "updated_at", "is_deleted" FROM "unit_group_levels"',
    true,
  ),
  'item_level_prices': (
    'CREATE TABLE "item_level_prices_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"level_id" INTEGER NOT NULL REFERENCES unit_group_levels(id), '
        '"sale_price_minor" INTEGER NOT NULL, '
        '"purchase_price_minor" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'UNIQUE ("item_id", "level_id")'
        ')',
    'INSERT INTO "item_level_prices_v43" ("id", "item_id", "level_id", "sale_price_minor", "purchase_price_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "item_id", "level_id", "sale_price_minor", "purchase_price_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "item_level_prices"',
    true,
  ),
  'bundle_components': (
    'CREATE TABLE "bundle_components_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"bundle_item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"component_item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"cost_minor" INTEGER NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'UNIQUE ("bundle_item_id", "component_item_id")'
        ')',
    'INSERT INTO "bundle_components_v43" ("id", "bundle_item_id", "component_item_id", "qty_base", "cost_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "bundle_item_id", "component_item_id", "qty_base", "cost_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "bundle_components"',
    true,
  ),
  'item_barcodes': (
    'CREATE TABLE "item_barcodes_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"barcode" TEXT NOT NULL UNIQUE, '
        '"unit_id" INTEGER NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "item_barcodes_v43" ("id", "item_id", "barcode", "unit_id", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "item_id", "barcode", "unit_id", "uuid", "created_at", "updated_at", "is_deleted" FROM "item_barcodes"',
    true,
  ),
  'parties': (
    'CREATE TABLE "parties_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL UNIQUE, '
        '"name" TEXT NOT NULL, '
        '"kind" TEXT NOT NULL, '
        '"phone" TEXT NULL, '
        '"address" TEXT NULL, '
        '"default_currency_id" INTEGER NOT NULL, '
        '"credit_limit_base_minor" INTEGER NULL, '
        '"payment_term_days" INTEGER NULL, '
        '"quick_created" INTEGER NOT NULL DEFAULT 0, '
        '"is_active" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'FOREIGN KEY ("default_currency_id") REFERENCES currencies (id)'
        ')',
    'INSERT INTO "parties_v43" ("id", "number", "name", "kind", "phone", "address", "default_currency_id", "credit_limit_base_minor", "payment_term_days", "quick_created", "is_active", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "name", "kind", "phone", "address", "default_currency_id", "credit_limit_base_minor", "payment_term_days", "quick_created", "is_active", "uuid", "created_at", "updated_at", "is_deleted" FROM "parties"',
    true,
  ),
  'accounts': (
    'CREATE TABLE "accounts_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"code" TEXT NOT NULL UNIQUE, '
        '"name" TEXT NOT NULL, '
        '"type" TEXT NOT NULL, '
        '"normal_side" TEXT NOT NULL, '
        '"parent_id" INTEGER NULL REFERENCES accounts(id), '
        '"is_leaf" INTEGER NOT NULL, '
        '"is_active" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "accounts_v43" ("id", "code", "name", "type", "normal_side", "parent_id", "is_leaf", "is_active", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "code", "name", "type", "normal_side", "parent_id", "is_leaf", "is_active", "uuid", "created_at", "updated_at", "is_deleted" FROM "accounts"',
    true,
  ),
  'app_users': (
    'CREATE TABLE "app_users_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL, '
        '"login" TEXT NOT NULL UNIQUE, '
        '"password_hash" TEXT NOT NULL, '
        '"role_id" INTEGER NOT NULL REFERENCES roles(id), '
        '"is_active" INTEGER NOT NULL, '
        '"must_change_password" INTEGER NOT NULL DEFAULT 0, '
        '"failed_login_attempts" INTEGER NOT NULL DEFAULT 0, '
        '"locked_until" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "app_users_v43" ("id", "name", "login", "password_hash", "role_id", "is_active", "must_change_password", "failed_login_attempts", "locked_until", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "name", "login", "password_hash", "role_id", "is_active", "must_change_password", "failed_login_attempts", "locked_until", "uuid", "created_at", "updated_at", "is_deleted" FROM "app_users"',
    true,
  ),
  'periods': (
    'CREATE TABLE "periods_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"fiscal_year_id" INTEGER NOT NULL REFERENCES fiscal_years(id), '
        '"start_date_text" TEXT NOT NULL, '
        '"end_date_text" TEXT NOT NULL, '
        '"state" TEXT NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "periods_v43" ("id", "fiscal_year_id", "start_date_text", "end_date_text", "state", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "fiscal_year_id", "start_date_text", "end_date_text", "state", "uuid", "created_at", "updated_at", "is_deleted" FROM "periods"',
    true,
  ),
  'stock_moves': (
    'CREATE TABLE "stock_moves_v43" ('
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
        '"move_detail" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_moves_v43" ("id", "item_id", "qty_base", "from_warehouse_id", "to_warehouse_id", "value_base_minor", "unit_cost_base_minor", "state", "ref_doc_type", "ref_doc_id", "move_detail", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "item_id", "qty_base", "from_warehouse_id", "to_warehouse_id", "value_base_minor", "unit_cost_base_minor", "state", "ref_doc_type", "ref_doc_id", "move_detail", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_moves"',
    true,
  ),
  'stock_balances': (
    'CREATE TABLE "stock_balances_v43" ('
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"qty_base" INTEGER NOT NULL DEFAULT 0, '
        '"total_value_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'PRIMARY KEY ("item_id", "warehouse_id")'
        ')',
    'INSERT INTO "stock_balances_v43" ("item_id", "warehouse_id", "qty_base", "total_value_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "item_id", "warehouse_id", "qty_base", "total_value_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_balances"',
    false,
  ),
  'moves': (
    'CREATE TABLE "moves_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"journal_id" INTEGER NOT NULL REFERENCES journals(id), '
        '"period_id" INTEGER NULL REFERENCES periods(id), '
        '"date_text" TEXT NOT NULL, '
        '"state" TEXT NOT NULL, '
        '"number" TEXT NOT NULL, '
        '"narration" TEXT NULL, '
        '"ref_doc_type" TEXT NULL, '
        '"ref_doc_id" INTEGER NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "moves_v43" ("id", "journal_id", "period_id", "date_text", "state", "number", "narration", "ref_doc_type", "ref_doc_id", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "journal_id", "period_id", "date_text", "state", "number", "narration", "ref_doc_type", "ref_doc_id", "uuid", "created_at", "updated_at", "is_deleted" FROM "moves"',
    true,
  ),
  'move_lines': (
    'CREATE TABLE "move_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"move_id" INTEGER NOT NULL REFERENCES moves(id), '
        '"account_id" INTEGER NOT NULL REFERENCES accounts(id), '
        '"debit_minor" INTEGER NOT NULL DEFAULT 0, '
        '"credit_minor" INTEGER NOT NULL DEFAULT 0, '
        '"party_id" INTEGER NULL REFERENCES parties(id), '
        '"currency_id" INTEGER NOT NULL DEFAULT 1, '
        '"amount_minor" INTEGER NULL, '
        '"fx_rate" INTEGER NULL, '
        '"ref_stock_move_id" INTEGER NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'FOREIGN KEY ("currency_id") REFERENCES currencies (id), '
        'FOREIGN KEY ("ref_stock_move_id") REFERENCES stock_moves (id)'
        ')',
    'INSERT INTO "move_lines_v43" ("id", "move_id", "account_id", "debit_minor", "credit_minor", "party_id", "currency_id", "amount_minor", "fx_rate", "ref_stock_move_id", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "move_id", "account_id", "debit_minor", "credit_minor", "party_id", "currency_id", "amount_minor", "fx_rate", "ref_stock_move_id", "uuid", "created_at", "updated_at", "is_deleted" FROM "move_lines"',
    true,
  ),
  'cash_boxes': (
    'CREATE TABLE "cash_boxes_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"name" TEXT NOT NULL UNIQUE, '
        '"currency_id" INTEGER NOT NULL REFERENCES currencies(id), '
        '"account_id" INTEGER NOT NULL REFERENCES accounts(id), '
        '"kind" TEXT NOT NULL DEFAULT \'cash\', '
        '"bank_name" TEXT NULL, '
        '"account_number" TEXT NULL, '
        '"opening_balance_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "cash_boxes_v43" ("id", "name", "currency_id", "account_id", "kind", "bank_name", "account_number", "opening_balance_base_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "name", "currency_id", "account_id", "kind", "bank_name", "account_number", "opening_balance_base_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "cash_boxes"',
    true,
  ),
  'exchange_rate': (
    'CREATE TABLE "exchange_rate_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"currency_id" INTEGER NOT NULL REFERENCES currencies(id), '
        '"date" TEXT NOT NULL, '
        '"rate_to_base" INTEGER NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0, '
        'UNIQUE("currency_id", "date")'
        ')',
    'INSERT INTO "exchange_rate_v43" ("id", "currency_id", "date", "rate_to_base", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "currency_id", "date", "rate_to_base", "uuid", "created_at", "updated_at", "is_deleted" FROM "exchange_rate"',
    true,
  ),
  'cash_movements': (
    'CREATE TABLE "cash_movements_v43" ('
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
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "cash_movements_v43" ("id", "cash_box_id", "kind", "amount_minor", "amount_base_minor", "fx_rate", "ref_doc_type", "ref_doc_id", "user_id", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "cash_box_id", "kind", "amount_minor", "amount_base_minor", "fx_rate", "ref_doc_type", "ref_doc_id", "user_id", "uuid", "created_at", "updated_at", "is_deleted" FROM "cash_movements"',
    true,
  ),
  'quotations': (
    'CREATE TABLE "quotations_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"direction" TEXT NOT NULL, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"party_id" INTEGER NULL REFERENCES parties(id), '
        '"quote_date" TEXT NOT NULL, '
        '"valid_until" TEXT NOT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"total_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"narration" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "quotations_v43" ("id", "direction", "number", "party_id", "quote_date", "valid_until", "currency_id", "state", "total_doc_minor", "narration", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "direction", "number", "party_id", "quote_date", "valid_until", "currency_id", "state", "total_doc_minor", "narration", "uuid", "created_at", "updated_at", "is_deleted" FROM "quotations"',
    true,
  ),
  'quotation_lines': (
    'CREATE TABLE "quotation_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"quotation_id" INTEGER NOT NULL REFERENCES quotations(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"unit_id" INTEGER NOT NULL REFERENCES units(id), '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"factor_at_entry" INTEGER NOT NULL DEFAULT 1, '
        '"qty" INTEGER NOT NULL, '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_price_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "quotation_lines_v43" ("id", "quotation_id", "item_id", "unit_id", "unit_level_id", "factor_at_entry", "qty", "qty_base", "unit_price_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "quotation_id", "item_id", "unit_id", "unit_level_id", "factor_at_entry", "qty", "qty_base", "unit_price_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "quotation_lines"',
    true,
  ),
  'orders': (
    'CREATE TABLE "orders_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"direction" TEXT NOT NULL, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"party_id" INTEGER NULL REFERENCES parties(id), '
        '"warehouse_id" INTEGER NULL REFERENCES warehouses(id), '
        '"order_date" TEXT NOT NULL, '
        '"expected_date" TEXT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"narration" TEXT NULL, '
        '"quotation_id" INTEGER NULL REFERENCES quotations(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "orders_v43" ("id", "direction", "number", "party_id", "warehouse_id", "order_date", "expected_date", "currency_id", "state", "narration", "quotation_id", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "direction", "number", "party_id", "warehouse_id", "order_date", "expected_date", "currency_id", "state", "narration", "quotation_id", "uuid", "created_at", "updated_at", "is_deleted" FROM "orders"',
    true,
  ),
  'order_lines': (
    'CREATE TABLE "order_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"order_id" INTEGER NOT NULL REFERENCES orders(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"unit_id" INTEGER NOT NULL REFERENCES units(id), '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"factor_at_entry" INTEGER NOT NULL DEFAULT 1, '
        '"qty" INTEGER NOT NULL, '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_price_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "order_lines_v43" ("id", "order_id", "item_id", "unit_id", "unit_level_id", "factor_at_entry", "qty", "qty_base", "unit_price_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "order_id", "item_id", "unit_id", "unit_level_id", "factor_at_entry", "qty", "qty_base", "unit_price_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "order_lines"',
    true,
  ),
  'invoices': (
    'CREATE TABLE "invoices_v43" ('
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
        '"discount_fixed_doc_minor" INTEGER NULL, '
        '"subtotal_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"discount_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"total_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"total_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"original_invoice_id" INTEGER NULL REFERENCES invoices(id), '
        '"order_id" INTEGER NULL REFERENCES orders(id), '
        '"narration" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "invoices_v43" ("id", "kind", "number", "party_id", "cash_box_id", "warehouse_id", "invoice_date", "due_date", "currency_id", "fx_rate", "discount_rate", "discount_fixed_doc_minor", "subtotal_doc_minor", "discount_doc_minor", "total_doc_minor", "total_base_minor", "state", "move_id", "original_invoice_id", "order_id", "narration", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "kind", "number", "party_id", "cash_box_id", "warehouse_id", "invoice_date", "due_date", "currency_id", "fx_rate", "discount_rate", "discount_fixed_doc_minor", "subtotal_doc_minor", "discount_doc_minor", "total_doc_minor", "total_base_minor", "state", "move_id", "original_invoice_id", "order_id", "narration", "uuid", "created_at", "updated_at", "is_deleted" FROM "invoices"',
    true,
  ),
  'invoice_lines': (
    'CREATE TABLE "invoice_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"invoice_id" INTEGER NOT NULL REFERENCES invoices(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"unit_id" INTEGER NOT NULL REFERENCES units(id), '
        '"factor_at_entry" INTEGER NOT NULL DEFAULT 1, '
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
        '"delivered" INTEGER NOT NULL DEFAULT 0, '
        '"supplier_party_id" INTEGER NULL REFERENCES parties(id), '
        '"delivery_note" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "invoice_lines_v43" ("id", "invoice_id", "item_id", "unit_id", "factor_at_entry", "unit_level_id", "qty", "qty_base", "unit_price_minor", "discount_minor", "tax_rate", "is_free", "description", "note", "line_total_doc_minor", "line_total_base_minor", "delivered", "supplier_party_id", "delivery_note", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "invoice_id", "item_id", "unit_id", "factor_at_entry", "unit_level_id", "qty", "qty_base", "unit_price_minor", "discount_minor", "tax_rate", "is_free", "description", "note", "line_total_doc_minor", "line_total_base_minor", "delivered", "supplier_party_id", "delivery_note", "uuid", "created_at", "updated_at", "is_deleted" FROM "invoice_lines"',
    true,
  ),
  'assemblies': (
    'CREATE TABLE "assemblies_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"assembly_date" TEXT NOT NULL, '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"bundle_item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty_doc" INTEGER NULL, '
        '"factor_at_entry" INTEGER NULL, '
        '"total_value_minor" INTEGER NOT NULL DEFAULT 0, '
        '"state" TEXT NOT NULL DEFAULT \'posted\', '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "assemblies_v43" ("id", "number", "assembly_date", "warehouse_id", "bundle_item_id", "qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "total_value_minor", "state", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "assembly_date", "warehouse_id", "bundle_item_id", "qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "total_value_minor", "state", "uuid", "created_at", "updated_at", "is_deleted" FROM "assemblies"',
    true,
  ),
  'assembly_lines': (
    'CREATE TABLE "assembly_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"assembly_id" INTEGER NOT NULL REFERENCES assemblies(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "assembly_lines_v43" ("id", "assembly_id", "item_id", "qty_base", "unit_cost_base_minor", "value_base_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "assembly_id", "item_id", "qty_base", "unit_cost_base_minor", "value_base_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "assembly_lines"',
    true,
  ),
  'vouchers': (
    'CREATE TABLE "vouchers_v43" ('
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
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "vouchers_v43" ("id", "kind", "number", "party_id", "direct_account_id", "cash_box_id", "voucher_date", "currency_id", "fx_rate", "amount_doc_minor", "amount_base_minor", "state", "move_id", "narration", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "kind", "number", "party_id", "direct_account_id", "cash_box_id", "voucher_date", "currency_id", "fx_rate", "amount_doc_minor", "amount_base_minor", "state", "move_id", "narration", "uuid", "created_at", "updated_at", "is_deleted" FROM "vouchers"',
    true,
  ),
  'voucher_allocations': (
    'CREATE TABLE "voucher_allocations_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"voucher_id" INTEGER NOT NULL REFERENCES vouchers(id), '
        '"invoice_id" INTEGER NOT NULL REFERENCES invoices(id), '
        '"applied_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"applied_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "voucher_allocations_v43" ("id", "voucher_id", "invoice_id", "applied_doc_minor", "applied_base_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "voucher_id", "invoice_id", "applied_doc_minor", "applied_base_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "voucher_allocations"',
    true,
  ),
  'box_transfers': (
    'CREATE TABLE "box_transfers_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"from_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
        '"to_box_id" INTEGER NOT NULL REFERENCES cash_boxes(id), '
        '"transfer_date" TEXT NOT NULL, '
        '"currency_id" INTEGER NOT NULL DEFAULT 1 REFERENCES currencies(id), '
        '"fx_rate" INTEGER NOT NULL, '
        '"amount_doc_minor" INTEGER NOT NULL DEFAULT 0, '
        '"amount_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"state" TEXT NOT NULL DEFAULT \'draft\', '
        '"move_id" INTEGER NULL REFERENCES moves(id), '
        '"narration" TEXT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "box_transfers_v43" ("id", "number", "from_box_id", "to_box_id", "transfer_date", "currency_id", "fx_rate", "amount_doc_minor", "amount_base_minor", "state", "move_id", "narration", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "from_box_id", "to_box_id", "transfer_date", "currency_id", "fx_rate", "amount_doc_minor", "amount_base_minor", "state", "move_id", "narration", "uuid", "created_at", "updated_at", "is_deleted" FROM "box_transfers"',
    true,
  ),
  'cash_adjustments': (
    'CREATE TABLE "cash_adjustments_v43" ('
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
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "cash_adjustments_v43" ("id", "number", "cash_box_id", "adjustment_date", "direction", "currency_id", "fx_rate", "amount_doc_minor", "amount_base_minor", "reason", "state", "move_id", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "cash_box_id", "adjustment_date", "direction", "currency_id", "fx_rate", "amount_doc_minor", "amount_base_minor", "reason", "state", "move_id", "uuid", "created_at", "updated_at", "is_deleted" FROM "cash_adjustments"',
    true,
  ),
  'bank_reconciliations': (
    'CREATE TABLE "bank_reconciliations_v43" ('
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
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "bank_reconciliations_v43" ("id", "number", "cash_box_id", "reconciliation_date", "currency_id", "fx_rate", "statement_balance_doc_minor", "book_balance_doc_minor", "direction", "amount_doc_minor", "amount_base_minor", "reason", "state", "move_id", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "cash_box_id", "reconciliation_date", "currency_id", "fx_rate", "statement_balance_doc_minor", "book_balance_doc_minor", "direction", "amount_doc_minor", "amount_base_minor", "reason", "state", "move_id", "uuid", "created_at", "updated_at", "is_deleted" FROM "bank_reconciliations"',
    true,
  ),
  'stock_counts': (
    'CREATE TABLE "stock_counts_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"count_date" TEXT NOT NULL, '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"scope" TEXT NOT NULL, '
        '"scope_category" TEXT NULL, '
        '"narration" TEXT NULL, '
        '"state" TEXT NOT NULL DEFAULT \'open\', '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_counts_v43" ("id", "number", "count_date", "warehouse_id", "scope", "scope_category", "narration", "state", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "count_date", "warehouse_id", "scope", "scope_category", "narration", "state", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_counts"',
    true,
  ),
  'stock_count_lines': (
    'CREATE TABLE "stock_count_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"count_id" INTEGER NOT NULL REFERENCES stock_counts(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"counted_qty_base" INTEGER NULL, '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty_doc" INTEGER NULL, '
        '"factor_at_entry" INTEGER NULL, '
        '"system_qty_base" INTEGER NULL, '
        '"diff_qty_base" INTEGER NULL, '
        '"direction" TEXT NULL, '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_count_lines_v43" ("id", "count_id", "item_id", "counted_qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "system_qty_base", "diff_qty_base", "direction", "value_base_minor", "unit_cost_base_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "count_id", "item_id", "counted_qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "system_qty_base", "diff_qty_base", "direction", "value_base_minor", "unit_cost_base_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_count_lines"',
    true,
  ),
  'stock_transfers': (
    'CREATE TABLE "stock_transfers_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"transfer_date" TEXT NOT NULL, '
        '"from_warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"to_warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"narration" TEXT NULL, '
        '"state" TEXT NOT NULL DEFAULT \'posted\', '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_transfers_v43" ("id", "number", "transfer_date", "from_warehouse_id", "to_warehouse_id", "narration", "state", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "transfer_date", "from_warehouse_id", "to_warehouse_id", "narration", "state", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_transfers"',
    true,
  ),
  'stock_transfer_lines': (
    'CREATE TABLE "stock_transfer_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"transfer_id" INTEGER NOT NULL REFERENCES stock_transfers(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty_doc" INTEGER NULL, '
        '"factor_at_entry" INTEGER NULL, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_transfer_lines_v43" ("id", "transfer_id", "item_id", "qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "unit_cost_base_minor", "value_base_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "transfer_id", "item_id", "qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "unit_cost_base_minor", "value_base_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_transfer_lines"',
    true,
  ),
  'stock_receipts': (
    'CREATE TABLE "stock_receipts_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"receipt_date" TEXT NOT NULL, '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"reason" TEXT NOT NULL, '
        '"counter_account_id" INTEGER NOT NULL REFERENCES accounts(id), '
        '"narration" TEXT NULL, '
        '"state" TEXT NOT NULL DEFAULT \'posted\', '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_receipts_v43" ("id", "number", "receipt_date", "warehouse_id", "reason", "counter_account_id", "narration", "state", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "receipt_date", "warehouse_id", "reason", "counter_account_id", "narration", "state", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_receipts"',
    true,
  ),
  'stock_receipt_lines': (
    'CREATE TABLE "stock_receipt_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"doc_id" INTEGER NOT NULL REFERENCES stock_receipts(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty_doc" INTEGER NULL, '
        '"factor_at_entry" INTEGER NULL, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_receipt_lines_v43" ("id", "doc_id", "item_id", "qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "unit_cost_base_minor", "value_base_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "doc_id", "item_id", "qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "unit_cost_base_minor", "value_base_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_receipt_lines"',
    true,
  ),
  'stock_issues': (
    'CREATE TABLE "stock_issues_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"number" TEXT NOT NULL DEFAULT \'\', '
        '"issue_date" TEXT NOT NULL, '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"reason" TEXT NOT NULL, '
        '"counter_account_id" INTEGER NOT NULL REFERENCES accounts(id), '
        '"narration" TEXT NULL, '
        '"state" TEXT NOT NULL DEFAULT \'posted\', '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_issues_v43" ("id", "number", "issue_date", "warehouse_id", "reason", "counter_account_id", "narration", "state", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "number", "issue_date", "warehouse_id", "reason", "counter_account_id", "narration", "state", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_issues"',
    true,
  ),
  'stock_issue_lines': (
    'CREATE TABLE "stock_issue_lines_v43" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"doc_id" INTEGER NOT NULL REFERENCES stock_issues(id), '
        '"item_id" INTEGER NOT NULL REFERENCES items(id), '
        '"qty_base" INTEGER NOT NULL, '
        '"unit_level_id" INTEGER NULL REFERENCES unit_group_levels(id), '
        '"qty_doc" INTEGER NULL, '
        '"factor_at_entry" INTEGER NULL, '
        '"unit_cost_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"value_base_minor" INTEGER NOT NULL DEFAULT 0, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0, '
        '"is_deleted" INTEGER NOT NULL DEFAULT 0'
        ')',
    'INSERT INTO "stock_issue_lines_v43" ("id", "doc_id", "item_id", "qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "unit_cost_base_minor", "value_base_minor", "uuid", "created_at", "updated_at", "is_deleted") '
        'SELECT "id", "doc_id", "item_id", "qty_base", "unit_level_id", "qty_doc", "factor_at_entry", "unit_cost_base_minor", "value_base_minor", "uuid", "created_at", "updated_at", "is_deleted" FROM "stock_issue_lines"',
    true,
  ),
};
