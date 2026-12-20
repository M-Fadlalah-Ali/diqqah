/// س369 — الموجة المجمّعة نقطة اللغة 3: لسان تسميات المستندات
/// الثنائي بيد الشل وحده.
///
/// المحرك (المجال والتخزين) يخرج مسودات مهيكلة: نوع المستند ورقمه
/// وحالته وأعداد استلامه حقولاً خالصة بلا لسان — وهنا تُركَّب تسميات
/// العرض من مفاتيح l10n الثنائية (S) بالنمط القائم للطلبات والعروض
/// (orderDisplayLabel/quotationDisplayLabel بنمط الدفعة 21 وس246):
/// «فاتورة بيع 26000001» للمرقّم و«فاتورة بيع — مسودة» للمسودة
/// والمعلّق بلسانه «— معلّق في الطريق» (عقد س104 باقٍ).
///
/// الأنماط المجمدة (enum labels بالمجال) بقيت لسان مسودات المحرك
/// الداخلية (رسائل الحراس والفحص) — وتثبيت التطابق بينها وبين هذه
/// المفاتيح باختبار s369 فلا يفترق اللسانان أبداً.
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart' show
    BankReconciliationListRow,
    BoxTransferListRow,
    CashAdjustmentListRow,
    InvoiceDocument,
    InvoiceListRow,
    VoucherDocument,
    VoucherListRow;

import 'l10n/app_strings.dart' show S;

/// تسمية نوع التسلسل بمفتاحه (19 نوعاً — sequence kind codes).
String docKindLabelOf(String sequenceKind) => switch (sequenceKind) {
      'move_general' => S.docKindMoveGeneral,
      'move_sales' => S.docKindMoveSales,
      'move_purchase' => S.docKindMovePurchase,
      'move_cash' => S.docKindMoveCash,
      'move_stock' => S.docKindMoveStock,
      'invoice_sale' => S.docKindInvoiceSale,
      'invoice_purchase' => S.docKindInvoicePurchase,
      'invoice_sale_return' => S.docKindInvoiceSaleReturn,
      'invoice_purchase_return' => S.docKindInvoicePurchaseReturn,
      'voucher_receipt' => S.docKindVoucherReceipt,
      'voucher_payment' => S.docKindVoucherPayment,
      'box_transfer' => S.docKindBoxTransfer,
      'stock_transfer' => S.docKindStockTransfer,
      'stock_count' => S.docKindStockCount,
      'cash_adjustment' => S.docKindCashAdjustment,
      'bank_reconciliation' => S.docKindBankReconciliation,
      'order_sale' => S.docKindOrderSale,
      'order_purchase' => S.docKindOrderPurchase,
      'quotation' => S.docKindQuotation,
      _ => sequenceKind,
    };

/// تسمية نوع الفاتورة من قيمته المخزنية (sale/purchase/...).
String invoiceKindLabel(String storageKind) => docKindLabelOf(
    invoiceSequenceKind(InvoiceKind.fromStorage(storageKind)));

/// تسمية نوع السند من قيمته المخزنية (receipt/payment).
String voucherKindLabel(String storageKind) => docKindLabelOf(
    voucherSequenceKind(VoucherKind.fromStorage(storageKind)));

/// الصيغة المعروضة لرقم الفاتورة (م-44/D-071): «فاتورة بيع » + الرقم
/// المخزن كما هو — فلا عرض يخالف المخزن أبداً (سابقة invoiceDisplayLabel
/// بالتخزين — نفس التركيب بلسان الشل).
String invoiceDisplayLabelOf(InvoiceDocument invoice) =>
    S.docLabelNumbered(invoiceKindLabel(invoice.kind), invoice.number);

/// الصيغة المعروضة لرقم السند (م-44/D-071) — «سند قبض » + الرقم.
String voucherDisplayLabelOf(VoucherDocument voucher) =>
    S.docLabelNumbered(voucherKindLabel(voucher.kind), voucher.number);

/// تسمية صف قائمة الفواتير: المرقّم بنوعه ورقمه والمسودة بنادِها.
String invoiceRowDisplayLabel(InvoiceListRow row) {
  final kind = invoiceKindLabel(row.kind);
  return row.number.isEmpty
      ? S.docLabelDraft(kind)
      : S.docLabelNumbered(kind, row.number);
}

/// حالة الفاتورة بلسانها (draft/posted/paid/partially_paid).
String invoiceRowStateLabel(InvoiceListRow row) => switch (row.state) {
      'posted' => S.docStatePostedF,
      'paid' => S.invoiceStatePaid,
      'partially_paid' => S.invoiceStatePartiallyPaid,
      _ => S.docStateDraft,
    };

/// لسان حالة الاستلام (الدفعة 21/F-168) — ثلاث حالات لا اثنتان:
/// الثنائية تخفي الجزئي فتظهر فاتورة سُلِّم نصفها «غير مستلم».
String invoiceRowReceiptLabel(InvoiceListRow row) {
  if (row.linesTotal > 0 && row.linesUndelivered == 0) {
    return S.invoiceReceiptFull;
  }
  final delivered = row.linesTotal - row.linesUndelivered;
  if (delivered > 0) {
    return S.invoiceReceiptPartial(delivered, row.linesTotal);
  }
  return S.invoiceReceiptNone;
}

/// تسمية صف السند: المرقّم بنوعه ورقمه، والمعلّق بلسان عقد س104
/// («معلّق — في الطريق» لا «مسودة» — قيد الطريق مقيد وذمة الطرف صفت
/// فكذبُ «مسودة» يخفي حقيقته F-016).
String voucherRowDisplayLabel(VoucherListRow row) {
  final kind = voucherKindLabel(row.kind);
  if (row.number.isEmpty) {
    return row.state == 'held'
        ? S.voucherLabelHeldDraft(kind)
        : S.docLabelDraft(kind);
  }
  return S.docLabelNumbered(kind, row.number);
}

/// حالة السند (held/posted/rejected/draft).
String voucherRowStateLabel(VoucherListRow row) => switch (row.state) {
      'held' => S.voucherStateHeld,
      'posted' => S.docStatePostedM,
      'rejected' => S.voucherStateRejected,
      _ => S.docStateDraft,
    };

/// الجهة المعروضة بسطر السند: طرفاً بلسان الطرفية أو حساباً بالكود
/// للسند بغير طرف — والفراغ لا يظهر.
String voucherRowCounterpartLabel(VoucherListRow row) => row.partyName ??
    (row.directAccountCode == null
        ? '—'
        : S.voucherDirectAccountLabel(row.directAccountCode));

/// تسمية صف تحويل الصناديق.
String boxTransferRowDisplayLabel(BoxTransferListRow row) =>
    row.number.isEmpty
        ? S.docLabelDraft(S.docKindBoxTransfer)
        : S.docLabelNumbered(S.docKindBoxTransfer, row.number);

/// حالة تحويل الصناديق (posted/غيرها مسودة).
String boxTransferRowStateLabel(BoxTransferListRow row) =>
    row.state == 'posted' ? S.docStatePostedM : S.docStateDraft;

/// تسمية صف تسوية الصندوق.
String cashAdjustmentRowDisplayLabel(CashAdjustmentListRow row) =>
    row.number.isEmpty
        ? S.docLabelDraft(S.docKindCashAdjustment)
        : S.docLabelNumbered(S.docKindCashAdjustment, row.number);

/// اتجاه التسوية بقيمته المخزنية (shortage/overage).
String cashAdjustmentDirectionLabelOf(String direction) =>
    direction == CashAdjustmentDirection.shortage.storageValue
        ? S.cashAdjustmentDirectionShortage
        : S.cashAdjustmentDirectionOverage;

/// اتجاه التسوية من صفها (shortage/overage).
String cashAdjustmentRowDirectionLabel(CashAdjustmentListRow row) =>
    cashAdjustmentDirectionLabelOf(row.direction);

/// حالة تسوية الصندوق (posted/غيرها مسودة).
String cashAdjustmentRowStateLabel(CashAdjustmentListRow row) =>
    row.state == 'posted' ? S.docStatePostedM : S.docStateDraft;

/// تسمية صف التسوية البنكية (المرقّمة بنوعها ورقمها).
String bankReconRowDisplayLabel(BankReconciliationListRow row) =>
    row.number.isEmpty
        ? S.docKindBankReconciliation
        : S.docLabelNumbered(S.docKindBankReconciliation, row.number);

/// حالة التسوية البنكية (posted مؤنثاً/غيرها مسودة).
String bankReconRowStateLabel(BankReconciliationListRow row) =>
    row.state == 'posted' ? S.docStatePostedF : S.docStateDraft;

/// تسمية مستند حركة الصنف (س-145/D-136) من نوعه ورقمه الخالصين —
/// وبلا مستند «—» (س369: الصف صار مهكلاً بdocKind/docNumber بعد أن
/// كان يحمل التسمية مركّبة من التخزين).
String stockMoveDocLabel(String? docKind, String? docNumber) =>
    (docNumber == null || docNumber.isEmpty)
        ? '—'
        : S.docLabelNumbered(invoiceKindLabel(docKind!), docNumber);
