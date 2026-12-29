import 'dart:convert' show utf8;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/currencies_screen.dart';

import 'test_guard.dart';

/// اختبارات س444 (استيراد أسعار CSV — الواجهة): زر الاستيراد بجوار
/// التسجيل اليدوي، وحوار تأكيد يسمي العدد والمدى، والمرفوضات تُعرض
/// بأسبابها المسماة — والصف كله أو لا شيء.
void main() {
  installTestTimeoutGuard();

  const nonBaseField = 'العملة (غير الأساسية)';
  const usdRow = 'USD — دولار أمريكي';
  const importButton = 'استيراد أسعار من ملف CSV';

  /// اختيار USD بحقل السعر التاريخي — نمط اختبار العملات القائم
  /// (تمرير المنسدل قبل لمسه — درس الجولة — و300 ملي بعد الفتح).
  Future<void> pickUsd(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(screen);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final dd =
        find.widgetWithText(DropdownButtonFormField<int>, nonBaseField);
    await tester.ensureVisible(dd);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(dd);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.descendant(
        of: find.byType(DropdownMenuItem<int>), matching: find.text(usdRow)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// ضغط زر الاستيراد (تحت طية القائمة الكسولة — التمرير قبله).
  Future<void> tapImport(WidgetTester tester) async {
    final btn = find.text(importButton);
    await tester.ensureVisible(btn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(btn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('س444: الملف السليم — حوار يسمي العدد والمدى ثم يدخل',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await pickUsd(
        tester,
        CurrenciesScreen(
          db: db,
          ratesCsvPickOverride: () async => (
            name: 'rates.csv',
            bytes: utf8.encode('2026-03-01,15000\n2026-03-02,15100\n'),
          ),
        ));

    await tapImport(tester);

    // الحوار: العدد والمدى والتجميد — بلا حفظ صامت (عرف CR-4).
    expect(find.text('تأكيد استيراد الأسعار'), findsOneWidget);
    expect(find.textContaining('عدد 2 سعراً بتواريخ من 2026-03-01 إلى '
        '2026-03-02'), findsOneWidget);
    expect(find.textContaining('لا تعديل لأي سعر محفوظ'), findsOneWidget);

    await tester.tap(find.text(importButton).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('أُدخل 2 سعراً للعملة USD من الملف.'), findsOneWidget,
        reason: 'الإشعار بالعدد بعد الدخول');
    final rates = await db.exchangeRatesOf(2);
    expect(rates, hasLength(2), reason: 'الصفوف دخلت القاعدة فعلاً');
  });

  testWidgets('س444: الملف الفاسد — رفض كله مسمّى بلا حوار', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await pickUsd(
        tester,
        CurrenciesScreen(
          db: db,
          ratesCsvPickOverride: () async => (
            name: 'bad.csv',
            bytes:
                utf8.encode('2026-03-01,15000\nليس-تاريخاً,15000\n'),
          ),
        ));

    await tapImport(tester);

    // رفض كله وسمّى الصف وسببه — ولا حوار أصلاً.
    expect(find.text('تأكيد استيراد الأسعار'), findsNothing);
    expect(find.textContaining('رُفض الملف كله (1 مرفوض)'), findsOneWidget);
    expect(find.textContaining('ليس بصيغة YYYY-MM-DD'), findsOneWidget);
    final rates = await db.exchangeRatesOf(2);
    expect(rates, isEmpty, reason: 'الصف كله أو لا شيء — لم يدخل شيء');
  });

  testWidgets('س444: اليوم المحفوظ سلفاً — مرفوض بعد التأكيد بلا كتابة',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.exchangeRateRecord(
        currencyId: 2, date: '2026-03-01', rateToBase: 15000 * fxRateScale);

    await pickUsd(
        tester,
        CurrenciesScreen(
          db: db,
          ratesCsvPickOverride: () async => (
            name: 'dup.csv',
            bytes: utf8
                .encode('2026-03-02,15100\n2026-03-01,15000\n'),
          ),
        ));

    await tapImport(tester);
    await tester.tap(find.text(importButton).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('محفوظ سلفاً'), findsOneWidget,
        reason: 'F-121: مرفوض صادق باليوم المسجل');
    final rates = await db.exchangeRatesOf(2);
    expect(rates, hasLength(1),
        reason: 'ذرّية: اليوم الجديد لم يدخل مع رفض شريكه');
  });
}
