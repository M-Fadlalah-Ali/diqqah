part of 'vouchers_screen.dart';

// جزء من مكتبة السندات (vouchers_screen.dart — قُسِّم بس428 بالخطوة 8-ب/2 نقلًا حرفياً):
// محرر التحويل بين الصناديق. تاريخ القرارات والتجارب بسجل العمل.

/// نموذج تحويل بين صندوقين: قيد سطرين بلا وسيط والعملة واحدة على
/// الطرفين — وحاجز القاعدة يمنع سالب المرسل برسالته العربية.
/// (س-91/س-16/D-087.)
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

  /// س440 (التحويل بين عملتين): المبلغ المستلَم بعملة صندوق الاستقبال
  /// ولقطة صرفه — يظهران حصراً حين تختلف عملتا الصندوقين.
  final TextEditingController _toAmount = TextEditingController();
  final TextEditingController _toFx = TextEditingController();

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
      // نصف الجاهز من قالب التحويل: المصدر والاستقبال والملاحظة والمبلغ
      // إن خُزن بخياره الصريح — والغائب أو الساقط من قوائمه النشطة يسقط
      // صامتاً (لا قيمة فانتقائية بالقائمة ولا انكسار). (س405 ب-4/عرف س203.)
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
        setAmountMinor(_amount, presetAmount, _fromMinorUnits); // س469
      }
      _loaded = true;
    });
    // لقطة النقاوة عقب التحميل: الصندوقان المبدلان والتاريخ والمبلغ والبيان
    // وصرف العملة — فما تغير عنها حرسٌ عند المغادرة بلا نافذة القرار.
    // (د7/س316/D-280.)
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
        _toAmount.text,
        _toFx.text,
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

  /// س469: خانات عملة صندوق الإرسال الصغرى (للحقل الموحد) — الغائب
  /// اثنتان عرف الليرة.
  int get _fromMinorUnits {
    final box = _fromBox;
    if (box != null) {
      for (final c in _currencies) {
        if (c.code == box.currencyCode) return c.minorUnits;
      }
    }
    return 2;
  }

  /// س469: خانات عملة صندوق الاستقبال الصغرى — حين الخلط وحده.
  int get _toMinorUnits {
    final box = _toBox;
    if (box != null) {
      for (final c in _currencies) {
        if (c.code == box.currencyCode) return c.minorUnits;
      }
    }
    return 2;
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
    _toAmount.dispose();
    _toFx.dispose();
    super.dispose();
  }

  /// س440: الصندوقان بعملتين مختلفتين — رِجل الاستقبال تظهر حصراً هنا.
  bool get _crossCurrency {
    final from = _fromBox;
    final to = _toBox;
    if (from == null || to == null) return false;
    return _currencyOf(from).id != _currencyOf(to).id;
  }

  CashTransferDraft _buildDraft() {
    final from = _fromBox;
    final to = _toBox;
    final cross = _crossCurrency;
    final toCur = to == null ? null : _currencyOf(to);
    return CashTransferDraft(
      dateText: _date.text.trim(),
      fromBoxId: _fromBoxId ?? 0,
      toBoxId: _toBoxId ?? 0,
      // رِجل الإرسال بعملة صندوق «من» — والعملة الواحدة على الطرفين
      // كما كانت دائماً، وبالخلط (س439) رِجل استقبال بعملة صندوق «إلى».
      currencyId: from == null ? 1 : _currencyOf(from).id,
      fxRate: from == null
          ? baseCurrencyFxRate
          : (_currencyOf(from).isBase
              ? baseCurrencyFxRate
              : parseMoneyMinor(_fx.text.trim(), fxRateMinorDigits)),
      amountDocMinor: parseMoneyMinor(_amount.text.trim(), _fromMinorUnits),
      narration: _narration.text.trim().isEmpty ? null : _narration.text.trim(),
      toAmountDocMinor:
          cross ? parseMoneyMinor(_toAmount.text.trim(), _toMinorUnits) : null,
      toFxRate: !cross
          ? null
          : (toCur == null || toCur.isBase
              ? baseCurrencyFxRate
              : parseMoneyMinor(_toFx.text.trim(), fxRateMinorDigits)),
    );
  }

  /// س440: معاينة فرق الصرف قبل الحفظ — الربح دائن 44 والخسارة مدين 55
  /// (عين سابقة السندات D-085) — وبالمكافئين المتساويين لا سطر فرق.
  String? _fxDiffPreview() {
    if (!_crossCurrency) return null;
    final from = _fromBox!;
    final to = _toBox!;
    final fromCur = _currencyOf(from);
    final toCur = _currencyOf(to);
    final sentDoc = parseMoneyMinor(_amount.text.trim(), _fromMinorUnits);
    final receivedDoc = parseMoneyMinor(_toAmount.text.trim(), _toMinorUnits);
    if (sentDoc <= 0 || receivedDoc <= 0) return null;
    final sentFx = fromCur.isBase
        ? baseCurrencyFxRate
        : parseMoneyMinor(_fx.text.trim(), fxRateMinorDigits);
    final receivedFx = toCur.isBase
        ? baseCurrencyFxRate
        : parseMoneyMinor(_toFx.text.trim(), fxRateMinorDigits);
    if (sentFx <= 0 || receivedFx <= 0) return null;
    final diff =
        convertToBaseMinor(receivedDoc, receivedFx) -
            convertToBaseMinor(sentDoc, sentFx);
    if (diff == 0) return null;
    return diff > 0
        ? S.vouchersTransferFxDiffGain(formatMinorAmount(diff))
        : S.vouchersTransferFxDiffLoss(formatMinorAmount(-diff));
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
                  // س469: حقل الإرسال بالحقل الموحد بلسان الإنسان
                  // بخانات عملة صندوقه.
                  AmountField(
                    controller: _amount,
                    minorUnits: _fromMinorUnits,
                    // س440: بعملتين مختلفتين لسان الإرسال بعملة صندوقه —
                    // وبالعملة الواحدة اللسان القائم حرفاً.
                    decoration: InputDecoration(
                        labelText: _crossCurrency
                            ? S.vouchersTransferSentAmountLabel(
                                _currencyOf(_fromBox!).code)
                            : S.vouchersAmountLabel),
                    // س440/س204: المعاينة تُقيَّم وقت البناء فنبض «لحظة
                    // الكتابة» بsetState — بنمط الفواتير القائم.
                    onChanged: (_) => setState(() {}),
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
                      // س440/س204: يغذي معاينة الفرق فنبض معها.
                      onChanged: (_) => setState(() {}),
                    ),
                  // س440: رِجل الاستقبال — حقلان بلسان عملة صندوق الاستقبال
                  // حصراً حين يختلف عن عملة المرسل.
                  if (_crossCurrency) ...[
                    AmountField(
                      controller: _toAmount,
                      minorUnits: _toMinorUnits,
                      decoration: InputDecoration(
                          labelText: S.vouchersTransferReceivedAmountLabel(
                              _currencyOf(_toBox!).code)),
                      // س440/س204: يغذي المعاينة فنبض «لحظة الكتابة».
                      onChanged: (_) => setState(() {}),
                    ),
                    if (!_currencyOf(_toBox!).isBase)
                      TextField(
                        controller: _toFx,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          MoneyInputFormatter(minorUnits: fxRateMinorDigits)
                        ],
                        decoration: InputDecoration(
                            labelText: S.vouchersTransferToRateHint(
                                _currencyOf(_toBox!).code)),
                        onChanged: (_) => setState(() {}),
                      ),
                    if (_fxDiffPreview() != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          _fxDiffPreview()!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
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
