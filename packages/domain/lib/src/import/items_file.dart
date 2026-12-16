part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// الأصناف — النمط ذاته بإضافة الوحدات (الإنشاء الآلي إن لم توجد —
// وحدة أساسية بعامل 1، §25.4)
// ═══════════════════════════════════════════════════════════════

/// صف أصناف خام بعد فحص الصيغة.
class ItemsImportRowRaw {
  final int row;
  final String sku;
  final String name;
  final String unit;
  final String priceCurrencyCode;
  final String? purchasePriceRaw;
  final String? salePriceRaw;

  /// IC-11 (ن-87 — م8-3): الباركود — اختياري، رمز واحد للخلية،
  /// منقّى كالأسماء (لا محارف تحكم) وبقيمته كما كُتب (لا يُطبَّع
  /// المخزون — فرادته وحدها تطبَّع).
  final String? barcode;

  const ItemsImportRowRaw({
    required this.row,
    required this.sku,
    required this.name,
    required this.unit,
    required this.priceCurrencyCode,
    required this.purchasePriceRaw,
    required this.salePriceRaw,
    this.barcode,
  });
}

class ItemsFileParse {
  final List<ItemsImportRowRaw> rows;
  final List<ImportError> errors;
  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const ItemsFileParse({
    required this.rows,
    required this.errors,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  bool get isRejected => errors.isNotEmpty;
}

/// تحليل ملف أصناف — طبقة الملف ثم الصف، والوحدة إلزامية بالاسم.
ItemsFileParse parseItemsFile(List<int> bytes) {
  final raw = _parseRawFile(bytes, ImportTemplateId.items);
  final rows = <ItemsImportRowRaw>[];
  final errors = List<ImportError>.of(raw.errors);

  for (final rec in raw.records) {
    final f = rec.fields;

    final sku = f[0].trim();
    if (sku.isEmpty) {
      errors.add(ImportError(
        row: rec.line,
        column: 1,
        value: f[0],
        dqCode: dqImportRowInvalid,
        description: 'كود الصنف إلزامي وهو ما يُنادى به الصنف.',
        suggestedAction: 'املأ كود الصنف بقائمة البيضاء (D-171): حروف '
            'وأرقام و «- _ .».',
      ));
    } else if (!isValidItemSku(sku)) {
      errors.add(ImportError(
        row: rec.line,
        column: 1,
        value: f[0],
        dqCode: dqImportRowInvalid,
        description: 'كود الصنف خارج القائمة البيضاء: بلا فراغ '
            'ولا فاصل مسار.',
        suggestedAction: 'صحّح الكود إلى رمز من القائمة البيضاء.',
      ));
    }

    final name = sanitizeFreeName(f[1]);
    if (name.isEmpty) {
      errors.add(ImportError(
        row: rec.line,
        column: 2,
        value: f[1],
        dqCode: dqImportRowInvalid,
        description: 'الاسم إلزامي وصف فارغ مرفوض.',
        suggestedAction: 'املأ اسم الصنف.',
      ));
    } else if (freeNameHasControlChars(name)) {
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

    final unit = sanitizeFreeName(f[2]);
    var unitUsable = unit.isNotEmpty;
    if (unit.isEmpty) {
      errors.add(ImportError(
        row: rec.line,
        column: 3,
        value: f[2],
        dqCode: dqImportRowInvalid,
        description: 'الوحدة إلزامية — تُنشأ آلياً إن لم توجد '
            'بالاسم.',
        suggestedAction: 'املأ اسم الوحدة (مثال: قطعة).',
      ));
    } else if (isImportPlaceholderUnitName(unit)) {
      // IC-12 (ن-87 — م8-3): «-1» بقايا تصدير لا اسم وحدة — تُرفض
      // فلا تُنشأ وحدة بهذا الاسم ولا تطابق قائمةً حرفياً.
      unitUsable = false;
      errors.add(ImportError(
        row: rec.line,
        column: 3,
        value: f[2],
        dqCode: dqImportRowInvalid,
        description: '«-1» رمز تصدير لا اسم وحدة — لا تُنشأ وحدة به.',
        suggestedAction: 'اكتب وحدة حقيقية (مثال: قطعة).',
      ));
    }

    final currencyRaw = f[3].trim();
    final currencyCode =
        currencyRaw.isEmpty ? baseCurrencyCode
            : normalizeCurrencyCode(currencyRaw);
    if (currencyRaw.isNotEmpty &&
        !RegExp(r'^[A-Z]{3}$').hasMatch(currencyCode)) {
      errors.add(ImportError(
        row: rec.line,
        column: 4,
        value: f[3],
        dqCode: dqImportRowInvalid,
        description: 'كود عملة السعر ثلاثة أحرف لاتينية A-Z حصراً.',
        suggestedAction: 'اكتب كود العملة أو اتركه فارغاً للأساسية.',
      ));
    }

    String? purchaseRaw;
    final purchaseField = f[4].trim();
    if (purchaseField.isNotEmpty) {
      if (parseHumanDecimal(purchaseField) == null) {
        errors.add(ImportError(
          row: rec.line,
          column: 5,
          value: f[4],
          dqCode: dqImportRowInvalid,
          description: 'سعر الشراء عدد بشري سليم فقط — بلا فواصل آلاف '
              'ولا إشارة سالب (س6).',
          suggestedAction: 'اكتبه رقمًا عادياً (مثال: 1250.5) أو اتركه '
              'فارغاً «بلا سعر بعد».',
        ));
      } else {
        purchaseRaw = purchaseField;
      }
    }

    String? saleRaw;
    final saleField = f[5].trim();
    if (saleField.isNotEmpty) {
      if (parseHumanDecimal(saleField) == null) {
        errors.add(ImportError(
          row: rec.line,
          column: 6,
          value: f[5],
          dqCode: dqImportRowInvalid,
          description: 'سعر البيع عدد بشري سليم فقط — بلا فواصل آلاف '
              'ولا إشارة سالب (س6).',
          suggestedAction: 'اكتبه رقمًا عادياً أو اتركه فارغاً «بلا سعر '
              'بعد».',
        ));
      } else {
        saleRaw = saleField;
      }
    }

    // IC-11 (ن-87 — م8-3): عمود الباركود السابع — اختياري برمز
    // واحد للخلية، منقّى كالأسماء (D-170: لا محارف خفية تمر برمز
    // يقرؤه الماسح) — وفرادته المطبَّعة (م8-2) شأن التخطيط لا التحليل.
    final barcodeField = f[6].trim();
    String? barcode;
    var barcodeOk = true;
    if (barcodeField.isNotEmpty) {
      final cleanedBarcode = sanitizeFreeName(barcodeField);
      if (cleanedBarcode.isEmpty) {
        barcodeOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 7,
          value: f[6],
          dqCode: dqImportRowInvalid,
          description: 'خانة الباركود بلا رمز مرئي.',
          suggestedAction: 'أفرغ الخانة أو اكتب الرمز كما يقرؤه الماسح.',
        ));
      } else if (freeNameHasControlChars(cleanedBarcode)) {
        barcodeOk = false;
        errors.add(ImportError(
          row: rec.line,
          column: 7,
          value: f[6],
          dqCode: dqImportRowInvalid,
          description: 'الباركود يحمل محارف تحكم خفية.',
          suggestedAction: 'أعد كتابة الرمز بلا لصق من مصدر يحمل علامات '
              'غير مرئية.',
        ));
      } else {
        barcode = cleanedBarcode;
      }
    }

    if (sku.isNotEmpty &&
        name.isNotEmpty &&
        unitUsable &&
        (purchaseRaw != null || purchaseField.isEmpty) &&
        (saleRaw != null || saleField.isEmpty) &&
        barcodeOk) {
      rows.add(ItemsImportRowRaw(
        row: rec.line,
        sku: sku,
        name: name,
        unit: unit,
        priceCurrencyCode: currencyCode,
        purchasePriceRaw: purchaseRaw,
        salePriceRaw: saleRaw,
        barcode: barcode,
      ));
    }
  }

  return ItemsFileParse(
    rows: rows,
    errors: errors,
    semicolonUsed: raw.semicolonUsed,
    overSoftLimit: raw.records.length > importSoftRowLimit,
    totalDataRows: raw.records.length,
  );
}
