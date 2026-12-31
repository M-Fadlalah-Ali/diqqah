part of 'vouchers_screen.dart';

// جزء من مكتبة السندات (vouchers_screen.dart — قُسِّم بس428 بالخطوة 8-ب/2 نقلًا حرفياً):
// محرر السند (قبض/دفع/مصروف) وواجهة التوزيع على الفواتير. تاريخ القرارات والتجارب بسجل العمل.

/// حالة حقل مطابقة — تحكم نصي لكل فاتورة مفتوحة يعبئه المستخدم
/// أو المقترح الآلي بالأقدمية.
class _AllocationUi {
  final int invoiceId;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره.
  final String? invoiceNumber;
  final String label;
  final int remainingDocMinor;
  final TextEditingController applied = TextEditingController();

  _AllocationUi({
    required this.invoiceId,
    required this.invoiceNumber,
    required this.label,
    required this.remainingDocMinor,
  });

  void dispose() {
    applied.dispose();
  }
}

/// نموذج سند قبض/دفع: الطرفي بمطابقاته يدوياً أو آلياً بالأقدمية مع
/// إمكانية التعديل، والفائض غير المطابق «رصيد مقدَّم» على الذمة —
/// وبغير طرف على حساب مباشر (311 ضخ رأس مال — 321 مسحوبات — 54x
/// مصروف) بلا دخول الإيرادات. (س-89/س-90/D-105/05 §4.2.)
class VoucherEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س203: تعبئة الطرف من «+» كشف حساب الطرف — الطرف المعبأ يحدد
  /// جهة السند (عميل يفتح القبض ومورد الصرفَ — خريطة الذمم 05 §5)
  /// بضغطة أقل، وعرف النوع بالضغط الصريح باقٍ (س-163). الغائب
  /// نموذج حر كما كان حرفاً.
  final int? initialPartyId;

  /// س400 (ب-1): تعبئة النوع من باب الشاشة — المقبوضات تفتح القبض
  /// والمدفوعات دفعاً بطرف جهة والمصاريف دفعاً بحساب مباشر (خريطة
  /// الأزرار المعتمدة س393) — والغائب نموذج حر كما كان (الأرشيف
  /// «سند جديد» ببابه العام القائم).
  final VoucherKind? initialKind;

  /// س400 (ب-1): تعبئة نمط الطرف (جهة أو حساب مباشر) من باب الشاشة.
  final bool? initialPartyVoucher;

  /// س405 (ب-4 — قوالب السندات): تعبئة الصندوق من القالب (نصف الجاهز
  /// — سند نصف معبأ يفتح من قالب بابه) — والغائب أول الصناديط
  /// النشطة القائم.
  final int? initialBoxId;

  /// س405 (ب-4): تعبئة الحساب المباشر من قالب الصرف (إن وجد بالقائمة).
  final int? initialDirectAccountId;

  /// س405 (ب-4): تعبئة الملاحظة من القالب.
  final String? initialNarration;

  /// س405 (ب-4): تعبئة المبلغ من القالب — لا يُعبأ إلا إن خُزن بخياره
  /// الصريح [قرر] (NULL = بلا تخزين).
  final int? initialAmountMinor;

  const VoucherEditScreen({
    super.key,
    required this.db,
    this.initialPartyId,
    this.initialKind,
    this.initialPartyVoucher,
    this.initialBoxId,
    this.initialDirectAccountId,
    this.initialNarration,
    this.initialAmountMinor,
  });

  @override
  State<VoucherEditScreen> createState() => _VoucherEditScreenState();
}

class _VoucherEditScreenState extends State<VoucherEditScreen> {
  // س400 (ب-1): النمط المعبأ من باب الشاشة — والغائب حر كما كان.
  VoucherKind _kind = VoucherKind.receipt;
  bool _partyVoucher = true;
  int? _boxId;
  int? _partyId;
  int? _directAccountId;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  List<CashBoxReportRow> _boxes = [];
  List<Party> _parties = [];
  List<AccountInfo> _accounts = [];
  List<CurrencyRow> _currencies = [];

  /// لقطة صرف السند لغير الأساسية — الافتراضي لقطة الأساسية المحايدة
  /// (D-082)، وحقلها يظهر إذا كانت عملة الصندوق غير الأساسية.
  final TextEditingController _fx = TextEditingController();
  /// س443: آخر سعر معبأ متقادم؟ (ثلاثة أيام — الجواب 5).
  bool _rateStale = false;

  List<_AllocationUi> _allocations = [];
  List<String>? _errors;
  bool _busy = false;

  /// بوابة التحميل — فقيم الحقول الابتدائية جاهزة قبل أول بناء
  /// (نمط items_screen الموثق بالـinitialValue).
  bool _loaded = false;

  /// س104: جلسة صاحب النموذج — أدوار تعلق قبضها («مندوب») لا ترى منسدلَي
  /// النوع والجهة أصلاً (قبض طرفي حصراً — بوابة لا تفشل على الحفظ بل
  /// لا تُعرض) ولا «حفظ وترحيل» بل «حفظ وإرسال للاعتماد» بالمحرك
  /// createHeldVoucher، والفراغ سقوط آمن بعرف الرئيسية (السلوك القديم
  /// بلا دور).
  SessionInfo? _session;

  bool get _holdsForApproval => _session?.holdsReceiptsForApproval ?? false;

  /// س105: سقف العهدة وما استهلكه المانِح منه — لسان «المتباح» في
  /// نموذج المعلّق قبل أن يفصل المحرك (الإظهار قبل الفصل F-016)،
  /// والصفر بلا سقف فلا لسان (سلوك س104 القائم افتراضاً).
  int _custodyCap = 0;
  int _custodyUsed = 0;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ الافتراضي بتاريخ اليوم قابلاً للتعديل —
    // ويذهب جذر درس س-90 (حفظ بتاريخ فارغ) — والنماذج الثلاثة.
    _date.text = todayIsoDate();
    _load();
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    final parties = await widget.db.select(widget.db.parties).get();
    final accounts = await widget.db.allLedgerAccounts();
    final currencies = await widget.db.currenciesOf();
    // أرصدة الأطراف الجارية (س-105/D-106) — قراءة خالصة من تقرير الذمم.
    final balances = await widget.db.receivablesPayablesReport();
    // س104: الجلسة مع القراءات الأولى — من في الدخول يحدد النموذج كله.
    final session = await loadSession(widget.db);
    // س105: السقف وعهدة المانِح الحالية — لنموذج المعلّق حصراً،
    // ولسان المتباح من القراءتين لا من نص مخزن (نمط القلب).
    final custodyCap = await widget.db.heldReceiptCustodyCap();
    final custodyUsed = session != null && session.holdsReceiptsForApproval
        ? await widget.db.heldCustodyTotalOf(session.user.id)
        : 0;
    if (!mounted) return;
    setState(() {
      // س400 (ب-1): تعبئة النوع والنمط من باب الشاشة قبل أي تعبئة طرف.
      final presetKind = widget.initialKind;
      if (presetKind != null) {
        _kind = presetKind;
      }
      final presetPartyVoucher = widget.initialPartyVoucher;
      if (presetPartyVoucher != null) {
        _partyVoucher = presetPartyVoucher;
      }
      _boxes = boxes;
      _parties = parties.where((p) => p.isActive).toList();
      _accounts = accounts.where((a) => a.isActive && a.isLeaf).toList();
      _currencies = currencies;
      _session = session;
      _custodyCap = custodyCap;
      _custodyUsed = custodyUsed;
      _partyBalances
        ..clear()
        ..addEntries([for (final r in balances) MapEntry(r.partyId, r)]);
      // الصندوق الافتراضي أول الصناديق النشطة — فبه «الرصيد الآن»
      // ومطابقات الطرف وحفظ المعلق وسقف عهدته (المسودة cashBoxId=0
      // يرفضها المحرك برسالته). (س-121/س-90/س104/س105/استرداد #394.)
      _boxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      // س203: تعبئة الطرف من «+» الكشف — والغائب بالأطراف النشطة
      // يُسقط صامتاً فلا قيمة فانتقائية بالقائمة ولا انكسار.
      final initialParty = widget.initialPartyId;
      if (initialParty != null) {
        final matches = _parties.where((p) => p.id == initialParty).toList();
        if (matches.isNotEmpty) {
          final p = matches.first;
          // العميل يفتح القبض عرف النموذج، والمورد يقلب النوع للصرف
          // (خريطة الذمم 05 §5) — ولا جهة يفتح نموذجاً فانتقائياً.
          if (p.kind == 'supplier') {
            _kind = VoucherKind.payment;
          }
          if (p.kind == (_kind.isReceipt ? 'customer' : 'supplier')) {
            _partyId = p.id;
          }
        }
      }
      // تعبئة نصف الجاهز من القالب بعد تعبئة الباب والطرف: الصندوق والحساب
      // المباشر والملاحظة والمبلغ إن خُزن بخياره الصريح — والغائب أو
      // الساقط من قوائمه النشطة يسقط صامتاً (لا قيمة فانتقائية بالقائمة
      // ولا انكسار). (س405 ب-4/عرف س203.)
      final presetBox = widget.initialBoxId;
      if (presetBox != null && _boxes.any((b) => b.boxId == presetBox)) {
        _boxId = presetBox;
      }
      final presetDirect = widget.initialDirectAccountId;
      if (presetDirect != null &&
          _accounts.any((a) => a.id == presetDirect)) {
        _directAccountId = presetDirect;
      }
      final presetNarration = widget.initialNarration;
      if (presetNarration != null && presetNarration.trim().isNotEmpty) {
        _narration.text = presetNarration.trim();
      }
      final presetAmount = widget.initialAmountMinor;
      if (presetAmount != null) {
        setAmountMinor(_amount, presetAmount, _docMinorUnits);
      }
      _loaded = true;
    });
    // س203: المطابقات للطرف المعبأ تُبنى فوراً لا بانتظار تغيير يدوي —
    // المقترحات بيد المستخدم ولا تُحسب سواها (س-163 روحاً).
    if (_partyId != null) {
      await _reloadOpenInvoices();
    }
    // حماية الفقدان: لقطة النقاوة بعد اكتمال التحميل والبذرة والمطابقات —
    // النموذج النقي يغادر حراً وما تغير عنها يُوقف على نافذة القرار عند
    // المغادرة. (د7/س316/عرف D-280 بس251.)
    _capturePristineFormState();
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — النوع والجهة والصندوق
  /// والطرف والحساب المباشر والتاريخ والمبلغ والبيان وصرف العملة
  /// ومطابقات الفواتير (كل سطر بمقداره المطبق).
  String _serializeFormState() => [
        '$_partyVoucher|$_kind|$_boxId|$_partyId|$_directAccountId',
        _date.text,
        _amount.text,
        _narration.text,
        _fx.text,
        for (final a in _allocations) '${a.invoiceId}:${a.applied.text}',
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
    _narration.dispose();
    _fx.dispose();
    for (final a in _allocations) {
      a.dispose();
    }
    super.dispose();
  }

  /// ن-78 (م10): لسان عملة المستند لرسائل المدقق — من صفوف العملات
  /// الحية المحملة، والغائب بلا لسان فتبقى الأرقام خاماً صادقة.
  MessageCurrency? _messageCurrencyOf(int id) {
    for (final c in _currencies) {
      if (c.id == id) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  /// ن-78 (م10): لسان عملة الأساس — مبالغ العهدة والصناديق بها.
  MessageCurrency? get _baseMessageCurrency {
    for (final c in _currencies) {
      if (c.isBase) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  /// عملة الصندوق المختار — سند الصندوق بعملته حصراً (D-086 معتمد).
  CashBoxReportRow? get _box {
    for (final b in _boxes) {
      if (b.boxId == _boxId) return b;
    }
    return null;
  }

  CurrencyRow _currencyOf(CashBoxReportRow box) {
    for (final c in _currencies) {
      if (c.code == box.currencyCode) return c;
    }
    return _currencies.first;
  }

  /// الحسابات المباشرة المتاحة — الورقية النشطة دون حسابات الصناديق
  /// (111x): المحرك يمنعها برسالته فلا تُعرض أصلاً (س-13/س-15).
  List<AccountInfo> get _directChoices => _accounts
      .where((a) => !a.code.startsWith('111') && a.isLeaf && a.isActive)
      .toList();

  /// أطراف جهة السند: القبض عملاء والدفع موردون (خريطة الذمم 05 §5).
  List<Party> get _sideParties => _parties
      .where((p) => p.kind == (_kind.isReceipt ? 'customer' : 'supplier'))
      .toList();

  /// رصيد الطرف الجاري (س-105/D-106) — من تقرير الذمم ذاته (المرحّل
  /// حصراً) — بالاتجاهين: هم يدينون لنا أو نحن ندن له.
  final Map<int, ReceivablesPayablesRow> _partyBalances = {};

  /// صياغة الرصيد المعروضة: «50,000 لنا» أو «نحن ندن له بـ20,000» —
  /// والطرف بلا ذمة صف «بلا ذمة بعد» (الصفر يخرج من التقرير أصلاً).
  String _partyBalanceText(int partyId) {
    final row = _partyBalances[partyId];
    if (row == null) return S.vouchersNoBalance;
    return switch (row.direction) {
      PartyBalanceDirection.theyOweUs =>
        S.vouchersWeAreOwed(formatMinorAmount(row.amountMinor)),
      PartyBalanceDirection.weOweThem =>
        S.vouchersWeOwe(formatMinorAmount(row.amountMinor)),
    };
  }

  /// الفواتير المفتوحة للطرف بعملة الصندوق — وحقول المطابقة تُبنى
  /// من جديد عند كل تحميل (المسودات مقترحات لا تُحسب).
  Future<void> _reloadOpenInvoices() async {
    final box = _box;
    if (!_partyVoucher || _partyId == null || box == null) {
      if (mounted) {
        setState(() {
          for (final a in _allocations) {
            a.dispose();
          }
          _allocations = [];
        });
      }
      return;
    }
    final currency = _currencyOf(box);
    final open = await widget.db.openInvoicesForParty(
      kind: _kind,
      partyId: _partyId!,
      currencyId: currency.id,
    );
    if (!mounted) return;
    setState(() {
      for (final a in _allocations) {
        a.dispose();
      }
      _allocations = [
        for (final c in open)
          _AllocationUi(
            invoiceId: c.invoiceId,
            invoiceNumber: c.number,
            label: S.vouchersPartyBalanceLine(
                c.number,
                formatMinorAmount(c.remainingDocMinor),
                displayDate(c.dateText)),
            remainingDocMinor: c.remainingDocMinor,
          ),
      ];
    });
  }

  /// المقترح الآلي بالأقدمية (proposeOldestAllocations عبر المرحّل) —
  /// يعبئ الحقول ويبقى كل حقل قابلاً للتعديل (م-21: يدوياً أو آلياً
  /// مع إمكانية التعديل).
  Future<void> _proposeAutomatically() async {
    final box = _box;
    if (_partyId == null || box == null) return;
    // D-102: الحقل مفصول أثناء الكتابة — والقراءة تنزع الفواصل
    // (كسر CI س39: int.tryParse على «30,000» صفر فتوقف المقترح بلا تعبئة)
    final amount = parseMoneyMinor(_amount.text.trim(), _docMinorUnits);
    if (amount <= 0) return;
    final currency = _currencyOf(box);
    final proposed = await widget.db.proposeVoucherAllocations(
      kind: _kind,
      partyId: _partyId!,
      currencyId: currency.id,
      amountDocMinor: amount,
    );
    if (!mounted) return;
    for (final a in _allocations) {
      a.applied.clear();
    }
    for (final p in proposed) {
      for (final a in _allocations) {
        if (a.invoiceId == p.invoiceId) {
          // مفصولاً (D-102): التعبئة البرمجية تعرض بالفواصل كالكتابة.
          setAmountMinor(a.applied, p.appliedDocMinor, _docMinorUnits);
        }
      }
    }
    setState(() {});
  }

  int get _appliedTotal {
    var total = 0;
    for (final a in _allocations) {
      total += parseMoneyMinor(a.applied.text.trim(), _docMinorUnits);
    }
    return total;
  }

  int get _amountValue => parseMoneyMinor(_amount.text.trim(), _docMinorUnits);

  /// س469 (موجة إدخال المال — الحقل الموحد): خانات عملة السند الصغرى
  /// لبيت المال — الغائب اثنتان عرف الليرة (عين س459 للفواتير).
  int get _docMinorUnits {
    final box = _box;
    if (box != null) {
      for (final c in _currencies) {
        if (c.code == box.currencyCode) return c.minorUnits;
      }
    }
    return 2;
  }

  /// لقطة صرف السند — عملة الصندوق الأساسية لقطتها المحايدة (D-082)
  /// وغيرها من الحقل، والفراغ صفر يلتقطه المدقق برسالته.
  ///
  /// س418 (الدولرة — معالجة الثغرات): الإدخال إنساني عشري (15000 أو
  /// 15000.5) كشاشة العملات ذاتها — المقياس ×10⁶ يبقى تخزيناً خالصاً
  /// والكتابة والقراءة بلسان الإنسان (parseMoneyMinor بست خانات
  /// والمعبأ displayRateToBase) — فلا ثغرتي إدخال مكبَّر بصيغتين.
  int get _fxValue {
    final box = _box;
    if (box == null) return baseCurrencyFxRate;
    return _currencyOf(box).isBase
        ? baseCurrencyFxRate
        : (parseMoneyMinor(_fx.text.trim(), fxRateMinorDigits));
  }

  /// تعبئة لقطة الصرف من آخر سعر مسجل بالجدول (F-121/D-194) — الجدول
  /// يملأ الافتراض فحسب والحقل المكتوب يدوياً لا يُمس (D-070 اللقطة
  /// اليدوية باقية) وبلا سجل يبقى الحقل فارغاً ليدخله المالك.
  Future<void> _prefillFxFromLedger() async {
    final box = _box;
    if (box == null) return;
    final currency = _currencyOf(box);
    if (currency.isBase) return;
    if (_fx.text.trim().isNotEmpty) return;
    final rate = await widget.db.latestExchangeRate(currency.id);
    if (!mounted || rate == null) return;
    if (_fx.text.trim().isNotEmpty) return;
    // س418: المعَبأ بلسان الإنسان (15000) لا المكبَّر (15000000) —
    // وس443: وتقادمه يُبنَّه تحته (ثلاثة أيام — الجواب 5).
    setState(() {
      _fx.text = displayRateToBase(rate.rateToBase);
      _rateStale = isRateStale(rate);
    });
  }

  VoucherDraft _buildDraft() {
    return VoucherDraft(
      kind: _kind,
      dateText: _date.text.trim(),
      partyId: _partyVoucher ? _partyId : null,
      directAccountId: _partyVoucher ? null : _directAccountId,
      cashBoxId: _boxId ?? 0,
      currencyId: _box == null ? 1 : _currencyOf(_box!).id,
      fxRate: _fxValue,
      amountDocMinor: _amountValue,
      narration: _narration.text.trim().isEmpty ? null : _narration.text.trim(),
      // الصفوف الصفرية غير الممسوسة لا تُرسل (liveVoucherAllocations
      // أعلاه) فيستقيم الدفع الجزئي والمطابقة الآلية بالأقدمية معاً،
      // والحرس المجالي باقٍ على ما يعبر. (س202.)
      allocations: liveVoucherAllocations([
        for (final a in _allocations)
          (
            a.invoiceId,
            // الحقل مفصول والقراءة تنزع الفواصل — ورسالة المدقق الحرفية
            // («مطبَّق الفاتورة رقم 2 يجب أن يكون أكبر من صفر») تُعاد ببطاقة
            // الرسائل المعادة للنافذة. (D-102/درس جولة CI 114.)
            parseMoneyMinor(a.applied.text.trim(), _docMinorUnits),
            // ن-78 (م10): رقم الفاتورة الظاهر — لسان رسائل المدقق.
            a.invoiceNumber,
          )
      ]),
    );
  }

  Future<void> _save({required bool post}) async {
    if (_busy) return;
    final draft = _buildDraft();
    final structure = validateVoucherDraftStructure(draft);
    if (structure.isNotEmpty) {
      // ن-78 (م10): مبالغ الرسائل بلسان عملتيها (المستند والأساس).
      setState(() => _errors = [
            for (final e in structure)
              describeVoucherValidationError(e,
                  doc: _messageCurrencyOf(draft.currencyId),
                  base: _baseMessageCurrency)
          ]);
      return;
    }
    setState(() {
      _busy = true;
      _errors = null;
    });
    try {
      // المعلّق مساره الوحيد createHeldVoucher — قبضه يُقيد على حساب الطريق
      // لحظة الحفظ ولا يدخل الصندوق ولا يُرقَّم إلا باعتماد صاحب الصلاحية،
      // بهوية المانِح من الجلسة. (س104/عرف س101.)
      if (_holdsForApproval) {
        final s = _session!;
        await widget.db.createHeldVoucher(
          draft,
          userId: s.user.id,
          userName: s.user.name,
          roleName: s.role.name,
        );
      } else {
        final id = await widget.db.createVoucherDraft(draft);
        if (post) {
          await widget.db.postVoucher(id);
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on VoucherValidationException catch (e) {
      await dqLog(widget.db, e, context: 'voucher.save');
      if (!mounted) return;
      // ن-78 (م10): مبالغ الرسائل بلسان عملتيها (المستند والأساس).
      setState(() {
        _errors = [
          for (final err in e.errors)
            describeVoucherValidationError(err,
                doc: _messageCurrencyOf(draft.currencyId),
                base: _baseMessageCurrency)
        ];
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher.save');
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
        appBar: AppBar(title: Text(S.receivablesNewVoucher)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final directChoices = _directChoices;
    final box = _box;
    final unapplied = _amountValue - _appliedTotal;
    // حماية الفقدان: المغادرة بمحتوى غير محفوظ تُوقف على نافذة القرار
    // («متابعة التحرير» أو «تجاهل والمغادرة») — والحفظ الناجح يغلق بمساره
    // المباشر (pop) فلا يمر بالبوابة. (د7/س316/D-280.)
    return PopScope<Object?>(
      // canPop زائف دوماً والقرار في البوابة ذاتها — فالكتابة في حقلٍ
      // لا تُعيد بناء النموذج فلو قُرئت الحراسة وقت البناء لبقيت ساذجة
      // قديمة (درس الجولة المحلية بس251) — البوابة تقرأ اللقطة لحظة
      // المغادرة.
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
        appBar: AppBar(title: Text(S.receivablesNewVoucher)),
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
                  // أدوار تعليق القبض («مندوب») لا ترى منسدلَي النوع والجهة —
                  // القبض الطرفي حصراً فرضٌ مسبق لا خيار يُعطَّل (بوابة لا
                  // تفشل بل لا تُعرض). (س104/عرف س101.)
                  if (!_holdsForApproval)
                    DropdownButtonFormField<String>(
                      initialValue: _kind.storageValue,
                      decoration:
                          InputDecoration(labelText: S.vouchersTypeOfVoucher),
                      items: [
                        for (final k in VoucherKind.values)
                          DropdownMenuItem<String>(
                              value: k.storageValue,
                              child: Text(voucherKindLabel(k.storageValue))),
                      ],
                      onChanged: (value) => setState(() {
                        _kind = VoucherKind.values
                            .firstWhere((k) => k.storageValue == value);
                        _partyId = null;
                      }),
                    ),
                  if (!_holdsForApproval)
                    DropdownButtonFormField<bool>(
                      initialValue: _partyVoucher,
                      decoration:
                          InputDecoration(labelText: S.vouchersPartyKind),
                      items: [
                        DropdownMenuItem<bool>(
                            value: true, child: Text(S.vouchersPartyKindParty)),
                        DropdownMenuItem<bool>(
                            value: false,
                            child: Text(S.vouchersPartyKindDirect)),
                      ],
                      onChanged: (value) =>
                          setState(() => _partyVoucher = value ?? true),
                    ),
                  if (_partyVoucher)
                    DropdownButtonFormField<int>(
                      initialValue: _partyId,
                      decoration: InputDecoration(
                          labelText: _kind.isReceipt
                              ? S.vouchersPartyCustomer
                              : S.vouchersPartySupplier),
                      items: [
                        for (final p in _sideParties)
                          DropdownMenuItem<int>(
                              value: p.id,
                              child: Text('${p.number} ${p.name} — '
                                  '${_partyBalanceText(p.id)}')),
                      ],
                      onChanged: (value) {
                        setState(() => _partyId = value);
                        _reloadOpenInvoices();
                      },
                    )
                  else
                    DropdownButtonFormField<int>(
                      initialValue: _directAccountId,
                      decoration:
                          InputDecoration(labelText: S.vouchersDirectAccount),
                      items: [
                        for (final a in directChoices)
                          DropdownMenuItem<int>(
                              value: a.id, child: Text('${a.code} ${a.name}')),
                      ],
                      onChanged: (value) =>
                          setState(() => _directAccountId = value),
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _boxId,
                    decoration: InputDecoration(
                        labelText: S.vouchersCashboxCurrencyNote),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) {
                      setState(() => _boxId = value);
                      _prefillFxFromLedger();
                      _reloadOpenInvoices();
                    },
                  ),
                  if (_box != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        // رصيد الصندوق المختار قبل الحفظ — بنفس سطر الفاتورة النقدية
                        // بلفظ المالك «رصيد الصندوق في السندات غير موجود» —
                        // ويتجدد مع تبديل الصندوق (القائمة محملة بأرصدتها).
                        // (س-121/D-116/س-105/D-106.)
                        S.vouchersBalanceNow(
                            formatMinorAmount(_box!.balanceBaseMinor),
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
                  // س469: حقل المبلغ بالحقل الموحد — بلسان الإنسان
                  // بخانات عملة السند (عقد الوثيقة 25).
                  AmountField(
                    controller: _amount,
                    minorUnits: _docMinorUnits,
                    // المعاينة تُقيّم وقت البناء حصراً فكتابة المتحكّم لا تحدثها —
                    // فنبض «لحظة الكتابة» بonChanged → setState بنمط الفواتير
                    // (وهو يحيي المتبقي عن المطابقات أيضاً). (س204/تصويب #401.)
                    onChanged: (_) => setState(() {}),
                    label: S.vouchersAmountLabel,
                  ),
                  // المكافئ بالأساسية لحظة الكتابة حين الصندوق بغير الأساسية —
                  // بحساب المجال convertToBaseMinor بلقطة السند المعتمدة (لا حساب
                  // عرض جديد) — وبعملة الأساس لا معاينة (المكافئ = المبلغ).
                  // (س204/س-159/D-157.)
                  if (box != null &&
                      !_currencyOf(box).isBase &&
                      _amountValue > 0 &&
                      _fxValue > 0)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        S.vouchersEqualsInBase(
                            formatMinorAmount(
                                convertToBaseMinor(_amountValue, _fxValue)),
                            kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (_partyVoucher && _partyId != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        S.vouchersCurrentAccountBalance(
                            _partyBalanceText(_partyId!)),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (box != null && !_currencyOf(box).isBase)
                    TextField(
                      controller: _fx,
                      keyboardType: TextInputType.number,
                      // س418: إدخال إنساني عشري بست خانات (15000.5)
                      // كشاشة العملات — لا المكبَّر بفواصل.
                      inputFormatters: [
                        MoneyInputFormatter(minorUnits: fxRateMinorDigits)
                      ],
                      // ونفس النبض للقطة الصرف — يديةً كانت أو معبأة آلياً —
                      // فالمعاينة تقرأها وقت البناء (درس الجولة #401).
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                          labelText: S.vouchersRateSnapshotHint),
                    ),
                    // س443: تحذير التقادم تحت حقل اللقطة — لآخر سعر
                    // أقدم من ثلاثة أيام (الجواب 5).
                    if (_rateStale)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          S.fxRateStaleWarning(3),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  if (_partyVoucher) ...[
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _proposeAutomatically,
                        icon: const Icon(Icons.auto_awesome),
                        label: Text(S.vouchersAutoMatchHint),
                      ),
                    ),
                    if (_allocations.isEmpty && _partyId != null)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(S.vouchersNoOpenInvoices),
                      ),
                    for (final a in _allocations)
                      ListTile(
                        dense: true,
                        title: Text(a.label),
                        subtitle: AmountField(
                          controller: a.applied,
                          minorUnits: _docMinorUnits,
                          label: S.vouchersAppliedLabel,
                        ),
                      ),
                    if (_allocations.isNotEmpty)
                      Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            S.vouchersAppliedAndSurplus(
                                formatMinorAmount(_appliedTotal),
                                formatMinorAmount(
                                    unapplied < 0 ? 0 : unapplied)),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                  ],
                  TextField(
                    controller: _narration,
                    decoration:
                        InputDecoration(labelText: S.vouchersNoteOptional),
                  ),
                  const SizedBox(height: 8),
                  // لسان الدور قبل الحفظ بلسان الحقيقة المحاسبية: التحصيل يُقيد
                  // على حساب الطريق وتصفو ذمة العميل بوقوع القبض، ولا صندوق
                  // ولا رقم إلا بالاعتماد (إظهار الواقع). (س104/F-016.)
                  if (_holdsForApproval)
                    Card(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              S.vouchersAgentRoleNote(_session!.role.name),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            // لسان المتباح تحت السقف قبل أن يفصل المحرك — والفوق
                            // السقف (سقف خُفض دون معلّقات قائمة) يُعرض صادقاً
                            // بلسان التسليم أولاً. (س105.)
                            if (_custodyCap > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                _custodyCap > _custodyUsed
                                    ? S.vouchersCustodyCeiling(
                                        formatMinorAmount(_custodyCap),
                                        formatMinorAmount(
                                            _custodyCap - _custodyUsed))
                                    : S.vouchersCustodyOverCeiling(
                                        formatMinorAmount(_custodyUsed),
                                        formatMinorAmount(_custodyCap)),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  // س104: المعلّق زره الوحيد «حفظ وإرسال للاعتماد» — لا زر
                  // ترحيل أصلاً (بوابة لا تفشل بل لا تُعرض)، وغيره كما كان.
                  if (_holdsForApproval)
                    FilledButton(
                      onPressed: () => _save(post: false),
                      child: Text(S.vouchersSaveForApproval),
                    )
                  else
                    FilledButton(
                      onPressed: () => _save(post: true),
                      child: Text(S.vouchersSaveAndPost),
                    ),
                ],
              ),
      ),
    );
  }
}
