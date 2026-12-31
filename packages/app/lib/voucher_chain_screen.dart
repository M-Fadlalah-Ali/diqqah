import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'date_picker.dart';
import 'currency_display.dart';
import 'hijri_display.dart';
import 'dq_log.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'session.dart';
import 'l10n/app_strings.dart';
import 'money_field.dart'
    show AmountField, MoneyInputFormatter, setAmountMinor;

/// س403 (ب-2) — بأمر المالك «انتقل إلى تنفيذ ب-2»: شاشة سلسلة السندات —
/// نموذج الإدخال المتعدد بقرارات الجولات الثلاث (س392/س393):
///
/// - الطرف الأساسي أعلى النموذج: النوع من باب فتحها (المقبوضات قبض
///   والمدفوعات دفع بطرف جهة والمصاريف دفع بحساب مباشر — خريطة س393)
///   والصندوق المشترك منسدلاً مغلقاً والتاريخ الواحد (قرار (4)) —
///   وسطر لكل حركة بيانه التام، وعند الحفظ يتولد لكل سطر سند برقم
///   مستقل (قرار الجولة الثانية (202)).
/// - مسودة العمل المحفوظة تلقائياً [قرر: نعم]: تُكتب تدريجياً أثناء
///   الكتابة (تنجو من الخروج الخاطئ والانهيار) — وعند العودة «استكمال
///   الجلسة المحفوظة أو حذفها» بيد صاحبها — وهي ليست سنداً ولا قيداً
///   وبلا أثر محاسبي قبل الحفظ.
/// - المجموع الحي أثناء الإدخال للمطابقة النقدية (الجولة الثالثة (د)).
/// - زر الحفظ الصريح يفحص الأسطر كلها ويسمّي السطر المعطوب بموضعه
///   (قرار (ج)) ثم يعرض شاشة المراجعة: العدد والمجموع والصندوق الثابت
///   برصيده (خطأ واحد مشترك يتضاعف بعدد الأسطر — قرار (د)) — فالترحيل
///   ذرّ بمحركه (كله أو لا شيء) وبرسالة النجاح نطاق الأرقام (ضمان (هـ)).
/// - عقد س104 للتوزيع على الفواتير يسري لكل سطر بذاته: مطابقات سطره
///   من فواتير طرفه المفتوحة باقتراح آلي بالأقدمية قابل للتعديل.
/// - بوابة القبض المعلق (س104/ن-28): دور الجلسة الحامل للتعليق لا
///   يرحّل قبضه سلسلة — البوابة لا تفشل بل تُعرض بلسانها (عرف س101).
///
/// س369: كل نص الشاشة بمفاتيح l10n ثنائية — والمحرك مسودات مهيكلة،
/// فأخطاء السلسلة الجديدة تُترجم هنا (لا دَيناً جديداً بالمحرك).
class VoucherChainScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// نوع أسطر السلسلة من باب فتحها (خريطة س393 — كب-1 حرفاً).
  final VoucherKind kind;

  /// نمط الطرف الثاني للأسطر: جهة (المقبوضات والمدفوعات) أو حساب مباشر
  /// (المصاريف) — من الباب نفسه.
  final bool partyVoucher;

  const VoucherChainScreen({
    super.key,
    required this.db,
    required this.kind,
    required this.partyVoucher,
  });

  @override
  State<VoucherChainScreen> createState() => _VoucherChainScreenState();
}

/// صف مطابقة سطر بعينه — من فواتير طرفه المفتوحة (س104 لكل سطر بذاته).
class _ChainAllocUi {
  final int invoiceId;
  final String invoiceNumber;
  final String label;
  final int remainingDocMinor;
  final TextEditingController applied = TextEditingController();

  _ChainAllocUi({
    required this.invoiceId,
    required this.invoiceNumber,
    required this.label,
    required this.remainingDocMinor,
  });

  void dispose() {
    applied.dispose();
  }
}

/// سطر السلسلة — الطرف الثاني (جهة أو حساب مباشر) ومبلغه وبيانه
/// ومطابقات س104 الخاصة به وحده.
/// س469: خانات عملة سطر السلسلة (تملؤها الشاشة من صندوقها — الحقل
/// الموحد يقرأ بها بلسان الإنسان).
int chainLineMinorUnits = 2;

class _ChainLineUi {
  int? partyId;
  int? directAccountId;
  final TextEditingController amount = TextEditingController();
  final TextEditingController narration = TextEditingController();
  List<_ChainAllocUi> allocations = [];

  void dispose() {
    amount.dispose();
    narration.dispose();
    for (final a in allocations) {
      a.dispose();
    }
  }

  /// السطر الحي: فيه طرف أو مبلغ أو بيان — والسطر الساذج يسقط من
  /// الحفظ بلا رسالة (لا يُعامل سطر لم يُلمس).
  bool get isLive =>
      partyId != null ||
      directAccountId != null ||
      amount.text.trim().isNotEmpty ||
      narration.text.trim().isNotEmpty;

  int get amountValue =>
      parseMoneyMinor(amount.text.trim(), chainLineMinorUnits);
}

class _VoucherChainScreenState extends State<VoucherChainScreen> {
  bool _loaded = false;

  /// س403 (ب-2): بوابة القبض المعلق — دور الجلسة الحامل للتعليق لا
  /// يرحّل قبضه سلسلة، فالبوابة تُعرض بلسانها لا نموذج (عرف س101).
  bool _heldGate = false;

  List<CashBoxReportRow> _boxes = [];
  List<Party> _sideParties = [];
  List<AccountInfo> _accounts = [];
  List<CurrencyRow> _currencies = [];
  MessageCurrency? _baseMessageCurrency;

  int? _boxId;
  final TextEditingController _date = TextEditingController();

  /// لقطة سعر السلسلة — عملة الصندوق الأساسية لقطتها المحايدة (D-082)
  /// وغيرها من الحقل المشترك أعلى النموذج.
  final TextEditingController _fx = TextEditingController();

  /// سطران ابتداءً (نمط شاشة القيد القائمة) — واليد تطيل ما تشاء.
  List<_ChainLineUi> _lines = [_ChainLineUi(), _ChainLineUi()];

  List<String>? _errors;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _date.text = todayIsoDate();
    _load();
  }

  /// س469: خانات عملة صندوق السلسلة الصغرى (للحقل الموحد) — الغائب
  /// اثنتان عرف الليرة.
  int get _docMinorUnits {
    final box = _box;
    if (box != null) {
      for (final c in _currencies) {
        if (c.code == box.currencyCode) return c.minorUnits;
      }
    }
    return 2;
  }

  /// س469: مزامنة خانات سطر السلسلة مع صندوقها (تحميلًا وتبديلاً).
  void _syncChainLineMinorUnits() {
    chainLineMinorUnits = _docMinorUnits;
  }

  CurrencyRow _currencyOfBox(CashBoxReportRow box) {
    for (final c in _currencies) {
      if (c.code == box.currencyCode) return c;
    }
    return _currencies.first;
  }

  CashBoxReportRow? get _box {
    for (final b in _boxes) {
      if (b.boxId == _boxId) return b;
    }
    return null;
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    final parties = await widget.db.select(widget.db.parties).get();
    final accounts = await widget.db.allLedgerAccounts();
    final currencies = await widget.db.currenciesOf();
    final session = await loadSession(widget.db);
    final base = await _baseMessageCurrencyOf();
    // أطراف جهة الأسطر: القبض عملاء والدفع موردون (خريطة الذمم 05 §5).
    final sideParties = parties
        .where((p) =>
            p.isActive &&
            p.kind == (widget.kind.isReceipt ? 'customer' : 'supplier'))
        .toList();
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _sideParties = sideParties;
      _accounts = accounts.where((a) => a.isActive && a.isLeaf).toList();
      _currencies = currencies;
      _baseMessageCurrency = base;
      _heldGate =
          widget.kind.isReceipt && (session?.holdsReceiptsForApproval ?? false);
      _boxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      // س469: خانات سطر السلسلة من صندوقها (الحقل الموحد).
      _syncChainLineMinorUnits();
      _loaded = true;
    });
    await _prefillFxFromLedger();
    await _maybeOfferSavedDraft();
  }

  Future<MessageCurrency?> _baseMessageCurrencyOf() async {
    final rows = await widget.db.currenciesOf();
    for (final c in rows) {
      if (c.isBase) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  /// س403 (ب-2): مسودة العمل — المفتاح بباب السلسلة (قبض/دفع بجهة/
  /// دفع بحساب) فجلسة كل باب محفوظة وحدها.
  String get _draftPrefsKey => switch ((widget.kind, widget.partyVoucher)) {
        (VoucherKind.receipt, _) => 'voucher_chain_work_receipt',
        (VoucherKind.payment, true) => 'voucher_chain_work_payment_party',
        (VoucherKind.payment, false) => 'voucher_chain_work_payment_direct',
      };

  /// كتابة المسودة تدريجياً — أثناء الكتابة (قرر: نعم) — بلا أثر محاسبي:
  /// الصندوق والتاريخ واللقطة وأسطرها بمطابقاتها — ترميز JSON واحد
  /// بباب السلسلة، والفشل يُحتمل فالإدخال حي بالجلسة.
  Future<void> _saveWorkDraft() async {
    if (_heldGate || !_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftPrefsKey, jsonEncode(<String, Object?>{
        'box': _boxId,
        'date': _date.text,
        'fx': _fx.text,
        'lines': [
          for (var i = 0; i < _lines.length; i++)
            if (_lines[i].isLive)
              <String, Object?>{
                'i': i,
                'party': _lines[i].partyId,
                'account': _lines[i].directAccountId,
                'amount': _lines[i].amount.text,
                'narration': _lines[i].narration.text,
                'allocs': [
                  for (final a in _lines[i].allocations)
                    if (parseMoneyMinor(a.applied.text.trim(), chainLineMinorUnits) > 0)
                      <String, Object?>{
                        'invoice': a.invoiceId,
                        'number': a.invoiceNumber,
                        'remaining': a.remainingDocMinor,
                        'applied': a.applied.text,
                      },
                ],
              },
        ],
      }));
    } catch (_) {
      // بلا كسر — الإدخال حي بالذاكرة والجلسة.
    }
  }

  /// س403 (ب-2): الجلسة المحفوظة — عند العودة «استكمال الجلسة المحفوظة
  /// أو حذفها» بيد صاحبها (قرر: نعم) — والعودة الفارغة لا تسأل.
  Future<void> _maybeOfferSavedDraft() async {
    if (_heldGate || !_loaded) return;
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
        _boxId = savedBox;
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

  /// استكمال الجلسة: يعيد أسطرها كما كُتبت — أطرافها ومبالغها وبيانها
  /// ومطابقات س104 المحفوظة لها (رقم الفاتورة ومتبقيها ومطبقها) — بلا
  /// أثر محاسبي، فالترحيل بإذن صاحبه وحارس محركه.
  List<_ChainLineUi> _restoreLines(
      List<Map<String, Object?>> saved) {
    final out = <_ChainLineUi>[];
    for (final row in saved) {
      final line = _ChainLineUi();
      line.partyId = row['party'] as int?;
      line.directAccountId = row['account'] as int?;
      line.amount.text = (row['amount'] as String?) ?? '';
      line.narration.text = (row['narration'] as String?) ?? '';
      for (final alloc
          in (row['allocs'] as List<Object?>? ?? const <Object?>[])) {
        if (alloc is! Map<String, Object?>) continue;
        final a = _ChainAllocUi(
          invoiceId: alloc['invoice'] as int,
          invoiceNumber: (alloc['number'] as String?) ?? '',
          label: '',
          remainingDocMinor: (alloc['remaining'] as int?) ?? 0,
        );
        a.applied.text = (alloc['applied'] as String?) ?? '';
        line.allocations.add(a);
      }
      out.add(line);
    }
    if (out.isEmpty) return const [];
    // سطران ابتداءً إن كتب المستخدم سطراً وحيداً محفوظاً.
    while (out.length < 2) {
      out.add(_ChainLineUi());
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
      _lines = [_ChainLineUi(), _ChainLineUi()];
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
    final box = _box;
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
    final box = _box;
    if (box == null) return baseCurrencyFxRate;
    return _currencyOfBox(box).isBase
        ? baseCurrencyFxRate
        // س418: الإدخال إنساني عشري كشاشة العملات (parseMoneyMinor).
        : (parseMoneyMinor(_fx.text.trim(), fxRateMinorDigits));
  }

  /// المجموع الحي — لحظة الكتابة للمطابقة النقدية (قرار (د)): يجمع
  /// مبالغ الأسطر كلها المكتوبة.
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

  /// الحسابات المباشرة المتاحة — الورقية النشطة دون حسابات الصناديق
  /// (111x) — كما بنموذج السند المفرد القائم (س-13/س-15).
  List<AccountInfo> get _directChoices => _accounts
      .where((a) => !a.code.startsWith('111') && a.isLeaf && a.isActive)
      .toList();

  VoucherDraft _draftOf(_ChainLineUi line) {
    return VoucherDraft(
      kind: widget.kind,
      dateText: _date.text.trim(),
      partyId: widget.partyVoucher ? line.partyId : null,
      directAccountId: widget.partyVoucher ? null : line.directAccountId,
      cashBoxId: _boxId ?? 0,
      currencyId: _box == null ? 1 : _currencyOfBox(_box!).id,
      fxRate: _fxValue,
      amountDocMinor: line.amountValue,
      narration:
          line.narration.text.trim().isEmpty ? null : line.narration.text.trim(),
      allocations: liveAllocationsOf(line),
    );
  }

  /// مطابقات السطر الحية وحدها (س202 القائم حرفاً — الصفرية تسقط).
  List<VoucherAllocationDraft> liveAllocationsOf(_ChainLineUi line) {
    return [
      for (final a in line.allocations)
        if (parseMoneyMinor(a.applied.text.trim(), chainLineMinorUnits) > 0)
          VoucherAllocationDraft(
            invoiceId: a.invoiceId,
            appliedDocMinor:
              parseMoneyMinor(a.applied.text.trim(), chainLineMinorUnits),
            invoiceNumber: a.invoiceNumber,
          ),
    ];
  }

  /// س403 (ب-2): فحوص ما قبل المراجعة — الأسطر كلها قبل أي حفظ والإشارة
  /// إلى السطر المعطوب بموضعه (قرار (ج)) — والفحوص المحركية الكاملة
  /// عند الترحيل بمحركها.
  List<String> _preCheckErrors() {
    final errors = <String>[];
    var anyLive = false;
    for (var i = 0; i < _lines.length; i++) {
      final line = _lines[i];
      if (!line.isLive) continue;
      anyLive = true;
      if (widget.partyVoucher) {
        if (line.partyId == null) {
          errors.add(S.chainLinePickParty(i + 1));
        }
      } else {
        if (line.directAccountId == null) {
          errors.add(S.chainLinePickAccount(i + 1));
        }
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

  /// زر الحفظ الصريح: يفحص الأسطر كلها فتعرض شاشة المراجعة (قرار (3))
  /// — العدد والمجموع والصندوق الثابت برصيده (قرار (د)).
  Future<void> _onSave() async {
    if (_busy) return;
    final errors = _preCheckErrors();
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() => _errors = null);
    final box = _box!;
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

  /// الترحيل الذرّ — كله أو لا شيء بالمحرك (vPostVoucherChain): فحص
  /// رصيد المجموع مرة واحدة وحارس الفترة وفحوص السند لكل سطر بذاته
  /// (ضمان (هـ)) — وبرسالة النجاح نطاق الأرقام.
  Future<void> _post(int count) async {
    final drafts = [
      for (final line in _lines)
        if (line.isLive) _draftOf(line),
    ];
    setState(() => _busy = true);
    try {
      final out = await widget.db.postVoucherChain(drafts);
      _lastSuccess = S.chainSuccess(
          out.count, out.firstNumber, out.lastNumber);
      // النجاح يمحو مسودة العمل ويعيد النموذج ساذجاً لسلسلة جديدة.
      await _clearSavedDraft();
      if (!mounted) return;
      setState(() {
        _busy = false;
        for (final line in _lines) {
          line.dispose();
        }
        _lines = [_ChainLineUi(), _ChainLineUi()];
        _date.text = todayIsoDate();
        _fx.clear();
      });
      await _prefillFxFromLedger();
    } on VoucherChainException catch (e) {
      await dqLog(widget.db, e, context: 'voucher_chain.post');
      if (!mounted) return;
      setState(() {
        _errors = _describeChainException(e);
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher_chain.post');
      if (!mounted) return;
      setState(() {
        _errors = ['$e${dqTag(e)}'];
        _busy = false;
      });
    }
  }

  /// أخطاء السلسلة بمستوييها بلسانها — المحرك مسودات مهيكلة والشل
  /// يفسرها (س369): أخطاء السطر بذاتها بلسان رسائل القائمة القائمة
  /// (describeVoucherValidationError — الدَّين الموثق يعاد استعماله).
  List<String> _describeChainException(VoucherChainException e) {
    final out = <String>[];
    for (final chainError in e.chainErrors) {
      out.add(switch (chainError) {
        VoucherChainEmpty() => S.chainErrEmpty,
        VoucherChainSharedMismatch(:final line) => S.chainErrShared(line + 1),
        VoucherChainBoxInsufficient(
          :final balanceBaseMinor,
          :final totalBaseMinor
        ) =>
          S.chainErrInsufficient(
              _minorText(balanceBaseMinor), _minorText(totalBaseMinor)),
      });
    }
    for (final lineErrors in e.lineErrors) {
      for (final err in lineErrors.errors) {
        out.add('${S.chainLineLabel(lineErrors.line + 1)}: '
            '${describeVoucherValidationError(err, base: _baseMessageCurrency)}');
      }
    }
    if (out.isEmpty) {
      out.add(e.toString());
    }
    return out;
  }

  String _minorText(int minor) =>
      formatMinorAmount(minor);

  /// تحميل فواتير طرف السطر المفتوحة بعملة الصندوق — لمطابقات س104
  /// الخاصة بالسطر وحده (قرر: لكل سطر بذاته).
  Future<void> _reloadLineInvoices(_ChainLineUi line) async {
    final box = _box;
    if (!widget.partyVoucher || line.partyId == null || box == null) {
      for (final a in line.allocations) {
        a.dispose();
      }
      line.allocations = [];
      if (mounted) setState(() {});
      return;
    }
    final currency = _currencyOfBox(box);
    final open = await widget.db.openInvoicesForParty(
      kind: widget.kind,
      partyId: line.partyId!,
      currencyId: currency.id,
    );
    if (!mounted) return;
    for (final a in line.allocations) {
      a.dispose();
    }
    line.allocations = [
      for (final c in open)
        _ChainAllocUi(
          invoiceId: c.invoiceId,
          invoiceNumber: c.number,
          label: S.vouchersPartyBalanceLine(
              c.number,
              formatMinorAmount(c.remainingDocMinor),
              displayDate(c.dateText)),
          remainingDocMinor: c.remainingDocMinor,
        ),
    ];
    setState(() {});
    _saveWorkDraft();
  }

  /// اقتراح مطابقات السطر آلياً بالأقدمية (م-21 القائم) — لكل سطر بذاته.
  Future<void> _proposeLine(_ChainLineUi line) async {
    final box = _box;
    if (line.partyId == null || box == null) return;
    final amount = line.amountValue;
    if (amount <= 0) return;
    final currency = _currencyOfBox(box);
    final proposed = await widget.db.proposeVoucherAllocations(
      kind: widget.kind,
      partyId: line.partyId!,
      currencyId: currency.id,
      amountDocMinor: amount,
    );
    if (!mounted) return;
    for (final a in line.allocations) {
      a.applied.clear();
    }
    for (final p in proposed) {
      for (final a in line.allocations) {
        if (a.invoiceId == p.invoiceId) {
          setAmountMinor(a.applied, p.appliedDocMinor, chainLineMinorUnits);
        }
      }
    }
    setState(() {});
    _saveWorkDraft();
  }

  /// تغيير الصندوق المشترك يملأ لقطته ويعيد بناء مطابقات الأسطر كلها
  /// (عملة الصندوق جزء عقد فواتير الطرف المفتوحة).
  Future<void> _onBoxChanged(int? value) async {
    setState(() {
      _boxId = value;
      // س469: خانات سطر السلسلة من صندوقها الجديد.
      _syncChainLineMinorUnits();
    });
    _fx.clear();
    await _prefillFxFromLedger();
    for (final line in _lines) {
      if (line.partyId != null) {
        await _reloadLineInvoices(line);
      }
    }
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
        appBar: AppBar(title: Text(S.vouchersChainTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    // بوابة القبض المعلق: تُعرض بلسانها لا نموذج (عرف س101).
    if (_heldGate) {
      return Scaffold(
        appBar: AppBar(title: Text(S.vouchersChainTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              S.chainGateHeld,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
      );
    }
    final box = _box;
    return Scaffold(
      appBar: AppBar(title: Text(S.vouchersChainTitle)),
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
                // الطرف الأساسي أعلى النموذج: الصندوق المشترك بسقوطه
                // المغلق (ضمان (هـ) — فحص الرصيد على المجموع مرة واحدة).
                DropdownButtonFormField<int>(
                  key: const ValueKey('chain_box'),
                  initialValue: _boxId,
                  decoration: InputDecoration(
                      labelText: S.vouchersCashboxLabel),
                  items: [
                    for (final b in _boxes)
                      DropdownMenuItem<int>(
                        value: b.boxId,
                        child: Text('${b.name} (${b.currencyCode})'),
                      ),
                  ],
                  onChanged: _onBoxChanged,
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
                // التاريخ الواحد لكل أسطر السلسلة (قرار (4)).
                TextField(
                  key: const ValueKey('chain_date'),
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
                          key: const ValueKey('chain_live_total'),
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
                  key: const ValueKey('chain_add_line'),
                  onPressed: () {
                    setState(() => _lines.add(_ChainLineUi()));
                    _saveWorkDraft();
                  },
                  icon: const Icon(Icons.add),
                  label: Text(S.chainAddLine),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('chain_save'),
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
                    key: ValueKey('chain_remove_line_$index'),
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
            if (widget.partyVoucher)
              DropdownButtonFormField<int>(
                key: ValueKey('chain_line_${index}_party'),
                initialValue: line.partyId,
                isExpanded: true,
                decoration: InputDecoration(
                    labelText: widget.kind.isReceipt
                        ? S.vouchersPartyCustomer
                        : S.vouchersPartySupplier),
                items: [
                  for (final p in _sideParties)
                    DropdownMenuItem<int>(
                        value: p.id, child: Text('${p.number} ${p.name}')),
                ],
                onChanged: (value) {
                  setState(() => line.partyId = value);
                  _reloadLineInvoices(line);
                },
              )
            else
              DropdownButtonFormField<int>(
                key: ValueKey('chain_line_${index}_account'),
                initialValue: line.directAccountId,
                isExpanded: true,
                decoration: InputDecoration(
                    labelText: S.vouchersDirectAccount),
                items: [
                  for (final a in _directChoices)
                    DropdownMenuItem<int>(
                        value: a.id, child: Text('${a.code} ${a.name}')),
                ],
                onChanged: (value) {
                  setState(() => line.directAccountId = value);
                  _saveWorkDraft();
                },
              ),
            const SizedBox(height: 8),
            AmountField(
              key: ValueKey('chain_line_${index}_amount'),
              controller: line.amount,
              minorUnits: chainLineMinorUnits,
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
            // عقد س104 لكل سطر بذاته: مطابقات طرف هذا السطر وحده.
            if (widget.partyVoucher && line.partyId != null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: ValueKey('chain_line_${index}_auto'),
                  onPressed: () => _proposeLine(line),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(S.vouchersAutoMatchHint),
                ),
              ),
              if (line.allocations.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(S.vouchersNoOpenInvoices),
                ),
              for (var j = 0; j < line.allocations.length; j++)
                ListTile(
                  dense: true,
                  title: Text(line.allocations[j].label),
                  subtitle: AmountField(
                    key: ValueKey(
                        'chain_line_${index}_alloc_${j}_applied'),
                    controller: line.allocations[j].applied,
                    minorUnits: chainLineMinorUnits,
                    onChanged: (_) => _saveWorkDraft(),
                    label: S.vouchersAppliedLabel,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
