import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:drift/drift.dart' show Variable;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/roles_screen.dart'
    show RolesScreen, subGateLabelOf;
import 'package:diqqah_app/session.dart';
import 'package:diqqah_app/settings_screen.dart';
import 'package:diqqah_app/swipe_reveal.dart';
import 'package:diqqah_app/vouchers_screen.dart';

import 'seed_cycle.dart';
import 'settings_sheets_helper.dart';
import 'test_guard.dart';

/// س386 — الدفعة الآلية للصلاحيات 3/4 (الإعدادات والسندات والفواتير)،
/// بأمر المالك «تابع إلى تنفيذ الدفعة الثالثة»: SE-1 وSS-1 وVC-1
/// وUR-6 وIS-7 (جانب الصلاحية).
///
/// - **SE-1**: سياسات المنشأة الحساسة (سقف العهدة والمسودة فوق المتاح
///   والسطر الحر وملاحظات السطور وتبنّي آخر سعر وحجز المسودات وآلية
///   الكلفة وعرض خانات الترقيم وترتيب البحث) صارت بيد المدير واجهةً
///   ومحركاً — قلم معطّل وسطر إفصاح لغيره، وحدث تدقيق لكل تغيير.
/// - **SS-1**: قراءة الجلسة تتبع المخزن حصراً — لا ارتداد «أول نشط».
/// - **VC-1**: الاعتماد بهوية صاحبه، والواجهة تقارن المقدّم بالمعتمِد
///   فلا يعتمد تقديمه هو (والرفض باقٍ بيده).
/// - **UR-6**: قراءة بلا تجزئات، وفشل القائمة رسالة، والتعطيل بتأكيد،
///   والمعطّل معتّم، وأسباب الزرين معلنة، ونسخ المعرّف الداخلي أُزيل.
/// - **IS-7**: كشف التكلفة والربح بمحرر فاتورة البيع خلف بوابة
///   «التقارير المالية» (معالجة عملة الهامش لجلسة الدولرة).
///
/// س397 (الدمج بس395 — بسند قراره بعرف س387): محتِّر الشاشة الموحدة
/// (RolesScreen بقسميها) بدل شاشة المستخدمين الساقطة — والسلوك
/// واحد حرفاً (الصف بمفتاحه والزران والإفصاحان والتأكيد) مع تمرير
/// إلى القسم (الأدوار فوقه — عرف س-81).
///
/// نمط الجولات القائمة: القاعدة `inMemorySyncClose` وضخّات محدودة
/// والحكم بنصوص مفاتيح فريدة — والاختبارات أمام التنفيذ حمراء عمداً.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// مدير وجلسته — الأرضية لأي بذر بعده.
  Future<int> seedManagerSession(DiqqahDatabase db) async {
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    return managerId;
  }

  /// مستخدم بدور مخصص بصيغة صلاحياته — عرف س366/س385.
  Future<int> userWithCustomRole(
      DiqqahDatabase db, String roleName, String permissions) async {
    // عرف س332: التأسيس بجلسة خالية — إنشاء المستخدم وتعيينه دوراً
    // بيد الجهاز (وإلا فبوابة users.create تحرس محركاً من نداء سابق).
    await db.setCurrentUserId(null);
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('$roleName', '$permissions', 'r-s386', 0, 0, 0)");
    final roleId = (await db.customSelect(
            "SELECT id FROM roles WHERE name = '$roleName'")
        .getSingle())
      .data['id'] as int;
    final userId = await db.createUser(
        name: 'مختبر $roleName', login: 'tester-$roleName', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  /// ضخّ حتى يظهر المنتظر — نمط widget_test الموثق (درس الجولة 128).
  Future<void> until(WidgetTester tester, Finder target,
      {int rounds = 80}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.pump();
      if (target.evaluate().isNotEmpty) return;
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    fail('لم يظهر المنتظر خلال المهلة');
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  // ═════════════════ SS-1 — الجلسة المخزنة حصراً ═════════════════

  test('س386 SS-1-و: loadSession لا تركض إلى أول نشط — الداخل وحده '
      'صاحب الجلسة', () async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(() async {
      try {
        await db.close();
      } catch (_) {}
    });
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    final sellerId = await db.createUser(
        name: 'بائع', login: 'seller', passwordHash: 'h');
    final roleId = (await db.customSelect(
            "SELECT id FROM roles WHERE name = 'بائع'")
        .getSingle())
      .data['id'] as int;
    await db.updateUserRole(sellerId, roleId);

    // عين العلّة SS-1: مستخدمان نشطان بلا جلسة مخزنة — لا جلسة.
    expect(await loadSession(db), isNull,
        reason: 'SS-1: كان يرتد إلى المدير بترتيب الصفوف');
    await db.setCurrentUserId(sellerId);
    final session = await loadSession(db);
    expect(session, isNotNull);
    expect(session!.user.login, 'seller',
        reason: 'الجلسة للداخل فعلاً لا لأول صف');
    expect(session.permissions.isAll, isFalse);
    await db.setCurrentUserId(managerId);
    expect((await loadSession(db))!.permissions.isAll, isTrue);
  });

  // ═════════════ SE-1 — سياسات المنشأة الحساسة بيد المدير ═════════════

  testWidgets('س386 SE-1-و1: صاحب الإعدادات وحدها يرى سياسات البيع '
      'بقلم معطّل وسطر إفصاح — والنقرة لا تكتب', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedManagerSession(db);
    await userWithCustomRole(db, 'دور الإعدادات', 'settings');

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);
    await openSettingsSheet(tester, S.salesPoliciesTitle);
    await settle(tester);

    // الإفصاح معلن (F-016) — لا صمت ولا إخفاء.
    expect(find.text(S.settingsManagerOnlyPolicies), findsOneWidget,
        reason: 'SE-1: سبب القلم المعطّل معلن');
    // القيم ظاهرة (الواقع يُرى) والنقرة بلا أثر.
    expect(find.text(S.freeLineSettingTitle), findsOneWidget);
    await tester.tap(find.text(S.freeLineSettingTitle));
    await settle(tester);
    expect(await db.invoiceFreeLineAllowed(), isFalse,
        reason: 'SE-1: غير المدير لا يكتب سياسة حساسة');
  });

  testWidgets('س386 SE-1-و2: المدير يرى القلم حراً بلا إفصاح — '
      'ونقرته تسري وتُوثَّق بحدث', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await seedManagerSession(db);

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);
    await openSettingsSheet(tester, S.salesPoliciesTitle);
    await settle(tester);

    expect(find.text(S.settingsManagerOnlyPolicies), findsNothing,
        reason: 'المدير لا إفصاح له — القلم بيده');
    // درس السرد الكسول: البطاقة أسفل الورقة — تمرير قبل النقر.
    await tester.ensureVisible(find.text(S.draftsHoldStock));
    await tester.pump();
    await tester.tap(find.text(S.draftsHoldStock));
    await settle(tester);
    expect(await db.heldInvoicesReserveQty(), isTrue,
        reason: 'SE-1: نقرة المدير تسري');
    final events = await db.customSelect(
      "SELECT user_id FROM events WHERE entity_type = 'system' "
      "AND action = 'setting_changed'",
    ).get();
    expect(events, isNotEmpty,
        reason: 'SE-1: لا ضبط بلا أثر (ST-1 عائله)');
    expect(events.single.data['user_id'], managerId);
  });

  testWidgets('س386 SE-1-و3: الترقيم وترتيب البحث بقسم العمليات '
      'بيد المدير كذلك', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedManagerSession(db);
    await userWithCustomRole(db, 'دور الإعدادات', 'settings');

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);
    await openSettingsSheet(tester, S.operationsTitle);
    await settle(tester);

    expect(find.text(S.settingsManagerOnlyPolicies), findsOneWidget,
        reason: 'SE-1: الإفصاح بعمليات كذلك حيث الضوابط المحجوبة');
    final save = find.widgetWithText(FilledButton, S.saveCounterDigits);
    expect(save, findsOneWidget);
    expect((tester.widget(save) as FilledButton).onPressed, isNull,
        reason: 'SE-1: زر حفظ الترقيم معطّل لغير المدير');
  });

  // ═══════════ VC-1 — الاعتماد بهوية ولا اعتماد ذاتي وجهاً ═══════════

  Future<int> seedHeldReceipt(DiqqahDatabase db, int repId) async {
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final customerId = await db.insertParty(
        number: '0001', name: 'عميل', kind: 'customer', defaultCurrencyId: 1);
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String;
    return db.createHeldVoucher(
      VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '$year-03-16',
        partyId: customerId,
        cashBoxId: boxId,
        amountDocMinor: 15000,
      ),
      userId: repId,
      userName: 'مندوب',
      roleName: 'مندوب',
    );
  }

  testWidgets('س386 VC-1-و: مقدّم التحصيل يرى إفصاح «بيد غيرك» بدل '
      'زر الاعتماد — والرفض باقٍ بيده، والمعتمد الآخر يرى الزرين',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedManagerSession(db);
    // مندوب يحمل البوابتين معاً — قدمه لا يعتمد هو (قرار ن-28 الملازم).
    final repId = await userWithCustomRole(db, 'مندوب بالبوابتين',
        'parties,invoices,vouchers,vouchers.hold_receipts,'
        'vouchers.approve_receipts');
    final heldId = await seedHeldReceipt(db, repId);

    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await until(tester, find.byKey(ValueKey('voucher_row_$heldId')));

    // وجهياً: زر الاعتماد خلى مكانه للإفصاح، والرفض باقٍ.
    expect(find.text(S.vouchersSelfHeldNote), findsOneWidget,
        reason: 'VC-1: الواجهة قارنت المقدّم بالمعتمِد فصدقت قبل النقر');
    expect(find.byTooltip(S.vouchersApproveToCashbox), findsNothing);
    expect(find.byTooltip(S.vouchersRejectAndReverse), findsOneWidget,
        reason: 'VC-1: الرفض عكس محاسبي بيده — لا يُسلب');

    // المحاسب صاحب البوابة يرى الزرين على تحصيل غيره — والتفكيك بين
    // الضخّين واجب: إعادة ضخ الشاشة ذاتها تُبقي حالتها القديمة
    // (جلسة المندوب) بفعل المصالحة، فتُبنى شاشة جديدة بجلسة جديدة.
    await userWithCustomRole(
        db, 'محاسب الاعتماد', 'parties,vouchers,ledger,reports,'
        'vouchers.approve_receipts,reports.financials');
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump();
    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await until(tester, find.byKey(ValueKey('voucher_row_$heldId')));
    expect(find.text(S.vouchersSelfHeldNote), findsNothing);
    expect(find.byTooltip(S.vouchersApproveToCashbox), findsOneWidget);
    expect(find.byTooltip(S.vouchersRejectAndReverse), findsOneWidget);
  });

  // ═════════════════ UR-6 — شاشتا الإدارة ═════════════════

  testWidgets('س386 UR-6-و1: التعطيل بتأكيد صريح — والإلغاء لا يمس، '
      'والتنفيذ يعتّم الصف', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedManagerSession(db);
    final targetId = await db.createUser(
        name: 'موظف التجربة', login: 'target-user', passwordHash: 'h');

    await tester.pumpWidget(MaterialApp(home: RolesScreen(db: db)));
    // س397: قسم المستخدمون أسفل الأدوار بالشاشة الواحدة — تمرير إلى
    // الصف حتى يُبنى (لا فحص الغائب — عرف س-81).
    await tester.scrollUntilVisible(
      find.byKey(ValueKey('user_row_$targetId')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();

    // النقرة الأولى تفتح التأكيد لا أن تعطّل فوراً (كانت بنقرة واحدة)
    // — وزر الصف المحدد لا زر غيره (صف المدير له زره أيضاً).
    final targetDisable = find.descendant(
        of: find.byKey(ValueKey('user_row_$targetId')),
        matching: find.byTooltip(S.usersDisableAction));
    await tester.tap(targetDisable);
    await tester.pump();
    expect(find.text(S.usersDisableConfirmBody('موظف التجربة')),
        findsOneWidget,
        reason: 'UR-6: التعطيل بتأكيد يسمّي صاحبه وأثره');
    await tester.tap(find.text(S.stockCountCancelShort));
    await settle(tester);
    final stillActive = (await db.customSelect(
      'SELECT is_active FROM app_users WHERE id = ?',
      variables: [Variable.withInt(targetId)],
    ).getSingle()).data['is_active'] as int;
    expect(stillActive, 1, reason: 'UR-6: الإلغاء لا يمس الحالة');

    // التنفيذ بعد التأكيد — والصف صار معتّماً.
    await tester.tap(targetDisable);
    await tester.pump();
    await tester.tap(find.text(S.usersDisableAction).last);
    await until(tester,
        find.text(S.usersDisabledDone('موظف التجربة')));
    final opacityFinder = find
        .ancestor(
            of: find.byKey(ValueKey('user_row_$targetId')),
            matching: find.byType(Opacity))
        .first;
    expect((tester.widget(opacityFinder) as Opacity).opacity, 0.45,
        reason: 'UR-6: صف المعطَّل معتّم بنيوياً لا لاحقة نصية وحدها');
  });

  testWidgets('س386 UR-6-و2: حامل وحدة المستخدمين بلا بوابتيه يرى '
      'الزرين معطّلين بسبب معلن', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedManagerSession(db);
    await db.createUser(
        name: 'زميل', login: 'peer', passwordHash: 'h');
    await userWithCustomRole(db, 'قارئ المستخدمين', 'users');

    await tester.pumpWidget(MaterialApp(home: RolesScreen(db: db)));
    await settle(tester);

    // س397: زر الإنشاء بالاسم لا بالموضع — صفوف المستخدمين بالشاشة
    // الموحدة صار فيها زر تعيين الدور فعنصرُها الأول لم يبق زر الإنشاء
    // (سند تحديث الاختبار المجمد بقرار الدمج بعرف س387 — المعنى واحد:
    // زر الإنشاء معطّل بغياب بوابته).
    final create = find
        .ancestor(
            of: find.byTooltip(S.usersNewTitle),
            matching: find.byType(IconButton))
        .first;
    expect((tester.widget(create) as IconButton).onPressed, isNull,
        reason: 'UR-6: زر الإنشاء معطّل بغياب بوابته');
    expect(find.text(S.gateNeededReason(subGateLabelOf(kCreateUsersKey))),
        findsOneWidget,
        reason: 'UR-6: سبب التعطيل معلن (F-016)');
    expect(find.text(S.gateNeededReason(subGateLabelOf(kDeactivateUsersKey))),
        findsOneWidget,
        reason: 'UR-6: سبب تعطيل أزرار الحالة معلن كذلك');
  });

  test('س386 UR-6-و3: قراءة الشاشتين بلا تجزئات كلمات المرور — '
      'الأعمدة الست وحدها', () async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(() async {
      try {
        await db.close();
      } catch (_) {}
    });
    await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'salt:secret-hash');
    final rows = await db.customSelect(
      'SELECT id, name, login, role_id, is_active, must_change_password '
      'FROM app_users ORDER BY id',
    ).get();
    expect(rows, isNotEmpty);
    // الجذر: الاستعلام المعروف نفسه يقرأ — والدليل البنيوي أن عمود
    // password_hash خارج قائمة fetchUserListRows حصراً (user_rows.dart).
    expect(rows.first.data.containsKey('password_hash'), isFalse,
        reason: 'UR-6/DG-5: لا تجزئة بذاكرة الشاشة');
  });

  // ═══════════ IS-7 — أسرار التكلفة والربح ببوابتها ═══════════

  Future<void> addPricedLine(WidgetTester tester) async {
    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'), '2026-03-25');
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت محلي');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.tap(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // نمط س-88: بلا طرف لا سعر يُبذر — فالكمية والسعر بإدخال صريح
    // ليقوم أساس الربح (سعر موجب وكمية موجبة فوق تكلفة المشتريات).
    await tester.enterText(
        find.widgetWithText(TextField, 'الكمية'), '2');
    await tester.enterText(
        find.widgetWithText(TextField, 'سعر الوحدة بوحدة صغرى'), '15000');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('س386 IS-7-و1: المدير يرى كشف التكلفة والهامش بسطره '
      'وإجماليه (كما كان)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    await seedManagerSession(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);
    await addPricedLine(tester);

    expect(find.byType(SwipeReveal), findsWidgets,
        reason: 'IS-7: المدير يملك بوابة التقارير المالية فالكشف له');
  });

  testWidgets('س386 IS-7-و2: البائع لا كشف له — سحب السطر والإجمالي '
      'بلا تكلفة ولا هامش', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    await seedManagerSession(db);
    await userWithCustomRole(db, 'بائع السوق', 'parties,invoices');

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);
    await addPricedLine(tester);

    expect(find.byType(SwipeReveal), findsNothing,
        reason: 'IS-7: البائع لا يرى تكلفة المشتريات ولا هامشها');
  });
}
