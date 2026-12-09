import 'dart:convert' show utf8;

import 'package:test/test.dart';
import 'package:archive/archive.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات باني أكسل XLSX (D-313 — الموجة 6 دفعتها الثانية بكلمتي
/// المالك «التصدير كلاهما» و«الخيارات الثلاثة pdf و csv واكسل»): بناء
/// نقي حصراً (F-010) — صورة نصية للعرض ذاته الذي يحمله CSV والمطبوع
/// (عرف F-166): العنوان/الأعمدة/الصفوف/التذييل بذات ترتيبها — والورقة
/// عربية rightToLeft — والحزمة الأدنى الصادقة (خمسة أجزاء XML حرفاً)
/// تفتحها المحرّكات (أثبتت محلياً بأكسل وLibreOffice قبل الدفع).
/// قراءة جزء من الحزمة نصاً — بالتكرار الآمن عبر الإصدارات (Archive
/// مُتَعْدَدٌ بملفاته فالوصول بالاسم عبر firstWhere بلا افتراض API خارجي).
String _partText(Archive archive, String name) {
  final file = archive.firstWhere((f) => f.name == name);
  // درس جولة CI 622: المحتوى بايتات UTF-8 فالقراءة بفك الترميز حصراً —
  // fromCharCodes على البايتات الخام يفسد العربية ويصيب اللاتينية
  // فيختبى الفشل عن فحوص النص العربي وحدها.
  return utf8.decode(file.content as List<int>);
}

void main() {
  group('buildXlsxSnapshot (D-313 — الموجة 6)', () {
    test('حزمة صادقة بخمسة أجزائها الحرفية', () {
      final bytes = buildXlsxSnapshot(
        title: 'سجل الفواتير',
        columns: ['النوع', 'الرقم', 'المبلغ'],
        rows: [
          ['بيع', '26000001', '90,000'],
        ],
        footer: [('العدد', '1')],
      );
      final archive = ZipDecoder().decodeBytes(bytes);
      expect(
        [for (final f in archive) f.name],
        containsAll([
          '[Content_Types].xml',
          '_rels/.rels',
          'xl/workbook.xml',
          'xl/_rels/workbook.xml.rels',
          'xl/worksheets/sheet1.xml',
        ]),
        reason: 'الحزمة الأدنى: خمسة أجزاء حرفاً — لا أنماط ولا سلاسل مشتركة',
      );
      expect(archive.length, 5, reason: 'لا جزء زائد فوق الأدنى');
    });

    test('الورقة عربية والبنية ذات بنية CSV حرفاً', () {
      final bytes = buildXlsxSnapshot(
        title: 'سجل الفواتير',
        columns: ['النوع', 'الرقم', 'المبلغ'],
        rows: [
          ['بيع', '26000001', '90,000'],
          ['شراء', '26000002', '100,000'],
        ],
        footer: [('العدد', '2')],
      );
      final archive = ZipDecoder().decodeBytes(bytes);
      final sheet = _partText(archive, 'xl/worksheets/sheet1.xml');
      expect(sheet.contains('rightToLeft="1"'), isTrue,
          reason: 'الورقة تُقرأ من اليمين كما الشاشة');
      // الصف الأول العنوان ثم صف فارغ ثم الترويسة ثم الصفوف فالتذييل —
      // بنية CSV ذاتها (csvEscapeField لا وجود له هنا فالنص حر).
      expect(
        sheet
            .contains('<t xml:space="preserve">سجل الفواتير</t>'),
        isTrue,
        reason: 'العنوان أول صفوف الورقة',
      );
      expect(
          sheet.contains('<row r="2"/>'), isTrue, reason: 'صف الفراغ الثاني');
      expect(
        sheet.contains('<t xml:space="preserve">النوع</t>'),
        isTrue,
        reason: 'ترويسة الأعمدة ثالث الصفوف',
      );
      expect(
        sheet.contains('<t xml:space="preserve">26000001</t>'),
        isTrue,
        reason: 'صفوف البيانات بترتيبها',
      );
      expect(
        sheet.contains('<t xml:space="preserve">العدد</t>'),
        isTrue,
        reason: 'زوج التذييل آخر الصفوف',
      );
      expect(sheet.contains('A1'), isTrue, reason: 'مواضع الخلايا مرجعية');
      expect(sheet.contains('C3'), isTrue,
          reason: 'الترويسة ثالث الصفوف فالعمود الثالث C بخليته C3 — '
              'درس جولة CI 623: عنوان الورقة A1 والفراغ r=2 فلا C1 قط');
    });

    test('تهريب XML للأحرف الخمسة — والنص العربي سليم', () {
      final bytes = buildXlsxSnapshot(
        title: 'تقرير «مُهم» <أول> & "ثانٍ" \'ثالث\'',
        columns: ['أ'],
        rows: [
          ['قيمة <مقتبسة> & "مزدوجة" \'واحدة\''],
        ],
      );
      final archive = ZipDecoder().decodeBytes(bytes);
      final sheet = _partText(archive, 'xl/worksheets/sheet1.xml');
      expect(sheet.contains('&lt;'), isTrue, reason: 'أصغر تهرب');
      expect(sheet.contains('&gt;'), isTrue, reason: 'أكبر تهرب');
      expect(sheet.contains('&amp;'), isTrue, reason: 'العلامة تهرب');
      expect(sheet.contains('&quot;'), isTrue, reason: 'التنصيص تهرب');
      expect(sheet.contains('&apos;'), isTrue, reason: 'الواحدة تهرب');
      // والنص الأصلي لا يظهر خاماً داخل XML (التهريب تام).
      expect(sheet.contains('<t xml:space="preserve">قيمة <'), isFalse,
          reason: 'لا علامة خاماً تفك الصفحة');
    });

    test('اسم العمود يتجاوز الزد بأحفيه (27 → AA)', () {
      final bytes = buildXlsxSnapshot(
        title: 'عرض عريض',
        columns: List.generate(30, (i) => 'عمود${i + 1}'),
        rows: [
          List.generate(30, (i) => 'قيمة${i + 1}'),
        ],
      );
      final archive = ZipDecoder().decodeBytes(bytes);
      final sheet = _partText(archive, 'xl/worksheets/sheet1.xml');
      expect(sheet.contains('r="AA3"'), isTrue,
          reason: 'الترويسة ثالث الصفوف فالعمود 27 هو AA');
      expect(sheet.contains('r="AD3"'), isTrue,
          reason: 'العمود 30 هو AD');
    });

    test('الفارغ بلا صفوف صفُّه موجود والتذييل اختياري', () {
      final bytes = buildXlsxSnapshot(
        title: 'عرض بلا بيانات',
        columns: ['العمود'],
        rows: const [],
      );
      final archive = ZipDecoder().decodeBytes(bytes);
      final sheet = _partText(archive, 'xl/worksheets/sheet1.xml');
      expect(sheet.contains('r="A4"'), isFalse,
          reason: 'لا صفوف بيانات فلا مواضع لها');
    });
  });

  group('ثوابت أكسل (D-313)', () {
    test('الامتداد وMIME بعرف المكتب', () {
      expect(xlsxFileExtension, 'xlsx');
      expect(xlsxMimeType,
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    });
  });
}
