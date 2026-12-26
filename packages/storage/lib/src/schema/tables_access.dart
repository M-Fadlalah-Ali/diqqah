// نُقل حرفاً من database.dart بدفعة ب1 من خطة التقسيم D-223
// (وثيقة 17 §3 — تنفيذ 2026-12-07): نقل وتنظيم حصراً، لا سلوك
// جديد ولا تغيير مخطط ولا تغيير بالواجهة العامة. هذا الملف جزء
// مكتبة: كان جزء database.dart بدفعة ب1 ثم صار جزء مكتبة schema.dart
// الوحدة الحقيقية بدفعة ج1 من الطبقة ب (تنفيذ 2026-12-08:
// تُستورد وتُصدَّر فلا يرى مستورِد database.dart شيئاً) فلا يُستورد
// منفرداً كأي جزء، وترتيب الجداول هنا وبإخواته = الترتيب الأصلي
// حرفاً (شرط توليد المولَّد ذاته). المحتوى:
//   الهوية والوصول: الأدوار والمستخدمون والأطراف
part of 'schema.dart';

/// الأدوار — 05: `role` (name). الإصدار 2 أضاف المعرّف الآلي لربط app_user،
/// والإصدار 3 أضاف أعمدة اصطلاح «كل جدول» (D-055).
class Roles extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().unique()();

  /// صلاحيات الشاشات (F-080، دفعة إغلاق النواة س37): صيغة مخزنة واحدة
  /// من المجال (permissions.dart) — النجمة «*» بمعنى كل الوحدات أو
  /// مفاتيح مفصولة بفواصل. الافتراضي «*» حتى يبقى الدور القديم (مدير)
  /// كاملاً بعد الترحيلة v10 قبل أي تعديل يدوي.
  TextColumn get permissions =>
      text().withDefault(const Constant('*'))();

  /// س408 (ج-1 — كتالوق §6/§7 بقرار س3): علم «قراءة فقط» على صف
  /// الدور — النمطي السابع «مراجع» مزروع به (بذرة الشاشة عند الإقلاع
  /// — الاسم بلسان الشل لا مصنوعاً محركياً عرف س369)، ويُضبط لأي دور
  /// مخصص من حوار أذوناته فتصنع «مراجع مخزون» بيدك بدل أدوار من
  /// الصفر. المحرك يرفض كتابة جلساته من الحراس القائمة بمسارات
  /// المستندات (إنشاء/ترحيل/إقفال) — والواجهة تخفي أزرار الإنشاء —
  /// والعمود صفراً لكل الأدوار القائمة فلا مساس لعرفها أبداً.
  /// الترحيلة v53 تضيفه للقاعدة القائمة بلا إعادة بناء (عمود جديد
  /// خالص بعرف v3/v34).
  BoolColumn get isReadOnly =>
      boolean().named('is_read_only').withDefault(const Constant(false))();

  /// س410 (ج-3 — كتالوق §11-2): سقف اعتماد الدور المالي — null بلا
  /// سقف (العرف القائم لكل الأدوار القائمة) وصفر صانع-مدقق صرف (كل
  /// ترحيل دوره بيد ثانٍ) ورقم فوقه يُرفض ترحيله (DQ-1133) فيعلق
  /// للاعتماد — مسودة تنتظر يداً أعلى. الترحيلة v55 تضيفه بلا إعادة
  /// بناء (عمود خالص NULL للقائمين).
  IntColumn get approvalLimitMinor =>
      integer().nullable().named('approval_limit_minor')();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// المستخدمون المحليون — 05: `app_user` «مستخدمون محليون من الإصدار الأول».
class AppUsers extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  TextColumn get login => text().unique()();

  /// بصيغة «salt:hash» — PBKDF2-HMAC-SHA256 في حزمة المجال (setup.dart).
  TextColumn get passwordHash => text().named('password_hash')();

  IntColumn get roleId =>
      integer().named('role_id').references(Roles, #id)();

  BoolColumn get isActive => boolean().named('is_active')();

  /// س211 (D-216): راية «إلزام تغيير الكلمة عند أول جلسة» — تُرفع عند
  /// الولادة بcreateUser حصراً (المدير البذري والعلماء القائمون صفر)،
  /// وفنجانها بchangeOwnPassword عند النجاح حصراً، وفرضُها بالواجهة
  /// عند التبديل (س211). عمود قاعدة البيانات الافتراضي صفر فالصفوف
  /// القائمة قبل الترحيلة v34 باقية كما هي.
  BoolColumn get mustChangePassword =>
      boolean().named('must_change_password')
          .withDefault(const Constant(false))();

  /// س227 (المرحلة صفر د3 من خارطة طريق التقرير الاستشاري بأمر المالك
  /// «ابدأ التنفيذ»): عداد محاولات الدخول الفاشلة وقفلها المتدرج —
  /// صفر يعني لا فشل بعد، والحال على صف المستخدم فتنجو بموت العملية
  /// بعقد آلة الحالتين (س212) بنمط الراية، والقفل بمستويات مغلقة
  /// (نمط مستويات الخمول D-217) عند كل عتبة خمس محاولات.
  IntColumn get failedLoginAttempts =>
      integer().withDefault(const Constant(0))
          .named('failed_login_attempts')();

  /// لحظة انتهاء القفل بالميلي ثانية (epoch) — صفر يعني غير مقفل.
  IntColumn get lockedUntil =>
      integer().withDefault(const Constant(0)).named('locked_until')();

  /// اصطلاح «كل جدول» (D-055) — نفس أعمدة roles أعلاه.
  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// جدول الأطراف — انعكاس مباشر لصف `party` في نموذج البيانات (05 §3.1)
/// بقرارات بطاقة الأطراف (D-062..D-066) والسيناريوهات المعتمدة (س-29..س-35):
///
/// - `number` يخزن نصاً كما كُتب بأصفاره («0053» تبقى 0053 — D-063)؛
///   قيد UNIQUE هنا تفرد حرفي للتخزين حصراً، أما التفرد المطبَّق بعد نزع
///   الأصفار الزائدة («0053» و«53» طرف واحد) فهو قاعدة مجال تُفحص قبل
///   الحفظ (validatePartyDraft) — فـ SQLite يفرق بين النصين وما من قيد
///   SQL يفعل ذلك بعد كتابتهما.
/// - الرقم لا يعدل بعد الحفظ (D-063) — لا مسار تحديث له في هذا الملف
///   عملاً، والبطاقة تقفل حقلَه في التعديل (س-32).
/// - منع تكرار الاسم المطابق حرفياً (D-065) قاعدة مجال حصراً — المقارنة
///   حرفية بلا تطبيع، والتطبيع للبحث حصراً (D-064).
/// - العملة معبأة دوماً بالافتراضية ولا تخزن فارغة (D-066)؛ المعرّف 1
///   هو العملة الأساسية (D-017) حتى تُبنى جدول العملات في دفعاتها —
///   الاصطلاح نفسه المعتمد لـ price_currency_id في الأصناف.
/// - حد الائتمان اختياري (F-023/س-34) — null فراغ مشروع معناه «بلا سقف».
/// - زر الحذف غير موجود أصلاً والتعطيل بطي is_active (س-33)؛ is_deleted
///   من اصطلاح «كل جدول» (D-055) يبقى للبنية لا لمسار مستخدم.
class Parties extends Table {
  // G-10 (v43 — الموجة الرابعة): مفتاح العملة الافتراضية على مستوى
  // الجدول (عرف المشكلة 14 — القيود العمودية لا تفهم REFERENCES) —
  // دائماً معرف حقيقي (D-066: لا تخزن فارغة والمعرّف 1 الأساسية)
  // وجدولها من DDL الخام فلا يُعبر بreferences() (عرف ج1).
  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (default_currency_id) REFERENCES currencies (id)',
  ];

  IntColumn get id => integer().autoIncrement()();

  TextColumn get number => text().unique()();

  TextColumn get name => text()();

  /// customer / supplier / both (05 §3.1، س-30)
  TextColumn get kind => text()();

  TextColumn get phone => text().nullable()();

  TextColumn get address => text().nullable()();

  IntColumn get defaultCurrencyId => integer().named('default_currency_id')();

  IntColumn get creditLimitBaseMinor =>
      integer().nullable().named('credit_limit_base_minor')();

  /// مدة السداد المحددة للطرف بالأيام — د6 (س175) المتابعات اليومية
  /// (س74/D-184 بلفظ المالك «الأرصدة التي تجاوزت سقفها الأعلى من
  /// حيث المبلغ أو الزمن»): السقف المبلغي حد الائتمان أعلاه والسقف
  /// الزمني هذه المدة، وnull يعني بلا مدة فلا متابعة زمنية.
  IntColumn get paymentTermDays =>
      integer().nullable().named('payment_term_days')();

  /// D-286 (س272 — الإضافة الفورية): الطرف أُنشئ عاجلاً من مستند
  /// ببطاقته الكاملة — يُوسم للمتابعة حتى يُفتح ويُحفظ فيسقط الوسم.
  BoolColumn get quickCreated =>
      boolean().named('quick_created').withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().named('is_active')();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

