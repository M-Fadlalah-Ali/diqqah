// م-0-4 — آلي المال بشاشة العملات: اختبارات العقد.
//
// كُتبت قبل التنفيذ (عرف الجولات: أحمر أولاً). ثلاثة بنود آلية من
// مراجعة الواجهة (7-3: تبقى آلية لا تحتاج جلسة دولرة):
// - CR-1: سعر الصرف المُدخل لا يُكبَّر بـ10^6 — «13000» تُخزَّن خاماً
//   وتظهر «0.013» وتفسد الفواتير بسعر أقل بمليون مرة. العلاج: قراءة
//   عشرية بالبيت الموحد (م-0-1) مقياسها 10^6، ومعاينة حية قبل الحفظ.
// - CR-4: حفظ السعر ينفذ فوراً بلا تأكيد ولا معاينة — العلاج: حوار
//   تأكيد يسمي السعر والتاريخ ويذكر التجميد (لا تعديل بعد الحفظ).
// - CR-5: تعطيل العملة بتأكيد عام لا يذكر ما يستعملها — والعروض
//   والأوامر خارج فحص المراجع أصلاً — والمعطَّلة تختفي بلا طريق
//   لإعادة تفعيلها من الشاشة. العلاج: عدّ المراجع قبل الحوار وذكرها
//   وتعطيل زر التأكيد، وقسم معطَّلات يعيدها بكلمة.
//
// نمط القاعدة `inMemorySyncClose` وضخّات محدودة لا pumpAndSettle
// (درس س22..س26 الموثق).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/currencies_screen.dart';

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  const nonBaseField = 'العملة (غير الأساسية)';
  const rateField = 'السعر';
  const dateField = 'التاريخ (YYYY-MM-DD)';
  const usdRow = 'USD — دولار أمريكي';

  /// فتح الشاشة واختيار USD بحقل سعر الصرف ثم تمرير حقلي التسجيل
  /// للظهور الكامل — القائمة كسولة البناء فما تحت الطية لا يُبنى
  /// (عرف س-81/م09: التمرير قبل اللمس والقراءة).
  Future<void> pickUsd(WidgetTester tester) async {
    // درس هذه الجولة (موثق): المنسدل عند عمق 608 والشاشة
    // الافتراضية 600 — تحت الطية أصلاً، فالنقرة الأولى كانت تصيب
    // خلفية العرض فلا يفتح المنسدل قط، والبند «المرئي» كان بناء
    // القائمة المغلقة الداخلي. تمرير المنسدل أولاً قبل لمسه.
    final dd =
        find.widgetWithText(DropdownButtonFormField<int>, nonBaseField);
    await tester.ensureVisible(dd);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // درس س204: حركة فتح المنسدل 300 ملي ثانية كاملة قبل لمس البند.
    await tester.tap(dd);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // درس س93/#399: بند المنسدل يُنقر مؤهلاً بنوعه داخل الطبقة
    // العائمة — بنصه وحده قد تصيب النقرة ما خلفه فلا يقع الاختيار.
    await tester.tap(find.descendant(
        of: find.byType(DropdownMenuItem<int>),
        matching: find.text(usdRow)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(
        find.widgetWithText(TextField, rateField));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('CR-1: كتابة «13000» تُخزَّن مكبَّرة بمليون — وبحوار '
      'تأكيد يسمي السعر قبل الحفظ (CR-4)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: CurrenciesScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await pickUsd(tester);
    await tester.enterText(find.widgetWithText(TextField, rateField), '13000');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // المعاينة الحية قبل أي حفظ — بلسان «1 USD = 13000 SYP».
    expect(find.textContaining('1 USD = 13000 SYP'), findsOneWidget,
        reason: 'المعاينة الحية بسعر المقروء لا المكبَّر الخام');

    await tester.ensureVisible(find.text('تسجيل السعر'));
    await tester.pump();
    await tester.tap(find.text('تسجيل السعر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // حوار التأكيد (CR-4): يسمي السعر والتاريخ ويذكر التجميد.
    expect(find.text('تسجيل سعر الصرف؟'), findsOneWidget,
        reason: 'لا حفظ صامت — حوار يسمي ما سيُسجَّل');
    expect(find.textContaining('سيُسجَّل سعر 1 USD = 13000 SYP'),
        findsOneWidget,
        reason: 'الحوار يعرض السعر المقروء (المعاينة الحية تبقى فوقه)');
    expect(find.textContaining('لا يُعدَّل ولا يُحذف'), findsOneWidget,
        reason: 'الحوار يذكر التجميد قبل الالتزام');

    await tester.tap(find.text('تسجيل السعر').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // الحكم من القاعدة ذاتها: المكبَّر المليوني لا الخام.
    final rates = await db.exchangeRatesOf(2);
    expect(rates, isNotEmpty, reason: 'السعر سُجِّل فعلاً');
    expect(rates.first.rateToBase, 13000 * 1000000,
        reason: 'CR-1: 13000 حقيقية تُخزَّن 13000×10^6 — لا الخام 13000');
  });

  testWidgets('CR-1: الكسور مقبولة — «13000.5» تُخزَّن 13000500000 '
      '(الفاصلة كانت تُمسح صامتاً)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: CurrenciesScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await pickUsd(tester);
    await tester.enterText(
        find.widgetWithText(TextField, rateField), '13000.5');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('1 USD = 13000.5 SYP'), findsOneWidget,
        reason: 'كسر السعر ظاهر بالمعاينة الحية');

    await tester.ensureVisible(find.text('تسجيل السعر'));
    await tester.pump();
    await tester.tap(find.text('تسجيل السعر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('تسجيل السعر').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final rates = await db.exchangeRatesOf(2);
    expect(rates.first.rateToBase, 13000500000,
        reason: '13000.5 حقيقية = 13000.5×10^6');
  });

  testWidgets('CR-4: التاريخ المستحيل «2026-02-31» مرفوض قبل الحوار — '
      'ولا يُسجَّل شيء', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: CurrenciesScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await pickUsd(tester);
    await tester.enterText(
        find.widgetWithText(TextField, dateField), '2026-02-31');
    await tester.enterText(find.widgetWithText(TextField, rateField), '13000');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.ensureVisible(find.text('تسجيل السعر'));
    await tester.pump();
    await tester.tap(find.text('تسجيل السعر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // الرفض برسالة المدقق قبل أي حوار — وحارس التاريخ الحقيقي حاضر.
    // (بطاقة الخطأ أول القائمة — بعد التمرير للزر نعود إليها صعوداً
    // بالناسل السالب؛ القائمة كسولة فما فوق الطية لا يُبنى.)
    await tester.scrollUntilVisible(find.textContaining('لا يصح'), -200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('لا يصح'), findsOneWidget,
        reason: 'تاريخ 31 شباط المستحيل مرفوض برسالة المدقق');
    expect(find.text('تسجيل سعر الصرف؟'), findsNothing,
        reason: 'لا حوار تأكيد لسجل مرفوض أصلاً');
    final rates = await db.exchangeRatesOf(2);
    expect(rates, isEmpty, reason: 'لا شيء خُزِّن');
  });

  testWidgets('CR-5: تعطيل عملة عليها عرض مفتوح — الحوار يذكر مراجعها '
      'وزر التأكيد معطول (لا نقرة عامة عمياء)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    // بذرة: عرض بيع مسودة بعملة USD (المبذورة id 2).
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final customerId = await db.insertParty(
        number: '0001', name: 'عميل الأمل', kind: 'customer',
        defaultCurrencyId: 1);
    final today = todayIsoDate();
    await db.createQuotationDraft(QuotationDraft(
      direction: QuotationDirection.sale,
      quoteDate: today,
      validUntil: computeValidUntil(today, kQuotationDefaultValidityDays),
      partyId: customerId,
      currencyId: 2,
      lines: [
        QuotationLineDraft(
            itemId: oilId, unitId: unitId, qty: 1, qtyBase: 1,
            unitPriceMinor: 1000),
      ],
    ));

    await tester.pumpWidget(MaterialApp(home: CurrenciesScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.ensureVisible(find.byTooltip('تعطيل'));
    await tester.pump();
    await tester.tap(find.byTooltip('تعطيل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // الحوار يذكر المراجع القائمة باسمها — لا نص عام أعمى.
    expect(find.textContaining('مستعملة'), findsOneWidget,
        reason: 'الحوار يذكر أن العملة مستعملة وكم مرجعاً عليها');
    // وزر التأكيد معطول — المحرك رافض أصلاً فالحوار صادق معه.
    final confirm = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'تعطيل'));
    expect(confirm.onPressed, isNull,
        reason: 'عملة عليها مراجع — التعطيل مرفوض فيقرأه الزر');
  });

  testWidgets('CR-5: العملة المعطَّلة تظهر بقسم المعطَّلات و«تفعيل» '
      'يعيدها حية بكلمة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    // عملة بلا أي مرجع تُعطَّل من القاعدة مباشرة (البذرة لا تمسها).
    final sarId = await db.currenciesAdd(
        code: 'SAR', name: 'ريال سعودي', minorUnits: 2);
    await db.currenciesDeactivate(sarId);

    await tester.pumpWidget(MaterialApp(home: CurrenciesScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // قسم المعطَّلات حاضر وعليه SAR — بلا طريق للعودة كان يختفي.
    expect(find.text('عملات معطَّلة'), findsOneWidget,
        reason: 'المعطَّلة تُرى لا تختفي');
    expect(find.text('SAR — ريال سعودي'), findsOneWidget,
        reason: 'SAR بقسم المعطَّلات لا بالقائمة الحية');

    await tester.tap(find.text('تفعيل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('أُعيد تفعيل العملة SAR'), findsOneWidget,
        reason: 'إشعار عودة التفعيل');
    final rows = await db.currenciesOf();
    expect(rows.any((r) => r.code == 'SAR'), isTrue,
        reason: 'SAR عادت حية بقائمة العملات');
  });
}
