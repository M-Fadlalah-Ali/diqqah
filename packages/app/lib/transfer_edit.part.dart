part of 'vouchers_screen.dart';

// جزء من مكتبة السندات (vouchers_screen.dart — قُسِّم بس428 بالخطوة 8-ب/2 نقلًا حرفياً):
// محرر التحويل بين الصناديق. تاريخ القرارات والتجارب بسجل العمل.

/// نموذج تحويل بين صندوقين (س-91/س-16): قيد سطرين بلا وسيط (D-087
/// معتمد) والعملة واحدة على الطرفين — وحاجز القاعدة يمنع سالب المرسل
/// (منع السالب الموحد 05 §7-2) برسالته العربية.
class TransferEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س405 (ب-4 — قوالب السندات): تعبئة صندوق المصدر من قالب التحويل —
  /// والغائب أول الصناديق النشطة القائم.
  final int? initialFromBoxId;

  /// س405 (ب-4): تعبئة صندوق الاستقبال من القالب.
  final int? initialToBoxId;

  /// س405 (ب-4): تعبئة الملاحظة من القالب.
  final String? initialNarration;

  /// س405 (ب-4): تعبئة المبلغ من القالب — لا يُعبأ إلا إن خُزن بخياره
  /// الصريح [قرر] (NULL = بلا تخزين).
  final int? initialAmountMinor;

  const TransferEditScreen({
    super.key,
    required this.db,
    this.initialFromBoxId,
    this.initialToBoxId,
    this.initialNarration,
    this.initialAmountMinor,
  });

  @override
  State<TransferEditScreen> createState() => _TransferEditScreenState();
}

class _TransferEditScreenState extends State<TransferEditScreen> {
  int? _fromBoxId;
  int? _toBoxId;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  /// لقطة صرف التحويل لغير الأساسية — الصندوقان بعملتهما الواحدة
  /// (D-087 معتمد) واللقطة لحظة العملية (F-122/D-082).
  final TextEditingController _fx = TextEditingController();

  List<CashBoxReportRow> _boxes = [];
  List<CurrencyRow> _currencies = [];
  List<String>? _errors;
  bool _busy = false;

  /// بوابة التحميل — نمط initialValue الموثق.
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ الافتراضي — نموذج التحويل.
    _date.text = todayIsoDate();
    _load();
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    final currencies = await widget.db.currenciesOf();
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _currencies = currencies;
      _fromBoxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      _toBoxId = _boxes.length < 2 ? null : _boxes[1].boxId;
      // س405 (ب-4 — قوالب السندات): نصف الجاهز من قالب التحويل —
      // المصدر والاستقبال والملاحظة والمبلغ إن خُزن بخياره الصريح
      // [قرر] — والغائب أو الساقط من قوائمه النشطة يسقط صامتاً بعرف
      // س203 (لا قيمة فانتقائية بالقائمة ولا انكسار).
      final presetFrom = widget.initialFromBoxId;
      if (presetFrom != null && _boxes.any((b) => b.boxId == presetFrom)) {
        _fromBoxId = presetFrom;
      }
      final presetTo = widget.initialToBoxId;
      if (presetTo != null && _boxes.any((b) => b.boxId == presetTo)) {
        _toBoxId = presetTo;
      }
      final presetNarration = widget.initialNarration;
      if (presetNarration != null && presetNarration.trim().isNotEmpty) {
        _narration.text = presetNarration.trim();
      }
      final presetAmount = widget.initialAmountMinor;
      if (presetAmount != null) {
        _amount.text = groupDigits(presetAmount);
      }
      _loaded = true;
    });
    // د7/س316 (D-280): لقطة النقاوة عقب التحميل — الصندوقان المبدلان
    // والتاريخ والمبلغ والبيان وصرف العملة، فما تغير عنها حرسٌ عند
    // المغادرة بلا نافذة القرار.
    _capturePristineFormState();
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — الصندوقان والتاريخ
  /// والمبلغ والبيان وصرف العملة.
  String _serializeFormState() => [
        '$_fromBoxId|$_toBoxId',
        _date.text,
        _amount.text,
        _narration.text,
        _fx.text,
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  CashBoxReportRow? get _fromBox {
    for (final b in _boxes) {
      if (b.boxId == _fromBoxId) return b;
    }
    return null;
  }

  CashBoxReportRow? get _toBox {
    for (final b in _boxes) {
      if (b.boxId == _toBoxId) return b;
    }
    return null;
  }

  CurrencyRow _currencyOf(CashBoxReportRow box) {
    for (final c in _currencies) {
      if (c.code == box.currencyCode) return c;
    }
    return _currencies.first;
  }

  @override
  void dispose() {
    _date.dispose();
    _amount.dispose();
    _narration.dispose();
    _fx.dispose();
    super.dispose();
  }

  CashTransferDraft _buildDraft() {
    final from = _fromBox;
    return CashTransferDraft(
      dateText: _date.text.trim(),
      fromBoxId: _fromBoxId ?? 0,
      toBoxId: _toBoxId ?? 0,
      // العملة الواحدة على الطرفين من عملة صندوق «من» — والتحويل بين
      // عملتين مؤجل (D-087 معتمد) فيمسكه المدقق برسالته.
      currencyId: from == null ? 1 : _currencyOf(from).id,
      fxRate: from == null
          ? baseCurrencyFxRate
          : (_currencyOf(from).isBase
              ? baseCurrencyFxRate
              : parseMoneyMinor(_fx.text.trim(), fxRateMinorDigits)),
      amountDocMinor: parseGroupedInt(_amount.text.trim()),
      narration: _narration.text.trim().isEmpty ? null : _narration.text.trim(),
    );
  }

  /// ن-78 (م10): لسان عملة الأساس لرسائل مدقق التحويل — رصيد
  /// المرسل ومبلغ التحويل بالأساسية.
  MessageCurrency? get _baseMessageCurrency {
    for (final c in _currencies) {
      if (c.isBase) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  Future<void> _save() async {
    if (_busy) return;
    final draft = _buildDraft();
    final structure = validateCashTransferStructure(draft);
    if (structure.isNotEmpty) {
      setState(() => _errors = [
            for (final e in structure)
              describeCashTransferValidationError(e,
                  base: _baseMessageCurrency)
          ]);
      return;
    }
    setState(() {
      _busy = true;
      _errors = null;
    });
    try {
      final id = await widget.db.createCashTransferDraft(draft);
      await widget.db.postCashTransfer(id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CashTransferValidationException catch (e) {
      await dqLog(widget.db, e, context: 'box.transfer');
      if (!mounted) return;
      // ن-78 (م10): مبالغ الرسائل بلسان عملة الأساس.
      setState(() {
        _errors = [
          for (final err in e.errors)
            describeCashTransferValidationError(err,
                base: _baseMessageCurrency)
        ];
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'box.transfer');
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
        appBar: AppBar(title: Text(S.vouchersTransferTitle)),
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
        appBar: AppBar(title: Text(S.vouchersTransferTitle)),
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
                    initialValue: _fromBoxId,
                    decoration:
                        InputDecoration(labelText: S.vouchersFromCashboxSender),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) => setState(() => _fromBoxId = value),
                  ),
                  if (_fromBox != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        // س-122 (D-117): رصيد الصندوقين قبل التحويل —
                        // إضافة المستشار المعتمدة ببوابة دفعة (9).
                        S.vouchersBalanceNow(
                            formatMinorAmount(_fromBox!.balanceBaseMinor),
                            kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _toBoxId,
                    decoration:
                        InputDecoration(labelText: S.vouchersToCashboxReceiver),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) => setState(() => _toBoxId = value),
                  ),
                  if (_toBox != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        // س-122 (D-117): رصيد المستلم قبل التحويل —
                        // موازن سطر المرسل أعلاه.
                        S.vouchersBalanceNow(
                            formatMinorAmount(_toBox!.balanceBaseMinor),
                            kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  TextField(
                    controller: _date,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                        labelText: S.currenciesDateHint,
                        suffixIcon: calendarPickerSuffix(context, _date)),
                  ),
                  TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsSeparatorInputFormatter()],
                    decoration:
                        InputDecoration(labelText: S.vouchersAmountMinor),
                  ),
                  if (_fromBox != null && !_currencyOf(_fromBox!).isBase)
                    TextField(
                      controller: _fx,
                      keyboardType: TextInputType.number,
                      // س418: إدخال إنساني عشري كشاشة العملات ذاتها.
                      inputFormatters: [
                        MoneyInputFormatter(minorUnits: fxRateMinorDigits)
                      ],
                      decoration: InputDecoration(
                          labelText: S.vouchersRateSnapshotHint),
                    ),
                  TextField(
                    controller: _narration,
                    decoration:
                        InputDecoration(labelText: S.vouchersNoteOptional),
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
