part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// القوالب — أعمدة ثابتة بالكامل في v1 (§25.4)
// ═══════════════════════════════════════════════════════════════

/// هويات القوالب المدعومة — النواة (الأطراف والأصناف — §25.11 الوحدتان
/// 1 و2) ثم أرصدة أول المدة بدفعتها الثانية (الوحدتان 4 و5 — س141)
/// ثم كميات المخزون الافتتاحية بتشطيب الخط (الوحدة 3 — س142).
enum ImportTemplateId {
  parties,
  items,
  partyBalances,
  openingFull,
  openingQty,
}

/// عمود قالب ثابت: مفتاحه البنيوي وعنوانه العربي كما يراه المستخدم.
class ImportColumnSpec {
  final String key;
  final String label;

  const ImportColumnSpec(this.key, this.label);
}

/// تعريف قالب استيراد: كوده بإرويسته وإصداره وأعمدته الثابتة.
class ImportTemplate {
  final ImportTemplateId id;

  /// كود القالب بإرويسة الملف (`dq-import:<code>,<version>`).
  final String code;

  /// إصدار القالب — يرفض الملف ذا الإصدار المخالف (تأمين مستقبلي).
  final int version;

  /// العنوان العربي للقالب كما يُعرض.
  final String label;

  final List<ImportColumnSpec> columns;

  const ImportTemplate({
    required this.id,
    required this.code,
    required this.version,
    required this.label,
    required this.columns,
  });

  /// عدد الأعمدة الثابتة — مرساة الفحص البنيوي للفاصل (د-5).
  int get columnCount => columns.length;

  /// سطر الترويسة كما يُكتب أول الملف.
  String get markerLine => 'dq-import:$code,$version';
}

/// سجل القوالب — المرجع الوحيد لتعريفها (سلطة الترقيم بنمط error_codes).
const List<ImportTemplate> importTemplates = [
  ImportTemplate(
    id: ImportTemplateId.parties,
    code: 'parties',
    version: 1,
    label: 'الأطراف',
    columns: [
      ImportColumnSpec('code', 'الكود'),
      ImportColumnSpec('name', 'الاسم'),
      ImportColumnSpec('kind', 'النوع'),
      ImportColumnSpec('currency', 'العملة'),
      ImportColumnSpec('credit_limit', 'حد الائتمان'),
    ],
  ),
  // IC-11 (ن-87 — م8-3): عمود الباركود يختم القالب آخراً — الأعمدة
  // الستة القائمة بمواضعها حرفاً (ذاكرة يد المالك) والرمز اختياري
  // بواحد للخلية، فروقيده بمفتاح م8-2 المطبَّع فلا يتكرر ولا يعلق
  // بصنفين. وإصدار القالب v2: ملفات v1 القديمة تُرفض برسالة إصدار
  // قائمة (بآلية الإصدار الموثقة §25.4 — أعمدة ثابتة بالكامل في v1
  // فالتوسيع يرفع الإصدار) فيعيد المالك تنزيل القالب الفارغ ويملأه.
  // (عمود «الحد الأدنى للمخزون» المذكور بنفس البند معلَّق: الحقل
  // نفسه ليس بنموذج الصنف بعد — بوابته كلمة المالك على الحقل أولاً
  // ثم يرتفع القالب إلى v3 بعموده.)
  ImportTemplate(
    id: ImportTemplateId.items,
    code: 'items',
    version: 2,
    label: 'الأصناف',
    columns: [
      ImportColumnSpec('sku', 'كود الصنف'),
      ImportColumnSpec('name', 'الاسم'),
      ImportColumnSpec('unit', 'الوحدة'),
      ImportColumnSpec('price_currency', 'عملة السعر'),
      ImportColumnSpec('purchase_price', 'سعر الشراء'),
      ImportColumnSpec('sale_price', 'سعر البيع'),
      ImportColumnSpec('barcode', 'الباركود'),
    ],
  ),
  // س141 (الدفعة الثانية — §25.2 الوحدتان 4 و5): أرصدة الذمم ستة
  // أعمدة (لا عمود مقابل — د-6: 332 يولَّد آلياً) والأرصدة الكاملة
  // تسعة بعمود القسم (الذمم/المخزون/النقد) يحدد معاني الأعمدة بلا
  // تخمين (د-2/§25.4).
  ImportTemplate(
    id: ImportTemplateId.partyBalances,
    code: 'party_balances',
    version: 1,
    label: 'أرصدة الذمم لأول المدة',
    columns: [
      ImportColumnSpec('code', 'الكود'),
      ImportColumnSpec('name', 'الاسم'),
      ImportColumnSpec('kind', 'النوع'),
      ImportColumnSpec('balance', 'الرصيد'),
      ImportColumnSpec('currency', 'العملة'),
      ImportColumnSpec('fx_rate', 'سعر الصرف'),
    ],
  ),
  ImportTemplate(
    id: ImportTemplateId.openingFull,
    code: 'opening_full',
    version: 1,
    label: 'الأرصدة الكاملة لأول المدة',
    columns: [
      ImportColumnSpec('section', 'القسم'),
      ImportColumnSpec('code', 'الكود'),
      ImportColumnSpec('name', 'الاسم'),
      ImportColumnSpec('kind', 'النوع'),
      ImportColumnSpec('quantity', 'الكمية'),
      ImportColumnSpec('value', 'القيمة'),
      ImportColumnSpec('unit', 'الوحدة'),
      ImportColumnSpec('currency', 'العملة'),
      ImportColumnSpec('fx_rate', 'سعر الصرف'),
    ],
  ),
  // س142 (الدفعة الثالثة — تشطيب الخط §25.11): الوحدة 3 «كميات المخزون
  // الافتتاحية» — سبعة أعمدة بمرآة قسم المخزون بالوحدة 5 بلا قسم ولا
  // نوع (بضاعة حصراً — عقد الاستيراد الموثق)، وعمود العملة دائم
  // بعقد §25.4 وفراغه الأساسية.
  ImportTemplate(
    id: ImportTemplateId.openingQty,
    code: 'opening_qty',
    version: 1,
    label: 'كميات المخزون الافتتاحية',
    columns: [
      ImportColumnSpec('code', 'كود الصنف'),
      ImportColumnSpec('name', 'الاسم'),
      ImportColumnSpec('quantity', 'الكمية'),
      ImportColumnSpec('value', 'القيمة'),
      ImportColumnSpec('unit', 'الوحدة'),
      ImportColumnSpec('currency', 'العملة'),
      ImportColumnSpec('fx_rate', 'سعر الصرف'),
    ],
  ),
];

/// القالب بالهوية أو null إن لم يوجد (القالب غير المعروف).
ImportTemplate? importTemplateOf(ImportTemplateId id) {
  for (final t in importTemplates) {
    if (t.id == id) return t;
  }
  return null;
}
