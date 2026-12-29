part of 'reports_screen.dart';

// جزء من مكتبة التقارير (reports_screen.dart — قُسِّم بس429 بالخطوة 8-ب/3 نقلًا حرفياً):
// ميزان المراجعة وكشف الصناديق. تاريخ القرارات والتجارب بسجل العمل.

/// ميزان المراجعة: المجمعان يُعرضان كما هما فلا يُطمَر خلل ولو كان
/// مستحيلاً، والرصيد باتجاهه الطبيعي والعكسي يظهر كما هو — والنقر
/// على الحساب يفتح كشف حسابه: «دفتر الأستاذ» بقيوده بترتيب الزمن
/// ورصيده التراكمي ومجموعه يطابق صف الميزان حصراً.
/// (س-71/س-80/D-137/س-143.)
class _TrialBalanceView extends StatelessWidget {
  final DiqqahDatabase db;

  const _TrialBalanceView({required this.db});

  /// س444 (الجواب 8 — البداية المقبولة للعرض الاسترشادي): هل في
  /// الدفتر مراكز عملة أجنبية (صناديق أو ذمم مفتوحة)؟ — بها يُبنَّه
  /// أن أرصمة الميزان بعملاتها بلقطة أسعارها المسجلة — قيم استرشادية
  /// حتى إعادة التقييم عند الإقفال (س441) — لا تخطياً صامتاً.
  Future<bool> _hasFxPositions() async {
    final reports = await db.fxRevaluationPreview();
    return reports
        .any((r) => r.boxLines.isNotEmpty || r.partyLines.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.trialBalanceTitle)),
      body: FutureBuilder<TrialBalanceReport>(
        future: db.trialBalanceReport(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          // أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة
          // 20): تجميع واحد فلا انحراف بين ما يُرى وما يُطبع وما يُصدَّر.
          final  docColumns = [S.accountLabel, S.debitLabel, S.creditLabel, S.balanceLabel];
          final docRows = [
            for (final row in report.rows)
              [
                // R-3 (م10): صف «حسابات مجهولة» بلسانه المسمّى بعدده —
                // لا تخطياً صامتاً — والميزان يصدّق بمجاميعه كاملة.
                row.isUnknownAccounts
                    ? S.trialBalanceUnknownAccounts(
                        row.unknownAccountsCount)
                    : '${row.account!.code} ${row.account!.name}',
                formatMinorAmount(row.debitSumMinor),
                formatMinorAmount(row.creditSumMinor),
                formatMinorAmount(row.balanceMinor),
              ],
          ];
          final docFooter = <(String, String)>[
            (S.totalDebit, formatMinorAmount(report.totalDebitMinor)),
            (S.totalCredit, formatMinorAmount(report.totalCreditMinor)),
            (
              S.statusLabel,
              report.isBalanced
                  ? S.trialBalanced
                  : S.trialNotBalanced,
            ),
          ];
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        S.totalsDebitCredit(formatMinorAmount(report.totalDebitMinor), formatMinorAmount(report.totalCreditMinor)),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.isBalanced
                            ? S.trialBalancedFull
                            : S.trialNotBalanced,
                        style: TextStyle(
                          color: report.isBalanced
                              ? diqqahLanesOf(context).positive.fg
                              : Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      // س444: التنويه الاسترشادي — يظهر بوجود مراكز عملة
                      // أجنبية لا دائماً (صدق لا ضجيجاً).
                      FutureBuilder<bool>(
                        future: _hasFxPositions(),
                        builder: (context, fxSnapshot) {
                          if (fxSnapshot.data != true) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              S.trialBalanceFxIndicative,
                              style:
                                  Theme.of(context).textTheme.bodySmall,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    _ReportShareButton(
                      onShare: () => _shareReportDoc(
                        context,
                        db: db,
                        title: S.trialBalanceTitle,
                        columns: docColumns,
                        rows: docRows,
                        // ن-45 (س322): الحساب (0) نص حر.
                        textColumns: const [true, false, false, false],
                        footer: docFooter,
                        // ن-91 (م10): عمود العملة المستقل بتصدير CSV.
                        withCurrencyColumn: true,
                      ),
                    ),
                    // صفوف الميزان أعمدةً بترويسة منسجمة — وخلاياها سلاسل صفوف
                    // المستند ذاتها (عرف F-166) ونقر الصف بعرفه القائم.
                    // (م07/س205/س-146.)
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          DiqqahReportTable(
                            columns: docColumns,
                            rows: docRows,
                            numericColumns: const {1, 2, 3},
                            onRowTap: (index) {
                              final row = report.rows[index];
                              // R-3 (م10): المجهولة بلا كشف حساب — إفصاح
                              // لا سكوتاً ولا طريق مسدوداً.
                              if (row.isUnknownAccounts) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text(S.trialBalanceUnknownNoStatement),
                                  ),
                                );
                                return;
                              }
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AccountStatementScreen(
                                      db: db, accountId: row.account!.id),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// تقرير الصناديق: الصندوق المعطل بشارة «معطل» ولا يُخفى — الصدق
/// أولاً. (س-72/س-81.)
class _CashBoxesView extends StatelessWidget {
  final DiqqahDatabase db;

  const _CashBoxesView({required this.db});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.boxesReportTitle)),
      body: FutureBuilder<List<CashBoxReportRow>>(
        future: db.cashBoxesReport(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final rows = snapshot.data!;
          if (rows.isEmpty) {
            return _reportEmpty(S.noBoxesYet);
          }
          // أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة 20).
          final  docColumns = [
            S.boxLabel, S.accountLabel, S.currencyLabel, S.statusLabel, S.balanceLabel
          ];
          final docRows = [
            for (final box in rows)
              [
                box.name,
                box.accountCode,
                box.currencyCode,
                box.isActive ? S.activeLabel : S.inactiveLabel,
                formatMinorAmount(box.balanceBaseMinor),
              ],
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: db,
                  title: S.boxesReportTitle,
                  columns: docColumns,
                  rows: docRows,
                  // ن-45 (س322): اسم الصندوق (0) نص حر.
                  textColumns: const [true, false, false, false, false],
                  // ن-91 (م10): عمود العملة المستقل بتصدير CSV.
                  withCurrencyColumn: true,
                ),
              ),
              // م07 (س205): صفوف الصناديق أعمدةً — وخلاياها سلاسل
              // صفوف المستند ذاتها (عرف F-166) فالحالة ظاهرة بعمودها.
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: docColumns,
                      rows: docRows,
                      numericColumns: const {4},
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
