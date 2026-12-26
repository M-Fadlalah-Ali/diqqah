// مكتبة DDL جدول سجل الرقابة — جزء من مكتبة migrations/ddl.dart
// بدفعة ج-1 (س408 — كتالوق الصلاحيات المرحلة الأولى): جدول سجل
// الرقابة لتغييرات الصلاحيات بجدول أثر الترحيلة v53 (17 §2-2 عرف
// دفعة ج2) — عرف «يغلق فوراً» بقرار المالك س4: إلحاقي بحت (لا
// تعديل ولا حذف — نمط سجل الأحداث والأخطاء بعقد p3 الأصيل)،
// والحارسان بأمر صريح مسميين برمزيهما (DQ-1127/1128) بلسان
// إنكليزي خام — س369: المحرك مسودات مهيكلة لا ألسن، والتفسير
// بلسان الشل ومرجع الأخطاء لا هنا.
part of 'ddl.dart';

/// س408 (ج-1 — كتالوق §5 بند «سجل تغييرات الصلاحيات» وقرار س4
/// «يغلق فوراً»): جدول سجل الرقابة الصغير — من (actor_login نصاً
/// صادقاً لحظة الفعل) ومتى (at بالميلي ثانية) وماذا (action برمز
/// الفعل + details بحمولته: قبل/بعد الصلاحيات والعلم) ولمن (target
/// باسم الدور أو دخول المستخدم). إلحاقي بحت: لا مسار تعديل ولا
/// حذف بالشيفرة أصلاً، وحارسا القاعدة يرفضان المحاولة الخارجية
/// (نمط حراس السجلين القائمين — ترقيمهما بنطاقهما البنيوي أول رقم
/// حر: DQ-1127/1128). آمن التكرار بIF NOT EXISTS بنمط v15..v52 —
/// وonCreate زرعه فالترحيلة مسار القديم حده (عرف v52 حرفاً).
Future<void> createPermissionAuditTable(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "permission_audit_log" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"at" INTEGER NOT NULL, '
        '"actor_user_id" INTEGER NULL, '
        '"actor_login" TEXT NULL, '
        '"action" TEXT NOT NULL, '
        '"target" TEXT NOT NULL, '
        '"details" TEXT NOT NULL DEFAULT \'\')',
    'CREATE INDEX IF NOT EXISTS ix_permission_audit_recent '
        'ON permission_audit_log (id DESC)',
    'CREATE TRIGGER IF NOT EXISTS trg_permission_audit_no_update '
        'BEFORE UPDATE ON permission_audit_log BEGIN '
        "SELECT RAISE(ABORT, 'permission_audit_log is append-only "
        "-- update rejected (DQ-1127)'); END",
    'CREATE TRIGGER IF NOT EXISTS trg_permission_audit_no_delete '
        'BEFORE DELETE ON permission_audit_log BEGIN '
        "SELECT RAISE(ABORT, 'permission_audit_log is append-only "
        "-- delete rejected (DQ-1128)'); END",
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// س409 (ج-2 — كتالوق §9 «الاستثناءات فوق الدور» بقراره س6):
/// جدول استثناءات المستخدم الصغير — مستخدم (user_id) وبند (item_key:
/// وحدة أو بوابة أو مفتاح فعل) وحالته (state: 'grant' منح / 'deny'
/// منع — والغياب «مثل دوره» الافتراضي فلا صف أصلاً). فهرس فريد على
/// (user_id, item_key) فحالة واحدة للبند لا اثنتان — والصف يحذف حذفاً
/// صريحاً عند عودته «مثل دوره» (تاريخه بسجل الرقابة لا هنا — الجدول
/// حالة راهنة لا سجل). آمن التكرار بIF NOT EXISTS بنمط v15..v53 —
/// وonCreate زرعه فالترحيلة مسار القديم حده (عرف v52/v53 حرفاً).
Future<void> createUserPermissionExceptionsTable(
    DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "user_permission_exceptions" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"user_id" INTEGER NOT NULL REFERENCES app_users(id), '
        '"item_key" TEXT NOT NULL, '
        '"state" TEXT NOT NULL, '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0)',
    'CREATE UNIQUE INDEX IF NOT EXISTS '
        'ix_user_perm_exceptions_unique '
        'ON user_permission_exceptions (user_id, item_key)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}

/// س410 (ج-3 — كتالوق §11-2 و§11-7 بقراره س2): ترحيلة v55 — عمود سقف
/// اعتماد الدور (approval_limit_minor — NULL بلا سقف للقائمين فلا
/// مساس) وجدولا نطاق البيانات: user_warehouse_scope (أمين «حلب» لا يرى
/// «المعرض») وuser_party_scope (المندوب يرى عملاءه) — كل صف ربط
/// مستخدم بمستودع/طرف بفهرس فريد فلا تكرار، وبلا صفوف فالرؤية للكل
/// (توافق قائم). آمنة التكرار بIF NOT EXISTS بعرف v15..v54 — وonCreate
/// يزرعها فالترحيلة مسار القديم حده.
Future<void> createUserDataScopeTables(DatabaseConnectionUser db) async {
  const statements = <String>[
    'CREATE TABLE IF NOT EXISTS "user_warehouse_scope" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"user_id" INTEGER NOT NULL REFERENCES app_users(id), '
        '"warehouse_id" INTEGER NOT NULL REFERENCES warehouses(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0)',
    'CREATE UNIQUE INDEX IF NOT EXISTS '
        'ix_user_warehouse_scope_unique '
        'ON user_warehouse_scope (user_id, warehouse_id)',
    'CREATE TABLE IF NOT EXISTS "user_party_scope" ('
        '"id" INTEGER PRIMARY KEY AUTOINCREMENT, '
        '"user_id" INTEGER NOT NULL REFERENCES app_users(id), '
        '"party_id" INTEGER NOT NULL REFERENCES parties(id), '
        '"uuid" TEXT NOT NULL, '
        '"created_at" INTEGER NOT NULL DEFAULT 0, '
        '"updated_at" INTEGER NOT NULL DEFAULT 0)',
    'CREATE UNIQUE INDEX IF NOT EXISTS '
        'ix_user_party_scope_unique '
        'ON user_party_scope (user_id, party_id)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
}
