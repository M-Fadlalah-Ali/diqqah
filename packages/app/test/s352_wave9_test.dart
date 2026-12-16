import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/orders_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س352 الواجهية (موجة م9): ن-74 — حقل التاريخ بالأمر نص حر
/// فتاريخ وهمي مطبوع بيد كان يمر إلى قاعدة الأرقام، وبالمدقق الجديد
/// يوسم الحقل برسالة تسمّي علته (نمط D-288 الموثق بالإشعار الموحد).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  testWidgets('ن-74: تاريخ أمر وهمي يُرفض برسالة التاريخ الصريحة — '
      'لا برسالة المدقق العامة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(
        home: OrderEditScreen(db: db, direction: OrderDirection.sale)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // الطرف والصنف والكمية — نمط س123-2 القائم.
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final partyRow = find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_'));
    await tester.ensureVisible(partyRow.last);
    await tester.pump();
    await tester.tap(partyRow.last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت محلي');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.tap(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.widgetWithText(TextField, 'الكمية'), '10');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // تاريخ وهمي مطبوع بيد — الحقل نص حر بجوار منتقي التقويم.
    final dateField = find.widgetWithText(TextField, 'تاريخ الأمر');
    expect(dateField, findsOneWidget);
    await tester.ensureVisible(dateField);
    await tester.pump();
    await tester.enterText(dateField, '2026-02-31');
    await tester.pump();

    // حلقة التمرير الموثقة إلى زر الحفظ (درس السرد الكسول س35/س36).
    for (var i = 0;
        i < 14 && find.text('حفظ كمسودة').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('حفظ كمسودة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // الإشعار الموحد يسمّي التاريخ بعينه (D-288) — والقاعدة لم تُكتب.
    expect(
        find.textContaining('تاريخ الأمر غير حقيقي — اكتب تاريخاً صالحاً'),
        findsOneWidget);
    final orders = await db.customSelect(
        'SELECT COUNT(*) AS c FROM orders WHERE is_deleted = 0').get();
    expect(orders.single.data['c'], 0,
        reason: 'لا أمر بتاريخ لم يوجد — ن-74');
  });
}
