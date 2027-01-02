// اختبارات G-10 (الموجة الرابعة — المفاتيح الأجنبية بدفعة مخطط
// مستقلة v43 بقرار المالك الموثق س279/س280 — وثيقة 17 §5):
//
// 1. الالتزام الحي: PRAGMA foreign_keys مفعّل عند كل افتتاح — الكتابة
//    بمرجع مكسور مرفوضة، وحذف الأب ذي الأبناء مرفوض (بلا حذف متسلسل
//    حرفاً — الافتراضي NO ACTION حمايةً لا تدميراً)، والعمود الفارغ
//    (NULL) يمر — والمسار التشغيلي القائم (حذف مسودة الابن ثم الأب)
//    سليم كما كان.
// 2. الترحيلة v43 نفسها: قاعدة قائمة تُرقّى — البيانات محفوظة صفّاً
//    بصف، والمفاتيح حاضرة بالمخطط (foreign_key_check نظيفة على
//    البيانات السليمة)، وتسلسل AUTOINCREMENT محفوظ (لا يُستهلك معرف
//    صف حُذف فيزيائياً).
// 3. مسح اليتامى أولاً: اليتيم القديم (إن وُجد) يُكشف ويُوثق بسجل
//    الأخطاء DQ-1126 — ولا يُحذف أبداً (الترحيلة تمضي والقائم يبقى)
//    والكتابات الجديدة بعده محكومة كذلك.
//
// نمط «تخفيض user_version يحاكي قاعدة قائمة» عرف upgrade_snapshot_test
// (س166/p3) — تُبنى القاعدة بمخطط اليوم ثم يُخفض رقمها فتُفتح
// فترقّي حقيقياً بكل خطواتها.
import 'dart:io';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:sqlite3/sqlite3.dart' as raw3;
import 'package:test/test.dart';

import 'test_dirs_s496.dart';

void main() {
  test('الالتزام الحي: PRAGMA foreign_keys مفعّل عند الافتتاح', () async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.deviceId();
    final row = await db
        .customSelect('PRAGMA foreign_keys').getSingle();
    expect((row.data['foreign_keys'] as num).toInt(), 1,
        reason: 'المفاتيح بلا التزام سلوكي مجرد إعلان — والتفعيل عقد v43');
  });

  test('الكتابة بمرجع مكسور مرفوضة، وحذف الأب ذي الأبناء مرفوض', () async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.deviceId();
    // صنف حقيقي عبر مسار التشغيل (وحدة ثم صنف) — البذر لا يزرع أصنافاً
    final unitId = await db.insertUnit(name: 'قطعة G10');
    final itemId = await db.insertItem(
        sku: 'G10-SKU-1',
        name: 'صنف اختبار المفاتيح',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 100,
        salePriceMinor: 150,
        priceCurrencyId: 1);
    final invoiceId = await db.customInsert(
        'INSERT INTO invoices (kind, number, invoice_date, currency_id, '
        'fx_rate, state, uuid) VALUES '
        "('sale', 'G10-1', '2026-01-05', 1, 1000000, 'draft', 'g10-uuid-1')");
    // (أ) الابن بلا أب — مرفوض
    await expectLater(
      db.customStatement(
          'INSERT INTO invoice_lines (invoice_id, item_id, unit_id, qty, '
          'qty_base, uuid) VALUES (999999, ?, 1, 1, 1, \'g10-uuid-2\')',
          [itemId]),
      throwsA(predicate((Object e) =>
          e.toString().contains('FOREIGN KEY constraint failed'))),
      reason: 'مفتاح بلا التزام إعلان لا حماية',
    );
    // (ب) الأب ذو الأبناء — حذفه مرفوض (بلا حذف متسلسل حرفاً)
    await db.customStatement(
        'INSERT INTO invoice_lines (invoice_id, item_id, unit_id, qty, '
        'qty_base, uuid) VALUES (?, ?, 1, 1, 1, \'g10-uuid-3\')',
        [invoiceId, itemId]);
    await expectLater(
      db.customStatement('DELETE FROM invoices WHERE id = ?', [invoiceId]),
      throwsA(predicate((Object e) =>
          e.toString().contains('FOREIGN KEY constraint failed'))),
      reason: 'لا حذف متسلسل — الحماية لا التدمير (قرار المالك حرفاً)',
    );
    // (ج) المسار التشغيلي القائم: الابن أولاً ثم الأب — يعمل
    await db.customStatement(
        'DELETE FROM invoice_lines WHERE invoice_id = ?', [invoiceId]);
    await db.customStatement('DELETE FROM invoices WHERE id = ?', [invoiceId]);
    final left = await db.customSelect(
        'SELECT COUNT(*) AS n FROM invoices').getSingle();
    expect((left.data['n'] as num).toInt(), 0);
  });

  test('العمود الفارغ NULL يمر — الطرف الفارغ مشروع بالفواتير', () async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.deviceId();
    final invoiceId = await db.customInsert(
        'INSERT INTO invoices (kind, number, party_id, invoice_date, '
        'currency_id, fx_rate, state, uuid) VALUES '
        "('sale', 'G10-2', NULL, '2026-01-05', 1, 1000000, 'draft', "
        "'g10-uuid-4')");
    expect(invoiceId, greaterThan(0),
        reason: 'NULL مرجع مشروع — المفتاح لا يفحص الفارغ');
  });

  test('الترحيلة v43: قاعدة قائمة تُرقّى والبيانات والمفاتيح والتسلسل '
      'محفوظة', () async {
    final tmp = Directory.systemTemp.createTempSync('diqqah_g10_v43');
    addTearDown(() => deleteTempDirWithRetry(tmp));
    final path = '${tmp.path}/upgrade.db';
    // (1) قاعدة كاملة المخطط ثم تخفيض الرقم لمحاكاة قاعدة قائمة
    final seed = DiqqahDatabase(filePath: path);
    await seed.deviceId();
    await seed.close();
    final raw = raw3.sqlite3.open(path);
    try {
      raw.execute('PRAGMA user_version = 42');
    } finally {
      raw.close();
    }
    // (2) فتح ترقية حقيقية: 42→43 يجري بالترحيلة ذاتها
    final db = DiqqahDatabase(filePath: path);
    addTearDown(db.close);
    expect(db.schemaVersion, DiqqahDatabase.schemaVersionValue);
    await db.customSelect('SELECT 1').get();
    // (3) البيانات محفوظة: البذر القائم (دليل الحسابات) كامل
    final accounts = await db
        .customSelect('SELECT COUNT(*) AS n FROM accounts').getSingle();
    expect((accounts.data['n'] as num).toInt(), greaterThanOrEqualTo(59));
    // (4) المفاتيح حاضرة: فحص التكامل نظيف على القاعدة السليمة
    final viol = await db
        .customSelect('PRAGMA foreign_key_check').get();
    expect(viol, isEmpty,
        reason: 'قاعدة سليمة يجب ألا تحمل أي خرق بعد الترقية');
    // (5) المفاتيح مفعلة حية بعد الترقية
    final fk = await db
        .customSelect('PRAGMA foreign_keys').getSingle();
    expect((fk.data['foreign_keys'] as num).toInt(), 1);
    // (6) التسلسل محفوظ: الكتابة التالية تتجاوز المعرفات المستهلكة
    final before = await db.customSelect(
        "SELECT seq FROM sqlite_sequence WHERE name = 'invoices'")
        .getSingleOrNull();
    final next = await db.customInsert(
        'INSERT INTO invoices (kind, number, invoice_date, currency_id, '
        'fx_rate, state, uuid) VALUES '
        "('sale', 'G10-3', '2026-01-05', 1, 1000000, 'draft', 'g10-uuid-5')");
    if (before != null) {
      expect(next, greaterThan((before.data['seq'] as num).toInt()),
          reason: 'إعادة البناء لا تعيد استهلاك المعرفات');
    }
    await db.customStatement('DELETE FROM invoices WHERE id = ?', [next]);
  });

  test('مسح اليتامى أولاً: اليتيم يُوثق DQ-1126 ولا يُحذف أبداً', () async {
    final tmp = Directory.systemTemp.createTempSync('diqqah_g10_orphan');
    addTearDown(() => deleteTempDirWithRetry(tmp));
    final path = '${tmp.path}/orphan.db';
    // قاعدة كاملة المخطط — ثم تخفيض وزرع يتيم نصاً خاماً (مسار
    // الاختبار وحده: الكتابة الحية بمرجع مكسور صارت مستحيلة بعد v43
    // — فيُزرع اليتيم قبل الترقية حيث الالتزام مطفأ عن قصد).
    final seed = DiqqahDatabase(filePath: path);
    await seed.deviceId();
    await seed.close();
    final seedDb = DiqqahDatabase(filePath: path);
    await seedDb.deviceId();
    final uId = await seedDb.insertUnit(name: 'قطعة يتيم G10');
    final itId = await seedDb.insertItem(
        sku: 'G10-SKU-ORPHAN',
        name: 'صنف اليتيم',
        kind: 'good',
        baseUnitId: uId,
        purchasePriceMinor: 10,
        salePriceMinor: 15,
        priceCurrencyId: 1);
    await seedDb.close();
    final raw = raw3.sqlite3.open(path);
    try {
      raw.execute('PRAGMA user_version = 42');
      final stmt = raw.prepare(
          "INSERT INTO invoice_lines (invoice_id, item_id, unit_id, qty, "
          "qty_base, uuid) "
          "VALUES (424242, ?, 1, 1, 1, 'g10-orphan-line')");
      stmt.execute([itId]);
      stmt.dispose();
    } finally {
      raw.close();
    }
    // الترقية تمضي — لا رفض لليتيم (لا حذف في الدفعة إطلاقاً)
    final db = DiqqahDatabase(filePath: path);
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    // اليتيم باقٍ حرفاً — لم يُحذف ولم يُعدل
    final orphan = await db.customSelect(
        "SELECT COUNT(*) AS n FROM invoice_lines "
        "WHERE uuid = 'g10-orphan-line'").getSingle();
    expect((orphan.data['n'] as num).toInt(), 1,
        reason: 'لا حذف متسلسل — اليتيم القائم يبقى (قرار المالك)');
    // والمسح الموثق: DQ-1126 بسجل الأخطاء بسياقه — والقراءة بالمفكوك
    // (recentErrors يفك ختم p3 — البحث الخام على النص المختوم مستحيل)
    final errors = await db.recentErrors();
    final scan = errors.where((r) => r['code'] == 'DQ-1126').toList();
    expect(scan, isNotEmpty, reason: 'المسح أولاً — توثيق لا رفض');
    expect(scan.first['context'], 'invoice_lines.invoice_id=1',
        reason: 'السياق يسمّي العلاقة اليتيمة بعينها');
    // والكتابات الجديدة بعده محكومة كذلك (الالتزام الحي قائم)
    await expectLater(
      db.customStatement(
          "INSERT INTO invoice_lines (invoice_id, item_id, unit_id, qty, "
          "qty_base, uuid) VALUES (777777, 1, 1, 1, 1, 'g10-bad-after')"),
      throwsA(predicate((Object e) =>
          e.toString().contains('FOREIGN KEY constraint failed'))),
    );
  });
}
