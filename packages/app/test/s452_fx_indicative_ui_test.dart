import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/reports_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// سلسلتا مستقبل متتاليتان (تقرير الشاشة فمستقبل التنويه) — درس س452:
/// ضخّتان تفيان بالقفزتين (جولة CI الأولى حمراء بعكس ذلك).
Future<void> settle2(WidgetTester tester) async {
  await settle(tester);
  await settle(tester);
}

/// اختبارات س452 (توسيع العرض الاسترشادي بأمر المالك — الجواب 8):
/// التنويه المشترك يظهر بوجود مركز عملة أجنبية (صندوق أجنبي) على
/// الميزان والميزانية والذمم — ولا يظهر بلا مراكز — وبشاهد إيجابي
/// يثبت فتح الشاشة لا فراغاً صامتاً (درس الجولتين: findsNothing وحدها
/// تجوز ولو لم تُفتح الشاشة أصلاً).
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

  testWidgets('س452: بلا مركز أجنبي لا تنويه — دورة الأساس وحدها '
      '(بشاهد إيجابي أن الميزان فُتح فعلًا)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    await _scrollToText(tester, 'ميزان المراجعة');
    await tester.tap(find.text('ميزان المراجعة'));
    await settle2(tester);

    // الشاهد الإيجابي: الميزان فُتح بمجموعه المعروف (دورة البذر).
    expect(find.textContaining('805,000'), findsOneWidget,
        reason: 'س452: الميزان فُتح فعلًا — دورة البذر المعروفة');
    expect(find.textContaining('قيم استرشادية'), findsNothing,
        reason: 'س452: بلا صناديق أجنبية ولا ذمم أجنبية فلا تنويه');
  });

  testWidgets('س452: صندوق دولار يجعل التنويه على الميزان — والميزانية '
      'والذمم كذلك (الوIDGET المشترك)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final usd = await usdId(db);
    await db.createCashBox(name: 'صندوق الدولار', currencyId: usd);

    // الميزان عبر قائمة التقارير.
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    await _scrollToText(tester, 'ميزان المراجعة');
    await tester.tap(find.text('ميزان المراجعة'));
    await settle2(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: صندوق أجنبي حي — أرصدة الميزان استرشادية');

    // الميزانية مباشرة (شاشة عامة).
    await tester.pumpWidget(
        MaterialApp(home: BalanceSheetView(db: db)));
    await settle2(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: أصول وخصوم الميزانية بلقطة أسعارها');

    // الذمم عبر قائمة التقارير — دورة البذر تجعل قائمتها غير فارغة
    // فالتنويه يُبنى (لا خروج مبكراً بلا بيانات).
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    await _scrollToText(tester, 'الذمم المدينة والدائنة');
    await tester.tap(find.text('الذمم المدينة والدائنة'));
    await settle2(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: ذمم الطرف بفاتورة أجنبية بلقطة أساسها');
  });
}
