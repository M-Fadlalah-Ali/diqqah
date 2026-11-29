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
}
