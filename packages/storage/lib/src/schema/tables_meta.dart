// نُقل حرفاً من database.dart بدفعة ب1 من خطة التقسيم D-223
// (وثيقة 17 §3 — تنفيذ 2026-12-07): نقل وتنظيم حصراً، لا سلوك
// جديد ولا تغيير مخطط ولا تغيير بالواجهة العامة. هذا الملف جزء
// مكتبة: كان جزء database.dart بدفعة ب1 ثم صار جزء مكتبة schema.dart
// الوحدة الحقيقية بدفعة ج1 من الطبقة ب (تنفيذ 2026-12-08:
// تُستورد وتُصدَّر فلا يرى مستورِد database.dart شيئاً) فلا يُستورد
// منفرداً كأي جزء، وترتيب الجداول هنا وبإخواته = الترتيب الأصلي
// حرفاً (شرط توليد المولَّد ذاته). المحتوى:
//   بنية النظام: التسلسلات والأحداث ومفاتيح النظام
part of 'schema.dart';

/// الترقيم المركزي — 05 §5 `sequence`: تسلسل سنوي لكل نوع مستند، والأرقام
/// المُصدَرة لا تُعاد أبداً (07 §1.9/D-071). المُصدَر عند الترحيل حصراً
/// داخل المعاملة ذاتها (07 §2.4 — فلا رقم يُصدر بقيد لم يكتب).
///
/// مفتاحه المركب (kind, year) — وسُعّت كامل أعمدة الاصطلاح (D-055) لأرقامه
/// بيانات أعمال تُزامن مستقبلاً ولا مفاتيح نظام (عكس إعفاء app_meta).
/// ترقيم قيود المستندات المولدة (فواتير/سندات) أنواعه الخاصة بدفعاتها —
/// نوع الدفعة (3): `move_general` للقيود اليدوية (D-076 معروض).
class Sequences extends Table {
  TextColumn get kind => text()();

  IntColumn get year => integer()();

  IntColumn get lastNumber => integer().named('last_number')();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();

  @override
  Set<Column> get primaryKey => {kind, year};
}

/// سجل الأحداث — 05 §5/07 §2.3 (D-067): جدول مصدر كامل بصفة «لقطة كاملة»
/// للكيان عند كل تغيير — append-only لا يُعدل ولا يُحذف ولا يُعاد بناؤه
/// من غيره، وهو أساس التدقيق والمزامنة لاحقاً (المرحلة 4 نقل أحداث مرتبة).
///
/// **إفصاح موثق**: هذا الجدول كان حاكماً «من اليوم الأول» (07 §2.3) وغاب
/// عن ترحيلات م0 ودفعتَي م1 السابقتين بلا عمليات محاسبية تُسجَّل أصلاً —
/// دفعة القلب أول عملية قيدية ففتح هذا الجدول معها (D-076): كل إنشاء
/// مسودة وترحيل وحذف مسودة وإنشاء عكس يحمل لقطته الكاملة بـ`payload`
/// (JSON) وحدثه يُكتب في معاملة العملية ذاتها فلا حدث بلا عملية ولا
/// عملية بلا حدث.
class Events extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get eventAt => integer().named('event_at')();

  /// صاحب العملية — من جلسة الدخول لاحقاً؛ الخلفية البحتة الآن بلا مستخدم
  IntColumn get userId => integer().nullable().named('user_id')();

  TextColumn get deviceId => text().named('device_id')();

  /// move / (invoice، voucher… في دفعاتها)
  TextColumn get entityType => text().named('entity_type')();

  IntColumn get entityId => integer().nullable().named('entity_id')();

  /// created / posted / reversal_created / draft_deleted
  TextColumn get action => text()();

  /// لقطة الكيان الكاملة JSON عند وقوع الحدث (07 §2.3)
  TextColumn get payload => text()();

  TextColumn get uuid => text()();

  /// الشركة الحاملة للحدث — د3 (س170/D-188/م-٥: «كل حدث يحمل
  /// company_id والعزل للخادم» عرف 08 §7): default الشركة الافتراضية
  /// الواحدة (F-111) فالقديمة تملأ بلا كتابة، والإدارة النشطة بموضعها
  /// (F-112) والحزمة تحملها ترويسةً وصفاً بعقد د1/د3.
  TextColumn get companyId =>
      text().named('company_id').withDefault(const Constant('main'))();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// مفاتيح النظام — موطن `device_id` (F-015) وسائر مفاتيح التهيئة.
/// معفاة من اصطلاح «كل جدول» قراراً موثقاً (D-055): مفاتيح نظام
/// لا سجلات أعمال — لا مزامنة ولا حذف منطقي لها.
class AppMeta extends Table {
  TextColumn get key => text()();

  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
