/// شاشة الذمم — الوحدة المفتوحة الرابعة عشرة (س125 — بأمر المالك
/// الحرفي «بعد الانتهاء نتوجه إلى تفعيل الذمم والدفتر المحاسبي»
/// بعد إغلاق b36 بأمره «قم ببناء b36»).
///
/// الإصدار 1 قراءة خالصة فوق البنية المنجزة م1 بلا ترحيلة ولا مساس
/// بالقلب المحاسبي — عين روح الطلبات (س121: الأساس قائم فالواجهة
/// تستكمل):
/// - تبويب «أرصدة الأطراف»: receivablesPayablesReport (س-73/س-81)
///   بلسان المالك الموثق: المدينة «هم يدينون لنا» أولاً ثم الدائنة
///   «نحن مدينون لهم» — وكل مجموعة بأسمائها — وفلاتر الكل/المدينة/الدائنة
///   بنمط تقرير التقارير اليومية ذاته (المصدر واحد فالعرض واحد).
/// - الضغط على طرف يفتح «كشف حساب الطرف» (partyStatementReport):
///   أسطر القيود المرحّلة المجمدة لا يعاد حسابها (07 §2) بخلاصة
///   مدين/دائن وصافٍ تراكمي بصيغة الذمم (مدين − دائن).
/// - تبويب «أعمار الذمم» (س-151/D-149): agingReport بفوهج aging_prefs
///   القابلة للتهيئة — المفهرس الجاهز حصراً (درس D-149: القيمة تطابق
///   بالهوية) — والمفهرس مشترك ValueNotifier فتتجدد الشاشة لحظياً
///   وتُحفظ بالتفضيل ذاته فالشاشتان (هنا والتقارير) بلسان واحد.
///
/// الحدود الصادقة (الإصدار 1): لا تسويات من هنا — التصحيح سند
/// أو مردود بمساره القائم — ولا إرسال ولا طباعة دفعة هذه، والحدود
/// الائتمانية ببطاقة الطرف الموجودة لا هنا.
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show PartyBalanceDirection, ReceivablesPayablesRow;
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'aging_prefs.dart';
import 'empty_state.dart';
import 'list_display.dart';
import 'vouchers_screen.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'app_theme.dart';
import 'l10n/app_strings.dart';

class ReceivablesScreen extends StatelessWidget {
  final DiqqahDatabase db;

  const ReceivablesScreen({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title:       Text(S.homePayablesNav),
          bottom:       TabBar(
            tabs: [
              Tab(text: S.receivablesTitle),
              Tab(text: S.receivablesAging),
            ],
          ),
        ),
        body: DiqqahAdaptiveCenter(child: TabBarView(
          children: [
            _BalancesTab(db: db),
            _AgingTab(db: db),
          ],
        ),
      )),
    );
  }
}

/// تبويب الأرصدة — المدينة أولاً بلفظ المالك الموثق (س-73/س-81)
/// ثم الدائنة، وكل مجموعة بأسمائها — والفلاتر الثلاثة.
class _BalancesTab extends StatefulWidget {
  final DiqqahDatabase db;

  const _BalancesTab({required this.db});

  @override
  State<_BalancesTab> createState() => _BalancesTabState();
}

class _BalancesTabState extends State<_BalancesTab>
    with AutomaticKeepAliveClientMixin {
  /// المستقبل مرة واحدة لعمر الحالة — درس السرد الكسول الموثق.
  late final Future<List<ReceivablesPayablesRow>> _data =
      widget.db.receivablesPayablesReport();

  /// قيمة الفلتر: null = الكل، true = مدينة (هم يدينون لنا)،
  /// false = دائنة (نحن مدينون لهم) — بنمط تقرير التقارير ذاته.
  bool? _kind;

  /// د6 (س315 — التقسيم المتدرج للشاشات الناقصة): الحد المتدرج بنمط
  /// list_display.dart (س221/س223) — شحنة [kListDisplayPageSize] صفّاً
  /// ثم توسيع بضغطة ويصفر مع كل تبديل فلتر فالفلتر المنعش يبدأ من
  /// أعلى القائمة — والقراءة كاملة والحد بناء واجهة حصراً.
  int _displayLimit = kListDisplayPageSize;

  @override
  bool get wantKeepAlive => true;

  String _directionLabel(PartyBalanceDirection d) => d == PartyBalanceDirection.theyOweUs
      ? S.receivablesDebitNote
      : S.receivablesCreditNote;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<List<ReceivablesPayablesRow>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = snapshot.data!;
        if (all.isEmpty) {
          // د6 (س315 — حالة الفراغ للشاشات الناقصة): القرص الهويّي
          // (س225) بدل النص العائم — واللسان القائم حرفاً.
          return Center(
            child: DiqqahEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              message: S.receivablesAllSettled,
            ),
          );
        }
        // الترتيب الافتراضي بلفظ المالك: المدينة ثم الدائنة — وكل
        // مجموعة بأسمائها (المصدر واحد فالعرض واحد مع تقرير التقارير).
        final sorted = [...all]..sort((a, b) {
            final ka = a.direction == PartyBalanceDirection.theyOweUs ? 0 : 1;
            final kb = b.direction == PartyBalanceDirection.theyOweUs ? 0 : 1;
            if (ka != kb) return ka - kb;
            return a.partyName.compareTo(b.partyName);
          });
        final rows = _kind == null
            ? sorted
            : sorted
                .where((r) =>
                    (r.direction == PartyBalanceDirection.theyOweUs) ==
                    _kind!)
                .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label:       Text(S.allLabel),
                    selected: _kind == null,
                    onSelected: (_) => setState(() {
                      _kind = null;
                      // د6 (س315): فلتر جديد فالحد المتدرج يصفر (عقد س223).
                      _displayLimit = kListDisplayPageSize;
                    }),
                  ),
                  ChoiceChip(
                    label:       Text(S.receivablesDebitBadge),
                    selected: _kind == true,
                    onSelected: (_) => setState(() {
                      _kind = true;
                      // د6 (س315): فلتر جديد فالحد المتدرج يصفر (عقد س223).
                      _displayLimit = kListDisplayPageSize;
                    }),
                  ),
                  ChoiceChip(
                    label:       Text(S.receivablesCreditBadge),
                    selected: _kind == false,
                    onSelected: (_) => setState(() {
                      _kind = false;
                      // د6 (س315): فلتر جديد فالحد المتدرج يصفر (عقد س223).
                      _displayLimit = kListDisplayPageSize;
                    }),
                  ),
                ],
              ),
            ),
            Expanded(
              child: rows.isEmpty
                  ? Center(
                      // د6 (س315 — حالة الفراغ للشاشات الناقصة): القرص
                      // الهويّي (س225) — واللسان القائم حرفاً.
                      child: DiqqahEmptyState(
                        icon: Icons.filter_alt_outlined,
                        message: S.receivablesNoneInFilter,
                      ),
                    )
                  : Builder(builder: (context) {
                      // د6 (س315 — التقسيم المتدرج): شحنة
                      // [kListDisplayPageSize] صفّاً ثم زر التوسيع
                      // بعدّاد الباقي (س221/س223).
                      final shown = listDisplayPage(rows,
                          limit: _displayLimit);
                      final remaining = rows.length - shown.length;
                      return ListView(
                        children: [
                          for (final r in shown)
                            ListTile(
                              leading: Icon(
                                r.direction == PartyBalanceDirection.theyOweUs
                                    ? Icons.call_received
                                    : Icons.call_made,
                                color: r.direction ==
                                        PartyBalanceDirection.theyOweUs
                                    ? diqqahLanesOf(context).positive.fg
                                    : diqqahLanesOf(context).negative.fg,
                              ),
                              title: Text(r.partyName),
                              subtitle: Text(_directionLabel(r.direction)),
                              trailing: Text(
                                formatMinorAmount(r.amountMinor),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PartyStatementPage(
                                    db: widget.db,
                                    partyId: r.partyId,
                                    partyName: r.partyName,
                                  ),
                                ),
                              ),
                            ),
                          if (remaining > 0)
                            listDisplayExpandButton(
                              context: context,
                              remaining: remaining,
                              onExpand: () => setState(() =>
                                  _displayLimit += kListDisplayPageSize),
                            ),
                        ],
                      );
                    }),
            ),
          ],
        );
      },
    );
  }
}

/// كشف حساب الطرف — partyStatementReport: أسطر القيود المرحّلة
/// المجمدة لا يعاد حسابها (07 §2) بخلاصته بصيغة الذمم (مدين − دائن).
class PartyStatementPage extends StatelessWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyStatementPage({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

  String _closingLabel(int net) {
    if (net > 0) return S.receivablesNetTheyOwe(formatMinorAmount(net));
    if (net < 0) {
      return S.receivablesNetWeOwe(formatMinorAmount(-net));
    }
    return S.receivablesNetSettled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.receivablesStatementOf(partyName))),
      floatingActionButton: FloatingActionButton.extended(
        // س203: «+» كشف حساب الطرف — سند جديد بطرف الكشف معبّأً
        // من أول لحظة (عميل يفتح القبض ومورد الصرف) بضغطة أقل،
        // وعرف النوع بالضغط الصريح باقٍ (س-163).
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VoucherEditScreen(
              db: db,
              initialPartyId: partyId,
            ),
          ),
        ),
        icon: const Icon(Icons.add_circle_outline),
        label:       Text(S.receivablesNewVoucher),
      ),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<PartyStatementReport>(
        future: db.partyStatementReport(partyId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final r = snapshot.data!;
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.receivablesDebitCreditLine(formatMinorAmount(r.totalDebitMinor), formatMinorAmount(r.totalCreditMinor))),
                      const SizedBox(height: 4),
                      Text(
                        _closingLabel(r.closingNetDebitMinor),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: r.entries.isEmpty
                    ?       Center(child: Text(S.receivablesNoEntries))
                    : ListView(
                        children: [
                          for (final e in r.entries)
                            ListTile(
                              dense: true,
                              title: Text('${e.moveNumber} — ${e.moveDate}'),
                              subtitle: Text(
                                '${e.accountCode}'
                                '${e.narration == null || e.narration!.isEmpty ? '' : ' • ${e.narration}'}',
                              ),
                              trailing: SizedBox(
                                width: 170,
                                child: Text(
                                  S.receivablesTotalsBlock(formatMinorAmount(e.debitMinor), formatMinorAmount(e.creditMinor), formatMinorAmount(e.runningNetDebitMinor)),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11.5,
                                      height: 1.25),
                                ),
                              ),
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

/// تبويب أعمار الذمم (س-151/D-149) — الفوهج من aging_prefs بالفهرس
/// الجاهز حصراً والمفهرس مشترك فتتجدد الشاشة لحظياً بنمط الخط.
class _AgingTab extends StatelessWidget {
  final DiqqahDatabase db;

  const _AgingTab({required this.db});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: agingPresetIndex,
      builder: (context, index, _) {
        final thresholds = kAgingBucketPresets[index];
        return FutureBuilder<AgingReport>(
          // المفتاح بفوهج التهيئة — تغيّر الفهرس يعيد البناء من جديد.
          key: ValueKey<List<int>>(thresholds),
          future: db.agingReport(thresholds: thresholds),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final r = snapshot.data!;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                            Text(S.receivablesAgingLensPrefix),
                      DropdownButton<int>(
                        value: index,
                        items: [
                          for (var i = 0;
                              i < kAgingBucketPresets.length;
                              i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(agingPresetLabel(
                                  kAgingBucketPresets[i])),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) saveAgingPreset(v);
                        },
                      ),
                      const Spacer(),
                      Text(
                        S.receivablesTotalOf(formatMinorAmount(r.totalMinor)),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: r.parties.isEmpty
                      ?       Center(
                          child: Text(S.receivablesNoAging))
                      : ListView(
                          children: [
                            // ترويسة الفوهج — بطول الفوهج + 2 دائماً
                            // (الفوهج + تجاوز آخر فوهة + الإجمالي).
                            ListTile(
                              dense: true,
                              title:       Text(S.partyLabel,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                r.bucketLabels.join(' · '),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                            const Divider(height: 1),
                            for (final p in r.parties)
                              ListTile(
                                dense: true,
                                title: Text(p.partyName),
                                subtitle: Text(
                                  p.theyOweUs ? S.receivablesDebitBadge : S.receivablesCreditBadge,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                trailing: Text(
                                  formatMinorAmount(p.bucketMinor.fold(
                                      0, (a, b) => a + b)),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            const Divider(height: 1),
                            ListTile(
                              dense: true,
                              title:       Text(S.receivablesLensTotal,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(r.bucketLabels.join(' · ')),
                              trailing: Text(
                                formatMinorAmount(r.totalMinor),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
