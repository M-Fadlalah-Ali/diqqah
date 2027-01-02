/// D-284 (س272): حقل الصنف الموحّد — مدخل واحد لكل المستندات الأربعة
/// (البيع والشراء والطلب وعرض السعر — وفاء توحيد D-257 الذي نقصته
/// الطلبات والعروض بلا بحث أصلاً).
///
/// بكلمة المالك («أمران أريد إزالتهما من الفاتورة: الأول: الاقتراحات
/// المسبقة للأصناف، فقد رأيت أنها تستهلك المساحة ولا تقدم فائدة تذكر،
/// والثاني: حقل البحث السريع المستقل بنفسه، أريد دمج خصائصه كاملة في
/// حقل إدخال الصنف») وبموافقته على التفاصيل: **لا اقتراحات مسبقة
/// بالفراغ أبداً** (كانت س237 تعرض الخمسة الأوائل من أول نظرة)، و
/// **النتائج المصغرة أثناء الكتابة حصراً** (خمسة صفوف + «عرض الكل»
/// + صف الإضافة الفورية آخراً)، و**المنتقي ملء الشاشة** للاختيار
/// المتعدد يفتح مفلتراً بالنص المدخل، وسلوك Enter الموحد: الباركود
/// الكامل يضيف السطر مباشرة (س-132 باقٍ حرفه)، والمطابق الوحيد يضاف
/// مباشرة، والمتعدد يفتح المنتقي مفلتراً — والترتيب بخيار الإعدادات
/// الموحد (D-283) والمطابقة بتطبيع المجال القائم (ItemSearchFields).
///
/// والمنتقي (ItemPickerSheet) يحمل الصبّ الجماعي (س225/D-274) بعقده
/// حرفاً: الإضافة بحقول كمية فارغة يملؤها المستخدم (بلا كمية افتراضية)
/// بترتيب الاختيار، والتحديد باللمس الطويل والنقر بعده.
library;

import 'package:flutter/material.dart';
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'item_images.dart';
import 'item_media.dart';
import 'l10n/app_strings.dart';

/// س501 (IT-4): هل يبدو المدخل باركوداً؟ — أرقام حصراً وطول ≥ 8 (عتبة
/// المراجعة): قارئ المسح يكتب رقمه كاملاً، والاسم/الكود الذي يكتبه
/// المستخدم بيده لا يأتي رقماً خالصاً بهذا الطول. مسودة الإضافة
/// التلقائية: لا يُضاف صنفٌ بتطابق جزئي فوق مدخلٍ يبدو باركوداً غير
/// مرتبط — فالمنتقي يعرضه ويختار صاحبه بعينه (بكلمة المراجعة).
bool queryLooksLikeBarcode(String q) =>
    q.length >= 8 && RegExp(r'^[0-9]+$').hasMatch(q);

/// حقل بحث الصنف الموحد داخل سطر مستند — يُعرض حين السطر بلا صنف
/// (حالة الاختيار)، فإذا ثبت الصنف تولت الشاشة عرضه المثبت (بطاقته
/// وزر تغييره) — فهذا المكون للبحث والاختيار وحده.
class ItemSearchField extends StatelessWidget {
  /// متحكم النص (سطر المستند itemQuery) — يملؤه المستخدم بحثاً.
  final TextEditingController controller;

  /// قائمة الأصناف النشطة المرشَّحة (الشاشة صفّتها بما يلزمها).
  final List<Item> items;

  /// باركودات الأصناف (س-132) — قد تمر فارغة حيث لا مسح.
  final Map<int, List<String>> barcodesByItem;

  /// خيار الترتيب الموحد من الإعدادات (D-283).
  final SearchResultOrder order;

  /// لسان المعلومات تحت كل نتيجة (المتاح والسعر — بلسان الشاشة).
  final String Function(Item item) subtitleOf;

  /// اختيار صنف — prepareNext صادق بمسار Enter حصراً (D-235: Enter
  /// يثبت وينتقل ويجهز السطر التالي) وكاذب بمسار النقر.
  final void Function(Item item, bool prepareNext) onSelected;

  /// صبّ المحدد من المنتقي أسطراً (D-274: كمية فارغة بلا افتراض).
  final void Function(List<int> itemIds) onMultiSelected;

  /// الإضافة الفورية (D-286): تفتح بطاقة الصنف الكاملة معبأة الاسم —
  /// null يعطل الصف (لا إضافة فورية).
  final Future<int?> Function(String typedName)? onQuickCreate;

  /// IT-1/IT-4 (س345 — م8-2): فهرس البحث المطبَّع المبني مرة عند تحميل
  /// الأصناف — null يبقي المسار القائم حرفاً (تطبيع بكل نداء).
  final ItemSearchIndex? searchIndex;

  /// السطر الحر نافذ؟ (سياسة البيع س237) — يعرض صفه حينئذ.
  final bool freeLineAllowed;

  /// إدراج سطر حر بالنص المدخل (س237 D-235 بنمطه).
  final void Function(String typedName)? onFreeLine;

  /// الكتابة تغيّر حالة الشاشة الأم (setState) فترى النتائج المصغرة
  /// — الشاشة تملك الحالة وهذا الحقل يقرأها (نمط س237 القائم).
  final VoidCallback onQueryChanged;

  const ItemSearchField({
    super.key,
    required this.controller,
    required this.items,
    required this.barcodesByItem,
    required this.order,
    required this.subtitleOf,
    required this.onSelected,
    required this.onMultiSelected,
    required this.onQueryChanged,
    this.onQuickCreate,
    this.freeLineAllowed = false,
    this.onFreeLine,
    this.searchIndex,
  });

  /// حقول بحث الصنف — من الفهرس إن حضر (مطبَّعة سلفاً) وإلا نقية كما
  /// كانت (المسار القائم حرفاً).
  ItemSearchFields _fieldsOf(Item it) => searchIndex?.fieldsOf(it) ??
      ItemSearchFields(
        name: it.name,
        sku: it.sku,
        category: it.category ?? '',
        barcodes: barcodesByItem[it.id] ?? const [],
      );

  /// المطابقة الموحدة — تطبيع المجال القائم (الاسم والكود والتصنيف
  /// والباركود) ثم الترتيب بخيار الإعدادات.
  List<Item> _matches(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final indexed = searchIndex != null;
    final filtered = items.where((it) => _fieldsOf(it).matchesQuery(q));
    // ن-55 (س345 — م8-2): حقول الترتيب تشمل الباركودات — فالرمز
    // المكتوب يضع صنفه أول النتائج (كانت درجته صفراً فلا يظهر بأول
    // خمسة أصلاً) — وIT-4: الفهرس الحاضر مقارنته بلا تطبيع مكرر.
    return orderSearchResults(
      results: filtered,
      order: order,
      query: q,
      fieldsOf: (it) => _fieldsOf(it).rankingFields(),
      fieldsPreNormalized: indexed,
      nameOf: (it) => it.name,
      numberOf: (it) => it.sku,
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = controller.text.trim();
    // D-284: الفراغ بلا اقتراحات مسبقة أبداً — الحقل نظيف لا يزاحم
    // النموذج بلا كتابة (الاقتراحات الملغاة كانت تستهلك المساحة
    // «ولا تقدم فائدة تذكر» بلفظ المالك).
    final matches = query.isEmpty ? const <Item>[] : _matches(query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // س237 (درس الجذر): النتائج فوق الحقل لا تحته — فحقل بقاع
        // النموذج يجعل ما تحته خارج الطية.
        if (query.isNotEmpty) ...[
          for (final it in matches.take(5))
            ListTile(
              key: ValueKey('item_suggest_${it.id}'),
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
              leading: ItemImageBox(
                imagePath: it.imageThumb,
                itemName: it.name,
                size: 36,
              ),
              title: Text(
                '${it.sku} ${it.name}'
                '${it.kind == 'service' ? S.serviceSuffix : it.kind == 'bundle' ? S.assemblySuffix : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(subtitleOf(it),
                  style: Theme.of(context).textTheme.bodySmall),
              onTap: () => onSelected(it, false),
            ),
          if (matches.isEmpty)
            Padding(
              key: const ValueKey('item_suggest_empty'),
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(S.partiesNoSearchResults,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          // «عرض الكل» — بوابة المنتقي ملء الشاشة مفلتراً بالنص.
          ListTile(
            key: const ValueKey('item_view_all'),
            dense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
            leading: const Icon(Icons.grid_view_outlined),
            title: Text(S.viewAllResults),
            onTap: () => _openPicker(context, query),
          ),
          // السطر الحر (إن نافذ) — خياره القائم بلسانه القائم.
          if (freeLineAllowed && onFreeLine != null)
            ListTile(
              key: const ValueKey('item_free_line'),
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
              leading: const Icon(Icons.notes_outlined),
              title: Text(S.insertFreeLine),
              onTap: () => onFreeLine!(query),
            ),
          // الإضافة الفورية (D-286) — آخر الصفوف دوماً: يظهر بلا
          // نتائج وبوجودها معاً (التسمية الأخرى لصنف موجود لا تنفي
          // قصد إنشاء صنف جديد).
          if (onQuickCreate != null)
            ListTile(
              key: const ValueKey('item_create_new'),
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
              leading: const Icon(Icons.add_circle_outline),
              title: Text(S.createItemAsNew(query)),
              onTap: () => _quickCreate(context, query),
            ),
          const SizedBox(height: 4),
        ],
        TextField(
          key: const ValueKey('item_search_field'),
          controller: controller,
          decoration: InputDecoration(
            // س270 (D-270): بلا وسم مستقل فوق الحقل (تلميح لا وسم —
            // س237 حرفه) وتلميح التمكين Tooltip على أيقونة العدسة.
            hintText: S.quickSearchNameCodeBarcode,
            prefixIcon: Tooltip(
              message: S.itemSearchHelper,
              child: const Icon(Icons.search),
            ),
            // س-132 باقٍ حرفه: زر المسح بكاميرا الجوال حيث يدعمها.
            suffixIcon: supportsCameraScan
                ? IconButton(
                    tooltip: S.clearBarcode,
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: () => _scan(context),
                  )
                : null,
          ),
          onChanged: (_) => onQueryChanged(),
          onSubmitted: (_) => _onSubmitted(context),
        ),
      ],
    );
  }

  /// Enter الموحد (D-284): الباركود الكامل يضيف مباشرة (س-132)،
  /// والمطابق الوحيد يضاف مباشرة (prepareNext — D-235)، والمتعدد
  /// يفتح المنتقي مفلتراً، وبلا مطابقة يفتح الإضافة الفورية (إن
  /// نافت) — فلا Enter يضيع أبداً بلا أثر مرئي.
  Future<void> _onSubmitted(BuildContext context) async {
    final q = controller.text.trim();
    if (q.isEmpty) return;
    final exact = itemIdByExactBarcode(q, barcodesByItem);
    if (exact != null) {
      for (final it in items) {
        if (it.id == exact) {
          onSelected(it, true);
          return;
        }
      }
    }
    final matches = _matches(q);
    if (matches.isEmpty) {
      // س-132 باقٍ حرفه: الرمز المُرسل غير المرتبط برسالته الحرفية —
      // قارئ البلوتوث يكتب فيرى السبب لا صمتاً (صف الإضافة الفورية
      // باقٍ باللوحة لمن أراد البطاقة بضغطة).
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(S.barcodeNotLinked)));
      return;
    }
    // س501 (IT-4): مدخلٌ يبدو باركوداً (أرقام خالصة بطول مسح) لا يُضاف
    // بتطابقه الجزئي بصمت — مسحٌ لرمز غير مرتبط يمر بأسطر الاسم/الكود
    // فيضيف صنفاً آخر إلى المستند بلا علم صاحبه. المرشح يُعرض بالمنتقي
    // فيختاره بعينه أو يرى «غير مرتبط» بسببه.
    if (matches.length == 1 && !queryLooksLikeBarcode(q)) {
      onSelected(matches.first, true);
      return;
    }
    await _openPicker(context, q);
  }

  /// مسح باركود بكاميرا الجوال (س-132) — الرمز يكتب في الحقل ثم
  /// يسلك سلوك Enter ذاته.
  Future<void> _scan(BuildContext context) async {
    final code = await scanBarcode(context);
    if (code == null || !context.mounted) return;
    controller.text = code;
    await _onSubmitted(context);
  }

  /// الإضافة الفورية (D-286): البطاقة الكاملة وإعادة التحميل وتثبيت
  /// السطر كلها ملك الشاشة الأم — الحقل يستدعيها بالنص المدخل فقط
  /// فلا يقرأ قائمة قديمة بعد إعادة التحميل.
  Future<void> _quickCreate(BuildContext context, String typed) async {
    await onQuickCreate!(typed);
  }

  Future<void> _openPicker(BuildContext context, String query) async {
    final picked = await Navigator.of(context).push<List<int>>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ItemPickerSheet(
          items: items,
          barcodesByItem: barcodesByItem,
          order: order,
          subtitleOf: subtitleOf,
          initialQuery: query,
          searchIndex: searchIndex,
        ),
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      onMultiSelected(picked);
    }
  }
}

/// منتقي الأصناف ملء الشاشة — الاختيار المتعدد (س225 بعقده: لمسة
/// طويلة تدخل الوضع ثم النقر يحدد — ونقر بلا وضع يحدد ويدخل) ثم
/// الصبّ الجماعي (D-274: أسطر بكميات فارغة بترتيب الاختيار).
class ItemPickerSheet extends StatefulWidget {
  final List<Item> items;
  final Map<int, List<String>> barcodesByItem;
  final SearchResultOrder order;
  final String Function(Item item) subtitleOf;
  final String initialQuery;

  /// IT-1/IT-4 (س345 — م8-2): فهرس التحميل إن بناه المضيف.
  final ItemSearchIndex? searchIndex;

  const ItemPickerSheet({
    super.key,
    required this.items,
    required this.barcodesByItem,
    required this.order,
    required this.subtitleOf,
    this.initialQuery = '',
    this.searchIndex,
  });

  @override
  State<ItemPickerSheet> createState() => _ItemPickerSheetState();
}

class _ItemPickerSheetState extends State<ItemPickerSheet> {
  late final TextEditingController _query;
  final Set<int> _selected = <int>{};
  bool _selectMode = false;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  ItemSearchFields _fieldsOf(Item it) => widget.searchIndex?.fieldsOf(it) ??
      ItemSearchFields(
        name: it.name,
        sku: it.sku,
        category: it.category ?? '',
        barcodes: widget.barcodesByItem[it.id] ?? const [],
      );

  List<Item> get _matches {
    final q = _query.text.trim();
    if (q.isEmpty) return widget.items;
    final indexed = widget.searchIndex != null;
    final filtered = widget.items.where((it) => _fieldsOf(it).matchesQuery(q));
    // ن-55 (س345 — م8-2): الترتيب بالباركودات أيضاً — والمنتقي والحقل
    // بعين واحدة فالرمز أول القائمتين معاً.
    return orderSearchResults(
      results: filtered,
      order: widget.order,
      query: q,
      fieldsOf: (it) => _fieldsOf(it).rankingFields(),
      fieldsPreNormalized: indexed,
      nameOf: (it) => it.name,
      numberOf: (it) => it.sku,
    );
  }

  /// D-289 (س273): تسمية الزر بعدد المحدد — الواحد والاثنان بالتثنية
  /// وقواعد العدد العربية: 3–10 بجمع «أصناف» و11+ بمفرد المنصوب
  /// «صنفًا» (بمصطلح «صنف» اتساقاً مع واجهات التطبيق كلها).
  String _addSelectedLabel() {
    final n = _selected.length;
    if (n == 1) return S.addSelectedOne;
    if (n == 2) return S.addSelectedTwo;
    if (n >= 3 && n <= 10) return S.addSelectedFew(n);
    if (n >= 11) return S.addSelectedMany(n);
    return S.addSelected;
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.itemPickerTitle),
        actions: [
          TextButton(
            key: const ValueKey('item_picker_select_all'),
            onPressed: matches.isEmpty
                ? null
                : () => setState(() {
                      _selectMode = true;
                      for (final it in matches) {
                        _selected.add(it.id);
                      }
                    }),
            child: Text(S.selectAllResults),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              key: const ValueKey('item_picker_field'),
              controller: _query,
              autofocus: widget.initialQuery.isEmpty,
              decoration: InputDecoration(
                hintText: S.quickSearchNameCodeBarcode,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: S.cancelAction,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() => _query.clear());
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: matches.isEmpty
                ? Center(child: Text(S.partiesNoSearchResults))
                : ListView.builder(
                    itemCount: matches.length,
                    itemBuilder: (context, index) {
                      final it = matches[index];
                      final checked = _selected.contains(it.id);
                      return ListTile(
                        key: ValueKey('item_picker_row_${it.id}'),
                        leading: ItemImageBox(
                          imagePath: it.imageThumb,
                          itemName: it.name,
                          size: 40,
                        ),
                        title: Text('${it.sku} ${it.name}',
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(widget.subtitleOf(it),
                            style: Theme.of(context).textTheme.bodySmall),
                        trailing: (_selectMode || checked)
                            ? Icon(
                                checked
                                    ? Icons.check_box_outlined
                                    : Icons.check_box_outline_blank,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        // س225: النقر بلا وضع يحدد ويدخل، وبالوضع
                        // يقلب التحديد.
                        onTap: () => setState(() {
                          _selectMode = true;
                          if (!_selected.add(it.id)) {
                            _selected.remove(it.id);
                          }
                        }),
                        onLongPress: () => setState(() {
                          _selectMode = true;
                          _selected.add(it.id);
                        }),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            key: const ValueKey('item_picker_add'),
            onPressed: _selected.isEmpty
                ? null
                : () => Navigator.of(context).pop(_selected.toList()),
            icon: const Icon(Icons.playlist_add),
            // D-289 (س273 — بكلمة المالك «أبقِ العدد بذيل زر الإضافة
            // نفسه بدل السطر الباهت فوقه»): الزر يحمل العدد وحده فلا
            // سطر يزاحم القائمة — صفر معطل بتسمية «إضافة المحدد» الخالية.
            label: Text(_addSelectedLabel()),
          ),
        ),
      ),
    );
  }
}


/// IT-1/IT-4 (س345 — م8-2): فهرس بحث الأصناف المطبَّع — يبنيه المضيف
/// **مرة عند تحميل الأصناف** ([ItemSearchIndex.build]) فيمسح البحث
/// عشرات آلاف الأصناف بلا تطبيع بكل ضغطة مفتاح: الحقول مطبَّعة سلفاً
/// فالنداء مقارنة رخيصة. بلا فهرس يبقي المسار القائم حرفاً (تطبيع
/// بكل نداء) — فالميزة اختيارية لا مفروضة.
class ItemSearchIndex {
  final Map<int, ItemSearchFields> _fieldsById;

  const ItemSearchIndex._(this._fieldsById);

  factory ItemSearchIndex.build(
    List<Item> items,
    Map<int, List<String>> barcodesByItem,
  ) {
    return ItemSearchIndex._({
      for (final it in items)
        it.id: ItemSearchFields(
          name: it.name,
          sku: it.sku,
          category: it.category ?? '',
          barcodes: barcodesByItem[it.id] ?? const [],
        ).normalized(),
    });
  }

  /// حقول الصنف المطبَّعة — والغائب (صنف جديد بين تحميلين) يبنى الآن
  /// نقياً فيسلك المسار القائم بلا إنكار.
  ItemSearchFields fieldsOf(Item it) =>
      _fieldsById[it.id] ??
      ItemSearchFields(
        name: it.name,
        sku: it.sku,
        category: it.category ?? '',
      ).normalized();
}
