part of 'reports_screen.dart';

// جزء من مكتبة التقارير (reports_screen.dart — قُسِّم بس429 بالخطوة 8-ب/3 نقلًا حرفياً):
// بيان الضريبة. تاريخ القرارات والتجارب بسجل العمل.

/// س304 (الموجة 6 الدفعة 3/ب — D-314 بكلمة المالك «وحساب الضريبة
/// رئيسي واحد... وتفصيلها بالكشوف»): كشف الضريبة — أسطر الفواتير
/// المرحّلة مجمّعةً (النوع، النسبة) بأساسها الخاضع وضريبته (بالوحدة
/// الصغرى الأساسية) — وبطاقة المركز: صافي ما تجتمع فيه النسب كلها
/// ورصيد الحساب الرئيسي الواحد «الضريبة المستحقة» (215) بالدفتر
/// (كاتباه واحد فالتطابق بنيوي لا حساب جديد) — والمستند بلا خطوة
/// نطاق (تقرير الحالة الراهنة الكاملة لا مدى ولا فلتر — عرف س302:
/// من لا مدى له فلا خطوة نطاق).
class _TaxStatementView extends StatelessWidget {
  final DiqqahDatabase db;

  const _TaxStatementView({required this.db});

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
        future: db.taxStatementReport(),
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
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: db,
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
