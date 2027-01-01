part of 'vouchers_screen.dart';

// جزء من مكتبة السندات (vouchers_screen.dart — قُسِّم بس428 بالخطوة 8-ب/2 نقلًا حرفياً):
// محرر تسوية الصندوق. تاريخ القرارات والتجارب بسجل العمل.

/// نموذج تسوية صندوق: عجز أو زيادة على الحساب 57 بسبب إلزامي نصياً —
/// والفراغ يرفضه المدقق برسالته الحرفية. (س-92/س-17/س8/درس س2.)
class AdjustmentEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const AdjustmentEditScreen({super.key, required this.db});

  @override
  State<AdjustmentEditScreen> createState() => _AdjustmentEditScreenState();
}

class _AdjustmentEditScreenState extends State<AdjustmentEditScreen> {
  int? _boxId;
  CashAdjustmentDirection _direction = CashAdjustmentDirection.shortage;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _reason = TextEditingController();

  List<CashBoxReportRow> _boxes = [];
  List<String>? _errors;
  bool _busy = false;

  /// بوابة التحميل — نمط initialValue الموثق.
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ الافتراضي — نموذج التسوية.
    _date.text = todayIsoDate();
    _load();
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _boxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      _loaded = true;
    });
    // د7/س316 (D-280): لقطة النقاوة عقب التحميل — الصندوق والاتجاه
    // والتاريخ والمبلغ والسبب.
    _capturePristineFormState();
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — الصندوق والاتجاه والتاريخ
  /// والمبلغ والسبب.
  String _serializeFormState() => [
        '$_boxId|$_direction',
        _date.text,
        _amount.text,
        _reason.text,
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  @override
  void dispose() {
    _date.dispose();
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  CashAdjustmentDraft _buildDraft() {
    return CashAdjustmentDraft(
      dateText: _date.text.trim(),
      cashBoxId: _boxId ?? 0,
      direction: _direction,
      amountDocMinor: parseMoneyMinor(_amount.text.trim(), 2), // س469
      reason: _reason.text,
    );
  }

  Future<void> _save() async {
    if (_busy) return;
    final draft = _buildDraft();
    final structure = validateCashAdjustmentStructure(draft);
    if (structure.isNotEmpty) {
      setState(() => _errors = [
            for (final e in structure) describeCashAdjustmentValidationError(e)
          ]);
      return;
    }
    // س482 (DC-2): تأكيد قبل الترحيل الفوري.
    if (!await confirmImmediatePost(
        context, S.immediatePostAdjustmentLabel)) {
      return;
    }
    setState(() {
      _busy = true;
      _errors = null;
    });
    try {
      // س488 (VC-2 — عين IS-3): «حفظ وترحيل» معاملة واحدة بالمحرك.
      await widget.db.createCashAdjustmentDraftAndPost(draft);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CashAdjustmentValidationException catch (e) {
      await dqLog(widget.db, e, context: 'cash.adjust');
      if (!mounted) return;
      setState(() {
        _errors = [
          for (final err in e.errors) describeCashAdjustmentValidationError(err)
        ];
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'cash.adjust');
      if (!mounted) return;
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
        appBar: AppBar(title: Text(S.vouchersAdjustmentTitle)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    // د7/س316 (D-280): حماية الفقدان — بوابة المغادرة بنافذة القرار
    // والحفظ الناجح يغلق بمساره المباشر فلا يمر بها.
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
        appBar: AppBar(title: Text(S.vouchersAdjustmentTitle)),
        body: _busy
            ? const Center(child: CircularProgressIndicator())
            // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى
            // والضيّق بهامشه الأساسي كما كان حرفاً — بنماذج السندات الثلاثة.
            : ListView(
                padding: EdgeInsets.symmetric(
                    horizontal: diqqahAdaptiveHorizontalMargin(context),
                    vertical: 12),
                children: [
                  if (_errors != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final e in _errors!)
                              Text(e,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onErrorContainer)),
                          ],
                        ),
                      ),
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _boxId,
                    decoration:
                        InputDecoration(labelText: S.vouchersCashboxLabel),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) => setState(() => _boxId = value),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _direction.storageValue,
                    decoration: InputDecoration(
                        labelText: S.vouchersDifferenceDirection),
                    items: [
                      for (final d in CashAdjustmentDirection.values)
                        DropdownMenuItem<String>(
                            value: d.storageValue,
                            child: Text(
                                cashAdjustmentDirectionLabelOf(
                                    d.storageValue))),
                    ],
                    onChanged: (value) => setState(() {
                      _direction = CashAdjustmentDirection.values
                          .firstWhere((d) => d.storageValue == value);
                    }),
                  ),
                  TextField(
                    controller: _date,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                        labelText: S.currenciesDateHint,
                        suffixIcon: calendarPickerSuffix(context, _date)),
                  ),
                  AmountField(
                    controller: _amount,
                    minorUnits: 2,
                    label: S.vouchersDifferenceLabel,
                  ),
                  TextField(
                    controller: _reason,
                    maxLines: 2,
                    decoration:
                        InputDecoration(labelText: S.vouchersDifferenceReason),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _save,
                    child: Text(S.vouchersSaveAndPost),
                  ),
                ],
              ),
      ),
    );
  }
}
