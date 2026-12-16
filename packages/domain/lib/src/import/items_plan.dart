part of 'import_core.dart';


/// خطة استيراد الأصناف — الوحدات الغائبة تُنشأ آلياً بعامل 1 لا تكرار.
class ItemsImportPlan {
  /// أسماء الوحدات الغائبة المزمع إنشائها آلياً (فريدة، مقلمة).
  final List<String> unitCreates;

  final List<ItemImportCreate> creates;
  final List<ItemImportUpdate> updates;

  /// IC-11 (ن-87 — م8-3): رموز تُلحق بأصناف قائمة بسياسة التحديث —
  /// عمل صالح في ذاته (سطر برمز جديد وكل ما عداه كقيمه القائمة).
  final List<ItemImportBarcodeAttach> barcodeAttaches;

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
    required this.barcodeAttaches,
    required this.skipped,
    required this.errors,
    required this.differences,
    required this.policy,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  /// س2 (جلسة 2026-12-16 — م8-1): سياسة الاستيراد الموحدة — الصف كله
  /// أو لا شيء، لا الملف كله. الاعتماد ممكن ما دام في الملف عملٌ
  /// صالح (إنشاء أو تحديث أو وحدة مخططة أو رمز يُلحق — IC-11 — أو
  /// تخطٍ مشروع)، والمرفوض
  /// يُعرض بتقريره (الصف والعمود والسبب) ليُصلَح الملف وتُعاد
  /// المرفوضات وحدها. كانت قبلها «أي خطأ يمنع الملف كله».
  bool get hasOutcome =>
      creates.isNotEmpty ||
      updates.isNotEmpty ||
      unitCreates.isNotEmpty ||
      barcodeAttaches.isNotEmpty ||
      skipped.isNotEmpty;

  bool get isApprovable => hasOutcome;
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

  /// IC-11 (ن-87 — م8-3): باركود الصنف الجديد — يُنشأ مع صنفه
  /// (null بلا رمز).
  final String? barcode;

  /// س351 (بقايا م8 — خاتمة IC-11): الحد الأدنى بوحدات الصنف
  /// الأساسية — null بلا حد (الفراغ والصفر كلاهما: الصفر «بلا حد
  /// بلا معنى» بحرس التخزين القائم د6).
  final int? minQty;

  const ItemImportCreate({
    required this.row,
    required this.sku,
    required this.name,
    required this.unitName,
    required this.baseUnitId,
    required this.priceCurrencyId,
    required this.purchasePriceMinor,
    required this.salePriceMinor,
    this.barcode,
    this.minQty,
  });
}

/// IC-11 (ن-87 — م8-3): رمز يُلحق بصنف قائم بسياسة التحديث —
/// [barcode] بقيمته كما كُتب بالملف وفرادته بمفتاح م8-2 المطبَّع.
class ItemImportBarcodeAttach {
  final int row;
  final int itemId;
  final String barcode;

  const ItemImportBarcodeAttach({
    required this.row,
    required this.itemId,
    required this.barcode,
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

  /// س351 (بقايا م8 — خاتمة IC-11): الحد الأدنى القائم بوحدة
  /// الأساسية — null بلا حد (لفرق التقرير الصادق وحكم المساوي).
  final int? minQty;

  const ExistingItemImportRef({
    required this.id,
    required this.sku,
    required this.name,
    required this.unitName,
    required this.purchasePriceMinor,
    required this.salePriceMinor,
    required this.priceCurrencyId,
    this.minQty,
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

  /// س351 (بقايا م8 — خاتمة IC-11): الحد الأدنى الجديد بوحدة
  /// الأساسية — null «لا مساس» (فراغ الخانة)، والصفر «إزالة صريحة»
  /// (يخزّنها التنفيذ null بحرسه الموجب القائم)، والموجب ضبط —
  /// ولسان IC-10: المساوي للقائم ليس تغييراً فيُمرَّر null.
  final int? newMinQty;

  const ItemImportUpdate({
    required this.row,
    required this.itemId,
    required this.currentName,
    required this.newName,
    required this.currentPurchasePriceMinor,
    required this.newPurchasePriceMinor,
    required this.currentSalePriceMinor,
    required this.newSalePriceMinor,
    this.newMinQty,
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

// س351 (بقايا م8 — خاتمة IC-11): قيمة حد أدنى خام إلى معناها —
// المحلل ضمن ألا كسور ولا سالب فصافي التحويل عدداً صحيحاً؛
// يعيد null عند الفراغ (لا مساس) والصفر كما هو (إزالة صريحة).
int? _providedMinQty(ItemsImportRowRaw row) {
  final raw = row.minQtyRaw;
  if (raw == null) return null;
  final parts = parseHumanDecimal(raw);
  if (parts == null || parts.fracDigits > 0) {
    // المحلل المؤهل لا يمرّ كسراً — هذا حارس عقلنة لا يُبلغ أصلاً.
    return null;
  }
  return _intFromDigits(parts.intPart);
}

/// تخطيط استيراد الأصناف — نقية: الوحدات بالفهرس المحقون، والغائب
/// بالاسم يُنشأ آلياً (وحدة أساسية بعامل 1 — حد مصرَّح به §25.4).
///
/// س2 (موجة م8-1): التفرد مطبَّع (توحيد الكتابة قبل فحص التكرار)
/// بالاسم للأصناف والوحدات — نفس مفتاح الفرادة الذي يحكم الإنشاء
/// اليدوي حرفياً [normalizedUniquenessKey] فلا يستورد الاستيراد ما
/// يرفضه الإنشاء. والصف وحدة الحكم: يُقبل كله أو يُرفض كله (سياسة
/// الاستيراد الموحدة) — فالمرفوض صفوفه لا الملف كله، وليُصلَح الملف
/// وتُعاد المرفوضات وحدها.
ItemsImportPlan planItemsImport(
  ItemsFileParse parse, {
  required Map<String, ImportCurrencyRef> currencies,
  required ItemUniquenessIndex existing,
  required UnitUniquenessIndex units,

  /// تفاصيل الأصناف القائمة بالمعرّف — للفروق الحقيقية ولحارس
  /// وحدة الصنف القائم.
  required Map<int, ExistingItemImportRef> existingDetails,
  required ImportExistingPolicy policy,

  /// IC-11 (ن-87 — م8-3): فهرس الباركودات القائمة — المفتاح
  /// المطبَّع (م8-2) إلى معرّف صاحبها — حارس رمز لصنفين. افتراضه
  /// الفارغ سلوك التحليل القائم (بلا فحص قائم) والإنتاج يحقنه دائماً.
  Map<String, int> existingBarcodes = const {},
}) {
  final currenciesById = <int, ImportCurrencyRef>{
    for (final ref in currencies.values) ref.id: ref,
  };
  final errors = List<ImportError>.of(parse.errors);
  final creates = <ItemImportCreate>[];
  final updates = <ItemImportUpdate>[];
  final barcodeAttaches = <ItemImportBarcodeAttach>[];
  final skipped = <ItemImportSkip>[];
  final differences = <ImportDifference>[];

  // التكرار الداخلي — الصف المتأخر يُرفض وحده لا الملف كله (س2 —
  // م8-1): بالكود الحرفي (D-073) وبالاسم **المطبَّع** (س2: «احمد»
  // و«أحمد» تكرار داخلي واحد)، والرسالة تسمي الصف الأول فيرى صاحب
  // الملف مكرره بيديه ويوحّد أو يميز ثم يعيد المرفوضات وحدها.
  final seenSkus = <String, int>{};
  final seenNames = <String, int>{};
  // IC-11 (ن-87 — م8-3): تكرار الباركود داخل الملف — الرمز الواحد
  // لصنف واحد (م8-2) والصف المتأخر يُرفض كله كما أخواه بالكود والاسم.
  final seenBarcodes = <String, int>{};
  // الصفوف المرفوضة داخلياً (تكرار كود أو اسم مطبَّع مع صف سابق) —
  // تُستبعد من التخطيط كله: الصف كله أو لا شيء، فلا يُنشأ مكررُه ولا
  // يُحدَّث به ولا وحدته تُنشأ (س2/م8-1).
  final internallyRejected = <int>{};
  for (final row in parse.rows) {
    if (seenSkus.containsKey(row.sku)) {
      internallyRejected.add(row.row);
      errors.add(ImportError(
        row: row.row,
        column: 1,
        value: row.sku,
        dqCode: dqImportInternalDuplicate,
        description: 'الكود مكرر داخل الملف نفسه (صف ${seenSkus[row.sku]}) '
            '— الصف مرفوض والتكرار خطأ.',
        suggestedAction: 'وحّد صفَّي الكود أو احذف الزائد ثم أعد '
            'استيراد المرفوضات وحدها.',
      ));
    } else {
      seenSkus[row.sku] = row.row;
    }
    final nameKey = normalizedUniquenessKey(row.name);
    if (seenNames.containsKey(nameKey)) {
      internallyRejected.add(row.row);
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportInternalDuplicate,
        description: 'الاسم مكرر داخل الملف نفسه بعد توحيد الكتابة '
            '(صف ${seenNames[nameKey]}) — منع التكرار (س2/م8-1).',
        suggestedAction: 'وحّد صفَّي الاسم أو ميّزهما ثم أعد استيراد '
            'المرفوضات وحدها.',
      ));
    } else {
      seenNames[nameKey] = row.row;
    }
    // IC-11 (ن-87 — م8-3): تكرار الباركود داخل الملف — الرمز الواحد
    // لصنف واحد (م8-2) والصف المتأخر يُرفض كله كأخويه بالكود والاسم.
    final dupBarcodeKey = row.barcode == null
        ? null
        : normalizedUniquenessKey(row.barcode!);
    if (dupBarcodeKey != null && dupBarcodeKey.isNotEmpty) {
      if (seenBarcodes.containsKey(dupBarcodeKey)) {
        internallyRejected.add(row.row);
        errors.add(ImportError(
          row: row.row,
          column: 7,
          value: row.barcode,
          dqCode: dqImportInternalDuplicate,
          description: 'الباركود مكرر داخل الملف نفسه (صف '
              '${seenBarcodes[dupBarcodeKey]}) — رمز واحد لصنف واحد '
              '(م8-2).',
          suggestedAction: 'اترك الرمز لصف واحد منها ثم أعد استيراد '
              'المرفوضات وحدها.',
        ));
      } else {
        seenBarcodes[dupBarcodeKey] = row.row;
      }
    }
  }

  // خطة الوحدات: الموجود بالاسم يُعاد بمعرّفه والغائب يُخزَّن موضعياً
  // بـ-1 (الإنشاء لاحقاً من الصفوف الناجية وحدها — س2/م8-1)، والبحث
  // بالاسم **مطبَّع**: «قطعة» و«قطعه» وحدة قائمة واحدة بمعرّفها لا
  // اثنتان. (خريطة المعرفات تشمل الصفوف كافة هنا لأن الحسم النهائي
  // للمرفوض لاحقاً بإعادة البناء أدناه.)
  final unitIdByName = <String, int>{};
  final unitNamesSeen = <String>{};
  for (final row in parse.rows) {
    if (internallyRejected.contains(row.row)) continue;
    final unitName = row.unit.trim();
    final unitKey = normalizedUniquenessKey(unitName);
    if (unitKey.isEmpty || unitNamesSeen.contains(unitKey)) continue;
    unitNamesSeen.add(unitKey);
    final holder = units.byNormalizedName(unitName);
    if (holder != null) {
      unitIdByName[unitKey] = holder.id;
    } else {
      // ‑1: وحدة غائبة عن القائمة — معرّفها يتولده التنفيذ أول المعاملة
      // إن بقيت حية بعد فحص صفها (العقد القائم للإنشاء الآلي §25.4).
      unitIdByName[unitKey] = -1;
    }
  }

  for (final row in parse.rows) {
    // س2/م8-1: المرفوض داخلياً (تكرار ملف) خارج الحساب كله — الصف
    // كله أو لا شيء.
    if (internallyRejected.contains(row.row)) continue;
    // IC-11 (ن-87 — م8-3): مالك الرمز القائم إن وجد — حارس رمز
    // لصنفين بمفتاح م8-2 المطبَّع.
    final rowBarcodeKey = row.barcode == null
        ? null
        : normalizedUniquenessKey(row.barcode!);
    final barcodeOwner =
        (rowBarcodeKey == null || rowBarcodeKey.isEmpty)
            ? null
            : existingBarcodes[rowBarcodeKey];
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
        // س351 (خاتمة IC-11): فرق الحد الأدنى يعرض بسياسة التخطي
        // كأخيه الاسم — لا كتابة بسياسة «إضافة جديد» (نمط القائمة).
        final providedMin = _providedMinQty(row);
        final currentMin = existingDetails[holderBySku.id]?.minQty;
        if (providedMin != null && providedMin != (currentMin ?? 0)) {
          differences.add(ImportDifference(
            row: row.row,
            columnKey: 'min_qty',
            columnLabel: 'الحد الأدنى',
            oldValue: currentMin == null ? '—' : '$currentMin',
            newValue: providedMin == 0 ? '—' : '$providedMin',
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
      // IC-11 (ن-87 — م8-3): الرمز لصنف آخر قائم — رفض الصف (رمز
      // لصنفين — م8-2)؛ ورمزه الذاتي لا عمل به (أُلحق من قبل).
      if (barcodeOwner != null && barcodeOwner != holderBySku.id) {
        errors.add(ImportError(
          row: row.row,
          column: 7,
          value: row.barcode,
          dqCode: dqImportConflictExisting,
          description: 'الباركود مستخدم للصنف: '
              '${existingDetails[barcodeOwner]?.name ?? 'المعرف $barcodeOwner'} '
              '— منع رمز لصنفين (م8-2).',
          suggestedAction: 'غيّر الرمز أو أفرغه ثم أعد استيراد '
              'المرفوضات وحدها.',
        ));
        continue;
      }
      // س2/م8-1 — نفس قواعد الإنشاء حرفياً: الاسم الجديد بعد التوحيد
      // لا يصطدم بصنف آخر غيره (فهرس التفرد المطبَّع ذاته الذي يحكم
      // التعديل اليدوي)، والصف كله أو لا شيء. وIC-10 (ن-87 — م8-3):
      // الاسم بكتابة موحدة أخرى («احمد» لقائم «أحمد») ليس تغييراً
      // فلا يُعاد كتابته ولا يُعد تحديثاً.
      final nameChanged = normalizedUniquenessKey(holderBySku.name) !=
          normalizedUniquenessKey(row.name);
      if (nameChanged) {
        final nameHolder = existing.byNormalizedName(row.name);
        if (nameHolder != null && nameHolder.id != holderBySku.id) {
          errors.add(ImportError(
            row: row.row,
            column: 2,
            value: row.name,
            dqCode: dqImportConflictExisting,
            description: 'الاسم الجديد «${row.name}» مستخدم للصنف: '
                '${nameHolder.displayLabel} — منع التكرار بعد توحيد '
                'الكتابة (س2/م8-1).',
            suggestedAction: 'غيّر الاسم بما لا يطابق صنفاً قائماً بعد '
                'التوحيد أو أبقه كما هو.',
          ));
          continue;
        }
      }
      // IC-12 (ن-87 — م8-3): مقارنة وحدة الصنف القائم بالمفتاح
      // المطبَّع — «قطعه» هي «قطعة» القائمة فلا فرق يُعرض.
      if (unitName.isNotEmpty &&
          normalizedUniquenessKey(unitName) !=
              normalizedUniquenessKey(row.unit)) {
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
      if (nameChanged) {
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
      // IC-10 (ن-87 — م8-3): السعر المساوي لقيمته القائمة ليس
      // تغييراً — كان يُعد تحديثاً يعيد كتابة ما لا يتغير (وعملة
      // الصف عملة سعره هنا حصراً — حارس ن-38 أعلاه — فالمقارنة
      // بوحدات الصغرى واحدة المقياس).
      final purchaseChanged = newPurchase != null &&
          (details == null || newPurchase != details.purchasePriceMinor);
      final saleChanged = newSale != null &&
          (details == null || newSale != details.salePriceMinor);
      if (purchaseChanged) {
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
      if (saleChanged) {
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
      // IC-11 (ن-87 — م8-3): رمز جديد على صنف قائم — إلحاق مخطط
      // (رمزه الذاتي لا عمل: عُلم أعلاه، ولغيره رُفض الصف كله).
      if (rowBarcodeKey != null &&
          rowBarcodeKey.isNotEmpty &&
          barcodeOwner == null) {
        barcodeAttaches.add(ItemImportBarcodeAttach(
          row: row.row,
          itemId: holderBySku.id,
          barcode: row.barcode!,
        ));
        differences.add(ImportDifference(
          row: row.row,
          columnKey: 'barcode',
          columnLabel: 'الباركود',
          oldValue: '—',
          newValue: row.barcode!,
          updated: true,
        ));
      }
      // س351 (بقايا م8 — خاتمة IC-11): الحد الأدنى — الفراغ لا مساس
      // (لا فرق أصلاً)، والقيمة تُقارن بالقائم بلسان IC-10 (المساوي
      // ليس تغييراً)، والصفر يزيل القائم ويُعرض «—»، والموجب يضبط.
      final providedMin = _providedMinQty(row);
      final currentMin = details?.minQty;
      final minChanged =
          providedMin != null && providedMin != (currentMin ?? 0);
      if (minChanged) {
        differences.add(ImportDifference(
          row: row.row,
          columnKey: 'min_qty',
          columnLabel: 'الحد الأدنى',
          oldValue: currentMin == null ? '—' : '$currentMin',
          newValue: providedMin == 0 ? '—' : '$providedMin',
          updated: true,
        ));
        hasChange = true;
      }
      if (hasChange) {
        updates.add(ItemImportUpdate(
          row: row.row,
          itemId: holderBySku.id,
          currentName: holderBySku.name,
          newName: nameChanged ? row.name : null,
          currentPurchasePriceMinor: details?.purchasePriceMinor ?? 0,
          newPurchasePriceMinor: purchaseChanged ? newPurchase : null,
          currentSalePriceMinor: details?.salePriceMinor ?? 0,
          newSalePriceMinor: saleChanged ? newSale : null,
          newMinQty: minChanged ? providedMin : null,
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

    // صنف جديد — الاسم لا يصطدم بعد التوحيد بصنف آخر (س2/م8-1؛ كانت
    // حرفية بـD-074): «اسمنت» بالملف تُرفض إن قام «إسمنت».
    final nameHolder = existing.byNormalizedName(row.name);
    if (nameHolder != null) {
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportConflictExisting,
        description: 'الاسم مستخدم للصنف: ${nameHolder.displayLabel} '
            '— منع التكرار بعد توحيد الكتابة (س2/م8-1).',
        // IC-9 (ن-87 — م8-3): رسالة صادقة بالسياسة — «تحديث الموجود»
        // يحدد الصنف بكوده حصراً (D-073) لا بالاسم وحده: الاسم القائم
        // بكودٍ جديد لا يُحدَّث به أبداً فلا يُطلب منه ما لا يفعله.
        suggestedAction: policy == ImportExistingPolicy.updateExisting
            ? '«تحديث الموجود» يحدد الصنف بكوده حصراً — استخدم كود '
                'هذا الصنف القائم أو غيّر الاسم.'
            : 'غيّر الاسم أو استخدم سياسة التحديث.',
      ));
      continue;
    }

    // IC-11 (ن-87 — م8-3): الرمز لصنف قائم آخر — رفض الصف (رمز
    // لصنفين — م8-2).
    if (barcodeOwner != null) {
      errors.add(ImportError(
        row: row.row,
        column: 7,
        value: row.barcode,
        dqCode: dqImportConflictExisting,
        description: 'الباركود مستخدم للصنف: '
            '${existingDetails[barcodeOwner]?.name ?? 'المعرف $barcodeOwner'} '
            '— منع رمز لصنفين (م8-2).',
        suggestedAction: 'غيّر الرمز أو أفرغه ثم أعد استيراد المرفوضات '
            'وحدها.',
      ));
      continue;
    }

    final unitKey = normalizedUniquenessKey(row.unit);
    final unitId = unitIdByName[unitKey];
    final providedMin = _providedMinQty(row);
    creates.add(ItemImportCreate(
      row: row.row,
      sku: row.sku,
      name: row.name,
      unitName: row.unit.trim(),
      baseUnitId: unitId ?? -1,
      priceCurrencyId: currency.id,
      purchasePriceMinor: purchaseMinor ?? 0,
      salePriceMinor: saleMinor ?? 0,
      barcode: row.barcode,
      // س351 (خاتمة IC-11): الجديد بلا قائم يزال فالصفر كالفراغ
      // بلا حد (حرس التخزين د6 يخزّن الصفر null أصلاً).
      minQty: (providedMin != null && providedMin > 0) ? providedMin : null,
    ));
  }

  // س2/م8-1: وحدات الخطة من الصفوف الناجية وحدها — الصف المرفوض لا
  // يكتب وحدة يتيمة (الصف كله أو لا شيء: كل أثره يسقط معه)، بأول
  // ورود وبالاسم كما كُتب مقلمًا لا مطبَّعاً (المخزون بصاحبه).
  final survivingUnitCreates = <String>[];
  final survivingUnitKeys = <String>{};
  for (final c in creates) {
    if (c.baseUnitId != -1) continue;
    final key = normalizedUniquenessKey(c.unitName);
    if (survivingUnitKeys.contains(key)) continue;
    survivingUnitKeys.add(key);
    survivingUnitCreates.add(c.unitName);
  }

  return ItemsImportPlan(
    unitCreates: survivingUnitCreates,
    creates: creates,
    updates: updates,
    barcodeAttaches: barcodeAttaches,
    skipped: skipped,
    errors: errors,
    differences: differences,
    policy: policy,
    semicolonUsed: parse.semicolonUsed,
    overSoftLimit: parse.overSoftLimit,
    totalDataRows: parse.totalDataRows,
  );
}
