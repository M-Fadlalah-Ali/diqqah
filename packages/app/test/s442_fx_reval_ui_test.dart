import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/periods_screen.dart';

import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 ذاته.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س442 (بند الدولرة الثاني — جولة الواجهة): زر «إعادة تقييم
/// العملات» بشاشة الفترات والإقفال يفتح معاينته (السعر بتاريخه وصافي
/// الفرق باتجاهه على 44/55) والترحيل بيد صريحة — قرار الجلسة التاسعة/
/// السؤال 3 «زر مع معاينة».
void main() {
  installTestTimeoutGuard();

  /// أرضية: صندوق دولار يستقبل تحويلاً بين عملتين (س439) فيصير له موضع
  /// أصلي بالدولار — وسعر جديد يصعد فيولّد فرق تقييم.
  Future<DiqqahDatabase> fundedUsdWithRise() async {
    final db = DiqqahDatabase.inMemorySyncClose();
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String;
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final capitalId = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '311'",
    ).getSingle()).data['id'] as int;
    final fund = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '$year-03-10',
      directAccountId: capitalId,
      cashBoxId: boxId,
      amountDocMinor: 300000000,
    ));
    await db.postVoucher(fund);
    final usdId = (await db.customSelect(
      "SELECT id FROM currencies WHERE code = 'USD'",
    ).getSingle()).data['id'] as int;
    final usdBox =
        await db.createCashBox(name: 'صندوق الدولار', currencyId: usdId);
    final t = await db.createCashTransferDraft(CashTransferDraft(
      dateText: '$year-03-11',
      fromBoxId: boxId,
      toBoxId: usdBox,
      amountDocMinor: 150000000,
      toAmountDocMinor: 10000, // 100.00 دولار بلقطة 150.00
      toFxRate: 15000 * fxRateScale,
    ));
    await db.postCashTransfer(t);
    await db.customStatement(
      'INSERT INTO exchange_rate (currency_id, date, rate_to_base, uuid, '
      'created_at, updated_at, is_deleted) '
      "SELECT id, ?, ?, ?, 0, 0, 0 FROM currencies WHERE code = 'USD'",
      ['$year-03-12', 16000 * fxRateScale, 'rate-uuid-test'],
    );
    return db;
  }

  testWidgets('س442: الزر يفتح المعاينة — السعر بتاريخه وصافي الربح '
      'على 44 — والترحيل بيد صريحة', (tester) async {
    final db = await fundedUsdWithRise();
    addTearDown(db.close);

    await tester
        .pumpWidget(MaterialApp(home: PeriodsScreen(db: db)));
    await settle(tester);

    // الزر بشريط الفترات والإقفال.
    expect(find.text(S.fxRevalTitle), findsOneWidget);
    await tester.tap(find.text(S.fxRevalTitle));
    await tester.pumpAndSettle();
    await settle(tester);

    // المعاينة: الدولار بآخر سعر 16000 بتاريخه — وصافي ربح التقييم
    // 100,000.00 دائن 44 (الموضع 100$ × 160.00 مقابل 150,000.00).
    // س484: سنة القاعدة ديناميكية (بذر التأسيس بساعة اليوم) فتاريخ
    // السعر في العبارة كذلك — لا رقم سنة ثابت بعد اليوم.
    final rateYear = (await db
            .customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String;
    final rateDate = '$rateYear-03-12';
    expect(
        find.textContaining(S.fxRevalRateLine('USD', '16000', rateDate)),
        findsOneWidget,
        reason: 'س442: السعر بتاريخه يُرى قبل الترحيل');
    expect(find.textContaining(S.fxRevalGainLine('100,000.00')),
        findsOneWidget,
        reason: 'س442: صافي الربح يُرى باتجاهه على 44');

    // الترحيل بيد صريحة — ثم بشارة عدد العملات المقيَّمة.
    await tester.tap(find.text(S.fxRevalPost));
    await tester.pumpAndSettle();
    expect(find.textContaining(S.fxRevalPostedDone(1)), findsOneWidget);
    await tester.tap(find.text(S.cancelAction));
    await tester.pumpAndSettle();
  });

  testWidgets('س442: بلا فروق — لسان «لا فروق تقييم» الصادق', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester
        .pumpWidget(MaterialApp(home: PeriodsScreen(db: db)));
    await settle(tester);
    await tester.tap(find.text(S.fxRevalTitle));
    await tester.pumpAndSettle();
    await settle(tester);

    // الدولار حاضر بلا سعر — فلسانه الصادق وبلا أسطر تقييم.
    expect(find.textContaining(S.fxRevalNoRate('USD')), findsOneWidget);
    expect(find.textContaining(S.fxRevalGainLine('')), findsNothing);
    expect(find.textContaining(S.fxRevalLossLine('')), findsNothing);
    await tester.tap(find.text(S.cancelAction));
    await tester.pumpAndSettle();
  });
}
