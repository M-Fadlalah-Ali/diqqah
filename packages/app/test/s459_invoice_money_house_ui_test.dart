import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س459 (الفواتير على النواة — الوحدة الثامنة): هجرة مال
/// الفواتير لبيت المال — السعر والخصم بلسان الإنسان (كسر عشري
/// مقبول) والمخزن بوحداته الصغرى الصحيحة — والإجمالي الحي بلسانه.
void main() {
  installTestTimeoutGuard();

  testWidgets('س459: سعر السطر بلسان الإنسان — كسر مقبول والإجمالي '
      'الحي والمخزن بوحداته الصغرى', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, key: const ValueKey('s459-1'))));
    await settle(tester);

    // اختيار الصنف — سعره الافتراضي يبذر بلسان الإنسان.
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')).first, 'زيت');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('زيت محلي').last);
    await tester.pump();
    await tester.tap(find.textContaining('زيت محلي').last);
    await tester.pump(const Duration(milliseconds: 100));

    // الكمية 2 والسعر 150.5 بلسان الإنسان — المنسق الموحد يقبل الكسر.
    await tester.enterText(
        find.widgetWithText(TextField, 'الكمية').first, '2');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'سعر الوحدة').first, '150.5');
    await tester.pump();

    // الإجمالي الحي بلسان الإنسان: 2 × 15,050 وحدة صغرى = 30,100 → 301.00.
    expect(find.textContaining('إجمالي السطر: 301.00'), findsOneWidget,
        reason: 'س459: الإجمالي الحي بلسان الإنسان ببيت المال');

    // وخصم السطر بلسانه كذلك: 10.5 → الإجمالي ينقص حياً.
    await tester.enterText(
        find.widgetWithText(TextField, 'خصم السطر').first, '10.5');
    await tester.pump();
    expect(find.textContaining('إجمالي السطر: 290.50'), findsOneWidget,
        reason: 'س459: خصم السطر بلسان الإنسان — 30,100 − 1,050');

    // الحفظ مسودة — المخزن بوحداته الصغرى الصحيحة لا الخام البشري.
    for (var i = 0;
        i < 10 && find.text('حفظ كمسودة').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('حفظ كمسودة'));
    await tester.pump();
    await tester.tap(find.text('حفظ كمسودة'));
    await settle(tester);

    final line = (await db.customSelect(
      'SELECT qty_base, unit_price_minor, discount_minor '
      'FROM invoice_lines ORDER BY id DESC LIMIT 1',
    ).getSingle()).data;
    expect(line['qty_base'], 2);
    expect(line['unit_price_minor'], 15050,
        reason: 'س459: 150.5 بلسان الإنسان = 15,050 وحدة صغرى مخزنة');
    expect(line['discount_minor'], 1050,
        reason: 'س459: خصم 10.5 بلسان الإنسان = 1,050 وحدة صغرى');
  });
}
