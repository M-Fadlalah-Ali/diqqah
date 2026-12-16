part of 'import_core.dart';

/// صف أرصدة كاملة خام بعد فحص الصيغة.
class OpeningFullRowRaw {
  final int row;

  /// 'parties' | 'inventory' | 'cash'.
  final String section;
  final String code;
  final String name;

  /// 'customer'/'supplier' — بقسم الذمم حصراً.
  final String? kindStorage;

  /// الكمية الخام — بقسم المخزون حصراً (عدد صحيح موجب بالأساسية).
  final String? qtyRaw;

  /// القيمة/الرصيد الخام — موقّع بقسم الذمم، موجب بالمخزون والنقد.
  final String valueRaw;

  /// الوحدة الخام — بقسم المخزون حصراً.
  final String? unit;
  final String currencyCode;
  final String? fxRateRaw;

  /// IC-8 (ن-87 — م8-3): عمود العملة ورد فارغاً فقُرئ أساسياً —
  /// تختم الصفوف (ذمماً ومخزوناً) ليحذّر التخطيط بالمعاينة لا
  /// صمتاً؛ وقسم النقد عملته من عمود الكود فلا محل له هنا.
  final bool currencyWasEmpty;

  const OpeningFullRowRaw({
    required this.row,
    required this.section,
    required this.code,
    required this.name,
    this.kindStorage,
    this.qtyRaw,
    required this.valueRaw,
    this.unit,
    required this.currencyCode,
    this.fxRateRaw,
    this.currencyWasEmpty = false,
  });
}

/// نتيجة تحليل ملف الأرصدة الكاملة.
class OpeningFullFileParse {
  final List<OpeningFullRowRaw> rows;
  final List<ImportError> errors;
  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const OpeningFullFileParse({
    required this.rows,
    required this.errors,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  bool get isRejected => errors.isNotEmpty;
}

/// فحص عمودَي العملة والسعر المشترك — يعيد كود العملة المعياري ويكتب
/// أخطاءه بالقائمة (نمط النواة: كل الأخطاء دفعة واحدة).
String _openingCurrencyAndRateCheck({
  required List<String> f,
  required int row,
  required List<ImportError> errors,
  required int currencyColumn,
  required int fxColumn,
}) {
  final currencyRaw = f[currencyColumn].trim();
  final currencyCode =
      currencyRaw.isEmpty ? baseCurrencyCode : normalizeCurrencyCode(currencyRaw);
  if (currencyRaw.isNotEmpty &&
      !RegExp(r'^[A-Z]{3}$').hasMatch(currencyCode)) {
    errors.add(ImportError(
      row: row,
      column: currencyColumn + 1,
      value: f[currencyColumn],
      dqCode: dqImportRowInvalid,
      description: 'كود العملة ثلاثة أحرف لاتينية A-Z حصراً (ISO 4217).',
      suggestedAction: 'اكتب كود العملة (مثال: SYP أو USD) أو اتركه '
          'فارغاً للأساسية.',
    ));
    return currencyCode;
  }
  final fxRaw = f[fxColumn].trim();
  if (currencyCode == baseCurrencyCode) {
    if (fxRaw.isNotEmpty) {
      errors.add(ImportError(
        row: row,
        column: fxColumn + 1,
        value: f[fxColumn],
        dqCode: dqImportRowInvalid,
        // IC-8 (ن-87 — م8-3): العملة المتروكة فراغاً مع سعر مكتوب
        // رسالتُه تسمّي العلّة (نُسيَت عملة الصف) لا تتهم السعر.
        description: currencyRaw.isEmpty
            ? 'عمود العملة فارغ — يعني الأساسية $baseCurrencyCode بلا '
                'سعر — ومع ذلك كُتب سعر صرف بعمود السعر.'
            : 'لا سعر صرف للعملة الأساسية — هي مقياس الكل.',
        suggestedAction: currencyRaw.isEmpty
            ? 'اكتب كود عملة الصف (مثال: USD) أو أفرغ عمود السعر.'
            : 'اترك عمود السعر فارغاً لأسطر الليرة أو صحّح '
                'عملة الصف.',
      ));
    }
  } else {
    if (fxRaw.isEmpty) {
      errors.add(ImportError(
        row: row,
        column: fxColumn + 1,
        value: f[fxColumn],
        dqCode: dqImportRowInvalid,
        description: 'سعر الصرف إلزامي لغير العملة الأساسية — قيمة بعملة '
            'بلا لقطة سعر لا تُحوَّل تخميناً.',
        suggestedAction: 'اكتب سعر صرف العملة إلى الأساسية (مثال: 15000).',
      ));
    } else if (_parseFxRateScaled(fxRaw) == null) {
      errors.add(ImportError(
        row: row,
        column: fxColumn + 1,
        value: f[fxColumn],
        dqCode: dqImportRowInvalid,
        description: 'سعر الصرف عدد بشري سليم حتى 6 خانات كسر وحتى 9 '
            'خانات صحيح — موجب حصراً.',
        suggestedAction: 'صحّح السعر (مثال: 15000 أو 0.85).',
      ));
    }
  }
  return currencyCode;
}

/// IC-6 (ن-87 — م8-3): فخ عملة النقد — سطر النقد يقرأ عملته من عمود
/// الكود (الصندوق عملة واحدة) لا من عمود العملة الذي يجوز فراغه،
/// فالفحص العام كان يفترض الأساسية من فراغه: صندوق دولار بلا سعر
/// يمرّ صامتاً ثم يسقط سطره بالتخطيط بلا خطأ، وصندوق دولار بسعره
/// يُتهم «سعراً للأساسية». الفحص هنا بعملة الصندوق ذاتها: الأساسية
/// بلا سعر حصراً والأجنبية بسعرها الإلزامي السليم — يعيد false وقد
/// كتب خطأه (يسقط الصف كله).
bool _openingCashRateCheck({
  required List<String> f,
  required int row,
  required List<ImportError> errors,
  required String cashCurrency,
}) {
  final fxRaw = f[8].trim();
  if (cashCurrency == baseCurrencyCode) {
    if (fxRaw.isNotEmpty) {
      errors.add(ImportError(
        row: row,
        column: 9,
        value: f[8],
        dqCode: dqImportRowInvalid,
        description: 'صندوق الأساسية ($baseCurrencyCode) بلا سعر صرف '
            '— هي مقياس الكل.',
        suggestedAction: 'أفرغ عمود السعر لأسطر صندوق الليرة.',
      ));
      return false;
    }
    return true;
  }
  if (fxRaw.isEmpty) {
    errors.add(ImportError(
      row: row,
      column: 9,
      value: f[8],
      dqCode: dqImportRowInvalid,
      description: 'سعر الصرف إلزامي لصندوق عملة أجنبية '
          '($cashCurrency) — مبلغ بعملة بلا لقطة سعر لا يُحوَّل '
          'تخميناً.',
      suggestedAction: 'اكتب سعر صرف $cashCurrency إلى الأساسية '
          '(مثال: 15000).',
    ));
    return false;
  }
  if (_parseFxRateScaled(fxRaw) == null) {
    errors.add(ImportError(
      row: row,
      column: 9,
      value: f[8],
      dqCode: dqImportRowInvalid,
      description: 'سعر الصرف عدد بشري سليم حتى 6 خانات كسر وحتى 9 '
          'خانات صحيح — موجب حصراً.',
      suggestedAction: 'صحّح السعر (مثال: 15000 أو 0.85).',
    ));
    return false;
  }
  return true;
}

/// تحليل ملف الأرصدة الكاملة — القسم يحكم الأعمدة: ما لا يملأ بقسمه
/// رفضٌ صريح لا تجاهل (بلا تخمين — §25.4).
OpeningFullFileParse parseOpeningFullFile(List<int> bytes) {
  final raw = _parseRawFile(bytes, ImportTemplateId.openingFull);
  final rows = <OpeningFullRowRaw>[];
  final errors = List<ImportError>.of(raw.errors);

  for (final rec in raw.records) {
    final f = rec.fields;
    var rowOk = true;

    final sectionRaw = f[0].trim();
    final section = openingSectionImportValues[sectionRaw] ??
        openingSectionImportValues[sectionRaw.toLowerCase()];
    if (section == null) {
      errors.add(ImportError(
        row: rec.line,
        column: 1,
        value: f[0],
        dqCode: dqImportRowInvalid,
        description: 'القسم إلزامي بقيمة معروفة: ذمم أو مخزون أو نقد.',
        suggestedAction: 'اكتب أحد الأقسام الثلاثة حرفاً كما بالقالب.',
      ));
      continue;
    }

    // الأعمدة المشتركة: الكود (2) والاسم (3) والنوع (4) والكمية (5)
    // والقيمة (6) والوحدة (7) والعملة (8) والسعر (9).
    final code = sanitizeFreeName(f[1]);
    final name = sanitizeFreeName(f[2]);
    final kindRaw = f[3].trim();
    final qtyRaw = f[4].trim();
    final valueRaw = f[5].trim();
    final unit = sanitizeFreeName(f[6]);
    // IC-6 (ن-87 — م8-3): فحص عملة/سعر النقد بعملة الصندوق ذاتها
    // (عمود الكود) لا بالفحص العام الذي يفترض الأساسية من فراغ عمود
    // العملة — فالفحص العام لقسمي الذمم والمخزون حصراً (بفرعيهما
    // أدناه) وقسم النقد فحصُه الخاص به: صندوق أجنبي بلا سعر كان يمر
    // صامتاً ويسقط سطره بالتخطيط بلا خطأ (خسارة الصندوق بصمت).
    final bool currencyWasEmptyForSections = f[7].trim().isEmpty;

    if (section == 'parties') {
      final currencyCode = _openingCurrencyAndRateCheck(
        f: f,
        row: rec.line,
        errors: errors,
        currencyColumn: 7,
        fxColumn: 8,
      );
      final fxRaw = f[8].trim();
      if (code.isEmpty || !isValidPartyNumber(code)) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 2,
          value: f[1],
          dqCode: dqImportRowInvalid,
          description: 'كود الطرف إلزامي ومن القائمة البيضاء.',
          suggestedAction: 'املأ كود الطرف برمز من القائمة البيضاء.',
        ));
      }
      if (name.isEmpty) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 3,
          value: f[2],
          dqCode: dqImportRowInvalid,
          description: 'الاسم إلزامي بقسم الذمم (يُستخدم إنشاءً آلياً).',
          suggestedAction: 'املأ اسم الطرف أو اربط الرصيد بكوده القائم.',
        ));
      } else if (freeNameHasControlChars(name)) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 3,
          value: f[2],
          dqCode: dqImportRowInvalid,
          description: 'الاسم يحمل محارف تحكم خفية.',
          suggestedAction:
              'أعد كتابة الاسم بلا لصق من مصدر يحمل علامات غير مرئية.',
        ));
      }
      final kind = partyKindImportValues[kindRaw] ??
          partyKindImportValues[kindRaw.toLowerCase()];
      if (kind == null) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 4,
          value: f[3],
          dqCode: dqImportRowInvalid,
          description: 'النوع إلزامي بقسم الذمم: عميل أو مورد.',
          suggestedAction: 'اكتب «عميل» أو «مورد» حرفاً كما بالقالب.',
        ));
      } else if (kind == 'both') {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 4,
          value: f[3],
          dqCode: dqImportRowInvalid,
          description: 'رصيد أول المدة جهة واحدة — «عميل ومورد معاً» لا '
              'يُستورد رصيداً افتتاحياً.',
          suggestedAction: 'قسّمه سطرين: سطر عميل وسطر مورد.',
        ));
      }
      // IC-14 (ن-87 — م8-3): الصفر بكل صوره («0» و«0.00» و«-0.00»)
      // لا يُستورد — الفحص القديم نظر إلى فراغ خانات الكسر وحده
      // فتسرب «0.00» سطراً صفرياً بقيد الافتتاحي.
      final signedValue = parseHumanSignedDecimal(valueRaw);
      if (signedValue == null ||
          openingDecimalPartsAreZero(signedValue.parts)) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 6,
          value: f[5],
          dqCode: dqImportRowInvalid,
          description: 'الرصيد عدد بشري سليم غير صفري — بإشارة سالبة '
              'اختيارية.',
          suggestedAction: 'اكتب الرصيد رقماً (مثال: 150000 أو -2500.50).',
        ));
      }
      if (qtyRaw.isNotEmpty || unit.isNotEmpty) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: qtyRaw.isNotEmpty ? 5 : 7,
          value: qtyRaw.isNotEmpty ? f[4] : f[6],
          dqCode: dqImportRowInvalid,
          description: 'عمودا الكمية والوحدة لقسم المخزون حصراً — بقسم '
              'الذمم يُتركان فارغين.',
          suggestedAction: 'أفرغ عمودي الكمية والوحدة أو انقل الصف إلى '
              'قسم المخزون.',
        ));
      }
      if (rowOk) {
        rows.add(OpeningFullRowRaw(
          row: rec.line,
          section: section,
          code: code,
          name: name,
          kindStorage: partyKindImportValues[kindRaw] ??
              partyKindImportValues[kindRaw.toLowerCase()],
          valueRaw: valueRaw,
          currencyCode: currencyCode,
          fxRateRaw: fxRaw.isEmpty ? null : fxRaw,
          currencyWasEmpty: currencyWasEmptyForSections,
        ));
      }
      continue;
    }

    if (section == 'inventory') {
      final currencyCode = _openingCurrencyAndRateCheck(
        f: f,
        row: rec.line,
        errors: errors,
        currencyColumn: 7,
        fxColumn: 8,
      );
      final fxRaw = f[8].trim();
      if (code.isEmpty || !isValidItemSku(code)) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 2,
          value: f[1],
          dqCode: dqImportRowInvalid,
          description: 'كود الصنف إلزامي (SKU) بقسم المخزون.',
          suggestedAction: 'املأ كود الصنف كما بوحدة الأصناف.',
        ));
      }
      if (name.isEmpty) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 3,
          value: f[2],
          dqCode: dqImportRowInvalid,
          description: 'الاسم إلزامي بقسم المخزون (يُستخدم إنشاءً آلياً).',
          suggestedAction: 'املأ اسم الصنف.',
        ));
      } else if (freeNameHasControlChars(name)) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 3,
          value: f[2],
          dqCode: dqImportRowInvalid,
          description: 'الاسم يحمل محارف تحكم خفية.',
          suggestedAction:
              'أعد كتابة الاسم بلا لصق من مصدر يحمل علامات غير مرئية.',
        ));
      }
      if (kindRaw.isNotEmpty) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 4,
          value: f[3],
          dqCode: dqImportRowInvalid,
          description: 'عمود النوع لقسم الذمم حصراً — بقسم المخزون '
              'يُترك فارغاً.',
          suggestedAction: 'أفرغ عمود النوع أو انقل الصف إلى قسم الذمم.',
        ));
      }
      if (unit.isEmpty) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 7,
          value: f[6],
          dqCode: dqImportRowInvalid,
          description: 'الوحدة إلزامية بقسم المخزون (أساسية تنشأ آلياً '
              'إن غابت بالتطبيق).',
          suggestedAction: 'املأ وحدة الصنف (مثال: قطعة).',
        ));
      } else if (isImportPlaceholderUnitName(unit)) {
        // IC-12 (ن-87 — م8-3): «-1» بقايا تصدير لا اسم وحدة — تُرفض
        // صريحةً فلا تُنشأ وحدة بهذا الاسم.
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 7,
          value: f[6],
          dqCode: dqImportRowInvalid,
          description: '«-1» رمز تصدير لا اسم وحدة — لا تُنشأ وحدة به.',
          suggestedAction: 'اكتب وحدة الصنف الحقيقية (مثال: قطعة).',
        ));
      }
      final qtyParts = parseHumanDecimal(qtyRaw);
      if (qtyParts == null || qtyParts.fracDigits > 0 ||
          qtyParts.intPart == '0') {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 5,
          value: f[4],
          dqCode: dqImportRowInvalid,
          description: 'الكمية عدد صحيح موجب بالوحدة الأساسية — لا كسور '
          'بأرصدة المخزون الافتتاحية.',
          suggestedAction: 'اكتب الكمية عدداً صحيحاً (مثال: 120).',
        ));
      }
      final valueParts = parseHumanDecimal(valueRaw);
      if (valueParts == null || valueParts.intPart == '0') {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 6,
          value: f[5],
          dqCode: dqImportRowInvalid,
          description: 'قيمة المخزون الافتتاحي موجبة غير صفرية — قيمة '
              'تاريخية من ملفك لا تقييم محرك.',
          suggestedAction: 'اكتب قيمة الصف رقماً موجباً بعملة الصف.',
        ));
      }
      if (rowOk) {
        rows.add(OpeningFullRowRaw(
          row: rec.line,
          section: section,
          code: code,
          name: name,
          qtyRaw: qtyRaw,
          valueRaw: valueRaw,
          unit: unit,
          currencyCode: currencyCode,
          fxRateRaw: fxRaw.isEmpty ? null : fxRaw,
          currencyWasEmpty: currencyWasEmptyForSections,
        ));
      }
      continue;
    }

    // قسم النقد: الكود عملة الصندوق والقيمة مبلغها بعملتها.
    final cashCurrency = code.trim().isEmpty
        ? ''
        : normalizeCurrencyCode(code);
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(cashCurrency)) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 2,
        value: f[1],
        dqCode: dqImportRowInvalid,
        description: 'كود قسم النقد هو كود العملة — ثلاثة أحرف لاتينية '
            '(الصندوق عملة واحدة — 05 §3.3).',
        suggestedAction: 'اكتب كود العملة (مثال: USD) — لكل عملة صندوقها.',
      ));
    }
    final fxRaw = f[8].trim();
    final currencyColumnRaw = f[7].trim();
    if (currencyColumnRaw.isNotEmpty &&
        normalizeCurrencyCode(currencyColumnRaw) != cashCurrency) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 8,
        value: f[7],
        dqCode: dqImportRowInvalid,
        description: 'عمودا الكود والعملة لا يختلفان بقسم النقد — كلاهما '
            'عملة الصندوق نفسها.',
        suggestedAction: 'وحّد العملة بعمودَي الكود والعملة أو أفرغ عمود '
            'العملة.',
      ));
    }
    // IC-6 (ن-87 — م8-3): فحص السعر بعملة الصندوق ذاتها — بعد تثبيت
    // الكود (أو رفضه) واتفاق العمودين: الأجنبية بسعرها الإلزامي
    // السليم والأساسية بلا سعر حصراً، والخطأ يسقط الصف كله.
    if (RegExp(r'^[A-Z]{3}$').hasMatch(cashCurrency) &&
        !_openingCashRateCheck(
          f: f,
          row: rec.line,
          errors: errors,
          cashCurrency: cashCurrency,
        )) {
      rowOk = false;
    }
    if (name.isNotEmpty || kindRaw.isNotEmpty ||
        qtyRaw.isNotEmpty || unit.isNotEmpty) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: name.isNotEmpty ? 3 : (kindRaw.isNotEmpty ? 4 : (qtyRaw.isNotEmpty ? 5 : 7)),
        value: name.isNotEmpty
            ? f[2]
            : (kindRaw.isNotEmpty
                ? f[3]
                : (qtyRaw.isNotEmpty ? f[4] : f[6])),
        dqCode: dqImportRowInvalid,
        description: 'أعمدة الاسم والنوع والكمية والوحدة ليست لقسم النقد '
            '— الصف عملة ومبلغ حصراً.',
        suggestedAction: 'أفرغ هذه الأعمدة أو انقل الصف إلى قسمه الصحيح.',
      ));
    }
    final cashValue = parseHumanDecimal(valueRaw);
    if (cashValue == null || cashValue.intPart == '0') {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 6,
        value: f[5],
        dqCode: dqImportRowInvalid,
        description: 'مبلغ النقد الافتتاحي موجب غير صفري بعملة الصندوق.',
        suggestedAction: 'اكتب المبلغ رقماً موجباً (مثال: 5000).',
      ));
    }
    if (rowOk) {
      rows.add(OpeningFullRowRaw(
        row: rec.line,
        section: section,
        code: cashCurrency,
        name: '',
        valueRaw: valueRaw,
        currencyCode: cashCurrency,
        fxRateRaw: fxRaw.isEmpty ? null : fxRaw,
      ));
    }
  }

  return OpeningFullFileParse(
    rows: rows,
    errors: errors,
    semicolonUsed: raw.semicolonUsed,
    overSoftLimit: raw.records.length > importSoftRowLimit,
    totalDataRows: raw.records.length,
  );
}
