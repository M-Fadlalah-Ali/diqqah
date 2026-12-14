part of 'import_core.dart';


/// خطة استيراد الأصناف — الوحدات الغائبة تُنشأ آلياً بعامل 1 لا تكرار.
class ItemsImportPlan {
  /// أسماء الوحدات الغائبة المزمع إنشائها آلياً (فريدة، مقلمة).
  final List<String> unitCreates;

  final List<ItemImportCreate> creates;
  final List<ItemImportUpdate> updates;
  final List<ItemImportSkip> skipped;
  final List<ImportError> errors;
  final List<ImportDifference> differences;

  /// سياسة الموجود كما خُطّط بها — تسجّل بحدث الاستيراد (§25.6).
  final ImportExistingPolicy policy;

  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const ItemsImportPlan({
    required this.unitCreates,
    required this.creates,
    required this.updates,
    required this.skipped,
    required this.errors,
    required this.differences,
    required this.policy,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  bool get isApprovable => errors.isEmpty;
  int get newCount => creates.length;
  int get existingCount => updates.length + skipped.length;
  int get errorCount => errors.length;
}

class ItemImportCreate {
  final int row;
  final String sku;
  final String name;

  /// اسم الوحدة كما ورد بالملف — التنفيذ يحلّه بمعرّفاً (القائمة
  /// بمعرّفها والغائب المزمع إنشاؤه آلياً ينشأ أول المعاملة).
  final String unitName;

  /// معرّف الوحدة القائمة بالاسم — «-1» لوحدة الخطة الجديدة.
  final int baseUnitId;
  final int priceCurrencyId;
  final int purchasePriceMinor;
  final int salePriceMinor;

  const ItemImportCreate({
    required this.row,
    required this.sku,
    required this.name,
    required this.unitName,
    required this.baseUnitId,
    required this.priceCurrencyId,
    required this.purchasePriceMinor,
    required this.salePriceMinor,
  });
}

/// تفاصيل صنف قائم محقونة من التخزين — للفروق الحقيقية بتقرير
/// التحديث (القيم القديمة بلا placeholders) ولحارس وحدة الصنف.
class ExistingItemImportRef {
  final int id;
  final String sku;
  final String name;
  final String unitName;
  final int purchasePriceMinor;
  final int salePriceMinor;
  final int priceCurrencyId;

  const ExistingItemImportRef({
    required this.id,
    required this.sku,
    required this.name,
    required this.unitName,
    required this.purchasePriceMinor,
    required this.salePriceMinor,
    required this.priceCurrencyId,
  });
}

/// تنسيق قيمة بوحدة الصغرى إلى بشري موثوق — العكس المطابق لتحليل
/// parseHumanDecimal (نفس الدقة، بلا كسور عائمة).
String formatMinorHuman(int minor, int minorUnits) {
  if (minorUnits == 0) return '$minor';
  final scale = _pow10(minorUnits);
  final intPart = minor ~/ scale;
  final frac = minor % scale;
  if (frac == 0) return '$intPart';
  var fracStr = frac.toString().padLeft(minorUnits, '0');
  // صفرٌ زائد ذيل الكسر يُقص — القيمة بننت الرياضة لا الظاهر
  // («1250.50» و«1250.5» عددان واحد) والقائد لا يُمس («0.05» تبقى).
  while (fracStr.endsWith('0')) {
    fracStr = fracStr.substring(0, fracStr.length - 1);
  }
  return '$intPart.$fracStr';
}

/// تفاصيل صنف قائم محقونة من التخزين — للفروق الحقيقية بتقرير
/// التحديث (القيم القديمة بلا placeholders) ولحارس وحدة الصنف.
/// تحديث صنف — الوصفيّات القابلة في v1 (د-2): الاسم والسعران؛
/// وحدة الصنف القائم لا تتغير بالاستيراد (حماية أرصدة المخزون
/// القائمة بوحدتها) وفرقها يُعرض بسبيه.
class ItemImportUpdate {
  final int row;
  final int itemId;
  final String currentName;
  final String? newName;
  final int currentPurchasePriceMinor;
  final int? newPurchasePriceMinor;
  final int currentSalePriceMinor;
  final int? newSalePriceMinor;

  const ItemImportUpdate({
    required this.row,
    required this.itemId,
    required this.currentName,
    required this.newName,
    required this.currentPurchasePriceMinor,
    required this.newPurchasePriceMinor,
    required this.currentSalePriceMinor,
    required this.newSalePriceMinor,
  });
}

class ItemImportSkip {
  final int row;
  final String sku;
  final String existingLabel;

  const ItemImportSkip({
    required this.row,
    required this.sku,
    required this.existingLabel,
  });
}

/// تخطيط استيراد الأصناف — نقية: الوحدات بالفهرس المحقون، والغائب
/// بالاسم يُنشأ آلياً (وحدة أساسية بعامل 1 — حد مصرَّح به §25.4).
ItemsImportPlan planItemsImport(
  ItemsFileParse parse, {
  required Map<String, ImportCurrencyRef> currencies,
  required ItemUniquenessIndex existing,
  required UnitUniquenessIndex units,

  /// تفاصيل الأصناف القائمة بالمعرّف — للفروق الحقيقية ولحارس
  /// وحدة الصنف القائم.
  required Map<int, ExistingItemImportRef> existingDetails,
  required ImportExistingPolicy policy,
}) {
  final currenciesById = <int, ImportCurrencyRef>{
    for (final ref in currencies.values) ref.id: ref,
  };
  final errors = List<ImportError>.of(parse.errors);
  final unitCreates = <String>[];
  final creates = <ItemImportCreate>[];
  final updates = <ItemImportUpdate>[];
  final skipped = <ItemImportSkip>[];
  final differences = <ImportDifference>[];

  // التكرار الداخلي — فادح رفض كلي (بالكود الحرفي D-073 وبالاسم D-074).
  final seenSkus = <String, int>{};
  final seenNames = <String, int>{};
  for (final row in parse.rows) {
    if (seenSkus.containsKey(row.sku)) {
      errors.add(ImportError(
        row: row.row,
        column: 1,
        value: row.sku,
        dqCode: dqImportInternalDuplicate,
        description: 'الكود مكرر داخل الملف نفسه (صف ${seenSkus[row.sku]}) '
            '— التكرار الداخلي خطأ فادح.',
        suggestedAction: 'وحّد صفَّي الكود أو احذف الزائد ثم أعد '
            'الاستيراد.',
      ));
    } else {
      seenSkus[row.sku] = row.row;
    }
    if (seenNames.containsKey(row.name)) {
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportInternalDuplicate,
        description: 'الاسم مكرر داخل الملف نفسه (صف ${seenNames[row.name]}) '
            '— منع تكرار الاسم الحرفي D-074.',
        suggestedAction: 'وحّد صفَّي الاسم أو ميّزهما ثم أعد الاستيراد.',
      ));
    } else {
      seenNames[row.name] = row.row;
    }
  }

  // خطة الوحدات: الموجود بالاسم يُعاد بمعرّفه، والغائب يُنشأ آلياً
  // مرة واحدة بلا تكرار (§25.4).
  final unitIdByName = <String, int>{};
  final unitNamesSeen = <String>{};
  for (final row in parse.rows) {
    final unitKey = row.unit.trim();
    if (unitNamesSeen.contains(unitKey)) continue;
    unitNamesSeen.add(unitKey);
    final holder = units.byLiteralName(unitKey);
    if (holder != null) {
      unitIdByName[unitKey] = holder.id;
    } else {
      unitCreates.add(unitKey);
    }
  }

  for (final row in parse.rows) {
    final currency = currencies[normalizeCurrencyCode(row.priceCurrencyCode)];
    if (currency == null) {
      errors.add(ImportError(
        row: row.row,
        column: 4,
        value: row.priceCurrencyCode,
        dqCode: dqImportReferenceMissing,
        description: 'العملة ${row.priceCurrencyCode} غير معرفة '
            'بالتطبيق.',
        suggestedAction: 'أضف العملة من شاشة العملات أولاً أو صحّح '
            'الكود (الفراغ يعني الأساسية SYP).',
      ));
      continue;
    }

    // الأسعار بدقة عملة السعر — الصفر مشروع «بلا سعر بعد» والفراغ
    // صفر (موثق بالقالب)، ولا تقريب صامت لخانة زائدة.
    int? purchaseMinor;
    int? saleMinor;
    var rowFatal = false;
    final purchaseRaw = row.purchasePriceRaw;
    final saleRaw = row.salePriceRaw;
    if (purchaseRaw != null) {
      final minor = decimalPartsToMinor(
          parseHumanDecimal(purchaseRaw)!, currency.minorUnits);
      if (minor == null) {
        errors.add(ImportError(
          row: row.row,
          column: 5,
          value: row.purchasePriceRaw,
          dqCode: dqImportRowInvalid,
          description: 'خانات الكسر تفوق دقة العملة ${currency.code} '
              '(${currency.minorUnits} خانات) — لا تقريب صامت.',
          suggestedAction: 'صحّح السعر بدقة العملة أو اتركه فارغاً.',
        ));
        rowFatal = true;
      } else {
        purchaseMinor = minor;
      }
    }
    if (saleRaw != null) {
      final minor = decimalPartsToMinor(
          parseHumanDecimal(saleRaw)!, currency.minorUnits);
      if (minor == null) {
        errors.add(ImportError(
          row: row.row,
          column: 6,
          value: row.salePriceRaw,
          dqCode: dqImportRowInvalid,
          description: 'خانات الكسر تفوق دقة العملة ${currency.code} '
              '(${currency.minorUnits} خانات) — لا تقريب صامت.',
          suggestedAction: 'صحّح السعر بدقة العملة أو اتركه فارغاً.',
        ));
        rowFatal = true;
      } else {
        saleMinor = minor;
      }
    }
    if (rowFatal) continue;

    final holderBySku = existing.bySkuKey(row.sku);
    if (holderBySku != null) {
      if (policy == ImportExistingPolicy.addNew) {
        skipped.add(ItemImportSkip(
          row: row.row,
          sku: row.sku,
          existingLabel: holderBySku.displayLabel,
        ));
        if (holderBySku.name != row.name) {
          differences.add(ImportDifference(
            row: row.row,
            columnKey: 'name',
            columnLabel: 'الاسم',
            oldValue: holderBySku.name,
            newValue: row.name,
            updated: false,
            note: 'الموجود يُتخطى بسياسة «إضافة جديد».',
          ));
        }
        continue;
      }
      // سياسة التحديث — الوصفيّات القابلة (د-2): الاسم والسعران.
      final details = existingDetails[holderBySku.id];
      final unitName = details?.unitName ?? '';
      // ن-38 (س323 — تلف صامت مؤكد تشغيلياً بم0): تحديث سعر صنف قائم
      // بعملة صف تخالف عملة سعره كان يكتب الرقم خاماً بدقة عملة الصف
      // (صف USD «10.50» لصنف بالليرة يكتب 1050 ليرةً — فرق سعر الصرف
      // لا خانتين) — الرفض الصريح بلا تحويل صامت بلا سعر.
      if (details != null &&
          details.priceCurrencyId != currency.id &&
          (purchaseMinor != null || saleMinor != null)) {
        errors.add(ImportError(
          row: row.row,
          column: 4,
          value: row.priceCurrencyCode,
          dqCode: dqImportRowInvalid,
          description: 'عملة الصف ${currency.code} تخالف عملة السعر '
              'القائم للصنف «${holderBySku.name}» — التحديث السعري '
              'بلا تحويل يكتب الرقم بمقياس عملة أخرى صامتاً.',
          suggestedAction: 'وحّد عملة الصف مع عملة سعر الصنف (عمودها '
              'برأس الملف) أو اترك السعرين فارغين.',
        ));
        rowFatal = true;
      }
      if (rowFatal) continue;
      if (unitName.isNotEmpty && unitName != row.unit) {
        differences.add(ImportDifference(
          row: row.row,
          columnKey: 'unit',
          columnLabel: 'الوحدة',
          oldValue: unitName,
          newValue: row.unit,
          updated: false,
          note: 'وحدة الصنف القائم لا تتغير بالاستيراد في v1 — '
              'حماية أرصدة المخزون القائمة بوحدتها.',
        ));
      }
      var hasChange = false;
      if (holderBySku.name != row.name) {
        differences.add(ImportDifference(
          row: row.row,
          columnKey: 'name',
          columnLabel: 'الاسم',
          oldValue: holderBySku.name,
          newValue: row.name,
          updated: true,
        ));
        hasChange = true;
      }
      final newPurchase = purchaseMinor;
      final newSale = saleMinor;
      final detailMinorUnits = details == null
          ? 2
          : (currenciesById[details.priceCurrencyId]?.minorUnits ?? 2);
      if (newPurchase != null) {
        differences.add(ImportDifference(
          row: row.row,
          columnKey: 'purchase_price',
          columnLabel: 'سعر الشراء',
          oldValue: details == null
              ? '—'
              : formatMinorHuman(
                  details.purchasePriceMinor, detailMinorUnits),
          newValue: formatMinorHuman(newPurchase, currency.minorUnits),
          updated: true,
        ));
        hasChange = true;
      }
      if (newSale != null) {
        differences.add(ImportDifference(
          row: row.row,
          columnKey: 'sale_price',
          columnLabel: 'سعر البيع',
          oldValue: details == null
              ? '—'
              : formatMinorHuman(
                  details.salePriceMinor, detailMinorUnits),
          newValue: formatMinorHuman(newSale, currency.minorUnits),
          updated: true,
        ));
        hasChange = true;
      }
      if (hasChange) {
        updates.add(ItemImportUpdate(
          row: row.row,
          itemId: holderBySku.id,
          currentName: holderBySku.name,
          newName: holderBySku.name == row.name ? null : row.name,
          currentPurchasePriceMinor: details?.purchasePriceMinor ?? 0,
          newPurchasePriceMinor: newPurchase,
          currentSalePriceMinor: details?.salePriceMinor ?? 0,
          newSalePriceMinor: newSale,
        ));
      } else {
        skipped.add(ItemImportSkip(
          row: row.row,
          sku: row.sku,
          existingLabel: holderBySku.displayLabel,
        ));
      }
      continue;
    }

    // صنف جديد — الاسم الحرفي لا يصطدم بصنف آخر (D-074).
    final nameHolder = existing.byLiteralName(row.name);
    if (nameHolder != null) {
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportConflictExisting,
        description: 'الاسم مستخدم للصنف: ${nameHolder.displayLabel} '
            '— منع تكرار الاسم الحرفي (D-074).',
        suggestedAction: 'غيّر الاسم أو استخدم سياسة التحديث.',
      ));
      continue;
    }

    final unitKey = row.unit.trim();
    final unitId = unitIdByName[unitKey];
    creates.add(ItemImportCreate(
      row: row.row,
      sku: row.sku,
      name: row.name,
      unitName: unitKey,
      baseUnitId: unitId ?? -1,
      priceCurrencyId: currency.id,
      purchasePriceMinor: purchaseMinor ?? 0,
      salePriceMinor: saleMinor ?? 0,
    ));
  }

  return ItemsImportPlan(
    unitCreates: unitCreates,
    creates: creates,
    updates: updates,
    skipped: skipped,
    errors: errors,
    differences: differences,
    policy: policy,
    semicolonUsed: parse.semicolonUsed,
    overSoftLimit: parse.overSoftLimit,
    totalDataRows: parse.totalDataRows,
  );
}
