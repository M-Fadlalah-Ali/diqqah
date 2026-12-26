import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'desktop_shell.dart';
// س330: جسم حركة المادة القائم — وجه «حركة الصنف» أعلى البطاقة يعرضه
// ذاته فلا نسختين (عرف F-166).
import 'statement_views.dart' show ItemStockMovesBody;
import 'input_formatters.dart';
import 'item_images.dart';
import 'price_update_screen.dart';
import 'unit_groups_screen.dart';
import 'item_media.dart';
import 'item_crop_screen.dart';
import 'cost_mechanism_display.dart';
import 'empty_state.dart';
import 'list_display.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'dq_log.dart';
import 'session.dart';
import 'context_menu.dart';
import 'form_guard.dart';
import 'l10n/app_strings.dart';

/// شاشة الأصناف (F-030/F-031 — دفعة م1 الثانية، س-36..س-41).
///
/// - س-107 (دفعة 8/D-102): كل سطر في القائمة يعرض سعر البيع مفصولاً
///   (والصفر «بلا سعر بعد» لا يُعرض) — فتُقرأ القائمة عيناً السوق.
///
/// - القائمة تعرض الجميع بصيغة «الاسم (الكود)» مرتبة معجمياً بالاسم
///   (D-074) — والمعطّل بشارة لا يُخفى: إعادة التفعيل ممكنة متى شئت
///   (س-40)، وزر الحذف غير موجود أصلاً في أي بطاقة.
/// - البحث خانة واحدة جامعة (الاسم والكود والتصنيف) بكلمات متفرقة تلتقي
///   وتطبيع عربي في البحث فقط (D-064/س-38)، والنتيجة الفارغة رسالة لا
///   صمت (س-38).
/// - الوحدة الأساسية إلزامية بالاختيار (F-031): قائمة وحدات ينموها
///   المستخدم بنفسه من البطاقة (س-41) — وحدات التعبئة المتعددة م2
///   (F-032) والإدخال في م1 بالوحدة الأساسية فقط.
class ItemsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const ItemsScreen({super.key, required this.db});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  /// س408 (ج-1 — كتالوق §6): أزرار الكتابة تختفي من واجهة دور
  /// القراءة فقط (الآلية المزدوجة — والمحرك يرفض الكتابة وحده):
  /// زر إنشاء هذا السطح يغيب لصاحب الدور القارئ.
  /// س409 (ج-2): وزيادة — فعل الإنشاء الفعّال (الدور + الاستثناء)
  /// تدرجه: من لا يملك إنشاء الوحدة لا يرى زره (المحرك يرفضه
  /// وحده — الآلية المزدوجة).
  late final Future<bool> _writesBlocked = loadSession(widget.db)
      .then((s) =>
          (s?.isReadOnly ?? false) ||
          !(s?.allowsAction('items', kItemsCreateKey) ?? true));


  String _query = '';

  // ── س329 (مسار التجربة الموحد — الدفعة الثالثة): لوحة الشل ──
  // الأصناف ثاني سجلَي الدفعة التحاقاً بشل العمودين وبطاقة سجلها نموذج
  // تعديل (كالأطراف) فاللوحة تضمّن البطاقة القائمة بعينها — وكل تركيب
  // مفتاحُه جديد فلا بطاقة تُورّث حقول سابقتها، والحفظ المضمّن يعيد
  // المحفوظ نقياً من الجدول فلا حرس زور بعده.
  Item? _panelItem;

  /// بطاقة جديدة باللوحة — البطاقة الفارغة لاحقاً للإنشاء.
  bool _panelNew = false;

  /// مفتاح بطاقة اللوحة الحية — يُستبدل مع كل تركيب وبه يسأل السجل
  /// عن محتواها المتسخ قبل مغادرتها.
  GlobalKey<_ItemEditScreenState>? _panelFormKey;

  /// هل بطاقة اللوحة الحالية متسخة بمحتوى غير محفوظ؟ — سؤال البطاقة
  /// نفسها (د7/س316) لا صورة قديمة عندها.
  bool get _panelDirty =>
      _panelFormKey?.currentState?.hasUnsavedEdits ?? false;

  /// مغادرة بطاقة اللوحة المتسخة تُوقف على نافذة القرار (د7/س316
  /// بروحها المضمّنة) — والنظير القائم يغلق طريقه بنفسه (سياق
  /// PopScope) أما لوحة الشل فلا إغلاقاً أصلاً.
  Future<bool> _confirmPanelLeave() async {
    if (!_panelDirty) return true;
    return confirmDiscardDraftFormChoice(context);
  }

  /// الحفظ المضمّن بلوحة الشل — البطاقة تعيد المحفوظ نقياً من الجدول
  /// فيُركّبه السجل بطاقته القائمة (لا فارغة بعد الإنشاء).
  void _onPanelSaved(Item saved) {
    setState(() {
      _panelItem = saved;
      _panelNew = false;
      _panelFormKey = GlobalKey<_ItemEditScreenState>();
    });
  }

  /// د6 (س315 — التقسيم المتدرج للشاشات الناقصة): الحد المتدرج بنمط
  /// list_display.dart (س221/س223) — شحنة [kListDisplayPageSize] صفّاً
  /// ثم توسيع بضغطة ويصفر مع كل كتابة بحث جديدة فالبحث المنعش يبدأ
  /// من أعلى القائمة — والتدفق كامل كما هو والحد بناء واجهة حصراً.
  int _displayLimit = kListDisplayPageSize;

  // التدفق يُنشأ مرة واحدة لعمر الحالة لا عند كل بناء (علّة CI 2026-10-29
  // س23): تمرير تدفق جديد في build يعيد StreamBuilder الاشتراك عند كل إعادة
  // بناء فيحلّق الجلب والتحديث بلا نهاية — النمط الممنوع الموثق.
  late final Stream<List<Item>> _itemsStream =
      widget.db.select(widget.db.items).watch().map(
            (rows) => [...rows]..sort((a, b) => a.name.compareTo(b.name)),
          );

  Future<void> _openNewItem() async {
    // س329: فوق الحد البطاقة الجديدة باللوحة لا بشاشة منبثقة —
    // ومغادرة بطاقة متسخة تُوقف على نافذة القرار.
    if (diqqahDesktopShellActive(context)) {
      if (_panelNew) return;
      if (!await _confirmPanelLeave()) return;
      setState(() {
        _panelItem = null;
        _panelNew = true;
        _panelFormKey = GlobalKey<_ItemEditScreenState>();
      });
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemEditScreen(db: widget.db),
      ),
    );
  }

  Future<void> _openItem(Item item) async {
    // س329: فوق الحد يفتح الاختيار بطاقة المختار باللوحة (تضمين البطاقة
    // القائمة لا اختراع تفاصيل) — وعنده وأدنه الدفع بشاشة كاملة كما
    // كان حرفاً فلا موضع مختبر قائم يتحرك.
    if (diqqahDesktopShellActive(context)) {
      if (!_panelNew && _panelItem?.id == item.id) return;
      if (!await _confirmPanelLeave()) return;
      setState(() {
        _panelItem = item;
        _panelNew = false;
        _panelFormKey = GlobalKey<_ItemEditScreenState>();
      });
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemEditScreen(db: widget.db, existing: item),
      ),
    );
  }

  /// س329: جسم لوحة الشل — بديل الفراغ بلسانه قبل أول اختيار، فبطاقة
  /// جديدة فوق أمر الإنشاء، فبطاقة المختار القائمة (تضمين لا تعديل —
  /// أزرارها وأفعالها حرفاً) — والشريط المضمّن بلا رجوع.
  Widget _desktopPanelBody() {
    if (_panelItem != null) {
      return ItemEditScreen(
        key: _panelFormKey,
        db: widget.db,
        existing: _panelItem,
        embedded: true,
        onEmbeddedSaved: _onPanelSaved,
      );
    }
    if (_panelNew) {
      return ItemEditScreen(
        key: _panelFormKey,
        db: widget.db,
        embedded: true,
        onEmbeddedSaved: _onPanelSaved,
      );
    }
    return DiqqahEmptyState(
      icon: Icons.inventory_2_outlined,
      message: S.desktopShellPickItem,
    );
  }

  @override
  Widget build(BuildContext context) {
    // س329 (مسار التجربة الموحد): فوق حد م06 يسكن سجل الأصناف شلَّ سطح
    // المكتب — القائمة عموداً أول ولوحة البطاقة المختارة ثانياً — وعنده
    // وأدنه البنية القائمة كما هي حرفاً فلا موضع مختبر قائم يتحرك.
    final desktopShell = diqqahDesktopShellActive(context);
    final listBody = Column(
      children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              // س198 (م13 من تقرير فحص الواجهات وفق M3): كان الحقل
              // الوحيد بالشاشات السبع على OutlineInputBorder بينما
              // البقية على النمط الممتلئ الافتراضي، وعلى النص الإرشادي
              // وحده لا عنوان دائم — فتوحّد على نمط العائلة بعنوان
              // دائم وأيقونة البحث المسبقة الباقية كما هي.
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: S.itemsSearchHint,
                isDense: true,
              ),
              onChanged: (value) => setState(() {
                _query = value;
                // د6 (س315): بحث جديد فالحد المتدرج يصفر — البدء
                // من أعلى القائمة (عقد س223).
                _displayLimit = kListDisplayPageSize;
              }),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Item>>(
              stream: _itemsStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snapshot.data!;
                final visible = all
                    .where(
                      (i) => ItemSearchFields(
                        name: i.name,
                        sku: i.sku,
                        category: i.category ?? '',
                      ).matchesQuery(_query),
                    )
                    .toList();
                if (visible.isEmpty) {
                  // النتائج الفارغة برسالة لا بصمت (س-38) — د6 (س315):
                  // حالة الفراغ الحية (س225) بدل النص العائم — القرص
                  // الهويّي بأيقونة الحال واللسان القائم حرفاً.
                  return Center(
                    child: DiqqahEmptyState(
                      icon: all.isEmpty
                          ? Icons.inventory_2_outlined
                          : Icons.search_off,
                      message: all.isEmpty
                          ? S.itemsEmptyHint
                          : S.partiesNoSearchResults,
                    ),
                  );
                }
                // د6 (س315 — التقسيم المتدرج): شحنة [kListDisplayPageSize]
                // صفّاً ثم زر التوسيع بعدّاد الباقي (س221/س223) —
                // والتدفق كامل كما هو والحد بناء واجهة حصراً.
                final shown = listDisplayPage(visible, limit: _displayLimit);
                final remaining = visible.length - shown.length;
                return ListView.builder(
                  itemCount: shown.length + (remaining > 0 ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= shown.length) {
                      return listDisplayExpandButton(
                        context: context,
                        remaining: remaining,
                        onExpand: () => setState(
                            () => _displayLimit += kListDisplayPageSize),
                      );
                    }
                    final item = shown[index];
                    final kind = ItemKind.fromStorage(item.kind);
                    final category = item.category;
                    // س207 (بند 2): قائمة السياق الموحدة — فعالياتها
                    // القائمة حصراً بنمط الفواتير.
                    return RecordContextMenu(
                      actions: [
                        RecordContextAction(
                          label: S.itemsOpenItem,
                          icon: Icons.inventory_2_outlined,
                          onSelected: () => _openItem(item),
                        ),
                        copyIdAction(context, item.id),
                      ],
                      child: ListTile(
                        // س329: مفتاح الصف الموحد بنمط بطاقات السجلات
                        // المهاجرة (item_row_ — عرف س326/س327).
                        key: ValueKey('item_row_${item.id}'),
                        leading: Icon(
                          item.isActive
                              ? Icons.inventory_2_outlined
                              : Icons.inventory_2,
                        ),
                        title: Text(itemDisplayLabel(item.name, item.sku)),
                        subtitle: Text(
                          kind.label +
                              (category == null ? '' : ' · $category') +
                              // س-107: سعر البيع مفصولاً بجانب النوع.
                              (item.salePriceMinor > 0
                                  ? S.itemsSalePriceSuffix(
                                      formatMinorAmount(item.salePriceMinor))
                                  : ''),
                        ),
                        trailing: item.isActive
                            ? null
                            : Chip(
                                label: Text(S.itemsDisabledBadge),
                                visualDensity: VisualDensity.compact,
                              ),
                        onTap: () => _openItem(item),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
    return Scaffold(
      appBar: AppBar(
        title: Text(S.homeItemsNav),
        actions: [
          // الدفعة 27 (F-032/D-026): إدارة مجموعات التعبئة — قوالب
          // غير حصرية والمستخدم يعرّف وحداته ومستوياته الأعلى.
          IconButton(
            tooltip: S.unitGroupsTitle,
            icon: const Icon(Icons.layers_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => UnitGroupsScreen(db: widget.db),
                ),
              );
            },
          ),
          // الدفعة 23 (F-165/D-183): الترقية الجماعية للأسعار بالتصنيف —
          // معاينة قبل التنفيذ وفواتير التاريخ بلقطاتها سليمة.
          IconButton(
            tooltip: S.itemsBulkPriceUpdate,
            icon: const Icon(Icons.trending_up_outlined),
            onPressed: () {
              // القائمة تتغذى من watch() فتتجدد ذاتياً بعد الترقية
              // بلا إعادة تحميل يدوي (نمط الدفق الموثق أعلاه).
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => PriceUpdateScreen(db: widget.db),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FutureBuilder<bool>(
        future: _writesBlocked,
        builder: (fabContext, writes) =>
            (writes.data ?? false)
                ? const SizedBox.shrink()
                : FloatingActionButton.extended(
        onPressed: _openNewItem,
        icon: const Icon(Icons.inventory_2_outlined),
        label: Text(S.itemsAddItem),
      ),      ),
      // س326 (عقد الفواتير والطلبات): على العريض زر الإنشاء يقيم جهة
      // البداية فوق عمود القائمة (اليمين بالعربية) لا فوق لوحة البطاقة
      // — وعلى الضيّق موضعه القائم حرفاً (endFloat الافتراضي بلا مساس).
      floatingActionButtonLocation:
          desktopShell ? FloatingActionButtonLocation.startFloat : null,
      // س329: فوق الحد القائمة عمود الشل الأول ولوحة البطاقة ثانية
      // (التوسيط سقط بالهجرة بنص القرار) — وعنده وأدنه التوسيط القائم
      // حرفاً فلا موضع مختبر يتحرك.
      body: desktopShell
          ? DiqqahDesktopShell(
              master: listBody,
              detail: _desktopPanelBody(),
            )
          : DiqqahAdaptiveCenter(child: listBody),
    );
  }
}

/// بطاقة صنف — إضافة أو تعديل (F-030/F-031، س-36/س-39).
///
/// - الكود لا يقترح آلياً (D-073: كود الصنف كلمة المالك والباركود لا
///   تسلسل — عكس رقم الطرف المقترح)، ولا يعدل بعد الحفظ — الهوية الثابتة
///   (المعرف) بها ترتبط الفواتير لاحقاً.
/// - الاسم إلزامي وحده (س-36) ومنع تكراره الحرفي صارم (D-074).
/// - الوحدة الأساسية إلزامية بالاختيار من القائمة (F-031) — وإضافة وحدة
///   جديدة من البطاقة نفسها (س-41) تختار فوراً.
/// - الأسعار بوحدات صغرى صحيحة (س7)، والصفر «بلا سعر بعد» مشروع والسالب
///   مرفوض (س6). العملة معبأة بالأساسية ولا تُحفظ فارغة (D-066 الاصطلاح).
/// - التجميعي خارج الشريحة في م1 (F-034 م2) — بضاعة وخدمة حصراً.
class ItemEditScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final Item? existing;

  /// س329 (مسار التجربة الموحد — لوحة الشل): البطاقة مضمّنة بلوحة
  /// العمودين فوق الحد — لا رجوع بشريطها (الشل يملك التنقل) وحفظها
  /// وتعطيلها يبقيان باللوحة (لا رجوع pop) بل يُعاد المحفوظ نقياً
  /// لسجله فيُركّب — وعند القيمة الكاذبة (الشاشة الكاملة على الضيّق)
  /// البنية القائمة كما هي حرفاً.
  final bool embedded;

  /// الحفظ/التعطيل المضمّن يعيد السجل المحفوظ نقياً من الجدول —
  /// فبعد الإنشاء تُركّب بطاقة المحفوظ القائمة (لا فارغة تفقد أثر
  /// ما حُفظ للتو) وبعد التعديل تنعش بطاقته والقائمةُ تتحدث بالتدفق.
  final void Function(Item saved)? onEmbeddedSaved;

  /// D-286 (س272 — الإضافة الفورية): تعبئة مسبقة بالاسم من بحث
  /// المستند — يستدعيها محررو المستندات عند «إنشاء صنفاً جديداً»
  /// فتفتح البطاقة الكاملة نفسها بلا نموذج مكرر، والاسم معبأ.
  final String? prefillName;

  /// D-286: وسم العجالة — البطاقة المفتوحة من مستند تُوسم للمتابعة
  /// (فتحها وحفظها يسقط الوسم بقلم من أكملها بيده).
  final bool quickCreate;

  /// فواصل الاختبارات حصراً — الإنتاج يستدعي مسارات المنصة الحقيقية
  /// (image_picker/mobile_scanner) بلا قنوات في الاختبارات (نمط الحقن).
  final Future<List<int>?> Function({required bool fromCamera})? onPickSource;
  final Future<String?> Function()? onScanBarcode;

  const ItemEditScreen({
    super.key,
    required this.db,
    this.existing,
    this.prefillName,
    this.quickCreate = false,
    this.onPickSource,
    this.onScanBarcode,
    this.embedded = false,
    this.onEmbeddedSaved,
  });

  @override
  State<ItemEditScreen> createState() => _ItemEditScreenState();
}

/// صف وصفة التجميعي في المحرر — المكوّن وكميته وتكلفة الخدمة إن قُيمت
/// (F-034/F-212، الدفعة 28) — ومتحكماته تُصفّى مع الصف عند إزالته.
class _RecipeRow {
  int? itemId;
  final TextEditingController qty = TextEditingController();
  final TextEditingController cost = TextEditingController();

  _RecipeRow({this.itemId, String qty = '', String cost = ''}) {
    this.qty.text = qty;
    this.cost.text = cost;
  }

  void dispose() {
    qty.dispose();
    cost.dispose();
  }
}

class _ItemEditScreenState extends State<ItemEditScreen> {
  final _sku = TextEditingController();
  final _name = TextEditingController();
  final _category = TextEditingController();
  final _purchase = TextEditingController();
  final _sale = TextEditingController();

  /// الحد الأدنى المحدد — د6 (س175) المتابعات اليومية (س74/D-184):
  /// الفراغ بلا حد فلا متابعة، والموجب حصراً (الحرس بالتخزين).
  final _minQty = TextEditingController();

  /// س351 (بقايا م8 — خاتمة IC-11 بكلمة المالك الحرفية: «حقل يدخل
  /// فيه المستخدم الكمية وبعده قائمة منسدلة لتحديد الوحدة»): وحدة
  /// إدخال الحد — null يعني وحدة الصنف الأساسية، وقيمتها معرّف مستوى
  /// من مجموعة تعبئة الصنف (عامله معلوم فالتحويل للأساسية عند الحفظ
  /// ضربٌ صحيح صادق لا تخمين — والمعاينة اللحظية تعرضه D-102).
  int? _minQtyLevelId;

  /// س303 (D-310/D-312 — الموجة 6 الدفعة 3): آلية الكلفة السارية
  /// وكلفة الصنف المشتقة بها — قراءة عرض حصراً بلا إدخال يدوي
  /// (الوسطي الافتراضي المعتمد — D-310 بحرفه).
  CostMechanism _costMechanism = CostMechanism.average;
  int? _derivedCostMinor;
  late ItemKind _kind;
  int? _unitId;
  List<Unit> _units = const [];

  // ── وصفة التجميعي (F-034/F-212، الدفعة 28) ──
  /// مرشّحو المكونات: الأصناف النشطة بلا تجميعي (بضاعة أو خدمة حصراً —
  /// لا تداخل وصفة) وبلا الصنف ذاته.
  List<Item> _recipeCandidates = const [];

  /// صفوف الوصفة قبل الحفظ — المكوّن وكميته وتكلفة الخدمة إن قُيمت.
  final List<_RecipeRow> _recipeRows = [];

  // ── مجموعات التعبئة وأسعارها آلي (F-032/F-208، D-026/D-187) ──
  List<UnitGroup> _groups = const [];
  int? _unitGroupId;

  // ── س304 (الموجة 6 الدفعة 3/ب — D-305): تخصيص ضريبة الصنف ──
  /// النسب المفعلة للخيار — وبلا نسب معرّفة أصلاً يخفى الحقل كله
  /// (صدق العرض: لا واجهة ضريبة لمنشأة لم تعرّف نسباً — D-306).
  List<TaxRateRow> _taxRates = const [];

  /// تخصيص الصنف الجاري — null افتراض المنشأة (يتبع الإعدادات).
  int? _taxId;

  // ── س305 (الموجة 6 الدفعة 3/ج — D-308): أسعار الشرائح بالبطاقة ──
  /// الشرائح المفعلة — وبلا شرائح معرّفة أصلاً تُخفى الكتلة كلها
  /// (عرف D-306: بلا واجهة لمنشأة لم تعرّف شرائحها).
  List<PriceTierRow> _priceTiers = const [];

  /// متحكما التجاوز المطلق لكل شريحة — الفراغ اشتقاق من سعر الأساس
  /// بنسبتها (الوضع المختلط: «والبطاقة تتجاوز بسعر مطلق لصنفٍ بعينه»).
  final Map<int, TextEditingController> _tierOverrideCtrls = {};

  /// د4 (س312): الشريحة الافتراضية الجارية — لسانها بلسان «افتراضي»
  /// بدل نسبتها وعلامة ✅ يمين سعرها بكتلة الشرائح.
  int? _tierDefaultId;

  /// مربع «آلي» — افتراضه مفعّل (D-187): الوحدة الصغرى للكتابة
  /// والمستويات للقراءة تُشتق، وتعطيله يتاح كل الخانات.
  bool _priceAuto = true;
  List<UnitGroupLevel> _levels = const [];

  /// معرّف المستوى ← متحكما (بيع، شراء) — خانة مستقلة لكل مستوى.
  final Map<int, (TextEditingController, TextEditingController)>
      _levelPriceCtrls = {};

  /// العملة الأساسية حصراً حتى تُبنى جدول العملات (D-017/D-066 الاصطلاح).
  static const int _baseCurrencyId = 1;

  bool _saving = false;

  // ── صورة الصنف (س-123/س-124، D-120/D-121/D-125) ──
  /// معاينة الإدخال قبل الحفظ — لا ملف يُكتب إلا عند الحفظ فلا ملفات
  /// يتيمة عند الإلغاء (س-124).
  List<int>? _pendingOriginal;
  List<int>? _pendingThumb;
  bool _imageBusy = false;

  /// طلب حذف صورة قائمة (وضع التعديل) — ينفذ عند الحفظ مع مسح الملفين.
  bool _deleteImage = false;

  // ── الباركود (س-131/س-132، D-126) ──
  final _barcodeController = TextEditingController();

  /// رموز الصنف القائمة (وضع التعديل — من الجدول الجاهز F-035).
  List<ItemBarcode> _barcodes = const [];

  /// رموز الصنف الجديد قبل أول حفظ (وضع الإضافة) — تُفحص وتُدرج عند
  /// الحفظ فلا رمز يتيم لصنف لم يُحفظ.
  final List<String> _pendingBarcodes = [];

  /// س330 (تصور المالك المعتمد): خيارا وجه البطاقة — البطاقة افتراضاً
  /// بلا إعداد («لا داعي لإعداد خاص بالافتراضية — الكلفة نقرة») —
  /// و«حركة الصنف» نقرة تعرض الحركة القائمة مكان النموذج، والعودة
  /// نقرة تُعيد النموذج بمسودته سليمة (المتحكمات بحالتها فلا ضياع).
  bool _movesView = false;

  bool get _isEdit => widget.existing != null;

  /// د7/س316 (D-280): لقطة النقاوة — صورة محتوى النموذج القابل
  /// للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — النوع والوحدة والمجموعة
  /// والنسبة والآلي، وحقول البطاقة، وتجاوزات الشرائح وأسعار المستويات
  /// وصفوف الوصفة، والصورة المنتقاة والرموز المعلقة وطلب حذف الصورة
  /// (الرموز المحفوظة تُكتب فور إضافتها فخارج الصورة عمداً).
  String _serializeFormState() => [
        '$_kind|$_unitId|$_unitGroupId|$_taxId|$_priceAuto|$_deleteImage|'
        '$_minQtyLevelId',
        _sku.text,
        _name.text,
        _category.text,
        _purchase.text,
        _sale.text,
        _minQty.text,
        _barcodeController.text,
        for (final e in _tierOverrideCtrls.entries) '${e.key}:${e.value.text}',
        for (final e in _levelPriceCtrls.entries)
          '${e.key}:${e.value.$1.text}|${e.value.$2.text}',
        for (final row in _recipeRows)
          '${row.itemId}:${row.qty.text}:${row.cost.text}',
        'img:${_pendingOriginal?.length}:${_pendingThumb?.length}',
        'pendingBarcodes:${_pendingBarcodes.join(',')}',
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  /// س329: الوجه العام للسؤال — به يسأل سجل الشل بطاقة لوحته عن
  /// محتواها المتسخ قبل مغادرتها (لا صورة قديمة عندها).
  bool get hasUnsavedEdits => _hasUnsavedEdits;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    if (item != null) {
      _sku.text = item.sku;
      _name.text = item.name;
      _category.text = item.category ?? '';
      // مفصولاً (D-102): العرض والحفظ مفصولان — والصفر يبقى فارغاً.
      _purchase.text = item.purchasePriceMinor > 0
          ? groupDigits(item.purchasePriceMinor)
          : '';
      _sale.text =
          item.salePriceMinor > 0 ? groupDigits(item.salePriceMinor) : '';
      _minQty.text = item.minQty != null ? '${item.minQty}' : '';
      _kind = ItemKind.fromStorage(item.kind);
      _unitId = item.baseUnitId;
      _unitGroupId = item.unitGroupId;
      _priceAuto = item.priceAuto;
      // س304 (D-305): تخصيص الصنف القائم — null افتراض المنشأة.
      _taxId = item.defaultTaxId;
    } else {
      _kind = ItemKind.good;
      // D-286: تعبئة الاسم من بحث المستند — والباقي حقول مفتوحة
      // يراها المستخدم فيكملها في جلسته الأولى (علاج «الكسل» من المنبع).
      if (widget.prefillName != null && widget.prefillName!.trim().isNotEmpty) {
        _name.text = widget.prefillName!.trim();
      }
    }
    // د7/س316 (D-280 — حماية الفقدان): لقطة النقاوة عقب اكتمال
    // حمولات البطاقة كلها — فبعضها يبني متحكات قابلة للتحرير
    // (تجاوزات الشرائح وأسعار المستويات وصفوف الوصفة) فلا تُلتقط
    // قبلها وإلا حَرَسَت البطاقة النقية زوراً. الحمولات ذاتها
    // بأعدادها وترتيبها القائم — تجمع فتُرقب معاً لا متتابعة.
    Future.wait([
      _loadUnits(),
      _loadUnitGroups(),
      _loadRecipeCandidates(),
      // س304 (D-305/D-306): النسب للخيار وافتراض المنشأة لسان الحقل.
      _loadTaxRates(),
      // س305 (D-308): كتلة أسعار الشرائح — الشرائح وتجاوزات الصنف
      // القائمة.
      _loadTierBlock(),
      if (_isEdit) ...[
        _loadBarcodes(),
        if (_kind == ItemKind.bundle) _loadExistingRecipe(),
      ],
      // س303 (D-310/D-312 — الموجة 6 الدفعة 3): الكلفة المشتقة حقلاً
      // بالبطاقة — تُقرأ للصنف القائم (قراءة واحدة عند الفتح
      // كأخواتها — والجديد بطاقته بلا تاريخ شراء فلسانها الصادق
      // «بلا تاريخ شراء»).
      _loadDerivedCost(),
    ]).then((_) {
      if (mounted) _capturePristineFormState();
    });
  }

  /// س303 (D-310): الكلفة المشتقة الحية للصنف — بآلية الإعدادات
  /// السارية (D-312 — الوسطي الافتراضي المعتمد بحرف س280) ومشتقة
  /// من مجاميع تاريخ الشراء القائمة لحظة الفتح نفسها (جواب س280
  /// النافذ: كلفة حية تتجدد بكل شراء تالٍ — لا رقم مخزن ولا إدخال
  /// يدوي وبطاقة الشراء احتياطاً بلا تاريخ D-296/D-300) — قراءة
  /// خالصة للعرض حصراً تُبنى بمحرك المجال النقي ذاته.
  Future<void> _loadDerivedCost() async {
    final existing = widget.existing;
    if (existing == null) return;
    final costKey = await widget.db.costMechanismKey();
    final totals = (await widget.db
        .purchaseHistoryTotalsByItem(itemId: existing.id))[existing.id];
    if (!mounted) return;
    setState(() {
      _costMechanism = CostMechanism.fromStorage(costKey);
      _derivedCostMinor = totals == null
          ? null
          : costBasisByMechanismMinor(
              bases: purchaseCostBasesMinor(
                purchaseSpendMinor: totals.spendBaseMinor,
                purchaseQtyBase: totals.qtyBase,
                lastPurchaseLineTotalMinor: totals.lastLineTotalBaseMinor,
                lastPurchaseLineQtyBase: totals.lastLineQtyBase,
                highestPurchaseLineUnitCost: totals.highestLineUnitCostBase,
                lowestPurchaseLineUnitCost: totals.lowestLineUnitCostBase,
                cardPurchasePriceMinor: existing.purchasePriceMinor,
              ),
              mechanism: _costMechanism);
    });
  }

  /// مرشّحو المكونات — الأصناف النشطة بلا تجميعي وبلا الصنف ذاته
  /// (بضاعة أو خدمة حصراً — F-034/F-212).
  Future<void> _loadRecipeCandidates() async {
    final rows = await widget.db.select(widget.db.items).get();
    if (!mounted) return;
    setState(() {
      _recipeCandidates = rows
          .where((r) =>
              r.isActive && r.kind != 'bundle' && r.id != widget.existing?.id)
          .toList();
    });
  }

  /// الوصفة القائمة في وضع التعديل — صفوف المحرر بلقطة الجدول.
  Future<void> _loadExistingRecipe() async {
    final rows = await widget.db.bundleRecipeByItem(widget.existing!.id);
    if (!mounted) return;
    setState(() {
      _recipeRows
        ..clear()
        ..addAll([
          for (final r in rows)
            _RecipeRow(
              itemId: r.componentItemId,
              qty: groupDigits(r.qtyBase),
              cost: (r.costMinor ?? 0) > 0 ? groupDigits(r.costMinor!) : '',
            ),
        ]);
    });
  }

  /// رموز الصنف القائمة — قسم الباركود في وضع التعديل (س-131).
  Future<void> _loadBarcodes() async {
    final rows = await widget.db.barcodesOfItem(widget.existing!.id);
    if (!mounted) return;
    setState(() => _barcodes = rows);
  }

  @override
  void dispose() {
    _sku.dispose();
    _name.dispose();
    _category.dispose();
    _purchase.dispose();
    _sale.dispose();
    _minQty.dispose();
    _barcodeController.dispose();
    for (final ctrls in _levelPriceCtrls.values) {
      ctrls.$1.dispose();
      ctrls.$2.dispose();
    }
    for (final c in _tierOverrideCtrls.values) {
      c.dispose();
    }
    for (final row in _recipeRows) {
      row.dispose();
    }
    super.dispose();
  }

  /// اسم الصنف الحالي للنائب البصري — الجديد من الحقل قبل حفظه.
  String get _currentItemName {
    final fromCard = _name.text.trim();
    if (fromCard.isNotEmpty) return fromCard;
    return widget.existing?.name ?? S.itemsItemWord;
  }

  /// مسارَي الصورة القائمة (وضع التعديل) — للحذف عند الاستبدال (س-124).
  (String?, String?) get _existingImagePaths =>
      (widget.existing?.imageFile, widget.existing?.imageThumb);

  bool get _hasExistingImage =>
      _existingImagePaths.$1 != null || _existingImagePaths.$2 != null;

  /// كتابة الملفين وتثبيت المسارين النسبيين على الصف (س-123/D-125).
  Future<void> _writeImagesFor(int itemId) async {
    final paths = await writeItemImagesFiles(
      itemId: itemId,
      original: _pendingOriginal!,
      thumb: _pendingThumb!,
    );
    await widget.db.setItemImages(
      itemId,
      imageFile: paths.$1,
      imageThumb: paths.$2,
    );
  }

  /// قائمة الوحدات تُحمّل مرة وتُحدَّث بعد كل إضافة وحدة — لا تدفق هنا
  /// (إضافة حصراً في م1: لا تعديل ولا حذف لوحدة يغير القائمة من خلفية
  /// أخرى — D-075).
  Future<void> _loadUnits() async {
    final rows = await widget.db.select(widget.db.units).get();
    if (!mounted) return;
    setState(() => _units = rows);
  }

  // ── مجموعات التعبئة وأسعارها آلي (F-032/F-208، D-026/D-187) ──

  Future<void> _loadUnitGroups() async {
    final groups = await widget.db.allUnitGroups();
    if (!mounted) return;
    setState(() => _groups = groups);
    if (_unitGroupId != null) {
      await _reloadLevels();
    }
  }

  /// مستويات المجموعة المختارة وأسعارها المخزنة — الوضع الجديد يبدأ
  /// بلا أسعار مخزنة فالآلي يشتق من الأساس فوراً.
  Future<void> _reloadLevels() async {
    final gid = _unitGroupId;
    for (final ctrls in _levelPriceCtrls.values) {
      ctrls.$1.dispose();
      ctrls.$2.dispose();
    }
    _levelPriceCtrls.clear();
    if (gid == null) {
      _levels = const [];
      if (mounted) setState(() {});
      return;
    }
    final levels = await widget.db.levelsOfGroup(gid);
    final stored = _isEdit
        ? await widget.db.itemLevelPriceMap(widget.existing!.id)
        : const <int, (int, int)>{};
    if (!mounted) return;
    setState(() {
      _levels = levels;
      for (final level in levels) {
        final saved = stored[level.id];
        _levelPriceCtrls[level.id] = (
          TextEditingController(
              text: (saved?.$1 ?? 0) > 0 ? groupDigits(saved!.$1) : ''),
          TextEditingController(
              text: (saved?.$2 ?? 0) > 0 ? groupDigits(saved!.$2) : ''),
        );
      }
    });
    if (_priceAuto) _syncDerivedControllers();
  }

  void _switchGroup(int? groupId) {
    // س351 (خاتمة IC-11): تبدّل المجموعة يُعيد الحد الأدنى لوحدة
    // الأساس بقيمته المحوّلة — فمستوى المجموعة المغادرة لا معنى له
    // بعدها والقيمة لا تضيع (× عامله القديم).
    _restoreMinQtyToBase();
    setState(() => _unitGroupId = groupId);
    _reloadLevels();
  }

  /// س351 (خاتمة IC-11): عامل وحدة الحد الأدنى — 1 للأساسية وعامل
  /// مستواه من المجموعة (والمستوى الغائب عود بالأساسية عقلنةً).
  int _minQtyFactor() {
    final id = _minQtyLevelId;
    if (id == null) return 1;
    for (final level in _levels) {
      if (level.id == id) return level.factor;
    }
    return 1;
  }

  /// س351 (خاتمة IC-11): إعادة قيمة الحد إلى وحدة الأساس بضربها في
  /// عامل وحدتها الجارية ثم اختيار الأساس — تبدّل المجموعات أو
  /// غياب المستوى لا يضيعان قيمة أدخلها المالك.
  void _restoreMinQtyToBase() {
    if (_minQtyLevelId == null) return;
    final factor = _minQtyFactor();
    final text = _minQty.text.trim();
    final value = text.isEmpty ? null : int.tryParse(text);
    if (value != null && value > 0) {
      _minQty.text = '${value * factor}';
    }
    _minQtyLevelId = null;
  }

  /// س351 (خاتمة IC-11): تبديل وحدة الحد — الرقم المكتوب يبقى كما كتبه
  /// المالك ويأخذ معناه من الوحدة المختارة بعده (كلمته الحرفية: «حقل
  /// يدخل فيه المستخدم الكمية وبعده قائمة منسدلة لتحديد الوحدة») —
  /// والمعاينة الحية تعيد بيانه بالأساسية لحظة التبديل (D-102) فلا
  /// رقم يوهم وحدته: «24» بكرتونة تظهر «تعادل 288 قطعة» فوراً.
  void _switchMinQtyUnit(int? levelId) {
    setState(() => _minQtyLevelId = levelId);
  }

  /// س304 (D-305): النسب المفعلة لاختيار البطاقة — وإن كان تخصيص
  /// الصنف القائم على نسبة معطلة تُضم للخيار وحدها كي يُرى قيمه لا
  /// يُبدَّل صمتاً (الصدق بالعرض). (د2/س309: لسان افتراض المنشأة
  /// helperText حُذف مع بقية الشروح — فبقيت النسب وحدها).
  Future<void> _loadTaxRates() async {
    final all = await widget.db.taxesOf();
    final active = all.where((t) => t.isActive).toList();
    var choices = active;
    final ownId = _taxId;
    if (ownId != null && !active.any((t) => t.id == ownId)) {
      final own = all.where((t) => t.id == ownId).toList();
      if (own.isNotEmpty) {
        choices = [...active, own.first];
      }
    }
    if (!mounted) return;
    setState(() {
      _taxRates = choices;
    });
  }

  /// س305 (D-308): كتلة أسعار الشرائح — الشرائح المفعلة، ومتحكبو
  /// التجاوز المطلق تُبذر من تجاوزات الصنف القائمة (وضع التعديل —
  /// والجديد بطاقته فارغة الاشتقاق) — لكل شريحة سعرها المشتق من
  /// سعر الأساس بنسبتها (محرك المجال tierPriceMinor) حياً بكل كتابة
  /// بسعر الأساس (عرف المعاينة اللحظية D-102 ذاته).
  Future<void> _loadTierBlock() async {
    final tiers =
        (await widget.db.tiersOf()).where((tr) => tr.isActive).toList();
    final overrides = _isEdit
        ? await widget.db.itemTierPriceOverridesOf(itemId: widget.existing!.id)
        : const <int, int>{};
    // د4 (س312): الافتراضية الجارية لسانها وعلامة سعرها بالكتلة.
    final tierDefaultId = await widget.db.priceTierDefaultId();
    if (!mounted) return;
    setState(() {
      _priceTiers = tiers;
      _tierDefaultId = tierDefaultId;
      for (final tr in tiers) {
        final own = overrides[tr.id];
        _tierOverrideCtrls[tr.id] = TextEditingController(
            text: (own ?? 0) > 0 ? groupDigits(own!) : '');
      }
    });
  }

  /// س305 (D-308): تجاوز الصنف لشريحته — الصفر والفراغ محوٌ صادق
  /// (يعود الاشتقاق من سعر الأساس) والموجب يُكتب مكانه.
  int _tierOverrideSaved(int tierId) {
    final v = _parsePrice(_tierOverrideCtrls[tierId]!);
    return v < 0 ? 0 : v;
  }

  /// الاشتقاق اللحظي (D-187): الآلي يترك الوحدة الصغرى للكتابة
  /// والمستويات للقراءة تُشتق من الأساس بالعامل — يُعاد الحساب لحظة
  /// كل كتابة بالأساس (الفرق الحي بonChanged — درس س79) وبتعطيل
  /// الآلي تتاح الخانات كما كُتبت.
  void _syncDerivedControllers() {
    if (!_priceAuto) return;
    final sale = _parsePrice(_sale);
    final purchase = _parsePrice(_purchase);
    for (final level in _levels) {
      final ctrls = _levelPriceCtrls[level.id];
      if (ctrls == null) continue;
      final s = derivedLevelPriceMinor(
          basePriceMinor: sale < 0 ? 0 : sale, factor: level.factor);
      final p = derivedLevelPriceMinor(
          basePriceMinor: purchase < 0 ? 0 : purchase, factor: level.factor);
      ctrls.$1.text = s > 0 ? groupDigits(s) : '';
      ctrls.$2.text = p > 0 ? groupDigits(p) : '';
    }
  }

  void _togglePriceAuto(bool value) {
    setState(() {
      _priceAuto = value;
      if (value) {
        // أثر معلن (D-187): إعادة التفعيل بعد تسعير يدوي تعيد
        // الاشتقاق وتستبدل قيم المستويات الأعلى.
        _syncDerivedControllers();
      }
    });
    if (value) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(S.itemsAutoLevelsOn)));
    }
  }

  /// سعر مستوى يدوي يصل الحفظ — السالب حُرس قبل الحفظ فاستيفاء أمان.
  int _levelPriceSaved(TextEditingController c) {
    final v = _parsePrice(c);
    return v < 0 ? 0 : v;
  }

  // ── محرر وصفة التجميعي (F-034/F-212، الدفعة 28) ──

  void _addRecipeRow() {
    setState(() => _recipeRows.add(_RecipeRow()));
  }

  void _removeRecipeRow(int index) {
    setState(() {
      _recipeRows[index].dispose();
      _recipeRows.removeAt(index);
    });
  }

  /// المكوّن الخدمي؟ — خانة التكلفة لخدمة الوصفة بالخيارين حصراً (F-212).
  bool _recipeRowIsService(_RecipeRow row) {
    final id = row.itemId;
    if (id == null) return false;
    final match = _recipeCandidates.where((c) => c.id == id).toList();
    return match.isNotEmpty && match.single.kind == 'service';
  }

  /// مرشّحو الصف: بلا مكرر عبر الصفوف — المكوّن مرة واحدة بالوصفة
  /// (س-09 روحاً والمكرر مرفوض بالمدقق) فلا يُعرض المستخدم حرفاً ممنوعاً.
  List<Item> _recipeRowCandidates(int index) {
    final usedElsewhere = <int>{
      for (var i = 0; i < _recipeRows.length; i++)
        if (i != index && _recipeRows[i].itemId != null) _recipeRows[i].itemId!,
    };
    return _recipeCandidates
        .where((c) =>
            !usedElsewhere.contains(c.id) || c.id == _recipeRows[index].itemId)
        .toList();
  }

  Widget _recipeRowCard(int index) {
    final row = _recipeRows[index];
    final isService = _recipeRowIsService(row);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            DropdownButtonFormField<int>(
              initialValue: row.itemId,
              isExpanded: true,
              decoration: InputDecoration(labelText: S.itemsComponentLabel),
              items: [
                for (final it in _recipeRowCandidates(index))
                  DropdownMenuItem<int>(
                    value: it.id,
                    child: Text(
                      '${it.sku} ${it.name}'
                      '${it.kind == 'service' ? S.itemsServiceSuffix : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => row.itemId = value),
            ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: row.qty,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsSeparatorInputFormatter()],
                    decoration: InputDecoration(
                      labelText: S.itemsQtyPerUnit,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (isService)
                  Expanded(
                    child: TextFormField(
                      controller: row.cost,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      decoration: InputDecoration(
                        labelText: S.itemsServiceCostOptional,
                        isDense: true,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: S.itemsRemoveComponent,
                  onPressed: _saving ? null : () => _removeRecipeRow(index),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// مدقق الوصفة قبل الحفظ — رسالة واحدة أول خطأ (نمط س-36) والرفض
  /// قبل الكتابة حصراً فلا صنف يُحفظ بوصفة مكسورة.
  String? _recipeRowsValidationError() {
    final seen = <int>{};
    for (final row in _recipeRows) {
      if (row.itemId == null) {
        return S.itemsPickComponentEachRow;
      }
      if (seen.contains(row.itemId)) {
        return S.itemsComponentNoDuplicate;
      }
      seen.add(row.itemId!);
      final qty = parseGroupedInt(row.qty.text.trim(), fallback: -1);
      if (qty <= 0) {
        return S.itemsComponentQtyPositive;
      }
      final costText = row.cost.text.trim();
      if (costText.isNotEmpty) {
        final cost = parseGroupedInt(costText, fallback: -1);
        if (cost < 0) {
          return S.itemsServiceCostPositive;
        }
      }
    }
    return null;
  }

  /// قراءة سعر: الفراغ صفر مشروع «بلا سعر بعد» (س-36)، وإدخال شاذ
  /// (فائض طول مثلاً رغم قيد الأرقام) يعود -1 فيلتقطه مدقق المجال (س6).
  int _parsePrice(TextEditingController c) {
    final text = c.text.trim();
    if (text.isEmpty) return 0;
    return parseGroupedInt(text, fallback: -1);
  }

  ExistingItem _asExisting(Item item) => ExistingItem(
        id: item.id,
        sku: item.sku,
        name: item.name,
        isActive: item.isActive,
      );

  /// س-123/س-124: دخول الصورة من الكاميرا أو المعرض — لا صورة تدخل إلا
  /// عبر المحرك الإلزامي (D-120) بإطارها المربع (D-121)، وفشل الإذن أو
  /// الكاميرا أو صورة فاسدة رسالة عربية والبطاقة تعمل بلا صورة أبداً.
  Future<void> _pickImage({required bool fromCamera}) async {
    if (_imageBusy || _saving) return;
    final picker = widget.onPickSource ?? pickItemSourceBytes;
    try {
      final raw = await picker(fromCamera: fromCamera);
      if (raw == null || !mounted) return; // إلغاء المستخدم — لم يحدث شيء
      // س362 (كلمة المالك «لنضع لها حداً 10 ميغا»): سقف القبول قبل أي
      // فك — الملف الأضخم يُرفض فوراً برسالة عربية (مسار العرض القائم)
      // فلا فحص أبعاد ولا معاينة له أصلاً.
      ensureItemImageWithinAcceptLimit(raw);
      setState(() => _imageBusy = true);
      // ن-59 (س359): فك الصور العملاقة (كاميرا 50 ميغابكسل بسيناريو
      // س-ج1) بمعزل عن خيط الواجهة (نمط س217: «Isolate.run يعمل
      // بالنمطين») فالمؤشّر يُرسم فعلاً والشاشة لا تتجمد ثوانيَ عند
      // أضعف جهاز — والمحرك نقي حصراً (F-010) فيعزل بلا قنوات.
      // فاسد يُرفض هنا قبل أي شاشة (س-123) — والأبعاد المُدرّاة تسبق
      // شاشة الإطار فلا فك مزدوج.
      final size = await inspectItemImageInBackground(raw);
      if (!mounted) return;
      final crop = await Navigator.of(context).push<ItemImageCrop>(
        MaterialPageRoute<ItemImageCrop>(
          builder: (_) => ItemCropScreen(
            rawBytes: raw,
            imageWidth: size.width,
            imageHeight: size.height,
          ),
        ),
      );
      if (crop == null || !mounted) {
        if (mounted) setState(() => _imageBusy = false);
        return;
      }
      final result = await ingestItemImageInBackground(raw, crop: crop);
      if (!mounted) return;
      setState(() {
        _pendingOriginal = result.originalJpeg;
        _pendingThumb = result.thumbJpeg;
        _deleteImage = false;
        _imageBusy = false;
      });
    } on ItemImageException catch (e) {
      await dqLog(widget.db, e, context: 'item.image');
      if (!mounted) return;
      setState(() => _imageBusy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('${e.toString()}${dqTag(e)}')));
    } catch (e) {
      await dqLog(widget.db, e, context: 'item.image');
      if (!mounted) return;
      setState(() => _imageBusy = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(S.itemsImagePrepFailed(e, dqTag(e)))),
        );
    }
  }

  /// س-124: الحذف بمطابقة — للقائمة يمسح الحقل، والملفان يمسحان عند
  /// الحفظ (وضع التعديل) فلا يتيمة ولا بقاء بصمة قديمة.
  void _requestImageDelete() {
    setState(() {
      _pendingOriginal = null;
      _pendingThumb = null;
      _deleteImage = true;
    });
  }

  /// س-131: إضافة رمز — التفرد برسالة الصنف الحامل الحرفية، وقارئ
  /// البلوتوث يكتب في الخانة مباشرة بلا كاميرا أصلاً (س-132).
  Future<void> _addBarcode() async {
    final code = _barcodeController.text.trim();
    if (code.isEmpty || _saving) return;
    final holder = await widget.db.barcodeHolder(code);
    if (!mounted) return;
    if (holder != null &&
        (widget.existing == null || holder.itemId != widget.existing!.id)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(S.itemsBarcodeUsedBy(holder.displayLabel)),
        ));
      return;
    }
    if (_isEdit) {
      // س2/م8-1: نفس الرمز بصيغتي لوحتي مفاتيح رمزٌ واحد — المقارنة
      // المطبّعة لرموز الصنف نفسه (الحامل القائم تُصيده barcodeHolder
      // المطبّع بالتخزين).
      final codeKey = normalizedUniquenessKey(code);
      if (_barcodes.any(
          (b) => normalizedUniquenessKey(b.barcode) == codeKey)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(S.itemsBarcodeAlreadyAdded)));
        return;
      }
      await widget.db
          .insertItemBarcode(itemId: widget.existing!.id, barcode: code);
      if (!mounted) return;
      setState(() => _barcodeController.clear());
      await _loadBarcodes();
      return;
    }
    final pendingKey = normalizedUniquenessKey(code);
    if (_pendingBarcodes.any((b) => normalizedUniquenessKey(b) == pendingKey)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(S.itemsBarcodeAlreadyAdded)));
      return;
    }
    setState(() {
      _pendingBarcodes.add(code);
      _barcodeController.clear();
    });
  }

  /// س-131: حذف رمز من قسم الباركود — وضع التعديل مباشرة والجديد من
  /// قائمة الانتظار.
  Future<void> _deleteBarcode(ItemBarcode b) async {
    await widget.db.deleteItemBarcode(b.id);
    if (!mounted) return;
    await _loadBarcodes();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      // س-131: رموز الصنف الجديد تُفحص قبل الإدراج — مكرر يرفض الحفظ
      // كله برسالة الصنف الحامل ويبقى النموذج كما هو (إلغاء آمن).
      if (!_isEdit && _pendingBarcodes.isNotEmpty) {
        for (final code in _pendingBarcodes) {
          final holder = await widget.db.barcodeHolder(code);
          if (!mounted) return;
          if (holder != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                content: Text(S.itemsBarcodeUsedBy(holder.displayLabel)),
              ));
            return;
          }
        }
      }
      // د6 (س175): الحد الأدنى المحدد — الفراغ بلا حد، والحرس الموجب
      // بالتخزين يخزّن الصفر والسالب null فلا حد بلا معنى.
      // س351 (خاتمة IC-11 بكلمة المالك): الكمية بوحدتها المختارة
      // تُحوّل للأساسية بعاملها (ضرب صحيح — والمعاينة أظهرته لحظة
      // الكتابة D-102) فالمخزون والمتابعات (د6) بمقياس واحد.
      final minQtyEntered = _minQty.text.trim().isEmpty
          ? null
          : int.tryParse(_minQty.text.trim());
      final minQty = minQtyEntered == null
          ? null
          : minQtyEntered * _minQtyFactor();
      final draft = ItemDraft(
        sku: _sku.text,
        name: _name.text,
        category: _category.text,
        kind: _kind,
        baseUnitId: _unitId ?? 0,
        purchasePriceMinor: _parsePrice(_purchase),
        salePriceMinor: _parsePrice(_sale),
        currencyId: _baseCurrencyId,
      );
      final rows = await widget.db.select(widget.db.items).get();
      final errors = validateItemDraft(
        draft,
        existing: ItemUniquenessIndex.build(rows.map(_asExisting)),
        excludeItemId: widget.existing?.id,
      );
      if (errors.isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(itemErrorText(errors.first)),
              duration: const Duration(seconds: 4),
            ),
          );
        return;
      }
      // س6: سعر المستوى اليدوي لا يصل سالباً — والفراغ صفر مشروع.
      if (!_priceAuto) {
        for (final level in _levels) {
          final ctrls = _levelPriceCtrls[level.id]!;
          if (_parsePrice(ctrls.$1) < 0 || _parsePrice(ctrls.$2) < 0) {
            if (!mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                content: Text(S.itemsPackLevelPricePositive),
                duration: Duration(seconds: 4),
              ));
            return;
          }
        }
      }
      // وصفة التجميعي (F-034/F-212): المدقق ما قبل الكتابة حصراً فلا
      // صنف يُحفظ بوصفة مكسورة — رسالة واحدة أول خطأ (نمط س-36).
      if (_kind == ItemKind.bundle) {
        final recipeError = _recipeRowsValidationError();
        if (recipeError != null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(recipeError),
              duration: const Duration(seconds: 4),
            ));
          return;
        }
      }
      int? savedItemId;
      if (_isEdit) {
        savedItemId = widget.existing!.id;
        // س-155/D-153 (دفعة 17): الكود يعدل بلفظ المالك (س50/1 «تمام»)
        // — والفواتير كلها بمعرفه الخفي، والتفرد الحرفي دُقق أعلاه
        // بالمدقق المستثنياً النفس (س-39).
        await widget.db.updateItemDetails(
          widget.existing!,
          sku: draft.sku.trim(),
          name: draft.name.trim(),
          category: draft.category.trim(),
          kind: _kind.storageValue,
          baseUnitId: draft.baseUnitId,
          purchasePriceMinor: draft.purchasePriceMinor,
          salePriceMinor: draft.salePriceMinor,
          priceCurrencyId: _baseCurrencyId,
          // س304 (D-305): تخصيص ضريبة الصنف — يُكتب صريحاً دوماً
          // (null = افتراض المنشأة رجوعاً صريحاً لا إبقاءً للقائم).
          defaultTaxId: _taxId,
          // المجموعة والمربع الآلي يُكتبان صريحين — الإلغاء يمسح
          // الربط بقيمة null الصريحة لا بالمرور (نمط _keepCurrent).
          unitGroupId: _unitGroupId,
          priceAuto: _priceAuto,
          minQty: minQty,
        );
      } else {
        savedItemId = await widget.db.insertItem(
          sku: draft.sku.trim(),
          name: draft.name.trim(),
          category: draft.category.trim(),
          kind: _kind.storageValue,
          baseUnitId: draft.baseUnitId,
          purchasePriceMinor: draft.purchasePriceMinor,
          salePriceMinor: draft.salePriceMinor,
          priceCurrencyId: _baseCurrencyId,
          // س304 (D-305): تخصيص ضريبة الصنف مع إدراجه.
          defaultTaxId: _taxId,
          unitGroupId: _unitGroupId,
          priceAuto: _priceAuto,
          minQty: minQty,
          // D-286: وسم العجالة للمتابعة — من شاشة الأصناف صفر حرفاً.
          quickCreated: widget.quickCreate,
        );
        // س-131: رموز الصنف الجديد تُدرج بعد نجاح الإدراج حصراً.
        for (final code in _pendingBarcodes) {
          await widget.db.insertItemBarcode(itemId: savedItemId, barcode: code);
        }
      }
      // أسعار المستويات (F-208/D-187): الآلي يكتب الاشتقاق المحسوب
      // بمحرك المجال — فإعادة التفعيل بعد يدوي تستبدل القيم فعلاً —
      // واليدوي يكتب ما كتبه المالك.
      if (_unitGroupId != null && _levels.isNotEmpty) {
        final saleBase = _parsePrice(_sale);
        final purchaseBase = _parsePrice(_purchase);
        await widget.db.saveItemLevelPrices(
          savedItemId,
          [
            for (final level in _levels)
              (
                levelId: level.id,
                salePriceMinor: _priceAuto
                    ? derivedLevelPriceMinor(
                        basePriceMinor: saleBase < 0 ? 0 : saleBase,
                        factor: level.factor)
                    : _levelPriceSaved(_levelPriceCtrls[level.id]!.$1),
                purchasePriceMinor: _priceAuto
                    ? derivedLevelPriceMinor(
                        basePriceMinor: purchaseBase < 0 ? 0 : purchaseBase,
                        factor: level.factor)
                    : _levelPriceSaved(_levelPriceCtrls[level.id]!.$2),
              ),
          ],
        );
      }
      // س305 (D-308): تجاوزات الشرائح تُكتب مع البطاقة — الصفر والفراغ
      // محوٌ صادق (يعود الاشتقاق) والموجب تجاوزٌ مطلق لهذا الصنف —
      // خارج شرطي التعبئة (صنف بلا مجموعة تحفظ تجاوزاته كذلك).
      for (final tr in _priceTiers) {
        await widget.db.setItemTierPrice(
            itemId: savedItemId,
            tierId: tr.id,
            priceMinor: _tierOverrideSaved(tr.id));
      }
      // وصفة التجميعي (F-034/F-212): تُكتب بعد الصنف — والتجميعي حصراً.
      if (_kind == ItemKind.bundle) {
        await widget.db.saveBundleRecipe(savedItemId, [
          for (final row in _recipeRows)
            BundleComponentDraft(
              componentItemId: row.itemId!,
              qtyBase: parseGroupedInt(row.qty.text.trim()),
              costMinor: row.cost.text.trim().isEmpty
                  ? null
                  : parseGroupedInt(row.cost.text.trim()),
            ),
        ]);
      }
      // س-123/س-124: ملفات الصورة بعد نجاح الصف — الاستبدال يحذف
      // الملفين القديمين ويحفظ الجديدين (لا ملفات يتيمة)، والحذف
      // يمسح الحقل والملفين معاً.
      if (_isEdit && _deleteImage && _hasExistingImage) {
        await widget.db.clearItemImages(savedItemId);
        await deleteItemImagesFiles(
            _existingImagePaths.$1, _existingImagePaths.$2);
      } else if (_pendingOriginal != null && _pendingThumb != null) {
        if (_hasExistingImage) {
          await deleteItemImagesFiles(
              _existingImagePaths.$1, _existingImagePaths.$2);
        }
        await _writeImagesFor(savedItemId);
      }
      if (!mounted) return;
      // س329 (لوحة الشل): الحفظ المضمّن يبقى باللوحة (لا رجوع) —
      // يُعاد المحفوظ نقياً من الجدول فيركّبه السجل بطاقته القائمة.
      if (widget.embedded) {
        final saved = await (widget.db.select(widget.db.items)
              ..where((t) => t.id.equals(savedItemId!)))
            .getSingle();
        if (!mounted) return;
        widget.onEmbeddedSaved?.call(saved);
        return;
      }
      // D-286: معرف المنشأ يعود لطالبه — المحررون يثبتونه في سطرهم
      // فوراً فلا يفقد المستخدم موضعَه في مستنده (pop لا يضر من يتجاهل).
      Navigator.of(context).pop(savedItemId);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// س-40: التعطيل والتفعيل — وزر الحذف غير موجود أصلاً في البطاقة.
  Future<void> _toggleActive() async {
    final item = widget.existing;
    if (item == null || _saving) return;
    await widget.db.setItemActive(item.id, active: !item.isActive);
    if (!mounted) return;
    // س329 (لوحة الشل): التعطيل والتفعيل المضمّنان يبقيان باللوحة —
    // يُعاد السجل نقياً فينعش لسانه الزر ويُركّب من المحفوظ.
    if (widget.embedded) {
      final saved = await (widget.db.select(widget.db.items)
            ..where((t) => t.id.equals(item.id)))
          .getSingle();
      if (!mounted) return;
      widget.onEmbeddedSaved?.call(saved);
      return;
    }
    Navigator.of(context).pop();
  }

  /// س-41: إضافة وحدة قياس جديدة من البطاقة — تختار فوراً بعد الحفظ.
  ///
  /// فحوص mounted المزدوجة قبل كل استخدام للسياق بعد انتظار (نمط lint
  /// الصارم): شاشة الحوار بحمّاله وحالة الشاشة بحمّالها — وانتقال واحد
  /// من أيٍّ منهما بعد await يرفع «استخدام سياق بعد انتظار».
  Future<void> _addUnit() async {
    final controller = TextEditingController();
    Unit? created;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(S.itemsNewBaseUnit),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: S.itemsUnitNameField,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(S.stockCountCancelShort),
            ),
            TextButton(
              onPressed: () async {
                final rows = await widget.db.select(widget.db.units).get();
                if (!mounted || !dialogContext.mounted) return;
                final errors = validateUnitName(
                  controller.text,
                  existing:
                      UnitUniquenessIndex.build(rows.map((u) => ExistingUnit(
                            id: u.id,
                            name: u.name,
                            isActive: true,
                          ))),
                );
                if (errors.isNotEmpty) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(itemErrorText(errors.first)),
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  return;
                }
                final id = await widget.db.insertUnit(name: controller.text);
                if (!mounted) return;
                final saved = await (widget.db.select(widget.db.units)
                      ..where((t) => t.id.equals(id)))
                    .getSingle();
                created = saved;
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
              },
              child: Text(S.currenciesAddAction),
            ),
          ],
        );
      },
    );
    if (created != null) {
      await _loadUnits();
      if (!mounted) return;
      setState(() => _unitId = created!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.existing;
    // د7/س316 (D-280): حماية الفقدان — مغادرة البطاقة بمحتوى غير
    // محفوظ تُوقف على نافذة القرار — والحفظ الناجح يغلق بمساره
    // المباشر (pop) فلا يمر بالبوابة.
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!_hasUnsavedEdits) {
          Navigator.of(context).pop();
          return;
        }
        confirmDiscardDraftForm(context);
      },
      child: Scaffold(
        appBar: AppBar(
          // س329 (لوحة الشل): المضمّنة بلا رجوع (الشل يملك التنقل —
          // القائمة بجوار اللوحة أبداً لا تختفي) والكاملة برجوعها القائم.
          automaticallyImplyLeading: !widget.embedded,
          title: Text(_isEdit ? S.itemsCardTitle : S.itemsNewCardTitle),
          actions: [
            // س330: زر الحفظ لوجه البطاقة حصراً — الحركة قراءة لا
            // تحرير فيها فلا حفظ فوقها.
            if (!_movesView)
              TextButton(
                onPressed: _saving ? null : _save,
                child: Text(S.itemsSaveAction),
              ),
          ],
        ),
        // س330 (تصور المالك المعتمد): خياران أعلى بطاقة القائم —
        // «بطاقة الصنف» افتراضاً و«حركة الصنف» نقرة (لوحة العريض
        // وشاشة الجوال كلاهما) — والجديد بلا خيارين أصلاً فلا حركة
        // لما لم يُحفظ بعد.
        body: _isEdit
            ? Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
                        8,
                        diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
                        4),
                    child: SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(
                            value: false, label: Text(S.itemViewCardTab)),
                        ButtonSegment(
                            value: true, label: Text(S.itemViewMovesTab)),
                      ],
                      selected: {_movesView},
                      onSelectionChanged: (selection) =>
                          setState(() => _movesView = selection.first),
                    ),
                  ),
                  Expanded(
                    child: _movesView
                        ? ItemStockMovesBody(
                            db: widget.db,
                            itemId: item!.id,
                            itemLabel: itemDisplayLabel(item.name, item.sku),
                          )
                        : _formBody(),
                  ),
                ],
              )
            : _formBody(),
      ),
    );
  }

  /// جسم نموذج البطاقة — كان جسم البناء كله (س329) فصار وجه
  /// «بطاقة الصنف» حين تُختار الحركة فوقه.
  Widget _formBody() {
    return ListView(
          padding: EdgeInsets.fromLTRB(
              diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
              16,
              diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
              16),
          children: [
            TextFormField(
              controller: _sku,
              // س-155/D-153 (دفعة 17): الخانة مفتوحة في التعديل أيضاً بلفظ
              // المالك (س50/1 «تمام») — والمدقق أعلاه يرفض المكرر حرفياً.
              decoration: InputDecoration(
                labelText: S.itemsCodeField,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: S.itemsNameField,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _category,
              decoration: InputDecoration(
                labelText: S.itemsCategoryOptional,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<ItemKind>(
              segments: [
                for (final kind in const [
                  ItemKind.good,
                  ItemKind.service,
                  ItemKind.bundle,
                ])
                  ButtonSegment(value: kind, label: Text(kind.label)),
              ],
              selected: {_kind},
              onSelectionChanged: _saving
                  ? null
                  : (selection) => setState(() => _kind = selection.first),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _unitId,
                    decoration: InputDecoration(
                      labelText: S.itemsBaseUnitField,
                      helperText: _units.isEmpty ? S.itemsNoUnitsHint : null,
                    ),
                    hint: Text(S.itemsPickUnit),
                    items: [
                      for (final unit in _units)
                        DropdownMenuItem<int>(
                          value: unit.id,
                          child: Text(unit.name),
                        ),
                    ],
                    onChanged: (value) => setState(() => _unitId = value),
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: IconButton.filledTonal(
                    tooltip: S.itemsAddUnit,
                    onPressed: _addUnit,
                    icon: const Icon(Icons.add),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purchase,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorInputFormatter()],
              onChanged: (_) {
                _syncDerivedControllers(); // اشتقاق المستويات آلياً (D-187)
                setState(() {}); // المعاينة اللحظية (D-102)
              },
              decoration: InputDecoration(
                // D-290 (س273 — بكلمة المالك): رمز العملة داخل التسمية
                // نفسها بدل صف العملة المعطَّل الكامل.
                labelText: S.itemsPurchasePriceLabel,
                // D-102: معاينة مفصولة أسفل الحقل — الإدخال يبقى رقماً
                // والفواصل طبقة عرض حتى أثناء الكتابة.
                helperStyle: Theme.of(context).textTheme.bodySmall,
                suffixText: parseGroupedInt(_purchase.text) > 0
                    ? S.itemsEqualsInBase(
                        formatMinorAmount(parseGroupedInt(_purchase.text)))
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            // س303 (D-310 — الموجة 6 الدفعة 3): الكلفة المشتقة حقلاً
            // بالبطاقة — قراءة عرض حصراً لا حقل إدخال (مشتقة حية من
            // فواتير الشراء بآلية الإعدادات السارية D-312 — والوسطي
            // الافتراضي المعتمد بحرف س280، وبطاقة الشراء احتياطاً بلا
            // تاريخ D-296/D-300، والبادئة المجهولة لسانها الصادق).
            Padding(
              key: const ValueKey('item_derived_cost'),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.derivedCostFieldLabel,
                            style: Theme.of(context).textTheme.bodySmall),
                        Text(
                          key: const ValueKey('item_derived_cost_value'),
                          _derivedCostMinor == null
                              ? S.derivedCostUnknown
                              : formatMinorAmount(_derivedCostMinor!),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          S.derivedCostFieldHint,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    key: const ValueKey('item_derived_cost_mechanism'),
                    S.derivedCostByMechanism(
                        costMechanismLabel(_costMechanism)),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sale,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorInputFormatter()],
              onChanged: (_) {
                _syncDerivedControllers(); // اشتقاق المستويات آلياً (D-187)
                setState(() {}); // المعاينة اللحظية (D-102)
              },
              decoration: InputDecoration(
                // D-290 (س273): الرمز بالتسمية — وسطر العملة حُذف كاملاً.
                labelText: S.itemsSalePriceLabel,
                suffixText: parseGroupedInt(_sale.text) > 0
                    ? S.itemsEqualsInBase(
                        formatMinorAmount(parseGroupedInt(_sale.text)))
                    : null,
              ),
            ),
            // D-290 (س273): ملاحظة العملة سطر صغير أسفل حقلي السعر —
            // خلف ما كان صف العملة المعطَّل كاملاً (ربح صف بإسقاطه).
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                S.itemsPriceCurrencyNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 12),
            // ── الحد الأدنى المحدد — د6 (س175) المتابعات اليومية
            //    (س74/D-184): يظهر باللوحة إذا نزل المتاح عبر
            //    المستودعات دون هذا الحد — والسلع حصراً.
            // س351 (خاتمة IC-11 بكلمة المالك الحرفية): الكمية وبعدها
            //    قائمة منسدلة لتحديد الوحدة — الأساسية ومستويات
            //    مجموعة تعبئة الصنف، والمعاينة تعادل الأساس لحظة
            //    الكتابة (D-102)، وتبديلها يحوّل القيمة إن انقسمت.
            Builder(builder: (_) {
              final baseUnitName = _units
                  .where((u) => u.id == _unitId)
                  .map((u) => u.name)
                  .firstOrNull;
              final factor = _minQtyFactor();
              final typed =
                  _minQty.text.trim().isEmpty ? 0 : int.tryParse(_minQty.text.trim()) ?? 0;
              final inBase = typed * factor;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _minQty,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly
                      ],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: S.itemsMinLevelOptional,
                        helperText: factor > 1 && typed > 0
                            ? S.itemsEqualsInBase('$inBase $baseUnitName')
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      key: const ValueKey('item_min_level_unit'),
                      initialValue: _minQtyLevelId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: S.itemsMinLevelUnitField,
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(baseUnitName ?? S.itemsPickUnit),
                        ),
                        for (final level in _levels)
                          DropdownMenuItem<int?>(
                            value: level.id,
                            child: Text(level.name),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (v) => _switchMinQtyUnit(v),
                    ),
                  ),
                ],
              );
            }),
            const SizedBox(height: 16),
            // ── س304 (الموجة 6 الدفعة 3/ب — D-305): تخصيص ضريبة الصنف ──
            // افتراض المنشأة (يلحق بالإعدادات) أو نسبة معرّفة تتجاوزه —
            // وبلا نسب معرّفة أصلاً يخفى الحقل (D-306: بلا افتراضات فلا
            // واجهة ضريبة لمن لم يعرّفها).
            if (_taxRates.isNotEmpty)
              DropdownButtonFormField<int?>(
                key: const ValueKey('item_tax_rate'),
                initialValue: _taxId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: S.itemTaxRateLabel,
                ),
                items: [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text(S.itemTaxFollowDefault),
                  ),
                  for (final t in _taxRates)
                    DropdownMenuItem<int?>(
                      value: t.id,
                      child: Text('${t.name} ${formatPercentRate(t.rate100)}%'),
                    ),
                ],
                onChanged: _saving ? null : (v) => setState(() => _taxId = v),
              ),
            const SizedBox(height: 16),
            // ── س305 (الموجة 6 الدفعة 3/ج — D-308): أسعار الشرائح ──
            // كل شريحة مفعلة سطرها: لسانها ونسبتها وسعرها المشتق حياً من
            // سعر الأساس الحالي (المعاينة اللحظية D-102) — وحقل التجاوز
            // المطلق لهذا الصنف (الفراغ اشتقاق) — وبلا شرائح معرّفة
            // أصلاً تُخفى الكتلة (عرف D-306: الصدق بالعرض).
            if (_priceTiers.isNotEmpty) ...[
              Text(S.itemTierPricesTitle,
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(S.itemTierPricesBody,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              for (final tr in _priceTiers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // د4 (س312): الافتراضية بلسان «افتراضي» بدل
                            // نسبتها — والبقية بنسبتها من سعر الأساس.
                            Text(tr.id == _tierDefaultId
                                ? '${tr.name} ${S.priceTierDefaultBadge}'
                                : '${tr.name} ${formatPercentRate(tr.rate100)}%'),
                            const SizedBox(height: 2),
                            Builder(builder: (_) {
                              final base = _parsePrice(_sale);
                              final derived = base > 0
                                  ? tierPriceMinor(
                                      basePriceMinor: base,
                                      rate100: tr.rate100,
                                      roundStepMinor: tr.roundStepMinor,
                                      roundMode: tr.roundMode)
                                  : 0;
                              // د4 (س312): علامة ✅ يمين سعر الشريحة
                              // الافتراضية — والسعر المشتق بتقريب الشريحة.
                              return Text(
                                  derived > 0
                                      ? '${S.itemTierDerivedFromBase}: '
                                          '${formatMinorAmount(derived)}'
                                          '${tr.id == _tierDefaultId ? ' ✅' : ''}'
                                      : S.itemTierDerivedFromBase,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .outline));
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 3,
                        child: TextField(
                          key: ValueKey('item_tier_override_${tr.id}'),
                          controller: _tierOverrideCtrls[tr.id],
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandsSeparatorInputFormatter()],
                          enabled: !_saving,
                          decoration: InputDecoration(
                            labelText: S.itemTierOverrideLabel,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
            ],
            // ── مجموعة التعبئة وأسعارها آلي (F-032/F-208، D-026/D-187) ──
            DropdownButtonFormField<int?>(
              key: const ValueKey('item_pack_group'),
              initialValue: _unitGroupId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: S.itemsPackGroupOptional,
              ),
              items: [
                DropdownMenuItem<int?>(
                    value: null, child: Text(S.itemsNoPackGroup)),
                for (final g in _groups)
                  DropdownMenuItem<int?>(value: g.id, child: Text(g.name)),
              ],
              onChanged: _saving ? null : _switchGroup,
            ),
            if (_levels.isNotEmpty) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(S.itemsAutoBadge),
                subtitle: Text(
                    _priceAuto ? S.itemsAutoModeNote : S.itemsManualModeNote),
                value: _priceAuto,
                onChanged: _saving ? null : _togglePriceAuto,
              ),
              for (final level in _levels)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 110,
                        child: Text(
                          '${level.name} ×${level.factor}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Expanded(
                        child: TextFormField(
                          controller: _levelPriceCtrls[level.id]!.$1,
                          enabled: !_priceAuto && !_saving,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            ThousandsSeparatorInputFormatter(),
                          ],
                          decoration: InputDecoration(
                            labelText: S.itemsSaleBadge,
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: _levelPriceCtrls[level.id]!.$2,
                          enabled: !_priceAuto && !_saving,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            ThousandsSeparatorInputFormatter(),
                          ],
                          decoration: InputDecoration(
                            labelText: S.itemsPurchaseBadge,
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            // ── وصفة المكونات (F-034/F-212، الدفعة 28) — التجميعي حصراً ──
            if (_kind == ItemKind.bundle) ...[
              const SizedBox(height: 24),
              Text(S.itemsRecipeSection,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                S.itemsRecipeNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < _recipeRows.length; i++) _recipeRowCard(i),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _saving ? null : _addRecipeRow,
                  icon: const Icon(Icons.add),
                  label: Text(S.itemsAddComponent),
                ),
              ),
            ],
            // ── صورة الصنف (س-123/س-124، D-120/D-121/D-122/D-125) ──
            const SizedBox(height: 24),
            Text(S.itemsItemImage,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              S.itemsImagePipelineNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _imageBusy
                    ? const SizedBox(
                        width: 72,
                        height: 72,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : ItemImageBox(
                        imagePath:
                            _deleteImage ? null : widget.existing?.imageFile,
                        pendingBytes: _pendingOriginal,
                        itemName: _currentItemName,
                        size: 72,
                      ),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      if (supportsCameraScan)
                        OutlinedButton.icon(
                          onPressed: _imageBusy || _saving
                              ? null
                              : () => _pickImage(fromCamera: true),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(S.itemsCaptureAction),
                        ),
                      OutlinedButton.icon(
                        onPressed: _imageBusy || _saving
                            ? null
                            : () => _pickImage(fromCamera: false),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(S.itemsFromGallery),
                      ),
                      if (_pendingOriginal != null || _hasExistingImage)
                        OutlinedButton.icon(
                          onPressed: _imageBusy || _saving
                              ? null
                              : _requestImageDelete,
                          icon: const Icon(Icons.delete_outline),
                          label: Text(S.itemsDeleteImage),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            // ── الباركود (س-131/س-132، D-126 — جدول جاهز من اليوم الأول
            // F-035) ──
            const SizedBox(height: 24),
            Text(S.itemsBarcodeSection,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              S.itemsBarcodeNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _barcodeController,
              decoration: InputDecoration(
                labelText: S.itemsBarcodeField,
                // س206 (م11 — طابور توحيد المكونات الموثق بس198): كان
                // الحقل على الإطار المحدد بينما العائلة الممتلئة الافتراضية
                // — فنُزع الإطار والعنوان الدائم والإرشاد الثانوي باقيان.
                // س270 (D-270): الإرشاد الثانوي نُزع ناسخاً هذا الشطر من
                // س206 — الواجهة تشرح نفسها (ملاحظة المالك الأولى على
                // 0.299) ورسالة التحقق تحمل القاعدة.
                suffixIcon: supportsCameraScan
                    ? IconButton(
                        tooltip: S.itemsScanByCamera,
                        icon: const Icon(Icons.qr_code_scanner),
                        onPressed: _saving
                            ? null
                            : () async {
                                final scan =
                                    widget.onScanBarcode ?? scanBarcode;
                                final code = await scan();
                                if (code == null || !mounted) return;
                                _barcodeController.text = code;
                                await _addBarcode();
                              },
                      )
                    : null,
              ),
              onSubmitted: (_) => _addBarcode(),
            ),
            const SizedBox(height: 8),
            if (_isEdit)
              if (_barcodes.isEmpty)
                Text(S.itemsNoCodesYet)
              else ...[
                for (final b in _barcodes)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.qr_code_2),
                    title: Text(b.barcode),
                    trailing: IconButton(
                      tooltip: S.itemsDeleteCode,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: _saving ? null : () => _deleteBarcode(b),
                    ),
                  ),
              ]
            else if (_pendingBarcodes.isEmpty)
              Text(S.itemsNoCodesSavedYet)
            else ...[
              for (final code in _pendingBarcodes)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.qr_code_2),
                  title: Text(code),
                  trailing: IconButton(
                    tooltip: S.itemsRemoveCode,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: _saving
                        ? null
                        : () => setState(() => _pendingBarcodes.remove(code)),
                  ),
                ),
            ],
            if (_isEdit) ...[
              const SizedBox(height: 24),
              // س-40: زر تعطيل/تفعيل — وزر الحذف غير موجود أصلاً في البطاقة
              OutlinedButton.icon(
                onPressed: _saving ? null : _toggleActive,
                icon: Icon(
                  widget.existing!.isActive
                      ? Icons.block
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  widget.existing!.isActive
                      ? S.itemsDisableItem
                      : S.itemsReenableItem,
                ),
              ),
            ],
          ],
        );
  }
}

/// صياغة رسائل الرفض المعروضة — نطق س-36 حرفاً في كود مكرر، وD-074 في
/// الاسم المطابق، والبقية بصيغها المعتمدة في السيناريوهات.
String itemErrorText(ItemValidationError error) {
  return switch (error) {
    ItemNameRequired() => S.partiesNameRequiredMsg,
    ItemSkuRequired() => S.itemsCodeRequiredMsg,
    ItemSkuTaken(:final duplicateSku, :final existingLabel) =>
      S.itemsCodeUsedBy(duplicateSku, existingLabel),
    ItemNameTaken(:final existingLabel) =>
      S.itemsNameMatchesExisting(existingLabel),
    ItemUnitMissing() => S.itemsBaseUnitRequired,
    ItemCurrencyMissing() => S.itemsCurrencyRequired,
    ItemPriceInvalid() => S.itemsPricePositive,
    ItemNameControlChars() => S.partiesNameControlChars,
    ItemSkuInvalidFormat(:final sku) => S.itemsCodeCharset(sku),
    // IT-3 (س345 — م8-2): حدود الأطوال والسقف المقترحة.
    ItemNameTooLong() => S.itemsNameTooLong(kItemNameMaxLength),
    ItemSkuTooLong() => S.itemsSkuTooLong(kItemSkuMaxLength),
    ItemCategoryTooLong() => S.itemsCategoryTooLong(kItemCategoryMaxLength),
    ItemPriceAboveCeiling() => S.itemsPriceAboveCeiling(kMaxItemPriceMinor),
    UnitNameRequired() => S.itemsUnitNameRequired,
    UnitNameTaken(:final existingName) =>
      S.itemsUnitNameMatchesExisting(existingName),
  };
}
