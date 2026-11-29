// س239 (د-2 — D-242/3): اختبارات التفقيط الإنجليزي — المحرك النقي
// وكتابة المبالغ بالصيغ القانونية، وتوجيه لسان التفقيط بلغة العرض.
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/tafqit.dart';
import 'package:diqqah_app/tafqit_en.dart'
    show intWordsEn, tafqitAmountWordsEn;
import 'package:diqqah_app/l10n/app_strings.dart' show S;

void main() {
  group('س239: كتابة الأعداد الإنجليزية النقية', () {
    test('الصفر والوحدات والعشرات والمركبة', () {
      expect(intWordsEn(0), 'zero');
      expect(intWordsEn(7), 'seven');
      expect(intWordsEn(15), 'fifteen');
      expect(intWordsEn(20), 'twenty');
      expect(intWordsEn(42), 'forty-two');
    });

    test('المئات بـ and القياسية', () {
      expect(intWordsEn(100), 'one hundred');
      expect(intWordsEn(105), 'one hundred and five');
      expect(intWordsEn(115), 'one hundred and fifteen');
      expect(intWordsEn(999), 'nine hundred and ninety-nine');
    });

    test('الآلاف والملايين', () {
      expect(intWordsEn(1000), 'one thousand');
      expect(intWordsEn(1200), 'one thousand two hundred');
      expect(intWordsEn(1000000), 'one million');
      expect(intWordsEn(1234567),
          'one million two hundred and thirty-four thousand '
          'five hundred and sixty-seven');
    });
  });

  group('س239: مبالغ العملات الإنجليزية', () {
    test('ليرة سورية بقرشها', () {
      final c = tafqitCurrencyFor(code: 'SYP', minorUnits: 2, name: 'ليرة سورية');
      expect(
          tafqitAmountWordsEn(totalMinor: 150050, currency: c),
          'fifteen Syrian pounds and fifty piastres only');
    });

    test('الدولار المفرد بسنت واحد', () {
      final c = tafqitCurrencyFor(code: 'USD', minorUnits: 2, name: 'دولار أمريكي');
      expect(
          tafqitAmountWordsEn(totalMinor: 101, currency: c),
          'one US dollar and one cent only');
    });

    test('الإسترليني بصيغه غير القياسية', () {
      final c = tafqitCurrencyFor(code: 'GBP', minorUnits: 2, name: 'جنيه إسترليني');
      expect(
          tafqitAmountWordsEn(totalMinor: 202, currency: c),
          'two pounds sterling and two pence only');
    });

    test('الين بلا معدود فرعي', () {
      final c = tafqitCurrencyFor(code: 'JPY', minorUnits: 0, name: 'ين ياباني');
      expect(
          tafqitAmountWordsEn(totalMinor: 3000, currency: c),
          'three thousand Japanese yen only');
    });
  });

  group('س239: لسان التفقيط يتبع لغة العرض', () {
    test('بالإنجليزية المحرك الإنجليزي وبالعربية العربي', () {
      final c = tafqitCurrencyFor(code: 'SYP', minorUnits: 2, name: 'ليرة سورية');
      S.setLanguage('en');
      addTearDown(() => S.setLanguage('ar'));
      expect(tafqitAmountWords(totalMinor: 2, currency: c),
          'two Syrian pounds only');
      S.setLanguage('ar');
      expect(tafqitAmountWords(totalMinor: 2, currency: c),
          'فقط ليرتان سوريتان لا غير');
    });
  });
}
