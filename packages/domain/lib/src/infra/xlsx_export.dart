/// تصدير أكسل XLSX (D-313 — الموجة 6 دفعتها الثانية بكلمتي المالك
/// «التصدير كلاهما» و«الخيارات الثلاثة pdf و csv واكسل») — بناء نقي
/// حصراً بلا Flutter ولا قاعدة بيانات (F-010، 07 §1.8): صورة نصية
/// للعرض ذاته الذي يحمله CSV والمطبوع — العنوان/الأعمدة/الصفوف/
/// التذييل بذات ترتيبها وبنيانها (عرف F-166: أرقام الملف أرقام
/// الشاشة حرفاً لا إعادة حساب، فالقيم نصوص العرض ذاتها لا أعمدة
/// أرقام مستقلة).
///
/// البنية الحدّية الصادقة: حزمة XLSX مولّدة بيد نقية عبر `archive`
/// (تبعية قائمة بالمخطط — تحضر مع `image` للصور فلا حزمة جديدة تُضاف
/// للقفل): `[Content_Types].xml` و`_rels/.rels` و`xl/workbook.xml`
/// و`xl/_rels/workbook.xml.rels` و`xl/worksheets/sheet1.xml` حصراً —
/// بلا أنماط (الخلية نصية مضمنة inlineStr بقيم العرض ذاتها) وبلا
/// سلاسل مشتركة (التضمين أبسط وأصدق) وبلا خصائص موسعة (الحدّ الأدنى
/// الذي تفتحه المحرّكات كلها).
///
/// الورقة عربية: `rightToLeft="1` فالأعمدة تُقرأ من اليمين كما
/// الشاشة — واسم الورقة لسان عام («Report») لا يفترض تقريراً بعينه
/// فالعنوان الكامل أول صفوفها بذاته.
library;

import 'dart:typed_data' show Uint8List;

import 'package:archive/archive.dart';

/// امتداد ملف أكسل المقترح للأسماء — `xlsx` بعرف المكتب.
const String xlsxFileExtension = 'xlsx';

/// MIME أكسل عند وجهات التسليم — `spreadsheetml` بعرف المكتب.
const String xlsxMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// تهريب نص XML لقيمة خلية أو سمة: الخمسة القانونية حصراً.
String _xmlEscape(String value) {
  final buffer = StringBuffer();
  for (final ch in value.runes) {
    switch (ch) {
      case 0x26: // &
        buffer.write('&amp;');
        break;
      case 0x3C: // <
        buffer.write('&lt;');
        break;
      case 0x3E: // >
        buffer.write('&gt;');
        break;
      case 0x22: // "
        buffer.write('&quot;');
        break;
      case 0x27: // '
        buffer.write('&apos;');
        break;
      default:
        buffer.writeCharCode(ch);
    }
  }
  return buffer.toString();
}

/// اسم عمود XLSX من رقمه (1 → A، 27 → AA) — الأحرف تنازلياً فأحرف
/// الأعمدة القصيرة لليسار كعرف جدول البيانات.
String _columnName(int index) {
  var n = index;
  final letters = <String>[];
  while (n > 0) {
    final rem = (n - 1) % 26;
    letters.add(String.fromCharCode(0x41 + rem));
    n = (n - 1) ~/ 26;
  }
  return letters.reversed.join();
}

/// خلية نصية مضمنة بموضعها (inlineStr — القيمة نص العرض حرفاً).
String _cell(int rowNumber, int columnNumber, String value) {
  final ref = '${_columnName(columnNumber)}$rowNumber';
  return '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">'
      '${_xmlEscape(value)}</t></is></c>';
}

/// سطر XLSX واحد: صف بلا خلايا (السطر الفارغ) أو صف بخلاياه النصية.
String _row(int rowNumber, List<String> values) {
  if (values.isEmpty) return '<row r="$rowNumber"/>';
  final cells = StringBuffer();
  for (var i = 0; i < values.length; i++) {
    cells.write(_cell(rowNumber, i + 1, values[i]));
  }
  return '<row r="$rowNumber">$cells</row>';
}

/// بناء بايتات ملف XLSX لصورة تقرير كاملة — البنية ذاتها التي يحملها
/// CSV (buildCsvSnapshot) والمطبوع: سطر العنوان ثم سطر فارغ ثم ترويسة
/// الأعمدة ثم الصفوف بترتيبها ثم خلاصة التذييل زوجاً زوجاً — فالثلاثة
/// صورٌ واحدة لعرضٍ واحد (عرف F-166).
Uint8List buildXlsxSnapshot({
  required String title,
  required List<String> columns,
  required List<List<String>> rows,
  List<(String, String)> footer = const [],
}) {
  final sheetRows = <List<String>>[
    [title],
    const [],
    columns,
    ...rows,
    for (final pair in footer) [pair.$1, pair.$2],
  ];
  final rowsXml = StringBuffer();
  for (var i = 0; i < sheetRows.length; i++) {
    rowsXml.write(_row(i + 1, sheetRows[i]));
  }

  final sheetXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<sheetViews><sheetView rightToLeft="1" workbookViewId="0"/></sheetViews>'
      '<sheetData>$rowsXml</sheetData>'
      '</worksheet>';

  const contentTypes =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" '
      'ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.'
      'openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/'
      'vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '</Types>';

  const rootRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/'
      'relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/'
      'officeDocument/2006/relationships/officeDocument" '
      'Target="xl/workbook.xml"/>'
      '</Relationships>';

  const workbook =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/'
      'main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/'
      'relationships">'
      '<sheets><sheet name="Report" sheetId="1" r:id="rId1"/></sheets>'
      '</workbook>';

  const workbookRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/'
      'relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/'
      'officeDocument/2006/relationships/worksheet" '
      'Target="worksheets/sheet1.xml"/>'
      '</Relationships>';

  final archive = Archive();
  void add(String name, String content) =>
      archive.add(ArchiveFile.string(name, content));

  add('[Content_Types].xml', contentTypes);
  add('_rels/.rels', rootRels);
  add('xl/workbook.xml', workbook);
  add('xl/_rels/workbook.xml.rels', workbookRels);
  add('xl/worksheets/sheet1.xml', sheetXml);

  return ZipEncoder().encodeBytes(archive);
}
