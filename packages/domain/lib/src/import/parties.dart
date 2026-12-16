part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// الأطراف — تحليل الملف (طبقة الملف والصف) ثم التخطيط (طبقة الدفعة)
// ═══════════════════════════════════════════════════════════════

/// صف أطراف خام بعد فحص الصيغة — القيم المنظمة قبل مرجع الدفعة.
class PartiesImportRowRaw {
  final int row;
  final String code;
  final String name;
  final String kindStorage;
  final String currencyCode;

  /// الفراغ مشروع «بلا سقف» (س-34) — null.
  final String? creditLimitRaw;

  const PartiesImportRowRaw({
    required this.row,
    required this.code,
    required this.name,
    required this.kindStorage,
    required this.currencyCode,
    required this.creditLimitRaw,
  });
}

/// نتيجة تحليل ملف الأطراف — الأخطاء القاتلة تمنع الاعتماد كله.
class PartiesFileParse {
  final List<PartiesImportRowRaw> rows;
  final List<ImportError> errors;
  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const PartiesFileParse({
    required this.rows,
    required this.errors,
    required this.semicolonUsed,
    required this.overSoftLimit,
    required this.totalDataRows,
  });

  bool get isRejected => errors.isNotEmpty;
}

/// قيم عمود «النوع» المقبولة — عناوين القالب العربية بقيم التخزين،
/// وقيم التخزين اللاتينية مقبولة كذلك (ملفات مصدَّرة سابقاً).
const Map<String, String> partyKindImportValues = {
  'عميل': 'customer',
  'مورد': 'supplier',
  'عميل ومورد معاً': 'both',
  'customer': 'customer',
  'supplier': 'supplier',
  'both': 'both',
};

/// تحليل ملف أطراف: طبقة الملف (ترميز/قالب/فاصل/حد) ثم طبقة الصف
/// (إلزامي/صيغة) — والمرجع والتكرار الداخلي لطبقة الدفعة بالتخطيط.
PartiesFileParse parsePartiesFile(List<int> bytes) {
  final raw = _parseRawFile(bytes, ImportTemplateId.parties);
  final rows = <PartiesImportRowRaw>[];
  final errors = List<ImportError>.of(raw.errors);

  for (final rec in raw.records) {
    final f = rec.fields;
    // فحص الصف (§25.5): الإلزامي والصيغة — برقم الصف والعمود والقيمة.

    final code = sanitizeFreeName(f[0]);
    if (code.isEmpty) {
      errors.add(ImportError(
        row: rec.line,
        column: 1,
        value: f[0],
        dqCode: dqImportRowInvalid,
        description: 'الكود إلزامي وصف فارغ مرفوض.',
        suggestedAction: 'املأ كود الطرف — به يرتبط كل ما بعده (D-062).',
      ));
    } else if (!isValidPartyNumber(code)) {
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
      errors.add(ImportError(
        row: rec.line,
        column: 2,
        value: f[1],
        dqCode: dqImportRowInvalid,
        description: 'الاسم إلزامي وصف فارغ مرفوض.',
        suggestedAction: 'املأ اسم الطرف.',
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

    final kindRaw = f[2].trim();
    final kind = partyKindImportValues[kindRaw] ??
        partyKindImportValues[kindRaw.toLowerCase()];
    if (kind == null) {
      errors.add(ImportError(
        row: rec.line,
        column: 3,
        value: f[2],
        dqCode: dqImportRowInvalid,
        description: 'النوع إلزامي بقيمة معروفة: عميل، مورد، '
            'عميل ومورد معاً.',
        suggestedAction: 'اكتب أحد القيم الثلاث حرفاً كما بالقالب.',
      ));
    }

    final currencyRaw = f[3].trim();
    final currencyCode =
        currencyRaw.isEmpty ? baseCurrencyCode
            : normalizeCurrencyCode(currencyRaw);
    if (currencyRaw.isNotEmpty && !RegExp(r'^[A-Z]{3}$').hasMatch(currencyCode)) {
      errors.add(ImportError(
        row: rec.line,
        column: 4,
        value: f[3],
        dqCode: dqImportRowInvalid,
        description: 'كود العملة ثلاثة أحرف لاتينية A-Z حصراً '
            '(صيغة ISO 4217).',
        suggestedAction: 'اكتب كود العملة ثلاثة أحرف (مثال: SYP) أو '
            'اتركه فارغاً للأساسية.',
      ));
    }

    final creditRaw = f[4].trim();
    String? creditLimitRaw;
    if (creditRaw.isNotEmpty) {
      final parts = parseHumanDecimal(creditRaw);
      if (parts == null) {
        errors.add(ImportError(
          row: rec.line,
          column: 5,
          value: f[4],
          dqCode: dqImportRowInvalid,
          description: 'حد الائتمان عدد بشري سليم فقط: أرقام وفاصلة '
              'عشرية واحدة، بلا فواصل آلاف ولا إشارة سالب.',
          suggestedAction: 'اكتبه رقمًا عادياً (مثال: 150000) أو اتركه '
              'فارغاً «بلا سقف».',
        ));
      } else {
        creditLimitRaw = creditRaw;
      }
    }

    // الصف يُحفظ حتى مع خطأ في عمود آخر — التقرير يعرض كل الأخطاء
    // دفعة واحدة (§25.5) والاعتماد مسدود كله على أي خطأ.
    if (code.isNotEmpty &&
        name.isNotEmpty &&
        kind != null &&
        (creditLimitRaw != null || creditRaw.isEmpty)) {
      rows.add(PartiesImportRowRaw(
        row: rec.line,
        code: code,
        name: name,
        kindStorage: kind,
        currencyCode: currencyCode,
        creditLimitRaw: creditLimitRaw,
      ));
    }
  }

  return PartiesFileParse(
    rows: rows,
    errors: errors,
    semicolonUsed: raw.semicolonUsed,
    overSoftLimit: raw.records.length > importSoftRowLimit,
    totalDataRows: raw.records.length,
  );
}

/// خطة استيراد الأطراف — ناتج طبقة الدفعة كاملاً.
class PartiesImportPlan {
  /// الأسطر الجديدة المزمع إضافتها.
  final List<PartyImportCreate> creates;

  /// الموجود المزمع تحديث وصفيّاته القابلة (الاسم حصراً في v1 — د-2).
  final List<PartyImportUpdate> updates;

  /// الموجود المتخطى بسياسة «إضافة جديد».
  final List<PartyImportSkip> skipped;

  /// كل أخطاء المسار (ملف + صف + دفعة) — فارغتها شرط الاعتماد.
  final List<ImportError> errors;

  /// فروق التحديث (المحدث والمترك بسبيه) لتقرير الفروق (§25.3.2).
  final List<ImportDifference> differences;

  /// سياسة الموجود كما خُطّط بها — تسجّل بحدث الاستيراد (§25.6).
  final ImportExistingPolicy policy;

  final bool semicolonUsed;
  final bool overSoftLimit;
  final int totalDataRows;

  const PartiesImportPlan({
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

/// سطر إضافة طرف — القيم محولة نهائياً (معرّف العملة والحد بوحدة
/// الصغرى) جاهزة للمعاملة الواحدة.
class PartyImportCreate {
  final int row;
  final String number;
  final String name;
  final String kindStorage;
  final int currencyId;
  final int? creditLimitBaseMinor;

  const PartyImportCreate({
    required this.row,
    required this.number,
    required this.name,
    required this.kindStorage,
    required this.currencyId,
    required this.creditLimitBaseMinor,
  });
}

/// سطر تحديث طرف — الاسم حصراً في v1 (د-2) مع فروقه.
class PartyImportUpdate {
  final int row;
  final int partyId;
  final String currentName;
  final String newName;

  const PartyImportUpdate({
    required this.row,
    required this.partyId,
    required this.currentName,
    required this.newName,
  });
}

/// سطر تخطي — موجود سابقاً بسياسة «إضافة جديد».
class PartyImportSkip {
  final int row;
  final String number;
  final String existingLabel;

  const PartyImportSkip({
    required this.row,
    required this.number,
    required this.existingLabel,
  });
}

/// تخطيط استيراد الأطراف — طبقة الدفعة نقية: التكرار الداخلي (فادح
/// رفض كلي)، المرجع (عملة غير معرفة)، التحويل النهائي، وسياسة الموجود.
///
/// [currencies] مرجع العملات المزروعة بمكوّداتها المقلمة؛ [existing]
/// فهرس تفرد الأطراف القائمة بنمط D-063/D-065.
/// [latestRateByCurrency] آخر سعر مسجل مكبَّراً لكل عملة أجنبية —
/// به يُحوّل حد الائتمان إلى الأساسية (ن-39 — س324 — كلود 21/IC-2):
/// الواجهة تخزن الرقم بوحدة الصغرى الأساسية والاستيراد كان يخزنه
/// بوحدة عملة الطرف فاختلف المقياسان (طرف بالدولار بحد «5000» كان
/// 500,000 بالاستيراد و5000 بالواجهة — مئة ضعف) — فتوحّد المقياس:
/// الأساسية كما هي والأجنبية بآخر سعر مسجل أو رفض صريح بلا سعر.
PartiesImportPlan planPartiesImport(
  PartiesFileParse parse, {
  required Map<String, ImportCurrencyRef> currencies,
  required PartyUniquenessIndex existing,
  required ImportExistingPolicy policy,
  Map<String, int> latestRateByCurrency = const {},
}) {
  final errors = List<ImportError>.of(parse.errors);
  final creates = <PartyImportCreate>[];
  final updates = <PartyImportUpdate>[];
  final skipped = <PartyImportSkip>[];
  final differences = <ImportDifference>[];

  // التكرار الداخلي (§25.5) — فادح رفض كلي: بالكود بمفتاح D-063
  // وبالاسم الحرفي بقاعدة D-065.
  final seenCodes = <String, int>{};
  final seenNames = <String, int>{};
  for (final row in parse.rows) {
    final codeKey = partyNumberKey(row.code);
    if (seenCodes.containsKey(codeKey)) {
      errors.add(ImportError(
        row: row.row,
        column: 1,
        value: row.code,
        dqCode: dqImportInternalDuplicate,
        description: 'الكود مكرر داخل الملف نفسه (صف ${seenCodes[codeKey]}) '
            '— التكرار الداخلي خطأ فادح.',
        suggestedAction: 'وحّد صفَّي الكود أو احذف الزائد ثم أعد '
            'الاستيراد.',
      ));
    } else {
      seenCodes[codeKey] = row.row;
    }
    if (seenNames.containsKey(row.name)) {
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
      seenNames[row.name] = row.row;
    }
  }

  for (final row in parse.rows) {
    // مرجع العملة — غير المعرفة رفض صف صريح لا افتراض (§25.5).
    final currency = currencies[normalizeCurrencyCode(row.currencyCode)];
    if (currency == null) {
      errors.add(ImportError(
        row: row.row,
        column: 4,
        value: row.currencyCode,
        dqCode: dqImportReferenceMissing,
        description: 'العملة ${row.currencyCode} غير معرفة بالتطبيق.',
        suggestedAction: 'أضف العملة من شاشة العملات أولاً أو صحّح '
            'الكود (الفراغ يعني الأساسية SYP).',
      ));
      continue;
    }

    // تحويل حد الائتمان بدقة العملة — والفراغ «بلا سقف» مشروع (س-34).
    // ن-39 (س324 — كلود 21/IC-2): الحقل اسمه «بالأساسية» فصار أساسياً
    // حقاً — الأساسية تمر كما هي والأجنبية بآخر سعر مسجل (التقريب نصف
    // بعيداً عن الصفر عين الفواتير — ن-49 ذاته)، وبلا سعر مسجل رفض
    // صريح بسانه ن-36 ب لا مقياسين لواحد.
    int? creditBaseMinor;
    final creditRaw = row.creditLimitRaw;
    if (creditRaw != null) {
      final parts = parseHumanDecimal(creditRaw)!;
      final minor = decimalPartsToMinor(parts, currency.minorUnits);
      if (minor == null || minor <= 0) {
        errors.add(ImportError(
          row: row.row,
          column: 5,
          value: creditRaw,
          dqCode: dqImportRowInvalid,
          description: minor == null
              ? 'خانات الكسر تفوق دقة العملة ${currency.code} '
                  '(${currency.minorUnits} خانات) — لا تقريب صامت.'
              : 'حد الائتمان إن أُدخل فيجب أن يكون موجباً (س-34).',
          suggestedAction: 'صحّح القيمة بدقة العملة أو اتركه فارغاً '
              '«بلا سقف».',
        ));
        continue;
      }
      if (currency.isBase) {
        creditBaseMinor = minor;
      } else {
        final rate =
            latestRateByCurrency[normalizeCurrencyCode(currency.code)];
        if (rate == null) {
          errors.add(ImportError(
            row: row.row,
            column: 5,
            value: creditRaw,
            dqCode: dqImportRowInvalid,
            description: 'حد الائتمان بعملة أجنبية (${currency.code}) بلا '
                'سعر صرف مسجل — لا يُخزن بعملة الطرف بعد (ن-39: المقياس '
                'واحد بالأساسية).',
            suggestedAction: 'سجّل سعر ${currency.code} من شاشة العملات '
                'أولاً ثم أعد الاستيراد، أو اترك الحد فارغاً «بلا سقف».',
          ));
          continue;
        }
        final converted = convertDocMinorToBaseOpening(minor, rate);
        if (converted == null) {
          errors.add(ImportError(
            row: row.row,
            column: 5,
            value: creditRaw,
            dqCode: dqImportRowInvalid,
            description: 'حد الائتمان بسعره يبلغ حد الأعداد — رفض صريح.',
            suggestedAction: 'عدّل الحد أو السعر لقيمة أصغر.',
          ));
          continue;
        }
        creditBaseMinor = converted;
      }
    }

    final holderByNumber = existing.byNumberKey(row.code);
    if (holderByNumber != null) {
      // الموجود — بالسياسة (§25.3.2).
      if (policy == ImportExistingPolicy.addNew) {
        skipped.add(PartyImportSkip(
          row: row.row,
          number: row.code,
          existingLabel: holderByNumber.displayLabel,
        ));
        // فرق الاسم إن وجد يُعرض كغير مُحدَّث — شفافية لا سحر.
        if (holderByNumber.name != row.name) {
          differences.add(ImportDifference(
            row: row.row,
            columnKey: 'name',
            columnLabel: 'الاسم',
            oldValue: holderByNumber.name,
            newValue: row.name,
            updated: false,
            note: 'الموجود يُتخطى بسياسة «إضافة جديد» — حدّث الاسم '
                'يدوياً أو استخدم سياسة التحديث.',
          ));
        }
        continue;
      }
      // سياسة التحديث — الاسم حصراً في v1 (د-2)، وبقية الفروق تُعرض
      // غير مُحدَّثة بسبيها.
      if (holderByNumber.name != row.name) {
        updates.add(PartyImportUpdate(
          row: row.row,
          partyId: holderByNumber.id,
          currentName: holderByNumber.name,
          newName: row.name,
        ));
        differences.add(ImportDifference(
          row: row.row,
          columnKey: 'name',
          columnLabel: 'الاسم',
          oldValue: holderByNumber.name,
          newValue: row.name,
          updated: true,
        ));
      }
      continue;
    }

    // طرف جديد — الاسم الحرفي لا يصطدم بطرف آخر (D-065).
    final nameHolder = existing.byLiteralName(row.name);
    if (nameHolder != null) {
      errors.add(ImportError(
        row: row.row,
        column: 2,
        value: row.name,
        dqCode: dqImportConflictExisting,
        description: 'الاسم مستخدم للطرف: ${nameHolder.displayLabel} '
            '— منع تكرار الاسم الحرفي (D-065).',
        suggestedAction: 'غيّر الاسم أو استخدم سياسة التحديث إن كان '
            'هذا هو الطرف نفسه بكود آخر ملف.',
      ));
      continue;
    }

    creates.add(PartyImportCreate(
      row: row.row,
      number: row.code,
      name: row.name,
      kindStorage: row.kindStorage,
      currencyId: currency.id,
      creditLimitBaseMinor: creditBaseMinor,
    ));
  }

  return PartiesImportPlan(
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
