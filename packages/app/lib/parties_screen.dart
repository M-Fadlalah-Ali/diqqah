import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:drift/drift.dart' show Variable;

import 'adaptive.dart';
import 'desktop_shell.dart';
import 'empty_state.dart';
// س330: جسم كشف حساب الطرف القائم — وجه «كشف الحساب» أعلى البطاقة
// يعرضه ذاته فلا نسختين (عرف F-166).
import 'statement_views.dart' show PartyStatementBody;
import 'form_guard.dart';
import 'money_field.dart' show AmountField, setAmountMinor;
import 'list_display.dart';
import 'context_menu.dart';
import 'dq_log.dart' show dqLog;
import 'user_rows.dart'
    show fetchUserListRows;
import 'session.dart';
import 'l10n/app_strings.dart';

/// شاشة الأطراف (F-020/F-021 — دفعة م1 الأولى، س-29..س-35).
///
/// - القائمة تعرض الجميع بصيغة «الاسم (الرقم)» مرتبة بالترتيب الرقمي
///   الذكي (1، 2، 10 لا 1، 10، 2 — D-063).
/// - البحث خانة واحدة جامعة (الاسم والرقم والهاتف) بكلمات متفرقة تلتقي
///   وتطبيع عربي في البحث فقط (D-064/س-31)، والنتيجة الفارغة رسالة لا
///   صمت (س-31).
/// - المعطّل يظهر بشارة لا يُخفى: إعادة التفعيل ممكنة متى شئت (س-33)،
///   أما استبعاد المعطل فهو موضع «قوائم الاختيار الجديد» في الفواتير
///   لاحقاً لا موضع القائمة الإدارية هذه.
/// - زر الحذف غير موجود أصلاً في أي بطاقة (س-33).
class PartiesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const PartiesScreen({super.key, required this.db});

  @override
  State<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends State<PartiesScreen> {
  /// س408 (ج-1 — كتالوق §6): أزرار الكتابة تختفي من واجهة دور
  /// القراءة فقط (الآلية المزدوجة — والمحرك يرفض الكتابة وحده):
  /// زر إنشاء هذا السطح يغيب لصاحب الدور القارئ.
  /// س409 (ج-2): وزيادة — فعل الإنشاء الفعّال (الدور + الاستثناء)
  /// تدرجه: من لا يملك إنشاء الوحدة لا يرى زره (المحرك يرفضه
  /// وحده — الآلية المزدوجة).
  late final Future<bool> _writesBlocked = loadSession(widget.db)
      .then((s) =>
          (s?.isReadOnly ?? false) ||
          !(s?.allowsAction('parties', kPartiesCreateKey) ?? true));

  String _query = '';

  // ── س329 (مسار التجربة الموحد — الدفعة الثالثة): لوحة الشل ──
  // الأطراف أول سجلَي الدفعة التحاقاً بشل العمودين، وفرقها الجوهري عن
  // السجلات المستندية أن بطاقة السجل **نموذج تعديل** لا شاشة تفاصيل
  // عرض — فاللوحة تضمّن البطاقة القائمة بعينها (لا شاشة مخترعة):
  // الاختيار يركّب بطاقة المختار باللوحة، والإنشاء يركّب البطاقة
  // الفارغة، والحفظ المضمّن يبقى باللوحة (لا رجوع) ويُعاد تركيب
  // البطاقة من المحفوظ نقية فلا حرس زور بعده — وكل تركيب مفتاحُه
  // جديد فلا بطاقة تُورّث حقول سابقتها أبداً.
  Party? _panelParty;

  /// بطاقة جديدة باللوحة — البطاقة الفارغة لاحقاً للإنشاء.
  bool _panelNew = false;

  /// مفتاح بطاقة اللوحة الحية — يُستبدل مع كل تركيب فتُبنى البطاقة
  /// نقية من سجلها، وبه يسأل السجل عن محتواها المتسخ قبل مغادرتها.
  GlobalKey<_PartyEditScreenState>? _panelFormKey;

  /// هل بطاقة اللوحة الحالية متسخة بمحتوى غير محفوظ؟ — سؤال البطاقة
  /// نفسها (د7/س316) لا صورة قديمة عندها.
  bool get _panelDirty =>
      _panelFormKey?.currentState?.hasUnsavedEdits ?? false;

  /// مغادرة بطاقة اللوحة المتسخة تُوقف على نافذة القرار (د7/س316
  /// بروحها المضمّنة: مغادرة البطاقة بمحتوى غير محفوظ قرار صريح لا
  /// نقرة عابرة على سجل آخر) — والنظير القائم أعلاه يغلق طريقه بنفسه
  /// (سياق PopScope) أما لوحة الشل فلا إغلاقاً أصلاً.
  Future<bool> _confirmPanelLeave() async {
    if (!_panelDirty) return true;
    return confirmDiscardDraftFormChoice(context);
  }

  /// الحفظ المضمّن بلوحة الشل — البطاقة تعيد المحفوظ نقياً من الجدول
  /// فيُركّبه السجل بطاقتها القائمة (لا فارغة بعد الإنشاء فتفقد أثر
  /// ما حُفظ للتو) ويُركّب المفتاح الجديد فتسقط نقاوة الحفظ من الحرس.
  void _onPanelSaved(Party saved) {
    setState(() {
      _panelParty = saved;
      _panelNew = false;
      _panelFormKey = GlobalKey<_PartyEditScreenState>();
    });
  }

  /// د6 (س315 — التقسيم المتدرج للشاشات الناقصة): الحد المتدرج بنمط
  /// list_display.dart (س221/س223) — شحنة [kListDisplayPageSize] صفّاً
  /// ثم توسيع بضغطة ويصفر مع كل كتابة بحث جديدة فالبحث المنعش يبدأ
  /// من أعلى القائمة — والتدفق كامل كما هو والحد بناء واجهة حصراً.
  int _displayLimit = kListDisplayPageSize;

  // التدفق يُنشأ مرة واحدة لعمر الحالة لا عند كل بناء (علّة CI 2026-10-29
  // س23): تمرير تدفق جديد في build يعيد StreamBuilder الاشتراك عند كل إعادة
  // بناء فيحلّق الجلب والتحديث بلا نهاية — لا تستقر pumpAndSettle قط ولا
  // يهدأ ملف الاختبار، والتطبيق نفسه يهدر اشتراكات قاعدة البيانات.
  late final Stream<List<Party>> _partiesStream =
      widget.db.select(widget.db.parties).watch().map(
            (rows) => [...rows]
              ..sort((a, b) => comparePartyNumbers(a.number, b.number)),
          );

  Future<void> _openNewParty() async {
    // س329: فوق الحد البطاقة الجديدة باللوحة لا بشاشة منبثقة (عقد
    // الفواتير والطلبات) — ومغادرة بطاقة متسخة تُوقف على نافذة القرار.
    if (diqqahDesktopShellActive(context)) {
      if (_panelNew) return;
      if (!await _confirmPanelLeave()) return;
      setState(() {
        _panelParty = null;
        _panelNew = true;
        _panelFormKey = GlobalKey<_PartyEditScreenState>();
      });
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartyEditScreen(db: widget.db),
      ),
    );
  }

  /// س410 (ج-3 — أطراف المندوب): نطاق من يرى الطرف — حوار بمناسيب
  /// المستخدمين (المندوب يرى عملاءه) بعين عرف المستودعات.
  Future<void> _scopeDialog(Party party) async {
    final db = widget.db;
    try {
      final users = await fetchUserListRows(db);
      final selfId = (await db.sessionUser())?.id;
      final scoped = (await db.userPartyScope(party.id)).toSet();
      if (!mounted) return;
      final selected = <int>{...scoped};
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(S.scopeUsersTitle),
            content: SizedBox(
              width: 360,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text(S.scopeUsersIntro,
                      style: Theme.of(dialogContext).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  for (final user in users)
                    if (user.id != selfId)
                      CheckboxListTile(
                        dense: true,
                        key: ValueKey('party_scope_user_${user.id}'),
                        value: selected.contains(user.id),
                        title: Text(user.name),
                        onChanged: (v) => setDialogState(() =>
                            v == true
                                ? selected.add(user.id)
                                : selected.remove(user.id)),
                      ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(S.stockCountCancelShort),
              ),
              FilledButton(
                key: const ValueKey('party_scope_save'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(S.scopeSaveAction),
              ),
            ],
          ),
        ),
      );
      if (saved != true) return;
      await db.setUserPartyScope(party.id, selected);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.scopeSaved)));
    } catch (e) {
      await dqLog(db, e, context: 'parties.scope');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.scopeLoadFailed)));
    }
  }

  Future<void> _openParty(Party party) async {
    // س329: فوق الحد يفتح الاختيار بطاقة المختار باللوحة (تضمين البطاقة
    // القائمة لا اختراع تفاصيل) — وعنده وأدنه الدفع بشاشة كاملة كما
    // كان حرفاً فلا موضع مختبر قائم يتحرك.
    if (diqqahDesktopShellActive(context)) {
      if (!_panelNew && _panelParty?.id == party.id) return;
      if (!await _confirmPanelLeave()) return;
      setState(() {
        _panelParty = party;
        _panelNew = false;
        _panelFormKey = GlobalKey<_PartyEditScreenState>();
      });
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartyEditScreen(db: widget.db, existing: party),
      ),
    );
  }

  /// س329: جسم لوحة الشل — بديل الفراغ بلسانه قبل أول اختيار، فبطاقة
  /// جديدة فوق أمر الإنشاء، فبطاقة المختار القائمة (تضمين لا تعديل —
  /// أزرارها وأفعالها حرفاً) — والشريط المضمّن بلا رجوع (الشل يملك
  /// التنقل: القائمة بجوار اللوحة أبداً لا تختفي).
  Widget _desktopPanelBody() {
    if (_panelParty != null) {
      return PartyEditScreen(
        key: _panelFormKey,
        db: widget.db,
        existing: _panelParty,
        embedded: true,
        onEmbeddedSaved: _onPanelSaved,
      );
    }
    if (_panelNew) {
      return PartyEditScreen(
        key: _panelFormKey,
        db: widget.db,
        embedded: true,
        onEmbeddedSaved: _onPanelSaved,
      );
    }
    return DiqqahEmptyState(
      icon: Icons.groups_outlined,
      message: S.desktopShellPickParty,
    );
  }

  @override
  Widget build(BuildContext context) {
    // س329 (مسار التجربة الموحد): فوق حد م06 يسكن سجل الأطراف شلَّ سطح
    // المكتب — القائمة عموداً أول ولوحة البطاقة المختارة ثانياً («الشل
    // يهجر الشاشةَ الشاشة» docs/20 §1.5) — وعنده وأدنه البنية القائمة
    // كما هي حرفاً فلا موضع مختبر قائم يتحرك.
    final desktopShell = diqqahDesktopShellActive(context);
    final listBody = Column(
      children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              // س206 (م11 من فحص الواجهات وفق M3 — آخر باقٍ حي من طابور
              // توحيد المكونات الموثق بس198): كان الحقل على النص الإرشادي
              // وحده بOutlineInputBorder بينما العائلة الممتلئة بعناوينها
              // الدائمة — فتوحّد بنمط م13 حرفاً: عنوان دائم بنفس اللسان
              // وأيقونة البحث المسبقة الباقية كما هي.
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: S.partiesSearchHint,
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
            child: StreamBuilder<List<Party>>(
              stream: _partiesStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snapshot.data!;
                final visible = all
                    .where(
                      (p) => PartySearchFields(
                        name: p.name,
                        number: p.number,
                        phone: p.phone ?? '',
                      ).matchesQuery(_query),
                    )
                    .toList();
                if (visible.isEmpty) {
                  // النتائج الفارغة برسالة لا بصمت (س-31) — د6 (س315):
                  // حالة الفراغ الحية (س225) بدل النص العائم — القرص
                  // الهويّي بأيقونة الحال واللسان القائم حرفاً.
                  return Center(
                    child: DiqqahEmptyState(
                      icon: all.isEmpty
                          ? Icons.groups_outlined
                          : Icons.search_off,
                      message: all.isEmpty
                          ? S.partiesEmptyHint
                          : S.partiesNoSearchResults,
                    ),
                  );
                }
                // د6 (س315 — التقسيم المتدرج): شحنة [kListDisplayPageSize]
                // صفّاً ثم زر التوسيع بعدّاد الباقي (س221/س223).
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
                    final party = shown[index];
                    // س498 (PR-7): نوع مجهول بصفٍّ (بيانات شاذة V-5) —
                    // اللسان يعرض الخام بلا تسمية كاذبة والقائمة تعمل.
                    PartyKind? kind;
                    for (final k in PartyKind.values) {
                      if (k.storageValue == party.kind) {
                        kind = k;
                        break;
                      }
                    }
                    // س207 (بند 2): قائمة السياق الموحدة — فعالياتها
                    // القائمة حصراً بنمط الفواتير.
                    return RecordContextMenu(
                      actions: [
                        RecordContextAction(
                          label: S.partiesOpenParty,
                          icon: Icons.person_outline,
                          onSelected: () => _openParty(party),
                        ),
                        // س410 (ج-3 — أطراف المندوب): نطاق من يرى
                        // الطرف — حوار المستخدمين (جلستك مخفاة).
                        RecordContextAction(
                          label: S.scopeUsersTitle,
                          icon: Icons.visibility_outlined,
                          onSelected: () => _scopeDialog(party),
                        ),
                        copyIdAction(context, party.id),
                      ],
                      child: ListTile(
                        // س329: مفتاح الصف الموحد بنمط بطاقات السجلات
                        // المهاجرة (party_row_ — عرف س326/س327).
                        key: ValueKey('party_row_${party.id}'),
                        leading: Icon(
                          party.isActive
                              ? Icons.person_outline
                              : Icons.person_off_outlined,
                        ),
                        title:
                            Text(partyDisplayLabel(party.name, party.number)),
                        subtitle: Text(
                          (kind?.label ?? party.kind) +
                              (party.phone == null ? '' : ' · ${party.phone}'),
                        ),
                        trailing: party.isActive
                            ? null
                            : Chip(
                                label: Text(S.itemsDisabledBadge),
                                visualDensity: VisualDensity.compact,
                              ),
                        onTap: () => _openParty(party),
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
      appBar: AppBar(title: Text(S.homePartiesNav)),
      floatingActionButton: FutureBuilder<bool>(
        future: _writesBlocked,
        builder: (fabContext, writes) =>
            (writes.data ?? false)
                ? const SizedBox.shrink()
                : FloatingActionButton.extended(
                    onPressed: _openNewParty,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(S.partiesAddParty),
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

/// بطاقة طرف — إضافة أو تعديل (F-020، س-29/س-32).
///
/// - الرقم يقترح آلياً للجديد ويُعدَّل قبل الحفظ حصراً، وفي التعديل لا
///   حقل تعديل له أصلاً (D-063) — الهوية الثابتة التي ترتبط بها المعاملات
///   (D-062).
/// - الاسم إلزامي وحده (س-29) ومنع تكراره الحرفي صارم (D-065).
/// - العملة معبأة مسبقاً بالأساسية ولا تُحفظ فارغة (D-066) — الخانة
///   الوحيدة المعرفة حتى الآن هي الأساسية (D-017)، والتغيير يُفتح مع
///   جدول العملات في دفعته.
/// - حد الائتمان اختياري للعميل والمزدوج، والفراغ فيه «بلا سقف» مشروع
///   (س-34/F-023).
class PartyEditScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final Party? existing;

  /// س329 (مسار التجربة الموحد — لوحة الشل): البطاقة مضمّنة بلوحة
  /// العمودين فوق الحد — لا رجوع بشريطها (الشل يملك التنقل) وحفظها
  /// وتعطيلها يبقيان باللوحة (لا رجوع pop) بل يُعاد المحفوظ نقياً
  /// لسجلها فيركّبه — وعند القيمة الكاذبة (الشاشة الكاملة على الضيّق)
  /// البنية القائمة كما هي حرفاً.
  final bool embedded;

  /// الحفظ/التعطيل المضمّن يعيد السجل المحفوظ نقياً من الجدول —
  /// فبعد الإنشاء تُركّب بطاقة المحفوظ القائمة (لا فارغة تفقد أثر
  /// ما حُفظ للتو) وبعد التعديل تنعش بطاقته والقائمةُ تتحدث بالتدفق.
  final void Function(Party saved)? onEmbeddedSaved;

  /// D-286 (س272 — الإضافة الفورية): تعبئة مسبقة بالاسم والنوع من
  /// جهة المستند الطالب (بيع ← عميل، شراء ← مورد) — البطاقة الكاملة
  /// نفسها بلا نموذج مكرر، والنوع مستنتج قابل للتغيير بيد المستخدم.
  final String? prefillName;
  final String? prefillKind;
  final bool quickCreate;

  const PartyEditScreen({
    super.key,
    required this.db,
    this.existing,
    this.prefillName,
    this.prefillKind,
    this.quickCreate = false,
    this.embedded = false,
    this.onEmbeddedSaved,
  });

  @override
  State<PartyEditScreen> createState() => _PartyEditScreenState();
}

class _PartyEditScreenState extends State<PartyEditScreen> {
  /// س500 (PR-8): ليس final — البطاقة قد يُستبدل سجلها فيُعاد ملؤها
  /// (didUpdateWidget) فلا تورَّث حقول سابقه.
  late TextEditingController _number;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _credit = TextEditingController();

  /// مدة السداد بالأيام — د6 (س175) المتابعات اليومية (س74/D-184
  /// «أو الزمن»): الفراغ بلا مدة فلا متابعة زمنية، والموجب حصراً.
  final _termDays = TextEditingController();
  late PartyKind _kind;

  /// س498 (PR-7): النوع بخام تخزينه — البيانات الشاذة بنوع مجهول (V-5)
  /// تُعاد كما وُجدت عند الحفظ فلا تُخترع تسمية بقرار من الواجهة،
  /// والواجهة تُبنى على أقرب معروف (الحقول تعمل بلا انهيار).
  late String _kindStorage;

  /// العملة الأساسية حصراً حتى تُبنى جدول العملات (D-017/D-066).
  static const int _baseCurrencyId = 1;

  bool _saving = false;

  /// س500 (PR-8): فعلا الإنشاء والتعديل بوجه البطاقة — المحرك يرفض
  /// الكتابة وحده (س409: requireSessionAction بمفتاحَي parties.create
  /// وparties.edit) فصار الوجه يكشف الحقيقة قبل الكتابة لا بعدها: من
  /// لا يملك الفعل تفتح بطاقته حقولُه معطلة وزرّاه (الحفظ والتعطيل)
  /// غائبان — والعرض يبقى مع الوحدة دائماً (جدول §10 س409)، والجلسة
  /// الخالية تمر (عرف الجهاز الواحد س332).
  bool _createBlocked = false;
  bool _editBlocked = false;

  late final Future<(bool, bool)> _actionsBlockedFuture = loadSession(
          widget.db)
      .then((s) => (
            (s?.isReadOnly ?? false) ||
                !(s?.allowsAction('parties', kPartiesCreateKey) ?? true),
            (s?.isReadOnly ?? false) ||
                !(s?.allowsAction('parties', kPartiesEditKey) ?? true),
          ));

  /// هل الحقول قابلة للتحرير بوجه النموذج؟ — بوضع الإنشاء بفعل الإنشاء
  /// وبوضع التعديل بفعل التعديل.
  bool get _fieldsEnabled => _isEdit ? !_editBlocked : !_createBlocked;

  /// س330 (تصور المالك المعتمد): خيارا وجه البطاقة — البطاقة افتراضاً
  /// بلا إعداد («لا داعي لإعداد خاص بالافتراضية — الكلفة نقرة») —
  /// و«كشف الحساب» نقرة تعرض الكشف القائم مكان النموذج، والعودة
  /// نقرة تُعيد النموذج بمسودته سليمة (المتحكمات بحالتها فلا ضياع).
  bool _statementView = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _populateFields();
    _actionsBlockedFuture.then((blocked) {
      if (mounted) {
        setState(() {
          _createBlocked = blocked.$1;
          _editBlocked = blocked.$2;
        });
      }
    });
  }

  /// س500 (PR-8): ملء الحقول من سجل البطاقة — يستدعى عند البناء الأول
  /// وعند استبدال السجل (didUpdateWidget) فلا تُورَّث حقول سابقه.
  void _populateFields() {
    final party = widget.existing;
    if (party != null) {
      _number = TextEditingController(text: party.number);
      _name.text = party.name;
      _phone.text = party.phone ?? '';
      _address.text = party.address ?? '';
      // س472: حد الائتمان بلسان الإنسان (الأساس بخانتين).
      setAmountMinor(_credit, party.creditLimitBaseMinor ?? 0, 2);

      _termDays.text =
          party.paymentTermDays != null ? '${party.paymentTermDays}' : '';
      // س498 (PR-7): النوع المجهول لا يهدم البطاقة — أقرب معروف للواجهة
      // والخام يُعاد كما وُجد عند الحفظ.
      PartyKind known = PartyKind.customer;
      for (final k in PartyKind.values) {
        if (k.storageValue == party.kind) {
          known = k;
          break;
        }
      }
      _kind = known;
      _kindStorage = party.kind;
    } else {
      _number = TextEditingController();
      _kind = PartyKind.customer;
      _kindStorage = PartyKind.customer.storageValue;
      // D-286: الاسم من بحث المستند والنوع من جهته — والباقي حقول
      // مفتوحة يراها المستخدم فيكملها في جلسته الأولى.
      if (widget.prefillName != null && widget.prefillName!.trim().isNotEmpty) {
        _name.text = widget.prefillName!.trim();
      }
      if (widget.prefillKind == 'supplier') {
        _kind = PartyKind.supplier;
      }
      _suggestNumber();
    }
    // د7/س316 (D-280 — وضع التعديل): التعبئة كلها متزامنة فعقبها
    // اللقطة؛ والجديد لقطته عقب وصول المقترح أدناه (المسار الوحيد
    // الذي يكتب بعد البناء).
    if (_isEdit) {
      _capturePristineFormState();
    }
  }

  @override
  void didUpdateWidget(PartyEditScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // س500 (PR-8): استبدال سجل البطاقة يعيد ملأها من سجله الجديد —
    // مفاتيح الشل الجديدة تبني حالة جديدة فلا يصل هذا إلا بإعادة
    // استخدام صريحة (حرس متانة لا مسار يومي).
    if (widget.existing?.id != oldWidget.existing?.id) {
      _populateFields();
    }
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — النوع والرقم والاسم
  /// والهاتف والعنوان وحد الائتمان ومدة السداد.
  String _serializeFormState() => [
        '$_kind',
        _number.text,
        _name.text,
        _phone.text,
        _address.text,
        _credit.text,
        _termDays.text,
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  /// س329: الوجه العام للسؤال — به يسأل سجل الشل بطاقة لوحته عن
  /// محتواها المتسخ قبل مغادرتها (لا صورة قديمة عنده).
  bool get hasUnsavedEdits => _hasUnsavedEdits;

  @override
  void dispose() {
    _number.dispose();
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _credit.dispose();
    _termDays.dispose();
    super.dispose();
  }

  /// التوليد الآلي (D-063/س-29): مقترح لا يكتب فوق ما بدأ المستخدم
  /// بكتابته قبل اكتمال القراءة.
  Future<void> _suggestNumber() async {
    final suggestion = await widget.db.nextPartyNumberSuggestion();
    if (mounted && !_isEdit && _number.text.isEmpty) {
      setState(() => _number.text = suggestion);
    }
    // د7/س316 (D-280): لقطة الجديد عقب وصول المقترح — فالكتابة الآلية
    // جزء التحميل لا تحرير المستخدم (سلوك التوليد القائم بلا مساس).
    _capturePristineFormState();
  }

  /// قراءة حد الائتمان: الفراغ «بلا سقف» (null)؛ وإدخال شاذ (فائض طول
  /// مثلاً رغم قيد الأرقام) يعود -1 فيلتقطه مدقق المجال (س-34).
  int? _parseCreditLimit() {
    final text = _credit.text.trim();
    if (text.isEmpty) return null;
    return parseMoneyMinor(text, 2, fallback: -1);
  }

  /// قراءة مدة السداد: الفراغ بلا مدة (null) والحرس الموجب بالتخزين
  /// يخزّن الصفر والسالب null فلا مدة بلا معنى (د6 — س175).
  int? _parseTermDays() {
    final text = _termDays.text.trim();
    if (text.isEmpty) return null;
    return int.tryParse(text);
  }

  ExistingParty _asExisting(Party party) => ExistingParty(
        id: party.id,
        number: party.number,
        name: party.name,
        isActive: party.isActive,
      );

  /// س329 (لوحة الشل): إعادة قراءة السجل المحفوظ نقياً من الجدول —
  /// المصدر الواحد للقائمة واللوحة (ما وُجد بالجدول هو ما يُركّب).
  Future<Party> _reloadParty(int partyId) =>
      (widget.db.select(widget.db.parties)
            ..where((p) => p.id.equals(partyId)))
          .getSingle();

  /// س500 (PR-2): تغيير النوع بعد وجود مستندات قرارٌ مسمّى — عميل بذمم
  /// مفتوحة يصير مورداً فتنقلب دلالة رصيده في الكشوف والتنبيهات (وحقول
  /// الائتمان تخفى للمورد)؛ فالقلب بحوارٍ يعرفه صاحبه لا بصمت الحفظ.
  /// وبلا مستندات فالتبديل حرٌّ لا سؤال — بطاقة وُلدت بخطأ النوع
  /// تُصحَّح بلا حرس.
  Future<bool> _confirmKindChangeIfNeeded() async {
    final party = widget.existing;
    if (party == null) return true; // الجديد لا يقلب شيئاً قائماً
    if (_kindStorage == party.kind) return true; // النوع لم يتغير
    final docs = (await widget.db.customSelect(
      'SELECT COUNT(*) AS c FROM invoices WHERE party_id = ? AND is_deleted = 0',
      variables: [Variable.withInt(party.id)],
    ).getSingle()).data['c'] as int;
    if (docs == 0) return true; // بلا مستندات فلا قلب دلالة
    if (!mounted) return false;
    final go = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.partiesKindChangeTitle),
        content: Text(S.partiesKindChangeBody(party.name)),
        actions: [
          TextButton(
            key: const ValueKey('party_kind_change_cancel'),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.storageBackOut),
          ),
          FilledButton(
            key: const ValueKey('party_kind_change_confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.storageProceed),
          ),
        ],
      ),
    );
    return go == true;
  }

  Future<void> _save() async {
    if (_saving) return;
    // س500 (PR-2): تأكيد قلب النوع إن لزم قبل أي طريق.
    if (!await _confirmKindChangeIfNeeded()) return;
    setState(() => _saving = true);
    // س498 (PR-3): الحقول المخفية لا تُحفظ — صفحتا الحد والمدة خفيتان
    // للمورد وحده فقيمتاهما القديمة (من نوعٍ سابق) ممنوعتان من الحفظ
    // بصمت: الحفظ يطابق المرئي المدقق (D-170/D-174).
    final supplierOnly = _kind == PartyKind.supplier;
    final creditLimit = supplierOnly ? null : _parseCreditLimit();
    final termDays = supplierOnly ? null : _parseTermDays();
    try {
      final draft = PartyDraft(
        number: _number.text,
        name: _name.text,
        phone: _phone.text,
        address: _address.text,
        kind: _kind,
        currencyId: _baseCurrencyId,
        creditLimitBaseMinor: creditLimit,
      );
      final rows = await widget.db.select(widget.db.parties).get();
      final errors = validatePartyDraft(
        draft,
        existing: PartyUniquenessIndex.build(rows.map(_asExisting)),
        excludePartyId: widget.existing?.id,
      );
      if (errors.isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(partyErrorText(errors.first)),
              duration: const Duration(seconds: 4),
            ),
          );
        return;
      }
      if (_isEdit) {
        // س-155/D-153 (دفعة 17): الرقم يعدل بلفظ المالك (س50/1 «تمام»)
        // — والتفرد دُقق أعلاه بالمدقق المستثنياً النفس، والمعاملات
        // كلها بمعرفه الخفي فلا ينكسر بها شيء. والحفظ بطبقة النظافة
        // D-170 ذاتها التي دُقق بها فما يُخزَّن هو المرئي المدقق
        // (D-174 — الدفعة 20: اتساق الحفظ مع التدقيق).
        await widget.db.updatePartyDetails(
          widget.existing!,
          number: sanitizeFreeName(draft.number),
          name: sanitizeFreeName(draft.name),
          // س498 (PR-7): النوع المجهول ببيانات شاذة يُعاد خاماً كما
          // وُجد — لا إعادة تسمية كاذبة بقرار من الواجهة.
          kind: _kindStorage,
          phone: draft.phone,
          address: draft.address,
          // س498 (PR-1 — بأمر المالك ببينة PR): عملة الطرف القائمة
          // تُحفظ كما هي — كان الثابت الأساسية يمسحها بصمت فيمسح سجل
          // مستورد بالدولار عملتَه بمجرد تصحيح هاتف (علة عالية).
          defaultCurrencyId: widget.existing!.defaultCurrencyId,
          creditLimitBaseMinor: draft.creditLimitBaseMinor,
          paymentTermDays: termDays,
        );
      } else {
        final partyId = await widget.db.insertParty(
          number: sanitizeFreeName(draft.number),
          name: sanitizeFreeName(draft.name),
          kind: _kindStorage,
          phone: draft.phone,
          address: draft.address,
          defaultCurrencyId: _baseCurrencyId,
          creditLimitBaseMinor: draft.creditLimitBaseMinor,
          paymentTermDays: termDays,
          // D-286: وسم العجالة للمتابعة — من شاشة الأطراف صفر حرفاً.
          quickCreated: widget.quickCreate,
        );
        if (!mounted) return;
        // س329 (لوحة الشل): الحفظ المضمّن يبقى باللوحة (لا رجوع) —
        // يُعاد المحفوظ نقياً فيركّبه السجل بطاقته القائمة.
        if (widget.embedded) {
          final saved = await _reloadParty(partyId);
          if (!mounted) return;
          widget.onEmbeddedSaved?.call(saved);
          return;
        }
        // D-286: معرف المنشأ يعود لطالبه من المستند.
        Navigator.of(context).pop(partyId);
        return;
      }
      if (!mounted) return;
      // س329 (لوحة الشل): كذلك تعديل القائم — لا رجوع بل المحفوظ نقياً.
      if (widget.embedded) {
        final saved = await _reloadParty(widget.existing!.id);
        if (!mounted) return;
        widget.onEmbeddedSaved?.call(saved);
        return;
      }
      Navigator.of(context).pop();
    } catch (e) {
      // س498 (PR-5): فشل الحفظ صوت لا شاشة حمراء — يُسجَّل برمزه ولسان
      // مسمّى والكاتب يبقى بمسودته (أثره لم يضِع).
      await dqLog(widget.db, e, context: 'party.save');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
              content: Text(S.partiesActionFailedOf(e)),
              duration: const Duration(seconds: 5)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleActive() async {
    final party = widget.existing;
    if (party == null || _saving) return;
    // س498 (PR-4): التعطيل/التفعيل تأكيدٌ لا نقرة عمياء — الطرف عقدٌ
    // حي فواتيره قائمة وتغيّر حالته قرارٌ مسمّى (عرف الفواتير والأوامر).
    final deactivating = party.isActive;
    final go = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(deactivating
            ? S.partiesDeactivateConfirm(party.name)
            : S.partiesActivateConfirm(party.name)),
        actions: [
          TextButton(
            key: const ValueKey('party_toggle_cancel'),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.storageBackOut),
          ),
          FilledButton(
            key: const ValueKey('party_toggle_confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.storageProceed),
          ),
        ],
      ),
    );
    if (go != true) return;
    try {
      await widget.db.setPartyActive(party.id, active: !party.isActive);
    } catch (e) {
      // س498 (PR-4): الفشل مسمّى ومسجَّل لا صمت نقرة.
      await dqLog(widget.db, e, context: 'party.toggle_active');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
              content: Text(S.partiesActionFailedOf(e)),
              duration: const Duration(seconds: 5)));
      }
      return;
    }
    if (!mounted) return;
    // س329 (لوحة الشل): التعطيل والتفعيل المضمّنان يبقيان باللوحة —
    // يُعاد السجل نقياً فينعش لسانه الزر ويُركّب من المحفوظ.
    if (widget.embedded) {
      final saved = await _reloadParty(party.id);
      if (!mounted) return;
      widget.onEmbeddedSaved?.call(saved);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final party = widget.existing;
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
          title: Text(_isEdit ? S.partiesCardTitle : S.partiesNewCardTitle),
          actions: [
            // س330: زر الحفظ لوجه البطاقة حصراً — الكشف قراءة لا
            // تحرير فيها فلا حفظ فوقه. س500 (PR-8): FilledButton بأمر
            // D-271 (الرئيسي من الأفعال حاشيةً حواراتَه) وغائب لمن لا
            // يملك فعل وجهه — القراءة تبقى مع الوحدة دائماً.
            if (!_statementView && _fieldsEnabled)
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(S.itemsSaveAction),
              ),
          ],
        ),
        // س330 (تصور المالك المعتمد): خياران أعلى بطاقة القائم —
        // «بطاقة الحساب» افتراضاً و«كشف الحساب» نقرة (لوحة العريض
        // وشاشة الجوال كلاهما) — والجديد بلا خيارين أصلاً فلا كشف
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
                            value: false, label: Text(S.partyCardViewTab)),
                        ButtonSegment(
                            value: true, label: Text(S.partyStatementViewTab)),
                      ],
                      selected: {_statementView},
                      onSelectionChanged: (selection) =>
                          setState(() => _statementView = selection.first),
                    ),
                  ),
                  Expanded(
                    child: _statementView
                        ? PartyStatementBody(
                            db: widget.db,
                            partyId: party!.id,
                            partyName: party.name,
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
  /// «بطاقة الحساب» حين يُختار الكشف فوقه.
  Widget _formBody() {
    return ListView(
          padding: EdgeInsets.fromLTRB(
              diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
              16,
              diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
              16),
          children: [
            TextFormField(
              controller: _number,
              // س-155/D-153 (دفعة 17): الخانة مفتوحة في التعديل أيضاً بلفظ
              // المالك (س50/1 «تمام») — والمدقق أعلاه يرفض المكرر والمفرغ.
              enabled: _fieldsEnabled,
              onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
              decoration: InputDecoration(
                labelText: S.partiesNumberField,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              // س500 (PR-8): التركيز الأول للجديد هنا — الرقم مقترح
              // معبأ فالاسم أول ما تكتبه اليد.
              autofocus: !_isEdit,
              enabled: _fieldsEnabled,
              onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
              decoration: InputDecoration(
                labelText: S.itemsNameField,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              enabled: _fieldsEnabled,
              onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
              decoration: InputDecoration(labelText: S.partiesPhoneOptional),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              enabled: _fieldsEnabled,
              onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
              decoration: InputDecoration(labelText: S.partiesAddressOptional),
            ),
            const SizedBox(height: 16),
            SegmentedButton<PartyKind>(
              segments: [
                for (final kind in PartyKind.values)
                  ButtonSegment(value: kind, label: Text(kind.label)),
              ],
              selected: {_kind},
              // س500 (PR-8): النوع مقفول لمن لا يملك فعل وجهه.
              onSelectionChanged: _fieldsEnabled
                  ? (selection) => setState(() {
                        _kind = selection.first;
                        _kindStorage = selection.first.storageValue;
                      })
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              enabled: false,
              initialValue: S.itemsSyrianPoundBase,
              decoration: InputDecoration(
                labelText: S.partiesDefaultCurrency,
              ),
            ),
            if (_kind != PartyKind.supplier) ...[
              const SizedBox(height: 12),
              // س472: الحقل الموحد بلسان الإنسان — فسقطت معاينة
              // الترجمة (كانت تُترجم خام الإدخال).
              // س500 (PR-9): سطر المقياس يحمل العملة — من يكتب 5000
              // يرى 50.00 بعين الحقل ويعلم بأي عملة (المعاينة بلسان
              // الإنسان وحدها كانت بلا عملة).
              AmountField(
                controller: _credit,
                minorUnits: 2,
                enabled: _fieldsEnabled,
                onChanged: (_) => setState(() {}), // المعاينة اللحظية (D-102)
                onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                decoration: InputDecoration(
                  labelText: S.partiesCreditLimitOptional,
                  helperText: S.partiesCreditLimitScaleHint,
                ),
              ),
              const SizedBox(height: 12),
              // ── مدة السداد — د6 (س175) المتابعات اليومية (س74/D-184
              //    «أو الزمن»): السقف الزمني بجانب السقف المبلغي أعلاه.
              TextFormField(
                controller: _termDays,
                keyboardType: TextInputType.number,
                enabled: _fieldsEnabled,
                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: S.partiesPaymentDaysOptional,
                ),
              ),
            ],
            if (_isEdit && !_editBlocked) ...[
              const SizedBox(height: 24),
              // س-33: زر تعطيل/تفعيل — وزر الحذف غير موجود أصلاً في البطاقة
              OutlinedButton.icon(
                onPressed: _saving ? null : _toggleActive,
                icon: Icon(
                  widget.existing!.isActive
                      ? Icons.block
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  widget.existing!.isActive
                      ? S.partiesDisableParty
                      : S.partiesReenableParty,
                ),
              ),
            ],
          ],
        );
  }
}

/// صياغة رسائل الرفض المعروضة — نطق س-29 حرفاً في رقم مكرر، وD-065 في
/// الاسم المطابق، والبقية بصيغها المعتمدة في السيناريوهات.
String partyErrorText(PartyValidationError error) {
  return switch (error) {
    PartyNameRequired() => S.partiesNameRequiredMsg,
    PartyNumberRequired() => S.partiesNumberRequiredMsg,
    PartyNumberTaken(:final duplicateKey, :final existingLabel) =>
      S.partiesNumberUsedBy(duplicateKey, existingLabel),
    PartyNameTaken(:final existingLabel) =>
      S.partiesNameMatchesExisting(existingLabel),
    PartyCurrencyMissing() => S.partiesCurrencyRequired,
    PartyCreditLimitInvalid() => S.partiesCreditLimitPositive,
    // س500 (PR-6): سقفا الطول بلسانهما المعروض (نمط IT-3 القائم).
    PartyPhoneTooLong() => S.partiesPhoneTooLong(kPartyPhoneMaxLength),
    PartyAddressTooLong() => S.partiesAddressTooLong(kPartyAddressMaxLength),
    PartyNameControlChars() => S.partiesNameControlChars,
    PartyNumberInvalidFormat(:final number) => S.partiesNumberCharset(number),
  };
}
