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

/// سلسلتا مستقبل متتاليتان (تقرير الشاشة فمستقبل التنويه) — درس س452:
/// ضخّتان تفيان بالقفزتين.
Future<void> settle2(WidgetTester tester) async {
  await settle(tester);
  await settle(tester);
}

/// اختبارات س452 (توسيع العرض الاسترشادي بأمر المالك — الجواب 8):
/// التنويه المشترك يظهر عند وجود فروق تقييم فعلية (صندوق أجنبي برصيد
/// وسعر تغيّر) على الميزان والميزانية والذمم — ولا يظهر بلا فروق —
/// وبشاهد إيجابي يثبت فتح الشاشة (درس الجولتين: findsNothing وحدها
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
      await tester.ensureVisible(f.last);
      await tester.pump();
    }
  }

  Future<int> usdId(DiqqahDatabase db) async => (await db.customSelect(
        "SELECT id FROM currencies WHERE code = 'USD'",
      ).getSingle()).data['id'] as int;

  Future<int> capitalId(DiqqahDatabase db) async => (await db.customSelect(
        "SELECT id FROM accounts WHERE code = '311'",
      ).getSingle()).data['id'] as int;

  Future<String> fiscalYear(DiqqahDatabase db) async =>
      (await db.customSelect('SELECT name FROM fiscal_years')
              .getSingle()).data['name'] as String;

  /// عُدة الفروق الفعلية (عين س441 بواجهته): صندوق دولار برصيد حقيقي
  /// (قبض 100 دولار بلقطة سعره) ثم سعر أحدث يختلف — فالفارق استرشادي
  /// حي، والتنويه صادق لا مجرد وجود صندوق فارغ.
  Future<void> seedUsdPosition(DiqqahDatabase db) async {
    final usd = await usdId(db);
    final year = await fiscalYear(db);
    await db.exchangeRateRecord(
        currencyId: usd, date: '$year-03-01', rateToBase: 15000 * fxRateScale);
    final usdBox =
        await db.createCashBox(name: 'صندوق الدولار', currencyId: usd);
    final v = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '$year-03-10',
      directAccountId: await capitalId(db),
      cashBoxId: usdBox,
      currencyId: usd,
      fxRate: 15000 * fxRateScale,
      amountDocMinor: 10000, // 100 دولار (خانتان صغريتان)
    ));
    await db.postVoucher(v);
    await db.exchangeRateRecord(
        currencyId: usd, date: '$year-03-20', rateToBase: 15050 * fxRateScale);
  }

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
    expect(find.textContaining('8,050.00'), findsOneWidget,
        reason: 'س452: الميزان فُتح فعلًا — دورة البذر المعروفة');
    expect(find.textContaining('قيم استرشادية'), findsNothing,
        reason: 'س452: بلا صناديق أجنبية ولا ذمم أجنبية فلا تنويه');
  });

  testWidgets('س452: فرق تقييم حقيقي يجعل التنويه على الميزان — '
      'والميزانية والذمم كذلك (الوIDGET المشترك)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484: عُدة الفروق بتواريخها الثابتة (مارس) فتجمَّد سنتها أولاً —
    // لا سعر مستقبلاً بعد اليوم (درس رأس السنة).
    await freezeFiscalYear(db);
    await seedKnownCycle(db);
    await seedUsdPosition(db);

    // الميزان عبر قائمة التقارير.
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    await _scrollToText(tester, 'ميزان المراجعة');
    await tester.tap(find.text('ميزان المراجعة'));
    await settle2(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: صندوق أجنبي برصيد وفرق سعر — أرصدة الميزان استرشادية');

    // الميزانية مباشرة (شاشة عامة).
    await tester.pumpWidget(MaterialApp(home: BalanceSheetView(db: db)));
    await settle2(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: أصول وخصوم الميزانية بلقطة أسعارها');

  });

  testWidgets('س452: الذمم المدينة والدائنة — التنويه المشترك معها '
      '(كتلة مستقلة بنمط s302 — بذر الذمم من دورة البذر فلا خروج '
      'مبكراً بلا بيانات)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484: عُدة الفروق بتواريخها الثابتة (مارس) فتجمَّد سنتها أولاً —
    // لا سعر مستقبلاً بعد اليوم (درس رأس السنة).
    await freezeFiscalYear(db);
    await seedKnownCycle(db);
    await seedUsdPosition(db);

    // عين s302 حرفاً: ضخّتان خفيفتان ثم الوصول بالتمرير فاللمس.
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await _scrollToText(tester, 'الذمم المدينة والدائنة');
    await tester.tap(find.text('الذمم المدينة والدائنة'));
    await settle2(tester);
    expect(find.textContaining('قيم استرشادية'), findsOneWidget,
        reason: 'س452: الذمم تُعرض والتنويه المشترك معها');
  });
}
