# -*- coding: utf-8 -*-
"""س239 (د-2 — D-242/1): خريطة مسح شاشة الطلبات (orders_screen.dart) —
القالب المعياري العربي (بوسائطه {N} بترتيبها) → (اسم عضو معنوي، الترجمة
الإنجليزية الأمينة بوسائط الوسيط نفسها) — تُستعمل بسكربت s239_catalog.py
الذي يلحق الأعضاء بفهرسَي البيانات SAr/SEn بنفس الأسماء والترتيب."""
KEY_MAP = {
    'أمر': ('ordersTitleNarrow', 'Order'),
    'أسطر الأمر فارغة — لا أمر بلا صنف واحد على الأقل': (
        'ordersLinesEmpty', 'Order lines are empty — no order without at '
        'least one item'),
    'طرف الأمر مطلوب — أمر بيع لزبون وأمر شراء لمورد': (
        'ordersPartyRequired', 'Order party is required — a sales order '
        'needs a customer and a purchase order needs a supplier'),
    'كمية السطر {1} غير صالحة — موجبة ومتسقة مع مكافئها الأساسي': (
        'ordersLineQtyInvalid',
        'Line quantity {1} is invalid — positive and consistent with its '
        'base equivalent'),
    'لا ينتقل الأمر من «{1}» إلى «{2}» — الانتقالات: مسودة فتأكيد أو إلغاء، ومؤكد فإغلاق أو إلغاء': (
        'ordersTransitionInvalid',
        'The order cannot move from "{1}" to "{2}" — transitions: draft to '
        'confirmed or cancelled, confirmed to closed or cancelled'),
    'لا يُغلق الأمر والمتبقي أكبر من صفر — حوّل المتبقي لفاتورة أولاً': (
        'ordersCloseBlockedByRemaining',
        'The order cannot be closed while the remaining quantity is above '
        'zero — convert the remainder to an invoice first'),
    'التحويل من الأمر المؤكد حصراً — وحالة هذا الأمر «{1}»': (
        'ordersConvertNotConfirmed',
        'Conversion is from a confirmed order only — and this order is '
        '"{1}"'),
    'الأمر مؤكد مجمّد — التصحيح بالإلغاء وإعادة الأمر': (
        'ordersConfirmedFrozen',
        'A confirmed order is frozen — correction is by cancelling and '
        're-issuing the order'),
    'رفض مدقق الطلبات — راجع الحقول': (
        'ordersValidatorRejected', 'Order validator rejected — review the '
        'fields'),
    'مسودة {1}': ('ordersDraft', 'Draft {1}'),
    '{1} رقم {2}': ('ordersDocAndNumber', '{1} No. {2}'),
    'الطرف': ('ordersPartyLabel', 'Party'),
    'التاريخ': ('ordersDateLabel', 'Date'),
    'التوريد المتوقع': ('ordersExpectedDelivery', 'Expected delivery'),
    'الحالة': ('ordersStatusLabel', 'Status'),
    'المستودع': ('ordersWarehouseLabel', 'Warehouse'),
    'الأساسية': ('ordersBaseUnit', 'Base'),
    'م': ('ordersUnitAbbr', 'u'),
    'الصنف': ('ordersItemLabel', 'Item'),
    'الوحدة': ('ordersUnitLabel', 'Unit'),
    'الكمية': ('ordersQtyLabel', 'Quantity'),
    'السعر المرجعي': ('ordersRefPriceLabel', 'Reference price'),
    'قيمة السطر': ('ordersLineValue', 'Line value'),
    'عدد الأسطر': ('ordersLinesCount', 'Lines'),
    'مجموع الكميات': ('ordersQtyTotal', 'Quantity total'),
    'الأسعار': ('ordersPricesSection', 'Prices'),
    'مرجعية وقت الأمر — الفاتورة هي المستند المالي': (
        'ordersPricingNote', 'Prices are as of the order — the invoice is '
        'the financial document'),
    'كل الاتجاهات': ('ordersAllDirections', 'All directions'),
    'كل الحالات': ('ordersAllStatuses', 'All statuses'),
    'أمر جديد — اختر الاتجاه بالضغط': (
        'ordersNewPickDirection', 'New order — pick the direction by '
        'tapping'),
    'التزام بيع لزبون — يُحوَّل لفاتورة بيع': (
        'ordersSalesCommitment',
        'A sales commitment to a customer — converted to a sales invoice'),
    'التزام شراء من مورد — يُحوَّل لفاتورة شراء': (
        'ordersPurchaseCommitment',
        'A purchase commitment from a supplier — converted to a purchase '
        'invoice'),
    'طلبات الشراء والبيع': ('ordersTitle', 'Purchase and Sales Orders'),
    'أمر جديد': ('ordersNewAction', 'New order'),
    'الاتجاه': ('ordersDirectionLabel', 'Direction'),
    'تعذر قراءة الطلبات: {1}{2}': (
        'ordersLoadFailed', 'Failed to load orders: {1}{2}'),
    'لا أوامر بعد — ابدأ بـ«أمر جديد»': (
        'ordersEmptyHint', 'No orders yet — start with "New order"'),
    'تفاصيل الأمر': ('ordersDetailsTitle', 'Order details'),
    '{1} · {2} · أسطر {3}': ('ordersSummaryLine', '{1} · {2} · {3} lines'),
    '{1} — جديد': ('ordersNewBadge', '{1} — new'),
    '{1} — تعديل مسودة': ('ordersEditDraftBadge', '{1} — edit draft'),
    'سعر {1} المخزن': ('ordersStoredPrice', 'Stored price of {1}'),
    'المستوى': ('ordersUnitLevel', 'Level'),
    'مشتق من الأساسية ×{1}': ('ordersDerivedFromBase', 'Derived from base '
        '×{1}'),
    '{1} (الأساسية)': ('ordersWithBaseUnit', '{1} (base)'),
    'السعر المرجعي (اختياري)': ('ordersRefPriceOptional',
        'Reference price (optional)'),
    'المكافئ بالأساسية: {1} {2}{3}': (
        'ordersBaseEquivalent', 'Base equivalent: {1} {2}{3}'),
    'قيمة السطر المرجعية: {1}': ('ordersRefLineValue',
        'Reference line value: {1}'),
    'حذف': ('ordersDeleteAction', 'Delete'),
    'الزبون': ('ordersCustomerLabel', 'Customer'),
    'المورد': ('ordersSupplierLabel', 'Supplier'),
    'بلا تحديد': ('ordersNoSelection', 'None selected'),
    'تاريخ الأمر (YYYY-MM-DD)': ('ordersDateHint',
        'Order date (YYYY-MM-DD)'),
    'التوريد المتوقع (اختياري)': ('ordersExpectedDeliveryOptional',
        'Expected delivery (optional)'),
    'عملة الأسعار المرجعية': ('ordersPricesCurrency',
        'Currency of reference prices'),
    'الملاحظة (اختياري)': ('ordersNoteOptional', 'Note (optional)'),
    'الأسطر': ('ordersLinesSection', 'Lines'),
    'إضافة بند': ('ordersAddLine', 'Add line'),
    'حفظ كمسودة': ('ordersSaveDraft', 'Save as draft'),
    'حفظ التعديل': ('ordersSaveEdit', 'Save changes'),
    'الأمر مسودة التزام تشغيلي — لا قيد ولا حركة مخزون. الترقيم لحظة التأكيد حصراً.': (
        'ordersDraftNote',
        'A draft order is an operational commitment — no journal entry and '
        'no stock movement. Numbering happens only at confirmation.'),
    'الأمر غير موجود أو محذوف': ('ordersNotFound',
        'Order not found or deleted'),
    'الصنف {1}': ('ordersItemEntry', 'Item {1}'),
    'تأكيد الأمر؟': ('ordersConfirmTitle', 'Confirm the order?'),
    '{1} للطرف «{2}» بـ{3} سطر.\nالتأكيد يعلن الالتزام ويمنح الأمر رقمه السنوي — والأمر المؤكد مجمّد لا يعدل إلا بحالته، ولا يُحذف.': (
        'ordersConfirmBody',
        '{1} for party "{2}" with {3} line(s).\nConfirmation declares the '
        'commitment and grants the order its annual number — and a '
        'confirmed order is frozen: editable only in its status, and never '
        'deleted.'),
    'رجوع': ('ordersBackAction', 'Back'),
    'تأكيد وإصدار الرقم': ('ordersConfirmAndNumber',
        'Confirm and issue number'),
    'أُكد الأمر وأُصدر رقمه {1}': ('ordersConfirmedWithNumber',
        'Order confirmed and numbered {1}'),
    '؛ ': ('ordersJoinSemicolon', '; '),
    'إلغاء الأمر؟': ('ordersCancelTitle', 'Cancel the order?'),
    '{1} — الإلغاء نهاية نهائية لا رجوع منها. وفواتيرُ تحويلٍ صادرة سابقاً تبقى قائمةً بذاتها (مستندات مستقلة — لا عكس آلي).': (
        'ordersCancelBody',
        '{1} — cancellation is a final end with no return. Previously '
        'issued conversion invoices remain standing on their own '
        '(independent documents — no automatic reversal).'),
    'إلغاء الأمر': ('ordersCancelAction', 'Cancel order'),
    'أُلغي الأمر': ('ordersCancelledDone', 'Order cancelled'),
    'إغلاق الأمر؟': ('ordersCloseTitle', 'Close the order?'),
    '{1} وفّى كاملاً بفواتيره — الإغلاق نهاية نهائية تعلن اكتمال الوفاء فلا تحويل ولا فاتورة جديدة عليه بعدها.': (
        'ordersCloseBody',
        '{1} has been fully fulfilled by its invoices — closing is a final '
        'end declaring fulfillment complete: no conversion or new invoice '
        'on it afterwards.'),
    'إغلاق الأمر': ('ordersCloseAction', 'Close order'),
    'أُغلق الأمر — اكتمل الوفاء': ('ordersClosedDone',
        'Order closed — fulfillment complete'),
    'حذف المسودة؟': ('ordersDeleteDraftTitle', 'Delete the draft?'),
    'المسودة التزام غير معلن فحذفها لا أثر له — والمرقّم لا يُحذف أبدًا (الحذف للمسودة حصراً).': (
        'ordersDeleteDraftBody',
        'A draft is an undeclared commitment so deleting it leaves no '
        'trace — and a numbered order is never deleted (deletion is for '
        'drafts only).'),
    'التحويل من الأمر المؤكد حصراً — المسودة التزام غير معلن والمغلقة وفّى كاملاً والملغاة عُفيت': (
        'ordersConvertGate',
        'Conversion is from a confirmed order only — a draft is an '
        'undeclared commitment, a closed one is fully fulfilled, and a '
        'cancelled one is discharged'),
    'تحويل الأمر لفاتورة': ('ordersConvertTitle',
        'Convert the order to an invoice'),
    '{1} — المتبقي من كل صنف محسوب من فواتير الأمر الحية:': (
        'ordersConvertBody',
        '{1} — the remaining quantity of each item is computed from the '
        'order\'s live invoices:'),
    'المطلوب {1} · المنفَّذ {2} · المتبقي {3} (مكافئ أساسي)': (
        'ordersFulfillmentCompact',
        'Required {1} · Fulfilled {2} · Remaining {3} (base equivalent)'),
    'سيُفتح نموذج الفاتورة معبأً بالمتبقي بأسعار الأمر المرجعية — قيم قابلة للتعديل قبل الترحيل، والفاتورة الصادرة مرجعة لأمرها ولا سطر فيها يتجاوز متبقيه. الأوامر الموفاة كاملاً بلا سطر متبقٍ تُغلق حصراً.': (
        'ordersConvertNote',
        'The invoice form will open pre-filled with the remainder at the '
        'order\'s reference prices — values editable before posting, and '
        'the issued invoice references its order with no line exceeding '
        'its remainder. Fully fulfilled orders with no remaining line are '
        'closed only.'),
    'فتح نموذج الفاتورة': ('ordersOpenInvoiceForm',
        'Open the invoice form'),
    'تعذر الطباعة: {1}{2}': ('ordersPrintFailed',
        'Printing failed: {1}{2}'),
    'أمر-{1}.pdf': ('ordersPdfName', 'order-{1}.pdf'),
    'تعذر المشاركة: {1}{2}': ('ordersShareFailed',
        'Sharing failed: {1}{2}'),
    'الأمر': ('ordersWord', 'Order'),
    'الأمر غير موجود': ('ordersGone', 'Order not found'),
    'الملاحظة': ('ordersNoteLabel', 'Note'),
    'الأمر مغلقة — وفّى كاملاً بفواتيره فلا فعل عليه.': (
        'ordersClosedNoAction',
        'The order is closed — fully fulfilled by its invoices, no action '
        'on it.'),
    'الأمر ملغاة — نهاية نهائية لا فعل عليها.': (
        'ordersCancelledNoAction',
        'The order is cancelled — a final end, no action on it.'),
    'خلاصة الوفاء (محسوبة من فواتير الأمر)': (
        'ordersFulfillmentSection',
        'Fulfillment summary (computed from the order\'s invoices)'),
    '{1} — المطلوب {2} · المنفَّذ {3} · المتبقي {4} (مكافئ أساسي)': (
        'ordersFulfillmentLine',
        '{1} — required {2} · fulfilled {3} · remaining {4} (base '
        'equivalent)'),
    'الكمية {1} {2}{3}{4}': ('ordersQtyPhrase', 'Quantity {1} {2}{3}{4}'),
    ' (المكافئ {1} بالأساسية)': ('ordersInlineBaseEquivalent',
        ' (equivalent {1} in base)'),
    ' · السعر المرجعي {1}': ('ordersInlineRefPrice',
        ' · reference price {1}'),
    'تعديل': ('ordersEditAction', 'Edit'),
    'إلغاء': ('ordersCancelShortAction', 'Cancel'),
    'حذف المسودة': ('ordersDeleteDraftAction', 'Delete draft'),
    'تحويل لفاتورة': ('ordersConvertShortAction', 'Convert to invoice'),
    'الإغلاق معطل — لا يُغلق الأمر والمتبقي أكبر من صفر. حوّل المتبقي لفاتورة أولاً.': (
        'ordersCloseDisabledHint',
        'Closing is disabled — the order is not closed while the remainder '
        'is above zero. Convert the remainder to an invoice first.'),
    'طباعة الأمر': ('ordersPrintAction', 'Print order'),
    'مشاركة PDF': ('ordersSharePdfAction', 'Share PDF'),
    'الأمر وثيقة التزام تشغيلية — لا قيد ولا حركة مخزون حتى فاتورته، والفاتورة هي المستند المالي.': (
        'ordersNatureNote',
        'An order is an operational commitment document — no journal entry '
        'and no stock movement until its invoice, and the invoice is the '
        'financial document.'),
    'المبلغ': ('vouchersAmountLabel', 'Amount'),
    'تعذر توليد الطباعة — {1}{2}': (
        'vouchersPrintGenFailed', 'Failed to generate printout — {1}{2}'),
    'طباعة / PDF': ('vouchersPrintOrPdf', 'Print / PDF'),
    'السندات': ('vouchersTab', 'Vouchers'),
    'التحويلات': ('vouchersTransfersTab', 'Transfers'),
    'التسويات': ('vouchersAdjustmentsTab', 'Adjustments'),
    'سند جديد': ('vouchersNewVoucher', 'New voucher'),
    'تحويل جديد': ('vouchersNewTransfer', 'New transfer'),
    'تسوية جديدة': ('vouchersNewAdjustment', 'New adjustment'),
    'كل الحالات': ('vouchersAllStatuses', 'All statuses'),
    'المعلقة — في الطريق': ('vouchersPendingInTransit',
        'Pending — in transit'),
    'المرحّلة': ('vouchersPosted', 'Posted'),
    '{1} — {2} تحصيلات بمجموع {3}': (
        'vouchersGroupHeader',
        '{1} — {2} collections totaling {3}'),
    ' — أقدمها {1}': ('vouchersOldestSuffix', ' — oldest {1}'),
    ' — المتباح تحت السقف {1}': ('vouchersUnderCeilingSuffix',
        ' — {1} available under the ceiling'),
    ' — متجاوز السقف بـ{1}': ('vouchersOverCeilingSuffix',
        ' — over the ceiling by {1}'),
    'منذ أقل من يوم': ('vouchersAgoUnderDay', 'less than a day ago'),
    'منذ يوم': ('vouchersAgoOneDay', 'one day ago'),
    'منذ يومين': ('vouchersAgoTwoDays', 'two days ago'),
    'منذ {1} أيام': ('vouchersAgoDaysPlural', '{1} days ago'),
    'منذ {1} يوماً': ('vouchersAgoDays', '{1} days ago'),
    'شرائح العهدة: {1}': ('vouchersCustodySlices',
        'Custody slices: {1}'),
    'اعتماد التحصيل وتسليمه للصندوق؟': (
        'vouchersApproveTitle',
        'Approve the collection and hand it to the cashbox?'),
    '{1} بمبلغ {2} {3}.\nالاعتماد يدخل المبلغ صندوق «{4}» ويُمنح السند رقمه النهائي — ولا رجوع بعده إلا بمستند معاكس.': (
        'vouchersApproveBody',
        '{1} with amount {2} {3}.\nApproval moves the amount into cashbox '
        '"{4}" and grants the voucher its final number — no return '
        'afterwards except by a reversing document.'),
    'تركه معلّقاً': ('vouchersLeavePending', 'Leave it pending'),
    'اعتماد وتسليم': ('vouchersApproveAndHand', 'Approve and hand over'),
    'اعتمد التحصيل وسُلّم للصندوق': (
        'vouchersApprovedDone',
        'Collection approved and handed to the cashbox'),
    'اعتمد وسُلّم برقم {1}': ('vouchersApprovedNumber',
        'Approved and handed over with number {1}'),
    'رفض التحصيل المعلق؟': ('vouchersRejectTitle',
        'Reject the pending collection?'),
    '{1} بمبلغ {2} {3}.\nالرفض يُقيد عكس قيد الطريق حرفاً فتعود ذمة العميل كما كانت قبل التعليق — ولا رجوع على المرفض إلا بتحصيل جديد.': (
        'vouchersRejectBody',
        '{1} with amount {2} {3}.\nRejection posts the exact reverse of '
        'the in-transit entry, restoring the customer\'s balance to what '
        'it was before the hold — and a rejected one can only be followed '
        'by a new collection.'),
    'السبب (اختياري)': ('vouchersReasonOptional', 'Reason (optional)'),
    'رفض وعكس القيد': ('vouchersRejectAndReverse',
        'Reject and reverse the entry'),
    'غير معروف': ('vouchersUnknownParty', 'Unknown'),
    'رُفض التحصيل وعُكس قيد الطريق': (
        'vouchersRejectedDone',
        'Collection rejected and the in-transit entry reversed'),
    'الحالة': ('vouchersStatusLabel', 'Status'),
    'تحصيلاتي': ('vouchersMyCollections', 'My collections'),
    'تحصيلات في الطريق — عهدة المندوبين': (
        'vouchersInTransitTitle',
        'Collections in transit — agents\' custody'),
    'لا تحصيلات معلقة الآن': ('vouchersNoPending',
        'No pending collections now'),
    'لا سندات بعد — أضف أول سند بزر «سند جديد»': (
        'vouchersEmptyHint',
        'No vouchers yet — add the first one with "New voucher"'),
    'التاريخ': ('vouchersDateLabel', 'Date'),
    'النوع': ('vouchersTypeLabel', 'Type'),
    'الجهة': ('vouchersPartyLabel', 'Counterparty'),
    'الصندوق': ('vouchersCashboxLabel', 'Cashbox'),
    'البيان': ('vouchersDescriptionLabel', 'Description'),
    'طباعة السند': ('vouchersPrintVoucher', 'Print voucher'),
    'اعتماد وتسليم للصندوق': ('vouchersApproveToCashbox',
        'Approve and hand to cashbox'),
    'لا تحويلات بعد — أضف أول تحويل بزر «تحويل جديد»': (
        'vouchersTransfersEmptyHint',
        'No transfers yet — add the first one with "New transfer"'),
    'من صندوق': ('vouchersFromCashbox', 'From cashbox'),
    'إلى صندوق': ('vouchersToCashbox', 'To cashbox'),
    'طباعة التحويل': ('vouchersPrintTransfer', 'Print transfer'),
    '{1} · من {2} · إلى {3} · {4}': ('vouchersTransferLine',
        '{1} · from {2} · to {3} · {4}'),
    'لا تسويات بعد — أضف أول تسوية بزر «تسوية جديدة»': (
        'vouchersAdjustmentsEmptyHint',
        'No adjustments yet — add the first one with "New adjustment"'),
    'الاتجاه': ('vouchersDirectionLabel', 'Direction'),
    'السبب': ('vouchersReasonLabel', 'Reason'),
    'طباعة التسوية': ('vouchersPrintAdjustment', 'Print adjustment'),
    '{1} · {2} · {3} · السبب: {4} · {5}': (
        'vouchersAdjustmentLine', '{1} · {2} · {3} · reason: {4} · {5}'),
    'بلا ذمة بعد': ('vouchersNoBalance', 'No outstanding balance yet'),
    'لنا {1}': ('vouchersWeAreOwed', 'they owe us {1}'),
    'نحن ندن له بـ{1}': ('vouchersWeOwe', 'we owe them {1}'),
    '{1} — متبقٍ {2} ({3})': ('vouchersPartyBalanceLine',
        '{1} — remaining {2} ({3})'),
    'نوع السند': ('vouchersTypeOfVoucher', 'Voucher type'),
    'الجهة (طرفية أو بغير طرف)': ('vouchersPartyKind',
        'Counterparty (party or non-party)'),
    'طرفي': ('vouchersPartyKindParty', 'Party'),
    'بغير طرف — حساب مباشر': ('vouchersPartyKindDirect',
        'Non-party — direct account'),
    'العميل (القبض على ذمم العملاء)': (
        'vouchersPartyCustomer', 'Customer (collecting on customer '
        'receivables)'),
    'المورد (الدفع من ذمم الموردين)': (
        'vouchersPartySupplier', 'Supplier (paying from supplier '
        'payables)'),
    'الحساب المباشر (311 ضخ — 321 مسحوبات — 54x مصروف)': (
        'vouchersDirectAccount',
        'Direct account (311 deposits — 321 drawings — 54x expenses)'),
    'الصندوق — وعمله سند العملة': ('vouchersCashboxCurrencyNote',
        'Cashbox — its voucher works in its currency'),
    'الرصيد الآن: {1} {2}': ('vouchersBalanceNow',
        'Current balance: {1} {2}'),
    'التاريخ (YYYY-MM-DD)': ('vouchersDateHint', 'Date (YYYY-MM-DD)'),
    'المبلغ بوحدة صغرى': ('vouchersAmountMinor', 'Amount in minor unit'),
    'تعادل {1} {2} بالأساسية': ('vouchersEqualsInBase',
        'equals {1} {2} in base'),
    'رصيد حسابه الجاري: {1}': ('vouchersCurrentAccountBalance',
        'Running account balance: {1}'),
    'لقطة الصرف مكبرة ×1,000,000 (مثال: 15000000 = 15)': (
        'vouchersRateSnapshotHint',
        'Exchange snapshot scaled ×1,000,000 (example: 15000000 = 15)'),
    'اقتراح المطابقة آلياً بالأقدمية': (
        'vouchersAutoMatchHint', 'Automatic matching by age'),
    'لا فواتير مفتوحة لهذا الطرف بعملة الصندوق — المبلغ كله «رصيد مقدَّم»': (
        'vouchersNoOpenInvoices',
        'No open invoices for this party in the cashbox currency — the '
        'whole amount is an "advance balance"'),
    'المطبَّق بوحدة صغرى': ('vouchersAppliedMinor',
        'Applied in minor unit'),
    'المطبَّق {1} — الفائض (رصيد مقدَّم) {2}': (
        'vouchersAppliedAndSurplus',
        'Applied {1} — surplus (advance balance) {2}'),
    'الوصف (اختياري)': ('vouchersNoteOptional', 'Description (optional)'),
    'بدور «{1}»: يُحفظ التحصيل معلّقاً في «تحصيلات في الطريق» — يُقيد لحظة الحفظ على حساب الطريق وتصفو ذمة العميل، ولا يدخل الصندوق النقدي ولا يُمنح رقمه إلا باعتماده وتسليمه من صاحب الصلاحية.': (
        'vouchersAgentRoleNote',
        'In the "{1}" role: the collection is saved pending in '
        '"collections in transit" — posted at save time to the '
        'in-transit account and clearing the customer\'s balance, and it '
        'neither enters cash nor gets its number until approved and '
        'handed over by the authorized owner.'),
    'سقف العهدة {1} — المتباح لتحصيل جديد {2}': (
        'vouchersCustodyCeiling',
        'Custody ceiling {1} — available for a new collection {2}'),
    'عهدتك الحالية {1} فوق السقف {2} — سلّم تحصيلاتك أولاً': (
        'vouchersCustodyOverCeiling',
        'Your current custody {1} is over the ceiling {2} — hand over '
        'your collections first'),
    'حفظ وإرسال للاعتماد': ('vouchersSaveForApproval',
        'Save and send for approval'),
    'حفظ وترحيل': ('vouchersSaveAndPost', 'Save and post'),
    'تحويل بين صناديق': ('vouchersTransferTitle', 'Transfer between '
        'cashboxes'),
    'من صندوق (المرسل)': ('vouchersFromCashboxSender',
        'From cashbox (sender)'),
    'إلى صندوق (المستلم)': ('vouchersToCashboxReceiver',
        'To cashbox (receiver)'),
    'تسوية صندوق': ('vouchersAdjustmentTitle', 'Cashbox adjustment'),
    'اتجاه الفرق (عجزاً أو زيادةً — على 57)': (
        'vouchersDifferenceDirection',
        'Difference direction (shortage or surplus — to 57)'),
    'قيمة الفرق بوحدة صغرى': ('vouchersDifferenceMinor',
        'Difference value in minor unit'),
    'سبب الفرق (إلزامي — يوثق بالمستند)': (
        'vouchersDifferenceReason',
        'Difference reason (mandatory — documented with the document)'),
    'الأصناف': ('itemsTitle', 'Items'),
    'مجموعات التعبئة': ('itemsPackGroups', 'Packing groups'),
    'رفع أسعار جماعي بالتصنيف': ('itemsBulkPriceUpdate',
        'Bulk price update by category'),
    'إضافة صنف': ('itemsAddItem', 'Add item'),
    'بحث بالاسم أو الكود أو التصنيف': ('itemsSearchHint',
        'Search by name, code, or category'),
    'لا أصناف بعد — أضف أول صنف بزر «إضافة صنف»': (
        'itemsEmptyHint', 'No items yet — add the first one with "Add '
        'item"'),
    'لا نتائج مطابقة للبحث': ('itemsNoSearchResults',
        'No matching results'),
    'فتح الصنف': ('itemsOpenItem', 'Open item'),
    ' · سعر بيع: {1}': ('itemsSalePriceSuffix', ' · sale price: {1}'),
    'معطّل': ('itemsDisabledBadge', 'Disabled'),
    'صنف': ('itemsItemWord', 'Item'),
    'الآلي مفعّل — قيم المستويات تُشتق من الأساس وتُستبدل عند الحفظ': (
        'itemsAutoLevelsOn',
        'Automatic is on — level values are derived from the base and '
        'replaced at save'),
    'المكوّن': ('itemsComponentLabel', 'Component'),
    ' (خدمة)': ('itemsServiceSuffix', ' (service)'),
    'الكمية لكل وحدة': ('itemsQtyPerUnit', 'Quantity per unit'),
    'بوحدة الصنف الأساسية': ('itemsInBaseUnit', 'In the item\'s base '
        'unit'),
    'تكلفة الخدمة (اختياري)': ('itemsServiceCostOptional',
        'Service cost (optional)'),
    'فارغة = بند بيعي ضمن السعر': ('itemsServiceCostEmpty',
        'Empty = a sales line within the price'),
    'إزالة المكوّن': ('itemsRemoveComponent', 'Remove component'),
    'اختَر المكوّن في كل صف — أو أزِل الصف الفارغ': (
        'itemsPickComponentEachRow',
        'Pick the component in each row — or remove the empty row'),
    'المكوّن نفسه لا يتكرر بالوصفة — الصف الواحد بكميته الكلية': (
        'itemsComponentNoDuplicate',
        'The same component does not repeat in a recipe — one row with '
        'its total quantity'),
    'كمية المكوّن موجبة حصراً — والفراغ ليس كمية': (
        'itemsComponentQtyPositive',
        'Component quantity is positive only — and empty is not a '
        'quantity'),
    'تكلفة الخدمة عدد موجب إن أُدخلت — والفراغ بند بيعي': (
        'itemsServiceCostPositive',
        'Service cost is a positive number if entered — empty means a '
        'sales line'),
    'تعذر تجهيز الصورة — {1}{2}': ('itemsImagePrepFailed',
        'Failed to prepare the image — {1}{2}'),
    'الرمز مستخدم للصنف: {1}': ('itemsBarcodeUsedBy',
        'The code is already used by item: {1}'),
    'الرمز مضاف لهذا الصنف مسبقاً': ('itemsBarcodeAlreadyAdded',
        'The code is already added to this item'),
    'سعر مستوى التعبئة عدد موجب إن أُدخل — والفراغ يعني بلا سعر بعد': (
        'itemsPackLevelPricePositive',
        'Packing level price is a positive number if entered — empty '
        'means no price yet'),
    'وحدة قياس أساسية جديدة': ('itemsNewBaseUnit', 'New base unit of '
        'measure'),
    'اسم الوحدة *': ('itemsUnitNameField', 'Unit name *'),
    'اختر أدق تجزئة تقيس بها (غرام لا كيلو)؛ والمطابق حرفياً لوحدة قائمة مرفوض': (
        'itemsUnitNameHint',
        'Pick the finest split you measure with (grams, not kilograms); '
        'and an exact match to an existing unit is rejected'),
    'إلغاء': ('itemsCancelAction', 'Cancel'),
    'إضافة': ('itemsAddAction', 'Add'),
    'بطاقة صنف': ('itemsCardTitle', 'Item card'),
    'بطاقة صنف جديدة': ('itemsNewCardTitle', 'New item card'),
    'حفظ': ('itemsSaveAction', 'Save'),
    'كود الصنف (الأساس)': ('itemsCodeField', 'Item code (base)'),
    'الكود قابل للتعديل — والفواتير مربوطة بمعرفه الخفي لا بالكود': (
        'itemsCodeEditableNote',
        'The code is editable — invoices are bound to its hidden id, not '
        'to the code'),
    'إلزامي — اكتب كودك كما تعرف صنفك': (
        'itemsCodeRequiredNote', 'Mandatory — write your code as you know '
        'your item'),
    'الاسم *': ('itemsNameField', 'Name *'),
    'الاسم إلزامي وحده — والمطابق حرفياً لصنف قائم مرفوض': (
        'itemsNameHint',
        'The name is the only mandatory field — and an exact match to an '
        'existing item is rejected'),
    'التصنيف (اختياري)': ('itemsCategoryOptional',
        'Category (optional)'),
    'أساس الرفع الجماعي للأسعار لاحقاً': (
        'itemsCategoryNote', 'The basis for later bulk price updates'),
    'الوحدة الأساسية *': ('itemsBaseUnitField', 'Base unit *'),
    'لا وحدات بعد — أضف وحدة قياس أولاً': (
        'itemsNoUnitsHint', 'No units yet — add a unit of measure first'),
    'تُخزن بها كل الكميات أعداداً صحيحة حصراً': (
        'itemsBaseUnitIntegersNote',
        'All quantities are stored with it as whole numbers only'),
    'اختر الوحدة': ('itemsPickUnit', 'Pick the unit'),
    'إضافة وحدة قياس': ('itemsAddUnit', 'Add unit of measure'),
    'سعر الشراء': ('itemsPurchasePrice', 'Purchase price'),
    'عدد صحيح بالوحدة الصغرى للعملة — اتركه فارغاً إن لم تحدد سعراً بعد': (
        'itemsPriceMinorIntHint',
        'A whole number in the currency\'s minor unit — leave it empty '
        'if you have not set a price yet'),
    'تعادل {1}': ('itemsEqualsInBase', 'equals {1}'),
    'سعر البيع': ('itemsSalePrice', 'Sale price'),
    'الافتراضي في بنود الفواتير — قابل للتعديل في كل بند': (
        'itemsSalePriceNote',
        'The default in invoice lines — editable per line'),
    'الحد الأدنى (اختياري)': ('itemsMinLevelOptional',
        'Minimum level (optional)'),
    'على السلع حصراً — يظهر ببند المتابعات اليومية إذا نزل المتاح دون الحد': (
        'itemsMinLevelNote',
        'For goods only — shown in the daily follow-up line if available '
        'drops below the level'),
    'مجموعة التعبئة (اختياري)': ('itemsPackGroupOptional',
        'Packing group (optional)'),
    'وحدات التعبئة أعلى الأساسية بعوامل ثابتة — تُدار من زر «مجموعات التعبئة» بشاشة الأصناف': (
        'itemsPackGroupNote',
        'Packing units sit above the base with fixed factors — managed '
        'from the "Packing groups" button in the items screen'),
    'بلا مجموعة تعبئة': ('itemsNoPackGroup', 'No packing group'),
    'آلي': ('itemsAutoBadge', 'Automatic'),
    'الوحدة الصغرى للكتابة والمستويات للقراءة تُشتق بالأساس × العامل': (
        'itemsAutoModeNote',
        'The minor unit is for writing and levels are read-only, derived '
        'as base × factor'),
    'كل خانات الأسعار للكتابة — خانة مستقلة لكل مستوى': (
        'itemsManualModeNote',
        'All price fields are editable — an independent field per '
        'level'),
    'بيع': ('itemsSaleBadge', 'Sale'),
    'شراء': ('itemsPurchaseBadge', 'Purchase'),
    'ليرة سورية (الأساسية)': ('itemsSyrianPoundBase',
        'Syrian pound (base)'),
    'عملة السعر': ('itemsPriceCurrency', 'Price currency'),
    'معبأة بالافتراضية ولا تُحفظ فارغة — التغيير يُفتح مع دفعة العملات': (
        'itemsPriceCurrencyNote',
        'Pre-filled with the default and never saved empty — changing it '
        'opens with the currencies batch'),
    'وصفة المكونات': ('itemsRecipeSection', 'Component recipe'),
    'بيع التجميعي يسحب من رصيده الجاهز أولاً ويكمل النقص بفكك مكوناته بكمياتها — والمكوّن بضاعة أو خدمة حصراً لا تجميعي، وخدمة الوصفة تكلفتها اختيارية (فارغة بند بيعي ضمن السعر وبقيمة تدخل مجموع كلف الوصفة)': (
        'itemsRecipeNote',
        'Selling the composite draws from its ready stock first and '
        'covers the shortfall by exploding its components in their '
        'quantities — and a component is goods or service only, never a '
        'composite, and a recipe service has an optional cost (empty '
        'means a sales line within the price, and a value enters the '
        'recipe\'s total cost)'),
    'إضافة مكوّن': ('itemsAddComponent', 'Add component'),
    'صورة الصنف': ('itemsItemImage', 'Item image'),
    'التقاط أو اختيار يمرّ المحرك الإلزامي تلقائياً: إطار مربع (الصورة كاملة افتراضياً) ثم تصغير وضغط خفيف، ومشتق مصغر لسطور الفواتير — ولا خيار يسكته': (
        'itemsImagePipelineNote',
        'Capture or pick passes the mandatory engine automatically: '
        'square frame (full image by default), then resize and light '
        'compression, plus a small derivative for invoice lines — and no '
        'option to skip it'),
    'التقاط': ('itemsCaptureAction', 'Capture'),
    'من المعرض': ('itemsFromGallery', 'From gallery'),
    'حذف الصورة': ('itemsDeleteImage', 'Delete image'),
    'الباركود': ('itemsBarcodeSection', 'Barcode'),
    'أكثر من رمز للصنف ممكن — والتفرد مضمون. قارئ البلوتوث يكتب في الخانة مباشرة، والمسح بكاميرا الجوال بزره': (
        'itemsBarcodeNote',
        'More than one code per item is possible — uniqueness is '
        'guaranteed. A Bluetooth scanner writes into the field directly, '
        'and mobile-camera scanning has its button'),
    'رمز الباركود': ('itemsBarcodeField', 'Barcode'),
    'اكتب الرمز أو امسحه ثم أضف': ('itemsBarcodeHint',
        'Type the code or scan it, then add'),
    'مسح بالكاميرا': ('itemsScanByCamera', 'Scan by camera'),
    'لا رموز بعد لهذا الصنف': ('itemsNoCodesYet',
        'No codes yet for this item'),
    'حذف الرمز': ('itemsDeleteCode', 'Delete code'),
    'لا رموز بعد — تُحفظ مع الصنف أول مرة': (
        'itemsNoCodesSavedYet',
        'No codes yet — saved with the item on first save'),
    'إزالة الرمز': ('itemsRemoveCode', 'Remove code'),
    'تعطيل الصنف': ('itemsDisableItem', 'Disable item'),
    'إعادة تفعيل الصنف': ('itemsReenableItem', 'Re-enable item'),
    'الاسم إلزامي وحده — أدخل الاسم ثم احفظ': (
        'itemsNameRequiredMsg', 'The name is the only mandatory field — '
        'enter the name then save'),
    'الكود إلزامي — اكتب كود الصنف ثم احفظ': (
        'itemsCodeRequiredMsg', 'The code is mandatory — write the item '
        'code then save'),
    'الكود {1} مستخدم للصنف: {2}': ('itemsCodeUsedBy',
        'The code {1} is used by item: {2}'),
    'الاسم مطابق حرفياً لصنف قائم: {1} — اختر اسماً آخر': (
        'itemsNameMatchesExisting',
        'The name exactly matches an existing item: {1} — choose another '
        'name'),
    'الوحدة الأساسية إلزامية — اختر من القائمة أو أضف وحدة': (
        'itemsBaseUnitRequired',
        'The base unit is mandatory — pick from the list or add a unit'),
    'عملة السعر لا تُحفظ فارغة — أعد اختيار العملة': (
        'itemsCurrencyRequired',
        'The price currency is never saved empty — pick the currency '
        'again'),
    'السعر عدد موجب إن أُدخل — والفراغ يعني بلا سعر بعد': (
        'itemsPricePositive',
        'The price is a positive number if entered — empty means no '
        'price yet'),
    'الاسم يحمل محارف تحكم غير مرئية — أعد كتابته بلا لصق خارجي': (
        'itemsNameControlChars',
        'The name carries invisible control characters — rewrite it '
        'without external pasting'),
    'الكود {1} يقبل الحروف والأرقام و - _ . حصراً — بلا مسافات ولا رموز أخرى': (
        'itemsCodeCharset',
        'The code {1} accepts letters, digits, and - _ . only — no '
        'spaces or other symbols'),
    'اسم الوحدة إلزامي': ('itemsUnitNameRequired',
        'Unit name is mandatory'),
    'الاسم مطابق حرفياً لوحدة قائمة: {1} — اختر اسماً آخر': (
        'itemsUnitNameMatchesExisting',
        'The name exactly matches an existing unit: {1} — choose '
        'another name'),
    'حُفظ القالب: {1}': ('importTemplateSaved', 'Template saved: {1}'),
    'قالب استيراد {1} — دِقَّة': ('importTemplateTitle',
        'Import template {1} — Diqqah'),
    'تعذر إخراج القالب — {1}{2}': ('importTemplateWriteFailed',
        'Failed to write the template — {1}{2}'),
    'تعذر فتح منتقي الملفات — {1}{2}': ('importPickerFailed',
        'Failed to open the file picker — {1}{2}'),
    'تعذر تحليل الملف — {1}{2}': ('importParseFailed',
        'Failed to parse the file — {1}{2}'),
    'بلا سقف': ('importNoCeiling', 'No ceiling'),
    '{1} — {2} — {3} — {4} — شراء {5} — بيع {6}': (
        'importItemRow', '{1} — {2} — {3} — {4} — purchase {5} — sale '
        '{6}'),
    'عميل': ('importPartyCustomer', 'Customer'),
    'مورد': ('importPartySupplier', 'Supplier'),
    ' (سعر {1})': ('importPriceSuffix', ' (price {1})'),
    'ذمم': ('importBalancesTab', 'Balances'),
    'مخزون': ('importStockTab', 'Stock'),
    'نقد': ('importCashTab', 'Cash'),
    ' (كمية {1})': ('importQtySuffix', ' (qty {1})'),
    'نافذة التراجع مفتوحة': ('importUndoWindowOpen',
        'Undo window is open'),
    'الاستيراد كتابة ستغلق نافذة التراجع عن الاستعادة — فلا زر تراجع بعده. متابعة الاستيراد؟': (
        'importUndoWindowCloseWarning',
        'Importing is a write that closes the restore undo window — no '
        'undo button afterwards. Continue importing?'),
    'تراجع': ('importBackOut', 'Back out'),
    'متابعة الاستيراد': ('importProceed', 'Proceed with import'),
    'لا اعتماد بلا نسخة حدثية — إنشاء النسخة قبل الاستيراد فشل. راجع مجلد النسخ ثم أعد المحاولة.': (
        'importEventSnapshotFailed',
        'No approval without an event snapshot — creating the snapshot '
        'before import failed. Check the backups folder then try again.'),
    'فشل تنفيذ الاستيراد ولم يُكتب شيء — {1}\nأعِد المعاينة ثم اعتمد من جديد.{2}': (
        'importExecutionFailed',
        'Import execution failed and nothing was written — {1}\nRedo the '
        'preview then approve again.{2}'),
    'تعذر الاستيراد — {1}{2}': ('importFailed', 'Import failed — '
        '{1}{2}'),
    'أُتمّ استيراد الأرصدة الافتتاحية': (
        'importOpeningDone', 'Opening balances import completed'),
    '{1}{2}أطراف: {3} — أصناف: {4} — وحدات: {5} — صناديق: {6}\nوسُجّل حدث الاستيراد والنسخة الحدثية باسمه.': (
        'importOpeningSummary',
        '{1}{2}parties: {3} — items: {4} — units: {5} — cashboxes: '
        '{6}\nAnd the import event and its event snapshot were logged '
        'under its name.'),
    'قيد رقم {1} — ': ('importJournalEntryPrefix',
        'Journal entry no. {1} — '),
    'إذن إدخال رقم {1} — ': ('importDepositPermitPrefix',
        'Deposit permit no. {1} — '),
    'ميزان المراجعة': ('importTrialBalance', 'Trial balance'),
    'ميزان المراجعة بعد الافتتاحي': (
        'importTrialBalanceAfter', 'Trial balance after the opening'),
    'مجموع المدين: {1}\nمجموع الدائن: {2}\n{3}': (
        'importBalanceTotals', 'Total debit: {1}\nTotal credit: {2}\n'
        '{3}'),
    'الميزان متوازن — بالمحرك وبهذا العرض معاً.': (
        'importBalancedOk',
        'The balance balances — by the engine and in this view alike.'),
    'الميزان غير متوازن — راجع الدفتر فوراً.': (
        'importUnbalanced', 'The balance does not balance — review the '
        'ledger immediately.'),
    'حسناً': ('importOkAction', 'OK'),
    'تعذر عرض ميزان المراجعة — {1}{2}': (
        'importTrialBalanceFailed',
        'Failed to show the trial balance — {1}{2}'),
    'أُتمّ الاستيراد': ('importDone', 'Import completed'),
    'جديد: {1} — محْدَث: {2} — متخطى: {3}\nوسُجّل حدث الاستيراد والنسخة الحدثية باسمه.': (
        'importDoneSummary',
        'new: {1} — updated: {2} — skipped: {3}\nAnd the import event '
        'and its event snapshot were logged under its name.'),
    'تعذر إخراج التقرير — {1}{2}': ('importReportWriteFailed',
        'Failed to write the report — {1}{2}'),
    'استيراد البيانات': ('importTitle', 'Data import'),
    'استيراد بيانات الانتقال على القوالب المعتمدة — CSV بترميز UTF-8، وكل-أو-لا شيء، وقبله نسخة حدثية تلقائية.': (
        'importIntro',
        'Transition data import on approved templates — CSV in UTF-8 '
        'encoding, all-or-nothing, preceded by an automatic event '
        'snapshot.'),
    'ما لا يُستورد بهذا المسار (صراحة كاملة)': (
        'importNotImportedHeading',
        'What is not imported through this path (full clarity)'),
    '• دليل الحسابات: إعداد ثابت يدوياً من شاشة الدفتر لا كوداً.': (
        'importNoChartNote',
        '• Chart of accounts: a fixed setup entered manually from the '
        'ledger screen, not code.'),
    '• تاريخ الحركات الكامل: هذا استيراد أرصدة لا ترحيل تاريخي — الأرصدة أول المدة حصراً.': (
        'importNoHistoryNote',
        '• Full transaction history: this is a balances import, not '
        'historical posting — balances at the start of the period only.'),
    '• المؤجل بقراره: ربط الأعمدة اليدوي وصيغة xlsx والمعالجات الخاصة.': (
        'importDeferredNote',
        '• Deferred by decision: manual column mapping, the xlsx format, '
        'and special processors.'),
    'اصطلاح الإشارات: سالب رصيد العميل رصيد دائن وسالب رصيد المورد مدين — مشروع بتحذير مراجعة بالعاينة لا رفض، والصفر لا يُستورد.': (
        'importSignConvention',
        'Sign convention: a negative customer balance is a credit '
        'balance and a negative supplier balance is a debit — accepted '
        'with a review warning in the preview rather than rejection, '
        'and zero is not imported.'),
    'الأطراف': ('importPartiesTab', 'Parties'),
    'الأصناف': ('importItemsTab', 'Items'),
    'أرصدة الذمم': ('importPayableBalances', 'Payable balances'),
    'الافتتاحي الكامل': ('importFullOpening', 'Full opening'),
    'كميات المخزون': ('importStockQuantities', 'Stock quantities'),
    'تاريخ القيد الافتتاحي (YYYY-MM-DD)': (
        'importOpeningDateHint', 'Opening entry date (YYYY-MM-DD)'),
    'افتراضه بداية أقدم فترة مفتوحة — والافتتاحي أول مستند مرحّل فأسبق من كل مرحّل.': (
        'importOpeningDateNote',
        'Its default is the start of the oldest open period — and the '
        'opening is the first posted document, earlier than anything '
        'posted.'),
    'تنزيل قالب فارغ': ('importDownloadBlank',
        'Download a blank template'),
    'اختيار ملف CSV': ('importPickCsv', 'Pick a CSV file'),
    'اكتُشف فاصل منقوطة، قُرئ به — وسيُسجل بحدث الاستيراد.': (
        'importSemicolonNote',
        'A semicolon separator was detected and read with — and will be '
        'logged with the import event.'),
    'الملف كبير — قد يستغرق الاستيراد وقتاً فلا تغلق الشاشة حتى ينتهي.': (
        'importLargeFileNote',
        'The file is large — the import may take a while, so keep the '
        'screen open until it finishes.'),
    'الملف: {1} — {2} صف': ('importFileLine', 'File: {1} — {2} rows'),
    'جديد': ('importNewBadge', 'New'),
    'موجود': ('importExistingBadge', 'Existing'),
    'أخطاء': ('importErrorsTab', 'Errors'),
    'وحدات تُنشأ': ('importUnitsCreated', 'Units to be created'),
    'صناديق تُفتح': ('importCashboxesOpened',
        'Cashboxes to be opened'),
    'تحذيرات مراجعة (لا تمنع الاعتماد)': (
        'importReviewWarnings', 'Review warnings (do not block '
        'approval)'),
    '… و{1} تحذيراً آخر': ('importMoreWarnings',
        '… and {1} more warning(s)'),
    'توازن الافتتاحي (بالأساسية)': (
        'importOpeningBalanceCheck', 'Opening balance (in base)'),
    'مدين: {1}': ('importDebitLine', 'Debit: {1}'),
    'دائن: {1}': ('importCreditLine', 'Credit: {1}'),
    'مقابل الإذن: 43 «إيرادات أخرى» — الافتراضي القابل للتغيير من المفعّل': (
        'importPermitCounter',
        'Against the permit: 43 "Other revenues" — the default, '
        'changeable by the enabler'),
    'مقابل 332: {1} {2}': ('importVs332', 'Against 332: {1} {2}'),
    'دائناً': ('importAsCredit', 'as credit'),
    'مديناً': ('importAsDebit', 'as debit'),
    'إذن الإدخال بقيمه: {1}': ('importDepositPermitValues',
        'Deposit permit with its values: {1}'),
    '{1}: {2} (بعملة المستند)': ('importDocCurrencyLine',
        '{1}: {2} (in document currency)'),
    'الأخطاء ({1}) — الرفض كلي: لا اعتماد بأي خطأ': (
        'importErrorsHeading',
        'Errors ({1}) — rejection is total: no approval with any error'),
    '• صف {1}{2}{3} ({4}): {5}': ('importErrorRow',
        '• row {1}{2}{3} ({4}): {5}'),
    ' عمود {1}': ('importColumnSuffix', ' column {1}'),
    '… و{1} خطأ أخرى بالتقرير': ('importMoreErrors',
        '… and {1} more error(s) in the report'),
    'تقرير أخطاء الاستيراد': ('importErrorsReport',
        'Import errors report'),
    'تنزيل تقرير الأخطاء (CSV)': ('importDownloadErrorsCsv',
        'Download errors report (CSV)'),
    'تقرير فروق الافتتاحي': ('importDifferencesReport',
        'Opening differences report'),
    'تنزيل تقرير الفروق ({1}) — CSV': (
        'importDownloadDifferencesCsv',
        'Download differences report ({1}) — CSV'),
    'معاينة أول {1} صف:': ('importPreviewFirstRows',
        'Preview of the first {1} row(s):'),
    'اعتماد الأرصدة الافتتاحية (نسخة حدثية ثم معاملة واحدة ثم ميزان المراجعة)': (
        'importApproveOpening',
        'Approve opening balances (event snapshot, then a single '
        'transaction, then the trial balance)'),
    'سياسة الموجود': ('importExistingPolicy', 'Existing policy'),
    'إضافة جديد — الموجود يُتخطى والجديد يُنشأ (الافتراضي)': (
        'importPolicyAddNew',
        'Add new — existing is skipped and new is created (default)'),
    'تحديث الموجود — وصفيفات فقطفي النسخة الأولى: الاسم والسعر': (
        'importPolicyUpdate',
        'Update existing — with only the fields in the first version: '
        'name and price'),
    'تقرير فروق التحديث': ('importUpdateDiffsReport',
        'Update differences report'),
    'اعتماد الاستيراد (نسخة حدثية ثم معاملة واحدة)': (
        'importApproveImport',
        'Approve import (event snapshot, then a single transaction)'),
    'فُتحت جلسة الجرد — عدّ كل الأسطر ثم رحّلها': (
        'stockCountSessionOpened',
        'Counting session opened — count every row then post it'),
    'عدّة السطر «{1}» ليست رقماً صحيحاً — صفر أو أكثر': (
        'stockCountQtyNotInt',
        'Row count "{1}" is not a whole number — zero or more'),
    'لا عدّة محفوظة — أدخل عدّ سطراً واحداً على الأقل': (
        'stockCountNothingSaved',
        'No count saved — enter at least one row count'),
    'حُفظت عدّات {1} سطراً — الفرق يُحسم لحظة الترحيل': (
        'stockCountSaved', 'Counts for {1} row(s) saved — the difference '
        'is settled at posting time'),
    ' ؟': ('stockCountQuestionMark', ' ?'),
    '؟': ('stockCountQuestionAlone', '?'),
    'ترحيل جلسة الجرد': ('stockCountPostTitle', 'Post the counting '
        'session'),
    'لم يُعدّ {1} سطراً — الترحيل يرفض (لا تسوية جزئية)': (
        'stockCountUncountedRows',
        '{1} row(s) uncounted — posting is rejected (no partial '
        'settlement)'),
    'لا فروقات — ترحيل بلا قيد': ('stockCountNoDifferences',
        'No differences — posting with no journal entry'),
    'ستُسوّى الفروقات التالية ضد الأرصدة الآنية:': (
        'stockCountSettleIntro',
        'The following differences will be settled against current '
        'balances:'),
    '• {1}: النظام {2} / المعدود {3} — الفرق {4}': (
        'stockCountDiffRow',
        '• {1}: system {2} / counted {3} — difference {4}'),
    'رجوع للتعديل': ('stockCountBackToEdit', 'Back to editing'),
    'ترحيل': ('stockCountPostAction', 'Post'),
    'رُحّلت جلسة الجرد {1} — الأرصدة تطابق الواقع المعدود والقيد بميزان الدفتر': (
        'stockCountPostedDone',
        'Counting session {1} posted — balances match the counted '
        'reality and the entry balances with the ledger'),
    'إلغاء جلسة الجرد': ('stockCountCancelTitle',
        'Cancel the counting session'),
    'تُلغى الجلسة {1} وتُحذف بعدّاتها بلا أثر — فلم يُرحَّل منها شيء، ويستطيع المستودع جلسة جديدة بعد الإلغاء. هل تؤكد؟': (
        'stockCountCancelBody',
        'Session {1} will be cancelled and its counts deleted with no '
        'trace — nothing was posted from it, and the warehouse can '
        'start a new session after cancellation. Confirm?'),
    'رجوع': ('stockCountBackAction', 'Back'),
    'إلغاء الجلسة': ('stockCountCancelAction', 'Cancel session'),
    'أُلغيت جلسة الجرد {1} — بلا أثر قيدي ولا مخزني': (
        'stockCountCancelledDone',
        'Counting session {1} cancelled — no ledger or stock effect'),
    'الجلسة {1}': ('stockCountSessionLabel', 'Session {1}'),
    'مرحّلة': ('stockCountPostedBadge', 'Posted'),
    'جارٍ': ('stockCountActiveBadge', 'Active'),
    'بلا عدّ بعد': ('stockCountNotCountedYet', 'Not counted yet'),
    'المعدود {1} (بالمستوى) = {2}': ('stockCountCountedLevelEq',
        'Counted {1} (at level) = {2}'),
    'النظام {1} / المعدود {2} — {3} بقيمة {4}': (
        'stockCountSystemVsCounted', 'System {1} / counted {2} — {3} '
        'valued at {4}'),
    'إغلاق': ('stockCountCloseBadge', 'Close'),
    'عجز': ('stockCountShortageWord', 'Shortage'),
    'زيادة': ('stockCountSurplusWord', 'Surplus'),
    'بلا فرق': ('stockCountNoDifference', 'No difference'),
    'جرد المخزون': ('stockCountTitle', 'Stock counting'),
    'جلسة جرد جديدة': ('stockCountNewSession', 'New counting session'),
    'الجلسة {1} — جارٍ': ('stockCountSessionActive',
        'Session {1} — active'),
    'عدّ كل الأسطر — الصفر يعني «الرف فارغ»': (
        'stockCountCountAllHint',
        'Count every row — zero means "shelf empty"'),
    'بالنظام: {1}': ('stockCountSystemQty', 'In system: {1}'),
    'المعدود': ('stockCountCountedLabel', 'Counted'),
    'وحدة العدّ': ('stockCountCountUnit', 'Count unit'),
    'الأساسية أو مستوى مجموعة الصنف': (
        'stockCountUnitHint', 'The base or the item\'s group level'),
    'الأساسية': ('stockCountBaseUnit', 'Base'),
    'المكافئ بالأساسية: {1}': ('stockCountBaseEquivalent',
        'Base equivalent: {1}'),
    'حفظ العدّ': ('stockCountSaveAction', 'Save count'),
    'صنف وجدناه': ('stockCountItemFound', 'item(s) found'),
    'ترحيل الجلسة': ('stockCountPostSession', 'Post the session'),
    'سجل جلسات الجرد': ('stockCountSessionsLog',
        'Counting sessions log'),
    'لا جلسات بعد': ('stockCountNoSessions', 'No sessions yet'),
    '{1} — {2}/{3} معدود — عجز {4} وزيادة {5}': (
        'stockCountSessionSummary',
        '{1} — {2}/{3} counted — shortage {4} and surplus {5}'),
    'بلا عدّ': ('stockCountNoCount', 'No count'),
    'مطابق': ('stockCountMatches', 'Matches'),
    'عجز {1}': ('stockCountShortageOf', 'Shortage {1}'),
    'زيادة {1}': ('stockCountSurplusOf', 'Surplus {1}'),
    'اختر المستودع أولاً': ('stockCountPickWarehouseFirst',
        'Pick the warehouse first'),
    'نطاق «مجموعة تصنيف» يطلب التصنيف أولاً': (
        'stockCountScopeNeedsCategory',
        'The "category group" scope requires the category first'),
    'المستودع': ('stockCountWarehouseLabel', 'Warehouse'),
    'كل الأصناف': ('stockCountAllItems', 'All items'),
    'مجموعة تصنيف': ('stockCountCategoryGroup', 'Category group'),
    'التصنيف': ('stockCountCategoryLabel', 'Category'),
    'تاريخ الجلسة (YYYY-MM-DD)': ('stockCountDateHint',
        'Session date (YYYY-MM-DD)'),
    'إلغاء': ('stockCountCancelShort', 'Cancel'),
    'فتح الجلسة': ('stockCountOpenSession', 'Open session'),
    'اختر الصنف أولاً': ('stockCountPickItemFirst',
        'Pick the item first'),
    'عدّة الصنف الموجود فعلاً موجبة حصراً': (
        'stockCountExistingQtyPositive',
        'An already-present item count is positive only'),
    'الصنف': ('stockCountItemLabel', 'Item'),
    'العدّة الموجودة': ('stockCountExistingQty', 'Existing count'),
    'أضف للجلسة': ('stockCountAddToSession', 'Add to session'),
    'فشل النسخ الاحتياطي: {1} — راجع كتالوج النسخ بالإعدادات': (
        'homeBackupFailedWithDetails',
        'Backup failed: {1} — review the backups catalog in settings'),
    'التفاصيل': ('homeDetailsAction', 'Details'),
    'الفحص الافتتاحي وجد {1} خرقاً للثوابت — راجع الإعدادات ← فحص الثوابت': (
        'homeConstantsViolations',
        'The opening check found {1} constant violation(s) — see Settings '
        '← constants check'),
    'إغلاق': ('homeCloseAction', 'Close'),
    'لم تُنشأ نسخة احتياطية منذ 30 يوماً على الأقل — بياناتك بلا حماية، انسخ الآن': (
        'homeBackupOverdue',
        'No backup created in at least 30 days — your data is '
        'unprotected, back up now'),
    'نسخ الآن': ('homeBackupNow', 'Back up now'),
    'صور الأصناف تغيرت ولم تدخل أي نسخة حديثة تضم المرفقات — أنشئ نسخة مع المرفقات': (
        'homeImagesUnbacked',
        'Item images changed and no recent backup includes attachments — '
        'create a backup with attachments'),
    'نسخ': ('homeBackupShort', 'Back up'),
    'المبيعات': ('homeSalesNav', 'Sales'),
    'فواتير البيع ومردودها بفلتر جهتهما': (
        'homeSalesNavDesc', 'Sales invoices and their returns with a '
        'counterparty filter'),
    'المشتريات': ('homePurchasesNav', 'Purchases'),
    'فواتير الشراء ومردودها بفلتر جهتهما': (
        'homePurchasesNavDesc', 'Purchase invoices and their returns with '
        'a counterparty filter'),
    'الأطراف': ('homePartiesNav', 'Parties'),
    'بطاقة الأطراف والبحث الجامع': (
        'homePartiesNavDesc', 'The parties card and unified search'),
    'الأصناف': ('homeItemsNav', 'Items'),
    'بطاقة الصنف والوحدات الأساسية': (
        'homeItemsNavDesc', 'The item card and base units'),
    'الوحدات': ('homeUnitsNav', 'Units'),
    'مجموعات التعبئة وأسعارها ولقطة الوحدة بالفواتير': (
        'homeUnitsNavDesc', 'Packing groups and their prices and the unit '
        'snapshot in invoices'),
    'المستودعات': ('homeWarehousesNav', 'Warehouses'),
    'الإدارة والتحويل بين المستودعات': (
        'homeWarehousesNavDesc', 'Management and transfer between '
        'warehouses'),
    'السندات': ('homeVouchersNav', 'Vouchers'),
    'قبض وصرف وتحويل وتسوية': (
        'homeVouchersNavDesc', 'Receipt, payment, transfer, and '
        'adjustment'),
    'متابعة التسليم': ('homeDeliveryNav', 'Delivery follow-up'),
    'أسطر البيع غير المستلمة والمورد المسؤول': (
        'homeDeliveryNavDesc', 'Undelivered sales lines and the '
        'responsible supplier'),
    'الطلبات': ('homeOrdersNav', 'Orders'),
    'أوامر البيع والشراء والتحويل لفاتورة': (
        'homeOrdersNavDesc', 'Sales and purchase orders and conversion '
        'to invoice'),
    'الذمم': ('homePayablesNav', 'Balances'),
    'أرصدة الأطراف وأعمارها وكشف حساب كل طرف': (
        'homePayablesNavDesc', 'Party balances and their ages and each '
        'party\'s statement'),
    'الصناديق': ('homeCashboxesNav', 'Cashboxes'),
    'القائمة وإنشاء الحساب الآلي': (
        'homeCashboxesNavDesc', 'The list and automatic account creation'),
    'الدفتر المحاسبي': ('homeLedgerNav', 'Accounting ledger'),
    'دليل الحسابات وكشف حساب كل حساب (الإصدار 1 — الأساس)': (
        'homeLedgerNavDesc', 'The chart of accounts and each account\'s '
        'statement (version 1 — the base)'),
    'العملات': ('homeCurrenciesNav', 'Currencies'),
    'تعدد العملات وأسعار الصرف اليومية': (
        'homeCurrenciesNavDesc', 'Multiple currencies and daily exchange '
        'rates'),
    'الصلاحيات': ('homeRolesNav', 'Permissions'),
    'الأدوار وأذوناتها والمستخدمون': (
        'homeRolesNavDesc', 'Roles and their permissions and users'),
    'التقارير اليومية': ('homeReportsNav', 'Daily reports'),
    'التقارير الست والفترات والإقفال': (
        'homeReportsNavDesc', 'The six reports and periods and closing'),
    'المتابعات': ('homeFollowupsNav', 'Follow-ups'),
    'متابعات الانتقال والافتتاح والتخزين': (
        'homeFollowupsNavDesc', 'Transition, opening, and storage '
        'follow-ups'),
    'المزامنة': ('homeSyncNav', 'Sync'),
    'رمز الانضمام وسجل الأجهزة وحالة الأرشفة السحابية': (
        'homeSyncNavDesc', 'The join code, device log, and cloud '
        'archiving state'),
    'الإعدادات': ('homeSettingsNav', 'Settings'),
    'النسخ الاحتياطي والاستعادة وفحص الثوابت': (
        'homeSettingsNavDesc', 'Backup, restore, and the constants '
        'check'),
    'المستخدمون': ('homeUsersNav', 'Users'),
    'إنشاء المستخدمين وحالتهم وتعطيلهم': (
        'homeUsersNavDesc', 'Creating users and their status and '
        'disabling them'),
    'تنبيهات أخرى: {1}': ('homeMoreAlerts', 'Other alerts: {1}'),
    'عرض': ('homeViewAction', 'View'),
    'التنبيهات': ('homeAlertsTitle', 'Alerts'),
    'الوصول السريع أربعة كحدٍّ أقصى — ألغِ واحداً أولاً': (
        'homeQuickAccessFull',
        'Quick access holds four at most — remove one first'),
    'ثُبّت في الوصول السريع': ('homePinnedToQuickAccess',
        'Pinned to quick access'),
    'أُلغي التثبيت': ('homeUnpinned', 'Unpinned'),
    'الوصول السريع': ('homeQuickAccess', 'Quick access'),
    'اضغط مطولاً على أي بلاطة لتثبيتها هنا — الحد أربعة': (
        'homeQuickAccessHint',
        'Long-press any tile to pin it here — limit is four'),
    'بلا دور': ('homeNoRole', 'No role'),
    'تنبيه: الفحص الافتتاحي للثوابت وجد {1} خرقاً — راجع بطاقة «فحص الثوابت» في الإعدادات': (
        'homeConstantsAlert',
        'Alert: the opening constants check found {1} violation(s) — see '
        'the "constants check" card in settings'),
    'دِقَّة': ('homeAppWord', 'Diqqah'),
    'الجلسة': ('homeSessionSection', 'Session'),
    'قفل الجلسة': ('homeLockSession', 'Lock session'),
    'تبديل المستخدم': ('homeSwitchUser', 'Switch user'),
    'خروج': ('homeSignOut', 'Sign out'),
    'متابعات نشطة': ('homeActiveFollowups', 'Active follow-ups'),
    'أصناف تحت الحد الأدنى': ('homeItemsBelowMin',
        'Items below minimum'),
    'أطراف فوق سقفها المبلغي': ('homePartiesOverCeiling',
        'Parties over their amount ceiling'),
    'أطراف تجاوزت مدة السداد': ('homePartiesOverdue',
        'Parties past their payment term'),
    'نبض العمل': ('homePulseTitle', 'Business pulse'),
    'معطلة — متاح في {1}': ('homeNavDisabledUntil',
        'Disabled — available in {1}'),
    'الصنف: {1}': ('drillItemOf', 'Item: {1}'),
    'بطاقة الصنف — فتح للتعديل': ('drillItemCardEdit',
        'Item card — open for editing'),
    'حركة المادة': ('drillItemMovement', 'Item movement'),
    'مبيعاته — معزولة على الصنف': ('drillHisSales',
        'its sales — isolated to the item'),
    'مشترياته — معزولة على الصنف': ('drillHisPurchases',
        'its purchases — isolated to the item'),
    'رصيده في المخزون': ('drillItsStockBalance', 'its stock balance'),
    'الطرف: {1}': ('drillPartyOf', 'Party: {1}'),
    'بطاقة الطرف — فتح للتعديل': ('drillPartyCardEdit',
        'Party card — open for editing'),
    'فواتيره': ('drillHisInvoices', 'its invoices'),
    'سنداته': ('drillHisVouchers', 'its vouchers'),
    'كشف حسابه': ('drillHisStatement', 'its statement'),
    'كشف حساب': ('drillStatementTitle', 'Statement'),
    'مجموع المدين {1} — مجموع الدائن {2}': ('drillTotalsLine',
        'Total debit {1} — total credit {2}'),
    'الرصيد النهائي {1}': ('drillClosingBalanceOf',
        'Closing balance {1}'),
    'كشف حساب {1} {2}': ('drillStatementOf', 'Statement {1} {2}'),
    'القيد': ('drillEntryLabel', 'Entry'),
    'مدين': ('drillDebitLabel', 'Debit'),
    'دائن': ('drillCreditLabel', 'Credit'),
    'الرصيد': ('drillBalanceLabel', 'Balance'),
    'مجموع المدين': ('drillTotalDebit', 'Total debit'),
    'مجموع الدائن': ('drillTotalCredit', 'Total credit'),
    'الرصيد النهائي': ('drillClosingBalance', 'Closing balance'),
    'لا قيود على هذا الحساب': ('drillNoEntriesAccount',
        'No entries on this account'),
    'مدين {1} · دائن {2}': ('drillDebitCreditLine',
        'debit {1} · credit {2}'),
    'الرصيد {1}': ('drillBalanceOf', 'Balance {1}'),
    'كشف حساب الطرف': ('drillPartyStatementTitle',
        'Party statement'),
    'الصافي النهائي {1} — موجب: هم يدينون لنا وسالب: نحن مدينون لهم': (
        'drillNetFinalNote',
        'Final net {1} — positive: they owe us, negative: we owe them'),
    'تجاوز حد الائتمان': ('drillCreditLimitExceeded',
        'Credit limit exceeded'),
    'الصافي {1} يتجاوز الحد المسموح {2} بفائض {3} — التنبيه إرشاد لا منع': (
        'drillNetOverLimit',
        'Net {1} exceeds the allowed limit {2} by a surplus of {3} — the '
        'alert is guidance, not a block'),
    'كشف حساب الطرف {1}': ('drillPartyStatementOf',
        'Statement of party {1}'),
    'الحساب': ('drillAccountLabel', 'Account'),
    'الصافي': ('drillNetLabel', 'Net'),
    'الصافي النهائي (مدين − دائن)': ('drillNetFinalFormula',
        'Final net (debit − credit)'),
    'لا قيود على هذا الطرف': ('drillNoEntriesParty',
        'No entries on this party'),
    '{1} · {2} · حساب {3}': ('drillRowSummary',
        '{1} · {2} · account {3}'),
    'الصافي {1}': ('drillNetOf', 'Net {1}'),
    'حركة المادة {1}': ('drillItemMovementOf', 'Item movement {1}'),
    'المستند': ('drillDocumentLabel', 'Document'),
    'القيمة': ('drillValueLabel', 'Value'),
    'دخول': ('drillInbound', 'In'),
    'خروج': ('drillOutbound', 'Out'),
    'لا حركة لهذا الصنف': ('drillNoMovementItem',
        'No movement for this item'),
    'فواتير {1}': ('drillInvoicesOf', 'Invoices of {1}'),
    'لا فواتير لهذا الطرف': ('drillNoInvoicesParty',
        'No invoices for this party'),
    'سندات {1}': ('drillVouchersOf', 'Vouchers of {1}'),
    'لا سندات لهذا الطرف': ('drillNoVouchersParty',
        'No vouchers for this party'),
    'إقفال الفترة {1} → {2}': ('periodsCloseConfirm',
        'Close period {1} → {2}'),
    'لا مسودات مفتوحة في هذه الفترة — الإقفال يجمد كل ما فيها إلى الأبد.': (
        'periodsNoOpenDrafts',
        'No open drafts in this period — closing freezes everything in '
        'it forever.'),
    'في الفترة {1} مسودة غير محسومة:': ('periodsUndecidedDraft',
        'In period {1} an undecided draft:'),
    'أكّد تركها معلقة لا تُرحَّل حتى الفك': (
        'periodsLeavePendingHint',
        'Confirm leaving it pending, unposted until reopening'),
    'أُقفلت الفترة {1} → {2} — وما فيها مثبّت لا حركة تعود إليه': (
        'periodsClosedDone',
        'Period {1} → {2} closed — everything in it is fixed with no '
        'movement returning to it'),
    '؛ ': ('periodsJoinSemicolon', '; '),
    'إقفال الفترة': ('periodsCloseTitle', 'Close period'),
    'فك إقفال الفترة {1} → {2}': ('periodsReopenConfirm',
        'Reopen period {1} → {2}'),
    'سبب الفك (إلزامي)': ('periodsReopenReason', 'Reopening reason '
        '(mandatory)'),
    'يوثق في سجل الأحداث بلقطة «لماذا فُتح»': (
        'periodsReopenReasonHint',
        'Documented in the event log with a "why it was reopened" '
        'snapshot'),
    'فك الإقفال طارئ بسبب نصي إلزامي — اكتب سبب الفك ولا يفتح بلا سبب': (
        'periodsReopenNote',
        'Reopening is an emergency act with a mandatory textual reason — '
        'write the reopening reason; it does not open without one'),
    'فُتحت الفترة {1} → {2} — والسبب موثق في سجل الأحداث': (
        'periodsReopenedDone',
        'Period {1} → {2} reopened — and the reason is documented in the '
        'event log'),
    'فتح الفترة': ('periodsReopenTitle', 'Reopen period'),
    'الفترات والإقفال': ('periodsTitle', 'Periods and closing'),
    'الإقفال السنوي': ('periodsYearlyClose', 'Yearly closing'),
    'الإقفال صلاحية مدير حصراً — والفك طارئ لأن سببه نصي إلزامي يوثق في السجل. المسودات المعلقة فوق المقفلة لا تُرحَّل حتى الفك.': (
        'periodsPermissionsNote',
        'Closing is a manager-only permission — and reopening is an '
        'emergency act because its reason is a mandatory text documented '
        'in the log. Drafts pending above a closed period are not posted '
        'until reopening.'),
    'فترة {1} → {2}': ('periodsRange', 'period {1} → {2}'),
    'مفتوحة': ('periodsOpenBadge', 'Open'),
    'مقفلة': ('periodsClosedBadge', 'Closed'),
    'إقفال': ('periodsCloseAction', 'Close'),
    'فك الإقفال': ('periodsReopenAction', 'Reopen'),
    'تعذرت النسخة الحدثية قبل الإقفال — الإقفال يمضي ومركز النسخ سجل العطل بشارة حمراء': (
        'periodsSnapshotFailedNote',
        'The event snapshot before closing failed — closing proceeds and '
        'the backup center logs the failure with a red badge'),
    'أُقفلت السنة {1} — صافيها {2} {3} وحدة صغرى، وقيودها {4} إغلاقية و{5}، والبذرة {6} بفتراتها المفتوحة. السنة المقفلة لا ترحيل فيها أبداً': (
        'periodsYearClosedDone',
        'Year {1} closed — its net {2} {3} in minor units, its entries '
        '{4} closing and {5}, and the seed {6} with its open periods. A '
        'closed year never takes posting'),
    'ربح': ('periodsProfitWord', 'Profit'),
    'خسارة': ('periodsLossWord', 'Loss'),
    'بلا افتتاحية': ('periodsNoOpening', 'No opening'),
    'افتتاحية': ('periodsHasOpening', 'Opening'),
    'نسخة سنوية دائمة': ('periodsYearlySnapshot', 'Permanent yearly '
        'snapshot'),
    'أُنشئت النسخة السنوية للسنة {1} (بيانات مع المرفقات) ولا تُحذف آلياً أبداً.\nانقلها الآن خارج الجهاز من شاشة كتالوج النسخ — هي النسخة الأرشيفية الوحيدة للسنة المقفلة.': (
        'periodsYearlySnapshotDone',
        'The yearly snapshot for year {1} was created (data with '
        'attachments) and is never auto-deleted.\nMove it off the device '
        'now from the backups catalog screen — it is the only archival '
        'snapshot of the closed year.'),
    'تم': ('periodsDoneAction', 'Done'),
    'سنة {1} ({2} → {3})': ('periodsYearRange',
        'year {1} ({2} → {3})'),
    'الحالة: مقفلة — الإقفال مرة واحدة': (
        'periodsStateClosedOnce', 'State: closed — closing happens once'),
    'الحالة: مفتوحة · الفترات: {1} منها {2} مفتوحة': (
        'periodsStateOpen', 'State: open · periods: {1} of which {2} '
        'open'),
    'الميزان متوازن ✓': ('periodsBalancedOk',
        'The balance balances ✓'),
    'الميزان غير متوازن — راجع فوراً!': (
        'periodsUnbalanced', 'The balance does not balance — review '
        'immediately!'),
    'مدين {1} · دائن {2}': ('periodsDebitCreditLine',
        'debit {1} · credit {2}'),
    'النتيجة قبلية': ('periodsResultIsPreliminary',
        'The result is preliminary'),
    'ربح {1} وحدة صغرى — ينتقل 332 مديناً / 331 دائناً': (
        'periodsProfitPosting', 'Profit {1} in minor units — transfers '
        '332 as debit / 331 as credit'),
    'خسارة {1} وحدة صغرى — بالعكس 331 مديناً / 332 دائناً': (
        'periodsLossPosting', 'Loss {1} in minor units — the reverse, '
        '331 as debit / 332 as credit'),
    'الإيرادات {1} · المصروفات {2} · أسطر الإغلاق {3} · الافتتاحية {4} سطراً': (
        'periodsYearSummary',
        'Revenues {1} · expenses {2} · closing lines {3} · opening {4} '
        'line(s)'),
    'أكّد الإقفال السنوي — قيودُ الإغلاق تُرحَّل بتاريخ نهاية السنة وتُبذر السنة التالية بافتتاحيتها، والسنة المقفلة لا ترحيل فيها أبداً': (
        'periodsYearlyCloseConfirm',
        'Confirm the yearly closing — closing entries are posted at the '
        'year-end date and the next year is seeded with its opening, and '
        'a closed year never takes posting'),
    'ترحيل الإقفال السنوي': ('periodsYearlyCloseAction',
        'Post the yearly closing'),
    'عملة جديدة — من الكتالوج العالمي ISO 4217': (
        'currenciesNewFromIso', 'New currency — from the ISO 4217 global '
        'catalog'),
    'ابحث بالكود أو بالاسم (عربي/إنجليزي)': (
        'currenciesSearchHint',
        'Search by code or name (Arabic/English)'),
    'لا نتائج بالكتالوج — عملات الدفع العالمية كلها هنا، والمسار اليدوي (عملة خارج الكتالوج) مغلق بقرار المالك ومسجل بالأفكار المؤجلة.': (
        'currenciesNoResults',
        'No results in the catalog — all world payment currencies are '
        'here, and the manual path (a currency outside the catalog) is '
        'closed by the owner decision and logged in deferred ideas.'),
    '{1} — الرمز: {2} — افتراض ISO: {3} خانة': (
        'currenciesIsoRow',
        '{1} — code: {2} — ISO default: {3} digit(s)'),
    'محفوظة': ('currenciesSavedBadge', 'Saved'),
    'خانات الوحدة الصغرى (0..8)': (
        'currenciesMinorDigitsField', 'Minor unit digits (0..8)'),
    'الافتراض ISO: {1} — قابل للتعديل قبل الحفظ، وبعده لا تعديل': (
        'currenciesIsoDefaultNote',
        'ISO default: {1} — editable before saving, and after it no '
        'editing'),
    'تراجع': ('currenciesBackOut', 'Back out'),
    'خانات الوحدة الصغرى عدداً صحيحاً بين 0 و8': (
        'currenciesMinorDigitsInt',
        'Minor unit digits as a whole number between 0 and 8'),
    'إضافة': ('currenciesAddAction', 'Add'),
    'أُضيفت العملة {1} — {2}': (
        'currenciesAddedDone', 'Currency {1} added — {2}'),
    'تعطيل العملة {1}؟': ('currenciesDisableTitle',
        'Disable currency {1}?'),
    'التعطيل للعملات غير المستخدمة حصراً — والعملة عليها أي مرجع (فاتورة أو سند أو صندوق أو طرف أو قيد أو سعر صنف) ترفض التعطيل برسالته. والتعطيل بلا حذف أبداً.': (
        'currenciesDisableBody',
        'Disabling is for unused currencies only — and a currency with '
        'any reference (invoice, voucher, cashbox, party, entry, or item '
        'price) refuses disabling with its message. And disabling is '
        'never deletion.'),
    'تعطيل': ('currenciesDisableAction', 'Disable'),
    'عُطّلت العملة {1}': ('currenciesDisabledDone',
        'Currency {1} disabled'),
    'اختَر عملة غير الأساسية أولاً — مقياس الكل لا يقاس': (
        'currenciesPickNonBaseFirst',
        'Pick a non-base currency first — the measure of everything is '
        'not measured'),
    'حُفظ سعر {1} بتاريخ {2} — الأسعار المحفوظة لا تُعدل أبداً': (
        'currenciesRateSaved',
        'Rate for {1} saved dated {2} — saved rates are never edited'),
    'العملات وأسعار الصرف': ('currenciesTitle',
        'Currencies and exchange rates'),
    'العملات': ('currenciesTab', 'Currencies'),
    'الأساسية واحدة لا ثانية لها — عملة المستندات والقيود. والإضافة من الكتالوج العالمي ISO 4217 حصراً: الاسم والرمز تُملآن تلقائياً وخانات الوحدة الصغرى باقتراح ISO قابل للتعديل قبل الحفظ، والتعطيل بلا حذف.': (
        'currenciesIntro',
        'The base is one with no second — the currency of documents and '
        'entries. And adding is from the ISO 4217 global catalog only: '
        'name and code are filled automatically and minor unit digits '
        'with an ISO suggestion editable before saving, and disabling is '
        'without deletion.'),
    'إضافة عملة': ('currenciesAddCurrency', 'Add currency'),
    ' (الأساسية)': ('currenciesBaseSuffix', ' (base)'),
    'خانات الوحدة الصغرى: {1}': ('currenciesMinorDigitsOf',
        'Minor unit digits: {1}'),
    'أسعار الصرف التاريخية': ('currenciesHistoricalRates',
        'Historical exchange rates'),
    'سجل بيوم واحد لكل عملة — والسجل المحفوظ لا يُعدل ولا يُحذف أبداً. ولقطة المستند اليدوية باقية — الجدول يملأ الافتراض فحسب.': (
        'currenciesRatesNote',
        'One day per currency per record — and a saved record is never '
        'edited or deleted. The manual document snapshot remains — the '
        'table only fills the default.'),
    'العملة (غير الأساسية)': ('currenciesNonBaseField',
        'Currency (non-base)'),
    'التاريخ (YYYY-MM-DD)': ('currenciesDateHint',
        'Date (YYYY-MM-DD)'),
    'السعر': ('currenciesRateLabel', 'Rate'),
    'تسجيل السعر': ('currenciesSaveRate', 'Save rate'),
    '{1} لكل 1 من العملة': ('currenciesPerUnitOf',
        '{1} per 1 of the currency'),
    'لا أسعار مسجلة لهذه العملة بعد — والقسيمة تعمل بلقطة المستند اليدوية كما هي.': (
        'currenciesNoRatesYet',
        'No rates recorded for this currency yet — and the voucher works '
        'with the manual document snapshot as is.'),
    'كود العملة ثلاثة أحرف لاتينية A-Z حصراً (مثال: EUR) — والمدخل «{1}» لا يصح': (
        'currenciesCodeInvalid',
        'The currency code is three Latin letters A-Z only (example: '
        'EUR) — and the input "{1}" is invalid'),
    'الكود «{1}» محفوظ سابقاً — الأكواد فريدة مهما كان مصير العملة لاحقاً (اللقطات تحيل إليها)': (
        'currenciesCodeDuplicate',
        'The code "{1}" is already saved — codes are unique whatever '
        'the currency fate later (snapshots refer to them)'),
    'اسم العملة إلزامي': ('currenciesNameRequired',
        'Currency name is mandatory'),
    'خانات الوحدة الصغرى عدداً بين 0 و8 — والمدخل {1} خارج المدى': (
        'currenciesMinorOutOfRange',
        'Minor unit digits a number between 0 and 8 — and the input {1} '
        'is out of range'),
    'السعر عدد صحيح موجب مكبَّر — الصفر والسالب بلا معنى صرفي': (
        'currenciesRatePositive',
        'The rate is a positive whole number scaled — zero and negative '
        'have no exchange meaning'),
    'التاريخ بصيغة YYYY-MM-DD صالحة — والمدخل «{1}» لا يصح': (
        'currenciesDateInvalid',
        'The date as a valid YYYY-MM-DD — and the input "{1}" is '
        'invalid'),
    'لا سعر مستقبلي — السعر يُسجل لليوم أو الماضي حصراً': (
        'currenciesNoFutureRate',
        'No future rate — a rate is recorded for today or the past '
        'only'),
    'عملة الأساسية لا تُسجل لها أسعار ولا تُعطَّل — هي مقياس الكل': (
        'currenciesBaseNoRates',
        'The base currency takes no rates and is never disabled — it is '
        'the measure of everything'),
    'العملة عليها {1} مرجع قائم — التعطيل لغير المستخدمة حصراً': (
        'currenciesHasReferences',
        'The currency has {1} standing reference(s) — disabling is for '
        'the unused only'),
    'عملة غير سليمة': ('currenciesInvalid', 'Invalid currency'),
    'العمل الجماعي والمزامنة': ('syncTitle', 'Group work and sync'),
    'رمز الانضمام وسجل الأجهزة والأرشفة السحابية الدورية — نافذة العضوية م-32/م-33 والأرشفة م-31.': (
        'syncIntro',
        'The join code, device log, and periodic cloud archiving — '
        'membership windows M-32/M-33 and archiving M-31.'),
    'رمز انضمام جديد: {1} — صالح 24 ساعة واستهلاك واحد': (
        'syncNewCode', 'New join code: {1} — valid 24 hours, single use'),
    'إبطال الجهاز «{1}»': ('syncRevokeTitle', 'Revoke device "{1}"'),
    'السبب (اختياري)': ('syncRevokeReason', 'Reason (optional)'),
    'نصك يوثق بالسجل — الإبطال فوري وتاريخ الجهاز يبقى بلا حذف': (
        'syncRevokeReasonHint',
        'Your text is logged — revocation is immediate and the device '
        'history stays undeleted'),
    'إبطال': ('syncRevokeAction', 'Revoke'),
    'هذا الجهاز': ('syncThisDevice', 'This device'),
    'المعرف: {1}': ('syncDeviceId', 'Id: {1}'),
    'بادئة الترقيم: {1}': ('syncNumberingPrefix',
        'Numbering prefix: {1}'),
    'الدور: {1}': ('syncRoleOf', 'Role: {1}'),
    'مدير — كل الوحدات': ('syncRoleManager', 'Manager — all units'),
    'بلا إصدار رموز': ('syncNoCodeIssuance', 'No code issuance'),
    'المزوّد: لا مزوّد مضبوطاً بعد — المهايئ جاهز والضبط عند أول خادم حي بتصديق مكتوب': (
        'syncNoProvider',
        'Provider: none configured yet — the adapter is ready and '
        'configuration happens at the first live server with written '
        'authorization'),
    'رمز الانضمام': ('syncJoinCodeSection', 'Join code'),
    'إصدار رمز': ('syncIssueCode', 'Issue code'),
    'المدير يولده من جهاز موثوق — استهلاك واحد وصلاحية 24 ساعة بنمط XXXX-XXXX بلا ملتبس (لا 0/O ولا 1/I/L).': (
        'syncIssueCodeNote',
        'The manager generates it from a trusted device — single use '
        'and 24-hour validity in XXXX-XXXX form with no confusables (no '
        '0/O and no 1/I/L).'),
    'كتاب الرموز فاسد بلا تشغيل: {1}': (
        'syncCodesStoreBroken',
        'The codes store is corrupt and will not run: {1}'),
    'لا رموز مصدرة بعد.': ('syncNoCodesYet', 'No codes issued yet.'),
    'أُصدر {1} — ينتهي {2}': ('syncIssuedExpires',
        'Issued {1} — expires {2}'),
    'مستهلك{1}': ('syncConsumedBy', 'consumed{1}'),
    ' من {1}': ('syncByOf', ' by {1}'),
    'منتهي': ('syncExpired', 'Expired'),
    'بانتظار الاستهلاك': ('syncAwaitingUse', 'Awaiting use'),
    'سجل الأجهزة': ('syncDeviceLog', 'Device log'),
    'الإبطال فوري قلبَ حالة لا حذف — تاريخ كل جهاز يبقى إلى الأبد، وإعادة الثقة قرار مدير صريح، وخيار «مسح عند أول اتصال» على المُبطَل حصراً.': (
        'syncRevokeNote',
        'Revocation flips state immediately without deletion — every '
        'device history stays forever, re-trusting is an explicit manager '
        'decision, and the "wipe on first connect" option is on revoked '
        'devices only.'),
    'سجل الأجهزة فاسد بلا تشغيل: {1}': (
        'syncDevicesStoreBroken',
        'The devices store is corrupt and will not run: {1}'),
    'لا أجهزة مسجلة بعد.': ('syncNoDevicesYet',
        'No devices registered yet.'),
    'انضم {1}': ('syncJoinedAt', 'joined {1}'),
    'بادئة {1}': ('syncPrefixOf', 'prefix {1}'),
    'أُبطل {1}{2}': ('syncRevokedAt', 'revoked {1}{2}'),
    'مسح عند أول اتصال مفعّل': ('syncWipeOnConnectOn',
        'Wipe on first connect enabled'),
    'نشط': ('syncDeviceActive', 'Active'),
    'مُبطَل': ('syncDeviceRevoked', 'Revoked'),
    'إعادة ثقة': ('syncReTrust', 'Re-trust'),
    'مسح عند أول اتصال': ('syncWipeOnConnect', 'Wipe on first connect'),
    'الأرشفة السحابية الدورية': ('syncCloudArchiving',
        'Periodic cloud archiving'),
    'نسخة كاملة مشفرة ترفع آلياً يومياً عند توفر الاتصال مع الاحتفاظ بآخر 30 نسخة — والحذف بعد نجاح الجديدة وتحققها فلا فجوة سحابية، وكل ما يصعد يفتحه بوابة الاستعادة القائمة ذاتها.': (
        'syncArchivingNote',
        'A full encrypted snapshot uploads automatically daily when '
        'connectivity exists, keeping the last 30 — deletion happens '
        'after the new one succeeds and is verified so there is no '
        'cloud gap, and whatever ascends is opened by the same existing '
        'restore gate.'),
    'آخر نجاح: لا أرشفة بعد': (
        'syncLastSuccessNone', 'Last success: no archiving yet'),
    'آخر نجاح: {1}': ('syncLastSuccessOf', 'Last success: {1}'),
    'آخر محاولة: {1}': ('syncLastAttemptOf', 'Last attempt: {1}'),
    'آخر خطأ: {1}': ('syncLastErrorOf', 'Last error: {1}'),
    'الاستحقاق: بانتظار الاتصال — غيابه تأجيل موثق نص F-137 لا رفض ولا صمت': (
        'syncDueWaiting',
        'Due: waiting for connectivity — its absence is a documented '
        'deferral per F-137, not rejection or silence'),
    'الرفع الفعلي يتطلب مزوّد مزامنة مضبوطاً — بلا زر يزعم رفعاً لا يحدث (حد د6 الصادق).': (
        'syncUploadNeedsProvider',
        'Actual upload requires a configured sync provider — no button '
        'claiming an upload that does not happen (the honest D-6 '
        'limit).'),
    'تأكيد الاستعادة': ('restoreConfirmTitle', 'Confirm the restore'),
    'سيُستبدل ملف القاعدة الحالي كاملاً بنسخة {1}.\nتُلتقط لقطة رجوع آلية قبل الاستبدال، والجلسة الحالية تُمسح ويُطلب دخول بمدير من النسخة المستعادة.': (
        'restoreConfirmBody',
        'The current database file will be fully replaced with snapshot '
        '{1}.\nAn automatic rollback snapshot is taken before '
        'replacement, the current session is cleared, and a manager '
        'login from the restored snapshot is required.'),
    'تراجع': ('restoreBackOut', 'Back out'),
    'استعادة': ('restoreAction', 'Restore'),
    'تمت الاستعادة': ('restoreDone', 'Restore completed'),
    'استُبدلت القاعدة بنسخة ناجحة التحقق.\nسيُطلب الآن دخول بمدير من النسخة المستعادة.': (
        'restoreDoneBody',
        'The database was replaced with a verified snapshot.\nA '
        'manager login from the restored snapshot is now required.'),
    'متابعة': ('restoreContinueAction', 'Continue'),
    'تعذرت الاستعادة — {1}{2}': ('restoreFailed',
        'Restore failed — {1}{2}'),
    'سر فك النسخة': ('restoreUnlockSecret', 'Snapshot unlock secret'),
    'هذه النسخة من جهاز آخر أو مقفلة بكلمة مرور — أدخل رمز الاسترداد المطبوع عند أول تشغيل (أو كلمة المرور للمقفلة) ثم أعد المحاولة.': (
        'restoreSecretHint',
        'This snapshot is from another device or locked with a '
        'password — enter the recovery code printed at first run (or '
        'the password for a locked one) then retry.'),
    'رمز الاسترداد أو كلمة المرور': ('restoreSecretField',
        'Recovery code or password'),
    'فك النسخة': ('restoreUnlockAction', 'Unlock snapshot'),
    'اختر مديراً وادخل كلمة المرور': ('restorePickManager',
        'Pick a manager and enter the password'),
    'استُنفدت المحاولات الخمس — البوابة مقفلة': (
        'restoreAttemptsExhausted',
        'The five attempts are used up — the gate is locked'),
    'كلمة المرور غير صحيحة أو المستخدم معطل (محاولة {1} من 5)': (
        'restoreWrongPassword',
        'Wrong password or the user is disabled (attempt {1} of 5)'),
    'تعذر التحقق — {1}{2}': ('restoreVerifyFailed',
        'Verification failed — {1}{2}'),
    'تعذر فتح المنتقي — {1}{2}': ('restorePickerFailed',
        'Failed to open the picker — {1}{2}'),
    'بوابة الاستعادة': ('restoreGateTitle', 'Restore gate'),
    'استُنفدت محاولات الدخول الخمس بعد الاستعادة.\nاختر نسخة أخرى للاستعادة، أو أعد المحاولة لاحقاً.': (
        'restoreLoginExhausted',
        'The five login attempts after restore are used up.\nPick '
        'another snapshot to restore, or retry later.'),
    'استُعيدت القاعدة من نسخة احتياطية.\nادخل بمدير نشط من النسخة المستعادة للمتابعة.': (
        'restoreRestoredLoginHint',
        'The database was restored from a backup.\nLog in with an '
        'active manager from the restored snapshot to continue.'),
    'نافذة التراجع عن الاستعادة مفتوحة': (
        'restoreUndoWindowOpen', 'The restore undo window is open'),
    'الاستعادة الأخيرة كانت من {1}.\nلقطة ما قبل الاستعادة {2} مثبتة — التراجع متاح حتى أول عملية كتابة.': (
        'restoreUndoWindowBody',
        'The last restore was from {1}.\nThe pre-restore snapshot {2} '
        'is pinned — undo is available until the first write.'),
    'ملف خارجي': ('restoreExternalFile', 'External file'),
    'تراجع عن الاستعادة': ('restoreUndoAction', 'Undo the restore'),
    'لا مدير نشط في النسخة المستاعدة — استخدم «اختيار نسخة أخرى» أو «إعادة المحاولة لاحقاً» بعد تفعيل مدير بأداة خارجية.': (
        'restoreNoActiveManager',
        'No active manager in the restored snapshot — use "pick another '
        'snapshot" or "retry later" after activating a manager with an '
        'external tool.'),
    'المستخدم (مدير النسخة)': ('restoreUserField',
        'User (snapshot manager)'),
    'كلمة المرور': ('restorePasswordField', 'Password'),
    'تسجيل الدخول': ('restoreLoginAction', 'Log in'),
    'دخول': ('drillInbound', 'In'),
    'استعادة نسخة أخرى': ('restoreOtherSnapshot',
        'Restore another snapshot'),
    'إعادة المحاولة لاحقاً': ('restoreRetryLater', 'Retry later'),
    'اختيار نسخة أخرى': ('restorePickOther', 'Pick another snapshot'),
    'سلامة القاعدة: سليمة': ('restoreDbIntegrityOk',
        'Database integrity: sound'),
    'سلامة القاعدة: غير مؤكدة': ('restoreDbIntegrityUnknown',
        'Database integrity: unverified'),
    'تمت الاستعادة بنجاح': ('restoreSucceeded', 'Restored '
        'successfully'),
    'آخر مستند: {1}\nعدد المستخدمين: {2}\nإجمالي الفواتير: {3}': (
        'restoreSnapshotStats',
        'Last document: {1}\nUsers: {2}\nTotal invoices: {3}'),
    'لا مستندات': ('restoreNoDocuments', 'No documents'),
    'تاريخ النسخة: {1}\nمصدر النسخة: {2}\nجهاز المصدر: {3}\nإصدار المخطط: {4}': (
        'restoreSnapshotMeta',
        'Snapshot date: {1}\nSnapshot source: {2}\nSource device: '
        '{3}\nSchema version: {4}'),
    'غير مسمّى': ('restoreUnnamed', 'Unnamed'),
    'الحذف الفردي لكل نسخة (تحقق/استعادة/تصدير/حذف) مساره كتالوج النسخ — هذا القسم نظرة كلية.': (
        'storagePerItemNote',
        'Per-snapshot actions (verify/restore/export/delete) live in '
        'the backups catalog — this section is an overview.'),
    'تنظيف ذكي — اقتراح حذف': (
        'storageSmartCleanTitle', 'Smart cleanup — delete proposal'),
    'يُقترح حذف {1} نسخة (تحرير {2}) — الأقدم من القابلة للتدوير، والأرضية (آخر نسخة من كل نوع) باقية:': (
        'storageProposeBody',
        'Deleting {1} snapshot(s) ({2} freed) is proposed — the oldest '
        'of the rotatable, with the floor (the last snapshot of each '
        'type) kept:'),
    'تراجع': ('storageBackOut', 'Back out'),
    'متابعة': ('storageProceed', 'Proceed'),
    'تأكيد نهائي': ('storageFinalConfirm', 'Final confirmation'),
    'الحذف نهائي لا يُرجع — احذف {1} نسخة نهائياً؟ الأرضية باقية مهما حدث.': (
        'storageDeleteConfirm',
        'Deletion is final and irreversible — delete {1} snapshot(s) '
        'for good? The floor stays whatever happens.'),
    'نعم، احذف الآن': ('storageDeleteNow', 'Yes, delete now'),
    'حُذفت {1} نسخة بالتنظيف الذكي': (
        'storageSmartCleanDone',
        '{1} snapshot(s) deleted by smart cleanup'),
    'حُذفت {1} وتخطّي {2} (أرضية)': (
        'storageDeletedSkipped', '{1} deleted and {2} skipped (floor)'),
    'إدارة التخزين': ('storageTitle', 'Storage management'),
    'الأرضية النظامية: آخر نسخة من كل نوع لا تُحذف من داخل التطبيق مطلقاً — وما عداها حذف مدير بتأكيد مزدوج. سجل الأحداث append-only مستثنى من الحذف في v1.': (
        'storageFloorNote',
        'The system floor: the last snapshot of each type is never '
        'deleted from inside the app — and everything else is a '
        'manager deletion with double confirmation. The event log is '
        'append-only and excluded from deletion in v1.'),
    'قاعدة البيانات': ('storageDatabaseSection', 'Database'),
    'ملف القاعدة الوحيد مع جانبياته (wal/shm)': (
        'storageDatabaseNote',
        'The single database file with its sidecars (wal/shm)'),
    'المرفقات (الصور)': ('storageAttachmentsSection',
        'Attachments (images)'),
    'مجلد الصور بجوار القاعدة — تضمّنه النسخة ذات «مع المرفقات»': (
        'storageAttachmentsNote',
        'The images folder beside the database — included by the '
        '"with attachments" snapshot'),
    'النسخ الاحتياطية حسب النوع': (
        'storageBackupsByType', 'Backups by type'),
    '{1} نسخة — {2} من {3}': ('storageTypeRow',
        '{1} snapshot(s) — {2} of {3}'),
    'لقطات ما قبل الاستعادة: {1} ({2})': (
        'storagePreRestoreRow',
        'Pre-restore snapshots: {1} ({2})'),
    'السجلات': ('storageLogsSection', 'Logs'),
    'أحداث: {1} ({2}) — أخطاء: {3}': ('storageLogsRow',
        'events: {1} ({2}) — errors: {3}'),
    'append-only — مستثنى من الحذف في v1': (
        'storageAppendOnlyNote', 'append-only — excluded from deletion '
        'in v1'),
    'الملفات المؤقتة': ('storageTempSection', 'Temporary files'),
    'لا ملفات': ('storageNoTemp', 'No files'),
    '{1} ملفاً — {2}': ('storageTempRow', '{1} file(s) — {2}'),
    'أعلام المسارات العابرة (.tmp/.restoring)': (
        'storageTempNote', 'Transient path markers (.tmp/.restoring)'),
    'التطبيق': ('storageAppSection', 'App'),
    'مخطط القاعدة {1} — إدارة التخزين v1': (
        'storageSchemaNote', 'Database schema {1} — storage management '
        'v1'),
    'التنظيف الذكي': ('storageSmartClean', 'Smart cleanup'),
    'لا ازدحام — الاستعمال تحت عتبة التحذير (80% من السقف) فلا اقتراح حذف.': (
        'storageNoCongestion',
        'No congestion — usage is under the warning threshold (80% of '
        'the ceiling) so no deletion is proposed.'),
    'الاستعمال فوق عتبة التحذير — يقترح حذف {1} نسخة (تحرير {2}) مع الإبقاء على الأرضية — عرضٌ قبل التنفيذ بلا حذف صامت.': (
        'storageOverThreshold',
        'Usage is over the warning threshold — it proposes deleting '
        '{1} snapshot(s) ({2} freed) while keeping the floor — a '
        'display before execution, with no silent deletion.'),
    'عرض اقتراح الحذف': ('storageShowProposal',
        'Show the deletion proposal'),
    'التنظيف لمدير حصراً (حرس المجال)': (
        'storageManagerOnly', 'Cleanup is manager-only (domain guard)'),
    'التنظيف لمدير حصراً (حرس المجال)': (
        'storageManagerOnly', 'Cleanup is manager-only (domain guard)'),
    'فواتير البيع': ('printSalesInvoices', 'Sales invoices'),
    'فواتير الشراء': ('printPurchaseInvoices', 'Purchase invoices'),
    'مردود البيع': ('printSalesReturn', 'Sales return'),
    'مردود الشراء': ('printPurchaseReturn', 'Purchase return'),
    '،': ('printCommaJoin', ','),
    'الصنف': ('printItemCol', 'Item'),
    'الكمية': ('printQtyCol', 'Quantity'),
    'سعر الوحدة': ('printUnitPriceCol', 'Unit price'),
    'المبلغ': ('printAmountCol', 'Amount'),
    'مستلم': ('printReceiverCol', 'Receiver'),
    'ملاحظة': ('printNoteCol', 'Note'),
    'طباعة الفاتورة': ('printInvoiceTitle', 'Print invoice'),
    'نسخة الزبون': ('printCustomerCopy', 'Customer copy'),
    'كاملة بالأسعار والمجاميع والتفقيط': (
        'printCustomerCopyNote',
        'Full with prices, totals, and amount-in-words'),
    'نسخة أمين المستودع (بلا أسعار)': (
        'printKeeperCopy', 'Storekeeper copy (no prices)'),
    'الصنف والكمية ومجموع الكميات — للتجهيز والتسليم': (
        'printKeeperCopyNote',
        'Item, quantity, and quantity total — for preparation and '
        'delivery'),
    'القياس:': ('printPageSizeColon', 'Page size:'),
    'الاتجاه:': ('printOrientationColon', 'Orientation:'),
    'طولي': ('printPortrait', 'Portrait'),
    'عرضي': ('printLandscape', 'Landscape'),
    'تعذر توليد الطباعة — {1}{2}': ('printGenFailed',
        'Failed to generate printout — {1}{2}'),
    'طباعة': ('printAction', 'Print'),
    'قوالب طباعة الفواتير': ('printTemplatesTitle',
        'Invoice print templates'),
    'القالب يقرر ما يظهر بالورقة لا ما يُحسب — والنسب ثابتة على أي قياس ورق. نسخة أمين المستودع قالب كمّي بلا أسعار لعرف قسائم التعبئة عند البرامج.': (
        'printTemplatesNote',
        'The template decides what appears on the paper, not what is '
        'computed — and the ratios hold on any paper size. The '
        'storekeeper copy is a quantity-only template without prices, '
        'following the packing-slip convention in such programs.'),
    'نسخة أمين المستودع مع نسخة الزبون': (
        'printKeeperWithCustomer',
        'Storekeeper copy with the customer copy'),
    'إلغاؤه يطبع نسخة الزبون حصراً بعد الترحيل — والعودة من هنا.': (
        'printKeeperDisabledNote',
        'Disabling it prints the customer copy only after posting — and '
        'returns from here.'),
    'نوع الفاتورة': ('printInvoiceType', 'Invoice type'),
    'القياس': ('printPageSize', 'Page size'),
    'الاتجاه': ('printOrientation', 'Orientation'),
    'عمود «مستلم» بأسطر الفاتورة': (
        'printReceiverToggle', '"Receiver" column on invoice lines'),
    'عمود «ملاحظة التسليم» (فواتير البيع)': (
        'printDeliveryNoteToggle',
        '"Delivery note" column (sales invoices)'),
    'سطر التفقيط «فقط ... لا غير»': (
        'printTafqitLineToggle',
        'Amount-in-words line "only ... nothing else"'),
    'نص حر أعلى الورقة': ('printFreeTextTop',
        'Free text at the top of the sheet'),
    'مثال: فاتورة ضريبية — يُترك فارغاً لعدم الطباعة': (
        'printFreeTextTopHint',
        'Example: tax invoice — left empty to skip printing'),
    'نص حر أسفل الورقة': ('printFreeTextBottom',
        'Free text at the bottom of the sheet'),
    'مثال: شكراً لتعاملكم معنا — يُترك فارغاً': (
        'printFreeTextBottomHint',
        'Example: thank you for your business — left empty'),
    'نِسب أعمدة الجدول — الأكبر وزناً أعرض عموداً. الترتيب: {1} — والفراغ يعيد الأعمدة المتساوية.': (
        'printColumnWeightsHint',
        'Table column ratios — the heavier the weight the wider the '
        'column. Order: {1} — and empty restores equal columns.'),
    '، ': ('printCommaSpaceJoin', ', '),
    'نِسب الأعمدة (مفصولة بفواصل)': (
        'printColumnWeightsField', 'Column ratios (comma-separated)'),
    'مثال: 2، 1، 1، 1': ('printColumnWeightsExample',
        'Example: 2, 1, 1, 1'),
    'استعادة افتراضيات هذا النوع': (
        'printRestoreDefaults', 'Restore this type\'s defaults'),
    'استعادة افتراضيات هذا النوع': (
        'printRestoreDefaults', 'Restore this type\'s defaults'),
    'مستودع جديد': ('warehousesNewTitle', 'New warehouse'),
    'اسم المستودع': ('warehousesNameField', 'Warehouse name'),
    'إنشاء': ('warehousesCreateAction', 'Create'),
    'أُنشئ المستودع «{1}»': (
        'warehousesCreatedDone', 'Warehouse "{1}" created'),
    'معرف المستودع موجب': (
        'warehousesIdPositive', 'Warehouse id must be positive'),
    'إعادة تسمية «{1}»': ('warehousesRenameTitle', 'Rename "{1}"'),
    'الاسم الجديد': ('warehousesNewNameField', 'New name'),
    'عُدّل اسم المستودع إلى «{1}»': (
        'warehousesRenamedDone', 'Warehouse renamed to "{1}"'),
    'تعطيل المستودع؟': ('warehousesDisableTitle',
        'Disable the warehouse?'),
    'المستودع «{1}» سيُعطل ويختفي من اختيارات الإدخال — والتعطيل آمن بلا رصيد حصراً وبلا حذف أبداً': (
        'warehousesDisableBody',
        'Warehouse "{1}" will be disabled and disappear from input '
        'choices — and disabling is safe only with a zero balance, and '
        'never a deletion'),
    'تعطيل': ('warehousesDisableAction', 'Disable'),
    'فُعّل المستودع «{1}»': (
        'warehousesEnabledDone', 'Warehouse "{1}" enabled'),
    'عُطّل المستودع «{1}»': (
        'warehousesDisabledDone', 'Warehouse "{1}" disabled'),
    'التحويل {1}': ('warehousesTransferOf', 'Transfer {1}'),
    'الكمية {1} — القيمة {2}': (
        'warehousesQtyValueLine', 'Quantity {1} — value {2}'),
    'المستودعات': ('warehousesTitle', 'Warehouses'),
    'إذن إدخال مخزون': ('warehousesStockInPermit',
        'Stock-in permit'),
    'إذن إخراج مخزون': ('warehousesStockOutPermit',
        'Stock-out permit'),
    'تحويل بين مستودعين': ('warehousesTransferTitle',
        'Transfer between warehouses'),
    'جرد المخزون': ('warehousesStockCount', 'Stock counting'),
    'تجميع': ('warehousesConsolidate', 'Consolidate'),
    'إعادة تسمية': ('warehousesRenameAction', 'Rename'),
    'نشط — يظهر في اختيارات الإدخال': (
        'warehousesActiveNote', 'Active — appears in input choices'),
    'معطل — لا يظهر في اختيارات الإدخال': (
        'warehousesDisabledNote',
        'Disabled — does not appear in input choices'),
    'سجل التحويلات': ('warehousesTransfersLog', 'Transfers log'),
    'لا تحويلات بعد — ابدأ بتحويل بين مستودعين': (
        'warehousesNoTransfers',
        'No transfers yet — start with a transfer between two '
        'warehouses'),
    'تفاصيل التحويل': ('warehousesTransferDetails',
        'Transfer details'),
    '{1} — {2} صنف — الكمية {3} — القيمة {4}': (
        'warehousesTransferSummary',
        '{1} — {2} item(s) — quantity {3} — value {4}'),
    '{1} — {2} صنف — الكمية {3} — القيمة {4}': (
        'warehousesTransferSummary',
        '{1} — {2} item(s) — quantity {3} — value {4}'),
    'نافذة التراجع مفتوحة': ('backupsUndoWindowOpen',
        'The undo window is open'),
    'لا تراجع بعد الآن — تصحيح أو استعادة واعية': (
        'backupsNoMoreUndo',
        'No more undo now — a deliberate correction or restore'),
    'التحقق ناجح ({1})': ('backupsVerifyOk', 'Verification passed '
        '({1})'),
    'كامل': ('backupsVerifyFull', 'Full'),
    'سريع': ('backupsVerifyQuick', 'Quick'),
    'فشل التحقق: {1}': ('backupsVerifyFailed',
        'Verification failed: {1}'),
    'الاستعادة لمدير حصراً (حرس المجال)': (
        'backupsRestoreManagerOnly',
        'Restore is manager-only (domain guard)'),
    'نسخة احتياطية دِقَّة': ('backupsDiqqahSnapshot',
        'Diqqah backup snapshot'),
    'تعذر إخراج النسخة — {1}{2}': ('backupsExportFailed',
        'Failed to write out the snapshot — {1}{2}'),
    'حذف النسخ لمدير حصراً (حرس المجال)': (
        'backupsDeleteManagerOnly',
        'Snapshot deletion is manager-only (domain guard)'),
    'آخر نسخة من نوعها محمية بالأرضية النظامية — لا تُحذف من داخل التطبيق': (
        'backupsFloorProtected',
        'The last of its kind is protected by the system floor — not '
        'deleted from inside the app'),
    'حذف نسخة احتياطية': ('backupsDeleteTitle',
        'Delete a backup snapshot'),
    'هذه نسخة سنوية دائمة — حذفها بقرارك المباشر وحده.\nصدرها خارج الجهاز قبل الحذف إن لم تفعل.': (
        'backupsYearlyDeleteWarning',
        'This is a permanent yearly snapshot — deleting it is by your '
        'direct decision alone.\nExport it off the device before '
        'deletion if you have not.'),
    'سيُحذف ملف {1} نهائياً.': ('backupsDeleteFile',
        'The file {1} will be deleted for good.'),
    'حذف': ('backupsDeleteAction', 'Delete'),
    'تأكيد نهائي': ('backupsFinalConfirm', 'Final confirmation'),
    'الحذف نهائي لا يُرجع — لا نسخة بعده ولا استعادة له.\nتأكيد الحذف نهائياً؟': (
        'backupsDeleteConfirmBody',
        'Deletion is final and irreversible — no snapshot afterwards '
        'and no restoring it.\nConfirm the final deletion?'),
    'نعم، احذف الآن': ('backupsDeleteNow', 'Yes, delete now'),
    'كتالوج النسخ الاحتياطي': ('backupsTitle', 'Backup snapshots '
        'catalog'),
    'لقطات الحدث القائمة (تُعرض ولا تُدار)': (
        'backupsEventSnapshotsNote',
        'Standing event snapshots (displayed, not managed)'),
    'متاحة حتى أول عملية كتابة — الزر يستعيد لقطة ما قبل الاستعادة بمسار الاستعادة ذاته (تأكيد مزدوج وبوابة مدير).': (
        'backupsUndoNote',
        'Available until the first write — the button restores the '
        'pre-restore snapshot through the same restore path (double '
        'confirmation and a manager gate).'),
    'تراجع عن آخر استعادة': ('backupsUndoLastRestore',
        'Undo the last restore'),
    'تحقق كامل': ('backupsFullVerify', 'Full verify'),
    'تحقق سريع': ('backupsQuickVerify', 'Quick verify'),
    'فشل تحقق': ('backupsVerifyFailedBadge', 'Verify failed'),
    'بلا تحقق': ('backupsUnverifiedBadge', 'Unverified'),
    ' • مع المرفقات': ('backupsWithAttachmentsSuffix',
        ' • with attachments'),
    ' • جهاز {1}': ('backupsDeviceSuffix', ' • device {1}'),
    ' • آخر نسخة من نوعها — محمية (الأرضية النظامية)': (
        'backupsFloorSuffix',
        ' • last of its kind — protected (system floor)'),
    ' — مثبتة (نافذة التراجع مفتوحة)': (
        'backupsPinnedSuffix', ' — pinned (undo window open)'),
    ' — لقطة قائمة تُستعاد من مسارها': (
        'backupsStandingSuffix',
        ' — a standing snapshot restored through its own path'),
    'تحقق': ('backupsVerifyAction', 'Verify'),
    'استعادة (مدير)': ('backupsRestoreManagerAction',
        'Restore (manager)'),
    'تصدير خارج الجهاز': ('backupsExportAction',
        'Export off the device'),
    'آخر نسخة من نوعها — محمية (الأرضية النظامية)': (
        'backupsFloorNote',
        'Last of its kind — protected (system floor)'),
    'لا تُحذف من داخل التطبيق مطلقاً — د-4': (
        'backupsNeverDeletedNote',
        'Never deleted from inside the app — D-4'),
    'حذف (مدير)': ('backupsDeleteManagerAction', 'Delete (manager)'),
    'حذف (مدير)': ('backupsDeleteManagerAction', 'Delete (manager)'),
    'إضافة طرف': ('partiesAddParty', 'Add party'),
    'بحث بالاسم أو الرقم أو الهاتف': (
        'partiesSearchHint', 'Search by name, number, or phone'),
    'لا أطراف بعد — أضف أول طرف بزر «إضافة طرف»': (
        'partiesEmptyHint',
        'No parties yet — add the first one with "Add party"'),
    'لا نتائج مطابقة للبحث': (
        'partiesNoSearchResults', 'No matching results'),
    'فتح الطرف': ('partiesOpenParty', 'Open party'),
    'بطاقة طرف': ('partiesCardTitle', 'Party card'),
    'بطاقة طرف جديدة': ('partiesNewCardTitle', 'New party card'),
    'رقم الطرف (الأساس)': ('partiesNumberField',
        'Party number (base)'),
    'حروف وأرقام و - _ . فقط — والمعاملات مربوطة بمعرفه الخفي لا بالرقم': (
        'partiesNumberEditableNote',
        'Letters, digits, and - _ . only — and balances are bound to '
        'its hidden id, not to the number'),
    'مقترح آلياً — عدّله قبل الحفظ إن شئت — حروف وأرقام و - _ . فقط': (
        'partiesNumberSuggestionNote',
        'Suggested automatically — edit it before saving if you wish — '
        'letters, digits, and - _ . only'),
    'الاسم إلزامي وحده — والمطابق حرفياً لطرف قائم مرفوض': (
        'partiesNameHint',
        'The name is the only mandatory field — and an exact match to '
        'an existing party is rejected'),
    'الهاتف (اختياري)': ('partiesPhoneOptional', 'Phone (optional)'),
    'العنوان (اختياري)': ('partiesAddressOptional',
        'Address (optional)'),
    'العملة الافتراضية': ('partiesDefaultCurrency',
        'Default currency'),
    'معبأة بالافتراضية ولا تُحفظ فارغة — التغيير يُفتح مع دفعة العملات': (
        'partiesCurrencyNote',
        'Pre-filled with the default and never saved empty — changing '
        'it opens with the currencies batch'),
    'حد الائتمان (اختياري)': (
        'partiesCreditLimitOptional', 'Credit limit (optional)'),
    'اتركه فارغاً ليكون الطرف بلا سقف — وتنبيه التجاوز يأتي مع دفعة الفواتير': (
        'partiesCreditLimitHint',
        'Leave it empty for no ceiling — and the over-limit alert comes '
        'with the invoices batch'),
    'مدة السداد بالأيام (اختياري)': (
        'partiesPaymentDaysOptional',
        'Payment term in days (optional)'),
    'على العملاء والمزدوج — يظهر ببند المتابعات اليومية إذا تجاوزت أقدم فاتورة مفتوحة هذه المدة': (
        'partiesPaymentDaysHint',
        'For customers and dual parties — shown in the daily follow-up '
        'line if the oldest open invoice exceeds this term'),
    'تعطيل الطرف': ('partiesDisableParty', 'Disable party'),
    'إعادة تفعيل الطرف': ('partiesReenableParty', 'Re-enable party'),
    'الاسم إلزامي وحده — أدخل الاسم ثم احفظ': (
        'partiesNameRequiredMsg',
        'The name is the only mandatory field — enter the name then '
        'save'),
    'الرقم فارغ — لا يُحفظ طرف بلا رقم': (
        'partiesNumberRequiredMsg',
        'The number is empty — no party is saved without a number'),
    'الرقم {1} مستخدم للطرف: {2}': (
        'partiesNumberUsedBy', 'The number {1} is used by party: {2}'),
    'الاسم مطابق حرفياً لطرف قائم: {1} — اختر اسماً آخر': (
        'partiesNameMatchesExisting',
        'The name exactly matches an existing party: {1} — choose '
        'another name'),
    'عملة الطرف لا تُحفظ فارغة — أعد اختيار العملة': (
        'partiesCurrencyRequired',
        'The party currency is never saved empty — pick the currency '
        'again'),
    'حد الائتمان عدد موجب إن أُدخل — والفراغ يعني بلا سقف': (
        'partiesCreditLimitPositive',
        'The credit limit is a positive number if entered — empty means '
        'no ceiling'),
    'الاسم يحمل محارف تحكم غير مرئية — أعد كتابته بلا لصق خارجي': (
        'partiesNameControlChars',
        'The name carries invisible control characters — rewrite it '
        'without external pasting'),
    'الرقم {1} يقبل الحروف والأرقام و - _ . حصراً — بلا مسافات ولا رموز أخرى، والكلمات المختصرة تُفصل بالشرطة': (
        'partiesNumberCharset',
        'The number {1} accepts letters, digits, and - _ . only — no '
        'spaces or other symbols, and abbreviations are separated by a '
        'hyphen'),
    'الرقم {1} يقبل الحروف والأرقام و - _ . حصراً — بلا مسافات ولا رموز أخرى، والكلمات المختصرة تُفصل بالشرطة': (
        'partiesNumberCharset',
        'The number {1} accepts letters, digits, and - _ . only — no '
        'spaces or other symbols, and abbreviations are separated by a '
        'hyphen'),
    'تأكيد الترقية الجماعية': (
        'priceUpdateConfirmTitle', 'Confirm the bulk update'),
    'سيتم تعديل أسعار {1} صنفاً من تصنيف «{2}» على {3} — المعاينة المعروضة هي ما سيُكتب حرفاً. فواتير التاريخ بلقطات أسعارها لا تُمس، ولا تراجع إلا بترقية معاكسة. ومستويات التعبئة: المشتق يُعاد اشتقاقه آلياً واليدوي يُضرب بالنسبة نفسها.': (
        'priceUpdateConfirmBody',
        'The prices of {1} item(s) in category "{2}" will be changed by '
        '{3} — the shown preview is exactly what will be written. '
        'Historical invoices are untouched with their price snapshots, '
        'and there is no undo except a reverse update. And packing '
        'levels: derived ones are re-derived automatically and manual '
        'ones are multiplied by the same ratio.'),
    'رجوع': ('priceUpdateBack', 'Back'),
    'تنفيذ الترقية': ('priceUpdateExecute', 'Execute the update'),
    'تمت ترقية أسعار {1} صنفاً — وفواتير التاريخ سليمة بلقطاتها': (
        'priceUpdateDone',
        'Prices of {1} item(s) updated — and historical invoices are '
        'intact with their snapshots'),
    'سعر البيع': ('priceUpdateSalePrice', 'Sale price'),
    'سعر الشراء': ('priceUpdatePurchasePrice', 'Purchase price'),
    'سعري البيع والشراء': ('priceUpdateBothPrices',
        'Both sale and purchase prices'),
    'رفع أسعار جماعي': ('priceUpdateTitle', 'Bulk price update'),
    'لا أصناف نشطة بتصنيف — التصنيف أساس الترقية الجماعية. حرّر التصنيف في بطاقة الصنف ثم عد لهذه الشاشة.': (
        'priceUpdateNoCategorized',
        'No active items with a category — the category is the basis '
        'of the bulk update. Edit the category in the item card then '
        'return to this screen.'),
    'التصنيف': ('priceUpdateCategory', 'Category'),
    'الأصناف النشطة ذات التصنيف الواحد حصراً — والمعطلة خارج الترقية': (
        'priceUpdateScopeNote',
        'Active items with one category only — disabled ones are '
        'outside the update'),
    'النسبة بالمئة (مثال: 2.5 أو -3)': (
        'priceUpdatePercentField',
        'Percentage (example: 2.5 or -3)'),
    'الصفر لا تغيير — والرفع والتخفيض يُرى أثرهما بالمعاينة قبل أي كتابة': (
        'priceUpdatePercentHint',
        'Zero changes nothing — and raises and reductions show their '
        'effect in the preview before any writing'),
    'أدخل نسبة غير صفرية — أكتب خانتين عشريتين كحد أقصى': (
        'priceUpdatePercentInvalid',
        'Enter a non-zero ratio — at most two decimal places'),
    'الهدف': ('priceUpdateTarget', 'Target'),
    'الحقل غير المستهدف لا يُمس إطلاقاً': (
        'priceUpdateTargetNote',
        'The non-targeted field is never touched'),
    'معاينة ({1} صنفاً في التصنيف)': (
        'priceUpdatePreviewCount', 'Preview ({1} item(s) in category)'),
    'المعاينة — {1} صنفاً ستتغير أسعاره من {2} بالتصنيف:': (
        'priceUpdatePreviewIntro',
        'Preview — prices of {1} item(s) will change from {2} in the '
        'category:'),
    'القديم': ('priceUpdateOldCol', 'Old'),
    'الجديد': ('priceUpdateNewCol', 'New'),
    'تنفيذ الترقية على {1} صنفاً': (
        'priceUpdateExecuteOf', 'Execute the update on {1} item(s)'),
    'بيع {1} · شراء {2}': ('priceUpdateSalePurchaseLine',
        'sale {1} · purchase {2}'),
    ' — ⚠ انكسار علاقة السعر بالكمية': (
        'priceUpdateQtyBreakSuffix',
        ' — ⚠ price-to-quantity relation broken'),
    ' — ⚠ انكسار علاقة السعر بالكمية': (
        'priceUpdateQtyBreakSuffix',
        ' — ⚠ price-to-quantity relation broken'),
    'دور جديد': ('rolesNewTitle', 'New role'),
    'أذونات الدور «{1}»': ('rolesPermissionsOf',
        'Permissions of role "{1}"'),
    'اسم الدور': ('rolesNameField', 'Role name'),
    'فريد — التكرار يُرفض': ('rolesNameHint',
        'Unique — duplicates are rejected'),
    'بوابات خاصة': ('rolesSpecialGates', 'Special gates'),
    'إنشاء الدور': ('rolesCreateAction', 'Create role'),
    'حفظ الأذونات': ('rolesSavePermissions', 'Save permissions'),
    'رفض الإنشاء: {1}{2}': ('rolesCreateRejected',
        'Creation rejected: {1}{2}'),
    'دور المستخدم «{1}»': ('rolesUserRoleOf', 'Role of user "{1}"'),
    'تعيين': ('rolesAssignAction', 'Assign'),
    'الصلاحيات': ('rolesTitle', 'Permissions'),
    'الأدوار النمطية مزروعة بأذوناتها الافتراضية: مدير الكل، ومحاسب المحاسبة كلها مع بوابة ترحيل مسودات الآخرين والقوائم المالية، وأمين مستودع الأصناف وتقارير المخزون حصراً (س227: القوائم المالية ببوابتها الفرعية)، وبائع ومندوب الأطراف والفواتير والسندات وفواتيرهما بيدِهما والبوابة تُمنح لمن شئت من الأدوار حتى البائع. عدّل ما شئت — والفرض على الرئيسية لصاحب الجلسة فور إغلاقها.': (
        'rolesSeededNote',
        'The standard roles are seeded with their default permissions: '
        'manager with everything, accountant with all of accounting '
        'plus the gate for posting others\' drafts and the financial '
        'lists, storekeeper with items and stock reports only (S227: '
        'financial lists with their sub-gate), and seller and agent '
        'with parties, invoices, vouchers, and their own invoices, '
        'and the gate is granted to any role you wish even the '
        'seller. Edit as you wish — and enforcement on the main list '
        'applies to the session owner as soon as it closes.'),
    'الأدوار': ('rolesTab', 'Roles'),
    'لا أدوار بعد — أضف أول دور بزر «دور جديد»': (
        'rolesEmptyHint',
        'No roles yet — add the first one with "New role"'),
    'أذونات الدور': ('rolesPermissionsTitle', 'Role permissions'),
    '{1} مستخدم · الأذونات: {2}': ('rolesRowSummary',
        '{1} user(s) · permissions: {2}'),
    'تعديل الأذونات': ('rolesEditPermissions', 'Edit permissions'),
    'المستخدمون': ('rolesUsersTab', 'Users'),
    'لا مستخدمين بعد': ('rolesNoUsers', 'No users yet'),
    'تغيير الدور': ('rolesChangeRole', 'Change role'),
    'دخوله: {1} · دور: {2}{3}': ('rolesUserLine',
        'login: {1} · role: {2}{3}'),
    ' — معطل': ('rolesDisabledSuffix', ' — disabled'),
    'دور #{1}': ('rolesRoleNumber', 'Role #{1}'),
    'دور #{1}': ('rolesRoleNumber', 'Role #{1}'),
    'مستخدم جديد': ('usersNewTitle', 'New user'),
    'الاسم الظاهر': ('usersDisplayName', 'Display name'),
    'اسم الدخول': ('usersLoginName', 'Login name'),
    'كلمة المرور الأولية': ('usersInitialPassword',
        'Initial password'),
    'تأكيد كلمة المرور': ('usersConfirmPassword',
        'Confirm password'),
    'يُولد بلا أي صلاحية بدور «{1}» ويُلزَم بتغيير كلمة مروره عند أول جلسة — وتعيين دوره لاحقاً من شاشة «الصلاحيات».': (
        'usersNewRoleNote',
        'Born with no permission in role "{1}" and required to change '
        'the password at first session — and the role is assigned '
        'later from the "Permissions" screen.'),
    'إنشاء المستخدم': ('usersCreateAction', 'Create user'),
    'الاسم واسم الدخول والكلمة إلزامية — لا فراغات': (
        'usersFieldsRequired',
        'Name, login, and password are mandatory — no emptiness'),
    'التأكيد لا يطابق الكلمة': (
        'usersConfirmMismatch', 'The confirmation does not match the '
        'password'),
    'أُنشئ المستخدم: {1}': ('usersCreatedDone', 'User created: {1}'),
    'رفض الإنشاء: {1}{2}': ('usersCreateRejected',
        'Creation rejected: {1}{2}'),
    'عُطّل المستخدم: {1}': ('usersDisabledDone',
        'User disabled: {1}'),
    'فُعّل المستخدم: {1}': ('usersEnabledDone', 'User enabled: {1}'),
    'رفض التعطيل: {1}{2}': ('usersDisableRejected',
        'Disabling rejected: {1}{2}'),
    'المستخدم الجديد يُولد بلا أي صلاحية بدور «{1}» ويُلزَم بتغيير كلمة مروره عند أول جلسة — وتعيين الأدوار من شاشة «الصلاحيات». الجلسة الحالية لا تُعطَّل بيدها، وآخر مستخدم نشط لا يُعطَّل، ومستخدم كامل الوحدات لا يُمس بيدٍ غير كاملة الوحدات.': (
        'usersIntroNote',
        'A new user is born with no permission in role "{1}" and is '
        'required to change the password at first session — and roles '
        'are assigned from the "Permissions" screen. The current '
        'session is not disabled by its own hand, the last active user '
        'is not disabled, and a user with full units is not touched by '
        'a hand without full units.'),
    'دخوله: {1} · دور: {2}{3}{4}': ('usersRowLine',
        'login: {1} · role: {2}{3}{4}'),
    ' — يُلزَم بتغيير كلمته': (
        'usersMustChangeSuffix', ' — required to change the password'),
    'تعطيل المستخدم': ('usersDisableAction', 'Disable user'),
    'تفعيل المستخدم': ('usersEnableAction', 'Enable user'),
    'تفعيل المستخدم': ('usersEnableAction', 'Enable user'),
    'إذن إدخال المخزون': ('stockDocsInPermit', 'Stock-in permit'),
    'إذن إخراج المخزون': ('stockDocsOutPermit', 'Stock-out permit'),
    'الصنف خدمة بلا مخزون — إذنا المخزون بضاعة حصراً': (
        'stockDocsServiceRejected',
        'The item is a service with no stock — stock permits are for '
        'goods only'),
    'الصنف مكرر — الصنف الواحد سطراً واحداً فاجمع الكميتين': (
        'stockDocsItemDuplicated',
        'The item is repeated — one item per line, so combine the two '
        'quantities'),
    'الكمية يجب أن تكون موجبة': (
        'stockDocsQtyPositive', 'The quantity must be positive'),
    'رُحّل {1} {2} — والرصيد والقيد قيّدا فوراً': (
        'stockDocsPostedIn', '{1} {2} posted — balance and entry '
        'recorded immediately'),
    'رُحّل {1} {2} — والرصيد نقص والقيد قيّد فوراً': (
        'stockDocsPostedOut', '{1} {2} posted — the balance decreased '
        'and the entry was recorded immediately'),
    'إلى مستودع': ('stockDocsToWarehouse', 'To warehouse'),
    'من مستودع': ('stockDocsFromWarehouse', 'From warehouse'),
    'السبب (إلزامي)': ('stockDocsReasonField',
        'Reason (mandatory)'),
    'هدية مورد، بضاعة وجدت، تصحيح إدخال…': (
        'stockDocsInReasonHint',
        'supplier gift, found goods, entry correction…'),
    'تالف، استهلاك داخلي، هدية…': (
        'stockDocsOutReasonHint',
        'damaged, internal use, gift…'),
    'الحساب المقابل (افتراضه 43 إيرادات أخرى)': (
        'stockDocsInCounterAccount',
        'Counter account (defaults to 43 other revenues)'),
    'الحساب المقابل (افتراضه 596 خسائر التلف والأضرار)': (
        'stockDocsOutCounterAccount',
        'Counter account (defaults to 596 damage and loss)'),
    'أضف أصناف الإذن (بالوحدة الأساسية)': (
        'stockDocsAddItemsHint',
        'Add the permit items (in the base unit)'),
    'الوحدة': ('stockDocsUnitCol', 'Unit'),
    'الأساسية أو مستوى مجموعة الصنف': (
        'stockDocsUnitHint', 'The base or the item\'s group level'),
    'المتاح بالمستودع يظهر بجانب السطر': (
        'stockDocsAvailableHint',
        'Warehouse availability appears beside the line'),
    'أضف السطر': ('stockDocsAddLine', 'Add line'),
    '{1} × {2} (بالمستوى) = {3}': (
        'stockDocsLevelMath', '{1} × {2} (at level) = {3}'),
    'المتاح بالمستودع: {1}': (
        'stockDocsAvailableOf', 'Available in warehouse: {1}'),
    'إزالة السطر': ('stockDocsRemoveLine', 'Remove line'),
    'آخر إذون الإدخال': ('stockDocsLastInPermits',
        'Latest stock-in permits'),
    'آخر إذون الإخراج': ('stockDocsLastOutPermits',
        'Latest stock-out permits'),
    'لا إذون بعد — أول إذن يظهر هنا بعد «حفظ وترحيل»': (
        'stockDocsNoPermits',
        'No permits yet — the first appears here after "Save and '
        'post"'),
    '{1} — {2} صنف — الكمية {3} — القيمة {4} — السبب: {5}': (
        'stockDocsPermitSummary',
        '{1} — {2} item(s) — quantity {3} — value {4} — reason: {5}'),
    'صنف #{1}': ('stockDocsItemNumber', 'Item #{1}'),
    'صنف #{1}': ('stockDocsItemNumber', 'Item #{1}'),
    'تعذر تحديث علم التسليم — {1}{2}': (
        'deliveryFlagUpdateFailed',
        'Failed to update the delivery flag — {1}{2}'),
    'ملاحظة التسليم — {1}': ('deliveryNoteTitle',
        'Delivery note — {1}'),
    'المواصفات الخاصة أو وعد التسليم': (
        'deliveryNoteHint', 'Special specifications or the delivery '
        'promise'),
    'تعذر حفظ الملاحظة — {1}{2}': ('deliverySaveFailed',
        'Failed to save the note — {1}{2}'),
    'متابعة التسليم — الأسطر غير المستلمة': (
        'deliveryTitle', 'Delivery follow-up — undelivered lines'),
    'الفاتورة': ('deliveryInvoiceCol', 'Invoice'),
    'المورد المسؤول': ('deliverySupplierCol',
        'Responsible supplier'),
    'الملاحظة': ('deliveryNoteCol', 'Note'),
    'بلا مورد': ('deliveryNoSupplier', 'No supplier'),
    'إجمالي الكميات غير المستلمة': (
        'deliveryUndeliveredQtyTotal',
        'Total undelivered quantity'),
    'عدد الأسطر غير المستلمة': (
        'deliveryUndeliveredLinesCount', 'Undelivered lines count'),
    'متابعة التسليم.pdf': ('deliveryPdfName',
        'delivery-follow-up.pdf'),
    'متابعة التسليم': ('deliveryTitleShort', 'Delivery follow-up'),
    'بحث بالصنف أو الطرف': ('deliverySearchHint',
        'Search by item or party'),
    'حسب المورد': ('deliveryBySupplier', 'By supplier'),
    'كل الموردين': ('deliveryAllSuppliers', 'All suppliers'),
    'غير مستلم: {1}': ('deliveryUndeliveredOf',
        'Undelivered: {1}'),
    'حسب {1}': ('deliveryByOf', 'By {1}'),
    'لا أسطر غير مستلمة — كل البيع سُلِّم': (
        'deliveryAllDelivered',
        'No undelivered lines — all sales delivered'),
    '{1} · {2} · {3} · المورد: {4}{5}': ('deliveryRowSummary',
        '{1} · {2} · {3} · supplier: {4}{5}'),
    'بلا طرف': ('deliveryNoParty', 'No party'),
    ' · ملاحظة: {1}': ('deliveryNoteSuffix', ' · note: {1}'),
    'ملاحظة التسليم': ('deliveryNoteAction', 'Delivery note'),
    'سُلِّم': ('deliveryDeliveredBadge', 'Delivered'),
    'مجموعات التعبئة': ('unitGroupsTitle', 'Packing groups'),
    'إضافة مجموعة': ('unitGroupsAddGroup', 'Add group'),
    'لا مجموعات بعد — أضف مجموعة تعبئة': (
        'unitGroupsEmptyHint',
        'No groups yet — add a packing group'),
    ' · العوامل مجمدة بعد الحركات': (
        'unitGroupsFactorsFrozenSuffix',
        ' · factors frozen after movements'),
    'بلا مستويات': ('unitGroupsNoLevels', 'No levels'),
    'علبة': ('unitGroupsBoxLevel', 'box'),
    'كرتونة': ('unitGroupsCartonLevel', 'carton'),
    'عامل المستوى {1} عدد صحيح ≥2 — «{2}» غير مقبول': (
        'unitGroupsFactorInvalid',
        'Level {1} factor is a whole number ≥2 — "{2}" is not '
        'accepted'),
    'بطاقة مجموعة تعبئة': ('unitGroupsCardTitle',
        'Packing group card'),
    'مجموعة تعبئة جديدة': ('unitGroupsNewTitle',
        'New packing group'),
    'اسم المجموعة *': ('unitGroupsNameField', 'Group name *'),
    'مثال: تعبئة عامة — والمطابق حرفياً لمجموعة قائمة مرفوض': (
        'unitGroupsNameHint',
        'Example: general packing — and an exact match to an existing '
        'group is rejected'),
    'المستويات أعلى الوحدة الأساسية': (
        'unitGroupsLevelsNote', 'Levels sit above the base unit'),
    'القوالب مقترحة غير حصرية: عدّل أو أضف ما تشاء — والعامل عدد صحيح ≥2 نحو الوحدة الأساسية (قطعة = 1 بذاتها)': (
        'unitGroupsTemplatesNote',
        'The templates are suggestions, not exclusive: edit or add as '
        'you wish — and the factor is a whole number ≥2 toward the '
        'base unit (a piece = 1 by itself)'),
    'العوامل مجمدة بعد وجود حركات على أصناف المجموعة — والمسار الوحيد إضافة وحدة جديدة': (
        'unitGroupsFrozenNote',
        'Factors freeze once movements exist on the group\'s items — '
        'and the only path is adding a new unit'),
    'اسم المستوى {1}': ('unitGroupsLevelNameField',
        'Level {1} name'),
    'العامل': ('unitGroupsFactorCol', 'Factor'),
    'إزالة الصف': ('unitGroupsRemoveRow', 'Remove row'),
    'إضافة مستوى': ('unitGroupsAddLevel', 'Add level'),
    'اسم المجموعة إلزامي': (
        'unitGroupsNameRequired', 'Group name is mandatory'),
    'الاسم مطابق حرفياً لمجموعة قائمة: {1} — اختر اسماً آخر': (
        'unitGroupsNameMatchesExisting',
        'The name exactly matches an existing group: {1} — choose '
        'another name'),
    'المجموعة بلا مستويات — أضف مستوى تعبئة واحداً على الأقل': (
        'unitGroupsNeedsLevel',
        'The group has no levels — add at least one packing level'),
    'اسم المستوى {1} إلزامي': (
        'unitGroupsLevelNameRequired', 'Level {1} name is mandatory'),
    'الاسم «{1}» مكرر داخل المجموعة': (
        'unitGroupsNameDuplicated',
        'The name "{1}" repeats inside the group'),
    'العامل {1} مكرر — وحدتان بحجم واحد داخل المجموعة مرفوض': (
        'unitGroupsFactorDuplicated',
        'The factor {1} repeats — two units of one size inside the '
        'group is rejected'),
    'العامل {1} مكرر — وحدتان بحجم واحد داخل المجموعة مرفوض': (
        'unitGroupsFactorDuplicated',
        'The factor {1} repeats — two units of one size inside the '
        'group is rejected'),
    'الحقول الثلاثة إلزامية — لا فراغات': (
        'firstRunFieldsRequired',
        'The three fields are mandatory — no emptiness'),
    'تعذر إنشاء المدير — تحقق أن اسم الدخول غير مستخدم{1}': (
        'firstRunManagerFailed',
        'Failed to create the manager — check that the login name is '
        'not in use{1}'),
    'سير أول استخدام': ('firstRunWizardTitle', 'First-run wizard'),
    'أهلاً بك في دِقَّة — أربع خطوات قبل أول بيع': (
        'firstRunWelcome', 'Welcome to Diqqah — four steps before the '
        'first sale'),
    'الخطوة 1 — النسخة الاحتياطية الأولى': (
        'firstRunStep1Title', 'Step 1 — the first backup'),
    'من الإعدادات ← النسخ الاحتياطي والاستعادة: أنشئ نسختك الأولى وأخرجها من الجهاز (مشاركة أندرويد أو مجلد ويندوز). والنسخة الدورية بعدها طقس لا يُترك — هي طريق الرجوع الوحيد.': (
        'firstRunStep1Body',
        'From Settings ← backup and restore: create your first '
        'snapshot and get it off the device (Android sharing or a '
        'Windows folder). And periodic backup afterwards is a ritual '
        'not to skip — it is the only way back.'),
    'الخطوة 2 — المستودعات والعملات': (
        'firstRunStep2Title', 'Step 2 — warehouses and currencies'),
    'بطاقة «المستودعات» لضبط مستودعاتك، و«العملات» من الإعدادات لأسعار الصرف اليومية إن عملت بغير العملة الأساسية.': (
        'firstRunStep2Body',
        'The "Warehouses" card to set up your warehouses, and '
        '"Currencies" in Settings for daily exchange rates if you '
        'work in a non-base currency.'),
    'الخطوة 3 — الأصناف والأطراف': (
        'firstRunStep3Title', 'Step 3 — items and parties'),
    'أدخل أصنافك (بضاعة أو تجميعي أو خدمة) ومورديك وعملائك من شاشتي «الأصناف» و«الأطراف»، واضبط مجموعات التعبئة إن بعت بالعلب والكراتين — فكل مستندات المخزون تدخل بها.': (
        'firstRunStep3Body',
        'Enter your items (goods, composite, or service) and your '
        'suppliers and customers from the "Items" and "Parties" '
        'screens, and set up packing groups if you sell by boxes and '
        'cartons — all stock documents enter through them.'),
    'الخطوة 4 — الفترة وأول فاتورة': (
        'firstRunStep4Title', 'Step 4 — the period and first invoice'),
    'افتح فترة الشهر من الإعدادات ثم ابدأ بأول فاتورة شراء يدخل المخزون بكلفته، ثم أول بيع — والقيد يتبع تلقائياً.': (
        'firstRunStep4Body',
        'Open the month\'s period from Settings then start with a '
        'first purchase invoice that brings stock in at its cost, '
        'then the first sale — and the journal entry follows '
        'automatically.'),
    'الدليل الكامل: «البدء السريع» ضمن أدلة دِقَّة — ورسائل الأخطاء برموزها (DQ-xxxx) مشروحة في «مرجع الأخطاء» وشاشة «التشخيص ومرجع الأخطاء» بالإعدادات.': (
        'firstRunManualsNote',
        'The full guide: "Quick start" among the Diqqah manuals — and '
        'error messages with their codes (DQ-xxxx) are explained in '
        '"Error reference" and the "Diagnostics and error reference" '
        'screen in Settings.'),
    'ابدأ الاستخدام': ('firstRunStartAction', 'Start using'),
    'أول تشغيل': ('firstRunFirstRun', 'First run'),
    'دِقَّة — أول تشغيل': ('firstRunAppTitle', 'Diqqah — first run'),
    'أول مستخدم في القاعدة يكون مديراً — إلزامي قبل أي شاشة أخرى': (
        'firstRunManagerNote',
        'The first user in the database is the manager — mandatory '
        'before any other screen'),
    'الاسم': ('firstRunNameField', 'Name'),
    'كلمة المرور': ('firstRunPasswordField', 'Password'),
    'إنشاء المدير': ('firstRunCreateManager',
        'Create the manager'),
    'فشل النسخ الاحتياطي': (
        'remindersBackupFailedTitle', 'Backup failed'),
    'فشل آخر محاولة نسخ: {1} — راجع كتالوج النسخ لمعرفة آخر نسخة سليمة.': (
        'remindersBackupFailedBody',
        'The last backup attempt failed: {1} — see the backups catalog '
        'for the last sound snapshot.'),
    'افتح الكتالوج': ('remindersOpenCatalog', 'Open the catalog'),
    'بلا نسخة احتياطية حديثة': (
        'remindersNoRecentSnapshot', 'No recent backup snapshot'),
    'لم تُنشأ أي نسخة احتياطية بعد — بياناتك بلا حماية.': (
        'remindersNoneYet',
        'No backup snapshot has been created yet — your data is '
        'unprotected.'),
    'مرّ {1} يوماً على آخر نسخة ({2}) — بياناتك بلا حماية حديثة.': (
        'remindersStale',
        '{1} day(s) since the last snapshot ({2}) — your data has no '
        'fresh protection.'),
    'أنشئ نسخة الآن': ('remindersBackupNow', 'Create a snapshot now'),
    'المرفقات خارج آخر نسخة': (
        'remindersAttachmentsOut', 'Attachments outside the last '
        'snapshot'),
    'صور الأصناف تغيّرت ولم تدخل أي نسخة تضم المرفقات بعد.': (
        'remindersAttachmentsNone',
        'Item images changed and have not entered any snapshot with '
        'attachments yet.'),
    'صور الأصناف تغيّرت بعد آخر نسخة تضم المرفقات ({1}).': (
        'remindersAttachmentsSince',
        'Item images changed after the last snapshot with attachments '
        '({1}).'),
    'أنشئ نسخة الآن (مع المرفقات)': (
        'remindersBackupWithAttachments',
        'Create a snapshot now (with attachments)'),
    'الساعية متوقفة بحصة ممتلئة': (
        'remindersQuotaPaused', 'The scheduler is paused on a full '
        'quota'),
    'تخطّت النسخة السارية: استهلاك الحصة بلغ {1}% — تُستأنف تلقائياً متى تحرّر الحيز بتصدير القديم أو حذفه من الكتالوج.': (
        'remindersQuotaPausedBody',
        'Overdue: quota usage reached {1}% — it resumes automatically '
        'once space frees up by exporting or deleting old ones from '
        'the catalog.'),
    'الحصة تقترب من السقف': (
        'remindersQuotaNear', 'The quota is nearing its ceiling'),
    'استُهلك {1}% من سقف حصة مجلد النسخ — عند 95% تتوقف الساعية تلقائياً. صدّر ما يهمك واحذف القديم من الكتالوج.': (
        'remindersQuotaNearBody',
        '{1}% of the backups folder quota ceiling is used — at 95% the '
        'scheduler stops automatically. Export what matters and delete '
        'the old from the catalog.'),
    'السارية بانتظار الشحن': (
        'remindersAwaitingCharge',
        'The pending one awaits charging'),
    'تخطّت النسخة السارية: بطارية أندرويد تحت 20% — تُستأنف تلقائياً بعد الشحن. لا فعل مطلوباً منك.': (
        'remindersBatteryBody',
        'Overdue: Android battery under 20% — it resumes automatically '
        'after charging. No action required from you.'),
    'النسخ الاحتياطي بحماية سليمة — آخر نسخة {1}': (
        'remindersHealthy',
        'Backups are soundly protected — last snapshot {1}'),
    'رُحّل مستند التجميع {1} — المكونات نقصت والناتج دخل بقيمة مكوناته ومجموع قيمة المخزون مستقر': (
        'assemblyPostedDone',
        'Assembly document {1} posted — components decreased and the '
        'output entered at its components\' value with total stock '
        'value stable'),
    'مستند التجميع': ('assemblyTitle', 'Assembly document'),
    'الصنف التجميعي (صاحب الوصفة)': (
        'assemblyCompositeItem', 'The composite item (recipe owner)'),
    'عدد الوحدات المنتجة': (
        'assemblyUnitsProduced', 'Units produced count'),
    'المكونات تُسحب بكميات الوصفة × هذا العدد': (
        'assemblyComponentsNote',
        'Components are drawn at recipe quantities × this count'),
    'وحدة الناتج': ('assemblyOutputUnit', 'Output unit'),
    'معاينة التجميع — ما يُرى هو ما سينفذ': (
        'assemblyPreviewTitle',
        'Assembly preview — what you see is what will run'),
    '{1} — خدمة بلا سحب (قيمتها من البيع لا البناء — F-212)': (
        'assemblyServiceComponent',
        '{1} — a service with no draw (its value from sale not '
        'building — F-212)'),
    'لا حركة ولا قيمة بنائية': (
        'assemblyNoMovement', 'No movement and no build value'),
    'المتاح: {1} — القيمة التقديرية: {2}': (
        'assemblyAvailableLine',
        'Available: {1} — estimated value: {2}'),
    'الناتج: {1} × {2}': ('assemblyOutputLine', 'Output: {1} × {2}'),
    '{1} (بالمستوى) = {2}': ('assemblyLevelEq',
        '{1} (at level) = {2}'),
    'قيمة الدخول (مجموع المكونات المسحوبة): {1} — بلا قيد محاسبي': (
        'assemblyEntryValue',
        'Entry value (sum of drawn components): {1} — with no journal '
        'entry'),
    'ترحيل التجميع': ('assemblyPostAction', 'Post assembly'),
    'آخر التجميعات': ('assemblyRecentList', 'Recent assemblies'),
    ' × {1} (بالمستوى) = {2}': ('assemblyLevelEqSuffix',
        ' × {1} (at level) = {2}'),
    '{1} — {2} — {3} مكوّن — القيمة {4}': (
        'assemblyRowSummary',
        '{1} — {2} — {3} component(s) — value {4}'),
    '{1} — {2} — {3} مكوّن — القيمة {4}': (
        'assemblyRowSummary',
        '{1} — {2} — {3} component(s) — value {4}'),
    'أرصدة الأطراف': ('receivablesTitle', 'Party balances'),
    'أعمار الذمم': ('receivablesAging', 'Balance aging'),
    'مدينة — هم يدينون لنا': (
        'receivablesDebitNote', 'Debit — they owe us'),
    'دائنة — نحن مدينون لهم': (
        'receivablesCreditNote', 'Credit — we owe them'),
    'لا ذمم — كل الحسابات مصفاة': (
        'receivablesAllSettled',
        'No balances — every account is settled'),
    'لا أرصدة بهذا الفلتر': (
        'receivablesNoneInFilter', 'No balances under this filter'),
    'الصافي: هم يدينون لنا {1}': (
        'receivablesNetTheyOwe', 'Net: they owe us {1}'),
    'الصافي: نحن مدينون لهم {1}': (
        'receivablesNetWeOwe', 'Net: we owe them {1}'),
    'الصافي: مصفاة — لا ذمة': (
        'receivablesNetSettled', 'Net: settled — no balance'),
    'كشف حساب — {1}': ('receivablesStatementOf',
        'Statement — {1}'),
    'سند جديد': ('receivablesNewVoucher', 'New voucher'),
    'المدين: {1} — الدائن: {2}': (
        'receivablesDebitCreditLine', 'Debit: {1} — Credit: {2}'),
    'لا قيود مرحّلة على الطرف': (
        'receivablesNoEntries', 'No posted entries on the party'),
    'مدين {1}\nدائن {2}\nالصافي التراكمي: {3}': (
        'receivablesTotalsBlock',
        'Debit {1}\nCredit {2}\nRunning net: {3}'),
    'فوهج الأعمار: ': ('receivablesAgingLensPrefix',
        'Aging lens: '),
    'الإجمالي: {1}': ('receivablesTotalOf', 'Total: {1}'),
    'لا أعمار — لا فواتير آجلة مستحقة': (
        'receivablesNoAging',
        'No aging — no due deferred invoices'),
    'مجموع الفوهة': ('receivablesLensTotal', 'Lens total'),
    'الكل': ('allLabel', 'All'),
    'الطرف': ('partyLabel', 'Party'),
    'التاريخ': ('dateLabel', 'Date'),
    'الكل': ('allLabel', 'All'),
    'الطرف': ('partyLabel', 'Party'),
    'التاريخ': ('dateLabel', 'Date'),
    'مدينة': ('receivablesDebitBadge', 'Debit'),
    'دائنة': ('receivablesCreditBadge', 'Credit'),
    'تشخيص دِقَّة\n': ('diagnosticsTitle', 'Diqqah diagnostics\n'),
    'الإصدار: {1}': ('diagnosticsVersionOf', 'Version: {1}'),
    'إصدار المخطط: {1}': ('diagnosticsSchemaOf', 'Schema version: {1}'),
    'معرف الجهاز: {1}': ('diagnosticsDeviceIdOf', 'Device id: {1}'),
    'عدد سجلات الأخطاء: {1}': (
        'diagnosticsErrorCountOf', 'Error log count: {1}'),
    'آخر الأخطاء (الأحدث أولاً):': (
        'diagnosticsRecentErrorsPrefix',
        'Latest errors (newest first):'),
    '  (لا سجلات)': ('diagnosticsNoRecordsInline', '  (no records)'),
    'تشفير السجلات (p3): غير مفعّل — الحواجز {1}/4': (
        'diagnosticsLogCryptoOffBarriers',
        'Log encryption (p3): off — barriers {1}/4'),
    'تشفير السجلات (p3): غير مفعّل — الملح غائب': (
        'diagnosticsLogCryptoOffSalt',
        'Log encryption (p3): off — salt missing'),
    'تشفير السجلات (p3): مفعّل — الحواجز 4/4 والملح قائم ومختوم {1} حدثاً': (
        'diagnosticsLogCryptoOn',
        'Log encryption (p3): on — barriers 4/4 with salt standing and '
        'sealed over {1} event(s)'),
    'نسخة تطوير (بلا حقن إصدار)': (
        'diagnosticsDevBuild', 'Development build (no version '
        'injection)'),
    'التشخيص': ('diagnosticsTab', 'Diagnostics'),
    'النظام': ('diagnosticsSystemTab', 'System'),
    'تشفير السجلات (p3): …': (
        'diagnosticsLogCryptoLoading', 'Log encryption (p3): …'),
    'آخر الأخطاء': ('diagnosticsErrorsTab', 'Latest errors'),
    'لا سجلات — لا خطأ مسجلاً بعد (سجل append-only لا يحذف ولا يفرَّغ).': (
        'diagnosticsNoErrors',
        'No records — no logged error yet (an append-only log that is '
        'never deleted or emptied).'),
    'عدد السجلات الكلي: ظهور آخر 50 من {1}': (
        'diagnosticsRecordCount',
        'Total record count: showing the last 50 of {1}'),
    'السياق: {1} — ': ('diagnosticsContextPrefix', 'Context: {1} — '),
    'مرجع الرموز DQ-xxxx': (
        'diagnosticsCodesReference', 'DQ-xxxx codes reference'),
    'كل رمز برسالة رفض يعني مدخلاً بالمرجع أدناه — و{1} فاصلة ما ليس بالسجل.': (
        'diagnosticsCodesNote',
        'Every code with a rejection message has an entry in the '
        'reference below — and {1} is what separates what is not in '
        'the record.'),
    'مشاركة التشخيص': ('diagnosticsShareAction',
        'Share diagnostics'),
    'الصنف خدمة بلا مخزون — التحويل بضاعة حصراً': (
        'transfersServiceRejected',
        'The item is a service with no stock — transfer is for goods '
        'only'),
    'الكمية يجب أن تكون موجبة بالوحدة الأساسية': (
        'transfersQtyPositive',
        'The quantity must be positive in the base unit'),
    'التحويل من المستودع إلى نفسه مرفوض — مستودعان مختلفان': (
        'transfersSameWarehouse',
        'Transfer from a warehouse to itself is rejected — two '
        'different warehouses'),
    'رُحّل التحويل {1} — ورصيد الطرفين تحدث فوراً': (
        'transfersPostedDone',
        'Transfer {1} posted — and both parties\' balances update '
        'immediately'),
    'تحويل بين مستودعين': ('transfersTitle',
        'Transfer between two warehouses'),
    'أضف أصناف التحويل (بالوحدة الأساسية)': (
        'transfersAddItemsHint',
        'Add the transfer items (in the base unit)'),
    'المتاح بالمصدر يظهر بجانب السطر': (
        'transfersAvailableHint',
        'Source availability appears beside the line'),
    'المتاح بالمصدر: {1}': (
        'transfersAvailableOf', 'Available at source: {1}'),
    'آخر التحويلات': ('transfersRecentList', 'Recent transfers'),
    '{1} — {2} صنف — القيمة {3}': (
        'transfersRowSummary', '{1} — {2} item(s) — value {3}'),
    'الصندوق «{1}» سيُعطل مع حسابه {2} — والتعطيل آمن بلا أرصدة حصراً': (
        'boxesDisableBody',
        'Cashbox "{1}" will be disabled with its account {2} — and '
        'disabling is safe only with no balances'),
    'عُطّل الصندوق «{1}» وحسابه {2} معه': (
        'boxesDisabledDone',
        'Cashbox "{1}" disabled with its account {2}'),
    'الصناديق': ('boxesTitle', 'Cashboxes'),
    'السندات والتحويلات والتسويات': (
        'boxesIntroNote', 'Vouchers, transfers, and adjustments'),
    'صندوق جديد': ('boxesNewTitle', 'New cashbox'),
    'لا صناديق بعد — أضف أول صندوق بزر «صندوق جديد»': (
        'boxesEmptyHint',
        'No cashboxes yet — add the first one with "New cashbox"'),
    'تعطيل الصندوق': ('boxesDisableAction',
        'Disable the cashbox'),
    '{1}حساب {2} · {3}{4}': ('boxesRowLine',
        '{1}account {2} · {3}{4}'),
    'اسم الصندوق إلزامي': (
        'boxesNameRequired', 'Cashbox name is mandatory'),
    'اسم الصندوق': ('boxesNameField', 'Cashbox name'),
    'يُنشأ معه حسابه الورقي 111x التالي آلياً': (
        'boxesAccountNote',
        'Its next paper account 111x is created with it '
        'automatically'),
    'العملة — وسند الصندوق بعملته حصراً': (
        'boxesCurrencyNote',
        'The currency — and the cashbox voucher works in its '
        'currency only'),
    'إنشاء الصندوق': ('boxesCreateAction', 'Create the cashbox'),
    'إنشاء الصندوق': ('boxesCreateAction', 'Create the cashbox'),
    'تعطيل الصندوق؟': ('boxesDisableTitle', 'Disable the cashbox?'),
    'الدفتر المحاسبي': ('ledgerTitle', 'Accounting ledger'),
    'لا حسابات — الدليل فارغ': (
        'ledgerNoAccounts', 'No accounts — the chart is empty'),
    'دليل الحسابات — {1} حساباً منها {2} ورقة تفتح كشف حسابها': (
        'ledgerChartSummary',
        'The chart of accounts — {1} account(s) of which {2} sheets '
        'open their statements'),
    ' • مجموعة': ('ledgerGroupSuffix', ' • group'),
    'الرصيد الختامي: صفر — متوازن': (
        'ledgerClosingZero', 'Closing balance: zero — balanced'),
    'الرصيد الختامي: {1} {2}': (
        'ledgerClosingOf', 'Closing balance: {1} {2}'),
    'كشف الحساب — {1}': ('ledgerStatementOf', 'Account statement — {1}'),
    'مدين: {1} — دائن: {2}': (
        'ledgerDebitCreditLine', 'Debit: {1} — Credit: {2}'),
    'لا قيود مرحّلة على الحساب': (
        'ledgerNoEntries', 'No posted entries on the account'),
    'مدين {1}\nدائن {2}\nالرصيد التراكمي: {3}': (
        'ledgerTotalsBlock',
        'Debit {1}\nCredit {2}\nRunning balance: {3}'),
    ' • معطّل': ('ledgerDisabledSuffix', ' • disabled'),
    'لا أسطر': ('printNoLines', 'No lines'),
    'طُبع من دقة': ('printPrintedBy', 'printed by Diqqah'),
    'الصورة': ('printImageWord', 'Image'),
    'مستند': ('printDocumentWord', 'Document'),
    'الرقم الضريبي: {1}': (
        'printTaxNumberOf', 'Tax number: {1}'),
    'مستند من دِقَّة': ('printDocumentFrom',
        'A document from Diqqah'),
    'الطباعة المباشرة غير مدعومة على هذه المنصة — استخدم «مشاركة PDF» لحفظه أو إرساله — {1}{2}': (
        'printDirectUnsupported',
        'Direct printing is not supported on this platform — use '
        '"Share PDF" to save or send it — {1}{2}'),
    'مستند من دِقَّة': ('printDocumentFrom',
        'A document from Diqqah'),
    'دِقَّة — نظام المحاسبة العربي': (
        'printAppBranding', 'Diqqah — Arabic accounting system'),
    'الكميات': ('deliverySummaryQuantities', 'Quantities'),
    'الأسطر': ('deliverySummaryLines', 'Lines'),
    'مستلم {1} من {2}': ('deliverySummaryReceivedOf',
        'received {1} of {2}'),
    'مستلم {1} من {2} {3}': ('deliverySummaryReceivedOfUnit',
        'received {1} of {2} {3}'),
    '{1} — اكتمل التسليم': ('deliverySummaryComplete',
        '{1} — delivery complete'),
    '{1} — المتبقي: {2} {3}': ('deliverySummaryRemainingUnit',
        '{1} — remaining: {2} {3}'),
    '{1} — المتبقي: {2}': ('deliverySummaryRemaining',
        '{1} — remaining: {2}'),
    'لا شيء': ('deliverySummaryNothing', 'Nothing'),
    '{1} من {2}': ('deliverySummaryOfTotal', '{1} of {2}'),
    'دِقَّة': ('mainAppWord', 'Diqqah'),
    'فشل حمل جذر السجلات من الخزنة — بقيت السجلات بالجذر الإرثي المضمّن (انخفاض موثق): {1}': (
        'mainVaultRootFailed',
        'Failed to load the log root from the vault — logs stayed on '
        'the embedded legacy root (documented degradation): {1}'),
    'ترحيل الصور للتشفير: {1} نجح و{2} فشل — تُعاد المحاولة عند الافتتاح التالي': (
        'mainImagesMigration',
        'Image migration for encryption: {1} succeeded and {2} failed '
        '— retried at the next launch'),
    'رمز استرداد نسخك — سجّله خارج الجهاز': (
        'mainRecoveryCodeTitle',
        'Your snapshots recovery code — record it off the device'),
    'نسخك الجديدة بجيل الخزنة تُفك على هذا الجهاز تلقائياً — وعلى جهاز آخر بهذا الرمز فقط (أو بكلمة المرور للمقفلة منها). اكتبه ورقياً الآن واحفظه خارج الجهاز: فقد الخزنة بلا رمز يعني الرجوع لنسخك القديمة.\nيبقى الرمز قابلاً للعرض من الإعدادات متى شئت.': (
        'mainRecoveryCodeBody',
        'Your new vault-generation snapshots open on this device '
        'automatically — and on another device with this code only (or '
        'with the password for the locked ones). Write it down now and '
        'keep it off the device: losing the vault without the code '
        'means falling back to your old snapshots.\nThe code remains '
        'viewable in Settings whenever you wish.'),
    'نُسخ الرمز للحافظة': ('mainCodeCopied',
        'The code was copied to the clipboard'),
    'نسخ': ('mainCopyAction', 'Copy'),
    'سجّلته': ('mainRecordedAction', 'Recorded it'),
    'لم يُجرَ التثبيت بعد': (
        'pbkdf2NotAttestedYet', 'Not attested yet'),
    'دِقَّة-تثبيت-س221': ('pbkdf2AttestTag', 'diqqah-attest-s221'),
    'جواب القناة فارغ': (
        'pbkdf2EmptyChannelReply', 'Empty channel reply'),
    'قناة غائبة (ويندوز/الاختبارات) — الخالص س219': (
        'pbkdf2ChannelMissing',
        'Channel missing (Windows/tests) — pure S219'),
    'فشل قناة الأصيلة — الخالص س219': (
        'pbkdf2NativeChannelFailed',
        'Native channel failed — pure S219'),
    'جواب أصيل مخالف للمتجه — أُبطل وأُبقي الخالص س219': (
        'pbkdf2NativeMismatch',
        'Native reply disagrees with the vector — invalidated and kept '
        'pure S219'),
    'الأصيلة مثبتة بتحقق ذاتي (1000 تكراراً)': (
        'pbkdf2NativeAttested',
        'The native one is attested with self-verification (1000 '
        'iterations)'),
    'جواب القناة الأصيلة فارغ': (
        'pbkdf2NativeEmptyReply', 'Empty native channel reply'),
    'فُكّ التثبيت (اختبارات)': (
        'pbkdf2UnattestedForTests', 'Attestation lifted (tests)'),
    'خطأ افتتاح دِقَّة\n\n{1}\n': (
        'gateErrorTitle', 'Diqqah startup error\n\n{1}\n'),
    'تعذر افتتاح التطبيق': (
        'gateErrorHeading', 'The app failed to start'),
    'فشلٌ في خطوة من خطوات الافتتاح — رسالته الحقيقية أدناه كاملة. لا تحذف التطبيق إطلاقاً: بياناتك محفوظة بملف القاعدة، وإعادة المحاولة آمنة دائماً.': (
        'gateErrorBody',
        'A startup step failed — its real message is below in full. '
        'Never delete the app: your data is kept in the database file, '
        'and retrying is always safe.'),
    'إعادة المحاولة': ('gateErrorRetry', 'Retry'),
    'مشاركة الخطأ': ('gateErrorShare', 'Share the error'),
    'تقرير المخزون': ('printImageStockReport',
        'Stock report'),
    'تقارير الحركة والمشتريات': (
        'printImageMovementReports',
        'Movement and purchase reports'),
    'إطار صورة الصنف': ('itemCropTitle', 'Item image frame'),
    'الصورة كاملة داخل الإطار افتراضياً — قرّب بالشريط أو بإصبعين واسحب لتأطير ما تشاء ثم أكّد': (
        'itemCropHint',
        'The full image fits the frame by default — zoom with the '
        'slider or two fingers and drag to frame what you want then '
        'confirm'),
    'الصورة كاملة': ('itemCropFullImage', 'Full image'),
    'تأكيد الإطار': ('itemCropConfirm', 'Confirm frame'),
    'المتابعات': ('followupsTitle', 'Follow-ups'),
    'لا متابعات الآن — كل شيء متابَع': (
        'followupsEmpty', 'No follow-ups now — everything is followed'),
    'تجميع ما يحتاج انتباهك فوق مصادره القائمة — لا يمنع العمل، وكل متابعة صالحة منفردة.': (
        'followupsIntro',
        'A gathering of what needs your attention above its standing '
        'sources — it does not block work, and every follow-up is '
        'valid on its own.'),
    'تعديل التاريخ من شاشة الفترات': (
        'followupsEditDateHint',
        'Edit the date from the periods screen'),
    'مسح باركود': ('itemMediaScanBarcode', 'Scan barcode'),
    'تعذر فتح الكاميرا — تحقق من إذن الكاميرا أو أغلق تطبيقاً يحتجزها ثم أعد المحاولة': (
        'itemMediaCameraFailed',
        'Failed to open the camera — check camera permission or close '
        'an app holding it then retry'),
    'نظام (يتبع الجهاز)': ('themeSystem', 'System (follows device)'),
    'نهاري': ('themeLight', 'Light'),
    'ليلي': ('themeDark', 'Dark'),
    'مجلد الصور غير مهيأ — أعد فتح التطبيق ثم أعد المحاولة': (
        'itemImagesNotReady',
        'The images folder is not ready — reopen the app then retry'),
    '[٫،,]': ('inputDecimalSeparators', '[.,]'),
    '{1} (هـ {2})': ('hijriSuffix', '{1} (AH {2})'),
    'ل.س': ('currencySypAbbr', 'SYP'),
    'نسخ المعرّف': ('contextCopyId', 'Copy id'),
    'نُسخ المعرّف إلى الحافظة': (
        'contextCopyIdDone', 'The id was copied to the clipboard'),
    'فشل نسخة {1}: {2}': ('backupCenterSnapshotFailedOf',
        'Snapshot {1} failed: {2}'),
    'اختيار التاريخ': ('datePickerTitle', 'Pick a date'),
    'ساحل': ('fontSahelName', 'Sahel'),
    'عرض المزيد — الباقي {1}': (
        'listShowMoreRemaining', 'Show more — {1} remaining'),
    'عرض المزيد — الباقي {1}': (
        'listShowMoreRemaining', 'Show more — {1} remaining'),
    'لا صفوف': ('reportNoRows', 'No rows'),
}