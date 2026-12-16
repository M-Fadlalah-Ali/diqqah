part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// الدفعة الثالثة (س142 — §25.11 التشطيب): الوحدة 3 — كميات المخزون
// الافتتاحية. الوحدة الباقية من الخمس المعتمدة (§25.2) — لم تُسمَّ
// بدفعة بعينها في تفصيل الدفعات فالتشطيب يكمل الوحدات الخمس بعقدها:
// إذن إدخال مخزون قياسي (F-209 — 113 مديناً ومقابله 43 الافتراضي
// القابل للتغيير من المفعّل — لا 332 الافتتاحي)، بقيم الملف الصريحة
// تخطي تقييم D-186 (رصيد أول المدة ماضٍ لا زيادة جرد — روح س141)،
// وبلا أطراف ولا نقد (ذولاك للوحدتين 4 و5 حصراً).
// ═══════════════════════════════════════════════════════════════

/// صف كميات مخزون افتتاحية خام بعد فحص الصيغة — سبعة أعمدة: صنف
/// وكمية وقيمة ووحدة (§25.2 الوحدة 3) وعمود العملة دائم بعقد §25.4
/// وفراغه الأساسية.
class OpeningQtyRowRaw {
  final int row;
  final String code;
  final String name;
  final String qtyRaw;
  final String valueRaw;
  final String unit;
  final String currencyCode;

  /// سعر الصرف الخام — إلزامي لغير الأساسية ومرفوض لفراغه.
  final String? fxRateRaw;

  const OpeningQtyRowRaw({
    required this.row,
    required this.code,
    required this.name,
    required this.qtyRaw,
    required this.valueRaw,
    required this.unit,
    required this.currencyCode,
    this.fxRateRaw,
  });
}

/// نتيجة تحليل ملف كميات المخزون الافتتاحية.
class OpeningQtyFileParse {
  final List<OpeningQtyRowRaw> rows;
  final List<ImportError> errors;
  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const OpeningQtyFileParse({
    required this.rows,
    required this.errors,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  bool get isRejected => errors.isNotEmpty;
}

/// تحليل ملف كميات المخزون الافتتاحية — طبقتا الملف والصف بمعايير
/// قسم المخزون بالوحدة 5 نفسها (بلا تخمين — §25.4).
OpeningQtyFileParse parseOpeningQtyFile(List<int> bytes) {
  final raw = _parseRawFile(bytes, ImportTemplateId.openingQty);
  final rows = <OpeningQtyRowRaw>[];
  final errors = List<ImportError>.of(raw.errors);

  for (final rec in raw.records) {
    final f = rec.fields;
    var rowOk = true;

    // الأعمدة: الكود (1) والاسم (2) والكمية (3) والقيمة (4) والوحدة (5)
    // والعملة (6) والسعر (7).
    final code = sanitizeFreeName(f[0]);
    if (code.isEmpty || !isValidItemSku(code)) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 1,
        value: f[0],
        dqCode: dqImportRowInvalid,
        description: 'كود الصنف إلزامي (SKU).',
        suggestedAction: 'املأ كود الصنف كما بوحدة الأصناف.',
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
        description: 'الاسم إلزامي (يُستخدم إنشاءً آلياً للصنف الغائب).',
        suggestedAction: 'املأ اسم الصنف أو استورده أولاً بوحدة الأصناف.',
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

    final qtyRaw = f[2].trim();
    final qtyParts = parseHumanDecimal(qtyRaw);
    if (qtyParts == null || qtyParts.fracDigits > 0 ||
        qtyParts.intPart == '0') {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 3,
        value: f[2],
        dqCode: dqImportRowInvalid,
        description: 'الكمية عدد صحيح موجب بالوحدة الأساسية — لا كسور '
            'بأرصدة المخزون الافتتاحية.',
        suggestedAction: 'اكتب الكمية عدداً صحيحاً (مثال: 120).',
      ));
    }

    final valueRaw = f[3].trim();
    final valueParts = parseHumanDecimal(valueRaw);
    if (valueParts == null || valueParts.intPart == '0') {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 4,
        value: f[3],
        dqCode: dqImportRowInvalid,
        description: 'قيمة المخزون الافتتاحي موجبة غير صفرية — قيمة '
            'تاريخية من ملفك لا تقييم محرك.',
        suggestedAction: 'اكتب قيمة الصف رقماً موجباً بعملة الصف.',
      ));
    }

    final unit = sanitizeFreeName(f[4]);
    if (unit.isEmpty) {
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 5,
        value: f[4],
        dqCode: dqImportRowInvalid,
        description: 'الوحدة إلزامية (أساسية تنشأ آلياً إن غابت '
            'بالتطبيق).',
        suggestedAction: 'املأ وحدة الصنف (مثال: قطعة).',
      ));
    } else if (isImportPlaceholderUnitName(unit)) {
      // IC-12 (ن-87 — م8-3): «-1» بقايا تصدير لا اسم وحدة.
      rowOk = false;
      errors.add(ImportError(
        row: rec.line,
        column: 5,
        value: f[4],
        dqCode: dqImportRowInvalid,
        description: '«-1» رمز تصدير لا اسم وحدة — لا تُنشأ وحدة به.',
        suggestedAction: 'اكتب وحدة الصنف الحقيقية (مثال: قطعة).',
      ));
    }

    final currencyCode = _openingCurrencyAndRateCheck(
      f: f,
      row: rec.line,
      errors: errors,
      currencyColumn: 5,
      fxColumn: 6,
    );
    final fxRaw = f[6].trim();

    if (rowOk) {
      rows.add(OpeningQtyRowRaw(
        row: rec.line,
        code: code,
        name: name,
        qtyRaw: qtyRaw,
        valueRaw: valueRaw,
        unit: unit,
        currencyCode: currencyCode,
        fxRateRaw: fxRaw.isEmpty ? null : fxRaw,
      ));
    }
  }

  return OpeningQtyFileParse(
    rows: rows,
    errors: errors,
    semicolonUsed: raw.semicolonUsed,
    overSoftLimit: raw.records.length > importSoftRowLimit,
    totalDataRows: raw.records.length,
  );
}

/// خطة استيراد كميات المخزون الافتتاحية — الوحدة 3 كاملة: إذن إدخال
/// واحد بقيم الملف الصريحة ومقابله 43 الافتراضي (F-209 — لا 332
/// الافتتاحي: هذا إذنُ مخزونٍ قياسي لا قيدُ افتتاحِ ذمم ونقد).
class OpeningQtyImportPlan {
  final List<ItemImportCreate> itemCreates;
  final List<String> unitCreates;
  final List<OpeningInventoryLine> inventoryLines;
  final List<ImportError> errors;
  final List<ImportDifference> differences;

  /// تحذيرات مراجعة المعاينة (لا تمنع): انحراف السعر عن آخر مسجل.
  final List<String> warnings;
  final String openingDateText;
  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const OpeningQtyImportPlan({
    required this.itemCreates,
    required this.unitCreates,
    required this.inventoryLines,
    required this.errors,
    required this.differences,
    required this.warnings,
    required this.openingDateText,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  bool get isApprovable => errors.isEmpty;

  int get receiptValueBaseMinor =>
      inventoryLines.fold(0, (sum, l) => sum + l.valueBaseMinor);
}

/// تخطيط كميات المخزون الافتتاحية — طبقة الدفعة النقية بمعايير قسم
/// المخزون بالوحدة 5 نفسها مع الوحدات والأصناف بنمط نواة الأصناف
/// (الإنشاء الآلي مرة واحدة).
OpeningQtyImportPlan planOpeningQtyImport(
  OpeningQtyFileParse parse, {
  required Map<String, ImportCurrencyRef> currencies,
  required ItemUniquenessIndex existingItems,
  required Map<int, ExistingItemImportRef> existingItemDetails,
  required UnitUniquenessIndex units,
  required OpeningImportDateContext dateContext,
  Map<String, int> latestRateByCurrency = const {},
}) {
  final errors = List<ImportError>.of(parse.errors);
  errors.addAll(validateOpeningDateForImport(dateContext));
  final itemCreates = <ItemImportCreate>[];
  final unitCreates = <String>[];
  final inventoryLines = <OpeningInventoryLine>[];
  final differences = <ImportDifference>[];
  final warnings = <String>[];

  // التكرار الداخلي — فادح رفض كلي: الصنف بكوده وبالاسم الحرفي
  // (D-074).
  final seenSkus = <String, int>{};
  final seenItemNames = <String, int>{};
  for (final row in parse.rows) {
    if (seenSkus.containsKey(row.code)) {
      errors.add(ImportError(
        row: row.row,
        column: 1,
        value: row.code,
        dqCode: dqImportInternalDuplicate,
        description: 'كود الصنف مكرر داخل الملف (صف ${seenSkus[row.code]}) '
            '— التكرار الداخلي خطأ فادح.',
        suggestedAction: 'وحّد صفَّي الكود أو احذف الزائد ثم أعد '
            'الاستيراد.',
      ));
    } else {
      seenSkus[row.code] = row.row;
    }
    if (seenItemNames.containsKey(row.name)) {
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportInternalDuplicate,
        description: 'الاسم مكرر داخل الملف (صف '
            '${seenItemNames[row.name]}) — منع تكرار الاسم الحرفي '
            'D-074.',
        suggestedAction: 'وحّد صفَّي الاسم أو ميّزهما ثم أعد الاستيراد.',
      ));
    } else {
      seenItemNames[row.name] = row.row;
    }
  }

  // خطة الوحدات: الموجود بالاسم يُعاد بمعرّفه والغائب يُنشأ مرة واحدة
  // — والبحث بالاسم مطبَّع (س2/م8-1): «قطعة» و«قطعه» وحدة قائمة واحدة.
  final unitIdByName = <String, int>{};
  final unitNamesSeen = <String>{};
  for (final row in parse.rows) {
    final unitName = row.unit.trim();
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

  for (final row in parse.rows) {
    // العملة والسعر: الأساسية هويته المعيارية 10^6/1، وغيرها لقطة
    // الملف الإلزامية بتحذير انحرافها عن آخر مسجل (§25.4).
    final currency = currencies[normalizeCurrencyCode(row.currencyCode)];
    if (currency == null) {
      errors.add(ImportError(
        row: row.row,
        column: 6,
        value: row.currencyCode,
        dqCode: dqImportReferenceMissing,
        description: 'العملة ${row.currencyCode} غير معرفة بالتطبيق.',
        suggestedAction: 'أضف العملة من شاشة العملات أولاً أو صحّح '
            'الكود (الفراغ يعني الأساسية SYP).',
      ));
      continue;
    }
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
      final latest =
          latestRateByCurrency[normalizeCurrencyCode(row.currencyCode)];
      if (latest != null &&
          (fxRate - latest).abs() * importFxRateDeviationTenth > latest) {
        warnings.add('صف ${row.row} — سعر ${row.currencyCode} بالملف '
            '(${displayRateToBase(fxRate)}) يباعد آخر سعر مسجل '
            '(${displayRateToBase(latest)}) بأكثر من عُشر قيمته.');
      }
    }

    // القيمة بدقة عملتها ثم التحويل التام للأساسية (لا تقريب صامت).
    final valueParts = parseHumanDecimal(row.valueRaw)!;
    final docMinor = decimalPartsToMinor(valueParts, currency.minorUnits);
    if (docMinor == null) {
      errors.add(ImportError(
        row: row.row,
        column: 4,
        value: row.valueRaw,
        dqCode: dqImportRowInvalid,
        description: 'خانات الكسر تفوق دقة العملة ${currency.code} '
            '(${currency.minorUnits} خانات) — لا تقريب صامت.',
        suggestedAction: 'صحّح القيمة بدقة العملة.',
      ));
      continue;
    }
    final baseMinor = convertDocMinorToBaseOpening(docMinor, fxRate);
    if (baseMinor == null) {
      errors.add(ImportError(
        row: row.row,
        column: 4,
        value: row.valueRaw,
        dqCode: dqImportRowInvalid,
        description: 'القيمة بسعرها تبلغ حد الأعداد — رفض صريح لا التفاف '
            '(ن-49: التقريب نصف بعيداً عن الصفر عين الفواتير وما يبقى '
            'فوق السقف يُرفض).',
        suggestedAction: 'عدّل القيمة أو السعر لقيمة أصغر.',
      ));
      continue;
    }
    final qtyBase =
        int.parse('${parseHumanDecimal(row.qtyRaw)!.intPart}');

    // الصنف: القائم يُرفق به والغائب يُنشأ آلياً (§25.2).
    final holder = existingItems.bySkuKey(row.code);
    if (holder != null) {
      final details = existingItemDetails[holder.id];
      // IC-7 (ن-87 — م8-3): كمية بوحدة غير أساس الصنف بلا تحويل فساد
      // مخزون صامت (كرتونة تُقيَّد قطعاً) — لا تحويل بوحدات الاستيراد
      // فالكمية بوحدة الصنف القائمة حصراً، والمطابقة بالمفتاح
      // المطبَّع (IC-12) فـ«قطعه» هي «قطعة» القائمة نفسها.
      if (details != null &&
          normalizedUniquenessKey(details.unitName) !=
              normalizedUniquenessKey(row.unit)) {
        errors.add(ImportError(
          row: row.row,
          column: 5,
          value: row.unit,
          dqCode: dqImportRowInvalid,
          description: 'كمية الصف بوحدة «${row.unit}» غير وحدة الصنف '
              '«${holder.name}» القائمة (${details.unitName}) — '
              'الاستيراد لا يحوّل الوحدات (بلا تخمين).',
          suggestedAction: 'اكتب الكمية بوحدة الصنف القائمة نفسها أو '
              'استورد الصف بصنف جديد.',
        ));
        continue;
      }
      inventoryLines.add(OpeningInventoryLine(
        row: row.row,
        itemId: holder.id,
        sku: row.code,
        name: row.name,
        unitName: row.unit,
        qtyBase: qtyBase,
        valueBaseMinor: baseMinor,
        currencyId: currency.id,
        fxRate: fxRate,
      ));
      continue;
    }
    final nameHolder = existingItems.byNormalizedName(row.name);
    if (nameHolder != null) {
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportConflictExisting,
        description: 'الاسم مستخدم للصنف: ${nameHolder.displayLabel} '
            '— منع التكرار بعد توحيد الكتابة (س2/م8-1).',
        suggestedAction: 'غيّر الاسم أو استخدم كود الصنف القائم نفسه '
            'لتربط كميته به.',
      ));
      continue;
    }
    itemCreates.add(ItemImportCreate(
      row: row.row,
      sku: row.code,
      name: row.name,
      unitName: row.unit,
      baseUnitId: unitIdByName[normalizedUniquenessKey(row.unit)] ?? -1,
      priceCurrencyId: currency.id,
      purchasePriceMinor: 0,
      salePriceMinor: 0,
    ));
    inventoryLines.add(OpeningInventoryLine(
      row: row.row,
      itemId: null,
      sku: row.code,
      name: row.name,
      unitName: row.unit,
      qtyBase: qtyBase,
      valueBaseMinor: baseMinor,
      currencyId: currency.id,
      fxRate: fxRate,
    ));
  }

  return OpeningQtyImportPlan(
    itemCreates: itemCreates,
    unitCreates: unitCreates,
    inventoryLines: inventoryLines,
    errors: errors,
    differences: differences,
    warnings: warnings,
    openingDateText: dateContext.openingDateText,
    semicolonUsed: parse.semicolonUsed,
    overSoftLimit: parse.overSoftLimit,
    totalDataRows: parse.totalDataRows,
  );
}
