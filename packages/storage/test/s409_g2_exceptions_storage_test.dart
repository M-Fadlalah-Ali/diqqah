import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'frozen_year.dart';
import 'test_dirs_s496.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س409 (ج-2 — بأمر المالك «انتقل إلى تنفيذ ج-2»): الموجة ج
/// المرحلة الثانية من كتالوق الصلاحيات بالتخزين:
///
/// - ترحيلة v54: جدول استثناءات المستخدم فوق الدور (مستخدم/بند/حالة)
///   بفهرسه الفريد — هجرة نظيفة لا تمس الأدوار القائمة ولا بياناتها.
/// - جدول الاستثناءات: الضبط بيد حامل وحدة الأدوار — وكل تغيير يكتب
///   حدثاً رقابياً صادقاً (من/متى/ماذا/لمن) وحدثاً بنظام الأحداث.
/// - القواعد الصلدة الثلاث (قراره س6): لا أحد يعدّل استثناءاته ولو
///   كان المدير؛ وصاحب النجمة لا يُقيَّد بمنع أبداً (حارس الاستعادة
///   ث-12 لا يُنقض)؛ وعند التعارض المنع أقوى من المنح.
/// - تدرج الإجراء بالمحرك (قرار س1 الشامل): صاحب الوحدة الناقص الفعل
///   يُرفض (DQ-1130) — ومنع الاستثناء يمرّس فوق الدور بالحساب الفعّال.
/// - تعطيل المستخدم لا يمس استثناءاته — تُجمّد معه وتعود بتفعيله.
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  DiqqahDatabase newDb() =>
      DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);

  test('ج-2/ترحيلة v54: جدول استثناءات المستخدم بفهرسه الفريد — '
      'والرقم الحاكم من الشيفرة', () async {
    final db = newDb();
    addTearDown(db.close);
    expect(DiqqahDatabase.schemaVersionValue, 63,
        reason: 'الرقم الحاكم من الشيفرة — س455 بعرف س387');
    final cols = await db.customSelect(
        "SELECT name FROM pragma_table_info('user_permission_exceptions')").get();
    expect(cols.map((r) => r.data['name']),
        containsAll(['id', 'user_id', 'item_key', 'state', 'uuid']),
        reason: 'مستخدم/بند/حالة — الجدول الصغير (§9)');
    final idx = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'index' "
        "AND tbl_name = 'user_permission_exceptions' "
        "AND sql LIKE '%UNIQUE%'").get();
    expect(idx, isNotEmpty,
        reason: 'فهرس فريد (مستخدم، بند) — حالة واحدة للبند لا اثنتان');
  });

  test('ج-2/الضبط يكتب الصفوف والحدث الرقابي الصادق — والقراءة '
      'ترجع الحالات', () async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
    await db.setCurrentUserId(null);
    final samiId = await db.createUser(
        name: 'سامي', login: 'sami', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);

    await db.setUserPermissionExceptions(samiId, {
      'reports': 'grant',
      kFinancialReportsKey: 'grant',
      'vouchers': 'deny',
      kVouchersPostKey: 'deny',
    });
    final rows = await db.userPermissionExceptions(samiId);
    expect(rows, hasLength(4), reason: 'أربعة بنود مستثناة');
    final map = {for (final (k, v) in rows) k: v};
    expect(map['reports'], 'grant');
    expect(map['vouchers'], 'deny');

    // الحدث الرقابي: من (صاحب الجلسة) وماذا (الفعل) ولمن (سامي)
    // والحمولة صادقة — والحدث بنظام الأحداث كذلك.
    final audit = await db.customSelect(
        "SELECT actor_login, action, target, details "
        'FROM permission_audit_log ORDER BY id DESC LIMIT 1').getSingle();
    expect(audit.data['actor_login'], 'owner');
    expect(audit.data['action'], 'user_exceptions_set');
    expect(audit.data['target'], contains('sami'));
    expect(audit.data['details'], contains('vouchers'));
    final events = await db.customSelect(
        "SELECT COUNT(*) n FROM events WHERE action = "
        "'user_exceptions_set'").getSingle();
    expect(events.data['n'], 1, reason: 'حدث موثق بنظام الأحداث');

    // الضبط الثاني يستبدل: إسقاط بندين والبقاء على اثنين.
    await db.setUserPermissionExceptions(
        samiId, {'reports': 'grant', 'vouchers': 'deny'});
    final after = await db.userPermissionExceptions(samiId);
    expect(after, hasLength(2),
        reason: 'ما عاد «مثل دوره» يُحذف صفه — والباقي يبقى');
    final audit2 = await db.customSelect(
            'SELECT details FROM permission_audit_log '
            'ORDER BY id DESC LIMIT 1')
        .getSingle();
    expect(audit2.data['details'], contains('to='),
        reason: 'قبل/بعد في الحمولة');
  });

  test('ج-2/القاعدة 1: لا أحد يعدّل استثناءاته — ولو كان المدير '
      'نفسه (DQ-1131)', () async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
    await expectLater(
        db.setUserPermissionExceptions(
            managerId, {'reports': 'grant'}),
        throwsA(isA<SelfEditException>().having(
            (e) => dqCodeForDomainError(e), 'الرمز', 'DQ-1131')));
    // والصفوف لم تكتب شيئاً.
    final rows = await db.userPermissionExceptions(managerId);
    expect(rows, isEmpty);
  });

  test('ج-2/القاعدة 2: صاحب النجمة لا يُقيَّد بمنع أبداً (ث-12 لا '
      'يُنقض — DQ-1132) — والمنح له مقبول بلا أثر', () async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(null);
    final owner2Id = await db.createManager(
        name: 'شريك كامل', login: 'full-owner', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);

    await expectLater(
        db.setUserPermissionExceptions(owner2Id, {'reports': 'deny'}),
        throwsA(isA<StarDenyException>().having(
            (e) => dqCodeForDomainError(e), 'الرمز', 'DQ-1132')));
    // منع فعل بعينه عليه كذلك مرفوض — النجمة فوق التقييد كله.
    await expectLater(
        db.setUserPermissionExceptions(
            owner2Id, {kInvoicesPostKey: 'deny'}),
        throwsA(isA<StarDenyException>()));
    // والمنح على صاحب النجمة مقبول (لا أثر — لا يضيف على الكامل).
    await db.setUserPermissionExceptions(owner2Id, {'reports': 'grant'});
    final eff = await db.sessionEffectivePermissions();
    expect(eff, isNotNull);
    expect(eff!.allows('reports'), isTrue, reason: 'الكامل كما هو');
  });

  test('ج-2/القاعدة 3: المنع أقوى من المنح — بالحساب الفعّال '
      'للجلسة (الدور + المنح − المنع)', () async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(null);
    // بائع بدوره: الأطراف والفواتير والسندات.
    final sellerRoleId = await db.createRole(
        name: 'بائع فحص', permissions: 'parties,invoices,vouchers');
    final sellerId = await db.createUser(
        name: 'أحمد', login: 'ahmed', passwordHash: 's:h');
    await db.updateUserRole(sellerId, sellerRoleId);
    await db.setCurrentUserId(sellerId);
    // بلا استثناءات: دوره كما هو.
    var eff = await db.sessionEffectivePermissions();
    expect(eff!.allows('invoices'), isTrue);
    expect(eff.allows('reports'), isFalse);
    // تعيين الاستثناءات لا يتم بيده — بيد المدير.
    await db.setCurrentUserId(managerId);
    await db.setUserPermissionExceptions(sellerId, {
      'reports': 'grant', // منح تقرير المخزون فوق دوره (مثال §9)
      'vouchers': 'deny', // منع السندات (محاسب موسمي بالمثال ذاته)
    });
    await db.setCurrentUserId(sellerId);
    eff = await db.sessionEffectivePermissions();
    expect(eff!.allows('reports'), isTrue, reason: 'المنح أظهر الوحدة');
    expect(eff.allows('vouchers'), isFalse, reason: 'المنع أخفى الوحدة');
    expect(eff.allows('parties'), isTrue, reason: 'والباقي بدوره');
    // والتعارض (منح ومنع للبند ذاته): حالة واحدة والمنع الغالب.
    await db.setCurrentUserId(managerId);
    final both = <String, String>{
      'invoices': 'grant',
    };
    both['invoices'] = 'deny';
    await db.setUserPermissionExceptions(sellerId, both);
    await db.setCurrentUserId(sellerId);
    eff = await db.sessionEffectivePermissions();
    expect(eff!.allows('invoices'), isFalse,
        reason: 'حالة واحدة للبند — والمنع أقوى (الجمع ثم الطرح)');
  });

  test('ج-2/تدرج الإجراء بالمحرك: دور مفصّل بمدرجه يمر وناقصه '
      'مرفوض (DQ-1130) — والكامل بلا تدرج يعمل كعرفه',
      () async {
    final db = newDb();
    addTearDown(db.close);
    // أرضية الفواتير الصالحة: طرف وصنف وسطر (بلا أسطر ترفضها المدققات).
    await db.setCurrentUserId(null);
    final customerId = await db.insertParty(
        number: '0051', name: 'عميل الفحص', kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة فحص');
    final itemId = await db.insertItem(
        sku: 'S-701', name: 'خدمة الفحص', kind: 'service',
        baseUnitId: unitId,
        purchasePriceMinor: 25000, salePriceMinor: 40000,
        priceCurrencyId: 1);
    // بائع جديد تجربته: عرض + إنشاء + تعديل بلا حذف ولا ترحيل
    // (مثال §10 التشغيلي) — على الأطراف والفواتير والأصناف.
    final juniorId = await db.createUser(
        name: 'بائع جديد', login: 'junior', passwordHash: 's:h');
    final roleId = await db.createRole(
        name: 'بائع مبتدئ',
        permissions:
            'parties,invoices,items,parties.create,parties.edit,'
            'invoices.create,invoices.edit,items.create,items.edit');
    await db.updateUserRole(juniorId, roleId);
    await db.setCurrentUserId(juniorId);

    // الإنشاء يمر (فعل مُدرج) — والتعديل كذلك (تفعيل الطرف).
    final partyId = await db.insertParty(
        number: '0021', name: 'طرف البائع', kind: 'customer',
        defaultCurrencyId: 1);
    expect(partyId, greaterThan(0));
    await db.setPartyActive(partyId, active: true);
    // إنشاء الفاتورة (مُدرج) يمر — فحذفها (خارج المدرج) مرفوض.
    final invId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-26',
        partyId: customerId,
        warehouseId: null,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId,
              qtyBase: 2, unitPriceMinor: 25000),
        ]));
    expect(invId, greaterThan(0));
    await expectLater(
        db.deleteInvoiceDraft(invId),
        throwsA(isA<MissingActionException>().having(
            (e) => e.actionKey, 'الفعل', kInvoicesDeleteKey)),
        reason: 'الحذف خارج مفاتيحه المدرجة');
    await expectLater(
        db.postInvoice(invId),
        throwsA(isA<MissingActionException>().having(
            (e) => e.actionKey, 'الفعل', kInvoicesPostKey)),
        reason: 'والترحيل كذلك');
    // الدور الكامل بلا تدرج: كل الأفعال (توافق قائم).
    await db.setCurrentUserId(null);
    final writerId = await db.createManager(
        name: 'كاتب', login: 'writer', passwordHash: 's:h');
    await db.setCurrentUserId(writerId);
    final inv2 = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-26',
        partyId: customerId,
        warehouseId: null,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId,
              qtyBase: 3, unitPriceMinor: 25000),
        ]));
    expect(inv2, greaterThan(0), reason: 'الكامل بلا تدرج — كعرفه');
    await db.deleteInvoiceDraft(inv2);
  });

  test('ج-2/منع فعل بالاستثناء يُمرِّس المحرك: منع ترحيل الفواتير '
      'فوق دور كامل — والإنشاء سليم', () async {
    final db = newDb();
    addTearDown(db.close);
    await db.setCurrentUserId(null);
    // س484: تاريخ الفاتورة الثابت (2026-12-26) فتُضاف سنتها بفتراتها
    // (درس رأس السنة) — الترحيل الحر آخر الاختبار يحتاجها.
    await ensureFrozenYear(db);
    // أرضية الفاتورة الصالحة (بلا أسطر ترفضها المدققات).
    final customerId = await db.insertParty(
        number: '0061', name: 'عميل المنع', kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة منع');
    final itemId = await db.insertItem(
        sku: 'S-702', name: 'خدمة المنع', kind: 'service',
        baseUnitId: unitId,
        purchasePriceMinor: 25000, salePriceMinor: 40000,
        priceCurrencyId: 1);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    final roleId = await db.createRole(
        name: 'محاسب فحص', permissions: 'parties,invoices,vouchers,boxes');
    final accId = await db.createUser(
        name: 'محاسب', login: 'acc', passwordHash: 's:h');
    await db.updateUserRole(accId, roleId);
    // المدير يمنع عنه ترحيل الفواتير بالاستثناء (فوق دوره الكامل).
    await db.setCurrentUserId(managerId);
    await db.setUserPermissionExceptions(
        accId, {kInvoicesPostKey: 'deny'});
    await db.setCurrentUserId(accId);
    final invId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-26',
        partyId: customerId,
        warehouseId: null,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId,
              qtyBase: 2, unitPriceMinor: 25000),
        ]));
    expect(invId, greaterThan(0), reason: 'الإنشاء بلا منع');
    await expectLater(
        db.postInvoice(invId),
        throwsA(isA<MissingActionException>().having(
            (e) => e.actionKey, 'الفعل', kInvoicesPostKey)),
        reason: 'منع الترحيل بالمحرك عبر الحساب الفعّال');
    // وبلا استثناء: دوره الكامل يرحّل.
    await db.setCurrentUserId(null);
    final freeId = await db.createUser(
        name: 'محاسب حر', login: 'acc2', passwordHash: 's:h');
    await db.updateUserRole(freeId, roleId);
    await db.setCurrentUserId(freeId);
    final inv2 = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-26',
        partyId: customerId,
        warehouseId: null,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId,
              qtyBase: 3, unitPriceMinor: 25000),
        ]));
    await db.postInvoice(inv2);
  });

  test('ج-2/منع وحدة بالاستثناء يمرّس حرس الوحدة القائم — ومنح '
      'وحدة يفتح مسارها', () async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(null);
    final unitId = await db.insertUnit(name: 'قطعة');
    final roleId = await db.createRole(
        name: 'أمين فحص', permissions: 'items,reports');
    final keeperId = await db.createUser(
        name: 'أمين', login: 'keeper', passwordHash: 's:h');
    await db.updateUserRole(keeperId, roleId);
    await db.setCurrentUserId(managerId);
    // منع الأصناف فوق دوره: حرس الوحدة القائم يرفض الآن إنشاءه.
    await db.setUserPermissionExceptions(keeperId, {'items': 'deny'});
    await db.setCurrentUserId(keeperId);
    await expectLater(
        db.insertItem(
            sku: 'Z-900',
            name: 'صنف ممنوع',
            kind: 'good',
            baseUnitId: unitId,
            purchasePriceMinor: 25000,
            salePriceMinor: 40000,
            priceCurrencyId: 1),
        throwsA(isA<StateError>()),
        reason: 'منع الوحدة يمرّس حرس الوحدة (الدور + المنح − المنع)');
    // منح الأطراف فوق دوره: مسارها يفتح له.
    await db.setCurrentUserId(managerId);
    await db.setUserPermissionExceptions(keeperId, {'parties': 'grant'});
    await db.setCurrentUserId(keeperId);
    final partyId = await db.insertParty(
        number: '0031', name: 'طرف ممنوح', kind: 'customer',
        defaultCurrencyId: 1);
    expect(partyId, greaterThan(0), reason: 'المنح فتح مسار الوحدة');
  });

  test('ج-2/تعطيل المستخدم لا يمس استثناءاته — تُجمّد معه وتعود '
      'بتفعيله (قاعدة 5)', () async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(null);
    final roleId = await db.createRole(
        name: 'بائع فحص 2', permissions: 'parties,invoices');
    final sellerId = await db.createUser(
        name: 'سامي', login: 'sami', passwordHash: 's:h');
    await db.updateUserRole(sellerId, roleId);
    await db.setCurrentUserId(managerId);
    await db.setUserPermissionExceptions(
        sellerId, {'reports': 'grant'});
    // التعطيل (ببوابته).
    await db.setUserActive(sellerId, false);
    final rows = await db.userPermissionExceptions(sellerId);
    expect(rows, hasLength(1),
        reason: 'الاستثناءات باقية بحالها مع تعطيله');
    // والتفعيل يعيدها كما كانت — لا كتابة جديدة.
    await db.setUserActive(sellerId, true);
    final after = await db.userPermissionExceptions(sellerId);
    expect(after, hasLength(1));
    expect(after.first.$1, 'reports');
  });

  test('ج-2/القراءة فقط ترفض مسارات التعديل والحذف المحروسة '
      'حديثاً (امتداد حرس س408 لمسارات الجديدة)', () async {
    final db = newDb();
    addTearDown(db.close);
    await db.setCurrentUserId(null);
    final roleId = await db.createRole(
        name: 'قارئ مراجع', permissions: 'invoices,orders,quotations',
        readOnly: true);
    final readerId = await db.createUser(
        name: 'قارئ', login: 'reader', passwordHash: 's:h');
    await db.updateUserRole(readerId, roleId);
    await db.setCurrentUserId(readerId);
    await expectLater(
        db.deleteOrderDraft(1),
        throwsA(isA<ReadOnlySessionException>()),
        reason: 'مسار الحذف محروس بالقراءة فقط كإنشائه');
    await expectLater(
        db.deleteQuotationDraft(1),
        throwsA(isA<ReadOnlySessionException>()));
    await expectLater(
        db.deleteInvoiceDraft(1),
        throwsA(isA<ReadOnlySessionException>()));
    // والجلسة الخالية تمر (عرف س332 — الجهاز الواحد) — بطرف وسطر صالحين.
    await db.setCurrentUserId(null);
    final writerId = await db.createManager(
        name: 'كاتب', login: 'writer', passwordHash: 's:h');
    await db.setCurrentUserId(writerId);
    final customerId = await db.insertParty(
        number: '0071', name: 'عميل الطلب', kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة طلب');
    final itemId = await db.insertItem(
        sku: 'S-703', name: 'خدمة الطلب', kind: 'service',
        baseUnitId: unitId,
        purchasePriceMinor: 25000, salePriceMinor: 40000,
        priceCurrencyId: 1);
    final ordId = await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale, orderDate: '2026-12-26',
        partyId: customerId,
        lines: [
          OrderLineDraft(
              itemId: itemId, unitId: unitId, qty: 2, qtyBase: 2),
        ]));
    expect(ordId, greaterThan(0));
    await db.deleteOrderDraft(ordId);
  });

  test('ج-2/الترقية: قاعدة ملف بترحيلاتها الكاملة تخفض إلى v53 '
      'فترقّ إلى v54 بجدول الاستثناءات', () async {
    final tmp = Directory.systemTemp.createTempSync('diqqah_j2');
    addTearDown(() => deleteTempDirWithRetry(tmp));
    final path = '${tmp.path}/j2_upgrade.db';
    {
      final db = DiqqahDatabase(filePath: path);
      await db.customSelect('SELECT 1').get();
      await db.close();
    }
    // محاكاة قاعدة إصدار أ older: تخفيض user_version إلى 53.
    {
      final raw = sqlite3.sqlite3.open(path);
      try {
        raw.execute('PRAGMA user_version = 53');
      } finally {
        raw.close();
      }
    }
    final db = DiqqahDatabase(filePath: path);
    await db.customSelect('SELECT 1').get();
    addTearDown(db.close);
    expect(db.schemaVersion, 63, reason: 'الترقية جرت بالفتح — س421 (ب) بعرف س387 ثم v63 بس463 (جدول سجل الشيكات)');
    final table = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name = 'user_permission_exceptions'").get();
    expect(table, isNotEmpty, reason: 'جدول الاستثناءات زار بالترحيلة');
    // والضبط يعمل فوق القاعدة المرقاة مباشرة.
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(null);
    final userId = await db.createUser(
        name: 'سامي', login: 'sami', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
    await db.setUserPermissionExceptions(userId, {'reports': 'grant'});
    final rows = await db.userPermissionExceptions(userId);
    expect(rows, hasLength(1));
  });
}
