import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/vouchers_screen.dart';

import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 ذاته.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س443 (التحسينان المعتمدان — الجوابان 5 و7): تحذير تقادم
/// آخر سعر مسجل (ثلاثة أيام) تحت حقل لقطة الصرف بنموذج السند —
/// والعمود التقديري بمراكز العملات (النقد + المستحق لك − المستحق
/// عليك بالأساس).
void main() {
  installTestTimeoutGuard();

  /// أرضية عين س418 القائم: صندوق دولار وسعر بتاريخه.
  Future<DiqqahDatabase> usdFixture(String rateDay, int rateScaled) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    final usdId = (await db.customSelect(
      "SELECT id FROM currencies WHERE code = 'USD'",
    ).getSingle()).data['id'] as int;
    await db.createCashBox(name: 'صندوق الدولار', currencyId: usdId);
    await db.exchangeRateRecord(
        currencyId: usdId, date: rateDay, rateToBase: rateScaled);
    return db;
  }

  /// فتح النموذج واختيار صندوق الدولار عين س418 (ضغطة الحقل كله
  /// ودرس الجولتين #376/#399).
  Future<void> pickUsdBox(WidgetTester tester) async {
    final fundField = find.widgetWithText(
        DropdownButtonFormField<int>, 'الصندوق — وعمله سند العملة');
    await tester.scrollUntilVisible(fundField, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(fundField.last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('صندوق الدولار').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('س443: آخر سعر متقادم (أقدم من ثلاثة أيام) يُبنَّه تحت '
      'حقل اللقطة', (tester) async {
    // سعر داخل سنة البذر المزروعة — بعيد أشهراً عن اليوم فمتقادم.
    final db = await usdFixture('2026-03-01', 15000 * fxRateScale);
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: VoucherEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await pickUsdBox(tester);

    expect(find.text(S.fxRateStaleWarning(3)), findsOneWidget,
        reason: 'س443: التقادم يُبنَّه تحت حقل اللقطة');
  });

  testWidgets('س443: السعر الحديث لا تحذير تحته', (tester) async {
    final now = DateTime.now();
    final day = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final db = await usdFixture(day, 15000 * fxRateScale);
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: VoucherEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await pickUsdBox(tester);

    expect(find.text(S.fxRateStaleWarning(3)), findsNothing,
        reason: 'س443: سعر اليوم حديث فلا تحذير');
  });
}
