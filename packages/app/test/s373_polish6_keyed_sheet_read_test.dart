import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/drilldown.dart';
import 'package:diqqah_app/items_screen.dart' show ItemEditScreen;
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/parties_screen.dart' show PartyEditScreen;
import 'package:diqqah_app/statement_views.dart' show PartyStatementBody;

import 'seed_cycle.dart';
import 'test_guard.dart';

/// س373 — الموجة المجمّعة دفعة الصقل نقطة 6: استعلام الثِّقال —
/// مسارات التفرّع تنتقي صفها الواحد بمفتاحه لا بالجدول كاملاً.
///
/// العلة المُوثّقة من مراجعة المالك: بلاطات التعديل بأوراق التفرّع
/// وجسم كشف حساب الطرف كانت تقرأ جدول الأصناف أو الأطراف **كاملاً**
/// لانتقاء صف واحد — فعلى بيانات كبيرة ثقلٌ محسوس عند كل نقرة.
///
/// هنا يُثبَّت الانتقاء بالمفتاح حيث يقع — لا بجملة SQL مفحوصة
/// (فذلك باب طبقة التخزين باختبارها س373-ت) بل بسؤال المسار نفسه:
/// قاعدة اختبار تعدّ نداءات القراءة بالمفتاح فإذا فُتح مسار
/// التعديل أو الكشف فنداءٌ واحد بالمفتاح الصحيح — وارتدادُ القراءة
/// إلى الجدول الكامل يسقط الاختبار فوراً (الحارس هنا ساكن للاستهلاك
/// لا للجملة).
class _KeyedCountDb extends DiqqahDatabase {
  _KeyedCountDb() : super.inMemory();

  int itemByIdCalls = 0;
  int partyByIdCalls = 0;

  @override
  Future<Item?> itemById(int id) async {
    itemByIdCalls++;
    return super.itemById(id);
  }

  @override
  Future<Party?> partyById(int id) async {
    partyByIdCalls++;
    return super.partyById(id);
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

  testWidgets('س373-1: قلم ورقة الصنف ينتقي صفه بمفتاحه — نداء واحد '
      'لا جدول كامل', (tester) async {
    final db = _KeyedCountDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");

    await tester.pumpWidget(harness(db, itemId, 1));
    await tester.tap(find.byKey(const ValueKey('open-item')));
    await settle(tester);
    await tester.tap(find.text(S.drillItemCardEdit));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.byType(ItemEditScreen), findsOneWidget,
        reason: 'شاشة التعديل فُتحت (عرف س372 عبر نافذة الأم)');
    expect(db.itemByIdCalls, 1,
        reason: 'الانتقاء بمفتاح الصف نداءً واحداً لا قراءة الجدول كاملاً');
  });

  testWidgets('س373-2: قلم ورقة الطرف ينتقي صفه بمفتاحه — نداء واحد '
      'لا جدول كامل', (tester) async {
    final db = _KeyedCountDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");

    await tester.pumpWidget(harness(db, 1, partyId));
    await tester.tap(find.byKey(const ValueKey('open-party')));
    await settle(tester);
    await tester.tap(find.text(S.drillPartyCardEdit));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.byType(PartyEditScreen), findsOneWidget,
        reason: 'شاشة التعديل فُتحت (عرف س372 عبر نافذة الأم)');
    expect(db.partyByIdCalls, 1,
        reason: 'الانتقاء بمفتاح الطرف نداءً واحداً لا قراءة الجدول كاملاً');
  });

  testWidgets('س373-3: جسم كشف حساب الطرف يقرأ صف طرفه بمفتاحه — نداء '
      'واحد لا جدول الأطراف كاملاً', (tester) async {
    final db = _KeyedCountDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PartyStatementBody(
          db: db,
          partyId: partyId,
          partyName: 'عميل الأمل',
        ),
      ),
    ));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(db.partyByIdCalls, 1,
        reason: 'صف الطرف الواحد يُقرأ بمفتاحه لا بجدول الأطراف كاملاً');
  });
}
