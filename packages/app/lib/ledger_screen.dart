/// شاشة الدفتر المحاسبي — الوحدة المفتوحة الخامسة عشرة (س125 — بأمر
/// المالك الحرفي «بعد الانتهاء نتوجه إلى تفعيل الذمم والدفتر المحاسبي»
/// بعد إغلاق b36 بأمره «قم ببناء b36»).
///
/// الإصدار 1 «الأساس» قراءة خالصة فوق البنية المنجزة م1 بلا ترحيلة
/// ولا مساس بالقلب المحاسبي — عين روح الطلبات (س121):
/// - «دليل الحسابات» (allLedgerAccounts): الشجرة بكودها واسمها ونوعها
///   ولسانها العربي من المجال (AccountType.label) وعلم الورقة —
///   والمعطّل باهت بعِلمه (لا حذف ولا تعطيل من هنا — الدليل يولد
///   زرعاً من م1 والصناديق تنشئ حساباتها الآلية D-086 فلا إنشاءً
///   يدوياً بدفعة الأساس).
/// - الضغط على حساب يفتح «كشف الحساب» (accountStatementReport):
///   أسطر القيود المرحّلة المجمدة لا يعاد حسابها (07 §2) بمجاميع
///   مدين/دائن ورصيد ختامي على جانبه الطبيعي (نمط الميزان الموثق:
///   موجب على الطبيعي وسالب على المعاكس — لا يُقلب خفية) وبالصافي
///   التراكمي بعد كل قيد.
///
/// الحدود الصادقة (الإصدار 1 الأساس): لا قيداً يدوياً ولا إنشاء حساب
/// من هنا — القيد بالسندات والفواتير والإذنان والجرد والإقفال
/// بمساراتها المحروسة حصراً (السابع والثامن وما تفرع عنها) — ولا
/// ميزان مراجعة ولا قوائم من هنا فهي منجزة بالتقارير اليومية
/// والفرق عرضاً لا مصدراً.
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show AccountInfo, NormalSide;
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'dq_log.dart';
// س330 (مسار التجربة الموحد — الدفعة الرابعة): دليل الحسابات أول
// جدولَي الجداول الصغيرة التحاقاً بشل العمودين — نقر الحساب الورقي
// يفتح كشفه باللوحة (الكشف القائم بعينه بلا اختراع) والمجمّع بلا
// ورقة لا يفتح شيئاً — وعند الحد وأدنه الدفع بشاشة كاملة كما كان.
import 'desktop_shell.dart';
// س223: الحد المتدرج الموحد لقوائم المستندات (المتبقي من د5).
import 'list_display.dart';
import 'empty_state.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'l10n/app_strings.dart';

class LedgerScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const LedgerScreen({super.key, required this.db});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  // س330 (لوحة الشل): الحساب الورقي المختار — كشفه هو لوحة الشل فوق
  // الحد (الدليل للقراءة فالكشف وجه سجله الوحيد — لا بطاقة تعديل
  // له أصلاً بحكم الإصدار الأساس).
  AccountInfo? _panelAccount;

  /// المستقبل مرة واحدة لعمر الحالة — درس السرد الكسول الموثق
  /// (درس CI س23: مستقبل بbuild يعيد القراءة عند كل تركيب لوحة).
  late final Future<List<AccountInfo>> _accounts =
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
      dqLogged(
          widget.db, 'ledger.accounts', () => widget.db.allLedgerAccounts());

  /// س330: فوق الحد نقر الورقي يركّب كشفه باللوحة — وعنده وأدنه
  /// الدفع بشاشة كاملة كما كان حرفاً فلا موضع مختبر قائم يتحرك.
  void _openAccount(AccountInfo account) {
    if (diqqahDesktopShellActive(context)) {
      if (_panelAccount?.id == account.id) return;
      setState(() => _panelAccount = account);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountStatementPage(
          db: widget.db,
          account: account,
        ),
      ),
    );
  }

  /// س330: جسم لوحة الشل — بديل الفراغ بلسانه قبل أول اختيار، فكشف
  /// المختار الورقي القائم (تضمين لا اختراع — شريطه بلا رجوع).
  Widget _desktopPanelBody() {
    final account = _panelAccount;
    if (account != null) {
      return AccountStatementPage(
        db: widget.db,
        account: account,
        embedded: true,
      );
    }
    return DiqqahEmptyState(
      icon: Icons.menu_book_outlined,
      message: S.desktopShellPickAccount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktopShell = diqqahDesktopShellActive(context);
    return Scaffold(
      appBar: AppBar(title: Text(S.ledgerTitle)),
      // س330: فوق حد م06 القائمة عموداً أول وكشف المختار لوحة ثانية
      // («الشل يهجر الشاشة الشاشة» docs/20 §1.5) — وعنده وأدنه
      // التوسيط القائم حرفاً فلا موضع مختبر يتحرك.
      body: desktopShell
          ? DiqqahDesktopShell(
              master: _chartBody(),
              detail: _desktopPanelBody(),
            )
          : DiqqahAdaptiveCenter(child: _chartBody()),
    );
  }

  Widget _chartBody() {
    return FutureBuilder<List<AccountInfo>>(
        future: _accounts,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child:
                    Text(dqLoadErrorText(snapshot.error!, S.ledgerTitle)));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final accounts = snapshot.data!;
          if (accounts.isEmpty) {
            // س225 (خ6): حالة الفراغ الحية — ولسان الشاشة القائم حرفاً.
            return Center(
              child: DiqqahEmptyState(
                icon: Icons.menu_book_outlined,
                message: S.ledgerNoAccounts,
              ),
            );
          }
          final leafCount = accounts.where((a) => a.isLeaf).length;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  S.ledgerChartSummary(accounts.length, leafCount),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final a in accounts)
                      ListTile(
                        dense: !a.isLeaf,
                        leading: Icon(
                          a.isLeaf
                              ? Icons.receipt_long_outlined
                              : Icons.folder_outlined,
                          color: a.isActive
                              ? null
                              : Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                        ),
                        title: Text(
                          '${a.code} — ${a.name}',
                          style: TextStyle(
                            color: a.isActive
                                ? null
                                : Theme.of(context).disabledColor,
                          ),
                        ),
                        subtitle: Text(
                          '${a.type.label}'
                          '${a.isLeaf ? '' : S.ledgerGroupSuffix}'
                          '${a.isActive ? '' : S.ledgerDisabledSuffix}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        // س330: مفتاح الصف الموحد بنمط السجلات المهاجرة
                      // (ledger_row_ — عرف س326..س329) والنقر بلوحة
                      // الشل فوق الحد وشاشة كاملة عنده وأدنه.
                      key: ValueKey('ledger_row_${a.id}'),
                      onTap: a.isLeaf ? () => _openAccount(a) : null,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      );
  }
}

/// كشف الحساب — accountStatementReport: أسطر القيود المرحّلة المجمدة
/// لا يعاد حسابها (07 §2) بالرصيد الختامي على جانبه الطبيعي.
/// س223 (المتبقي من د5): الصفحة Stateful بحجّة حد العرض المتدرج —
/// أسطر القيود تنمو بعمر الحساب فالحد بناء واجهة حصراً.
class AccountStatementPage extends StatefulWidget {
  final DiqqahDatabase db;
  final AccountInfo account;

  /// س330 (مسار التجربة الموحد — لوحة الشل): كشف الحساب مضمّن بلوحة
  /// العمودين فوق الحد — لا رجوع بشريطه (الشل يملك التنقل) — وعند
  /// القيمة الكاذبة (الشاشة الكاملة) البنية القائمة كما هي حرفاً.
  final bool embedded;

  const AccountStatementPage({
    super.key,
    required this.db,
    required this.account,
    this.embedded = false,
  });

  @override
  State<AccountStatementPage> createState() =>
      _AccountStatementPageState();
}

class _AccountStatementPageState extends State<AccountStatementPage> {
  DiqqahDatabase get db => widget.db;
  AccountInfo get account => widget.account;

  /// س223 — الحد المتدرج لأسطر كشف الحساب (المتبقي من د5 بنمط
  /// list_display.dart): القراءة كاملة (accountStatementReport) لا
  /// مساس بها والحد بناء واجهة حصراً وزر التوسيع بعدّاد الباقي فالوجود
  /// كله متاح بالتوسع المتكرر.
  int _displayLimit = kListDisplayPageSize;

  /// جانب الرصيد بلفظ الموثق: موجبٌ على جانب الحساب الطبيعي وسالبٌ
  /// على المعاكس — لا يُقلب خفية (نمط الميزان الموثق بحقل
  /// runningBalanceMinor).
  String _closingLabel(int closing) {
    if (closing == 0) return S.ledgerClosingZero;
    final normalIsDebit = account.normalSide == NormalSide.debit;
    final positiveOnNormal = closing > 0;
    final isDebit = positiveOnNormal ? normalIsDebit : !normalIsDebit;
    final magnitude = formatMinorAmount(closing.abs());
    return S.ledgerClosingOf(magnitude, isDebit ? S.drillDebitLabel : S.drillCreditLabel);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // س330: المضمّنة بلا رجوع (الشل يملك التنقل — س326) والكاملة
        // برجوعها القائم حرفاً.
        automaticallyImplyLeading: !widget.embedded,
        title: Text(S.ledgerStatementOf(account.code))),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<AccountStatementReport>(
        // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
        future: dqLogged(
            db, 'ledger.statement', () => db.accountStatementReport(account.id)),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child: Text(dqLoadErrorText(
                    snapshot.error!, S.ledgerStatementOf(account.code))));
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
                      Text('${account.code} — ${account.name}'
                          ' (${account.type.label})'),
                      const SizedBox(height: 4),
                      Text(S.ledgerDebitCreditLine(formatMinorAmount(r.totalDebitMinor), formatMinorAmount(r.totalCreditMinor))),
                      const SizedBox(height: 4),
                      Text(
                        _closingLabel(r.closingBalanceMinor),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: r.entries.isEmpty
                    ? Center(
                        // س225 (خ6): حالة الفراغ الحية — ولسان الشاشة
                        // القائم حرفاً.
                        child: DiqqahEmptyState(
                          icon: Icons.receipt_long_outlined,
                          message: S.ledgerNoEntries,
                        ),
                      )
                    : ListView(
                        children: [
                          // س223 (المتبقي من د5): الشحنة من الأسطر كاملةً
                          // والحد بناء واجهة حصراً بعقد س221.
                          for (final e in listDisplayPage(
                              r.entries, limit: _displayLimit))
                            ListTile(
                              dense: true,
                              title: Text('${e.moveNumber} — ${e.moveDate}'),
                              subtitle: Text(
                                e.narration == null || e.narration!.isEmpty
                                    ? '—'
                                    : e.narration!,
                              ),
                              trailing: SizedBox(
                                width: 170,
                                child: Text(
                                  S.ledgerTotalsBlock(formatMinorAmount(e.debitMinor), formatMinorAmount(e.creditMinor), formatMinorAmount(e.runningBalanceMinor)),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11.5,
                                      height: 1.25),
                                ),
                              ),
                            ),
                          if (r.entries.length > _displayLimit)
                            listDisplayExpandButton(
                              context: context,
                              remaining:
                                  r.entries.length - _displayLimit,
                              onExpand: () => setState(() =>
                                  _displayLimit += kListDisplayPageSize),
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
