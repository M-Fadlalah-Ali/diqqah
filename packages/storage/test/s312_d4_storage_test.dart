// اختبارات س312 التخزينية (د4 — طابور ما بعد الهوية المعتمد
// 2026-12-10: زر «إدراج البذور الشائعة» والتقريب لكل شريحة):
//   - ترحيلة v46: عمودا التقريب على price_tiers (بحرس pragma) والقاعدة
//     القائمة على v45 تُرحَّل بلا مساس بولادة الجدول الفارغ (D-306).
//   - الشرائح إضافةً وتعديلاً بالتقريب (الخطوة والاتجاه) والقراءة
//     تحمله — والمدقق يرفض اتجاهاً قائماً بخطوة صفر.
//   - بذور الشرائح الخمس الشائعة: الناقص حصراً (الموجود باسمه لا
//     يُمس: لا تبديل ولا نسبة ولا تفعيل) — والتكرار صفر بعدها.
//   - بذور النسب الضريبية الشائعة: الناقص حصراً كذلك.
//   - السعر الفاعل للصنف بشريحته بتقريبها (itemTierPriceMinor).
import 'dart:io';

import 'package:test/test.dart';
import 'package:path/path.dart' as p;

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:sqlite3/sqlite3.dart';

import 'test_dirs_s496.dart';

void main() {
  group('س312/v46: الترحيلة — عمودا التقريب', () {
    test('العمودان بالقاعدة الجديدة والقائمة تتطور من v45 إليهما',
        () async {
      final tempDir =
          Directory.systemTemp.createTempSync('diqqah_s312_v46_');
      addTearDown(() => deleteTempDirWithRetry(tempDir));
      final dbPath = p.join(tempDir.path, 'migrate46.db');
      // قاعدة بجيل المخطط الحالي ثم محاكاة القديمة: إسقاط العمودين
      // وختم user_version ب45 (نمط اختبار الترقية الموثق).
      final fresh = DiqqahDatabase(filePath: dbPath);
      await fresh.currenciesOf();
      await fresh.close();
      final raw = sqlite3.open(dbPath);
      raw.execute('PRAGMA foreign_keys = OFF');
      raw.execute(
          'ALTER TABLE price_tiers DROP COLUMN round_step_minor');
      raw.execute('ALTER TABLE price_tiers DROP COLUMN round_mode');
      raw.execute('PRAGMA user_version = 45');
      raw.close();

      final migrated = DiqqahDatabase(filePath: dbPath);
      addTearDown(migrated.close);
      expect(migrated.schemaVersion, DiqqahDatabase.schemaVersionValue,
          reason: 'الترقية إلى 46 تحكم الجلسة');
      final cols = (await migrated.customSelect(
              "SELECT name FROM pragma_table_info('price_tiers')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(cols, containsAll(['round_step_minor', 'round_mode']),
          reason: 'د4: عمودا التقريب نافذان بعد v46');
      expect(DiqqahDatabase.schemaVersionValue, 63); // س463: v63 (قبله س454: v60) بعرف س387
    // س408 (ج-1 — بسند س408 بعرف س387): v53 — عمود القراءة فقط
    // وجدول سجل الرقابة permission_audit_log بحارسيه.
    // (كانت v52 بسند س405: جدول القوالب voucher_templates.)
    });

    test('شريحة قائمة قبل v46 تبقى بلا تقريب كما كانت حرفاً', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      await db.customStatement(
          "INSERT INTO price_tiers (name, rate_100, is_active, uuid, "
          "created_at, updated_at, is_deleted) VALUES "
          "('جملة قديمة', 9000, 1, 'u-s312', 1, 1, 0)");
      final rows = await db.tiersOf();
      expect(rows, hasLength(1));
      expect(rows.first.roundMode, 0,
          reason: 'الاتجاه صفر «بلا» — التوافق الخلفي حرفاً');
      expect(rows.first.roundStepMinor, 0);
    });
  });

  group('س312/د4: الشرائح بالتقريب — كتابةً وقراءةً ومدققاً', () {
    test('الإضافة والتعديل يحملان الخطوة والاتجاه والقراءة تردّها',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      final id = await db.tiersAdd(
          name: 'جملة',
          rate100: 9000,
          roundStepMinor: 500,
          roundMode: 1);
      var rows = await db.tiersOf();
      expect(rows.first.roundStepMinor, 500,
          reason: 'الخطوة بوحدات الصغرى تُخزن كما كتبت');
      expect(rows.first.roundMode, 1, reason: 'الاتجاه أقرب');

      await db.tiersUpdate(
          tierId: id,
          name: 'جملة',
          rate100: 9000,
          roundStepMinor: 100,
          roundMode: 3);
      rows = await db.tiersOf();
      expect(rows.first.roundStepMinor, 100);
      expect(rows.first.roundMode, 3, reason: 'الاتجاه أدنى بعد التعديل');
    });

    test('اتجاه قائم بخطوة صفر يرفضه المدقق قبل الكتابة', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      expect(
          () => db.tiersAdd(
              name: 'جملة', rate100: 9000, roundStepMinor: 0, roundMode: 2),
          throwsA(isA<StateError>()),
          reason: '«أعلى» بخطوة صفر: تناقض — لا كتابة قبل المدقق');
      expect(await db.tiersOf(), isEmpty,
          reason: 'الرفض صادق: لا صف كتب');
    });

    test('السعر الفاعل للصنف بشريحته بتقريبها', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      final unitId = await db.insertUnit(name: 'قطعة س312');
      final itemId = await db.insertItem(
          sku: 'س312-ز',
          name: 'صنف التقريب',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 10000,
          salePriceMinor: 19999,
          priceCurrencyId: 1);
      // 19,999 × 90% = 17,999 → أقرب بخطوة 500 = 18,000.
      final tierId = await db.tiersAdd(
          name: 'جملة',
          rate100: 9000,
          roundStepMinor: 500,
          roundMode: 1);
      expect(await db.itemTierPriceMinor(itemId: itemId, tierId: tierId),
          18000,
          reason: 'د4: التقريب يسري على السعر الفاعل بالمحرك ذاته');
    });
  });

  group('س312/د4: بذور الشرائح الخمس الشائعة — الناقص حصراً', () {
    test('الجدول الفارغ: الخمس تُدرج مفعلة بلا تقريب وبلا افتراض',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      final inserted = await db.tiersInsertCommonSeeds();
      expect(inserted, 5, reason: 'القائمة الفارغة: الخمس كلهن');
      final rows = await db.tiersOf();
      expect(rows, hasLength(5));
      final byName = {for (final r in rows) r.name: r};
      expect(byName['مفرق']!.rate100, 10000);
      expect(byName['جملة']!.rate100, 9000);
      expect(byName['نصف جملة']!.rate100, 9500);
      expect(byName['خاص']!.rate100, 11000);
      expect(byName['عرض خاص']!.rate100, 8500);
      for (final r in rows) {
        expect(r.isActive, isTrue, reason: 'البذور تُدرج مفعلة');
        expect(r.roundMode, 0, reason: 'بلا تقريب — بيد المالك وحده');
      }
      expect(await db.priceTierDefaultId(), isNull,
          reason: 'البذر لا يلمس الافتراض — الصدق الأول قائم');
    });

    test('التكرار صفر — والجديدة بيد المالك لا تُمس', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      await db.tiersInsertCommonSeeds();
      expect(await db.tiersInsertCommonSeeds(), 0,
          reason: 'الخمس حاضرات: لا تكرار ولا تبديل');
      // جملة صاحبة نسبة المالك الخاصة تُترك بنسبتها لا تُبدَّل.
      await db.customStatement(
          "DELETE FROM price_tiers WHERE name = 'جملة'");
      final ownId = await db.tiersAdd(name: 'جملة', rate100: 8500);
      final inserted = await db.tiersInsertCommonSeeds();
      expect(inserted, 0, reason: 'جملة موجودة باسمه: لا بذر فوقه');
      final rows = await db.tiersOf();
      final whole = rows.firstWhere((r) => r.name == 'جملة');
      expect(whole.rate100, 8500, reason: 'نسبة المالك القائمة لم تُمس');
      expect(whole.id, ownId);
      expect(rows.where((r) => r.name == 'نصف جملة'), isNotEmpty,
          reason: 'البقية حاضرات من الدفعة الأولى');
    });
  });

  group('س312/د4: بذور النسب الضريبية الشائعة — الناقص حصراً', () {
    test('الجدول الفارغ: الثلاث تُدرج مفعلة وبلا افتراض منشأة',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      expect(await db.taxesInsertCommonSeeds(), 3);
      final rates = await db.taxesOf();
      expect(rates, hasLength(3));
      final byName = {for (final r in rates) r.name: r.rate100};
      expect(byName['ضريبة القيمة المضافة'], 1500);
      expect(byName['ضريبة مخفضة'], 500);
      expect(byName['معفى'], 0);
      expect(await db.taxDefaultRateId(), isNull,
          reason: 'البذر لا يلمس افتراض المنشأة');
      expect(await db.taxesInsertCommonSeeds(), 0,
          reason: 'التكرار صفر بعدها');
    });

    test('«معفى» القائمة بيد المالك تبقى — والبذور تُكمل حولها',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      await db.taxesAdd(name: 'معفى', rate100: 0);
      final inserted = await db.taxesInsertCommonSeeds();
      expect(inserted, 2, reason: 'الناقص حصراً: الاثنتان دون «معفى»');
      final rates = await db.taxesOf();
      expect(rates, hasLength(3));
      expect(rates.firstWhere((r) => r.name == 'ضريبة القيمة المضافة')
          .rate100, 1500);
    });
  });
}
