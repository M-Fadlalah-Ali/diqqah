/// عناقيد العملة والضريبة والشريحة السعرية ومركز العملة وإعادة
/// تقييمها واستيراد أسعارها (س446 — 8-ج/ج2 بأمر المالك ببدء 8-ج):
/// أجسادها انتقلت من جسد database.dart إلى هنا بنمط ج3/ج4/ج5 القائم
/// (عرف §6-4): دوال علوية بمعامل أول `db` من نوع DiqqahDatabase
/// (العامة بسابقة ct_ والخاصة بأسمائها القائمة) — وجسد الصنف يبقي
/// جسور تفويض بالأسماء والتواقيع الحرفية فالسطح والتطبيق لا
/// يتغيران. الملتصقة بخصوصيات appMeta الخاصة بمكتبة database.dart
/// (قراءة/كتابة قيم المفاتيح) بقيت هناك بقيد بنيوي موثق. المخطط
/// مجمّد خلال التقسيم.
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'engines/vouchers.dart'
    show v_recordDocEventTx, v_cashBoxBalanceTx, v_journalIdByCodeTx,
    v_accountIdByCodeTx, v_insertMoveDraftWithinTx, v_postMoveWithinTx;

/// العملات المزروعة (F-120/D-070: الأساسية والدولار قبل م3).
Future<List<CurrencyRow>> ct_currenciesOf(DiqqahDatabase db) async {
  final rows = await db.customSelect(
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
Future<String?> ct_baseCurrencyCode(DiqqahDatabase db) async {
  final rows = await db.customSelect(
    'SELECT code FROM currencies WHERE is_base = 1 AND is_deleted = 0 '
    'ORDER BY id LIMIT 1',
  ).get();
  return rows.isEmpty ? null : rows.first.data['code'] as String;
}

/// إضافة عملة جديدة (F-120/D-194) — المدقق البنيوي في المجال
/// (validateCurrencySpec) والفحص هنا على ما خُزّن: تفرد الكود مطلق
/// بالحي والمعطل معاً لأن اللقطات التاريخية تحيل إلى الكود لا إلى
/// الصف، والحقول محفوظة كما كتبت أول مرة فلا تعديل بعد الحفظ
/// (نمط المرجع الدائم 03 §6-3).
Future<int> ct_currenciesAdd(DiqqahDatabase db, {
  required String code,
  required String name,
  required int minorUnits,
}) async {
  // س410 (ج-3 — §11-9): كتابة العملة بباب وحدتها — والقراءة فقط
  // ترفض كتابتها (امتداد حرس س408 لمسارها).
  await db.requireSessionModule('currencies', moduleLabels['currencies']!);
  // س486 (CR-3): إضافة عملة فعل «الإدارة» — ليست بيد أي حامل للوحدة.
  await db.requireSessionAction('currencies', kCurrenciesManageKey);
  final existingCodes = <String>{
    for (final r in (await db.customSelect('SELECT code FROM currencies').get()))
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
  await db.customStatement(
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
  return (await db.customSelect('SELECT last_insert_rowid() AS id').getSingle())
      .data['id'] as int;
}

/// عدّ مراجع العملة القائمة (س383 — م-0-4/CR-5): كل جدول يحمل
/// معرفها يحسب مرجعاً — والفواتير والسندات والصناديق والأطراف
/// والقيود وأسعار الأصناف **والعروض والأوامر** (كانت الأخيرتان خارج
/// الفحص فكانت عملة عليها عرض مفتوح تُعطَّل بنقرة عمياء). باب عمومي
/// يقرأه حوار التعطيل فيذكر المراجع قبل أي التزام.
Future<int> ct_currenciesReferenceCount(DiqqahDatabase db, int currencyId) async {
  var refs = 0;
  for (final (table, column) in _currencyReferenceTables) {
    final r = await db.customSelect(
      'SELECT COUNT(*) AS c FROM "$table" WHERE "$column" = ?',
      variables: [Variable.withInt(currencyId)],
    ).getSingle();
    refs += r.data['c'] as int;
  }
  return refs;
}

/// جداول مراجع العملة (س383 — م-0-4/CR-5): العروض والأوامر دخلت
/// الفحص — مستند حي بعملتها مرجع قائم كالفاتورة سواء بسواء.
const List<(String, String)> _currencyReferenceTables = [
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
Future<void> ct_currenciesDeactivate(DiqqahDatabase db, int currencyId) async {
  // س410 (ج-3 — §11-9): تعطيل العملة بباب وحدتها.
  await db.requireSessionModule('currencies', moduleLabels['currencies']!);
  // س486 (CR-3): التعطيل فعل «الإدارة» كالإضافة بعينها.
  await db.requireSessionAction('currencies', kCurrenciesManageKey);
  final cur = await db.customSelect(
    'SELECT id, is_base FROM currencies WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(currencyId)],
  ).get();
  if (cur.isEmpty) {
    throw StateError('لا عملة حية بالمعرف $currencyId');
  }
  if ((cur.first.data['is_base'] as int) == 1) {
    throw StateError('عملة الأساسية لا تُعطَّل — هي مقياس الكل (D-194)');
  }
  final refs = await ct_currenciesReferenceCount(db, currencyId);
  if (refs > 0) {
    throw StateError(
      'العملة عليها $refs مرجع قائم — التعطيل للعملات غير المستخدمة '
      'حصراً (اللقطات التاريخية تحيل إليها — D-194)',
    );
  }
  await db.customStatement(
    'UPDATE currencies SET is_deleted = 1, updated_at = ? WHERE id = ?',
    [DateTime.now().millisecondsSinceEpoch, currencyId],
  );
}

/// المعطَّلات حية للعرض (س383 — م-0-4/CR-5): كنّ يختفين بلا طريق
/// للعودة من الشاشة — فقسم المعطَّلات يقرأهن من هنا.
Future<List<CurrencyRow>> ct_currenciesDisabled(DiqqahDatabase db) async {
  final rows = await db.customSelect(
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
Future<void> ct_currenciesReactivate(DiqqahDatabase db, int currencyId) async {
  // س410 (ج-3 — §11-9): تفعيل العملة بباب وحدتها.
  await db.requireSessionModule('currencies', moduleLabels['currencies']!);
  final cur = await db.customSelect(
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
  await db.customStatement(
    'UPDATE currencies SET is_deleted = 0, updated_at = ? WHERE id = ?',
    [DateTime.now().millisecondsSinceEpoch, currencyId],
  );
}

/// تسجيل سعر صرف يومي (F-121/D-194) — المدقق في المجال (السعر
/// المكبَّر موجب والتاريخ ISO صالح غير مستقبل والعملة ليست الأساسية)
/// والفحص هنا على ما خُزّن: العملة حية واليوم بلا سجل سابق — فاليوم
/// المسجل لا يقبل ثانية والسجل المحفوظ لا يُعدل ولا يُحذف إطلاقاً
/// (التجميد نمط F-140 بطبقة القاعدة).
Future<int> ct_exchangeRateRecord(DiqqahDatabase db, {
  required int currencyId,
  required String date,
  required int rateToBase,
}) async {
  // س410 (ج-3 — §11-9): تسجيل سعر الصرف بباب وحدة العملات — والقراءة
  // فقط ترفضه (امتداد حرس س408 لمساره).
  await db.requireSessionModule('currencies', moduleLabels['currencies']!);
  // س486 (CR-3): السعر لا يُعدَّل ولا يُحذف — فتسجيله قرار مالي مستقل.
  await db.requireSessionAction('currencies', kCurrenciesRateKey);
  final cur = await db.customSelect(
    'SELECT is_base FROM currencies WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(currencyId)],
  ).get();
  if (cur.isEmpty) {
    throw StateError('لا عملة حية بالمعرف $currencyId');
  }
  // CU-3 (م10): آخر سعر مسجّل للعملة — به يَحرس المدققُ خطأَ الخانة
  // (15000 بدل 1500) فلا يدخل الدفتر سعرٌ ينزاح بعشرة أضعاف عن آخره.
  final prev = await db.customSelect(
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
  final dup = await db.customSelect(
    'SELECT id FROM exchange_rate WHERE currency_id = ? AND date = ?',
    variables: [Variable.withInt(currencyId), Variable.withString(day)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError(
      'سعر هذا اليوم محفوظ سابقاً — لا تعديل لسعر محفوظ أبداً (F-121)',
    );
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.customStatement(
    'INSERT INTO exchange_rate (currency_id, date, rate_to_base, uuid, '
    'created_at, updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, 0)',
    [currencyId, day, rateToBase, const Uuid().v4(), now, now],
  );
  return (await db.customSelect('SELECT last_insert_rowid() AS id').getSingle())
      .data['id'] as int;
}

/// أسعار عملة محفوظة — الأحدث أولاً (F-121).
Future<List<ExchangeRateEntry>> ct_exchangeRatesOf(DiqqahDatabase db, int currencyId) async {
  final rows = await db.customSelect(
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
Future<ExchangeRateEntry?> ct_latestExchangeRate(DiqqahDatabase db, int currencyId) async {
  final rows = await ct_exchangeRatesOf(db, currencyId);
  return rows.isEmpty ? null : rows.first;
}

/// النسب الحية — المفعلة أولاً ثم المعطلة (ترتيب العرض بالإعدادات)،
/// وكل نسبة بمعرفها واسمها ونسبتها المخزنة ×100.
Future<List<TaxRateRow>> ct_taxesOf(DiqqahDatabase db) async {
  final rows = await db.customSelect(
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
Future<int> ct_taxesAdd(DiqqahDatabase db, {required String name, required int rate100}) async {
  final errors = validateTaxRateDraft(TaxRateDraft(
    name: name,
    rate100: rate100,
  ));
  if (errors.isNotEmpty) {
    throw StateError('نسبة غير سليمة — ${errors.first.runtimeType}');
  }
  final dup = await db.customSelect(
    'SELECT id FROM taxes WHERE name = ? AND is_deleted = 0',
    variables: [Variable.withString(name.trim())],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم النسبة محفوظ سابقاً — لسان النسبة لا يتكرر');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.customStatement(
    'INSERT INTO taxes (name, rate_100, is_active, uuid, created_at, '
    'updated_at, is_deleted) VALUES (?, ?, 1, ?, ?, ?, 0)',
    [name.trim(), rate100, const Uuid().v4(), now, now],
  );
  return (await db.customSelect('SELECT last_insert_rowid() AS id').getSingle())
      .data['id'] as int;
}

/// تعديل نسبة (اسمها ونسبتها) — المرجع نفسه يُعدّل (الأسطر المرحّلة
/// لقطتها على أسطرها فلا يمسها التعديل — عكس أسعار الصرف المجمدة)،
/// والاسم الجديد يتفرّد كإضافة جديدة (بلا صفه هو).
Future<void> ct_taxesUpdate(DiqqahDatabase db, {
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
  final dup = await db.customSelect(
    'SELECT id FROM taxes WHERE name = ? AND is_deleted = 0 AND id <> ?',
    variables: [Variable.withString(name.trim()), Variable.withInt(taxId)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم النسبة محفوظ سابقاً — لسان النسبة لا يتكرر');
  }
  await db.customStatement(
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
Future<int> ct_taxesInsertCommonSeeds(DiqqahDatabase db) async {
  return db.transaction(() async {
    var inserted = 0;
    for (final seed in kCommonTaxRateSeeds) {
      final existing = await db.customSelect(
        'SELECT id FROM taxes WHERE name = ? AND is_deleted = 0',
        variables: [Variable.withString(seed.name)],
      ).get();
      if (existing.isNotEmpty) continue;
      final errors = validateTaxRateDraft(seed);
      if (errors.isNotEmpty) {
        throw StateError('بذرة نسبة غير سليمة — ${errors.first.runtimeType}');
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement(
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
Future<void> ct_taxesSetActive(DiqqahDatabase db, {
  required int taxId,
  required bool active,
}) async {
  final row = await db.customSelect(
    'SELECT id FROM taxes WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(taxId)],
  ).get();
  if (row.isEmpty) {
    throw StateError('لا نسبة حية بالمعرف $taxId');
  }
  if (!active) {
    final def = await db.taxDefaultRateId();
    if (def == taxId) {
      throw StateError(
          'النسبة افتراض المنشأة الجاري — ارفع الافتراض أو بدّله قبل تعطيلها');
    }
  }
  await db.customStatement(
    'UPDATE taxes SET is_active = ?, updated_at = ? WHERE id = ?',
    [active ? 1 : 0, DateTime.now().millisecondsSinceEpoch, taxId],
  );
}

/// نسبة الصنف الفاعلة (D-305) — تخصيص الصنف يتجاوز افتراض المنشأة:
/// يعيد نسبة الصنف الحية المفعلة، وإلا الافتراض، وإلا null (الغائب
/// الصادق — السطر يولد بنسبة صفر كما كان القائم D-306).
Future<int?> ct_itemEffectiveTaxId(DiqqahDatabase db, {required int itemId}) async {
  final own = await db.customSelect(
    "SELECT t.id AS id FROM items i JOIN taxes t ON t.id = i.default_tax_id "
    'WHERE i.id = ? AND i.is_deleted = 0 '
    'AND t.is_deleted = 0 AND t.is_active = 1',
    variables: [Variable.withInt(itemId)],
  ).get();
  if (own.isNotEmpty) return own.first.data['id'] as int;
  return db.taxDefaultRateId();
}

/// معلومات النسبة بمعرفها — لسان البطاقة والسطر (null للغائب).
Future<TaxRateRow?> ct_taxRateById(DiqqahDatabase db, int taxId) async {
  final rows = await db.customSelect(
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

/// الشرائح الحية — المفعلة أولاً ثم المعطلة (ترتيب العرض بالإعدادات)،
/// وكل شريحة بمعرفها واسمها ونسبتها المخزنة ×100 من سعر الأساس
/// وتقريبها (د4 س312: الخطوة والاتجاه — صفر بلا تقريب).
Future<List<PriceTierRow>> ct_tiersOf(DiqqahDatabase db) async {
  final rows = await db.customSelect(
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
Future<int> ct_tiersAdd(DiqqahDatabase db, {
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
  final dup = await db.customSelect(
    'SELECT id FROM price_tiers WHERE name = ? AND is_deleted = 0',
    variables: [Variable.withString(name.trim())],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم الشريحة محفوظ سابقاً — لسان الشريحة لا يتكرر');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.customStatement(
    'INSERT INTO price_tiers (name, rate_100, round_step_minor, '
    'round_mode, is_active, uuid, created_at, updated_at, is_deleted) '
    'VALUES (?, ?, ?, ?, 1, ?, ?, ?, 0)',
    [name.trim(), rate100, roundStepMinor, roundMode, const Uuid().v4(), now, now],
  );
  return (await db.customSelect('SELECT last_insert_rowid() AS id').getSingle())
      .data['id'] as int;
}

/// تعديل شريحة (اسمها ونسبتها) — المرجع نفسه يُعدّل (أسطر الفواتير
/// أسعارها لقطاتها فلا يمسها التعديل — «مرجع يُعرَّف لا يجمَّد» عين
/// عرف الضريبة)، والاسم الجديد يتفرّد كإضافة جديدة (بلا صفه هو).
Future<void> ct_tiersUpdate(DiqqahDatabase db, {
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
  final dup = await db.customSelect(
    'SELECT id FROM price_tiers WHERE name = ? AND is_deleted = 0 '
    'AND id <> ?',
    variables: [Variable.withString(name.trim()), Variable.withInt(tierId)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم الشريحة محفوظ سابقاً — لسان الشريحة لا يتكرر');
  }
  await db.customStatement(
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
Future<int> ct_tiersInsertCommonSeeds(DiqqahDatabase db) async {
  return db.transaction(() async {
    var inserted = 0;
    for (final seed in kCommonPriceTierSeeds) {
      final existing = await db.customSelect(
        'SELECT id FROM price_tiers WHERE name = ? AND is_deleted = 0',
        variables: [Variable.withString(seed.name)],
      ).get();
      if (existing.isNotEmpty) continue;
      final errors = validatePriceTierDraft(seed);
      if (errors.isNotEmpty) {
        throw StateError('بذرة شريحة غير سليمة — ${errors.first.runtimeType}');
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement(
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
Future<void> ct_tiersSetActive(DiqqahDatabase db, {
  required int tierId,
  required bool active,
}) async {
  final row = await db.customSelect(
    'SELECT id FROM price_tiers WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(tierId)],
  ).get();
  if (row.isEmpty) {
    throw StateError('لا شريحة حية بالمعرف $tierId');
  }
  if (!active) {
    final def = await db.priceTierDefaultId();
    if (def == tierId) {
      throw StateError(
          'الشريحة افتراض المنشأة الجاري — ارفع الافتراض أو بدّله قبل تعطيلها');
    }
  }
  await db.customStatement(
    'UPDATE price_tiers SET is_active = ?, updated_at = ? WHERE id = ?',
    [active ? 1 : 0, DateTime.now().millisecondsSinceEpoch, tierId],
  );
}

/// تجاوزات صنف بعينه (الوضع المختلط D-308: «والبطاقة تتجاوز بسعر
/// مطلق لصنفٍ بعينه») — خريطة tierId ← السعر المطلق للصنف الواحد.
Future<Map<int, int>> ct_itemTierPriceOverridesOf(DiqqahDatabase db, {required int itemId}) async {
  final rows = await db.customSelect(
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
Future<Map<int, Map<int, int>>> ct_itemTierPriceOverrides(DiqqahDatabase db) async {
  final rows = await db.customSelect(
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
Future<void> ct_setItemTierPrice(DiqqahDatabase db, {
    required int itemId,
    required int tierId,
    int? priceMinor,
}) async {
  final liveTier = await db.customSelect(
    'SELECT id FROM price_tiers WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(tierId)],
  ).get();
  if (liveTier.isEmpty) {
    throw StateError('لا شريحة حية بالمعرف $tierId');
  }
  final liveItem = await db.customSelect(
    'SELECT id FROM items WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(itemId)],
  ).get();
  if (liveItem.isEmpty) {
    throw StateError('لا صنف حي بالمعرف $itemId');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  if (priceMinor == null || priceMinor <= 0) {
    // محو التجاوز — الاشتقاق من الأساس يعود (البطاقة تُخلي سبيلها).
    await db.customStatement(
      'UPDATE item_tier_prices SET is_deleted = 1, updated_at = ? '
      'WHERE item_id = ? AND tier_id = ? AND is_deleted = 0',
      [now, itemId, tierId],
    );
    return;
  }
  final existing = await db.customSelect(
    'SELECT id FROM item_tier_prices WHERE item_id = ? AND tier_id = ? '
    'AND is_deleted = 0',
    variables: [Variable.withInt(itemId), Variable.withInt(tierId)],
  ).get();
  if (existing.isEmpty) {
    await db.customStatement(
      'INSERT INTO item_tier_prices (item_id, tier_id, price_minor, '
      'uuid, created_at, updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, 0)',
      [itemId, tierId, priceMinor, const Uuid().v4(), now, now],
    );
  } else {
    await db.customStatement(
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
Future<int?> ct_itemTierPriceMinor(DiqqahDatabase db, {
    required int itemId,
    required int tierId,
}) async {
  final rows = await db.customSelect(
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
  final tier = await db.customSelect(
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
Future<List<CurrencyPositionInput>> ct_currencyPositions(DiqqahDatabase db) async {
  final currencies = await db.customSelect(
    'SELECT id, code, name, is_base FROM currencies '
    'WHERE is_deleted = 0 ORDER BY id',
  ).get();
  final rows = <CurrencyPositionInput>[];
  for (final c in currencies) {
    final cid = c.data['id'] as int;
    final boxes = await db.customSelect(
      'SELECT id FROM cash_boxes WHERE currency_id = ? '
      'AND is_deleted = 0 ORDER BY id',
      variables: [Variable.withInt(cid)],
    ).get();
    var boxesBase = 0;
    for (final b in boxes) {
      boxesBase += await v_cashBoxBalanceTx(db, b.data['id'] as int);
    }
    // ن-37 (س324 — كلود 23/CU-1): لا جمع المدين مع الدائن مع النقد —
    // الاستعلام يفكّ المفتوح باتجاهه: البيع ومردوده للمستحق لك (مطروداً
    // منه) والشراء ومردوده للمستحق عليك (مطروداً منه) — فالمردود يخصم
    // لا يضاف (كان يُضاف بإشارة موجبة مع الجميع فسد الرقم).
    final open = await db.customSelect(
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
    final rate = await ct_latestExchangeRate(db, cid);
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

/// خام صندوق بعملة أجنبية: موضعه الأصلي بحركاته الداخلة والخارجة
/// بلسان عملته (تعديلات التقييم خارجة منه) وقيمته الدفترية بالأساس
/// (حركاته كلها متضمنة التعديلات) — والافتتاحي بالأساس حصراً خارج
/// الحساب (لا أصلي له — حدٌّ صادق موثق بسجل العمل).
Future<List<FxRevalBoxInput>> _fxRevalBoxInputs(DiqqahDatabase db, int currencyId) async {
  final rows = await db.customSelect(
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
Future<List<FxRevalPartyInput>> _fxRevalPartyInputs(DiqqahDatabase db, int currencyId) async {
  final rows = await db.customSelect(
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
Future<int> ct_importExchangeRates(DiqqahDatabase db, {
  required int currencyId,
  required List<ExchangeRateCsvRow> rows,
}) async {
  // باب وحدة العملات ذاته (س410 — ج-3): القراءة فقط ترفض الاستيراد.
  await db.requireSessionModule('currencies', moduleLabels['currencies']!);
  final cur = await db.customSelect(
    'SELECT is_base FROM currencies WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(currencyId)],
  ).get();
  if (cur.isEmpty) {
    throw StateError('لا عملة حية بالمعرف $currencyId');
  }
  final isBase = (cur.first.data['is_base'] as int) == 1;
  // CU-3 (م10): آخر سعر محفوظ حرساً واحداً لكل الصفوف — كما يفعل
  // التسجيل اليدوي بلقطته (نفس عين السابق لا «أحدث صف بالملف»).
  final prev = await ct_latestExchangeRate(db, currencyId);
  return db.transaction(() async {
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
      final dup = await db.customSelect(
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
      await db.customStatement(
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
Future<List<FxRevalCurrencyReport>> ct_fxRevaluationPreview(DiqqahDatabase db) async {
  final currencies = await db.customSelect(
      'SELECT id, code FROM currencies WHERE is_base = 0 AND is_deleted = 0 '
      'ORDER BY id').get();
  final reports = <FxRevalCurrencyReport>[];
  for (final c in currencies) {
    final cid = c.data['id'] as int;
    final rate = await ct_latestExchangeRate(db, cid);
    reports.add(computeFxRevalCurrency(FxRevalCurrencyInput(
      currencyId: cid,
      code: c.data['code'] as String,
      rateToBase: rate?.rateToBase,
      rateDate: rate?.date,
      boxes: await _fxRevalBoxInputs(db, cid),
      parties: await _fxRevalPartyInputs(db, cid),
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
Future<List<int>> ct_postFxRevaluation(DiqqahDatabase db) async {
  return db.transaction(() async {
    final dateText = todayIsoDate();
    final period = findPeriodForDate(await db.ledgerPeriods(), dateText);
    if (period == null) {
      throw StateError('لا فترة حاضنة لتاريخ إعادة التقييم $dateText');
    }
    if (!period.isOpen) {
      throw StateError('فترة تاريخ إعادة التقييم $dateText مقفلة');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final journalId = await v_journalIdByCodeTx(db, 'cash');
    final acc44 = await v_accountIdByCodeTx(db, '44');
    final acc55 = await v_accountIdByCodeTx(db, '55');
    final acc112 = await v_accountIdByCodeTx(db, '112');
    final acc211 = await v_accountIdByCodeTx(db, '211');
    final posted = <int>[];
    for (final r in await ct_fxRevaluationPreview(db)) {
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
      await db.customStatement(
        'INSERT INTO fx_revaluations (currency_id, reval_date, rate_to_base, '
        'move_id, uuid, created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, NULL, ?, ?, ?, 0)',
        [r.currencyId, dateText, r.rateToBase!, const Uuid().v4(), now, now],
      );
      final revalId =
          (await db.customSelect('SELECT last_insert_rowid() AS id').getSingle())
              .data['id'] as int;
      final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
        journalId: journalId,
        dateText: dateText,
        narration: 'إعادة تقييم ${r.code} بلقطة ${r.rateDate}',
        refDocType: 'fx_reval',
        refDocId: revalId,
        lines: lines,
      ));
      await v_postMoveWithinTx(db, moveId, sequenceKind: 'move_cash');
      await db.customStatement(
          'UPDATE fx_revaluations SET move_id = ? WHERE id = ?',
          [moveId, revalId]);
      // حركات تعديل الصناديق: الأصلي صفرٌ (لا نقد أصلي تحرك — تقييم
      // لا مال) والمكافئ الأساسي هو الفرق ذاته — بمرجع السجل.
      for (final b in r.boxLines) {
        await db.customStatement(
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
      await v_recordDocEventTx(db,
          entityType: 'fx_reval',
          table: 'fx_revaluations',
          entityId: revalId,
          action: 'posted');
      posted.add(revalId);
    }
    return posted;
  });
}
