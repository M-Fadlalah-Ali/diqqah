part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// الدفعة الثانية (س141 — §25.11): أرصدة أول المدة — الوحدتان 4 و5.
//
// القرارات الحاكمة الموثقة:
// - د-1/د-6: المقابل 332 «جاري النتيجة (الافتتاح والإقفال)» يولَّد
//   آلياً — لا عمود مقابل بالملف إطلاقاً، وسطره واحد على الجهة التي
//   تمسك توازن القيد.
// - §25.4: الأرصدة موقّعة — سالب رصيد العميل رصيد دائن (وسالب رصيد
//   المورد مدين) مشروع بتحذير مراجعة بالمعاينة لا رفض.
// - د-6: الافتتاحي أول مستند مرحّل بالقاعدة — فحص آلي «لا قيود مرحّلة
//   قبل تاريخ القيد الافتتاحي» (DQ-1025) والتاريخ نفسه صالح ISO
//   وتحضنه فترة مفتوحة (DQ-1026).
// - 07 §1.7: سعر الملف لقطة تُخزَّن لحظة الاعتماد بلقطة سعر صرف على
//   أسطر القيد — والتحويل للأساسية بدقة تامة: أي باقٍ قسمة رفض لا
//   تقريب صامت، وطفح ضرب 64-بت حرس صريح قبل الرياضة.
// ═══════════════════════════════════════════════════════════════

/// رمزا تاريخ الافتتاحي (د-6) — س141.
const String dqImportOpeningDateInvalid = 'DQ-1026';
const String dqImportOpeningNotFirst = 'DQ-1025';

/// قيم عمود «القسم» بقالب الأرصدة الكاملة — العربية بقيم التخزين
/// واللاتينية مقبولة كذلك (نمط قيم النوع للأطراف).
const Map<String, String> openingSectionImportValues = {
  'ذمم': 'parties',
  'مخزون': 'inventory',
  'نقد': 'cash',
  'parties': 'parties',
  'inventory': 'inventory',
  'cash': 'cash',
};

/// مقياس السعر المكبَّر الموحد (fxRateScale — 10^6) — موثقاً هنا كي
/// تبقى وحدة الاستيراد ذاتية المرجع، وعدد خانات كسره أقصى ما يمثله.
const int importFxRateScale = fxRateScaleConst;
const int importFxRateMaxFracDigits = 6;

/// حد خانات الجزء الصحيح لسعر الصرف البشري — حرس طفح صريح: سعر يبلغ
/// المليار وحدة أساسية لكل وحدة رفض بلا رياضة تلف الأعداد.
const int importFxRateMaxIntDigits = 9;

/// عتبة انحراف سعر الملف عن آخر سعر مسجل — تحذير معاينة لا رفض
/// (§25.4: «مع تحذير انحراف بالمعاينة إن باعد عن آخر سعر مسجل بشكل
/// لافت» — عُشر القيمة فأكثر لافت).
const int importFxRateDeviationTenth = 10;

// ── الأعداد الموقّعة وأسعار الصرف ──────────────────────────────

/// IC-14 (ن-87 — م8-3): الرصيد الصفري بكل صوره لا يُستورد — «0»
/// و«0.00» و«-0.00» صفرٌ واحد (كان «0.00» يمر لأن الفحص القديم
/// نظر إلى فراغ خانات الكسر وحده فتسرب سطر صفر بقيد الافتتاحي)
/// — لا أثر محاسبي له فلا سطر له بالقيد، ولا نقد سالب بإذن
/// الافتتاحي (برهان اختباري بجولته).
bool openingDecimalPartsAreZero(DecimalParts parts) =>
    parts.intPart == '0' && !parts.fracPart.contains(RegExp(r'[1-9]'));

/// عدد بشري موقّت — إشارة سلب واحدة يقوده حصراً (اصطلاح رصيد أول
/// المدة: سالب العميل دائن وسالب المورد مدين — §25.4).
class SignedDecimalParts {
  final bool negative;
  final DecimalParts parts;

  const SignedDecimalParts(this.negative, this.parts);
}

/// تحليل عدد بشري موقّت — كسالب يقود رصيداً أو موجب؛ يعيد null عند
/// الفراغ أو الفساد أو إشارة بلا رقم بعدها.
SignedDecimalParts? parseHumanSignedDecimal(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return null;
  var negative = false;
  if (s.startsWith('-')) {
    negative = true;
    s = s.substring(1);
    if (s.isEmpty) return null;
  }
  final parts = parseHumanDecimal(s);
  if (parts == null) return null;
  return SignedDecimalParts(negative, parts);
}

/// تحليل عمود سعر الصرف إلى مكبَّره — null عند الفساد أو تجاوز حدود
/// الدقة (خانات الكسر فوق 6) أو خانات الصحيح فوق الحرس (9).
int? _parseFxRateScaled(String raw) {
  final parts = parseHumanDecimal(raw);
  if (parts == null) return null;
  if (parts.intPart.length > importFxRateMaxIntDigits) return null;
  final scaled = decimalPartsToMinor(parts, importFxRateMaxFracDigits);
  if (scaled == null) return null;
  if (scaled <= 0) return null; // الصفر بلا معنى صرفي (نمط F-121)
  return scaled;
}

/// تحويل مبلغ بعملة المستند إلى الأساسية بلقطة سعره — **بالتقريب
/// نصف بعيداً عن الصفر عين الفواتير (ن-49 — س324 — كلود 26/IC-5)**:
/// الأسعار الواقعية كـ13,456.78 مع مبلغ بالسنتات لا تمثل بالأساسية
/// تمثيلاً تاماً فكان الافتتاحي يرفضها بينما الفاتورة تقبلها — وحدة
/// التقريب واحدة للمصدر الواحد (س7 — بالضرب المحروس ن-32 ذاته)،
/// وطفح النتيجة عن سقف الأعداد رفضٌ صريح لا التفاف. يعيد null عند
/// الطفح حصراً.
int? convertDocMinorToBaseOpening(int docMinor, int rateToBase) {
  if (docMinor < 0 || rateToBase <= 0) return null;
  const int64Max = 0x7FFFFFFFFFFFFFFF;
  // حرس النتيجة قبل الرياضية: الحاصل فوق السقف رفضٌ لا استثناء خام.
  if (BigInt.from(docMinor) * BigInt.from(rateToBase) >
      BigInt.from(int64Max) * BigInt.from(importFxRateScale)) {
    return null;
  }
  return roundHalfAwayFromZeroRatioProduct(
      docMinor, rateToBase, importFxRateScale);
}

// ── IC-15 (ن-87 — م8-3): المنابع المشتركة بين خطط الافتتاحي ─────
// الوحدتان 4 و5 والوحدة 3 كانت ثلاث نسخ من منطق واحد — فالمشترك
// البنيوي صار منبعاً واحداً هنا (حل لقطة السعر، وتحويل القيمة،
// وتكرار الأطراف الداخلي، وخطة الوحدات)، والقوالب لا تحمل سوى
// اختلافاتها المقصودة: أعمدتها ورسائلها الخاصة وما تخزنه أسطرها
// (الوحدة 3 بعملة سطرها ولقطته — والوحدة 5 بأساسها المحوَّل).

/// (أ) حل لقطة سعر الصرف المشترك — الأساسية هويتها المعيارية
/// 10^6/1 (D-017)، وغيرها لقطة الملف الإلزامية بتحذير انحرافها عن
/// آخر مسجل (§25.4). يعيد null وقد عُرض خطأه بالتحليل — لا رسالة
/// ثانية هنا (عرف «خطأ واحد بكل عموده للصف الواحد»).
int? _resolveOpeningFxRate({
  required ImportCurrencyRef currency,
  required String? fxRateRaw,
  required Map<String, int> latestRateByCurrency,
  required int row,
  required List<String> warnings,
}) {
  if (currency.code == baseCurrencyCode) return importFxRateScale;
  final parsed = _parseFxRateScaled(fxRateRaw ?? '');
  if (parsed == null) return null; // عُرض خطأه بالتحليل
  final latest =
      latestRateByCurrency[normalizeCurrencyCode(currency.code)];
  if (latest != null &&
      (parsed - latest).abs() * importFxRateDeviationTenth > latest) {
    warnings.add('صف $row — سعر ${currency.code} بالملف '
        '(${displayRateToBase(parsed)}) يباعد آخر سعر مسجل '
        '(${displayRateToBase(latest)}) بأكثر من عُشر قيمته.');
  }
  return parsed;
}

/// (ب) قيمة بدقة عملتها ثم تحويلها التام للأساسية (لا تقريب صامت)
/// — يعيد (docMinor, baseMinor) أو null وقد كتب خطأه: خانات كسر
/// فوق الدقة أو حد الأعداد (ن-49). [limitDescription] بنص قالبِه —
/// لسان الوحدة فيما جاوز السقف بتفصيله الموثق بسجله.
(int, int)? _openingValueToBase({
  required DecimalParts parts,
  required ImportCurrencyRef currency,
  required int fxRate,
  required int row,
  required int column,
  required String valueRaw,
  required String valueLabel,
  required String limitDescription,
  required List<ImportError> errors,
}) {
  final docMinor = decimalPartsToMinor(parts, currency.minorUnits);
  if (docMinor == null) {
    errors.add(ImportError(
      row: row,
      column: column,
      value: valueRaw,
      dqCode: dqImportRowInvalid,
      description: 'خانات الكسر تفوق دقة العملة ${currency.code} '
          '(${currency.minorUnits} خانات) — لا تقريب صامت.',
      suggestedAction: 'صحّح $valueLabel بدقة العملة.',
    ));
    return null;
  }
  final baseMinor = convertDocMinorToBaseOpening(docMinor, fxRate);
  if (baseMinor == null) {
    errors.add(ImportError(
      row: row,
      column: column,
      value: valueRaw,
      dqCode: dqImportRowInvalid,
      description: limitDescription,
      suggestedAction: 'عدّل $valueLabel أو السعر لقيمة أصغر.',
    ));
    return null;
  }
  return (docMinor, baseMinor);
}

/// (ج) تكرار الأطراف الداخلي المشترك — الكود بنوعه فادح (والكود
/// الواحد بوجهين مشروع — ن-41)، والاسم الحرفي لغير كوده فادح
/// (D-065). الصفوف بسجلات (الصف، الكود، الاسم، النوع) فتشترك
/// الوحدتان 4 و5 بذاكرات المتصل: [seenCodes] و[seenCodeKinds]
/// و[seenNames] و[nameToCodeKey] — والأعمدة بلسان قالبها.
void _scanOpeningPartyDuplicates({
  required List<(int, String, String, String)> rows,
  required Map<String, int> seenCodes,
  required Map<String, Set<String>> seenCodeKinds,
  required Map<String, int> seenNames,
  required Map<String, String> nameToCodeKey,
  required List<ImportError> errors,
  required int codeColumn,
  required int nameColumn,
}) {
  for (final (row, code, name, kind) in rows) {
    final codeKey = partyNumberKey(code);
    final kinds = seenCodeKinds.putIfAbsent(codeKey, () => <String>{});
    if (kinds.contains(kind)) {
      errors.add(ImportError(
        row: row,
        column: codeColumn,
        value: code,
        dqCode: dqImportInternalDuplicate,
        description: 'الكود مكرر داخل الملف نفسه بنوعه نفسه (صف '
            '${seenCodes[codeKey]}) — التكرار الداخلي خطأ فادح.',
        suggestedAction: 'وحّد صفَّي الكود أو احذف الزائد ثم أعد '
            'الاستيراد.',
      ));
    } else {
      kinds.add(kind);
    }
    seenCodes.putIfAbsent(codeKey, () => row);
    if (seenNames.containsKey(name) && nameToCodeKey[name] != codeKey) {
      errors.add(ImportError(
        row: row,
        column: nameColumn,
        value: name,
        dqCode: dqImportInternalDuplicate,
        description: 'الاسم مكرر داخل الملف نفسه (صف ${seenNames[name]}) '
            '— منع تكرار الاسم الحرفي D-065.',
        suggestedAction: 'وحّد صفَّي الاسم أو ميّزهما ثم أعد الاستيراد.',
      ));
    } else {
      seenNames.putIfAbsent(name, () => row);
      nameToCodeKey.putIfAbsent(name, () => codeKey);
    }
  }
}

/// (د) خطة وحدات الصفوف المشتركة — الموجود بالاسم المطبَّع يُعاد
/// بمعرّفه والغائب يُخزَّن موضعياً بـ-1 (الإنشاء أول المعاملة
/// §25.4) — س2/م8-1: البحث بالمفتاح المطبَّع ف«قطعة» و«قطعه»
/// وحدة قائمة واحدة.
Map<String, int> _planOpeningUnits({
  required Iterable<String> unitNames,
  required UnitUniquenessIndex units,
  required List<String> unitCreates,
}) {
  final unitIdByName = <String, int>{};
  final unitNamesSeen = <String>{};
  for (final unitName in unitNames) {
    final unitKey = normalizedUniquenessKey(unitName);
    if (unitKey.isEmpty || unitNamesSeen.contains(unitKey)) continue;
    unitNamesSeen.add(unitKey);
    final holder = units.byNormalizedName(unitName);
    if (holder != null) {
      unitIdByName[unitKey] = holder.id;
    } else {
      unitCreates.add(unitName);
      unitIdByName[unitKey] = -1;
    }
  }
  return unitIdByName;
}

// ── سياق تاريخ الافتتاحي المشترك (د-6) ─────────────────────────

/// سياق فحص تاريخ الافتتاحي — يُحقن من التخزين حياً: الفترات كافة
/// (المفتوحة والمقفلة كي يميز الفحص حالتيه) وأقدم قيد مرحّل.
class OpeningImportDateContext {
  final String openingDateText;
  final List<PeriodInfo> periods;
  final String? earliestPostedDateText;

  const OpeningImportDateContext({
    required this.openingDateText,
    required this.periods,
    this.earliestPostedDateText,
  });
}

/// فحص تاريخ الافتتاحي (د-6): صالح ISO وتحضنه فترة مفتوحة (لا فترة
/// أصلاً أو مقفلة — كلاهما DQ-1026 برسالتين صادقتين)، وأسبق من كل
/// قيد مرحّل (DQ-1025 — الافتتاحي أول مستند مرحّل بالقاعدة حرفاً).
List<ImportError> validateOpeningDateForImport(
    OpeningImportDateContext context) {
  final errors = <ImportError>[];
  final t = context.openingDateText.trim();
  if (!isValidIsoDate(t)) {
    errors.add(ImportError(
      row: 0,
      value: context.openingDateText,
      dqCode: dqImportOpeningDateInvalid,
      description: 'تاريخ الافتتاحي «${context.openingDateText}» ليس '
          'بتاريخ صالح (YYYY-MM-DD).',
      suggestedAction: 'اكتب تاريخ بداية السنة المالية بصيغته كاملة '
          '(مثال: 2026-01-01).',
    ));
    return errors;
  }
  final period = findPeriodForDate(context.periods, t);
  if (period == null || !period.isOpen) {
    errors.add(ImportError(
      row: 0,
      value: t,
      dqCode: dqImportOpeningDateInvalid,
      description: period == null
          ? 'لا فترة محاسبية تحضن تاريخ الافتتاحي $t.'
          : 'الفترة المحضنة لتاريخ الافتتاحي $t مقفلة.',
      suggestedAction: 'افتح الفترة من شاشة الفترات أو أصحح التاريخ '
          'إلى بداية سنة مالية مفتوحة.',
    ));
  }
  final earliest = context.earliestPostedDateText?.trim();
  if (earliest != null && earliest.isNotEmpty && t.compareTo(earliest) >= 0) {
    errors.add(ImportError(
      row: 0,
      value: t,
      dqCode: dqImportOpeningNotFirst,
      description: 'يوجد قيد مرحّل بتاريخ $earliest — الافتتاحي أول '
          'مستند مرحّل فتاريخه أسبق من كل مرحّل.',
      suggestedAction: 'قدّم تاريخ الافتتاحي قبل $earliest — أو استورد '
          'الأرصدة بقاعدة جديدة قبل أي ترحيل.',
    ));
  }
  return errors;
}
