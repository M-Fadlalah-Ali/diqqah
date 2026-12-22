// م-0 (OQ-7) المرحلة الأولى — بيت المبالغ الموحد: عقد طبقة الواجهة.
//
// العقد الخالص (العرض والقراءة) مختبر بحزمة المجال
// (domain/test/money_text_test.dart). هنا المنسّق الحي والحقل الجاهز
// وتعيين المخزون — كُتبت قبل التنفيذ (عرف الجولات: أحمر أولاً).
//
// قرار التصميم الموثق: لا حشو للكسر أثناء الكتابة (وإلا امتلأت
// الخانات قبل أن يكتب المستخدم كسره فتعذّر الإدخال) — الحشو عند
// العرض حصراً في formatMoneyMinor.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/money_field.dart';

void main() {
  group('MoneyInputFormatter — الإدخال الحي بخانات العملة', () {
    const f2 = MoneyInputFormatter(minorUnits: 2);
    const f0 = MoneyInputFormatter(minorUnits: 0);

    TextEditingValue write(String text, {int? cursor}) {
      return f2.formatEditUpdate(
        const TextEditingValue(text: ''),
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: cursor ?? text.length),
        ),
      );
    }

    test('الكسر يُقبل كما كُتب بلا حشو: 1500.5 = 1,500.5', () {
      expect(write('1500.5').text, '1,500.5');
    });
    test('الفاصلة في نهاية النص باقية أثناء الكتابة', () {
      expect(write('1,500.').text, '1,500.');
    });
    test('الفاصلة العربية تُوحَّد إلى النقطة', () {
      expect(write('1500٫5').text, '1,500.5');
    });
    test('ثانية فاصلة تُرفض بلا كسر النص', () {
      final out = f2.formatEditUpdate(
        const TextEditingValue(text: '1,500.50'),
        const TextEditingValue(
            text: '1,500.50.5',
            selection: TextSelection.collapsed(offset: 10)),
      );
      expect(out.text, '1,500.50');
    });
    test('الكسر الزائد عن الخانتين يُقص عند الإدخال', () {
      final out = f2.formatEditUpdate(
        const TextEditingValue(text: '1,500.50'),
        const TextEditingValue(
            text: '1,500.505',
            selection: TextSelection.collapsed(offset: 9)),
      );
      expect(out.text, '1,500.50');
    });
    test('صفر خانات: الفاصلة تُمسح صامتاً كعقد العملة الكاملة', () {
      final out = f0.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(
            text: '1500.5', selection: TextSelection.collapsed(offset: 6)),
      );
      expect(out.text, '1,500');
    });
    test('الفراغ يبقى فراغاً لا صفراً', () {
      final out = f2.formatEditUpdate(
        const TextEditingValue(text: '1,500.50'),
        const TextEditingValue(
            text: '', selection: TextSelection.collapsed(offset: 0)),
      );
      expect(out.text, '');
    });
    test('غير الرقم يُمسح (لصق شاذ)', () {
      expect(write('1a5b00').text, '1,500');
    });
    test('المؤشر يبقى بعد نفس عدد الأرقام عند الحذف من الوسط', () {
      // حذف «0» من «1,500.50» عند موضعه الرابع يعطي «1,50.50»
      // والمؤشر بعد المحذوف.
      final out = f2.formatEditUpdate(
        const TextEditingValue(
            text: '1,500.50', selection: TextSelection.collapsed(offset: 6)),
        const TextEditingValue(
            text: '1,50.50', selection: TextSelection.collapsed(offset: 4)),
      );
      expect(out.text, '150.50');
      expect(out.selection.baseOffset, 3,
          reason: 'بعد الأرقام الثلاثة قبل المحذوف');
    });
    test('الأرقام الهندية تُوحَّد لاتينية أثناء الكتابة', () {
      expect(write('١٥٠٠').text, '1,500');
    });
    test('الأصفار القيادية الزائدة تُشذَّب إلى صفر واحد', () {
      expect(write('007').text, '7');
    });
    test('المؤشر عند نهاية الكسر المكتوب حديثاً', () {
      final out = write('1,500.', cursor: 6);
      expect(out.selection.baseOffset, 6);
    });
  });

  group('setAmountMinor — تعيين المخزون بنص إدخال', () {
    test('المبلغ الصفري يفرّغ الحقل (عقد «بلا سعر بعد»)', () {
      final c = TextEditingController();
      setAmountMinor(c, 0, 2);
      expect(c.text, '');
    });
    test('المبلغ المخزن يُعرض بخانات عملته', () {
      final c = TextEditingController();
      setAmountMinor(c, 150050, 2);
      expect(c.text, '1,500.50');
    });
    test('المؤشر يوضع بعد آخر خانة', () {
      final c = TextEditingController();
      setAmountMinor(c, 150050, 2);
      expect(c.selection.baseOffset, c.text.length);
    });
  });

  group('AmountField — الحقل الجاهز يعرف عملته', () {
    testWidgets('لوحة الأرقام تطلب الكسور فقط لعملة بكسور', (tester) async {
      final c2 = TextEditingController();
      final c0 = TextEditingController();
      await tester.pumpWidget(_wrap(Column(children: [
        AmountField(
            controller: c2, minorUnits: 2, label: 'أ', onChanged: (_) {}),
        AmountField(
            controller: c0, minorUnits: 0, label: 'ب', onChanged: (_) {}),
      ])));
      final fields = tester.widgetList<TextField>(find.byType(TextField));
      expect(fields.elementAt(0).keyboardType.decimal, isTrue);
      expect(fields.elementAt(1).keyboardType.decimal, isFalse);
    });

    testWidgets('التسمية تُعرض كما وُجدت', (tester) async {
      final c = TextEditingController();
      await tester.pumpWidget(_wrap(AmountField(
          controller: c, minorUnits: 2, label: 'السعر', onChanged: (_) {})));
      expect(find.text('السعر'), findsOneWidget);
    });
  });
}

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(body: child),
    );
