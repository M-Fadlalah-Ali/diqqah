/// تصدير التقارير CSV (F-166 — الدفعة 20) — بناء نقي حصراً بلا Flutter
/// ولا قاعدة بيانات (F-010، 07 §1.8): صورة نصية للعرض الحالي تُجمَّع من
/// الصفوف ذاتها التي تُعرض وتُرسل للطباعة، فأرقام الملف أرقام الشاشة
/// حرفاً ولا إعادة حساب — العرف الموثق في 02 و04: «زر تصدير على كل
/// تقرير ينتج ملف CSV بترميز UTF-8 مع BOM لعرض عربي سليم في Excel —
/// صورة للعرض الحالي لا إعادة حساب».
///
/// الفاصل فاصلة (RFC 4180) والأسطر `\n`، والحقل الذي يحمل فاصلة أو
/// تنصيصاً أو نهاية سطر يُقتبس ويُضاعف التنصيص داخله. والترميز UTF-8
/// مع BOM (يُلحق أول النص كي يفتح الملف في Excel بعربي سليم).
library;

/// علامة BOM (زورد الترتيب) تُلحق أول الملف — عرف F-166 الموثق كي يقرأ
/// Excel العربية سليمة بلا فكّ مشوّه.
const String csvUtf8Bom = '\uFEFF';

/// تهريب حقل CSV واحد: ما يحمل فاصلة أو تنصيصاً أو نهاية سطر يُقتبس
/// ويُضاعف التنصيص الداخلي — والباقي يمر كما هو بلا علامات زائدة.
String csvEscapeField(String field) {
  final needsQuotes = field.contains(',') ||
      field.contains('"') ||
      field.contains('\n') ||
      field.contains('\r');
  if (!needsQuotes) return field;
  return '"${field.replaceAll('"', '""')}"';
}

/// ن-45 (س322 — تعطيل حقن المعادلات): بادئات الخطر في جداول البيانات
/// (Excel/LibreOffice/Sheets تُنفّذ خليةً تبدأ بها عند فتح CSV):
/// `=` و`+` و`-` و`@` والتبويب والعودة القائدة. التعطيل ببادئة
/// apostrophe واحدة على القيمة — **حصراً في الأعمدة النصية** التي
/// يعلّمها المستدعي ب[buildCsvSnapshot.textColumns]: البادئة الشاملة
/// كانت ستفسد أرقام الأعمدة الرقمية السالبة (تحذير المراجعة عينه —
/// «-5,000» يجب أن يبقى رقماً لا نصاً معطّلاً).
String csvNeutralizeText(String field) {
  if (field.isEmpty) return field;
  final first = field.codeUnitAt(0);
  const danger = [0x3D /* = */, 0x2B /* + */, 0x2D /* - */, 0x40 /* @ */];
  const leadingControls = [0x09 /* \t */, 0x0D /* \r */];
  if (danger.contains(first) || leadingControls.contains(first)) {
    return "'$field";
  }
  return field;
}

/// بناء نص CSV لصورة تقرير كاملة: سطر العنوان ثم سطر فارغ ثم ترويسة
/// الأعمدة ثم الصفوف بترتيبها المعروض ثم خلاصة التذييل زوجاً زوجاً —
/// البنية نفسها التي يحملها المطبوع (العنوان/الأعمدة/الصفوف/التذييل).
///
/// [textColumns] (ن-45 — س322): خريطة الأعمدة النصية بطول [columns]
/// — الخلايا الحرة في أعمدتها تُعطَّل بادئات المعادلات فيها
/// (أسماء الأصناف والأطراف والأوصاف الحرة: اسم صنف «=1+1» كان
/// يفتح معادلةً في Excel). الغياب (null) سلوك الافتراضي القديم
/// حرفاً — والأعمدة الرقمية والتواريخ لا تُمس إطلاقاً.
String buildCsvSnapshot({
  required String title,
  required List<String> columns,
  required List<List<String>> rows,
  List<(String, String)> footer = const [],
  List<bool>? textColumns,
}) {
  String cell(int column, String value) =>
      csvEscapeField(
          (textColumns != null &&
                  column < textColumns.length &&
                  textColumns[column])
              ? csvNeutralizeText(value)
              : value);
  final buffer = StringBuffer(csvUtf8Bom);
  buffer.writeln(csvEscapeField(title));
  buffer.writeln();
  buffer.writeln([for (final column in columns) csvEscapeField(column)].join(','));
  for (final row in rows) {
    buffer
        .writeln([for (var c = 0; c < row.length; c++) cell(c, row[c])].join(','));
  }
  for (final pair in footer) {
    buffer.writeln('${csvEscapeField(pair.$1)},${csvEscapeField(pair.$2)}');
  }
  return buffer.toString();
}
