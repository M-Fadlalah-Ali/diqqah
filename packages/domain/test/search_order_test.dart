/// س272 (D-283): اختبارات ترتيب نتائج البحث الموحد — الخيارات
/// الثلاثة (الأقرب مطابقة افتراضاً والاسم أبجدياً والرقم) ودرجة القرب
/// والحتمية الكاملة (لا ترتيب عرضي بعد اليوم — ولا «الأكثر تداولاً»).
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:test/test.dart';

void main() {
  group('SearchResultOrder.fromStorage — الافتراضي الأقرب مطابقة', () {
    test('الغريب والغائب أقرب مطابقة', () {
      expect(SearchResultOrder.fromStorage(null),
          SearchResultOrder.closest);
      expect(SearchResultOrder.fromStorage('weird'),
          SearchResultOrder.closest);
    });

    test('المفاتيح الثلاثة حرفاً', () {
      expect(SearchResultOrder.fromStorage('closest'),
          SearchResultOrder.closest);
      expect(SearchResultOrder.fromStorage('name'), SearchResultOrder.name);
      expect(SearchResultOrder.fromStorage('number'),
          SearchResultOrder.number);
    });
  });

  group('searchRelevanceScore — التام فوق البداية فوق الكلمة فوق الاحتواء', () {
    test('تطابق تام بعد التطبيع = ٣', () {
      expect(searchRelevanceScore('زيت', ['زيت']), 3);
      expect(searchRelevanceScore('زيت', ['زيت الزيتون']), 2);
      // «محلي» كلمة داخل الحقل لا بدايته — و«زيتون» تبدأ بـ«زيت» فتسبق
      // عليها (بداية حقل قبل بداية كلمة — الدرجات مرتبة لا متساوية).
      expect(searchRelevanceScore('محلي', ['زيتون زيت محلي']), 1);
      expect(searchRelevanceScore('زيت', ['الزيتون المحلي']), 0);
      expect(searchRelevanceScore('', ['زيت']), 0);
    });

    test('التطبيع العربي في القرب — الخير بألفها وهمزاتها واحدة', () {
      expect(searchRelevanceScore('الخير', ['شركة الخير']), 1);
      // التام بعد التطبيع: أ/إ/آ وى/ي والتاء المربوطة — كلها واحدة.
      expect(searchRelevanceScore('خير الدين', ['خير الدين']), 3);
      expect(searchRelevanceScore('شركه الخير', ['شركة الخير']), 3,
          reason: 'التاء المربوطة والهاء واحدة بعد التطبيع');
    });
  });

  group('orderSearchResults — الخيارات الثلاثة حتمية', () {
    final a = (id: 1, name: 'زيت زيتون', sku: '11');
    final b = (id: 2, name: 'أرز مصري', sku: '9');
    final c = (id: 3, name: 'زيت سمسم', sku: '10');

    List<String> names(List<({int id, String name, String sku})> l) =>
        [for (final x in l) x.name];

    test('الاسم أبجدياً — بالتطبيع ثم الرقم', () {
      final out = orderSearchResults(
        results: [a, b, c],
        order: SearchResultOrder.name,
        query: '',
        fieldsOf: (x) => [x.name],
        nameOf: (x) => x.name,
        numberOf: (x) => x.sku,
      );
      // أبجدية نقاط الكود: ز (0632) قبل س (0633) — فزيتون قبل سمسم
      expect(names(out), ['أرز مصري', 'زيت زيتون', 'زيت سمسم']);
    });

    test('الرقم — أرقام تنزع الألوف لا نصوص خام (9 لا يتقدم على 10)', () {
      final out = orderSearchResults(
        results: [a, b, c],
        order: SearchResultOrder.number,
        query: '',
        fieldsOf: (x) => [x.name],
        nameOf: (x) => x.name,
        numberOf: (x) => x.sku,
      );
      expect([for (final x in out) x.sku], ['9', '10', '11']);
    });

    test('الأقرب مطابقة — الدرجة ثم ترتيب الورود (حتمية كاملة)', () {
      final out = orderSearchResults(
        results: [a, b, c],
        order: SearchResultOrder.closest,
        query: 'زيت زيتون',
        fieldsOf: (x) => [x.name, x.sku],
        nameOf: (x) => x.name,
        numberOf: (x) => x.sku,
      );
      // التام (زيت زيتون) ثم الاحتواء (زيت سمسم) — والأرز خارج المرشحين
      // (الترتيب هنا على المصفاة المدخلة فحسب).
      expect(names(out).first, 'زيت زيتون');
      expect(names(out), contains('زيت سمسم'));
      // ولا «الأكثر تداولاً» في الترتيب أصلاً — لا معامل استخدام البتة.
    });
  });
}
