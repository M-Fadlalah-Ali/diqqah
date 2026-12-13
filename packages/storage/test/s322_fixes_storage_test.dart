// اختبارات س322 التخزينية (موجة «ثانياً» — المكاسب السريعة من تصحيحات
// المراجعة المستقلة الموحدة v2.00 — عرف بوابات المستشار: اختبار فاشل
// أولاً ثم إصلاح):
//   - ن-06 (متوسطة، التقاء مصدرين): الميزانية بعد الإقفال كانت تُسقط
//     حركات يوم الافتتاح نفسه (`date_text > ?1` مع أسطر الافتتاحية
//     وحدها قاعدة) — فأي قيد مرحّل آخر بتاريخ 1/1 (فاتورة أول يوم،
//     وهو تاريخ شائع) يختفي من الميزانية مع بقائه في الدخل وميزان
//     المراجعة. البوابة هنا: دلتا الميزانية `>=` مع استثناء قيد
//     الافتتاحية بمعرّفه لا بتاريخه.
//   - ن-07 (متوسطة توثيقية): فوهة «غير مستحق» كانت تبتلع المستحق
//     اليوم (daysOver==0 يقع في أول فوهة متأخرة) خلافاً للقرار المعتمد
//     D-149 (portal-b15 §24: «ومن استحقاقه اليوم أو بعده فوهة غير
//     المستحق»). البوابة هنا: فاتورة مستحقة اليوم تقع في فوهة
//     «غير مستحق» لا في «حتى 30 يوماً».
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sql;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  late DiqqahDatabase db;
  late int yearId;
  late String yearName;
  late int nextYear;
  late int generalJournalId;
  late int cashAccount;
  late int revenueAccount;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    final yearRows = await db
        .customSelect('SELECT id, name FROM fiscal_years')
        .getSingle();
    yearId = yearRows.data['id'] as int;
    yearName = yearRows.data['name'] as String;
    nextYear = int.parse(yearName) + 1;
    generalJournalId = (await db.customSelect(
      "SELECT id FROM journals WHERE code = 'general'",
    ).getSingle()).data['id'] as int;

    Future<int> accountByCode(String code) async => (await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString(code)],
    ).getSingle()).data['id'] as int;

    cashAccount = await accountByCode('1111');
    revenueAccount = await accountByCode('411');
  });

  tearDown(() => db.close());

  /// قيد يدوي مرحّل: صندوق مدين / إيراد دائن.
  Future<void> postIncomeMove(int amount, String date) async {
    final draftId = await db.createMoveDraft(
      journalId: generalJournalId,
      dateText: date,
      narration: 'إيراد نقدي $amount بتاريخ $date',
      lines: [
        MoveLineDraft(accountId: cashAccount, debitMinor: amount),
        MoveLineDraft(accountId: revenueAccount, creditMinor: amount),
      ],
    );
    await db.postMove(draftId);
  }

  group('ن-06: الميزانية بعد الإقفال لا تُسقط حركات يوم الافتتاح', () {
    test('البوابة — قيد مرحّل بتاريخ يوم الافتتاحية ذاته يظهر في '
        'الميزانية اللاحقة (مع الافتتاحية مستثناة بمعرّفها)', () async {
      // سنة مؤهلة للإقفال: إيراد مرحّل 100,000.
      await postIncomeMove(100000, '$yearName-06-10');
      final periods = await db.ledgerPeriods();
      for (final period in periods) {
        await db.closePeriod(period.id, draftsConfirmed: true);
      }
      final result = await db.fiscalYearClose(yearId);
      expect(result.openingMoveId, isNotNull);
      final openingMoveId = result.openingMoveId!;

      // قيد مرحّل آخر بتاريخ يوم الافتتاحية نفسه (1/1) — إيراد 40,000:
      // تاريخ شائع فعلاً (فاتورة أول يوم من السنة).
      await postIncomeMove(40000, '$nextYear-01-01');

      final sheet = await db.balanceSheetReport(asOfText: '$nextYear-06-30');
      final cash = sheet.assetRows.singleWhere((r) => r.code == '1111');
      // الافتتاحية 100,000 + قيد يوم الافتتاح 40,000 = 140,000.
      // الأصل (العلّة): `>` يُسقط قيد 1/1 كله فيظهر 100,000 فقط.
      expect(cash.magnitudeMinor, 140000,
          reason: 'ن-06: حركة يوم الافتتاح (غير الافتتاحية) يجب أن '
              'تدخل دلتا الميزانية — الافتتاحية وحدها تُستثنى بمعرّفها');
      expect(sheet.currentResultMinor, 40000,
          reason: 'قائمة الدخل تعدّه — فالميزانية لا بد أن تطابق');

      // التوازن: 140,000 أصولاً مقابل 100,000 حقوق مقتفاة + 40,000
      // نتيجة جارية.
      expect(sheet.totalLiabilitiesMinor, 0);
      final retained = sheet.equityRows
          .singleWhere((r) => r.code == '331')
          .magnitudeMinor;
      expect(retained, 100000);
      expect(sheet.isBalanced, isTrue,
          reason: 'المعادلة بعد إدخال حركة يوم الافتتاح يجب أن تستقيم');

      // والافتتاحية ذاتها لم تُعد جمعها مرتين (استثناء بالمعرّف لا
      // بالتاريخ): 1111 = 140,000 لا 240,000.
      expect(cash.magnitudeMinor, isNot(240000));
      expect(openingMoveId, greaterThan(0));
    });
  });

  group('ن-07: المستحق اليوم في فوهة «غير مستحق» (D-149)', () {
    test('البوابة — فاتورة استحقاقها اليوم (daysOver==0) فوهتها صفر '
        'لا أول فوهة متأخرة', () async {
      final today = DateTime.now();
      final todayText =
          '${today.year}-${today.month.toString().padLeft(2, '0')}'
          '-${today.day.toString().padLeft(2, '0')}';
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'N07-100',
          name: 'صنف فوهة الاستحقاق',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 25000,
          salePriceMinor: 15000,
          priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0001', name: 'عميل الاستحقاق', kind: 'customer',
          defaultCurrencyId: 1);
      final supplierId = await db.insertParty(
          number: '0002', name: 'مورد الاستحقاق', kind: 'supplier',
          defaultCurrencyId: 1);
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

      // شراء آجل 10 وحدات أولاً — للبيع رصيد متاح.
      final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: todayText,
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 10, unitPriceMinor: 10000),
        ],
      ));
      await db.postInvoice(purchaseId);

      final saleId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: todayText,
        dueDateText: todayText,
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 4, unitPriceMinor: 15000),
        ],
      ));
      await db.postInvoice(saleId);

      final report = await db.agingReport(thresholds: [30, 60, 90]);
      // العميل (مدين لنا) لا المورد — بالبحث لا بالترتيب.
      final row = report.parties
          .singleWhere((p) => p.partyName == 'عميل الاستحقاق');
      // 60,000 مستحقة اليوم: فوهة صفر «غير مستحق» (D-149: استحقاقه
      // اليوم أو بعده). الأصل (العلّة): daysOver==0 كان يقع في فوهة
      // «حتى 30 يوماً» المتأخرة.
      expect(row.bucketMinor[0], 60000,
          reason: 'ن-07: المستحق اليوم غير متأخر — فوهة غير المستحق');
      expect(row.bucketMinor[1], 0,
          reason: 'لا مبلغ في أول فوهة متأخرة لفاتورة استحقاقها اليوم');
      expect(row.totalMinor, 60000);

      // وفاتورة استحقاقها غداً كذلك غير مستحقة (daysOver سالب — كان
      // سليماً ويبقى): سلوك الحد الآخر لا ينكسر بالإصلاح.
      final tomorrow = today.add(const Duration(days: 1));
      final tomorrowText =
          '${tomorrow.year}-${tomorrow.month.toString().padLeft(2, '0')}'
          '-${tomorrow.day.toString().padLeft(2, '0')}';
      final sale2Id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: todayText,
        dueDateText: tomorrowText,
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 2, unitPriceMinor: 15000),
        ],
      ));
      await db.postInvoice(sale2Id);
      final report2 = await db.agingReport(thresholds: [30, 60, 90]);
      final row2 = report2.parties
          .singleWhere((p) => p.partyName == 'عميل الاستحقاق');
      expect(row2.bucketMinor[0], 90000,
          reason: 'المستحق اليوم والمستقبل معاً في فوهة غير المستحق');
      expect(row2.bucketMinor[1], 0);
    });
  });

  group('ن-09: سطر 113 في فرع الشراء بشرط موجب (هدية داخل فاتورة)', () {
    test('البوابة — شراء بسطر مخزني صافيه صفر يُرحَّل بنجاح: الكمية '
        'تدخل بلا سطر قيد صفري', () async {
      final date = '$yearName-03-15';
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'N09-100',
          name: 'صنف الهدية',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 10000,
          salePriceMinor: 15000,
          priceCurrencyId: 1);
      final supplierId = await db.insertParty(
          number: '0003', name: 'مورد الهدية', kind: 'supplier',
          defaultCurrencyId: 1);
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

      // شراء بسطرين: 4 وحدات مسعّرة 10,000 (صافي 40,000) وسطر هدية
      // 5 وحدات سعرها صفر (المدقق يجيز الصفر صراحة) — مجموع 40,000.
      final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: date,
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 4, unitPriceMinor: 10000),
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 5, unitPriceMinor: 0),
        ],
      ));

      // الأصل (العلّة): الترحيل يرفض برسالة قيد غريبة (سطر 113 صفري
      // بحسب MoveLineEmptySide) — البوابة: نجاح الترحيل.
      await db.postInvoice(purchaseId);

      // القيد: 113 مدين 40,000 و211 دائن 40,000 — لا سطر صفري البتة.
      final lines = await db.customSelect(
        'SELECT a.code AS code, l.debit_minor AS d, l.credit_minor AS c '
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        'JOIN accounts a ON a.id = l.account_id '
        "WHERE m.ref_doc_type = 'invoice' AND m.ref_doc_id = ? "
        'ORDER BY a.code',
        variables: [Variable.withInt(purchaseId)],
      ).get();
      expect(lines, hasLength(2),
          reason: 'هدية بلا قيمة: سطرها القيدي يُسقط كأخواتها في البيع '
              'والمردودين — لا سطر صفري');
      final byCode = {
        for (final r in lines)
          r.data['code'] as String: (
            r.data['d'] as int,
            r.data['c'] as int,
          ),
      };
      expect(byCode['113'], (40000, 0));
      expect(byCode['211'], (0, 40000));

      // والمخزون: الكمية 9 كاملة والقيمة 40,000 (المتوسط 40,000/9).
      final stock = await db.customSelect(
        'SELECT qty_base AS q, total_value_minor AS v FROM stock_balances '
        'WHERE item_id = ? AND warehouse_id = ?',
        variables: [Variable.withInt(itemId), Variable.withInt(warehouseId)],
      ).getSingle();
      expect(stock.data['q'], 9,
          reason: 'هدية داخل فاتورة الشراء: الكمية تدخل بلا مقابل مالي');
      expect(stock.data['v'], 40000);
    });
  });

  group('ن-16: بايت إصدار الصور المشفرة يُفحص عند الفك', () {
    test('البوابة — ملف ببايت إصدار مغاير يُرفض صراحة لا يُفسَّر '
        'ببنية الجيل الحالي', () async {
      final cipher = ImageFileCipher(_testKek('جهاز-الإنتاج'));
      final plain = List<int>.generate(2048, (i) => i & 0xFF);
      final enc = await cipher.encrypt(plain);

      // بطاقة سليمة وإصدار مغاير (جيل مستقبلي v2): ترويسة البطاقة
      // نفسها لا تتغير فالتعرف يمر — والوسم لا يغطي الترويسة (B-4
      // موثقة منفصلة) فالفك كان ينجح صامتاً ببنية v1 خاطئة.
      final future = List<int>.from(enc)
        ..[ImageFileCipher.magic.length] = 2;
      await expectLater(
        cipher.decrypt(future),
        throwsA(isA<ImageCipherException>()
            .having((e) => e.message, 'message',
                contains('إصدار'))),
        reason: 'ن-16: جيل مستقبلي يرفض ببنية معلنة لا يفسَّر صامتاً',
      );

      // والأصل السليم يظل يُفك كما كان.
      final back = await cipher.decrypt(enc);
      expect(back, equals(plain));
    });
  });

  group('ن-11: prepareRestore يفحص سلامة المراجع قبل لمس القاعدة', () {
    test('البوابة — نسخة سليمة البنية بصفوف يتيمة تُرفض قبل الاستبدال',
        () async {
      final tempDir =
          await Directory.systemTemp.createTemp('diqqah_s322_fk_');
      addTearDown(() => tempDir.delete(recursive: true));

      // قاعدة خام سليمة البنية (integrity_check = ok) بمرجع معلن
      // وصف يتيم: البنية سليمة والمرجع مكسور — عين علة ن-11.
      final orphanPath = p.join(tempDir.path, 'orphan.db');
      final raw = sql.sqlite3.open(orphanPath);
      raw.execute(
          'CREATE TABLE parent (id INTEGER PRIMARY KEY, name TEXT)');
      raw.execute('CREATE TABLE child (id INTEGER PRIMARY KEY, '
          'pid INTEGER NOT NULL REFERENCES parent(id))');
      raw.execute('PRAGMA foreign_keys = OFF');
      raw.execute("INSERT INTO parent (name) VALUES ('أصل')");
      raw.execute('INSERT INTO child (pid) VALUES (99)');
      raw.dispose();

      // الأصل (العلّة): integrity_check وحده يمر (بنية B-Tree سليمة)
      // فالنسخة تُقبل ويقف PRAGMA foreign_keys=ON عند أول كتابة لاحقة.
      // البوابة: رفض صريح قبل أي لمس للقاعدة الحية (روح F-013).
      await expectLater(
        prepareRestore(orphanPath, appSchemaVersion: 46),
        throwsA(isA<CorruptBackupException>().having(
            (e) => e.message, 'message', contains('المراجع'))),
        reason: 'ن-11: الصفوف اليتيمة ترفض قبل استبدال القاعدة الحية',
      );

      // ونظيرتها السليمة (بلا يتامى) تُقبل كما كانت.
      final cleanPath = p.join(tempDir.path, 'clean.db');
      final raw2 = sql.sqlite3.open(cleanPath);
      raw2.execute(
          'CREATE TABLE parent (id INTEGER PRIMARY KEY, name TEXT)');
      raw2.execute('CREATE TABLE child (id INTEGER PRIMARY KEY, '
          'pid INTEGER NOT NULL REFERENCES parent(id))');
      raw2.execute("INSERT INTO parent (name) VALUES ('أصل')");
      final parentId = raw2
          .select('SELECT id FROM parent LIMIT 1')
          .first
          .values
          .first as int;
      raw2.execute('INSERT INTO child (pid) VALUES (?)', [parentId]);
      raw2.dispose();
      final candidate =
          await prepareRestore(cleanPath, appSchemaVersion: 46);
      candidate.dispose();
    });
  });

  group('ن-42: الهاتف والعنوان يمران بالتنقية عند حدود الكتابة', () {
    test('البوابة — إدراج وتحديث طرف بعلامات خفية في هاتفه وعنوانه '
        'يخزّنان نقيين', () async {
      final partyId = await db.insertParty(
          number: '0042', name: 'طرف التنقية', kind: 'customer',
          defaultCurrencyId: 1,
          phone: '0991\u2067123\uFEFF456',
          address: 'دمشق\u2066-المزة\u2069');
      final row = await db.customSelect(
        'SELECT phone, address FROM parties WHERE id = ?',
        variables: [Variable.withInt(partyId)],
      ).getSingle();
      expect(row.data['phone'], '0991123456',
          reason: 'ن-42: معزول الاتجاه وBOM جُردا من الهاتف');
      expect(row.data['address'], 'دمشق-المزة',
          reason: 'ن-42: معزولا LRI/PDI جُردا من العنوان');

      await db.updatePartyDetails(
        await (db.select(db.parties)..where((t) => t.id.equals(partyId)))
            .getSingle(),
        number: '0042',
        name: 'طرف التنقية',
        kind: 'customer',
        defaultCurrencyId: 1,
        phone: '0991\u2069888',
        address: 'حلب\u200B-الشهباء',
      );
      final row2 = await db.customSelect(
        'SELECT phone, address FROM parties WHERE id = ?',
        variables: [Variable.withInt(partyId)],
      ).getSingle();
      expect(row2.data['phone'], '0991888');
      expect(row2.data['address'], 'حلب-الشهباء');
    });
  });

  group('ن-08/ن-10: حاجزا الإدراج (ترحيلة v47)', () {
    test('البوابة — إدراج رصيد مخزون سالب خاماً يُرفض (DQ-0201) '
        'والمحرك يستمر سليماً', () async {
      // بذور صف رصيد مشروع أولاً (مسار المحرك): صنف ومستودع.
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'N08-100',
          name: 'صنف الحاجز',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 10000,
          salePriceMinor: 15000,
          priceCurrencyId: 1);
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

      // الأصل (العلّة): الحاجز على UPDATE حصراً فالإدراج الأول السالب
      // كان ينجح كتابةً ولا يكشفه إلا الفحص الدوري T2.
      await expectLater(
        db.customStatement(
            'INSERT INTO stock_balances (item_id, warehouse_id, qty_base, '
            'total_value_minor, uuid, created_at, updated_at, is_deleted) '
            'VALUES (?, ?, -5, -50000, ?, 0, 0, 0)',
            [itemId, warehouseId, 'uuid-n08']),
        throwsA(isA<Exception>()
            .having((e) => e.toString(), 'message',
                contains('DQ-0201'))),
        reason: 'ن-08: مسار الإدراج الأول محروس كمسار التحديث',
      );

      // والإدراج السليم يمر كعادته (الحاجز لا يجرّ الحاجز).
      await db.customStatement(
          'INSERT INTO stock_balances (item_id, warehouse_id, qty_base, '
          'total_value_minor, uuid, created_at, updated_at, is_deleted) '
          'VALUES (?, ?, 5, 50000, ?, 0, 0, 0)',
          [itemId, warehouseId, 'uuid-n08b']);
      final ok = await db.customSelect(
        'SELECT qty_base AS q FROM stock_balances '
        'WHERE item_id = ? AND warehouse_id = ?',
        variables: [Variable.withInt(itemId), Variable.withInt(warehouseId)],
      ).getSingle();
      expect(ok.data['q'], 5);
    });

    test('البوابة — إدراج قيد مباشرة بحالة مرحّلة يُرفض (DQ-0108) '
        'والمحرك يرحّل كعادته', () async {
      final generalId = generalJournalId;
      final yearNameLocal = yearName;

      // الأصل (العلّة): الإدراج المباشر posted يتجاوز فحصي التوازن
      // والأسطر (على UPDATE حصراً) فيبقى قيداً فارغاً «متوازناً».
      await expectLater(
        db.customStatement(
            "INSERT INTO moves (journal_id, date_text, state, number, "
            "uuid, created_at, updated_at, is_deleted) VALUES "
            "(?, '$yearNameLocal-05-05', 'posted', '', 'uuid-n10', 0, 0, 0)",
            [generalId]),
        throwsA(isA<Exception>()
            .having((e) => e.toString(), 'message',
                contains('DQ-0108'))),
        reason: 'ن-10: الترحيل مسار المحرك وحده',
      );

      // والمحرك نفسه يرحّل القيد السليم كعادته (مسودة ثم تحديث الحالة).
      final draftId = await db.createMoveDraft(
        journalId: generalJournalId,
        dateText: '$yearNameLocal-05-06',
        narration: 'قيد محرك بعد الحاجز',
        lines: [
          MoveLineDraft(accountId: cashAccount, debitMinor: 12000),
          MoveLineDraft(accountId: revenueAccount, creditMinor: 12000),
        ],
      );
      final moveId = await db.postMove(draftId);
      final state = await db.customSelect(
        'SELECT state AS s FROM moves WHERE id = ?',
        variables: [Variable.withInt(moveId)],
      ).getSingle();
      expect(state.data['s'], 'posted',
          reason: 'حاجز الإدراج لا يمس مسار المحرك إطلاقاً');
    });

    test('الترقية v46 ← v47: قاعدة قائمة تكتسب الحاجزين عند إعادة الفتح',
        () async {
      final tmp = await Directory.systemTemp.createTemp('diqqah_s322_v47_');
      addTearDown(() => tmp.delete(recursive: true));
      final path = p.join(tmp.path, 'v46.db');

      // قاعدة كاملة المخطط (تُبنى اليوم v47) ثم تُخفَّض user_version
      // إلى 46 محاكاةً لقاعدة المالك القائمة (نمط upgrade_snapshot).
      final dbFile = DiqqahDatabase(filePath: path);
      await dbFile.customSelect('SELECT 1').get();
      await dbFile.close();
      final raw = sql.sqlite3.open(path);
      raw.execute('PRAGMA user_version = 46');
      raw.dispose();

      // إسقاط الحاجزين محاكاةً لقاعدة ما قبل v47 حرفياً.
      final raw2 = sql.sqlite3.open(path);
      raw2.execute('DROP TRIGGER trg_moves_no_direct_posted_insert');
      raw2.execute('DROP TRIGGER trg_stock_balances_no_negative_insert');
      raw2.dispose();

      // إعادة الفتح: الترحيلة 46→47 تعيد تعريف العائلتين فيكتسبهما.
      final db2 = DiqqahDatabase(filePath: path);
      await db2.customSelect('SELECT 1').get();
      final triggers = await db2.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'trigger' "
        "AND name IN ('trg_moves_no_direct_posted_insert', "
        "'trg_stock_balances_no_negative_insert')",
      ).get();
      expect(triggers, hasLength(2),
          reason: 'الترقية v47 تزرع الحاجزين على القواعد القائمة');

      // ويعمل الحاجز فعلاً بعد الترقية.
      await expectLater(
        db2.customStatement(
            "INSERT INTO moves (journal_id, date_text, state, number, "
            "uuid, created_at, updated_at, is_deleted) VALUES "
            "(?, '$yearName-05-05', 'posted', '', 'uuid-n10b', 0, 0, 0)",
            [generalJournalId]),
        throwsA(isA<Exception>()),
      );
      await db2.close();
    });
  });
}

/// KEK اختباري ثابت — الرياضيات واحدة والخزنة المنصوية لا تدخل (نمط
/// file_encryption_test نفسه).
Uint8List _testKek(String seed) {
  final bytes = Uint8List.fromList(seed.codeUnits);
  final out = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    out[i] = bytes[i % bytes.length];
  }
  return out;
}
