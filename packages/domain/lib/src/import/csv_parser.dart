part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// طبقة الملف: ترميز صارم + BOM + محلل RFC 4180 + كشف الفاصل (د-5)
// ═══════════════════════════════════════════════════════════════

/// المرشحان الوحيدان للفاصل (د-5) — غيرهما لا يُخمَّن.
const String importSeparatorComma = ',';
const String importSeparatorSemicolon = '؛';

/// ن-68 (م8-3): فحص خلية مشترك — «-1» بعمود الوحدة بقايا تصدير
/// (معرّف غائب بملف جاهز لا اسم وحدة) — تُرفض صريحةً بكل وحدات
/// الاستيراد فلا تُنشأ وحدة بهذا الاسم أصلاً ولا تطابق قائمةً
/// حرفياً (IC-12 من ن-87).
bool isImportPlaceholderUnitName(String raw) => raw.trim() == '-1';

/// سجل قياسي داخل المحلل: بداية السجل برقم سطره وحقولته.
class _CsvRecord {
  final int line;
  final List<String> fields;

  const _CsvRecord(this.line, this.fields);

  bool get isBlank =>
      fields.length == 1 && fields.first.trim().isEmpty;
}

/// نتيجة التقطيع بفاصل مرشح واحد — أو أول سطر بتنصيص غير مغلق.
/// أرقام السطور مطلقة بالملف: [startLine] إزاحة سطر الترويسة
/// المستهلك نصاً خاماً (الترقية كما يراها المستخدم في Excel).
class _TokenizeOutcome {
  final List<_CsvRecord> records;
  final int? malformedQuoteLine;

  const _TokenizeOutcome(this.records, this.malformedQuoteLine);
}

/// محلل CSV بالاصطلاح القائم حرفاً (اقتباس RFC 4180 وتضاعف التنصيص —
/// مرآة csvEscapeField): الفاصل خارج التنصيص حصراً، والحقل المقتبس
/// يحمل فاصلاً وأسطراً وتنصيصاً مضاعفاً. تعيد null في التغليف إذا
/// وُجد تنصيص غير مغلق (سطره بالنتيجة).
_TokenizeOutcome _tokenizeCsv(
    String text, String separator,
    {required int startLine}) {
  final records = <_CsvRecord>[];
  var field = StringBuffer();
  final fields = <String>[];
  var inQuotes = false;
  var quoteClosed = false;
  var line = startLine;
  var recordLine = startLine;
  var sawAnyField = false;

  void endField() {
    fields.add(field.toString());
    field = StringBuffer();
    quoteClosed = false;
  }

  void endRecord() {
    endField();
    records.add(_CsvRecord(recordLine, List.of(fields)));
    fields.clear();
    sawAnyField = false;
    recordLine = line;
  }

  final n = text.length;
  var i = 0;
  while (i < n) {
    final c = text[i];
    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < n && text[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        inQuotes = false;
        quoteClosed = true;
        i++;
        continue;
      }
      if (c == '\n') line++;
      field.write(c);
      i++;
      continue;
    }
    if (c == '"') {
      if (quoteClosed) {
        return _TokenizeOutcome(const [], recordLine);
      }
      if (sawAnyField && field.isNotEmpty) {
        // تنصيص بعُذر حرف بعد حقل خام — ليس حقلَا مقتبساً.
        return _TokenizeOutcome(const [], recordLine);
      }
      inQuotes = true;
      sawAnyField = true;
      i++;
      continue;
    }
    if (c == separator) {
      endField();
      sawAnyField = true;
      i++;
      continue;
    }
    if (c == '\r' || c == '\n') {
      if (c == '\r' && i + 1 < n && text[i + 1] == '\n') i++;
      line++;
      endRecord();
      i++;
      continue;
    }
    field.write(c);
    sawAnyField = true;
    i++;
  }
  if (inQuotes) {
    return _TokenizeOutcome(const [], recordLine);
  }
  if (field.isNotEmpty || fields.isNotEmpty || sawAnyField) {
    endRecord();
  }
  return _TokenizeOutcome(records, null);
}

/// تشريح الملف الخام: ترويسته وسجلاته الحية بالفاصل المقرر.
///
/// الترويسة (السطر الأول) تُستهلك نصاً خاماً لا تحليلاً CSV — فهي
/// بنية ثابتة `dq-import:<كود>,<إصدار>` لا بيانات، ويُعفى سطرها من
/// فحص عدد الأعمدة الذي يمرّس الفاصل.
class _RawFileParse {
  final ImportTemplate template;
  final List<_CsvRecord> records;

  /// سجلات عناوين الأعمدة وبياناتها بعد إسقاط الترويسة والسطور
  /// الفارغة، محفوظة بأرقام سطورها المطلقة بالملف.
  final bool semicolonUsed;
  final List<ImportError> errors;

  const _RawFileParse(
      this.template, this.records, this.semicolonUsed, this.errors);
}

/// خطأ طبقة الملف — الصف صفر لأنه يخص الملف كله.
ImportError _fileError({
  required String dqCode,
  required String description,
  required String suggestedAction,
  int? column,
  String? value,
}) =>
    ImportError(
      row: 0,
      column: column,
      value: value,
      dqCode: dqCode,
      description: description,
      suggestedAction: suggestedAction,
    );

/// التحليل المشترك: ترميز صارم، BOM، ترويسة القالب، كشف الفاصل (د-5)
/// بفحصه البنيوي المرسى على عدد الأعمدة، وحد الصفوف. يعيد الأخطاء
/// القاتلة فارغاً من السجلات عند أي رفض ملفي.
_RawFileParse _parseRawFile(List<int> bytes, ImportTemplateId id) {
  final template = importTemplateOf(id)!;

  // الترميز صارم (§25.4): utf8.decode بلا تهاون — الفاسد برسالة إنقاذ.
  String text;
  try {
    text = utf8StrictDecode(bytes);
  } on FormatException {
    return _RawFileParse(template, const [], false, [
      _fileError(
        dqCode: dqImportEncoding,
        description: 'الملف ليس UTF-8 سليماً فلا يُقرأ بايتاً بايتاً '
            'بلا تخمين.',
        suggestedAction: 'من Excel: حفظ باسم ← CSV UTF-8، ثم أعد '
            'الاستيراد.',
      ),
    ]);
  }

  // BOM يُبتلع إن وُجد (مرآة F-166).
  if (text.startsWith(csvUtf8Bom)) text = text.substring(1);

  // الترويسة: السطر الأول نصاً خاماً.
  final firstBreak = _firstLineBreak(text);
  final markerLine = (firstBreak == -1 ? text : text.substring(0, firstBreak))
      .trim();
  final rest =
      firstBreak == -1 ? '' : text.substring(firstBreak + _breakLength(text, firstBreak));
  final marker = _parseMarkerLine(markerLine);
  if (marker == null) {
    return _RawFileParse(template, const [], false, [
      _fileError(
        dqCode: dqImportTemplateUnknown,
        description: 'السطر الأول ليس ترويسة قالب دِقَّة '
            '(المتوقع: ${template.markerLine}).',
        suggestedAction: 'نزّل القالب الفارغ من شاشة الاستيراد واملأه '
            'على بنته دون مساس بسطرَي الترويسة.',
      ),
    ]);
  }
  if (marker.$1 != template.code) {
    return _RawFileParse(template, const [], false, [
      _fileError(
        dqCode: dqImportTemplateUnknown,
        description: 'الملف قالب «${marker.$1}» بينما الاستيراد المطلوب '
            '«${template.code}» — قالب لا يطابق الوحدة.',
        suggestedAction: 'اختر الوحدة المطابقة أو نزّل قالبها الفارغ '
            'من التطبيق.',
      ),
    ]);
  }
  if (marker.$2 != template.version) {
    return _RawFileParse(template, const [], false, [
      _fileError(
        dqCode: dqImportTemplateUnknown,
        description: 'إصدار القالب v${marker.$2} غير المدعوم '
            '(المدعوم: v${template.version}).',
        suggestedAction: 'نزّل القالب الحالي من شاشة الاستيراد '
            'ثم أعد الاستيراد.',
      ),
    ]);
  }

  // كشف الفاصل (د-5): فاصل واحد حصراً يطابق عدد الأعمدة بكل السجلات.
  // سطر الترويسة المستهلك يحسب سطراً واحداً فتبدأ الترقية من 2.
  const startLine = 2;
  final comma = _tokenizeCsv(rest, importSeparatorComma,
      startLine: startLine);
  final semicolon = _tokenizeCsv(rest, importSeparatorSemicolon,
      startLine: startLine);

  // التنصيص المكسور مرشحاً مرشحاً لا خطأ ملف مطلقاً: ملف الفاصلة
  // يبدو «مكسوراً» لقارئ المنقوطة (الاقتباس وسط حقل خام لديه) —
  // الفساد الملفي الصادق ما هو إلا مكسور تحت الفاصلين معاً.
  final commaRecords = comma.malformedQuoteLine == null
      ? comma.records.where((r) => !r.isBlank).toList()
      : const <_CsvRecord>[];
  final semicolonRecords = semicolon.malformedQuoteLine == null
      ? semicolon.records.where((r) => !r.isBlank).toList()
      : const <_CsvRecord>[];

  final commaFits = _allRecordsMatchCount(commaRecords, template.columnCount);
  final semicolonFits =
      _allRecordsMatchCount(semicolonRecords, template.columnCount);

  // مكسور تحت الفاصلين معاً — فساد بنيوي صادق بسطره الأول المعلن.
  if (!commaFits &&
      !semicolonFits &&
      comma.malformedQuoteLine != null &&
      semicolon.malformedQuoteLine != null) {
    return _RawFileParse(template, const [], false, [
      _fileError(
        dqCode: dqImportRowInvalid,
        column: null,
        value: null,
        description: 'سطر ${comma.malformedQuoteLine} يحمل تنصيصاً '
            'غير مغلق أو حرفاً بعُذر تنصيص — البنية غير سليمة.',
        suggestedAction: 'صحّح التنصيص بهذا السطر (علامة التنصيص '
            'المزدوجة داخل الحقل تُكتب مرتين) أو أعد التصدير من المصدر.',
      ),
    ]);
  }

  if (commaFits == semicolonFits) {
    // انطبق كلاهما (غامض) أو لا منهما (مكسور) — رفض بتوجيه عربي (د-5).
    // ن-68 (م8-3): ملف المنقوطة اللاتينية «;» (تصدير Excel بلوحة
    // أوروبية) كان يُرفض هنا برسالة لا تسمّي علّته — فإذا وُجدت
    // بالملف سُمّيت صراحةً وبيد المالك بدلها إلى الفاصلة «,»
    // (رفض برسالة مفهومة — لا قبول بفاصل خارج عقد د-5).
    final hasLatinSemicolon = rest.contains(';');
    return _RawFileParse(template, const [], false, [
      _fileError(
        dqCode: dqImportSeparatorAmbiguous,
        description: commaFits
            ? 'الملف يطابق عدد أعمدة القالب بالفاصلين معاً — الفاصل '
                'غير معلوم بلا تخمين.'
            : hasLatinSemicolon
                ? 'لا فاصلة («,») ولا منقوطة («؛») تطابق عدد أعمدة '
                    'القالب (${template.columnCount}) بكل الصفوف — '
                    'ووجدنا بملفك منقوطة لاتينية «;» وهي فاصل غير '
                    'مقروء هنا.'
                : 'لا فاصلة («,») ولا منقوطة («؛») تطابق عدد أعمدة القالب '
                    '(${template.columnCount}) بكل الصفوف.',
        suggestedAction: hasLatinSemicolon && !commaFits
            ? 'بدّل «;» بالفاصلة «,» (بحث واستبدال في Excel: ابحث عن '
                '«;» واستبدلها ب«,») ثم أعد الاستيراد.'
            : 'استخدم القالب الفارغ المنزّل من التطبيق '
                'حصراً — وفاصله الفاصلة.',
      ),
    ]);
  }

  final semicolonUsed = semicolonFits;
  final records = semicolonUsed ? semicolonRecords : commaRecords;

  // سجل عناوين الأعمدة أول السجلات — بنية القالب لا بيانات: يُستهلك
  // وفحص بنويته مكفول بعدد الأعمدة أعلاه. وبلا بيانات بعده: رفض صريح
  // لا قائمة فارغة صامتة (القالب الفارغ كما وُلد لا يُعتمد).
  final data =
      records.isEmpty ? const <_CsvRecord>[] : records.sublist(1);
  if (data.isEmpty) {
    return _RawFileParse(template, const [], semicolonUsed, [
      _fileError(
        dqCode: dqImportRowInvalid,
        description: 'الملف بلا صفوف بيانات — سطر الترويسة وعناوين '
            'الأعمدة فقط.',
        suggestedAction: 'املأ صفوف البيانات تحت سطر العناوين ثم '
            'أعد الاستيراد.',
      ),
    ]);
  }

  // الحد الموثق (§25.5): رفض صريح فوق 10,000 بالرقم الفعلي والحد
  // واقتراح التقسيم.
  if (data.length > importHardRowLimit) {
    return _RawFileParse(template, const [], semicolonUsed, [
      _fileError(
        dqCode: dqImportRowLimit,
        description: 'الملف يحمل ${data.length} صف والحد ${importHardRowLimit} '
            'صفاً لكل وحدة.',
        suggestedAction: 'قسّم الملف على ملفات أصغر ثم استوردها '
            'كل على حدة.',
      ),
    ]);
  }

  return _RawFileParse(
      template, data, semicolonUsed, const []);
}

int _firstLineBreak(String text) {
  for (var i = 0; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (c == 0x0A || c == 0x0D) return i;
  }
  return -1;
}

int _breakLength(String text, int at) {
  if (text.codeUnitAt(at) == 0x0D &&
      at + 1 < text.length &&
      text.codeUnitAt(at + 1) == 0x0A) {
    return 2;
  }
  return 1;
}

/// ترويسة القالب: `dq-import:<كود>,<إصدار>` — null إن لم تطابق النمط.
/// درس س141: كود القالب بنية لا نص حر — الشرطة السفلية جزء منه
/// (`party_balances`/`opening_full`) فالنمط يقبلها حرفاً.
(String, int)? _parseMarkerLine(String line) {
  final m = RegExp(r'^dq-import:([a-z][a-z0-9_-]*),(\d+)$').firstMatch(line);
  if (m == null) return null;
  return (m.group(1)!, int.parse(m.group(2)!));
}

bool _allRecordsMatchCount(List<_CsvRecord> records, int count) {
  if (records.isEmpty) return false; // الفراغ لا «يطابق» بلا سحر
  for (final r in records) {
    if (r.fields.length != count) return false;
  }
  return true;
}

/// فك UTF-8 صارم — منفصل توثيقاً (§25.4: لا كشف ترميز ولا تحويل):
/// utf8.decode الصارم يرمي FormatException عند أول بايت فاسد فتُرفض
/// رسالةَ الإنقاذ العربية بدل تخمين المعنى.
String utf8StrictDecode(List<int> bytes) => utf8.decode(bytes);
