/// دليل الحسابات والجرائد في دِقَّة — البيانات حرفية من 03 §3 كما
/// اعتمدها المالك (م-10/m-11/م-13/m-15)، ويعاد ترقيمها أو تسميتها من
/// الشاشة دون أن تتأثر التقارير المبنية من أنواع الحسابات (07 §1.6).
///
/// س325 (موجة التنظيم — سادساً): الدليل يُستخرج من قلب الدفتر مكتبة
/// قائمة بنفس الأسماء (مقترح كلود §م: accounting/ — chart من journal)
/// — journal.dart يعيد تصديره فلا ينكسر مستورد قائم.
library;

/// جانب السطر القيدي.
enum NormalSide { debit, credit }

/// أنواع الحسابات الخمسة واتجاهها الطبيعي (03 §2) — التقارير من النوع لا
/// من الاسم أو الكود (07 §1.6).
enum AccountType {
  asset('أصول'),
  liability('خصوم'),
  equity('حقوق ملكية'),
  income('إيرادات'),
  expense('مصروفات');

  final String label;
  const AccountType(this.label);

  /// الاتجاه الطبيعي للنوع (03 §2): الأصول والمصروفات مدينتها؛ وغيرها
  /// دائنها. الحساب العكسي يبعد عنه بمصطلح `normalSide` المستقل عن النوع.
  NormalSide get defaultNormalSide =>
      this == AccountType.asset || this == AccountType.expense
          ? NormalSide.debit
          : NormalSide.credit;
}

/// نوع الدفتر (05 §3.4): كل قيد يصدر عن دفتر من هذه.
enum JournalKind {
  sales('فاتورة بيع'),
  purchase('فاتورة شراء'),
  cash('دفتر نقدية'),
  stock('دفتر مخزون'),
  general('قيد عام');

  final String label;
  const JournalKind(this.label);
}

/// مواصفة حساب في الدليل الافتراضي — بيانات إعداد تُزرع عند أول تثبيت
/// (03 §1: «الدليل إعداد لا كود»)، حرفاً من جدول 03 §3 المعتمد.
class AccountSpec {
  final String code;
  final String name;
  final AccountType type;

  /// الاتجاه الطبيعي للحساب — المعلن إذا اختلفت طبيعة الحساب عن نوعه
  /// (عكسية: 42 مدين، 32/321 مدين، 53 دائن)؛ والفراغ يرجع لاتجاه النوع.
  final NormalSide? normalSide;

  /// كود الأب — الجذر بلا أب. الاتجاه الهرمي من جدول 03 كما هو.
  final String? parentCode;

  /// الحساب الورقي وحده يقيد (03 §1-2)؛ الأب يعرض مجمّع أبنائه.
  final bool isLeaf;

  /// الجاهز معطّل يُفعَّل إعداداً عند حاجة قراره المؤجل (03 §1-5).
  final bool isActive;

  const AccountSpec({
    required this.code,
    required this.name,
    required this.type,
    this.normalSide,
    required this.parentCode,
    required this.isLeaf,
    this.isActive = true,
  });

  NormalSide get effectiveNormalSide => normalSide ?? type.defaultNormalSide;
}

/// كود الحساب الوسيط «تحصيلات في الطريق» (س104) — الكود هو العقد
/// (عرف _accountIdByCodeTx لـ112/211): المحرك يقرؤه بالكود حصراً،
/// وبذرُه آمن التكرار فاحصَ الفراغ بالكود — وإن وجد المالك صفّاً
/// بالكود ذاته لم يُمس (عرف الأدوار القائمة).
const String transitAccountCode = '116';

/// كود حساب الضريبة الرئيسي الواحد (الموجة 6 الدفعة 3/ب — D-314
/// بكلمة المالك «وحساب الضريبة رئيسي واحد»): الكود هو العقد (عرف
/// _accountIdByCodeTx لـ112/211) — الحساب الرئيسي الواحد تجتمع فيه
/// النسب كلها مبيعات ومشتريات ومردودات وتفصيلها بالكشوف، وبذرُه آمن
/// التكرار فاحصَ الفراغ بالكود (نمط 116).
const String taxPayableAccountCode = '215';

/// الدليل الافتراضي الكامل — 60 حساباً حرفاً من 03 §3 (م-10 الأكواد
/// والأسماء كما هي، م-11 تكفي 54x، م-13 زيادة الجرد على 43، م-15/D-040
/// التوسيع من اليوم الأول؛ والجاهز معطّل: 121/213/214/44/52/55؛
/// والستون حساب الضريبة الرئيسي الواحد 215 — D-314/الموجة 6
/// الدفعة 3/ب).
const List<AccountSpec> defaultChartOfAccounts = [
  AccountSpec(code: '1', name: 'الأصول', type: AccountType.asset, parentCode: null, isLeaf: false),
  AccountSpec(code: '11', name: 'الأصول المتداولة', type: AccountType.asset, parentCode: '1', isLeaf: false),
  AccountSpec(code: '111', name: 'الصناديق النقدية', type: AccountType.asset, parentCode: '11', isLeaf: false),
  AccountSpec(code: '1111', name: 'الصندوق الرئيسي', type: AccountType.asset, parentCode: '111', isLeaf: true),
  AccountSpec(code: '112', name: 'العملاء (ذمم مدينة)', type: AccountType.asset, parentCode: '11', isLeaf: true),
  AccountSpec(code: '113', name: 'المخزون', type: AccountType.asset, parentCode: '11', isLeaf: true),
  AccountSpec(code: '114', name: 'ذمم مدينة أخرى', type: AccountType.asset, parentCode: '11', isLeaf: true),
  AccountSpec(code: '115', name: 'مصروفات مدفوعة مقدماً', type: AccountType.asset, parentCode: '11', isLeaf: true),
  // س104 (دفعة المندوب الثالثة بكلمة المالك «ابدأ بدفعة المندوب 3»):
  // الحساب الوسيط «تحصيلات في الطريق» — أصل متداول ورقي (مدين) تحت 11
  // بعد 115 بترتيب الدليل. تحصيلات المندوب المعلّقة تُقيد عليه لحظة
  // الحفظ (مدين 116 / دائن 112 الطرف فتصفو ذمته بوقوع القبض) ولا يدخل
  // الصندوق إلا بقيد الاعتماد (مدين الصندوق / دائن 116) — فميزانه هو
  // ما بيدي المندوبين الآن، وعهدة كل مندوب من أحداث تقديمه (05 §4
  // بطبقتها). بذر بيان لا مخطط: ensureTransitAccount بالتخزين يضمنه
  // لأي قاعدة قائمة (عرف ensureDefaultRoles س101) — والكود هو العقد.
  AccountSpec(
      code: transitAccountCode,
      name: 'تحصيلات في الطريق (عهدة المندوبين)',
      type: AccountType.asset,
      parentCode: '11',
      isLeaf: true),
  AccountSpec(code: '12', name: 'الأصول غير المتداولة', type: AccountType.asset, parentCode: '1', isLeaf: false),
  AccountSpec(
      code: '121',
      name: 'الأصول الثابتة',
      type: AccountType.asset,
      parentCode: '12',
      isLeaf: true,
      isActive: false),
  // س453 (تنفيذ D-220 بأمر المالك): مجمع الإهلاك — أخو 121 تحت 12
  // (عكسي دائن الأصل) — والقسط الشهري مدينه 599. الثلاثة معطلة
  // وتُفعَّل عند أول أصل (عين عقد 121 بالدليل: «يُفعّل عند أول شراء»).
  AccountSpec(
      code: '122',
      name: 'مجمع إهلاك الأصول الثابتة',
      type: AccountType.asset,
      normalSide: NormalSide.credit,
      parentCode: '12',
      isLeaf: true,
      isActive: false),
  AccountSpec(code: '2', name: 'الخصوم', type: AccountType.liability, parentCode: null, isLeaf: false),
  AccountSpec(code: '21', name: 'الخصوم المتداولة', type: AccountType.liability, parentCode: '2', isLeaf: false),
  AccountSpec(code: '211', name: 'الموردون (ذمم دائنة)', type: AccountType.liability, parentCode: '21', isLeaf: true),
  AccountSpec(code: '212', name: 'التزامات أخرى', type: AccountType.liability, parentCode: '21', isLeaf: true),
  AccountSpec(
      code: '213',
      name: 'مصروفات مستحقة',
      type: AccountType.liability,
      parentCode: '21',
      isLeaf: true,
      isActive: false),
  AccountSpec(
      code: '214',
      name: 'قروض قصيرة الأجل',
      type: AccountType.liability,
      parentCode: '21',
      isLeaf: true,
      isActive: false),
  // الموجة 6 الدفعة 3/ب (D-314): الحساب الرئيسي الواحد «الضريبة
  // المستحقة» — مفعّل من يومه (الطبقة مبنية بتفاصيلها D-304)، تجتمع
  // فيه النسب كلها وتفصيلها بالكشوف — وبلا نسب معرّفة (D-306) لا
  // حركة له فسكوته الصفر القائم.
  AccountSpec(
      code: taxPayableAccountCode,
      name: 'الضريبة المستحقة',
      type: AccountType.liability,
      parentCode: '21',
      isLeaf: true),
  AccountSpec(code: '3', name: 'حقوق الملكية', type: AccountType.equity, parentCode: null, isLeaf: false),
  AccountSpec(code: '31', name: 'رأس المال', type: AccountType.equity, parentCode: '3', isLeaf: false),
  AccountSpec(code: '311', name: 'رأس المال', type: AccountType.equity, parentCode: '31', isLeaf: true),
  AccountSpec(code: '32', name: 'المسحوبات', type: AccountType.equity, normalSide: NormalSide.debit, parentCode: '3', isLeaf: false),
  AccountSpec(code: '321', name: 'المسحوبات الشخصية', type: AccountType.equity, normalSide: NormalSide.debit, parentCode: '32', isLeaf: true),
  AccountSpec(code: '33', name: 'النتيجة', type: AccountType.equity, parentCode: '3', isLeaf: false),
  AccountSpec(code: '331', name: 'الأرباح المحتجزة', type: AccountType.equity, parentCode: '33', isLeaf: true),
  AccountSpec(
      code: '332',
      name: 'جاري النتيجة (الافتتاح والإقفال)',
      type: AccountType.equity,
      parentCode: '33',
      isLeaf: true),
  AccountSpec(code: '4', name: 'الإيرادات', type: AccountType.income, parentCode: null, isLeaf: false),
  AccountSpec(code: '41', name: 'إيرادات النشاط', type: AccountType.income, parentCode: '4', isLeaf: false),
  AccountSpec(code: '411', name: 'مبيعات البضائع', type: AccountType.income, parentCode: '41', isLeaf: true),
  AccountSpec(code: '412', name: 'إيرادات الخدمات', type: AccountType.income, parentCode: '41', isLeaf: true),
  AccountSpec(
      code: '42',
      name: 'مردودات ومسموحات المبيعات',
      type: AccountType.income,
      normalSide: NormalSide.debit,
      parentCode: '4',
      isLeaf: true),
  AccountSpec(code: '43', name: 'إيرادات أخرى', type: AccountType.income, parentCode: '4', isLeaf: true),
  AccountSpec(
      code: '44',
      name: 'أرباح فروق العملة',
      type: AccountType.income,
      parentCode: '4',
      isLeaf: true,
      isActive: false),
  AccountSpec(code: '5', name: 'المصروفات', type: AccountType.expense, parentCode: null, isLeaf: false),
  AccountSpec(code: '51', name: 'تكلفة المبيعات', type: AccountType.expense, parentCode: '5', isLeaf: true),
  AccountSpec(
      code: '52',
      name: 'محجوز — آلية تكلفة مستقبلية',
      type: AccountType.expense,
      parentCode: '5',
      isLeaf: true,
      isActive: false),
  AccountSpec(
      code: '53',
      name: 'مردودات المشتريات ومسموحاتها',
      type: AccountType.expense,
      normalSide: NormalSide.credit,
      parentCode: '5',
      isLeaf: true),
  AccountSpec(code: '54', name: 'مصروفات تشغيلية', type: AccountType.expense, parentCode: '5', isLeaf: false),
  AccountSpec(code: '541', name: 'الرواتب والأجور', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(code: '542', name: 'الإيجارات', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(code: '543', name: 'الكهرباء والطاقة', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(code: '544', name: 'الاتصالات والإنترنت', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(code: '545', name: 'النقل والشحن', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(code: '546', name: 'الصيانة والإصلاح', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(code: '547', name: 'عمولات وحوالات', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(code: '548', name: 'مصروفات إدارية أخرى', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(code: '549', name: 'الرسوم والرخص الحكومية', type: AccountType.expense, parentCode: '54', isLeaf: true),
  AccountSpec(
      code: '55',
      name: 'خسائر فروق العملة',
      type: AccountType.expense,
      parentCode: '5',
      isLeaf: true,
      isActive: false),
  AccountSpec(code: '56', name: 'عجز الجرد', type: AccountType.expense, parentCode: '5', isLeaf: true),
  AccountSpec(code: '57', name: 'فروق الصناديق', type: AccountType.expense, parentCode: '5', isLeaf: true),
  AccountSpec(code: '58', name: 'فروق التكلفة', type: AccountType.expense, parentCode: '5', isLeaf: true),
  AccountSpec(code: '59', name: 'أقسام المصروفات الموسعة', type: AccountType.expense, parentCode: '5', isLeaf: false),
  AccountSpec(code: '591', name: 'التسويق والإعلان', type: AccountType.expense, parentCode: '59', isLeaf: true),
  AccountSpec(code: '592', name: 'التغليف والتعبئة', type: AccountType.expense, parentCode: '59', isLeaf: true),
  AccountSpec(code: '593', name: 'القرطاسية والمطبوعات', type: AccountType.expense, parentCode: '59', isLeaf: true),
  AccountSpec(code: '594', name: 'الضيافة والنظافة', type: AccountType.expense, parentCode: '59', isLeaf: true),
  AccountSpec(code: '595', name: 'الأتعاب المهنية والاستشارات', type: AccountType.expense, parentCode: '59', isLeaf: true),
  AccountSpec(code: '596', name: 'خسائر التلف والأضرار', type: AccountType.expense, parentCode: '59', isLeaf: true),
  AccountSpec(code: '597', name: 'مصاريف بنكية', type: AccountType.expense, parentCode: '59', isLeaf: true),
  AccountSpec(code: '598', name: 'مصروفات أخرى متنوعة', type: AccountType.expense, parentCode: '59', isLeaf: true),
  // س453: مصروف الإهلاك — آخر 59x بلا إزاحة (54 مشغول 541..549).
  AccountSpec(
      code: '599',
      name: 'إهلاك الأصول الثابتة',
      type: AccountType.expense,
      parentCode: '59',
      isLeaf: true,
      isActive: false),
];

/// مواصفة دفتر افتراضي — الدفاتر الخمسة (05 §3.4) تُزرع منذ اليوم الأول
/// بنيةً جاهزة؛ م1-نواة يستعمل `general` للقيود اليدوية وبقية الدفاتر
/// مع مستنداتها في دفعاتها (الفواتير دفعة 4، والصندوق دفعة 5).
class JournalSpec {
  final String code;
  final String name;
  final JournalKind kind;

  const JournalSpec({required this.code, required this.name, required this.kind});
}

const List<JournalSpec> defaultJournals = [
  JournalSpec(code: 'sales', name: 'دفتر المبيعات', kind: JournalKind.sales),
  JournalSpec(code: 'purchase', name: 'دفتر المشتريات', kind: JournalKind.purchase),
  JournalSpec(code: 'cash', name: 'دفتر النقدية', kind: JournalKind.cash),
  JournalSpec(code: 'stock', name: 'دفتر المخزون', kind: JournalKind.stock),
  JournalSpec(code: 'general', name: 'دفتر القيد العام', kind: JournalKind.general),
];

/// صورة حساب قائم للفهرسة والتحقق — بلا أي اعتماد تخزين أو واجهة.
class AccountInfo {
  final int id;
  final String code;
  final String name;
  final AccountType type;
  final NormalSide normalSide;
  final int? parentId;
  final bool isLeaf;
  final bool isActive;

  const AccountInfo({
    required this.id,
    required this.code,
    required this.name,
    required this.type,
    required this.normalSide,
    required this.parentId,
    required this.isLeaf,
    required this.isActive,
  });

  /// «الاسم (الكود)» — صيغة العرض المعتمدة على نمط الأطراف والأصناف.
  String get displayLabel => '$name ($code)';
}

/// فهرس الحسابات القائمة: بالمعرف وبالكود — أدوات المدقق.
class LedgerAccountIndex {
  final Map<int, AccountInfo> _byId;
  final Map<String, AccountInfo> _byCode;

  const LedgerAccountIndex._(this._byId, this._byCode);

  factory LedgerAccountIndex.build(Iterable<AccountInfo> accounts) {
    final byId = <int, AccountInfo>{};
    final byCode = <String, AccountInfo>{};
    for (final account in accounts) {
      byId[account.id] = account;
      byCode.putIfAbsent(account.code, () => account);
    }
    return LedgerAccountIndex._(byId, byCode);
  }

  AccountInfo? byId(int id) => _byId[id];

  AccountInfo? byCode(String code) => _byCode[code];

  /// الورقية النشطة حصراً — المرشحان لاختيار القيد (03 §1-2/§1-3) بترتيب
  /// الكود المعجمي (1، 11، 111، 1111 — فرز ISO الصحيح لأكواد الدليل).
  List<AccountInfo> leafActive() {
    final leaves =
        _byId.values.where((a) => a.isLeaf && a.isActive).toList()
          ..sort((a, b) => a.code.compareTo(b.code));
    return leaves;
  }
}
