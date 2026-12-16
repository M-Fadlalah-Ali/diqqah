part of 'import_core.dart';


// ── الوحدة 4: أرصدة الذمم لأول المدة (§25.2 — ستة أعمدة) ───────

/// صف أرصدة ذمم خام بعد فحص الصيغة — القيم المنظمة قبل مرجع الدفعة.
class PartyBalanceRowRaw {
  final int row;

  /// كود الطرف — موجوداً فيُرفق به، أو غائباً فيُنشأ آلياً (§25.2).
  final String code;
  final String name;

  /// 'customer' أو 'supplier' — «عميل ومورد معاً» مرفوض صراحة: رصيد
  /// أول المدة جهة واحدة.
  final String kindStorage;

  /// الرصيد الموقّع كما ورد — موجب أو سالب (تحذير مراجعة لا رفض).
  final String balanceRaw;
  final String currencyCode;

  /// سعر الصرف الخام — إلزامي لغير الأساسية ومرفوض لفراغه.
  final String? fxRateRaw;

  const PartyBalanceRowRaw({
    required this.row,
    required this.code,
    required this.name,
    required this.kindStorage,
    required this.balanceRaw,
    required this.currencyCode,
    this.fxRateRaw,
  });
}

/// نتيجة تحليل ملف أرصدة الذمم.
class PartyBalancesFileParse {
  final List<PartyBalanceRowRaw> rows;
  final List<ImportError> errors;
  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const PartyBalancesFileParse({
    required this.rows,
    required this.errors,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  bool get isRejected => errors.isNotEmpty;
}

/// تحليل ملف أرصدة الذمم — طبقتا الملف والصف بمعايير النواة نفسها.
PartyBalancesFileParse parsePartyBalancesFile(List<int> bytes) {
  final raw = _parseRawFile(bytes, ImportTemplateId.partyBalances);
  final rows = <PartyBalanceRowRaw>[];
  final errors = List<ImportError>.of(raw.errors);

  for (final rec in raw.records) {
    final f = rec.fields;
    var rowOk = true;

    final code = sanitizeFreeName(f[0]);
    if (code.isEmpty) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 1,
        value: f[0],
        dqCode: dqImportRowInvalid,
        description: 'الكود إلزامي وصف فارغ مرفوض.',
        suggestedAction: 'املأ كود الطرف — به يرتبط الرصيد بذمته (D-062).',
      ));
    } else if (!isValidPartyNumber(code)) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 1,
        value: f[0],
        dqCode: dqImportRowInvalid,
        description: 'الكود خارج القائمة البيضاء: حروف وأرقام '
            'و «- _ .» حصراً بلا فراغ.',
        suggestedAction: 'صحّح كود الطرف إلى رمز من القائمة البيضاء.',
      ));
    }

    final name = sanitizeFreeName(f[1]);
    if (name.isEmpty) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 2,
        value: f[1],
        dqCode: dqImportRowInvalid,
        description: 'الاسم إلزامي (يُستخدم إنشاءً آلياً للطرف الغائب).',
        suggestedAction: 'املأ اسم الطرف أو استورده أولاً بوحدة الأطراف.',
      ));
    } else if (freeNameHasControlChars(name)) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 2,
        value: f[1],
        dqCode: dqImportRowInvalid,
        description: 'الاسم يحمل محارف تحكم خفية.',
        suggestedAction: 'أعد كتابة الاسم بلا لصق من مصدر يحمل علامات '
            'غير مرئية.',
      ));
    }

    final kindRaw = f[2].trim();
    final kind = partyKindImportValues[kindRaw] ??
        partyKindImportValues[kindRaw.toLowerCase()];
    if (kind == null) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 3,
        value: f[2],
        dqCode: dqImportRowInvalid,
        description: 'النوع إلزامي بقيمة معروفة: عميل أو مورد.',
        suggestedAction: 'اكتب «عميل» أو «مورد» حرفاً كما بالقالب.',
      ));
    } else if (kind == 'both') {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 3,
        value: f[2],
        dqCode: dqImportRowInvalid,
        description: 'رصيد أول المدة جهة واحدة — «عميل ومورد معاً» لا '
            'يُستورد رصيداً افتتاحياً.',
        suggestedAction: 'قسّمه سطرين: سطر عميل وسطر مورد، أو اختر '
            'جهة واحدة.',
      ));
    }

    final balanceRaw = f[3].trim();
    final signed = parseHumanSignedDecimal(balanceRaw);
    if (signed == null) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 4,
        value: f[3],
        dqCode: dqImportRowInvalid,
        description: 'الرصيد عدد بشري سليم مع إشارة سالبة اختيارية — '
            'بلا فواصل آلاف ولا محارف غير رقمية.',
        suggestedAction: 'اكتب الرصيد رقماً (مثال: 150000 أو -2500.50).',
      ));
    } else if (openingDecimalPartsAreZero(signed.parts)) {
      // IC-14 (ن-87 — م8-3): الصفر بكل صوره («0» و«0.00» و«-0.00»)
      // رصيدٌ لا يُستورد — الفحص القديم نظر إلى فراغ خانات الكسر
      // وحده فتسرب «0.00».
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 4,
        value: f[3],
        dqCode: dqImportRowInvalid,
        description: 'الرصيد صفر — لا أثر محاسبي له فلا يُستورد.',
        suggestedAction: 'احذف صف الرصيد الصفري من الملف.',
      ));
    }

    final currencyRaw = f[4].trim();
    final currencyCode =
        currencyRaw.isEmpty ? baseCurrencyCode
            : normalizeCurrencyCode(currencyRaw);
    if (currencyRaw.isNotEmpty &&
        !RegExp(r'^[A-Z]{3}$').hasMatch(currencyCode)) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 5,
        value: f[4],
        dqCode: dqImportRowInvalid,
        description: 'كود العملة ثلاثة أحرف لاتينية A-Z حصراً (ISO 4217).',
        suggestedAction: 'اكتب كود العملة (مثال: SYP أو USD) أو اتركه '
            'فارغاً للأساسية.',
      ));
    }

    final fxRaw = f[5].trim();
    if (currencyCode == baseCurrencyCode) {
      if (fxRaw.isNotEmpty) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 6,
          value: f[5],
          dqCode: dqImportRowInvalid,
          description: 'لا سعر صرف للعملة الأساسية — هي مقياس الكل.',
          suggestedAction: 'اترك عمود السعر فارغاً لأسطر الليرة أو صحّح '
              'عملة الصف.',
        ));
      }
    } else {
      if (fxRaw.isEmpty) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 6,
          value: f[5],
          dqCode: dqImportRowInvalid,
          description: 'سعر الصرف إلزامي لغير العملة الأساسية — رصيد '
              'بعملة بلا لقطة سعر لا يُحوَّل تخميناً.',
          suggestedAction: 'اكتب سعر صرف العملة إلى الأساسية (مثال: '
              '15000) — لقطة تُخزَّن لحظة الاعتماد.',
        ));
      } else if (_parseFxRateScaled(fxRaw) == null) {
        rowOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 6,
          value: f[5],
          dqCode: dqImportRowInvalid,
          description: 'سعر الصرف عدد بشري سليم حتى 6 خانات كسر وحتى 9 '
              'خانات صحيح — موجب حصراً.',
          suggestedAction: 'صحّح السعر (مثال: 15000 أو 0.85).',
        ));
      }
    }

    if (rowOk) {
      rows.add(PartyBalanceRowRaw(
        row: rec.line,
        code: code,
        name: name,
        kindStorage: kind!,
        balanceRaw: balanceRaw,
        currencyCode: currencyCode,
        fxRateRaw: fxRaw.isEmpty ? null : fxRaw,
      ));
    }
  }

  return PartyBalancesFileParse(
    rows: rows,
    errors: errors,
    semicolonUsed: raw.semicolonUsed,
    overSoftLimit: raw.records.length > importSoftRowLimit,
    totalDataRows: raw.records.length,
  );
}

/// سطر ذمم مفتتاح بالخطة — القيم النهائية جاهزة للمعاملة الواحدة.
/// [debit] اتجاه السطر على حساب السيطرة: العميل الموجب مدين (112) —
/// وسالبه دائن، والمورد الموجب دائن (211) — وسالبه مدين (§25.4).
/// [partyId] null للطرف المزمع إنشاؤه آلياً فيربطه التنفيذ بعد إدراجه.
class OpeningPartyLine {
  final int row;
  final int? partyId;
  final String code;
  final String name;
  final String kindStorage;
  final int currencyId;

  /// كود عملة السطر — لتجميع «فحص توازن الدفعة» بعملة المستند (د-6).
  final String currencyCode;
  final int docMinor;
  final bool debit;
  final int fxRate;
  final int baseMinor;

  const OpeningPartyLine({
    required this.row,
    this.partyId,
    required this.code,
    required this.name,
    required this.kindStorage,
    required this.currencyId,
    required this.currencyCode,
    required this.docMinor,
    required this.debit,
    required this.fxRate,
    required this.baseMinor,
  });
}

/// خطة استيراد أرصدة الذمم — الوحدة 4 كاملة.
class PartyBalancesImportPlan {
  final List<PartyImportCreate> partyCreates;
  final List<OpeningPartyLine> lines;
  final List<ImportError> errors;
  final List<ImportDifference> differences;

  /// تحذيرات مراجعة المعاينة (لا تمنع): انحراف السعر عن آخر مسجل،
  /// والأرصدة المعكوسة الاتجاه (سالب العميل / موجب معكوس المورد).
  final List<String> warnings;
  final String openingDateText;
  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const PartyBalancesImportPlan({
    required this.partyCreates,
    required this.lines,
    required this.errors,
    required this.differences,
    required this.warnings,
    required this.openingDateText,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  bool get isApprovable => errors.isEmpty;

  int get debitBaseMinor => lines
      .where((l) => l.debit)
      .fold(0, (sum, l) => sum + l.baseMinor);
  int get creditBaseMinor => lines
      .where((l) => !l.debit)
      .fold(0, (sum, l) => sum + l.baseMinor);

  /// مقابل 332 الآلي (د-6): الموجب دائن والسالب مدين والصفر بلا سطر.
  int get counterpartBaseMinor => debitBaseMinor - creditBaseMinor;

  /// تجميع الأرصدة بعملة المستند — «فحص توازن الدفعة» عرضاً (د-6).
  Map<String, int> totalsByCurrencyDocMinor() {
    final totals = <String, int>{};
    for (final l in lines) {
      totals[l.currencyCode] = (totals[l.currencyCode] ?? 0) + l.docMinor;
    }
    return totals;
  }
}

/// تخطيط أرصدة الذمم — طبقة الدفعة النقية: التكرار الداخلي، مرجع
/// العملة والسعر، التحويل، إرفاق الطرف القائم أو إنشاؤه، وفحص
/// التاريخ الافتتاحي (د-6). [existingKindByNumberKey] أنواع الأطراف
/// القائمة بمفتاح رقمها — لفرق عرض إساءة مطابقة النوع (لا تحديث ولا
/// رفض). [latestRateByCurrency] آخر سعر مسجل مكبَّراً — لتحذير الانحراف.
/// ن-41 (س324 — كلود 25/IC-4): الكود الواحد بصفَّي عميل ومورد طرفٌ
/// واحد «عميل ومورد معاً» برصيدين — لا طرفين بكودين مختلفين.
PartyBalancesImportPlan planPartyBalancesImport(
  PartyBalancesFileParse parse, {
  required Map<String, ImportCurrencyRef> currencies,
  required PartyUniquenessIndex existing,
  required OpeningImportDateContext dateContext,
  Map<String, String> existingKindByNumberKey = const {},
  Map<String, int> latestRateByCurrency = const {},
}) {
  final errors = List<ImportError>.of(parse.errors);
  errors.addAll(validateOpeningDateForImport(dateContext));
  final partyCreates = <PartyImportCreate>[];
  final lines = <OpeningPartyLine>[];
  final differences = <ImportDifference>[];
  final warnings = <String>[];

  // التكرار الداخلي — فادح رفض كلي: بالكود (D-063) وبالاسم للمنشآت
  // (D-065) — **إلا طرفاً واحداً بوجهين (ن-41 — س324 — كلود 25/IC-4)**:
  // الكود الواحد بصفَّي عميل ومورد مشروع — طرفٌ واحد «عميل ومورد
  // معاً» برصيدين على جهتيه، والاسم الواحد للكود الواحد عينه لا
  // مكررَ طرفٍ آخر — والصف الثالث للكود ذاته بنوعه ذاته هو
  // التكرار الفادح الذي بقي.
  final seenCodes = <String, int>{};
  final seenCodeKinds = <String, Set<String>>{};
  final codesToCreate = <String>{};
  final seenNames = <String, int>{};
  final nameToCodeKey = <String, String>{};
  for (final row in parse.rows) {
    final codeKey = partyNumberKey(row.code);
    final kinds = seenCodeKinds.putIfAbsent(codeKey, () => <String>{});
    final kind = row.kindStorage;
    if (kinds.contains(kind)) {
      errors.add(ImportError(
        row: row.row,
        column: 1,
        value: row.code,
        dqCode: dqImportInternalDuplicate,
        description: 'الكود مكرر داخل الملف نفسه بنوعه نفسه (صف '
            '${seenCodes[codeKey]}) — التكرار الداخلي خطأ فادح.',
        suggestedAction: 'وحّد صفَّي الكود أو احذف الزائد ثم أعد '
            'الاستيراد.',
      ));
    } else {
      kinds.add(kind);
    }
    seenCodes.putIfAbsent(codeKey, () => row.row);
    if (seenNames.containsKey(row.name) &&
        nameToCodeKey[row.name] != codeKey) {
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportInternalDuplicate,
        description: 'الاسم مكرر داخل الملف نفسه (صف ${seenNames[row.name]}) '
            '— منع تكرار الاسم الحرفي D-065.',
        suggestedAction: 'وحّد صفَّي الاسم أو ميّزهما ثم أعد الاستيراد.',
      ));
    } else {
      seenNames.putIfAbsent(row.name, () => row.row);
      nameToCodeKey.putIfAbsent(row.name, () => codeKey);
    }
  }

  for (final row in parse.rows) {
    final currency =
        currencies[normalizeCurrencyCode(row.currencyCode)];
    if (currency == null) {
      errors.add(ImportError(
        row: row.row,
        column: 5,
        value: row.currencyCode,
        dqCode: dqImportReferenceMissing,
        description: 'العملة ${row.currencyCode} غير معرفة بالتطبيق.',
        suggestedAction: 'أضف العملة من شاشة العملات أولاً أو صحّح '
            'الكود (الفراغ يعني الأساسية SYP).',
      ));
      continue;
    }

    // السعر: الأساسية (SYP — عرف التوحيد المقلم D-017) هويته المعيارية
    // 10^6/1، وغيرها لقطة الملف الإلزامية.
    final int fxRate;
    if (currency.code == baseCurrencyCode) {
      fxRate = importFxRateScale;
    } else {
      final parsed = _parseFxRateScaled(row.fxRateRaw ?? '');
      if (parsed == null) {
        // عُرض خطأه بالتحليل — لا تكرار هنا برسالة ثانية.
        continue;
      }
      fxRate = parsed;
      final latest = latestRateByCurrency[normalizeCurrencyCode(
          row.currencyCode)];
      if (latest != null &&
          (fxRate - latest).abs() * importFxRateDeviationTenth > latest) {
        warnings.add(
            'صف ${row.row} — سعر ${row.currencyCode} بالملف '
            '(${displayRateToBase(fxRate)}) يباعد آخر سعر مسجل '
            '(${displayRateToBase(latest)}) بأكثر من عُشر قيمته.');
      }
    }

    // الرصيد بدقة عملته ثم التحويل التام للأساسية (لا تقريب صامت).
    final signed = parseHumanSignedDecimal(row.balanceRaw)!;
    final docMinor =
        decimalPartsToMinor(signed.parts, currency.minorUnits);
    if (docMinor == null) {
      errors.add(ImportError(
        row: row.row,
        column: 4,
        value: row.balanceRaw,
        dqCode: dqImportRowInvalid,
        description: 'خانات الكسر تفوق دقة العملة ${currency.code} '
            '(${currency.minorUnits} خانات) — لا تقريب صامت.',
        suggestedAction: 'صحّح الرصيد بدقة العملة.',
      ));
      continue;
    }
    final baseMinor = convertDocMinorToBaseOpening(docMinor, fxRate);
    if (baseMinor == null) {
      errors.add(ImportError(
        row: row.row,
        column: 4,
        value: row.balanceRaw,
        dqCode: dqImportRowInvalid,
        description: 'الرصيد بسعره يبلغ حد الأعداد — رفض صريح لا التفاف '
            '(ن-49: التقريب نصف بعيداً عن الصفر عين الفواتير وما يبقى '
            'فوق السقف يُرفض).',
        suggestedAction: 'عدّل الرصيد أو السعر لقيمة أصغر.',
      ));
      continue;
    }

    final debit = (row.kindStorage == 'customer') != signed.negative;
    if (signed.negative) {
      final reversedLabel = row.kindStorage == 'customer'
          ? 'عميل برصيد دائن'
          : 'مورد برصيد مدين';
      warnings.add('صف ${row.row} — رصيد ${row.code} بسالب: '
          '$reversedLabel (مقلوب الاتجاه الطبيعي — مشروع ويثبت '
          'للمراجعة).');
    }

    // الطرف: القائم يُرفق به والغائب يُنشأ آلياً (§25.2).
    final holder = existing.byNumberKey(row.code);
    if (holder != null) {
      final existingKind =
          existingKindByNumberKey[holder.numberKey];
      if (existingKind != null &&
          existingKind != row.kindStorage &&
          existingKind != 'both') {
        differences.add(ImportDifference(
          row: row.row,
          columnKey: 'kind',
          columnLabel: 'النوع',
          oldValue: existingKind == 'customer' ? 'عميل' : 'مورد',
          newValue: row.kindStorage == 'customer' ? 'عميل' : 'مورد',
          updated: false,
          note: 'نوع الطرف القائم لا يتغير بالاستيراد (د-2) — الرصيد '
              'يقيد على جهة الملف.',
        ));
      }
      lines.add(OpeningPartyLine(
        row: row.row,
        partyId: holder.id,
        code: row.code,
        name: row.name,
        kindStorage: row.kindStorage,
        currencyId: currency.id,
        currencyCode: currency.code,
        docMinor: docMinor,
        debit: debit,
        fxRate: fxRate,
        baseMinor: baseMinor,
      ));
      continue;
    }

    final nameHolder = existing.byLiteralName(row.name);
    if (nameHolder != null) {
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportConflictExisting,
        description: 'الاسم مستخدم للطرف: ${nameHolder.displayLabel} '
            '— منع تكرار الاسم الحرفي (D-065).',
        suggestedAction: 'غيّر الاسم أو استخدم كود الطرف القائم نفسه '
            'لتربط رصيده به.',
      ));
      continue;
    }

    // ن-41 (س324): إنشاء واحد للكود الواحد — وبوجهين صار «عميلاً
    // ومورداً معاً» (الصف الثاني بذاك الكود يُرفق به لا يكرره).
    if (codesToCreate.add(partyNumberKey(row.code))) {
      partyCreates.add(PartyImportCreate(
        row: row.row,
        number: row.code,
        name: row.name,
        kindStorage: seenCodeKinds[partyNumberKey(row.code)]!.length > 1
            ? 'both'
            : row.kindStorage,
        currencyId: currency.id,
        creditLimitBaseMinor: null,
      ));
    }
    lines.add(OpeningPartyLine(
      row: row.row,
      partyId: null,
      code: row.code,
      name: row.name,
      kindStorage: row.kindStorage,
      currencyId: currency.id,
      currencyCode: currency.code,
      docMinor: docMinor,
      debit: debit,
      fxRate: fxRate,
      baseMinor: baseMinor,
    ));
  }

  return PartyBalancesImportPlan(
    partyCreates: partyCreates,
    lines: lines,
    errors: errors,
    differences: differences,
    warnings: warnings,
    openingDateText: dateContext.openingDateText,
    semicolonUsed: parse.semicolonUsed,
    overSoftLimit: parse.overSoftLimit,
    totalDataRows: parse.totalDataRows,
  );
}

// ── الوحدة 5: الأرصدة الكاملة لأول المدة (§25.2 — تسعة أعمدة) ──
// القسم (ذمم/مخزون/نقد) يحدد معاني الأعمدة بلا تخمين: الكمية والوحدة
// للمخزون حصراً، والنوع للذمم حصراً، والكود بقسم النقد عملةُ الصندوق.
