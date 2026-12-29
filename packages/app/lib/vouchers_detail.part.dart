part of 'vouchers_screen.dart';

// جزء من مكتبة السندات (vouchers_screen.dart — قُسِّم بس428 بالخطوة 8-ب/2 نقلًا حرفياً):
// شاشات تفاصيل السند والتحويل والتسوية وأسطر معلومات العائلة. تاريخ القرارات والتجارب بسجل العمل.

/// سطر معلومات موحد بشاشات العائلة — تسمية بعرض ثابت وقيمة تتمدد
/// (نمط سطر معلومات التفاصيل القائم بسجلات المستندات).
Widget _voucherFamilyInfoRow(
    BuildContext context, String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child:
              Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

/// سطر المبلغ — رقم جدولي بفواصل الآلاف بجرأة (عرف بطاقات العائلة).
Widget _voucherFamilyAmountRow(String amountText) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        amountText,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );

/// تفاصيل سند القبض/الدفع — أزواج القسيمة ذاتها على الشاشة.
class VoucherDetailScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final VoucherListRow row;

  /// س327: اللوحة المضمّنة بلا رجوع — والشاشة الكاملة برجوعها القائم.
  final bool embedded;

  const VoucherDetailScreen({
    super.key,
    required this.db,
    required this.row,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final amountLabel =
        '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}';
    return Scaffold(
      appBar: diqqahDocTopBar(
        label: voucherRowDisplayLabel(row),
        onShare: () => shareVoucherDoc(
          context,
          db: db,
          title: voucherRowDisplayLabel(row),
          headerPairs: _headerPairs,
          amountLabel: amountLabel,
        ),
        embedded: embedded,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context),
            vertical: 12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, value) in _headerPairs)
                    _voucherFamilyInfoRow(context, label, value),
                  _voucherFamilyAmountRow(amountLabel),
                ],
              ),
            ),
          ),
          // س404 (ب-3): كشف السلسلة للطباعة — سند بوسم سلسلته يفتح كشفها
          // (سلسلة السندات وسم تعقب: كل سند مستقل يُعدَّل ويُلغى وحده
          // ولا تحرير جماعي — والكشف للعرض والطباعة حصراً).
          if (row.chainUuid != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const ValueKey('voucher_chain_statement'),
                onPressed: () => shareVoucherChain(
                  context,
                  db: db,
                  row: row,
                ),
                icon: const Icon(Icons.print_outlined),
                label: Text(S.chainStatementAction),
              ),
            ),
        ],
      ),
    );
  }

  /// أزواج القسيمة القائمة ذاتها — مصدر واحد للورقة والشاشة (F-166:
  /// الثلاث صورٌ واحدة لعرضٍ واحد).
  List<(String, String)> get _headerPairs => [
        (S.dateLabel, row.voucherDate),
        (S.vouchersTypeLabel,
            voucherKindLabel(row.kind)),
        (S.vouchersStatusLabel, voucherRowStateLabel(row)),
        (S.vouchersPartyLabel, voucherRowCounterpartLabel(row)),
        (S.vouchersCashboxLabel, row.boxName),
        if (row.narration != null && row.narration!.isNotEmpty)
          (S.vouchersDescriptionLabel, row.narration!),
      ];
}

/// تفاصيل التحويل بين صندوقين — الطرفان والمبلغ كما بالقسيمة.
class TransferDetailScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final BoxTransferListRow row;
  final bool embedded;

  const TransferDetailScreen({
    super.key,
    required this.db,
    required this.row,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final amountLabel =
        '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}';
    final headerPairs = <(String, String)>[
      (S.dateLabel, row.transferDate),
      (S.vouchersStatusLabel, boxTransferRowStateLabel(row)),
      (S.vouchersFromCashbox, row.fromBoxName),
      (S.vouchersToCashbox, row.toBoxName),
    ];
    return Scaffold(
      appBar: diqqahDocTopBar(
        label: boxTransferRowDisplayLabel(row),
        onShare: () => shareVoucherDoc(
          context,
          db: db,
          title: boxTransferRowDisplayLabel(row),
          headerPairs: headerPairs,
          amountLabel: amountLabel,
        ),
        embedded: embedded,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context),
            vertical: 12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, value) in headerPairs)
                    _voucherFamilyInfoRow(context, label, value),
                  _voucherFamilyAmountRow(amountLabel),
                ],
              ),
            ),
          ),
          // س404 (ب-3): كشف سلسلة التحويلات — تحويل بوسم سلسلته يفتح
          // كشفها للطباعة (بعرف سلسلة السندات — كشف بالعرض والطباعة).
          if (row.chainUuid != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const ValueKey('transfer_chain_statement'),
                onPressed: () => shareTransferChain(
                  context,
                  db: db,
                  row: row,
                ),
                icon: const Icon(Icons.print_outlined),
                label: Text(S.chainStatementAction),
              ),
            ),
        ],
      ),
    );
  }
}

/// تفاصيل تسوية الصندوق — الاتجاه والسبب والمبلغ كما بالقسيمة.
class AdjustmentDetailScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final CashAdjustmentListRow row;
  final bool embedded;

  const AdjustmentDetailScreen({
    super.key,
    required this.db,
    required this.row,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final amountLabel =
        '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}';
    final headerPairs = <(String, String)>[
      (S.dateLabel, row.adjustmentDate),
      (S.vouchersStatusLabel, cashAdjustmentRowStateLabel(row)),
      (S.vouchersCashboxLabel, row.boxName),
      (S.printOrientation, cashAdjustmentRowDirectionLabel(row)),
      (S.vouchersReasonLabel, row.reason),
    ];
    return Scaffold(
      appBar: diqqahDocTopBar(
        label: cashAdjustmentRowDisplayLabel(row),
        onShare: () => shareVoucherDoc(
          context,
          db: db,
          title: cashAdjustmentRowDisplayLabel(row),
          headerPairs: headerPairs,
          amountLabel: amountLabel,
        ),
        embedded: embedded,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context),
            vertical: 12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, value) in headerPairs)
                    _voucherFamilyInfoRow(context, label, value),
                  _voucherFamilyAmountRow(amountLabel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
