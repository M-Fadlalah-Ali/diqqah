// حافظة الملفات المسمومة الدائمة (الفئة 6 — D-211 بند 6) — تُمارَس
// على كل قالب استيراد بكل تسليم.
//
// س325 (ن-82 — كلود SK-1..SK-4): كانت بصدَر الواجهة العامة للنواة
// وهي بيانات اختبار حصراً — فصار بيتها هنا بجوار اختبار المجال،
// والبذور النقية المشتركة بحزمة diqqah_shock.
//
// تصويبات هذه الدفعة الثلاثة:
// - SK-2: حالة «الكود الإلزامي الفارغ» كانت تخوِّي عمود القسم بقالب
//   الأرصدة الكاملة (عمودها الأول) فينجح الاختبار لسبب خاطئ — الآن
//   لكل قالب عمود كوده الحقيقي (openingFull عموده الثاني).
// - SK-3: كل حالة ترمز رفضها المتوقع حرفاً — لا «أي DQ-10xx»
//   متساهلةً (التثبيت تجريبي بالمصفوفة قبل الكتابة).
// - SK-4: حالات مقابلة للعيوب المؤكدة: الفاصلة العربية «٫» بالمبلغ
//   (رفض مرقم)، وبادئات المعادلات والمعزولات والفراغ المزدوج والأرقام
//   الهندية (بيانات مقبولة يحرسها غيرها — التصدير يحايد بادئات
//   المعادلات ن-45 والكتابة تنقّي المعزولات ن-42)، والقسم الفارغ
//   بقالب الأرصدة الكاملة صريحاً، وحالتا الخطة (الكود بوجهين ن-41
//   وعملة الصنف المخالفة ن-38) بحافظة الخطة أدناه.

import 'dart:convert' show utf8;

import 'package:diqqah_domain/diqqah_domain.dart';

/// ملف مسموم مسمّى — بايتاته جاهزة وتوقعه رموز الرفض.
class PoisonedFile {
  final String id;
  final String note;
  final List<int> bytes;

  /// رموز الرفض المرقمة المتوقعة — القائمة الفارغة تعني «أي DQ-10xx»
  /// (SK-3: لم تعد تستخدم — كل حالة مثبتة برمزها).
  final List<String> expectedCodes;

  const PoisonedFile({
    required this.id,
    required this.note,
    required this.bytes,
    this.expectedCodes = const [],
  });
}

/// بذور صفوف سليمة لكل قالب — أشكالها من عقد §25.4 الموثق بالاختبارات
/// القائمة (الأكواد بالقائمة البيضاء والأسماء نظيفة والمبالغ سليمة).
List<String> _cleanRows(ImportTemplateId id, int count) {
  String pad(int i) => i.toString().padLeft(6, '0');
  switch (id) {
    case ImportTemplateId.parties:
      return [
        for (var i = 1; i <= count; i++)
          'C${pad(i)},طرف رقم $i,عميل,,',
      ];
    case ImportTemplateId.items:
      return [
        for (var i = 1; i <= count; i++)
          // س351: القالب v3 بعموده الثامن (الحد الأدنى) — عموده المثبت
          // فراغاً في البذور النظيفة (والباركود السابع كذلك قبله).
          'P${pad(i)},صنف رقم $i,قطعة,,,,,',
      ];
    case ImportTemplateId.partyBalances:
      return [
        for (var i = 1; i <= count; i++)
          'C${pad(i)},طرف رقم $i,عميل,1500,,',
      ];
    case ImportTemplateId.openingFull:
      return [
        for (var i = 1; i <= count; i++)
          'ذمم,C${pad(i)},طرف رقم $i,عميل,,1000,,,',
      ];
    case ImportTemplateId.openingQty:
      return [
        for (var i = 1; i <= count; i++)
          'P${pad(i)},صنف رقم $i,10,1000,قطعة,,',
      ];
  }
}

/// عمود الاسم (1-based) بكل قالب — مقعد سموم المحارف الخفية.
int _nameColumn(ImportTemplateId id) {
  switch (id) {
    case ImportTemplateId.parties:
    case ImportTemplateId.items:
    case ImportTemplateId.partyBalances:
    case ImportTemplateId.openingQty:
      return 2;
    case ImportTemplateId.openingFull:
      return 3;
  }
}

/// عمود الكود الإلزامي (1-based) بكل قالب — SK-2: قالب الأرصدة
/// الكاملة يفتتح بعمود القسم فكوده الثاني، وبقية القوالب كودها أول.
int _codeColumn(ImportTemplateId id) {
  switch (id) {
    case ImportTemplateId.parties:
    case ImportTemplateId.items:
    case ImportTemplateId.partyBalances:
    case ImportTemplateId.openingQty:
      return 1;
    case ImportTemplateId.openingFull:
      return 2;
  }
}

/// عمود المبلغ المعدّد (1-based) بكل قالب — مقعد سموم فائض int64
/// (حدود الأعمدة: حد الائتمان / سعر الشراء / الرصيد / القيمة).
int _amountColumn(ImportTemplateId id) {
  switch (id) {
    case ImportTemplateId.parties:
      return 5;
    case ImportTemplateId.items:
      return 5;
    case ImportTemplateId.partyBalances:
      return 4;
    case ImportTemplateId.openingFull:
      return 6;
    case ImportTemplateId.openingQty:
      return 4;
  }
}

/// استبدال حقل واحد بصف CSV بلا اقتباسات (بذور الحافظة بلا فواصل داخل
/// الحقول فالشطر بالفواصل آمن حصراً).
String _replaceField(String row, int column1based, String value) {
  final parts = row.split(',');
  parts[column1based - 1] = value;
  return parts.join(',');
}

/// الملف النظيف من باني الحافظة ذاته — عقلنة الحافظة: أي رفض على هذا
/// الملف يعني علة باني لا علة مفسّر، فيُقبل قبل كل سموم.
List<int> buildCleanImportFile(
  ImportTemplateId id, {
  int rowCount = 3,
  bool bom = false,
}) {
  final template = importTemplateOf(id);
  if (template == null) {
    throw ArgumentError('قالب غير معروف: $id');
  }
  final lines = <String>[
    template.markerLine,
    template.columns.map((c) => c.label).join(','),
    ..._cleanRows(id, rowCount),
  ];
  final body = lines.join('\n');
  return utf8.encode(bom ? '$csvUtf8Bom$body' : body);
}

/// الحافظة المسمومة الدائمة لقالب واحد — كل حالة ملف كامل بايتاته
/// وتوقع رمزها (SK-3: التثبيت تجريبي — الرموز أدناه هي الظاهرة
/// بالمصفوفة فأي انحراف يعلم صريحاً).
///
/// حدّان صادقان قائمان: التكرار الداخلي (DQ-1022) يعيش بطبقة الخطة
/// لا المفسّر (عرف planPartiesImport) فتغطيته بالاختبارات القائمة؛
/// والBOM المضاعف يُبتلع رشقاً بتصميم §25.4 فليس سماً يُرفض.
List<PoisonedFile> buildPoisonedFiles(ImportTemplateId id) {
  final template = importTemplateOf(id);
  if (template == null) {
    throw ArgumentError('قالب غير معروف: $id');
  }
  final marker = template.markerLine;
  final labels = template.columns.map((c) => c.label).join(',');
  List<int> fileOf(List<String> rows, {bool bom = false}) {
    final body = <String>[marker, labels, ...rows].join('\n');
    return utf8.encode(bom ? '$csvUtf8Bom$body' : body);
  }

  final base = _cleanRows(id, 1).single;
  final nameCol = _nameColumn(id);
  final codeCol = _codeColumn(id);
  final amountCol = _amountColumn(id);

  // SK-2: الكود الإلزامي بعموده الحقيقي — والقسم بقالب الأرصدة
  // الكاملة صار له حالته الصريحة أدناه لا قناع الكود.
  final noCode = _replaceField(base, codeCol, '');
  final noName = _replaceField(base, nameCol, '');

  final overflow = _replaceField(
    base, amountCol, '9223372036854775808'); // int64Max + 1

  final nullByteName = _replaceField(base, nameCol, 'طرف\x00مسموم');
  final bellName = _replaceField(base, nameCol, 'طرف\u0007مسموم');

  // SK-4 ثم س347/ن-68: الفاصلة العربية «٫» كانت تُرفض مرقمة رفضاً
  // غامضاً — وبن-68 (م8-3) صارت تُقبل بتحويل صريح بعين تحويل الأرقام
  // الهندية، فانتقلت من حافظة الرفض إلى حافظة القبول أدناه (بيانات
  // تُقرأ بقيمتها لا سماً يُرفض) — قرار معلن موثق لا رجوع صامت.

  final limitRows = _cleanRows(id, 10001); // الحد الصلب 10,000 + 1

  return [
    PoisonedFile(
      id: 'invalid_utf8',
      note: 'بايتات ليست UTF-8 سليماً — رفض DQ-1017 برسالة الإنقاذ',
      bytes: const [0xC1, 0xC2, 0xC3],
      expectedCodes: const ['DQ-1017'],
    ),
    PoisonedFile(
      id: 'empty_file',
      note: 'الملف صفر البايتات — لا ترويسة أصلاً',
      bytes: const <int>[],
      expectedCodes: const ['DQ-1018'],
    ),
    PoisonedFile(
      id: 'pipe_separator',
      note: 'فاصل لا فاصلة ولا منقوطة — رفض بتوجيه عربي',
      bytes: utf8.encode(<String>[
        marker,
        labels.split(',').join('|'),
        base.split(',').join('|'),
      ].join('\n')),
      expectedCodes: const ['DQ-1019'],
    ),
    PoisonedFile(
      id: 'column_count_mismatch',
      note: 'صف بأعمدة أقل يكسر الفحص البنيوي كله',
      bytes: fileOf([
        base,
        base.split(',').sublist(0, template.columnCount - 1).join(','),
      ]),
      expectedCodes: const ['DQ-1019'],
    ),
    PoisonedFile(
      id: 'empty_required_code',
      note: 'الكود الإلزامي فارغ بعموده الحقيقي — رفض مرقم بالصف والعمود'
          ' (SK-2: قالب الأرصدة الكاملة كوده الثاني لا قسمه الأول)',
      bytes: fileOf([noCode]),
      expectedCodes: const ['DQ-1020'],
    ),
    if (id == ImportTemplateId.openingFull)
      PoisonedFile(
        id: 'empty_required_section',
        note: 'القسم (ذمم/مخزون/نقد) إلزامي فارغ بقالب الأرصدة الكاملة —'
            ' الحالة الصريحة التي كانت تتخفى بقناع الكود (SK-2/SK-4)',
        bytes: fileOf([_replaceField(base, 1, '')]),
        expectedCodes: const ['DQ-1020'],
      ),
    PoisonedFile(
      id: 'empty_name',
      note: 'الاسم إلزامي فارغ — رفض مرقم بالصف والعمود',
      bytes: fileOf([noName]),
      expectedCodes: const ['DQ-1020'],
    ),
    PoisonedFile(
      id: 'int64_overflow_amount',
      note: 'مبلغ يتجاوز مدى int64 (int64Max + 1) — رفض مرقم لا انهيار',
      bytes: fileOf([overflow]),
      expectedCodes: const ['DQ-1020'],
    ),
    PoisonedFile(
      id: 'null_byte_in_name',
      note: 'بايت معدوم NUL داخل الاسم — محارف تحكم خفية مرفوضة (D-170)',
      bytes: fileOf([nullByteName]),
      expectedCodes: const ['DQ-1020'],
    ),
    PoisonedFile(
      id: 'bell_char_in_name',
      note: 'محرف الجرس BEL داخل الاسم — محارف تحكم خفية مرفوضة (D-170)',
      bytes: fileOf([bellName]),
      expectedCodes: const ['DQ-1020'],
    ),
    PoisonedFile(
      id: 'row_limit_breach',
      note: '10,001 صف فوق الحد الصلب — رفض بالرقم والحد',
      bytes: fileOf(limitRows),
      expectedCodes: const ['DQ-1024'],
    ),
  ];
}

/// سمة سُمّ بياناتها مقبول — لا ملف مرفوض بل مدخلات العيوب المؤكدة
/// التي يقبلها المفسّر بياناتٍ ويحرسها غيره (SK-4): التصدير يحايد
/// بادئات المعادلات (ن-45/س322) والكتابة تنقّي المعزولات (ن-42/س322)
/// — فالحافظة تثبّت القبول عن قصد لا سهواً، وأي تغيير فيه يصير قراراً.
class AcceptedDataPoison {
  final String id;
  final String note;
  final List<int> bytes;

  /// هل يحايد التصدير قيمته؟ (بادئات المعادلات حصراً).
  final bool neutralizedAtExport;

  const AcceptedDataPoison({
    required this.id,
    required this.note,
    required this.bytes,
    this.neutralizedAtExport = false,
  });
}

/// سموم البيانات المقبولة لقالب واحد — = و+ و@ والمعزول U+2067
/// والفراغ المزدوج بالاسم، والأرقام الهندية بالمبلغ (تُقرأ بقيمتها
/// الصحيحة ١٠٠ = 100 — رسالة فهمها الصريحة بند ن-68 القادم).
List<AcceptedDataPoison> buildAcceptedDataPoisons(ImportTemplateId id) {
  final template = importTemplateOf(id)!;
  final marker = template.markerLine;
  final labels = template.columns.map((c) => c.label).join(',');
  final base = _cleanRows(id, 1).single;
  final nameCol = _nameColumn(id);
  final amountCol = _amountColumn(id);

  AcceptedDataPoison ofName(String poisonId, String value, String note,
          {bool neutralized = false}) =>
      AcceptedDataPoison(
        id: poisonId,
        note: note,
        bytes: utf8.encode(<String>[
          marker,
          labels,
          _replaceField(base, nameCol, value),
        ].join('\n')),
        neutralizedAtExport: neutralized,
      );

  return [
    ofName('formula_prefix_equals', '=SUM(A1)',
        'بادئة معادلة = بالاسم — بيانات تُستورد وحرسها عند التصدير (ن-45)',
        neutralized: true),
    ofName('formula_prefix_plus', '+1',
        'بادئة معادلة + بالاسم — بيانات تُستورد وحرسها عند التصدير (ن-45)',
        neutralized: true),
    ofName('formula_prefix_at', '@x',
        'بادئة معادلة @ بالاسم — بيانات تُستورد وحرسها عند التصدير (ن-45)',
        neutralized: true),
    ofName('unicode_isolate_u2067', 'طرف\u2067مسموم',
        'معزول الاتجاه U+2067 بالاسم — يمر بيانات والكتابة تنقّيه (ن-42)'),
    ofName('double_space_name', 'طرف  مزدوج',
        'فراغ مزدوج بالاسم — بيانات نصية تمر بقرارها القائم'),
    AcceptedDataPoison(
      id: 'hindi_digits_amount',
      note: 'الأرقام الهندية بالمبلغ — تُقرأ بقيمتها الصحيحة (١٠٠ = 100)'
          ' (ن-68/س347: التثبيت يمنع الرجوع الصامت)',
      bytes: utf8.encode(<String>[
        marker,
        labels,
        _replaceField(base, amountCol, '١٠٠'),
      ].join('\n')),
    ),
    AcceptedDataPoison(
      id: 'arabic_decimal_amount',
      note: 'الفاصلة العشرية العربية «٫» بالمبلغ — تُقرأ «.» بعين تحويل '
          'الأرقام الهندية (ن-68/IC-13 بس347: قبول بتحويل صريح لا رفض '
          'صامت ولا تفسير خاطئ) — قرار معلن فتغييره قرار',
      bytes: utf8.encode(<String>[
        marker,
        labels,
        _replaceField(base, amountCol, '10٫50'),
      ].join('\n')),
    ),
  ];
}

/// ملف أرصدة الذمم بالكود الواحد بوجهيه عميل ومورد — سيناريو C910
/// الحرفي (ن-41/س324): الحافظة تحمله لتمارس الخطة به كل تسليم.
List<int> buildBothKindsPartyBalancesFile() => utf8.encode(<String>[
      importTemplateOf(ImportTemplateId.partyBalances)!.markerLine,
      importTemplateOf(ImportTemplateId.partyBalances)!
          .columns
          .map((c) => c.label)
          .join(','),
      'C910,طرف تجريبي,عميل,100,USD,15000',
      'C910,طرف تجريبي,مورد,50,USD,15000',
    ].join('\n'));

/// ملف أصناف بسعر دولاري لصنف قائم مسعّر بالليرة — سمّ خطة ن-38:
/// سياسة التحديث مع عملة صف تخالف عملة السعر القائم تُرفض DQ-1020
/// صريحة (كانت تكتب الرقم خاماً بمقياس العملة الأخرى صمتاً).
List<int> buildCurrencyMismatchItemsFile() => utf8.encode(<String>[
      importTemplateOf(ImportTemplateId.items)!.markerLine,
      importTemplateOf(ImportTemplateId.items)!
          .columns
          .map((c) => c.label)
          .join(','),
      'P000001,صنف رقم 1,قطعة,USD,10.50,,,',
    ].join('\n'));
