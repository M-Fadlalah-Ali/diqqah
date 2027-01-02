// س238 (المرحلة د-1 — D-241/1): فهرس البيانات الإنكليزية بصنف «SEn» —
// أعضاؤه مطابقة لSAr بstrings_ar.dart اسماً وترتيباً ووسائط قوالبه
// (عقد س232 حرفاً) — والوصول من الشاشات بالوكيل «S» وحده
// بapp_strings.dart، وحارس التكافؤ (scripts/l10n_parity_s238.py داخل
// CI) يضبط الاسم والترتيب والوسائط فلا ترجمة مفقودة تدخل البناء.
//
// عرف الترجمة: اسما اللغتين بلسانيهما حرفاً في الفهرسَين معاً، واسم
// المنشأة «دِقَّة» يُعرَّب حروفاً «Diqqah» (علامة المنشأة لا تُترجم
// معنى)، والوحدات المحاسبية (مدين/دائن) بمصطلح المحاسبة الإنكليزية
// (Debit/Credit) — وباقي النصوص ترجمة أمينة للمعنى بلسان المستخدم
// الإنكليزي لا حرفية للتركيب.
library;

/// فهرس النصوص الإنكليزية — صنف البيانات «SEn».
///
/// القيم الثابتة بيانات خالصة، والقوالب ذات الوسائط توابع، والوسائط
/// Object? فاستيفاؤها يطابق حرفاً ($x بلا تغيير).
abstract final class SEn {
  // ===== مشترك — عابرة الشاشات الثلاث =====
  static const String allLabel = 'All';
  static const String amountLabel = 'Amount';
  static const String cancelAction = 'Cancel';
  static const String dateLabel = 'Date';
  static const String descriptionLabel = 'Description';
  static const String exportCsv = 'Export CSV';
  static String exportFailed(Object? p1, Object? p2) => 'Could not generate the export — ${p1}${p2}';
  static const String fromDateLabel = 'From (YYYY-MM-DD)';
  static const String itemLabel = 'Item';
  // س374 (polish batch point 7): friendly load-failure wording — a
  // message with its code (raw error text goes to the log, not to the
  // user's language — س107 عرف).
  static String loadFailedOf(Object? p1) => 'Could not load ${p1}';
  static const String moneyFieldCapError =
      'The amount exceeds the 999 trillion typing cap';
  static const String moneyFieldStorageError =
      'The amount exceeds the safe precise-storage limit';
  static const String partyLabel = 'Party';
  static String printFailed(Object? p1, Object? p2) => 'Could not generate the print — ${p1}${p2}';
  static const String printOrPdf = 'Print / PDF';
  static const String purchasesLabel = 'Purchases';
  static const String quantityLabel = 'Quantity';
  static const String salesLabel = 'Sales';
  static const String statusLabel = 'Status';
  static const String toDateLabel = 'To (YYYY-MM-DD)';
  static const String totalLabel = 'Total';
  static const String viewButton = 'View';

  // ===== الفواتير — الشاشة الكبرى الأولى =====
  static const String addLine = 'Add line';
  static const String addSelected = 'Add selected';
  static const String allStatuses = 'All statuses';
  static const String allTypes = 'All types';
  static String amountWith(Object? p1) => 'Amount ${p1}';
  static const String assemblySuffix = ' (bundle)';
  static const String availableLabel = 'Available';
  static const String availableReady = 'Available (ready)';
  static String availableWithReserved(Object? p1, Object? p2) => '${p1} (reserved ${p2})';
  static const String awaitingDelivery = 'Awaiting delivery';
  static const String awaitingReceipt = 'Awaiting receipt';
  static const String backToEdit = 'Back to edit';
  static String balanceNow(Object? p1, Object? p2) => 'Balance now: ${p1} ${p2}';
  static const String barcodeNotLinked = 'Code not linked to any item';
  static const String baseLabel = 'Base';
  static String baseUnitSuffix(Object? p1) => '${p1} (base)';
  static String byBasis(Object? p1) => 'By ${p1}';
  static const String cashBoxLabel = 'Cash box';
  static const String cashCreditExplainer = 'Cash (cash requires a box — credit requires a party)';
  static const String cashLabel = 'Cash';
  static const String cashOption = 'Cash';
  static const String clearBarcode = 'Clear barcode';
  static const String clearFiltersLabel = 'Clear filters';
  static const String countingBasis = 'Counting basis';
  static String creditLimitExceededBody(Object? p1, Object? p2, Object? p3, Object? p4) => 'The balance of "${p1}" after this invoice is ${p2} — it exceeds the allowed limit ${p3} by ${p4}.\nThis is an advisory, not a block — the decision is yours.';
  static const String creditLimitExceededTitle = 'Credit limit exceeded';
  static const String creditOption = 'Credit';
  static const String customerNeedsParty = 'Customer';
  static String dateAndPayment(Object? p1, Object? p2, Object? p3) => 'Date ${p1} · Payment ${p2}${p3}';
  static const String dateWithFormatHint = 'Date (YYYY-MM-DD)';
  static const String deleteLine = 'Delete line';
  static const String deliverAll = 'Deliver all';
  static const String deliveredShort = 'Delivered';
  static const String delivererLabel = 'Deliverer';
  static String deliveryFlagFailed(Object? p1) => 'Could not update the delivery flag — ${p1}';
  static const String deliveryNoteKeeperCopyTitle = 'Delivery note — storekeeper copy (no prices)';
  static String derivedFromBase(Object? p1) => 'Derived from base ×${p1}';
  static const String descriptionOptional = 'Description';
  static const String discountLabel = 'Discount';
  static const String discountModeAmountLabel = 'Amount';
  static const String discountModeRateLabel = 'Percent';
  static const String documentCurrency = 'Document currency';
  static const String documentLabel = 'Document';
  static const String draftBanner = 'Draft — not posted yet; stock and ledger untouched.';
  static String draftExplainer(Object? p1) => 'A saved draft touches no stock, ledger or payables until posted.${p1}';
  static const String draftHoldsStockNote = ' With the setting enabled, its quantities are reserved from stock and cannot be sold to others until posted or deleted.';
  static const String draftLabel = 'Draft';
  static String draftSavedBy(Object? p1, Object? p2) => 'Draft saved by ${p1} (as "${p2}") — posting is by them or anyone granted the gate.';
  static const String draftSuffix = ' · Draft';
  static const String draftsLabel = 'Drafts';
  // s251/D-280: leaving-form confirmation for unsaved edits.
  static const String discardEditsTitle = 'Unsaved changes';
  static const String discardEditsBody = 'Leaving the form discards what you typed but have not saved.';
  static const String keepEditingAction = 'Keep editing';
  static const String discardAndLeaveAction = 'Discard and leave';
  static const String dueDateOptional = 'Due date';
  static String equalsInBase(Object? p1, Object? p2) => 'Equals ${p1} ${p2} in base';
  static String equivalentIn(Object? p1) => 'Equivalent in ${p1}';
  static String equivalentInBase(Object? p1, Object? p2) => 'Equivalent in base: ${p1} ${p2}';
  static String equivalentTrailing(Object? p1, Object? p2) => 'Equivalent in ${p1} ${p2} · ';
  static const String exchangeRateScaleHint =
      'Exchange rate snapshot (e.g. 15000 means 1 USD = 15,000 SYP)';
  // D-273 (س250): funnel tooltip and search-lens tooltip on the top bar.
  static const String filtersAction = 'Filters';
  static const String searchAction = 'Search';
  static const String fullCodeBluetoothHint = 'A full code fetches the item directly — a Bluetooth scanner types into it and sends Enter';
  static const String fullyReceived = 'Fully received';
  // s442 (FX revaluation at close — FX item 2): the preview button tongue.
  static const String currencyEstimatedNetBase = 'Estimated net (base)';
  static String fxRateStaleWarning(Object? days) =>
      'Latest recorded rate is stale (older than ${days} days) — update it in Currencies';
  static const String fxRevalTitle = 'Revalue currencies';
  static const String fxRevalEmpty =
      'No revaluation differences — balances already at latest rates';
  static String fxRevalRateLine(Object? code, Object? rate, Object? date) =>
      '${code} — latest rate ${rate} dated ${date}';
  static String fxRevalNoRate(Object? code) =>
      '${code} — no recorded rate, not revalued';
  static String fxRevalGainLine(Object? amount) =>
      'Net revaluation gain ${amount} (credit FX gains 44)';
  static String fxRevalLossLine(Object? amount) =>
      'Net revaluation loss ${amount} (debit FX losses 55)';
  static const String fxRevalPost = 'Post revaluation';
  static String fxRevalPostedDone(Object? n) => 'Revalued ${n} currencies';
  // s444 (CSV rates import — approved improvement): import tongues.
  static const String ratesImportAction = 'Import rates from a CSV file';
  static const String ratesImportConfirmTitle = 'Confirm rates import';
  static String ratesImportConfirmBody(
          Object? code, Object? count, Object? first, Object? last) =>
      'Will import ${count} rates for ${code} dated ${first} to ${last} — '
      'no stored rate is edited (F-121).';
  static String ratesImportDone(Object? code, Object? count) =>
      'Imported ${count} rates for ${code} from the file.';
  static const String ratesImportEmpty =
      'No valid rate rows in the file — nothing imported.';
  static String ratesImportRejects(Object? count) =>
      'Whole file rejected (${count} rejects) — all or nothing:\n';
  // s444 (answer 8 — accepted start of the indicative display): the
  // trial-balance note when foreign-currency positions exist.
  static const String fxBalancesIndicativeNote =
      'Foreign-currency balances are shown at their recorded snapshot '
      'rates — indicative values until revaluation at close';
  // s453 (D-220 executed — units wave by owner): fixed-assets strings.
  static const String homeAssetsNav = 'Fixed assets';
  static const String homeAssetsNavDesc = 'Asset cards and their monthly depreciation installments';
  static const String homePayrollNav = 'Payroll & accruals';
  static const String homePayrollNavDesc = 'Recurring monthly expense accruals against 213';
  static const String homeBudgetsNav = 'Planning and budget estimates'; // س463
  static const String homeBudgetsNavDesc = 'Per-account estimate by period with actual comparison'; // س463: الدورات
  static const String homeAuditNav = 'Audit log';
  static const String homeAuditNavDesc = 'Append-only system events with actor and time';
  static const String fixedAssetsTitle = 'Fixed assets & depreciation';
  static const String fixedAssetsIntro =
      'Each asset card with its cost and life — purchase posts a payment '
      'voucher on account 121; monthly depreciation debits 599 against '
      'accumulated 122.';
  static const String fixedAssetsAddAction = 'Add asset';
  static const String fixedAssetsNameLabel = 'Asset name';
  static const String fixedAssetsCostLabel = 'Asset cost (SYP)';
  static const String fixedAssetsSalvageLabel = 'Salvage value (optional)';
  static const String fixedAssetsLifeLabel = 'Life in months';
  static const String fixedAssetsBoxLabel = 'Paying cash box';
  static const String fixedAssetsConfirmTitle = 'Confirm asset purchase?';
  static String fixedAssetsConfirmBody(Object? name, Object? cost,
          Object? months, Object? monthly) =>
      'Asset "${name}" with cost ${cost} over ${months} months — purchase '
      'posts a payment voucher from the box on 121, and its monthly '
      'installment ${monthly} starts next month.';
  static String fixedAssetsCreatedDone(Object? name) =>
      'Asset "${name}" recorded and paid from the box.';
  static const String fixedAssetsPostMonthAction = 'Post depreciation installments';
  static const String fixedAssetsPostMonthConfirmTitle = 'Post depreciation?';
  static String fixedAssetsPostMonthConfirmBody(Object? months) =>
      'Posts the next installment for every unfinished asset — ${months} '
      'installment(s) as a general journal entry (debit 599 depreciation / '
      'credit 122 accumulated) strictly in sequence.';
  static String fixedAssetsPostMonthDone(Object? n) =>
      'Posted ${n} depreciation installment(s).';
  static const String fixedAssetsPostMonthNone =
      'No installments due now — assets are either fully depreciated or their next installment is in the future.';
  static String fixedAssetsDepreciatedOf(Object? posted, Object? total) =>
      'Installments paid ${posted} of ${total}';
  static const String fixedAssetsFullyDeprecipated = 'Fully depreciated';
  static String fixedAssetsBoughtOn(Object? date) => 'Purchased on ${date}';
  static const String fixedAssetsEmpty = 'No assets yet — add the first one.';
  static const String fixedAssetsErrorSalvage =
      'Salvage value must be below the cost — no life without depreciation';
  static const String fixedAssetsErrorLife =
      'Life in months between 1 and 600';
  static const String fixedAssetsErrorName = 'Asset name between 3 and 80 characters';
  static const String fixedAssetsErrorCost = 'Asset cost must be positive';
  static const String fixedAssetsErrorDate = 'Purchase date invalid or in the future';
  static const String payrollTitle = 'Payroll & recurring accruals';
  static const String payrollIntro =
      'A recurring monthly accrual: debit the expense account / credit 213 accrued expenses — payment later via an ordinary payment voucher on 213.';
  static const String payrollAddAction = 'Register accrual';
  static const String payrollNameLabel = 'Description';
  static const String payrollAccountLabel = 'Expense account code';
  static const String payrollAmountLabel = 'Amount (SYP)';
  static const String payrollMonthLabel = 'Month (YYYY-MM-01)';
  static const String payrollConfirmTitle = 'Register this accrual?';
  static String payrollConfirmBody(Object? account, Object? month,
          Object? amount) =>
      'A recurring accrual on account $account for month $month with amount $amount will be registered — a general journal entry (debit expense / credit 213) with no cash box and no voucher: an accrual, not a payment.';
  static String payrollCreatedDone(Object? month) =>
      'Accrual for month $month registered.';
  static String payrollAccountOf(Object? code) => 'Account $code';
  static String payrollMonthOf(Object? month) => 'Month $month';
  static const String payrollEmpty = 'No accruals yet — add the first one.';
  static const String payrollErrorName = 'Description between 3 and 80 characters';
  static const String payrollErrorAccount = 'Expense account code between 2 and 6 digits';
  static const String payrollErrorMonth = 'Month as YYYY-MM-01, not in the future';
  static const String payrollErrorAmount = 'Amount must be positive';
  static const String budgetsTitle = 'Planning and budget estimates'; // س463: التسمية الموحدة بأمره
  static const String budgetsIntro =
      'One line per leaf account per fiscal year — actuals computed from posted journal entries at display time (no stored figures).';
  static const String budgetsAddAction = 'Add budget line';
  static const String budgetsAccountLabel = 'Target account code';
  static const String budgetsAmountLabel = 'Annual budget (SYP)';
  static String budgetsYearNote(Object? year, Object? period) =>
      'Budget for year $year — one line per leaf account.';
  static const String budgetsConfirmTitle = 'Register this budget line?';
  static String budgetsConfirmBody(Object? account, Object? year,
          Object? amount) =>
      'A budget of $amount on account $account for year $year will be registered — planning figures with no journal entries; actuals are compared at display.';
  static String budgetsSavedDone(Object? account) =>
      'Budget line for $account saved.';
  static String budgetsActualOf(Object? actual, Object? budgeted) =>
      'Actual $actual of budget $budgeted';
  static const String budgetsEmpty = 'No budget lines yet — add the first one.';
  static const String budgetsErrorAccount = 'Account code between 2 and 6 digits';
  static const String budgetsErrorYear = 'Budget year is four digits';
  static const String budgetsErrorAmount = 'Budget must be positive';
  // ═══ س463 (الموازنات التقديرية بالدورات): ألسنة الدورات ═══
  static const String budgetsPeriodYearLabel = 'Year';
  static const String budgetsPeriodHalfLabel = 'Half';
  static const String budgetsPeriodQuarterLabel = 'Quarter';
  static const String budgetsPeriodMonthLabel = 'Month';
  static const String budgetsPeriodPickLabel = 'Pick the month';
  static String budgetsPeriodHalfOf(Object? n) => 'Half $n';
  static String budgetsPeriodQuarterOf(Object? n) => 'Quarter $n';
  static String budgetsPeriodMonthOf(Object? n) => 'Month $n';
  static const String budgetsPeriodFullYear = 'Full year';
  static const String budgetsErrorPeriod =
      'The period is one of the four with its valid number';
  static const String budgetsRowPeriodLabel = 'Line period';
  static const String auditTitle = 'Audit log';
  static String auditEventOf(Object? entity, Object? action) =>
      '$entity — $action';
  static String auditEntityOf(Object? id) => 'Entity $id';
  static String auditUserOf(Object? id) => 'User $id';
  static const String auditEmpty = 'No events yet — the log builds with work.';
  // ═══ س458 (سجل الشيكات — الوحدة الخامسة): لسان الشيكات ═══
  static const String homeChequesNav = 'Cheque register';
  static const String homeChequesNavDesc = 'Incoming and outgoing cheques with due dates and settlement';
  static const String chequesTitle = 'Cheque register';
  static const String chequesIntro = 'Operational tracking of cheques with issue and due dates and settlement — no ledger entries: posting stays with your existing voucher on the bank account';
  static const String chequesEmpty = 'No cheques registered yet — add the first one.';
  static const String chequesBoxLabel = 'Bank account';
  static const String chequesNoBankBoxes = 'No bank-account box yet — create one from the cash boxes screen first';
  static const String chequesPickBoxFirst = 'Pick the cheque bank account first';
  static String chequesRowLine(Object? box, Object? amount, Object? due, Object? status) =>
      '$box — $amount — due $due ($status)';
  static const String chequesConfirmTitle = 'Confirm cheque registration?';
  static const String chequeAddAction = 'Register cheque';
  static const String chequeNumberLabel = 'Cheque number';
  static const String chequePartyNumberLabel = 'Party number';
  static const String chequeIssueDateLabel = 'Issue date (YYYY-MM-DD)';
  static const String chequeDueDateLabel = 'Due date (YYYY-MM-DD)';
  static const String chequeAmountLabel = 'Amount (SYP)';
  static const String chequeDirReceived = 'Incoming (we collect)';
  static const String chequeDirIssued = 'Outgoing (we pay)';
  static String chequeConfirmBody(Object? number, Object? direction, Object? amount, Object? due) =>
      'Cheque $number — $direction — amount $amount due on $due';
  static String chequeSavedDone(Object? number) =>
      'Cheque $number registered';
  static const String chequesErrorNumber = 'Cheque number is between 2 and 40 characters';
  static const String chequesErrorParty = 'Party number is empty or longer than 40 characters';
  static const String chequesErrorDirection = 'Unknown direction — pick incoming or outgoing';
  static const String chequesErrorDates = 'Both dates as YYYY-MM-DD — the due date cannot precede the issue date';
  static const String chequesErrorAmount = 'The amount is positive within the cap';
  static const String chequeStatusPending = 'Pending';
  static const String chequeStatusSettledReceived = 'Collected';
  static const String chequeStatusSettledIssued = 'Paid';
  static const String chequeStatusReturned = 'Returned';
  static const String chequeStatusWord = 'Status';
  static const String chequeDetailTitle = 'Cheque details';
  static String chequeSettledOn(Object? date) => 'Settled on $date';
  static const String chequeCollectTodayAction = 'Collect today';
  static const String chequePayTodayAction = 'Pay today';
  static const String chequeReturnAction = 'Return (bounced)';
  static const String chequeSettleConfirmTitle = 'Confirm cheque settlement?';
  static String chequeSettleConfirmBody(Object? number, Object? status) =>
      'Cheque $number → $status today';
  static const String chequeSettleDoAction = 'Settle';
  static String chequeSettleDone(Object? number, Object? status) =>
      'Cheque $number settled ($status)';
  static const String inDocumentCurrency = 'In document currency';
  static const String inStockShort = 'In stock';
  static String inUnit(Object? p1) => 'In ${p1}';
  static const String invoiceDetailsTitle = 'Invoice details';
  static const String invoiceDiscountAmountHint =
      'Invoice discount by amount (SYP)';
  static const String invoiceDiscountPercentHint = 'Invoice discount percent';
  static String invoiceFromOrder(Object? p1) => 'Invoice from order ${p1}';
  static String invoiceNewBadge(Object? p1) => '${p1} — new';
  static String invoiceOfNumber(Object? p1, Object? p2) => 'Invoice ${p1} — ${p2}';
  static const String invoicePosted = 'Invoice posted';
  static const String invoicesCount = 'Invoice count';
  static const String invoicesLog = 'Invoice log';
  static const String invoicesLogCsv = 'Invoice log.csv';
  static const String invoicesLogPdf = 'Invoice log.pdf';
  static const String invoicesLogXlsx = 'Invoice log.xlsx';
  static const String invoicesTitle = 'Invoices';
  static const String itemNameLabel = 'Item name';
  static const String itemNumberLabel = 'Item number';
  static String itemWithNumber(Object? p1) => 'Item #${p1}';
  static const String keepAsDraft = 'Keep as draft';
  static const String last7DaysPreset = 'Last 7 days';
  static const String yesterdayPreset = 'Yesterday';
  static const String lastMonthPreset = 'Last month';
  // s251/D-278: the label is quantity + date (owner's word: replace
  // the invoice number with the quantity).
  static String lastPriceWithParty(Object? p1, Object? p2) => 'Last price with ${p1} — ${p2}';
  static const String levelLabel = 'Level';
  static const String lineDiscountOptional = 'Line discount';
  static String lineTotal(Object? p1) => 'Line total: ${p1}';
  static const String linesBaseUnitOnly = 'Lines';
  static const String newInvoice = 'New invoice';
  static const String newInvoiceChooseType = 'New invoice';
  static String newInvoiceOfType(Object? p1) => 'New invoice — ${p1}';
  static const String noInvoiceWithId = 'No invoice with this ID';
  static const String noInvoicesYet = 'No invoices yet — add the first with "New invoice"';
  static const String noLines = 'No lines';
  static const String noParty = 'No party';
  static const String noPriceYet = 'No price yet';
  static const String noSearchResults = 'No results matching the search within the current view';
  static const String noSupplier = 'No supplier';
  static const String notReceived = 'Not received';
  static const String noteLabel = 'Note';
  static const String numberLabel = 'Number';
  static const String onAccountLabel = 'On account';
  static String orderReferencePrice(Object? p1) => 'Order ${p1} reference price';
  static const String originInvoiceIdOptional = 'Origin invoice (for returns)';
  static const String originReferencePrice = 'Origin reference price';
  static String paidAndRemaining(Object? p1, Object? p2, Object? p3) => '${p1}Paid ${p2} · Remaining ${p3}';
  static const String paidLabel = 'Paid';
  static const String partialLabel = 'Partial';
  static const String partyOrBoxLabel = 'Party / Box';
  static const String paymentLabel = 'Payment';
  static const String postAction = 'Post';
  static String postDraftBody(Object? p1, Object? p2, Object? p3) => '${p1} for ${p2} ${p3}.\nPosting finalizes the invoice: stock, ledger and payables are affected and the final number is granted — there is no going back except by a return.';
  static const String postDraftTitle = 'Post the draft?';
  static const String postImmediateTitle = 'Post the document?';
  static String postImmediateBody(Object? p1) => '${p1}.\nPosting touches the ledger and stock immediately and grants the final number — there is no going back except with a reversing entry.';
  static const String postNowAction = 'Post now';
  static String invoiceReturnOriginalNumberHint(Object? p1) => 'The original invoice number is ${p1} — the field above holds its internal id (for the machine)';
  static const String immediatePostAdjustmentLabel = 'cash box adjustment (shortage or surplus)';
  static const String immediatePostTransferLabel = 'transfer between cash boxes';
  static String postFailed(Object? p1, Object? p2) => 'Could not post — ${p1}${p2}';
  static const String postNow = 'Post now';
  static String postRejected(Object? p1) => 'Post rejected: ${p1}';
  static String postRejectedWithReason(Object? p1, Object? p2) => 'Post rejected: ${p1}${p2}';
  static const String postedLabel = 'Posted';
  static String postedWithNumber(Object? p1) => 'Posted with number ${p1}';
  static const String previousYearPreset = 'Previous year';
  static const String printAction = 'Print';
  static const String purchaseInvoiceType = 'Purchase invoice — purchases';
  static const String purchasePriceLabel = 'Purchase price';
  static const String purchaseReturnType = 'Purchase return — purchases';
  static const String purchasesAllFilter = 'All purchases (purchase and its returns)';
  static const String purchasesAndReturns = 'Purchase and returns';
  static const String purchasesTypeFilter = 'Purchase-side (purchase and its returns)';
  static const String quickPrint = 'Quick print';
  static const String quickSearchNameCodeBarcode = 'Quick search by name, code or barcode';
  static const String receiptLabel = 'Receipt';
  static const String receivedLabel = 'Received';
  static const String receiverLabel = 'Receiver';
  static const String remainingLabel = 'Remaining';
  static const String responsibleSupplier = 'Responsible supplier';
  static String responsibleSupplierFailed(Object? p1) => 'Could not save the responsible supplier — ${p1}';
  static const String returnFromThisInvoice = 'Return from this invoice';
  static const String returnNoMatchingOrigin = 'No matching origin — candidates are posted invoices of the same type only (sales for sales returns, purchases for purchase returns)';
  static const String returnPicker = 'Return picker';
  static const String returnSeedFailed = 'Could not prepare the return seed — the origin must be posted with exactly the required type';
  static const String salePriceLabel = 'Sale price';
  static const String salesAllFilter = 'All sales (sales and its returns)';
  static const String salesAndReturns = 'Sales and returns';
  static const String salesInvoiceType = 'Sales invoice — sales';
  static const String salesReturnType = 'Sales return — sales';
  static const String salesTypeFilter = 'Sales-side (sales and its returns)';
  static const String saveAndPost = 'Save and post';
  static const String saveAnyway = 'Save anyway';
  static const String saveAsDraft = 'Save as draft';
  // D-303 (الموجة 6 — مفاتيح البحث أ و ب): اللسان يشمل المفتاحين
  // الجديدين — الملاحظة والمبلغ — إلى جانب الطرف والرقم القائمين.
  static const String searchPartyOrNumber = 'Search by party, number, note, or amount';
  // س318 (د8 — D-321): عدسة الأرشيفات الثانوية — السندات والذمم.
  static const String searchReceivablesHint = 'Search by party name';
  static const String searchReturnOriginHint = 'Search by number, party, or item';
  // س318 (د8 — D-321): عدسة أرشيف السندات بتبويباته الثلاثة.
  static const String searchVouchersHint =
      'Search by voucher number, party, or cashbox';
  // س400 (ب-1): عدسة الشاشتين المستقلتين بألسنتهما الصادقة.
  static const String transfersSearchHint =
      'Search by transfer number or its boxes';
  static const String adjustmentsSearchHint =
      'Search by adjustment number, its box, or reason';
  static const String selectAllResults = 'Select all results';
  static const String serviceSuffix = ' (service)';
  // D-258 (س244): two-step share flow — format first, then destination —
  // and D-257: icon first, label second.
  static const String shareAction = 'Share';
  static const String shareDestinationDownload = 'Download';
  static const String shareDestinationDownloadSubtitle = 'To the Downloads folder with no dialog';
  static const String shareDestinationSave = 'Save on device';
  static const String shareDestinationSaveSubtitle = 'Pick the location and name with the system picker';
  static const String shareDestinationStepTitle = 'Share destination';
  static String shareDownloadedDone(Object? p1) => 'Downloaded: ${p1}';
  static const String shareFormatCsvSubtitle = 'A table for analysis and accounting';
  static const String shareFormatExcelSubtitle = 'An Excel XLSX spreadsheet';
  static const String shareFormatPdfSubtitle = 'A document for printing and sharing';
  static const String shareFormatStepTitle = 'File format';
  static String shareFlowFailed(Object? p1, Object? p2) => 'Sharing failed — ${p1}${p2}';
  static const String shareScopeAllRecords = 'All records from the beginning';
  static const String shareScopeAllRecordsSubtitle = 'The widest and the default — the full history with no range or filters';
  static const String shareScopeDisplayed = 'Currently displayed';
  static const String shareScopeDisplayedSubtitle = 'Exactly what you see on screen right now';
  static const String shareScopeFiltered = 'Full result of filters and range';
  static const String shareScopeFilteredSubtitle = 'Everything matching the filters and range now in effect';
  static const String shareScopeStepTitle = 'Export scope';
  static String shareSavedDone(Object? p1) => 'Saved: ${p1}';
  static String sizeKb(Object? p1) => '${p1} KB';
  static String storedPriceOf(Object? p1) => 'Stored price of ${p1}';
  static String suggestedLastPurchase(Object? p1) => 'Suggested (last purchase): ${p1}';
  static String suggestionMostUsed(Object? p1) => 'Suggestion: ${p1} (most used)';
  static const String sumLabel = 'Sum';
  static const String supplierNeedsParty = 'Supplier';
  static const String thisMonthPreset = 'This month';
  static const String thisYearPreset = 'This year';
  static const String todayPreset = 'Today';
  static const String totalQuantities = 'Total quantities';
  static String totalWithAmount(Object? p1, Object? p2) => 'Total ${p1} ${p2}';
  static const String typeLabel = 'Type';
  static String unitBase(Object? p1) => 'Unit: ${p1} (base)';
  static const String unitLabel = 'Unit';
  static const String unitPriceLabel = 'Unit price';
  static String unitWithFactor(Object? p1, Object? p2) => 'Unit: ${p1} ×${p2}';
  static const String warehouseForGoods = 'Warehouse (for goods — services need none)';

  // ===== الإعدادات — الشاشة الكبرى الثانية =====
  static const String addressLabel = 'Address';
  static const String agentCollectionsTitle = 'Agent collections';
  static const String allowDraftOverStock = 'Allow saving a draft over stock';
  static const String appFontTitle = 'App and print font';
  static String appTitleWith(Object? p1) => 'Diqqah ${p1}';
  static String appTitleWithMinor(Object? p1, Object? p2) => 'Diqqah ${p1}.${p2}';
  static String appVersionLine(Object? p1) => 'Diqqah v.${p1}';
  static const String autoBackupAdvanced = 'Advanced options';
  static const String autoBackupDaily = 'Daily';
  static const String autoBackupDueNow = 'Due now — catch up on sign-in';
  static const String autoBackupFirstDailyHint = 'When enabled, the first daily backup is mandatorily created on sign-in';
  static const String autoBackupHourly = 'Hourly';
  static String autoBackupLastSuccess(Object? p1) => 'Last successful backup: ${p1}';
  static const String autoBackupMonthly = 'Monthly';
  static String autoBackupNextDue(Object? p1) => 'Next due: ${p1}';
  static const String autoBackupOffWarning = 'Automatic backup is off — no automatic backups until it is enabled';
  static String autoBackupQuota(Object? p1, Object? p2) => 'Quota: ${p1} of ${p2}';
  static const String autoBackupTitle = 'Automatic backup';
  static const String autoBackupWeekly = 'Weekly';
  static const String autoBackupWorksWhileRunning = 'Runs while the app is running';
  static const String autoBackupYearly = 'Yearly on year close';
  static const String backupContentTitle = 'Backup content';
  static String backupCreateFailed(Object? p1, Object? p2) => 'Could not create the backup — ${p1}${p2}';
  static const String backupCreated = 'Backup created';
  static const String backupDefaultName = 'Diqqah backup';
  static String backupExportFailed(Object? p1, Object? p2) => 'Could not export the backup — ${p1}${p2}';
  static String backupFileLocked(Object? p1) => 'One file for the whole database — locked with your password (generation ${p1}): unlocked with the password or the recovery code on any device';
  static const String backupFilePathLabel = 'Backup file path';
  static const String backupFilePlain = 'One file for the whole database — unencrypted';
  static const String backupFileProgramKey = 'One file for the whole database — encrypted with the program key (generation v2): opens inside this app only, on any device';
  static String backupFileVaulted(Object? p1) => 'One file for the whole database — encrypted with the key of this device (generation ${p1}): unlocked here silently, and with the recovery code on another device';
  static String backupIncludesImages(Object? p1, Object? p2) => 'The backup includes item images (${p1} files — item images: ${p2}) in a second file wrapped with the same key';
  static const String backupNoImages = 'Backup has no images — the images folder is empty or missing';
  static const String backupPathLabel = 'Backup path:';
  static String backupQuotaGb(Object? p1) => 'Backup folder quota: ${p1}GB';
  static const String backupRestoreTitle = 'Backup and restore';
  static const String backupsCatalogTitle = 'Backup catalog (verify/restore/export/delete)';
  static const String changeMyPassword = 'Change my password';
  static const String changePasswordTitle = 'Change password';
  static const String checkNowAction = 'Check now';
  static const String checkingNow = 'Checking…';
  static const String chooseBackupFile = 'Choose backup file';
  static const String chooseBackupPathFirst = 'Set the backup file path first';
  static const String companyDataSaved = 'Company data saved — shown at the top of prints';
  static const String companyDataTitle = 'Company data';
  static const String companyNameMandatory = 'Company name is required';
  static const String companyNameRequired = 'Company name (required)';
  static const String confirmMismatchShort = 'Confirmation does not match';
  static const String confirmPassword = 'Confirm password';
  static const String confirmPasswordField = 'Confirm new password';
  static const String continueAction = 'Continue';
  static const String continueUnencrypted = 'Continue without encryption';
  static const String copyAction = 'Copy';
  static const String copyImagesAction = 'Copy images';
  static const String counterDigitsLabel = 'Counter digits after the year (3–8)';
  static String counterDigitsRange(Object? p1, Object? p2) => 'Digits must be between ${p1} and ${p2}';
  static const String counterDigitsSaved = 'Counter digits saved — applies to new numbers';
  static const String createBackupAction = 'Create a backup';
  static const String currenciesTitle = 'Currencies and exchange rates';
  static const String currentPasswordField = 'Current password';
  static const String currentPasswordRequired = 'Current password is required — no session without verification';
  static const String currentUser = 'Current user';
  static const String custodyCapCleared = 'Saved — no custody cap (current behavior, no limit)';
  static const String custodyCapInvalid = 'Invalid value — enter a whole number in minor units of the base currency, or leave it empty to clear the cap';
  static const String custodyCapLabel = 'Custody cap in SYP (empty: no cap)';
  static String custodyCapSaved(Object? p1) => 'Cap saved: ${p1} — exceeding it blocks new collections until the pending is handed over';
  static const String dataImportTitle = 'Data import';
  // ── س2 (موجة م8-1): on-demand data integrity check ──
  static const String dataIntegrityTitle = 'Data integrity check';
  static const String dataIntegrityCheckNow = 'Check now';
  static const String dataIntegrityCheckClean = 'Your data is sound — no standing violations.';
  static String dataIntegrityCheckCounts(Object? p1, Object? p2) => 'Duplicates after normalization: ${p1} — unclean data: ${p2}';
  static String dataIntegrityCheckMore(Object? p1) => 'and ${p1} more violation(s).';
  static const String dataIntegrityFixAction = 'Fix unclean data';
  static String dataIntegrityFixConfirm(Object? p1) => '${p1} field(s) will be cleaned of invisible marks and edge spaces — duplicates after normalization are untouched (your call, card by card). Proceed?';
  static const String dataIntegrityFixProceed = 'Proceed with the fix';
  static String dataIntegrityFixDone(Object? p1) => '${p1} field(s) cleaned — this is a fresh check after the fix.';
  static String dataIntegrityCheckFailed(Object? p1, Object? p2) => 'Data integrity check failed — ${p1}${p2}';
  static const String dataSecurityTitle = 'Data and security';
  static const String diagnosticsTitle = 'Diagnostics and error reference';
  static const String displayOptionsTitle = 'Display options';
  static const String displaySectionTitle = 'Display and appearance';
  static const String draftsHoldStock = 'Sales drafts reserve stock';
  static const String eightCharsHint = '8 characters or more';
  static const String exportBackupAction = 'Export backup';
  static const String fifteenMinutes = '15 minutes';
  static String filePickerFailed(Object? p1, Object? p2) => 'Could not open the file picker — ${p1}${p2}';
  static String filesCountSuffix(Object? p1) => ' (${p1} files)';
  static const String finalConfirmTitle = 'Final confirmation';
  static const String finalRestore = 'Final restore';
  static const String fullBackupTitle = 'Full backup';
  static const String fullRestoreAction = 'Full restore';
  static const String generateRecoveryCode = 'Generate recovery code';
  static const String hijriBesideGregorian = 'Hijri date beside Gregorian';
  static const String identitySectionTitle = 'Identity and permissions';
  static const String idleLockTitle = 'Idle and device lock';
  static const String imagesBackupCreated = 'Images backup created';
  static String imagesBackupFailed(Object? p1, Object? p2) => 'Could not create the images backup — ${p1}${p2}';
  static const String imagesFileLabel = 'Images file:';
  static String imagesFileStandalone(Object? p1, Object? p2) => 'Standalone images file (${p1} files — item images: ${p2})';
  static String imagesRestoreFailed(Object? p1, Object? p2) => 'Could not restore the images — ${p1}${p2}';
  static String imagesRestored(Object? p1) => 'Item images restored (${p1} files) — data untouched';
  static const String includeItemImages = 'Include item images';
  static String integrityCheckFailed(Object? p1, Object? p2) => 'Could not run the check — ${p1}${p2}';
  static const String integrityChecksTitle = 'Integrity checks';
  static const String itemImagesInPrints = 'Item images in prints';
  static String itemImagesSummary(Object? p1, Object? p2) => 'Item images: ${p1}${p2} — in a second adjacent file with the same key';
  static String kilobytesCount(Object? p1) => '${p1} KB';
  static const String lockAfterIdle = 'Lock the session after idle';
  static const String lockBackupExplainer = 'New backups are written with the locked generation v7: unlocked with the password or the recovery code on any device — so choose a password only you know, and record the code off the device. Your old backups stay as they are.';
  static const String lockBackupWithPassword = 'Lock backups with a password';
  static const String lockSwitchUser = 'Lock and switch user';
  static String megabytesCount(Object? p1) => '${p1} MB';
  /// s487 (BG-4): third step of backup file sizes.
  static String gigabytesCount(Object? p1) => '${p1} GB';
  static String minutesCount(Object? p1) => '${p1} minutes';
  static const String monthNamesInternational = 'International';
  static const String monthNamesLabel = 'Month names';
  static const String monthNamesShami = 'Levantine';
  static const String moreActionsLabel = 'More actions';
  static const String newPasswordField = 'New password';
  static const String newPasswordRequired = 'New password is required — no blanks';
  static const String noImagesYet = 'No images yet';
  static const String noSessionUser = 'No session user to change a password for';
  static const String notCreatedYet = 'Not created yet';
  static String numberingPreview(Object? p1) => 'Preview: "Sales invoice ${p1}"';
  static const String numberingTitle = 'Document numbering';
  static const String okAction = 'OK';
  static const String oneMinute = 'One minute';
  static const String openImportScreen = 'Open the import screen';
  static const String operationsTitle = 'Operations';
  static const String passwordChanged = 'Password changed';
  static const String passwordConfirmMismatch = 'Confirmation does not match the new password';
  static const String passwordOrCodeHint = 'Password or recovery code — for old and locked backups and backups of another device (backups of this device open automatically)';
  static const String passwordWithHint = 'Password (8 characters or more)';
  static const String phoneLabel = 'Phone';
  static String previewOf(Object? p1) => 'Preview: ${p1}';
  static const String programKeyDefault = 'Default — only the app itself opens the backup, on any device';
  static const String programKeyEncryption = 'Encrypt the backup with the program key';
  static const String recordedIt = 'I recorded it';
  static const String recoveryCodeBody = 'Unlocks locked backups when the password is forgotten or on a second device. Write it on paper now — its remainder is in the vault, viewable from this card anytime.';
  static const String recoveryCodeCopied = 'Code copied to the clipboard';
  static const String recoveryCodeLabel = 'Recovery code';
  static const String recoveryPasswordBody = 'Type your login password to confirm viewing the recovery code';
  static const String recoveryPasswordTitle = 'Password confirmation';
  static const String recoveryPasswordWrong = 'Wrong password — the code is not shown';
  static const String recoveryCodeShort = 'Unlocks locked backups when the password is forgotten or on a second device.';
  static const String recoveryCodeTitle = 'Recovery code — record it off the device';
  static const String removeLockAction = 'Remove lock';
  static const String removeLockExplainer = 'New backups are written with the key of this device (vault generation v4): unlocked here silently, and with the recovery code on another device. Existing locked backups keep their password and recovery code, unaffected.';
  static const String removeLockTitle = 'Remove the backup lock?';
  static const String replaceAllConfirm = 'Sure to replace the whole database?';
  static const String restoreBackupBody = 'The current database will be fully replaced by the chosen backup — completely or not at all. A rollback backup is taken before the restore; it is the only way back.';
  static const String restoreBackupTitle = 'Restore a backup?';
  static const String restoreDone = 'Restore complete';
  static const String restoreEllipsis = 'Restore…';
  static String restoreFailed(Object? p1, Object? p2) => 'Could not restore — ${p1}${p2}';
  static const String restoreImagesAction = 'Restore images';
  static const String restoreImagesBody = 'The current images folder will be fully replaced by the file contents — with no data touched whatsoever. Canceling now has changed nothing.';
  static const String restoreImagesShort = 'Restore images';
  static const String restoreImagesTitle = 'Restore images from a standalone file?';
  static const String restoreImagesWillEmpty = 'The current images folder will be replaced with emptiness — old images are saved in the pre-restore backup (the way back).';
  static String restoreIncludesImages(Object? p1) => 'The backup includes item images (${p1} files)';
  static const String restoreNoImages = 'The backup has no images';
  static const String restoreRollbackAt = 'The database was fully replaced. The pre-restore backup (the way back) is at:';
  static const String restoreRollbackImagesAt = 'And its accompanying images snapshot:';
  static const String revertAction = 'Revert';
  static const String safeCancel = 'Safe cancel';
  static const String salesDraftsTitle = 'Sales drafts';
  static const String salesPoliciesTitle = 'Sales policies';
  static const String saveAction = 'Save';
  static const String saveCounterDigits = 'Save counter digits';
  static const String saveCustodyCap = 'Save custody cap';
  static String saveFailed(Object? p1) => 'Could not save — ${p1}';
  static const String saveNewPassword = 'Save new password';
  static const String scheduledBackupTitle = 'Scheduled backup (hourly/daily/weekly/monthly)';
  static const String securitySessionTitle = 'Security and session';
  static const String settingsTitle = 'Settings';
  static const String showCodeAction = 'Show the code';
  static const String showRecoveryCode = 'Show the recovery code';
  static const String standaloneImagesBackup = 'Standalone images backup';
  static const String storageManagerTitle = 'Storage manager (view and smart cleanup)';
  static const String taxNumberOptional = 'Tax number (optional)';
  static const String themeTitle = 'Theme';
  static const String trialModeDeferred = 'Trial is not a principle of this session (test mode) — manual backup above works fully.';
  static const String unencryptedBackup = 'Unencrypted backup';
  static const String unencryptedWarning = 'Anyone holding the file reads the whole database without a password. Removing encryption is a conscious decision — continue without encryption?';
  static const String v2PlainSummary = 'Backups without a password (generation v2 with the program key) — locking is optional';
  static const String v3LockedSummary = 'Backups locked with a password (generation v7) — unlocked with the password or the recovery code';
  static const String v4VaultSummary = 'Backups with the key of this device (vault generation v4) — unlocked here silently and with the recovery code on another device — password locking is optional on top';
  static String vaultLockFailed(Object? p1, Object? p2) => 'Failed to save the lock in the vault — not assigned — ${p1}${p2}';
  static const String vaultRecoveryCode = 'Vault recovery code';
  static const String vaultRecoveryCodeBody = 'Unlocks generation-four and -five backups on a device other than this one — and locked ones (v7 and earlier) with the password or this code: install the app then enter the code in the password field when restoring.\nWrite it on paper, off the device — backups of this device unlock silently with no code.';
  static const String vaultRecoverySummary = 'Vault recovery code — asked once on first run, viewable again from here (unlocks v4 backups on another device)';

  static const String weekStartLabel = 'First day of week';
  static const String weekStartMonday = 'Monday';
  static const String weekStartSaturday = 'Saturday';
  static const String weekStartSunday = 'Sunday';
  // ===== التقارير — الشاشة الكبرى الثالثة =====
  static const String accountLabel = 'Account';
  static const String activeLabel = 'Active';
  static const String agingDesc = 'Each party with its open amount spread over aging buckets past due';
  static String agingOf(Object? p1) => 'Receivables aging — ${p1}';
  static const String agingPdf = 'Receivables aging.pdf';
  static const String agingPeriods = 'Aging buckets';
  static const String agingTitle = 'Receivables aging';
  static const String assetsLabel = 'Assets';
  static String assetsLiabilitiesEquity(Object? p1, Object? p2, Object? p3) => 'Assets ${p1} · Liabilities ${p2} · Equity ${p3}';
  static const String averageLabel = 'Average';
  static String balanceInStock(Object? p1) => '${p1} balance in stock';
  static const String balanceLabel = 'Balance';
  static const String balanceSheetDesc = 'Assets, liabilities and equity as of a date — with the equation banner';
  static const String balanceSheetTitle = 'Balance sheet';
  static const String baseSuffix = ' (base)';
  static const String bookLabel = 'Book';
  static const String bookVarianceAlert = 'Book variance! Review now!';
  static const String booksMatchingTitle = 'Books and matching';
  static const String bothTotalsBalanced = 'Both totals balanced ✓';
  static const String boxLabel = 'Box';
  static const String boxesAndReceivablesTitle = 'Boxes and receivables';
  static const String boxesBalanceBase = 'Boxes balance (base)';
  static const String boxesReportDesc = 'Each box balance with its own box equation — the disabled shown with its mark, not hidden';
  static const String boxesReportTitle = 'Boxes report';
  static const String boxesTitle = 'Cash boxes and banks';
  static const String byLedgerEntries = 'By entries';
  static const String byMovements = 'By movements';
  static const String byTypeLabel = 'By type';
  static const String creditLabel = 'Credit';
  static const String currencyCentersDesc = 'Each currency with its boxes and open invoices, its base equivalent and last recorded rate';
  static const String currencyCentersTitle = 'Currency centers';
  static const String currencyLabel = 'Currency';
  static const String currentPeriodResult = 'Current period result';
  static const String dailyReportsTitle = 'Reports';
  static String debitCreditOf(Object? p1, Object? p2) => 'Debit ${p1} · Credit ${p2}';
  static const String debitLabel = 'Debit';
  static const String detailLabel = 'Detail';
  static const String directionLabel = 'Direction';
  static String dueDateWith(Object? p1, Object? p2) => 'Due: ${p1} · ${p2}';
  static const String dueToday = 'Due today';
  static const String enterRangeThenView = 'Enter the range then tap "View"';
  static String emergencyRestoreConfirmBody(Object? p1) => 'The broken database file will be fully replaced with snapshot ${p1}.\nThere is no automatic rollback after an emergency restore — the broken file is kept aside, and the app will require a manager login from the restored snapshot.';
  static const String emergencyRestoreDoneBody = 'The database file was replaced with the restored snapshot. Press Retry to start the app on it — then log in with a manager from that snapshot.';
  static const String emergencyRestoreDoneTitle = 'Emergency restore complete';
  static const String emergencyRestoreTitle = 'Emergency restore';
  static String entriesVsStock(Object? p1, Object? p2) => 'Entries: ${p1} · Stock: ${p2}';
  static const String entryLabel = 'Entry';
  static const String equationBalanced = 'Equation balanced ✓ — assets equal liabilities plus equity';
  static const String equationNotBalanced = 'Equation out of balance — review now!';
  static const String equityLabel = 'Equity';
  static const String financialStatementsTitle = 'Financial statements';
  static const String fromDateArabicHint = 'From date (year-month-day)';
  static const String fromResultAccountsToDate = 'From result accounts up to date';
  static const String generalEntry = 'General entry';
  static const String inactiveLabel = 'Disabled';
  static const String incomeStatementDesc = 'Revenues, expenses and net result over a date range — from account types';
  static const String incomeStatementTitle = 'Income statement';
  static String invoiceNumber(Object? p1) => 'Invoice ${p1}';
  static const String invoicesGroupTotal = 'Invoices group total';
  static const String itemSalesMovementDesc = 'Sales and sales returns over a date range — the net is derived, not stored';
  static const String itemSalesMovementTitle = 'Sales and item movement';
  static const String itemSingular = 'Item';
  static const String itsDate = 'Its date';
  // س400 (ب-1): مفاتيح شاشة قيد اليومية الجديدة.
  static const String journalEntryTitle = 'Journal entry';
  static const String journalLinesLabel = 'Entry lines';
  static const String journalAddLine = 'Add line';
  static const String journalRemoveLine = 'Remove line';
  static const String journalPickAccountHint = 'Pick the line account';
  static const String journalPostedDone = 'The entry was posted successfully';
  static const String journalBookDesc = 'Every entry with its lines in chronological order — both totals balanced';
  static const String journalBookTitle = 'Journal book';
  static const String journalPdf = 'Journal book.pdf';
  static const String lastRateRecorded = 'Last recorded rate';
  static const String liabilitiesLabel = 'Liabilities';
  static String lossOf(Object? p1) => 'Loss ${p1}';
  static const String managementTitle = 'Management';
  static const String matchCorrect = 'Match correct ✓ — entries balance equals stock value';
  static const String matchedCheck = 'Matched ✓';
  static const String matchedLabel = 'Matched';
  static const String netLabel = 'Net';
  static String netOf(Object? p1, Object? p2) => 'Net ${p1} × ${p2}';
  static const String netResult = 'Net result';
  static const String noBoxesYet = 'No boxes yet';
  static const String noEntriesInRange = 'No posted entries in this range';
  static const String noMovementInRange = 'No movement in this range';
  static const String noOpenReceivables = 'No open receivables — all invoices settled';
  static const String noReceivables = 'No receivables — all accounts settled';
  static const String noReceivablesOfType = 'No receivables of this type';
  static const String noStockMovesYet = 'No stock movements yet';
  static const String noStockYet = 'No stock yet';
  static const String notBalanced = 'Out of balance — review now!';
  static const String notDue = 'Not due';
  static const String openInvoices = 'Open invoices';
  static String overdueDays(Object? p1) => '${p1} days overdue';
  static String partyOf(Object? p1) => 'Party: ${p1}';
  // ن-37 (س324): مراكز العملات بثلاثة أرقام صادقة — نقد ومدين ودائن
  // لا رقماً واحداً يجمع المستحق لك مع المستحق عليك بالنقد.
  static const String payableDueBase = 'Due by you (in base)';
  static const String payableDueCurrency = 'Due by you (invoice currency)';
  static const String payableFromPurchases = 'Payable — purchase invoices';
  static const String payableLabel = 'Payable';
  static const String payableTypeSide = 'Payable — we owe them';
  static const String payablesSide = 'Payables (we owe them)';
  static const String periodsClosingDesc = 'Closing a period and all in it fixes it forever — reopening is an exception requiring a mandatory reason';
  static const String periodsClosingTitle = 'Periods and closing';
  static String profitOf(Object? p1) => 'Profit ${p1}';
  static String purchasesOf(Object? p1) => 'Purchases ${p1}';
  static const String purchasesReportDesc = 'Standalone — purchases and purchase returns over a date range';
  static const String purchasesReportTitle = 'Purchases report';
  static String purchasesReturnsDetail(Object? p1, Object? p2, Object? p3, Object? p4) => 'Purchases ${p1} × ${p2} · Returns ${p3} × ${p4}';
  static const String receivableFromSales = 'Receivable — sales invoices';
  static const String receivableLabel = 'Receivable';
  static const String receivableTypeSide = 'Receivable — they owe us';
  static const String receivablesPayablesDesc = 'Net of each party — they owe us / we owe them';
  static const String receivableDueBase = 'Due to you (in base)';
  static const String receivableDueCurrency = 'Due to you (invoice currency)';
  static const String receivablesPayablesTitle = 'Receivables and payables';
  static const String receivablesSide = 'Receivables (they owe us)';
  static String salesOf(Object? p1) => 'Sales ${p1}';
  static String salesReturnsDetail(Object? p1, Object? p2, Object? p3, Object? p4) => 'Sales ${p1} × ${p2} · Returns ${p3} × ${p4}';
  static const String semicolonSpace = '; ';
  static const String sideLabel = 'Side';
  static const String stockAndMovementTitle = 'Stock and movement';
  static const String stockLabel = 'Stock';
  static const String stockLedgerMatchDesc = 'Stock balance per entries versus its value per movements — per item and in total';
  static const String stockLedgerMatchTitle = 'Stock ledger match';
  static const String stockReportDesc = 'Quantity and book value per item — average is display only';
  static const String stockReportTitle = 'Stock report';
  static const String theyOweUs = 'They owe us';
  static const String theyOweUsOpen = 'They owe us — open invoices';
  static const String toDateArabicHint = 'To date (year-month-day)';
  static const String toDateWithFormat = 'To date (YYYY-MM-DD)';
  static const String totalAssets = 'Total assets';
  static const String totalByEntries = 'Total by entries';
  static const String totalByMovements = 'Total by movements';
  static const String totalCredit = 'Total credit';
  static const String totalDebit = 'Total debit';
  static const String totalEquity = 'Total equity';
  static const String totalExpenses = 'Total expenses';
  static const String totalLiabilities = 'Total liabilities';
  static String totalOf(Object? p1) => 'Total ${p1}';
  static const String totalRevenues = 'Total revenues';
  static String totalsDebitCredit(Object? p1, Object? p2) => 'Total debit ${p1} — total credit ${p2}';
  static const String trialBalanceDesc = 'Account balances from posted entries at request time — both totals balanced';
  static const String trialBalanceTitle = 'Trial balance';
  static const String trialBalanced = 'Trial balanced ✓';
  static const String trialBalancedFull = 'Trial balanced ✓ — both side totals are equal';
  // R-3 (م10): صف الحسابات المجهولة بالميزان — لا تخطياً صامتاً.
  static String trialBalanceUnknownAccounts(Object? p1) =>
      'Unknown accounts (${p1})';
  static const String trialBalanceUnknownNoStatement =
      'Unknown accounts have no statement — fix them in the chart of accounts';
  static const String trialNotBalanced = 'Trial out of balance — review now!';
  static const String unspecifiedLabel = 'Unspecified';
  static const String valueLabel = 'Value';
  static const String varianceLabel = 'Variance';
  static String varianceOf(Object? p1) => 'Variance ${p1}';
  static String warehouseAndAverage(Object? p1, Object? p2) => 'Warehouse: ${p1} · Average: ${p2}';
  static const String warehouseLabel = 'Warehouse';
  static const String weOweThem = 'We owe them';
  static const String weOweThemOpen = 'We owe them — open invoices';
  static String withEntryAndDesc(Object? p1, Object? p2, Object? p3) => '${p1} · Entry ${p2} · ${p3}';
  static const String zeroLabel = 'Zero';

  // ===== شاشة البدء والرئيسية (س233) =====
  static const String homeBackupActive = 'Automatic backup: running';
  static const String homeBackupFailed = 'Last automatic backup failed';
  static const String homeBackupPaused = 'Automatic backup: paused';
  static const String homeSyncActive = 'Sync: enabled';
  static const String splashAppName = 'Diqqah';
  static const String splashStageAppDir = 'Preparing the app folder';
  static const String splashStageLegacyAdopt = 'Adopting the previous-generation database';
  static const String splashStageLogRootVault =
      'Loading the log root and opening the vault';
  static const String splashStageOpenDatabase =
      'Opening the database and upgrading the schema — the first open '
      'after an update takes longer once (schema and index tuning)';
  static const String splashStageSetupCheck = 'Setup check';
  static const String splashStageUpgradeSnapshot =
      'Safety snapshot before the schema upgrade';
  // ===== سطور الفاتورة (س237) =====
  static const String addNewItemCard = 'Add an item card';
  static const String changeItemTooltip = 'Change the item';
  static const String freeLineBadge = 'Free line — no item, no stock movement';
  static const String freeLineDescriptionLabel = 'Free-line description';
  static const String freeLineSettingTitle = 'Free lines in invoices';
  static const String insertFreeLine = 'Insert a free line';
  static const String invoiceLinesCardTitle = 'Invoice lines';
  static const String itemNotFoundTitle = 'Item not found';
  static const String itemSearchHelper = 'Type then Enter to pin the top match — or pick from the suggestions';
  static const String itemSearchLabel = 'Item — type the name or code';
  static const String itemSkuRequired = 'Item code';
  static const String lineNoteLabel = 'Line note';
  static const String lineNotesSettingTitle = 'Line notes in invoices';
  static const String quickItemPriceLabel = 'Sale price (in minor units)';
  static const String salePriceInvalid = 'Sale price must be positive';
  static const String skuRequiredError = 'Item code is required';

  // ===== البنوك (س236 — د10) =====
  static const String bankAccountNumberLabel = 'Account number (optional)';
  static const String bankKindLabel = 'Bank current';
  static const String bankNameFieldLabel = 'Bank name';
  static const String bankWord = 'Bank';
  static const String boxKindLabel = 'Type — cash or bank current (bank account)';
  static const String bankReconTitle = 'Bank reconciliation';
  static const String bookBalanceLabel = 'Book balance';
  static const String emptyReconList = 'No bank reconciliations yet for this box';
  static const String postReconButton = 'Save and post the reconciliation';
  static const String reconCount = 'Bank reconciliation count';
  static const String reconHistoryTitle = 'Past reconciliations';
  static const String reconLog = 'Bank reconciliations log';
  static const String reconNoDifference = 'No difference — the two balances match';
  static const String reconReasonLabel = 'Difference reason (required)';
  static const String statementBalanceLabel = 'Bank statement balance';
  static const String reconPendingTitle = 'Pending items explaining the timing gap';
  static const String reconPendingKindLabel = 'Type';
  static const String reconPendingDeposit = 'Deposit in transit';
  static const String reconPendingOutstanding = 'Outstanding check/withdrawal';
  static const String reconPendingLabelHint = 'Item description';
  static const String reconPendingAmountLabel = 'Item amount';
  static const String reconPendingAdd = 'Add a pending item';
  static const String reconPendingRemove = 'Remove the item';
  static String reconPendingCount(Object? n) => 'Pending items: ${n}';
  static const String reconPendingExplained = 'Difference after pending items — what gets posted to 57';
  static const String reconForeignNoRate =
      'Box in a foreign currency with no recorded exchange rate — record its rate from the currencies screen first so its balances compare on their own scale';

  // ===== بوابة الجهاز (س238 — استخراج شاشة الدخول إلى الصفر) =====
  static const String gateTitle = 'Device gate';
  static const String gateLoginRequired = 'Login name is required';
  static const String gatePasswordRequired =
      'Password is required — no session without verification';
  static const String gateLockedTemporarily =
      'Sign-in is temporarily locked after failed attempts';
  static const String gateWrongCredentials = 'Incorrect sign-in credentials';
  static const String gateBiometricPending =
      'Complete verification to open the pending session';
  static const String gateBiometricFailed =
      'Biometric verification not completed — enter the password';
  static const String gateMustChangeTitle = 'Change your password to continue the session';
  static const String gateMustChangeBody =
      'Your password verifies the gate — just type the new one.';
  static const String gateLockedSessionLine =
      'The session is locked';
  static const String gateNoActiveUsers = 'No active users on this device';
  static const String gateLoginNameLabel = 'Login name';
  static const String gatePasswordLabel = 'Password';
  static const String gateBiometricButton = 'Unlock with fingerprint';
  static const String gateBiometricHint =
      'Fingerprint is for the pending session owner only — others use their own credentials';
  static const String gateUnlockAction = 'Sign in';

  // ===== اللغة والاتجاه (س238 — المرحلة د-1 D-241) =====
  // اسما اللغتين بلغتيهما حرفاً في الفهرسَين معاً (اسم اللغة لا يترجم).
  static const String languageArabicName = 'العربية';
  static const String languageEnglishName = 'English';
  static const String languageSectionTitle = 'Language';
    static const String languageDirectionTitle = 'Language and direction';
  // ===== س239 (د-2 — D-242/1): مسح شاشات المرحلة — الطلبات فما بعدها =====
  static String assemblyAvailableLine(Object? p1, Object? p2) => 'Available: ${p1} — estimated value: ${p2}';
  static const String assemblyCompositeItem = 'The composite item (recipe owner)';
  static String assemblyEntryValue(Object? p1) => 'Entry value (sum of drawn components): ${p1} — with no journal entry';
  static String assemblyLevelEq(Object? p1, Object? p2) => '${p1} (at level) = ${p2}';
  static String assemblyLevelEqSuffix(Object? p1, Object? p2) => ' × ${p1} (at level) = ${p2}';
  static const String assemblyNoMovement = 'No movement and no build value';
  static String assemblyOutputLine(Object? p1, Object? p2) => 'Output: ${p1} × ${p2}';
  static const String assemblyOutputUnit = 'Output unit';
  static const String assemblyPostAction = 'Post assembly';
  static String assemblyPostedDone(Object? p1) => 'Assembly document ${p1} posted — components decreased and the output entered at its components\' value with total stock value stable';
  static const String assemblyPreviewTitle = 'Assembly preview — what you see is what will run';
  static const String assemblyRecentList = 'Recent assemblies';
  static String assemblyRowSummary(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} — ${p2} — ${p3} component(s) — value ${p4}';
  static String assemblyServiceComponent(Object? p1) => '${p1} — a service with no draw (its value from sale not building — F-212)';
  static const String assemblyTitle = 'Assembly document';
  static const String assemblyUnitsProduced = 'Units produced count';
  static String backupCenterSnapshotFailedOf(Object? p1, Object? p2) => 'Snapshot ${p1} failed: ${p2}';

  /// s487 (BC-1): fallback log message — backup lock from the device vault (DQ-1136).
  static String backupCenterLockFallback(Object? p1) =>
      'Could not read the backup lock from the device vault — scheduled backups fall back to the program key: ${p1}';
  /// s487 (BC-1): same — vault backup keys (DQ-1137).
  static String backupCenterVaultFallback(Object? p1) =>
      'Could not read the backup vault keys from the device vault — scheduled backups fall back to the program key: ${p1}';
  static const String backupsDeleteAction = 'Delete';
  static const String backupsDeleteConfirmBody = 'Deletion is final and irreversible — no snapshot afterwards and no restoring it.\nConfirm the final deletion?';
  static String backupsDeleteFile(Object? p1) => 'The file ${p1} will be deleted for good.';
  static const String backupsDeleteManagerAction = 'Delete (manager)';
  static const String backupsDeleteManagerOnly = 'Snapshot deletion is manager-only (domain guard)';
  static const String backupsDeleteNow = 'Yes, delete now';
  static const String backupsDeleteTitle = 'Delete a backup snapshot';
  static String backupsDeviceSuffix(Object? p1) => ' • device ${p1}';
  static const String backupsDiqqahSnapshot = 'Diqqah backup snapshot';
  static const String backupsEventSnapshotsNote = 'Standing event snapshots (displayed, not managed)';
  static const String backupsExportAction = 'Export off the device';
  static String backupsExportFailed(Object? p1, Object? p2) => 'Failed to write out the snapshot — ${p1}${p2}';
  static const String backupsExportManagerOnly = 'Exporting a backup is reserved to the manager (domain guard)';
  static const String backupsFinalConfirm = 'Final confirmation';
  static const String backupsFloorNote = 'Last of its kind — protected (system floor)';
  static const String backupsFloorProtected = 'The last of its kind is protected by the system floor — not deleted from inside the app';
  static const String backupsFloorSuffix = ' • last of its kind — protected (system floor)';
  static const String backupsFullVerify = 'Full verify';
  static const String backupsLockManagerOnly = 'Removing the backup lock is reserved to the manager (domain guard)';
  static const String backupsNeverDeletedNote = 'Never deleted from inside the app — D-4';
  static const String backupsNoMoreUndo = 'No more undo now — a deliberate correction or restore';
  static const String backupsPinnedSuffix = ' — pinned (undo window open)';
  static const String backupsQuickVerify = 'Quick verify';
  static const String backupsRecoveryManagerOnly = 'Viewing the recovery code is reserved to the manager (domain guard)';
  static const String backupsRestoreManagerAction = 'Restore (manager)';
  static const String backupsRestoreManagerOnly = 'Restore is manager-only (domain guard)';
  static const String backupsStandingSuffix = ' — a standing snapshot restored through its own path';
  static const String backupsTitle = 'Backup snapshots catalog';
  static const String backupsUndoLastRestore = 'Undo the last restore';
  static const String backupsUndoNote = 'Available until the first write — the button restores the pre-restore snapshot through the same restore path (double confirmation and a manager gate).';
  static const String backupsUndoWindowOpen = 'The undo window is open';
  static const String backupsUnencryptedManagerOnly = 'Unencrypted backups are reserved to the manager (domain guard)';
  static const String backupsUnverifiedBadge = 'Unverified';
  static const String backupsVerifyAction = 'Verify';
  static String backupsVerifyFailed(Object? p1) => 'Verification failed: ${p1}';
  static const String backupsVerifyFailedBadge = 'Verify failed';
  /// s487 (BG-4): backup deletion failed — named message, no raw exception.
  static String backupsDeleteFailed(Object? p1) => 'Could not delete the backup (${p1})';
  static const String backupsVerifyFull = 'Full';
  static String backupsVerifyOk(Object? p1) => 'Verification passed (${p1})';
  static const String backupsVerifyQuick = 'Quick';
  static const String backupsWithAttachmentsSuffix = ' • with attachments';
  static const String backupsYearlyDeleteWarning = 'This is a permanent yearly snapshot — deleting it is by your direct decision alone.\nExport it off the device before deletion if you have not.';
  static const String boxesCreateAction = 'Create the cashbox';
  static const String boxesCurrencyNote = 'The currency — and the cashbox voucher works in its currency only';
  static const String boxesDisableAction = 'Disable the cashbox';
  static String boxesDisableBody(Object? p1, Object? p2) => 'Cashbox "${p1}" will be disabled with its account ${p2} — and disabling is safe only with no balances';
  static const String boxesDisableTitle = 'Disable the cashbox?';
  static String boxesDisabledDone(Object? p1, Object? p2) => 'Cashbox "${p1}" disabled with its account ${p2}';
  static const String boxesEmptyHint = 'No cashboxes yet — add the first one with "New cashbox"';
  static const String boxesIntroNote = 'Vouchers, transfers, and adjustments';
  static const String boxesNameField = 'Cashbox name';
  static const String boxesNameRequired = 'Cashbox name is mandatory';
  static const String boxesNewTitle = 'New cashbox';
  static String boxesRowLine(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1}account ${p2} · ${p3}${p4}';
  static const String contextCopyId = 'Copy id';
  static const String contextCopyIdDone = 'The id was copied to the clipboard';
  // ن-91 (م10): فاصل التصدير — تفضيل جهاز (بطاقة العرض والمظهر).
  static const String csvSeparatorComma = 'Comma (,)';
  static const String csvSeparatorSemicolon = 'Semicolon (؛)';
  static const String csvSeparatorTitle = 'CSV file separator';
  static const String currenciesAddAction = 'Add';
  static const String currenciesAddCurrency = 'Add currency';
  static String currenciesAddedDone(Object? p1, Object? p2) => 'Currency ${p1} added — ${p2}';
  static const String currenciesBaseNoRates = 'The base currency takes no rates and is never disabled — it is the measure of everything';
  static const String currenciesBaseSuffix = ' (base)';
  static String currenciesCodeDuplicate(Object? p1) => 'The code "${p1}" is already saved — codes are unique whatever the currency fate later (snapshots refer to them)';
  static String currenciesCodeInvalid(Object? p1) => 'The currency code is three Latin letters A-Z only (example: EUR) — and the input "${p1}" is invalid';
  static const String currenciesDateHint = 'Date (YYYY-MM-DD)';
  static String currenciesDateInvalid(Object? p1) => 'The date as a valid YYYY-MM-DD — and the input "${p1}" is invalid';
  static const String currenciesDisableBody = 'Disabling is for unused currencies only — and a currency with any reference (invoice, voucher, cashbox, party, entry, item price, quotation or order) refuses disabling with its message. And disabling is never deletion.';
  static String currenciesDisableTitle(Object? p1) => 'Disable currency ${p1}?';
  static String currenciesDisabledDone(Object? p1) => 'Currency ${p1} disabled';
  static String currenciesHasReferences(Object? p1) => 'The currency has ${p1} standing reference(s) — disabling is for the unused only';
  static const String currenciesHistoricalRates = 'Historical exchange rates';
  static const String currenciesIntro = 'The base is one with no second — the currency of documents and entries. And adding is from the ISO 4217 global catalog only: name and code are filled automatically and minor unit digits with an ISO suggestion editable before saving, and disabling is without deletion.';
  static const String currenciesInvalid = 'Invalid currency';
  static String currenciesIsoDefaultNote(Object? p1) => 'ISO default: ${p1} — editable before saving, and after it no editing';
  static String currenciesIsoRow(Object? p1, Object? p2, Object? p3) => '${p1} — code: ${p2} — ISO default: ${p3} digit(s)';
  static const String currenciesMinorDigitsField = 'Minor unit digits (0..3)';
  static const String currenciesMinorDigitsInt = 'Minor unit digits as a whole number between 0 and 8';
  static String currenciesMinorDigitsOf(Object? p1) => 'Minor unit digits: ${p1}';
  static String currenciesMinorOutOfRange(Object? p1) => 'Minor unit digits a number between 0 and 3 — and the input ${p1} is out of range';
  static const String currenciesNameRequired = 'Currency name is mandatory';
  static const String currenciesNewFromIso = 'New currency — from the ISO 4217 global catalog';
  static const String currenciesNoFutureRate = 'No future rate — a rate is recorded for today or the past only';
  static const String currenciesNoRatesYet = 'No rates recorded for this currency yet — and the voucher works with the manual document snapshot as is.';
  static const String currenciesNoResults = 'No results in the catalog — all world payment currencies are here, and the manual path (a currency outside the catalog) is closed by the owner decision and logged in deferred ideas.';
  static const String currenciesNonBaseField = 'Currency (non-base)';
  static String currenciesPerUnitOf(Object? p1) => '${p1} per 1 of the currency';
  static const String currenciesPickNonBaseFirst = 'Pick a non-base currency first — the measure of everything is not measured';
  // CU-3 (م10): سقف الخانة المطلق وحارس الخانة مع آخر سعر — بسانهما
  // المقروء (displayRateToBase) عند الواجهة.
  static String currenciesRateCeiling(Object? p1) =>
      'Rate "${p1}" is above the sensible ceiling (one million base units per currency unit) — check an extra digit';
  static String currenciesRateDigitGuard(Object? p1, Object? p2) =>
      'Rate "${p1}" differs from the last saved rate "${p2}" by tenfold or more — check an extra or missing digit';
  static const String currenciesRateLabel = 'Rate';
  static const String currenciesRatePositive = 'The rate is a positive number above zero — zero and negative have no exchange meaning';
  static String currenciesRateSaved(Object? p1, Object? p2) => 'Rate for ${p1} saved dated ${p2} — saved rates are never edited';
  static const String currenciesRatesNote = 'One day per currency per record — and a saved record is never edited or deleted. The manual document snapshot remains — the table only fills the default.';
  static const String currenciesSaveRate = 'Save rate';

  // s383 — m-0-4 (automatic money fixes): live preview and a rate
  // confirmation dialog (CR-1/CR-4), usage-aware disable dialog (CR-5),
  // and a disabled section with reactivation.
  static String currenciesRatePreview(Object? p1, Object? p2, Object? p3) =>
      'Preview: 1 ${p1} = ${p2} ${p3}';
  static const String currenciesRateConfirmTitle = 'Record exchange rate?';
  static String currenciesRateConfirmBody(
          Object? p1, Object? p2, Object? p3, Object? p4) =>
      'A rate of 1 ${p1} = ${p2} ${p3} will be recorded for ${p4}.\nA saved record is never edited or deleted — make sure before recording.';
  static String currenciesDisableUsageBody(Object? p1) =>
      'This currency is used by ${p1} reference(s) (invoice, voucher, cashbox, party, entry, item price, quotation or order) — deactivation is refused.';
  static const String currenciesDisabledSection = 'Disabled currencies';
  static const String currenciesReactivateAction = 'Reactivate';
  static String currenciesReactivateDone(Object? p1) =>
      'Currency ${p1} reactivated';
  static const String currenciesSavedBadge = 'Saved';
  static const String currenciesSearchHint = 'Search by code or name (Arabic/English)';
  static const String currenciesTab = 'Currencies';
  // ن-91 (م10): عمود العملة المستقل بتصدير التقارير (كود الأساسية).
  static const String currencyColumnLabel = 'Currency';
  static const String currencySypAbbr = 'SYP';
  static const String datePickerTitle = 'Pick a date';
  static const String deliveryAllDelivered = 'No undelivered lines — all sales delivered';
  static const String deliveryAllSuppliers = 'All suppliers';
  static String deliveryByOf(Object? p1) => 'By ${p1}';
  static const String deliveryBySupplier = 'By supplier';
  static const String deliveryCsvName = 'Delivery follow-up.csv';
  static const String deliveryDeliveredBadge = 'Delivered';
  static String deliveryFlagUpdateFailed(Object? p1, Object? p2) => 'Failed to update the delivery flag — ${p1}${p2}';
  static const String deliveryInvoiceCol = 'Invoice';
  static const String deliveryNoParty = 'No party';
  static const String deliveryNoSupplier = 'No supplier';
  static const String deliveryNoteAction = 'Delivery note';
  static const String deliveryNoteCol = 'Note';
  static const String deliveryNoteHint = 'Special specifications or the delivery promise';
  static String deliveryNoteSuffix(Object? p1) => ' · note: ${p1}';
  static String deliveryNoteTitle(Object? p1) => 'Delivery note — ${p1}';
  static const String deliveryPdfName = 'delivery-follow-up.pdf';
  static String deliveryRowSummary(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '${p1} · ${p2} · ${p3} · supplier: ${p4}${p5}';
  static String deliverySaveFailed(Object? p1, Object? p2) => 'Failed to save the note — ${p1}${p2}';

  /// س486 (DV-1): delivery confirmation.
  static const String deliveryConfirmTitle = 'Mark the line delivered?';
  static String deliveryConfirmBody(Object? p1, Object? p2) =>
      '${p1} — quantity ${p2}\nMarking it delivered removes it from delivery tracking, and the event is recorded under your name.';
  static const String deliveryConfirmAction = 'Delivered indeed';
  static const String deliverySearchHint = 'Search by item or party';
  static String deliverySummaryComplete(Object? p1) => '${p1} — delivery complete';
  static const String deliverySummaryLines = 'Lines';
  static const String deliverySummaryNothing = 'Nothing';
  static String deliverySummaryOfTotal(Object? p1, Object? p2) => '${p1} of ${p2}';
  static const String deliverySummaryQuantities = 'Quantities';
  static String deliverySummaryReceivedOf(Object? p1, Object? p2) => 'received ${p1} of ${p2}';
  static String deliverySummaryReceivedOfUnit(Object? p1, Object? p2, Object? p3) => 'received ${p1} of ${p2} ${p3}';
  static String deliverySummaryRemaining(Object? p1, Object? p2) => '${p1} — remaining: ${p2}';
  static String deliverySummaryRemainingUnit(Object? p1, Object? p2, Object? p3) => '${p1} — remaining: ${p2} ${p3}';
  static const String deliverySupplierCol = 'Responsible supplier';
  static const String deliveryTitle = 'Delivery follow-up — undelivered lines';
  static const String deliveryTitleShort = 'Delivery follow-up';
  static const String deliveryUndeliveredLinesCount = 'Undelivered lines count';
  static String deliveryUndeliveredOf(Object? p1) => 'Undelivered: ${p1}';
  static const String deliveryUndeliveredQtyTotal = 'Total undelivered quantity';
  static const String deliveryXlsxName = 'Delivery follow-up.xlsx';
  static String diagnosticsCodesNote(Object? p1) => 'Every code with a rejection message has an entry in the reference below — and ${p1} is what separates what is not in the record.';
  static const String diagnosticsCodesReference = 'DQ-xxxx codes reference';
  static String diagnosticsContextPrefix(Object? p1) => 'Context: ${p1} — ';
  static const String diagnosticsDevBuild = 'Development build (no version injection)';
  static String diagnosticsDeviceIdOf(Object? p1) => 'Device id: ${p1}';
  static String diagnosticsErrorCountOf(Object? p1) => 'Error log count: ${p1}';
  static const String diagnosticsErrorsTab = 'Latest errors';
  static const String diagnosticsLogCryptoLoading = 'Log encryption (p3): …';
  static String diagnosticsLogCryptoOffBarriers(Object? p1) => 'Log encryption (p3): off — barriers ${p1}/4';
  static const String diagnosticsLogCryptoOffSalt = 'Log encryption (p3): off — salt missing';
  static String diagnosticsLogCryptoOn(Object? p1) => 'Log encryption (p3): on — barriers 4/4 with salt standing and sealed over ${p1} event(s)';
  static String diagnosticsLogCryptoLegacyOn(Object? p1) => 'Log encryption (p3): running on the embedded legacy root — device vault missing (DQ-1125), sealed ${p1} event(s)';
  static const String diagnosticsSharePreviewTitle = 'Review the report text before sharing';
  static const String diagnosticsSharePreviewNote = 'The text below is exactly what will be sent — it carries your device ID and a raw error log that may include names, amounts, and paths from your data. Review it, then share knowingly.';
  static const String diagnosticsShareConfirmAction = 'Share the text';

  static const String diagnosticsNoErrors = 'No records — no logged error yet (an append-only log that is never deleted or emptied).';
  static const String diagnosticsNoRecordsInline = '  (no records)';
  static const String diagnosticsRecentErrorsPrefix = 'Latest errors (newest first):';
  static String diagnosticsRecordCount(Object? p1) => 'Total record count: showing the last 50 of ${p1}';
  static String diagnosticsSchemaOf(Object? p1) => 'Schema version: ${p1}';
  static const String diagnosticsShareAction = 'Share diagnostics';
  static const String diagnosticsSystemTab = 'System';
  static const String diagnosticsTab = 'Diagnostics';
  static String diagnosticsVersionOf(Object? p1) => 'Version: ${p1}';
  static const String drillAccountLabel = 'Account';
  static const String drillBalanceLabel = 'Balance';
  static String drillBalanceOf(Object? p1) => 'Balance ${p1}';
  static const String drillClosingBalance = 'Closing balance';
  static String drillClosingBalanceOf(Object? p1) => 'Closing balance ${p1}';
  static const String drillCreditLabel = 'Credit';
  static const String drillCreditLimitExceeded = 'Credit limit exceeded';
  static const String drillDebitLabel = 'Debit';
  static const String drillDocumentLabel = 'Document';
  static const String drillEditDenied = 'You do not have permission to edit';
  // س372 (polish batch point 5): the target was deleted in another
  // session between opening the sheet and tapping — opening the edit
  // fails with a message, not silence (F-016).
  static const String drillEditItemGone =
      'This item no longer exists — it may have been deleted in another session';
  static const String drillEditPartyGone =
      'This party no longer exists — it may have been deleted in another session';
  static const String drillEntryLabel = 'Entry';
  static const String drillHisInvoices = 'its invoices';
  static const String drillHisPurchases = 'its purchases — isolated to the item';
  static const String drillHisSales = 'its sales — isolated to the item';
  static const String drillHisStatement = 'its statement';
  static const String drillHisVouchers = 'its vouchers';
  static const String drillInbound = 'In';
  static String drillInvoicesOf(Object? p1) => 'Invoices of ${p1}';
  static const String drillItemCardEdit = 'Item card — open for editing';
  static const String drillItemCardViewDenied = 'You do not have permission to view the item card';
  static const String drillItemMovement = 'Item movement';
  static String drillItemMovementOf(Object? p1) => 'Item movement ${p1}';
  static String drillItemOf(Object? p1) => 'Item: ${p1}';
  static const String drillItsStockBalance = 'its stock balance';
  static const String drillNetFinalFormula = 'Final net (debit − credit)';
  static String drillNetFinalNote(Object? p1) => 'Final net ${p1} — positive: they owe us, negative: we owe them';
  static const String drillNetLabel = 'Net';
  static String drillNetOf(Object? p1) => 'Net ${p1}';
  static String drillNetOverLimit(Object? p1, Object? p2, Object? p3) => 'Net ${p1} exceeds the allowed limit ${p2} by a surplus of ${p3} — the alert is guidance, not a block';
  static const String drillNoEntriesAccount = 'No entries on this account';
  static const String drillNoEntriesParty = 'No entries on this party';
  static const String drillNoInvoicesParty = 'No invoices for this party';
  static const String drillNoMovementItem = 'No movement for this item';
  static const String drillNoVouchersParty = 'No vouchers for this party';
  static const String drillOutbound = 'Out';
  static const String drillPartyCardEdit = 'Party card — open for editing';
  static const String drillPartyCardViewDenied = 'You do not have permission to view the party card';
  static const String drillPartyHidden = 'A party you are not permitted to view';
  static String drillPartyOf(Object? p1) => 'Party: ${p1}';
  static String drillPartyStatementOf(Object? p1) => 'Statement of party ${p1}';
  static const String drillPartyStatementTitle = 'Party statement';
  static String drillRowSummary(Object? p1, Object? p2, Object? p3) => '${p1} · ${p2} · account ${p3}';
  static String drillStatementOf(Object? p1, Object? p2) => 'Statement ${p1} ${p2}';
  static const String drillStatementTitle = 'Statement';
  static String drillTileDenied(Object? p1) => 'You do not have permission to view "${p1}"';
  static const String drillTotalCredit = 'Total credit';
  static const String drillTotalDebit = 'Total debit';
  static String drillTotalsLine(Object? p1, Object? p2) => 'Total debit ${p1} — total credit ${p2}';
  static const String drillValueLabel = 'Value';
  static String drillVouchersOf(Object? p1) => 'Vouchers of ${p1}';
  static const String firstRunAppTitle = 'Diqqah — first run';
  static const String firstRunConfirmField = 'Confirm password';
  static const String firstRunRestoreAction = 'Restore a backup';
  static const String firstRunRestoreHint = 'Your data is in a backup? Restore it here instead of starting fresh';
  static const String firstRunCreateManager = 'Create the manager';
  static const String firstRunFieldsRequired = 'The three fields are mandatory — no emptiness';
  static const String firstRunFirstRun = 'First run';
  static String firstRunManagerFailed(Object? p1) => 'Failed to create the manager — check that the login name is not in use${p1}';
  static const String firstRunManagerNote = 'The first user in the database is the manager — mandatory before any other screen';
  static const String firstRunManualsNote = 'The full guide: "Quick start" among the Diqqah manuals — and error messages with their codes (DQ-xxxx) are explained in "Error reference" and the "Diagnostics and error reference" screen in Settings.';
  static const String firstRunNameField = 'Name';
  static const String firstRunPasswordField = 'Password';
  static const String firstRunStartAction = 'Start using';
  static const String firstRunStep1Body = 'From Settings ← backup and restore: create your first snapshot and get it off the device (Android sharing or a Windows folder). And periodic backup afterwards is a ritual not to skip — it is the only way back.';
  static const String firstRunStep1Title = 'Step 1 — the first backup';
  static const String firstRunStep2Body = 'The "Warehouses" card to set up your warehouses, and "Currencies" in Settings for daily exchange rates if you work in a non-base currency.';
  static const String firstRunStep2Title = 'Step 2 — warehouses and currencies';
  static const String firstRunStep3Body = 'Enter your items (goods, composite, or service) and your suppliers and customers from the "Items" and "Parties" screens, and set up packing groups if you sell by boxes and cartons — all stock documents enter through them.';
  static const String firstRunStep3Title = 'Step 3 — items and parties';
  static const String firstRunStep4Body = 'Open the month\'s period from Settings then start with a first purchase invoice that brings stock in at its cost, then the first sale — and the journal entry follows automatically.';
  static const String firstRunStep4Title = 'Step 4 — the period and first invoice';
  static const String firstRunWelcome = 'Welcome to Diqqah — four steps before the first sale';
  static const String firstRunWizardTitle = 'First-run wizard';
  static const String followupsEditDateHint = 'Edit the date from the periods screen';
  static const String followupsEmpty = 'No follow-ups now — everything is followed';
  static const String followupsIntro = 'A gathering of what needs your attention above its standing sources — it does not block work, and every follow-up is valid on its own.';
  static const String followupsTitle = 'Follow-ups';
  static const String fontSahelName = 'Sahel';
  static const String gateErrorBody = 'A startup step failed — its real message is below in full. Never delete the app: your data is kept in the database file, and retrying is always safe.';
  static String gateTechnicalError(Object? p1, Object? p2) => 'Technical error at sign-in — not wrong credentials: ${p1}${p2}';
  static const String gateErrorRestoreAction = 'Restore a backup';
  static const String gateErrorHeading = 'The app failed to start';
  static const String gateErrorRetry = 'Retry';
  static const String gateErrorShare = 'Share the error';
  static String gateErrorTitle(Object? p1) => 'Diqqah startup error\n\n${p1}\n';
  static String hijriSuffix(Object? p1, Object? p2) => '${p1} (AH ${p2})';
  static const String homeActiveFollowups = 'Active follow-ups';
  // س395 (أ-1 المعدَّلة — نقاط المالك السبع): قسم المفضلة حلّ محل
  // صندوق الوصول السريع — لاصقاته هاجرت إليه بلا فقدان والمفتاح ذاته.
  static const String homeAddedToFavorites = 'Added to favorites';
  // س400 (ب-1 — قرار الجولة الرابعة س393): البلاطات السبع قسم «المال».
  static const String homeAdjustmentsNav = 'Adjustments';
  static const String homeAdjustmentsNavDesc = 'Cash box adjustments, shortage and surplus';
  static const String homeAlertsTitle = 'Alerts';
  static String homeBackupFailedWithDetails(Object? p1) => 'Backup failed: ${p1} — review the backups catalog in settings';
  static const String homeBackupNow = 'Back up now';
  static const String homeBackupOverdue = 'No backup created in at least 30 days — your data is unprotected, back up now';
  static const String homeCashboxesNavDesc = 'The list and automatic account creation';
  static const String homeCloseAction = 'Close';
  static String homeConstantsAlert(Object? p1) => 'Alert: the opening constants check found ${p1} violation(s) — see the "constants check" card in settings';
  static String homeConstantsViolations(Object? p1) => 'The opening check found ${p1} constant violation(s) — see Settings ← constants check';
  static const String homeCurrenciesNavDesc = 'Multiple currencies and daily exchange rates';
  static const String homeDeliveryNavDesc = 'Undelivered sales lines and the responsible supplier';
  static const String homeDetailsAction = 'Details';
  // س400 (ب-1): المصاريف دفع بحساب مباشر (تصحيح المالك).
  static const String homeExpensesNav = 'Expenses';
  static const String homeExpensesNavDesc = 'Payment on a direct account (salaries, rent, and the like)';
  // س395 (أ-1 المعدَّلة): عناوين الأقسام الخمسة بالترتيب — المفضلة
  // أولاً ثم المجموعات الأربع.
  // س397 (أ-2 المعدَّلة): المفضلة بست بلاطات منسوخة — الحد ستة برسالة
  // لا صمت، والإزالة بضغطة مطولة على بلاطة المفضلة، والدبوس مع اللون
  // الثاني علامةً للمثبتة ضمن مجموعتها (تعديل س225/خ2).
  static const String homeFavoritesFull = 'Favorites hold six at most — remove one first';
  static const String homeFavoritesHint = 'Long-press any tile to add it to favorites — limit is six';
  static const String homeFavoritesPinnedBadge = 'Pinned to favorites';
  static const String homeFavoritesRemoveHint = 'Long-press removes it from favorites';
  static const String homeFavoritesTitle = 'Favorites';
  static const String homeFollowupsNavDesc = 'Transition, opening, and storage follow-ups';
  static const String homeImagesUnbacked = 'Item images changed and no recent backup includes attachments — create a backup with attachments';
  static const String homeItemsBelowMin = 'Items below minimum';
  static const String homeItemsNav = 'Items';
  static const String homeItemsNavDesc = 'The item card and base units';
  // س400 (ب-1): قيد اليومية خلف صلاحية الدفتر.
  static const String homeJournalNav = 'Journal entry';
  static const String homeJournalNavDesc = 'The manual multi-party entry on the complete engine';
  static const String homeLedgerNavDesc = 'The chart of accounts and each account\'s statement (version 1 — the base)';
  static const String homeLockSession = 'Lock session';
  static String homeMoreAlerts(Object? p1) => 'Other alerts: ${p1}';
  static String homeNavDisabledUntil(Object? p1) => 'Disabled — available in ${p1}';
  static const String homeNoRole = 'No role';
  static const String homeSessionLoadFailed =
      'Could not read session permissions — all modules stay locked until a retry succeeds';
  // س384 (الدفعة الآلية للصلاحيات 1/4 — HM-2/IP-5): حرس فتح الوحدات
  // من المسارات الجانبية وشاشة الاستيراد للمدير حصراً.
  static String moduleGateDenied(Object? p1) =>
      'The "${p1}" module is not granted to your role — it cannot be opened from here';
  static const String importManagerOnly =
      'Data import is reserved to the manager at this stage';
  static const String importDeniedBody =
      'This screen is reserved to the manager at this stage — sign in with the manager account to import data.';
  static const String homeOrdersNav = 'Orders';
  static const String homeOrdersNavDesc = 'Sales and purchase orders and conversion to invoice';
  static const String homePartiesNav = 'Parties';
  static const String homePartiesNavDesc = 'The parties card and unified search';
  static const String homePartiesOverCeiling = 'Parties over their amount ceiling';
  static const String homePartiesOverdue = 'Parties past their payment term';
  static const String homePayablesNav = 'Balances';
  static const String homePayablesNavDesc = 'Party balances and their ages and each party\'s statement';
  // س400 (ب-1): المدفوعات دفع بطرف جهة.
  static const String homePaymentsNav = 'Payments';
  static const String homePaymentsNavDesc = 'Payment vouchers to a party';
  static const String homePulseTitle = 'Business pulse';
  static const String homePurchasesNav = 'Purchases';
  static const String homePurchasesNavDesc = 'Purchase invoices and their returns with a counterparty filter';
  // س246 — وحدة عروض الأسعار (البلاطة الرابعة D-267).
  static const String homeQuotationsNav = 'Quotations';
  static const String homeQuotationsNavDesc = 'Sales and purchase quotations and conversion to orders';
  // س400 (ب-1): المقبوضات كل القبض.
  static const String homeReceiptsNav = 'Receipts';
  static const String homeReceiptsNavDesc = 'All receipt vouchers, partied and direct';
  static const String homeRemovedFromFavorites = 'Removed from favorites';
  static const String homeSectionAdmin = 'Administration and system';
  static const String homeSectionFinance = 'Finance and accounting';
  static const String homeSectionInventory = 'Inventory and warehouses';
  static const String homeSectionRelations = 'Relations and follow-ups';
  static const String homeReportsNav = 'Reports';
  static const String homeReportsNavDesc = 'The six reports and periods and closing';
  static const String homeRolesNavDesc = 'Roles and their permissions and users';
  static const String homeSalesNav = 'Sales';
  static const String homeSalesNavDesc = 'Sales invoices and their returns with a counterparty filter';
  static const String homeSessionSection = 'Session';
  static const String homeSettingsNav = 'Settings';
  static const String homeSettingsNavDesc = 'Backup, restore, and the constants check';
  static const String homeSwitchUser = 'Switch user';
  static const String homeSyncNav = 'Sync';
  static const String homeSyncNavDesc = 'The join code, device log, and cloud archiving state';
  // س400 (ب-1): التحويلات بابها المستقل.
  static const String homeTransfersNav = 'Transfers';
  static const String homeTransfersNavDesc = 'Cash transfers between cash boxes';
  static const String homeUnitsNav = 'Units';
  static const String homeUnitsNavDesc = 'Packing groups and their prices and the unit snapshot in invoices';
  static const String homeUsersNavDesc = 'Creating users and their status and disabling them';
  static const String homeViewAction = 'View';
  static const String homeVouchersNav = 'Vouchers';
  static const String homeVouchersNavDesc = 'Receipt, payment, transfer, and adjustment';
  static const String homeWarehousesNavDesc = 'Management and transfer between warehouses';
  static const String importApproveImport = 'Approve import (event snapshot, then a single transaction)';
  static const String importApproveOpening = 'Approve opening balances (event snapshot, then a single transaction, then the trial balance)';
  static const String importAsCredit = 'as credit';
  static const String importAsDebit = 'as debit';
  static String importBalanceTotals(Object? p1, Object? p2, Object? p3) => 'Total debit: ${p1}\nTotal credit: ${p2}\n${p3}';
  static const String importBalancedOk = 'The balance balances — by the engine and in this view alike.';
  static const String importBalancesTab = 'Balances';
  static const String importCashTab = 'Cash';
  static const String importCashboxesOpened = 'Cashboxes to be opened';
  static String importColumnSuffix(Object? p1) => ' column ${p1}';
  static String importCreditLine(Object? p1) => 'Credit: ${p1}';
  static String importDebitLine(Object? p1) => 'Debit: ${p1}';
  static const String importDeferredNote = '• Deferred by decision: manual column mapping, the xlsx format, and special processors.';
  static String importDepositPermitPrefix(Object? p1) => 'Deposit permit no. ${p1} — ';
  static String importDepositPermitValues(Object? p1) => 'Deposit permit with its values: ${p1}';
  static const String importDifferencesReport = 'Opening differences report';
  static String importDocCurrencyLine(Object? p1, Object? p2) => '${p1}: ${p2} (in document currency)';
  static const String importDone = 'Import completed';
  static String importDoneSummary(Object? p1, Object? p2, Object? p3) => 'new: ${p1} — updated: ${p2} — skipped: ${p3}\nAnd the import event and its event snapshot were logged under its name.';
  static String importDoneSummaryWithRejected(Object? p1, Object? p2, Object? p3, Object? p4) => 'new: ${p1} — updated: ${p2} — skipped: ${p3} — rejected: ${p4}\nAnd the import event and its event snapshot were logged under its name.\nFix the rejected file rows per the report, then re-import them alone.';
  static const String importDownloadBlank = 'Download a blank template';
  static String importDownloadDifferencesCsv(Object? p1) => 'Download differences report (${p1}) — CSV';
  static const String importDownloadErrorsCsv = 'Download errors report (CSV)';
  static String importErrorRow(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '• row ${p1}${p2}${p3} (${p4}): ${p5}';
  static String importErrorsHeading(Object? p1) => 'Errors (${p1}) — rejection is total: no approval with any error';
  static String importItemsRejectedHeading(Object? p1) => 'Rejected rows (${p1}) — a row is all-or-nothing; the remaining rows are approvable and the rejected ones can be re-imported alone after fixing (س2/م8-1).';
  static const String importErrorsReport = 'Import errors report';
  static const String importErrorsTab = 'Errors';
  static const String importEventSnapshotFailed = 'No approval without an event snapshot — creating the snapshot before import failed. Check the backups folder then try again.';
  static String importExecutionFailed(Object? p1, Object? p2) => 'Import execution failed and nothing was written — ${p1}\nRedo the preview then approve again.${p2}';
  static const String importExistingBadge = 'Existing';
  static const String importExistingPolicy = 'Existing policy';
  static String importFailed(Object? p1, Object? p2) => 'Import failed — ${p1}${p2}';
  static String importFileLine(Object? p1, Object? p2) => 'File: ${p1} — ${p2} rows';
  static const String importFullOpening = 'Full opening';
  static const String importIntro = 'Transition data import on approved templates — CSV in UTF-8 encoding, all-or-nothing, preceded by an automatic event snapshot.';
  static String importItemRow(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5, Object? p6) => '${p1} — ${p2} — ${p3} — ${p4} — purchase ${p5} — sale ${p6}';
  static String importJournalEntryPrefix(Object? p1) => 'Journal entry no. ${p1} — ';
  static const String importLargeFileNote = 'The file is large — the import may take a while, so keep the screen open until it finishes.';
  static String importMoreErrors(Object? p1) => '… and ${p1} more error(s) in the report';
  static String importMoreWarnings(Object? p1) => '… and ${p1} more warning(s)';
  static const String importNewBadge = 'New';
  static const String importNoCeiling = 'No ceiling';
  static const String importNoChartNote = '• Chart of accounts: a fixed setup entered manually from the ledger screen, not code.';
  static const String importNoHistoryNote = '• Full transaction history: this is a balances import, not historical posting — balances at the start of the period only.';
  static const String importNotImportedHeading = 'What is not imported through this path (full clarity)';
  static const String importOkAction = 'OK';
  static const String importOpeningBalanceCheck = 'Opening balance (in base)';
  static const String importOpeningDateHint = 'Opening entry date (YYYY-MM-DD)';
  static const String importOpeningDone = 'Opening balances import completed';
  static String importOpeningSummary(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5, Object? p6) => '${p1}${p2}parties: ${p3} — items: ${p4} — units: ${p5} — cashboxes: ${p6}\nAnd the import event and its event snapshot were logged under its name.';
  static String importParseFailed(Object? p1, Object? p2) => 'Failed to parse the file — ${p1}${p2}';
  static const String importPartyCustomer = 'Customer';
  static const String importPartySupplier = 'Supplier';
  static const String importPayableBalances = 'Payable balances';
  static const String importPermitCounter = 'Against the permit: 43 "Other revenues" — the default, changeable by the enabler';
  static const String importPickCsv = 'Pick a CSV file';
  static String importPickerFailed(Object? p1, Object? p2) => 'Failed to open the file picker — ${p1}${p2}';
  static const String importPolicyAddNew = 'Add new — existing is skipped and new is created (default)';
  static const String importPolicyUpdate = 'Update existing — with only the fields in the first version: name and price';
  static String importPreviewFirstRows(Object? p1) => 'Preview of the first ${p1} row(s):';
  static String importPriceSuffix(Object? p1) => ' (price ${p1})';
  static const String importProceed = 'Proceed with import';
  static String importQtySuffix(Object? p1) => ' (qty ${p1})';
  static String importReportWriteFailed(Object? p1, Object? p2) => 'Failed to write the report — ${p1}${p2}';
  static const String importReviewWarnings = 'Review warnings (do not block approval)';
  static const String importSemicolonNote = 'A semicolon separator was detected and read with — and will be logged with the import event.';
  static const String importSignConvention = 'Sign convention: a negative customer balance is a credit balance and a negative supplier balance is a debit — accepted with a review warning in the preview rather than rejection, and zero is not imported.';
  static const String importStockQuantities = 'Stock quantities';
  static const String importStockTab = 'Stock';
  static String importTemplateSaved(Object? p1) => 'Template saved: ${p1}';
  static String importTemplateTitle(Object? p1) => 'Import template ${p1} — Diqqah';
  static String importTemplateWriteFailed(Object? p1, Object? p2) => 'Failed to write the template — ${p1}${p2}';
  static const String importTitle = 'Data import';
  static const String importTrialBalance = 'Trial balance';
  static const String importTrialBalanceAfter = 'Trial balance after the opening';
  static String importTrialBalanceFailed(Object? p1, Object? p2) => 'Failed to show the trial balance — ${p1}${p2}';
  static const String importUnbalanced = 'The balance does not balance — review the ledger immediately.';
  static const String importUndoWindowCloseWarning = 'Importing is a write that closes the restore undo window — no undo button afterwards. Continue importing?';
  static const String importUnitsCreated = 'Units to be created';
  static const String importUpdateDiffsReport = 'Update differences report';
  static String importVs332(Object? p1, Object? p2) => 'Against 332: ${p1} ${p2}';
  static const String inputDecimalSeparators = '[.,]';
  static const String itemCropConfirm = 'Confirm frame';
  static const String itemCropFullImage = 'Full image';
  static const String itemCropTitle = 'Item image frame';
  static const String itemImagesNotReady = 'The images folder is not ready — reopen the app then retry';
  static const String itemMediaCameraFailed = 'Failed to open the camera — check camera permission or close an app holding it then retry';
  static const String itemMediaScanBarcode = 'Scan barcode';
  static const String itemsAddComponent = 'Add component';
  static const String itemsAddItem = 'Add item';
  static const String itemsAddUnit = 'Add unit of measure';
  static const String itemsAutoBadge = 'Automatic';
  static const String itemsAutoLevelsOn = 'Automatic is on — level values are derived from the base and replaced at save';
  static const String itemsAutoModeNote = 'The minor unit is for writing and levels are read-only, derived as base × factor';
  static const String itemsBarcodeAlreadyAdded = 'The code is already added to this item';
  static const String itemsBarcodeField = 'Barcode';
  static const String itemsBarcodeNote = 'More than one code per item is possible — uniqueness is guaranteed. A Bluetooth scanner writes into the field directly, and mobile-camera scanning has its button';
  static const String itemsBarcodeSection = 'Barcode';
  static String itemsBarcodeUsedBy(Object? p1) => 'The code is already used by item: ${p1}';
  static String itemsActionFailedOf(Object? p1) => 'The item action failed: ${p1}';
  static String itemsDeactivateConfirm(Object? p1) => 'Deactivate item "${p1}"?';
  static String itemsActivateConfirm(Object? p1) => 'Activate item "${p1}"?';
  static const String itemsDisableHasStock =
      'This item still has stock on hand — deactivating keeps its balance and reports intact';
  static const String itemsStructureFrozenHint =
      'Type, base unit, and pack group freeze once the item has documents or movements';
  static const String itemsBaseUnitField = 'Base unit *';
  static const String itemsBaseUnitRequired = 'The base unit is mandatory — pick from the list or add a unit';
  static const String itemsBulkPriceUpdate = 'Bulk price update by category';
  static const String itemsCaptureAction = 'Capture';
  static const String itemsCardTitle = 'Item card';
  static const String itemsCategoryOptional = 'Category';
  static String itemsCodeCharset(Object? p1) => 'The code ${p1} accepts letters, digits, and - _ . only — no spaces or other symbols';
  static const String itemsCodeField = 'Item code (base)';
  static const String itemsCodeRequiredMsg = 'The code is mandatory — write the item code then save';
  static String itemsCodeUsedBy(Object? p1, Object? p2) => 'The code ${p1} is used by item: ${p2}';
  static const String itemsComponentLabel = 'Component';
  static const String itemsComponentNoDuplicate = 'The same component does not repeat in a recipe — one row with its total quantity';
  static const String itemsComponentQtyPositive = 'Component quantity is positive only — and empty is not a quantity';
  static const String itemsCurrencyRequired = 'The price currency is never saved empty — pick the currency again';
  static const String itemsDeleteCode = 'Delete code';
  static const String itemsDeleteImage = 'Delete image';
  static const String itemsDisableItem = 'Disable item';
  static const String itemsDisabledBadge = 'Disabled';
  static const String itemsEmptyHint = 'No items yet — add the first one with "Add item"';
  static String itemsEqualsInBase(Object? p1) => 'equals ${p1}';
  static const String itemsFromGallery = 'From gallery';
  static const String itemsImagePipelineNote = 'Capture or pick passes the mandatory engine automatically: square frame (full image by default), then resize and light compression, plus a small derivative for invoice lines — and no option to skip it';
  static String itemsImagePrepFailed(Object? p1, Object? p2) => 'Failed to prepare the image — ${p1}${p2}';
  static const String itemsItemImage = 'Item image';
  static const String itemsItemWord = 'Item';
  static const String itemsManualModeNote = 'All price fields are editable — an independent field per level';
  static const String itemsMinLevelOptional = 'Minimum level';
  static const String itemsMinLevelUnitField = 'Minimum level unit';
  static const String itemsNameField = 'Name *';
  static String itemsNameMatchesExisting(Object? p1) => 'The name matches an existing item after writing normalization: ${p1} — choose another name';
  static const String itemsNewBaseUnit = 'New base unit of measure';
  static const String itemsNewCardTitle = 'New item card';
  static const String itemsNoCodesSavedYet = 'No codes yet — saved with the item on first save';
  static const String itemsNoCodesYet = 'No codes yet for this item';
  static const String itemsNoPackGroup = 'No packing group';
  static const String itemsNoUnitsHint = 'No units yet — add a unit of measure first';
  static const String itemsOpenItem = 'Open item';
  static const String itemsPackGroupOptional = 'Packing group (optional)';
  static const String itemsPackLevelPricePositive = 'Packing level price is a positive number if entered — empty means no price yet';
  static const String itemsPickComponentEachRow = 'Pick the component in each row — or remove the empty row';
  static const String itemsPickUnit = 'Pick the unit';
  static const String itemsPriceCurrency = 'Price currency';
  static const String itemsPricePositive = 'The price is a positive number if entered — empty means no price yet';
  static String itemsNameTooLong(Object? p1) => 'The name exceeds the limit (${p1} characters) — shorten it to save';
  static String itemsSkuTooLong(Object? p1) => 'The code exceeds the limit (${p1} characters) — shorten it to save';
  static String itemsCategoryTooLong(Object? p1) => 'The category exceeds the limit (${p1} characters) — shorten it to save';
  static String itemsPriceAboveCeiling(Object? p1) => 'The price is above the allowed ceiling (${p1} minor units) — check the extra digits';
  static const String itemsPurchaseBadge = 'Purchase';
  static const String itemsQtyPerUnit = 'Quantity per unit';
  static const String itemsRecipeNote = 'Selling the composite draws from its ready stock first and covers the shortfall by exploding its components in their quantities — and a component is goods or service only, never a composite, and a recipe service has an optional cost (empty means a sales line within the price, and a value enters the recipe\'s total cost)';
  static const String itemsRecipeSection = 'Component recipe';
  static const String itemsReenableItem = 'Re-enable item';
  static const String itemsRemoveCode = 'Remove code';
  static const String itemsRemoveComponent = 'Remove component';
  static const String itemsSaleBadge = 'Sale';
  static String itemsSalePriceSuffix(Object? p1) => ' · sale price: ${p1}';
  static const String itemsSaveAction = 'Save';
  static const String itemsScanByCamera = 'Scan by camera';
  static const String itemsSearchHint = 'Search by name, code, or category';
  static const String itemsServiceCostOptional = 'Service cost (optional)';
  static const String itemsServiceCostPositive = 'Service cost is a positive number if entered — empty means a sales line';
  static const String itemsServiceSuffix = ' (service)';
  static const String itemsSyrianPoundBase = 'Syrian pound (base)';
  static const String itemsUnitNameField = 'Unit name *';
  static String itemsUnitNameMatchesExisting(Object? p1) => 'The name matches an existing unit after writing normalization: ${p1} — choose another name';
  static const String itemsUnitNameRequired = 'Unit name is mandatory';
  static String ledgerChartSummary(Object? p1, Object? p2) => 'The chart of accounts — ${p1} account(s) of which ${p2} sheets open their statements';
  static String ledgerClosingOf(Object? p1, Object? p2) => 'Closing balance: ${p1} ${p2}';
  static const String ledgerClosingZero = 'Closing balance: zero — balanced';
  static String ledgerDebitCreditLine(Object? p1, Object? p2) => 'Debit: ${p1} — Credit: ${p2}';
  static const String ledgerDisabledSuffix = ' • disabled';
  static const String ledgerGroupSuffix = ' • group';
  static const String ledgerNoAccounts = 'No accounts — the chart is empty';
  static const String ledgerNoEntries = 'No posted entries on the account';
  static String ledgerStatementOf(Object? p1) => 'Account statement — ${p1}';
  static const String ledgerTitle = 'Chart of accounts';
  static String ledgerTotalsBlock(Object? p1, Object? p2, Object? p3) => 'Debit ${p1}\nCredit ${p2}\nRunning balance: ${p3}';
  static String listShowMoreRemaining(Object? p1) => 'Show more — ${p1} remaining';
  static const String mainAppWord = 'Diqqah';
  static const String mainCodeCopied = 'The code was copied to the clipboard';
  static const String mainCopyAction = 'Copy';
  static String mainImagesMigration(Object? p1, Object? p2) => 'Image migration for encryption: ${p1} succeeded and ${p2} failed — retried at the next launch';
  static const String mainRecordedAction = 'Recorded it';
  static const String mainRecoveryCodeBody = 'Your new vault-generation snapshots open on this device automatically — and on another device with this code only (or with the password for the locked ones). Write it down now and keep it off the device: losing the vault without the code means falling back to your old snapshots.\nThe code remains viewable in Settings whenever you wish.';
  static const String mainRecoveryCodeTitle = 'Your snapshots recovery code — record it off the device';
  static String mainVaultRootFailed(Object? p1) => 'Failed to load the log root from the vault — logs stayed on the embedded legacy root (documented degradation): ${p1}';
  static const String ordersAddLine = 'Add line';
  static const String ordersAllDirections = 'All directions';
  static String ordersBaseEquivalent(Object? p1, Object? p2, Object? p3) => 'Base equivalent: ${p1} ${p2}${p3}';
  static const String ordersCancelAction = 'Cancel order';
  static String ordersCancelBody(Object? p1) => '${p1} — cancellation is a final end with no return. Previously issued conversion invoices remain standing on their own (independent documents — no automatic reversal).';
  static const String ordersCancelTitle = 'Cancel the order?';
  static const String ordersCancelledDone = 'Order cancelled';
  static const String ordersCancelledNoAction = 'The order is cancelled — a final end, no action on it.';
  static const String ordersCloseAction = 'Close order';
  static const String ordersCloseBlockedByRemaining = 'The order cannot be closed while the remaining quantity is above zero — convert the remainder to an invoice first';
  static String ordersCloseBody(Object? p1) => '${p1} has been fully fulfilled by its invoices — closing is a final end declaring fulfillment complete: no conversion or new invoice on it afterwards.';
  static const String ordersCloseDisabledHint = 'Closing is disabled — the order is not closed while the remainder is above zero. Convert the remainder to an invoice first.';
  static const String ordersCloseTitle = 'Close the order?';
  static const String ordersClosedDone = 'Order closed — fulfillment complete';
  static const String ordersClosedNoAction = 'The order is closed — fully fulfilled by its invoices, no action on it.';
  static const String ordersConfirmAndNumber = 'Confirm and issue number';
  static String ordersConfirmBody(Object? p1, Object? p2, Object? p3) => '${p1} for party "${p2}" with ${p3} line(s).\nConfirmation declares the commitment and grants the order its annual number — and a confirmed order is frozen: editable only in its status, and never deleted.';
  static const String ordersConfirmTitle = 'Confirm the order?';
  static const String ordersConfirmedFrozen = 'A confirmed order is frozen — correction is by cancelling and re-issuing the order';
  static String ordersConfirmedWithNumber(Object? p1) => 'Order confirmed and numbered ${p1}';
  static String ordersConvertBody(Object? p1) => '${p1} — the remaining quantity of each item is computed from the order\'s live invoices:';
  static const String ordersConvertGate = 'Conversion is from a confirmed order only — a draft is an undeclared commitment, a closed one is fully fulfilled, and a cancelled one is discharged';
  static String ordersConvertNotConfirmed(Object? p1) => 'Conversion is from a confirmed order only — and this order is "${p1}"';
  static const String ordersConvertNote = 'The invoice form will open pre-filled with the remainder at the order\'s reference prices — values editable before posting, and the issued invoice references its order with no line exceeding its remainder. Fully fulfilled orders with no remaining line are closed only.';
  static const String ordersConvertShortAction = 'Convert to invoice';
  static const String ordersConvertTitle = 'Convert the order to an invoice';
  static const String ordersCount = 'Orders count';
  static const String ordersCustomerLabel = 'Customer';
  static const String ordersDeleteDraftAction = 'Delete draft';
  static const String ordersDeleteDraftBody = 'A draft is an undeclared commitment so deleting it leaves no trace — and a numbered order is never deleted (deletion is for drafts only).';
  static const String ordersDeleteDraftTitle = 'Delete the draft?';
  static String ordersDerivedFromBase(Object? p1) => 'Derived from base ×${p1}';
  static const String ordersDetailsTitle = 'Order details';
  static String ordersDocAndNumber(Object? p1, Object? p2) => '${p1} No. ${p2}';
  static String ordersDraft(Object? p1) => 'Draft ${p1}';
  static const String ordersEditAction = 'Edit';
  static String ordersEditDraftBadge(Object? p1) => '${p1} — edit draft';
  static const String ordersEmptyHint = 'No orders yet — start with "New order"';
  static const String ordersExpectedDelivery = 'Expected delivery';
  static const String ordersExpectedDeliveryOptional = 'Expected delivery (optional)';
  static String ordersFulfillmentCompact(Object? p1, Object? p2, Object? p3) => 'Required ${p1} · Fulfilled ${p2} · Remaining ${p3} (base equivalent)';
  static String ordersFulfillmentLine(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} — required ${p2} · fulfilled ${p3} · remaining ${p4} (base equivalent)';
  static const String ordersFulfillmentSection = 'Fulfillment summary (computed from the order\'s invoices)';
  static const String ordersGone = 'Order not found';
  static String ordersInlineBaseEquivalent(Object? p1) => ' (equivalent ${p1} in base)';
  static String ordersInlineRefPrice(Object? p1) => ' · reference price ${p1}';
  static String ordersItemEntry(Object? p1) => 'Item ${p1}';
  static String ordersLineQtyInvalid(Object? p1) => 'Line quantity ${p1} is invalid — positive and consistent with its base equivalent';
  // N-74 (M9): date, price and currency messages for orders and quotations — shared keys for shared values (S239).
  static const String ordersDateInvalid = 'The order date is not a real date — enter a valid date (YYYY-MM-DD)';
  static const String ordersExpectedDateInvalid = 'The expected delivery date is not a real date — fix it or leave it empty';
  static String ordersLinePriceInvalid(Object? p1) => 'Line ${p1} price is negative — price is positive or zero (no reference price)';
  static String ordersLinePriceAboveCeiling(Object? p1) => 'Line ${p1} price is above the ceiling — an extra digit, not a meaning';
  static const String ordersCurrencyInvalid = 'The chosen currency is unknown — pick a currency from the list';
  // س421 (ب — ترحيلة v56): لسان خطأ لقطة الصرف — عين الفاتورة (D-082).
  static const String ordersFxRateInvalid =
      'The exchange rate snapshot is invalid — positive, and the base currency rate is always 1,000,000';
  static const String quotationsFxRateInvalid =
      'The exchange rate snapshot is invalid — positive, and the base currency rate is always 1,000,000';
  static const String quotationsDateInvalid = 'The quote date is not a real date — enter a valid date (YYYY-MM-DD)';
  static const String ordersLineValue = 'Line value';
  static const String ordersLinesCount = 'Lines';
  static const String ordersLinesEmpty = 'Order lines are empty — no order without at least one item';
  static String ordersLoadFailed(Object? p1, Object? p2) => 'Failed to load orders: ${p1}${p2}';
  static const String ordersLog = 'Orders log';
  static const String ordersLogCsv = 'Orders log.csv';
  static const String ordersLogPdf = 'Orders log.pdf';
  static const String ordersLogXlsx = 'Orders log.xlsx';
  static const String ordersNewAction = 'New order';
  static String ordersNewBadge(Object? p1) => '${p1} — new';
  static const String ordersNewPickDirection = 'New order';
  static const String ordersNoSelection = 'None selected';
  static const String ordersNotFound = 'Order not found or deleted';
  static const String ordersNoteOptional = 'Note (optional)';
  static const String ordersOpenInvoiceForm = 'Open the invoice form';
  static const String ordersPartyRequired = 'Order party is required — a sales order needs a customer and a purchase order needs a supplier';
  static String ordersCsvName(Object? p1) => 'order-${p1}.csv';
  static String ordersPdfName(Object? p1) => 'order-${p1}.pdf';
  static String ordersXlsxName(Object? p1) => 'order-${p1}.xlsx';
  static const String ordersPricesCurrency = 'Currency of reference prices';
  static const String ordersPricesSection = 'Prices';
  static const String ordersPricingNote = 'Prices are as of the order — the invoice is the financial document';
  static const String ordersPrintAction = 'Print order';
  static String ordersPrintFailed(Object? p1, Object? p2) => 'Printing failed: ${p1}${p2}';
  static const String ordersPurchaseCommitment = 'A purchase commitment from a supplier — converted to a purchase invoice';
  static String ordersQtyPhrase(Object? p1, Object? p2, Object? p3, Object? p4) => 'Quantity ${p1} ${p2}${p3}${p4}';
  static const String ordersQtyTotal = 'Quantity total';
  static String ordersRefLineValue(Object? p1) => 'Reference line value: ${p1}';
  static const String ordersRefPriceLabel = 'Reference price';
  static const String ordersRefPriceOptional = 'Reference price (optional)';
  static const String ordersSalesCommitment = 'A sales commitment to a customer — converted to a sales invoice';
  static const String ordersSaveDraft = 'Save as draft';
  static const String ordersSaveEdit = 'Save changes';
  static const String ordersShareAction = 'Share order';
  static String ordersShareFailed(Object? p1, Object? p2) => 'Sharing failed: ${p1}${p2}';
  static String ordersStoredPrice(Object? p1) => 'Stored price of ${p1}';
  static String ordersSummaryLine(Object? p1, Object? p2, Object? p3) => '${p1} · ${p2} · ${p3} lines';
  static String ordersQtySummary(Object? p1, Object? p2) => p1 == 1 ? '1 item · ${p2}' : '${p1} items · ${p2}';
  static const String ordersSupplierLabel = 'Supplier';
  static const String ordersTitle = 'Purchase and Sales Orders';
  static const String ordersTitleNarrow = 'Order';
  static String ordersTransitionInvalid(Object? p1, Object? p2) => 'The order cannot move from "${p1}" to "${p2}" — transitions: draft to confirmed or cancelled, confirmed to closed or cancelled';
  static const String ordersUnitAbbr = 'u';
  static const String ordersUnitLevel = 'Level';
  static const String ordersValidatorRejected = 'Order validator rejected — review the fields';
  static String ordersWithBaseUnit(Object? p1) => '${p1} (base)';
  static const String ordersWord = 'Order';
  static const String partiesAddParty = 'Add party';
  static const String partiesAddressOptional = 'Address (optional)';
  static const String partiesCardTitle = 'Party card';
  static const String partiesCreditLimitOptional = 'Credit limit (optional)';
  static String partiesActionFailedOf(Object? p1) => 'The party action failed: ${p1}';
  static String partiesDeactivateConfirm(Object? p1) => 'Deactivate party "${p1}"?';
  static String partiesActivateConfirm(Object? p1) => 'Activate party "${p1}"?';
  static const String partiesKindChangeTitle = 'Change party type';
  static String partiesKindChangeBody(Object? p1) =>
      'The party "${p1}" has documents. Changing its type flips the meaning of its balance in statements and alerts. Change it?';
  static String partiesPhoneTooLong(Object? p1) =>
      'The phone exceeds the limit (${p1} characters) — shorten it to save';
  static String partiesAddressTooLong(Object? p1) =>
      'The address exceeds the limit (${p1} characters) — shorten it to save';
  static const String partiesCreditLimitScaleHint = 'The limit is in the base currency: Syrian pound';

  static const String partiesCreditLimitPositive = 'The credit limit is a positive number if entered — empty means no ceiling';
  static const String partiesCurrencyRequired = 'The party currency is never saved empty — pick the currency again';
  static const String partiesDefaultCurrency = 'Default currency';
  static const String partiesDisableParty = 'Disable party';
  static const String partiesEmptyHint = 'No parties yet — add the first one with "Add party"';
  static const String partiesNameControlChars = 'The name carries invisible control characters — rewrite it without external pasting';
  static String partiesNameMatchesExisting(Object? p1) => 'The name exactly matches an existing party: ${p1} — choose another name';
  static const String partiesNameRequiredMsg = 'The name is the only mandatory field — enter the name then save';
  static const String partiesNewCardTitle = 'New party card';
  static const String partiesNoSearchResults = 'No matching results';
  static String partiesNumberCharset(Object? p1) => 'The number ${p1} accepts letters, digits, and - _ . only — no spaces or other symbols, and abbreviations are separated by a hyphen';
  static const String partiesNumberField = 'Party number (base)';
  static const String partiesNumberRequiredMsg = 'The number is empty — no party is saved without a number';
  static String partiesNumberUsedBy(Object? p1, Object? p2) => 'The number ${p1} is used by party: ${p2}';
  static const String partiesOpenParty = 'Open party';
  static const String partiesPaymentDaysOptional = 'Payment term in days (optional)';
  static const String partiesPhoneOptional = 'Phone (optional)';
  static const String partiesReenableParty = 'Re-enable party';
  static const String partiesSearchHint = 'Search by name, number, or phone';
  static const String pbkdf2AttestTag = 'diqqah-attest-s221';
  static const String pbkdf2ChannelMissing = 'Channel missing (Windows/tests) — pure S219';
  static const String pbkdf2EmptyChannelReply = 'Empty channel reply';
  static const String pbkdf2NativeAttested = 'The native one is attested with self-verification (1000 iterations)';
  static const String pbkdf2NativeChannelFailed = 'Native channel failed — pure S219';
  static const String pbkdf2NativeEmptyReply = 'Empty native channel reply';
  static const String pbkdf2NativeMismatch = 'Native reply disagrees with the vector — invalidated and kept pure S219';
  // s492 (NP-1): hung-channel note after installation.
  static const String pbkdf2NativeHung = 'The native channel hung during derivation — fell back to the pure isolate (no break, just slower)';
  static const String pbkdf2NotAttestedYet = 'Not attested yet';
  static const String pbkdf2UnattestedForTests = 'Attestation lifted (tests)';
  static const String periodsBalancedOk = 'The balance balances ✓';
  static const String periodsCloseAction = 'Close';
  static String periodsCloseConfirm(Object? p1, Object? p2) => 'Close period ${p1} → ${p2}';
  static const String periodsCloseTitle = 'Close period';
  static const String periodsClosedBadge = 'Closed';
  static String periodsClosedDone(Object? p1, Object? p2) => 'Period ${p1} → ${p2} closed — everything in it is fixed with no movement returning to it';
  static String periodsDebitCreditLine(Object? p1, Object? p2) => 'debit ${p1} · credit ${p2}';
  static const String periodsDoneAction = 'Done';
  static const String periodsHasOpening = 'Opening';
  static const String periodsJoinSemicolon = '; ';
  static const String periodsLeavePendingHint = 'Confirm leaving it pending, unposted until reopening';
  static String periodsLossPosting(Object? p1) => 'Loss ${p1} in minor units — the reverse, 331 as debit / 332 as credit';
  static const String periodsLossWord = 'Loss';
  static const String periodsNoOpenDrafts = 'No open drafts in this period — closing freezes everything in it forever.';
  static const String periodsNoOpening = 'No opening';
  static const String periodsOpenBadge = 'Open';
  static const String periodsPermissionsNote = 'Closing is a manager-only permission — and reopening is an emergency act because its reason is a mandatory text documented in the log. Drafts pending above a closed period are not posted until reopening.';
  static String periodsProfitPosting(Object? p1) => 'Profit ${p1} in minor units — transfers 332 as debit / 331 as credit';
  static const String periodsProfitWord = 'Profit';
  static String periodsRange(Object? p1, Object? p2) => 'period ${p1} → ${p2}';
  static const String periodsReopenAction = 'Reopen';
  static String periodsReopenConfirm(Object? p1, Object? p2) => 'Reopen period ${p1} → ${p2}';
  static const String periodsReopenNote = 'Reopening is an emergency act with a mandatory textual reason — write the reopening reason; it does not open without one';
  static const String periodsReopenReason = 'Reopening reason (mandatory)';
  static const String periodsReopenTitle = 'Reopen period';
  static const String periodsReopenYearClosedNote =
      'Warning: a period of a finally closed year — the closing entries and '
      'next year opening entry now sit behind it, so reopening it breaks the '
      'balance-sheet handover between the two years';
  static String periodsReopenedDone(Object? p1, Object? p2) => 'Period ${p1} → ${p2} reopened — and the reason is documented in the event log';
  static const String periodsResultIsPreliminary = 'The result is preliminary';
  static const String periodsSnapshotFailedNote = 'The event snapshot before closing failed — closing proceeds and the backup center logs the failure with a red badge';
  static const String periodsStateClosedOnce = 'State: closed — closing happens once';
  static String periodsStateOpen(Object? p1, Object? p2) => 'State: open · periods: ${p1} of which ${p2} open';
  static const String periodsTitle = 'Periods and closing';
  static const String periodsUnbalanced = 'The balance does not balance — review immediately!';
  static String periodsUndecidedDraft(Object? p1) => 'In period ${p1} an undecided draft:';
  static String periodsYearClosedDone(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5, Object? p6) => 'Year ${p1} closed — its net ${p2} ${p3} in minor units, its entries ${p4} closing and ${p5}, and the seed ${p6} with its open periods. A closed year never takes posting';
  static String periodsYearRange(Object? p1, Object? p2, Object? p3) => 'year ${p1} (${p2} → ${p3})';
  static String periodsYearSummary(Object? p1, Object? p2, Object? p3, Object? p4) => 'Revenues ${p1} · expenses ${p2} · closing lines ${p3} · opening ${p4} line(s)';
  static const String periodsYearlyClose = 'Yearly closing';
  static const String periodsYearlyCloseAction = 'Post the yearly closing';
  static const String periodsYearlyCloseConfirm = 'Confirm the yearly closing — closing entries are posted at the year-end date and the next year is seeded with its opening, and a closed year never takes posting';
  static const String periodsYearlySnapshot = 'Permanent yearly snapshot';
  static String periodsYearlySnapshotDone(Object? p1) => 'The yearly snapshot for year ${p1} was created (data with attachments) and is never auto-deleted.\nMove it off the device now from the backups catalog screen — it is the only archival snapshot of the closed year.';
  static const String priceUpdateBack = 'Back';
  static const String priceUpdateBothPrices = 'Both sale and purchase prices';
  static const String priceUpdateCategory = 'Category';
  static String priceUpdateConfirmBody(Object? p1, Object? p2, Object? p3) => 'The prices of ${p1} item(s) in category "${p2}" will be changed by ${p3} — the shown preview is exactly what will be written. Historical invoices are untouched with their price snapshots, and there is no undo except a reverse update. And packing levels: derived ones are re-derived automatically and manual ones are multiplied by the same ratio.';
  static const String priceUpdateConfirmTitle = 'Confirm the bulk update';
  static String priceUpdateDone(Object? p1) => 'Prices of ${p1} item(s) updated — and historical invoices are intact with their snapshots';
  static const String priceUpdateExecute = 'Execute the update';
  static String priceUpdateExecuteOf(Object? p1) => 'Execute the update on ${p1} item(s)';
  static const String priceUpdateNewCol = 'New';
  static const String priceUpdateNoCategorized = 'No active items with a category — the category is the basis of the bulk update. Edit the category in the item card then return to this screen.';
  static const String priceUpdateOldCol = 'Old';
  static const String priceUpdatePercentField = 'Percentage (example: 2.5 or -3)';
  static const String priceUpdatePercentInvalid = 'Enter a non-zero ratio — at most two decimal places';
  static String priceUpdatePreviewCount(Object? p1) => 'Preview (${p1} item(s) in category)';
  static String priceUpdatePreviewIntro(Object? p1, Object? p2) => 'Preview — prices of ${p1} item(s) will change from ${p2} in the category:';
  static const String priceUpdatePurchasePrice = 'Purchase price';
  static const String priceUpdateQtyBreakSuffix = ' — ⚠ price-to-quantity relation broken';
  static const String priceUpdateSalePrice = 'Sale price';
  static String priceUpdateSalePurchaseLine(Object? p1, Object? p2) => 'sale ${p1} · purchase ${p2}';
  static const String priceUpdateTarget = 'Target';
  static const String priceUpdateTitle = 'Bulk price update';
  static const String printAmountCol = 'Amount';
  static const String printAppBranding = 'Diqqah — Arabic accounting system';
  static const String printColumnWeightsExample = 'Example: 2, 1, 1, 1';
  static const String printColumnWeightsField = 'Column ratios (comma-separated)';
  static String printColumnWeightsHint(Object? p1) => 'Table column ratios — the heavier the weight the wider the column. Order: ${p1} — and empty restores equal columns.';
  static const String printCommaJoin = ',';
  static const String printCommaSpaceJoin = ', ';
  static const String printCustomerCopy = 'Customer copy';
  static const String printCustomerCopyNote = 'Full with prices, totals, and amount-in-words';
  static const String printDeliveryNoteToggle = '"Delivery note" column (sales invoices)';
  static String printDirectUnsupported(Object? p1, Object? p2) => 'Direct printing is not supported on this platform — use "Share PDF" to save or send it — ${p1}${p2}';
  static const String printDocumentFrom = 'A document from Diqqah';
  static const String printDocumentWord = 'Document';
  static const String printFreeTextBottom = 'Free text at the bottom of the sheet';
  static const String printFreeTextBottomHint = 'Example: thank you for your business — left empty';
  static const String printFreeTextTop = 'Free text at the top of the sheet';
  static const String printFreeTextTopHint = 'Example: tax invoice — left empty to skip printing';
  static String printGenFailed(Object? p1, Object? p2) => 'Failed to generate printout — ${p1}${p2}';
  static const String printImageMovementReports = 'Movement and purchase reports';
  static const String printImageStockReport = 'Stock report';
  static const String printImageWord = 'Image';
  static const String printInvoiceTitle = 'Print invoice';
  static const String printInvoiceType = 'Invoice type';
  static const String printItemCol = 'Item';
  static String printBigStatementBody(Object? p1, Object? p2) =>
      'This statement has ${p1} rows (~${p2} pages). Preparing it may take a while on the device — splitting into parts is recommended.';
  static const String printBigStatementSingle = 'One file';
  static const String printBigStatementSplit = 'Split into parts';
  static const String printBigStatementTitle = 'Large statement';
  static const String printKeeperCopy = 'Storekeeper copy (no prices)';
  static const String printKeeperCopyNote = 'Item, quantity, and quantity total — for preparation and delivery';
  static const String printKeeperDisabledNote = 'Disabling it prints the customer copy only after posting — and returns from here.';
  static const String printKeeperWithCustomer = 'Storekeeper copy with the customer copy';
  static const String printLandscape = 'Landscape';
  static const String printNoLines = 'No lines';
  static const String printNoteCol = 'Note';
  static const String printOrientation = 'Orientation';
  static const String printOrientationColon = 'Orientation:';
  static const String printPageSize = 'Page size';
  static const String printPageSizeColon = 'Page size:';
  static String printPartOf(Object? p1, Object? p2) => 'Part ${p1} of ${p2}';
  static String printPartsDone(Object? p1) => 'File prepared in ${p1} parts and shared';
  static const String printPortrait = 'Portrait';
  static const String printPrintedBy = 'printed by Diqqah';
  static String printProgressBody(Object? p1) => 'Preparing the file — ${p1} rows';
  static const String printProgressCancelled = 'File preparation cancelled';
  static const String printProgressTitle = 'Preparing print file';
  static const String printPurchaseInvoices = 'Purchase invoices';
  static const String printPurchaseReturn = 'Purchase return';
  static const String printQtyCol = 'Quantity';
  static const String printReceiverCol = 'Receiver';
  static const String printReceiverToggle = '"Receiver" column on invoice lines';
  static const String printRestoreDefaults = 'Restore this type\'s defaults';
  static const String printSalesInvoices = 'Sales invoices';
  static const String printSalesReturn = 'Sales return';
  static const String printTafqitLineToggle = 'Amount-in-words line "only ... nothing else"';
  static String printTaxNumberOf(Object? p1) => 'Tax number: ${p1}';
  static const String printTemplatesNote = 'The template decides what appears on the paper, not what is computed — and the ratios hold on any paper size. The storekeeper copy is a quantity-only template without prices, following the packing-slip convention in such programs.';
  static const String printTemplatesTitle = 'Invoice print templates';
  static const String printUnitPriceCol = 'Unit price';
  // ═══ س246 — عروض الأسعار بيعاً وشراءً (docs/21 — الوحدة كاملة) ═══
  static String quotationsSaveFailed(Object? p1, Object? p2) => 'Failed to save the quotation — ${p1}${p2}';
  static const String quotationsAcceptAction = 'Accept quotation';
  static String quotationsAcceptBody(Object? p1, Object? p2) => 'Accepting «${p1}» from ${p2}.\nThe agreement is recorded — the quotation stays the live document awaiting the order you choose to create.';
  static const String quotationsAcceptTitle = 'Accept quotation?';
  static const String quotationsAcceptedDone = 'Quotation accepted — agreement recorded, awaiting conversion to an order';
  static String quotationsChildOrderLine(Object? p1, Object? p2, Object? p3) => 'Order ${p1} — ${p2} · ${p3}';
  static const String quotationsChildOrdersSection = 'Orders generated from this quotation';
  static const String quotationsCloseConversionAction = 'Close conversion';
  static String quotationsCloseConversionBody(Object? p1) => 'Explicitly closing the conversion of «${p1}»: it becomes «converted» for good even if some quantity remains — the promise has ended.';
  static const String quotationsCloseConversionTitle = 'Close conversion explicitly?';
  static const String quotationsClosedConversionDone = 'Conversion closed — the quotation is now «converted»';
  static String quotationsConversionLine(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1}: offered ${p2} · converted ${p3} · remaining ${p4}';
  static const String quotationsConversionSection = 'Conversion summary (computed from live orders)';
  static String quotationsConvertBody(Object? p1) => 'Convert «${p1}»: all lines are pre-selected — untick some to convert part of it; partial conversion does not close the quotation.';
  static const String quotationsConvertGate = 'Only accepted quotations convert — acceptance first';
  static String quotationsConvertNotAccepted(Object? p1) => 'A ${p1} quotation cannot be converted — accept it first';
  static const String quotationsConvertNote = 'Conversion opens the order form with the selected lines at their prices — and the order carries its quotation reference.';
  static const String quotationsConvertShortAction = 'Convert to order';
  static const String quotationsConvertTitle = 'Convert quotation to order';
  static const String quotationsCount = 'Quotations count';
  static String quotationsCsvName(Object? p1) => 'quotation-${p1}.csv';
  static const String quotationsDateLabel = 'Quotation date';
  static const String quotationsDeleteDraftBody = 'Permanently delete the draft with its lines — what left the party is never deleted (drafts only).';
  static const String quotationsDeleteDraftTitle = 'Delete quotation draft?';
  static const String quotationsDetailsTitle = 'Quotation details';
  static const String quotationsDraftNote = 'A quotation draft is a pricing promise — no entry and no stock movement. Numbering happens at sending only.';
  static String quotationsEditDraftBadge(Object? p1) => 'Edit ${p1} draft';
  static const String quotationsEmptyHint = 'No quotations yet — start with a new pricing promise';
  static const String quotationsFrozen = 'A sent quotation is frozen — editing and deletion are for drafts only';
  static const String quotationsGone = 'Quotation not found';
  static const String quotationsLog = 'Quotations log';
  static const String quotationsLogCsv = 'Quotations log.csv';
  static const String quotationsLogPdf = 'Quotations log.pdf';
  static const String quotationsLogXlsx = 'Quotations log.xlsx';
  static const String quotationsNewAction = 'New quotation';
  static String quotationsNewBadge(Object? p1) => 'New ${p1}';
  static const String quotationsNewPickDirection = 'New quotation';
  static const String quotationsNotFound = 'Quotation not found or deleted';
  static const String quotationsOpenOrderForm = 'Open order form';
  static const String quotationsOriginLabel = 'Origin quotation';
  static const String quotationsPartyRequired = 'A quotation party is required — sales for a customer, purchase for a supplier';
  static String quotationsPdfName(Object? p1) => 'quotation-${p1}.pdf';
  static String quotationsXlsxName(Object? p1) => 'quotation-${p1}.xlsx';
  static const String quotationsPickValidUntil = 'Pick expiry date';
  static const String quotationsPricingNote = 'A pricing promise, not an accounting document — books start at the invoice';
  static const String quotationsPrintAction = 'Print quotation';
  static const String quotationsPurchaseCommitment = 'RFQ to a supplier — converts to a purchase order';
  static const String quotationsRejectAction = 'Reject quotation';
  static String quotationsRejectBody(Object? p1) => 'Rejecting «${p1}» — the party said no: a read-only end.';
  static const String quotationsRejectTitle = 'Reject quotation?';
  static const String quotationsRejectedDone = 'Quotation rejected — read-only end';
  static const String quotationsSalesCommitment = 'A pricing promise to a customer — converts to a sales order';
  static const String quotationsSendAndNumber = 'Send quotation';
  static String quotationsSendBody(Object? p1, Object? p2, Object? p3) => 'Sending «${p1}» to ${p2} with ${p3} line(s).\nSending assigns the annual number and freezes editing and deletion — send it ripe.';
  static const String quotationsSendTitle = 'Send quotation?';
  static String quotationsSentWithNumber(Object? p1) => 'Quotation sent with number ${p1}';
  static String quotationsTerminalNote(Object? p1) => 'The quotation is ${p1} — a read-only end.';
  static const String quotationsTitle = 'Quotations';
  static const String quotationsValidUntilLabel = 'Valid until';
  static String quotationsValidUntilShort(Object? p1) => 'valid until ${p1}';
  static String quotationsValidityComputed(Object? p1, Object? p2) => '${p1} days → ends ${p2}';
  static const String quotationsValidityDaysLabel = 'Validity (days)';
  static const String quotationsValidityInvalid = 'Invalid validity — 1 to 365 days and expiry on or after the quotation date';
  static const String quotationsWord = 'Quotation';

  // m-0-3 (s382 — approved quotation wording 7-5): quotation tongue, not
  // orders' (root: QuotationDirection is OrderDirection so it inherited
  // the orders tongue verbatim).
  static const String quotationsSaleDirectionLabel = 'Sales quote';
  static const String quotationsPurchaseDirectionLabel = 'Purchase quote';
  static String quotationsDraft(Object? p1) => 'Draft ${p1}';
  static String quotationsDocAndNumber(Object? p1, Object? p2) =>
      '${p1} No. ${p2}';
  static const String quotationsLinesEmpty =
      'Quotation lines are empty — no quotation without at least one item';
  static String quotationsLineQtyInvalid(Object? p1) =>
      'Line quantity ${p1} is invalid — positive and consistent with its base equivalent';
  static String quotationsLinePriceInvalid(Object? p1) =>
      'Line ${p1} price is negative — price is positive or zero (no offered price)';
  static String quotationsLinePriceAboveCeiling(Object? p1) =>
      'Line ${p1} price is above the ceiling — an extra digit, not a meaning';
  static const String quotationsCurrencyInvalid =
      'The chosen currency is unknown — pick a currency from the list';
  static String quotationsTransitionInvalid(Object? p1, Object? p2) =>
      'The quotation cannot move from "${p1}" to "${p2}" — its state machine governs the moves';
  static const String quotationsValidatorRejected =
      'Quotation validator rejected — review the fields';
  static const String receivablesAging = 'Balance aging';
  static const String receivablesAgingLensPrefix = 'Aging lens: ';
  static const String receivablesAllSettled = 'No balances — every account is settled';
  static const String receivablesCreditBadge = 'Credit';
  static const String receivablesCreditNote = 'Credit — we owe them';
  static const String receivablesDebitBadge = 'Debit';
  static String receivablesDebitCreditLine(Object? p1, Object? p2) => 'Debit: ${p1} — Credit: ${p2}';
  static const String receivablesDebitNote = 'Debit — they owe us';
  static const String receivablesLensTotal = 'Lens total';
  static const String receivablesNetSettled = 'Net: settled — no balance';
  static String receivablesNetTheyOwe(Object? p1) => 'Net: they owe us ${p1}';
  static String receivablesNetWeOwe(Object? p1) => 'Net: we owe them ${p1}';
  static const String receivablesNewVoucher = 'New voucher';
  static const String receivablesNoAging = 'No aging — no due deferred invoices';
  static const String receivablesNoEntries = 'No posted entries on the party';
  static const String receivablesNoneInFilter = 'No balances under this filter';
  static String receivablesStatementOf(Object? p1) => 'Statement — ${p1}';
  static const String receivablesTitle = 'Party balances';
  static String receivablesTotalOf(Object? p1) => 'Total: ${p1}';
  static String receivablesTotalsBlock(Object? p1, Object? p2, Object? p3) => 'Debit ${p1}\nCredit ${p2}\nRunning net: ${p3}';
  static const String remindersAttachmentsNone = 'Item images changed and have not entered any snapshot with attachments yet.';
  static const String remindersAttachmentsOut = 'Attachments outside the last snapshot';
  static String remindersAttachmentsSince(Object? p1) => 'Item images changed after the last snapshot with attachments (${p1}).';
  static const String remindersAwaitingCharge = 'The pending one awaits charging';
  static String remindersBackupFailedBody(Object? p1) => 'The last backup attempt failed: ${p1} — see the backups catalog for the last sound snapshot.';
  static const String remindersBackupFailedTitle = 'Backup failed';
  static const String remindersBackupNow = 'Create a snapshot now';
  static const String remindersBackupWithAttachments = 'Create a snapshot now (with attachments)';
  static const String remindersBatteryBody = 'Overdue: Android battery under 20% — it resumes automatically after charging. No action required from you.';

  /// s487 (AB-2): auto backup off — standing disclosure in reminders.
  static const String remindersAutoOffTitle = 'Automatic backup is off';
  /// s488 (RS-5/RS-7): closed years disclosure in report statements.
  /// س488 (RS-5): فاصل أسماء السنات بالإفصاح.
  static const String reportsYearsJoinComma = ', ';
  static String reportsClosedYearsNotice(Object? p1) =>
      'This range includes a closed year (${p1}) — its entries are final with opening entries and cannot be modified';
  static const String reportsPermsLoadError =
      'Session permissions could not be read — financial statements are hidden as a precaution (reopen the screen to try again)';
  static const String remindersAutoOffBody =
      'No automatic backups will be created until automatic backup is turned back on from its card in Settings — the manual backup works as it is.';
  /// s487 (BC-1): device vault unreadable — program-key backups.
  static const String remindersVaultDownTitle = 'Backups unprotected by the vault key';
  static const String remindersVaultDownBody =
      'The device vault could not be read, so current backups are written with the program key — check your device vault so encryption rises back to the vault key.';
  static String remindersHealthy(Object? p1) => 'Backups are soundly protected — last snapshot ${p1}';
  static const String remindersNoRecentSnapshot = 'No recent backup snapshot';
  static const String remindersNoneYet = 'No backup snapshot has been created yet — your data is unprotected.';
  static const String remindersOpenCatalog = 'Open the catalog';
  static const String remindersQuotaNear = 'The quota is nearing its ceiling';
  static String remindersQuotaNearBody(Object? p1) => '${p1}% of the backups folder quota ceiling is used — at 95% the scheduler stops automatically. Export what matters and delete the old from the catalog.';
  static const String remindersQuotaPaused = 'The scheduler is paused on a full quota';
  static String remindersQuotaPausedBody(Object? p1) => 'Overdue: quota usage reached ${p1}% — it resumes automatically once space frees up by exporting or deleting old ones from the catalog.';
  static String remindersStale(Object? p1, Object? p2) => '${p1} day(s) since the last snapshot (${p2}) — your data has no fresh protection.';
  static const String reportNoRows = 'No rows';
  static const String restoreAction = 'Restore';
  static const String restoreAttemptsExhausted = 'The five attempts are used up — the gate is locked';
  static String restoreConfirmBody(Object? p1) => 'The current database file will be fully replaced with snapshot ${p1}.\nAn automatic rollback snapshot is taken before replacement, the current session is cleared, and a manager login from the restored snapshot is required.';
  static String restoreConfirmFacts(Object? p1, Object? p2) => 'Snapshot dated ${p1} · size ${p2}';
  static const String restoreConfirmTitle = 'Confirm the restore';
  static const String restoreDbIntegrityCorrupt = 'Database integrity: corrupt';
  static const String restoreDbIntegrityOk = 'Database integrity: sound';
  static const String restoreDbIntegrityUnknown = 'Database integrity: unverified';
  static const String restoreDoneBody = 'The database was replaced with a verified snapshot.\nA manager login from the restored snapshot is now required.';
  static const String restoreExternalFile = 'External file';
  static const String restoreGateTitle = 'Restore gate';
  static String restoreIntegrityDetail(Object? p1) => 'Check result: ${p1}';
  static const String restoreLoginAction = 'Log in';
  static const String restoreLoginExhausted = 'The five login attempts after restore are used up.\nPick another snapshot to restore, or retry later.';
  static const String restoreNoActiveManager = 'No active manager in the restored snapshot — use "pick another snapshot" or "retry later" after activating a manager with an external tool.';
  static const String restoreNoDocuments = 'No documents';
  static const String restoreNoMetaDate = 'not recorded';
  static const String restoreOtherSnapshot = 'Restore another snapshot';
  static const String restorePickManager = 'Pick a manager and enter the password';
  static const String restorePickOther = 'Pick another snapshot';
  static String restorePickerFailed(Object? p1, Object? p2) => 'Failed to open the picker — ${p1}${p2}';
  static const String restoreRestoredLoginHint = 'The database was restored from a backup.\nLog in with an active manager from the restored snapshot to continue.';
  static String restoreRetryCooldown(Object? p1) => 'Temporarily locked — try again in ${p1} minutes';
  static const String restoreRetryLater = 'Retry later';
  static const String restoreSecretField = 'Recovery code or password';
  static const String restoreSecretHint = 'This snapshot is from another device or locked with a password — enter the recovery code printed at first run (or the password for a locked one) then retry.';
  static String restoreSnapshotMeta(Object? p1, Object? p2, Object? p3, Object? p4) => 'Snapshot date: ${p1}\nSnapshot source: ${p2}\nSource device: ${p3}\nSchema version: ${p4}';
  static String restoreSnapshotStats(Object? p1, Object? p2, Object? p3) => 'Last document: ${p1}\nUsers: ${p2}\nTotal invoices: ${p3}';
  static const String restoreSucceeded = 'Restored successfully';
  static const String restoreUndoAction = 'Undo the restore';
  static String restoreUndoWindowBody(Object? p1, Object? p2) => 'The last restore was from ${p1}.\nThe pre-restore snapshot ${p2} is pinned — undo is available until the first write.';
  static const String restoreUndoWindowOpen = 'The restore undo window is open';
  static const String restoreUnlockAction = 'Unlock snapshot';
  static const String restoreUnlockSecret = 'Snapshot unlock secret';
  static const String restoreUnnamed = 'Unnamed';
  static const String restoreUserField = 'User (snapshot manager)';
  static String restoreVerifyFailed(Object? p1, Object? p2) => 'Verification failed — ${p1}${p2}';
  static String restoreWrongPassword(Object? p1) => 'Wrong password or the user is disabled (attempt ${p1} of 5)';
  static const String rolesAssignAction = 'Assign';
  static const String rolesChangeRole = 'Change role';
  static const String rolesCreateAction = 'Create role';
  static const String rolesDisabledSuffix = ' — disabled';
  static const String rolesEditPermissions = 'Edit permissions';
  static const String rolesEmptyHint = 'No roles yet — add the first one with "New role"';
  static const String rolesNameField = 'Role name';
  static const String rolesNewTitle = 'New role';
  static const String rolesNoUsers = 'No users yet';
  static String rolesPermissionsOf(Object? p1) => 'Permissions of role "${p1}"';
  static const String rolesPermissionsTitle = 'Role permissions';
  static String rolesRoleNumber(Object? p1) => 'Role #${p1}';
  static String rolesRowSummary(Object? p1, Object? p2) => '${p1} user(s) · permissions: ${p2}';
  static const String rolesSavePermissions = 'Save permissions';
  static const String rolesSelfGuardDenied = 'Changing your own role is reserved to the manager (domain guard)';
  static const String rolesStarGuardDenied = 'Granting all modules or touching a full role is reserved to the manager (domain guard)';
  static const String rolesSeededNote = 'The standard roles are seeded with their default permissions: manager with everything, accountant with all of accounting plus the gate for posting others\' drafts and the financial lists, storekeeper with items and stock reports only (S227: financial lists with their sub-gate), and seller and agent with parties, invoices, vouchers, and their own invoices, and the gate is granted to any role you wish even the seller. Edit as you wish — and enforcement on the main list applies to the session owner as soon as it closes.';
  static const String rolesSpecialGates = 'Special gates';
  static const String rolesTab = 'Roles';
  static const String rolesTitle = 'Permissions';
  // س397 (الدمج بس395): الشاشة الواحدة بقسميها — الأدوار والمستخدمون.
  static const String rolesUsersMergedTitle = 'Users & permissions';
  static String rolesUserLine(Object? p1, Object? p2, Object? p3) => 'login: ${p1} · role: ${p2}${p3}';
  static String rolesUserRoleOf(Object? p1) => 'Role of user "${p1}"';

  /// س486 (UR-3): star confirmation.
  static const String rolesStarConfirmTitle =
      'Grant all units (a manager role)?';
  static const String rolesStarConfirmBody =
      'Selecting every unit turns this role into a manager role: it grants '
      'with them all special gates (posting others\' drafts, financial '
      'reports, creating and deactivating users, periods and closing, data '
      'export) and everything that requires full units (backup, import, '
      'company data, idle lock).';
  static const String rolesStarConfirmAction = 'Yes — a manager role';

  /// س486 (UR-4): role change confirmation.
  static const String rolesChangeConfirmTitle = 'Change the user role?';
  static String rolesAssignFailed(Object? p1) => 'Failed to assign the role — ${p1}';
  static String rolesChangeConfirmBody(Object? p1, Object? p2) =>
      'Role of «${p1}» becomes «${p2}» — permissions change immediately '
      'with this save.';
  static const String rolesUsersTab = 'Users';
  static const String stockCountActiveBadge = 'Active';
  static const String stockCountAddToSession = 'Add to session';
  static const String stockCountAllItems = 'All items';
  static const String stockCountBackToEdit = 'Back to editing';
  static String stockCountBaseEquivalent(Object? p1) => 'Base equivalent: ${p1}';
  static const String stockCountBaseUnit = 'Base';
  static const String stockCountCancelAction = 'Cancel session';
  static String stockCountCancelBody(Object? p1) => 'Session ${p1} will be cancelled and its counts deleted with no trace — nothing was posted from it, and the warehouse can start a new session after cancellation. Confirm?';
  static const String stockCountCancelShort = 'Cancel';
  static const String stockCountCancelTitle = 'Cancel the counting session';
  static String stockCountCancelledDone(Object? p1) => 'Counting session ${p1} cancelled — no ledger or stock effect';
  static const String stockCountCategoryGroup = 'Category group';
  static const String stockCountCountUnit = 'Count unit';
  static const String stockCountCountedLabel = 'Counted';
  static String stockCountCountedLevelEq(Object? p1, Object? p2) => 'Counted ${p1} (at level) = ${p2}';
  static const String stockCountDateHint = 'Session date (YYYY-MM-DD)';
  static String stockCountDiffRow(Object? p1, Object? p2, Object? p3, Object? p4) => '• ${p1}: system ${p2} / counted ${p3} — difference ${p4}';
  static const String stockCountExistingQty = 'Existing count';
  static const String stockCountExistingQtyPositive = 'An already-present item count is positive only';
  static const String stockCountItemFound = 'item(s) found';
  static const String stockCountMatches = 'Matches';
  static const String stockCountNewSession = 'New counting session';
  static const String stockCountNoCount = 'No count';
  static const String stockCountNoDifference = 'No difference';
  static const String stockCountNoDifferences = 'No differences — posting with no journal entry';
  static const String stockCountNoSessions = 'No sessions yet';
  static const String stockCountNotCountedYet = 'Not counted yet';
  static const String stockCountNothingSaved = 'No count saved — enter at least one row count';
  static const String stockCountOpenSession = 'Open session';
  static const String stockCountPickItemFirst = 'Pick the item first';
  static const String stockCountPickWarehouseFirst = 'Pick the warehouse first';
  static const String stockCountPostAction = 'Post';
  static const String stockCountPostSession = 'Post the session';
  static const String stockCountPostTitle = 'Post the counting session';
  static const String stockCountPostedBadge = 'Posted';
  static String stockCountPostedDone(Object? p1) => 'Counting session ${p1} posted — balances match the counted reality and the entry balances with the ledger';
  static String stockCountQtyNotInt(Object? p1) => 'Row count "${p1}" is not a whole number — zero or more';
  static const String stockCountQuestionAlone = '?';
  static const String stockCountQuestionMark = ' ?';
  static const String stockCountSaveAction = 'Save count';
  static String stockCountSaved(Object? p1) => 'Counts for ${p1} row(s) saved — the difference is settled at posting time';
  static const String stockCountScopeNeedsCategory = 'The "category group" scope requires the category first';
  static String stockCountSessionActive(Object? p1) => 'Session ${p1} — active';
  static String stockCountSessionLabel(Object? p1) => 'Session ${p1}';
  static const String stockCountSessionOpened = 'Counting session opened — count every row then post it';
  static String stockCountSessionSummary(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '${p1} — ${p2}/${p3} counted — shortage ${p4} and surplus ${p5}';
  static const String stockCountSessionsLog = 'Counting sessions log';
  /// س485 (CS-1..7): unified count snapshot, typed-count preservation,
  /// performance, disclosure, and named failures.
  static String stockCountSnapshotQty(Object? p1) => 'Opening snapshot: ${p1}';
  static String stockCountLiveNowQty(Object? p1) => 'Live now: ${p1}';
  static const String stockCountSettleIntroSnapshot =
      'The following differences will be settled against the opening snapshot of session start — not current balances:';
  /// س485 (CS-6): counting tools — scanning and search.
  static const String stockCountScanAction = 'Scan barcode';
  static String stockCountScanUnknown(Object? p1) =>
      'Code «${p1}» is not a good of this session — it is either not linked to any item or its good is outside the session scope';
  static const String stockCountSearchHint =
      'Search session lines — by name or code';
  static const String stockCountSettleDateHint =
      'The settlement entry is dated on the posting day, not the session opening date';
  static String stockCountSaveFailed(Object? p1) => 'Failed to save the counts — ${p1}';
  static String stockCountPostFailed(Object? p1) => 'Failed to post the session — ${p1}';
  static String stockCountCancelFailed(Object? p1) => 'Failed to cancel the session — ${p1}';
  static String stockCountStartFailed(Object? p1) => 'Failed to open the session — ${p1}';
  static const String stockCountSettleIntro = 'The following differences will be settled against current balances:';
  static String stockCountShortageOf(Object? p1) => 'Shortage ${p1}';
  static const String stockCountShortageWord = 'Shortage';
  static String stockCountSurplusOf(Object? p1) => 'Surplus ${p1}';
  static const String stockCountSurplusWord = 'Surplus';
  static String stockCountSystemQty(Object? p1) => 'In system: ${p1}';
  static String stockCountSystemVsCounted(Object? p1, Object? p2, Object? p3, Object? p4) => 'System ${p1} / counted ${p2} — ${p3} valued at ${p4}';
  static String stockCountUncountedRows(Object? p1) => '${p1} row(s) uncounted — posting is rejected (no partial settlement)';
  static const String stockCountWarehouseLabel = 'Warehouse';
  static const String stockDocsAddLine = 'Add line';
  static String stockDocsAvailableOf(Object? p1) => 'Available in warehouse: ${p1}';
  static const String stockDocsFromWarehouse = 'From warehouse';
  static const String stockDocsInCounterAccount = 'Counter account (defaults to 43 other revenues)';
  static const String stockDocsInPermit = 'Stock-in permit';
  static String stockDocsInPermitOf(Object? p1) => 'Stock-in permit No. ${p1}';
  static const String stockDocsItemDuplicated = 'The item is repeated — one item per line, so combine the two quantities';
  static String stockDocsItemNumber(Object? p1) => 'Item #${p1}';
  static const String stockDocsLastInPermits = 'Latest stock-in permits';
  static const String stockDocsLastOutPermits = 'Latest stock-out permits';
  static String stockDocsLevelMath(Object? p1, Object? p2, Object? p3) => '${p1} × ${p2} (at level) = ${p3}';
  static const String stockDocsNoPermits = 'No permits yet — the first appears here after "Save and post"';
  static const String stockDocsOutCounterAccount = 'Counter account (defaults to 596 damage and loss)';
  static const String stockDocsOutPermit = 'Stock-out permit';
  static String stockDocsOutPermitOf(Object? p1) => 'Stock-out permit No. ${p1}';
  static String stockDocsPermitSummary(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '${p1} — ${p2} item(s) — quantity ${p3} — value ${p4} — reason: ${p5}';
  static String stockDocsPostedIn(Object? p1, Object? p2) => '${p1} ${p2} posted — balance and entry recorded immediately';
  static String stockDocsPostedOut(Object? p1, Object? p2) => '${p1} ${p2} posted — the balance decreased and the entry was recorded immediately';
  static const String stockDocsQtyPositive = 'The quantity must be positive';
  static const String stockDocsReasonField = 'Reason (mandatory)';
  static const String stockDocsRemoveLine = 'Remove line';
  static const String stockDocsServiceRejected = 'The item is a service with no stock — stock permits are for goods only';
  static const String stockDocsToWarehouse = 'To warehouse';
  static const String stockDocsUnitCol = 'Unit';
  static const String storageAppSection = 'App';
  static const String storageAppendOnlyNote = 'append-only — excluded from deletion in v1';
  static const String storageAttachmentsNote = 'The images folder beside the database — included by the "with attachments" snapshot';
  static const String storageAttachmentsSection = 'Attachments (images)';
  static const String storageBackOut = 'Back out';
  static const String storageBackupsByType = 'Backups by type';
  static const String storageDatabaseNote = 'The single database file with its sidecars (wal/shm)';
  static const String storageDatabaseSection = 'Database';
  static String storageDeleteConfirm(Object? p1) => 'Deletion is final and irreversible — delete ${p1} snapshot(s) for good? The floor stays whatever happens.';
  static String storageDeletedSkipped(Object? p1, Object? p2) => '${p1} deleted and ${p2} skipped (floor)';
  static const String storageFloorNote = 'The system floor: the last snapshot of each type is never deleted from inside the app — and everything else is a manager deletion with double confirmation. The event log is append-only and excluded from deletion in v1.';
  static String storageLogsRow(Object? p1, Object? p2, Object? p3) => 'events: ${p1} (${p2}) — errors: ${p3}';
  static const String storageLogsSection = 'Logs';
  static const String storageManagerOnly = 'Cleanup is manager-only (domain guard)';
  static const String storageNoCongestion = 'No congestion — usage is under the warning threshold (80% of the ceiling) so no deletion is proposed.';
  static const String storageNoTemp = 'No files';
  static String storageOverThreshold(Object? p1, Object? p2) => 'Usage is over the warning threshold — it proposes deleting ${p1} snapshot(s) (${p2} freed) while keeping the floor — a display before execution, with no silent deletion.';
  static const String storagePerItemNote = 'Per-snapshot actions (verify/restore/export/delete) live in the backups catalog — this section is an overview.';
  static String storagePreRestoreRow(Object? p1, Object? p2) => 'Pre-restore snapshots: ${p1} (${p2})';
  static const String storageProceed = 'Proceed';
  static String storageProposeBody(Object? p1, Object? p2) => 'Deleting ${p1} snapshot(s) (${p2} freed) is proposed — the oldest of the rotatable, with the floor (the last snapshot of each type) kept:';
  static String storageSchemaNote(Object? p1) => 'Database schema ${p1} — storage management v1';
  static const String storageShowProposal = 'Show the deletion proposal';
  static const String storageSmartClean = 'Smart cleanup';
  static String storageSmartCleanDone(Object? p1) => '${p1} snapshot(s) deleted by smart cleanup';
  static const String storageSmartCleanTitle = 'Smart cleanup — delete proposal';
  static const String storageTempNote = 'Transient path markers (.tmp/.restoring)';
  static const String storageCleanupUnavailable = 'The backup store is unreachable right now — close and reopen the screen';
  static const String storagePreencSection = 'Unencrypted copies (pre-encryption)';
  static const String storagePreencNone = 'No unencrypted copies present';
  static String storagePreencRow(Object? p1, Object? p2) => '${p1} file(s) — ${p2}';
  static const String storagePreencNote = 'The original database snapshot from before encryption was enabled, kept for safety — deleted only by the manager with double confirmation, after which your data stays encrypted only';
  static const String storagePreencDeleteAction = 'Delete unencrypted copies';
  static String storagePreencDeleteListIntro(Object? p1, Object? p2) => 'The following ${p1} file(s) (${p2}) will be permanently deleted — they are your last unencrypted original from before encryption:';
  static String storagePreencDeleteFinal(Object? p1) => 'Permanently delete ${p1} unencrypted file(s)? Your data stays encrypted only';
  static String storagePreencDeleteDone(Object? p1) => 'Deleted ${p1} unencrypted file(s)';
  static const String storageTempCleanAction = 'Clean old temp files';
  static String storageTempCleanListIntro(Object? p1, Object? p2) => 'Temp files older than one hour (${p1} — ${p2}) will be deleted — newer ones may belong to a running job and are left alone';
  static String storageTempCleanDone(Object? p1) => 'Cleaned ${p1} temp file(s)';
  static const String storageTempCleanNoneOld = 'No temp files older than an hour — everything present belongs to a running job and is left alone';

  static String storageTempRow(Object? p1, Object? p2) => '${p1} file(s) — ${p2}';
  static const String storageTempSection = 'Temporary files';
  static const String storageTitle = 'Storage management';
  static String storageTypeRow(Object? p1, Object? p2, Object? p3) => '${p1} snapshot(s) — ${p2} of ${p3}';
  static const String syncArchivingNote = 'A full encrypted snapshot uploads automatically daily when connectivity exists, keeping the last 30 — deletion happens after the new one succeeds and is verified so there is no cloud gap, and whatever ascends is opened by the same existing restore gate.';
  static const String syncAwaitingUse = 'Awaiting use';
  static String syncByOf(Object? p1) => ' by ${p1}';
  static const String syncCloudArchiving = 'Periodic cloud archiving';
  static String syncCodesStoreBroken(Object? p1) => 'The codes store is corrupt and will not run: ${p1}';
  static String syncConsumedBy(Object? p1) => 'consumed${p1}';
  static const String syncDeviceActive = 'Active';
  static String syncDeviceId(Object? p1) => 'Id: ${p1}';
  static const String syncDeviceLog = 'Device log';
  static const String syncDeviceRevoked = 'Revoked';
  static String syncDevicesStoreBroken(Object? p1) => 'The devices store is corrupt and will not run: ${p1}';
  static const String syncDueWaiting = 'Due: waiting for connectivity — its absence is a documented deferral per F-137, not rejection or silence';
  static const String syncExpired = 'Expired';
  static const String syncIntro = 'The join code, device log, and periodic cloud archiving — membership windows M-32/M-33 and archiving M-31.';
  static const String syncHonestLimitBanner = 'This screen today manages the device log and join codes locally — actual data sync between devices and cloud upload are not connected yet; both get configured at the first live server with written authorization.';

  static const String syncIssueCode = 'Issue code';
  static const String syncIssueCodeNote = 'The manager generates it from a trusted device — single use and 24-hour validity in XXXX-XXXX form with no confusables (no 0/O and no 1/I/L).';
  static String syncIssuedExpires(Object? p1, Object? p2) => 'Issued ${p1} — expires ${p2}';
  static const String syncJoinAction = 'Register device';
  static const String syncJoinCodeField = 'Code';
  static const String syncJoinDeviceField = 'Joining device ID';
  static String syncJoinDone(Object? p1) => 'Device "${p1}" joined';
  static String syncJoinDoneWithPrefix(Object? p1, Object? p2) => 'Device "${p1}" joined with numbering prefix ${p2}';
  static const String syncJoinCodeSection = 'Join code';
  static String syncJoinedAt(Object? p1) => 'joined ${p1}';
  static String syncLastAttemptOf(Object? p1) => 'Last attempt: ${p1}';
  static String syncLastErrorOf(Object? p1) => 'Last error: ${p1}';
  static const String syncLastSuccessNone = 'Last success: no archiving yet';
  static String syncLastSuccessOf(Object? p1) => 'Last success: ${p1}';
  static String syncNewCode(Object? p1) => 'New join code: ${p1} — valid 24 hours, single use';
  static const String syncNoCodeIssuance = 'No code issuance';
  // s492 (SW-1/SW-3): masked code for non-managers and action failure note.
  static const String syncCodeMasked = '•••• (secret — managers only)';
  static const String syncNewCodeTitle = 'New join code';
  static const String syncJoinCodeSecretNote = 'One-time code for a single device within 24 hours — copy it now, it will not be shown again';
  static String syncActionFailedOf(Object? p1) => 'The action could not complete: $p1';
  static const String syncNoCodesYet = 'No codes issued yet.';
  static const String syncNoDevicesYet = 'No devices registered yet.';
  static const String syncNoProvider = 'Provider: none configured yet — the adapter is ready and configuration happens at the first live server with written authorization';
  static String syncNumberingPrefix(Object? p1) => 'Numbering prefix: ${p1}';
  static String syncPrefixOf(Object? p1) => 'prefix ${p1}';
  static const String syncReTrust = 'Re-trust';
  static const String syncRevokeAction = 'Revoke';
  static const String syncRevokeNote = 'Revocation flips state immediately without deletion — every device history stays forever, re-trusting is an explicit manager decision, and the "wipe on first connect" option is on revoked devices only.';
  static const String syncRevokeReason = 'Reason (optional)';
  static String syncRevokeTitle(Object? p1) => 'Revoke device "${p1}"';
  static String syncRevokedAt(Object? p1, Object? p2) => 'revoked ${p1}${p2}';
  static const String syncRoleManager = 'Manager — all units';
  static String syncRoleOf(Object? p1) => 'Role: ${p1}';
  static const String syncThisDevice = 'This device';
  static const String syncTitle = 'Group work and sync';
  static const String syncUploadNeedsProvider = 'Actual upload requires a configured sync provider — no button claiming an upload that does not happen (the honest D-6 limit).';
  static const String syncWipeOnConnect = 'Wipe on first connect';
  static const String syncWipeOnConnectOn = 'Wipe on first connect enabled';
  static const String themeDark = 'Dark';
  static const String themeLight = 'Light';
  static const String themeSystem = 'System (follows device)';
  static String transfersAvailableOf(Object? p1) => 'Available at source: ${p1}';
  static String transfersPostedDone(Object? p1) => 'Transfer ${p1} posted — and both parties\' balances update immediately';
  static const String transfersQtyPositive = 'The quantity must be positive in the base unit';
  static const String transfersRecentList = 'Recent transfers';
  static String transfersRowSummary(Object? p1, Object? p2, Object? p3) => '${p1} — ${p2} item(s) — value ${p3}';
  static const String transfersSameWarehouse = 'Transfer from a warehouse to itself is rejected — two different warehouses';
  static const String transfersServiceRejected = 'The item is a service with no stock — transfer is for goods only';
  static const String transfersTitle = 'Transfer between two warehouses';
  static const String unitGroupsAddGroup = 'Add group';
  static const String unitGroupsAddLevel = 'Add level';
  static const String unitGroupsBoxLevel = 'box';
  static const String unitGroupsCardTitle = 'Packing group card';
  static const String unitGroupsCartonLevel = 'carton';
  static const String unitGroupsEmptyHint = 'No groups yet — add a packing group';
  static const String unitGroupsFactorCol = 'Factor';
  static String unitGroupsFactorDuplicated(Object? p1) => 'The factor ${p1} repeats — two units of one size inside the group is rejected';
  static String unitGroupsFactorInvalid(Object? p1, Object? p2) => 'Level ${p1} factor is a whole number ≥2 — "${p2}" is not accepted';
  static const String unitGroupsFactorsFrozenSuffix = ' · factors frozen after movements';
  static const String unitGroupsFrozenNote = 'Factors freeze once movements exist on the group\'s items — and the only path is adding a new unit';
  static String unitGroupsLevelNameField(Object? p1) => 'Level ${p1} name';
  static String unitGroupsLevelNameRequired(Object? p1) => 'Level ${p1} name is mandatory';
  static const String unitGroupsLevelsNote = 'Levels sit above the base unit';
  static String unitGroupsNameDuplicated(Object? p1) => 'The name "${p1}" repeats inside the group';
  static const String unitGroupsNameField = 'Group name *';
  static String unitGroupsNameMatchesExisting(Object? p1) => 'The name exactly matches an existing group: ${p1} — choose another name';
  static const String unitGroupsNameRequired = 'Group name is mandatory';
  static const String unitGroupsNeedsLevel = 'The group has no levels — add at least one packing level';
  static const String unitGroupsNewTitle = 'New packing group';
  static const String unitGroupsNoLevels = 'No levels';
  static const String unitGroupsRemoveRow = 'Remove row';
  static const String unitGroupsTemplatesNote = 'The templates are suggestions, not exclusive: edit or add as you wish — and the factor is a whole number ≥2 toward the base unit (a piece = 1 by itself)';
  static const String unitGroupsTitle = 'Packing groups';
  static const String usersConfirmMismatch = 'The confirmation does not match the password';
  static const String usersConfirmPassword = 'Confirm password';
  static const String usersCreateAction = 'Create user';
  static String usersCreateRejected(Object? p1, Object? p2) => 'Creation rejected: ${p1}${p2}';
  static String usersCreatedDone(Object? p1) => 'User created: ${p1}';
  static const String usersDisableAction = 'Disable user';
  static String usersDisableRejected(Object? p1, Object? p2) => 'Disabling rejected: ${p1}${p2}';
  static String usersDisabledDone(Object? p1) => 'User disabled: ${p1}';
  static const String usersDisplayName = 'Display name';
  static const String usersEnableAction = 'Enable user';
  static String usersEnabledDone(Object? p1) => 'User enabled: ${p1}';
  static const String usersFieldsRequired = 'Name, login, and password are mandatory — no emptiness';
  static const String usersInitialPassword = 'Initial password';
  static String usersIntroNote(Object? p1) => 'A new user is born with no permission in role "${p1}" and is required to change the password at first session — and roles are assigned from the Roles section in this screen (S397: one screen after the merge). The current session is not disabled by its own hand, the last active user is not disabled, and a user with full units is not touched by a hand without full units.';
  static const String usersLoginName = 'Login name';
  static const String usersResetPasswordTitle = 'Reset password';
  static const String usersResetPasswordAction = 'Reset';
  static const String usersResetPasswordField = 'New password';
  static const String usersResetPasswordConfirmField = 'Confirm password';
  static const String usersResetPasswordNote = 'The user must change it at next sign-in';
  static const String usersResetPasswordMismatch = 'Confirmation does not match the new password';
  static String usersResetPasswordDone(Object? p1) => 'Password reset for ${p1} — to be changed at next sign-in';
  static const String usersMustChangeSuffix = ' — required to change the password';
  static String usersNewRoleNote(Object? p1) => 'Born with no permission in role "${p1}" and required to change the password at first session — and the role is assigned later from the Roles section in this screen (S397: after the merge).';
  static const String usersNewTitle = 'New user';
  static String usersRowLine(Object? p1, Object? p2, Object? p3, Object? p4) => 'login: ${p1} · role: ${p2}${p3}${p4}';
  static String vouchersAdjustmentLine(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '${p1} · ${p2} · ${p3} · reason: ${p4} · ${p5}';
  static const String vouchersAdjustmentTitle = 'Cashbox adjustment';
  static const String vouchersAdjustmentsEmptyHint = 'No adjustments yet — add the first one with "New adjustment"';
  static const String vouchersAdjustmentsCount = 'Cash adjustment count';
  static const String vouchersAdjustmentsLog = 'Cash adjustment log';
  static String vouchersAgentRoleNote(Object? p1) => 'In the "${p1}" role: the collection is saved pending in "collections in transit" — posted at save time to the in-transit account and clearing the customer\'s balance, and it neither enters cash nor gets its number until approved and handed over by the authorized owner.';
  static String vouchersAgoDays(Object? p1) => '${p1} days ago';
  static String vouchersAgoDaysPlural(Object? p1) => '${p1} days ago';
  static const String vouchersAgoOneDay = 'one day ago';
  static const String vouchersAgoTwoDays = 'two days ago';
  static const String vouchersAgoUnderDay = 'less than a day ago';
  static const String vouchersAllStatuses = 'All statuses';
  static const String vouchersAmountLabel = 'Amount';
  static String vouchersAppliedAndSurplus(Object? p1, Object? p2) => 'Applied ${p1} — surplus (advance balance) ${p2}';
  static const String vouchersAppliedLabel = 'Applied';
  static const String vouchersApproveAndHand = 'Approve and hand over';
  static String vouchersApproveBody(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} with amount ${p2} ${p3}.\nApproval moves the amount into cashbox "${p4}" and grants the voucher its final number — no return afterwards except by a reversing document.';
  static const String vouchersApproveTitle = 'Approve the collection and hand it to the cashbox?';
  static const String vouchersApproveToCashbox = 'Approve and hand to cashbox';
  static const String vouchersApprovedDone = 'Collection approved and handed to the cashbox';
  static String vouchersApprovedNumber(Object? p1) => 'Approved and handed over with number ${p1}';
  static const String vouchersAutoMatchHint = 'Automatic matching by age';
  static String vouchersBalanceNow(Object? p1, Object? p2) => 'Current balance: ${p1} ${p2}';
  static const String vouchersCashboxCurrencyNote = 'Cashbox — its voucher works in its currency';
  static const String vouchersCashboxLabel = 'Cashbox';
  // س318 (د8 — D-321): قسم القصر «تحصيلاتي» بورقة قمع السندات.
  static const String vouchersCollectorLabel = 'Collector';
  static const String vouchersCount = 'Voucher count';
  static String vouchersCurrentAccountBalance(Object? p1) => 'Running account balance: ${p1}';
  static String vouchersCustodyCeiling(Object? p1, Object? p2) => 'Custody ceiling ${p1} — available for a new collection ${p2}';
  static String vouchersCustodyOverCeiling(Object? p1, Object? p2) => 'Your current custody ${p1} is over the ceiling ${p2} — hand over your collections first';
  static String vouchersCustodySlices(Object? p1) => 'Custody slices: ${p1}';
  static const String vouchersDescriptionLabel = 'Description';
  static const String vouchersDifferenceDirection = 'Difference direction (shortage or surplus — to 57)';
  static const String vouchersDifferenceLabel = 'Difference value';
  static const String vouchersDifferenceReason = 'Difference reason (mandatory — documented with the document)';
  static const String vouchersDirectAccount = 'Direct account (311 deposits — 321 drawings — 54x expenses)';
  static const String vouchersEmptyHint = 'No vouchers yet — add the first one with "New voucher"';
  // س400 (ب-1): فراغات النطاقات الثلاثة.
  static const String vouchersReceiptsEmptyHint = 'No receipt vouchers yet — add the first with "New receipt voucher"';
  static const String vouchersPaymentsEmptyHint = 'No payment vouchers yet — add the first with "New payment voucher"';
  static const String vouchersExpensesEmptyHint = 'No expense vouchers yet — add the first with "New expense voucher"';
  static String vouchersEqualsInBase(Object? p1, Object? p2) => 'equals ${p1} ${p2} in base';
  static const String vouchersFromCashbox = 'From cashbox';
  static const String vouchersFromCashboxSender = 'From cashbox (sender)';
  static String vouchersGroupHeader(Object? p1, Object? p2, Object? p3) => '${p1} — ${p2} collections totaling ${p3}';
  static const String vouchersInTransitTitle = 'Collections in transit — agents\' custody';
  static const String vouchersLeavePending = 'Leave it pending';
  static const String vouchersLog = 'Voucher log';
  // س400 (ب-1): سجلات النطاقات الثلاثة.
  static const String vouchersReceiptsLog = 'Receipts log';
  static const String vouchersPaymentsLog = 'Payments log';
  static const String vouchersExpensesLog = 'Expenses log';
  static const String vouchersMyCollections = 'My collections';
  static const String vouchersNewAdjustment = 'New adjustment';
  // س400 (ب-1): أزرار الأبواب الثلاثة (خريطة الأزرار المعتمدة س393).
  static const String vouchersNewReceiptVoucher = 'New receipt voucher';
  static const String vouchersNewPaymentVoucher = 'New payment voucher';
  static const String vouchersNewExpenseVoucher = 'New expense voucher';
  static const String vouchersNewTransfer = 'New transfer';
  static const String vouchersNoBalance = 'No outstanding balance yet';
  static const String vouchersNoOpenInvoices = 'No open invoices for this party in the cashbox currency — the whole amount is an "advance balance"';
  static const String vouchersNoPending = 'No pending collections now';
  static const String vouchersNoteOptional = 'Description (optional)';
  static String vouchersOldestSuffix(Object? p1) => ' — oldest ${p1}';
  static String vouchersOverCeilingSuffix(Object? p1) => ' — over the ceiling by ${p1}';
  static String vouchersPartyBalanceLine(Object? p1, Object? p2, Object? p3) => '${p1} — remaining ${p2} (${p3})';
  static const String vouchersPartyCustomer = 'Customer (collecting on customer receivables)';
  static const String vouchersPartyKind = 'Counterparty (party or non-party)';
  static const String vouchersPartyKindDirect = 'Non-party — direct account';
  static const String vouchersPartyKindParty = 'Party';
  static const String vouchersPartyLabel = 'Counterparty';
  static const String vouchersPartySupplier = 'Supplier (paying from supplier payables)';
  static const String vouchersPendingInTransit = 'Pending — in transit';
  static const String vouchersPosted = 'Posted';
  static const String vouchersPrintOrPdf = 'Print / PDF';
  static const String vouchersRateSnapshotHint =
      'Exchange rate snapshot (e.g. 15000 means 1 USD = 15,000 SYP)';
  static const String vouchersReasonLabel = 'Reason';
  static const String vouchersRejectAndReverse = 'Reject and reverse the entry';
  static String vouchersRejectBody(Object? p1, Object? p2, Object? p3) => '${p1} with amount ${p2} ${p3}.\nRejection posts the exact reverse of the in-transit entry, restoring the customer\'s balance to what it was before the hold — and a rejected one can only be followed by a new collection.';
  static const String vouchersRejectTitle = 'Reject the pending collection?';
  static const String vouchersRejectedDone = 'Collection rejected and the in-transit entry reversed';
  static const String vouchersSaveAndPost = 'Save and post';
  static const String vouchersMultiEntry = 'Multi-entry';
  static const String vouchersChainTitle = 'Voucher chain';
  static const String chainAddLine = 'Add line';
  static const String chainRemoveLine = 'Remove line';
  static String chainLineLabel(Object? p1) => 'Line ${p1}';
  static const String chainSaveLabel = 'Review and post the chain';
  static const String chainLiveTotalLabel = 'Live total';
  static String chainLiveTotalOf(Object? p1) => 'Live total: ${p1}';
  static const String chainNoLiveLines = 'No lines entered yet — add at least one line';
  static String chainLinePickParty(Object? p1) => 'Line ${p1}: pick the party';
  static String chainLinePickAccount(Object? p1) => 'Line ${p1}: pick the account';
  static String chainLineAmount(Object? p1) => 'Line ${p1}: the amount must be greater than zero';
  static const String chainReviewTitle = 'Chain review';
  static String chainReviewCount(Object? p1) => 'Count: ${p1}';
  static String chainReviewTotal(Object? p1) => 'Total: ${p1}';
  static String chainReviewBox(Object? p1) => 'Cash box: ${p1}';
  static String chainReviewBalance(Object? p1) => 'Cash box balance now: ${p1}';
  static const String chainReviewPost = 'Post the chain';
  static String chainSuccess(Object? p1, Object? p2, Object? p3) => 'Chain posted (${p1} vouchers): numbers from ${p2} to ${p3}';
  static const String chainDraftTitle = 'Saved session';
  static const String chainDraftPrompt = 'Resume the saved session or delete it';
  static const String chainDraftResume = 'Resume the saved session';
  static const String chainDraftDiscard = 'Delete it and start over';
  static const String chainGateHeld = 'Multi-entry is the direct posting path — your role saves receipts held for approval, one voucher at a time';
  static const String chainErrEmpty = 'The chain has no lines';
  static String chainErrShared(Object? p1) => 'Line ${p1} breaks the chain shared values (kind, date, box, currency, or rate snapshot)';
  static String chainErrInsufficient(Object? p1, Object? p2) => 'Cash box balance ${p1} does not cover the chain total ${p2} — no posting beyond what it covers';
  // س404 (ب-3): سلسلة التحويلات وكشف السلسلة — المفاتيح الجديدة.
  static const String transfersMultiEntry = 'Multi-entry';
  static const String transfersChainTitle = 'Transfer chain';
  static String transfersChainLinePickBox(Object? p1) => 'Line ${p1}: pick the receiving box';
  static String transfersChainErrShared(Object? p1) => 'Line ${p1} breaks the chain shared values (date, source box, currency, or rate snapshot)';
  static String transfersChainErrInsufficient(Object? p1, Object? p2) => 'Source box balance ${p1} does not cover the chain total ${p2} — no posting beyond what it covers';
  static String transfersChainSuccess(Object? p1, Object? p2, Object? p3) => 'Chain posted (${p1} transfers): numbers from ${p2} to ${p3}';
  static const String chainStatementAction = 'Print chain statement';
  static const String chainLogTitle = 'Voucher chain statement';
  static const String chainLogCount = 'Chain voucher count';
  static const String chainLogTotal = 'Chain total';
  static const String transfersChainLogTitle = 'Transfer chain statement';
  static const String transfersChainLogCount = 'Chain transfer count';
  // س405 (ب-4 — قوالب السندات): الثلاثية بكل نوع «من قالب» وإدارة
  // القوالب وخيار حفظ المبلغ الصريح — المفاتيح الجديدة.
  static const String vouchersFromTemplate = 'From template';
  static const String transfersFromTemplate = 'From template';
  static const String templatesManageTitle = 'Templates';
  static const String templatesNewTemplate = 'New template';
  static const String templatesEmptyHint = 'No templates yet — create the first one with "New template"';
  static const String templatesPickTitle = 'Pick a template';
  static const String templatesPickEmpty = 'No templates for this door yet — create one from "Templates"';
  static const String templateNameLabel = 'Template name';
  static const String templateDoorLabel = 'Template door';
  static const String templateDoorReceipts = 'Receipts';
  static const String templateDoorPayments = 'Payments';
  static const String templateDoorExpenses = 'Expenses';
  static const String templateDoorTransfers = 'Transfers';
  static const String templateBoxLabel = 'Cash box';
  static const String templateSourceBoxLabel = 'Source cash box';
  static const String templateDestBoxLabel = 'Receiving cash box';
  static const String templatePartyLabel = 'Party';
  static const String templateAccountLabel = 'Direct account';
  static const String templateNoteLabel = 'Note (optional)';
  static const String templateSaveAmount = 'Save amount in template';
  static const String templateAmountLabel = 'Amount';
  static const String templateSaveBtn = 'Save template';
  static const String templateEditTitle = 'Edit template';
  static String templateDeleteConfirm(Object? p1) => 'Delete template "${p1}"?';
  static const String templateDeleteBody = 'Deleting removes it from its picker — vouchers it created are untouched.';
  static const String templateDeleteAction = 'Delete';
  static const String templateDeletedMsg = 'Template deleted';
  static const String templatesSavedMsg = 'Template saved';
  static const String tplErrNameEmpty = 'Template name is required';
  static const String tplErrBoxMissing = 'Pick the cash box';
  static const String tplErrPartyMissing = 'Pick the party';
  static const String tplErrAccountMissing = 'Pick the direct account';
  static const String tplErrDestBoxMissing = 'Pick the receiving cash box';
  static const String tplErrSameBox = 'The receiving box is the source itself — pick a different box';
  static const String tplErrAmountInvalid = 'The saved amount must be greater than zero';
  static const String tplErrNotFound = 'Template not found — it may have been deleted on another device';
  static const String vouchersSaveForApproval = 'Save and send for approval';
  static const String vouchersShareAdjustment = 'Share adjustment';
  static const String vouchersShareTransfer = 'Share transfer';
  static const String vouchersShareVoucher = 'Share voucher';
  static const String vouchersStatusLabel = 'Status';
  static const String vouchersToCashbox = 'To cashbox';
  // s440 (cross-currency transfer — owner's four-point approval, FX item 1):
  // the received leg with its full tongue.
  static String vouchersTransferSentAmountLabel(Object? code) =>
      'Sent amount (${code})';
  static String vouchersTransferReceivedAmountLabel(Object? code) =>
      'Received amount (${code})';
  static String vouchersTransferToRateHint(Object? code) =>
      'Received-leg rate for ${code} (e.g. 15000 means 1 ${code} in base)';
  static String vouchersTransferFxDiffGain(Object? amount) =>
      'Exchange difference: gain ${amount} posted to FX gains (44)';
  static String vouchersTransferFxDiffLoss(Object? amount) =>
      'Exchange difference: loss ${amount} posted to FX losses (55)';
  static const String vouchersToCashboxReceiver = 'To cashbox (receiver)';
  static String vouchersTransferLine(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} · from ${p2} · to ${p3} · ${p4}';
  static const String vouchersTransferTitle = 'Transfer between cashboxes';
  static const String vouchersTransfersEmptyHint = 'No transfers yet — add the first one with "New transfer"';
  static const String vouchersTransfersCount = 'Box transfer count';
  static const String vouchersTransfersLog = 'Box transfer log';
  static const String vouchersTypeLabel = 'Type';
  static const String vouchersTypeOfVoucher = 'Voucher type';
  static String vouchersUnderCeilingSuffix(Object? p1) => ' — ${p1} available under the ceiling';
  static const String vouchersUnknownParty = 'Unknown';
  static String vouchersWeAreOwed(Object? p1) => 'they owe us ${p1}';
  static String vouchersWeOwe(Object? p1) => 'we owe them ${p1}';
  static const String warehousesActiveNote = 'Active — appears in input choices';
  static const String warehousesConsolidate = 'Consolidate';
  static const String warehousesCreateAction = 'Create';
  static String warehousesCreatedDone(Object? p1) => 'Warehouse "${p1}" created';
  static const String warehousesDisableAction = 'Disable';
  static String warehousesDisableBody(Object? p1) => 'Warehouse "${p1}" will be disabled and disappear from input choices — and disabling is safe only with a zero balance, and never a deletion';
  static const String warehousesDisableTitle = 'Disable the warehouse?';
  static String warehousesDisabledDone(Object? p1) => 'Warehouse "${p1}" disabled';
  static const String warehousesDisabledNote = 'Disabled — does not appear in input choices';
  static String warehousesEnabledDone(Object? p1) => 'Warehouse "${p1}" enabled';
  static String warehousesDisableOpenCounts(Object? p1, Object? p2) =>
      'Warehouse «${p1}» has ${p2} open count session(s) — settle them first '
      '(post or cancel); the engine rejects deactivation to avoid trapping '
      'them';
  static const String warehousesIdPositive = 'Warehouse id must be positive';
  static const String warehousesNameField = 'Warehouse name';
  static const String warehousesNewNameField = 'New name';
  static const String warehousesNewTitle = 'New warehouse';
  static const String warehousesNoTransfers = 'No transfers yet — start with a transfer between two warehouses';
  static String warehousesQtyValueLine(Object? p1, Object? p2) => 'Quantity ${p1} — value ${p2}';
  static const String warehousesRenameAction = 'Rename';
  static String warehousesRenameTitle(Object? p1) => 'Rename "${p1}"';
  static String warehousesRenamedDone(Object? p1) => 'Warehouse renamed to "${p1}"';
  static const String warehousesStockCount = 'Stock counting';
  static const String warehousesStockInPermit = 'Stock-in permit';
  static const String warehousesStockOutPermit = 'Stock-out permit';
  static const String warehousesTitle = 'Warehouses';
  static const String warehousesTransferDetails = 'Transfer details';
  static String warehousesTransferOf(Object? p1) => 'Transfer ${p1}';
  static String warehousesTransferSummary(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} — ${p2} item(s) — quantity ${p3} — value ${p4}';
  static const String warehousesTransfersLog = 'Transfers log';

  // ===== س272 — unified search and picking wave (D-283..D-288) =====
  static const String searchOrderSettingTitle = 'Search result order';
  static const String searchOrderClosest = 'Closest match';
  static const String searchOrderName = 'Name (alphabetical)';
  static const String searchOrderNumber = 'Number';
  static const String adoptLastPriceTitle = 'Adopt last price with party';
  static const String paymentMethodLabel = 'Payment method';
  static const String viewAllResults = 'View all';
  static const String vaultKeyLost = 'The database encryption key is missing from this device secure storage — a new key is never generated over an existing encrypted database.\nYour data files are intact: restore the latest backup (it unlocks with the printed recovery code) or contact support.';
  static String createItemAsNew(Object? p1) => 'Create “${p1}” as a new item';
  static String createPartyAsNew(Object? p1) => 'Create “${p1}” as a new party';
  static const String itemPickerTitle = 'Choose items';
  static const String partyPickerTitle = 'Choose party';
  static const String partyFilterSectionTitle = 'Party';
  static const String priceHistoryCaption = 'Prices with this party (newest first)';
  static const String requiredFieldsNote = '* Required fields';
  static String saveFailedWith(Object? p1) => 'Save failed: ${p1}';
  static String moreErrorsCount(Object? p1) => ' (+${p1} more)';
  static const String multiItemPick = 'Choose multiple items';

  // ===== س273 — interface fixes (D-289..D-292) =====
  static const String dateFormatHint = 'YYYY-MM-DD';
  static const String orderDateLabel = 'Order date';
  static const String itemsPurchasePriceLabel = 'Purchase price (SYP)';
  static const String itemsSalePriceLabel = 'Sale price (SYP)';
  static const String itemsPriceCurrencyNote = 'Prices are in the default Syrian pound — changing it opens with the currencies batch';
  static const String addSelectedOne = 'Add selected — 1 item';
  static const String addSelectedTwo = 'Add selected — 2 items';
  static String addSelectedFew(Object? p1) => 'Add selected — ${p1} items';
  static String addSelectedMany(Object? p1) => 'Add selected — ${p1} items';

  // ===== s274 — executing the five-point discussion session (D-293..D-295) =====
  static const String displayDensityTitle = 'Display density';
  static const String densityCompact = 'Compact';
  static const String densityBalanced = 'Balanced';
  static const String densityComfortable = 'Comfortable';

  // ===== s276 — four profit figures and discount-mode buttons in its line (D-300/D-301) =====
  static const String lineProfitCaption = 'Estimated line profit';
  static const String invoiceProfitCaption = 'Estimated invoice profit';
  static const String profitBasisAverageLabel = 'Average cost';
  static const String profitBasisLastPurchaseLabel = 'Last purchase';
  static const String profitBasisHighestPurchaseLabel = 'Highest purchase';
  static const String profitBasisLowestPurchaseLabel = 'Lowest purchase';
  static String profitByBasisRow(Object? basis, Object? amount, Object? pct) =>
      'By ${basis}: ${amount} SYP - ${pct}%';
  static String profitByBasisAmountOnly(Object? basis, Object? amount) =>
      'By ${basis}: ${amount} SYP';

  // ===== س299 — الموجة 5: شل سطح المكتب المزدوج (D-255 — docs/20 §5) =====
  static const String desktopShellPickInvoice =
      'Select an invoice from the list to show its details in the shell panel';
  static const String desktopShellPickOrder =
      'Select an order from the list to show its details in the shell panel';
  static const String desktopShellPickQuotation =
      'Select a quotation from the list to show its details in the shell panel';
  static const String desktopShellPickVoucher =
      'Select a voucher from the list to show its details in the shell panel';
  // س338: لسان فراغ كل عائلة بتبويبها النشط — كان لسان السندات وحده
  // يُعرض للثلاثة قبل أول اختيار.
  static const String desktopShellPickTransfer =
      'Select a transfer from the list to show its details in the shell panel';
  static const String desktopShellPickAdjustment =
      'Select an adjustment from the list to show its details in the shell panel';

  // ===== س329 — مسار التجربة الموحد الدفعة 3: شل الأطراف والأصناف =====
  static const String desktopShellPickParty =
      'Select a party from the list to show its card in the shell panel';
  static const String desktopShellPickItem =
      'Select an item from the list to show its card in the shell panel';

  // ===== س330 — مسار التجربة الموحد الدفعة 4: الجداول الصغيرة والخياران أعلى البطاقة =====
  static const String desktopShellPickAccount =
      'Select a leaf account from the chart to show its statement in the shell panel';
  static const String desktopShellPickUnitGroup =
      'Select a packing group from the list to show its card in the shell panel';
  static const String partyCardViewTab = 'Account card';
  static const String partyStatementViewTab = 'Account statement';
  static const String itemViewCardTab = 'Item card';
  static const String itemViewMovesTab = 'Item movement';
  static String assemblyDetailsOf(Object? p1) => 'Assembly ${p1} details';

  // ===== س358 — ن-75: عكس التحويل/التجميع والإغلاق الجزئي للأمر =====
  static String assemblyReversalDetailsOf(Object? p1) =>
      'Reversal of assembly ${p1} — output disassembled, components returned';
  static String assemblyReversalRowMark(Object? p1) => 'Reversal: ${p1}';
  static const String assemblyReverseAction = 'Reverse assembly';
  static String assemblyReverseBody(Object? p1) =>
      'Assembly ${p1} will be undone: the ready output leaves stock and its components return — a new document at today’s date, the original untouched.';
  static String assemblyReverseDone(Object? p1) =>
      'The assembly reversal was created with number ${p1} — output disassembled and components returned';
  static const String assemblyReverseTitle = 'Reverse assembly';
  static const String ordersPartialCloseAction = 'Partial close';
  static String ordersPartialCloseBody(Object? p1) =>
      '${p1} will be closed with its remainder explicitly waived: what was executed stays with its invoices, and what was not will no longer hang open — this is a final waiver of the remainder.';
  static const String ordersPartialCloseDone =
      'The order was partially closed — the remainder is waived';
  static const String ordersPartialCloseNothingFulfilled =
      'No partial close for an order with nothing executed — cancel it instead';
  static const String ordersPartialCloseTitle = 'Partial close';
  static const String transfersReverseAction = 'Reverse transfer';
  static String transfersReverseBody(Object? p1) =>
      'A new transfer will be created in the opposite direction (from the receiving to the sending warehouse) with the same lines of transfer ${p1}, posted at today’s date — the reversal is a new document and the original is untouched.';
  static String transfersReverseDone(Object? p1) =>
      'The reverse transfer was created with number ${p1} — the original remains on record';
  static const String transfersReverseTitle = 'Reverse transfer';

  // ===== س303 — الموجة 6 الدفعة 3: آلية الكلفة المشتقة (D-310/D-312) =====
  static const String costMechanismCardTitle =
      'Derived cost & its mechanism';
  static const String costMechanismSettingLabel = 'Cost mechanism';
  static const String derivedCostFieldLabel = 'Derived cost';
  static const String derivedCostFieldHint =
      'Derived live from purchase invoices by the settings mechanism — not entered manually';
  static const String derivedCostUnknown = 'No purchase history';
  static String derivedCostByMechanism(Object? mechanism) =>
      'By ${mechanism}';
  static String profitActiveMechanismNote(Object? mechanism) =>
      'Active mechanism from settings: ${mechanism}';
  // ===== س304 — Wave 6 batch 3/b: Tax with its single main account (D-304..D-307/D-314) =====
  static const String taxSettingsSectionTitle = 'Tax';
  static const String taxRatesCardTitle = 'Tax rates';
  static const String taxRatesEmpty = 'No rates defined yet — add your first one';
  static const String taxRateNameLabel = 'Rate name';
  static const String taxRateValueLabel = 'Rate %';
  static const String taxAddRateButton = 'Add rate';
  static const String taxEditRateTooltip = 'Edit rate';
  static const String taxDeactivateRateTooltip = 'Deactivate rate';
  static const String taxActivateRateTooltip = 'Activate rate';
  static const String taxRateInvalid = 'Name is required; rate between 0 and 100';
  static const String taxRateDuplicateName = 'Rate name already saved';
  static const String taxDefaultRateLabel = 'Establishment default';
  static const String taxNoDefault = 'No default';
  static const String itemTaxRateLabel = 'Tax rate';
  static const String itemTaxFollowDefault = 'Establishment default';
  static const String lineTaxRateOptional = 'Line tax %';
  static const String taxLabel = 'Tax';
  static const String taxStatementTitle = 'Tax statement';
  static const String taxStatementDesc =
      'Rate breakdown by document kind and the single main account position';
  static const String taxStatementEmpty = 'No posted tax yet';
  static const String taxStatementKindLabel = 'Kind';
  static const String taxStatementRateLabel = 'Rate';
  static const String taxStatementBaseLabel = 'Taxable base';
  static const String taxStatementTaxLabel = 'Tax';
  static const String taxStatementCountLabel = 'Invoices';
  static const String taxStatementNetLabel = 'Net position';
  static const String taxStatementLedgerLabel =
      'Ledger balance of "Tax Payable"';
  static const String taxKindSale = 'Sale';
  static const String taxKindPurchase = 'Purchase';
  static const String taxKindSaleReturn = 'Sales return';
  static const String taxKindPurchaseReturn = 'Purchase return';
  static const String lineTaxSourceItem = 'From item override';
  static const String lineTaxSourceDefault = 'From establishment default';

  // ── س305 (Wave 6 batch 3/c — D-308): price tiers ──
  static const String priceTiersSettingsSectionTitle = 'Price tiers';
  static const String priceTiersCardTitle = 'Price tiers';
  static const String priceTiersEmpty = 'No tiers defined yet — add your first tier';
  static const String priceTierNameLabel = 'Tier name';
  static const String priceTierRateLabel = 'Rate of base price %';
  static const String priceTierAddButton = 'Add tier';
  static const String priceTierEditTooltip = 'Edit tier';
  static const String priceTierDeactivateTooltip = 'Deactivate tier';
  static const String priceTierActivateTooltip = 'Activate tier';
  static const String priceTierDefaultLabel = 'Default tier';
  static const String priceTierNoDefault = 'No default tier';
  static const String insertCommonSeedsButton = 'Insert common seeds';
  static const String priceTierDefaultBadge = 'Default';
  static const String priceTierRoundStepLabel = 'Rounding step';
  static const String priceTierRoundModeLabel = 'Rounding direction';
  static const String priceTierRoundModeNone = 'No rounding';
  static const String priceTierRoundModeNearest = 'Nearest';
  static const String priceTierRoundModeUp = 'Up';
  static const String priceTierRoundModeDown = 'Down';
  static const String itemTierPricesTitle = 'Tier prices';
  static const String itemTierPricesBody =
      'Each tier derives from the base price by its rate — an absolute '
      'override for this item is written in its place, blank derives';
  static const String itemTierDerivedFromBase = 'derived from base price';
  static const String itemTierOverrideLabel = 'Absolute override';
  static const String invoicePriceTierLabel = 'Pricing tier';
  static const String invoiceNoPriceTier = 'No tier — card price';
  static String linePriceSourceTier(Object? name) =>
      'From tier "${name}"';

  // ===== س331 — كشفا الصندوق والمستودع بلوحتي الشل (قرار المالك بس330) =====
  static const String desktopShellPickBox = 'Pick a box to view its statement';
  static const String desktopShellPickWarehouse =
      'Pick a warehouse to view its statement';
  static const String boxStatementTitle = 'Box statement';
  static String boxStatementOf(Object? p1) => 'Box statement — ${p1}';
  static const String boxStatementOpeningBalanceLabel = 'Opening balance';
  static const String boxStatementClosingLabel = 'Closing balance';
  static String boxStatementTotalsLine(Object? p1, Object? p2) =>
      'In ${p1} · Out ${p2}';
  static const String boxStatementNoEntries = 'No movements on this box';
  static const String boxStatementOpeningDoc = 'Opening';
  static const String boxStatementOrphanDoc = 'No document';
  static const String warehouseStatementTitle = 'Warehouse statement';
  static String warehouseStatementOf(Object? p1) => 'Warehouse statement — ${p1}';
  static const String warehouseStatementNoEntries =
      'No movements in this warehouse';
  static const String warehouseStatementStockValue = 'Stock value';
  static String warehouseStatementItemsWithStock(Object? p1) =>
      'Items with stock: ${p1}';
  static String warehouseStatementCountDoc(Object? p1) => 'Count no. ${p1}';
  static String warehouseStatementAssemblyDoc(Object? p1) => 'Assembly ${p1}';

  // ===== س339 — الذمم وأعمارها بلوحتي الشل (بأمر المالك «لننه خطوة الذمم وأعمارها») =====
  static const String desktopShellPickBalance =
      'Pick a party from the balances list to view its statement in the shell pane';
  static const String desktopShellPickAging =
      'Pick a party from the aging list to view its dues and open invoices in the shell pane';
  static String agingDetailTotalOf(Object? p1) => 'Open dues: ${p1}';
  static const String agingDetailBucketsLabel =
      'Distribution across aging buckets';
  static const String agingDetailInvoicesLabel = 'Open invoices';

  // ── س362: this round's batch — permanent vault warning (ن-44/س-أ3)
  // and the bulk price preview guard (س-ج2, approved fix) ──
  static const String homeVaultDowngradeWarning =
      'Device vault unavailable — backup protection fell back to the program key';
  static const String priceUpdateStaleTitle = 'Prices changed since the preview';
  static const String priceUpdateStaleBody =
      'Some item prices changed after the preview was built. Press "Preview" then execute again.';
  // ===== س369 — الموجة المجمّعة نقطة اللغة 3: المحرك مسودات مهيكلة والشل مفاتيح ثنائية =====
  // ── Consumption 1: module & sub-gate labels and role summary wording (were in the engine) ──
  static const String moduleLabelParties = 'Parties';
  static const String moduleLabelItems = 'Items';
  static const String moduleLabelUnits = 'Units & packing';
  static const String moduleLabelWarehouses = 'Warehouses';
  static const String moduleLabelInvoices = 'Invoices';
  static const String moduleLabelVouchers = 'Vouchers';
  static const String moduleLabelOrders = 'Purchase & sale orders';
  static const String moduleLabelReceivables = 'Receivables';
  static const String moduleLabelDelivery = 'Delivery tracking';
  static const String moduleLabelBoxes = 'Cash boxes and banks';
  static const String moduleLabelLedger = 'Chart of accounts';
  static const String moduleLabelCurrencies = 'Currencies and exchange rates';
  static const String moduleLabelRoles = 'Roles & permissions';
  static const String moduleLabelReports = 'Reports';
  static const String moduleLabelSync = 'Sync';
  static const String moduleLabelSettings = 'Settings';
  static const String moduleLabelBackup = 'Backup';
  static const String moduleLabelFollowups = 'Follow-ups';
  static const String moduleLabelUsers = 'Users';
  static const String moduleLabelQuotations = 'Quotations';
  static const String moduleLabelAssets = 'Fixed assets & depreciation'; // س453
  static const String moduleLabelPayroll = 'Payroll & recurring accruals'; // س454
  static const String moduleLabelBudgets = 'Planning and budget estimates'; // س463: التسمية الموحدة بأمره
  static const String moduleLabelAudit = 'Audit log'; // س456
  static const String subGateLabelPostOthersInvoices = 'Post others\' draft invoices';
  static const String subGateLabelCreateUsers = 'Create a new user';
  static const String subGateLabelDeactivateUsers = 'Deactivate & reactivate a user';
  static const String subGateLabelFinancialReports = 'Financial reports (trial balance, journal book, stock match, taxes, statements, boxes, receivables, aging & currencies)';
  static const String subGateLabelHoldReceipts = 'Hold collections for approval (held receipts)';
  static const String subGateLabelApproveHeldReceipts = 'Approve held collections';
  static const String subGateLabelItemMoves = 'Item movement (per-item move detail)';
  static const String subGateLabelPartyStatement = 'Party account statement';
  static const String subGateLabelDataExport = 'Data export (CSV & Excel)';
  static const String subGateLabelPeriods = 'Periods & closing';
  static const String subGateHintPostOthersInvoices = 'Post invoice drafts saved by other users — your own draft is posted by you from its details without a gate (separation of hands).';
  static const String subGateHintCreateUsers = 'Create a new user — born with no permissions under the "User" role, forced to change their password at first sign-in, and their role is assigned later from the roles screen (least privilege at birth).';
  static const String subGateHintDeactivateUsers = 'Deactivate & reactivate a user by toggling status — the current session is not deactivated by its own hand, the last active user is never deactivated, and a user with all modules is not touched by a hand without full modules.';
  static const String subGateHintFinancialReports = 'All financial reports — trial balance, journal book, stock-ledger match, tax statement, account statement, boxes, receivables & aging, currency centers, and the income & balance statements — granted on top of the reports module, so its holder sees them while others do not (the default warehouse keeper sees inventory & movement reports only — "no money, ever" س227, and the gate widened س367 then س387 with the journal book, stock match, tax statement and account statement).';
  static const String subGateHintHoldReceipts = 'Receipts of roles holding this gate are saved pending on the in-transit account awaiting approval — they do not enter the box directly — and the star does not hold: the manager\'s receipt is direct.';
  static const String subGateHintApproveHeldReceipts = 'Approve others\' pending collections and release them to the box — the granter does not approve their own collection (guarded by session with submission identity).';
  static const String subGateHintItemMoves = 'Per-item move detail — inbound and outbound with their documents, warehouse and value — granted on top of the items module, so whoever lacks it sees the item card without the movement face (س366).';
  static const String subGateHintPartyStatement = 'Party account statement with its entries and running balance — granted on top of the parties module, so whoever lacks it sees the party card without the statement (س366).';
  static const String subGateHintDataExport = 'Export reports, statements and large lists to a CSV or Excel file — data leaving the program into a file. Managers only by default, then granted by hand to trusted users; printing a client document stays with its module holder.';
  static const String subGateHintPeriods = 'Opening and closing the month — a serious accounting act that freezes the books. Two guards together: the reports module and this gate, so the accountant sees all reports without closing a period.';
  static const String rolesReadOnlyLabel = 'Read-only role';
  static const String rolesReadOnlyHint = 'Sees its modules without writing: create buttons disappear and the engine rejects any write even by a roundabout path — set from the role permissions dialog.';
  static const String rolesReviewerRoleName = 'مراجع';
  static const String rolesAuditLogTitle = 'Audit log';
  static const String rolesAuditLogEmpty = 'No audit events yet — every role edit or assignment is recorded here';
  static const String auditActionRoleCreated = 'Role created';
  static const String auditActionRolePermissionsUpdated = 'Role permissions updated';
  static const String auditActionUserRoleAssigned = 'User role assigned';
  static String subGateGateDenied(Object? p1) => 'This action needs the «${p1}» gate — it is not in the session user permissions';
  static const String shareExportGateReason = 'CSV & Excel export sits behind the Data export gate — without it only PDF printing remains';
  static String readOnlySessionDenied(Object? p1) => '«${p1}» rejected — the session user role is read-only';
  static const String rolesSummaryAll = 'All modules';
  static const String rolesSummaryNone = 'No modules';
  static String rolesSummaryWithGates(Object? p1, Object? p2) => '${p1} + ${p2}';
  static const String rolesSummarySeparator = ', ';

  // ── Consumption 2: document kind & state labels and receipt wording (were in the engine) ──
  static const String docKindMoveGeneral = 'General entry';
  static const String docKindMoveSales = 'Sales entry';
  static const String docKindMovePurchase = 'Purchases entry';
  static const String docKindMoveCash = 'Cash entry';
  static const String docKindMoveStock = 'Inventory entry';
  static const String docKindInvoiceSale = 'Sales invoice';
  static const String docKindInvoicePurchase = 'Purchase invoice';
  static const String docKindInvoiceSaleReturn = 'Sales return';
  static const String docKindInvoicePurchaseReturn = 'Purchase return';
  static const String docKindVoucherReceipt = 'Receipt voucher';
  static const String docKindVoucherPayment = 'Payment voucher';
  static const String docKindBoxTransfer = 'Box transfer';
  static const String docKindStockTransfer = 'Warehouse transfer';
  static const String docKindStockCount = 'Count session';
  static const String docKindCashAdjustment = 'Cash adjustment';
  static const String docKindBankReconciliation = 'Bank reconciliation';
  static const String docKindOrderSale = 'Sales order';
  static const String docKindOrderPurchase = 'Purchase order';
  static const String docKindQuotation = 'Quotation';
  static String docLabelNumbered(Object? p1, Object? p2) => '${p1} ${p2}';
  static String docLabelDraft(Object? p1) => '${p1} — Draft';
  static String voucherLabelHeldDraft(Object? p1) => '${p1} — Held in transit';
  static String voucherDirectAccountLabel(Object? p1) => 'Account ${p1}';
  static const String docStateDraft = 'Draft';
  static const String docStatePostedM = 'Posted';
  static const String docStatePostedF = 'Posted';
  static const String voucherStateRejected = 'Rejected';
  static const String voucherStateHeld = 'Held — in transit';
  static const String invoiceStatePaid = 'Paid';
  static const String invoiceStatePartiallyPaid = 'Partial';
  static const String invoiceReceiptFull = 'Fully received';
  static String invoiceReceiptPartial(Object? p1, Object? p2) => 'Partial: received ${p1} of ${p2}';
  static const String invoiceReceiptNone = 'Not received';
  static const String cashAdjustmentDirectionShortage = 'Shortage';
  static const String cashAdjustmentDirectionOverage = 'Overage';

  // ── Consumption 3: bilingual error catalog — title and guidance per code (numbering authority stays in the engine; the wording lives here) ──
  static const String dq0101Title = 'Unbalanced journal entry';
  static const String dq0101Guidance = 'Total debit does not equal total credit. Review the entry lines and their values, then post again.';
  static const String dq0102Title = 'Posted entry with fewer than two lines';
  static const String dq0102Guidance = 'A posted entry needs at least two lines (debit and credit). Complete its lines before posting.';
  static const String dq0103Title = 'Posted entry cannot be edited';
  static const String dq0103Guidance = 'A posted entry is a historical snapshot. Correct it with a reversing entry, not by editing the original.';
  static const String dq0104Title = 'Posted entry cannot be deleted';
  static const String dq0104Guidance = 'A posted entry is a historical snapshot. Reverse it with a reversing entry; do not delete it.';
  static const String dq0105Title = 'Lines of a posted entry cannot be added';
  static const String dq0105Guidance = 'No new lines are added to a posted entry. Correct with a reversing entry.';
  static const String dq0106Title = 'Lines of a posted entry cannot be edited';
  static const String dq0106Guidance = 'Lines of a posted entry are frozen. Correct with a reversing entry.';
  static const String dq0107Title = 'Lines of a posted entry cannot be deleted';
  static const String dq0107Guidance = 'Lines of a posted entry are frozen. Correct with a reversing entry.';
  static const String dq0108Title = 'Posted entry cannot be inserted directly';
  static const String dq0108Guidance = 'Posting is the engine\'s path alone: balance, lines and numbering before state. Use the app, not direct writes.';
  static const String dq0201Title = 'Negative inventory balance rejected';
  static const String dq0201Guidance = 'The requested quantity exceeds what is available in the warehouse. Issue a return or change the quantity.';
  static const String dq0202Title = 'Inventory move is a snapshot, not editable';
  static const String dq0202Guidance = 'Posted inventory moves are historical and untouchable. Correct with a reversing document.';
  static const String dq0203Title = 'Inventory move cannot be deleted';
  static const String dq0203Guidance = 'Inventory moves are historical. The remedy is a reversing document, not deletion.';
  static const String dq0204Title = 'Posted invoice cannot be edited';
  static const String dq0204Guidance = 'A posted invoice is a snapshot. Correct it with a return, not by editing the original.';
  static const String dq0205Title = 'Lines of a posted invoice cannot be added';
  static const String dq0205Guidance = 'No lines are added to a posted invoice. Add via a return or a new invoice.';
  static const String dq0206Title = 'Lines of a posted invoice cannot be edited';
  static const String dq0206Guidance = 'Lines of a posted invoice are frozen. Correct with a return.';
  static const String dq0207Title = 'Lines of a posted invoice cannot be deleted';
  static const String dq0207Guidance = 'Lines of a posted invoice are frozen. Correct with a return.';
  static const String dq0208Title = 'Posted invoice cannot be deleted';
  static const String dq0208Guidance = 'A posted invoice is historical. Reverse it with a return; do not delete it.';
  static const String dq0301Title = 'Box balance insufficient';
  static const String dq0301Guidance = 'No spending above what the box holds (unified negative prevention). Collect first or change the amount.';
  static const String dq0302Title = 'Box move cannot be deleted';
  static const String dq0302Guidance = 'Box moves are historical. The remedy is an opposite move, not deletion.';
  static const String dq0303Title = 'Posted voucher cannot be edited';
  static const String dq0303Guidance = 'A posted voucher is a snapshot. Correct with a supplementary allocation or an opposite document.';
  static const String dq0304Title = 'Posted voucher cannot be deleted';
  static const String dq0304Guidance = 'A posted voucher is historical. The remedy is an opposite document, not deletion.';
  static const String dq0305Title = 'Allocations of a posted voucher cannot be added';
  static const String dq0305Guidance = 'No new allocations on a posted voucher. Add them with a supplementary allocation voucher.';
  static const String dq0306Title = 'Allocations of a posted voucher cannot be edited';
  static const String dq0306Guidance = 'Allocations of a posted voucher are frozen. Correct with a supplementary allocation.';
  static const String dq0307Title = 'Allocations of a posted voucher cannot be deleted';
  static const String dq0307Guidance = 'Allocations of a posted voucher are frozen. Correct with a supplementary allocation.';
  static const String dq0308Title = 'No allocation on a draft invoice';
  static const String dq0308Guidance = 'The invoice is a draft and has not been posted. Post it first, then allocate its payment.';
  static const String dq0309Title = 'Posted transfer cannot be edited';
  static const String dq0309Guidance = 'A posted box transfer is a snapshot. Correct with an opposite transfer.';
  static const String dq0310Title = 'Posted transfer cannot be deleted';
  static const String dq0310Guidance = 'A posted box transfer is historical. Reverse it with an opposite transfer; do not delete it.';
  static const String dq0311Title = 'Posted adjustment cannot be edited';
  static const String dq0311Guidance = 'A posted cash adjustment is a snapshot. Correct with an opposite adjustment.';
  static const String dq0312Title = 'Posted adjustment cannot be deleted';
  static const String dq0312Guidance = 'A posted cash adjustment is historical. Reverse it with an opposite adjustment; do not delete it.';
  static const String dq0401Title = 'Warehouse transfer is a historical snapshot';
  static const String dq0401Guidance = 'A posted transfer cannot be edited or deleted. The remedy is an opposite transfer.';
  static const String dq0402Title = 'Warehouse transfer cannot be deleted';
  static const String dq0402Guidance = 'A posted transfer is historical; reversal is by return, not deletion.';
  static const String dq0403Title = 'Transfer line is a historical snapshot';
  static const String dq0403Guidance = 'Lines of a posted transfer are frozen. Correct with an opposite transfer.';
  static const String dq0404Title = 'Transfer line cannot be deleted';
  static const String dq0404Guidance = 'Lines of a posted transfer are historical. The remedy is an opposite transfer.';
  static const String dq0405Title = 'Posted count session is a historical snapshot';
  static const String dq0405Guidance = 'A posted count session cannot be edited. The remedy is a later adjustment session.';
  static const String dq0406Title = 'Posted count session cannot be deleted';
  static const String dq0406Guidance = 'A posted count session is historical, and its settlement is by return, not deletion.';
  static const String dq0407Title = 'Line of a posted session is a historical snapshot';
  static const String dq0407Guidance = 'Lines of a posted session are frozen. Correct with a later session.';
  static const String dq0408Title = 'Line of a posted session cannot be deleted';
  static const String dq0408Guidance = 'Lines of a posted session are historical. The remedy is a later session.';
  static const String dq0501Title = 'Posted stock order is a historical snapshot';
  static const String dq0501Guidance = 'A posted stock order cannot be edited. The remedy is an opposite order.';
  static const String dq0502Title = 'Posted stock order cannot be deleted';
  static const String dq0502Guidance = 'A posted stock order is historical; reversal is by return, not deletion.';
  static const String dq0503Title = 'Stock order line is a historical snapshot';
  static const String dq0503Guidance = 'Lines of a posted stock order are frozen. Correct with an opposite order.';
  static const String dq0504Title = 'Stock order line cannot be deleted';
  static const String dq0504Guidance = 'Lines of a posted stock order are historical. The remedy is an opposite order.';
  static const String dq0505Title = 'Assembly document is a historical snapshot';
  static const String dq0505Guidance = 'A posted assembly document cannot be edited. The remedy is a reverse document.';
  static const String dq0506Title = 'Assembly document cannot be deleted';
  static const String dq0506Guidance = 'An assembly document is historical; the remedy is a reverse document only.';
  static const String dq0507Title = 'Assembly line is a historical snapshot';
  static const String dq0507Guidance = 'Lines of a posted assembly are frozen. Correct with a reverse document.';
  static const String dq0508Title = 'Assembly line cannot be deleted';
  static const String dq0508Guidance = 'Lines of a posted assembly are historical. The remedy is a reverse document.';
  static const String dq0509Title = 'Saved exchange rate cannot be edited';
  static const String dq0509Guidance = 'Daily exchange rates are historical. Enter a new rate for the operation\'s day.';
  static const String dq0510Title = 'Saved exchange rate cannot be deleted';
  static const String dq0510Guidance = 'The exchange-rate log is historical. Enter a new rate; do not delete the old one.';
  static const String dq0601Title = 'Closed period: no posting inside it';
  static const String dq0601Guidance = 'The period was closed for the year. Redo the operation in an open period or reopen the year.';
  static const String dq1001Title = 'Invoice validation rejected';
  static const String dq1001Guidance = 'The invoice did not pass its accounting check. Review the rejection detail shown with it.';
  static const String dq1002Title = 'Voucher validation rejected';
  static const String dq1002Guidance = 'The voucher did not pass its check. Review the rejection detail shown with it.';
  static const String dq1003Title = 'Box transfer rejected';
  static const String dq1003Guidance = 'The box transfer did not pass its check. Review the rejection detail shown with it.';
  static const String dq1004Title = 'Cash adjustment rejected';
  static const String dq1004Guidance = 'The adjustment did not pass its check. Review the rejection detail shown with it.';
  static const String dq1005Title = 'Negative balance rejected';
  static const String dq1005Guidance = 'A negative quantity or amount was not accepted. Check availability before the operation.';
  static const String dq1006Title = 'Period closing rejected';
  static const String dq1006Guidance = 'The period closing did not complete. Review the rejection detail shown with it.';
  static const String dq1007Title = 'Year closing rejected';
  static const String dq1007Guidance = 'The year closing did not complete. Review the rejection detail shown with it.';
  static const String dq1008Title = 'Recipe validation rejected';
  static const String dq1008Guidance = 'The assembly recipe did not pass its check. Review its components and quantities.';
  static const String dq1009Title = 'Assembly validation rejected';
  static const String dq1009Guidance = 'The assembly document did not pass its check. Review the rejection detail shown with it.';
  static const String dq1010Title = 'Count validation rejected';
  static const String dq1010Guidance = 'The count session did not pass its check. Review its lines and quantities.';
  static const String dq1011Title = 'Stock order validation rejected';
  static const String dq1011Guidance = 'The stock order did not pass its check. Review the rejection detail shown with it.';
  static const String dq1012Title = 'Transfer validation rejected';
  static const String dq1012Guidance = 'The warehouse transfer did not pass its check. Review its lines and warehouses.';
  static const String dq1013Title = 'Report validation rejected';
  static const String dq1013Guidance = 'Report inputs are missing or invalid. Review your selections and regenerate.';
  static const String dq1014Title = 'Backup encryption error';
  static const String dq1014Guidance = 'The encryption key is wrong or the backup file is corrupt. Check the key and the file.';
  static const String dq1015Title = 'Item image error';
  static const String dq1015Guidance = 'The image could not be read or saved. Check the file and try again.';
  static const String dq1101Title = 'Database newer than the app';
  static const String dq1101Guidance = 'This device opened the database with a newer version. Update the app here and do not delete anything.';
  static const String dq1102Title = 'Packing factor frozen';
  static const String dq1102Guidance = 'A packing-level factor was used in snapshots. It cannot be edited after first use.';
  static const String dq1103Title = 'Ledger engine validation rejected';
  static const String dq1103Guidance = 'The entry did not pass the engine check. Review the rejection detail shown with it.';
  static const String dq1104Title = 'Backup corrupt or not a backup';
  static const String dq1104Guidance = 'The restore file is not a valid Diqqah backup. Verify the file and try again.';
  static const String dq1105Title = 'Backup schema newer than the app';
  static const String dq1105Guidance = 'The backup is from a newer version. Update the app, then restore.';
  static const String dq1106Title = 'Import execution failed';
  static const String dq1106Guidance = 'The database changed between preview and approval, or a write failed — nothing was written. Preview again and approve anew.';
  static const String dq1107Title = 'No approval without a fresh backup';
  static const String dq1107Guidance = 'Import is not approved before a successful fresh backup. Check the backup folder and try again.';
  static const String dq1108Title = 'Encrypted log corrupt or tampered';
  static const String dq1108Guidance = 'The integrity tag of the event or error log failed — evidence of tampering or corruption. Make a backup and contact support.';
  static const String dq1119Title = 'Event log cannot be edited';
  static const String dq1119Guidance = 'The event log is append-only history — what was logged is never edited. If this appears during normal use, share the text from diagnostics.';
  static const String dq1120Title = 'Event log cannot be deleted';
  static const String dq1120Guidance = 'The event log is append-only with no deletion. Size is managed from storage management only when needed.';
  static const String dq1121Title = 'Error log cannot be edited';
  static const String dq1121Guidance = 'The error log is append-only history — old messages are never edited. Share them from diagnostics as they are.';
  static const String dq1122Title = 'Error log cannot be deleted';
  static const String dq1122Guidance = 'The error log is append-only with no deletion. Size is managed from storage management only when needed.';
  static const String dq1123Title = 'Backup could not complete';
  static const String dq1123Guidance = 'Creating, verifying or deleting the backup failed. Review the message, try again and check disk space.';
  static const String dq1124Title = 'Partial failure migrating images';
  static const String dq1124Guidance = 'Some item images are not yet encrypted — migration retries automatically at next launch, so nothing is lost.';
  static const String dq1125Title = 'Failed to load log root from vault';
  static const String dq1125Guidance = 'Event and error logs remained under the embedded legacy root — a documented downgrade, not data loss. Restart; if it repeats, share diagnostics.';
  static const String dq1126Title = 'Orphan rows with broken references';
  static const String dq1126Guidance = 'The v43 key sweep found rows referencing missing parents. Nothing is deleted by the migration and existing data is preserved — share diagnostics with support.';
  static const String dq1127Title = 'Audit log cannot be edited';
  static const String dq1127Guidance = 'The audit log is strictly append-only — editing is rejected by the closes-immediately rule. Events stand as they happened.';
  static const String dq1128Title = 'Audit log cannot be deleted';
  static const String dq1128Guidance = 'The audit log is strictly append-only — deletion is rejected by the closes-immediately rule. Events stand as they happened.';
  static const String dq1129Title = 'Read-only session';
  static const String dq1129Guidance = 'The session user role is read-only — the engine rejects any write even by a roundabout path. Edit the role from the roles screen if writing is intended.';
  static const String dq1109Title = 'Not a sync bundle, or its envelope is corrupt';
  static const String dq1109Guidance = 'Missing DIQQSYNC header, or the envelope integrity tag failed. Make sure the file is a Diqqah sync bundle and try again.';
  static const String dq1110Title = 'Sync bundle tampered';
  static const String dq1110Guidance = 'The bundle signature or its events digest failed — tampering or transfer corruption. Take a fresh bundle from the source device and reject this one.';
  static const String dq1111Title = 'Sync bundle structure invalid';
  static const String dq1111Guidance = 'A format version or field is missing, a sequence break or a duplicate inside the bundle. A bundle from a newer version needs the app updated first.';
  static const String dq1112Title = 'Sync bundle from another company';
  static const String dq1112Guidance = 'The bundle belongs to a company other than your current one. Switch company or take a bundle from a device of your company.';
  static const String dq1113Title = 'Sync adapter connection failed';
  static const String dq1113Guidance = 'The server did not respond or the TLS handshake failed. Check the network and server address and try again — your local work is untouched.';
  static const String dq1114Title = 'Sync server refused the operation';
  static const String dq1114Guidance = 'The server refused explicitly (permissions or data rejected). Check your access and the rejection message — nothing was written anywhere.';
  static const String dq1115Title = 'Sync bundle parts missing or conflicting';
  static const String dq1115Guidance = 'A split bundle imports all its parts in order per §10 — fetch the missing parts from the source device, or the bundle is not split, so import it as one file.';
  static const String dq1116Title = 'Join code rejected';
  static const String dq1116Guidance = 'The code is unknown, expired (24 hours), already consumed or malformed. Ask the manager for a fresh code from their trusted device.';
  static const String dq1117Title = 'Revoked device attempting sync';
  static const String dq1117Guidance = 'This device\'s access is revoked immediately and its work is rejected — its event history remains without deletion per م-33. Re-trusting is an explicit manager decision.';
  static const String dq1118Title = 'Archive is not a standard encrypted backup';
  static const String dq1118Guidance = 'Cloud archiving keeps the same backup format as the local restore gate with no second mechanism — the rejected file is not a Diqqah encrypted backup of its current version.';
  static const String dq0701Title = 'Order lines frozen';
  static const String dq0701Guidance = 'Order lines cannot be edited after confirmation. Cancel the order and create a new one if you need changes.';
  static const String dq0702Title = 'Confirmed order frozen';
  static const String dq0702Guidance = 'A confirmed order is edited only by changing its state. Cancel it and create a new one if you need a correction.';
  static const String dq0703Title = 'Order state transition not allowed';
  static const String dq0703Guidance = 'An order moves: draft to confirmed or cancelled, and confirmed to closed or cancelled — no return from the final state.';
  static const String dq0704Title = 'Deleting a confirmed order is forbidden';
  static const String dq0704Guidance = 'A confirmed order deletes; it is never deleted — use cancellation from the order screen.';
  static const String dq0705Title = 'Order with no lines';
  static const String dq0705Guidance = 'Confirming an order requires at least one item line, a party and valid quantities.';
  static const String dq0706Title = 'Closing an order with a remaining quantity above zero';
  static const String dq0706Guidance = 'The order closes after it is fulfilled in full by invoices — convert the remainder to an invoice first.';
  static const String dq1016Title = 'Order engine validation';
  static const String dq1016Guidance = 'The order did not pass the engine check. Review the rejection detail shown with it.';
  static const String dq0901Title = 'Quotation validation rejected';
  static const String dq0901Guidance = 'The quotation did not pass its check. Review the rejection detail shown with it.';
  static const String dq0902Title = 'Quotation state transition not allowed';
  static const String dq0902Guidance = 'A quotation moves: draft to sent to accepted or rejected, and the accepted one converts alone. No return from the final state.';
  static const String dq0903Title = 'Quotation not convertible to an invoice';
  static const String dq0903Guidance = 'Conversion is from the accepted state only. Send the quotation, await acceptance, then convert.';
  static const String dq0904Title = 'Post-draft quotation frozen';
  static const String dq0904Guidance = 'What went out to the party is untouchable. Create a new quotation if you need a change.';
  static const String dq1017Title = 'Import file is not valid UTF-8';
  static const String dq1017Guidance = 'Encoding is strict with no guessing. From Excel: Save As → CSV UTF-8, then try again.';
  static const String dq1018Title = 'Unknown import template';
  static const String dq1018Guidance = 'The header identifies the template and its version. Download the blank template from the import screen and fill it as structured.';
  static const String dq1019Title = 'Unknown file delimiter';
  static const String dq1019Guidance = 'No comma or semicolon matches the template\'s column count across all rows — use the template downloaded from the app.';
  static const String dq1020Title = 'Import row rejected';
  static const String dq1020Guidance = 'Review the rejection detail in the error report: row number, column, value and suggested action.';
  static const String dq1021Title = 'Missing reference in import';
  static const String dq1021Guidance = 'A value points to an undefined currency. Add the currency from the currencies screen or fix the code.';
  static const String dq1022Title = 'Internal duplicate in the import file';
  static const String dq1022Guidance = 'The code or name is duplicated within the same file — a fatal error. Unify the rows and import again.';
  static const String dq1023Title = 'Conflict with existing data';
  static const String dq1023Guidance = 'The name is used by another entity with a different code. Change the name or use the update policy.';
  static const String dq1024Title = 'Import file exceeds the limit';
  static const String dq1024Guidance = 'The limit is 10,000 rows per unit. Split the file into smaller ones and import them one by one.';
  static const String dq1025Title = 'Opening entry is not the earliest posted';
  static const String dq1025Guidance = 'A posted entry exists that is not preceded by the opening entry\'s date. Advance its date before the earliest posted entry, or import into a fresh database before any posting.';
  static const String dq1026Title = 'Invalid opening date';
  static const String dq1026Guidance = 'The date is not a valid ISO date or is not covered by an open period. Enter the start of an open fiscal year in its full format.';
  static const String dq1027Title = 'Sign-in temporarily locked';
  static const String dq1027Guidance = 'Repeated failed sign-in attempts locked the device gate temporarily. Wait for the displayed period to end, then try again.';
  static const String dq0999Title = 'Unclassified error';
  static const String dq0999Guidance = 'An error outside the known codes. Share its text from the diagnostics screen so it gets a code in a coming batch.';

  // ── س386 (الدفعة الآلية للصلاحيات 3/4): batch keys — F-016 reality
  // disclosures (the announced gate, deactivate confirmation, a list
  // that failed to load, a self-submission no self-approval) — not
  // static explanations (law D-320). ──
  static const String settingsManagerOnlyPolicies = 'Changing sensitive company policies here is reserved to the manager — values stay readable and the pen is disabled for others.';
  static String gateNeededReason(Object? p1) => 'This action needs the "${p1}" gate — reserved to whoever carries it.';
  static String usersDisableConfirmBody(Object? p1) => 'Deactivating "${p1}" blocks their sign-in without touching their ledger trail — deactivate now?';
  static const String usersListLoadFailed = 'Could not read the list — reopen the screen and try again.';
  static const String vouchersSelfHeldNote = 'Your own submission — another hand approves it.';
  // ── s409 (ج-2 — user exceptions over the role and full action
  // granularity per decision س1): the 33 action labels (module.action —
  // shell tongue for the permissions dialog and exceptions screen), then
  // the exceptions screen strings themselves.
  static const String actionPartiesCreate = 'Create party';
  static const String actionPartiesEdit = 'Edit and toggle party';
  static const String actionItemsCreate = 'Create item';
  static const String actionItemsEdit = 'Edit and toggle item';
  static const String actionItemsPrice =
      'Change prices (bulk pricing and unit-level prices)';
  static const String actionCurrenciesManage =
      'Manage currencies (add and deactivate)';
  static const String actionCurrenciesRate = 'Record exchange rates';
  static const String actionUnitsCreate = 'Create unit and packing group';
  static const String actionUnitsEdit = 'Edit packing levels';
  static const String actionWarehousesCreate = 'Create warehouse';
  static const String actionWarehousesEdit = 'Edit and toggle warehouse';
  static const String actionInvoicesCreate = 'Create invoice';
  static const String actionInvoicesEdit = 'Edit draft lines';
  static const String actionInvoicesDelete = 'Delete invoice draft';
  static const String actionInvoicesPost = 'Post invoice';
  static const String actionVouchersCreate = 'Create voucher and template';
  static const String actionVouchersEdit = 'Edit voucher and template';
  static const String actionVouchersDelete = 'Delete voucher draft and template';
  static const String actionVouchersPost = 'Post voucher and its chain';
  static const String actionOrdersCreate = 'Create order';
  static const String actionOrdersEdit = 'Edit order';
  static const String actionOrdersDelete = 'Delete order draft';
  static const String actionOrdersPost = 'Confirm, cancel and close order';
  static const String actionQuotationsCreate = 'Create quotation';
  static const String actionQuotationsEdit = 'Edit quotation';
  static const String actionQuotationsDelete = 'Delete quotation draft';
  static const String actionQuotationsPost = 'Send, accept and reject quotation';
  static const String actionBoxesCreate = 'Create cash box';
  static const String actionBoxesDisable = 'Disable cash box';
  static const String actionLedgerCreate = 'Create journal entry and reversal';
  static const String actionLedgerDelete = 'Delete entry draft';
  static const String actionLedgerPost = 'Post journal entry';
  static const String actionFollowupsEdit = 'Mark follow-ups reviewed';
  static const String actionRolesCreate = 'Create role';
  static const String actionRolesEdit = 'Edit role permissions';
  static const String actionRolesAssign = 'Assign user role';
  static const String userExceptionsTitle = 'User permissions above the role';
  static String userExceptionsOf(Object? p1) => 'Permissions of «${p1}» above their role';
  static const String userExceptionsIntro = 'The role is the base, and above it these exceptions are yours alone: Grant shows what the role lacks, Deny hides what it has, and Like role follows it as is — deny beats grant on conflict.';
  static const String userExceptionsStateInherit = 'Like role';
  static const String userExceptionsStateGrant = 'Grant';
  static const String userExceptionsStateDeny = 'Deny';
  static const String userExceptionsUnitsSection = 'The twenty modules';
  static const String userExceptionsGatesSection = 'Sub-gates';
  static const String userExceptionsActionsHint = 'Module actions (action granularity) — opened by the arrow beside the module in the permissions dialog.';
  static const String userExceptionsSaveAction = 'Save exceptions';
  static const String userExceptionsSaved = 'Exceptions saved — computed at their next sign-in';
  static const String userExceptionsLoadFailed = 'Could not read exceptions — reopen the screen and try again.';
  static const String userExceptionsStarNote = 'Full modules is never restricted by a deny — the restore guard stands.';
  static const String userExceptionsSelfNote = 'Your own exceptions are set by someone else — never by your own hand.';
  static const String rolesActionsArrowHint = 'Module actions';
  static const String rolesActionsFullNote = 'No selection = all actions (the standing convention for all roles).';
  static const String dq1130Title = 'Action missing from permission';
  static const String dq1130Guidance = 'The session role owns the module but the action is outside its listed actions or denied by an exception above it. Adjust the action granularity in the permissions dialog or the exception with the manager.';
  static const String dq1131Title = 'No one edits own permissions';
  static const String dq1131Guidance = "A user's exceptions are never set by their own hand — even the manager's. Ask someone else who holds the roles module.";
  static const String dq1132Title = 'Full modules is never restricted';
  static const String dq1132Guidance = 'The star owner (full modules) is never bound by a deny so the last manager is never lost — the restore guard stands. Grants change nothing and full stays full.';
  // ── s410 (ج-3 — approval limit and data scopes) ──
  static const String rolesApprovalLimitLabel = 'Approval limit';
  static const String rolesApprovalLimitHint = 'Leave empty for no limit (the standing convention). Amounts above the role limit are refused and hang for a higher hand — and zero is pure maker-checker: every posting by a second hand.';
  static const String scopeUsersTitle = 'Who sees it';
  static const String scopeUsersIntro = 'Pick who sees this record alone — no selection means everyone sees it. Your own session is hidden from the list: no one sets their own scope.';
  static const String scopeSaveAction = 'Save scope';
  static const String scopeSaved = 'Scope saved';
  static const String scopeLoadFailed = 'Could not read the scope — reopen the screen and try again.';
  static const String dq1133Title = 'Above approval limit';
  static const String dq1133Guidance = 'The document amount is above your role approval limit so a higher or unlimited hand must post it. The draft stays waiting for approval — or raise your role limit from the permissions screen.';
  static const String dq1134Title = 'Warehouse outside your scope';
  static const String dq1134Guidance = 'This warehouse is outside your allowed warehouses — review your scope with whoever holds the roles module.';
  static const String dq1135Title = 'Party outside your scope';
  static const String dq1135Guidance = 'This party is outside your allowed parties — review your scope with whoever holds the roles module.';
  /// s487 (BC-1 — backup wave of review 0.311).
  static const String dq1136Title = 'Backup lock unreadable';
  static const String dq1136Guidance = 'The backup lock could not be read from the device vault, so scheduled backups fell back to the program key — check your device vault (Settings, then Data & Safety).';
  static const String dq1137Title = 'Vault keys unreadable';
  static const String dq1137Guidance = 'The backup vault keys could not be read from the device vault, so scheduled backups fell back to the program key — check your device vault.';
  // s490 (MN-2/MN-1 — performance & experience wave): the two new codes above.
  static const String dq1138Title = 'Backup center did not start';
  static const String dq1138Guidance = 'The automatic backup center failed to start at launch, so no automatic backups will run until the app is restarted — retry, or create a manual backup from Settings.';
  static const String dq1139Title = 'Images key unavailable';
  static const String dq1139Guidance = 'The image encryption key could not be loaded from the device vault, so startup continued without images for this session — restart the app or check the device vault.';
  // s491 (data-first): backup and restore codes.
  static const String dq1140Title = 'Backup without images';
  static const String dq1140Guidance = 'Item images could not be collected, so the backup was created with its data only — your data is safely saved; try including images in a manual backup later.';
  static const String dq1141Title = 'Data without images';
  static const String dq1141Guidance = 'Your data was restored successfully, but the images could not be handled (collected or replaced) — see the disclosure message and the existing images folder; you can retry with a backup that includes them.';
  static const String restoreImagesIssueNote = 'Note: the data was restored intact — but the images could not be handled:';
  static const String backupImagesIssueNote = 'Note: the backup was created with its data — but images could not be included:';
  static String backupsImagesIssueOf(Object? p1) => 'Images could not be collected — the backup holds its data only: $p1';
  static String backupCenterImagesIssueOf(Object? p1) => 'Images could not be collected so the backup holds its data only: $p1';
  static const String mainBackupCenterFailed = 'Failed to start the automatic backup center at launch — no automatic backups until restart: ';
  static const String mainImagesKeyFailed = 'The image encryption key could not be loaded from the device vault — startup continued without images for this session: ';
  static const String clipboardSensitiveCopied = 'Copied — it will be cleared from the clipboard after one minute';
  static const String remindersCenterDownTitle = 'Backup center failed to start';
  static const String remindersCenterDownBody = 'The backup center failed to start at launch, so no automatic backups run until the app is restarted — the failure is logged with its DQ code.';
  static const String gateErrorStageLabel = 'The stage where startup stopped:';
}
