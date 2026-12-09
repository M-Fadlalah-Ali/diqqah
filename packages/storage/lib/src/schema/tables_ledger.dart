// نُقل حرفاً من database.dart بدفعة ب1 من خطة التقسيم D-223
// (وثيقة 17 §3 — تنفيذ 2026-12-07): نقل وتنظيم حصراً، لا سلوك
// جديد ولا تغيير مخطط ولا تغيير بالواجهة العامة. هذا الملف جزء
// مكتبة: كان جزء database.dart بدفعة ب1 ثم صار جزء مكتبة schema.dart
// الوحدة الحقيقية بدفعة ج1 من الطبقة ب (تنفيذ 2026-12-08:
// تُستورد وتُصدَّر فلا يرى مستورِد database.dart شيئاً) فلا يُستورد
// منفرداً كأي جزء، وترتيب الجداول هنا وبإخواته = الترتيب الأصلي
// حرفاً (شرط توليد المولَّد ذاته). المحتوى:
//   قلب الدفتر: الدليل والدفاتر والسنوات والفترات والقيود وأرجلها
part of 'schema.dart';

/// دليل الحسابات — 05 §3.4 `account` + 03 كاملاً: «الدليل إعداد لا كود»
/// (07 §1.6) — الصفوف تُزرع من الدليل الافتراضي المعتمد (م-10/م-11/م-13/
/// م-15) ويعدلها المالك من الشاشة دون أي برمجة، والتقارير من `type` لا
/// من الاسم أو الكود.
///
/// - الورقية وحدها تقيد (`is_leaf`) والحساب الأب يعرض مجمّع أبنائه (03 §1-2).
/// - `normal_side` مستقل عن النوع لقبول العكسية (42 مردودات المبيعات
///   income مدينها — 32/321 المسحوبات equity مدينها — 53 مردودات
///   المشتريات expense دائنها — 03 §1-4).
/// - `parent_id` يحيل بالمعرف — الأصل الهرمي من أكواد 03 كما هي.
/// - المعطل يبقى بتاريخه وأرصدته سليمة، ولا حذف لحساب له حركة (03 §1-3).
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get code => text().unique()();

  TextColumn get name => text()();

  /// asset / liability / equity / income / expense (03 §2)
  TextColumn get type => text()();

  /// debit / credit — اتجاه يزيد الرصيد الطبيعي
  TextColumn get normalSide => text().named('normal_side')();

  IntColumn get parentId => integer().nullable().named('parent_id')
      .references(Accounts, #id)();

  BoolColumn get isLeaf => boolean().named('is_leaf')();

  BoolColumn get isActive => boolean().named('is_active')();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// الدفاتر — 05 §3.4 `journal`: كل قيد يصدر عن دفتر من هذه. الخمسة
/// تُزرع منذ اليوم الأول بنيةً جاهزة (D-076 معروض) — دفاتر sales/purchase/
/// cash/stock تدخل حيز العمل مع مستنداتها في دفعاتها (الفواتير دفعة 4،
/// والصندوق دفعة 5)، و`general` قيود الدفعة (3) اليدوية.
class Journals extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get code => text().unique()();

  TextColumn get name => text()();

  /// sales / purchase / cash / stock / general (05 §3.4)
  TextColumn get kind => text()();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// السنوات المالية — 05 §3.4 `fiscal_year`: سنة ميلادية واحدة مفتوحة
/// غالباً (D-017). تُزرع سنة «الآن» عند التثبيت بأفتراضيها الشهري.
class FiscalYears extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  TextColumn get startDateText => text().named('start_date_text')();

  TextColumn get endDateText => text().named('end_date_text')();

  /// open / closed — إقفالها مع دفعة التقارير والإغلاق (6)
  TextColumn get state => text()();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// الفترات المالية — 05 §3.4 `period`: شهرية افتراضياً ويمكن أسبوعاً أو
/// ربعاً أو الاقتصار على الإقفال اليدوي (D-027). الفترة المقفلة تتجمد:
/// لا ترحيل فيها (07 §1.5) — الفحص بالمحرك (validateMoveForPosting).
class Periods extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get fiscalYearId =>
      integer().named('fiscal_year_id')
          .references(FiscalYears, #id)();

  TextColumn get startDateText => text().named('start_date_text')();

  TextColumn get endDateText => text().named('end_date_text')();

  /// open / closed
  TextColumn get state => text()();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// القيود — 05 §3.4 `move`: آلة الحالة صريحة (07 §1.2) مسودة ← مرحّل
/// بلا رجوع، وما رُحّل لا يعدل ولا يحذف أبداً (07 §1.3 — مُشغِّلات
/// القاعدة حاجزها الثاني، 07 §2.2 نمط D-067).
///
/// - `date_text` تواريخ العملية نص ISO «YYYY-MM-DD» حصراً — فرزها
///   المعجمي زمني صحيح (D-077 معروض)، والميلادي أساس التخزين حصراً (F-167).
/// - `number` نص الرقم المُصدَر — والمسودة بلا رقم («»): الترقيم لحظة
///   الترحيل حصراً فلا رقم يُصدر ولا يُعاد (07 §1.9). الصيغة الجديدة
///   D-169 «سنة رقمين + عدّاد مبطن بلا فاصل» («26000001» بعرض 6)،
///   والصادرة قبلها بصيغة «2026/000001» بيانات أعمال لا تُمسّ — فتعيش
///   القاعدة فترة انتقالية بصيغتين موثقة. الصيغة الكاملة المعروضة
///   «قيد عام …» تولّد للعرض من الرقم المخزن كما هو بformatSequenceLabel
///   (م-44 — الاسم الكامل بلا بادئة مختصرة).
/// - `period_id` يُكتب عند الترحيل بعد فحص الفترة المفتوحة — فالمسودة
///   القائمة فوق شهر مقفل تبقى معلقة لا مرحّلة.
/// - `ref_doc_type/ref_doc_id` مرجع المستند المولد للقيد (05 §2) — القيد
///   العكس يُحيل قيدَ الأصل (07 §1.3) بقيمة «move».
/// - البنية الجاهزة منذ اليوم الأول (درس D-075): لا إعادة هيكلة لاحقاً.
class Moves extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get journalId =>
      integer().named('journal_id').references(Journals, #id)();

  IntColumn get periodId => integer().nullable().named('period_id')
      .references(Periods, #id)();

  TextColumn get dateText => text().named('date_text')();

  /// draft / posted (07 §1.2)
  TextColumn get state => text()();

  TextColumn get number => text()();

  TextColumn get narration => text().nullable()();

  TextColumn get refDocType => text().nullable().named('ref_doc_type')();

  IntColumn get refDocId => integer().nullable().named('ref_doc_id')();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

/// أسطر القيود — 05 §3.4 `move_line`: الحساب ورقي حصراً، والسطر جهة
/// واحدة (مدين أو دائن) بمبالغ وحدات صغرى صحيحة (07 §2.1).
///
/// - `party_id` للذمم على حسابي السيطرة 112/211 (اصطلاح م-14).
/// - `currency_id`/`amount_minor`/`fx_rate` بنية العملات جاهزة منذ اليوم
///   الأول (07 §1.7): القيود اليدوية في م1 بالعملة الأساسية المعتمدة
///   (المعرف 1 — اصطلاح D-066/D-017) بلا سعر؛ وقيود الدولار مع مستنداتها
///   (الفواتير دفعة 4) بلقطة سعرها. `fx_rate` عدد صحيح مكبَّر (اصطلاح
///   exchange_rate في 05 §3.5).
/// - `ref_stock_move_id` الالتزام التنفيذي لربط المخزون بالدفتر (07 §3.1
///   — م-27 مؤكد): يُملأ من حركة المخزون المولدة لسطر التكلفة عند ترحيل
///   الفواتير، بلا أي إعادة هيكلة لاحقاً.
/// - لا تعديل ولا حذف ولا إدراج على أسطر قيد مرحّل — ثلاثة مُشغِّلات
///   (07 §2.2/F-055): الحاجز الثاني مختبَر لا نية موثقة.
class MoveLines extends Table {
  // G-10 (v43 — الموجة الرابعة): مفتاحا العملة وحركة المخزون على مستوى
  // الجدول (عرف مكتبة درِفت بمشكلتها رقم 14 — القيود العمودية لا تفهم
  // REFERENCES فالحدود العابرة لجداول DDL الخام تعبر هنا) — العملة
  // دائماً معرف حقيقي (الاصطلاح D-066: المعرّف 1 الأساسية وافتراضه
  // العمودي محفوظ حرفاً) وحركة المخزون الالتزام التنفيذي (07 §3.1)
  // فارغة للمسودة ومرجعاً حياً بعدها.
  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (currency_id) REFERENCES currencies (id)',
    'FOREIGN KEY (ref_stock_move_id) REFERENCES stock_moves (id)',
  ];

  IntColumn get id => integer().autoIncrement()();

  IntColumn get moveId =>
      integer().named('move_id').references(Moves, #id)();

  IntColumn get accountId =>
      integer().named('account_id').references(Accounts, #id)();

  IntColumn get debitMinor =>
      integer().withDefault(const Constant(0)).named('debit_minor')();

  IntColumn get creditMinor =>
      integer().withDefault(const Constant(0)).named('credit_minor')();

  IntColumn get partyId => integer().nullable().named('party_id')
      .references(Parties, #id)();

  IntColumn get currencyId =>
      integer().withDefault(const Constant(1)).named('currency_id')();

  IntColumn get amountMinor =>
      integer().nullable().named('amount_minor')();

  IntColumn get fxRate => integer().nullable().named('fx_rate')();

  IntColumn get refStockMoveId =>
      integer().nullable().named('ref_stock_move_id')();

  TextColumn get uuid => text()();

  IntColumn get createdAt =>
      integer().withDefault(const Constant(0)).named('created_at')();

  IntColumn get updatedAt =>
      integer().withDefault(const Constant(0)).named('updated_at')();

  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();
}

