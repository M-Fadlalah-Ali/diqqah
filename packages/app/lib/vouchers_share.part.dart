part of 'vouchers_screen.dart';

// جزء من مكتبة السندات (vouchers_screen.dart — قُسِّم بس428 بالخطوة 8-ب/2 نقلًا حرفياً):
// مساعدات مشاركة السندات وأرشيفها وسلاسلها وتحويلاتها وتصديرها. تاريخ القرارات والتجارب بسجل العمل.

/// تصفية صفوف التوزيع الحية (س202 — علّة الدفع الجزئي الموثقة): كانت
/// المسودة تُرسل كل صفوف المطابقة المعروضة بما فيها غير الممسوسة
/// (المطبَّق صفر) فيرفضها حرس المجال برسالته «مطبَّق الفاتورة رقم X
/// يجب أن يكون أكبر من صفر» — فيُعاد النموذج وما أراده المالك دفعَ
/// جزءٍ حصراً (شكواه الموثقة: دفع 325 فأُلزم إعادة الإدخال مرات).
/// فالصفرية تُصفّى هنا ولا يُرسل إلا ما دخل المالك فعلاً، والحرس
/// ن-78 (م10): لسان عملة الأساس لرسائل المدقق بلا صفوف محملة —
/// قراءة لحظية من جدول العملات حيث يطلبها المستدعي.
Future<MessageCurrency?> _baseMessageCurrencyOf(DiqqahDatabase db) async {
  final rows = await db.currenciesOf();
  for (final c in rows) {
    if (c.isBase) {
      return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
    }
  }
  return null;
}

/// المجالي (voucher.dart) باقٍ حارساً لما يعبر إليه — والفائض غير
/// المطابق رصيد مقدَّم على الذمة بعرفه القائم (س-12/س5).
/// ن-78 (م10): الصف الثالث رقم الفاتورة الظاهر — تحمله المطابقة
/// فتذكر رسائل المدقق رقمَ فاتورته لا معرفها الداخلي.
List<VoucherAllocationDraft> liveVoucherAllocations(
        List<(int invoiceId, int appliedDocMinor, String? invoiceNumber)>
            rows) =>
    [
      for (final (invoiceId, applied, invoiceNumber) in rows)
        if (applied > 0)
          VoucherAllocationDraft(
              invoiceId: invoiceId,
              appliedDocMinor: applied,
              invoiceNumber: invoiceNumber),
    ];

/// د6 (س315 — طابور ما بعد الهوية): مشاركة سند أو تحويل أو تسوية
/// بمسار المشاركة الموحد (D-258/D-313) — الصيغ الثلاث دائماً (PDF
/// القسيمة القائمة لا يُحذف وCSV وأكسل بجدول بياناته — F-166: الثلاث
/// صورٌ واحدة لعرضٍ واحد) فالوجهة (تنزيل أو حفظ) — وبلا خطوة نطاق
/// للمستند الواحد (نطاقه ذاته — لا خيارات كاذبة). القسيمة القائمة
/// (D-101 أ-5 طولية) بياناتها المرسلة حصراً لا حساب جديد.
Future<void> shareVoucherDoc(
  BuildContext context, {
  required DiqqahDatabase db,
  required String title,
  required List<(String, String)> headerPairs,
  required String amountLabel,
}) async {
  await showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '$title.pdf',
    csvName: '$title.csv',
    excelName: '$title.xlsx',
    logContext: 'voucher.share',
    clientDocument: true,
    buildPdf: (scope) => buildDocumentPdf(
      db: db,
      title: title,
      headerPairs: headerPairs,
      columns: const [],
      rows: const [],
      footerPairs: [(S.printAmountCol, amountLabel)],
      format: resolvePageFormat(docKind: 'voucher'),
    ),
    buildCsv: (scope, csvSeparator) async => buildCsvSnapshot(
      title: title,
      columns: [S.descriptionLabel, S.valueLabel],
      // ن-45 (س322): عمود القيمة حر (اسم الطرف/البيان) — عمود
      // المعادلات يُعطَّل فيه لا في الأرقام.
      textColumns: const [false, true],
      rows: [
        for (final pair in headerPairs) [pair.$1, pair.$2],
      ],
      footer: [(S.printAmountCol, amountLabel)],
      // ن-91 (م10): الفاصل من الإعدادات.
      separator: csvSeparator,
    ),
    buildExcel: (scope) async => buildXlsxSnapshot(
      title: title,
      columns: [S.descriptionLabel, S.valueLabel],
      rows: [
        for (final pair in headerPairs) [pair.$1, pair.$2],
      ],
      footer: [(S.printAmountCol, amountLabel)],
    ),
  );
}

/// س404 (ب-3): كشف السلسلة للطباعة — سلسلة سند ما بوسمها المشترك
/// (حقل chain_uuid بترحيلة v51) بمسار المشاركة الموحد (D-258/D-313):
/// الصيغ الثلاث (PDF وCSV وأكسل بجدول بياناته — F-166) وبلا خطوة نطاق
/// (نطاق الكشف سلسلته ذاتها — لا خيارات كاذبة) — أرقام أسطرها بترتيبها
/// وأطرافها ومبالغها وبيانها، وعددها ومجموعها بالخلاصة.
Future<void> shareVoucherChain(
  BuildContext context, {
  required DiqqahDatabase db,
  required VoucherListRow row,
}) async {
  final chain = await db.voucherChainListReport(row.id);
  if (!context.mounted) return;
  await showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '${S.chainLogTitle}.pdf',
    csvName: '${S.chainLogTitle}.csv',
    excelName: '${S.chainLogTitle}.xlsx',
    logContext: 'voucher.chain_share',
    buildPdf: (scope) => buildDocumentPdf(
      db: db,
      title: S.chainLogTitle,
      headerPairs: [
        (S.vouchersTypeLabel, voucherKindLabel(row.kind)),
        (S.vouchersCashboxLabel, row.boxName),
        (S.dateLabel, chain.isEmpty ? '' : chain.first.voucherDate),
      ],
      columns: [
        S.numberLabel,
        S.dateLabel,
        S.vouchersPartyLabel,
        S.printAmountCol,
        S.vouchersDescriptionLabel,
      ],
      rows: [
        for (final r in chain)
          [
            r.number,
            displayDate(r.voucherDate),
            voucherRowCounterpartLabel(r),
            '${formatMinorAmount(r.amountDocMinor)} ${r.currencyCode}',
            r.narration ?? '',
          ],
      ],
      footerPairs: [
        (S.chainLogCount, '${chain.length}'),
        (S.chainLogTotal,
            '${formatMinorAmount(_chainTotalDocMinor(chain))} ${row.currencyCode}'),
      ],
      format: resolvePageFormat(docKind: 'report'),
    ),
    buildCsv: (scope, csvSeparator) async => buildCsvSnapshot(
      title: S.chainLogTitle,
      columns: [
        S.numberLabel,
        S.dateLabel,
        S.vouchersPartyLabel,
        S.printAmountCol,
        S.vouchersDescriptionLabel,
      ],
      // ن-45 (س322): الطرف والبيان نصوص حرة (2 و4) — والباقي أرقام.
      textColumns: const [false, false, true, false, true],
      rows: [
        for (final r in chain)
          [
            r.number,
            displayDate(r.voucherDate),
            voucherRowCounterpartLabel(r),
            '${formatMinorAmount(r.amountDocMinor)} ${r.currencyCode}',
            r.narration ?? '',
          ],
      ],
      footer: [
        (S.chainLogCount, '${chain.length}'),
        (S.chainLogTotal,
            '${formatMinorAmount(_chainTotalDocMinor(chain))} ${row.currencyCode}'),
      ],
      separator: csvSeparator,
    ),
    buildExcel: (scope) async => buildXlsxSnapshot(
      title: S.chainLogTitle,
      columns: [
        S.numberLabel,
        S.dateLabel,
        S.vouchersPartyLabel,
        S.printAmountCol,
        S.vouchersDescriptionLabel,
      ],
      rows: [
        for (final r in chain)
          [
            r.number,
            displayDate(r.voucherDate),
            voucherRowCounterpartLabel(r),
            '${formatMinorAmount(r.amountDocMinor)} ${r.currencyCode}',
            r.narration ?? '',
          ],
      ],
      footer: [
        (S.chainLogCount, '${chain.length}'),
        (S.chainLogTotal,
            '${formatMinorAmount(_chainTotalDocMinor(chain))} ${row.currencyCode}'),
      ],
    ),
  );
}

/// مجموع أسطر السلسلة بوحدة صغرى من عملة الصندوق الواحدة (س404 ب-3) —
/// أسطر السلسلة عملتها واحدة (مشترك السلسلة القائم).
int _chainTotalDocMinor(List<VoucherListRow> chain) {
  var total = 0;
  for (final r in chain) {
    total += r.amountDocMinor;
  }
  return total;
}

/// س404 (ب-3): كشف سلسلة التحويلات — بعرف كشف سلسلة السندات نفسه:
/// أسطرها بترتيبها وأرقامها وصندوقيها ومبالغها، وعددها ومجموعها
/// بالخلاصة — بمسار المشاركة الموحد وصيغه الثلاث.
Future<void> shareTransferChain(
  BuildContext context, {
  required DiqqahDatabase db,
  required BoxTransferListRow row,
}) async {
  final chain = await db.transferChainListReport(row.id);
  if (!context.mounted) return;
  final columns = [
    S.numberLabel,
    S.dateLabel,
    S.vouchersFromCashbox,
    S.vouchersToCashbox,
    S.amountLabel,
  ];
  final rows = [
    for (final r in chain)
      [
        r.number,
        displayDate(r.transferDate),
        r.fromBoxName,
        r.toBoxName,
        '${formatMinorAmount(r.amountDocMinor)} ${r.currencyCode}',
      ],
  ];
  var total = 0;
  for (final r in chain) {
    total += r.amountDocMinor;
  }
  final footerPairs = [
    (S.transfersChainLogCount, '${chain.length}'),
    (S.chainLogTotal, '${formatMinorAmount(total)} ${row.currencyCode}'),
  ];
  await showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '${S.transfersChainLogTitle}.pdf',
    csvName: '${S.transfersChainLogTitle}.csv',
    excelName: '${S.transfersChainLogTitle}.xlsx',
    logContext: 'voucher.transfer_chain_share',
    buildPdf: (scope) => buildDocumentPdf(
      db: db,
      title: S.transfersChainLogTitle,
      headerPairs: [
        (S.vouchersFromCashbox, row.fromBoxName),
        (S.dateLabel, chain.isEmpty ? '' : chain.first.transferDate),
      ],
      columns: columns,
      rows: rows,
      footerPairs: footerPairs,
      format: resolvePageFormat(docKind: 'report'),
    ),
    buildCsv: (scope, csvSeparator) async => buildCsvSnapshot(
      title: S.transfersChainLogTitle,
      columns: columns,
      // ن-45 (س322): الصندوقان نصوص حرة (2 و3).
      textColumns: const [false, false, true, true, false],
      rows: rows,
      footer: footerPairs,
      separator: csvSeparator,
    ),
    buildExcel: (scope) async => buildXlsxSnapshot(
      title: S.transfersChainLogTitle,
      columns: columns,
      rows: rows,
      footer: footerPairs,
    ),
  );
}

/// زر مشاركة صف السند — بجوار المبلغ في نفس السطر (د6: أيقونة المشاركة
/// الواحدة عرف D-257 — زر الطباعة القديم دخل مسار المشاركة فصار خيار
/// صيغته الأولى).
Widget voucherShareTrailing({
  required VoidCallback onShare,
  required String amountText,
}) =>
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: S.shareAction,
          icon: const Icon(Icons.ios_share),
          onPressed: onShare,
        ),
        Text(amountText),
      ],
    );

/// د6 (س315): مشاركة أرشيف التبويب بمسار المشاركة الموحد — عامّة
/// للتبويبات الثلاثة (السندات والتحويلات والتسويات) — الأعمدة وصفوفها
/// والعدّاد مصادر موحدة للمطبوع والمصدَّر فالثلاثة صورٌ واحدة لعرضٍ
/// واحد (F-166) — والنطاقات بثلاثتها الصادقة (ج كل السجلات من
/// البداية بلا فلاتر / ب نتيجة الفلاتر الجارية / أ المعروض بتدريجه).
Future<void> shareVoucherArchive<T>({
  required BuildContext context,
  required DiqqahDatabase db,
  required String logTitle,
  required String countLabel,
  required List<String> columns,
  required List<List<String>> Function(List<T>) rowGrid,
  // ن-45 (س322): مواضع الأعمدة النصية الحرة لكل تبويب — تعطيل
  // بادئات المعادلات في CSV حصراً (الأكسل خزائن مكتوبة فلا حقن فيه).
  required List<bool> textColumns,
  required Future<List<T>> Function(DiqqahShareScope) scopeRows,
  required String logContext,
}) async {
  await showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '$logTitle.pdf',
    csvName: '$logTitle.csv',
    excelName: '$logTitle.xlsx',
    logContext: logContext,
    scopes: DiqqahShareScope.values,
    buildPdf: (scope) async {
      final scoped = await scopeRows(scope);
      return buildDocumentPdf(
        db: db,
        title: logTitle,
        headerPairs: const [],
        columns: columns,
        rows: rowGrid(scoped),
        footerPairs: [(countLabel, '${scoped.length}')],
        format: resolvePageFormat(docKind: 'report'),
      );
    },
    buildCsv: (scope, csvSeparator) async {
      final scoped = await scopeRows(scope);
      // ن-91 (م10): الفاصل من الإعدادات — والعملة بلسان صفها القائم.
      return buildCsvSnapshot(
        title: logTitle,
        columns: columns,
        textColumns: textColumns,
        rows: rowGrid(scoped),
        footer: [(countLabel, '${scoped.length}')],
        separator: csvSeparator,
      );
    },
    buildExcel: (scope) async {
      final scoped = await scopeRows(scope);
      return buildXlsxSnapshot(
        title: logTitle,
        columns: columns,
        rows: rowGrid(scoped),
        footer: [(countLabel, '${scoped.length}')],
      );
    },
  );
}
