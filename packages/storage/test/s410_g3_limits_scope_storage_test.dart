import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'frozen_year.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'test_dirs_s496.dart';

/// اختبارات س410 (ج-3 — بأمر المالك «انتقل إلى تنفيذ ج-3»): الموجة ج
/// المرحلة الثالثة من كتالوق الصلاحيات بالتخزين:
///
/// - ترحيلة v55: عمود سقف الاعتماد على الدور (approval_limit_minor —
///   null بلا سقف) وجدولا نطاق البيانات (user_warehouse_scope و
///   user_party_scope) بفهرسيهما الفريدين.
/// - حدود الاعتماد: المبلغ فوق سقف دوره يُرفض (DQ-1133) فيعلق
///   للاعتماد (مسودة تنتظر يداً أعلى) — والصفر صانع-مدقق صرف.
/// - نطاق البيانات (قراره س2: المستودعات أولاً): أمين مستودعٍ يقيَّد
///   بمستودعاته — كتابة خارجها مرفوضة (DQ-1134) وقائمته تُرشَّح —
///   ثم أطراف المندوب: طرفه فقط (DQ-1135) وما ينشئه يصير طرفه.
/// - توسيع الحراس: مستندات المخزن والعملات بباب وحدتها (§11-9).
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  DiqqahDatabase newDb() =>
      DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);

  /// أرضية فاتورة بيع آجل صالحة (مدقق الفواتير يرفض الخاوية).
  Future<int> saleInvoice(
      DiqqahDatabase db, int partyId, int itemId, int unitId,
      {int price = 25000, int qty = 2}) async {
    return db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-26',
        partyId: partyId,
        warehouseId: null,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId,
              qtyBase: qty, unitPriceMinor: price),
        ]));
  }

  Future<(int, int, int)> seed(
      DiqqahDatabase db) async {
    // س484: تواريخ الملف الثابتة (2026-12-26) فتُضاف سنتها بفتراتها
    // بجوار سنة الساعة (درس رأس السنة).
    await ensureFrozenYear(db);
    await db.setCurrentUserId(null);
    final customerId = await db.insertParty(
        number: '0081', name: 'عميل ج-3', kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة ج-3');
    final itemId = await db.insertItem(
        sku: 'S-810', name: 'خدمة ج-3', kind: 'service',
        baseUnitId: unitId,
        purchasePriceMinor: 25000, salePriceMinor: 40000,
        priceCurrencyId: 1);
    return (customerId, unitId, itemId);
  }

  test('ج-3/ترحيلة v55: عمود السقف وجدولا النطاق بفهرسيهما — والرقم '
      'الحاكم من الشيفرة', () async {
    final db = newDb();
    addTearDown(db.close);
    expect(DiqqahDatabase.schemaVersionValue, 63,
        reason: 'الرقم الحاكم من الشيفرة — س455 بعرف س387');
    final roleCols = (await db.customSelect(
            "SELECT name FROM pragma_table_info('roles')")
        .get())
        .map((r) => r.data['name'] as String);
    expect(roleCols, contains('approval_limit_minor'),
        reason: 'سقف الاعتماد على صف الدور (§11-2)');
    for (final table in const [
      'user_warehouse_scope',
      'user_party_scope'
    ]) {
      final cols = await db.customSelect(
          "SELECT name FROM pragma_table_info('$table')").get();
      expect(cols.map((r) => r.data['name']),
          containsAll(['id', 'user_id', 'uuid', 'created_at']),
          reason: 'جدول النطاق $table بأركانه');
      final idx = await db.customSelect(
          "SELECT sql FROM sqlite_master WHERE type = 'index' "
          "AND tbl_name = '$table' AND sql LIKE '%UNIQUE%'").get();
      expect(idx, isNotEmpty,
          reason: 'فهرس فريد لربط المستخدم بالمستودع/الطرف مرة واحدة');
    }
    // والأدوار القائمة سقفها NULL (بلا سقف — العرف القائم).
    final m = (await db.customSelect(
            "SELECT approval_limit_minor FROM roles "
            "WHERE name = 'محاسب'")
        .getSingle())
        .data['approval_limit_minor'];
    expect(m, isNull, reason: 'القائمون بلا سقف — لا مساس');
  });

  test('ج-3/حدود الاعتماد: فوق السقف يُرفض (DQ-1133) فيعلق للاعتماد '
      '— وعنده ودفعه يمر — والصفر صانع-مدقق صرف — والبلا سقف يمر',
      () async {
    final db = newDb();
    addTearDown(db.close);
    final (customerId, unitId, itemId) = await seed(db);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    // بائع بسقف 100,000 صغرى (وحدات صغرى — الفاتورة 50,000×2 = 100,000).
    final roleId = await db.createRole(
        name: 'بائع مسقَّف', permissions: 'parties,invoices,vouchers',
        approvalLimitMinor: 100000);
    final sellerId = await db.createUser(
        name: 'بائع', login: 'seller', passwordHash: 's:h');
    await db.updateUserRole(sellerId, roleId);
    await db.setCurrentUserId(sellerId);
    // عند السقف بالضبط يمر («فوقه» حرفاً — ليس عنده).
    final atLimit = await saleInvoice(db, customerId, itemId, unitId,
        price: 50000, qty: 2); // 100,000 = السقف
    await db.postInvoice(atLimit);
    // فوق السقف يُرفض فيعلق للاعتماد (مسودته باقية بيد ثانٍ أعلى).
    final over = await saleInvoice(db, customerId, itemId, unitId,
        price: 30000, qty: 4); // 120,000 > 100,000
    await expectLater(
        db.postInvoice(over),
        throwsA(isA<ApprovalLimitException>().having(
            (e) => e.limitDocMinor, 'السقف', 100000)));
    // والمسودة باقية — واليد الأعلى (المدير بلا سقف) ترحّلها.
    await db.setCurrentUserId(managerId);
    await db.postInvoice(over);
    // والصفر صانع-مدقق صرف: كل ترحيله بيد ثانٍ.
    final mmId = await db.createRole(
        name: 'صانع-مدقق فحص', permissions: 'parties,invoices,vouchers',
        approvalLimitMinor: 0);
    final makerId = await db.createUser(
        name: 'صانع', login: 'maker', passwordHash: 's:h');
    await db.updateUserRole(makerId, mmId);
    await db.setCurrentUserId(makerId);
    final anyInv = await saleInvoice(db, customerId, itemId, unitId);
    await expectLater(
        db.postInvoice(anyInv),
        throwsA(isA<ApprovalLimitException>().having(
            (e) => e.amountDocMinor, 'المبلغ', greaterThan(0))));
    // السقف على السند كذلك: قبض فوق السقف مرفوض.
    final boxId = await db.createCashBox(name: 'صندوق ج-3', currencyId: 1);
    final v = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt, dateText: '2026-12-26',
        cashBoxId: boxId, partyId: customerId, amountDocMinor: 150000));
    await expectLater(db.postVoucher(v),
        throwsA(isA<ApprovalLimitException>()));
    // وتعديل سقف الدور يُخزَّن ويعمل فوراً.
    await db.setCurrentUserId(managerId);
    await db.updateRolePermissions(roleId, 'parties,invoices,vouchers',
        approvalLimitMinor: null);
    await db.setCurrentUserId(sellerId);
    final free = await saleInvoice(db, customerId, itemId, unitId,
        price: 30000, qty: 4);
    await db.postInvoice(free); // بلا سقف الآن — يمر.
  });

  test('ج-3/نطاق المستودعات (قراره س2): الضبط والقراءة والحدث الرقابي '
      '— وكتابة خارج النطاق مرفوضة (DQ-1134) والقائمة تُرشَّح والنجمة '
      'فوق النطاق', () async {
    final db = newDb();
    addTearDown(db.close);
    await db.setCurrentUserId(null);
    // س484: حركة النقل بتاريخ ثابت (2026-12-26) فتُضاف سنتها بفتراتها
    // (درس رأس السنة) — هذا الاختبار بلا عُدة البذر أعلاه.
    await ensureFrozenYear(db);
    final w1 = await db.warehouseCreate(name: 'حلب');
    final w2 = await db.warehouseCreate(name: 'المعرض');
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    final roleId = await db.createRole(
        name: 'أمين محصور', permissions: 'items,warehouses,reports');
    final keeperId = await db.createUser(
        name: 'أمين حلب', login: 'keeper', passwordHash: 's:h');
    await db.updateUserRole(keeperId, roleId);

    // قبل النطاق: يرى الكل.
    expect((await db.warehousesOf()).length, greaterThanOrEqualTo(2));
    // المدير يضبط نطاقه على «حلب» وحدها (بيد حامل وحدة الأدوار).
    await db.setUserWarehouseScope(w1, {keeperId});
    // القراءة الآن محصورة به (بجلسته — والنجمة فوق النطاق).
    await db.setCurrentUserId(keeperId);
    expect((await db.warehousesOf()).map((w) => w.id), [w1]);
    // والحدث الرقابي كُتب صادقاً.
    final audit = await db.customSelect(
        "SELECT actor_login, action, target FROM permission_audit_log "
        "WHERE action = 'user_warehouse_scope_set' "
        "ORDER BY id DESC LIMIT 1").getSingle();
    expect(audit.data['actor_login'], 'owner');
    expect(audit.data['target'], contains('warehouse#'),
        reason: 'لمن: بند النطاق ذاته (المستودع) — ومن في حمولته');
    // والضبط بيد ناقصة (بلا وحدة الأدوار) مرفوض.
    await expectLater(
        db.setUserWarehouseScope(w1, {keeperId}),
        throwsA(isA<StateError>()));
    // وكتابة خارج النطاق مرفوضة: إدخال مخزن إلى «المعرض» DQ-1134.
    await db.setCurrentUserId(managerId);
    final oilUnit = await db.insertUnit(name: 'لتر');
    final itemId = await db.insertItem(
        sku: 'Z-910', name: 'زيت ج-3', kind: 'good',
        baseUnitId: oilUnit,
        purchasePriceMinor: 25000, salePriceMinor: 40000,
        priceCurrencyId: 1);
    await db.setCurrentUserId(keeperId);
    await expectLater(
        db.stockReceiptPost(StockReceiptDraft(
            dateText: '2026-12-26', warehouseId: w2,
            reason: 'إدخال خارج النطاق',
            counterAccountId: 1, lines: const [])),
        throwsA(isA<WarehouseScopeException>().having(
            (e) => e.warehouseId, 'المستودع', w2)));
    // وداخله يمر حرس النطاق (الحساب الورقي 43 عرف المستندات).
    final account43 = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '43'",
    ).getSingle()).data['id'] as int;
    final inScope = db.stockReceiptPost(StockReceiptDraft(
        dateText: '2026-12-26', warehouseId: w1,
        reason: 'إدخال ضمن النطاق',
        counterAccountId: account43,
        lines: [StockDocLineDraft(itemId: itemId, qtyBase: 10)]));
    await inScope;
    await db.setCurrentUserId(managerId);
    // النجمة فوق النطاق: المدير يرى الكل ويكتب حيث شاء.
    final all = await db.warehousesOf();
    expect(all.map((w) => w.id), containsAll([w1, w2]));
    // وتعطيل المستخدم لا يمس نطاقه.
    await db.setUserActive(keeperId, false);
    final scopeRows = await db.customSelect(
        'SELECT COUNT(*) n FROM user_warehouse_scope').getSingle();
    expect(scopeRows.data['n'], 1, reason: 'صفوف النطاق باقية مع تعطيله');
  });

  test('ج-3/أطراف المندوب: طرفه فقط — طرف زميله مرفوض كتابةً (DQ-1135) '
      '— وما ينشئه يصير طرفه — والحدث الرقابي كذلك', () async {
    final db = newDb();
    addTearDown(db.close);
    await db.setCurrentUserId(null);
    await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    final ali = await db.insertParty(
        number: '0091', name: 'عميل علي', kind: 'customer',
        defaultCurrencyId: 1);
    final samiParty = await db.insertParty(
        number: '0092', name: 'عميل سامي', kind: 'customer',
        defaultCurrencyId: 1);
    final roleId = await db.createRole(
        name: 'مندوب محصور', permissions: 'parties,invoices,vouchers');
    final aliId = await db.createUser(
        name: 'علي المندوب', login: 'ali', passwordHash: 's:h');
    final samiId = await db.createUser(
        name: 'سامي المندوب', login: 'sami', passwordHash: 's:h');
    await db.updateUserRole(aliId, roleId);
    await db.updateUserRole(samiId, roleId);
    // المدير يعيّن لكل مندوب طرفه.
    await db.setUserPartyScope(ali, {aliId});
    await db.setUserPartyScope(samiParty, {samiId});
    // علي ينشئ طرفاً جديداً — يصير طرفه تلقائياً (مندوب يرى عملاءه).
    await db.setCurrentUserId(aliId);
    final newParty = await db.insertParty(
        number: '0093', name: 'عميل جديد لعلي', kind: 'customer',
        defaultCurrencyId: 1);
    final rows = await db.customSelect(
        'SELECT party_id FROM user_party_scope WHERE user_id = ? '
        'ORDER BY party_id',
        variables: [Variable.withInt(aliId)]).get();
    expect(rows.map((r) => r.data['party_id']), containsAll([ali, newParty]),
        reason: 'المنشَأ حديثاً يلحق بنطاق منشئه');
    // وكتابة فاتورة بطرف زميله مرفوضة (DQ-1135) — البذرة بيد خالية.
    await db.setCurrentUserId(null);
    final unitId = await db.insertUnit(name: 'قطعة الأطراف');
    final itemId = await db.insertItem(
        sku: 'S-910', name: 'خدمة الأطراف', kind: 'service',
        baseUnitId: unitId,
        purchasePriceMinor: 25000, salePriceMinor: 40000,
        priceCurrencyId: 1);
    await db.setCurrentUserId(aliId);
    await expectLater(
        db.createInvoiceDraft(InvoiceDraft(
            kind: InvoiceKind.sale, dateText: '2026-12-26',
            partyId: samiParty, warehouseId: null,
            lines: [
              InvoiceLineDraft(
                  itemId: itemId, unitId: unitId,
                  qtyBase: 1, unitPriceMinor: 25000),
            ])),
        throwsA(isA<PartyScopeException>().having(
            (e) => e.partyId, 'الطرف', samiParty)));
    // وبطرفه هو يمر.
    final ok = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale, dateText: '2026-12-26',
        partyId: ali, warehouseId: null,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId,
              qtyBase: 1, unitPriceMinor: 25000),
        ]));
    expect(ok, greaterThan(0));
    // والحدث الرقابي لتعيين النطاق كُتب.
    final audit = await db.customSelect(
        "SELECT action FROM permission_audit_log "
        "WHERE action = 'user_party_scope_set'").get();
    expect(audit, isNotEmpty);
  });

  test('ج-3/توسيع الحراس: مستندات المخزن والعملات بباب وحدتها '
      '(§11-9) — والقراءة فقط ترفض — والخالية تمر', () async {
    final db = newDb();
    addTearDown(db.close);
    await db.setCurrentUserId(null);
    // دور بلا وحدتي المخازن والعملات.
    final bareId = await db.createRole(
        name: 'مستخدم أعرى 3', permissions: 'parties');
    final bareUserId = await db.createUser(
        name: 'أعري', login: 'bare3', passwordHash: 's:h');
    await db.updateUserRole(bareUserId, bareId);
    await db.setCurrentUserId(bareUserId);
    // العملات بباب وحدتها: إضافة عملة وتسجيل سعر.
    await expectLater(
        db.currenciesAdd(
            code: 'TST', name: 'اختبار', minorUnits: 2),
        throwsA(isA<StateError>()));
    await expectLater(
        db.exchangeRateRecord(
            currencyId: 1, date: '2026-12-26', rateToBase: 1),
        throwsA(isA<StateError>()));
    // مستندات المخزن بباب وحدتها: إدخال مخزن.
    await expectLater(
        db.stockReceiptPost(StockReceiptDraft(
            dateText: '2026-12-26', warehouseId: 1,
            reason: 'حراسة', counterAccountId: 1, lines: const [])),
        throwsA(isA<StateError>()));
    // والقارئ يُرفض كتابته كذلك (دوره يملك الوحدات لكنه قارئ).
    await db.setCurrentUserId(null);
    final readerRoleId = await db.createRole(
        name: 'قارئ المخازن', permissions: 'items,warehouses,currencies',
        readOnly: true);
    final readerId = await db.createUser(
        name: 'قارئ ج-3', login: 'reader3', passwordHash: 's:h');
    await db.updateUserRole(readerId, readerRoleId);
    await db.setCurrentUserId(readerId);
    await expectLater(
        db.warehouseCreate(name: 'مستودع مرفوض'),
        throwsA(isA<ReadOnlySessionException>()));
    await expectLater(
        db.currenciesAdd(code: 'TST2', name: 'اختبار 2', minorUnits: 2),
        throwsA(isA<ReadOnlySessionException>()));
    await expectLater(
        db.exchangeRateRecord(
            currencyId: 1, date: '2026-12-26', rateToBase: 1),
        throwsA(isA<ReadOnlySessionException>()));
    // والجلسة الخالية تمر بعرفها (س332 — الجهاز الواحد).
    await db.setCurrentUserId(null);
    final curId = await db.currenciesAdd(
        code: 'XTS', name: 'عملة فحص', minorUnits: 2);
    final id = await db.exchangeRateRecord(
        currencyId: curId, date: '2026-12-26', rateToBase: 1500);
    expect(id, greaterThan(0));
  });

  test('ج-3/الترقية: قاعدة ملف بترحيلاتها الكاملة تخفض إلى v54 فترقّ '
      'إلى v55 بعمود السقف وجدولي النطاق', () async {
    final tmp = Directory.systemTemp.createTempSync('diqqah_j3');
    addTearDown(() => deleteTempDirWithRetry(tmp));
    final path = '${tmp.path}/j3_upgrade.db';
    {
      final db = DiqqahDatabase(filePath: path);
      await db.customSelect('SELECT 1').get();
      await db.close();
    }
    {
      final raw = sqlite3.sqlite3.open(path);
      try {
        raw.execute('PRAGMA user_version = 54');
      } finally {
        raw.close();
      }
    }
    final db = DiqqahDatabase(filePath: path);
    await db.customSelect('SELECT 1').get();
    addTearDown(db.close);
    expect(db.schemaVersion, 63, reason: 'الترقية جرت بالفتح — س421 (ب) بعرف س387 ثم v63 بس463 (جدول سجل الشيكات)');
    final roleCols = (await db.customSelect(
            "SELECT name FROM pragma_table_info('roles')")
        .get())
        .map((r) => r.data['name'] as String);
    expect(roleCols, contains('approval_limit_minor'));
    for (final table in const [
      'user_warehouse_scope',
      'user_party_scope'
    ]) {
      final t = await db.customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name = '$table'").get();
      expect(t, isNotEmpty, reason: 'جدول $table زار بالترحيلة');
    }
    // والضبط يعمل فوق المرقاة مباشرة.
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(null);
    final userId = await db.createUser(
        name: 'سامي', login: 'sami', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
    await db.setUserWarehouseScope(1, {userId});
    final rows = await db.customSelect(
        'SELECT COUNT(*) n FROM user_warehouse_scope').getSingle();
    expect(rows.data['n'], 1);
  });
}
