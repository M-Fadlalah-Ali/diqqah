import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'app_theme.dart' show diqqahLanesOf;
import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'money_field.dart' show AmountField;
import 'reports_screen.dart' show formatMinorAmount;

/// شاشة سجل الشيكات (س458 — سدّ فجوة D-219 المسمّاة): الشيكات
/// الواردة والصادرة بتاريخي التحرير والاستحقاق وحسمها (تحصيل/سداد
/// أو إرجاع) — **سجل متابعة لا دفتر**: بلا قيود ولا حسابات جديدة
/// (D-219: «لا حساب جديد بدليل الحسابات إلا بقرار لاحق» — فالترحيل
/// المحاسبي بسند القبض/الصرف القائم على الحساب الجاري).
class ChequesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const ChequesScreen({super.key, required this.db});

  @override
  State<ChequesScreen> createState() => _ChequesScreenState();
}

class _ChequesScreenState extends State<ChequesScreen> {
  late Future<List<ChequeRow>> _future;
  List<CashBoxReportRow> _bankBoxes = const [];

  /// متحكمات حوار الإضافة حقولَ حالة تُفرَّغ عند فتحه — وتتخلص منها
  /// الشاشة مع تفكيكها (عُدة المشروع — درس جولة س453 الثانية).
  final TextEditingController _ckNumber = TextEditingController();
  final TextEditingController _ckParty = TextEditingController();
  final TextEditingController _ckAmount = TextEditingController();
  final TextEditingController _ckIssue = TextEditingController();
  final TextEditingController _ckDue = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = _read();
    _loadBankBoxes();
  }

  @override
  void dispose() {
    _ckNumber.dispose();
    _ckParty.dispose();
    _ckAmount.dispose();
    _ckIssue.dispose();
    _ckDue.dispose();
    super.dispose();
  }

  Future<List<ChequeRow>> _read() => widget.db.chequesOf();

  void _reload() => setState(() {
        _future = _read();
      });

  Future<void> _loadBankBoxes() async {
    final rows = await widget.db.cashBoxesReport();
    if (!mounted) return;
    setState(() {
      // الشيك أداة بنك — صندوقه الجاري البنكي حصراً (س236: النوع).
      _bankBoxes = [
        for (final r in rows)
          if (r.kind == 'bank') r,
      ];
    });
  }

  /// لسان اتجاه الشيك — الوارد نتحصله والصادر نسدده.
  String _directionLabel(String direction) => direction == kChequeIssued
      ? S.chequeDirIssued
      : S.chequeDirReceived;

  /// لسان حالة الشيك — الحسم باتجاه اتجاهه (وارد يحصّل وصادر يسدد).
  String _statusLabel(ChequeRow c) {
    if (c.status == kChequeStatusPending) return S.chequeStatusPending;
    if (c.status == kChequeStatusReturned) return S.chequeStatusReturned;
    return c.direction == kChequeIssued
        ? S.chequeStatusSettledIssued
        : S.chequeStatusSettledReceived;
  }

  /// لسان خطأ المدقق النوعي (الواجهة وحدها تصيغ — عرف المشروع).
  String? _validate({
    required String number,
    required String partyNumber,
    required String direction,
    required String issueDateText,
    required String dueDateText,
    required int amountMinor,
  }) {
    final errors = validateChequeDraft(
      number: number,
      partyNumber: partyNumber,
      direction: direction,
      issueDateText: issueDateText,
      dueDateText: dueDateText,
      amountMinor: amountMinor,
    );
    if (errors.isEmpty) return null;
    final e = errors.first;
    if (e is ChequeNumberInvalid) return S.chequesErrorNumber;
    if (e is ChequePartyInvalid) return S.chequesErrorParty;
    if (e is ChequeDirectionInvalid) return S.chequesErrorDirection;
    if (e is ChequeDatesInvalid) return S.chequesErrorDates;
    if (e is ChequeAmountInvalid) return S.chequesErrorAmount;
    return S.chequesErrorNumber;
  }

  /// حوار الإضافة — حقله ومدققه النقي (F-010) والتأكيد الصادق قبل أي
  /// كتابة (عرف CR-4 بلا حفظ صامت).
  Future<void> _openAdd() async {
    final number = _ckNumber..clear();
    final party = _ckParty..clear();
    final amount = _ckAmount..clear();
    final today = todayIsoDate();
    final issue = _ckIssue..text = today;
    final due = _ckDue..text = today;
    String direction = kChequeReceived;
    int? boxId;
    String? error;
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: Text(S.chequeAddAction),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                        value: kChequeReceived,
                        label: Text(S.chequeDirReceived)),
                    ButtonSegment(
                        value: kChequeIssued,
                        label: Text(S.chequeDirIssued)),
                  ],
                  selected: {direction},
                  onSelectionChanged: (selection) =>
                      setDialog(() => direction = selection.first),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: number,
                  decoration: InputDecoration(
                      labelText: S.chequeNumberLabel,
                      hintText: '458100'),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: party,
                  decoration: InputDecoration(
                      labelText: S.chequePartyNumberLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                // صندوق الحساب الجاري البنكي — الشيك أداة بنك.
                DropdownButtonFormField<int>(
                  initialValue: boxId,
                  decoration: InputDecoration(
                      labelText: S.chequesBoxLabel,
                      helperText: _bankBoxes.isEmpty
                          ? S.chequesNoBankBoxes
                          : null),
                  items: [
                    for (final b in _bankBoxes)
                      DropdownMenuItem<int>(
                        value: b.boxId,
                        child: Text(b.name),
                      ),
                  ],
                  onChanged: (value) => setDialog(() => boxId = value),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: issue,
                  decoration: InputDecoration(
                      labelText: S.chequeIssueDateLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: due,
                  decoration: InputDecoration(
                      labelText: S.chequeDueDateLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                AmountField(
                  controller: amount,
                  minorUnits: 2,
                  decoration: InputDecoration(
                      labelText: S.chequeAmountLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error!,
                        style: TextStyle(
                            color: Theme.of(dialogContext)
                                .colorScheme
                                .error)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(S.storageBackOut),
            ),
            FilledButton(
              onPressed: _bankBoxes.isEmpty
                  ? null
                  : () async {
                      final amountMinor = parseMoneyMinor(
                          amount.text.trim(), 2); // ل.س بخانتين صغريتين
                      final err = _validate(
                        number: number.text.trim(),
                        partyNumber: party.text.trim(),
                        direction: direction,
                        issueDateText: issue.text.trim(),
                        dueDateText: due.text.trim(),
                        amountMinor: amountMinor,
                      );
                      if (err != null || boxId == null) {
                        setDialog(() => error =
                            err ?? S.chequesPickBoxFirst);
                        return;
                      }
                      // التأكيد الصادق (CR-4): يسمي الشيك واتجاهه
                      // ومبلغه واستحقاقه.
                      final confirmed = await showDialog<bool>(
                        context: dialogContext,
                        builder: (confirmContext) => AlertDialog(
                          title: Text(S.chequesConfirmTitle),
                          content: Text(S.chequeConfirmBody(
                              number.text.trim(),
                              _directionLabel(direction),
                              formatMinorAmount(amountMinor),
                              due.text.trim())),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(confirmContext).pop(false),
                              child: Text(S.storageBackOut),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.of(confirmContext).pop(true),
                              child: Text(S.chequeAddAction),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      try {
                        await widget.db.createCheque(ChequeDraft(
                          number: number.text.trim(),
                          partyNumber: party.text.trim(),
                          direction: direction,
                          cashBoxId: boxId!,
                          issueDateText: issue.text.trim(),
                          dueDateText: due.text.trim(),
                          amountMinor: amountMinor,
                        ));
                        Navigator.of(dialogContext).pop(true);
                      } catch (e) {
                        await dqLog(widget.db, e, context: 'cheques.create');
                        setDialog(() => error = '$e${dqTag(e)}');
                      }
                    },
              child: Text(S.chequeAddAction),
            ),
          ],
        ),
      ),
    );
    // المتحكمات حقول حالة — تُفرَّغ عند فتح الحوار التالي وتتخلص منها
    // الشاشة مع تفكيكها (لا تخلص هنا: الحوار ما زال بحركة خروجه).
    if (saved == true) {
      messenger.showSnackBar(SnackBar(
          content: Text(S.chequeSavedDone(number.text.trim()))));
      _reload();
    }
  }

  /// مسّ بطاقة الشيك: تفاصيله — والقيد الانتظار يعرض حسمه (تحصيل
  /// أو سداد اليوم، أو إرجاع مرتجع) بتأكيده الصادق.
  Future<void> _openDetails(ChequeRow c) async {
    final lanes = diqqahLanesOf(context);
    final pending = c.status == kChequeStatusPending;
    final statusLabel = _statusLabel(c);
    final color = c.status == kChequeStatusReturned
        ? lanes.negative.fg
        : c.status == kChequeStatusPending
            ? null
            : lanes.positive.fg;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.chequeDetailTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${S.chequeNumberLabel}: ${c.number}'),
            Text('${S.chequePartyNumberLabel}: ${c.partyName}'),
            Text('${S.chequesBoxLabel}: ${c.boxName}'),
            Text(_directionLabel(c.direction)),
            Text('${S.chequeIssueDateLabel}: ${c.issueDateText}'),
            Text('${S.chequeDueDateLabel}: ${c.dueDateText}'),
            Text('${S.chequeAmountLabel}: '
                '${formatMinorAmount(c.amountMinor)}'),
            Text('${S.chequeStatusWord}: $statusLabel',
                style: TextStyle(color: color)),
            if (c.settledDateText != null)
              Text(S.chequeSettledOn(c.settledDateText!)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(S.storageBackOut),
          ),
          if (pending) ...[
            // حسم اليوم باتجاه الشيك: الوارد يُحصّل والصادر يُسدد.
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _confirmSettle(c, kChequeStatusSettled);
              },
              child: Text(c.direction == kChequeIssued
                  ? S.chequePayTodayAction
                  : S.chequeCollectTodayAction),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _confirmSettle(c, kChequeStatusReturned);
              },
              child: Text(S.chequeReturnAction),
            ),
          ],
        ],
      ),
    );
  }

  /// تأكيد الحسم الصادق (CR-4) — يسمي الشيك وحسمه ثم ينفذه اليوم.
  Future<void> _confirmSettle(ChequeRow c, String status) async {
    final statusLabel = status == kChequeStatusReturned
        ? S.chequeStatusReturned
        : (c.direction == kChequeIssued
            ? S.chequeStatusSettledIssued
            : S.chequeStatusSettledReceived);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmContext) => AlertDialog(
        title: Text(S.chequeSettleConfirmTitle),
        content: Text(
            S.chequeSettleConfirmBody(c.number, statusLabel)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(confirmContext).pop(false),
            child: Text(S.storageBackOut),
          ),
          FilledButton(
            onPressed: () => Navigator.of(confirmContext).pop(true),
            child: Text(S.chequeSettleDoAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.db.settleCheque(
        chequeId: c.id,
        status: status,
        dateText: todayIsoDate(),
      );
      messenger.showSnackBar(SnackBar(
          content: Text(S.chequeSettleDone(c.number, statusLabel))));
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'cheques.settle');
      messenger.showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lanes = diqqahLanesOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(S.chequesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdd,
        icon: const Icon(Icons.receipt_long_outlined),
        label: Text(S.chequeAddAction),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            color: lanes.neutral.bg,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(S.chequesTitle,
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(S.chequesIntro,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ChequeRow>>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }
                final cheques = snapshot.data!;
                if (cheques.isEmpty) {
                  return Center(child: Text(S.chequesEmpty));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                  itemCount: cheques.length,
                  itemBuilder: (context, i) {
                    final c = cheques[i];
                    final settledColor = c.status == kChequeStatusReturned
                        ? lanes.negative.fg
                        : c.status == kChequeStatusPending
                            ? null
                            : lanes.positive.fg;
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          c.direction == kChequeIssued
                              ? Icons.call_made_outlined
                              : Icons.call_received_outlined,
                          color: settledColor,
                        ),
                        title: Text('${c.number} — ${c.partyName}'),
                        subtitle: Text(S.chequesRowLine(
                            c.boxName,
                            formatMinorAmount(c.amountMinor),
                            c.dueDateText,
                            _statusLabel(c))),
                        trailing: c.settledDateText != null
                            ? Text(S.chequeSettledOn(c
                                .settledDateText!))
                            : null,
                        onTap: () => _openDetails(c),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
