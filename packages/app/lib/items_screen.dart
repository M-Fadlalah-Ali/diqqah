import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:drift/drift.dart' show Variable;

import 'adaptive.dart';
import 'desktop_shell.dart';
// س330: جسم حركة المادة القائم — وجه «حركة الصنف» أعلى البطاقة يعرضه
// ذاته فلا نسختين (عرف F-166).
import 'statement_views.dart' show ItemStockMovesBody;
import 'money_field.dart' show AmountField, setAmountMinor;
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

// الأجزاء أدناه تكمل هذه المكتبة (نقل حرفي — الخطوة 8-ب):
// كل جزء وحدة متماسكة، والفصل تنظيمي فقط فالخصوصية والمفاتيح كما هي.
part 'item_edit.part.dart';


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
  /// س486 (IT-5): التسعير الجماعي فعل «تغيير الأسعار» — من لا يملكه
  /// لا يرى بابه (المحرك يرفضه وحده — الآلية المزدوجة).
  late final Future<bool> _canChangePrices = loadSession(widget.db)
      .then((s) =>
          (s?.isReadOnly ?? false) ||
          !(s?.allowsAction('items', kItemsPriceKey) ?? true));
  late final Future<bool> _writesBlocked = loadSession(widget.db)
      .then((s) =>
          (s?.isReadOnly ?? false) ||
          !(s?.allowsAction('items', kItemsCreateKey) ?? true));


  String _query = '';

  // لوحة الشل للأصناف: بطاقة سجلها نموذج تعديل (كالأطراف) فاللوحة
  // تضمّن البطاقة القائمة بعينها — وكل تركيب مفتاحه جديد فلا بطاقة
  // تُورّث حقول سابقتها، والحفظ المضمّن يعيد المحفوظ نقياً من
  // الجدول فلا حرس زور بعده. (س329.)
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
    // فوق الحد يفتح الاختيار بطاقة المختار باللوحة (تضمين البطاقة القائمة لا
    // اختراع تفاصيل) — وعنده وأدنه الدفع بشاشة كاملة كما كان حرفاً فلا موضع
    // مختبر قائم يتحرك. (س329.)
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
              // حقل البحث على نمط العائلة الممتلئة بعنوان دائم وأيقونة البحث
              // المسبقة — توحيد الحقل الوحيد المخالف بين الشاشات. (س198.)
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
                // شحنة [kListDisplayPageSize] صفّاً ثم زر التوسيع بعدّاد الباقي —
                // والتدفق كامل كما هو والحد بناء واجهة حصراً.
                // (د6/س315/س221/س223.)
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
          // س486 (IT-5): بابها فعل «تغيير الأسعار» — سعر الشراء هو
          // التكلفة فليست بيد أي حامل للوحدة.
          FutureBuilder<bool>(
            future: _canChangePrices,
            builder: (context, canPrice) => IconButton(
              tooltip: S.itemsBulkPriceUpdate,
              icon: const Icon(Icons.trending_up_outlined),
              onPressed: (canPrice.data ?? false)
                  ? () {
                      // القائمة تتغذى من watch() فتتجدد ذاتياً بعد الترقية
                      // بلا إعادة تحميل يدوي (نمط الدفق الموثق أعلاه).
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PriceUpdateScreen(db: widget.db),
                        ),
                      );
                    }
                  : null,
            ),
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
      // على العريض زر الإنشاء يقيم جهة البداية فوق عمود القائمة (اليمين
      // بالعربية) لا فوق لوحة البطاقة — وعلى الضيّق موضعه القائم حرفاً
      // (endFloat الافتراضي بلا مساس). (س326/عقد الفواتير والطلبات.)
      floatingActionButtonLocation:
          desktopShell ? FloatingActionButtonLocation.startFloat : null,
      // فوق الحد القائمة عمود الشل الأول ولوحة البطاقة ثانية (التوسيط سقط
      // بالهجرة بنص القرار) — وعنده وأدنه التوسيط القائم حرفاً فلا موضع
      // مختبر يتحرك. (س329.)
      body: desktopShell
          ? DiqqahDesktopShell(
              master: listBody,
              detail: _desktopPanelBody(),
            )
          : DiqqahAdaptiveCenter(child: listBody),
    );
  }
}
