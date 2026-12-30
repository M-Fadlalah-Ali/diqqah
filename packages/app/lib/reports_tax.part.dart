part of 'reports_screen.dart';

// جزء من مكتبة التقارير (reports_screen.dart — قُسِّم بس429 بالخطوة 8-ب/3 نقلًا حرفياً):
// بيان الضريبة. تاريخ القرارات والتجارب بسجل العمل.

/// كشف الضريبة: أسطر الفواتير المرحّلة مجمّعةً (النوع، النسبة)
/// بأساسها الخاضع وضريبتها بالوحدة الصغرى الأساسية — وبطاقة المركز:
/// صافي ما تجتمع فيه النسب كلها ورصيد الحساب الرئيسي الواحد
/// «الضريبة المستحقة» (215) بالدفتر (كاتباه واحد فالتطابق بنيوي لا
/// حساب جديد). (س304/D-314/عرف س302.)
///
/// س457 (جهوزية القيمة المضافة): مدى الفترة (من-إلى) اختياري — فارغه
/// الحالة الراهنة الكاملة كما كان (لا مساس بالقائم) — وباختيار مدى
/// يصير الكشف إقرارَ فترته (شهري/ربع سنوي) ورصيد 215 داخلها فيطابقه
/// المركز بنيوياً — بشريط المدى الفوري الموحد (س235) بلا زر عرض.
class _TaxStatementView extends StatefulWidget {
  final DiqqahDatabase db;

  const _TaxStatementView({required this.db});

  @override
  State<_TaxStatementView> createState() => _TaxStatementViewState();
}

class _TaxStatementViewState extends State<_TaxStatementView> {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  Future<TaxStatementReport>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = dqLogged(
          widget.db,
          'report.taxStatement',
          () => widget.db.taxStatementReport(
                fromText: _from.text.trim(),
                toText: _to.text.trim(),
              ));
    });
  }

  /// س304: لسان نوع المستند بلغة العرض — الأربعة الأعضاء.
  String _kindLabel(String storage) => switch (storage) {
        'sale' => S.taxKindSale,
        'purchase' => S.taxKindPurchase,
        'sale_return' => S.taxKindSaleReturn,
        'purchase_return' => S.taxKindPurchaseReturn,
        _ => storage,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.taxStatementTitle)),
      body: FutureBuilder<TaxStatementReport>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          if (report.rows.isEmpty) {
            return _reportEmpty(S.taxStatementEmpty);
          }
          final docColumns = [
            S.taxStatementKindLabel,
            S.taxStatementRateLabel,
            S.taxStatementBaseLabel,
            S.taxStatementTaxLabel,
            S.taxStatementCountLabel,
          ];
          final docRows = [
            for (final row in report.rows)
              [
                _kindLabel(row.kindStorage),
                '${formatPercentRate(row.rate100)}%',
                formatMinorAmount(row.baseMinor),
                formatMinorAmount(row.taxMinor),
                '${row.invoiceCount}',
              ],
          ];
          // المركز الصافي (دائن موجب = مستحقة صافية) — ورصيد الدفتر
          // مطابقه بنيوياً (لا حساب جديد — الكاتب واحد).
          final netPosition = report.rows
                  .where((r) =>
                      r.kindStorage == 'sale' || r.kindStorage == 'purchase_return')
                  .fold<int>(0, (s, r) => s + r.taxMinor) -
              report.rows
                  .where((r) =>
                      r.kindStorage == 'purchase' || r.kindStorage == 'sale_return')
                  .fold<int>(0, (s, r) => s + r.taxMinor);
          final footer = <(String, String)>[
            (S.taxStatementNetLabel, formatMinorAmount(netPosition)),
            (S.taxStatementLedgerLabel,
                formatMinorAmount(report.ledgerBalanceMinor)),
          ];
          return Column(
            children: [
              // س457: شريط المدى الفوري الموحد (س235) — الخمسة
              // وحقلا من/إلى بلا زر عرض (التطبيق الفوري بديبونس قصير)
              // — والفراغ كل (الحالة الراهنة الكاملة كما كان).
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: DiqqahInstantRangeBar(
                    from: _from, to: _to, onReload: _reload),
              ),
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: widget.db,
                  title: S.taxStatementTitle,
                  columns: docColumns,
                  rows: docRows,
                  // ن-91 (م10): عمود العملة المستقل بتصدير CSV.
                  withCurrencyColumn: true,
                  footer: footer,
                ),
              ),
              // بطاقة المركز — الموجب مستحقة صافية والسالب مدخلات
              // متقدمة (رصيد الدائن بجهة طبيته فالسالب مدين).
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: Icon(
                    netPosition >= 0
                        ? Icons.account_balance_outlined
                        : Icons.inventory_2_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(S.taxStatementNetLabel),
                  subtitle: Text(
                      '${S.taxStatementLedgerLabel}: ${formatMinorAmount(report.ledgerBalanceMinor)}'),
                  trailing: Text(
                    formatMinorAmount(netPosition),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              // م07 (س205): صفوف الكشف أعمدةً.
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: docColumns,
                      rows: docRows,
                      numericColumns: const {1, 2, 3, 4},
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
