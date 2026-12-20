import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/drilldown.dart';
import 'package:diqqah_app/items_screen.dart' show ItemEditScreen;
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/parties_screen.dart' show PartyEditScreen;

import 'seed_cycle.dart';
import 'test_guard.dart';

/// س372 — الموجة المجمّعة دفعة الصقل نقطة 5: سباق إغلاق الورقة.
///
/// العلة المُوثّقة من مراجعة المالك: زر «التعديل» بالورقة يفتح شاشة
/// التعديل عبر نافذة الورقة نفسها بعد إغلاقها — فإذا أتمّت الورقة
/// إغلاقها قبل اكتمال القراءة (قاعدة كبيرة = قراءة أبطأ) مات سياق
/// نافذتها وابتلع الفتح بلا شاشة ولا رسالة.
///
/// العلاج المعتمد: الفتح عبر نافذة الشاشة الأم — فهي باقية حية فوقها
/// الورقة وكل مساراتها، والسياق الميت لا يُستشهد به أصلاً. ومعه وجه
/// «رسالة لا صمت» (F-016): الصنف أو الطرف قد يُحذف من جلسة أخرى بين
/// فتح الورقة والنقر، فالفشل رسالة برمزه لا بلع.
///
/// ملاحظة عقدية: الجلسة الخالية تمر كما كانت (عرف س332 — الجهاز
/// الواحد بيد من يمسكه) فكل اختبارات هذه الدفعة بلا جلسة أصلاً.
/// والبطء المُسلَّح هنا قراءة صلاحيات بطيئة عقب النقر — يوثّق حرفياً
/// «الإغلاق اكتمل والقراءة لم تكتمل بعد» بلا سباق زمني عشوائي.
class _SlowPermsDb extends DiqqahDatabase {
  _SlowPermsDb() : super.inMemory();

  /// عند التسليح تقرأ صلاحيات الجلسة بعد مهلة تتجاوز إغلاق الورقة.
  bool slowPerms = false;

  @override
  Future<RolePermissions?> sessionPermissions() async {
    if (slowPerms) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return super.sessionPermissions();
  }
}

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

  testWidgets('س372-1: سباق إغلاق الورقة — القراءة البطيئة تعقب الإغلاق '
      'فتُفتح شاشة تعديل الصنف عبر نافذة الشاشة الأم', (tester) async {
    final db = _SlowPermsDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");

    await tester.pumpWidget(harness(db, itemId, 1));
    await tester.tap(find.byKey(const ValueKey('open-item')));
    await settle(tester);
    expect(find.text(S.drillItemCardEdit), findsOneWidget,
        reason: 'الورقة فُتحت بلا جلسة (عرف س332)');

    // التسليح: قراءة الصلاحية بعد النقر تتجاوز مهلة إغلاق الورقة —
    // فهذا هو السباق بعينه لا محاكاة له: الإغلاق يكتمل أولاً بإطارات
    // التمرير، ثم تكتمل القراءة البطيئة بعده والورقة قد ماتت.
    db.slowPerms = true;
    await tester.tap(find.text(S.drillItemCardEdit));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.byType(ItemEditScreen), findsOneWidget,
        reason: 'نافذة الأم حية بعد إغلاق الورقة فلا يُبتلع الفتح');
  });

  testWidgets('س372-2: السباق ذاته بورقة الطرف — شاشة تعديل الطرف تُفتح '
      'عبر نافذة الشاشة الأم', (tester) async {
    final db = _SlowPermsDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");

    await tester.pumpWidget(harness(db, 1, partyId));
    await tester.tap(find.byKey(const ValueKey('open-party')));
    await settle(tester);
    expect(find.text(S.drillPartyCardEdit), findsOneWidget,
        reason: 'الورقة فُتحت بلا جلسة (عرف س332)');

    db.slowPerms = true;
    await tester.tap(find.text(S.drillPartyCardEdit));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.byType(PartyEditScreen), findsOneWidget,
        reason: 'نافذة الأم حية بعد إغلاق الورقة فلا يُبتلع الفتح');
  });

  testWidgets('س372-3: الصنف المحذوف من جلسة أخرى — فشل الفتح رسالة لا '
      'صمت (F-016) وبطاقة التعديل لا تُفتح', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final unitId =
        (await db.customSelect('SELECT id FROM units LIMIT 1').getSingle())
            .data['id'] as int;
    // صنف بلا ذكر في أي مستند — حذفه لا يصطدم بمرجع.
    final freshId = await db.insertItem(
        sku: 'Z-777',
        name: 'صنف عابر',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 2000,
        priceCurrencyId: 1);

    await tester.pumpWidget(harness(db, freshId, 1));
    await tester.tap(find.byKey(const ValueKey('open-item')));
    await settle(tester);
    expect(find.text(S.drillItemCardEdit), findsOneWidget);

    await db.customStatement('DELETE FROM items WHERE id = $freshId');
    await tester.tap(find.text(S.drillItemCardEdit));
    await settle(tester);

    expect(find.text(S.drillEditItemGone), findsOneWidget,
        reason: 'الحذف من جلسة أخرى لا يُبتلع بصمت (F-016)');
    expect(find.byType(ItemEditScreen), findsNothing);
  });

  testWidgets('س372-4: الطرف المحذوف من جلسة أخرى — فشل الفتح رسالة لا '
      'صمت (F-016) وبطاقة التعديل لا تُفتح', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    // طرف بلا ذكر في أي مستند — حذفه لا يصطدم بمرجع.
    final freshId = await db.insertParty(
        number: '0099',
        name: 'طرف عابر',
        kind: 'customer',
        defaultCurrencyId: 1);

    await tester.pumpWidget(harness(db, 1, freshId));
    await tester.tap(find.byKey(const ValueKey('open-party')));
    await settle(tester);
    expect(find.text(S.drillPartyCardEdit), findsOneWidget);

    await db.customStatement('DELETE FROM parties WHERE id = $freshId');
    await tester.tap(find.text(S.drillPartyCardEdit));
    await settle(tester);

    expect(find.text(S.drillEditPartyGone), findsOneWidget,
        reason: 'الحذف من جلسة أخرى لا يُبتلع بصمت (F-016)');
    expect(find.byType(PartyEditScreen), findsNothing);
  });
}
