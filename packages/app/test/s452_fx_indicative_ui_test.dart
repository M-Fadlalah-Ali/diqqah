import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/reports_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س452 (توسيع العرض الاسترشادي بأمر المالك — الجواب 8):
/// التنويه المشترك يظهر بوجود مركز عملة أجنبية (صندوق أجنبي) على
/// الميزان والميزانية والذمم الثلاثة معاً — ولا يظهر بلا مراكز.
void main() {
  installTestTimeoutGuard();

  /// الوصول لبند التقرير بقائمة التقارير بالتمرير — نمط reports_screen_test.
  Future<void> _scrollToText(WidgetTester tester, String text) async {
    for (var i = 0; i < 14 && find.text(text).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pump();
    }
    final f = find.text(text);
    if (f.evaluate().isNotEmpty) {
      await tester.ensureVisible(f);
      await tester.pump();
    }
  }

  Future<int> usdId(DiqqahDatabase db) async => (await db.customSelect(
        "SELECT id FROM currencies WHERE code = 'USD'",
      ).getSingle()).data['id'] as int;

  testWidgets('س452: بلا مركز أجنبي لا تنويه — دورة الأساس وحدها',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    await _scrollToText(tester, 'ميزان المراجعة');
    await tester.tap(find.text('ميزان المراجعة'));
    await settle(tester);

    expect(find.byType(ListView), findsWidgets);
    expect(find.textContaining('قيم استرشادية'), findsNothing,
        reason: 'س452: بلا صناديق أجنبية ولا ذمم أجنبية فلا تنويه');
  });

  testWidgets('س452: صندوق دولار يجعل التنويه على الميزان — والميزانية '
      'والذمم كذلك (الوIDGET المشترك)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final usd = await usdId(db);
    await db.createCashBox(name: 'صندوق الدولار', currencyId: usd);

    // الميزان عبر قائمة التقارير.
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    await _scrollToText(tester, 'ميزان المراجعة');
    await tester.tap(find.text('ميزان المراجعة'));
    await settle(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: صندوق أجنبي حي — أرصدة الميزان استرشادية');

    // الميزانية مباشرة (شاشة عامة).
    await tester.pumpWidget(MaterialApp(
        home: BalanceSheetView(db: db)));
    await settle(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: أصول وخصوم الميزانية بلقطة أسعارها');

    // الذمم عبر قائمة التقارير.
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    await _scrollToText(tester, 'الذمم المدينة والدائنة');
    await tester.tap(find.text('الذمم المدينة والدائنة'));
    await settle(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: ذمم الطرف بفاتورة أجنبية بلقطة أساسها');
  });
}
