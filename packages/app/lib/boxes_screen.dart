import 'l10n/app_strings.dart';
import 'bank_recon_screen.dart';
import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'app_theme.dart' show diqqahLanesOf;
import 'empty_state.dart';
import 'form_guard.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'adaptive.dart';
import 'context_menu.dart';
import 'vouchers_screen.dart';
import 'dq_log.dart';

// س331 (قرار المالك بس330 «يمكن إفراد كشف الصندوق والمستودع بدفعة
// لاحقة»): كشف الصندوق يولد ومعه لوحة الشل — النقرة تفتح الكشف لوحةً
// فوق الحد وشاشةً كاملة عنده وأدنه.
import 'box_warehouse_statements.dart';
import 'desktop_shell.dart';

/// شاشة الصناديق — دفعة (6-ج) واجهات الإدخال (س-93، D-095 معروض):
/// القائمة من تقرير الصناديق لحظياً (الرصيد بمعادلة الصندوق ذاتها)،
/// وإنشاء صندوق يحصل آلياً على حسابه الورقي 111x التالي (D-086 معتمد)
/// وتعطيله آمن بلا أرصدة حصراً — والرسالة من المحرك برسالته لا
/// صياغة واجهة موازية.
class BoxesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const BoxesScreen({super.key, required this.db});

  @override
  State<BoxesScreen> createState() => _BoxesScreenState();
}

class _BoxesScreenState extends State<BoxesScreen> {
  List<CashBoxReportRow>? _rows;
  List<String>? _errors;
  String? _notice;

  // س331: الصندوق المختار — كشفه لوحة الشل فوق الحد (كالسجلات
  // القائمة: النقر تركيب باللوحة لا دفع مسار).
  CashBoxReportRow? _panelBox;

  /// س331: فوق الحد نقر الصندوق يركّب كشفه باللوحة — وعنده وأدنه
  /// الدفع بشاشة كاملة (بنية الضيّق القائمة حرفاً).
  void _openStatement(CashBoxReportRow row) {
    if (diqqahDesktopShellActive(context)) {
      if (_panelBox?.boxId == row.boxId) return;
      setState(() => _panelBox = row);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BoxStatementPage(
          db: widget.db,
          boxId: row.boxId,
          boxName: row.name,
        ),
      ),
    );
  }

  /// س331: جسم لوحة الشل — بديل الفراغ بلسانه قبل أول اختيار فكشف
  /// المختار مضمّناً (بلا رجوع — الشل يملك التنقل).
  Widget _desktopPanelBody() {
    final box = _panelBox;
    if (box != null) {
      return BoxStatementPage(
        db: widget.db,
        boxId: box.boxId,
        boxName: box.name,
        embedded: true,
      );
    }
    return boxStatementPanelPlaceholder();
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final rows = await widget.db.cashBoxesReport();
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _errors = null;
    });
  }

  void _openNew() {
    Navigator.of(context)
        .push<bool>(
          MaterialPageRoute<bool>(
              builder: (_) => BoxEditScreen(db: widget.db)),
        )
        .then((created) {
          if (created == true) _reload();
        });
  }

  Future<void> _disable(CashBoxReportRow box) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title:       Text(S.boxesDisableTitle),
        content: Text(
            S.boxesDisableBody(box.name, box.accountCode)),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child:       Text(S.warehousesDisableAction)),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.db.disableCashBox(box.boxId);
      if (!mounted) return;
      setState(() => _notice =
          S.boxesDisabledDone(box.name, box.accountCode));
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'box.disable');
      if (!mounted) return;
      // رسالة المحرك برسالتها: «برصيد قائم — تعطيله غير آمن...»
      setState(() => _errors = ['$e${dqTag(e)}']);
    }
  }

  @override
  Widget build(BuildContext context) {
    // س331: فوق حد م06 قائمة الصناديق عموداً أولاً وكشف المختار لوحة
    // ثانية («الشل يهجر الشاشة الشاشة») — وعنده وأدنه البنية القائمة.
    final desktopShell = diqqahDesktopShellActive(context);
    return Scaffold(
      appBar: AppBar(
        title:       Text(S.boxesTitle),
        // مدخل السندات والتحويلات والتسويات — حركتها حركة الصناديق،
        // والوحدة ليست بنداً مستقلاً بالهيكلية (D-094 معروض).
        actions: [
          IconButton(
            tooltip: S.boxesIntroNote,
            icon: const Icon(Icons.receipt_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                  builder: (_) => VouchersScreen(db: widget.db)),
            ),
          ),
          // درس CI (س36): زر الإنشاء في AppBar لا FAB — فالزر دائماً
          // مضروباً في RTL لا يحجبه شيء ويبنيه الهيكل مباشرة.
          TextButton.icon(
            onPressed: _openNew,
            icon: const Icon(Icons.add),
            label:       Text(S.boxesNewTitle),
          ),
        ],
      ),
      body: desktopShell
          ? DiqqahDesktopShell(
              // س330 (درس الهامش): القائمة تسكن عمودها بهامشها الأساسي
              // فالهامش التكيفي داخل العمود يسحقه إلى عرض صفر.
              master: _listBody(baseMargin: true),
              detail: _desktopPanelBody(),
            )
          : _listBody(baseMargin: false),
    );
  }

  /// جسم القائمة — س331 فصل بنية القائمة عن غلاف الشل فلا تتكرر.
  Widget _listBody({required bool baseMargin}) {
    final rows = _rows;
    final horizontal =
        baseMargin ? kDiqqahAdaptiveBaseMargin : diqqahAdaptiveHorizontalMargin(context);
    return ListView(
        // س208 (الدفعة 2 — الاتساق): الهامش الأفقي التكيفي م06 —
        // العريض يتوسّط والضيّق هامشه الأساسي حرفاً (وس331 داخل الشل:
        // الهامش الأساسي — درس س330).
        padding: EdgeInsets.fromLTRB(horizontal, 12, horizontal, 12),
        children: [
          if (_notice != null)
            Card(
              color: diqqahLanesOf(context).positive.bg,
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_notice!),
              ),
            ),
          if (_errors != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_errors!.join('\n'),
                    style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onErrorContainer)),
              ),
            ),
          if (rows == null)
            const Center(child: CircularProgressIndicator())
          else if (rows.isEmpty)
            // د6 (س315 — حالة الفراغ للشاشات الناقصة): القرص الهويّي
            // (س225) بدل النص العائم — واللسان القائم حرفاً.
            Center(
              child: DiqqahEmptyState(
                icon: Icons.account_balance_wallet_outlined,
                message: S.boxesEmptyHint,
              ),
            )
          else
            for (final row in rows)
              // س208: النمط الموحد — بطاقة بقائمة سياق س207 بفعاليات
              // المضيف القائمة حصراً (التعطيل للنشط حصراً — عرف س-93)
              // ونسخ المعرّف، والرصيد والأدوات القائمة ترِد كما هي.
              Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: Builder(builder: (context) {
                  // س236 (د10): بادئة البنك بمتغير محلي — فالتداخل
                  // المضفّر بسلسلة واحدة يُتعب — والوضوح أول.
                  final bankPrefix = row.isBank
                      ? '${S.bankWord} ${row.bankName ?? ''}'
                          '${row.accountNumber == null ? '' : ' — ${row.accountNumber}'} · '
                      : '';
                  return RecordContextMenu(
                  actions: [
                    if (row.isActive)
                      RecordContextAction(
                        label: S.boxesDisableAction,
                        icon: Icons.block_outlined,
                        onSelected: () => _disable(row),
                      ),
                    copyIdAction(context, row.boxId),
                  ],
                  child: ListTile(
                    // س331: نقرة الصندوق تفتح كشفه (لوحة فوق الحد وشاشة
                    // كاملة أدناه — عقد D-246: الافتراضي نقر البطاقة).
                    key: ValueKey('box_row_${row.boxId}'),
                    onTap: () => _openStatement(row),
                    // س236 (د10): البنكي بأيقونة الحساب الجاري.
                    leading: Icon(row.isBank
                        ? Icons.account_balance_outlined
                        : Icons.payments_outlined),
                    title: Text(row.name),
                    subtitle: Text(
                        S.boxesRowLine(bankPrefix, row.accountCode, row.currencyCode, row.isActive ? '' : S.rolesDisabledSuffix),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // س236: زر التسوية البنكية للصناديق الجارية
                        // البنكية النشطة حصراً — مستندها بنمط تسوية
                        // الصندوق (57) بمدخل رصيد كشف البنك.
                        if (row.isBank && row.isActive)
                          IconButton(
                            tooltip: S.bankReconTitle,
                            icon: const Icon(Icons.fact_check_outlined),
                            onPressed: () => Navigator.of(context)
                                .push<bool>(MaterialPageRoute<bool>(
                                    builder: (_) => BankReconScreen(
                                        db: widget.db, box: row)))
                                .then((posted) {
                              if (posted == true) _reload();
                            }),
                          ),
                        Text(formatMinorAmount(row.balanceBaseMinor)),
                        if (row.isActive)
                          IconButton(
                            tooltip: S.warehousesDisableAction,
                            icon: const Icon(Icons.block_outlined),
                            onPressed: () => _disable(row),
                          ),
                      ],
                    ),
                  ),
                  );
                }),
              ),
        ],
      );
  }
}

/// نموذج صندوق جديد (D-086 معتمد): الاسم والعملة — والحساب الورقي
/// 111x التالي ينشأ آلياً معه من المحرك، والاسم المكرر يُرفض برسالته.
class BoxEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const BoxEditScreen({super.key, required this.db});

  @override
  State<BoxEditScreen> createState() => _BoxEditScreenState();
}

class _BoxEditScreenState extends State<BoxEditScreen> {
  final TextEditingController _name = TextEditingController();

  /// س236 (د10 — النوع الجارٍ من الترحيلة v38): نقدي افتراضاً أو جارٍ
  /// بنكي — ومع الجاري اسم البنك ورقم الحساب (بيتان بيانيان).
  String _kind = 'cash';
  final TextEditingController _bankName = TextEditingController();
  final TextEditingController _accountNumber = TextEditingController();

  int _currencyId = 1;
  List<CurrencyRow> _currencies = [];
  List<String>? _errors;
  bool _busy = false;

  /// بوابة التحميل — نمط initialValue الموثق.
  bool _loaded = false;

  /// ن-17/د7 (س322 — D-280): لقطة النقاوة — صورة محتوى النموذج
  /// القابل للتحرير (نمط unit_groups_screen نفسه: النموذج الموصول
  /// كان خارج حرس س316 فمغادرته بمحتوى غير محفوظ كانت تفقده صمتاً).
  String? _pristineSnapshot;

  /// ن-17: صورة المحتوى القابل للتحرير — الاسم والنوع والعملة وبيتا
  /// الجاري (اسم البنك ورقم الحساب).
  String _serializeFormState() => [
        _name.text,
        _kind,
        _currencyId,
        _bankName.text,
        _accountNumber.text,
      ].join('¶');

  void _capturePristineFormState() =>
      _pristineSnapshot = _serializeFormState();

  /// ن-17: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final currencies = await widget.db.currenciesOf();
    if (!mounted) return;
    setState(() {
      _currencies = currencies;
      final base = currencies.where((c) => c.isBase).toList();
      _currencyId = base.isEmpty ? 1 : base.first.id;
      _loaded = true;
    });
    // ن-17 (س322 — D-280): لقطة وضع الإنشاء عقب اكتمال التحميل.
    _capturePristineFormState();
  }

  @override
  void dispose() {
    _name.dispose();
    _bankName.dispose();
    _accountNumber.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _errors = [S.boxesNameRequired]);
      return;
    }
    setState(() {
      _busy = true;
      _errors = null;
    });
    try {
      await widget.db.createCashBox(
        name: _name.text.trim(),
        currencyId: _currencyId,
        kind: _kind,
        bankName: _bankName.text,
        accountNumber: _accountNumber.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      await dqLog(widget.db, e, context: 'box.save');
      if (!mounted) return;
      // رسالة المحرك برسالتها: «اسم الصندوق «...» مستخدم سلفاً» أو
      // «عملة الصندوق غير معروفة» — بلا صياغة موازية (الصدق أولاً).
      setState(() {
        _errors = ['$e${dqTag(e)}'];
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(S.boxesNewTitle)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    // ن-17 (س322 — D-280): حماية الفقدان — مغادرة النموذج بمحتوى غير
    // محفوظ تُوقف على نافذة القرار — والحفظ الناجح يغلق بمساره
    // المباشر (pop) فلا يمر بالبوابة (عقد س316 نفسه).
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
      appBar: AppBar(title:       Text(S.boxesNewTitle)),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                if (_errors != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_errors!.join('\n'),
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer)),
                    ),
                  ),
                TextField(
                  controller: _name,
                  decoration:       InputDecoration(
                      labelText: S.boxesNameField),
                ),
                DropdownButtonFormField<int>(
                  initialValue: _currencyId,
                  decoration:       InputDecoration(
                      labelText: S.boxesCurrencyNote),
                  items: [
                    for (final c in _currencies)
                      DropdownMenuItem<int>(
                          value: c.id,
                          child: Text('${c.code} ${c.name}')),
                  ],
                  onChanged: (value) =>
                      setState(() => _currencyId = value ?? 1),
                ),
                // س236 (د10): نوع الصندوق — نقدي أو جارٍ بنكي.
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  decoration:  InputDecoration(
                      labelText: S.boxKindLabel),
                  items:  [
                    DropdownMenuItem<String>(
                        value: 'cash', child: Text(S.cashOption)),
                    DropdownMenuItem<String>(
                        value: 'bank', child: Text(S.bankKindLabel)),
                  ],
                  onChanged: (value) =>
                      setState(() => _kind = value ?? 'cash'),
                ),
                if (_kind == 'bank') ...[
                  TextField(
                    controller: _bankName,
                    decoration:  InputDecoration(
                        labelText: S.bankNameFieldLabel),
                  ),
                  TextField(
                    controller: _accountNumber,
                    decoration:  InputDecoration(
                        labelText: S.bankAccountNumberLabel),
                  ),
                ],
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _save,
                  child:       Text(S.boxesCreateAction),
                ),
              ],
            ),
      ),
    );
  }
}
