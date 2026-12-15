import 'package:flutter/material.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'invoices_screen.dart' show InvoiceDetailScreen;
import 'items_screen.dart' show ItemEditScreen;
import 'parties_screen.dart' show PartyEditScreen;
// س330: أجسام الكشوف وشريط الطباعة ببيتها الموحد (statement_views)
// وdrilldown يعيد تصديرها فمستوردوه القائمون لا ينكسرون — مصدر
// واحد للشاشات الكاملة ولوجه «كشف الحساب» أعلى البطاقات.
import 'statement_views.dart';

export 'statement_views.dart';
import 'reports_screen.dart'
    show MovementView, InventoryView, formatMinorAmount;
import 'l10n/app_strings.dart';

// ═══════════════════════════════════════════════════════════════════
// دفعة (13) الروابط التفرعية (س-143..س-147/D-135..D-137)
//
// المبدأ المؤسسي (س-143/D-135) بلفظ المالك «ثالثاً موافق» على «كل اسم
// تقرأه في أي شاشة يصير مدخلاً»: كل اسم صنف أو حساب أو طرف يظهر في أي
// شاشة يصير نقرةً تفتح بطاقته وتفاصيلها — وتلزِم كل شاشة قادمة.
//
// هنا ورقة الصنف من مواضعها الخمسة (س-144/D-136) وورقة الطرف من الذمم
// (س-147) وكشف الحساب وكشف الطرف وحركة المادة وقوائم مستندات الطرف —
// كلها قراءات خالصة من المرحّل حصراً بلا حساب جديد.
// ═══════════════════════════════════════════════════════════════════

/// س-144/D-136: ورقة الصنف — النقر على اسم الصنف في أي موضع من مواضعه
/// الخمسة يفتح ورقة خياراته: بطاقة الصنف (للتعديل) وحركة المادة
/// ومبيعاته ومشترياته ورصيده في المخزون.
Future<void> showItemSheet(
  BuildContext context,
  DiqqahDatabase db,
  int itemId,
  String itemLabel,
) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(S.drillItemOf(itemLabel),
                style: Theme.of(sheetContext).textTheme.titleMedium),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title:       Text(S.drillItemCardEdit),
            onTap: () async {
              Navigator.of(sheetContext).pop();
              final rows = await db.select(db.items).get();
              final item =
                  rows.where((r) => r.id == itemId).firstOrNull;
              if (item == null || !sheetContext.mounted) return;
              await Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ItemEditScreen(db: db, existing: item),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.swap_vert_outlined),
            title:       Text(S.drillItemMovement),
            onTap: () {
              Navigator.of(sheetContext).pop();
              Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => ItemStockMovesScreen(
                      db: db, itemId: itemId, itemLabel: itemLabel),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.trending_up),
            title:       Text(S.drillHisSales),
            onTap: () {
              Navigator.of(sheetContext).pop();
              Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => MovementView(
                    db: db,
                    sales: true,
                    isolatedItemId: itemId,
                    isolatedItemName: itemLabel,
                  ),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.shopping_cart_outlined),
            title:       Text(S.drillHisPurchases),
            onTap: () {
              Navigator.of(sheetContext).pop();
              Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => MovementView(
                    db: db,
                    sales: false,
                    isolatedItemId: itemId,
                    isolatedItemName: itemLabel,
                  ),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title:       Text(S.drillItsStockBalance),
            onTap: () {
              Navigator.of(sheetContext).pop();
              Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => InventoryView(
                    db: db,
                    isolatedItemId: itemId,
                    isolatedItemName: itemLabel,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}

/// س-147/D-135: ورقة الطرف — النقر على الطرف في الذمم يفتح بطاقته
/// للتعديل وقوائم فواتيره وسنداته وكشف حسابه.
Future<void> showPartySheet(
  BuildContext context,
  DiqqahDatabase db,
  int partyId,
  String partyName,
) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(S.drillPartyOf(partyName),
                style: Theme.of(sheetContext).textTheme.titleMedium),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title:       Text(S.drillPartyCardEdit),
            onTap: () async {
              Navigator.of(sheetContext).pop();
              final rows = await db.select(db.parties).get();
              final party =
                  rows.where((r) => r.id == partyId).firstOrNull;
              if (party == null || !sheetContext.mounted) return;
              await Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PartyEditScreen(db: db, existing: party),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title:       Text(S.drillHisInvoices),
            onTap: () {
              Navigator.of(sheetContext).pop();
              Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => PartyInvoicesScreen(
                      db: db, partyId: partyId, partyName: partyName),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.request_quote_outlined),
            title:       Text(S.drillHisVouchers),
            onTap: () {
              Navigator.of(sheetContext).pop();
              Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => PartyVouchersScreen(
                      db: db, partyId: partyId, partyName: partyName),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.receipt),
            title:       Text(S.drillHisStatement),
            onTap: () {
              Navigator.of(sheetContext).pop();
              Navigator.of(sheetContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => PartyStatementScreen(
                      db: db, partyId: partyId, partyName: partyName),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}

// (س330: شريط الطباعة الموحد والدالة الموحدة printDrilldownDoc نقلا
// إلى بيت الأجسام الموحد statement_views.dart — يعاد تصديرهما أعلاه
// فمستوردوه القائمون كما كانوا.)

// ─── كشف الحساب (س-146/D-137) ───

/// شاشة كشف الحساب — «دفتر الأستاذ»: كل قيود الحساب بترتيب الزمن
/// والرصيد التراكمي بعد كل قيد، ومجموعه ورصيده النهائي يطابقان صف
/// الحساب في ميزان المراجعة حصراً (ضابط التوازن — روح F-068).
/// تُفتح بالنقر على الحساب في ميزان المراجعة.
class AccountStatementScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final int accountId;

  const AccountStatementScreen({
    super.key,
    required this.db,
    required this.accountId,
  });

  @override
  State<AccountStatementScreen> createState() =>
      _AccountStatementScreenState();
}

class _AccountStatementScreenState extends State<AccountStatementScreen> {
  /// المستقبل مرة واحدة لعمر الحالة — درس السرد الكسول الموثق.
  late final Future<AccountStatementReport> _data =
      widget.db.accountStatementReport(widget.accountId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:       Text(S.drillStatementTitle)),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<AccountStatementReport>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final report = snapshot.data!;
          final account = report.account;
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text('${account.code} ${account.name}',
                          style:
                              Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        S.drillTotalsLine(formatMinorAmount(report.totalDebitMinor), formatMinorAmount(report.totalCreditMinor)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        S.drillClosingBalanceOf(formatMinorAmount(report.closingBalanceMinor)),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ),
              DrilldownActionsBar(
                onPrint: () => printDrilldownDoc(
                  db: widget.db,
                  context,
                  title: S.drillStatementOf(account.code, account.name),
                  columns:       [
                    S.dateLabel,
                    S.drillEntryLabel,
                    S.vouchersDescriptionLabel,
                    S.drillDebitLabel,
                    S.drillCreditLabel,
                    S.drillBalanceLabel
                  ],
                  rows: [
                    for (final e in report.entries)
                      [
                        e.moveDate,
                        e.moveNumber,
                        e.narration ?? '—',
                        formatMinorAmount(e.debitMinor),
                        formatMinorAmount(e.creditMinor),
                        formatMinorAmount(e.runningBalanceMinor),
                      ],
                  ],
                  footer: [
                    (
                      S.drillTotalDebit,
                      formatMinorAmount(report.totalDebitMinor),
                    ),
                    (
                      S.drillTotalCredit,
                      formatMinorAmount(report.totalCreditMinor),
                    ),
                    (
                      S.drillClosingBalance,
                      formatMinorAmount(report.closingBalanceMinor),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: report.entries.isEmpty
                    ?       Center(child: Text(S.drillNoEntriesAccount))
                    : ListView(
                        children: [
                          for (final e in report.entries)
                            ListTile(
                              dense: true,
                              title: Text(
                                  '${e.moveDate} · ${e.moveNumber}'
                                  '${e.narration == null ? '' : ' · ${e.narration}'}'),
                              subtitle: Text(
                                  S.periodsDebitCreditLine(formatMinorAmount(e.debitMinor), formatMinorAmount(e.creditMinor))),
                              trailing: Text(
                                  S.drillBalanceOf(formatMinorAmount(e.runningBalanceMinor))),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      )),
    );
  }
}

// ─── كشف حساب الطرف (س-147) ───

/// شاشة كشف حساب الطرف — كل قيود أرجل طرفه بترتيب الزمن وصافيه
/// التراكمي، وصافيه النهائي يطابق صف الطرف في تقرير الذمم حصراً.
/// س330: جسمها القائم ببيت الأجسام الموحد (statement_views) فالشاشة
/// غلاف Scaffold حوله — ووجه «كشف الحساب» أعلى بطاقة الطرف يعرضه
/// ذاته فلا نسختين (عرف F-166).
class PartyStatementScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyStatementScreen({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.drillPartyStatementTitle)),
      body: DiqqahAdaptiveCenter(
        child: PartyStatementBody(
          db: db,
          partyId: partyId,
          partyName: partyName,
        ),
      ),
    );
  }
}

// ─── حركة المادة (س-145/D-136) ───

/// شاشة حركة الصنف الواحد — لقطات مخزونه من سجل الحركات بفاتورتها
/// وتاريخها ومستودعها، بترتيب الورود (لقطات لا تعدل — F-140).
/// س330: جسمها القائم ببيت الأجسام الموحد (statement_views) فالشاشة
/// غلاف Scaffold حوله — ووجه «حركة الصنف» أعلى بطاقة الصنف يعرضه
/// ذاته فلا نسختين (عرف F-166).
class ItemStockMovesScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final int itemId;
  final String itemLabel;

  const ItemStockMovesScreen({
    super.key,
    required this.db,
    required this.itemId,
    required this.itemLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.drillItemMovement)),
      body: DiqqahAdaptiveCenter(
        child: ItemStockMovesBody(
          db: db,
          itemId: itemId,
          itemLabel: itemLabel,
        ),
      ),
    );
  }
}

// ─── مستندات الطرف (س-147) ───

/// قائمة فواتير الطرف — قراءة القائمة بفلتر طرفها، والنقر يفتح
/// تفاصيل الفاتورة.
class PartyInvoicesScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyInvoicesScreen({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.drillInvoicesOf(partyName))),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<List<InvoiceListRow>>(
        future: db.invoicesListReport(partyId: partyId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data!;
          if (rows.isEmpty) {
            return       Center(child: Text(S.drillNoInvoicesParty));
          }
          return ListView(
            children: [
              for (final row in rows)
                ListTile(
                  dense: true,
                  title: Text(row.displayLabel),
                  subtitle: Text(
                      '${row.invoiceDate} · ${row.stateLabel}'),
                  trailing: Text(
                      '${formatMinorAmount(row.totalDocMinor)}'
                      ' ${row.currencyCode}'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          InvoiceDetailScreen(db: db, invoiceId: row.id),
                    ),
                  ),
                ),
            ],
          );
        },
      )),
    );
  }
}

/// قائمة سندات الطرف — قراءة القائمة بفلتر طرفها.
class PartyVouchersScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyVouchersScreen({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.drillVouchersOf(partyName))),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<List<VoucherListRow>>(
        future: db.vouchersListReport(partyId: partyId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data!;
          if (rows.isEmpty) {
            return       Center(child: Text(S.drillNoVouchersParty));
          }
          return ListView(
            children: [
              for (final row in rows)
                ListTile(
                  dense: true,
                  title: Text(row.displayLabel),
                  subtitle: Text(
                      '${row.voucherDate} · ${row.stateLabel}'),
                  trailing: Text(
                      '${formatMinorAmount(row.amountDocMinor)}'
                      ' ${row.currencyCode}'),
                ),
            ],
          );
        },
      )),
    );
  }
}
