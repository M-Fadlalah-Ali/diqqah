import 'dart:convert';

import 'package:test/test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

/// س386 — الدفعة الآلية للصلاحيات 3/4، بند SE-1: سياسات المنشأة
/// الحساسة كانت تُبدَّل بنقرة بيد كل من يحمل وحدة الإعدادات (سقف
/// عهدة المندوب ضابط فصل مهام، والمسودة فوق المتاح، والسطر الحر،
/// وتبنّي آخر سعر، وحجز المسودات، وآلية الكلفة، وعرض خانات الترقيم،
/// وترتيب البحث) بلا حدث تدقيق في شيء منها.
///
/// المنجز محركاً (نمط ث-12 — الواجهة تعطّل القلم والمحرك يستقيم):
/// كل ضابط حساس صار خلف حرس النجمة (requireSessionAllModules) فلا
/// سبيل لمن يبلغه من درب آخر، وكل تغيير يكتب حدث تدقيق
/// setting_changed بهوية الجلسة المخزنة ومفتاح السياسة وقيمتها —
/// والجلسة الخالية تمر بعرفها (س332 — الجهاز الواحد والاختبارات).
///
/// الاختبارات أمام التنفيذ أحمرُ عمداً (الحرس لم يكن موجوداً
/// فالضبط يمر بيد الناقصة) ثم خضرتها بالإصلاح.
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  /// المدير وجلسته — ثم الإحالة إليه.
  Future<int> seedManagerSession() async {
    final managerId = await db.createManager(
        name: 'المدير', login: 'boss', passwordHash: 'salt:hash');
    await db.setCurrentUserId(managerId);
    return managerId;
  }

  /// محاسب يحمل وحدة الإعدادات ولا يحمل النجمة — عين علّة SE-1
  /// (كان يبدّل السياسات الحساسة بيده الناقصة).
  Future<int> seedAccountantWithSettings() async {
    final managerId = await db.createManager(
        name: 'المدير', login: 'boss', passwordHash: 'salt:hash');
    await db.customStatement(
        "UPDATE roles SET permissions = ? WHERE name = 'محاسب'",
        ['parties,items,invoices,vouchers,boxes,reports,ledger,settings,'
            'invoices.post_others,reports.financials,'
            'vouchers.approve_receipts,items.moves,parties.statement']);
    final roleId = (await db.customSelect(
      "SELECT id FROM roles WHERE name = 'محاسب'",
    ).getSingle()).data['id'] as int;
    final userId = await db.createUser(
      name: 'محاسب القيد',
      login: 'accountant',
      passwordHash: 'salt:hash',
    );
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return managerId;
  }

  /// الضوابط الحساسة التسعة بأفعالها — يجري عليها الحرس والحدث معاً.
  List<(String, Future<void> Function())> sensitiveActions() => [
        ('sales.drafts_hold_stock',
            () => db.setHeldInvoicesReserveQty(true)),
        ('sales.draft_over_stock', () => db.setInvoiceDraftOverStock(true)),
        ('sales.free_line', () => db.setInvoiceFreeLineAllowed(true)),
        ('sales.line_notes', () => db.setInvoiceLineNotesEnabled(true)),
        ('sales.adopt_last_price', () => db.setAdoptLastPartyPrice(true)),
        ('sales.cost_mechanism', () => db.setCostMechanismKey('last')),
        ('sales.custody_cap', () => db.setHeldReceiptCustodyCap(15000)),
        ('ops.counter_width', () => db.setCounterWidth(4)),
        ('ops.search_order', () => db.setSearchResultOrderKey('name')),
      ];

  test('س386 SE-1-أ: يد ناقصة تحمل الإعدادات — تُمنع من كل ضابط حساس '
      '(المحرك يحرس نفسه)', () async {
    await seedAccountantWithSettings();
    final perms = await db.sessionPermissions();
    expect(perms, isNotNull);
    expect(perms!.allows('settings'), isTrue,
        reason: 'الأرضية: يحمل وحدة الإعدادات فعلاً');
    expect(perms.isAll, isFalse, reason: 'وليس مديراً كامل الوحدات');
    for (final (key, action) in sensitiveActions()) {
      await expectLater(
          action(),
          throwsA(isA<StateError>().having(
              (e) => '$e', 'message', contains('كامل الوحدات'))),
          reason: 'SE-1: الضابط $key بيد كاملة الوحدات حصراً');
    }
  });

  test('س386 SE-1-ب: بلا جلسة (الجهاز الواحد) الضوابط تمر بعرفها',
      () async {
    // بلا مستخدمين أصلاً — الإقلاع الأول والاختبارات بعرف س332.
    for (final (_, action) in sensitiveActions()) {
      await action();
    }
    expect(await db.heldInvoicesReserveQty(), isTrue);
  });

  test('س386 SE-1-ج: المدير يضبط — وكل تغيير يكتب حدث تدقيق بهويته '
      'ومفتاحه وقيمته (لا فعل بلا أثر)', () async {
    final managerId = await seedManagerSession();
    await db.setHeldInvoicesReserveQty(true);
    await db.setHeldReceiptCustodyCap(25000);
    await db.setCostMechanismKey('last');

    final events = await db.customSelect(
      "SELECT payload, user_id FROM events "
      "WHERE entity_type = 'system' AND action = 'setting_changed' "
      'ORDER BY id',
    ).get();
    expect(events, hasLength(3),
        reason: 'ثلاثة تغييرات ثلاثة أحداث — لا ضبط بلا أثر');
    final settings = <String>[];
    Map<String, dynamic>? custodyPayload;
    for (final r in events) {
      final payload = jsonDecode(
          await db.openLogText(r.data['payload'] as String))
          as Map<String, dynamic>;
      settings.add(payload['setting'] as String);
      if (payload['setting'] == 'sales.custody_cap') {
        custodyPayload = payload;
      }
      expect(r.data['user_id'], managerId,
          reason: 'هوية الجلسة المخزنة الصادقة على كل حدث');
    }
    expect(settings, contains('sales.drafts_hold_stock'));
    expect(settings, contains('sales.custody_cap'));
    expect(settings, contains('sales.cost_mechanism'));
    // القيمة الجديدة مسافرة بالحدث نصاً.
    expect(custodyPayload, isNotNull);
    expect(custodyPayload!['value'], '25000');
  });

  test('س386 SE-1-د: الرفض بلا كتابة — القيمة لا تتغير بيد ناقصة',
      () async {
    await seedAccountantWithSettings();
    expect(await db.heldInvoicesReserveQty(), isFalse,
        reason: 'الأرضية: الخيار مطفأ');
    await expectLater(
        db.setHeldInvoicesReserveQty(true), throwsA(isA<StateError>()));
    expect(await db.heldInvoicesReserveQty(), isFalse,
        reason: 'SE-1: الحرس أول الفعل فلا كتابة بلا نجمة');
    final events = await db.customSelect(
      "SELECT id FROM events WHERE entity_type = 'system' "
      "AND action = 'setting_changed'",
    ).get();
    expect(events, isEmpty,
        reason: 'المرفوض لا أثر له — الحدث للفعل الواقع لا للمحاول');
  });
}
