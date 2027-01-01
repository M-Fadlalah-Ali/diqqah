/// اختبارات س495 (TS-2/PD-1 — موجة الاختبارات): المستند الطويل يقسّم
/// صفحات — buildDocumentPdf بMultiPage القائم (PD-1 أُصلح قبل موجة
/// الجرد) يمتد بصفحات تلقائياً؛ الاختبار القائم لم يفحص إلا سطراً
/// وسطرين فورقة الثلاثة فما فوق بلا برهان. هنا 60 سطراً بصفحة A4 —
/// البرهان بعدد صفحات الـPDF ذاته (لا بحجم البايتات): كائنات الصفحة
/// داخل الملف تُعدّ من نصه اللاتيني المفكوك.
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:pdf/pdf.dart' show PdfPageFormat;

import 'package:diqqah_app/print_service.dart';

void main() {
  test('س495/TS-2 (PD-1): 60 سطراً تُقسَّم أكثر من صفحة — لا قصّ ولا صفحة '
      'واحدة تختفي', () async {
    final rows = List.generate(
        60,
        (i) => [
              'صنف تجريبي طويل الاسم رقم ${i + 1}',
              '${(i + 2) * 3}',
              '${(i + 2) * 3 * 2500}',
            ]);
    final bytes = await buildDocumentPdf(
      title: 'كشف تفصيلي طويل — برهان تقسيم الصفحات',
      headerPairs: const [
        ('الجهة', 'عميل تجريبي بأسماء طويلة كي تستهلك سطراً كاملاً'),
        ('المستند', 'فاتورة بيع تجريبية'),
      ],
      columns: const ['البيان', 'الكمية', 'القيمة'],
      rows: rows,
      footerPairs: const [
        ('الإجمالي', 'مبلغ تجريبي'),
      ],
      format: PdfPageFormat.a4,
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF',
        reason: 'ملف PDF سليم أولاً');
    // عدّ كائنات الصفحة من نص الملف المفكوك — تسلسل حزمة pdf بلا فاصل
    // بين المفتاح وقيمته (مصدر PdfDict.output: putString(k) ثم قيمة
    // تتبعها مباشرة) فالصفحة '/Type/Page' وجذر الشجرة '/Type/Pages'
    // (الأخيرة تحتوي الأولى سلسلةً فتُستثنى بسالبة الطول).
    final text = String.fromCharCodes(bytes);
    final pages = RegExp('/Type/Page(?!s)').allMatches(text).length;
    expect(pages, greaterThan(1),
        reason: 'PD-1: 60 سطراً بA4 لا تتسع صفحة واحدة — MultiPage القائم '
            'يقسّم؛ هذا البرهان كان غائباً فكان القصّ المحتمل بلا فاحص');
    // أما نصوص الجدول فمفكوكة داخل الملف (تدفقات مضغوطة) فلا تُبحث
    // نصياً — البرهان بعدد الصفحات يكفي: بناء المستند بلا قصّ يمر
    // بحزمة pdf ذاتها (أي فيض صفحات أو جدول مكسور يرمي عند التوليد).
  }, timeout: const Timeout(Duration(minutes: 2)));
}
