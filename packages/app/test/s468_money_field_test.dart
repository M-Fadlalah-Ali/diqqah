import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/money_field.dart';

/// اختبارات س468 (حقل المبلغ الموحّد — عقد الوثيقة 25): التظليل عند
/// التركيز والنقرة الثانية للمؤشر (بموافقة المالك)، وسقف الكتابة
/// 999 تريليون برسالة مسمّاة، وقيد أمان القراءة للمنسّق.
void main() {
  Widget wrap(Widget child) =>
      MaterialApp(home: Scaffold(body: child));

  group('MoneyInputFormatter — قيد أمان القراءة (18 خانة صحيحة)', () {
    const f2 = MoneyInputFormatter(minorUnits: 2);

    TextEditingValue write(String text) => f2.formatEditUpdate(
          const TextEditingValue(text: ''),
          TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length)),
        );

    test('15 خانة صحيحة (999 تريليون) تُقرأ مجمّعة', () {
      expect(write('999999999999999').text, '999,999,999,999,999');
    });

    test('فوق القيد (18) تسقط الخانات الزائدة لا ينهار القراء', () {
      // عشرون خانة: يقرأ أول ثمانية عشر وتسقط الباقية بأمان.
      expect(write('12345678901234567890').text, '123,456,789,012,345,678',
          reason: 'س468: قيد أمان القراءة — لا انهيار فوق العدد الكبير');
    });
  });

  group('AmountField — التظليل عند التركيز والنقرة الثانية للمؤشر', () {
    testWidgets('التركيز يظلل القيمة كاملة فالكتابة تستبدلها', (tester) async {
      // قيمة قائمة بلا تركيز (enterText يمنح التركيز مسبقاً فيفسد
      // ترتيب التجربة) — فالنقرة أول دخول للحقل.
      final c = TextEditingController(text: '1,500.50');
      await tester.pumpWidget(wrap(AmountField(
          controller: c, minorUnits: 2, label: 'المبلغ', onChanged: (_) {})));
      await tester.pump();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.pump(); // التظليل يقع بعد إطار النقرة فنضخ له إطاراً.
      expect(c.selection.isCollapsed, isFalse,
          reason: 'س468: التركيز يظلل لا يضع مؤشراً');
      expect(c.selection.baseOffset, 0);
      expect(c.selection.extentOffset, c.text.length);
      // والكتابة فوق التظليل تستبدل القيمة القديمة كلها.
      await tester.enterText(find.byType(TextField), '9');
      await tester.pump();
      expect(c.text, '9',
          reason: 'س468: الكتابة استبدلت القيمة المظللة');
    });

    testWidgets('النقرة الثانية داخل الحقل المركّز تضع المؤشر', (tester) async {
      final c = TextEditingController(text: '1,234.56');
      await tester.pumpWidget(wrap(AmountField(
          controller: c, minorUnits: 2, label: 'المبلغ', onChanged: (_) {})));
      await tester.pump();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.pump();
      expect(c.selection.isCollapsed, isFalse, reason: 'س468: المظللة أولاً');
      // النقرة الثانية: الحقل مركّز فالمؤشر يوضع بموضع الإصبع.
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(c.selection.isCollapsed, isTrue,
          reason: 'س468: النقرة الثانية مؤشرٌ لتصحيح خانة واحدة');
    });
  });

  group('AmountField — سقف الكتابة 999 تريليون برسالة مسمّاة', () {
    testWidgets('15 خانة: بلا رسالة', (tester) async {
      final c = TextEditingController();
      await tester.pumpWidget(wrap(AmountField(
          controller: c, minorUnits: 2, label: 'المبلغ', onChanged: (_) {})));
      await tester.enterText(
          find.byType(TextField), '999999999999999'); // 15 خانة
      await tester.pump();
      expect(find.text('المبلغ يتجاوز سقف الكتابة 999 تريليون'), findsNothing,
          reason: 'س468: السقف مقبول بلا رسالة');
    });

    testWidgets('16 خانة: رسالة السقف المسمّاة تظهر', (tester) async {
      final c = TextEditingController();
      await tester.pumpWidget(wrap(AmountField(
          controller: c, minorUnits: 2, label: 'المبلغ', onChanged: (_) {})));
      await tester.enterText(
          find.byType(TextField), '9999999999999999'); // 16 خانة
      await tester.pump();
      expect(find.text('المبلغ يتجاوز سقف الكتابة 999 تريليون'), findsOneWidget,
          reason: 'س468: الرسالة المسمّاة عند تجاوز سقف الكتابة');
    });
  });
}
