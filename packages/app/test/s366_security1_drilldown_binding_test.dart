import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/drilldown.dart';
import 'package:diqqah_app/items_screen.dart' show ItemEditScreen;
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/parties_screen.dart' show PartyEditScreen;
import 'package:diqqah_app/receivables_screen.dart' show PartyStatementPage;

import 'seed_cycle.dart';
import 'test_guard.dart';

/// س366 — الموجة المجمّعة، دفعة الأمان نقطة 1: ربط بطاقات التفصيل
/// بالصلاحيات (نقطة المراجعة 1 و4 معاً):
///
/// - **العرض مربوط**: ورقة الصنف بيد وحدة الأصناف وورقة الطرف بيد وحدة
///   الأطراف — ومن لا يملكها يرى رسالة لا صمت (F-016) ولا تُفتح الورقة.
/// - **الأقلام والبوابات**: القلم معطَّل لا مخفي بسطر إفصاح، وكل بلاطة
///   داخل الورقة تفتح ببابها (الفواتير، السندات، الكشف، الحركة، التقارير).
/// - **الحماية المزدوجة**: فحص الجلسة فحصاً جديداً قبل فتح شاشة التعديل —
///   فسقوط الصلاحية بعد فتح الورقة لا يفتح التعديل.
/// - **حركة المادة**: عمود الطرف حاضر لمن يملك رؤية الأطراف، ومحجوب
///   بسطر بديل لمن لا يملكها — والسطر نفسه يبقى فلا تتشوه المجاميع.
///
/// الجلسة الصريحة وحدها لا ارتداد العرض (عرف س332): بلا جلسة تُفتح
/// الأوراق كما كانت — فالاختبارات القائمة بلا جلسة لا تنكسر.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<int> idOf(DiqqahDatabase db, String table, String where) async =>
      (await db.customSelect('SELECT id FROM $table WHERE $where').getSingle())
          .data['id'] as int;

  /// مستخدم بدور نمطي من الأدوار المزروعة (بائع/مستخدم...).
  Future<int> userWithSeededRole(DiqqahDatabase db, String roleName) async {
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = '$roleName'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  /// مستخدم بدور مخصص بصيغة صلاحياته كما تُخزَّن — يعيد (المستخدم،
  /// المدير، الدور) لاستخدام المدير في سقوط الصلاحية لاحقاً.
  Future<(int, int, int)> userWithCustomRole(
      DiqqahDatabase db, String permissions) async {
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('دور الاختبار', '$permissions', 'r-test', 0, 0, 0)");
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = 'دور الاختبار'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return (userId, managerId, roleId);
  }

  Widget harness(DiqqahDatabase db, int itemId, int partyId) => MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Column(
              children: [
                TextButton(
                  key: const ValueKey('open-item'),
                  onPressed: () =>
                      showItemSheet(ctx, db, itemId, 'زيت محلي'),
                  child: const Text('open-item'),
                ),
                TextButton(
                  key: const ValueKey('open-party'),
                  onPressed: () =>
                      showPartySheet(ctx, db, partyId, 'عميل الأمل'),
                  child: const Text('open-party'),
                ),
              ],
            ),
          ),
        ),
      );

  testWidgets('س366-1: من لا يملك وحدة الأصناف لا يرى ورقة الصنف — رسالة '
      'لا صمت (مثال المراجعة: البائع من سطر الفاتورة)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");
    await userWithSeededRole(db, 'بائع');

    await tester.pumpWidget(harness(db, itemId, 1));
    await tester.tap(find.byKey(const ValueKey('open-item')));
    await settle(tester);

    expect(find.text(S.drillItemCardViewDenied), findsOneWidget,
        reason: 'رسالة المنع حاضرة لا صمت');
    expect(find.text(S.drillItemMovement), findsNothing,
        reason: 'الورقة لم تُفتح أصلاً');
  });

  testWidgets('س366-2: ورقة الطرف تُفتح لصاحب وحدة الأطراف وبواباتها '
      'الموروثة مفتوحة (البائع: الكشف بالجد لا بالسلب)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    await userWithSeededRole(db, 'بائع');

    await tester.pumpWidget(harness(db, 1, partyId));
    await tester.tap(find.byKey(const ValueKey('open-party')));
    await settle(tester);

    expect(find.text(S.drillPartyOf('عميل الأمل')), findsOneWidget,
        reason: 'الورقة فُتحت لصاحب وحدة الأطراف');
    expect(find.text(S.drillPartyCardEdit), findsOneWidget);
    expect(find.text(S.drillTileDenied(S.drillHisInvoices)), findsNothing,
        reason: 'البائع يملك الفواتير فالبلاطة مفتوحة');
    expect(find.text(S.drillTileDenied(S.drillHisVouchers)), findsNothing,
        reason: 'البائع يملك السندات فالبلاطة مفتوحة');
    expect(find.text(S.drillTileDenied(S.drillHisStatement)), findsNothing,
        reason: 'الكشف مفتوح بالجد — من كان يرى يبقى يرى');
  });

  testWidgets('س366-3: من لا يملك وحدة الأطراف لا يرى ورقة الطرف — رسالة '
      'لا صمت (دور الولادة الأعرى)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    await userWithSeededRole(db, 'مستخدم');

    await tester.pumpWidget(harness(db, 1, partyId));
    await tester.tap(find.byKey(const ValueKey('open-party')));
    await settle(tester);

    expect(find.text(S.drillPartyCardViewDenied), findsOneWidget);
    expect(find.text(S.drillPartyOf('عميل الأمل')), findsNothing,
        reason: 'الورقة لم تُفتح أصلاً');
  });

  testWidgets('س366-4: داخل ورقة الصنف كل بلاطة ببابها — الحركة بالبوابة '
      'والتقارير بوحدتها والمخزون بالأصناف (دور مخصص: أصناف وحدها)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");
    await userWithCustomRole(db, 'items');

    await tester.pumpWidget(harness(db, itemId, 1));
    await tester.tap(find.byKey(const ValueKey('open-item')));
    await settle(tester);

    expect(find.text(S.drillItemOf('زيت محلي')), findsOneWidget,
        reason: 'الورقة فُتحت لصاحب الأصناف');
    // الحركة: بلا البوابة الفرعية → معطَّلة بسطر إفصاح.
    expect(find.text(S.drillTileDenied(S.drillItemMovement)), findsOneWidget);
    // المبيعات والمشتريات: بلا وحدة التقارير → معطَّلة بسطر إفصاح.
    expect(find.text(S.drillTileDenied(S.drillHisSales)), findsOneWidget);
    expect(find.text(S.drillTileDenied(S.drillHisPurchases)), findsOneWidget);
    // رصيد المخزون: بيانات الصنف → مفتوح بلا سطر منع.
    expect(find.text(S.drillItsStockBalance), findsOneWidget);
    expect(find.text(S.drillTileDenied(S.drillItsStockBalance)), findsNothing);
  });

  testWidgets('س366-5: الحماية المزدوجة — سقوط صلاحية الأصناف بعد فتح '
      'الورقة لا يفتح شاشة التعديل (فحص الجلسة قبل الفتح)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");
    final (userId, managerId, roleId) = await userWithCustomRole(db, 'items');

    await tester.pumpWidget(harness(db, itemId, 1));
    await tester.tap(find.byKey(const ValueKey('open-item')));
    await settle(tester);
    expect(find.text(S.drillItemCardEdit), findsOneWidget);

    // سقوط الصلاحية بعد فتح الورقة: الدور يفقد الأصناف.
    await db.setCurrentUserId(managerId);
    await db.updateRolePermissions(roleId, '');
    await db.setCurrentUserId(userId);

    await tester.tap(find.text(S.drillItemCardEdit));
    await settle(tester);

    expect(find.text(S.drillEditDenied), findsOneWidget,
        reason: 'رسالة المنع بعد الفحص الجديد');
    expect(find.byType(ItemEditScreen), findsNothing,
        reason: 'شاشة التعديل لم تُفتح');
  });

  testWidgets('س366-6: حركة المادة تعرض الطرف لمن يملك رؤيته وتحجبه عمن '
      'لا يملكها — السطر يبقى فلا تتشوه المجاميع', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");
    final (userId, managerId, _) =
        await userWithCustomRole(db, 'items,items.moves');

    // دور يرى الحركة بلا رؤية الأطراف: الاسمان محجوبان بسطر بديل.
    await tester.pumpWidget(MaterialApp(
      home: ItemStockMovesScreen(
          key: UniqueKey(),
          db: db,
          itemId: itemId,
          itemLabel: 'زيت محلي'),
    ));
    await settle(tester);
    expect(find.textContaining(S.drillPartyHidden), findsNWidgets(2),
        reason: 'سطرا الشراء والبيع: الطرف محجوب بلا حذف السطر');
    expect(find.textContaining('عميل الأمل'), findsNothing);
    expect(find.textContaining('مورد الشرق'), findsNothing);
    expect(find.byType(ListTile), findsNWidgets(2),
        reason: 'السطران حاضران — الحجب لا يحذف');
    // والاسم المحجوب ليس اسماً فلا يُنقر: النقر لا يفتح بطاقة طرف.
    await tester.tap(find.textContaining(S.drillPartyHidden).first);
    await settle(tester);
    expect(find.text(S.drillPartyOf('عميل الأمل')), findsNothing,
        reason: 'الاسم البديل غير قابل للنقر');

    // وبالجلسة الكاملة: الاسم الحقيقي حاضر.
    await db.setCurrentUserId(managerId);
    await tester.pumpWidget(MaterialApp(
      home: ItemStockMovesScreen(
          key: UniqueKey(),
          db: db,
          itemId: itemId,
          itemLabel: 'زيت محلي'),
    ));
    await settle(tester);
    expect(find.textContaining('عميل الأمل'), findsOneWidget);
    expect(find.textContaining('مورد الشرق'), findsOneWidget);
    expect(find.textContaining(S.drillPartyHidden), findsNothing);
    expect(userId, isPositive);
  });

  testWidgets('س366-7: ورقة الطرف لحامل الوحدة وحدها — الفواتير والسندات '
      'والكشف معطَّلة بسطر إفصاح (البوابة لا تُمنح بالوحدة)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    await userWithCustomRole(db, 'parties');

    await tester.pumpWidget(harness(db, 1, partyId));
    await tester.tap(find.byKey(const ValueKey('open-party')));
    await settle(tester);

    expect(find.text(S.drillPartyOf('عميل الأمل')), findsOneWidget);
    expect(find.text(S.drillTileDenied(S.drillHisInvoices)), findsOneWidget);
    expect(find.text(S.drillTileDenied(S.drillHisVouchers)), findsOneWidget);
    expect(find.text(S.drillTileDenied(S.drillHisStatement)), findsOneWidget);
  });

  testWidgets('س366-8: كشف حساب الطرف يُحجب عن حامل الوحدة دون البوابة — '
      'وبالبوابة يُفتح (التنفيذ في الجسم فكل مواضعه تتبعه)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    final (_, managerId, _) = await userWithCustomRole(db, 'parties');

    await tester.pumpWidget(MaterialApp(
      home: PartyStatementScreen(
          key: UniqueKey(),
          db: db,
          partyId: partyId,
          partyName: 'عميل الأمل'),
    ));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.drillHisStatement)), findsOneWidget);

    await db.setCurrentUserId(managerId);
    await tester.pumpWidget(MaterialApp(
      home: PartyStatementScreen(
          key: UniqueKey(),
          db: db,
          partyId: partyId,
          partyName: 'عميل الأمل'),
    ));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.drillHisStatement)), findsNothing);
    expect(find.textContaining('الصافي النهائي'), findsWidgets,
        reason: 'الكشف ظهر لصاحب البوابة');
  });

  testWidgets('س366-9: كشف الطرف بصفحة الذمم يتبع الحكم نفسه — لا كشف '
      'لحامل الوحدة دون البوابة من أي مدخل', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    await userWithCustomRole(db, 'parties');

    await tester.pumpWidget(MaterialApp(
      home: PartyStatementPage(
          db: db, partyId: partyId, partyName: 'عميل الأمل'),
    ));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.drillHisStatement)), findsOneWidget);
  });

  testWidgets('س366-10 (استدراك QA): قائمة فواتير الطرف تحمي نفسها — '
      'حامل الأطراف دون الفواتير يرى رسالة المنع لا القائمة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    await userWithCustomRole(db, 'parties');

    await tester.pumpWidget(MaterialApp(
      home: PartyInvoicesScreen(
          key: UniqueKey(), db: db, partyId: partyId, partyName: 'عميل الأمل'),
    ));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.drillHisInvoices)), findsOneWidget);
    expect(find.byType(ListTile), findsNothing,
        reason: 'لا صف فاتورة يُعرض قبل المنع');
  });

  testWidgets('س366-11 (استدراك QA): الحماية المزدوجة لقلم الطرف — سقوط '
      'صلاحية الأطراف بعد فتح الورقة لا يفتح شاشة تعديل الطرف',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    final (userId, managerId, roleId) = await userWithCustomRole(db, 'parties');

    await tester.pumpWidget(harness(db, 1, partyId));
    await tester.tap(find.byKey(const ValueKey('open-party')));
    await settle(tester);
    expect(find.text(S.drillPartyCardEdit), findsOneWidget);

    await db.setCurrentUserId(managerId);
    await db.updateRolePermissions(roleId, '');
    await db.setCurrentUserId(userId);

    await tester.tap(find.text(S.drillPartyCardEdit));
    await settle(tester);
    expect(find.text(S.drillEditDenied), findsOneWidget);
    expect(find.byType(PartyEditScreen), findsNothing,
        reason: 'شاشة تعديل الطرف لم تُفتح');
  });

  testWidgets('س366-12 (استدراك QA): اسم الطرف الحقيقي في حركة المادة '
      'منقورٌّ إلى بطاقته (كل اسم مدخل — س-143)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");
    final (_, managerId, _) = await userWithCustomRole(db, 'items,items.moves');
    await db.setCurrentUserId(managerId);

    await tester.pumpWidget(MaterialApp(
      home: ItemStockMovesScreen(
          key: UniqueKey(),
          db: db,
          itemId: itemId,
          itemLabel: 'زيت محلي'),
    ));
    await settle(tester);
    await tester.tap(find.textContaining('عميل الأمل'));
    await settle(tester);
    expect(find.text(S.drillPartyOf('عميل الأمل')), findsOneWidget,
        reason: 'النقر على الاسم فتح ورقة الطرف');
  });
}
