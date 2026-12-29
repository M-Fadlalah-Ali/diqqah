part of 'vouchers_screen.dart';

// جزء من مكتبة السندات (vouchers_screen.dart — قُسِّم بس428 بالخطوة 8-ب/2 نقلًا حرفياً):
// تبويب السندات: القائمة والفلاتر والبحث والاعتماد والرفض والعهدة. تاريخ القرارات والتجارب بسجل العمل.

/// تبويب السندات (قبض/دفع — س-12..س-15، D-105) — القائمة الطرفية وغير الطرفية
/// معاً والمميزان بحقليهما.
class _VouchersTab extends StatefulWidget {
  final DiqqahDatabase db;

  /// س400 (ب-1): نطاق القائمة — الأرشيف كل السندات، والمقبوضات كل
  /// القبض، والمدفوعات دفع بطرف جهة، والمصاريف دفع بحساب مباشر
  /// (تصفية عرض فوق القراءة لا مرشحات محركية — سابقة س202).
  final VouchersScope scope;

  /// د6 (س315): إعلام الأم بمتانة الصفوف عند انقلابها — خدمة تمكين
  /// زر مشاركة الأرشيف بالشريط العلوي (عرف درس س301).
  final ValueChanged<bool>? onRowsChanged;

  /// س318 (د8 — D-321): عدسة البحث المشتركة من الأم — طبقة عرض فوق
  /// القراءة (رقم السند أو الجهة أو الصندوق) تُطبق على الصفوف المحمّولة.
  final TextEditingController? search;

  /// س318 (د8): إعلام الأم بعدّاد الفلاتر النشطة — خدمة كتف القُمع.
  final ValueChanged<int>? onFiltersChanged;

  /// س327 (مسار التجربة الموحد): ترفع البطاقةُ صفّها للأم فوق الحد
  /// فتُبنى لوحة الشل منه — وعنده وأدنه يدفع التبويب شاشة كاملة.
  final ValueChanged<VoucherListRow>? onPick;

  const _VouchersTab({
    super.key,
    required this.db,
    this.scope = VouchersScope.archive,
    this.onRowsChanged,
    this.search,
    this.onFiltersChanged,
    this.onPick,
  });

  @override
  State<_VouchersTab> createState() => _VouchersTabState();
}

class _VouchersTabState extends State<_VouchersTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  /// س104: فلتر الحالة — null الكل وإلا 'held' (المعلقة — في الطريق)
  /// أو 'posted' (المرحّلة) — بلسان المعتمد الذي يبحث عن تحصيلات
  /// المندوبين (عرف فلتر الفواتير س101).
  String? _state;

  static final List<(String?, String)> _stateChoices = [
    (null, S.vouchersAllStatuses),
    ('held', S.vouchersPendingInTransit),
    ('posted', S.vouchersPosted),
  ];

  /// س104: جلسة صاحب القائمة — المعتمدون وحدهم يرون زرَي الاعتماد
  /// والرفض وبطاقة العهدة، والفراغ لا زر — عملُ مالٍ فسقوطه مغلق
  /// (عرف الأرشيف س101).
  SessionInfo? _session;

  /// س162: القصر التفصيلي «تحصيلاتي» — بنص س104 الموثق «عرض فوق القراءة
  /// مؤجل بترتيب المالك» (وس105 «القصر التفصيلي «تحصيلاتي» مؤجلان»):
  /// الغائب مطابق القائم حرفاً (كل السندات للجميع)، وتفعيله يقصر القائمة
  /// على ما آخر تقديمه بهوية الجلسة الحالية — عرضٌ فوق القراءة فلا شرط
  /// SQL جديد ولا حالة مخزنة ولا ترحيلة.
  bool _mineOnly = false;

  bool get _canApprove => _session?.canApproveHeldReceipts ?? false;

  /// عدّاد بطاقة العهدة — تتجدد مع كل إعادة تحميل للقائمة.
  int _custodyTick = 0;

  /// س105: لسان صف العهدة — العدد والمجموع وأقدم تحصيلاته (أعمار
  /// العهدة من طوابع التقديم لا نصاً مخزناً) وما تبقّى تحت السقف إن
  /// وُجد، والتجاوز يُعرض صادقاً (قد يخفض المالك السقف دون معلّقات
  /// قائمة فيظهر ما فوقه بلسان الواقع لا صمتاً).
  String _custodyLine(HeldCollectionCustodyRow c, int cap) {
    final buf = StringBuffer(S.vouchersGroupHeader(
        c.userName, c.count, formatMinorAmount(c.totalBaseMinor)));
    final age = _custodyAgeText(c.oldestSubmittedAtMs);
    if (age != null) buf.write(S.vouchersOldestSuffix(age));
    if (cap > 0) {
      final remaining = cap - c.totalBaseMinor;
      buf.write(remaining >= 0
          ? S.vouchersUnderCeilingSuffix(formatMinorAmount(remaining))
          : S.vouchersOverCeilingSuffix(formatMinorAmount(-remaining)));
    }
    return buf.toString();
  }

  /// لسان العمر بالعربية من طابع التقديم — يوم/يومين/أيام/يوماً،
  /// والفارغ (مجموعة «غير معروف») لا عمرَ له بلسان.
  String? _custodyAgeText(int? submittedAtMs) {
    if (submittedAtMs == null) return null;
    final days = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(submittedAtMs))
        .inDays;
    if (days <= 0) return S.vouchersAgoUnderDay;
    if (days == 1) return S.vouchersAgoOneDay;
    if (days == 2) return S.vouchersAgoTwoDays;
    if (days <= 10) return S.vouchersAgoDaysPlural(days);
    return S.vouchersAgoDays(days);
  }

  /// س162: سطر شرائح العهدة — مدخلات المانِح توزع بالدالة النقية
  /// custodyAgeSliceDistribution (حدود 0-7/8-15/16-30/فوق 30 بنص
  /// التوثيق س105) والشرائح غير الخالية بلسان واحد، والمجموعة بلا
  /// طابع («غير معروف») أو بلا مدخلات لا سطر لها (نمط F-016).
  String? _custodySlicesLine(int userId, List<HeldCustodyEntry> entries) {
    final now = DateTime.now();
    final mine = <({int ageDays, int totalBaseMinor})>[
      for (final e in entries)
        if (e.userId == userId && e.submittedAtMs != null)
          (
            ageDays: now
                .difference(
                    DateTime.fromMillisecondsSinceEpoch(e.submittedAtMs!))
                .inDays,
            totalBaseMinor: e.amountBaseMinor,
          ),
    ];
    if (mine.isEmpty) return null;
    final slices = custodyAgeSliceDistribution(mine);
    if (slices.isEmpty) return null;
    return S.vouchersCustodySlices(slices
        .map((s) => '${s.$1}: ${s.$2} (${formatMinorAmount(s.$3)})')
        .join(' · '));
  }

  Future<List<VoucherListRow>>? _rows;

  /// د6 (س315): الصفوف المحلولة لقائمة التبويب — تُلتقط من باني
  /// القائمة بلا setState (عرف س301) لخدمة مشاركة الأرشيف ونطاقاتها.
  List<VoucherListRow>? _tabRows;

  /// د6 (س315): متانة الصفوف قبل البناء — انقلابها يستدعي إعلام الأم
  /// بإطار تالٍ مرة واحدة (درس س301 الموثق بجولته).
  bool _rowsEmptyBeforeBuild = true;

  /// س223 — الحد المتدرج لقائمة التبويب (المتبقي من د5 بنمط
  /// list_display.dart): شحنة [kListDisplayPageSize] صفّاً ثم توسيع
  /// بضغطة ويصفر مع كل استعلام جديد فالفلتر المنعش يبدأ من أعلى
  /// القائمة.
  int _displayLimit = kListDisplayPageSize;

  /// س318 (د8 — D-321): عدّاد الفلاتر النشطة للتبويب — المدى والقصر
  /// «تحصيلاتي» وفلتر الحالة (البحث ليس فلتر قُمع — للعدسة إغلاقها
  /// ومسحها المستقلان — عرف D-273 بسجل الفواتير ذاته).
  int get activeFilterCount =>
      ((_from.text.trim().isNotEmpty || _to.text.trim().isNotEmpty) ? 1 : 0) +
      (_state != null ? 1 : 0) +
      (_mineOnly ? 1 : 0);

  /// س318 (د8): ورقة قمع التبويب — المدى بشريطه القائم (بتلوين صادق
  /// لمدى التبويب الحالي) وفلتر الحالة رقائق والقصر «تحصيلاتي» بقسم
  /// «القائم بالتحصيل» — والتطبيق فوري بلا زر (عقد D-234/D-273)
  /// و«مسح الفلاتر» بالقاع يمسح ويغلق (يمسح المدى والحالة والقصر معاً).
  Future<void> openFilterSheet() {
    return showDiqqahFilterSheet(
      context: context,
      title: Text(S.filtersAction),
      rangeBar: DiqqahInstantRangeBar(
        from: _from,
        to: _to,
        onReload: _reload,
        selectedPreset: matchingRangePreset(_from, _to),
      ),
      sectionsBuilder: () => [
        DiqqahFilterSection(
          keyName: 'state',
          label: S.vouchersStatusLabel,
          selected: _state,
          choices: [
            for (final (value, label) in _stateChoices)
              DiqqahFilterChoice(
                value: value,
                label: label,
                icon: value == null
                    ? Icons.all_inclusive_outlined
                    : value == 'held'
                        ? Icons.hourglass_top_outlined
                        : Icons.task_alt_outlined,
                keyName: value ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _state = v as String?);
            _reload();
          },
        ),
        // س162 بالقصر القائم (س318: انتقل من الجسم إلى الورقة) — الكل
        // رقيقة كسواها فالعودة بضغطة واحدة والقصر خيار لا حالة مدينة.
        DiqqahFilterSection(
          keyName: 'collector',
          label: S.vouchersCollectorLabel,
          selected: _mineOnly ? true : null,
          choices: [
            DiqqahFilterChoice(
              value: null,
              label: S.allLabel,
              icon: Icons.all_inclusive_outlined,
              keyName: 'all',
            ),
            DiqqahFilterChoice(
              value: true,
              label: S.vouchersMyCollections,
              icon: Icons.person_outline,
              keyName: 'mine',
            ),
          ],
          onSelected: (v) {
            setState(() => _mineOnly = v == true);
            _reload();
          },
        ),
      ],
      onClear: _clearFilters,
    );
  }

  /// س318 (د8): مسح فلاتر التبويب — يعيد السذاجة الأولى (بلا مدى
  /// وبكل الحالات وبلا قصر) ثم يعيد التحميل.
  void _clearFilters() {
    _from.clear();
    _to.clear();
    setState(() {
      _state = null;
      _mineOnly = false;
    });
    _reload();
  }

  /// س318 (د8 — D-321): عدسة البحث فوق القراءة — مطابقة غير واعية
  /// بالحالة برقم السند أو الجهة أو الصندوق (لسان العدسة ذاته).
  List<VoucherListRow> _applySearch(List<VoucherListRow> rows) {
    final q = widget.search?.text.trim().toLowerCase() ?? '';
    if (q.isEmpty) return rows;
    return [
      for (final r in rows)
        if (r.number.toLowerCase().contains(q) ||
            voucherRowCounterpartLabel(r).toLowerCase().contains(q) ||
            r.boxName.toLowerCase().contains(q))
          r
    ];
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _reload();
    _loadSession();
    // س318 (د8): الكتابة بالعدسة تُطبق فورها على العرض — والحد المتدرج
    // يصفر معها (عقد س223: الفلتر المنعش يبدأ من أعلى القائمة).
    widget.search?.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (!mounted) return;
    setState(() => _displayLimit = kListDisplayPageSize);
  }

  @override
  void dispose() {
    widget.search?.removeListener(_onSearchChanged);
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _reload() {
    // س318 (د8): كتف القُمع يتغدى عند كل تحميل — عدّاد فلاتر التبويب
    // الحي (تصويباً بعد المسح أيضاً).
    widget.onFiltersChanged?.call(activeFilterCount);
    setState(() {
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
      _rows = dqLogged(widget.db, 'vouchers.list', _loadRows);
      // س223: استعلام جديد فالحد المتدرج يصفر — البدء من أعلى القائمة.
      _displayLimit = kListDisplayPageSize;
      _custodyTick++;
    });
  }

  /// س327 (مسار التجربة الموحد): النقرة تعرض التفاصيل — عقد سجلات
  /// المستندات القائم (D-246: الافتراضي نقر البطاقة عرض التفاصيل):
  /// فوق الحد لوحة الشل المضمّنة (ترفع الصف للأم)، وعنده وأدنه شاشة
  /// كاملة كما كان سادس السجلات.
  void _openDetail(VoucherListRow row) {
    if (diqqahDesktopShellActive(context)) {
      widget.onPick?.call(row);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => VoucherDetailScreen(db: widget.db, row: row)));
  }

  /// س162: القائمة بفلتر الحالة من القاعدة — والقصر «تحصيلاتي» طبقة
  /// عرض فوقها بهوية آخر تقديم (voucherIdsSubmittedBy) فلا مسار موازٍ
  /// — وس400 (ب-1): نطاق الشاشة كذلك طبقة عرض فوق القراءة من قاعدة
  /// «الطرف أو الحساب المباشر» القائمة (المقبوضات كل القبض والمدفوعات
  /// دفع بطرف جهة والمصاريف دفع بحساب مباشر) — لا مرشحات محركية
  /// جديدة (قرار الجولة الرابعة س393).
  Future<List<VoucherListRow>> _loadRows() async {
    final rows = await widget.db.vouchersListReport(
      fromText: _from.text.trim(),
      toText: _to.text.trim(),
      // س104: فلتر الحالة يمر للقاعدة مع البقية.
      stateFilter: _state,
    );
    final scoped = _applyScope(rows);
    if (!_mineOnly) return scoped;
    final ids = await widget.db.voucherIdsSubmittedBy(_session?.user.id ?? 0);
    return [
      for (final r in scoped)
        if (ids.contains(r.id)) r
    ];
  }

  /// س400 (ب-1): فراغ القائمة بلسان بابها — لسان الأرشيف القائم
  /// للأرشيف، وألسنة الأبواب بأزرارها الصادقة (F-162 روحاً: الفراغ
  /// رسالة إرشاد بلسان صاحبه).
  String get _scopeEmptyHint => switch (widget.scope) {
        VouchersScope.archive => S.vouchersEmptyHint,
        VouchersScope.receipts => S.vouchersReceiptsEmptyHint,
        VouchersScope.payments => S.vouchersPaymentsEmptyHint,
        VouchersScope.expenses => S.vouchersExpensesEmptyHint,
      };

  /// س400 (ب-1): عنوان التحميل لرسائل الفشل الودية بلسان النطاق.
  String get _scopeLoadTitle => switch (widget.scope) {
        VouchersScope.archive => S.homeVouchersNav,
        VouchersScope.receipts => S.homeReceiptsNav,
        VouchersScope.payments => S.homePaymentsNav,
        VouchersScope.expenses => S.homeExpensesNav,
      };

  /// س400 (ب-1): عنوان سجل المشاركة بلسان النطاق.
  String get _scopeLogTitle => switch (widget.scope) {
        VouchersScope.archive => S.vouchersLog,
        VouchersScope.receipts => S.vouchersReceiptsLog,
        VouchersScope.payments => S.vouchersPaymentsLog,
        VouchersScope.expenses => S.vouchersExpensesLog,
      };

  /// س400 (ب-1): تصفية النطاق — عرض فوق القراءة حصراً.
  List<VoucherListRow> _applyScope(List<VoucherListRow> rows) => [
        for (final r in rows)
          if (switch (widget.scope) {
            VouchersScope.archive => true,
            // كل القبض: طرفي وغير طرفي معاً.
            VouchersScope.receipts =>
              r.kind == VoucherKind.receipt.storageValue,
            // دفع بطرف جهة حصراً.
            VouchersScope.payments =>
              r.kind == VoucherKind.payment.storageValue &&
                  r.partyName != null,
            // دفع بحساب مباشر حصراً (الصرف دفع تخزيناً نوعاً واحداً).
            VouchersScope.expenses =>
              r.kind == VoucherKind.payment.storageValue &&
                  r.directAccountCode != null,
          })
            r
      ];

  /// د6 (س315): بناءات النطاق الثلاثة لمشاركة أرشيف التبويب —
  /// (ج) كل السجلات من البداية باستعلام جديد بلا مدى ولا حالة ولا
  /// قصر «تحصيلاتي» (عين س301) — و(ب) نتيجة الفلاتر الجارية كاملة
  /// — و(أ) صفح العرض المعروضة بتدريجها (س223).
  Future<List<VoucherListRow>> _shareScopeRows(DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.displayed:
        final current = _tabRows;
        if (current == null) return const [];
        return listDisplayPage(current, limit: _displayLimit);
      case DiqqahShareScope.filtered:
        return _tabRows ?? const [];
      case DiqqahShareScope.allRecords:
        return await widget.db.vouchersListReport();
    }
  }

  /// د6 (س315 — تعميم المشاركة الثنائية للسندات): مشاركة أرشيف
  /// السندات بالصيغ الثلاث ونطاقاتها الثلاثة — الأعمدة وصفوفها
  /// والعدّاد بمصادر موحدة للمطبوع والمصدّر (F-166).
  Future<void> shareList() async {
    final rows = _tabRows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    await shareVoucherArchive<VoucherListRow>(
      context: context,
      db: widget.db,
      logTitle: _scopeLogTitle,
      countLabel: S.vouchersCount,
      columns: _vouchersLogColumns,
      rowGrid: _vouchersLogRows,
      // ن-45: الطرف (3) والصندوق (4) أعمدة أسماء حرة.
      textColumns: const [false, false, false, true, true, false, false],
      scopeRows: _shareScopeRows,
      logContext: 'vouchers.archive_share',
    );
  }

  /// د6 (س315): أعمدة سجل السندات — صورة عرض القائمة ذاتها
  /// (عرف F-166: العنوان ففراغ فترويسة فصفوف فتذييل زوجاً).
  static List<String> get _vouchersLogColumns => [
    S.vouchersTypeLabel,
    S.numberLabel,
    S.dateLabel,
    S.vouchersPartyLabel,
    S.vouchersCashboxLabel,
    S.vouchersStatusLabel,
    S.amountLabel,
  ];

  static List<List<String>> _vouchersLogRows(List<VoucherListRow> rows) => [
        for (final row in rows)
          [
            voucherKindLabel(row.kind),
            row.number.isEmpty ? '—' : row.number,
            displayDate(row.voucherDate),
            voucherRowCounterpartLabel(row),
            row.boxName,
            voucherRowStateLabel(row),
            '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}',
          ],
      ];

  /// إعادة التحميل من الأم (بعد العودة من نموذج إنشاء)
  void reload() => _reload();

  /// س104: قراءة الجلسة مرة — من يملك الاعتماد يرى أدواته.
  Future<void> _loadSession() async {
    final s = await loadSession(widget.db);
    if (!mounted) return;
    setState(() => _session = s);
  }

  /// س104: نافذة تأكيد الاعتماد — الاعتماد تسليمٌ يدخل الصندوق ويُرقِّم
  /// فالقرار بضغطة واعية لا بصمت زر (عرف الفواتير س101).
  Future<bool> _confirmApprove(VoucherListRow row) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.vouchersApproveTitle),
        content: Text(
          S.vouchersApproveBody(
              voucherRowDisplayLabel(row),
              formatMinorAmount(row.amountDocMinor),
              row.currencyCode,
              row.boxName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.vouchersLeavePending),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.vouchersApproveAndHand),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  /// س104: الاعتماد من القائمة — المحرك ذاته (approveHeldVoucher) فلا
  /// مسار موازٍ، والخطأ بلسان مدققه والنجاح تحديثاً للقائمة والعهدة.
  /// س386 (VC-1): صار بهوية المعتمِب — حدث الاعتماد بصاحبه وحركة
  /// الصندوق بيده (كأخيه الرفض) فلا اعتماد بلا صاحب.
  Future<void> _approve(VoucherListRow row) async {
    if (!await _confirmApprove(row)) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final session = _session;
      await widget.db.approveHeldVoucher(
        row.id,
        userId: session?.user.id ?? 0,
        userName: session?.user.name ?? S.vouchersUnknownParty,
        roleName: session?.role.name ?? '—',
      );
      final posted = await widget.db.voucherById(row.id);
      messenger.showSnackBar(SnackBar(
        content: Text(posted == null || posted.number.isEmpty
            ? S.vouchersApprovedDone
            : S.vouchersApprovedNumber(posted.number)),
      ));
      _reload();
    } on VoucherValidationException catch (e) {
      await dqLog(widget.db, e, context: 'voucher.approve');
      // الرمز DQ-1002 للسجل والمرجع لا نص المستخدم (س204 — م03).
      // ن-78 (م10): مبالغ سقف العهدة بلسان عملة الأساس.
      final base = await _baseMessageCurrencyOf(widget.db);
      messenger.showSnackBar(SnackBar(
        content: Text(
          [
            for (final err in e.errors)
              describeVoucherValidationError(err, base: base)
          ].join('\n'),
        ),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher.approve');
      messenger.showSnackBar(SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  /// س104: نافذة الرفض مع سبب اختياري — الرفض عكسٌ محاسبي حرف لقيد
  /// الطريق فيعود ما حُقّق للذمة، والسبب يوثق بالحدث بلسان الرافع.
  /// والسبب يعود قيمةَ pop لا بقراءة لاحقة — فمتحكم الحقل من نافذة
  /// الحوار ولا يُلمس بعد إغلاقها (درس الاستثناء الموثق بالجولة).
  Future<void> _reject(VoucherListRow row) async {
    final reasonController = TextEditingController();
    final result = await showDialog<(bool, String)>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.vouchersRejectTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.vouchersRejectBody(voucherRowDisplayLabel(row),
                  formatMinorAmount(row.amountDocMinor), row.currencyCode),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(labelText: S.syncRevokeReason),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop((false, '')),
            child: Text(S.vouchersLeavePending),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop((true, reasonController.text.trim())),
            child: Text(S.vouchersRejectAndReverse),
          ),
        ],
      ),
    );
    if (result == null || !result.$1) return;
    final reason = result.$2;
    final session = _session;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.db.rejectHeldVoucher(
        row.id,
        userId: session?.user.id ?? 0,
        userName: session?.user.name ?? S.vouchersUnknownParty,
        roleName: session?.role.name ?? '—',
        reason: reason.isEmpty ? null : reason,
      );
      messenger.showSnackBar(SnackBar(content: Text(S.vouchersRejectedDone)));
      _reload();
    } on VoucherValidationException catch (e) {
      await dqLog(widget.db, e, context: 'voucher.reject');
      // الرمز DQ-1002 للسجل والمرجع لا نص المستخدم (س204 — م03).
      // ن-78 (م10): مبالغ سقف العهدة بلسان عملة الأساس.
      final base = await _baseMessageCurrencyOf(widget.db);
      messenger.showSnackBar(SnackBar(
        content: Text(
          [
            for (final err in e.errors)
              describeVoucherValidationError(err, base: base)
          ].join('\n'),
        ),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher.reject');
      messenger.showSnackBar(SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        // س318 (د8 — D-321): المدى وفلتر الحالة والقصر «تحصيلاتي»
        // انتقلوا كلهم إلى ورقة القُمع بالشريط العلوي (عقد D-273:
        // الجسم للقائمة وحده لا سطر قبله) — فبقي الجسم بطاقة العهدة
        // والقائمة حصرهما.
        // س104: بطاقة العهدة للمعتمد حصراً — من بيده الاعتماد يعلم من
        // يحمل نقد المنشأة الآن، والقراءة خالصة تتجدد مع القائمة.
        // س105: مع السقف إن وُجد — الأعمار من طوابع التقديم والمتباح
        // تحت السقف (نمط القلب: التخزين يقرأ واللسان هنا) — وس400
        // (ب-1): العهدة تحصيلات معلقة (قبض) فمكانها الأرشيف وباب
        // المقبوضات دون أبواب الدفع والصرف.
        if (_canApprove &&
            (widget.scope == VouchersScope.archive ||
                widget.scope == VouchersScope.receipts))
          FutureBuilder<
              (List<HeldCollectionCustodyRow>, int, List<HeldCustodyEntry>)>(
            key: ValueKey(_custodyTick),
            future: () async {
              final custody = await widget.db.heldReceiptCustody();
              final cap = await widget.db.heldReceiptCustodyCap();
              // س162: مدخلات العهدة للشرائح — قراءة خالصة موازية للصف المجمّع.
              final entries = await widget.db.heldReceiptCustodyEntries();
              return (custody, cap, entries);
            }(),
            builder: (context, snap) {
              final custody =
                  snap.data?.$1 ?? const <HeldCollectionCustodyRow>[];
              final cap = snap.data?.$2 ?? 0;
              final entries = snap.data?.$3 ?? const <HeldCustodyEntry>[];
              return Card(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.vouchersInTransitTitle,
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      if (custody.isEmpty)
                        Text(S.vouchersNoPending,
                            style: Theme.of(context).textTheme.bodySmall)
                      else
                        for (final c in custody) ...[
                          Text(_custodyLine(c, cap),
                              style: Theme.of(context).textTheme.bodySmall),
                          // س162: شرائح الأعمار بنص س105 «توزيع الأعمار
                          // بشرائح (0-7/8-15/…)» — والتوزيع نقي بالتطبيق
                          // والمجموعة بلا طابع («غير معروف») لا شرائح لها.
                          if (_custodySlicesLine(c.userId, entries) != null)
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: 12, bottom: 2),
                              child: Text(
                                  _custodySlicesLine(c.userId, entries)!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontStyle: FontStyle.italic)),
                            ),
                        ],
                    ],
                  ),
                ),
              );
            },
          ),
        Expanded(
          child: FutureBuilder<List<VoucherListRow>>(
            future: _rows,
            builder: (context, snapshot) {
              // س318 (د8 — D-321): العدسة فوق القراءة — الصفوف المبحوثة
              // مصدر العرض ونطاقَي المشاركة (ب) و(أ) فالبحث جارٍ كالفلاتر
              // (لسان التسليم ذاته) — والالتقاط بلا setState عرف س301
              // — والانقلاب يستدعي الأم بإطار تالٍ مرة واحدة (درس س301).
              final searched = _applySearch(snapshot.data ?? const []);
              _tabRows = searched;
              final nowEmpty = !snapshot.hasData || searched.isEmpty;
              if (_rowsEmptyBeforeBuild != nowEmpty) {
                _rowsEmptyBeforeBuild = nowEmpty;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    widget.onRowsChanged?.call(!nowEmpty);
                  }
                });
              }
              return tabList<VoucherListRow>(
                context,
                snapshot,
                _scopeEmptyHint,
                loadTitle: _scopeLoadTitle,
                (row) {
                  // س208: النمط الموحد — بطاقة بقائمة سياق س207 بفعاليات
                  // المضيف القائمة حصراً (المشاركة د6 — د6/س315) ونسخ
                  // المعرّف، وأيقونة الاتجاه قبض/دفع وسطر معلومات مقصوص.
                  final onShare = () => shareVoucherDoc(
                        db: widget.db,
                        context,
                        title: voucherRowDisplayLabel(row),
                        headerPairs: [
                          (S.dateLabel, row.voucherDate),
                          (
                            S.vouchersTypeLabel,
                            voucherKindLabel(row.kind)
                          ),
                          (S.vouchersStatusLabel, voucherRowStateLabel(row)),
                          (S.vouchersPartyLabel, voucherRowCounterpartLabel(row)),
                          (S.vouchersCashboxLabel, row.boxName),
                          if (row.narration != null &&
                              row.narration!.isNotEmpty)
                            (S.vouchersDescriptionLabel, row.narration!),
                        ],
                        amountLabel: '${formatMinorAmount(row.amountDocMinor)} '
                            '${row.currencyCode}',
                      );
                  return Card(
                    key: ValueKey('voucher_row_${row.id}'),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: RecordContextMenu(
                      actions: [
                        RecordContextAction(
                          label: S.vouchersShareVoucher,
                          icon: Icons.ios_share,
                          onSelected: onShare,
                        ),
                        copyIdAction(context, row.id),
                      ],
                      child: ListTile(
                        onTap: () => _openDetail(row),
                        leading: Icon(VoucherKind.fromStorage(row.kind) ==
                                VoucherKind.receipt
                            ? Icons.south_west_outlined
                            : Icons.north_east_outlined),
                        title: Text(voucherRowDisplayLabel(row)),
                        subtitle: Text(
                            '${row.voucherDate}'
                            ' · ${voucherRowCounterpartLabel(row)}'
                            ' · ${row.boxName}'
                            ' · ${voucherRowStateLabel(row)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // س104: زرا الاعتماد والرفض على المعلق للمعتمدين
                            // حصراً — نفس المحرك لا مسار موازٍ، والمعلّق لا
                            // يرى أدوات الاعتماد أصلاً.
                            // س386 (VC-1): مقدّم التحصيل لا يعتمد تحصيله
                            // هو — المحرك يحرسها (ن-28) والواجهة تقارن
                            // وجهياً فتصدق قبل النقر: زر الاعتماد يخلي
                            // مكانه لإفصاح يسمّي الحقيقة (F-016)، والرفض
                            // باقٍ بيده (عكسٌ محاسبي لا اعتماد).
                            if (row.state == 'held' && _canApprove) ...[
                              if (row.submitterUserId != null &&
                                  row.submitterUserId == _session?.user.id)
                                Padding(
                                  padding: const EdgeInsets.only(
                                      left: 4, right: 4),
                                  child: Text(
                                    S.vouchersSelfHeldNote,
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant),
                                  ),
                                )
                              else
                                IconButton(
                                  tooltip: S.vouchersApproveToCashbox,
                                  icon: const Icon(Icons.task_alt_outlined),
                                  onPressed: () => _approve(row),
                                ),
                              IconButton(
                                tooltip: S.vouchersRejectAndReverse,
                                icon: const Icon(Icons.cancel_outlined),
                                onPressed: () => _reject(row),
                              ),
                            ],
                            voucherShareTrailing(
                              amountText:
                                  '${formatMinorAmount(row.amountDocMinor)}'
                                  ' ${row.currencyCode}',
                              onShare: onShare,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                displayLimit: _displayLimit,
                onExpand: () =>
                    setState(() => _displayLimit += kListDisplayPageSize),
                rows: searched,
              );
            },
          ),
        ),
      ],
    );
  }
}
