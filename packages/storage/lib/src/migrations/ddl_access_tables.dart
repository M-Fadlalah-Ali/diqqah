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
