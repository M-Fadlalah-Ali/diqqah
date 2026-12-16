/// فحص سلامة البيانات (س2 — موجة م8-1، بكلمة المالك): زر فحص عند الطلب
/// يعطي تقريراً بالمخالفات القائمة ثم إصلاح بموافقته.
///
/// لماذا هذا الفحص أصلاً: قواعد الفرادة المطبَّعة (س2) وقواعد التنقية
/// (D-170) تحكم الإنشاء والتعديل والاستيراد **من اليوم** — أما البيانات
/// **القائمة** فسابقة للقواعد: نسخ الاستعادة والاستيراد القديم أدخلا
/// ما لا يقبله الإنشاء اليوم (اسمان يلتقيان بعد التوحيد، علامات غير
/// مرئية لصيقة، فراغات طرفية). فالقاعدة الجديدة تمنع الجديد ولا تكسر
/// القديم — وهذا الفحص هو الذي يُري المالك القديم المخالف ليُصلَحه
/// بكلمته، فلا تُسكَت مخالفة قائمة ولا يُصادَر تاريخ حي.
///
/// المنطق نقي حصراً (F-010): الصفوف تُحقَن من التخزين كما هي بالمخزون،
/// والتقرير وصفٌ لا كتابة؛ الإصلاح نفسه بمعاملة بالتخزين (database.dart)
/// وبقيم مشتقة من [deepCleanStoredName] ذاتها هنا فلا انفصام بين ما
/// يُفتَّش وما يُصلَح.

import '../parties/party.dart';
import 'item.dart';

// ── صور الصفوف كما بالمخزون حرفاً (لا مطبَّعة — المخزون لا يُمس) ──

/// صورة صنف للفحص — الحقول النصية الثلاثة الخاضعة لقواعد التنقية
/// (D-170) والفرادة بالاسم (س2).
class IntegrityItemRow {
  final int id;
  final String sku;
  final String name;

  /// قد تكون NULL بالمخزون (فئة اختيارية) — الفحص يتركها ويعرض غيرها.
  final String? category;

  const IntegrityItemRow({
    required this.id,
    required this.sku,
    required this.name,
    this.category,
  });

  /// عرض «الاسم (الكود)» المعتمد (D-074/س-36) — لغة التقرير الموحدة.
  String get displayLabel => itemDisplayLabel(name, sku);
}

/// صورة وحدة للفحص — الاسم وحده خاضع للفرادة (س2) والتنقية (D-170).
class IntegrityUnitRow {
  final int id;
  final String name;

  const IntegrityUnitRow({required this.id, required this.name});
}

/// صورة رمز باركود للفحص — بمُعرّف رمزه (لا معرّف صنفه: الرمز وحدة
/// العرض والحذف، والصنف يُستدعى عند الحاجة بالتخزين).
class IntegrityBarcodeRow {
  final int id;
  final String barcode;

  const IntegrityBarcodeRow({required this.id, required this.barcode});
}

// ── التنقية العميقة للقائم — منبع الفحص والإصلاح معاً ──

/// تنقية القيمة المخزونة القائمة: تجريد العلامات غير المرئية (D-170)
/// **ومحارف التحكم** وتقليم الأطراف.
///
/// محارف التحكم هنا تُجرَّد لا تُرفض — عكس الإدخال الجديد (رفض D-170)
/// رفضاً: القيمة القائمة واقعة في المخزون أصلاً وقد لصقت من مصدر خارجي
/// بلا علم صاحبها، فالإصلاح بكلمة المالك يجرد ما لا يُرى ولا يُكتب
/// أصلاً. الاسم بعد التنقية هو ما كان يراه صاحبه على الشاشة دائماً.
///
/// منبع واحد: الفحص يصف ما ستغيره هذه الدالة حرفاً، والإصلاح بالتخزين
/// يكتب ما تصفه — فلا يفتش الفحص ما لا يُصلَح ولا يُصلَح ما لم يُفتَّش.
String deepCleanStoredName(String raw) => sanitizeFreeName(raw)
    .replaceAll(RegExp(r'[\x00-\x1F\x7F\u0080-\u009F]'), '');

// ── المخالفات ──

/// نوع المخالفة — فئتا س2: مكرر بعد التوحيد، وبيانات غير منقّاة.
/// (فئة «أطوال زائدة» الثالثة بوابتها IT-3 بم8-2: عند اعتماد حدود
/// الأطوال تلحق هنا فلا يُفتَّش حدٌ بلا قرار).
enum DataIntegrityIssueKind {
  /// اسمان لصنفين مفتاحهما واحد بعد توحيد الكتابة (س2).
  duplicateItemName('مكرر بعد التوحيد — أصناف'),

  /// اسمان لوحدتين مفتاحهما واحد بعد توحيد الكتابة (س2).
  duplicateUnitName('مكرر بعد التوحيد — وحدات'),

  /// رمزا باركود لصنفين مفتاحهما واحد بعد التوحيد (س2 — والباركود
  /// يشمل توحيد الأرقام العربية-الهندية واللاتينية D-297).
  duplicateBarcode('مكرر بعد التوحيد — باركود'),

  /// حقل صنف (اسم/كود/فئة) يحمل علامات غير مرئية أو محارف تحكم أو
  /// فراغات طرفية (D-170) — يُصلَح آلياً بموافقة المالك.
  uncleanItemField('بيانات غير منقّاة — صنف'),

  /// اسم وحدة غير منقّى — يُصلَح آلياً بموافقة المالك.
  uncleanUnitName('بيانات غير منقّاة — وحدة'),

  /// رمز باركود غير منقّى — يُصلَح آلياً بموافقة المالك.
  uncleanBarcode('بيانات غير منقّاة — باركود'),

  /// IT-3 (س345 — م8-2): حقل صنف فوق حده المقترح (الاسم/الكود/
  /// الفئة بحدودها المقترحة أعلاه) — وصفي بلا إصلاح آلي: القصُّ
  /// مساسٌ بالمعنى فقراره بيد المالك ببطاقة صاحبه.
  excessiveLengthItemField('أطوال زائدة — صنف');

  final String label;
  const DataIntegrityIssueKind(this.label);
}

/// مخالفة واحدة كما تُعرض على المالك — وصف عربي جاهز بلا رموز داخلية
/// (قانون س180: نص الشاشة بلا رموز عمل).
class DataIntegrityIssue {
  final DataIntegrityIssueKind kind;
  final String description;

  /// المعرّف المتأثر إن كان لحقل واحد (صنف/وحدة/رمز) — للاصلاح الآلي؛
  /// فارغ عند مكرر (الإصلاح اليدوي ببطاقة صاحبها بقرار المالك).
  final int? affectedId;

  const DataIntegrityIssue({
    required this.kind,
    required this.description,
    this.affectedId,
  });
}

/// تقرير الفحص — وصفٌ خالص لا كتابة.
class DataIntegrityReport {
  final List<DataIntegrityIssue> issues;

  const DataIntegrityReport(this.issues);

  bool get isClean => issues.isEmpty;
  int get count => issues.length;

  int get duplicateCount => issues
      .where((i) => i.kind == DataIntegrityIssueKind.duplicateItemName ||
          i.kind == DataIntegrityIssueKind.duplicateUnitName ||
          i.kind == DataIntegrityIssueKind.duplicateBarcode)
      .length;

  int get uncleanCount => count - duplicateCount;

  /// المخالفات القابلة للإصلاح الآلي (التنقية) — المكرر لا يُصلَح
  /// آلياً: دمج الأصناف مساس بتاريخها المالي، فقراره بيد المالك
  /// بطاقةً بطاقة.
  List<DataIntegrityIssue> get autoFixable => issues
      .where((i) =>
          i.affectedId != null &&
          i.kind != DataIntegrityIssueKind.duplicateItemName &&
          i.kind != DataIntegrityIssueKind.duplicateUnitName &&
          i.kind != DataIntegrityIssueKind.duplicateBarcode &&
          i.kind != DataIntegrityIssueKind.excessiveLengthItemField)
      .toList(growable: false);
}

// ── نتيجة الإصلاح ──

/// نتيجة إصلاح البيانات غير المنقّاة (س2 — م8-1) — عدادات بالحقل
/// لرسالة الاعتماد وحدث النظام.
class DataIntegrityFixResult {
  final int itemFields;
  final int unitNames;
  final int barcodes;

  /// حقول تُركت عمداً: تنقيتها كانت ستطابق قيمة قائمة أخرى (فهرس فريد
  /// حرفي بالمخزون) — رفيقها بالمكرر يقرره المالك بطاقةً بطاقة فلا
  /// يُصنع تصادمٌ آلياً ليُحل يدوياً بعده.
  final int skippedCollisions;

  const DataIntegrityFixResult({
    required this.itemFields,
    required this.unitNames,
    required this.barcodes,
    required this.skippedCollisions,
  });

  int get total => itemFields + unitNames + barcodes;
}

// ── الفحص النقي ──

/// فحص سلامة البيانات: مكرر بعد التوحيد (أصناف/وحدات/باركود) وبيانات
/// غير منقّاة (علامات غير مرئية، محارف تحكم، فراغات طرفية) — بالاسم
/// والكود والفئة للصنف واسم الوحدة والباركود.
///
/// المكرر يُوصَف بالمجموعة: كل مجموعة مفتاح واحد تُعرض بمخالفة واحدة
/// تسم أعضاءها («X (كود A)» و«Y (كود B)») — فالتقرير يقرؤه المالك لا
/// يفك شيفرته. وغير المنقّى مخالفة لكل حقل متأثر.
DataIntegrityReport auditDataIntegrity({
  required Iterable<IntegrityItemRow> items,
  required Iterable<IntegrityUnitRow> units,
  required Iterable<IntegrityBarcodeRow> barcodes,
}) {
  final issues = <DataIntegrityIssue>[];

  // (1) مكرر الأصناف بعد التوحيد (س2).
  final itemsByName = <String, List<IntegrityItemRow>>{};
  for (final item in items) {
    final key = normalizedUniquenessKey(item.name);
    if (key.isEmpty) continue;
    itemsByName.putIfAbsent(key, () => []).add(item);
  }
  for (final group in itemsByName.values) {
    if (group.length < 2) continue;
    final names = group.map((i) => '«${i.name}» (كود ${i.sku})').join(' و');
    issues.add(DataIntegrityIssue(
      kind: DataIntegrityIssueKind.duplicateItemName,
      description: 'أسماء أصناف مفتاحها واحد بعد توحيد الكتابة: $names — '
          'ميّز أحدها من بطاقته بقرارك، فالإنشاء اليوم يرفضها معاً.',
    ));
  }

  // (2) مكرر الوحدات بعد التوحيد (س2).
  final unitsByName = <String, List<IntegrityUnitRow>>{};
  for (final unit in units) {
    final key = normalizedUniquenessKey(unit.name);
    if (key.isEmpty) continue;
    unitsByName.putIfAbsent(key, () => []).add(unit);
  }
  for (final group in unitsByName.values) {
    if (group.length < 2) continue;
    final names = group.map((u) => '«${u.name}»').join(' و');
    issues.add(DataIntegrityIssue(
      kind: DataIntegrityIssueKind.duplicateUnitName,
      description: 'أسماء وحدات مفتاحها واحد بعد توحيد الكتابة: $names — '
          'ميّز إحداهما بقرارك، فالإضافة اليوم ترفضهما معاً.',
    ));
  }

  // (3) مكرر الباركود بعد التوحيد (س2 — أرقام أي لوحة مفتاح واحد).
  final barcodesByKey = <String, List<IntegrityBarcodeRow>>{};
  for (final b in barcodes) {
    final key = normalizedUniquenessKey(b.barcode);
    if (key.isEmpty) continue;
    barcodesByKey.putIfAbsent(key, () => []).add(b);
  }
  for (final group in barcodesByKey.values) {
    if (group.length < 2) continue;
    final names = group.map((b) => '«${b.barcode}»').join(' و');
    issues.add(DataIntegrityIssue(
      kind: DataIntegrityIssueKind.duplicateBarcode,
      description: 'رمزا باركود مفتاحهما واحد بعد التوحيد: $names — '
          'أبقِ لصنف واحد رمزه واحذف الآخر من بطاقته بقرارك.',
    ));
  }

  // (4) IT-3 (س345 — م8-2): الأطوال الزائدة — الحدود المقترحة
  // أعلاه بالثوابت، وصفي بلا إصلاح (القص مساس بالمعنى).
  for (final item in items) {
    if (item.name.length > kItemNameMaxLength ||
        item.sku.length > kItemSkuMaxLength ||
        (item.category?.length ?? 0) > kItemCategoryMaxLength) {
      final parts = <String>[
        if (item.name.length > kItemNameMaxLength)
          'الاسم (${item.name.length} محرفاً)',
        if (item.sku.length > kItemSkuMaxLength)
          'الكود (${item.sku.length} محرفاً)',
        if ((item.category?.length ?? 0) > kItemCategoryMaxLength)
          'الفئة (${item.category!.length} محرفاً)',
      ];
      issues.add(DataIntegrityIssue(
        kind: DataIntegrityIssueKind.excessiveLengthItemField,
        description: 'حقول صنف فوق الحد المقترح: ${parts.join(' و')} '
            'لـ${item.displayLabel} — قصارها بيدك ببطاقتها فالقصُّ '
            'مساسٌ بالمعنى',
      ));
    }
  }

  // (5) غير المنقّى — صنف فصنفاً وحقلاً حقلاً، والوصف يسمي حقله.
  for (final item in items) {
    _uncleanField(
      issues,
      id: item.id,
      kind: DataIntegrityIssueKind.uncleanItemField,
      fieldLabel: 'اسم الصنف',
      valueLabel: item.displayLabel,
      raw: item.name,
    );
    _uncleanField(
      issues,
      id: item.id,
      kind: DataIntegrityIssueKind.uncleanItemField,
      fieldLabel: 'كود الصنف',
      valueLabel: item.displayLabel,
      raw: item.sku,
    );
    if (item.category != null) {
      _uncleanField(
        issues,
        id: item.id,
        kind: DataIntegrityIssueKind.uncleanItemField,
        fieldLabel: 'فئة الصنف',
        valueLabel: item.displayLabel,
        raw: item.category!,
      );
    }
  }

  // (6) غير المنقّى — الوحدات.
  for (final unit in units) {
    _uncleanField(
      issues,
      id: unit.id,
      kind: DataIntegrityIssueKind.uncleanUnitName,
      fieldLabel: 'اسم الوحدة',
      valueLabel: '«${unit.name}»',
      raw: unit.name,
    );
  }

  // (7) غير المنقّى — الباركود.
  for (final b in barcodes) {
    _uncleanField(
      issues,
      id: b.id,
      kind: DataIntegrityIssueKind.uncleanBarcode,
      fieldLabel: 'رمز الباركود',
      valueLabel: '«${b.barcode}»',
      raw: b.barcode,
    );
  }

  return DataIntegrityReport(issues);
}

/// مساعد وصف الحقل غير المنقّى — مخالفة واحدة لكل حقل متأثر، تحمل
/// معرّف صاحبها ليجدها الإصلاح الآلي.
void _uncleanField(
  List<DataIntegrityIssue> issues, {
  required int id,
  required DataIntegrityIssueKind kind,
  required String fieldLabel,
  required String valueLabel,
  required String raw,
}) {
  if (deepCleanStoredName(raw) == raw) return;
  issues.add(DataIntegrityIssue(
    kind: kind,
    affectedId: id,
    description: '$fieldLabel لـ$valueLabel يحمل علامات لا تُرى أو '
        'فراغات طرفية — يُنقّى بالإصلاح الآلي بموافقتك.',
  ));
}
