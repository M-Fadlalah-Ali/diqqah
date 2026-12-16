import '../parties/party.dart';

/// الأصناف والوحدات في دِقَّة — منطق نقي حصراً بلا Flutter ولا Drift (F-010، 07 §1.8).
///
/// دفعة م1 الثانية (06 §1-ج، س-36..س-41) على المتطلبات F-030/F-031/F-035.
///
/// القرارات الحاكمة الموثقة (README-v2.01 §3):
/// - D-073: هوية الصنف معرّفه الآلي `id` (الفواتير لاحقاً تحيل به)، و
///   `sku` نص فريد **لا يعدل بعد الحفظ** — «الأساس هو الرقم» روح D-062
///   معكوسةً على الأصناف: كود الصنف هو ما يقوله الباعة حين يسألون عن
///   «الصنف رقم كذا»، فتثبيته كرقم الطرف هو الاتساق المالك. والتفرد هنا
///   حرفي بلا نزع أصفار — نزع الأصفار والترتيب الرقمي والتوليد الآلي
///   قرارات أطراف خاصة (D-063) لا تصح إسقاطها على كود متنوع («A-12»
///   كود مشروع كما هو).
/// - D-074: منع تكرار الاسم المطابق حرفياً للأصناف والوحدات — تمديد
///   روح D-065: الصنفان المتشابهان في الاسم مدخلة مزدوجة تحرق التقارير
///   والكلفة لاحقاً. والعرض «الاسم (الكود)» نفسه.
///   **س2 (جلسة 2026-12-16 — موجة م8-1):** التفرد صار **مطبَّعاً** لاسم
///   الصنف واسم الوحدة والباركود: «اسمنت» و«إسمنت» و«إسمنت» صنف
///   واحد، و«قطعة» و«قطعه» وحدة واحدة — توحيد الكتابة قبل فحص التكرار
///   بمصدر واحد هو [normalizedUniquenessKey]. كلمة المالك الحرفية
///   «اوافق على المنع» — فالمقارنة الحرفية بلا تطبيع صارت للمحفوظ
///   القائم قبل س2 حصراً، والقواعد الجديدة (إنشاء وتعديل واستيراد)
///   تحكمها الفرادة المطبعة. الأكواد (sku/رقم الطرف) حرفية كما كانت
///   (D-073/D-063) — قرار س2 لم يمسها.
/// - D-066 الاصطلاح: عملة السعر لا تخزن فارغة أبداً — معبأة بالافتراضية
///   دوماً (المعتمد نفسه في الأطراف، وسطر party.dart الموثق يقرره
///   للأصناف من البداية).
///
/// الحدود الصادقة (09 §2): التجميعي ووحدات التعبئة م2 (F-032/F-034) —
/// م1 الإدخال بالوحدة الأساسية فقط، والوحدة هنا «وحدة أساسية» باسمها
/// وإلزاميتها (F-031) لا مجموعة تعبئة.

/// س345 (موجة م8-2، بنود IT-3): حدود حقول الصنف المقترحة — أرقام
/// سخية لا تمنع محتوى حقيقياً وتمنع الشطط واللصق المتضخم (أعمدة كاملة
/// هبطت بحقل واحد)، والمالك بيده تعديل أيّها بكلمة فتغييره سطر واحد
/// هنا وسطر بالفحص.
///
/// - الاسم: 160 محرفاً (بطاقة صنف بلسان تجاري كامل لا عنوان فرض).
/// - الكود: 60 محرفاً (قائمة بيضاء D-171 ضيقة أصلاً فالحارس طولي).
/// - الفئة: 80 محرفاً (تصنيف عرض لا وصف).
/// - سقف السعر: 10^12 وحدة صغرى (ألف مليار — عشرة مليارات بمقياس
///   خانتين، فوق أسعار التضخم السوري الحقيقي بمراحل وبعيد عن نافذة
///   ن-32 الحسابية) — حارس الخانة الزائدة (15000 بدل 1500 بنقرة
///   سهو) لا حد معنى اقتصادي.
const int kItemNameMaxLength = 160;
const int kItemSkuMaxLength = 60;
const int kItemCategoryMaxLength = 80;
const int kMaxItemPriceMinor = 1000000000000;

/// نوع الصنف (05 §3.2): بضاعة تخزونية، أو خدمة بلا مخزون، أو تجميعي —
/// `bundle` بنية مخطط جاهزة والواجهة في م1 تعرض البضاعة والخدمة حصراً
/// (F-034 م2).
enum ItemKind {
  good('good', 'بضاعة'),
  service('service', 'خدمة'),
  bundle('bundle', 'تجميعي');

  final String storageValue;
  final String label;

  const ItemKind(this.storageValue, this.label);

  static ItemKind fromStorage(String value) {
    for (final k in ItemKind.values) {
      if (k.storageValue == value) return k;
    }
    throw ArgumentError('نوع صنف غير معروف: $value');
  }
}

/// صيغة العرض المعتمدة في القوائم (D-074/س-36): «الاسم (الكود)».
String itemDisplayLabel(String name, String sku) => '$name ($sku)';

/// مفتاح تفرد الكود (D-073): تقليم الفراغات الطرفية حصراً — بلا نزع
/// أصفار ولا ترتيب رقمي (قرارات أطراف D-063 خاصة بالتسلسل الرقمي للطرف
/// لا بكود صنف متنوع).
String itemSkuKey(String raw) => raw.trim();

/// مفتاح الفرادة المطبَّعة (س2 — موجة م8-1، بكلمة المالك «اوافق على
/// المنع»): توحيد الكتابة قبل فحص التكرار — لاسم الصنف واسم الوحدة
/// والباركود حصراً. «اسمنت» و«إسمنت» و«إسمنت» مفتاح واحد، و«قطعة»
/// و«قطعه» مفتاح واحد، والباركود المكتوب بأرقام عربية-هندية أو
/// لاتينية مفتاح واحد.
///
/// التركيب من منبعين قائمين لا ثالث لهما: تجريد العلامات غير المرئية
/// وتقليم الأطراف ([sanitizeFreeName] — D-170) ثم تطبيع البحث ذاته
/// ([normalizeArabicForSearch] — D-064/D-297: الهمزات والى/ي والتاء
/// المربوطة والتشكيل والتطويل وتوحيد الأرقام واللاتيني الصغير) —
/// فالبحث والفرادة يريان النص بعين واحدة، والمخزون لا يُكتب مطبَّعاً:
/// ما يحفظه الجدول كما كتبه صاحبه، والمفتاح أداة مقارنة لا كتابة.
String normalizedUniquenessKey(String raw) =>
    normalizeArabicForSearch(sanitizeFreeName(raw));

/// قائمة بيضاء كود الصنف (D-171 — س56 بلفظ المالك «أعتمد بكثرة على
/// الكود فلا بد منه عند الطباعة والإدخال والبحث»): حروف بأي لغة
/// (`\p{L}`: العربية واللاتينية) وأرقام (`\p{N}`) و `- _ .` حصراً —
/// بلا مسافات ولا فاصل مسار ولا محارف عرضية. الكود مفتاح يُطبع ويُبحث
/// ويُفرز فالتشابهات الخادعة (`Z-100` مقابل `Z_100` مقابل «Z 100») لا
/// مكان لها فيه، وفاصل المسار `/` علّته حية موثقة (س-154/D-152).
///
/// D-174 (الدفعة 20): القائمة ذاتها امتدت لرقم الطرف فصار المنبع
/// مشتركاً `isValidCodeToken` في party.dart — وهنا التفويض إليه كي
/// تبقى وحدة القائمة بين الحقلين مضمونة بمنبع واحد لا بمضاعفة.
bool isValidItemSku(String sku) => isValidCodeToken(sku);

/// حقول الصنف القابلة للبحث الجامع (س-38، D-064 نفسه): الاسم والكود
/// والتصنيف — والتطبيع العربي للبحث حصراً دالة الأطراف النقية ذاتها.
///
/// س-132 (دفعة 10): خانة بحث بنود الفواتير تطابق الاسم والكود
/// **والباركود** — القائمة اختيارية فلا يتغير سلوك البحث القائم حيثما
/// لم تُمرَّر باركودات.
class ItemSearchFields {
  final String name;
  final String sku;
  final String category;

  /// رموز الباركود المرتبطة بالصنف — مطابقة حرفية مقلمة (تفرد الجدول
  /// F-035) بلا تطبيع عربي: الرموز لاتينية/رقمية بقارئ الآلة.
  final List<String> barcodes;

  /// IT-4 (س345 — م8-2): الحقول مطبَّعة سلفاً (بنيت بـ[normalized])
  /// — فمقارناتها بلا تطبيع مكرر (التطبيع تطابق حتمي: تكراره ذاتي
  /// النتيجة فلا انفصام بين الفهرس والمسار القائم).
  final bool preNormalized;

  const ItemSearchFields({
    required this.name,
    required this.sku,
    this.category = '',
    this.barcodes = const [],
    this.preNormalized = false,
  });

  /// IT-1/IT-4 (س345 — م8-2): الفهرس المطبَّع — النسخة تُبنى **مرة
  /// عند التحميل** فتُقارن [matchesQuery] قيمها كما هي بلا تطبيع
  /// بكل ضغطة مفتاح (تطبيع الاستعلام وحده يبقى بكل نداء — نص
  /// المستخدم كلمة قليلة)، وعشرات آلاف الأصناف تُمسح مسحاً رخيصاً
  /// بلا إعادة عمل غالٍ بكل نداء. النقية الخام تبقى للمسار القائم
  /// كما هي حرفاً.
  ItemSearchFields normalized() => preNormalized
      ? this
      : ItemSearchFields(
          name: normalizeArabicForSearch(name),
          sku: normalizeArabicForSearch(sku),
          category: normalizeArabicForSearch(category),
          barcodes: [
            for (final b in barcodes) normalizeArabicForSearch(b.trim()),
          ],
          preNormalized: true,
        );

  String get _nameN => preNormalized ? name : normalizeArabicForSearch(name);
  String get _skuN => preNormalized ? sku : normalizeArabicForSearch(sku);
  String get _categoryN =>
      preNormalized ? category : normalizeArabicForSearch(category);

  List<String> get _barcodeNs => preNormalized
      ? barcodes
      : [
          for (final b in barcodes) normalizeArabicForSearch(b.trim()),
        ].where((b) => b.isNotEmpty).toList(growable: false);

  /// مطابقة «كلمات متفرقة تلتقي» (D-064): كل كلمة مكتوبة تجد موضعها في
  /// الاسم أو الكود أو التصنيف أو الباركود بأي ترتيب — «زيت 100» تجيء
  /// بـ«زيت محلي (100)» فيكفي. الخانة الفارغة تجيء بالجميع.
  bool matchesQuery(String query) {
    final tokens = query
        .split(RegExp(r'\s+'))
        .map(normalizeArabicForSearch)
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) return true;
    final nameN = _nameN;
    final skuN = _skuN;
    final categoryN = _categoryN;
    // D-297 (س275): الرموز توحَّد بالتطبيع ذاته — فالباركود المكتوب
    // بأرقام عربية-هندية يجد رمزه اللاتيني، والباقي حرفي مقلم كما كان
    // (تفرد الجدول F-035 — واللوحة من لوحات المفاتيح لا من القارئ وحده).
    final barcodeNs = _barcodeNs;
    for (final token in tokens) {
      var hit = nameN.contains(token) ||
          skuN.contains(token) ||
          categoryN.contains(token);
      if (!hit && barcodeNs.isNotEmpty) {
        for (final b in barcodeNs) {
          if (b.contains(token)) {
            hit = true;
            break;
          }
        }
      }
      if (!hit) return false;
    }
    return true;
  }

  /// ن-55 (س345 — م8-2): حقول الترتيب تشمل **الباركودات** — فالرمز
  /// المكتوب يضع صنفه أول النتائج (درجته كانت صفر فلا يظهر بأول
  /// خمسة أصلاً)، والدرجة بالتطبيع ذاته فاللوحتان أخوان.
  List<String> rankingFields() => [
        _nameN,
        _skuN,
        _categoryN,
        ..._barcodeNs,
      ];
}

/// س-132: مطابقة رمز باركود **كامل** يجلب الصنف مباشرة — قارئ
/// البلوتوث يكتب الرمز فيفوز الصنف بلا لفّة قوائم. يعيد معرّف الصنف أو
/// null — المطابقة الحرفية المقلمة حصراً (تفرد جدول الباركود F-035).
int? itemIdByExactBarcode(
  String query,
  Map<int, List<String>> barcodesByItem,
) {
  // D-297 (س275): المطابقة الكاملة تقبل أي لوحة مفاتيح — توحيد الأرقام
  // العربية-الهندية بالطرفين قبل المطابقة (تفرد F-035 قائم).
  final q = normalizeArabicForSearch(query.trim());
  if (q.isEmpty) return null;
  for (final entry in barcodesByItem.entries) {
    for (final b in entry.value) {
      if (normalizeArabicForSearch(b.trim()) == q) return entry.key;
    }
  }
  return null;
}

/// صورة صنف قائم للتحقق والفهرسة — بلا أي اعتماد تخزين أو واجهة.
class ExistingItem {
  final int id;
  final String sku;
  final String name;
  final bool isActive;

  const ExistingItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.isActive,
  });

  /// مفتاح التفرد الحرفي بعد تقليم الفراغات (D-073).
  String get skuKey => itemSkuKey(sku);

  /// العرض المعتمد «الاسم (الكود)» — تحمله رسائل الرفض تري صاحبها (س-36).
  String get displayLabel => itemDisplayLabel(name, sku);
}

/// مسودة صنف كما تخرج من نموذج الإدخال قبل التحقق — قيم خام غير مقلمة.
class ItemDraft {
  final String sku;
  final String name;
  final String category;

  /// good / service في م1 (التجميعي م2 — F-034).
  final ItemKind kind;

  /// معرّف الوحدة الأساسية — إلزامي (F-031: تُختار من قائمة الوحدات،
  /// والصفر أو السالب يعني «لم تُختر»).
  final int baseUnitId;

  /// الأسعار بوحدات صغرى صحيحة حصراً (س7) — الصفر مشروع «بلا سعر بعد»،
  /// والسالب مرفوض (س6: لا سعر سالب).
  final int purchasePriceMinor;
  final int salePriceMinor;

  /// عملة السعر — معبأة مسبقاً بالعملة الأساسية ولا تصل التخزين صفراً
  /// (D-066 الاصطلاح؛ القيمة 1 هي الأساسية D-017 حتى تُبنى جدول
  /// العملات في دفعته).
  final int currencyId;

  const ItemDraft({
    required this.sku,
    required this.name,
    this.category = '',
    required this.kind,
    required this.baseUnitId,
    this.purchasePriceMinor = 0,
    this.salePriceMinor = 0,
    this.currencyId = 1,
  });
}

/// أخطاء التحقق — أنواع محمولة بيانات لا رسائل جاهزة: الواجهة وحدها
/// تقرر الصياغة المعروضة (فصل المجال عن العرض).
sealed class ItemValidationError {
  const ItemValidationError();
}

/// بلا اسم — الاسم إلزامي وحده (س-36، نمط س-29).
class ItemNameRequired extends ItemValidationError {
  const ItemNameRequired();
}

/// بلا كود — الكود إلزامي (F-030) وهو الأساس الذي يُنادى به الصنف (D-073).
class ItemSkuRequired extends ItemValidationError {
  const ItemSkuRequired();
}

/// كود مكرر — يحمل الكود المكرر وعرض الصنف القائم:
/// «الكود 101 مستخدم للصنف: زيت (101)» (س-36).
class ItemSkuTaken extends ItemValidationError {
  final String duplicateSku;
  final String existingLabel;

  const ItemSkuTaken(this.duplicateSku, this.existingLabel);
}

/// اسم صنف يطابق بعد التوحيد اسماً قائماً (س2 — موجة م8-1؛ كانت
/// حرفية بـD-074): «احمد» و«أحمد» تكرار يُرفض الآن.
class ItemNameTaken extends ItemValidationError {
  final String existingLabel;

  const ItemNameTaken(this.existingLabel);
}

/// بلا وحدة أساسية — الوحدة إلزامية بالاختيار من قائمة الوحدات (F-031).
class ItemUnitMissing extends ItemValidationError {
  const ItemUnitMissing();
}

/// عملة تصل صفراً أو سالباً (D-066: لا فراغ للعملة بل تعبئة الافتراضية).
class ItemCurrencyMissing extends ItemValidationError {
  const ItemCurrencyMissing();
}

/// سعر سالب مُدخل — الشراء أو البيع (س6: لا سعر سالب؛ والصفر مشروع).
class ItemPriceInvalid extends ItemValidationError {
  const ItemPriceInvalid();
}

/// اسم صنف يحمل محارف تحكم خفية (D-170) — مرفوض برسالة عربية واضحة.
class ItemNameControlChars extends ItemValidationError {
  const ItemNameControlChars();
}

/// كود خارج القائمة البيضاء (D-171) — يحمل الكود المرفوض ليُعرض.
class ItemSkuInvalidFormat extends ItemValidationError {
  final String sku;

  const ItemSkuInvalidFormat(this.sku);
}

/// IT-3 (س345 — م8-2): تجاوز طول الحقل — الاسم أو الكود أو الفئة
/// فوق حده المقترح (حدود سخية تحرس الشطط واللصق المتضخم لا المعنى).
class ItemNameTooLong extends ItemValidationError {
  const ItemNameTooLong();
}

class ItemSkuTooLong extends ItemValidationError {
  const ItemSkuTooLong();
}

class ItemCategoryTooLong extends ItemValidationError {
  const ItemCategoryTooLong();
}

/// IT-3: سعر فوق السقف — 10^12 وحدة صغرى: حارس الخانة الزائدة
/// (15000 بدل 1500 بنقرة سهو) لا حد معنى اقتصادي.
class ItemPriceAboveCeiling extends ItemValidationError {
  const ItemPriceAboveCeiling();
}

/// فهرس التفرد للأصناف القائمة: بالكود الحرفي بعد تقليم الفراغات حصراً
/// (D-073) وبالاسم **المطبَّع** بعد توحيد الكتابة (س2 — موجة م8-1:
/// «احمد» و«أحمد» صنف واحد لا اثنان؛ كانت حرفية بـD-074 قبل س2).
class ItemUniquenessIndex {
  final Map<String, ExistingItem> _bySku;
  final Map<String, ExistingItem> _byNormalizedName;

  const ItemUniquenessIndex._(this._bySku, this._byNormalizedName);

  factory ItemUniquenessIndex.build(Iterable<ExistingItem> items) {
    final bySku = <String, ExistingItem>{};
    final byName = <String, ExistingItem>{};
    for (final item in items) {
      // أول صنف يفوز بالفهرسة — الفهرس أداة تحقق لا إصلاح تاريخ؛
      // المتكرر بعد التطبيع ببيانات قائمة قبل س2 يُكشف بفحص سلامة
      // البيانات (م8-1) ويُعالج بكلمة المالك، لا يُسكَت هنا.
      bySku.putIfAbsent(item.skuKey, () => item);
      final nameKey = normalizedUniquenessKey(item.name);
      if (nameKey.isNotEmpty) byName.putIfAbsent(nameKey, () => item);
    }
    return ItemUniquenessIndex._(bySku, byName);
  }

  ExistingItem? bySkuKey(String rawSku) => _bySku[itemSkuKey(rawSku)];

  /// البحث بالاسم بعد توحيد الكتابة (س2) — لا بالحرف المجرد.
  ExistingItem? byNormalizedName(String rawName) =>
      _byNormalizedName[normalizedUniquenessKey(rawName)];
}

/// التحقق قبل الحفظ (س-36/س-39) — يعيد قائمة الأخطاء (فارغة = سليم).
///
/// - [excludeItemId] للتعديل: يستثني الصنف من فحص التكرار ضد نفسه.
/// - الكود لا يعدل بعد الحفظ أصلاً (D-073) فمصدره في التعديل يظل كما هو
///   والبطاقة تقفل حقلَه — كما الرقم في الأطراف (س-32).
/// - المعطل يبقى في الفهرس: التعطيل لا يحذف أصلاً (س-40) فاسمه وكوده
///   محجوزان ما دام الصف حياً.
List<ItemValidationError> validateItemDraft(
  ItemDraft draft, {
  required ItemUniquenessIndex existing,
  int? excludeItemId,
}) {
  final errors = <ItemValidationError>[];
  final name = sanitizeFreeName(draft.name);
  // IT-3 (س345 — م8-2): الكود والفئة ينقّيان كالاسم — العلامات غير
  // المرئية (D-170) تُجرَّد فلا يرفض قائمةُ بيضاءٍ كوداً غباره لصقُه
  // خفي، ولا يسكن الفئةَ ما لا يُرى.
  final sku = sanitizeFreeName(draft.sku);
  final category = sanitizeFreeName(draft.category);

  if (name.isEmpty) errors.add(const ItemNameRequired());
  if (name.isNotEmpty && freeNameHasControlChars(name)) {
    errors.add(const ItemNameControlChars());
  }
  if (category.isNotEmpty && freeNameHasControlChars(category)) {
    errors.add(const ItemNameControlChars());
  }
  if (sku.isEmpty) errors.add(const ItemSkuRequired());
  if (draft.baseUnitId <= 0) errors.add(const ItemUnitMissing());
  if (draft.currencyId <= 0) errors.add(const ItemCurrencyMissing());
  if (draft.purchasePriceMinor < 0 || draft.salePriceMinor < 0) {
    errors.add(const ItemPriceInvalid());
  }
  // IT-3: السقف — الخانة الزائدة لا المعنى الاقتصادي (راجع الثوابت
  // أعلاه بسقفها المقترح بكلمة المالك قابلة التعديل).
  if (draft.purchasePriceMinor > kMaxItemPriceMinor ||
      draft.salePriceMinor > kMaxItemPriceMinor) {
    errors.add(const ItemPriceAboveCeiling());
  }
  // IT-3: حدود الأطوال المقترحة — الاسم والفئة على الجديد والقائم
  // سواء (حقل عرض لا هوية)، والكود على الجديد أو المتغير حصراً
  // (نمط استثناء D-171: الكود القائم غير المتغير لا يُحبس به تعديلُ
  // اسمِ صنف قديم).
  if (name.length > kItemNameMaxLength) {
    errors.add(const ItemNameTooLong());
  }
  if (category.length > kItemCategoryMaxLength) {
    errors.add(const ItemCategoryTooLong());
  }

  if (sku.isNotEmpty) {
    final holder = existing.bySkuKey(sku);
    // D-171: القائمة البيضاء تُفرض على الكود الجديد أو المتغير حصراً —
    // والكود القائم غير المتغير يمر كما هو (الاستثناء الذاتي نمط D-153)
    // فلا يُحبس تعديلُ اسم صنف قديم على كودِ ما قبل D-171؛ وإن غيّره
    // فالكود الجديد بقواعد القائمة البيضاء كاملة.
    final unchangedSelf = holder != null && holder.id == excludeItemId;
    if (!unchangedSelf && !isValidItemSku(sku)) {
      errors.add(ItemSkuInvalidFormat(sku));
    }
    // IT-3: طول الكود على الجديد أو المتغير حصراً (نمط D-171 ذاته).
    if (!unchangedSelf && sku.length > kItemSkuMaxLength) {
      errors.add(const ItemSkuTooLong());
    }
    if (holder != null && holder.id != excludeItemId) {
      errors.add(ItemSkuTaken(sku, holder.displayLabel));
    }
  }
  if (name.isNotEmpty) {
    final holder = existing.byNormalizedName(name);
    if (holder != null && holder.id != excludeItemId) {
      errors.add(ItemNameTaken(holder.displayLabel));
    }
  }
  return errors;
}

/// صورة وحدة قائمة للتحقق — المقياس الوحيد في م1: الاسم الحرفي فريد
/// (D-074) ولا وحدة بلا اسم (F-031).
class ExistingUnit {
  final int id;
  final String name;
  final bool isActive;

  const ExistingUnit({
    required this.id,
    required this.name,
    required this.isActive,
  });
}

/// بلا اسم للوحدة — إضافة وحدة باسم فارغ مرفوضة (س-41/F-031).
class UnitNameRequired extends ItemValidationError {
  const UnitNameRequired();
}

/// اسم وحدة يطابق بعد التوحيد اسماً قائماً (س2 — موجة م8-1؛ كانت
/// حرفية بـD-074) — يحمل عرض الوحدة القائمة.
class UnitNameTaken extends ItemValidationError {
  final String existingName;

  const UnitNameTaken(this.existingName);
}

/// فهرس أسماء الوحدات المطبَّع (س2 — موجة م8-1) — المعطل غير موجود في
/// الوحدات: م1 إضافة حصراً بلا تعطيل (قرار D-075: البساطة لا تضيف
/// مساراً لا يستخدم).
class UnitUniquenessIndex {
  final Map<String, ExistingUnit> _byNormalizedName;

  const UnitUniquenessIndex._(this._byNormalizedName);

  factory UnitUniquenessIndex.build(Iterable<ExistingUnit> units) {
    final byName = <String, ExistingUnit>{};
    for (final unit in units) {
      final nameKey = normalizedUniquenessKey(unit.name);
      if (nameKey.isNotEmpty) byName.putIfAbsent(nameKey, () => unit);
    }
    return UnitUniquenessIndex._(byName);
  }

  /// البحث بالاسم بعد توحيد الكتابة (س2) — «قطعة» و«قطعه» وحدة واحدة.
  ExistingUnit? byNormalizedName(String rawName) =>
      _byNormalizedName[normalizedUniquenessKey(rawName)];
}

/// التحقق قبل إضافة وحدة (س-41، والتفرد مطبَّع بس2 — موجة م8-1) —
/// اسم مقلم غير فارغ وفريد بعد توحيد الكتابة.
List<ItemValidationError> validateUnitName(
  String rawName, {
  required UnitUniquenessIndex existing,
}) {
  final errors = <ItemValidationError>[];
  final name = rawName.trim();
  if (name.isEmpty) {
    errors.add(const UnitNameRequired());
  } else {
    final holder = existing.byNormalizedName(name);
    if (holder != null) {
      errors.add(UnitNameTaken(holder.name));
    }
  }
  return errors;
}
