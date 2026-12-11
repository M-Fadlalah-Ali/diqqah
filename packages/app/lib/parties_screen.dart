import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'empty_state.dart';
import 'form_guard.dart';
import 'input_formatters.dart';
import 'list_display.dart';
import 'context_menu.dart';
import 'reports_screen.dart' show formatMinorAmount;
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
  String _query = '';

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

  void _openNewParty() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartyEditScreen(db: widget.db),
      ),
    );
  }

  void _openParty(Party party) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartyEditScreen(db: widget.db, existing: party),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.homePartiesNav)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewParty,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(S.partiesAddParty),
      ),
      body: DiqqahAdaptiveCenter(
          child: Column(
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
                    final kind = PartyKind.fromStorage(party.kind);
                    // س207 (بند 2): قائمة السياق الموحدة — فعالياتها
                    // القائمة حصراً بنمط الفواتير.
                    return RecordContextMenu(
                      actions: [
                        RecordContextAction(
                          label: S.partiesOpenParty,
                          icon: Icons.person_outline,
                          onSelected: () => _openParty(party),
                        ),
                        copyIdAction(context, party.id),
                      ],
                      child: ListTile(
                        leading: Icon(
                          party.isActive
                              ? Icons.person_outline
                              : Icons.person_off_outlined,
                        ),
                        title:
                            Text(partyDisplayLabel(party.name, party.number)),
                        subtitle: Text(
                          kind.label +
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
      )),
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
  });

  @override
  State<PartyEditScreen> createState() => _PartyEditScreenState();
}

class _PartyEditScreenState extends State<PartyEditScreen> {
  late final TextEditingController _number;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _credit = TextEditingController();

  /// مدة السداد بالأيام — د6 (س175) المتابعات اليومية (س74/D-184
  /// «أو الزمن»): الفراغ بلا مدة فلا متابعة زمنية، والموجب حصراً.
  final _termDays = TextEditingController();
  late PartyKind _kind;

  /// العملة الأساسية حصراً حتى تُبنى جدول العملات (D-017/D-066).
  static const int _baseCurrencyId = 1;

  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final party = widget.existing;
    if (party != null) {
      _number = TextEditingController(text: party.number);
      _name.text = party.name;
      _phone.text = party.phone ?? '';
      _address.text = party.address ?? '';
      // مفصولاً (D-102): الحد مبلغ فتُعرض فوائله أثناء الكتابة.
      _credit.text = party.creditLimitBaseMinor == null
          ? ''
          : groupDigits(party.creditLimitBaseMinor!);
      _termDays.text =
          party.paymentTermDays != null ? '${party.paymentTermDays}' : '';
      _kind = PartyKind.fromStorage(party.kind);
    } else {
      _number = TextEditingController();
      _kind = PartyKind.customer;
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
    return parseGroupedInt(text, fallback: -1);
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

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final draft = PartyDraft(
        number: _number.text,
        name: _name.text,
        phone: _phone.text,
        address: _address.text,
        kind: _kind,
        currencyId: _baseCurrencyId,
        creditLimitBaseMinor: _parseCreditLimit(),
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
          kind: _kind.storageValue,
          phone: draft.phone,
          address: draft.address,
          defaultCurrencyId: _baseCurrencyId,
          creditLimitBaseMinor: draft.creditLimitBaseMinor,
          paymentTermDays: _parseTermDays(),
        );
      } else {
        final partyId = await widget.db.insertParty(
          number: sanitizeFreeName(draft.number),
          name: sanitizeFreeName(draft.name),
          kind: _kind.storageValue,
          phone: draft.phone,
          address: draft.address,
          defaultCurrencyId: _baseCurrencyId,
          creditLimitBaseMinor: draft.creditLimitBaseMinor,
          paymentTermDays: _parseTermDays(),
          // D-286: وسم العجالة للمتابعة — من شاشة الأطراف صفر حرفاً.
          quickCreated: widget.quickCreate,
        );
        if (!mounted) return;
        // D-286: معرف المنشأ يعود لطالبه من المستند.
        Navigator.of(context).pop(partyId);
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleActive() async {
    final party = widget.existing;
    if (party == null || _saving) return;
    await widget.db.setPartyActive(party.id, active: !party.isActive);
    if (!mounted) return;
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
          title: Text(_isEdit ? S.partiesCardTitle : S.partiesNewCardTitle),
          actions: [
            TextButton(
              onPressed: _saving ? null : _save,
              child: Text(S.itemsSaveAction),
            ),
          ],
        ),
        body: ListView(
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
              decoration: InputDecoration(
                labelText: S.partiesNumberField,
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
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: S.partiesPhoneOptional),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              decoration: InputDecoration(labelText: S.partiesAddressOptional),
            ),
            const SizedBox(height: 16),
            SegmentedButton<PartyKind>(
              segments: [
                for (final kind in PartyKind.values)
                  ButtonSegment(value: kind, label: Text(kind.label)),
              ],
              selected: {_kind},
              onSelectionChanged: (selection) =>
                  setState(() => _kind = selection.first),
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
              TextFormField(
                controller: _credit,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                onChanged: (_) => setState(() {}), // المعاينة اللحظية (D-102)
                decoration: InputDecoration(
                  labelText: S.partiesCreditLimitOptional,
                  suffixText: parseGroupedInt(_credit.text) > 0
                      ? S.itemsEqualsInBase(
                          formatMinorAmount(parseGroupedInt(_credit.text)))
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              // ── مدة السداد — د6 (س175) المتابعات اليومية (س74/D-184
              //    «أو الزمن»): السقف الزمني بجانب السقف المبلغي أعلاه.
              TextFormField(
                controller: _termDays,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: S.partiesPaymentDaysOptional,
                ),
              ),
            ],
            if (_isEdit) ...[
              const SizedBox(height: 24),
              // س-33: زر تعطيل/تفعيل — وزر الحذف غير موجود أصلاً في البطاقة
              OutlinedButton.icon(
                onPressed: _saving ? null : _toggleActive,
                icon: Icon(
                  party!.isActive ? Icons.block : Icons.check_circle_outline,
                ),
                label: Text(
                  party.isActive
                      ? S.partiesDisableParty
                      : S.partiesReenableParty,
                ),
              ),
            ],
          ],
        ),
      ),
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
    PartyNameControlChars() => S.partiesNameControlChars,
    PartyNumberInvalidFormat(:final number) => S.partiesNumberCharset(number),
  };
}
