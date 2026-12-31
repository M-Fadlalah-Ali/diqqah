import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/vouchers_screen.dart';

import 'test_guard.dart';

/// اختبارات س418 (الدولرة — معالجة الثغرات): إنسانة إدخال لقطة سعر
/// الصرف في نموذجي الفاتورة والسند — كان الإدخال مكبَّراً خاماً
/// (15000000 = 15) وملصقه يوحي بالمقياس ×10⁶، وشاشة العملات القائمة
/// تقبل العشري الإنساني (15000 أو 15000.5 — parseMoneyMinor بست خانات)
/// فكانت ثغرة إدخال بصيغتين لقيمة واحدة — فوحّدناها بلسان الإنسان:
/// المقياس ×10⁶ يبقى تخزيناً خالصاً (CR-1) والإدخال والمعبأ والعرض
/// إنسانية بست خانات عشرية كحد أقصى.
void main() {
  installTestTimeoutGuard();

  testWidgets('س418/السند: معبأ الصرف بلسان الإنسان (15000 لا 15000000) '
      'والإدخال العشري مقبول', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final usdId = (await db.customSelect(
            "SELECT id FROM currencies WHERE code = 'USD'")
        .getSingle()).data['id'] as int;
    await db.createCashBox(name: 'صندوق الدولار', currencyId: usdId);
    final yearRows =
        await db.customSelect('SELECT name FROM fiscal_years').get();
    final year = int.parse(yearRows.single.data['name'] as String);
    await db.exchangeRateRecord(
        // س484: أول السنة لا يقع مستقبلاً بأي شهر (درس رأس السنة).
        currencyId: usdId, date: '$year-01-01', rateToBase: 15000000000);

    await tester
        .pumpWidget(MaterialApp(home: VoucherEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // منسدل الصندوق (درس الجولة #376/#399: ضغطة الحقل كله).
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

    // المعبأ الآلي: لسان الإنسان 15000 لا المكبَّر 15000000.
    final fxField = find
        .textContaining('لقطة سعر الصرف')
        .first;
    await tester.scrollUntilVisible(fxField, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    final fxFieldWidget = find
        .widgetWithText(TextField, tester.widget<Text>(fxField).data!)
        .first;
    final fxText =
        tester.widget<TextField>(fxFieldWidget).controller!.text;
    expect(fxText, '15000',
        reason: 'س418: المعبأ بلسان الإنسان — كان المكبَّر 15000000');
    expect(fxText.contains('15000000'), isFalse,
        reason: 'لا مكبَّر بحقل الإدخال بعد اليوم');

    // والإدخال العشري الإنساني مقبول (15000.5) بالكتابة الحية — مع
    // تجميع الآلاف أثناء الكتابة (نمط بيت المبالغ الموحد — والفواصل
    // تفكها parseMoneyMinor فلا تضير القيمة المخزنة).
    await tester.enterText(fxFieldWidget, '15000.5');
    await tester.pump();
    expect(tester.widget<TextField>(fxFieldWidget).controller!.text,
        '15,000.5',
        reason: 'الصيغة العشرية تقبل مع تجميع الآلاف الحي — بست خانات '
            'كشاشة العملات');
  });

  testWidgets('س418/الفاتورة: معبأ الصرف بلسان الإنسان كذلك — بعملة '
      'المستند الدولارية', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final yearRows =
        await db.customSelect('SELECT name FROM fiscal_years').get();
    final year = int.parse(yearRows.single.data['name'] as String);
    // 15000.5 ليرة لكل دولار — عشري مقصود لتشهد الصيغة الإنسانية.
    await db.exchangeRateRecord(
        // س484: أول السنة لا يقع مستقبلاً بأي شهر (درس رأس السنة).
        currencyId: 2, date: '$year-01-01', rateToBase: 15000500000);

    await tester
        .pumpWidget(MaterialApp(home: InvoiceEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.widgetWithText(DropdownButtonFormField<int>,
        'عملة المستند'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('USD').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final fxField = find
        .textContaining('لقطة سعر الصرف')
        .first;
    await tester.scrollUntilVisible(fxField, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    final fxFieldWidget = find
        .widgetWithText(TextField, tester.widget<Text>(fxField).data!)
        .first;
    final fxText =
        tester.widget<TextField>(fxFieldWidget).controller!.text;
    expect(fxText, '15000.5',
        reason: 'س418: المعبأ الإنساني العشري — 15000.5 لا 15000500000');
  });
}
