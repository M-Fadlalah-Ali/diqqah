part of 'import_core.dart';

/// سطر مخزون مفتتاح بالخطة — قيمة تاريخية صريحة من الملف (لا تقييم
/// D-186 — رصيد أول المدة ماضٍ لا زيادة جرد).
class OpeningInventoryLine {
  final int row;

  /// null للصنف المزمع إنشاؤه آلياً.
  final int? itemId;
  final String sku;
  final String name;
  final String unitName;
  final int qtyBase;
  final int valueBaseMinor;

  /// س142 (الوحدة 3): عملة القيمة ولقطة سعرها للتحويل — توثَّق لقطة
  /// الاعتماد بسجل الأسعار (§25.4/07 §1.7). الوحدة 5 لا تحملها بأسطر
  /// المخزون (تحويلها تخطيطي) فافتراضاها الأساسية بهويته المعيارية.
  final int currencyId;
  final int fxRate;

  const OpeningInventoryLine({
    required this.row,
    this.itemId,
    required this.sku,
    required this.name,
    required this.unitName,
    required this.qtyBase,
    required this.valueBaseMinor,
    this.currencyId = 1,
    this.fxRate = importFxRateScale,
  });
}

/// سطر نقد مفتتاح بالخطة — عملة واحدة سطر واحد (الصندوق عملة واحدة).
class OpeningCashLine {
  final int row;
  final int currencyId;
  final String currencyCode;
  final int docMinor;
  final int fxRate;
  final int baseMinor;

  const OpeningCashLine({
    required this.row,
    required this.currencyId,
    required this.currencyCode,
    required this.docMinor,
    required this.fxRate,
    required this.baseMinor,
  });
}

/// خطة استيراد الأرصدة الكاملة — الوحدة 5 كاملة: إذن إدخال واحد
/// للكميات بقيمها (مقابله 332 — د-1) وقيد واحد للذمم والنقد بمقابل
/// 332، وبمجموعهما يمسك الميزان (07 §1.1).
class OpeningFullImportPlan {
  final List<PartyImportCreate> partyCreates;
  final List<ItemImportCreate> itemCreates;
  final List<String> unitCreates;
  final List<OpeningPartyLine> partyLines;
  final List<OpeningInventoryLine> inventoryLines;
  final List<OpeningCashLine> cashLines;
  final List<ImportError> errors;
  final List<ImportDifference> differences;
  final List<String> warnings;
  final String openingDateText;
  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const OpeningFullImportPlan({
    required this.partyCreates,
    required this.itemCreates,
    required this.unitCreates,
    required this.partyLines,
    required this.inventoryLines,
    required this.cashLines,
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

  int get partyDebitBaseMinor => partyLines
      .where((l) => l.debit)
      .fold(0, (sum, l) => sum + l.baseMinor);
  int get partyCreditBaseMinor => partyLines
      .where((l) => !l.debit)
      .fold(0, (sum, l) => sum + l.baseMinor);
  int get cashBaseMinor =>
      cashLines.fold(0, (sum, l) => sum + l.baseMinor);

  /// مقابل 332 بقيد الذمم والنقد — الموجب دائن والسالب مدين.
  int get counterpartBaseMinor =>
      partyDebitBaseMinor + cashBaseMinor - partyCreditBaseMinor;
}

/// تخطيط الأرصدة الكاملة — طبقة الدفعة النقية بمعايير الوحدة 4 نفسها
/// مع الوحدات والأصناف بنمط نواة الأصناف (الإنشاء الآلي مرة واحدة).
OpeningFullImportPlan planOpeningFullImport(
  OpeningFullFileParse parse, {
  required Map<String, ImportCurrencyRef> currencies,
  required PartyUniquenessIndex existingParties,
  required Map<String, String> existingPartyKindByNumberKey,
  required ItemUniquenessIndex existingItems,
  required Map<int, ExistingItemImportRef> existingItemDetails,
  required UnitUniquenessIndex units,
  required OpeningImportDateContext dateContext,
  Map<String, int> latestRateByCurrency = const {},
}) {
  final errors = List<ImportError>.of(parse.errors);
  errors.addAll(validateOpeningDateForImport(dateContext));
  final partyCreates = <PartyImportCreate>[];
  final itemCreates = <ItemImportCreate>[];
  final unitCreates = <String>[];
  final partyLines = <OpeningPartyLine>[];
  final inventoryLines = <OpeningInventoryLine>[];
  final cashLines = <OpeningCashLine>[];
  final differences = <ImportDifference>[];
  final warnings = <String>[];

  // التكرار الداخلي — فادح رفض كلي: طرف بكوده، صنف بكوده، نقد بعملته،
  // والاسم الحرفي لمنشآت الذمم والأصناف (D-065/D-074) — **إلا طرفاً
  // واحداً بوجهين (ن-41 — س324 — كلود 25/IC-4)**: الكود الواحد بصفَّي
  // عميل ومورد مشروع — طرفٌ واحد «عميل ومورد معاً» برصيدين، والاسم
  // الواحد للكود الواحد عينه — والنوع نفسه مرتين هو الفادح الباقي.
  final seenPartyCodes = <String, int>{};
  final seenPartyCodeKinds = <String, Set<String>>{};
  final partyCodesToCreate = <String>{};
  final seenPartyNames = <String, int>{};
  final partyNameToCodeKey = <String, String>{};
  final seenSkus = <String, int>{};
  final seenItemNames = <String, int>{};
  final seenCashCurrencies = <String, int>{};
  for (final row in parse.rows) {
    switch (row.section) {
      case 'parties':
        final codeKey = partyNumberKey(row.code);
        final kind = row.kindStorage ?? '';
        final kinds =
            seenPartyCodeKinds.putIfAbsent(codeKey, () => <String>{});
        if (kinds.contains(kind)) {
          errors.add(ImportError(
            row: row.row,
            column: 2,
            value: row.code,
            dqCode: dqImportInternalDuplicate,
            description: 'كود الطرف مكرر داخل الملف بنوعه نفسه (صف '
                '${seenPartyCodes[codeKey]}) — التكرار الداخلي خطأ فادح.',
            suggestedAction: 'وحّد صفَّي الكود أو احذف الزائد.',
          ));
        } else {
          kinds.add(kind);
        }
        seenPartyCodes.putIfAbsent(codeKey, () => row.row);
        if (seenPartyNames.containsKey(row.name) &&
            partyNameToCodeKey[row.name] != codeKey) {
          errors.add(ImportError(
            row: row.row,
            column: 3,
            value: row.name,
            dqCode: dqImportInternalDuplicate,
            description: 'الاسم مكرر داخل الملف (صف ${seenPartyNames[row.name]}) '
                '— منع تكرار الاسم الحرفي D-065.',
            suggestedAction: 'وحّد صفَّي الاسم أو ميّزهما.',
          ));
        } else {
          seenPartyNames.putIfAbsent(row.name, () => row.row);
          partyNameToCodeKey.putIfAbsent(row.name, () => codeKey);
        }
      case 'inventory':
        if (seenSkus.containsKey(row.code)) {
          errors.add(ImportError(
            row: row.row,
            column: 2,
            value: row.code,
            dqCode: dqImportInternalDuplicate,
            description: 'كود الصنف مكرر داخل الملف (صف ${seenSkus[row.code]}) '
                '— التكرار الداخلي خطأ فادح.',
            suggestedAction: 'وحّد صفَّي الكود أو احذف الزائد.',
          ));
        } else {
          seenSkus[row.code] = row.row;
        }
        if (seenItemNames.containsKey(row.name)) {
          errors.add(ImportError(
            row: row.row,
            column: 3,
            value: row.name,
            dqCode: dqImportInternalDuplicate,
            description: 'الاسم مكرر داخل الملف (صف ${seenItemNames[row.name]}) '
                '— منع تكرار الاسم الحرفي D-074.',
            suggestedAction: 'وحّد صفَّي الاسم أو ميّزهما.',
          ));
        } else {
          seenItemNames[row.name] = row.row;
        }
      case 'cash':
        if (seenCashCurrencies.containsKey(row.currencyCode)) {
          errors.add(ImportError(
            row: row.row,
            column: 2,
            value: row.code,
            dqCode: dqImportInternalDuplicate,
            description: 'عملة النقد ${row.currencyCode} مكررة (صف '
                '${seenCashCurrencies[row.currencyCode]}) — لكل عملة سطر '
                'واحد وصندوقها واحد.',
            suggestedAction: 'اجمع مبلغ العملة بسطر واحد.',
          ));
        } else {
          seenCashCurrencies[row.currencyCode] = row.row;
        }
    }
  }

  // خطة الوحدات: الموجود بالاسم يُعاد بمعرّفه والغائب يُنشأ مرة واحدة
  // — والبحث بالاسم مطبَّع (س2/م8-1): «قطعة» و«قطعه» وحدة قائمة واحدة.
  final unitIdByName = <String, int>{};
  final unitNamesSeen = <String>{};
  for (final row in parse.rows) {
    if (row.section != 'inventory') continue;
    final unitName = row.unit?.trim() ?? '';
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

  // حل سعر الصرف والعملة المشترك — يعيد null وقد كتب خطأه.
  (ImportCurrencyRef, int)? resolveCurrency(String currencyCode, int row,
      String? fxRateRaw, int fxColumn, String valueLabel) {
    final currency = currencies[normalizeCurrencyCode(currencyCode)];
    if (currency == null) {
      errors.add(ImportError(
        row: row,
        column: 8,
        value: currencyCode,
        dqCode: dqImportReferenceMissing,
        description: 'العملة $currencyCode غير معرفة بالتطبيق.',
        suggestedAction: 'أضف العملة من شاشة العملات أولاً (الفراغ يعني '
            'الأساسية SYP).',
      ));
      return null;
    }
    final int fxRate;
    if (currency.code == baseCurrencyCode) {
      fxRate = importFxRateScale;
    } else {
      final parsed = _parseFxRateScaled(fxRateRaw ?? '');
      if (parsed == null) return null; // عُرض خطأه بالتحليل
      fxRate = parsed;
      final latest =
          latestRateByCurrency[normalizeCurrencyCode(currencyCode)];
      if (latest != null &&
          (fxRate - latest).abs() * importFxRateDeviationTenth > latest) {
        warnings.add('صف $row — سعر $currencyCode بالملف '
            '(${displayRateToBase(fxRate)}) يباعد آخر سعر مسجل '
            '(${displayRateToBase(latest)}) بأكثر من عُشر قيمته.');
      }
    }
    return (currency, fxRate);
  }

  for (final row in parse.rows) {
    if (row.section == 'parties') {
      // IC-8 (ن-87 — م8-3): الصف بلا عملة صريحة قُرئ أساسياً — تحذير
      // معاينة لا رفضاً (عقد «فراغه الأساسية» قائم): يُرى بالمعاينة
      // فلا يمر صمتاً رصيدٌ أجنبي نُسي كوده.
      if (row.currencyWasEmpty) {
        warnings.add('صف ${row.row} — عمود العملة فارغ فقُرئ رصيد الصف '
            'بالأساسية ($baseCurrencyCode): تأكد أنه بالليرة فعلاً لا '
            'بعملة أخرى نُسي كودها.');
      }
      final resolved = resolveCurrency(
          row.currencyCode, row.row, row.fxRateRaw, 9, 'الرصيد');
      if (resolved == null) continue;
      final (currency, fxRate) = resolved;
      final signed = parseHumanSignedDecimal(row.valueRaw)!;
      final docMinor =
          decimalPartsToMinor(signed.parts, currency.minorUnits);
      if (docMinor == null) {
        errors.add(ImportError(
          row: row.row,
          column: 6,
          value: row.valueRaw,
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
          column: 6,
          value: row.valueRaw,
          dqCode: dqImportRowInvalid,
          description: 'الرصيد بسعره يبلغ حد الأعداد — رفض صريح '
              '(ن-49: التقريب نصف بعيداً عن الصفر عين الفواتير).',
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
      final holder = existingParties.byNumberKey(row.code);
      if (holder != null) {
        final existingKind =
            existingPartyKindByNumberKey[holder.numberKey];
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
            note: 'نوع الطرف القائم لا يتغير بالاستيراد (د-2).',
          ));
        }
        partyLines.add(OpeningPartyLine(
          row: row.row,
          partyId: holder.id,
          code: row.code,
          name: row.name,
          kindStorage: row.kindStorage!,
          currencyId: currency.id,
          currencyCode: currency.code,
          docMinor: docMinor,
          debit: debit,
          fxRate: fxRate,
          baseMinor: baseMinor,
        ));
        continue;
      }
      final nameHolder = existingParties.byLiteralName(row.name);
      if (nameHolder != null) {
        errors.add(ImportError(
          row: row.row,
          column: 3,
          value: row.name,
          dqCode: dqImportConflictExisting,
          description: 'الاسم مستخدم للطرف: ${nameHolder.displayLabel} '
              '— منع تكرار الاسم الحرفي (D-065).',
          suggestedAction: 'غيّر الاسم أو استخدم كود الطرف القائم.',
        ));
        continue;
      }
      // ن-41 (س324): إنشاء واحد للكود الواحد — وبوجهين «عميل ومورد
      // معاً» (الصف الثاني بذاك الكود يُرفق به).
      if (partyCodesToCreate.add(partyNumberKey(row.code))) {
        partyCreates.add(PartyImportCreate(
          row: row.row,
          number: row.code,
          name: row.name,
          kindStorage:
              seenPartyCodeKinds[partyNumberKey(row.code)]!.length > 1
                  ? 'both'
                  : row.kindStorage!,
          currencyId: currency.id,
          creditLimitBaseMinor: null,
        ));
      }
      partyLines.add(OpeningPartyLine(
        row: row.row,
        partyId: null,
        code: row.code,
        name: row.name,
        kindStorage: row.kindStorage!,
        currencyId: currency.id,
        currencyCode: currency.code,
        docMinor: docMinor,
        debit: debit,
        fxRate: fxRate,
        baseMinor: baseMinor,
      ));
      continue;
    }

    if (row.section == 'inventory') {
      // IC-8 (ن-87 — م8-3): نفس تحذير فراغ العملة لقيمة المخزون.
      if (row.currencyWasEmpty) {
        warnings.add('صف ${row.row} — عمود العملة فارغ فقُرئت قيمة '
            'الصف بالأساسية ($baseCurrencyCode): تأكد أنها بالليرة '
            'فعلاً لا بعملة أخرى نُسي كودها.');
      }
      final resolved = resolveCurrency(
          row.currencyCode, row.row, row.fxRateRaw, 9, 'القيمة');
      if (resolved == null) continue;
      final (currency, fxRate) = resolved;
      final valueParts = parseHumanDecimal(row.valueRaw)!;
      final docMinor =
          decimalPartsToMinor(valueParts, currency.minorUnits);
      if (docMinor == null) {
        errors.add(ImportError(
          row: row.row,
          column: 6,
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
          column: 6,
          value: row.valueRaw,
          dqCode: dqImportRowInvalid,
          description: 'القيمة بسعرها تبلغ حد الأعداد — رفض صريح '
              '(ن-49: التقريب نصف بعيداً عن الصفر عين الفواتير).',
          suggestedAction: 'عدّل القيمة أو السعر لقيمة أصغر.',
        ));
        continue;
      }
      final qtyBase = int.parse(
          '${parseHumanDecimal(row.qtyRaw!)!.intPart}');
      final holder = existingItems.bySkuKey(row.code);
      if (holder != null) {
        final details = existingItemDetails[holder.id];
        // IC-7 (ن-87 — م8-3): كمية بوحدة غير أساس الصنف بلا تحويل
        // فساد مخزون صامت (كرتونة تُقيَّد قطعاً) — لا تحويل بوحدات
        // الاستيراد فالكمية بوحدة الصنف القائمة حصراً، والمطابقة
        // بالمفتاح المطبَّع (IC-12) فـ«قطعه» هي «قطعة» القائمة نفسها.
        if (details != null &&
            normalizedUniquenessKey(details.unitName) !=
                normalizedUniquenessKey(row.unit ?? '')) {
          errors.add(ImportError(
            row: row.row,
            column: 7,
            value: row.unit ?? '',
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
          unitName: row.unit ?? '',
          qtyBase: qtyBase,
          valueBaseMinor: baseMinor,
        ));
        continue;
      }
      final nameHolder = existingItems.byNormalizedName(row.name);
      if (nameHolder != null) {
        errors.add(ImportError(
          row: row.row,
          column: 3,
          value: row.name,
          dqCode: dqImportConflictExisting,
          description: 'الاسم مستخدم للصنف: ${nameHolder.displayLabel} '
              '— منع التكرار بعد توحيد الكتابة (س2/م8-1).',
          suggestedAction: 'غيّر الاسم أو استخدم كود الصنف القائم.',
        ));
        continue;
      }
      itemCreates.add(ItemImportCreate(
        row: row.row,
        sku: row.code,
        name: row.name,
        unitName: row.unit ?? '',
        baseUnitId: unitIdByName[normalizedUniquenessKey(row.unit ?? '')] ?? -1,
        priceCurrencyId: currency.id,
        purchasePriceMinor: 0,
        salePriceMinor: 0,
      ));
      inventoryLines.add(OpeningInventoryLine(
        row: row.row,
        itemId: null,
        sku: row.code,
        name: row.name,
        unitName: row.unit ?? '',
        qtyBase: qtyBase,
        valueBaseMinor: baseMinor,
      ));
      continue;
    }

    // قسم النقد.
    final resolved =
        resolveCurrency(row.currencyCode, row.row, row.fxRateRaw, 9, 'المبلغ');
    if (resolved == null) continue;
    final (currency, fxRate) = resolved;
    final valueParts = parseHumanDecimal(row.valueRaw)!;
    final docMinor = decimalPartsToMinor(valueParts, currency.minorUnits);
    if (docMinor == null) {
      errors.add(ImportError(
        row: row.row,
        column: 6,
        value: row.valueRaw,
        dqCode: dqImportRowInvalid,
        description: 'خانات الكسر تفوق دقة العملة ${currency.code} '
            '(${currency.minorUnits} خانات) — لا تقريب صامت.',
        suggestedAction: 'صحّح المبلغ بدقة العملة.',
      ));
      continue;
    }
    final baseMinor = convertDocMinorToBaseOpening(docMinor, fxRate);
    if (baseMinor == null) {
      errors.add(ImportError(
        row: row.row,
        column: 6,
        value: row.valueRaw,
        dqCode: dqImportRowInvalid,
        description: 'المبلغ بسعره يبلغ حد الأعداد — رفض صريح '
            '(ن-49: التقريب نصف بعيداً عن الصفر عين الفواتير).',
        suggestedAction: 'عدّل المبلغ أو السعر لقيمة أصغر.',
      ));
      continue;
    }
    cashLines.add(OpeningCashLine(
      row: row.row,
      currencyId: currency.id,
      currencyCode: currency.code,
      docMinor: docMinor,
      fxRate: fxRate,
      baseMinor: baseMinor,
    ));
  }

  return OpeningFullImportPlan(
    partyCreates: partyCreates,
    itemCreates: itemCreates,
    unitCreates: unitCreates,
    partyLines: partyLines,
    inventoryLines: inventoryLines,
    cashLines: cashLines,
    errors: errors,
    differences: differences,
    warnings: warnings,
    openingDateText: dateContext.openingDateText,
    semicolonUsed: parse.semicolonUsed,
    overSoftLimit: parse.overSoftLimit,
    totalDataRows: parse.totalDataRows,
  );
}
