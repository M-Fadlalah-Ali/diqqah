import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'date_picker.dart';
import 'currency_display.dart';
import 'dq_log.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'l10n/app_strings.dart';
import 'money_field.dart'
    show AmountField, MoneyInputFormatter;

/// س404 (ب-3) — بأمر المالك «انتقل إلى تنفيذ ب-3»: شاشة سلسلة
/// التحويلات — إتاحة السلسلة بالتحويلات [قرر: نعم] (س393: «لا مانع —
/// الكلفة زر لا غير، والتماثل أسهل تعلماً»):
///
/// - الصندوق المصدر أعلى النموذج بسقوط مغلق (س393: «الصندوق المصدر
///   أعلى النموذج وأسطره صناديق الاستقبال») — والتاريخ الواحد ولقطة
///   الصرف المشتركة رأس النموذج معه.
/// - سطر لكل حركة: صندوق الاستقبال ومبلغه وبيانه — وعند الحفظ يتولد
///   لكل سطر تحويل برقم مستقل من تسلسله (عرف س403 بسلسلة السندات).
/// - فحص الرصيد على المجموع مرة واحدة (س393) — كل سطر وحده قد يصح
///   والمجموع هو الذي يحرس — والحفظ ذرّ بالمحرك (كله أو لا شيء
///   والتراجع يعيد العدّاد).
/// - مسودة العمل المحفوظة تلقائياً [قرر: نعم بعرف ب-2]: تُكتب تدريجياً
///   أثناء الكتابة وعند العودة «استكمال الجلسة المحفوظة أو حذفها» بيد
///   صاحبها — وهي ليست تحويلاً ولا قيداً وبلا أثر محاسبي قبل الحفظ.
/// - المجموع الحي أثناء الإدخال للمطابقة النقدية — وزر الحفظ الصريح
///   يفحص الأسطر ويسمّي السطر المعطوب بموضعه ثم يعرض شاشة المراجعة
///   (العدد والمجموع والمصدر برصيده) فالترحيل الذرّ برسالة النجاح
///   نطاق الأرقام — ووسم تعقب واحد لأسطر السلسلة كلها (س404).
///
/// والتسويات لم تُمس — فردية (لا طرف ثاني لها أصلاً فلا سلسلة لها).
///
/// س369: كل نص الشاشة بمفاتيح l10n ثنائية — والمحرك مسودات مهيكلة،
/// فأخطاء السلسلة الجديدة تُترجم هنا (لا دَيناً جديداً بالمحرك).
class TransferChainScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const TransferChainScreen({super.key, required this.db});

  @override
  State<TransferChainScreen> createState() => _TransferChainScreenState();
}

/// س469: خانات عملة سطر سلسلة التحويلات — من صندوق المصدر (رِجل
/// الإرسال — الحقل الموحد يقرأ بها بلسان الإنسان).
int transferChainMinorUnits = 2;

/// سطر سلسلة التحويلات — صندوق الاستقبال ومبلغه وبيانه.
class _TChainLineUi {
  int? toBoxId;
  final TextEditingController amount = TextEditingController();
  final TextEditingController narration = TextEditingController();

  void dispose() {
    amount.dispose();
    narration.dispose();
  }

  /// السطر الحي: فيه صندوق أو مبلغ أو بيان — والسطر الساذج يسقط من
  /// الحفظ بلا رسالة (لا يُعامل سطر لم يُلمس).
  bool get isLive =>
      toBoxId != null ||
      amount.text.trim().isNotEmpty ||
      narration.text.trim().isNotEmpty;

  int get amountValue =>
      parseMoneyMinor(amount.text.trim(), transferChainMinorUnits);
}

class _TransferChainScreenState extends State<TransferChainScreen> {
  bool _loaded = false;

  List<CashBoxReportRow> _boxes = [];
  List<CurrencyRow> _currencies = [];
  MessageCurrency? _baseMessageCurrency;

  /// الصندوق المصدر — أعلى النموذج وحده (س393).
  int? _sourceBoxId;
  final TextEditingController _date = TextEditingController();

  /// لقطة سعر السلسلة المشتركة — عملة المصدر الأساسية لقطتها المحايدة
  /// (D-082) وغيرها من الحقل المشترك رأس النموذج.
  final TextEditingController _fx = TextEditingController();

  /// سطران ابتداءً (نمط سلسلة السندات س403) — واليد تطيل ما تشاء.
  List<_TChainLineUi> _lines = [_TChainLineUi(), _TChainLineUi()];

  List<String>? _errors;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _date.text = todayIsoDate();
    _load();
  }

  /// س469: خانات عملة الصندوق المصدر الصغرى (للحقل الموحد) — الغائب
  /// اثنتان عرف الليرة.
  int get _sourceMinorUnits {
    final box = _sourceBox;
    if (box != null) {
      for (final c in _currencies) {
        if (c.code == box.currencyCode) return c.minorUnits;
      }
    }
    return 2;
  }

  CurrencyRow _currencyOfBox(CashBoxReportRow box) {
    for (final c in _currencies) {
      if (c.code == box.currencyCode) return c;
    }
    return _currencies.first;
  }

  CashBoxReportRow? get _sourceBox {
    for (final b in _boxes) {
      if (b.boxId == _sourceBoxId) return b;
    }
    return null;
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    final currencies = await widget.db.currenciesOf();
    MessageCurrency? base;
    for (final c in currencies) {
      if (c.isBase) {
        base = MessageCurrency(code: c.code, minorUnits: c.minorUnits);
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _currencies = currencies;
      // س469: خانات أسطر السلسلة من صندوق المصدر.
      transferChainMinorUnits = _sourceMinorUnits;
      _baseMessageCurrency = base;
      _sourceBoxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      _loaded = true;
    });
    await _prefillFxFromLedger();
    await _maybeOfferSavedDraft();
  }

  /// س404 (ب-3): مسودة العمل — مفتاح واحد لباب سلسلة التحويلات.
  static const String _draftPrefsKey = 'transfer_chain_work';

  /// كتابة المسودة تدريجياً — أثناء الكتابة [قرر: نعم بعرف ب-2] — بلا
  /// أثر محاسبي: المصدر والتاريخ واللقطة وأسطرها — ترميز JSON واحد،
  /// والفشل يُحتمل فالإدخال حي بالجلسة.
  Future<void> _saveWorkDraft() async {
    if (!_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftPrefsKey, jsonEncode(<String, Object?>{
        'box': _sourceBoxId,
        'date': _date.text,
        'fx': _fx.text,
        'lines': [
          for (var i = 0; i < _lines.length; i++)
            if (_lines[i].isLive)
              <String, Object?>{
                'i': i,
                'to': _lines[i].toBoxId,
                'amount': _lines[i].amount.text,
                'narration': _lines[i].narration.text,
              },
        ],
      }));
    } catch (_) {
      // بلا كسر — الإدخال حي بالذاكرة والجلسة.
    }
  }

  /// الجلسة المحفوظة — عند العودة «استكمال الجلسة المحفوظة أو حذفها»
  /// بيد صاحبها — والعودة الفارغة لا تسأل.
  Future<void> _maybeOfferSavedDraft() async {
    if (!_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftPrefsKey);
      if (raw == null || raw.isEmpty) return;
      final data = jsonDecode(raw) as Map<String, Object?>;
      final savedBox = data['box'] as int?;
      final lines = (data['lines'] as List<Object?>? ?? const [])
          .whereType<Map<String, Object?>>()
          .toList();
      // بلا أسطر حية محفوظة — فالجلسة فارغة فتُمحى بلا سؤال.
      if (lines.isEmpty || savedBox == null) {
        await prefs.remove(_draftPrefsKey);
        return;
      }
      final restored = _restoreLines(lines);
      if (restored.isEmpty) {
        await prefs.remove(_draftPrefsKey);
        return;
      }
      if (!mounted) return;
      setState(() {
        _sourceBoxId = savedBox;
        _date.text = (data['date'] as String?) ?? _date.text;
        final savedFx = data['fx'] as String?;
        if (savedFx != null && savedFx.isNotEmpty) {
          _fx.text = savedFx;
        }
      });
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(S.chainDraftTitle),
          content: Text(S.chainDraftPrompt),
          actions: [
            TextButton(
              key: const ValueKey('chain_draft_discard'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _discardDraft();
              },
              child: Text(S.chainDraftDiscard),
            ),
            FilledButton(
              key: const ValueKey('chain_draft_resume'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(S.chainDraftResume),
            ),
          ],
        ),
      );
    } catch (_) {
      // بلا كسر — المسودة الجلسة والعمر بلا ضمان.
    }
  }

  /// استكمال الجلسة: يعيد أسطرها كما كُتبت — صناديق استقبالها
  /// ومبالغها وبيانها — بلا أثر محاسبي، فالترحيل بإذن صاحبه وحارس
  /// محركه.
  List<_TChainLineUi> _restoreLines(List<Map<String, Object?>> saved) {
    final out = <_TChainLineUi>[];
    for (final row in saved) {
      final line = _TChainLineUi();
      line.toBoxId = row['to'] as int?;
      line.amount.text = (row['amount'] as String?) ?? '';
      line.narration.text = (row['narration'] as String?) ?? '';
      out.add(line);
    }
    if (out.isEmpty) return const [];
    // سطران ابتداءً إن كتب المستخدم سطراً وحيداً محفوظاً.
    while (out.length < 2) {
      out.add(_TChainLineUi());
    }
    for (final line in _lines) {
      line.dispose();
    }
    setState(() => _lines = out);
    return out;
  }

  Future<void> _discardDraft() async {
    for (final line in _lines) {
      line.dispose();
    }
    setState(() {
      _lines = [_TChainLineUi(), _TChainLineUi()];
      _date.text = todayIsoDate();
      _errors = null;
    });
    await _clearSavedDraft();
  }

  Future<void> _clearSavedDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftPrefsKey);
    } catch (_) {
      // بلا كسر.
    }
  }

  /// تعبئة لقطة الصرف من آخر سعر مسجل (F-121/D-194) — الجدول يملأ
  /// الافتراض والحقل المكتوب يدوياً لا يُمس (D-070).
  Future<void> _prefillFxFromLedger() async {
    final box = _sourceBox;
    if (box == null) return;
    final currency = _currencyOfBox(box);
    if (currency.isBase) return;
    if (_fx.text.trim().isNotEmpty) return;
    final rate = await widget.db.latestExchangeRate(currency.id);
    if (!mounted || rate == null) return;
    if (_fx.text.trim().isNotEmpty) return;
    // س418: المعَبأ بلسان الإنسان (15000) لا المكبَّر (15000000).
    setState(() => _fx.text = displayRateToBase(rate.rateToBase));
  }

  int get _fxValue {
    final box = _sourceBox;
    if (box == null) return baseCurrencyFxRate;
    return _currencyOfBox(box).isBase
        ? baseCurrencyFxRate
        // س418: الإدخال إنساني عشري كشاشة العملات (parseMoneyMinor).
        : (parseMoneyMinor(_fx.text.trim(), fxRateMinorDigits));
  }

  /// المجموع الحي — لحظة الكتابة للمطابقة النقدية: يجمع مبالغ الأسطر
  /// كلها المكتوبة.
  int get _liveTotal {
    var total = 0;
    for (final line in _lines) {
      total += line.amountValue;
    }
    return total;
  }

  int get _liveCount {
    var n = 0;
    for (final line in _lines) {
      if (line.isLive) n++;
    }
    return n;
  }

  /// صناديق الاستقبال المتاحة لسطر — النشطة بعملة المصدر نفسها (D-087
  /// معتمد: التحويل بين عملتين مؤجل) دون صندوق المصدر نفسه (س-16:
  /// الصندوقان مختلفان).
  List<CashBoxReportRow> _receivingChoices() {
    final source = _sourceBox;
    if (source == null) return const [];
    return [
      for (final b in _boxes)
        if (b.boxId != source.boxId && b.currencyCode == source.currencyCode)
          b,
    ];
  }

  CashTransferDraft _draftOf(_TChainLineUi line) {
    final source = _sourceBox;
    return CashTransferDraft(
      dateText: _date.text.trim(),
      fromBoxId: _sourceBoxId ?? 0,
      toBoxId: line.toBoxId ?? 0,
      currencyId: source == null ? 1 : _currencyOfBox(source).id,
      fxRate: _fxValue,
      amountDocMinor: line.amountValue,
      narration:
          line.narration.text.trim().isEmpty ? null : line.narration.text.trim(),
    );
  }

  /// فحوص ما قبل المراجعة — الأسطر كلها قبل أي حفظ والإشارة إلى السطر
  /// المعطوب بموضعه (قرار (ج) بعرف ب-2) — والفحوص المحركية الكاملة عند
  /// الترحيل بمحركها.
  List<String> _preCheckErrors() {
    final errors = <String>[];
    var anyLive = false;
    for (var i = 0; i < _lines.length; i++) {
      final line = _lines[i];
      if (!line.isLive) continue;
      anyLive = true;
      if (line.toBoxId == null) {
        errors.add(S.transfersChainLinePickBox(i + 1));
      }
      if (line.amountValue <= 0) {
        errors.add(S.chainLineAmount(i + 1));
      }
    }
    if (!anyLive && errors.isEmpty) {
      errors.add(S.chainNoLiveLines);
    }
    return errors;
  }

  /// زر الحفظ الصريح: يفحص الأسطر كلها فتعرض شاشة المراجعة — العدد
  /// والمجموع والمصدر برصيده (خطأ واحد مشترك يتضاعف بعدد الأسطر).
  Future<void> _onSave() async {
    if (_busy) return;
    final errors = _preCheckErrors();
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() => _errors = null);
    final box = _sourceBox!;
    final count = _liveCount;
    final total = _liveTotal;
    final messenger = ScaffoldMessenger.of(context);
    final posted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.chainReviewTitle),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.chainReviewCount(count)),
              Text(S.chainReviewTotal(formatMinorAmount(total))),
              Text(S.chainReviewBox(
                  '${box.name} (${box.currencyCode})')),
              Text(S.chainReviewBalance(
                  formatMinorAmount(box.balanceBaseMinor))),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.cancelAction),
          ),
          FilledButton(
            key: const ValueKey('chain_review_post'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.chainReviewPost),
          ),
        ],
      ),
    );
    if (posted != true) return;
    await _post(count);
    // الرسالة بالسقالة بعد إغلاق الحوار.
    if (!mounted) return;
    if (_lastSuccess != null) {
      messenger.showSnackBar(SnackBar(content: Text(_lastSuccess!)));
      _lastSuccess = null;
    }
  }

  String? _lastSuccess;

  /// الترحيل الذرّ — كله أو لا شيء بالمحرك (vPostTransferChain): فحص
  /// رصيد المصدر على المجموع مرة واحدة وفحوص التحويل لكل سطر بذاته
  /// (س393) — وبرسالة النجاح نطاق الأرقام — ووسم تعقب واحد للسلسلة.
  Future<void> _post(int count) async {
    final drafts = [
      for (final line in _lines)
        if (line.isLive) _draftOf(line),
    ];
    setState(() => _busy = true);
    try {
      final out = await widget.db.postTransferChain(drafts);
      _lastSuccess = S.transfersChainSuccess(
          out.count, out.firstNumber, out.lastNumber);
      // النجاح يمحو مسودة العمل ويعيد النموذج ساذجاً لسلسلة جديدة.
      await _clearSavedDraft();
      if (!mounted) return;
      setState(() {
        _busy = false;
        for (final line in _lines) {
          line.dispose();
        }
        _lines = [_TChainLineUi(), _TChainLineUi()];
        _date.text = todayIsoDate();
        _fx.clear();
      });
      await _prefillFxFromLedger();
    } on TransferChainException catch (e) {
      await dqLog(widget.db, e, context: 'transfer_chain.post');
      if (!mounted) return;
      setState(() {
        _errors = _describeChainException(e);
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'transfer_chain.post');
      if (!mounted) return;
      setState(() {
        _errors = ['$e${dqTag(e)}'];
        _busy = false;
      });
    }
  }

  /// أخطاء السلسلة بمستوييها بلسانها — المحرك مسودات مهيكلة والشل
  /// يفسرها (س369): أخطاء السطر بذاتها بلسان رسائل التحويل القائمة
  /// (describeCashTransferValidationError — الدَّين الموثق يعاد
  /// استعماله بعرف سلسلة السندات نفسه).
  List<String> _describeChainException(TransferChainException e) {
    final out = <String>[];
    for (final chainError in e.chainErrors) {
      out.add(switch (chainError) {
        TransferChainEmpty() => S.chainErrEmpty,
        TransferChainSharedMismatch(:final line) =>
          S.transfersChainErrShared(line + 1),
        TransferChainBoxInsufficient(
          :final balanceBaseMinor,
          :final totalBaseMinor
        ) =>
          S.transfersChainErrInsufficient(
              _minorText(balanceBaseMinor), _minorText(totalBaseMinor)),
      });
    }
    for (final lineErrors in e.lineErrors) {
      for (final err in lineErrors.errors) {
        out.add('${S.chainLineLabel(lineErrors.line + 1)}: '
            '${describeCashTransferValidationError(err, base: _baseMessageCurrency)}');
      }
    }
    if (out.isEmpty) {
      out.add(e.toString());
    }
    return out;
  }

  String _minorText(int minor) => formatMinorAmount(minor);

  /// تغيير صندوق المصدر يعيد ملء لقطته (عملته مصدر اللقطة المشتركة)
  /// — والأسطر القائمة لا تُمس (صناديق استقبالها بعملة المصدر الجديد
  /// يفحصها المحرك بفحوصه القائمة).
  Future<void> _onSourceBoxChanged(int? value) async {
    setState(() {
      _sourceBoxId = value;
      // س469: خانات الأسطر من مصدرها الجديد.
      transferChainMinorUnits = _sourceMinorUnits;
    });
    _fx.clear();
    await _prefillFxFromLedger();
    _saveWorkDraft();
  }

  @override
  void dispose() {
    _date.dispose();
    _fx.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(S.transfersChainTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final box = _sourceBox;
    return Scaffold(
      appBar: AppBar(title: Text(S.transfersChainTitle)),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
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
                // الصندوق المصدر أعلى النموذج بسقوط مغلق (س393: «فحص
                // الرصيد على المجموع» مرة واحدة لمصدر واحد).
                DropdownButtonFormField<int>(
                  key: const ValueKey('tchain_box'),
                  initialValue: _sourceBoxId,
                  decoration: InputDecoration(
                      labelText: S.vouchersFromCashboxSender),
                  items: [
                    for (final b in _boxes)
                      DropdownMenuItem<int>(
                        value: b.boxId,
                        child: Text('${b.name} (${b.currencyCode})'),
                      ),
                  ],
                  onChanged: _onSourceBoxChanged,
                ),
                if (box != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      S.vouchersBalanceNow(
                          formatMinorAmount(box.balanceBaseMinor),
                          kBaseCurrencySymbol),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                // التاريخ الواحد لكل أسطر السلسلة (قرار (4) بعرف ب-2).
                TextField(
                  key: const ValueKey('tchain_date'),
                  controller: _date,
                  keyboardType: TextInputType.datetime,
                  onChanged: (_) => _saveWorkDraft(),
                  decoration: InputDecoration(
                      labelText: S.currenciesDateHint,
                      suffixIcon: calendarPickerSuffix(context, _date)),
                ),
                if (box != null && !_currencyOfBox(box).isBase)
                  TextField(
                    controller: _fx,
                    keyboardType: TextInputType.number,
                    // س418: إدخال إنساني عشري كشاشة العملات ذاتها.
                    inputFormatters: [
                      MoneyInputFormatter(minorUnits: fxRateMinorDigits)
                    ],
                    onChanged: (_) => _saveWorkDraft(),
                    decoration: InputDecoration(
                        labelText: S.vouchersRateSnapshotHint),
                  ),
                // المجموع الحي — يعرض أثناء الإدخال للمطابقة النقدية.
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          key: const ValueKey('tchain_live_total'),
                          S.chainLiveTotalOf(
                              formatMinorAmount(_liveTotal)),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(S.chainReviewCount(_liveCount),
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
                for (var i = 0; i < _lines.length; i++)
                  _lineCard(i),
                OutlinedButton.icon(
                  key: const ValueKey('tchain_add_line'),
                  onPressed: () {
                    setState(() => _lines.add(_TChainLineUi()));
                    _saveWorkDraft();
                  },
                  icon: const Icon(Icons.add),
                  label: Text(S.chainAddLine),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('tchain_save'),
                  onPressed: _onSave,
                  child: Text(S.chainSaveLabel),
                ),
              ],
            ),
    );
  }

  Widget _lineCard(int index) {
    final line = _lines[index];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(S.chainLineLabel(index + 1),
                      style: Theme.of(context).textTheme.titleSmall),
                ),
                if (_lines.length > 1)
                  IconButton(
                    key: ValueKey('tchain_remove_line_$index'),
                    tooltip: S.chainRemoveLine,
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () {
                      setState(() {
                        line.dispose();
                        _lines.removeAt(index);
                      });
                      _saveWorkDraft();
                    },
                  ),
              ],
            ),
            DropdownButtonFormField<int>(
              key: ValueKey('tchain_line_${index}_box'),
              initialValue: line.toBoxId,
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: S.vouchersToCashboxReceiver),
              items: [
                for (final b in _receivingChoices())
                  DropdownMenuItem<int>(
                      value: b.boxId,
                      child: Text('${b.name} (${b.currencyCode})')),
              ],
              onChanged: (value) {
                setState(() => line.toBoxId = value);
                _saveWorkDraft();
              },
            ),
            const SizedBox(height: 8),
            AmountField(
              key: ValueKey('tchain_line_${index}_amount'),
              controller: line.amount,
              minorUnits: transferChainMinorUnits,
              onChanged: (_) {
                setState(() {});
                _saveWorkDraft();
              },
              label: S.vouchersAmountLabel,
            ),
            TextField(
              controller: line.narration,
              onChanged: (_) => _saveWorkDraft(),
              decoration:
                  InputDecoration(labelText: S.vouchersNoteOptional),
            ),
          ],
        ),
      ),
    );
  }
}
