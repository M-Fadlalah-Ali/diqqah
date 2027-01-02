// س232 (د12 — استخراج النصوص، وفاء وعد التدويل D-037): فهرس النصوص
// العربية للشاشات الثلاث الكبرى (الفواتير والإعدادات والتقارير) — كل
// نص عربي ظاهر للمستخدم فيها صار هنا لا مضمناً بشيفرة الشاشة، وحارس
// النصوص (scripts/no_embedded_text_s232.py داخل CI) يمنع رجوع أي نص
// مضمن إليها أو نموّ نصوص جديدة بغيرها.
//
// س238 (المرحلة د-1 — D-241/1): هذا صار ملف «البيانات» العربية بصنفه
// «SAr» حصراً — وapp_strings.dart صار «وكيل زمن التشغيل» الذي تصله
// الشاشات بسطر استيرادها الواحد كما كان، فيفوّض كل عضو إلى فهرس اللغة
// الفعالة (هذا أو strings_en.dart بصنفه SEn بأعضاء مطابقة أسماً
// وترتيباً وقوالبها — عقد س232 حرفاً) — نقض موثق لخطة التبديل
// الاستيرادي: المبدّل زمن تشغيل لا يتحقق بتبديل استيراد (§79/D-241)،
// ووليد الوكلاء آلي بسكربت scripts/gen_s238_delegates.py، وحارس
// التكافؤ (scripts/l10n_parity_s238.py داخل CI) يضبط الاسم والترتيب.
// لا توليد آلي (gen_l10n) هنا عمداً: الفهرس النقي شيفرة Dart تُفحص
// بأداة س198 كأي ملف.
library;

/// فهرس النصوص العربية — صنف البيانات «SAr» (الوصول من الشاشات
/// بالوكيل «S» وحده بapp_strings.dart).
///
/// القيم الثابتة (static const) بيانات خالصة، والقوالب ذات الوسائط
/// توابع، والوسائط Object? فاستيفاؤها يطابق حرفاً ($x بلا تغيير —
/// والانعدام يستوفي null كالأصل، ولا ترويج نوعي للحقول فالوسيط
/// الآمن للجميع).
abstract final class SAr {
  // ===== مشترك — عابرة الشاشات الثلاث =====
  static const String allLabel = 'الكل';
  static const String amountLabel = 'المبلغ';
  static const String cancelAction = 'إلغاء';
  static const String dateLabel = 'التاريخ';
  static const String descriptionLabel = 'البيان';
  static const String exportCsv = 'تصدير CSV';
  static String exportFailed(Object? p1, Object? p2) => 'تعذر توليد التصدير — ${p1}${p2}';
  static const String fromDateLabel = 'من (YYYY-MM-DD)';
  static const String itemLabel = 'الصنف';
  // س374 (دفعة الصقل 7): لسان فشل التحميل الودّي — رسالة برمزها
  // (نص الخطأ الخام للسجل لا لسان المستخدم — عرف س107).
  static String loadFailedOf(Object? p1) => 'تعذّر تحميل ${p1}';
  // س468 (حقل المبلغ الموحّد — عقد الوثيقة 25): سقف الكتابة 999
  // تريليون برسالة مسمّاة عند تجاوزه — وحارس التخزين بخطأ مسمّى
  // (تستعمله عائلات الاستبدال عند الحفظ).
  static const String moneyFieldCapError =
      'المبلغ يتجاوز سقف الكتابة 999 تريليون';
  static const String moneyFieldStorageError =
      'المبلغ يتجاوز الحد الآمن للتخزين الدقيق';
  static const String partyLabel = 'الطرف';
  static String printFailed(Object? p1, Object? p2) => 'تعذر توليد الطباعة — ${p1}${p2}';
  static const String printOrPdf = 'طباعة / PDF';
  static const String purchasesLabel = 'المشتريات';
  static const String quantityLabel = 'الكمية';
  static const String salesLabel = 'المبيعات';
  static const String statusLabel = 'الحالة';
  static const String toDateLabel = 'إلى (YYYY-MM-DD)';
  static const String totalLabel = 'الإجمالي';
  static const String viewButton = 'عرض';

  // ===== الفواتير — الشاشة الكبرى الأولى (3,648 سطراً قبل الدفعة) =====
  static const String addLine = 'إضافة بند';
  static const String addSelected = 'إضافة المحدد';
  static const String allStatuses = 'كل الحالات';
  static const String allTypes = 'كل الأنواع';
  static String amountWith(Object? p1) => 'المبلغ ${p1}';
  static const String assemblySuffix = ' (تجميعي)';
  static const String availableLabel = 'المتاح';
  static const String availableReady = 'المتاح (الجاهز)';
  static String availableWithReserved(Object? p1, Object? p2) => '${p1} (محجوز ${p2})';
  static const String awaitingDelivery = 'بانتظار التسليم';
  static const String awaitingReceipt = 'بانتظار الاستلام';
  static const String backToEdit = 'رجوع للتعديل';
  static String balanceNow(Object? p1, Object? p2) => 'الرصيد الآن: ${p1} ${p2}';
  static const String barcodeNotLinked = 'رمز غير مرتبط بأي صنف';
  static const String baseLabel = 'الأساسية';
  static String baseUnitSuffix(Object? p1) => '${p1} (الأساسية)';
  static String byBasis(Object? p1) => 'حسب ${p1}';
  static const String cashBoxLabel = 'صندوق النقدية';
  static const String cashCreditExplainer = 'النقدية (نقدي يطلب صندوقاً — والآجل طرفاً)';
  static const String cashLabel = 'نقدية';
  static const String cashOption = 'نقدي';
  static const String clearBarcode = 'مسح باركود';
  static const String clearFiltersLabel = 'مسح الفلاتر';
  static const String countingBasis = 'أساس العد';
  static String creditLimitExceededBody(Object? p1, Object? p2, Object? p3, Object? p4) => 'رصيد «${p1}» بعد هذه الفاتورة ${p2} — يتجاوز الحد المسموح ${p3} بفائض ${p4}.\nالتنبيه إرشاد لا منع — القرار لك.';
  static const String creditLimitExceededTitle = 'تجاوز حد الائتمان';
  static const String creditOption = 'آجل';
  static const String customerNeedsParty = 'العميل';
  static String dateAndPayment(Object? p1, Object? p2, Object? p3) => 'التاريخ ${p1} · السداد ${p2}${p3}';
  static const String dateWithFormatHint = 'التاريخ (YYYY-MM-DD)';
  static const String deleteLine = 'حذف البند';
  static const String deliverAll = 'تسليم الكل';
  static const String deliveredShort = 'سُلِّم';
  static const String delivererLabel = 'المسلِّم';
  static String deliveryFlagFailed(Object? p1) => 'تعذر تحديث علم التسليم — ${p1}';
  static const String deliveryNoteKeeperCopyTitle = 'إذن تسليم — نسخة أمين المستودع (بلا أسعار)';
  static String derivedFromBase(Object? p1) => 'مشتق من الأساسية ×${p1}';
  static const String descriptionOptional = 'الوصف';
  static const String discountLabel = 'الخصم';
  static const String discountModeAmountLabel = 'مبلغ';
  static const String discountModeRateLabel = 'نسبة';
  static const String documentCurrency = 'عملة المستند';
  static const String documentLabel = 'المستند';
  static const String draftBanner = 'مسودة — لم تُرحّل بعد فلا تمس المخزون والدفتر.';
  static String draftExplainer(Object? p1) => 'المسودة المحفوظة لا تمس المخزون والدفتر والذمة حتى تُرحَّل.${p1}';
  static const String draftHoldsStockNote = ' وبالإعداد المعتمد تحجز كمياتها من المخزون فلا تُباع لغيرها حتى الترحيل أو الحذف.';
  static const String draftLabel = 'مسودة';
  static String draftSavedBy(Object? p1, Object? p2) => 'مسودة حفظها ${p1} (بدور «${p2}») — ترحيلها بيده أو بيد من مُنح البوابة.';
  static const String draftSuffix = ' · مسودة';
  static const String draftsLabel = 'المسودات';
  // س251/D-280 (بكلمة المالك «نفذ حماية الفقدان» و«نفذ ما هو عليه
  // العرف»): نافذة قرار مغادرة النموذج بمحتوى غير محفوظ.
  static const String discardEditsTitle = 'تغييرات غير محفوظة';
  static const String discardEditsBody = 'مغادرة النموذج تُضيع ما كتبتَه ولم تحفظه.';
  static const String keepEditingAction = 'متابعة التحرير';
  static const String discardAndLeaveAction = 'تجاهل والمغادرة';
  static const String dueDateOptional = 'تاريخ الاستحقاق';
  static String equalsInBase(Object? p1, Object? p2) => 'تعادل ${p1} ${p2} بالأساسية';
  static String equivalentIn(Object? p1) => 'المكافئ ب${p1}';
  static String equivalentInBase(Object? p1, Object? p2) => 'المكافئ بالأساسية: ${p1} ${p2}';
  static String equivalentTrailing(Object? p1, Object? p2) => 'المكافئ ب${p1} ${p2} · ';
  static const String exchangeRateScaleHint =
      'لقطة سعر الصرف (مثال: 15000 تعني 1 دولار = 15000 ل.س)';
  // D-273 (س250): لسان قُمع الفلاتر بالشريط العلوي ولسان عدسة البحث.
  static const String filtersAction = 'الفلاتر';
  static const String searchAction = 'بحث';
  static const String fullCodeBluetoothHint = 'الرمز الكامل يجلب الصنف مباشرة — قارئ البلوتوث يكتب فيه ويعطي Enter';
  static const String fullyReceived = 'مكتمل الاستلام';
  // س442 (إعادة تقييم العملات عند الإقفال — بند الدولرة الثاني): زر
  // المعاينة بلسانه.
  static const String currencyEstimatedNetBase = 'الإجمالي التقديري بالأساس';
  static String fxRateStaleWarning(Object? days) =>
      'آخر سعر مسجل متقادم (أقدم من ${days} أيام) — حدّثه من شاشة العملات';
  static const String fxRevalTitle = 'إعادة تقييم العملات';
  static const String fxRevalEmpty =
      'لا فروق تقييم — كل الأرصمة بعملاتها عند آخر سعر مسجل';
  static String fxRevalRateLine(Object? code, Object? rate, Object? date) =>
      '${code} — آخر سعر ${rate} بتاريخ ${date}';
  static String fxRevalNoRate(Object? code) =>
      '${code} — بلا سعر مسجل فلا يُقيَّم';
  static String fxRevalGainLine(Object? amount) =>
      'صافي ربح التقييم ${amount} (دائن أرباح فروق العملة 44)';
  static String fxRevalLossLine(Object? amount) =>
      'صافي خسارة التقييم ${amount} (مدين خسائر فروق العملة 55)';
  static const String fxRevalPost = 'ترحيل التقييم';
  static String fxRevalPostedDone(Object? n) => 'رُحِّل تقييم ${n} عملة/عملات';
  // س444 (استيراد أسعار CSV — تحسين معتمد): ألسنة الاستيراد والرد
  // الصادق بالمرفوضات.
  static const String ratesImportAction = 'استيراد أسعار من ملف CSV';
  static const String ratesImportConfirmTitle = 'تأكيد استيراد الأسعار';
  static String ratesImportConfirmBody(
          Object? code, Object? count, Object? first, Object? last) =>
      'سيُدخل للعملة ${code} عدد ${count} سعراً بتواريخ من ${first} إلى ${last} — '
      'بلا تعديل لأي سعر محفوظ (F-121).';
  static String ratesImportDone(Object? code, Object? count) =>
      'أُدخل ${count} سعراً للعملة ${code} من الملف.';
  static const String ratesImportEmpty =
      'لا صفوف أسعار سليمة في الملف — لا شيء دخل.';
  static String ratesImportRejects(Object? count) =>
      'رُفض الملف كله (${count} مرفوض) — الصف كله أو لا شيء:\n';
  // س444 (الجواب 8 — البداية المقبولة للعرض الاسترشادي): تنويه
  // الميزان عند وجود مراكز عملة أجنبية.
  static const String fxBalancesIndicativeNote =
      'أرصدة بعملات أجنبية معروضة بأسعار لقطتها المسجلة — قيم استرشادية '
      'حتى إعادة التقييم عند الإقفال';
  // س453 (تنفيذ D-220 — موجة الوحدات بأمر المالك): ألسنة الأصول
  // الثابتة والإهلاك.
  static const String homeAssetsNav = 'الأصول الثابتة';
  static const String homeAssetsNavDesc = 'بطاقات الأصول وأقساط إهلاكها الشهرية';
  static const String homePayrollNav = 'الرواتب والاستحقاقات';
  static const String homePayrollNavDesc = 'استحقاقات شهرية متكررة على المصروف مقابل 213';
  static const String homeBudgetsNav = 'التخطيط والموازنات التقديرية'; // س463
  static const String homeBudgetsNavDesc = 'تقدير لكل حساب بدورته مع مقارنة فعلي'; // س463: الدورات
  static const String homeAuditNav = 'سجل التدقيق';
  static const String homeAuditNavDesc = 'أحداث النظام الإلحاقية بفاعلها وزمنها';
  static const String fixedAssetsTitle = 'الأصول الثابتة والإهلاك';
  static const String fixedAssetsIntro =
      'بطاقة كل أصل بكلفته وعمره — والشراء سند دفع على حساب 121، '
      'والإهلاك قسط شهري على 599 بمجمعه 122.';
  static const String fixedAssetsAddAction = 'إضافة أصل';
  static const String fixedAssetsNameLabel = 'اسم الأصل';
  static const String fixedAssetsCostLabel = 'كلفة الأصل (ل.س)';
  static const String fixedAssetsSalvageLabel = 'قيمة الإنقاذ (اختياري)';
  static const String fixedAssetsLifeLabel = 'العمر بالأشهر';
  static const String fixedAssetsBoxLabel = 'صندوق الدفع';
  static const String fixedAssetsConfirmTitle = 'تأكيد شراء الأصل؟';
  static String fixedAssetsConfirmBody(Object? name, Object? cost,
          Object? months, Object? monthly) =>
      'سيُسجَّل الأصل «${name}» بكلفة ${cost} وعمر ${months} شهراً — شراؤه '
      'سند دفع من الصندوق على حساب 121، وقسط إهلاكه الشهري ${monthly} '
      'أول الشهر التالي.';
  static String fixedAssetsCreatedDone(Object? name) =>
      'سُجِّل الأصل «${name}» وسُدِّد شراؤه من الصندوق.';
  static const String fixedAssetsPostMonthAction = 'ترحيل أقساط الإهلاك';
  static const String fixedAssetsPostMonthConfirmTitle = 'ترحيل أقساط الإهلاك؟';
  static String fixedAssetsPostMonthConfirmBody(Object? months) =>
      'سيُرحَّل القسط التالي لكل أصل لم يكتمل إهلاكه — ${months} قسطاً '
      'بقيد عام (مدين 599 إهلاك / دائن 122 مجمع الإهلاك) بالتسلسل بلا قفز.';
  static String fixedAssetsPostMonthDone(Object? n) =>
      'رُحِّل ${n} قسط إهلاك.';
  static const String fixedAssetsPostMonthNone =
      'لا أقساط مستحقة الآن — كل الأصول إما مكتملة الإهلاك أو قسطها القادم مستقبلي.';
  static String fixedAssetsDepreciatedOf(Object? posted, Object? total) =>
      'أقساط مسددة ${posted} من ${total}';
  static const String fixedAssetsFullyDeprecipated = 'اكتمل إهلاكه';
  static String fixedAssetsBoughtOn(Object? date) => 'شُرِيَ في ${date}';
  static const String fixedAssetsEmpty = 'لا أصول مسجلة بعد — أضف أول أصل.';
  static const String fixedAssetsErrorSalvage =
      'قيمة الإنقاذ لا تصل الكلفة — لا عمر بلا إهلاك';
  static const String fixedAssetsErrorLife =
      'العمر بالأشهر بين 1 و600';
  static const String fixedAssetsErrorName = 'اسم الأصل بين 3 و80 حرفاً';
  static const String fixedAssetsErrorCost = 'كلفة الأصل موجبة';
  static const String fixedAssetsErrorDate = 'تاريخ الشراء غير سليم أو مستقبلي';
  static const String payrollTitle = 'الرواتب والاستحقاقات المتكررة';
  static const String payrollIntro =
      'استحقاق شهري متكرر: مدين حساب المصروف / دائن 213 مصروفات مستحقة — والدفع لاحقاً بسند دفع عادي على 213.';
  static const String payrollAddAction = 'تسجيل استحقاق';
  static const String payrollNameLabel = 'البيان';
  static const String payrollAccountLabel = 'كود حساب المصروف';
  static const String payrollAmountLabel = 'المبلغ (ل.س)';
  static const String payrollMonthLabel = 'الشهر (YYYY-MM-01)';
  static const String payrollConfirmTitle = 'تأكيد تسجيل الاستحقاق؟';
  static String payrollConfirmBody(Object? account, Object? month,
          Object? amount) =>
      'سيُسجَّل استحقاق متكرر على حساب $account لشهر $month بمبلغ '
      '$amount — قيد عام مدين المصروف / دائن 213 (بلا صندوق ولا سند: '
      'استحقاق لا دفع).';
  static String payrollCreatedDone(Object? month) =>
      'سُجِّل استحقاق شهر $month.';
  static String payrollAccountOf(Object? code) => 'حساب $code';
  static String payrollMonthOf(Object? month) => 'شهر $month';
  static const String payrollEmpty = 'لا استحقاقات مسجلة بعد — أضف أول استحقاق.';
  static const String payrollErrorName = 'البيان بين 3 و80 حرفاً';
  static const String payrollErrorAccount = 'كود حساب المصروف بين 2 و6 أرقام';
  static const String payrollErrorMonth = 'الشهر بصيغة YYYY-MM-01 غير مستقبلي';
  static const String payrollErrorAmount = 'المبلغ موجب';
  static const String budgetsTitle = 'التخطيط والموازنات التقديرية'; // س463: التسمية الموحدة بأمره
  static const String budgetsIntro =
      'سطر لكل حساب ورقة بدورته (سنة أو نصف أو ربع أو شهر) — والفعلي محسوب من القيود المُرحّلة داخل الدورة لحظة العرض (لا أرقام مخزنة).'; // س463
  static const String budgetsAddAction = 'إضافة سطر موازنة';
  static const String budgetsAccountLabel = 'كود حساب الهدف';
  static const String budgetsAmountLabel = 'تقدير الدورة (ل.س)'; // س463
  static String budgetsYearNote(Object? year, Object? period) =>
      'موازنة السنة $year — $period — سطر لكل حساب ورقة.'; // س463: الدورة بلسانها
  static const String budgetsConfirmTitle = 'تأكيد سطر الموازنة؟';
  static String budgetsConfirmBody(Object? account, Object? year,
          Object? amount) =>
      'سيُسجَّل تقدير $amount على حساب $account لسنة $year — أرقام تخطيط '
      'بلا قيود، والفعلي يقارن بها بالعرض.';
  static String budgetsSavedDone(Object? account) =>
      'سُجِّل سطر موازنة $account.';
  static String budgetsActualOf(Object? actual, Object? budgeted) =>
      'الفعلي $actual من تقدير $budgeted';
  static const String budgetsEmpty = 'لا سطور موازنة بعد — أضف أول سطر.';
  static const String budgetsErrorAccount = 'كود الحساب بين 2 و6 أرقام';
  static const String budgetsErrorYear = 'سنة الموازنة أربع خانات';
  static const String budgetsErrorAmount = 'التقدير موجب';
  // ═══ س463 (الموازنات التقديرية بالدورات): ألسنة الدورات ═══
  static const String budgetsPeriodYearLabel = 'سنة';
  static const String budgetsPeriodHalfLabel = 'نصف';
  static const String budgetsPeriodQuarterLabel = 'ربع';
  static const String budgetsPeriodMonthLabel = 'شهر';
  static const String budgetsPeriodPickLabel = 'اختر الشهر';
  static String budgetsPeriodHalfOf(Object? n) => 'النصف $n';
  static String budgetsPeriodQuarterOf(Object? n) => 'الربع $n';
  static String budgetsPeriodMonthOf(Object? n) => 'شهر $n';
  static const String budgetsPeriodFullYear = 'السنة كاملة';
  static const String budgetsErrorPeriod =
      'الدورة من الدورات الأربع وعنصرها برقمها الصحيح';
  static const String budgetsRowPeriodLabel = 'دورة السطر';
  static const String auditTitle = 'سجل التدقيق';
  static String auditEventOf(Object? entity, Object? action) =>
      '$entity — $action';
  static String auditEntityOf(Object? id) => 'الكيان $id';
  static String auditUserOf(Object? id) => 'المستخدم $id';
  static const String auditEmpty = 'لا أحداث مسجلة بعد — السجل يبنى بالعمل.';
  // ═══ س458 (سجل الشيكات — الوحدة الخامسة): لسان الشيكات ═══
  static const String homeChequesNav = 'سجل الشيكات';
  static const String homeChequesNavDesc = 'الشيكات الواردة والصادرة باستحقاقها وحسمها';
  static const String chequesTitle = 'سجل الشيكات';
  static const String chequesIntro = 'متابعة تشغيلية للشيكات بتاريخي التحرير والاستحقاق وحسمها — بلا قيود: الترحيل المحاسبي بسندك القائم على الحساب الجاري';
  static const String chequesEmpty = 'لا شيكات مسجلة بعد — أضف أول شيك.';
  static const String chequesBoxLabel = 'الحساب الجاري';
  static const String chequesNoBankBoxes = 'لا صندوق جارٍ بنكي بعد — أنشئه من شاشة الصناديق أولاً';
  static const String chequesPickBoxFirst = 'اختر الحساب الجاري البنكي للشيك';
  static String chequesRowLine(Object? box, Object? amount, Object? due, Object? status) =>
      '$box — $amount — يستحق $due ($status)';
  static const String chequesConfirmTitle = 'تأكيد تسجيل الشيك؟';
  static const String chequeAddAction = 'تسجيل شيك';
  static const String chequeNumberLabel = 'رقم الشيك';
  static const String chequePartyNumberLabel = 'رقم الجهة';
  static const String chequeIssueDateLabel = 'تاريخ التحرير (YYYY-MM-DD)';
  static const String chequeDueDateLabel = 'تاريخ الاستحقاق (YYYY-MM-DD)';
  static const String chequeAmountLabel = 'المبلغ (ل.س)';
  static const String chequeDirReceived = 'وارد (نتحصله)';
  static const String chequeDirIssued = 'صادر (نسدده)';
  static String chequeConfirmBody(Object? number, Object? direction, Object? amount, Object? due) =>
      'الشيك رقم $number — $direction — بمبلغ $amount بتاريخ استحقاق $due';
  static String chequeSavedDone(Object? number) =>
      'سُجِّل الشيك رقم $number';
  static const String chequesErrorNumber = 'رقم الشيك بين محرفين وأربعين';
  static const String chequesErrorParty = 'رقم الجهة فارغ أو أطول من أربعين محرفاً';
  static const String chequesErrorDirection = 'الاتجاه غير معروف — اختر وارداً أو صادراً';
  static const String chequesErrorDates = 'التاريخان بصيغة YYYY-MM-DD — والاستحقاق لا يسبق التحرير';
  static const String chequesErrorAmount = 'المبلغ موجب تحت السقف الكبير';
  static const String chequeStatusPending = 'قيد الانتظار';
  static const String chequeStatusSettledReceived = 'محصّل';
  static const String chequeStatusSettledIssued = 'مسدد';
  static const String chequeStatusReturned = 'مرتجع';
  static const String chequeStatusWord = 'الحالة';
  static const String chequeDetailTitle = 'تفاصيل الشيك';
  static String chequeSettledOn(Object? date) => 'حُسم بتاريخ $date';
  static const String chequeCollectTodayAction = 'تحصيل اليوم';
  static const String chequePayTodayAction = 'سداد اليوم';
  static const String chequeReturnAction = 'إرجاع (مرتجع)';
  static const String chequeSettleConfirmTitle = 'تأكيد حسم الشيك؟';
  static String chequeSettleConfirmBody(Object? number, Object? status) =>
      'الشيك رقم $number → $status اليوم';
  static const String chequeSettleDoAction = 'حسم';
  static String chequeSettleDone(Object? number, Object? status) =>
      'حُسم الشيك رقم $number ($status)';
  static const String inDocumentCurrency = 'بعملة المستند';
  static const String inStockShort = 'موجود';
  static String inUnit(Object? p1) => 'بوحدة ${p1}';
  static const String invoiceDetailsTitle = 'تفاصيل الفاتورة';
  static const String invoiceDiscountAmountHint = 'خصم الفاتورة بالمبلغ (ل.س)';
  static const String invoiceDiscountPercentHint = 'خصم الفاتورة بالنسبة';
  static String invoiceFromOrder(Object? p1) => 'فاتورة من أمر ${p1}';
  static String invoiceNewBadge(Object? p1) => '${p1} — جديد';
  static String invoiceOfNumber(Object? p1, Object? p2) => 'فاتورة ${p1} — ${p2}';
  static const String invoicePosted = 'رُحّلت الفاتورة';
  static const String invoicesCount = 'عدد الفواتير';
  static const String invoicesLog = 'سجل الفواتير';
  static const String invoicesLogCsv = 'سجل الفواتير.csv';
  static const String invoicesLogPdf = 'سجل الفواتير.pdf';
  static const String invoicesLogXlsx = 'سجل الفواتير.xlsx';
  static const String invoicesTitle = 'الفواتير';
  static const String itemNameLabel = 'اسم الصنف';
  static const String itemNumberLabel = 'رقم الصنف';
  static String itemWithNumber(Object? p1) => 'صنف #${p1}';
  static const String keepAsDraft = 'تركها مسودة';
  static const String last7DaysPreset = 'آخر ٧ أيام';
  static const String yesterdayPreset = 'أمس';
  static const String lastMonthPreset = 'الشهر الماضي';
  // س251/D-278: اللسان كمية وتاريخ (بكلمته «استبدال رقم الفاتورة
  // بالكمية») فبطل شطر «من فاتورة» — الكمية بوحدة الإدخال ذاتها.
  static String lastPriceWithParty(Object? p1, Object? p2) => 'آخر سعر مع ${p1} — ${p2}';
  static const String levelLabel = 'المستوى';
  static const String lineDiscountOptional = 'خصم السطر';
  static String lineTotal(Object? p1) => 'إجمالي السطر: ${p1}';
  static const String linesBaseUnitOnly = 'البنود';
  static const String newInvoice = 'فاتورة جديدة';
  static const String newInvoiceChooseType = 'فاتورة جديدة';
  static String newInvoiceOfType(Object? p1) => 'فاتورة جديدة — ${p1}';
  static const String noInvoiceWithId = 'لا فاتورة بهذا المعرف';
  static const String noInvoicesYet = 'لا فواتير بعد — أضف أول فاتورة بزر «فاتورة جديدة»';
  static const String noLines = 'لا بنود';
  static const String noParty = 'بلا طرف';
  static const String noPriceYet = 'بلا سعر بعد';
  static const String noSearchResults = 'لا نتائج مطابقة للبحث ضمن العرض الحالي';
  static const String noSupplier = 'بلا مورد';
  static const String notReceived = 'غير مستلم';
  static const String noteLabel = 'ملاحظة';
  static const String numberLabel = 'الرقم';
  static const String onAccountLabel = 'ذمة';
  static String orderReferencePrice(Object? p1) => 'سعر الأمر ${p1} المرجعي';
  static const String originInvoiceIdOptional = 'الفاتورة الأصلية (للمردود)';
  static const String originReferencePrice = 'سعر الأصل المرجعي';
  static String paidAndRemaining(Object? p1, Object? p2, Object? p3) => '${p1}المدفوع ${p2} · الباقي ${p3}';
  static const String paidLabel = 'المدفوع';
  static const String partialLabel = 'جزئي';
  static const String partyOrBoxLabel = 'الطرف / الصندوق';
  static const String paymentLabel = 'السداد';
  static const String postAction = 'ترحيل';
  static String postDraftBody(Object? p1, Object? p2, Object? p3) => '${p1} بمبلغ ${p2} ${p3}.\nالترحيل يُرحّل الفاتورة: تمس المخزون والدفتر والذمة وتُمنح رقمها النهائي — ولا رجوع بعده إلا بمردود.';
  static const String postDraftTitle = 'ترحيل المسودة؟';
  static const String postImmediateTitle = 'ترحيل المستند؟';
  static String postImmediateBody(Object? p1) => '${p1}.\nالترحيل يمس الدفتر والمخزون فوراً ويمنح رقمه النهائي — ولا رجوع بعده إلا بعملية معاكسة.';
  static const String postNowAction = 'ترحيل الآن';
  static String invoiceReturnOriginalNumberHint(Object? p1) => 'الفاتورة الأصل رقم ${p1} — الحقل أعلاه معرّفها الداخلي (للآلة)';
  static const String immediatePostAdjustmentLabel = 'تسوية الصندوق (عجز أو زيادة)';
  static const String immediatePostTransferLabel = 'تحويل بين الصناديق';
  static String postFailed(Object? p1, Object? p2) => 'تعذر الترحيل — ${p1}${p2}';
  static const String postNow = 'ترحيل الآن';
  static String postRejected(Object? p1) => 'رفض الترحيل: ${p1}';
  static String postRejectedWithReason(Object? p1, Object? p2) => 'رفض الترحيل: ${p1}${p2}';
  static const String postedLabel = 'المرحّلة';
  static String postedWithNumber(Object? p1) => 'رُحّلت برقم ${p1}';
  static const String previousYearPreset = 'السنة السابقة';
  static const String printAction = 'طباعة';
  static const String purchaseInvoiceType = 'فاتورة شراء — مشتريات';
  static const String purchasePriceLabel = 'سعر شراء';
  static const String purchaseReturnType = 'مردود شراء — مشتريات';
  static const String purchasesAllFilter = 'المشتريات كلها (الشراء ومردوده)';
  static const String purchasesAndReturns = 'الشراء ومردوده';
  static const String purchasesTypeFilter = 'شرائي (الشراء ومردوده)';
  static const String quickPrint = 'طباعة سريعة';
  static const String quickSearchNameCodeBarcode = 'بحث سريع بالاسم أو الكود أو الباركود';
  static const String receiptLabel = 'الاستلام';
  static const String receivedLabel = 'مستلم';
  static const String receiverLabel = 'المستلِم';
  static const String remainingLabel = 'الباقي';
  static const String responsibleSupplier = 'المورد المسؤول';
  static String responsibleSupplierFailed(Object? p1) => 'تعذر حفظ المورد المسؤول — ${p1}';
  static const String returnFromThisInvoice = 'مردود من هذه الفاتورة';
  static const String returnNoMatchingOrigin = 'لا أصل مطابق — والمرشّح فاتورة مرحّلة بنوعها حصراً (بيع لمردود البيع وشراء لمردود الشراء)';
  static const String returnPicker = 'منتقي المردود';
  static const String returnSeedFailed = 'تعذر تجهيز بذرة المردود — الأصل مرحّل بنوعه المطلوب حصراً';
  static const String salePriceLabel = 'سعر بيع';
  static const String salesAllFilter = 'المبيعات كلها (البيع ومردوده)';
  static const String salesAndReturns = 'البيع ومردوده';
  static const String salesInvoiceType = 'فاتورة بيع — مبيعات';
  static const String salesReturnType = 'مردود بيع — مبيعات';
  static const String salesTypeFilter = 'بيعي (البيع ومردوده)';
  static const String saveAndPost = 'حفظ وترحيل';
  static const String saveAnyway = 'حفظ على أي حال';
  static const String saveAsDraft = 'حفظ كمسودة';
  // D-303 (الموجة 6 — مفاتيح البحث أ و ب): اللسان يشمل المفتاحين
  // الجديدين — الملاحظة والمبلغ — إلى جانب الطرف والرقم القائمين.
  static const String searchPartyOrNumber = 'بحث بالطرف أو الرقم أو الملاحظة أو المبلغ';
  // س318 (د8 — D-321): عدسة الأرشيفات الثانوية — السندات والذمم.
  static const String searchReceivablesHint = 'ابحث باسم الطرف';
  static const String searchReturnOriginHint = 'بحث بالرقم أو الطرف أو المادة';
  // س318 (د8 — D-321): عدسة أرشيف السندات بتبويباته الثلاثة.
  static const String searchVouchersHint = 'ابحث برقم السند أو الجهة أو الصندوق';
  // س400 (ب-1): عدسة الشاشتين المستقلتين بألسنتهما الصادقة.
  static const String transfersSearchHint = 'ابحث برقم التحويل أو صناديقه';
  static const String adjustmentsSearchHint = 'ابحث برقم التسوية أو صندوقها أو سببها';
  static const String selectAllResults = 'تحديد كل النتائج';
  static const String serviceSuffix = ' (خدمة)';
  // D-258 (س244): مسار المشاركة الثنائي — الصيغة فالوجهة — وD-257:
  // الأيقونة أولاً واللسان ثانياً.
  static const String shareAction = 'مشاركة';
  static const String shareDestinationDownload = 'تنزيل';
  static const String shareDestinationDownloadSubtitle = 'إلى مجلد التنزيلات بلا حوار';
  static const String shareDestinationSave = 'حفظ على الجهاز';
  static const String shareDestinationSaveSubtitle = 'اختيار المكان والاسم بمنتقي النظام';
  static const String shareDestinationStepTitle = 'وجهة المشاركة';
  static String shareDownloadedDone(Object? p1) => 'تم التنزيل: ${p1}';
  static const String shareFormatCsvSubtitle = 'جدول للتحليل والمحاسبة';
  static const String shareFormatExcelSubtitle = 'جدول بيانات أكسل XLSX';
  static const String shareFormatPdfSubtitle = 'مستند للطباعة والمشاركة';
  static const String shareFormatStepTitle = 'صيغة الملف';
  static String shareFlowFailed(Object? p1, Object? p2) => 'تعذرت المشاركة — ${p1}${p2}';
  static const String shareScopeAllRecords = 'كل السجلات من البداية';
  static const String shareScopeAllRecordsSubtitle = 'الأوسع والافتراضي — السجل كامل التاريخ بلا مدى ولا فلاتر';
  static const String shareScopeDisplayed = 'المعروض حالياً';
  static const String shareScopeDisplayedSubtitle = 'ما تراه عينك على الشاشة الآن حرفاً';
  static const String shareScopeFiltered = 'نتيجة الفلاتر والمدى كاملة';
  static const String shareScopeFilteredSubtitle = 'كل ما يطابق الفلاتر والمدى السارية الآن';
  static const String shareScopeStepTitle = 'نطاق التصدير';
  static String shareSavedDone(Object? p1) => 'تم الحفظ: ${p1}';
  static String sizeKb(Object? p1) => '${p1} ك.ب';
  static String storedPriceOf(Object? p1) => 'سعر ${p1} المخزن';
  static String suggestedLastPurchase(Object? p1) => 'مقترح (آخر شراء): ${p1}';
  static String suggestionMostUsed(Object? p1) => 'اقتراح: ${p1} (الأكثر تداولاً)';
  static const String sumLabel = 'المجموع';
  static const String supplierNeedsParty = 'المورد';
  static const String thisMonthPreset = 'هذا الشهر';
  static const String thisYearPreset = 'هذا العام';
  static const String todayPreset = 'اليوم';
  static const String totalQuantities = 'مجموع الكميات';
  static String totalWithAmount(Object? p1, Object? p2) => 'الإجمالي ${p1} ${p2}';
  static const String typeLabel = 'النوع';
  static String unitBase(Object? p1) => 'الوحدة: ${p1} (الأساسية)';
  static const String unitLabel = 'الوحدة';
  static const String unitPriceLabel = 'سعر الوحدة';
  static String unitWithFactor(Object? p1, Object? p2) => 'الوحدة: ${p1} ×${p2}';
  static const String warehouseForGoods = 'المستودع (للبضاعة — الخدمة بلا مستودع)';

  // ===== الإعدادات — الشاشة الكبرى الثانية (2,524 سطراً قبل الدفعة) =====
  static const String addressLabel = 'العنوان';
  static const String agentCollectionsTitle = 'تحصيلات المندوب';
  static const String allowDraftOverStock = 'السماح بحفظ مسودة أكبر من المتاح';
  static const String appFontTitle = 'خط التطبيق والطباعة';
  static String appTitleWith(Object? p1) => 'دِقَّة ${p1}';
  static String appTitleWithMinor(Object? p1, Object? p2) => 'دِقَّة ${p1}.${p2}';
  static String appVersionLine(Object? p1) => 'دِقَّة v.${p1}';
  static const String autoBackupAdvanced = 'خيارات متقدمة';
  static const String autoBackupDaily = 'يومي';
  static const String autoBackupDueNow = 'مستحقة الآن — لحاق الدخول';
  static const String autoBackupFirstDailyHint = 'عند التفعيل تُنشأ أول نسخة يومية عند الدخول إلزاماً';
  static const String autoBackupHourly = 'ساعي';
  static String autoBackupLastSuccess(Object? p1) => 'آخر نسخة ناجحة: ${p1}';
  static const String autoBackupMonthly = 'شهري';
  static String autoBackupNextDue(Object? p1) => 'الموعد القادم: ${p1}';
  static const String autoBackupOffWarning = 'النسخ الآلي متوقف — لا تُنشأ نسخ تلقائية حتى تفعيله';
  static String autoBackupQuota(Object? p1, Object? p2) => 'الحصة: ${p1} من ${p2}';
  static const String autoBackupTitle = 'النسخ الآلي';
  static const String autoBackupWeekly = 'أسبوعي';
  static const String autoBackupWorksWhileRunning = 'يعمل أثناء تشغيل التطبيق';
  static const String autoBackupYearly = 'سنوي عند إقفال السنة';
  static const String backupContentTitle = 'محتوى النسخة';
  static String backupCreateFailed(Object? p1, Object? p2) => 'تعذر إنشاء النسخة — ${p1}${p2}';
  static const String backupCreated = 'أُنشئت النسخة الاحتياطية';
  static const String backupDefaultName = 'نسخة احتياطية دِقَّة';
  static String backupExportFailed(Object? p1, Object? p2) => 'تعذر إخراج النسخة — ${p1}${p2}';
  static String backupFileLocked(Object? p1) => 'ملف واحد للقاعدة كاملة — مقفلة بكلمة مرورك (جيل ${p1}): تُفك بكلمة المرور أو رمز الاسترداد على أي جهاز';
  static const String backupFilePathLabel = 'مسار ملف النسخة الاحتياطية';
  static const String backupFilePlain = 'ملف واحد للقاعدة كاملة — غير مشفرة';
  static const String backupFileProgramKey = 'ملف واحد للقاعدة كاملة — مشفرة بمفتاح البرنامج (جيل v2): تُفتح داخل التطبيق نفسه فحسب على أي جهاز';
  static String backupFileVaulted(Object? p1) => 'ملف واحد للقاعدة كاملة — مشفرة بمفتاح هذا الجهاز (جيل ${p1}): تُفك هنا صمتاً وبرمز الاسترداد على جهاز آخر';
  static String backupIncludesImages(Object? p1, Object? p2) => 'النسخة تتضمن صور الأصناف (${p1} ملفاً — صور الأصناف: ${p2}) في ملف ثانٍ مغلّف بنفس المفتاح';
  static const String backupNoImages = 'النسخة بلا صور — مجلد الصور فارغ أو غائب';
  static const String backupPathLabel = 'مسار النسخة:';
  static String backupQuotaGb(Object? p1) => 'حصة مجلد النسخ: ${p1}GB';
  static const String backupRestoreTitle = 'النسخ والاستعادة';
  static const String backupsCatalogTitle = 'كتالوج النسخ (تحقق/استعادة/تصدير/حذف)';
  static const String changeMyPassword = 'تغيير كلمة مروري';
  static const String changePasswordTitle = 'تغيير كلمة المرور';
  static const String checkNowAction = 'فحص الآن';
  static const String checkingNow = 'جارٍ الفحص…';
  static const String chooseBackupFile = 'اختيار ملف النسخة';
  static const String chooseBackupPathFirst = 'حدد مسار ملف النسخة أولاً';
  static const String companyDataSaved = 'حُفظت بيانات المنشأة — تظهر أول المطبوعات';
  static const String companyDataTitle = 'بيانات المنشأة';
  static const String companyNameMandatory = 'اسم المنشأة إلزامي';
  static const String companyNameRequired = 'اسم المنشأة (إلزامي)';
  static const String confirmMismatchShort = 'التأكيد يخالف';
  static const String confirmPassword = 'تأكيد كلمة المرور';
  static const String confirmPasswordField = 'تأكيد كلمة المرور الجديدة';
  static const String continueAction = 'متابعة';
  static const String continueUnencrypted = 'متابعة بدون تشفير';
  static const String copyAction = 'نسخ';
  static const String copyImagesAction = 'نسخ الصور';
  static const String counterDigitsLabel = 'عدد خانات العدّاد بعد السنة (3–8)';
  static String counterDigitsRange(Object? p1, Object? p2) => 'عدد الخانات يجب أن يكون بين ${p1} و ${p2}';
  static const String counterDigitsSaved = 'تم حفظ عدد خانات العدّاد — يسري على الأرقام الجديدة';
  static const String createBackupAction = 'إنشاء نسخة احتياطية';
  static const String currenciesTitle = 'العملات وأسعار الصرف';
  static const String currentPasswordField = 'كلمة المرور الحالية';
  static const String currentPasswordRequired = 'الكلمة الحالية إلزامية — لا جلسة بلا تحقق';
  static const String currentUser = 'المستخدم الحالي';
  static const String custodyCapCleared = 'حُفظ — بلا سقف عهدة (السلوك القائم بلا حدّ)';
  static const String custodyCapInvalid = 'قيمة غير صالحة — أدخل عدداً صحيحاً بوحدة صغرى من العملة الأساسية أو اتركه فارغاً لإلغاء السقف';
  static const String custodyCapLabel = 'سقف العهدة بالليرة (فارغ: بلا سقف)';
  static String custodyCapSaved(Object? p1) => 'حُفظ السقف: ${p1} — تجاوزه يمنع تحصيلاً جديداً حتى تسليم المعلَّق';
  static const String dataImportTitle = 'استيراد البيانات';
  // ── س2 (موجة م8-1): فحص سلامة البيانات القائم عند الطلب ──
  static const String dataIntegrityTitle = 'فحص سلامة البيانات';
  static const String dataIntegrityCheckNow = 'افحص الآن';
  static const String dataIntegrityCheckClean = 'بياناتك سليمة — لا مخالفات قائمة.';
  static String dataIntegrityCheckCounts(Object? p1, Object? p2) => 'مكرر بعد التوحيد: ${p1} — بيانات غير منقّاة: ${p2}';
  static String dataIntegrityCheckMore(Object? p1) => 'و${p1} مخالفة أخرى.';
  static const String dataIntegrityFixAction = 'إصلاح البيانات غير المنقّاة';
  static String dataIntegrityFixConfirm(Object? p1) => 'سيُنقّى ${p1} حقلاً من العلامات غير المرئية والفراغات الطرفية — والمكرر بعد التوحيد لا يُمس (قرارك بطاقةً بطاقة). هل تتابع؟';
  static const String dataIntegrityFixProceed = 'تابع الإصلاح';
  static String dataIntegrityFixDone(Object? p1) => 'نُقّي ${p1} حقلاً — وهذا فحص جديد بعد الإصلاح.';
  static String dataIntegrityCheckFailed(Object? p1, Object? p2) => 'تعذر فحص سلامة البيانات — ${p1}${p2}';
  static const String dataSecurityTitle = 'البيانات والأمان';
  static const String diagnosticsTitle = 'التشخيص ومرجع الأخطاء';
  static const String displayOptionsTitle = 'خيارات العرض';
  static const String displaySectionTitle = 'العرض والمظهر';
  static const String draftsHoldStock = 'مسودات البيع تحجز الكمية';
  static const String eightCharsHint = '8 محارف فأكثر';
  static const String exportBackupAction = 'إخراج النسخة';
  static const String fifteenMinutes = '15 دقيقة';
  static String filePickerFailed(Object? p1, Object? p2) => 'تعذر فتح منتقي الملفات — ${p1}${p2}';
  static String filesCountSuffix(Object? p1) => ' (${p1} ملفاً)';
  static const String finalConfirmTitle = 'التأكيد الأخير';
  static const String finalRestore = 'استعادة نهائية';
  static const String fullBackupTitle = 'النسخ الاحتياطي الكامل';
  static const String fullRestoreAction = 'الاستعادة الكاملة';
  static const String generateRecoveryCode = 'توليد رمز الاسترداد';
  static const String hijriBesideGregorian = 'التاريخ الهجري بجانب الميلادي';
  static const String identitySectionTitle = 'الهوية والصلاحيات';
  static const String idleLockTitle = 'الخمول وقفل الجهاز';
  static const String imagesBackupCreated = 'أُنشئت نسخة الصور';
  static String imagesBackupFailed(Object? p1, Object? p2) => 'تعذر إنشاء نسخة الصور — ${p1}${p2}';
  static const String imagesFileLabel = 'ملف الصور:';
  static String imagesFileStandalone(Object? p1, Object? p2) => 'ملف صور مستقل (${p1} ملفاً — صور الأصناف: ${p2})';
  static String imagesRestoreFailed(Object? p1, Object? p2) => 'تعذرت استعادة الصور — ${p1}${p2}';
  static String imagesRestored(Object? p1) => 'استُعيدت صور الأصناف (${p1} ملفاً) — بلا مساس بالبيانات';
  static const String includeItemImages = 'تضمين صور الأصناف';
  static String integrityCheckFailed(Object? p1, Object? p2) => 'تعذر تنفيذ الفحص — ${p1}${p2}';
  static const String integrityChecksTitle = 'فحص الثوابت';
  static const String itemImagesInPrints = 'صور الأصناف في المطبوعات';
  static String itemImagesSummary(Object? p1, Object? p2) => 'صور الأصناف: ${p1}${p2} — في ملف ثانٍ مجاور بنفس المفتاح';
  static String kilobytesCount(Object? p1) => '${p1} كيلوبايت';
  static const String lockAfterIdle = 'قفل الجلسة بعد خمول';
  static const String lockBackupExplainer = 'النسخ الجديدة تُكتب بجيل v7 المقفل: تُفك بكلمة المرور أو رمز الاسترداد على أي جهاز — فضع كلمة تعرفها وحداً وسجّل الرمز خارج الجهاز. نسخك القديمة تبقى كما هي.';
  static const String lockBackupWithPassword = 'قفل النسخ بكلمة مرور';
  static const String lockSwitchUser = 'قفل وتبديل المستخدم';
  static String megabytesCount(Object? p1) => '${p1} ميغابايت';
  /// س487 (BG-4): سلم الأحجام الثالث لملفات النسخ.
  static String gigabytesCount(Object? p1) => '${p1} غيغابايت';
  static String minutesCount(Object? p1) => '${p1} دقائق';
  static const String monthNamesInternational = 'دولية';
  static const String monthNamesLabel = 'أسماء الأشهر';
  static const String monthNamesShami = 'شامية';
  static const String moreActionsLabel = 'أفعال أخرى';
  static const String newPasswordField = 'كلمة المرور الجديدة';
  static const String newPasswordRequired = 'الكلمة الجديدة إلزامية — لا فراغات';
  static const String noImagesYet = 'بلا صور بعد';
  static const String noSessionUser = 'لا صاحب جلسة لتغيير كلمته';
  static const String notCreatedYet = 'لم تُنشأ بعد';
  static String numberingPreview(Object? p1) => 'معاينة: «فاتورة بيع ${p1}»';
  static const String numberingTitle = 'ترقيم المستندات';
  static const String okAction = 'حسناً';
  static const String oneMinute = 'دقيقة واحدة';
  static const String openImportScreen = 'فتح شاشة الاستيراد';
  static const String operationsTitle = 'العمليات';
  static const String passwordChanged = 'تم تغيير كلمة المرور';
  static const String passwordConfirmMismatch = 'التأكيد لا يطابق الكلمة الجديدة';
  static const String passwordOrCodeHint = 'كلمة المرور أو رمز الاسترداد — للنسخ القديمة والمقفلة ونسخ جهاز آخر (نسخ هذا الجهاز تُفتح تلقائياً)';
  static const String passwordWithHint = 'كلمة المرور (8 محارف فأكثر)';
  static const String phoneLabel = 'الهاتف';
  static String previewOf(Object? p1) => 'معاينة: ${p1}';
  static const String programKeyDefault = 'الافتراضي — لا يفتح النسخة إلا التطبيق نفسه على أي جهاز';
  static const String programKeyEncryption = 'تشفير النسخة بمفتاح البرنامج';
  static const String recordedIt = 'سجّلته';
  static const String recoveryCodeBody = 'يفك النسخ المقفلة عندما تُنسى الكلمة أو على جهاز ثانٍ. اكتبه ورقياً الآن — وبقيته بالخزنة قابل للعرض من هذه البطاقة في أي وقت.';
  static const String recoveryCodeCopied = 'نُسخ الرمز للحافظة';
  static const String recoveryCodeLabel = 'رمز الاسترداد';
  static const String recoveryPasswordBody = 'اكتب كلمة مرور دخولك لتأكيد عرض رمز الاسترداد';
  static const String recoveryPasswordTitle = 'تأكيد كلمة المرور';
  static const String recoveryPasswordWrong = 'كلمة المرور غير مطابقة — الرمز لا يُعرض';
  static const String recoveryCodeShort = 'يفك النسخ المقفلة عند نسيان الكلمة أو على جهاز ثانٍ.';
  static const String recoveryCodeTitle = 'رمز الاسترداد — سجّله خارج الجهاز';
  static const String removeLockAction = 'إزالة القفل';
  static const String removeLockExplainer = 'النسخ الجديدة تُكتب بمفتاح هذا الجهاز (جيل الخزنة v4): تُفك هنا صمتاً وبرمز الاسترداد على جهاز آخر. النسخ المقفلة القائمة تبقى بكلمة مرورها ورمز استردادها ولا تتأثر بشيء.';
  static const String removeLockTitle = 'إزالة قفل النسخ؟';
  static const String replaceAllConfirm = 'متأكد من الاستبدال الكامل للقاعدة؟';
  static const String restoreBackupBody = 'ستُستبدل القاعدة الحالية كاملة بالنسخة المختارة — كاملاً أو لا شيء. تُلتقط نسخة رجوع آلية قبل الاستعادة، وهي طريق الرجوع الوحيد.';
  static const String restoreBackupTitle = 'استعادة نسخة احتياطية؟';
  static const String restoreDone = 'تمت الاستعادة';
  static const String restoreEllipsis = 'استعادة…';
  static String restoreFailed(Object? p1, Object? p2) => 'تعذرت الاستعادة — ${p1}${p2}';
  static const String restoreImagesAction = 'استعادة الصور';
  static const String restoreImagesBody = 'سيُستبدل مجلد الصور الحالي كاملاً بمحتوى الملف — بلا أي مساس بالبيانات. التراجع الآن لم يُمسّ شيئاً.';
  static const String restoreImagesShort = 'استعادة صور';
  static const String restoreImagesTitle = 'استعادة صور من ملف مستقل؟';
  static const String restoreImagesWillEmpty = 'مجلد الصور الحالي سيُستبدل بفراغ — والصور القديمة محفوظة في نسخة ما قبل الاستعادة (طريق الرجوع).';
  static String restoreIncludesImages(Object? p1) => 'النسخة تتضمن صور الأصناف (${p1} ملفاً)';
  static const String restoreNoImages = 'النسخة بلا صور';
  static const String restoreRollbackAt = 'استُبدلت القاعدة كاملة. نسخة ما قبل الاستعادة (طريق الرجوع) في:';
  static const String restoreRollbackImagesAt = 'ولقطة صورها المرافقة:';
  static const String revertAction = 'تراجع';
  static const String safeCancel = 'إلغاء آمن';
  static const String salesDraftsTitle = 'مسودات البيع';
  static const String salesPoliciesTitle = 'سياسات البيع';
  static const String saveAction = 'حفظ';
  static const String saveCounterDigits = 'حفظ عدد خانات العدّاد';
  static const String saveCustodyCap = 'حفظ سقف العهدة';
  static String saveFailed(Object? p1) => 'تعذر الحفظ — ${p1}';
  static const String saveNewPassword = 'حفظ الكلمة الجديدة';
  static const String scheduledBackupTitle = 'النسخ الاحتياطي المجدول (ساعي/يومي/أسبوعي/شهري)';
  static const String securitySessionTitle = 'الأمان والجلسة';
  static const String settingsTitle = 'الإعدادات';
  static const String showCodeAction = 'عرض الرمز';
  static const String showRecoveryCode = 'عرض رمز الاسترداد';
  static const String standaloneImagesBackup = 'نسخة الصور المستقلة';
  static const String storageManagerTitle = 'إدارة التخزين (العرض والتنظيف الذكي)';
  static const String taxNumberOptional = 'الرقم الضريبي (اختياري)';
  static const String themeTitle = 'المظهر';
  static const String trialModeDeferred = 'المجرد غير مبدأ هذه الجلسة (وضع اختبار) — النسخ اليدوي أعلاه يعمل كاملاً.';
  static const String unencryptedBackup = 'نسخة بدون تشفير';
  static const String unencryptedWarning = 'كل من يملك الملف سيقرأ القاعدة كاملة بدون كلمة مرور. إلغاء التشفير قرار واعٍ — متابعة بدون تشفير؟';
  static const String v2PlainSummary = 'النسخ بلا كلمة مرور (جيل v2 بمفتاح البرنامج) — القفل اختياري';
  static const String v3LockedSummary = 'النسخ مقفلة بكلمة مرور (جيل v7) — تُفك بالكلمة أو رمز الاسترداد';
  static const String v4VaultSummary = 'النسخ بمفتاح هذا الجهاز (جيل الخزنة v4) — تُفك هنا صمتاً وبرمز الاسترداد على جهاز آخر — القفل بكلمة اختياري فوقها';
  static String vaultLockFailed(Object? p1, Object? p2) => 'فشل حفظ القفل بالخزنة — لم يُعيّن — ${p1}${p2}';
  static const String vaultRecoveryCode = 'رمز استرداد الخزنة';
  static const String vaultRecoveryCodeBody = 'يفك نسخ الجيل الرابع والخامس على جهاز آخر غير هذا — والمقفلة (v7 وما قبلها) بالكلمة أو هذا الرمز: ثبّت التطبيق ثم اكتب الرمز بحقل كلمة المرور عند الاستعادة.\nاكتبه ورقياً خارج الجهاز — نسخ هذا الجهاز تُفك صامتة بلا أي رمز.';
  static const String vaultRecoverySummary = 'رمز استرداد الخزنة — يُطلب مرة واحدة عند أول تشغيل، ويعاد عرضه من هنا (يفك نسخ v4 على جهاز آخر)';

  static const String weekStartLabel = 'أول الأسبوع';
  static const String weekStartMonday = 'الاثنين';
  static const String weekStartSaturday = 'السبت';
  static const String weekStartSunday = 'الأحد';
  // ===== التقارير — الشاشة الكبرى الثالثة (2,359 سطراً قبل الدفعة) =====
  static const String accountLabel = 'الحساب';
  static const String activeLabel = 'نشط';
  static const String agingDesc = 'كل طرف بمبلغه المفتوح موزعاً على فترات التأخر عن الاستحقاق';
  static String agingOf(Object? p1) => 'أعمار الذمم — ${p1}';
  static const String agingPdf = 'أعمار الذمم.pdf';
  static const String agingPeriods = 'فترات الأعمار';
  static const String agingTitle = 'أعمار الذمم';
  static const String assetsLabel = 'أصول';
  static String assetsLiabilitiesEquity(Object? p1, Object? p2, Object? p3) => 'الأصول ${p1} · الخصوم ${p2} · الحقوق ${p3}';
  static const String averageLabel = 'المتوسط';
  static String balanceInStock(Object? p1) => 'رصيد ${p1} في المخزون';
  static const String balanceLabel = 'الرصيد';
  static const String balanceSheetDesc = 'الأصول والخصوم وحقوق الملكية إلى تاريخ — وبشارة المعادلة';
  static const String balanceSheetTitle = 'الميزانية العمومية';
  static const String baseSuffix = ' (الأساسية)';
  static const String bookLabel = 'الدفتر';
  static const String bookVarianceAlert = 'ميل دفتري! راجع فوراً';
  static const String booksMatchingTitle = 'الدفاتر والمطابقة';
  static const String bothTotalsBalanced = 'المجموعان متوازنان ✓';
  static const String boxLabel = 'الصندوق';
  static const String boxesAndReceivablesTitle = 'الصناديق والذمم';
  static const String boxesBalanceBase = 'رصيد الصناديق (أساسي)';
  static const String boxesReportDesc = 'رصيد كل صندوق بمعادلة الصندوق ذاتها — والمعطل بشارته لا يُخفى';
  static const String boxesReportTitle = 'تقرير الصناديق';
  static const String boxesTitle = 'الصناديق والبنوك';
  static const String byLedgerEntries = 'بالقيود';
  static const String byMovements = 'بالحركات';
  static const String byTypeLabel = 'حسب النوع';
  static const String creditLabel = 'دائن';
  static const String currencyCentersDesc = 'كل عملة بصناديقها وفواتيرها المفتوحة ومكافئها بالأساسية ومآخر سعر مسجل';
  static const String currencyCentersTitle = 'مراكز العملات';
  static const String currencyLabel = 'العملة';
  static const String currentPeriodResult = 'نتيجة الفترة الجارية';
  static const String dailyReportsTitle = 'التقارير';
  static String debitCreditOf(Object? p1, Object? p2) => 'مدين ${p1} · دائن ${p2}';
  static const String debitLabel = 'مدين';
  static const String detailLabel = 'التفصيل';
  static const String directionLabel = 'الاتجاه';
  static String dueDateWith(Object? p1, Object? p2) => 'الاستحقاق: ${p1} · ${p2}';
  static const String dueToday = 'استحقاق اليوم';
  static const String enterRangeThenView = 'أدخل المدى ثم اضغط «عرض»';
  static String emergencyRestoreConfirmBody(Object? p1) => 'سيُستبدل ملف القاعدة المعطوب كاملاً بنسخة ${p1}.\nلا تراجع تلقائياً بعد الطوارئ — الملف المعطوب يُحفظ جانباً، ودخول البرنامج بعد الإقلاع بمدير من النسخة المستعادة.';
  static const String emergencyRestoreDoneBody = 'استُبدل ملف القاعدة بالنسخة المستعادة. اضغط «إعادة المحاولة» ليفتح البرنامج عليها — ثم ادخل بمدير من النسخة نفسها.';
  static const String emergencyRestoreDoneTitle = 'اكتملت الاستعادة الطارئة';
  static const String emergencyRestoreTitle = 'استعادة طارئة';
  static String entriesVsStock(Object? p1, Object? p2) => 'القيود: ${p1} · المخزون: ${p2}';
  static const String entryLabel = 'القيد';
  static const String equationBalanced = 'المعادلة متوازنة ✓ — الأصول تساوي الخصوم وحقوق الملكية';
  static const String equationNotBalanced = 'المعادلة غير متوازنة — راجع فوراً!';
  static const String equityLabel = 'حقوق ملكية';
  static const String financialStatementsTitle = 'القوائم المالية';
  static const String fromDateArabicHint = 'من تاريخ (سنة-شهر-يوم)';
  static const String fromResultAccountsToDate = 'من حسابات النتيجة حتى التاريخ';
  static const String generalEntry = 'قيد عام';
  static const String inactiveLabel = 'معطل';
  static const String incomeStatementDesc = 'الإيرادات والمصروفات وصافي النتيجة بمدى تاريخ — من أنواع الحسابات';
  static const String incomeStatementTitle = 'قائمة الدخل';
  static String invoiceNumber(Object? p1) => 'فاتورة ${p1}';
  static const String invoicesGroupTotal = 'إجمالي الفوهج';
  static const String itemSalesMovementDesc = 'بيع ومردود بيع بمدى تاريخ — والصافي مشتق لا مخزن';
  static const String itemSalesMovementTitle = 'مبيعات وحركة الأصناف';
  static const String itemSingular = 'صنف';
  static const String itsDate = 'تاريخه';
  // س400 (ب-1): مفاتيح شاشة قيد اليومية — الإدخال الجديد على محركه
  // الكامل (createMoveDraft فpostMove) خلف صلاحية الدفتر.
  static const String journalEntryTitle = 'قيد اليومية';
  static const String journalLinesLabel = 'أسطر القيد';
  static const String journalAddLine = 'إضافة سطر';
  static const String journalRemoveLine = 'حذف السطر';
  static const String journalPickAccountHint = 'اختر حساب السطر';
  static const String journalPostedDone = 'رُحِّل القيد بنجاح';
  static const String journalBookDesc = 'كل قيد بأسطره بترتيب الزمن — ومجموعاه متوازنان';
  static const String journalBookTitle = 'دفتر اليومية';
  static const String journalPdf = 'دفتر اليومية.pdf';
  static const String lastRateRecorded = 'آخر سعر مسجل';
  static const String liabilitiesLabel = 'خصوم';
  static String lossOf(Object? p1) => 'خسارة ${p1}';
  static const String managementTitle = 'الإدارة';
  static const String matchCorrect = 'المطابقة صحيحة ✓ — رصيد القيود يساوي قيمة المخزون';
  static const String matchedCheck = 'مطابق ✓';
  static const String matchedLabel = 'مطابق';
  static const String netLabel = 'الصافي';
  static String netOf(Object? p1, Object? p2) => 'الصافي ${p1} × ${p2}';
  static const String netResult = 'صافي النتيجة';
  static const String noBoxesYet = 'لا صناديق بعد';
  static const String noEntriesInRange = 'لا قيود مرحّلة في هذا المدى';
  static const String noMovementInRange = 'لا حركة في هذا المدى';
  static const String noOpenReceivables = 'لا ذمم مفتوحة — كل الفواتير مصفاة';
  static const String noReceivables = 'لا ذمم — كل الحسابات مصفاة';
  static const String noReceivablesOfType = 'لا ذمم في هذا النوع';
  static const String noStockMovesYet = 'لا حركات مخزون بعد';
  static const String noStockYet = 'لا مخزون بعد';
  static const String notBalanced = 'غير متوازن — راجع فوراً!';
  static const String notDue = 'غير مستحق';
  static const String openInvoices = 'فواتير مفتوحة';
  static String overdueDays(Object? p1) => 'متأخر ${p1} يوماً';
  static String partyOf(Object? p1) => 'الطرف: ${p1}';
  // ن-37 (س324): مراكز العملات بثلاثة أرقام صادقة — نقد ومدين ودائن
  // لا رقماً واحداً يجمع المستحق لك مع المستحق عليك بالنقد.
  static const String payableDueBase = 'مستحق عليك (بالأساس)';
  static const String payableDueCurrency = 'مستحق عليك (بعملة الفاتورة)';
  static const String payableFromPurchases = 'الدائنة — فواتير الشراء';
  static const String payableLabel = 'الدائنة';
  static const String payableTypeSide = 'الدائنة — نحن مدينون لهم';
  static const String payablesSide = 'الذمم الدائنة (نحن مدينون لهم)';
  static const String periodsClosingDesc = 'إقفال فترة وما فيها يثبّت إلى الأبد — والفك طارئ بسبب نصي إلزامي';
  static const String periodsClosingTitle = 'الفترات والإقفال';
  static String profitOf(Object? p1) => 'ربح ${p1}';
  static String purchasesOf(Object? p1) => 'مشتريات ${p1}';
  static const String purchasesReportDesc = 'المستقل — شراء ومردود شراء بمدى تاريخ';
  static const String purchasesReportTitle = 'تقرير المشتريات';
  static String purchasesReturnsDetail(Object? p1, Object? p2, Object? p3, Object? p4) => 'شراء ${p1} × ${p2} · مردود ${p3} × ${p4}';
  static const String receivableFromSales = 'المدينة — فواتير البيع';
  static const String receivableLabel = 'المدينة';
  static const String receivableTypeSide = 'المدينة — هم يدينون لنا';
  static const String receivablesPayablesDesc = 'صافي كل طرف — هم يدينون لنا / نحن مدينون لهم';
  static const String receivableDueBase = 'مستحق لك (بالأساس)';
  static const String receivableDueCurrency = 'مستحق لك (بعملة الفاتورة)';
  static const String receivablesPayablesTitle = 'الذمم المدينة والدائنة';
  static const String receivablesSide = 'الذمم المدينة (هم يدينون لنا)';
  static String salesOf(Object? p1) => 'مبيعات ${p1}';
  static String salesReturnsDetail(Object? p1, Object? p2, Object? p3, Object? p4) => 'بيع ${p1} × ${p2} · مردود ${p3} × ${p4}';
  static const String semicolonSpace = '؛ ';
  static const String sideLabel = 'الجانب';
  static const String stockAndMovementTitle = 'المخزون والحركة';
  static const String stockLabel = 'المخزون';
  static const String stockLedgerMatchDesc = 'رصيد المخزون بالقيود مقابل قيمته بالحركات — لكل صنف والإجمالي';
  static const String stockLedgerMatchTitle = 'مطابقة دفتر المخزون';
  static const String stockReportDesc = 'الكمية والقيمة الدفترية لكل صنف — والمتوسط عرضاً حصراً';
  static const String stockReportTitle = 'تقرير المخزون';
  static const String theyOweUs = 'هم يدينون لنا';
  static const String theyOweUsOpen = 'هم يدينون لنا — الفواتير المفتوحة';
  static const String toDateArabicHint = 'إلى تاريخ (سنة-شهر-يوم)';
  static const String toDateWithFormat = 'إلى تاريخ (YYYY-MM-DD)';
  static const String totalAssets = 'إجمالي الأصول';
  static const String totalByEntries = 'إجمالي بالقيود';
  static const String totalByMovements = 'إجمالي بالحركات';
  static const String totalCredit = 'مجموع الدائن';
  static const String totalDebit = 'مجموع المدين';
  static const String totalEquity = 'إجمالي حقوق الملكية';
  static const String totalExpenses = 'إجمالي المصروفات';
  static const String totalLiabilities = 'إجمالي الخصوم';
  static String totalOf(Object? p1) => 'الإجمالي ${p1}';
  static const String totalRevenues = 'إجمالي الإيرادات';
  static String totalsDebitCredit(Object? p1, Object? p2) => 'مجموع المدين ${p1} — مجموع الدائن ${p2}';
  static const String trialBalanceDesc = 'أرصدة الحسابات من المرحّل لحظة الطلب — ومجموعاه متوازنان';
  static const String trialBalanceTitle = 'ميزان المراجعة';
  static const String trialBalanced = 'الميزان متوازن ✓';
  static const String trialBalancedFull = 'الميزان متوازن ✓ — مجموعا الجانبين متساويان';
  // R-3 (م10): صف الحسابات المجهولة بالميزان — لا تخطياً صامتاً.
  static String trialBalanceUnknownAccounts(Object? p1) =>
      'حسابات مجهولة (${p1})';
  static const String trialBalanceUnknownNoStatement =
      'لا كشف حساب لحساب مجهول — يُصحّح من دليل الحسابات';
  static const String trialNotBalanced = 'الميزان غير متوازن — راجع فوراً!';
  static const String unspecifiedLabel = 'غير محدد';
  static const String valueLabel = 'القيمة';
  static const String varianceLabel = 'الميل';
  static String varianceOf(Object? p1) => 'ميل ${p1}';
  static String warehouseAndAverage(Object? p1, Object? p2) => 'المستودع: ${p1} · المتوسط: ${p2}';
  static const String warehouseLabel = 'المستودع';
  static const String weOweThem = 'نحن مدينون لهم';
  static const String weOweThemOpen = 'نحن مدينون لهم — الفواتير المفتوحة';
  static String withEntryAndDesc(Object? p1, Object? p2, Object? p3) => '${p1} · قيد ${p2} · ${p3}';
  static const String zeroLabel = 'صفر';

  // ===== شاشة البدء والرئيسية (س233 — D-233 المرحلة أ/4) =====
  static const String homeBackupActive = 'النسخ الآلي: يعمل';
  static const String homeBackupFailed = 'فشلت آخر نسخة آلية';
  static const String homeBackupPaused = 'النسخ الآلي: متوقف';
  static const String homeSyncActive = 'المزامنة: مفعلة';
  static const String splashAppName = 'دِقَّة';
  static const String splashStageAppDir = 'تهيئة مجلد التطبيق';
  static const String splashStageLegacyAdopt = 'تبني قاعدة الجيل السابق';
  static const String splashStageLogRootVault =
      'حمل جذر السجلات وفتح الخزنة';
  static const String splashStageOpenDatabase =
      'فتح قاعدة البيانات وترقية المخطط — أول فتح بعد التحديث يستغرق '
      'وقتاً أطول مرة واحدة (تحسين المخطط والفهارس)';
  static const String splashStageSetupCheck = 'فحص التهيئة';
  static const String splashStageUpgradeSnapshot =
      'لقطة الأمان قبل ترقية المخطط';
  // ===== سطور الفاتورة (س237 — المرحلة ج D-235) =====
  static const String addNewItemCard = 'إضافة بطاقة صنف';
  static const String changeItemTooltip = 'تغيير الصنف';
  static const String freeLineBadge = 'سطر حر — بلا صنف ولا حركة مخزون';
  static const String freeLineDescriptionLabel = 'وصف السطر الحر';
  static const String freeLineSettingTitle = 'السطر الحر بالفواتير';
  static const String insertFreeLine = 'إدراج صنف حر';
  static const String invoiceLinesCardTitle = 'سطور الفاتورة';
  static const String itemNotFoundTitle = 'الصنف غير موجود';
  static const String itemSearchHelper = 'اكتب ثم Enter لتثبيت أعلى المطابقات — أو اختر من الاقتراحات';
  static const String itemSearchLabel = 'الصنف — اكتب الاسم أو الرمز';
  static const String itemSkuRequired = 'رمز الصنف';
  static const String lineNoteLabel = 'ملاحظة السطر';
  static const String lineNotesSettingTitle = 'ملاحظات السطور بالفواتير';
  static const String quickItemPriceLabel = 'سعر البيع (بوحدة صغرى)';
  static const String salePriceInvalid = 'سعر البيع موجب إلزاماً';
  static const String skuRequiredError = 'رمز الصنف إلزامي';

  // ===== البنوك (س236 — د10) =====
  static const String bankAccountNumberLabel = 'رقم الحساب (اختياري)';
  static const String bankKindLabel = 'جارٍ بنكي';
  static const String bankNameFieldLabel = 'اسم البنك';
  static const String bankWord = 'بنك';
  static const String boxKindLabel = 'النوع — نقدي أو جارٍ بنكي (حساب بنك)';
  static const String bankReconTitle = 'تسوية بنكية';
  static const String bookBalanceLabel = 'الرصيد الدفتري';
  static const String emptyReconList = 'لا تسويات بنكية بعد لهذا الصندوق';
  static const String postReconButton = 'حفظ وترحيل التسوية';
  static const String reconCount = 'عدد التسويات البنكية';
  static const String reconHistoryTitle = 'تسويات سابقة';
  static const String reconLog = 'سجل التسويات البنكية';
  static const String reconNoDifference = 'لا فرق — الصندوقان متطابقان';
  static const String reconReasonLabel = 'سبب الفرق (إلزامي)';
  static const String statementBalanceLabel = 'رصيد كشف البنك';
  // ن-36 (س324 — ج): بنود التسوية المعلقة — ما دفترناه ولم يظهر
  // بالكشف بعد فما فسّرته البنود لا يُقيد على 57.
  static const String reconPendingTitle = 'بنود معلقة تفسّر الفرق الزمني';
  static const String reconPendingKindLabel = 'النوع';
  static const String reconPendingDeposit = 'إيداع في الطريق';
  static const String reconPendingOutstanding = 'شيك/سحب معلق';
  static const String reconPendingLabelHint = 'وصف البند';
  static const String reconPendingAmountLabel = 'مبلغ البند';
  static const String reconPendingAdd = 'إضافة بند معلق';
  static const String reconPendingRemove = 'حذف البند';
  static String reconPendingCount(Object? n) => 'بنود معلقة: ${n}';
  static const String reconPendingExplained = 'الفرق بعد البنود — ما يُقيد على 57';
  static const String reconForeignNoRate =
      'صندوق بعملة أجنبية بلا سعر صرف مسجل — سجّل سعرها من شاشة العملات أولاً فتُقارن أرصدتها بمقياسها';

  // ===== بوابة الجهاز (س238 — استخراج شاشة الدخول إلى الصفر) =====
  static const String gateTitle = 'بوابة الجهاز';
  static const String gateLoginRequired = 'اسم الدخول إلزامي';
  static const String gatePasswordRequired =
      'كلمة المرور إلزامية — لا جلسة بلا تحقق';
  static const String gateLockedTemporarily =
      'الدخول مقفل مؤقتاً بعد محاولات فاشلة';
  static const String gateWrongCredentials = 'بيانات الدخول غير صحيحة';
  static const String gateBiometricPending =
      'أكمل التحقق لفتح الجلسة المعلقة';
  static const String gateBiometricFailed =
      'لم يُكمل التحقق البيومتري — أدخل كلمة المرور';
  static const String gateMustChangeTitle = 'غيّر كلمة مرورك لمتابعة الجلسة';
  static const String gateMustChangeBody =
      'كلمتك تحقق البوابة — اكتب الجديدة فقط.';
  static const String gateLockedSessionLine =
      'الجلسة مقفلة';
  static const String gateNoActiveUsers = 'لا مستخدمين نشطين على هذا الجهاز';
  static const String gateLoginNameLabel = 'اسم الدخول';
  static const String gatePasswordLabel = 'كلمة المرور';
  static const String gateBiometricButton = 'فتح بالبصمة';
  static const String gateBiometricHint =
      'البصمة لصاحب الجلسة المعلقة حصراً — غيره ببيانات دخوله';
  static const String gateUnlockAction = 'دخول';

  // ===== اللغة والاتجاه (س238 — المرحلة د-1 D-241) =====
  // اسما اللغتين بلغتيهما حرفاً في الفهرسَين معاً (اسم اللغة لا يترجم
  // — عرف المعايير: كل لغة تعرض اسمها بلسانها فتُعرف من قائمتها).
  static const String languageArabicName = 'العربية';
  static const String languageEnglishName = 'English';
  static const String languageSectionTitle = 'اللغة';
    static const String languageDirectionTitle = 'اللغة والاتجاه';
  // ===== س239 (د-2 — D-242/1): مسح شاشات المرحلة — الطلبات فما بعدها =====
  static String assemblyAvailableLine(Object? p1, Object? p2) => 'المتاح: ${p1} — القيمة التقديرية: ${p2}';
  static const String assemblyCompositeItem = 'الصنف التجميعي (صاحب الوصفة)';
  static String assemblyEntryValue(Object? p1) => 'قيمة الدخول (مجموع المكونات المسحوبة): ${p1} — بلا قيد محاسبي';
  static String assemblyLevelEq(Object? p1, Object? p2) => '${p1} (بالمستوى) = ${p2}';
  static String assemblyLevelEqSuffix(Object? p1, Object? p2) => ' × ${p1} (بالمستوى) = ${p2}';
  static const String assemblyNoMovement = 'لا حركة ولا قيمة بنائية';
  static String assemblyOutputLine(Object? p1, Object? p2) => 'الناتج: ${p1} × ${p2}';
  static const String assemblyOutputUnit = 'وحدة الناتج';
  static const String assemblyPostAction = 'ترحيل التجميع';
  static String assemblyPostedDone(Object? p1) => 'رُحّل مستند التجميع ${p1} — المكونات نقصت والناتج دخل بقيمة مكوناته ومجموع قيمة المخزون مستقر';
  static const String assemblyPreviewTitle = 'معاينة التجميع — ما يُرى هو ما سينفذ';
  static const String assemblyRecentList = 'آخر التجميعات';
  static String assemblyRowSummary(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} — ${p2} — ${p3} مكوّن — القيمة ${p4}';
  static String assemblyServiceComponent(Object? p1) => '${p1} — خدمة بلا سحب (قيمتها من البيع لا البناء — F-212)';
  static const String assemblyTitle = 'مستند التجميع';
  static const String assemblyUnitsProduced = 'عدد الوحدات المنتجة';
  static String backupCenterSnapshotFailedOf(Object? p1, Object? p2) => 'فشل نسخة ${p1}: ${p2}';

  /// س487 (BC-1): رسالة سجل الانخفاض — قفل النسخ من خزنة الجهاز (DQ-1136).
  static String backupCenterLockFallback(Object? p1) =>
      'تعذّر قراءة قفل النسخ من خزنة الجهاز — النسخ المجدولة تنخفض إلى مفتاح البرنامج: ${p1}';
  /// س487 (BC-1): عينه — مواد خزنة النسخ (DQ-1137).
  static String backupCenterVaultFallback(Object? p1) =>
      'تعذّرت قراءة مواد خزنة النسخ من خزنة الجهاز — النسخ المجدولة تنخفض إلى مفتاح البرنامج: ${p1}';
  static const String backupsDeleteAction = 'حذف';
  static const String backupsDeleteConfirmBody = 'الحذف نهائي لا يُرجع — لا نسخة بعده ولا استعادة له.\nتأكيد الحذف نهائياً؟';
  static String backupsDeleteFile(Object? p1) => 'سيُحذف ملف ${p1} نهائياً.';
  static const String backupsDeleteManagerAction = 'حذف (مدير)';
  static const String backupsDeleteManagerOnly = 'حذف النسخ لمدير حصراً (حرس المجال)';
  static const String backupsDeleteNow = 'نعم، احذف الآن';
  static const String backupsDeleteTitle = 'حذف نسخة احتياطية';
  static String backupsDeviceSuffix(Object? p1) => ' • جهاز ${p1}';
  static const String backupsDiqqahSnapshot = 'نسخة احتياطية دِقَّة';
  static const String backupsEventSnapshotsNote = 'لقطات الحدث القائمة (تُعرض ولا تُدار)';
  static const String backupsExportAction = 'تصدير خارج الجهاز';
  static String backupsExportFailed(Object? p1, Object? p2) => 'تعذر إخراج النسخة — ${p1}${p2}';
  static const String backupsExportManagerOnly = 'تصدير النسخ لمدير حصراً (حرس المجال)';
  static const String backupsFinalConfirm = 'تأكيد نهائي';
  static const String backupsFloorNote = 'آخر نسخة من نوعها — محمية (الأرضية النظامية)';
  static const String backupsFloorProtected = 'آخر نسخة من نوعها محمية بالأرضية النظامية — لا تُحذف من داخل التطبيق';
  static const String backupsFloorSuffix = ' • آخر نسخة من نوعها — محمية (الأرضية النظامية)';
  static const String backupsFullVerify = 'تحقق كامل';
  static const String backupsLockManagerOnly = 'إزالة قفل النسخ لمدير حصراً (حرس المجال)';
  static const String backupsNeverDeletedNote = 'لا تُحذف من داخل التطبيق مطلقاً — د-4';
  static const String backupsNoMoreUndo = 'لا تراجع بعد الآن — تصحيح أو استعادة واعية';
  static const String backupsPinnedSuffix = ' — مثبتة (نافذة التراجع مفتوحة)';
  static const String backupsQuickVerify = 'تحقق سريع';
  static const String backupsRecoveryManagerOnly = 'عرض رمز الاسترداد لمدير حصراً (حرس المجال)';
  static const String backupsRestoreManagerAction = 'استعادة (مدير)';
  static const String backupsRestoreManagerOnly = 'الاستعادة لمدير حصراً (حرس المجال)';
  static const String backupsStandingSuffix = ' — لقطة قائمة تُستعاد من مسارها';
  static const String backupsTitle = 'كتالوج النسخ الاحتياطي';
  static const String backupsUndoLastRestore = 'تراجع عن آخر استعادة';
  static const String backupsUndoNote = 'متاحة حتى أول عملية كتابة — الزر يستعيد لقطة ما قبل الاستعادة بمسار الاستعادة ذاته (تأكيد مزدوج وبوابة مدير).';
  static const String backupsUndoWindowOpen = 'نافذة التراجع مفتوحة';
  static const String backupsUnencryptedManagerOnly = 'النسخ غير المشفرة لمدير حصراً (حرس المجال)';
  static const String backupsUnverifiedBadge = 'بلا تحقق';
  static const String backupsVerifyAction = 'تحقق';
  static String backupsVerifyFailed(Object? p1) => 'فشل التحقق: ${p1}';
  static const String backupsVerifyFailedBadge = 'فشل تحقق';
  /// س487 (BG-4): حذف النسخة فشل — رسالة مسمّاة لا استثناء خام.
  static String backupsDeleteFailed(Object? p1) => 'تعذّر حذف النسخة (${p1})';
  static const String backupsVerifyFull = 'كامل';
  static String backupsVerifyOk(Object? p1) => 'التحقق ناجح (${p1})';
  static const String backupsVerifyQuick = 'سريع';
  static const String backupsWithAttachmentsSuffix = ' • مع المرفقات';
  static const String backupsYearlyDeleteWarning = 'هذه نسخة سنوية دائمة — حذفها بقرارك المباشر وحده.\nصدرها خارج الجهاز قبل الحذف إن لم تفعل.';
  static const String boxesCreateAction = 'إنشاء الصندوق';
  static const String boxesCurrencyNote = 'العملة — وسند الصندوق بعملته حصراً';
  static const String boxesDisableAction = 'تعطيل الصندوق';
  static String boxesDisableBody(Object? p1, Object? p2) => 'الصندوق «${p1}» سيُعطل مع حسابه ${p2} — والتعطيل آمن بلا أرصدة حصراً';
  static const String boxesDisableTitle = 'تعطيل الصندوق؟';
  static String boxesDisabledDone(Object? p1, Object? p2) => 'عُطّل الصندوق «${p1}» وحسابه ${p2} معه';
  static const String boxesEmptyHint = 'لا صناديق بعد — أضف أول صندوق بزر «صندوق جديد»';
  static const String boxesIntroNote = 'السندات والتحويلات والتسويات';
  static const String boxesNameField = 'اسم الصندوق';
  static const String boxesNameRequired = 'اسم الصندوق إلزامي';
  static const String boxesNewTitle = 'صندوق جديد';
  static String boxesRowLine(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1}حساب ${p2} · ${p3}${p4}';
  static const String contextCopyId = 'نسخ المعرّف';
  static const String contextCopyIdDone = 'نُسخ المعرّف إلى الحافظة';
  // ن-91 (م10): فاصل التصدير — تفضيل جهاز (بطاقة العرض والمظهر).
  static const String csvSeparatorComma = 'فاصلة (,)';
  static const String csvSeparatorSemicolon = 'منقوطة (؛)';
  static const String csvSeparatorTitle = 'فاصل ملفات CSV';
  static const String currenciesAddAction = 'إضافة';
  static const String currenciesAddCurrency = 'إضافة عملة';
  static String currenciesAddedDone(Object? p1, Object? p2) => 'أُضيفت العملة ${p1} — ${p2}';
  static const String currenciesBaseNoRates = 'عملة الأساسية لا تُسجل لها أسعار ولا تُعطَّل — هي مقياس الكل';
  static const String currenciesBaseSuffix = ' (الأساسية)';
  static String currenciesCodeDuplicate(Object? p1) => 'الكود «${p1}» محفوظ سابقاً — الأكواد فريدة مهما كان مصير العملة لاحقاً (اللقطات تحيل إليها)';
  static String currenciesCodeInvalid(Object? p1) => 'كود العملة ثلاثة أحرف لاتينية A-Z حصراً (مثال: EUR) — والمدخل «${p1}» لا يصح';
  static const String currenciesDateHint = 'التاريخ (YYYY-MM-DD)';
  static String currenciesDateInvalid(Object? p1) => 'التاريخ بصيغة YYYY-MM-DD صالحة — والمدخل «${p1}» لا يصح';
  static const String currenciesDisableBody = 'التعطيل للعملات غير المستخدمة حصراً — والعملة عليها أي مرجع (فاتورة أو سند أو صندوق أو طرف أو قيد أو سعر صنف أو عرض أو أمر) ترفض التعطيل برسالته. والتعطيل بلا حذف أبداً.';
  static String currenciesDisableTitle(Object? p1) => 'تعطيل العملة ${p1}؟';
  static String currenciesDisabledDone(Object? p1) => 'عُطّلت العملة ${p1}';
  static String currenciesHasReferences(Object? p1) => 'العملة عليها ${p1} مرجع قائم — التعطيل لغير المستخدمة حصراً';
  static const String currenciesHistoricalRates = 'أسعار الصرف التاريخية';
  static const String currenciesIntro = 'الأساسية واحدة لا ثانية لها — عملة المستندات والقيود. والإضافة من الكتالوج العالمي ISO 4217 حصراً: الاسم والرمز تُملآن تلقائياً وخانات الوحدة الصغرى باقتراح ISO قابل للتعديل قبل الحفظ، والتعطيل بلا حذف.';
  static const String currenciesInvalid = 'عملة غير سليمة';
  static String currenciesIsoDefaultNote(Object? p1) => 'الافتراض ISO: ${p1} — قابل للتعديل قبل الحفظ، وبعده لا تعديل';
  static String currenciesIsoRow(Object? p1, Object? p2, Object? p3) => '${p1} — الرمز: ${p2} — افتراض ISO: ${p3} خانة';
  static const String currenciesMinorDigitsField = 'خانات الوحدة الصغرى (0..3)';
  static const String currenciesMinorDigitsInt = 'خانات الوحدة الصغرى عدداً صحيحاً بين 0 و8';
  static String currenciesMinorDigitsOf(Object? p1) => 'خانات الوحدة الصغرى: ${p1}';
  static String currenciesMinorOutOfRange(Object? p1) => 'خانات الوحدة الصغرى عدداً بين 0 و3 — والمدخل ${p1} خارج المدى';
  static const String currenciesNameRequired = 'اسم العملة إلزامي';
  static const String currenciesNewFromIso = 'عملة جديدة — من الكتالوج العالمي ISO 4217';
  static const String currenciesNoFutureRate = 'لا سعر مستقبلي — السعر يُسجل لليوم أو الماضي حصراً';
  static const String currenciesNoRatesYet = 'لا أسعار مسجلة لهذه العملة بعد — والقسيمة تعمل بلقطة المستند اليدوية كما هي.';
  static const String currenciesNoResults = 'لا نتائج بالكتالوج — عملات الدفع العالمية كلها هنا، والمسار اليدوي (عملة خارج الكتالوج) مغلق بقرار المالك ومسجل بالأفكار المؤجلة.';
  static const String currenciesNonBaseField = 'العملة (غير الأساسية)';
  static String currenciesPerUnitOf(Object? p1) => '${p1} لكل 1 من العملة';
  static const String currenciesPickNonBaseFirst = 'اختَر عملة غير الأساسية أولاً — مقياس الكل لا يقاس';
  // CU-3 (م10): سقف الخانة المطلق وحارس الخانة مع آخر سعر — بسانهما
  // المقروء (displayRateToBase) عند الواجهة.
  static String currenciesRateCeiling(Object? p1) =>
      'السعر «${p1}» فوق السقف المعقول (مليون وحدة أساس لكل وحدة عملة) — راجع خانة زائدة';
  static String currenciesRateDigitGuard(Object? p1, Object? p2) =>
      'السعر «${p1}» يخالف آخر سعر مسجّل «${p2}» بعشرة أضعاف أو أكثر — راجع خانة زائدة أو زائلة';
  static const String currenciesRateLabel = 'السعر';
  static const String currenciesRatePositive = 'السعر عدد موجب أكبر من صفر — الصفر والسالب بلا معنى صرفي';
  static String currenciesRateSaved(Object? p1, Object? p2) => 'حُفظ سعر ${p1} بتاريخ ${p2} — الأسعار المحفوظة لا تُعدل أبداً';
  static const String currenciesRatesNote = 'سجل بيوم واحد لكل عملة — والسجل المحفوظ لا يُعدل ولا يُحذف أبداً. ولقطة المستند اليدوية باقية — الجدول يملأ الافتراض فحسب.';
  static const String currenciesSaveRate = 'تسجيل السعر';

  // س383 — م-0-4 (آلي المال): معاينة حية وحوار تأكيد لسعر الصرف
  // (CR-1/CR-4) وحوار تعطيل يذكر المراجع (CR-5) وقسم المعطَّلات.
  static String currenciesRatePreview(Object? p1, Object? p2, Object? p3) =>
      'المعاينة: 1 ${p1} = ${p2} ${p3}';
  static const String currenciesRateConfirmTitle = 'تسجيل سعر الصرف؟';
  static String currenciesRateConfirmBody(
          Object? p1, Object? p2, Object? p3, Object? p4) =>
      'سيُسجَّل سعر 1 ${p1} = ${p2} ${p3} بتاريخ ${p4}.\nالسجل المحفوظ لا يُعدَّل ولا يُحذف أبداً — فتأكد قبل التسجيل.';
  static String currenciesDisableUsageBody(Object? p1) =>
      'هذه العملة مستعملة بـ${p1} مرجع (فاتورة أو سند أو صندوق أو طرف أو قيد أو سعر صنف أو عرض أو أمر) — تعطيلها مرفوض.';
  static const String currenciesDisabledSection = 'عملات معطَّلة';
  static const String currenciesReactivateAction = 'تفعيل';
  static String currenciesReactivateDone(Object? p1) =>
      'أُعيد تفعيل العملة ${p1}';
  static const String currenciesSavedBadge = 'محفوظة';
  static const String currenciesSearchHint = 'ابحث بالكود أو بالاسم (عربي/إنجليزي)';
  static const String currenciesTab = 'العملات';
  // ن-91 (م10): عمود العملة المستقل بتصدير التقارير (كود الأساسية).
  static const String currencyColumnLabel = 'العملة';
  static const String currencySypAbbr = 'ل.س';
  static const String datePickerTitle = 'اختيار التاريخ';
  static const String deliveryAllDelivered = 'لا أسطر غير مستلمة — كل البيع سُلِّم';
  static const String deliveryAllSuppliers = 'كل الموردين';
  static String deliveryByOf(Object? p1) => 'حسب ${p1}';
  static const String deliveryBySupplier = 'حسب المورد';
  static const String deliveryCsvName = 'متابعة التسليم.csv';
  static const String deliveryDeliveredBadge = 'سُلِّم';
  static String deliveryFlagUpdateFailed(Object? p1, Object? p2) => 'تعذر تحديث علم التسليم — ${p1}${p2}';
  static const String deliveryInvoiceCol = 'الفاتورة';
  static const String deliveryNoParty = 'بلا طرف';
  static const String deliveryNoSupplier = 'بلا مورد';
  static const String deliveryNoteAction = 'ملاحظة التسليم';
  static const String deliveryNoteCol = 'الملاحظة';
  static const String deliveryNoteHint = 'المواصفات الخاصة أو وعد التسليم';
  static String deliveryNoteSuffix(Object? p1) => ' · ملاحظة: ${p1}';
  static String deliveryNoteTitle(Object? p1) => 'ملاحظة التسليم — ${p1}';
  static const String deliveryPdfName = 'متابعة التسليم.pdf';
  static String deliveryRowSummary(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '${p1} · ${p2} · ${p3} · المورد: ${p4}${p5}';
  static String deliverySaveFailed(Object? p1, Object? p2) => 'تعذر حفظ الملاحظة — ${p1}${p2}';

  /// س486 (DV-1): تأكيد التسليم — يسمّي السطر وكميته قبل العلم.
  static const String deliveryConfirmTitle = 'وسم السطر مسلَّماً؟';
  static String deliveryConfirmBody(Object? p1, Object? p2) =>
      '${p1} — الكمية ${p2}\nتُوسم مسلَّمة فتغيب من متابعة التسليم، ويُسجَّل الحدث باسمك.';
  static const String deliveryConfirmAction = 'سُلِّم فعلاً';
  static const String deliverySearchHint = 'بحث بالصنف أو الطرف';
  static String deliverySummaryComplete(Object? p1) => '${p1} — اكتمل التسليم';
  static const String deliverySummaryLines = 'الأسطر';
  static const String deliverySummaryNothing = 'لا شيء';
  static String deliverySummaryOfTotal(Object? p1, Object? p2) => '${p1} من ${p2}';
  static const String deliverySummaryQuantities = 'الكميات';
  static String deliverySummaryReceivedOf(Object? p1, Object? p2) => 'مستلم ${p1} من ${p2}';
  static String deliverySummaryReceivedOfUnit(Object? p1, Object? p2, Object? p3) => 'مستلم ${p1} من ${p2} ${p3}';
  static String deliverySummaryRemaining(Object? p1, Object? p2) => '${p1} — المتبقي: ${p2}';
  static String deliverySummaryRemainingUnit(Object? p1, Object? p2, Object? p3) => '${p1} — المتبقي: ${p2} ${p3}';
  static const String deliverySupplierCol = 'المورد المسؤول';
  static const String deliveryTitle = 'متابعة التسليم — الأسطر غير المستلمة';
  static const String deliveryTitleShort = 'متابعة التسليم';
  static const String deliveryUndeliveredLinesCount = 'عدد الأسطر غير المستلمة';
  static String deliveryUndeliveredOf(Object? p1) => 'غير مستلم: ${p1}';
  static const String deliveryUndeliveredQtyTotal = 'إجمالي الكميات غير المستلمة';
  static const String deliveryXlsxName = 'متابعة التسليم.xlsx';
  static String diagnosticsCodesNote(Object? p1) => 'كل رمز برسالة رفض يعني مدخلاً بالمرجع أدناه — و${p1} فاصلة ما ليس بالسجل.';
  static const String diagnosticsCodesReference = 'مرجع الرموز DQ-xxxx';
  static String diagnosticsContextPrefix(Object? p1) => 'السياق: ${p1} — ';
  static const String diagnosticsDevBuild = 'نسخة تطوير (بلا حقن إصدار)';
  static String diagnosticsDeviceIdOf(Object? p1) => 'معرف الجهاز: ${p1}';
  static String diagnosticsErrorCountOf(Object? p1) => 'عدد سجلات الأخطاء: ${p1}';
  static const String diagnosticsErrorsTab = 'آخر الأخطاء';
  static const String diagnosticsLogCryptoLoading = 'تشفير السجلات (p3): …';
  static String diagnosticsLogCryptoOffBarriers(Object? p1) => 'تشفير السجلات (p3): غير مفعّل — الحواجز ${p1}/4';
  static const String diagnosticsLogCryptoOffSalt = 'تشفير السجلات (p3): غير مفعّل — الملح غائب';
  static String diagnosticsLogCryptoOn(Object? p1) => 'تشفير السجلات (p3): مفعّل — الحواجز 4/4 والملح قائم ومختوم ${p1} حدثاً';
  static String diagnosticsLogCryptoLegacyOn(Object? p1) => 'تشفير السجلات (p3): يعمل بالجذر الإرثي المضمّن — خزنة الجهاز غائبة (DQ-1125) ومختوم ${p1} حدثاً';
  static const String diagnosticsSharePreviewTitle = 'مراجعة نص البلاغ قبل مشاركته';
  static const String diagnosticsSharePreviewNote = 'النص أدناه هو ما سيُرسَل بالضبط — يحمل معرّف جهازك وسجل أخطاء خاماً قد يتضمن أسماء ومبالغ ومسارات من بياناتك. راجعه ثم شاركه بوعي.';
  static const String diagnosticsShareConfirmAction = 'مشاركة النص';

  static const String diagnosticsNoErrors = 'لا سجلات — لا خطأ مسجلاً بعد (سجل append-only لا يحذف ولا يفرَّغ).';
  static const String diagnosticsNoRecordsInline = '  (لا سجلات)';
  static const String diagnosticsRecentErrorsPrefix = 'آخر الأخطاء (الأحدث أولاً):';
  static String diagnosticsRecordCount(Object? p1) => 'عدد السجلات الكلي: ظهور آخر 50 من ${p1}';
  static String diagnosticsSchemaOf(Object? p1) => 'إصدار المخطط: ${p1}';
  static const String diagnosticsShareAction = 'مشاركة التشخيص';
  static const String diagnosticsSystemTab = 'النظام';
  static const String diagnosticsTab = 'التشخيص';
  static String diagnosticsVersionOf(Object? p1) => 'الإصدار: ${p1}';
  static const String drillAccountLabel = 'الحساب';
  static const String drillBalanceLabel = 'الرصيد';
  static String drillBalanceOf(Object? p1) => 'الرصيد ${p1}';
  static const String drillClosingBalance = 'الرصيد النهائي';
  static String drillClosingBalanceOf(Object? p1) => 'الرصيد النهائي ${p1}';
  static const String drillCreditLabel = 'دائن';
  static const String drillCreditLimitExceeded = 'تجاوز حد الائتمان';
  static const String drillDebitLabel = 'مدين';
  static const String drillDocumentLabel = 'المستند';
  // س366 (الموجة المجمّعة دفعة الأمان 1): رسائل ربط بطاقات التفصيل
  // بالصلاحيات — العرض بيد الوحدة، والقلم معطَّل لا مخفي، والتعديل
  // يفحص الجلسة فحصاً جديداً قبل الفتح (إظهار الواقع F-016).
  static const String drillEditDenied = 'لا تملك صلاحية التعديل';
  // س372 (دفعة الصقل 5): حذف الهدف من جلسة أخرى بين فتح الورقة
  // والنقر — فشل فتح التعديل رسالة لا صمت (F-016).
  static const String drillEditItemGone =
      'لم يعد الصنف موجوداً — ربما حُذف من جلسة أخرى';
  static const String drillEditPartyGone =
      'لم يعد الطرف موجوداً — ربما حُذف من جلسة أخرى';
  static const String drillEntryLabel = 'القيد';
  static const String drillHisInvoices = 'فواتيره';
  static const String drillHisPurchases = 'مشترياته — معزولة على الصنف';
  static const String drillHisSales = 'مبيعاته — معزولة على الصنف';
  static const String drillHisStatement = 'كشف حسابه';
  static const String drillHisVouchers = 'سنداته';
  static const String drillInbound = 'دخول';
  static String drillInvoicesOf(Object? p1) => 'فواتير ${p1}';
  static const String drillItemCardEdit = 'بطاقة الصنف — فتح للتعديل';
  static const String drillItemCardViewDenied = 'لا تملك صلاحية عرض بطاقة الصنف';
  static const String drillItemMovement = 'حركة المادة';
  static String drillItemMovementOf(Object? p1) => 'حركة المادة ${p1}';
  static String drillItemOf(Object? p1) => 'الصنف: ${p1}';
  static const String drillItsStockBalance = 'رصيده في المخزون';
  static const String drillNetFinalFormula = 'الصافي النهائي (مدين − دائن)';
  static String drillNetFinalNote(Object? p1) => 'الصافي النهائي ${p1} — موجب: هم يدينون لنا وسالب: نحن مدينون لهم';
  static const String drillNetLabel = 'الصافي';
  static String drillNetOf(Object? p1) => 'الصافي ${p1}';
  static String drillNetOverLimit(Object? p1, Object? p2, Object? p3) => 'الصافي ${p1} يتجاوز الحد المسموح ${p2} بفائض ${p3} — التنبيه إرشاد لا منع';
  static const String drillNoEntriesAccount = 'لا قيود على هذا الحساب';
  static const String drillNoEntriesParty = 'لا قيود على هذا الطرف';
  static const String drillNoInvoicesParty = 'لا فواتير لهذا الطرف';
  static const String drillNoMovementItem = 'لا حركة لهذا الصنف';
  static const String drillNoVouchersParty = 'لا سندات لهذا الطرف';
  static const String drillOutbound = 'خروج';
  static const String drillPartyCardEdit = 'بطاقة الطرف — فتح للتعديل';
  static const String drillPartyCardViewDenied = 'لا تملك صلاحية عرض بطاقة الطرف';
  static const String drillPartyHidden = 'طرف لا تملك رؤيته';
  static String drillPartyOf(Object? p1) => 'الطرف: ${p1}';
  static String drillPartyStatementOf(Object? p1) => 'كشف حساب الطرف ${p1}';
  static const String drillPartyStatementTitle = 'كشف حساب الطرف';
  static String drillRowSummary(Object? p1, Object? p2, Object? p3) => '${p1} · ${p2} · حساب ${p3}';
  static String drillStatementOf(Object? p1, Object? p2) => 'كشف حساب ${p1} ${p2}';
  static const String drillStatementTitle = 'كشف حساب';
  static String drillTileDenied(Object? p1) => 'لا تملك صلاحية عرض «${p1}»';
  static const String drillTotalCredit = 'مجموع الدائن';
  static const String drillTotalDebit = 'مجموع المدين';
  static String drillTotalsLine(Object? p1, Object? p2) => 'مجموع المدين ${p1} — مجموع الدائن ${p2}';
  static const String drillValueLabel = 'القيمة';
  static String drillVouchersOf(Object? p1) => 'سندات ${p1}';
  static const String firstRunAppTitle = 'دِقَّة — أول تشغيل';
  static const String firstRunConfirmField = 'تأكيد كلمة المرور';
  static const String firstRunRestoreAction = 'استعادة نسخة احتياطية';
  static const String firstRunRestoreHint = 'قاعدتك على نسخة احتياطية؟ استعدها من هنا بدل التأسيس من جديد';
  static const String firstRunCreateManager = 'إنشاء المدير';
  static const String firstRunFieldsRequired = 'الحقول الثلاثة إلزامية — لا فراغات';
  static const String firstRunFirstRun = 'أول تشغيل';
  static String firstRunManagerFailed(Object? p1) => 'تعذر إنشاء المدير — تحقق أن اسم الدخول غير مستخدم${p1}';
  static const String firstRunManagerNote = 'أول مستخدم في القاعدة يكون مديراً — إلزامي قبل أي شاشة أخرى';
  static const String firstRunManualsNote = 'الدليل الكامل: «البدء السريع» ضمن أدلة دِقَّة — ورسائل الأخطاء برموزها (DQ-xxxx) مشروحة في «مرجع الأخطاء» وشاشة «التشخيص ومرجع الأخطاء» بالإعدادات.';
  static const String firstRunNameField = 'الاسم';
  static const String firstRunPasswordField = 'كلمة المرور';
  static const String firstRunStartAction = 'ابدأ الاستخدام';
  static const String firstRunStep1Body = 'من الإعدادات ← النسخ الاحتياطي والاستعادة: أنشئ نسختك الأولى وأخرجها من الجهاز (مشاركة أندرويد أو مجلد ويندوز). والنسخة الدورية بعدها طقس لا يُترك — هي طريق الرجوع الوحيد.';
  static const String firstRunStep1Title = 'الخطوة 1 — النسخة الاحتياطية الأولى';
  static const String firstRunStep2Body = 'بطاقة «المستودعات» لضبط مستودعاتك، و«العملات» من الإعدادات لأسعار الصرف اليومية إن عملت بغير العملة الأساسية.';
  static const String firstRunStep2Title = 'الخطوة 2 — المستودعات والعملات';
  static const String firstRunStep3Body = 'أدخل أصنافك (بضاعة أو تجميعي أو خدمة) ومورديك وعملائك من شاشتي «الأصناف» و«الأطراف»، واضبط مجموعات التعبئة إن بعت بالعلب والكراتين — فكل مستندات المخزون تدخل بها.';
  static const String firstRunStep3Title = 'الخطوة 3 — الأصناف والأطراف';
  static const String firstRunStep4Body = 'افتح فترة الشهر من الإعدادات ثم ابدأ بأول فاتورة شراء يدخل المخزون بكلفته، ثم أول بيع — والقيد يتبع تلقائياً.';
  static const String firstRunStep4Title = 'الخطوة 4 — الفترة وأول فاتورة';
  static const String firstRunWelcome = 'أهلاً بك في دِقَّة — أربع خطوات قبل أول بيع';
  static const String firstRunWizardTitle = 'سير أول استخدام';
  static const String followupsEditDateHint = 'تعديل التاريخ من شاشة الفترات';
  static const String followupsEmpty = 'لا متابعات الآن — كل شيء متابَع';
  static const String followupsIntro = 'تجميع ما يحتاج انتباهك فوق مصادره القائمة — لا يمنع العمل، وكل متابعة صالحة منفردة.';
  static const String followupsTitle = 'المتابعات';
  static const String fontSahelName = 'ساحل';
  static const String gateErrorBody = 'فشلٌ في خطوة من خطوات الافتتاح — رسالته الحقيقية أدناه كاملة. لا تحذف التطبيق إطلاقاً: بياناتك محفوظة بملف القاعدة، وإعادة المحاولة آمنة دائماً.';
  static String gateTechnicalError(Object? p1, Object? p2) => 'خطأ تقني عند الدخول — ليست بيانات دخول خاطئة: ${p1}${p2}';
  static const String gateErrorRestoreAction = 'استعادة نسخة احتياطية';
  static const String gateErrorHeading = 'تعذر افتتاح التطبيق';
  static const String gateErrorRetry = 'إعادة المحاولة';
  static const String gateErrorShare = 'مشاركة الخطأ';
  static String gateErrorTitle(Object? p1) => 'خطأ افتتاح دِقَّة\n\n${p1}\n';
  static String hijriSuffix(Object? p1, Object? p2) => '${p1} (هـ ${p2})';
  static const String homeActiveFollowups = 'متابعات نشطة';
  // س395 (أ-1 المعدَّلة — نقاط المالك السبع): قسم المفضلة حلّ محل
  // صندوق الوصول السريع — لاصقاته هاجرت إليه بلا فقدان والمفتاح ذاته.
  static const String homeAddedToFavorites = 'أُضيفت إلى المفضلة';
  // س400 (ب-1 — قرار الجولة الرابعة س393): البلاطات السبع قسم «المال»
  // — التسويات بابها المستقل (سُحب تبويبها من السندات الجامع).
  static const String homeAdjustmentsNav = 'التسويات';
  static const String homeAdjustmentsNavDesc = 'تسويات الصناديق بعجزها وزيادتها';
  static const String homeAlertsTitle = 'التنبيهات';
  static String homeBackupFailedWithDetails(Object? p1) => 'فشل النسخ الاحتياطي: ${p1} — راجع كتالوج النسخ بالإعدادات';
  static const String homeBackupNow = 'نسخ الآن';
  static const String homeBackupOverdue = 'لم تُنشأ نسخة احتياطية منذ 30 يوماً على الأقل — بياناتك بلا حماية، انسخ الآن';
  static const String homeCashboxesNavDesc = 'القائمة وإنشاء الحساب الآلي';
  static const String homeCloseAction = 'إغلاق';
  static String homeConstantsAlert(Object? p1) => 'تنبيه: الفحص الافتتاحي للثوابت وجد ${p1} خرقاً — راجع بطاقة «فحص الثوابت» في الإعدادات';
  static String homeConstantsViolations(Object? p1) => 'الفحص الافتتاحي وجد ${p1} خرقاً للثوابت — راجع الإعدادات ← فحص الثوابت';
  static const String homeCurrenciesNavDesc = 'تعدد العملات وأسعار الصرف اليومية';
  static const String homeDeliveryNavDesc = 'أسطر البيع غير المستلمة والمورد المسؤول';
  static const String homeDetailsAction = 'التفاصيل';
  // س400 (ب-1): المصاريف دفع بحساب مباشر (تصحيح المالك: الصرف لطرفه
  // حساب مباشر — الدفع لطرفه جهة).
  static const String homeExpensesNav = 'المصاريف';
  static const String homeExpensesNavDesc = 'الدفع بحساب مباشر (الرواتب والإيجارات ونحوها)';
  // س395 (أ-1 المعدَّلة): عناوين الأقسام الخمسة بالترتيب — المفضلة
  // أولاً ثم المجموعات الأربع.
  // س397 (أ-2 المعدَّلة): المفضلة بست بلاطات منسوخة — الحد ستة برسالة
  // لا صمت، والإزالة بضغطة مطولة على بلاطة المفضلة، والدبوس مع اللون
  // الثاني علامةً للمثبتة ضمن مجموعتها (تعديل س225/خ2).
  static const String homeFavoritesFull = 'المفضلة ستة كحدٍّ أقصى — أزل واحداً أولاً';
  static const String homeFavoritesHint = 'اضغط مطولاً على أي بلاطة لإضافتها إلى المفضلة — الحد ستة';
  static const String homeFavoritesPinnedBadge = 'مثبتة بالمفضلة';
  static const String homeFavoritesRemoveHint = 'ضغطة مطولة تزيلها من المفضلة';
  static const String homeFavoritesTitle = 'المفضلة';
  static const String homeFollowupsNavDesc = 'متابعات الانتقال والافتتاح والتخزين';
  static const String homeImagesUnbacked = 'صور الأصناف تغيرت ولم تدخل أي نسخة حديثة تضم المرفقات — أنشئ نسخة مع المرفقات';
  static const String homeItemsBelowMin = 'أصناف تحت الحد الأدنى';
  static const String homeItemsNav = 'الأصناف';
  static const String homeItemsNavDesc = 'بطاقة الصنف والوحدات الأساسية';
  // س400 (ب-1): قيد اليومية خلف صلاحية الدفتر — تسمية موحدة بين
  // البلاطة والشاشة (ترجيح س392 الملازم).
  static const String homeJournalNav = 'قيد اليومية';
  static const String homeJournalNavDesc = 'القيد اليدوي متعدد الطرفين على محركه الكامل';
  static const String homeLedgerNavDesc = 'دليل الحسابات وكشف حساب كل حساب (الإصدار 1 — الأساس)';
  static const String homeLockSession = 'قفل الجلسة';
  static String homeMoreAlerts(Object? p1) => 'تنبيهات أخرى: ${p1}';
  static String homeNavDisabledUntil(Object? p1) => 'معطلة — متاح في ${p1}';
  static const String homeNoRole = 'بلا دور';
  static const String homeSessionLoadFailed =
      'تعذر قراءة صلاحيات الجلسة — كل الوحدات مقفلة حتى تنجح إعادة المحاولة';
  // س384 (الدفعة الآلية للصلاحيات 1/4 — HM-2/IP-5): حرس فتح الوحدات
  // من المسارات الجانبية وشاشة الاستيراد للمدير حصراً.
  static String moduleGateDenied(Object? p1) =>
      'وحدة «${p1}» ليست بصلاحية دورك — لا تُفتح من هذا الطريق';
  static const String importManagerOnly =
      'استيراد البيانات للمدير حصراً في هذه المرحلة';
  static const String importDeniedBody =
      'هذه الشاشة بيد المدير حصراً في هذه المرحلة — سجّل الدخول بحساب المدير لاستيراد البيانات.';
  static const String homeOrdersNav = 'الطلبات';
  static const String homeOrdersNavDesc = 'أوامر البيع والشراء والتحويل لفاتورة';
  static const String homePartiesNav = 'الأطراف';
  static const String homePartiesNavDesc = 'بطاقة الأطراف والبحث الجامع';
  static const String homePartiesOverCeiling = 'أطراف فوق سقفها المبلغي';
  static const String homePartiesOverdue = 'أطراف تجاوزت مدة السداد';
  static const String homePayablesNav = 'الذمم';
  static const String homePayablesNavDesc = 'أرصدة الأطراف وأعمارها وكشف حساب كل طرف';
  // س400 (ب-1): المدفوعات دفع بطرف جهة (تصحيح المالك).
  static const String homePaymentsNav = 'المدفوعات';
  static const String homePaymentsNavDesc = 'سندات الدفع بطرف جهة';
  static const String homePulseTitle = 'نبض العمل';
  static const String homePurchasesNav = 'المشتريات';
  static const String homePurchasesNavDesc = 'فواتير الشراء ومردودها بفلتر جهتهما';
  // س246 — وحدة عروض الأسعار (البلاطة الرابعة D-267).
  static const String homeQuotationsNav = 'العروض';
  static const String homeQuotationsNavDesc = 'عروض الأسعار بيعاً وشراءً والتحويل إلى أمر';
  // س400 (ب-1): المقبوضات كل القبض طرفية وغير طرفية معاً.
  static const String homeReceiptsNav = 'المقبوضات';
  static const String homeReceiptsNavDesc = 'كل سندات القبض طرفية وغير طرفية';
  static const String homeRemovedFromFavorites = 'أُزيلت من المفضلة';
  static const String homeSectionAdmin = 'الإدارة والنظام';
  static const String homeSectionFinance = 'المالية والمحاسبة';
  static const String homeSectionInventory = 'المخزون والمستودعات';
  static const String homeSectionRelations = 'العلاقات والمتابعات';
  static const String homeReportsNav = 'التقارير';
  static const String homeReportsNavDesc = 'التقارير الست والفترات والإقفال';
  static const String homeRolesNavDesc = 'الأدوار وأذوناتها والمستخدمون';
  static const String homeSalesNav = 'المبيعات';
  static const String homeSalesNavDesc = 'فواتير البيع ومردودها بفلتر جهتهما';
  static const String homeSessionSection = 'الجلسة';
  static const String homeSettingsNav = 'الإعدادات';
  static const String homeSettingsNavDesc = 'النسخ الاحتياطي والاستعادة وفحص الثوابت';
  static const String homeSwitchUser = 'تبديل المستخدم';
  static const String homeSyncNav = 'المزامنة';
  static const String homeSyncNavDesc = 'رمز الانضمام وسجل الأجهزة وحالة الأرشفة السحابية';
  // س400 (ب-1): التحويلات بابها المستقل (سُحب تبويبها من الجامع).
  static const String homeTransfersNav = 'التحويلات';
  static const String homeTransfersNavDesc = 'التحويل بين الصناديق بالنقد';
  static const String homeUnitsNav = 'الوحدات';
  static const String homeUnitsNavDesc = 'مجموعات التعبئة وأسعارها ولقطة الوحدة بالفواتير';
  static const String homeUsersNavDesc = 'إنشاء المستخدمين وحالتهم وتعطيلهم';
  static const String homeViewAction = 'عرض';
  static const String homeVouchersNav = 'السندات';
  static const String homeVouchersNavDesc = 'قبض وصرف وتحويل وتسوية';
  static const String homeWarehousesNavDesc = 'الإدارة والتحويل بين المستودعات';
  static const String importApproveImport = 'اعتماد الاستيراد (نسخة حدثية ثم معاملة واحدة)';
  static const String importApproveOpening = 'اعتماد الأرصدة الافتتاحية (نسخة حدثية ثم معاملة واحدة ثم ميزان المراجعة)';
  static const String importAsCredit = 'دائناً';
  static const String importAsDebit = 'مديناً';
  static String importBalanceTotals(Object? p1, Object? p2, Object? p3) => 'مجموع المدين: ${p1}\nمجموع الدائن: ${p2}\n${p3}';
  static const String importBalancedOk = 'الميزان متوازن — بالمحرك وبهذا العرض معاً.';
  static const String importBalancesTab = 'ذمم';
  static const String importCashTab = 'نقد';
  static const String importCashboxesOpened = 'صناديق تُفتح';
  static String importColumnSuffix(Object? p1) => ' عمود ${p1}';
  static String importCreditLine(Object? p1) => 'دائن: ${p1}';
  static String importDebitLine(Object? p1) => 'مدين: ${p1}';
  static const String importDeferredNote = '• المؤجل بقراره: ربط الأعمدة اليدوي وصيغة xlsx والمعالجات الخاصة.';
  static String importDepositPermitPrefix(Object? p1) => 'إذن إدخال رقم ${p1} — ';
  static String importDepositPermitValues(Object? p1) => 'إذن الإدخال بقيمه: ${p1}';
  static const String importDifferencesReport = 'تقرير فروق الافتتاحي';
  static String importDocCurrencyLine(Object? p1, Object? p2) => '${p1}: ${p2} (بعملة المستند)';
  static const String importDone = 'أُتمّ الاستيراد';
  static String importDoneSummary(Object? p1, Object? p2, Object? p3) => 'جديد: ${p1} — محْدَث: ${p2} — متخطى: ${p3}\nوسُجّل حدث الاستيراد والنسخة الحدثية باسمه.';
  static String importDoneSummaryWithRejected(Object? p1, Object? p2, Object? p3, Object? p4) => 'جديد: ${p1} — محْدَث: ${p2} — متخطى: ${p3} — مرفوض: ${p4}\nوسُجّل حدث الاستيراد والنسخة الحدثية باسمه.\nأصلح صفوف الملف المرفوضة بتقريرها ثم أعد استيرادها وحدها.';
  static const String importDownloadBlank = 'تنزيل قالب فارغ';
  static String importDownloadDifferencesCsv(Object? p1) => 'تنزيل تقرير الفروق (${p1}) — CSV';
  static const String importDownloadErrorsCsv = 'تنزيل تقرير الأخطاء (CSV)';
  static String importErrorRow(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '• صف ${p1}${p2}${p3} (${p4}): ${p5}';
  static String importErrorsHeading(Object? p1) => 'الأخطاء (${p1}) — الرفض كلي: لا اعتماد بأي خطأ';
  static String importItemsRejectedHeading(Object? p1) => 'الصفوف المرفوضة (${p1}) — الصف كله أو لا شيء؛ بقية الصفوف صالحة للاعتماد وتُعاد المرفوضات وحدها بعد إصلاحها (س2/م8-1).';
  static const String importErrorsReport = 'تقرير أخطاء الاستيراد';
  static const String importErrorsTab = 'أخطاء';
  static const String importEventSnapshotFailed = 'لا اعتماد بلا نسخة حدثية — إنشاء النسخة قبل الاستيراد فشل. راجع مجلد النسخ ثم أعد المحاولة.';
  static String importExecutionFailed(Object? p1, Object? p2) => 'فشل تنفيذ الاستيراد ولم يُكتب شيء — ${p1}\nأعِد المعاينة ثم اعتمد من جديد.${p2}';
  static const String importExistingBadge = 'موجود';
  static const String importExistingPolicy = 'سياسة الموجود';
  static String importFailed(Object? p1, Object? p2) => 'تعذر الاستيراد — ${p1}${p2}';
  static String importFileLine(Object? p1, Object? p2) => 'الملف: ${p1} — ${p2} صف';
  static const String importFullOpening = 'الافتتاحي الكامل';
  static const String importIntro = 'استيراد بيانات الانتقال على القوالب المعتمدة — CSV بترميز UTF-8، وكل-أو-لا شيء، وقبله نسخة حدثية تلقائية.';
  static String importItemRow(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5, Object? p6) => '${p1} — ${p2} — ${p3} — ${p4} — شراء ${p5} — بيع ${p6}';
  static String importJournalEntryPrefix(Object? p1) => 'قيد رقم ${p1} — ';
  static const String importLargeFileNote = 'الملف كبير — قد يستغرق الاستيراد وقتاً فلا تغلق الشاشة حتى ينتهي.';
  static String importMoreErrors(Object? p1) => '… و${p1} خطأ أخرى بالتقرير';
  static String importMoreWarnings(Object? p1) => '… و${p1} تحذيراً آخر';
  static const String importNewBadge = 'جديد';
  static const String importNoCeiling = 'بلا سقف';
  static const String importNoChartNote = '• دليل الحسابات: إعداد ثابت يدوياً من شاشة الدفتر لا كوداً.';
  static const String importNoHistoryNote = '• تاريخ الحركات الكامل: هذا استيراد أرصدة لا ترحيل تاريخي — الأرصدة أول المدة حصراً.';
  static const String importNotImportedHeading = 'ما لا يُستورد بهذا المسار (صراحة كاملة)';
  static const String importOkAction = 'حسناً';
  static const String importOpeningBalanceCheck = 'توازن الافتتاحي (بالأساسية)';
  static const String importOpeningDateHint = 'تاريخ القيد الافتتاحي (YYYY-MM-DD)';
  static const String importOpeningDone = 'أُتمّ استيراد الأرصدة الافتتاحية';
  static String importOpeningSummary(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5, Object? p6) => '${p1}${p2}أطراف: ${p3} — أصناف: ${p4} — وحدات: ${p5} — صناديق: ${p6}\nوسُجّل حدث الاستيراد والنسخة الحدثية باسمه.';
  static String importParseFailed(Object? p1, Object? p2) => 'تعذر تحليل الملف — ${p1}${p2}';
  static const String importPartyCustomer = 'عميل';
  static const String importPartySupplier = 'مورد';
  static const String importPayableBalances = 'أرصدة الذمم';
  static const String importPermitCounter = 'مقابل الإذن: 43 «إيرادات أخرى» — الافتراضي القابل للتغيير من المفعّل';
  static const String importPickCsv = 'اختيار ملف CSV';
  static String importPickerFailed(Object? p1, Object? p2) => 'تعذر فتح منتقي الملفات — ${p1}${p2}';
  static const String importPolicyAddNew = 'إضافة جديد — الموجود يُتخطى والجديد يُنشأ (الافتراضي)';
  static const String importPolicyUpdate = 'تحديث الموجود — وصفيفات فقطفي النسخة الأولى: الاسم والسعر';
  static String importPreviewFirstRows(Object? p1) => 'معاينة أول ${p1} صف:';
  static String importPriceSuffix(Object? p1) => ' (سعر ${p1})';
  static const String importProceed = 'متابعة الاستيراد';
  static String importQtySuffix(Object? p1) => ' (كمية ${p1})';
  static String importReportWriteFailed(Object? p1, Object? p2) => 'تعذر إخراج التقرير — ${p1}${p2}';
  static const String importReviewWarnings = 'تحذيرات مراجعة (لا تمنع الاعتماد)';
  static const String importSemicolonNote = 'اكتُشف فاصل منقوطة، قُرئ به — وسيُسجل بحدث الاستيراد.';
  static const String importSignConvention = 'اصطلاح الإشارات: سالب رصيد العميل رصيد دائن وسالب رصيد المورد مدين — مشروع بتحذير مراجعة بالعاينة لا رفض، والصفر لا يُستورد.';
  static const String importStockQuantities = 'كميات المخزون';
  static const String importStockTab = 'مخزون';
  static String importTemplateSaved(Object? p1) => 'حُفظ القالب: ${p1}';
  static String importTemplateTitle(Object? p1) => 'قالب استيراد ${p1} — دِقَّة';
  static String importTemplateWriteFailed(Object? p1, Object? p2) => 'تعذر إخراج القالب — ${p1}${p2}';
  static const String importTitle = 'استيراد البيانات';
  static const String importTrialBalance = 'ميزان المراجعة';
  static const String importTrialBalanceAfter = 'ميزان المراجعة بعد الافتتاحي';
  static String importTrialBalanceFailed(Object? p1, Object? p2) => 'تعذر عرض ميزان المراجعة — ${p1}${p2}';
  static const String importUnbalanced = 'الميزان غير متوازن — راجع الدفتر فوراً.';
  static const String importUndoWindowCloseWarning = 'الاستيراد كتابة ستغلق نافذة التراجع عن الاستعادة — فلا زر تراجع بعده. متابعة الاستيراد؟';
  static const String importUnitsCreated = 'وحدات تُنشأ';
  static const String importUpdateDiffsReport = 'تقرير فروق التحديث';
  static String importVs332(Object? p1, Object? p2) => 'مقابل 332: ${p1} ${p2}';
  static const String inputDecimalSeparators = '[٫،,]';
  static const String itemCropConfirm = 'تأكيد الإطار';
  static const String itemCropFullImage = 'الصورة كاملة';
  static const String itemCropTitle = 'إطار صورة الصنف';
  static const String itemImagesNotReady = 'مجلد الصور غير مهيأ — أعد فتح التطبيق ثم أعد المحاولة';
  static const String itemMediaCameraFailed = 'تعذر فتح الكاميرا — تحقق من إذن الكاميرا أو أغلق تطبيقاً يحتجزها ثم أعد المحاولة';
  static const String itemMediaScanBarcode = 'مسح باركود';
  static const String itemsAddComponent = 'إضافة مكوّن';
  static const String itemsAddItem = 'إضافة صنف';
  static const String itemsAddUnit = 'إضافة وحدة قياس';
  static const String itemsAutoBadge = 'آلي';
  static const String itemsAutoLevelsOn = 'الآلي مفعّل — قيم المستويات تُشتق من الأساس وتُستبدل عند الحفظ';
  static const String itemsAutoModeNote = 'الوحدة الصغرى للكتابة والمستويات للقراءة تُشتق بالأساس × العامل';
  static const String itemsBarcodeAlreadyAdded = 'الرمز مضاف لهذا الصنف مسبقاً';
  static const String itemsBarcodeField = 'رمز الباركود';
  static const String itemsBarcodeNote = 'أكثر من رمز للصنف ممكن — والتفرد مضمون. قارئ البلوتوث يكتب في الخانة مباشرة، والمسح بكاميرا الجوال بزره';
  static const String itemsBarcodeSection = 'الباركود';
  static String itemsBarcodeUsedBy(Object? p1) => 'الرمز مستخدم للصنف: ${p1}';
  static String itemsActionFailedOf(Object? p1) => 'تعذّر إتمام إجراء الصنف: ${p1}';
  static String itemsDeactivateConfirm(Object? p1) => 'تعطيل الصنف «${p1}»؟';
  static String itemsActivateConfirm(Object? p1) => 'تفعيل الصنف «${p1}»؟';
  static const String itemsDisableHasStock =
      'لهذا الصنف رصيد قائم بالمخزون — التعطيل يبقي رصيده وتقاريره قائمة';
  static const String itemsStructureFrozenHint =
      'النوع والوحدة الأساسية ومجموعة التعبئة تتجمّد بعد وجود مستندات أو حركات على الصنف';
  static const String itemsBaseUnitField = 'الوحدة الأساسية *';
  static const String itemsBaseUnitRequired = 'الوحدة الأساسية إلزامية — اختر من القائمة أو أضف وحدة';
  static const String itemsBulkPriceUpdate = 'رفع أسعار جماعي بالتصنيف';
  static const String itemsCaptureAction = 'التقاط';
  static const String itemsCardTitle = 'بطاقة صنف';
  static const String itemsCategoryOptional = 'التصنيف';
  static String itemsCodeCharset(Object? p1) => 'الكود ${p1} يقبل الحروف والأرقام و - _ . حصراً — بلا مسافات ولا رموز أخرى';
  static const String itemsCodeField = 'كود الصنف (الأساس)';
  static const String itemsCodeRequiredMsg = 'الكود إلزامي — اكتب كود الصنف ثم احفظ';
  static String itemsCodeUsedBy(Object? p1, Object? p2) => 'الكود ${p1} مستخدم للصنف: ${p2}';
  static const String itemsComponentLabel = 'المكوّن';
  static const String itemsComponentNoDuplicate = 'المكوّن نفسه لا يتكرر بالوصفة — الصف الواحد بكميته الكلية';
  static const String itemsComponentQtyPositive = 'كمية المكوّن موجبة حصراً — والفراغ ليس كمية';
  static const String itemsCurrencyRequired = 'عملة السعر لا تُحفظ فارغة — أعد اختيار العملة';
  static const String itemsDeleteCode = 'حذف الرمز';
  static const String itemsDeleteImage = 'حذف الصورة';
  static const String itemsDisableItem = 'تعطيل الصنف';
  static const String itemsDisabledBadge = 'معطّل';
  static const String itemsEmptyHint = 'لا أصناف بعد — أضف أول صنف بزر «إضافة صنف»';
  static String itemsEqualsInBase(Object? p1) => 'تعادل ${p1}';
  static const String itemsFromGallery = 'من المعرض';
  static const String itemsImagePipelineNote = 'التقاط أو اختيار يمرّ المحرك الإلزامي تلقائياً: إطار مربع (الصورة كاملة افتراضياً) ثم تصغير وضغط خفيف، ومشتق مصغر لسطور الفواتير — ولا خيار يسكته';
  static String itemsImagePrepFailed(Object? p1, Object? p2) => 'تعذر تجهيز الصورة — ${p1}${p2}';
  static const String itemsItemImage = 'صورة الصنف';
  static const String itemsItemWord = 'صنف';
  static const String itemsManualModeNote = 'كل خانات الأسعار للكتابة — خانة مستقلة لكل مستوى';
  static const String itemsMinLevelOptional = 'الحد الأدنى';
  static const String itemsMinLevelUnitField = 'وحدة الحد الأدنى';
  static const String itemsNameField = 'الاسم *';
  static String itemsNameMatchesExisting(Object? p1) => 'الاسم مطابق لصنف قائم بعد توحيد الكتابة: ${p1} — اختر اسماً آخر';
  static const String itemsNewBaseUnit = 'وحدة قياس أساسية جديدة';
  static const String itemsNewCardTitle = 'بطاقة صنف جديدة';
  static const String itemsNoCodesSavedYet = 'لا رموز بعد — تُحفظ مع الصنف أول مرة';
  static const String itemsNoCodesYet = 'لا رموز بعد لهذا الصنف';
  static const String itemsNoPackGroup = 'بلا مجموعة تعبئة';
  static const String itemsNoUnitsHint = 'لا وحدات بعد — أضف وحدة قياس أولاً';
  static const String itemsOpenItem = 'فتح الصنف';
  static const String itemsPackGroupOptional = 'مجموعة التعبئة (اختياري)';
  static const String itemsPackLevelPricePositive = 'سعر مستوى التعبئة عدد موجب إن أُدخل — والفراغ يعني بلا سعر بعد';
  static const String itemsPickComponentEachRow = 'اختَر المكوّن في كل صف — أو أزِل الصف الفارغ';
  static const String itemsPickUnit = 'اختر الوحدة';
  static const String itemsPriceCurrency = 'عملة السعر';
  static const String itemsPricePositive = 'السعر عدد موجب إن أُدخل — والفراغ يعني بلا سعر بعد';
  static String itemsNameTooLong(Object? p1) => 'الاسم أطول من الحد (${p1} محرفاً) — اختصره ليُحفظ';
  static String itemsSkuTooLong(Object? p1) => 'الكود أطول من الحد (${p1} محرفاً) — اختصره ليُحفظ';
  static String itemsCategoryTooLong(Object? p1) => 'الفئة أطول من الحد (${p1} محرفاً) — اختصرها ليُحفظ';
  static String itemsPriceAboveCeiling(Object? p1) => 'السعر فوق السقف المسموح (${p1} وحدة صغرى) — راجع الخانات الزائدة';
  static const String itemsPurchaseBadge = 'شراء';
  static const String itemsQtyPerUnit = 'الكمية لكل وحدة';
  static const String itemsRecipeNote = 'بيع التجميعي يسحب من رصيده الجاهز أولاً ويكمل النقص بفكك مكوناته بكمياتها — والمكوّن بضاعة أو خدمة حصراً لا تجميعي، وخدمة الوصفة تكلفتها اختيارية (فارغة بند بيعي ضمن السعر وبقيمة تدخل مجموع كلف الوصفة)';
  static const String itemsRecipeSection = 'وصفة المكونات';
  static const String itemsReenableItem = 'إعادة تفعيل الصنف';
  static const String itemsRemoveCode = 'إزالة الرمز';
  static const String itemsRemoveComponent = 'إزالة المكوّن';
  static const String itemsSaleBadge = 'بيع';
  static String itemsSalePriceSuffix(Object? p1) => ' · سعر بيع: ${p1}';
  static const String itemsSaveAction = 'حفظ';
  static const String itemsScanByCamera = 'مسح بالكاميرا';
  static const String itemsSearchHint = 'بحث بالاسم أو الكود أو التصنيف';
  static const String itemsServiceCostOptional = 'تكلفة الخدمة (اختياري)';
  static const String itemsServiceCostPositive = 'تكلفة الخدمة عدد موجب إن أُدخلت — والفراغ بند بيعي';
  static const String itemsServiceSuffix = ' (خدمة)';
  static const String itemsSyrianPoundBase = 'ليرة سورية (الأساسية)';
  static const String itemsUnitNameField = 'اسم الوحدة *';
  static String itemsUnitNameMatchesExisting(Object? p1) => 'الاسم مطابق لوحدة قائمة بعد توحيد الكتابة: ${p1} — اختر اسماً آخر';
  static const String itemsUnitNameRequired = 'اسم الوحدة إلزامي';
  static String ledgerChartSummary(Object? p1, Object? p2) => 'دليل الحسابات — ${p1} حساباً منها ${p2} ورقة تفتح كشف حسابها';
  static String ledgerClosingOf(Object? p1, Object? p2) => 'الرصيد الختامي: ${p1} ${p2}';
  static const String ledgerClosingZero = 'الرصيد الختامي: صفر — متوازن';
  static String ledgerDebitCreditLine(Object? p1, Object? p2) => 'مدين: ${p1} — دائن: ${p2}';
  static const String ledgerDisabledSuffix = ' • معطّل';
  static const String ledgerGroupSuffix = ' • مجموعة';
  static const String ledgerNoAccounts = 'لا حسابات — الدليل فارغ';
  static const String ledgerNoEntries = 'لا قيود مرحّلة على الحساب';
  static String ledgerStatementOf(Object? p1) => 'كشف الحساب — ${p1}';
  static const String ledgerTitle = 'دليل الحسابات';
  static String ledgerTotalsBlock(Object? p1, Object? p2, Object? p3) => 'مدين ${p1}\nدائن ${p2}\nالرصيد التراكمي: ${p3}';
  static String listShowMoreRemaining(Object? p1) => 'عرض المزيد — الباقي ${p1}';
  static const String mainAppWord = 'دِقَّة';
  static const String mainCodeCopied = 'نُسخ الرمز للحافظة';
  static const String mainCopyAction = 'نسخ';
  static String mainImagesMigration(Object? p1, Object? p2) => 'ترحيل الصور للتشفير: ${p1} نجح و${p2} فشل — تُعاد المحاولة عند الافتتاح التالي';
  static const String mainRecordedAction = 'سجّلته';
  static const String mainRecoveryCodeBody = 'نسخك الجديدة بجيل الخزنة تُفك على هذا الجهاز تلقائياً — وعلى جهاز آخر بهذا الرمز فقط (أو بكلمة المرور للمقفلة منها). اكتبه ورقياً الآن واحفظه خارج الجهاز: فقد الخزنة بلا رمز يعني الرجوع لنسخك القديمة.\nيبقى الرمز قابلاً للعرض من الإعدادات متى شئت.';
  static const String mainRecoveryCodeTitle = 'رمز استرداد نسخك — سجّله خارج الجهاز';
  static String mainVaultRootFailed(Object? p1) => 'فشل حمل جذر السجلات من الخزنة — بقيت السجلات بالجذر الإرثي المضمّن (انخفاض موثق): ${p1}';
  static const String ordersAddLine = 'إضافة بند';
  static const String ordersAllDirections = 'كل الاتجاهات';
  static String ordersBaseEquivalent(Object? p1, Object? p2, Object? p3) => 'المكافئ بالأساسية: ${p1} ${p2}${p3}';
  static const String ordersCancelAction = 'إلغاء الأمر';
  static String ordersCancelBody(Object? p1) => '${p1} — الإلغاء نهاية نهائية لا رجوع منها. وفواتيرُ تحويلٍ صادرة سابقاً تبقى قائمةً بذاتها (مستندات مستقلة — لا عكس آلي).';
  static const String ordersCancelTitle = 'إلغاء الأمر؟';
  static const String ordersCancelledDone = 'أُلغي الأمر';
  static const String ordersCancelledNoAction = 'الأمر ملغاة — نهاية نهائية لا فعل عليها.';
  static const String ordersCloseAction = 'إغلاق الأمر';
  static const String ordersCloseBlockedByRemaining = 'لا يُغلق الأمر والمتبقي أكبر من صفر — حوّل المتبقي لفاتورة أولاً';
  static String ordersCloseBody(Object? p1) => '${p1} وفّى كاملاً بفواتيره — الإغلاق نهاية نهائية تعلن اكتمال الوفاء فلا تحويل ولا فاتورة جديدة عليه بعدها.';
  static const String ordersCloseDisabledHint = 'الإغلاق معطل — لا يُغلق الأمر والمتبقي أكبر من صفر. حوّل المتبقي لفاتورة أولاً.';
  static const String ordersCloseTitle = 'إغلاق الأمر؟';
  static const String ordersClosedDone = 'أُغلق الأمر — اكتمل الوفاء';
  static const String ordersClosedNoAction = 'الأمر مغلقة — وفّى كاملاً بفواتيره فلا فعل عليه.';
  static const String ordersConfirmAndNumber = 'تأكيد وإصدار الرقم';
  static String ordersConfirmBody(Object? p1, Object? p2, Object? p3) => '${p1} للطرف «${p2}» بـ${p3} سطر.\nالتأكيد يعلن الالتزام ويمنح الأمر رقمه السنوي — والأمر المؤكد مجمّد لا يعدل إلا بحالته، ولا يُحذف.';
  static const String ordersConfirmTitle = 'تأكيد الأمر؟';
  static const String ordersConfirmedFrozen = 'الأمر مؤكد مجمّد — التصحيح بالإلغاء وإعادة الأمر';
  static String ordersConfirmedWithNumber(Object? p1) => 'أُكد الأمر وأُصدر رقمه ${p1}';
  static String ordersConvertBody(Object? p1) => '${p1} — المتبقي من كل صنف محسوب من فواتير الأمر الحية:';
  static const String ordersConvertGate = 'التحويل من الأمر المؤكد حصراً — المسودة التزام غير معلن والمغلقة وفّى كاملاً والملغاة عُفيت';
  static String ordersConvertNotConfirmed(Object? p1) => 'التحويل من الأمر المؤكد حصراً — وحالة هذا الأمر «${p1}»';
  static const String ordersConvertNote = 'سيُفتح نموذج الفاتورة معبأً بالمتبقي بأسعار الأمر المرجعية — قيم قابلة للتعديل قبل الترحيل، والفاتورة الصادرة مرجعة لأمرها ولا سطر فيها يتجاوز متبقيه. الأوامر الموفاة كاملاً بلا سطر متبقٍ تُغلق حصراً.';
  static const String ordersConvertShortAction = 'تحويل لفاتورة';
  static const String ordersConvertTitle = 'تحويل الأمر لفاتورة';
  static const String ordersCount = 'عدد الطلبات';
  static const String ordersCustomerLabel = 'الزبون';
  static const String ordersDeleteDraftAction = 'حذف المسودة';
  static const String ordersDeleteDraftBody = 'المسودة التزام غير معلن فحذفها لا أثر له — والمرقّم لا يُحذف أبدًا (الحذف للمسودة حصراً).';
  static const String ordersDeleteDraftTitle = 'حذف المسودة؟';
  static String ordersDerivedFromBase(Object? p1) => 'مشتق من الأساسية ×${p1}';
  static const String ordersDetailsTitle = 'تفاصيل الأمر';
  static String ordersDocAndNumber(Object? p1, Object? p2) => '${p1} رقم ${p2}';
  static String ordersDraft(Object? p1) => 'مسودة ${p1}';
  static const String ordersEditAction = 'تعديل';
  static String ordersEditDraftBadge(Object? p1) => '${p1} — تعديل مسودة';
  static const String ordersEmptyHint = 'لا أوامر بعد — ابدأ بـ«أمر جديد»';
  static const String ordersExpectedDelivery = 'التوريد المتوقع';
  static const String ordersExpectedDeliveryOptional = 'التوريد المتوقع (اختياري)';
  static String ordersFulfillmentCompact(Object? p1, Object? p2, Object? p3) => 'المطلوب ${p1} · المنفَّذ ${p2} · المتبقي ${p3} (مكافئ أساسي)';
  static String ordersFulfillmentLine(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} — المطلوب ${p2} · المنفَّذ ${p3} · المتبقي ${p4} (مكافئ أساسي)';
  static const String ordersFulfillmentSection = 'خلاصة الوفاء (محسوبة من فواتير الأمر)';
  static const String ordersGone = 'الأمر غير موجود';
  static String ordersInlineBaseEquivalent(Object? p1) => ' (المكافئ ${p1} بالأساسية)';
  static String ordersInlineRefPrice(Object? p1) => ' · السعر المرجعي ${p1}';
  static String ordersItemEntry(Object? p1) => 'الصنف ${p1}';
  static String ordersLineQtyInvalid(Object? p1) => 'كمية السطر ${p1} غير صالحة — موجبة ومتسقة مع مكافئها الأساسي';
  // ن-74 (م9): ألسنة التاريخ والسعر والعملة للأوامر والعروض — المشترك بمفتاح مشترك (س239).
  static const String ordersDateInvalid = 'تاريخ الأمر غير حقيقي — اكتب تاريخاً صالحاً (YYYY-MM-DD)';
  static const String ordersExpectedDateInvalid = 'تاريخ التوريد المتوقع غير حقيقي — صححه أو اتركه فارغاً';
  static String ordersLinePriceInvalid(Object? p1) => 'سعر السطر ${p1} سالب — السعر موجب أو صفر «بلا سعر مرجعي»';
  static String ordersLinePriceAboveCeiling(Object? p1) => 'سعر السطر ${p1} فوق السقف — خانة زائدة لا معنى لها';
  static const String ordersCurrencyInvalid = 'العملة المختارة غير معروفة — اختر عملة من القائمة';
  // س421 (ب — ترحيلة v56): لسان خطأ لقطة الصرف — عين الفاتورة (D-082).
  static const String ordersFxRateInvalid =
      'لقطة سعر الصرف غير صالحة — موجبة، وعملة الأساس لقطتها 1,000,000 دائماً';
  static const String quotationsFxRateInvalid =
      'لقطة سعر الصرف غير صالحة — موجبة، وعملة الأساس لقطتها 1,000,000 دائماً';
  static const String quotationsDateInvalid = 'تاريخ العرض غير حقيقي — اكتب تاريخاً صالحاً (YYYY-MM-DD)';
  static const String ordersLineValue = 'قيمة السطر';
  static const String ordersLinesCount = 'عدد الأسطر';
  static const String ordersLinesEmpty = 'أسطر الأمر فارغة — لا أمر بلا صنف واحد على الأقل';
  static String ordersLoadFailed(Object? p1, Object? p2) => 'تعذر قراءة الطلبات: ${p1}${p2}';
  static const String ordersLog = 'سجل الطلبات';
  static const String ordersLogCsv = 'سجل الطلبات.csv';
  static const String ordersLogPdf = 'سجل الطلبات.pdf';
  static const String ordersLogXlsx = 'سجل الطلبات.xlsx';
  static const String ordersNewAction = 'أمر جديد';
  static String ordersNewBadge(Object? p1) => '${p1} — جديد';
  static const String ordersNewPickDirection = 'أمر جديد';
  static const String ordersNoSelection = 'بلا تحديد';
  static const String ordersNotFound = 'الأمر غير موجود أو محذوف';
  static const String ordersNoteOptional = 'الملاحظة (اختياري)';
  static const String ordersOpenInvoiceForm = 'فتح نموذج الفاتورة';
  static const String ordersPartyRequired = 'طرف الأمر مطلوب — أمر بيع لزبون وأمر شراء لمورد';
  static String ordersCsvName(Object? p1) => 'أمر-${p1}.csv';
  static String ordersPdfName(Object? p1) => 'أمر-${p1}.pdf';
  static String ordersXlsxName(Object? p1) => 'أمر-${p1}.xlsx';
  static const String ordersPricesCurrency = 'عملة الأسعار المرجعية';
  static const String ordersPricesSection = 'الأسعار';
  static const String ordersPricingNote = 'مرجعية وقت الأمر — الفاتورة هي المستند المالي';
  static const String ordersPrintAction = 'طباعة الأمر';
  static String ordersPrintFailed(Object? p1, Object? p2) => 'تعذر الطباعة: ${p1}${p2}';
  static const String ordersPurchaseCommitment = 'التزام شراء من مورد — يُحوَّل لفاتورة شراء';
  static String ordersQtyPhrase(Object? p1, Object? p2, Object? p3, Object? p4) => 'الكمية ${p1} ${p2}${p3}${p4}';
  static const String ordersQtyTotal = 'مجموع الكميات';
  static String ordersRefLineValue(Object? p1) => 'قيمة السطر المرجعية: ${p1}';
  static const String ordersRefPriceLabel = 'السعر المرجعي';
  static const String ordersRefPriceOptional = 'السعر المرجعي (اختياري)';
  static const String ordersSalesCommitment = 'التزام بيع لزبون — يُحوَّل لفاتورة بيع';
  static const String ordersSaveDraft = 'حفظ كمسودة';
  static const String ordersSaveEdit = 'حفظ التعديل';
  static const String ordersShareAction = 'مشاركة الأمر';
  static String ordersShareFailed(Object? p1, Object? p2) => 'تعذر المشاركة: ${p1}${p2}';
  static String ordersStoredPrice(Object? p1) => 'سعر ${p1} المخزن';
  static String ordersSummaryLine(Object? p1, Object? p2, Object? p3) => '${p1} · ${p2} · أسطر ${p3}';
  static String ordersQtySummary(Object? p1, Object? p2) => p1 == 1 ? 'صنف واحد · ${p2}' : '${p1} أصناف · ${p2}';
  static const String ordersSupplierLabel = 'المورد';
  static const String ordersTitle = 'طلبات الشراء والبيع';
  static const String ordersTitleNarrow = 'أمر';
  static String ordersTransitionInvalid(Object? p1, Object? p2) => 'لا ينتقل الأمر من «${p1}» إلى «${p2}» — الانتقالات: مسودة فتأكيد أو إلغاء، ومؤكد فإغلاق أو إلغاء';
  static const String ordersUnitAbbr = 'م';
  static const String ordersUnitLevel = 'المستوى';
  static const String ordersValidatorRejected = 'رفض مدقق الطلبات — راجع الحقول';
  static String ordersWithBaseUnit(Object? p1) => '${p1} (الأساسية)';
  static const String ordersWord = 'الأمر';
  static const String partiesAddParty = 'إضافة طرف';
  static const String partiesAddressOptional = 'العنوان (اختياري)';
  static const String partiesCardTitle = 'بطاقة طرف';
  static const String partiesCreditLimitOptional = 'حد الائتمان (اختياري)';
  static String partiesActionFailedOf(Object? p1) => 'تعذّر إتمام إجراء الطرف: ${p1}';
  static String partiesDeactivateConfirm(Object? p1) => 'تعطيل الطرف «${p1}»؟';
  static String partiesActivateConfirm(Object? p1) => 'تفعيل الطرف «${p1}»؟';
  static const String partiesKindChangeTitle = 'تغيير نوع الطرف';
  static String partiesKindChangeBody(Object? p1) =>
      'الطرف «${p1}» له مستندات قائمة — تغيير نوعه يقلب دلالة رصيده في الكشوف والتنبيهات. أتغيّره؟';
  static String partiesPhoneTooLong(Object? p1) =>
      'الهاتف أطول من الحد (${p1} محرفاً) — اختصره ليُحفظ';
  static String partiesAddressTooLong(Object? p1) =>
      'العنوان أطول من الحد (${p1} محرفاً) — اختصره ليُحفظ';
  static const String partiesCreditLimitScaleHint = 'الحد بعملة الأساس: الليرة السورية';

  static const String partiesCreditLimitPositive = 'حد الائتمان عدد موجب إن أُدخل — والفراغ يعني بلا سقف';
  static const String partiesCurrencyRequired = 'عملة الطرف لا تُحفظ فارغة — أعد اختيار العملة';
  static const String partiesDefaultCurrency = 'العملة الافتراضية';
  static const String partiesDisableParty = 'تعطيل الطرف';
  static const String partiesEmptyHint = 'لا أطراف بعد — أضف أول طرف بزر «إضافة طرف»';
  static const String partiesNameControlChars = 'الاسم يحمل محارف تحكم غير مرئية — أعد كتابته بلا لصق خارجي';
  static String partiesNameMatchesExisting(Object? p1) => 'الاسم مطابق حرفياً لطرف قائم: ${p1} — اختر اسماً آخر';
  static const String partiesNameRequiredMsg = 'الاسم إلزامي وحده — أدخل الاسم ثم احفظ';
  static const String partiesNewCardTitle = 'بطاقة طرف جديدة';
  static const String partiesNoSearchResults = 'لا نتائج مطابقة للبحث';
  static String partiesNumberCharset(Object? p1) => 'الرقم ${p1} يقبل الحروف والأرقام و - _ . حصراً — بلا مسافات ولا رموز أخرى، والكلمات المختصرة تُفصل بالشرطة';
  static const String partiesNumberField = 'رقم الطرف (الأساس)';
  static const String partiesNumberRequiredMsg = 'الرقم فارغ — لا يُحفظ طرف بلا رقم';
  static String partiesNumberUsedBy(Object? p1, Object? p2) => 'الرقم ${p1} مستخدم للطرف: ${p2}';
  static const String partiesOpenParty = 'فتح الطرف';
  static const String partiesPaymentDaysOptional = 'مدة السداد بالأيام (اختياري)';
  static const String partiesPhoneOptional = 'الهاتف (اختياري)';
  static const String partiesReenableParty = 'إعادة تفعيل الطرف';
  static const String partiesSearchHint = 'بحث بالاسم أو الرقم أو الهاتف';
  static const String pbkdf2AttestTag = 'دِقَّة-تثبيت-س221';
  static const String pbkdf2ChannelMissing = 'قناة غائبة (ويندوز/الاختبارات) — الخالص س219';
  static const String pbkdf2EmptyChannelReply = 'جواب القناة فارغ';
  static const String pbkdf2NativeAttested = 'الأصيلة مثبتة بتحقق ذاتي (1000 تكراراً)';
  static const String pbkdf2NativeChannelFailed = 'فشل قناة الأصيلة — الخالص س219';
  static const String pbkdf2NativeEmptyReply = 'جواب القناة الأصيلة فارغ';
  static const String pbkdf2NativeMismatch = 'جواب أصيل مخالف للمتجه — أُبطل وأُبقي الخالص س219';
  // س492 (NP-1): لسان القناة العالقة بعد التثبيت.
  static const String pbkdf2NativeHung = 'علّقت قناة الأصيلة أثناء الاشتقاق فانتقل للبديل الخالص — لا كسر، أبطأ فقط';
  static const String pbkdf2NotAttestedYet = 'لم يُجرَ التثبيت بعد';
  static const String pbkdf2UnattestedForTests = 'فُكّ التثبيت (اختبارات)';
  static const String periodsBalancedOk = 'الميزان متوازن ✓';
  static const String periodsCloseAction = 'إقفال';
  static String periodsCloseConfirm(Object? p1, Object? p2) => 'إقفال الفترة ${p1} → ${p2}';
  static const String periodsCloseTitle = 'إقفال الفترة';
  static const String periodsClosedBadge = 'مقفلة';
  static String periodsClosedDone(Object? p1, Object? p2) => 'أُقفلت الفترة ${p1} → ${p2} — وما فيها مثبّت لا حركة تعود إليه';
  static String periodsDebitCreditLine(Object? p1, Object? p2) => 'مدين ${p1} · دائن ${p2}';
  static const String periodsDoneAction = 'تم';
  static const String periodsHasOpening = 'افتتاحية';
  static const String periodsJoinSemicolon = '؛ ';
  static const String periodsLeavePendingHint = 'أكّد تركها معلقة لا تُرحَّل حتى الفك';
  static String periodsLossPosting(Object? p1) => 'خسارة ${p1} وحدة صغرى — بالعكس 331 مديناً / 332 دائناً';
  static const String periodsLossWord = 'خسارة';
  static const String periodsNoOpenDrafts = 'لا مسودات مفتوحة في هذه الفترة — الإقفال يجمد كل ما فيها إلى الأبد.';
  static const String periodsNoOpening = 'بلا افتتاحية';
  static const String periodsOpenBadge = 'مفتوحة';
  static const String periodsPermissionsNote = 'الإقفال صلاحية مدير حصراً — والفك طارئ لأن سببه نصي إلزامي يوثق في السجل. المسودات المعلقة فوق المقفلة لا تُرحَّل حتى الفك.';
  static String periodsProfitPosting(Object? p1) => 'ربح ${p1} وحدة صغرى — ينتقل 332 مديناً / 331 دائناً';
  static const String periodsProfitWord = 'ربح';
  static String periodsRange(Object? p1, Object? p2) => 'فترة ${p1} → ${p2}';
  static const String periodsReopenAction = 'فك الإقفال';
  static String periodsReopenConfirm(Object? p1, Object? p2) => 'فك إقفال الفترة ${p1} → ${p2}';
  static const String periodsReopenNote = 'فك الإقفال طارئ بسبب نصي إلزامي — اكتب سبب الفك ولا يفتح بلا سبب';
  static const String periodsReopenReason = 'سبب الفك (إلزامي)';
  static const String periodsReopenTitle = 'فتح الفترة';
  static const String periodsReopenYearClosedNote =
      'تنبيه: فترة بسنة مقفلة نهائياً — قيود الإقفال وافتتاحية السنة '
      'التالية صارت وراءها ففكُّها يفسد تسليم الميزان بين السنتين';
  static String periodsReopenedDone(Object? p1, Object? p2) => 'فُتحت الفترة ${p1} → ${p2} — والسبب موثق في سجل الأحداث';
  static const String periodsResultIsPreliminary = 'النتيجة قبلية';
  static const String periodsSnapshotFailedNote = 'تعذرت النسخة الحدثية قبل الإقفال — الإقفال يمضي ومركز النسخ سجل العطل بشارة حمراء';
  static const String periodsStateClosedOnce = 'الحالة: مقفلة — الإقفال مرة واحدة';
  static String periodsStateOpen(Object? p1, Object? p2) => 'الحالة: مفتوحة · الفترات: ${p1} منها ${p2} مفتوحة';
  static const String periodsTitle = 'الفترات والإقفال';
  static const String periodsUnbalanced = 'الميزان غير متوازن — راجع فوراً!';
  static String periodsUndecidedDraft(Object? p1) => 'في الفترة ${p1} مسودة غير محسومة:';
  static String periodsYearClosedDone(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5, Object? p6) => 'أُقفلت السنة ${p1} — صافيها ${p2} ${p3} وحدة صغرى، وقيودها ${p4} إغلاقية و${p5}، والبذرة ${p6} بفتراتها المفتوحة. السنة المقفلة لا ترحيل فيها أبداً';
  static String periodsYearRange(Object? p1, Object? p2, Object? p3) => 'سنة ${p1} (${p2} → ${p3})';
  static String periodsYearSummary(Object? p1, Object? p2, Object? p3, Object? p4) => 'الإيرادات ${p1} · المصروفات ${p2} · أسطر الإغلاق ${p3} · الافتتاحية ${p4} سطراً';
  static const String periodsYearlyClose = 'الإقفال السنوي';
  static const String periodsYearlyCloseAction = 'ترحيل الإقفال السنوي';
  static const String periodsYearlyCloseConfirm = 'أكّد الإقفال السنوي — قيودُ الإغلاق تُرحَّل بتاريخ نهاية السنة وتُبذر السنة التالية بافتتاحيتها، والسنة المقفلة لا ترحيل فيها أبداً';
  static const String periodsYearlySnapshot = 'نسخة سنوية دائمة';
  static String periodsYearlySnapshotDone(Object? p1) => 'أُنشئت النسخة السنوية للسنة ${p1} (بيانات مع المرفقات) ولا تُحذف آلياً أبداً.\nانقلها الآن خارج الجهاز من شاشة كتالوج النسخ — هي النسخة الأرشيفية الوحيدة للسنة المقفلة.';
  static const String priceUpdateBack = 'رجوع';
  static const String priceUpdateBothPrices = 'سعري البيع والشراء';
  static const String priceUpdateCategory = 'التصنيف';
  static String priceUpdateConfirmBody(Object? p1, Object? p2, Object? p3) => 'سيتم تعديل أسعار ${p1} صنفاً من تصنيف «${p2}» على ${p3} — المعاينة المعروضة هي ما سيُكتب حرفاً. فواتير التاريخ بلقطات أسعارها لا تُمس، ولا تراجع إلا بترقية معاكسة. ومستويات التعبئة: المشتق يُعاد اشتقاقه آلياً واليدوي يُضرب بالنسبة نفسها.';
  static const String priceUpdateConfirmTitle = 'تأكيد الترقية الجماعية';
  static String priceUpdateDone(Object? p1) => 'تمت ترقية أسعار ${p1} صنفاً — وفواتير التاريخ سليمة بلقطاتها';
  static const String priceUpdateExecute = 'تنفيذ الترقية';
  static String priceUpdateExecuteOf(Object? p1) => 'تنفيذ الترقية على ${p1} صنفاً';
  static const String priceUpdateNewCol = 'الجديد';
  static const String priceUpdateNoCategorized = 'لا أصناف نشطة بتصنيف — التصنيف أساس الترقية الجماعية. حرّر التصنيف في بطاقة الصنف ثم عد لهذه الشاشة.';
  static const String priceUpdateOldCol = 'القديم';
  static const String priceUpdatePercentField = 'النسبة بالمئة (مثال: 2.5 أو -3)';
  static const String priceUpdatePercentInvalid = 'أدخل نسبة غير صفرية — أكتب خانتين عشريتين كحد أقصى';
  static String priceUpdatePreviewCount(Object? p1) => 'معاينة (${p1} صنفاً في التصنيف)';
  static String priceUpdatePreviewIntro(Object? p1, Object? p2) => 'المعاينة — ${p1} صنفاً ستتغير أسعاره من ${p2} بالتصنيف:';
  static const String priceUpdatePurchasePrice = 'سعر الشراء';
  static const String priceUpdateQtyBreakSuffix = ' — ⚠ انكسار علاقة السعر بالكمية';
  static const String priceUpdateSalePrice = 'سعر البيع';
  static String priceUpdateSalePurchaseLine(Object? p1, Object? p2) => 'بيع ${p1} · شراء ${p2}';
  static const String priceUpdateTarget = 'الهدف';
  static const String priceUpdateTitle = 'رفع أسعار جماعي';
  static const String printAmountCol = 'المبلغ';
  static const String printAppBranding = 'دِقَّة — نظام المحاسبة العربي';
  static const String printColumnWeightsExample = 'مثال: 2، 1، 1، 1';
  static const String printColumnWeightsField = 'نِسب الأعمدة (مفصولة بفواصل)';
  static String printColumnWeightsHint(Object? p1) => 'نِسب أعمدة الجدول — الأكبر وزناً أعرض عموداً. الترتيب: ${p1} — والفراغ يعيد الأعمدة المتساوية.';
  static const String printCommaJoin = '،';
  static const String printCommaSpaceJoin = '، ';
  static const String printCustomerCopy = 'نسخة الزبون';
  static const String printCustomerCopyNote = 'كاملة بالأسعار والمجاميع والتفقيط';
  static const String printDeliveryNoteToggle = 'عمود «ملاحظة التسليم» (فواتير البيع)';
  static String printDirectUnsupported(Object? p1, Object? p2) => 'الطباعة المباشرة غير مدعومة على هذه المنصة — استخدم «مشاركة PDF» لحفظه أو إرساله — ${p1}${p2}';
  static const String printDocumentFrom = 'مستند من دِقَّة';
  static const String printDocumentWord = 'مستند';
  static const String printFreeTextBottom = 'نص حر أسفل الورقة';
  static const String printFreeTextBottomHint = 'مثال: شكراً لتعاملكم معنا — يُترك فارغاً';
  static const String printFreeTextTop = 'نص حر أعلى الورقة';
  static const String printFreeTextTopHint = 'مثال: فاتورة ضريبية — يُترك فارغاً لعدم الطباعة';
  static String printGenFailed(Object? p1, Object? p2) => 'تعذر توليد الطباعة — ${p1}${p2}';
  static const String printImageMovementReports = 'تقارير الحركة والمشتريات';
  static const String printImageStockReport = 'تقرير المخزون';
  static const String printImageWord = 'الصورة';
  static const String printInvoiceTitle = 'طباعة الفاتورة';
  static const String printInvoiceType = 'نوع الفاتورة';
  static const String printItemCol = 'الصنف';
  static String printBigStatementBody(Object? p1, Object? p2) =>
      'هذا الكشف يضم ${p1} سطرًا (~${p2} صفحة). إعداده قد يطول على الجهاز — يُنصح بالتقسيم أجزاءً.';
  static const String printBigStatementSingle = 'ملف واحد';
  static const String printBigStatementSplit = 'تقسيم إلى أجزاء';
  static const String printBigStatementTitle = 'الكشف كبير';
  static const String printKeeperCopy = 'نسخة أمين المستودع (بلا أسعار)';
  static const String printKeeperCopyNote = 'الصنف والكمية ومجموع الكميات — للتجهيز والتسليم';
  static const String printKeeperDisabledNote = 'إلغاؤه يطبع نسخة الزبون حصراً بعد الترحيل — والعودة من هنا.';
  static const String printKeeperWithCustomer = 'نسخة أمين المستودع مع نسخة الزبون';
  static const String printLandscape = 'عرضي';
  static const String printNoLines = 'لا أسطر';
  static const String printNoteCol = 'ملاحظة';
  static const String printOrientation = 'الاتجاه';
  static const String printOrientationColon = 'الاتجاه:';
  static const String printPageSize = 'القياس';
  static const String printPageSizeColon = 'القياس:';
  static String printPartOf(Object? p1, Object? p2) => 'الجزء ${p1} من ${p2}';
  static String printPartsDone(Object? p1) => 'أُعدّ الملف في ${p1} أجزاء وشارك';
  static const String printPortrait = 'طولي';
  static const String printPrintedBy = 'طُبع من دقة';
  static String printProgressBody(Object? p1) => 'جارٍ إعداد الملف — ${p1} سطرًا';
  static const String printProgressCancelled = 'أُلغي إعداد الملف';
  static const String printProgressTitle = 'إعداد ملف الطباعة';
  static const String printPurchaseInvoices = 'فواتير الشراء';
  static const String printPurchaseReturn = 'مردود الشراء';
  static const String printQtyCol = 'الكمية';
  static const String printReceiverCol = 'مستلم';
  static const String printReceiverToggle = 'عمود «مستلم» بأسطر الفاتورة';
  static const String printRestoreDefaults = 'استعادة افتراضيات هذا النوع';
  static const String printSalesInvoices = 'فواتير البيع';
  static const String printSalesReturn = 'مردود البيع';
  static const String printTafqitLineToggle = 'سطر التفقيط «فقط ... لا غير»';
  static String printTaxNumberOf(Object? p1) => 'الرقم الضريبي: ${p1}';
  static const String printTemplatesNote = 'القالب يقرر ما يظهر بالورقة لا ما يُحسب — والنسب ثابتة على أي قياس ورق. نسخة أمين المستودع قالب كمّي بلا أسعار لعرف قسائم التعبئة عند البرامج.';
  static const String printTemplatesTitle = 'قوالب طباعة الفواتير';
  static const String printUnitPriceCol = 'سعر الوحدة';
  // ═══ س246 — عروض الأسعار بيعاً وشراءً (docs/21 — الوحدة كاملة) ═══
  static String quotationsSaveFailed(Object? p1, Object? p2) => 'تعذر حفظ العرض — ${p1}${p2}';
  static const String quotationsAcceptAction = 'قبول العرض';
  static String quotationsAcceptBody(Object? p1, Object? p2) => 'قبول «${p1}» من ${p2}.\nالاتفاق مسجَّل — يبقى العرض وثيقة الحقيقة الحية تنتظر لحظة إنشاء الطلب التي تختارها أنت.';
  static const String quotationsAcceptTitle = 'قبول العرض؟';
  static const String quotationsAcceptedDone = 'قُبل العرض — اتفاق مسجَّل ينتظر التحويل إلى أمر';
  static String quotationsChildOrderLine(Object? p1, Object? p2, Object? p3) => 'أمر ${p1} — ${p2} · ${p3}';
  static const String quotationsChildOrdersSection = 'الأوامر المولدة من هذا العرض';
  static const String quotationsCloseConversionAction = 'إغلاق التحويل';
  static String quotationsCloseConversionBody(Object? p1) => 'إغلاق تحويل «${p1}» بكلمة صريحة: يصير «محوَّلاً» نهائياً ولو بقي متبقٍ لم يُحوَّل — قرار المالك أن الوعد انتهى فلا تحويل بعده.';
  static const String quotationsCloseConversionTitle = 'إغلاق التحويل بكلمة صريحة؟';
  static const String quotationsClosedConversionDone = 'أُغلق التحويل — صار العرض «محوَّلاً» نهائياً';
  static String quotationsConversionLine(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1}: المعروض ${p2} · المحوَّل ${p3} · المتبقي ${p4}';
  static const String quotationsConversionSection = 'خلاصة التحويل (محسوبة من الأوامر الحية)';
  static String quotationsConvertBody(Object? p1) => 'حوّل «${p1}»: البنود كلها محددة سلفاً — فُض علامة بعضها لتحويل بعضه، والجزئي لا يغلق العرض.';
  static const String quotationsConvertGate = 'التحويل للمقبول حصراً — لا تحويل إلا بعد قبول';
  static String quotationsConvertNotAccepted(Object? p1) => 'العرض ${p1} لا يُحوَّل — القبول أولاً';
  static const String quotationsConvertNote = 'التحويل يفتح نموذج أمر ببنوده المحددة بأسعارها — والأمر يحمل مرجع عرضه.';
  static const String quotationsConvertShortAction = 'تحويل إلى أمر';
  static const String quotationsConvertTitle = 'تحويل العرض إلى أمر';
  static const String quotationsCount = 'عدد العروض';
  static String quotationsCsvName(Object? p1) => 'عرض-${p1}.csv';
  static const String quotationsDateLabel = 'تاريخ العرض';
  static const String quotationsDeleteDraftBody = 'حذف المسودة نهائي مع أسطرها — ما خرج للطرف لا يُحذف (المسودة وحدها).';
  static const String quotationsDeleteDraftTitle = 'حذف مسودة العرض؟';
  static const String quotationsDetailsTitle = 'تفاصيل العرض';
  static const String quotationsDraftNote = 'العرض مسودة وعد أسعار — لا قيد ولا حركة مخزون. الترقيم لحظة الإرسال حصراً.';
  static String quotationsEditDraftBadge(Object? p1) => 'تعديل مسودة ${p1}';
  static const String quotationsEmptyHint = 'لا عروض بعد — ابدأ بوعد أسعار جديد';
  static const String quotationsFrozen = 'العرض المُرسل مجمّد — التعديل والحذف للمسودة وحدها';
  static const String quotationsGone = 'العرض غير موجود';
  static const String quotationsLog = 'سجل عروض الأسعار';
  static const String quotationsLogCsv = 'سجل عروض الأسعار.csv';
  static const String quotationsLogPdf = 'سجل عروض الأسعار.pdf';
  static const String quotationsLogXlsx = 'سجل عروض الأسعار.xlsx';
  static const String quotationsNewAction = 'عرض جديد';
  static String quotationsNewBadge(Object? p1) => '${p1} جديد';
  static const String quotationsNewPickDirection = 'عرض جديد';
  static const String quotationsNotFound = 'العرض غير موجود أو محذوف';
  static const String quotationsOpenOrderForm = 'فتح نموذج الأمر';
  static const String quotationsOriginLabel = 'عرض السعر الأصل';
  static const String quotationsPartyRequired = 'طرف العرض مطلوب — عرض بيع لزبون وعرض شراء لمورد';
  static String quotationsPdfName(Object? p1) => 'عرض-${p1}.pdf';
  static String quotationsXlsxName(Object? p1) => 'عرض-${p1}.xlsx';
  static const String quotationsPickValidUntil = 'اختيار تاريخ الانتهاء';
  static const String quotationsPricingNote = 'وعد أسعار لا مستند محاسبياً — الحساب يبدأ من الفاتورة';
  static const String quotationsPrintAction = 'طباعة العرض';
  static const String quotationsPurchaseCommitment = 'طلب أسعار من مورد (RFQ) — يُحوَّل إلى أمر شراء';
  static const String quotationsRejectAction = 'رفض العرض';
  static String quotationsRejectBody(Object? p1) => 'رفض «${p1}» — قال الطرف لا: نهاية قراءة فقط.';
  static const String quotationsRejectTitle = 'رفض العرض؟';
  static const String quotationsRejectedDone = 'رُفض العرض — نهاية قراءة فقط';
  static const String quotationsSalesCommitment = 'وعد أسعار لزبون — يُحوَّل إلى أمر بيع';
  static const String quotationsSendAndNumber = 'إرسال العرض';
  static String quotationsSendBody(Object? p1, Object? p2, Object? p3) => 'إرسال «${p1}» إلى ${p2} بأسطره ${p3}.\nالإرسال يمنح العرض رقمه المتسلسل ويجمّد تعديله وحذفه — فلا يُرسل إلا ناضجاً.';
  static const String quotationsSendTitle = 'إرسال العرض؟';
  static String quotationsSentWithNumber(Object? p1) => 'أُرسل العرض برقم ${p1}';
  static String quotationsTerminalNote(Object? p1) => 'العرض ${p1} — نهاية قراءة فقط.';
  static const String quotationsTitle = 'عروض الأسعار';
  static const String quotationsValidUntilLabel = 'الصلاحية إلى';
  static String quotationsValidUntilShort(Object? p1) => 'صالح حتى ${p1}';
  static String quotationsValidityComputed(Object? p1, Object? p2) => '${p1} أيام ← ينتهي ${p2}';
  static const String quotationsValidityDaysLabel = 'الصلاحية (أيام)';
  static const String quotationsValidityInvalid = 'الصلاحية غير صالحة — أيام بين 1 و365 وانتهاء بتاريخ العرض أو بعده';
  static const String quotationsWord = 'العرض';

  // م-0-3 (س382 — صياغة العروض المقررة 7-5): لسان العروض لا الأوامر
  // — «عرض بيع/عرض شراء» و«مسودة عرض بيع» و«عرض بيع رقم X» ورسائل
  // التحقق بلسان العروض (الجذر: QuotationDirection معرّف OrderDirection
  // فورث المحرر لسان الأوامر حرفياً).
  static const String quotationsSaleDirectionLabel = 'عرض بيع';
  static const String quotationsPurchaseDirectionLabel = 'عرض شراء';
  static String quotationsDraft(Object? p1) => 'مسودة ${p1}';
  static String quotationsDocAndNumber(Object? p1, Object? p2) =>
      '${p1} رقم ${p2}';
  static const String quotationsLinesEmpty =
      'أسطر العرض فارغة — لا عرض بلا صنف واحد على الأقل';
  static String quotationsLineQtyInvalid(Object? p1) =>
      'كمية السطر ${p1} غير صالحة — موجبة ومتسقة مع مكافئها الأساسي';
  static String quotationsLinePriceInvalid(Object? p1) =>
      'سعر السطر ${p1} سالب — السعر موجب أو صفر «بلا سعر معروض»';
  static String quotationsLinePriceAboveCeiling(Object? p1) =>
      'سعر السطر ${p1} فوق السقف — خانة زائدة لا معنى لها';
  static const String quotationsCurrencyInvalid =
      'العملة المختارة غير معروفة — اختر عملة من القائمة';
  static String quotationsTransitionInvalid(Object? p1, Object? p2) =>
      'لا ينتقل العرض من «${p1}» إلى «${p2}» — الانتقالات بقانون آلة حالاته';
  static const String quotationsValidatorRejected =
      'رفض مدقق العروض — راجع الحقول';
  static const String receivablesAging = 'أعمار الذمم';
  static const String receivablesAgingLensPrefix = 'فوهج الأعمار: ';
  static const String receivablesAllSettled = 'لا ذمم — كل الحسابات مصفاة';
  static const String receivablesCreditBadge = 'دائنة';
  static const String receivablesCreditNote = 'دائنة — نحن مدينون لهم';
  static const String receivablesDebitBadge = 'مدينة';
  static String receivablesDebitCreditLine(Object? p1, Object? p2) => 'المدين: ${p1} — الدائن: ${p2}';
  static const String receivablesDebitNote = 'مدينة — هم يدينون لنا';
  static const String receivablesLensTotal = 'مجموع الفوهة';
  static const String receivablesNetSettled = 'الصافي: مصفاة — لا ذمة';
  static String receivablesNetTheyOwe(Object? p1) => 'الصافي: هم يدينون لنا ${p1}';
  static String receivablesNetWeOwe(Object? p1) => 'الصافي: نحن مدينون لهم ${p1}';
  static const String receivablesNewVoucher = 'سند جديد';
  static const String receivablesNoAging = 'لا أعمار — لا فواتير آجلة مستحقة';
  static const String receivablesNoEntries = 'لا قيود مرحّلة على الطرف';
  static const String receivablesNoneInFilter = 'لا أرصدة بهذا الفلتر';
  static String receivablesStatementOf(Object? p1) => 'كشف حساب — ${p1}';
  static const String receivablesTitle = 'أرصدة الأطراف';
  static String receivablesTotalOf(Object? p1) => 'الإجمالي: ${p1}';
  static String receivablesTotalsBlock(Object? p1, Object? p2, Object? p3) => 'مدين ${p1}\nدائن ${p2}\nالصافي التراكمي: ${p3}';
  static const String remindersAttachmentsNone = 'صور الأصناف تغيّرت ولم تدخل أي نسخة تضم المرفقات بعد.';
  static const String remindersAttachmentsOut = 'المرفقات خارج آخر نسخة';
  static String remindersAttachmentsSince(Object? p1) => 'صور الأصناف تغيّرت بعد آخر نسخة تضم المرفقات (${p1}).';
  static const String remindersAwaitingCharge = 'السارية بانتظار الشحن';
  static String remindersBackupFailedBody(Object? p1) => 'فشل آخر محاولة نسخ: ${p1} — راجع كتالوج النسخ لمعرفة آخر نسخة سليمة.';
  static const String remindersBackupFailedTitle = 'فشل النسخ الاحتياطي';
  static const String remindersBackupNow = 'أنشئ نسخة الآن';
  static const String remindersBackupWithAttachments = 'أنشئ نسخة الآن (مع المرفقات)';
  static const String remindersBatteryBody = 'تخطّت النسخة السارية: بطارية أندرويد تحت 20% — تُستأنف تلقائياً بعد الشحن. لا فعل مطلوباً منك.';

  /// س487 (AB-2): إيقاف النسخ التلقائي — إفصاح دائم بالمتابعات.
  static const String remindersAutoOffTitle = 'النسخ التلقائي متوقف';
  /// س488 (RS-5/RS-7): إفصاح السنات المقفلة بقوائم التقرير.
  /// س488 (RS-5): فاصل أسماء السنات بالإفصاح.
  static const String reportsYearsJoinComma = '، ';
  static String reportsClosedYearsNotice(Object? p1) =>
      'أرقام سنة مقفلة في هذا المدى (${p1}) — قيودها محسومة بقيود الافتتاح ولا تقبل التعديل';
  static const String reportsPermsLoadError =
      'تعذّرت قراءة صلاحيات الجلسة — القوائم المالية مخفية احتياطاً (أعد فتح الشاشة للمحاولة ثانية)';
  static const String remindersAutoOffBody =
      'لن تُنشأ نسخ تلقائية حتى يُفعَّل النسخ التلقائي من بطاقته بالإعدادات — النسخة اليدوية تعمل كما هي.';
  /// س487 (BC-1): خزنة الجهاز غير مقروءة — نسخ بمفتاح البرنامج.
  static const String remindersVaultDownTitle = 'نسخ غير محمية بمفتاح الخزنة';
  static const String remindersVaultDownBody =
      'تعذّرت قراءة خزنة الجهاز فالنسخ الجارية تُكتب بمفتاح البرنامج المعروف — راجع خزنة جهازك ليصعد التشفير إلى مفتاح الخزنة.';
  static String remindersHealthy(Object? p1) => 'النسخ الاحتياطي بحماية سليمة — آخر نسخة ${p1}';
  static const String remindersNoRecentSnapshot = 'بلا نسخة احتياطية حديثة';
  static const String remindersNoneYet = 'لم تُنشأ أي نسخة احتياطية بعد — بياناتك بلا حماية.';
  static const String remindersOpenCatalog = 'افتح الكتالوج';
  static const String remindersQuotaNear = 'الحصة تقترب من السقف';
  static String remindersQuotaNearBody(Object? p1) => 'استُهلك ${p1}% من سقف حصة مجلد النسخ — عند 95% تتوقف الساعية تلقائياً. صدّر ما يهمك واحذف القديم من الكتالوج.';
  static const String remindersQuotaPaused = 'الساعية متوقفة بحصة ممتلئة';
  static String remindersQuotaPausedBody(Object? p1) => 'تخطّت النسخة السارية: استهلاك الحصة بلغ ${p1}% — تُستأنف تلقائياً متى تحرّر الحيز بتصدير القديم أو حذفه من الكتالوج.';
  static String remindersStale(Object? p1, Object? p2) => 'مرّ ${p1} يوماً على آخر نسخة (${p2}) — بياناتك بلا حماية حديثة.';
  static const String reportNoRows = 'لا صفوف';
  static const String restoreAction = 'استعادة';
  static const String restoreAttemptsExhausted = 'استُنفدت المحاولات الخمس — البوابة مقفلة';
  static String restoreConfirmBody(Object? p1) => 'سيُستبدل ملف القاعدة الحالي كاملاً بنسخة ${p1}.\nتُلتقط لقطة رجوع آلية قبل الاستبدال، والجلسة الحالية تُمسح ويُطلب دخول بمدير من النسخة المستعادة.';
  static String restoreConfirmFacts(Object? p1, Object? p2) => 'وقائع النسخة: بتاريخ ${p1} · حجم ${p2}';
  static const String restoreConfirmTitle = 'تأكيد الاستعادة';
  static const String restoreDbIntegrityCorrupt = 'سلامة القاعدة: غير سليمة';
  static const String restoreDbIntegrityOk = 'سلامة القاعدة: سليمة';
  static const String restoreDbIntegrityUnknown = 'سلامة القاعدة: غير مؤكدة';
  static const String restoreDoneBody = 'استُبدلت القاعدة بنسخة ناجحة التحقق.\nسيُطلب الآن دخول بمدير من النسخة المستعادة.';
  static const String restoreExternalFile = 'ملف خارجي';
  static const String restoreGateTitle = 'بوابة الاستعادة';
  static String restoreIntegrityDetail(Object? p1) => 'نتيجة الفحص: ${p1}';
  static const String restoreLoginAction = 'تسجيل الدخول';
  static const String restoreLoginExhausted = 'استُنفدت محاولات الدخول الخمس بعد الاستعادة.\nاختر نسخة أخرى للاستعادة، أو أعد المحاولة لاحقاً.';
  static const String restoreNoActiveManager = 'لا مدير نشط في النسخة المستاعدة — استخدم «اختيار نسخة أخرى» أو «إعادة المحاولة لاحقاً» بعد تفعيل مدير بأداة خارجية.';
  static const String restoreNoDocuments = 'لا مستندات';
  static const String restoreNoMetaDate = 'غير مسجل';
  static const String restoreOtherSnapshot = 'استعادة نسخة أخرى';
  static const String restorePickManager = 'اختر مديراً وادخل كلمة المرور';
  static const String restorePickOther = 'اختيار نسخة أخرى';
  static String restorePickerFailed(Object? p1, Object? p2) => 'تعذر فتح المنتقي — ${p1}${p2}';
  static const String restoreRestoredLoginHint = 'استُعيدت القاعدة من نسخة احتياطية.\nادخل بمدير نشط من النسخة المستعادة للمتابعة.';
  static String restoreRetryCooldown(Object? p1) => 'القفل مؤقت — أعد المحاولة بعد ${p1} دقيقة';
  static const String restoreRetryLater = 'إعادة المحاولة لاحقاً';
  static const String restoreSecretField = 'رمز الاسترداد أو كلمة المرور';
  static const String restoreSecretHint = 'هذه النسخة من جهاز آخر أو مقفلة بكلمة مرور — أدخل رمز الاسترداد المطبوع عند أول تشغيل (أو كلمة المرور للمقفلة) ثم أعد المحاولة.';
  static String restoreSnapshotMeta(Object? p1, Object? p2, Object? p3, Object? p4) => 'تاريخ النسخة: ${p1}\nمصدر النسخة: ${p2}\nجهاز المصدر: ${p3}\nإصدار المخطط: ${p4}';
  static String restoreSnapshotStats(Object? p1, Object? p2, Object? p3) => 'آخر مستند: ${p1}\nعدد المستخدمين: ${p2}\nإجمالي الفواتير: ${p3}';
  static const String restoreSucceeded = 'تمت الاستعادة بنجاح';
  static const String restoreUndoAction = 'تراجع عن الاستعادة';
  static String restoreUndoWindowBody(Object? p1, Object? p2) => 'الاستعادة الأخيرة كانت من ${p1}.\nلقطة ما قبل الاستعادة ${p2} مثبتة — التراجع متاح حتى أول عملية كتابة.';
  static const String restoreUndoWindowOpen = 'نافذة التراجع عن الاستعادة مفتوحة';
  static const String restoreUnlockAction = 'فك النسخة';
  static const String restoreUnlockSecret = 'سر فك النسخة';
  static const String restoreUnnamed = 'غير مسمّى';
  static const String restoreUserField = 'المستخدم (مدير النسخة)';
  static String restoreVerifyFailed(Object? p1, Object? p2) => 'تعذر التحقق — ${p1}${p2}';
  static String restoreWrongPassword(Object? p1) => 'كلمة المرور غير صحيحة أو المستخدم معطل (محاولة ${p1} من 5)';
  static const String rolesAssignAction = 'تعيين';
  static const String rolesChangeRole = 'تغيير الدور';
  static const String rolesCreateAction = 'إنشاء الدور';
  static const String rolesDisabledSuffix = ' — معطل';
  static const String rolesEditPermissions = 'تعديل الأذونات';
  static const String rolesEmptyHint = 'لا أدوار بعد — أضف أول دور بزر «دور جديد»';
  static const String rolesNameField = 'اسم الدور';
  static const String rolesNewTitle = 'دور جديد';
  static const String rolesNoUsers = 'لا مستخدمين بعد';
  static String rolesPermissionsOf(Object? p1) => 'أذونات الدور «${p1}»';
  static const String rolesPermissionsTitle = 'أذونات الدور';
  static String rolesRoleNumber(Object? p1) => 'دور #${p1}';
  static String rolesRowSummary(Object? p1, Object? p2) => '${p1} مستخدم · الأذونات: ${p2}';
  static const String rolesSavePermissions = 'حفظ الأذونات';
  static const String rolesSelfGuardDenied = 'تغيير دورك أنت لمدير حصراً (حرس المجال)';
  static const String rolesStarGuardDenied = 'منح كل الوحدات أو المساس بدور قائم عليها لمدير حصراً (حرس المجال)';
  static const String rolesSeededNote = 'الأدوار النمطية مزروعة بأذوناتها الافتراضية: مدير الكل، ومحاسب المحاسبة كلها مع بوابة ترحيل مسودات الآخرين والقوائم المالية، وأمين مستودع الأصناف وتقارير المخزون حصراً (س227: القوائم المالية ببوابتها الفرعية)، وبائع ومندوب الأطراف والفواتير والسندات وفواتيرهما بيدِهما والبوابة تُمنح لمن شئت من الأدوار حتى البائع. عدّل ما شئت — والفرض على الرئيسية لصاحب الجلسة فور إغلاقها.';
  static const String rolesSpecialGates = 'بوابات خاصة';
  static const String rolesTab = 'الأدوار';
  static const String rolesTitle = 'الصلاحيات';
  // س397 (الدمج بس395): الشاشة الواحدة بقسميها — الأدوار والمستخدمون.
  static const String rolesUsersMergedTitle = 'المستخدمون والصلاحيات';
  static String rolesUserLine(Object? p1, Object? p2, Object? p3) => 'دخوله: ${p1} · دور: ${p2}${p3}';
  static String rolesUserRoleOf(Object? p1) => 'دور المستخدم «${p1}»';

  /// س486 (UR-3): تأكيد النجمة — اختيار كل الوحدات يمنح البوابات كلها.
  static const String rolesStarConfirmTitle =
      'منح كل الوحدات (دور مدير)؟';
  static const String rolesStarConfirmBody =
      'اختيار كل الوحدات يجعل هذا الدور دورَ مدير: يمنح معها كل البوابات '
      'الفرعية (ترحيل مسودات الآخرين، والتقارير المالية، وإنشاء '
      'المستخدمين وتعطيلهم، والفترات والإقفال، وتصدير البيانات) وكل ما '
      'يشترط كامل الوحدات (النسخ الاحتياطي والاستيراد وبيانات الشركة '
      'وقفل الخمول).';
  static const String rolesStarConfirmAction = 'نعم — دور مدير';

  /// س486 (UR-4): تأكيد تغيير الدور — أثره فوري على صلاحيات صاحبه.
  static const String rolesChangeConfirmTitle = 'تغيير دور المستخدم؟';
  static String rolesAssignFailed(Object? p1) => 'تعذّر تعيين الدور — ${p1}';
  static String rolesChangeConfirmBody(Object? p1, Object? p2) =>
      'دور «${p1}» يصير «${p2}» — صلاحياته تتغير فوراً بهذا الحفظ.';
  static const String rolesUsersTab = 'المستخدمون';
  static const String stockCountActiveBadge = 'جارٍ';
  static const String stockCountAddToSession = 'أضف للجلسة';
  static const String stockCountAllItems = 'كل الأصناف';
  static const String stockCountBackToEdit = 'رجوع للتعديل';
  static String stockCountBaseEquivalent(Object? p1) => 'المكافئ بالأساسية: ${p1}';
  static const String stockCountBaseUnit = 'الأساسية';
  static const String stockCountCancelAction = 'إلغاء الجلسة';
  static String stockCountCancelBody(Object? p1) => 'تُلغى الجلسة ${p1} وتُحذف بعدّاتها بلا أثر — فلم يُرحَّل منها شيء، ويستطيع المستودع جلسة جديدة بعد الإلغاء. هل تؤكد؟';
  static const String stockCountCancelShort = 'إلغاء';
  static const String stockCountCancelTitle = 'إلغاء جلسة الجرد';
  static String stockCountCancelledDone(Object? p1) => 'أُلغيت جلسة الجرد ${p1} — بلا أثر قيدي ولا مخزني';
  static const String stockCountCategoryGroup = 'مجموعة تصنيف';
  static const String stockCountCountUnit = 'وحدة العدّ';
  static const String stockCountCountedLabel = 'المعدود';
  static String stockCountCountedLevelEq(Object? p1, Object? p2) => 'المعدود ${p1} (بالمستوى) = ${p2}';
  static const String stockCountDateHint = 'تاريخ الجلسة (YYYY-MM-DD)';
  static String stockCountDiffRow(Object? p1, Object? p2, Object? p3, Object? p4) => '• ${p1}: النظام ${p2} / المعدود ${p3} — الفرق ${p4}';
  static const String stockCountExistingQty = 'العدّة الموجودة';
  static const String stockCountExistingQtyPositive = 'عدّة الصنف الموجود فعلاً موجبة حصراً';
  static const String stockCountItemFound = 'صنف وجدناه';
  static const String stockCountMatches = 'مطابق';
  static const String stockCountNewSession = 'جلسة جرد جديدة';
  static const String stockCountNoCount = 'بلا عدّ';
  static const String stockCountNoDifference = 'بلا فرق';
  static const String stockCountNoDifferences = 'لا فروقات — ترحيل بلا قيد';
  static const String stockCountNoSessions = 'لا جلسات بعد';
  static const String stockCountNotCountedYet = 'بلا عدّ بعد';
  static const String stockCountNothingSaved = 'لا عدّة محفوظة — أدخل عدّ سطراً واحداً على الأقل';
  static const String stockCountOpenSession = 'فتح الجلسة';
  static const String stockCountPickItemFirst = 'اختر الصنف أولاً';
  static const String stockCountPickWarehouseFirst = 'اختر المستودع أولاً';
  static const String stockCountPostAction = 'ترحيل';
  static const String stockCountPostSession = 'ترحيل الجلسة';
  static const String stockCountPostTitle = 'ترحيل جلسة الجرد';
  static const String stockCountPostedBadge = 'مرحّلة';
  static String stockCountPostedDone(Object? p1) => 'رُحّلت جلسة الجرد ${p1} — الأرصدة تطابق الواقع المعدود والقيد بميزان الدفتر';
  static String stockCountQtyNotInt(Object? p1) => 'عدّة السطر «${p1}» ليست رقماً صحيحاً — صفر أو أكثر';
  static const String stockCountQuestionAlone = '؟';
  static const String stockCountQuestionMark = ' ؟';
  static const String stockCountSaveAction = 'حفظ العدّ';
  static String stockCountSaved(Object? p1) => 'حُفظت عدّات ${p1} سطراً — الفرق يُحسم لحظة الترحيل';
  static const String stockCountScopeNeedsCategory = 'نطاق «مجموعة تصنيف» يطلب التصنيف أولاً';
  static String stockCountSessionActive(Object? p1) => 'الجلسة ${p1} — جارٍ';
  static String stockCountSessionLabel(Object? p1) => 'الجلسة ${p1}';
  static const String stockCountSessionOpened = 'فُتحت جلسة الجرد — عدّ كل الأسطر ثم رحّلها';
  static String stockCountSessionSummary(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '${p1} — ${p2}/${p3} معدود — عجز ${p4} وزيادة ${p5}';
  static const String stockCountSessionsLog = 'سجل جلسات الجرد';
  /// س485 (CS-1..7): لقطة الجرد الموحدة وحفظ المكتوب والأداء والإفصاح
  /// والأخطاء المسمّاة.
  static String stockCountSnapshotQty(Object? p1) => 'لقطة الفتح: ${p1}';
  static String stockCountLiveNowQty(Object? p1) => 'الحالي الآن: ${p1}';
  static const String stockCountSettleIntroSnapshot =
      'ستُسوّى الفروقات التالية ضد لقطة أرصدة لحظة فتح الجلسة — لا الأرصدة الآنية:';
  /// س485 (CS-6): أدوات العدّ — المسح والبحث.
  static const String stockCountScanAction = 'مسح باركود';
  static String stockCountScanUnknown(Object? p1) =>
      'الرمز «${p1}» ليس بضاعة بهذه الجلسة — فالرمز إما غير مرتبط بأي صنف أو بضاعته خارج نطاق الجلسة';
  static const String stockCountSearchHint = 'بحث في أسطر الجلسة — بالاسم أو الكود';
  static const String stockCountSettleDateHint =
      'قيد التسوية يؤرَّخ بتاريخ يوم الترحيل لا بتاريخ فتح الجلسة';
  static String stockCountSaveFailed(Object? p1) => 'تعذّر حفظ العدّات — ${p1}';
  static String stockCountPostFailed(Object? p1) => 'تعذّر ترحيل الجلسة — ${p1}';
  static String stockCountCancelFailed(Object? p1) => 'تعذّر إلغاء الجلسة — ${p1}';
  static String stockCountStartFailed(Object? p1) => 'تعذّر فتح الجلسة — ${p1}';
  static const String stockCountSettleIntro = 'ستُسوّى الفروقات التالية ضد الأرصدة الآنية:';
  static String stockCountShortageOf(Object? p1) => 'عجز ${p1}';
  static const String stockCountShortageWord = 'عجز';
  static String stockCountSurplusOf(Object? p1) => 'زيادة ${p1}';
  static const String stockCountSurplusWord = 'زيادة';
  static String stockCountSystemQty(Object? p1) => 'بالنظام: ${p1}';
  static String stockCountSystemVsCounted(Object? p1, Object? p2, Object? p3, Object? p4) => 'النظام ${p1} / المعدود ${p2} — ${p3} بقيمة ${p4}';
  static String stockCountUncountedRows(Object? p1) => 'لم يُعدّ ${p1} سطراً — الترحيل يرفض (لا تسوية جزئية)';
  static const String stockCountWarehouseLabel = 'المستودع';
  static const String stockDocsAddLine = 'أضف السطر';
  static String stockDocsAvailableOf(Object? p1) => 'المتاح بالمستودع: ${p1}';
  static const String stockDocsFromWarehouse = 'من مستودع';
  static const String stockDocsInCounterAccount = 'الحساب المقابل (افتراضه 43 إيرادات أخرى)';
  static const String stockDocsInPermit = 'إذن إدخال المخزون';
  static String stockDocsInPermitOf(Object? p1) => 'إذن إدخال رقم ${p1}';
  static const String stockDocsItemDuplicated = 'الصنف مكرر — الصنف الواحد سطراً واحداً فاجمع الكميتين';
  static String stockDocsItemNumber(Object? p1) => 'صنف #${p1}';
  static const String stockDocsLastInPermits = 'آخر إذون الإدخال';
  static const String stockDocsLastOutPermits = 'آخر إذون الإخراج';
  static String stockDocsLevelMath(Object? p1, Object? p2, Object? p3) => '${p1} × ${p2} (بالمستوى) = ${p3}';
  static const String stockDocsNoPermits = 'لا إذون بعد — أول إذن يظهر هنا بعد «حفظ وترحيل»';
  static const String stockDocsOutCounterAccount = 'الحساب المقابل (افتراضه 596 خسائر التلف والأضرار)';
  static const String stockDocsOutPermit = 'إذن إخراج المخزون';
  static String stockDocsOutPermitOf(Object? p1) => 'إذن إخراج رقم ${p1}';
  static String stockDocsPermitSummary(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '${p1} — ${p2} صنف — الكمية ${p3} — القيمة ${p4} — السبب: ${p5}';
  static String stockDocsPostedIn(Object? p1, Object? p2) => 'رُحّل ${p1} ${p2} — والرصيد والقيد قيّدا فوراً';
  static String stockDocsPostedOut(Object? p1, Object? p2) => 'رُحّل ${p1} ${p2} — والرصيد نقص والقيد قيّد فوراً';
  static const String stockDocsQtyPositive = 'الكمية يجب أن تكون موجبة';
  static const String stockDocsReasonField = 'السبب (إلزامي)';
  static const String stockDocsRemoveLine = 'إزالة السطر';
  static const String stockDocsServiceRejected = 'الصنف خدمة بلا مخزون — إذنا المخزون بضاعة حصراً';
  static const String stockDocsToWarehouse = 'إلى مستودع';
  static const String stockDocsUnitCol = 'الوحدة';
  static const String storageAppSection = 'التطبيق';
  static const String storageAppendOnlyNote = 'append-only — مستثنى من الحذف في v1';
  static const String storageAttachmentsNote = 'مجلد الصور بجوار القاعدة — تضمّنه النسخة ذات «مع المرفقات»';
  static const String storageAttachmentsSection = 'المرفقات (الصور)';
  static const String storageBackOut = 'تراجع';
  static const String storageBackupsByType = 'النسخ الاحتياطية حسب النوع';
  static const String storageDatabaseNote = 'ملف القاعدة الوحيد مع جانبياته (wal/shm)';
  static const String storageDatabaseSection = 'قاعدة البيانات';
  static String storageDeleteConfirm(Object? p1) => 'الحذف نهائي لا يُرجع — احذف ${p1} نسخة نهائياً؟ الأرضية باقية مهما حدث.';
  static String storageDeletedSkipped(Object? p1, Object? p2) => 'حُذفت ${p1} وتخطّي ${p2} (أرضية)';
  static const String storageFloorNote = 'الأرضية النظامية: آخر نسخة من كل نوع لا تُحذف من داخل التطبيق مطلقاً — وما عداها حذف مدير بتأكيد مزدوج. سجل الأحداث append-only مستثنى من الحذف في v1.';
  static String storageLogsRow(Object? p1, Object? p2, Object? p3) => 'أحداث: ${p1} (${p2}) — أخطاء: ${p3}';
  static const String storageLogsSection = 'السجلات';
  static const String storageManagerOnly = 'التنظيف لمدير حصراً (حرس المجال)';
  static const String storageNoCongestion = 'لا ازدحام — الاستعمال تحت عتبة التحذير (80% من السقف) فلا اقتراح حذف.';
  static const String storageNoTemp = 'لا ملفات';
  static String storageOverThreshold(Object? p1, Object? p2) => 'الاستعمال فوق عتبة التحذير — يقترح حذف ${p1} نسخة (تحرير ${p2}) مع الإبقاء على الأرضية — عرضٌ قبل التنفيذ بلا حذف صامت.';
  static const String storagePerItemNote = 'الحذف الفردي لكل نسخة (تحقق/استعادة/تصدير/حذف) مساره كتالوج النسخ — هذا القسم نظرة كلية.';
  static String storagePreRestoreRow(Object? p1, Object? p2) => 'لقطات ما قبل الاستعادة: ${p1} (${p2})';
  static const String storageProceed = 'متابعة';
  static String storageProposeBody(Object? p1, Object? p2) => 'يُقترح حذف ${p1} نسخة (تحرير ${p2}) — الأقدم من القابلة للتدوير، والأرضية (آخر نسخة من كل نوع) باقية:';
  static String storageSchemaNote(Object? p1) => 'مخطط القاعدة ${p1} — إدارة التخزين v1';
  static const String storageShowProposal = 'عرض اقتراح الحذف';
  static const String storageSmartClean = 'التنظيف الذكي';
  static String storageSmartCleanDone(Object? p1) => 'حُذفت ${p1} نسخة بالتنظيف الذكي';
  static const String storageSmartCleanTitle = 'تنظيف ذكي — اقتراح حذف';
  static const String storageTempNote = 'أعلام المسارات العابرة (.tmp/.restoring)';
  static const String storageCleanupUnavailable = 'تعذّر الوصول إلى مخزن النسخ الآن — أغلق الشاشة وافتحها من جديد';
  static const String storagePreencSection = 'نسخ غير مشفرة (قبل التشفير)';
  static const String storagePreencNone = 'لا نسخ غير مشفرة قائمة';
  static String storagePreencRow(Object? p1, Object? p2) => '${p1} ملفاً — ${p2}';
  static const String storagePreencNote = 'لقطة القاعدة الأصلية قبل تفعيل التشفير، تحفظ للأمان — حذفها بيد المدير بتأكيد مزدوج، وبعده تبقى بياناتك بالمشفرة حصراً';
  static const String storagePreencDeleteAction = 'حذف النسخ غير المشفرة';
  static String storagePreencDeleteListIntro(Object? p1, Object? p2) => 'الملفات الآتية ${p1} (${p2}) ستُحذف نهائياً — وهي آخر أصل غير مشفر لقاعدتك قبل التشفير:';
  static String storagePreencDeleteFinal(Object? p1) => 'حذف نهائي بلا رجعة لـ${p1} ملفاً غير مشفر؟ بياناتك تبقى بالمشفرة حصراً';
  static String storagePreencDeleteDone(Object? p1) => 'حُذفت ${p1} ملفاً غير مشفر';
  static const String storageTempCleanAction = 'تنظيف المؤقتات القديمة';
  static String storageTempCleanListIntro(Object? p1, Object? p2) => 'الملفات المؤقتة الأقدم من ساعة ${p1} (${p2}) ستُحذف — والأحدث قد يكون لعملٍ جارٍ فيُترك';
  static String storageTempCleanDone(Object? p1) => 'نُظّف ${p1} ملفاً مؤقتاً';
  static const String storageTempCleanNoneOld = 'لا مؤقتات أقدم من ساعة — كل القائم لعملٍ جارٍ فيُترك';

  static String storageTempRow(Object? p1, Object? p2) => '${p1} ملفاً — ${p2}';
  static const String storageTempSection = 'الملفات المؤقتة';
  static const String storageTitle = 'إدارة التخزين';
  static String storageTypeRow(Object? p1, Object? p2, Object? p3) => '${p1} نسخة — ${p2} من ${p3}';
  static const String syncArchivingNote = 'نسخة كاملة مشفرة ترفع آلياً يومياً عند توفر الاتصال مع الاحتفاظ بآخر 30 نسخة — والحذف بعد نجاح الجديدة وتحققها فلا فجوة سحابية، وكل ما يصعد يفتحه بوابة الاستعادة القائمة ذاتها.';
  static const String syncAwaitingUse = 'بانتظار الاستهلاك';
  static String syncByOf(Object? p1) => ' من ${p1}';
  static const String syncCloudArchiving = 'الأرشفة السحابية الدورية';
  static String syncCodesStoreBroken(Object? p1) => 'كتاب الرموز فاسد بلا تشغيل: ${p1}';
  static String syncConsumedBy(Object? p1) => 'مستهلك${p1}';
  static const String syncDeviceActive = 'نشط';
  static String syncDeviceId(Object? p1) => 'المعرف: ${p1}';
  static const String syncDeviceLog = 'سجل الأجهزة';
  static const String syncDeviceRevoked = 'مُبطَل';
  static String syncDevicesStoreBroken(Object? p1) => 'سجل الأجهزة فاسد بلا تشغيل: ${p1}';
  static const String syncDueWaiting = 'الاستحقاق: بانتظار الاتصال — غيابه تأجيل موثق نص F-137 لا رفض ولا صمت';
  static const String syncExpired = 'منتهي';
  static const String syncIntro = 'رمز الانضمام وسجل الأجهزة والأرشفة السحابية الدورية — نافذة العضوية م-32/م-33 والأرشفة م-31.';
  static const String syncHonestLimitBanner = 'هذه الشاشة اليوم تدير سجل الأجهزة ورموز الانضمام محلياً — مزامنة البيانات الفعلية بين الأجهزة والرفع السحابي غير موصولين بعد؛ يُضبطان عند أول خادم حي بتصديق مكتوب.';

  static const String syncIssueCode = 'إصدار رمز';
  static const String syncIssueCodeNote = 'المدير يولده من جهاز موثوق — استهلاك واحد وصلاحية 24 ساعة بنمط XXXX-XXXX بلا ملتبس (لا 0/O ولا 1/I/L).';
  static String syncIssuedExpires(Object? p1, Object? p2) => 'أُصدر ${p1} — ينتهي ${p2}';
  static const String syncJoinAction = 'تسجيل الجهاز';
  static const String syncJoinCodeField = 'الرمز';
  static const String syncJoinDeviceField = 'معرف الجهاز المنضم';
  static String syncJoinDone(Object? p1) => 'انضم الجهاز «${p1}»';
  static String syncJoinDoneWithPrefix(Object? p1, Object? p2) => 'انضم الجهاز «${p1}» ببادئة الترقيم ${p2}';
  static const String syncJoinCodeSection = 'رمز الانضمام';
  static String syncJoinedAt(Object? p1) => 'انضم ${p1}';
  static String syncLastAttemptOf(Object? p1) => 'آخر محاولة: ${p1}';
  static String syncLastErrorOf(Object? p1) => 'آخر خطأ: ${p1}';
  static const String syncLastSuccessNone = 'آخر نجاح: لا أرشفة بعد';
  static String syncLastSuccessOf(Object? p1) => 'آخر نجاح: ${p1}';
  static String syncNewCode(Object? p1) => 'رمز انضمام جديد: ${p1} — صالح 24 ساعة واستهلاك واحد';
  static const String syncNoCodeIssuance = 'بلا إصدار رموز';
  // س492 (SW-1/SW-3): قناع الرمز لغير المدير وإفصاح فشل الإجراء.
  static const String syncCodeMasked = '•••• (سرّ — يُعرض للمدير حصراً)';
  static const String syncNewCodeTitle = 'رمز الانضمام الجديد';
  static const String syncJoinCodeSecretNote = 'رمز لمرة واحدة لجهاز واحد خلال 24 ساعة — انسخه الآن فلا يُعرض مرة أخرى';
  static String syncActionFailedOf(Object? p1) => 'تعذّر إتمام الإجراء: $p1';
  static const String syncNoCodesYet = 'لا رموز مصدرة بعد.';
  static const String syncNoDevicesYet = 'لا أجهزة مسجلة بعد.';
  static const String syncNoProvider = 'المزوّد: لا مزوّد مضبوطاً بعد — المهايئ جاهز والضبط عند أول خادم حي بتصديق مكتوب';
  static String syncNumberingPrefix(Object? p1) => 'بادئة الترقيم: ${p1}';
  static String syncPrefixOf(Object? p1) => 'بادئة ${p1}';
  static const String syncReTrust = 'إعادة ثقة';
  static const String syncRevokeAction = 'إبطال';
  static const String syncRevokeNote = 'الإبطال فوري قلبَ حالة لا حذف — تاريخ كل جهاز يبقى إلى الأبد، وإعادة الثقة قرار مدير صريح، وخيار «مسح عند أول اتصال» على المُبطَل حصراً.';
  static const String syncRevokeReason = 'السبب (اختياري)';
  static String syncRevokeTitle(Object? p1) => 'إبطال الجهاز «${p1}»';
  static String syncRevokedAt(Object? p1, Object? p2) => 'أُبطل ${p1}${p2}';
  static const String syncRoleManager = 'مدير — كل الوحدات';
  static String syncRoleOf(Object? p1) => 'الدور: ${p1}';
  static const String syncThisDevice = 'هذا الجهاز';
  static const String syncTitle = 'العمل الجماعي والمزامنة';
  static const String syncUploadNeedsProvider = 'الرفع الفعلي يتطلب مزوّد مزامنة مضبوطاً — بلا زر يزعم رفعاً لا يحدث (حد د6 الصادق).';
  static const String syncWipeOnConnect = 'مسح عند أول اتصال';
  static const String syncWipeOnConnectOn = 'مسح عند أول اتصال مفعّل';
  static const String themeDark = 'ليلي';
  static const String themeLight = 'نهاري';
  static const String themeSystem = 'نظام (يتبع الجهاز)';
  static String transfersAvailableOf(Object? p1) => 'المتاح بالمصدر: ${p1}';
  static String transfersPostedDone(Object? p1) => 'رُحّل التحويل ${p1} — ورصيد الطرفين تحدث فوراً';
  static const String transfersQtyPositive = 'الكمية يجب أن تكون موجبة بالوحدة الأساسية';
  static const String transfersRecentList = 'آخر التحويلات';
  static String transfersRowSummary(Object? p1, Object? p2, Object? p3) => '${p1} — ${p2} صنف — القيمة ${p3}';
  static const String transfersSameWarehouse = 'التحويل من المستودع إلى نفسه مرفوض — مستودعان مختلفان';
  static const String transfersServiceRejected = 'الصنف خدمة بلا مخزون — التحويل بضاعة حصراً';
  static const String transfersTitle = 'تحويل بين مستودعين';
  static const String unitGroupsAddGroup = 'إضافة مجموعة';
  static const String unitGroupsAddLevel = 'إضافة مستوى';
  static const String unitGroupsBoxLevel = 'علبة';
  static const String unitGroupsCardTitle = 'بطاقة مجموعة تعبئة';
  static const String unitGroupsCartonLevel = 'كرتونة';
  static const String unitGroupsEmptyHint = 'لا مجموعات بعد — أضف مجموعة تعبئة';
  static const String unitGroupsFactorCol = 'العامل';
  static String unitGroupsFactorDuplicated(Object? p1) => 'العامل ${p1} مكرر — وحدتان بحجم واحد داخل المجموعة مرفوض';
  static String unitGroupsFactorInvalid(Object? p1, Object? p2) => 'عامل المستوى ${p1} عدد صحيح ≥2 — «${p2}» غير مقبول';
  static const String unitGroupsFactorsFrozenSuffix = ' · العوامل مجمدة بعد الحركات';
  static const String unitGroupsFrozenNote = 'العوامل مجمدة بعد وجود حركات على أصناف المجموعة — والمسار الوحيد إضافة وحدة جديدة';
  static String unitGroupsLevelNameField(Object? p1) => 'اسم المستوى ${p1}';
  static String unitGroupsLevelNameRequired(Object? p1) => 'اسم المستوى ${p1} إلزامي';
  static const String unitGroupsLevelsNote = 'المستويات أعلى الوحدة الأساسية';
  static String unitGroupsNameDuplicated(Object? p1) => 'الاسم «${p1}» مكرر داخل المجموعة';
  static const String unitGroupsNameField = 'اسم المجموعة *';
  static String unitGroupsNameMatchesExisting(Object? p1) => 'الاسم مطابق حرفياً لمجموعة قائمة: ${p1} — اختر اسماً آخر';
  static const String unitGroupsNameRequired = 'اسم المجموعة إلزامي';
  static const String unitGroupsNeedsLevel = 'المجموعة بلا مستويات — أضف مستوى تعبئة واحداً على الأقل';
  static const String unitGroupsNewTitle = 'مجموعة تعبئة جديدة';
  static const String unitGroupsNoLevels = 'بلا مستويات';
  static const String unitGroupsRemoveRow = 'إزالة الصف';
  static const String unitGroupsTemplatesNote = 'القوالب مقترحة غير حصرية: عدّل أو أضف ما تشاء — والعامل عدد صحيح ≥2 نحو الوحدة الأساسية (قطعة = 1 بذاتها)';
  static const String unitGroupsTitle = 'مجموعات التعبئة';
  static const String usersConfirmMismatch = 'التأكيد لا يطابق الكلمة';
  static const String usersConfirmPassword = 'تأكيد كلمة المرور';
  static const String usersCreateAction = 'إنشاء المستخدم';
  static String usersCreateRejected(Object? p1, Object? p2) => 'رفض الإنشاء: ${p1}${p2}';
  static String usersCreatedDone(Object? p1) => 'أُنشئ المستخدم: ${p1}';
  static const String usersDisableAction = 'تعطيل المستخدم';
  static String usersDisableRejected(Object? p1, Object? p2) => 'رفض التعطيل: ${p1}${p2}';
  static String usersDisabledDone(Object? p1) => 'عُطّل المستخدم: ${p1}';
  static const String usersDisplayName = 'الاسم الظاهر';
  static const String usersEnableAction = 'تفعيل المستخدم';
  static String usersEnabledDone(Object? p1) => 'فُعّل المستخدم: ${p1}';
  static const String usersFieldsRequired = 'الاسم واسم الدخول والكلمة إلزامية — لا فراغات';
  static const String usersInitialPassword = 'كلمة المرور الأولية';
  static String usersIntroNote(Object? p1) => 'المستخدم الجديد يُولد بلا أي صلاحية بدور «${p1}» ويُلزَم بتغيير كلمة مروره عند أول جلسة — وتعيين الأدوار بقسم «الأدوار» في هذه الشاشة (س397: الشاشة واحدة بعد الدمج). الجلسة الحالية لا تُعطَّل بيدها، وآخر مستخدم نشط لا يُعطَّل، ومستخدم كامل الوحدات لا يُمس بيدٍ غير كاملة الوحدات.';
  static const String usersLoginName = 'اسم الدخول';
  static const String usersResetPasswordTitle = 'إعادة تعيين كلمة المرور';
  static const String usersResetPasswordAction = 'إعادة التعيين';
  static const String usersResetPasswordField = 'كلمة المرور الجديدة';
  static const String usersResetPasswordConfirmField = 'تأكيد كلمة المرور';
  static const String usersResetPasswordNote = 'يُلزَم المستخدم بتغييرها عند أول دخول';
  static const String usersResetPasswordMismatch = 'التأكيد لا يطابق الكلمة الجديدة';
  static String usersResetPasswordDone(Object? p1) => 'أُعيدت كلمة المرور لـ${p1} — ستُغيَّر عند أول دخول';
  static const String usersMustChangeSuffix = ' — يُلزَم بتغيير كلمته';
  static String usersNewRoleNote(Object? p1) => 'يُولد بلا أي صلاحية بدور «${p1}» ويُلزَم بتغيير كلمة مروره عند أول جلسة — وتعيين دوره لاحقاً بقسم «الأدوار» في هذه الشاشة (س397: بعد الدمج).';
  static const String usersNewTitle = 'مستخدم جديد';
  static String usersRowLine(Object? p1, Object? p2, Object? p3, Object? p4) => 'دخوله: ${p1} · دور: ${p2}${p3}${p4}';
  static String vouchersAdjustmentLine(Object? p1, Object? p2, Object? p3, Object? p4, Object? p5) => '${p1} · ${p2} · ${p3} · السبب: ${p4} · ${p5}';
  static const String vouchersAdjustmentTitle = 'تسوية صندوق';
  static const String vouchersAdjustmentsEmptyHint = 'لا تسويات بعد — أضف أول تسوية بزر «تسوية جديدة»';
  static const String vouchersAdjustmentsCount = 'عدد التسويات';
  static const String vouchersAdjustmentsLog = 'سجل التسويات';
  static String vouchersAgentRoleNote(Object? p1) => 'بدور «${p1}»: يُحفظ التحصيل معلّقاً في «تحصيلات في الطريق» — يُقيد لحظة الحفظ على حساب الطريق وتصفو ذمة العميل، ولا يدخل الصندوق النقدي ولا يُمنح رقمه إلا باعتماده وتسليمه من صاحب الصلاحية.';
  static String vouchersAgoDays(Object? p1) => 'منذ ${p1} يوماً';
  static String vouchersAgoDaysPlural(Object? p1) => 'منذ ${p1} أيام';
  static const String vouchersAgoOneDay = 'منذ يوم';
  static const String vouchersAgoTwoDays = 'منذ يومين';
  static const String vouchersAgoUnderDay = 'منذ أقل من يوم';
  static const String vouchersAllStatuses = 'كل الحالات';
  static const String vouchersAmountLabel = 'المبلغ';
  static String vouchersAppliedAndSurplus(Object? p1, Object? p2) => 'المطبَّق ${p1} — الفائض (رصيد مقدَّم) ${p2}';
  static const String vouchersAppliedLabel = 'المطبَّق';
  static const String vouchersApproveAndHand = 'اعتماد وتسليم';
  static String vouchersApproveBody(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} بمبلغ ${p2} ${p3}.\nالاعتماد يدخل المبلغ صندوق «${p4}» ويُمنح السند رقمه النهائي — ولا رجوع بعده إلا بمستند معاكس.';
  static const String vouchersApproveTitle = 'اعتماد التحصيل وتسليمه للصندوق؟';
  static const String vouchersApproveToCashbox = 'اعتماد وتسليم للصندوق';
  static const String vouchersApprovedDone = 'اعتمد التحصيل وسُلّم للصندوق';
  static String vouchersApprovedNumber(Object? p1) => 'اعتمد وسُلّم برقم ${p1}';
  static const String vouchersAutoMatchHint = 'اقتراح المطابقة آلياً بالأقدمية';
  static String vouchersBalanceNow(Object? p1, Object? p2) => 'الرصيد الآن: ${p1} ${p2}';
  static const String vouchersCashboxCurrencyNote = 'الصندوق — وعمله سند العملة';
  static const String vouchersCashboxLabel = 'الصندوق';
  // س318 (د8 — D-321): قسم القصر «تحصيلاتي» بورقة قمع السندات.
  static const String vouchersCollectorLabel = 'القائم بالتحصيل';
  static const String vouchersCount = 'عدد السندات';
  static String vouchersCurrentAccountBalance(Object? p1) => 'رصيد حسابه الجاري: ${p1}';
  static String vouchersCustodyCeiling(Object? p1, Object? p2) => 'سقف العهدة ${p1} — المتباح لتحصيل جديد ${p2}';
  static String vouchersCustodyOverCeiling(Object? p1, Object? p2) => 'عهدتك الحالية ${p1} فوق السقف ${p2} — سلّم تحصيلاتك أولاً';
  static String vouchersCustodySlices(Object? p1) => 'شرائح العهدة: ${p1}';
  static const String vouchersDescriptionLabel = 'البيان';
  static const String vouchersDifferenceDirection = 'اتجاه الفرق (عجزاً أو زيادةً — على 57)';
  static const String vouchersDifferenceLabel = 'قيمة الفرق';
  static const String vouchersDifferenceReason = 'سبب الفرق (إلزامي — يوثق بالمستند)';
  static const String vouchersDirectAccount = 'الحساب المباشر (311 ضخ — 321 مسحوبات — 54x مصروف)';
  static const String vouchersEmptyHint = 'لا سندات بعد — أضف أول سند بزر «سند جديد»';
  // س400 (ب-1): فراغات النطاقات الثلاثة بألسنة أبوابها.
  static const String vouchersReceiptsEmptyHint = 'لا سندات قبض بعد — أضف أول سند قبض بزر «سند قبض جديد»';
  static const String vouchersPaymentsEmptyHint = 'لا سندات دفع بعد — أضف أول سند دفع بزر «سند دفع جديد»';
  static const String vouchersExpensesEmptyHint = 'لا سندات صرف بعد — أضف أول سند صرف بزر «سند صرف جديد»';
  static String vouchersEqualsInBase(Object? p1, Object? p2) => 'تعادل ${p1} ${p2} بالأساسية';
  static const String vouchersFromCashbox = 'من صندوق';
  static const String vouchersFromCashboxSender = 'من صندوق (المرسل)';
  static String vouchersGroupHeader(Object? p1, Object? p2, Object? p3) => '${p1} — ${p2} تحصيلات بمجموع ${p3}';
  static const String vouchersInTransitTitle = 'تحصيلات في الطريق — عهدة المندوبين';
  static const String vouchersLeavePending = 'تركه معلّقاً';
  static const String vouchersLog = 'سجل السندات';
  // س400 (ب-1): سجلات النطاقات الثلاثة بألسنة أبوابها.
  static const String vouchersReceiptsLog = 'سجل المقبوضات';
  static const String vouchersPaymentsLog = 'سجل المدفوعات';
  static const String vouchersExpensesLog = 'سجل المصاريف';
  static const String vouchersMyCollections = 'تحصيلاتي';
  static const String vouchersNewAdjustment = 'تسوية جديدة';
  // س400 (ب-1): أزرار الأبواب الثلاثة (خريطة الأزرار المعتمدة س393).
  static const String vouchersNewReceiptVoucher = 'سند قبض جديد';
  static const String vouchersNewPaymentVoucher = 'سند دفع جديد';
  static const String vouchersNewExpenseVoucher = 'سند صرف جديد';
  static const String vouchersNewTransfer = 'تحويل جديد';
  static const String vouchersNoBalance = 'بلا ذمة بعد';
  static const String vouchersNoOpenInvoices = 'لا فواتير مفتوحة لهذا الطرف بعملة الصندوق — المبلغ كله «رصيد مقدَّم»';
  static const String vouchersNoPending = 'لا تحصيلات معلقة الآن';
  static const String vouchersNoteOptional = 'الوصف (اختياري)';
  static String vouchersOldestSuffix(Object? p1) => ' — أقدمها ${p1}';
  static String vouchersOverCeilingSuffix(Object? p1) => ' — متجاوز السقف بـ${p1}';
  static String vouchersPartyBalanceLine(Object? p1, Object? p2, Object? p3) => '${p1} — متبقٍ ${p2} (${p3})';
  static const String vouchersPartyCustomer = 'العميل (القبض على ذمم العملاء)';
  static const String vouchersPartyKind = 'الجهة (طرفية أو بغير طرف)';
  static const String vouchersPartyKindDirect = 'بغير طرف — حساب مباشر';
  static const String vouchersPartyKindParty = 'طرفي';
  static const String vouchersPartyLabel = 'الجهة';
  static const String vouchersPartySupplier = 'المورد (الدفع من ذمم الموردين)';
  static const String vouchersPendingInTransit = 'المعلقة — في الطريق';
  static const String vouchersPosted = 'المرحّلة';
  static const String vouchersPrintOrPdf = 'طباعة / PDF';
  static const String vouchersRateSnapshotHint =
      'لقطة سعر الصرف (مثال: 15000 تعني 1 دولار = 15000 ل.س)';
  static const String vouchersReasonLabel = 'السبب';
  static const String vouchersRejectAndReverse = 'رفض وعكس القيد';
  static String vouchersRejectBody(Object? p1, Object? p2, Object? p3) => '${p1} بمبلغ ${p2} ${p3}.\nالرفض يُقيد عكس قيد الطريق حرفاً فتعود ذمة العميل كما كانت قبل التعليق — ولا رجوع على المرفض إلا بتحصيل جديد.';
  static const String vouchersRejectTitle = 'رفض التحصيل المعلق؟';
  static const String vouchersRejectedDone = 'رُفض التحصيل وعُكس قيد الطريق';
  static const String vouchersSaveAndPost = 'حفظ وترحيل';
  static const String vouchersMultiEntry = 'إدخال متعدد';
  static const String vouchersChainTitle = 'سلسلة السندات';
  static const String chainAddLine = 'إضافة سطر';
  static const String chainRemoveLine = 'حذف السطر';
  static String chainLineLabel(Object? p1) => 'السطر ${p1}';
  static const String chainSaveLabel = 'مراجعة السلسلة وترحيلها';
  static const String chainLiveTotalLabel = 'المجموع الحي';
  static String chainLiveTotalOf(Object? p1) => 'المجموع الحي: ${p1}';
  static const String chainNoLiveLines = 'لا أسطر مدخلة بعد — أضف سطراً واحداً على الأقل';
  static String chainLinePickParty(Object? p1) => 'السطر ${p1}: اختر الطرف';
  static String chainLinePickAccount(Object? p1) => 'السطر ${p1}: اختر الحساب';
  static String chainLineAmount(Object? p1) => 'السطر ${p1}: المبلغ يجب أن يكون أكبر من صفر';
  static const String chainReviewTitle = 'مراجعة السلسلة';
  static String chainReviewCount(Object? p1) => 'العدد: ${p1}';
  static String chainReviewTotal(Object? p1) => 'المجموع: ${p1}';
  static String chainReviewBox(Object? p1) => 'الصندوق: ${p1}';
  static String chainReviewBalance(Object? p1) => 'رصيد الصندوق الآن: ${p1}';
  static const String chainReviewPost = 'ترحيل السلسلة';
  static String chainSuccess(Object? p1, Object? p2, Object? p3) => 'تم ترحيل السلسلة (${p1} سنداً): الأرقام من ${p2} إلى ${p3}';
  static const String chainDraftTitle = 'جلسة محفوظة';
  static const String chainDraftPrompt = 'استكمال الجلسة المحفوظة أو حذفها';
  static const String chainDraftResume = 'استكمال الجلسة المحفوظة';
  static const String chainDraftDiscard = 'حذفها والبدء من جديد';
  static const String chainGateHeld = 'الإدخال المتعدد مسار ترحيل مباشر — ودورك يحفظ القبض معلقاً للاعتماد فبابه سنداً سنداً';
  static const String chainErrEmpty = 'السلسلة بلا أسطر';
  static String chainErrShared(Object? p1) => 'السطر ${p1} يخالف مشترك السلسلة (النوع أو التاريخ أو الصندوق أو العملة أو اللقطة)';
  static String chainErrInsufficient(Object? p1, Object? p2) => 'رصيد الصندوق ${p1} لا يكفي مجموع السلسلة ${p2} — لا ترحيل بما لا يكفيه';
  // س404 (ب-3): سلسلة التحويلات وكشف السلسلة — المفاتيح الجديدة.
  static const String transfersMultiEntry = 'إدخال متعدد';
  static const String transfersChainTitle = 'سلسلة التحويلات';
  static String transfersChainLinePickBox(Object? p1) => 'السطر ${p1}: اختر صندوق الاستقبال';
  static String transfersChainErrShared(Object? p1) => 'السطر ${p1} يخالف مشترك السلسلة (التاريخ أو صندوق المصدر أو العملة أو اللقطة)';
  static String transfersChainErrInsufficient(Object? p1, Object? p2) => 'رصيد صندوق المصدر ${p1} لا يكفي مجموع السلسلة ${p2} — لا ترحيل بما لا يكفيه';
  static String transfersChainSuccess(Object? p1, Object? p2, Object? p3) => 'تم ترحيل السلسلة (${p1} تحويلاً): الأرقام من ${p2} إلى ${p3}';
  static const String chainStatementAction = 'كشف السلسلة للطباعة';
  static const String chainLogTitle = 'كشف سلسلة السندات';
  static const String chainLogCount = 'عدد سندات السلسلة';
  static const String chainLogTotal = 'مجموع السلسلة';
  static const String transfersChainLogTitle = 'كشف سلسلة التحويلات';
  static const String transfersChainLogCount = 'عدد تحويلات السلسلة';
  // س405 (ب-4 — قوالب السندات): الثلاثية بكل نوع «من قالب» وإدارة
  // القوالب وخيار حفظ المبلغ الصريح — المفاتيح الجديدة.
  static const String vouchersFromTemplate = 'من قالب';
  static const String transfersFromTemplate = 'من قالب';
  static const String templatesManageTitle = 'إدارة القوالب';
  static const String templatesNewTemplate = 'قالب جديد';
  static const String templatesEmptyHint = 'لا قوالب بعد — أنشئ أول قالب بزر «قالب جديد»';
  static const String templatesPickTitle = 'اختيار قالب';
  static const String templatesPickEmpty = 'لا قوالب بهذا الباب بعد — أنشئه من «إدارة القوالب»';
  static const String templateNameLabel = 'اسم القالب';
  static const String templateDoorLabel = 'باب القالب';
  static const String templateDoorReceipts = 'المقبوضات';
  static const String templateDoorPayments = 'المدفوعات';
  static const String templateDoorExpenses = 'المصاريف';
  static const String templateDoorTransfers = 'التحويلات';
  static const String templateBoxLabel = 'الصندوق';
  static const String templateSourceBoxLabel = 'الصندوق المصدر';
  static const String templateDestBoxLabel = 'صندوق الاستقبال';
  static const String templatePartyLabel = 'الجهة';
  static const String templateAccountLabel = 'الحساب المباشر';
  static const String templateNoteLabel = 'الملاحظة (اختياري)';
  static const String templateSaveAmount = 'حفظ المبلغ في القالب';
  static const String templateAmountLabel = 'المبلغ';
  static const String templateSaveBtn = 'حفظ القالب';
  static const String templateEditTitle = 'تعديل القالب';
  static String templateDeleteConfirm(Object? p1) => 'حذف القالب «${p1}»؟';
  static const String templateDeleteBody = 'الحذف يزيل القالب من ورقة استخدامه — والسندات التي أنشأها القالب لا تمس.';
  static const String templateDeleteAction = 'حذف';
  static const String templateDeletedMsg = 'حُذف القالب';
  static const String templatesSavedMsg = 'حُفظ القالب';
  static const String tplErrNameEmpty = 'اسم القالب إلزامي';
  static const String tplErrBoxMissing = 'اختر الصندوق';
  static const String tplErrPartyMissing = 'اختر الجهة';
  static const String tplErrAccountMissing = 'اختر الحساب المباشر';
  static const String tplErrDestBoxMissing = 'اختر صندوق الاستقبال';
  static const String tplErrSameBox = 'صندوق الاستقبال هو المصدر نفسه — اختر صندوقاً آخر';
  static const String tplErrAmountInvalid = 'المبلغ المحفوظ يجب أن يكون أكبر من صفر';
  static const String tplErrNotFound = 'القالب غير موجود — ربما حُذف من جهاز آخر';
  static const String vouchersSaveForApproval = 'حفظ وإرسال للاعتماد';
  static const String vouchersShareAdjustment = 'مشاركة التسوية';
  static const String vouchersShareTransfer = 'مشاركة التحويل';
  static const String vouchersShareVoucher = 'مشاركة السند';
  static const String vouchersStatusLabel = 'الحالة';
  static const String vouchersToCashbox = 'إلى صندوق';
  // س440 (التحويل بين عملتين — بأمر المالك «الموافقة الأربعة»/بند الدولرة الأول):
  // رِجل الاستقبال بلسانها الكامل.
  static String vouchersTransferSentAmountLabel(Object? code) =>
      'المبلغ المُحوَّل (${code})';
  static String vouchersTransferReceivedAmountLabel(Object? code) =>
      'المبلغ المستلَم (${code})';
  static String vouchersTransferToRateHint(Object? code) =>
      'لقطة صرف الاستقبال لعملة ${code} (مثال: 15000 تعني 1 ${code} بالأساس)';
  static String vouchersTransferFxDiffGain(Object? amount) =>
      'فرق الصرف: ربح ${amount} يُقيد آلياً على أرباح فروق العملة (44)';
  static String vouchersTransferFxDiffLoss(Object? amount) =>
      'فرق الصرف: خسارة ${amount} تُقيد آلياً على خسائر فروق العملة (55)';
  static const String vouchersToCashboxReceiver = 'إلى صندوق (المستلم)';
  static String vouchersTransferLine(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} · من ${p2} · إلى ${p3} · ${p4}';
  static const String vouchersTransferTitle = 'تحويل بين صناديق';
  static const String vouchersTransfersEmptyHint = 'لا تحويلات بعد — أضف أول تحويل بزر «تحويل جديد»';
  static const String vouchersTransfersCount = 'عدد التحويلات';
  static const String vouchersTransfersLog = 'سجل التحويلات';
  static const String vouchersTypeLabel = 'النوع';
  static const String vouchersTypeOfVoucher = 'نوع السند';
  static String vouchersUnderCeilingSuffix(Object? p1) => ' — المتباح تحت السقف ${p1}';
  static const String vouchersUnknownParty = 'غير معروف';
  static String vouchersWeAreOwed(Object? p1) => 'لنا ${p1}';
  static String vouchersWeOwe(Object? p1) => 'نحن ندن له بـ${p1}';
  static const String warehousesActiveNote = 'نشط — يظهر في اختيارات الإدخال';
  static const String warehousesConsolidate = 'تجميع';
  static const String warehousesCreateAction = 'إنشاء';
  static String warehousesCreatedDone(Object? p1) => 'أُنشئ المستودع «${p1}»';
  static const String warehousesDisableAction = 'تعطيل';
  static String warehousesDisableBody(Object? p1) => 'المستودع «${p1}» سيُعطل ويختفي من اختيارات الإدخال — والتعطيل آمن بلا رصيد حصراً وبلا حذف أبداً';
  static const String warehousesDisableTitle = 'تعطيل المستودع؟';
  static String warehousesDisabledDone(Object? p1) => 'عُطّل المستودع «${p1}»';
  static const String warehousesDisabledNote = 'معطل — لا يظهر في اختيارات الإدخال';
  static String warehousesEnabledDone(Object? p1) => 'فُعّل المستودع «${p1}»';
  static String warehousesDisableOpenCounts(Object? p1, Object? p2) =>
      'على «${p1}» ${p2} جلسة جرد جارية — حُسمت أولاً (ترحيلاً أو إلغاءً) '
      'فالتعطيل يرفضه المحرك حتى لا تُحبس';
  static const String warehousesIdPositive = 'معرف المستودع موجب';
  static const String warehousesNameField = 'اسم المستودع';
  static const String warehousesNewNameField = 'الاسم الجديد';
  static const String warehousesNewTitle = 'مستودع جديد';
  static const String warehousesNoTransfers = 'لا تحويلات بعد — ابدأ بتحويل بين مستودعين';
  static String warehousesQtyValueLine(Object? p1, Object? p2) => 'الكمية ${p1} — القيمة ${p2}';
  static const String warehousesRenameAction = 'إعادة تسمية';
  static String warehousesRenameTitle(Object? p1) => 'إعادة تسمية «${p1}»';
  static String warehousesRenamedDone(Object? p1) => 'عُدّل اسم المستودع إلى «${p1}»';
  static const String warehousesStockCount = 'جرد المخزون';
  static const String warehousesStockInPermit = 'إذن إدخال مخزون';
  static const String warehousesStockOutPermit = 'إذن إخراج مخزون';
  static const String warehousesTitle = 'المستودعات';
  static const String warehousesTransferDetails = 'تفاصيل التحويل';
  static String warehousesTransferOf(Object? p1) => 'التحويل ${p1}';
  static String warehousesTransferSummary(Object? p1, Object? p2, Object? p3, Object? p4) => '${p1} — ${p2} صنف — الكمية ${p3} — القيمة ${p4}';
  static const String warehousesTransfersLog = 'سجل التحويلات';

  // ===== س272 — موجة توحيد البحث والاختيار (D-283..D-288) =====
  static const String searchOrderSettingTitle = 'ترتيب نتائج البحث';
  static const String searchOrderClosest = 'الأقرب مطابقة';
  static const String searchOrderName = 'الاسم (أبجدياً)';
  static const String searchOrderNumber = 'الرقم';
  static const String adoptLastPriceTitle = 'تبنّي آخر سعر للطرف';
  static const String paymentMethodLabel = 'طريقة الدفع';
  static const String viewAllResults = 'عرض الكل';
  static const String vaultKeyLost = 'مفتاح تشفير القاعدة مفقود من خزنة الجهاز — لا يُولَّد مفتاح جديد فوق قاعدة مشفرة قائمة.\nبياناتك بملفاتها سليمة: استعد آخر نسخة احتياطية (تُفك برمز الاسترداد المطبوع) أو راجع الدعم الفني.';
  static String createItemAsNew(Object? p1) => 'إنشاء «${p1}» صنفاً جديداً';
  static String createPartyAsNew(Object? p1) => 'إنشاء «${p1}» طرفاً جديداً';
  static const String itemPickerTitle = 'اختيار أصناف';
  static const String partyPickerTitle = 'اختيار الطرف';
  static const String partyFilterSectionTitle = 'الطرف';
  static const String priceHistoryCaption = 'أسعاره مع الطرف (الأحدث أولاً)';
  static const String requiredFieldsNote = '* حقول إلزامية';
  static String saveFailedWith(Object? p1) => 'تعذّر الحفظ: ${p1}';
  static String moreErrorsCount(Object? p1) => ' (+${p1} أخرى)';
  static const String multiItemPick = 'اختيار أصناف متعددة';

  // ===== س273 — إصلاحات الواجهة (D-289..D-292) =====
  static const String dateFormatHint = 'YYYY-MM-DD';
  static const String orderDateLabel = 'تاريخ الأمر';
  static const String itemsPurchasePriceLabel = 'سعر الشراء (ل.س)';
  static const String itemsSalePriceLabel = 'سعر البيع (ل.س)';
  static const String itemsPriceCurrencyNote = 'الأسعار بالليرة السورية الافتراضية — التغيير يُفتح مع دفعة العملات';
  static const String addSelectedOne = 'إضافة المحدد — صنف واحد';
  static const String addSelectedTwo = 'إضافة المحدد — صنفان';
  static String addSelectedFew(Object? p1) => 'إضافة المحدد — ${p1} أصناف';
  static String addSelectedMany(Object? p1) => 'إضافة المحدد — ${p1} صنفًا';

  // ===== س274 — تنفيذ المتفق عليه من جلسة النقاش الخماسية (D-293..D-295) =====
  static const String displayDensityTitle = 'كثافة العرض';
  static const String densityCompact = 'متراص';
  static const String densityBalanced = 'متوازن';
  static const String densityComfortable = 'مريح';

  // ===== س276 — أربعة أرقام للربح وزرا نمط الخصم بسطره (D-300/D-301) =====
  static const String lineProfitCaption = 'ربح السطر التقديري';
  static const String invoiceProfitCaption = 'ربح الفاتورة التقديري';
  static const String profitBasisAverageLabel = 'التكلفة الوسطي';
  static const String profitBasisLastPurchaseLabel = 'آخر شراء';
  static const String profitBasisHighestPurchaseLabel = 'أعلى شراء';
  static const String profitBasisLowestPurchaseLabel = 'أدنى شراء';
  static String profitByBasisRow(Object? basis, Object? amount, Object? pct) =>
      'حسب ${basis}: ${amount} ل.س - ${pct}٪';
  static String profitByBasisAmountOnly(Object? basis, Object? amount) =>
      'حسب ${basis}: ${amount} ل.س';

  // ===== س299 — الموجة 5: شل سطح المكتب المزدوج (D-255 — docs/20 §5) =====
  static const String desktopShellPickInvoice =
      'اختر فاتورة من القائمة لتُعرض تفاصيلها في لوحة الشل';
  static const String desktopShellPickOrder =
      'اختر أمراً من القائمة ليُعرض تفاصيله في لوحة الشل';
  static const String desktopShellPickQuotation =
      'اختر عرضاً من القائمة ليُعرض تفاصيله في لوحة الشل';
  static const String desktopShellPickVoucher =
      'اختر سنداً من القائمة ليُعرض تفاصيله في لوحة الشل';
  // س338: لسان فراغ كل عائلة بتبويبها النشط — كان لسان السندات وحده
  // يُعرض للثلاثة قبل أول اختيار.
  static const String desktopShellPickTransfer =
      'اختر تحويلاً من القائمة ليُعرض تفاصيله في لوحة الشل';
  static const String desktopShellPickAdjustment =
      'اختر تسوية من القائمة ليُعرض تفاصيلها في لوحة الشل';

  // ===== س329 — مسار التجربة الموحد الدفعة 3: شل الأطراف والأصناف =====
  static const String desktopShellPickParty =
      'اختر طرفاً من القائمة تُعرض بطاقته في لوحة الشل';
  static const String desktopShellPickItem =
      'اختر صنفاً من القائمة تُعرض بطاقته في لوحة الشل';

  // ===== س330 — مسار التجربة الموحد الدفعة 4: الجداول الصغيرة والخياران أعلى البطاقة =====
  static const String desktopShellPickAccount =
      'اختر حساباً ورقياً من الدليل ليُعرض كشفه في لوحة الشل';
  static const String desktopShellPickUnitGroup =
      'اختر مجموعة تعبئة من القائمة تُعرض بطاقتها في لوحة الشل';
  static const String partyCardViewTab = 'بطاقة الحساب';
  static const String partyStatementViewTab = 'كشف الحساب';
  static const String itemViewCardTab = 'بطاقة الصنف';
  static const String itemViewMovesTab = 'حركة الصنف';
  static String assemblyDetailsOf(Object? p1) => 'تفاصيل التجميع ${p1}';

  // ===== س358 — ن-75: عكس التحويل/التجميع والإغلاق الجزئي للأمر =====
  static String assemblyReversalDetailsOf(Object? p1) =>
      'عكس التجميع ${p1} — فكّ الجاهز وعودة المكونات';
  static String assemblyReversalRowMark(Object? p1) => 'عكس: ${p1}';
  static const String assemblyReverseAction = 'عكس التجميع';
  static String assemblyReverseBody(Object? p1) =>
      'سيُفكّ تجميع ${p1}: الجاهز يخرج من المخزون ومكوناته تعود إليه — مستند جديد بتاريخ اليوم والأصل لا يُمس.';
  static String assemblyReverseDone(Object? p1) =>
      'أُنشئ عكس التجميع برقم ${p1} — الجاهز فُكّ ومكوناته عادت';
  static const String assemblyReverseTitle = 'عكس التجميع';
  static const String ordersPartialCloseAction = 'إغلاق جزئي';
  static String ordersPartialCloseBody(Object? p1) =>
      'سيُغلق ${p1} والمتبقي معفىً صراحةً: ما نُفّذ يبقى بفواتيره وما لم يُنفّذ لا يبقى معلقاً أبداً — هذا عفاءٌ نهائي بالمتبقي.';
  static const String ordersPartialCloseDone =
      'أُغلق الأمر جزئياً — المتبقي معفى';
  static const String ordersPartialCloseNothingFulfilled =
      'لا إغلاق جزئي لأمر لم يُنفّذ منه شيء — طريقه الإلغاء';
  static const String ordersPartialCloseTitle = 'إغلاق جزئي';
  static const String transfersReverseAction = 'عكس التحويل';
  static String transfersReverseBody(Object? p1) =>
      'سيُنشأ تحويل جديد بالاتجاه المعاكس (من المستلِم إلى المُرسِل) بأسطر التحويل ${p1} نفسها ويُرحّل بتاريخ اليوم — العكس مستند جديد والأصل لا يُمس.';
  static String transfersReverseDone(Object? p1) =>
      'أُنشئ التحويل المعاكس برقم ${p1} — والأصل باقٍ بسجله';
  static const String transfersReverseTitle = 'عكس التحويل';

  // ===== س303 — الموجة 6 الدفعة 3: آلية الكلفة المشتقة (D-310/D-312) =====
  static const String costMechanismCardTitle = 'الكلفة المشتقة وآليتها';
  static const String costMechanismSettingLabel = 'آلية الكلفة';
  static const String derivedCostFieldLabel = 'الكلفة المشتقة';
  static const String derivedCostFieldHint =
      'مشتقة حياً من فواتير الشراء بآلية الإعدادات — لا تُدخل يدوياً';
  static const String derivedCostUnknown = 'بلا تاريخ شراء';
  static String derivedCostByMechanism(Object? mechanism) =>
      'بآلية ${mechanism}';
  static String profitActiveMechanismNote(Object? mechanism) =>
      'الآلية السارية من الإعدادات: ${mechanism}';
  // ===== س304 — الموجة 6 الدفعة 3/ب: الضريبة بحسابها الرئيسي الواحد (D-304..D-307/D-314) =====
  static const String taxSettingsSectionTitle = 'الضريبة';
  static const String taxRatesCardTitle = 'نسب الضريبة';
  static const String taxRatesEmpty = 'لا نسب معرّفة بعد — أضف نسبتك الأولى';
  static const String taxRateNameLabel = 'اسم النسبة';
  static const String taxRateValueLabel = 'النسبة %';
  static const String taxAddRateButton = 'إضافة نسبة';
  static const String taxEditRateTooltip = 'تعديل النسبة';
  static const String taxDeactivateRateTooltip = 'تعطيل النسبة';
  static const String taxActivateRateTooltip = 'تفعيل النسبة';
  static const String taxRateInvalid = 'الاسم إلزام والنسبة بين 0 و100';
  static const String taxRateDuplicateName = 'اسم النسبة محفوظ سابقاً';
  static const String taxDefaultRateLabel = 'افتراض المنشأة';
  static const String taxNoDefault = 'بلا افتراض';
  static const String itemTaxRateLabel = 'نسبة الضريبة';
  static const String itemTaxFollowDefault = 'افتراض المنشأة';
  static const String lineTaxRateOptional = 'ضريبة السطر %';
  static const String taxLabel = 'الضريبة';
  static const String taxStatementTitle = 'كشف الضريبة';
  static const String taxStatementDesc =
      'تفصيل النسب بأنواع المستندات ومركز الحساب الرئيسي الواحد';
  static const String taxStatementEmpty = 'لا ضريبة مرحّلة بعد';
  static const String taxStatementKindLabel = 'النوع';
  static const String taxStatementRateLabel = 'النسبة';
  static const String taxStatementBaseLabel = 'الأساس الخاضع';
  static const String taxStatementTaxLabel = 'الضريبة';
  static const String taxStatementCountLabel = 'فواتير';
  static const String taxStatementNetLabel = 'المركز الصافي';
  static const String taxStatementLedgerLabel =
      'رصيد «الضريبة المستحقة» بالدفتر';
  static const String taxKindSale = 'بيع';
  static const String taxKindPurchase = 'شراء';
  static const String taxKindSaleReturn = 'مردود بيع';
  static const String taxKindPurchaseReturn = 'مردود شراء';
  static const String lineTaxSourceItem = 'من تخصيص الصنف';
  static const String lineTaxSourceDefault = 'من افتراض المنشأة';

  // ── س305 (الموجة 6 الدفعة 3/ج — D-308): الشرائح السعرية ──
  static const String priceTiersSettingsSectionTitle = 'الشرائح السعرية';
  static const String priceTiersCardTitle = 'شرائح الأسعار';
  static const String priceTiersEmpty = 'لا شرائح معرّفة بعد — أضف شريحتك الأولى';
  static const String priceTierNameLabel = 'اسم الشريحة';
  static const String priceTierRateLabel = 'النسبة من سعر الأساس %';
  static const String priceTierAddButton = 'إضافة شريحة';
  static const String priceTierEditTooltip = 'تعديل الشريحة';
  static const String priceTierDeactivateTooltip = 'تعطيل الشريحة';
  static const String priceTierActivateTooltip = 'تفعيل الشريحة';
  static const String priceTierDefaultLabel = 'الشريحة الافتراضية';
  static const String priceTierNoDefault = 'بلا شريحة افتراض';
  static const String insertCommonSeedsButton = 'إدراج البذور الشائعة';
  static const String priceTierDefaultBadge = 'افتراضي';
  static const String priceTierRoundStepLabel = 'خطوة التقريب';
  static const String priceTierRoundModeLabel = 'اتجاه التقريب';
  static const String priceTierRoundModeNone = 'بلا تقريب';
  static const String priceTierRoundModeNearest = 'أقرب';
  static const String priceTierRoundModeUp = 'أعلى';
  static const String priceTierRoundModeDown = 'أدنى';
  static const String itemTierPricesTitle = 'أسعار الشرائح';
  static const String itemTierPricesBody =
      'كل شريحة سعرها المشتق من سعر الأساس بنسبتها — والتجاوز المطلق '
      'لهذا الصنف يُكتب مكانه والفراغ اشتقاق';
  static const String itemTierDerivedFromBase = 'مشتق من سعر الأساس';
  static const String itemTierOverrideLabel = 'تجاوز مطلق';
  static const String invoicePriceTierLabel = 'شريحة التسعير';
  static const String invoiceNoPriceTier = 'بلا شريحة — سعر البطاقة';
  static String linePriceSourceTier(Object? name) =>
      'من شريحة «${name}»';

  // ===== س331 — كشفا الصندوق والمستودع بلوحتي الشل (قرار المالك بس330) =====
  static const String desktopShellPickBox = 'اختر صندوقاً لعرض كشفه';
  static const String desktopShellPickWarehouse = 'اختر مستودعاً لعرض كشفه';
  static const String boxStatementTitle = 'كشف الصندوق';
  static String boxStatementOf(Object? p1) => 'كشف الصندوق — ${p1}';
  static const String boxStatementOpeningBalanceLabel = 'الرصيد الافتتاحي';
  static const String boxStatementClosingLabel = 'الرصيد النهائي';
  static String boxStatementTotalsLine(Object? p1, Object? p2) =>
      'الداخل ${p1} · الخارج ${p2}';
  static const String boxStatementNoEntries = 'لا حركات على هذا الصندوق';
  static const String boxStatementOpeningDoc = 'افتتاحي';
  static const String boxStatementOrphanDoc = 'بلا مستند';
  static const String warehouseStatementTitle = 'كشف المستودع';
  static String warehouseStatementOf(Object? p1) => 'كشف المستودع — ${p1}';
  static const String warehouseStatementNoEntries = 'لا حركات على هذا المستودع';
  static const String warehouseStatementStockValue = 'قيمة المخزون';
  static String warehouseStatementItemsWithStock(Object? p1) =>
      'أصناف لها رصيد: ${p1}';
  static String warehouseStatementCountDoc(Object? p1) => 'جرد رقم ${p1}';
  static String warehouseStatementAssemblyDoc(Object? p1) => 'تجميع ${p1}';

  // ===== س339 — الذمم وأعمارها بلوحتي الشل (بأمر المالك «لننه خطوة الذمم وأعمارها») =====
  static const String desktopShellPickBalance =
      'اختر طرفاً من قائمة الأرصدة ليُعرض كشف حسابه في لوحة الشل';
  static const String desktopShellPickAging =
      'اختر طرفاً من قائمة الأعمار لتُعرض ذمته بفواتيرها المفتوحة في لوحة الشل';
  static String agingDetailTotalOf(Object? p1) => 'ذمته المفتوحة: ${p1}';
  static const String agingDetailBucketsLabel = 'التوزيع على فوهج الأعمار';
  static const String agingDetailInvoicesLabel = 'الفواتير المفتوحة';

  // ── س362: دفعة الجولة — التحذير الدائم (ن-44/س-أ3) وحارس معاينة
  // الأسعار الجماعية (س-ج2/علاج معتمد) ──
  static const String homeVaultDowngradeWarning =
      'خزنة الجهاز غير متاحة — حماية النسخ الاحتياطية انخفضت لمفتاح البرنامج';
  static const String priceUpdateStaleTitle = 'الأسعار تغيّرت منذ المعاينة';
  static const String priceUpdateStaleBody =
      'تغيّرت أسعار بعض الأصناف بعد بناء المعاينة. اضغط «معاينة» ثم نفّذ من جديد.';
  // ===== س369 — الموجة المجمّعة نقطة اللغة 3: المحرك مسودات مهيكلة والشل مفاتيح ثنائية =====
  // ── الاستهلاك 1: تسميات الوحدات والبوابات الفرعية ولسان ملخص الدور (كانت بالمجال) ──
  static const String moduleLabelParties = 'الأطراف';
  static const String moduleLabelItems = 'الأصناف';
  static const String moduleLabelUnits = 'وحدات القياس والتعبئة';
  static const String moduleLabelWarehouses = 'المستودعات';
  static const String moduleLabelInvoices = 'الفواتير';
  static const String moduleLabelVouchers = 'السندات';
  static const String moduleLabelOrders = 'طلبات الشراء والبيع';
  static const String moduleLabelReceivables = 'الذمم';
  static const String moduleLabelDelivery = 'متابعة التسليم';
  static const String moduleLabelBoxes = 'الصناديق والبنوك';
  static const String moduleLabelLedger = 'دليل الحسابات';
  static const String moduleLabelCurrencies = 'العملات وأسعار الصرف';
  static const String moduleLabelRoles = 'الصلاحيات';
  static const String moduleLabelReports = 'التقارير';
  static const String moduleLabelSync = 'المزامنة';
  static const String moduleLabelSettings = 'الإعدادات';
  static const String moduleLabelBackup = 'النسخ الاحتياطي';
  static const String moduleLabelFollowups = 'المتابعات';
  static const String moduleLabelUsers = 'المستخدمون';
  static const String moduleLabelQuotations = 'عروض الأسعار';
  static const String moduleLabelAssets = 'الأصول الثابتة والإهلاك'; // س453
  static const String moduleLabelPayroll = 'الرواتب والاستحقاقات المتكررة'; // س454
  static const String moduleLabelBudgets = 'التخطيط والموازنات التقديرية'; // س463: التسمية الموحدة بأمره
  static const String moduleLabelAudit = 'سجل التدقيق'; // س456
  static const String subGateLabelPostOthersInvoices = 'ترحيل مسودات الآخرين (الفواتير)';
  static const String subGateLabelCreateUsers = 'إنشاء مستخدم جديد';
  static const String subGateLabelDeactivateUsers = 'تعطيل مستخدم وفعّله';
  static const String subGateLabelFinancialReports = 'التقارير المالية (ميزان ودفتر يومية ومطابقة وضريبة وقوائم وصناديق وذمم وأعمار وعملات)';
  static const String subGateLabelHoldReceipts = 'تعليق التحصيلات للاعتماد (القبض المعلق)';
  static const String subGateLabelApproveHeldReceipts = 'اعتماد التحصيلات المعلقة';
  static const String subGateLabelItemMoves = 'حركة المادة (تفصيل حركات الصنف)';
  static const String subGateLabelPartyStatement = 'كشف حساب الطرف';
  static const String subGateLabelDataExport = 'تصدير البيانات (CSV وأكسل)';
  static const String subGateLabelPeriods = 'الفترات والإقفال';
  static const String subGateHintPostOthersInvoices = 'ترحيل مسودات الفواتير المحفوظة بيد مستخدمين آخرين — ومسودة صاحب اليد تُرحَّل بيده هو من التفاصيل بلا بوابة (فصل الأيدي).';
  static const String subGateHintCreateUsers = 'إنشاء مستخدم جديد — يُولد بلا أي صلاحية بدور «مستخدم» ويُلزَم بتغيير كلمة مروره عند أول جلسة، وتعيين دوره لاحقاً من شاشة الصلاحيات (أقل امتياز عند الولادة).';
  static const String subGateHintDeactivateUsers = 'تعطيل مستخدم وفعّله بطي الحالة — الجلسة الحالية لا تُعطَّل بيدها وآخر مستخدم نشط لا يُعطَّل، ومستخدم كامل الوحدات لا يُمس بيدٍ غير كاملة الوحدات.';
  static const String subGateHintFinancialReports = 'التقارير المالية كلها — الميزان ودفتر اليومية ومطابقة دفتر المخزون وكشف الضريبة وكشف الحساب والصناديق والذمم وأعمارها ومراكز العملات وقائمتا الدخل والميزانية — تُمنح فوق وحدة التقارير فيراها صاحبها دون من لا يملكها (أمين المستودع الافتراضي على تقارير المخزون والحركة حصراً — «بلا نقود باتاً» س227، واتسع الباب بس367 ثم بس387 ببقية وجوه المال: الدفتر والمطابقة وكشف الضريبة وكشف الحساب).';
  static const String subGateHintHoldReceipts = 'قبض الدور حاملها يُحفظ معلقاً على حساب الطريق بانتظار الاعتماد لا يدخل الصندوق مباشرة — والنجمة لا تعلّق فقبض المدير مباشر.';
  static const String subGateHintApproveHeldReceipts = 'اعتماد تحصيلات الآخرين المعلقة وتسليمها للصندوق — والمانح لا يعتمد تحصيله هو (حارسه بالجلسة بهوية التقديم).';
  static const String subGateHintItemMoves = 'تفصيل حركات الصنف الواحد — واردُها وصادرُها بمستندها ومستودعها وقيمتها — تُمنح فوق وحدة الأصناف فمن لا يملكها يرى بطاقة الصنف بلا وجه الحركة (س366).';
  static const String subGateHintPartyStatement = 'كشف حساب الطرف بقيوده وأرصدته التراكمية — يُمنح فوق وحدة الأطراف فمن لا يملكه يرى بطاقة الطرف بلا كشف (س366).';
  static const String subGateHintDataExport = 'تصدير التقارير والكشوف والقوائم الكبيرة إلى ملف CSV أو أكسل — البيانات الخارجة من البرنامج إلى ملف. المدير حصراً افتراضاً ثم منح يدوي لمن تثق به، وطباعة المستند للعميل تبقى لحامل وحدته.';
  static const String subGateHintPeriods = 'فتح الشهر وإقفاله — فعل محاسبي خطير يجمّد الدفاتر. حارسان معاً: وحدة التقارير وهذه البوابة، فالمحاسب يرى التقارير كلها بلا أن يقفل فترة.';
  static const String rolesReadOnlyLabel = 'دور للقراءة فقط';
  static const String rolesReadOnlyHint = 'يرى وحداته بلا كتابة: أزرار الإنشاء تختفي من واجهته والمحرك يرفض أي كتابة ولو جاءت بطريق التفافي — يضبط من حوار أذونات الدور.';
  static const String rolesReviewerRoleName = 'مراجع';
  static const String rolesAuditLogTitle = 'سجل الرقابة';
  static const String rolesAuditLogEmpty = 'لا أحداث رقابية بعد — كل تعديل دور أو تعيين يوثق هنا';
  static const String auditActionRoleCreated = 'إنشاء دور';
  static const String auditActionRolePermissionsUpdated = 'تعديل أذون دور';
  static const String auditActionUserRoleAssigned = 'تعيين دور لمستخدم';
  static String subGateGateDenied(Object? p1) => 'هذا الفعل يحتاج بوابة «${p1}» — وهي ليست بصلاحية جلسة المستخدم';
  static const String shareExportGateReason = 'تصدير CSV وأكسل خلف بوابة «تصدير البيانات» — بلاها تبقى الطباعة PDF وحدها';
  static String readOnlySessionDenied(Object? p1) => '«${p1}» مرفوض — دور جلسة المستخدم للقراءة فقط';
  static const String rolesSummaryAll = 'كل الوحدات';
  static const String rolesSummaryNone = 'لا وحدات';
  static String rolesSummaryWithGates(Object? p1, Object? p2) => '${p1} + ${p2}';
  static const String rolesSummarySeparator = '، ';

  // ── الاستهلاك 2: تسميات أنواع المستندات وحالاتها ولسان الاستلام (كانت بالمحرك) ──
  static const String docKindMoveGeneral = 'قيد عام';
  static const String docKindMoveSales = 'قيد مبيعات';
  static const String docKindMovePurchase = 'قيد مشتريات';
  static const String docKindMoveCash = 'قيد نقدية';
  static const String docKindMoveStock = 'قيد مخزون';
  static const String docKindInvoiceSale = 'فاتورة بيع';
  static const String docKindInvoicePurchase = 'فاتورة شراء';
  static const String docKindInvoiceSaleReturn = 'مردود بيع';
  static const String docKindInvoicePurchaseReturn = 'مردود شراء';
  static const String docKindVoucherReceipt = 'سند قبض';
  static const String docKindVoucherPayment = 'سند دفع';
  static const String docKindBoxTransfer = 'تحويل بين صناديق';
  static const String docKindStockTransfer = 'تحويل بين مستودعات';
  static const String docKindStockCount = 'جلسة جرد';
  static const String docKindCashAdjustment = 'تسوية صندوق';
  static const String docKindBankReconciliation = 'تسوية بنكية';
  static const String docKindOrderSale = 'أمر بيع';
  static const String docKindOrderPurchase = 'أمر شراء';
  static const String docKindQuotation = 'عرض سعر';
  static String docLabelNumbered(Object? p1, Object? p2) => '${p1} ${p2}';
  static String docLabelDraft(Object? p1) => '${p1} — مسودة';
  static String voucherLabelHeldDraft(Object? p1) => '${p1} — معلّق في الطريق';
  static String voucherDirectAccountLabel(Object? p1) => 'حساب ${p1}';
  static const String docStateDraft = 'مسودة';
  static const String docStatePostedM = 'مرحّل';
  static const String docStatePostedF = 'مرحّلة';
  static const String voucherStateRejected = 'مرفوض';
  static const String voucherStateHeld = 'معلّق — في الطريق';
  static const String invoiceStatePaid = 'مدفوعة';
  static const String invoiceStatePartiallyPaid = 'جزئية';
  static const String invoiceReceiptFull = 'مكتمل الاستلام';
  static String invoiceReceiptPartial(Object? p1, Object? p2) => 'جزئي: مستلم ${p1} من ${p2}';
  static const String invoiceReceiptNone = 'غير مستلم';
  static const String cashAdjustmentDirectionShortage = 'عجز';
  static const String cashAdjustmentDirectionOverage = 'زيادة';

  // ── الاستهلاك 3: كتالوج الأخطاء ثنائي اللغة — عنوان كل رمز وإرشاده (كان بالمحرك — سلطة الترقيم باقية به واللسان هنا) ──
  static const String dq0101Title = 'قيد غير متوازن';
  static const String dq0101Guidance = 'مجموع المدين لا يساوي مجموع الدائن. راجع أسطر القيد وقيمها ثم أعد الترحيل.';
  static const String dq0102Title = 'قيد مرحّل بأسطر أقل من اثنين';
  static const String dq0102Guidance = 'القيد المرحّل يحتاج سطرين على الأقل (مدين ودائن). أكمل أسطره قبل الترحيل.';
  static const String dq0103Title = 'القيد المرحّل لا يعدل';
  static const String dq0103Guidance = 'القيد المرحّل لقطة تاريخية. صحّح بقيد عكس لا بتعديل الأصل.';
  static const String dq0104Title = 'القيد المرحّل لا يحذف';
  static const String dq0104Guidance = 'القيد المرحّل لقطة تاريخية. اعكسه بقيد عكس لا تحذفه.';
  static const String dq0105Title = 'أسطر القيد المرحّل لا تضاف';
  static const String dq0105Guidance = 'لا تُضاف أسطر جديدة على قيد مرحّل. صحّح بقيد عكس.';
  static const String dq0106Title = 'أسطر القيد المرحّل لا تعدل';
  static const String dq0106Guidance = 'أسطر القيد المرحّل مجمدة. صحّح بقيد عكس.';
  static const String dq0107Title = 'أسطر القيد المرحّل لا تحذف';
  static const String dq0107Guidance = 'أسطر القيد المرحّل مجمدة. صحّح بقيد عكس.';
  static const String dq0108Title = 'قيد مرحّل لا يُدرج مباشرة';
  static const String dq0108Guidance = 'الترحيل مسار المحرك وحده: توازنٌ وأسطرٌ وترقيمٌ قبل الحالة. استعمل التطبيق لا الكتابة المباشرة.';
  static const String dq0201Title = 'رصيد مخزون سالب مرفوض';
  static const String dq0201Guidance = 'الكمية المطلوبة أكبر من المتاح بالمستودع. صدّر أو عدّل الكمية.';
  static const String dq0202Title = 'حركة المخزون لقطة لا تعدل';
  static const String dq0202Guidance = 'حركات المخزون المرحّلة تاريخية لا تمس. صحّح بمستند عكس.';
  static const String dq0203Title = 'حركة المخزون لا تحذف';
  static const String dq0203Guidance = 'حركات المخزون تاريخية. العلاج بمستند عكس لا بالحذف.';
  static const String dq0204Title = 'الفاتورة المرحّلة لا تعدل';
  static const String dq0204Guidance = 'الفاتورة المرحّلة لقطة. صحّح بمردود لا بتعديل الأصل.';
  static const String dq0205Title = 'أسطر الفاتورة المرحّلة لا تضاف';
  static const String dq0205Guidance = 'لا تُضاف أسطر على فاتورة مرحّلة. أضف بمردود أو فاتورة جديدة.';
  static const String dq0206Title = 'أسطر الفاتورة المرحّلة لا تعدل';
  static const String dq0206Guidance = 'أسطر الفاتورة المرحّلة مجمدة. صحّح بمردود.';
  static const String dq0207Title = 'أسطر الفاتورة المرحّلة لا تحذف';
  static const String dq0207Guidance = 'أسطر الفاتورة المرحّلة مجمدة. صحّح بمردود.';
  static const String dq0208Title = 'الفاتورة المرحّلة لا تحذف';
  static const String dq0208Guidance = 'الفاتورة المرحّلة تاريخية. اعكسها بمردود لا تحذفها.';
  static const String dq0301Title = 'رصيد الصندوق لا يكفي';
  static const String dq0301Guidance = 'لا صرف فوق المتاح بالصندوق (منع السالب الموحد). قبض أولاً أو عدّل المبلغ.';
  static const String dq0302Title = 'حركة الصندوق لا تحذف';
  static const String dq0302Guidance = 'حركات الصندوق تاريخية. العلاج بحركة معاكسة لا بالحذف.';
  static const String dq0303Title = 'السند المرحّل لا تعدل';
  static const String dq0303Guidance = 'السند المرحّل لقطة. صحّح بمطابقة تكميلية أو مستند معاكس.';
  static const String dq0304Title = 'السند المرحّل لا يحذف';
  static const String dq0304Guidance = 'السند المرحّل تاريخي. العلاج بمستند معاكس لا بالحذف.';
  static const String dq0305Title = 'مطابقات السند المرحّل لا تضاف';
  static const String dq0305Guidance = 'لا مطابقات جديدة على سند مرحّل. أضفها بسند مطابقة تكميلية.';
  static const String dq0306Title = 'مطابقات السند المرحّل لا تعدل';
  static const String dq0306Guidance = 'مطابقات السند المرحّل مجمدة. صحّح بمطابقة تكميلية.';
  static const String dq0307Title = 'مطابقات السند المرحّل لا تحذف';
  static const String dq0307Guidance = 'مطابقات السند المرحّل مجمدة. صحّح بمطابقة تكميلية.';
  static const String dq0308Title = 'لا مطابقة على فاتورة مسودة';
  static const String dq0308Guidance = 'الفاتورة مسودة لم تُرحَّل. رحّلها أولاً ثم طابِق سدادها.';
  static const String dq0309Title = 'التحويل المرحّل لا تعدل';
  static const String dq0309Guidance = 'تحويل الصندوق المرحّل لقطة. صحّح بتحويل معاكس.';
  static const String dq0310Title = 'التحويل المرحّل لا يحذف';
  static const String dq0310Guidance = 'تحويل الصندوق المرحّل تاريخي. اعكسه بتحويل معاكس لا تحذفه.';
  static const String dq0311Title = 'التسوية المرحّلة لا تعدل';
  static const String dq0311Guidance = 'تسوية الصندوق المرحّلة لقطة. صحّح بتسوية معاكسة.';
  static const String dq0312Title = 'التسوية المرحّلة لا تحذف';
  static const String dq0312Guidance = 'تسوية الصندوق المرحّلة تاريخية. اعكسها بتسوية معاكسة لا تحذفها.';
  static const String dq0401Title = 'تحويل المستودعات لقطة تاريخية';
  static const String dq0401Guidance = 'التحويل المرحّل لا يعدل ولا يحذف. العلاج بتحويل معاكس.';
  static const String dq0402Title = 'تحويل المستودعات لا يُحذف';
  static const String dq0402Guidance = 'التحويل المرحّل تاريخي والعكس بمردود لا بحذف.';
  static const String dq0403Title = 'سطر التحويل لقطة تاريخية';
  static const String dq0403Guidance = 'أسطر التحويل المرحّل مجمدة. صحّح بتحويل معاكس.';
  static const String dq0404Title = 'سطر التحويل لا يُحذف';
  static const String dq0404Guidance = 'أسطر التحويل المرحّل تاريخية. العلاج بتحويل معاكس.';
  static const String dq0405Title = 'جلسة الجرد المرحّلة لقطة تاريخية';
  static const String dq0405Guidance = 'جلسة الجرد المرحّلة لا تعدل. العلاج بجلسة تعديل لاحقة.';
  static const String dq0406Title = 'جلسة الجرد المرحّلة لا تحذف';
  static const String dq0406Guidance = 'جلسة الجرد المرحّلة تاريخية وتسويتها بمردود لا بحذف.';
  static const String dq0407Title = 'سطر جلسة مرحّلة لقطة تاريخية';
  static const String dq0407Guidance = 'أسطر الجلسة المرحّلة مجمدة. صحّح بجلسة لاحقة.';
  static const String dq0408Title = 'سطر جلسة مرحّلة لا يحذف';
  static const String dq0408Guidance = 'أسطر الجلسة المرحّلة تاريخية. العلاج بجلسة لاحقة.';
  static const String dq0501Title = 'إذن المخزون المرحّل لقطة تاريخية';
  static const String dq0501Guidance = 'الإذن المرحّل لا يعدل. العلاج بإذن معاكس.';
  static const String dq0502Title = 'إذن المخزون المرحّل لا يُحذف';
  static const String dq0502Guidance = 'الإذن المرحّل تاريخي والعكس بمردود لا بحذف.';
  static const String dq0503Title = 'سطر إذن المخزون لقطة تاريخية';
  static const String dq0503Guidance = 'أسطر الإذن المرحّل مجمدة. صحّح بإذن معاكس.';
  static const String dq0504Title = 'سطر إذن المخزون لا يُحذف';
  static const String dq0504Guidance = 'أسطر الإذن المرحّل تاريخية. العلاج بإذن معاكس.';
  static const String dq0505Title = 'مستند التجميع لقطة تاريخية';
  static const String dq0505Guidance = 'مستند التجميع المرحّل لا يعدل. العلاج بمستند عكسي.';
  static const String dq0506Title = 'مستند التجميع لا يُحذف';
  static const String dq0506Guidance = 'مستند التجميع تاريخي والعلاج بمستند عكسي حصراً.';
  static const String dq0507Title = 'سطر التجميع لقطة تاريخية';
  static const String dq0507Guidance = 'أسطر التجميع المرحّل مجمدة. صحّح بمستند عكسي.';
  static const String dq0508Title = 'سطر التجميع لا يُحذف';
  static const String dq0508Guidance = 'أسطر التجميع المرحّل تاريخية. العلاج بمستند عكسي.';
  static const String dq0509Title = 'سعر الصرف المحفوظ لا يُعدل';
  static const String dq0509Guidance = 'أسعار الصرف اليومية تاريخية. أدخل سعراً جديداً ليوم العملية.';
  static const String dq0510Title = 'سعر الصرف المحفوظ لا يُحذف';
  static const String dq0510Guidance = 'سجل سعر الصرف تاريخي. أدخل سعراً جديداً لا تحذف القديم.';
  static const String dq0601Title = 'فترة مقفلة: لا ترحيل فيها';
  static const String dq0601Guidance = 'الفترة أُقفلت سنوياً. أعد العملية على فترة مفتوحة أو أعد فتح السنة.';
  static const String dq1001Title = 'رفض فحص الفاتورة';
  static const String dq1001Guidance = 'الفاتورة لم تجتز فحصها المحاسبي. راجع تفصيل الرفض المعروض معه.';
  static const String dq1002Title = 'رفض فحص السند';
  static const String dq1002Guidance = 'السند لم يجتز فحصه. راجع تفصيل الرفض المعروض معه.';
  static const String dq1003Title = 'رفض تحويل الصندوق';
  static const String dq1003Guidance = 'تحويل الصندوق لم يجتز فحصه. راجع تفصيل الرفض المعروض معه.';
  static const String dq1004Title = 'رفض تسوية الصندوق';
  static const String dq1004Guidance = 'التسوية لم تجتز فحصها. راجع تفصيل الرفض المعروض معه.';
  static const String dq1005Title = 'رصيد سالب مرفوض';
  static const String dq1005Guidance = 'كمية أو مبلغ سالب لم يقبل. راجع المتاح قبل العملية.';
  static const String dq1006Title = 'إقفال فترة مرفوض';
  static const String dq1006Guidance = 'إقفال الفترة لم يتم. راجع تفصيل الرفض المعروض معه.';
  static const String dq1007Title = 'إقفال السنة مرفوض';
  static const String dq1007Guidance = 'إقفال السنة لم يتم. راجع تفصيل الرفض المعروض معه.';
  static const String dq1008Title = 'رفض فحص الوصفة';
  static const String dq1008Guidance = 'وصفة التجميع لم تجتز فحصها. راجع مكوناتها وكمياتها.';
  static const String dq1009Title = 'رفض فحص التجميع';
  static const String dq1009Guidance = 'مستند التجميع لم يجتز فحصه. راجع تفصيل الرفض المعروض معه.';
  static const String dq1010Title = 'رفض فحص الجرد';
  static const String dq1010Guidance = 'جلسة الجرد لم تجتز فحصها. راجع أسطرها وكمياتها.';
  static const String dq1011Title = 'رفض فحص إذن المخزون';
  static const String dq1011Guidance = 'الإذن لم يجتز فحصه. راجع تفصيل الرفض المعروض معه.';
  static const String dq1012Title = 'رفض فحص التحويل';
  static const String dq1012Guidance = 'تحويل المستودعات لم يجتز فحصه. راجع أسطره ومستودعاته.';
  static const String dq1013Title = 'رفض فحص التقرير';
  static const String dq1013Guidance = 'مدخلات التقرير ناقصة أو غير صالحة. راجع اختياراتك ثم أعد التوليد.';
  static const String dq1014Title = 'خطأ تشفير النسخة';
  static const String dq1014Guidance = 'مفتاح التشفير غير صحيح أو النسخة غير سليمة. تحقق من المفتاح والملف.';
  static const String dq1015Title = 'خطأ صور الصنف';
  static const String dq1015Guidance = 'تعذر قراءة الصورة أو حفظها. تحقق من الملف ثم أعد المحاولة.';
  static const String dq1101Title = 'القاعدة أحدث من التطبيق';
  static const String dq1101Guidance = 'هذا الجهاز فتح القاعدة بإصدار أحدث. حدّث التطبيق هنا ولا تحذف شيئاً.';
  static const String dq1102Title = 'معامل التعبئة مجمد';
  static const String dq1102Guidance = 'معامل مستوى التعبئة استُعمل في لقطات. لا يعدل بعد أول استعمال.';
  static const String dq1103Title = 'رفض فحص الدفتر بالمحرك';
  static const String dq1103Guidance = 'القيد لم يجتز فحص المحرك. راجع تفصيل الرفض المعروض معه.';
  static const String dq1104Title = 'النسخة تالفة أو ليست نسخة احتياطية';
  static const String dq1104Guidance = 'ملف الاستعادة ليس نسخة دِقَّة سليمة. تأكد من الملف ثم أعد المحاولة.';
  static const String dq1105Title = 'النسخة أحدث مخططاً من التطبيق';
  static const String dq1105Guidance = 'النسخة الاحتياطية من إصدار أحدث. حدّث التطبيق ثم استعد.';
  static const String dq1106Title = 'فشل تنفيذ الاستيراد';
  static const String dq1106Guidance = 'القاعدة تغيرت بين المعاينة والاعتماد أو حدث فشل بالكتابة — لم يُكتب شيء. أعِد المعاينة ثم اعتمد من جديد.';
  static const String dq1107Title = 'لا اعتماد بلا نسخة حدثية';
  static const String dq1107Guidance = 'الاستيراد لا يعتمد قبل نسخة حدثية ناجحة. راجع مجلد النسخ ثم أعد المحاولة.';
  static const String dq1108Title = 'سجل مشفر تالف أو مُعبث به';
  static const String dq1108Guidance = 'وسم سلامة سجل الأحداث أو الأخطاء لم يجتز — دليل عبث أو تلف. اعمل نسخة احتياطية ثم راجع الدعم.';
  static const String dq1119Title = 'سجل الأحداث لا يُعدل';
  static const String dq1119Guidance = 'سجل الأحداث إلحاقي تاريخي — ما سُجل لا يُعدل. إن ظهر معك عملية عادية فشارك النص من التشخيص.';
  static const String dq1120Title = 'سجل الأحداث لا يُحذف';
  static const String dq1120Guidance = 'سجل الأحداث إلحاقي ولا حذف فيه. الحجم يُدار من إدارة التخزين عند الحاجة حصراً.';
  static const String dq1121Title = 'سجل الأخطاء لا يُعدل';
  static const String dq1121Guidance = 'سجل الأخطاء إلحاقي تاريخي — رسائل القديم لا تُعدل. شاركها من التشخيص كما هي.';
  static const String dq1122Title = 'سجل الأخطاء لا يُحذف';
  static const String dq1122Guidance = 'سجل الأخطاء إلحاقي ولا حذف فيه. الحجم يُدار من إدارة التخزين عند الحاجة حصراً.';
  static const String dq1123Title = 'تعذر إتمام النسخة الاحتياطية';
  static const String dq1123Guidance = 'تعذر إنشاء النسخة أو تحققها أو حذفها. راجع الرسالة ثم أعد المحاولة وافحص مساحة القرص.';
  static const String dq1124Title = 'فشل جزئي بترحيل الصور';
  static const String dq1124Guidance = 'بعض صور الأصناف لم تُشفَّر بعد — يعاد الترحيل تلقائياً عند الافتتاح التالي فلا تُفقد.';
  static const String dq1125Title = 'فشل حمل جذر السجلات من الخزنة';
  static const String dq1125Guidance = 'بقيت سجلات الأحداث والأخطاء بالجذر الإرثي المضمّن — انخفاض موثق لا فقد بيانات. أعد التشغيل فإن تكرر فشارك التشخيص.';
  static const String dq1126Title = 'صفوف يتيمة بمرجع مكسور';
  static const String dq1126Guidance = 'مسح مفاتيح v43 وجد صفوفاً تحيل لآباء غير موجودين. لا حذف في الترحيلة والبيانات القائمة محفوظة — شارك التشخيص مع الدعم.';
  static const String dq1127Title = 'سجل الرقابة لا يُعدّل';
  static const String dq1127Guidance = 'سجل الرقابة إلحاقي بحت — التعديل مرفوض بعرف «يغلق فوراً». الأحداث مسجلة كما وقعت.';
  static const String dq1128Title = 'سجل الرقابة لا يُحذف';
  static const String dq1128Guidance = 'سجل الرقابة إلحاقي بحت — الحذف مرفوض بعرف «يغلق فوراً». الأحداث مسجلة كما وقعت.';
  static const String dq1129Title = 'جلسة للقراءة فقط';
  static const String dq1129Guidance = 'دور الجلسة الحية للقراءة فقط — المحرك يرفض أي كتابة ولو جاءت بطريق التفافي. عدّل الدور من شاشة الصلاحيات إن أردت الكتابة.';
  static const String dq1109Title = 'الملف ليس حزمة مزامنة أو غلافها تالف';
  static const String dq1109Guidance = 'لا ترويسة DIQQSYNC أو وسم سلامة الغلاف لم يجتز. تأكد أن الملف حزمة مزامنة دِقّة ثم أعد المحاولة.';
  static const String dq1110Title = 'حزمة مزامنة مُعبث بها';
  static const String dq1110Guidance = 'توقيع الحزمة أو بصمة أحداثها لم يجتزا — عبث أو تلف بالنقل. خذ حزمة جديدة من الجهاز المصدر ولا تقبل هذه.';
  static const String dq1111Title = 'بنية حزمة المزامنة غير سليمة';
  static const String dq1111Guidance = 'إصدار صيغة أو حقل ناقص أو انكسار تسلسل أو تكرار داخل الحزمة. حزمة من إصدار أحدث تحتاج تحديث التطبيق أولاً.';
  static const String dq1112Title = 'حزمة مزامنة من شركة أخرى';
  static const String dq1112Guidance = 'الحزمة تحمل شركة غير شركتك الحالية. بدّل الشركة أو خذ حزمة من جهاز شركتك.';
  static const String dq1113Title = 'فشل اتصال مزامنة المهايئ';
  static const String dq1113Guidance = 'الخادم لم يستجب أو فشلت مصافحة TLS. تحقق من الشبكة وعنوان الخادم ثم أعد المحاولة — عملك المحلي باقٍ كما هو.';
  static const String dq1114Title = 'خادم المزامنة رفض العملية';
  static const String dq1114Guidance = 'الخادم رفض صراحةً (صلاحيات أو بيانات مرفوضة). راجع صلاحيتك ورسالة الرفض — لا شيء كُتب بأي جهة.';
  static const String dq1115Title = 'أجزاء حزمة المزامنة ناقصة أو متضاربة';
  static const String dq1115Guidance = 'الحزمة المقسمة تستورد أجزاءها كاملة بالترتيب نص §10 — جلب الأجزاء الناقصة من الجهاز المصدر، أو الحزمة غير مقسمة فاستوردها بملفها الواحد.';
  static const String dq1116Title = 'رمز الانضمام مرفوض';
  static const String dq1116Guidance = 'الرمز مجهول أو منتهي (24 ساعة) أو مستهلك من قبل أو غير سليم الشكل. اطلب رمزاً جديداً من المدير على جهازه الموثوق.';
  static const String dq1117Title = 'جهاز مُبطَل يحاول المزامنة';
  static const String dq1117Guidance = 'صلاحيات هذا الجهاز مُبطلة فوراً وعملُه مرفوض — وتاريخ أحداثه باقٍ بلا حذف نص م-33. إعادة الثقة قرار مدير صريح إن كان ذلك.';
  static const String dq1118Title = 'الأرشيف ليس نسخة قياسية مشفرة';
  static const String dq1118Guidance = 'الأرشفة السحابية تبقى بنسخة بوابة الاستعادة المحلية ذاتها بلا آلية ثانية — الملف المرفوض ليس نسخة دِقّة مشفرة بإصدارها الجاري.';
  static const String dq0701Title = 'أسطر الأمر مجمّدة';
  static const String dq0701Guidance = 'أسطر الأمر لا تعدل بعد التأكيد. ألغ الأمر واعمل أمراً جديداً إن احتجت التعديل.';
  static const String dq0702Title = 'أمر مؤكد مجمّد';
  static const String dq0702Guidance = 'الأمر المؤكد لا يعدل إلا بتغيير حالته. ألغه واعمل أمراً جديداً إن احتجت تصحيحه.';
  static const String dq0703Title = 'انتقال حالة الأمر غير مسموح';
  static const String dq0703Guidance = 'الأمر ينتقل: مسودة فتأكيد أو إلغاء، ومؤكد فإغلاق أو إلغاء — ولا رجوع من النهائي.';
  static const String dq0704Title = 'حذف أمر مؤكد ممنوع';
  static const String dq0704Guidance = 'الأمر المؤكد يحذف لا يُحذف — استخدم الإلغاء من شاشة الأمر.';
  static const String dq0705Title = 'أمر بلا أسطر';
  static const String dq0705Guidance = 'تأكيد الأمر يتطلب سطر صنف واحد على الأقل وطرفاً وكميات صحيحة.';
  static const String dq0706Title = 'إغلاق الأمر والمتبقي أكبر من صفر';
  static const String dq0706Guidance = 'يُغلق الأمر بعد وفائه بالفواتير كاملاً — حوّل المتبقي لفاتورة أولاً.';
  static const String dq1016Title = 'فحص الطلبات بالمحرك';
  static const String dq1016Guidance = 'الأمر لم يجتز فحص المحرك. راجع تفصيل الرفض المعروض معه.';
  static const String dq0901Title = 'رفض فحص عرض الأسعار';
  static const String dq0901Guidance = 'العرض لم يجتز فحصه. راجع تفصيل الرفض المعروض معه.';
  static const String dq0902Title = 'انتقال حالة العرض غير مسموح';
  static const String dq0902Guidance = 'العرض ينتقل: مسودة فإرسال فقبول أو رفض، والمقبول يتحوّل وحده. لا رجوع من النهائي.';
  static const String dq0903Title = 'عرض غير قابل للتحويل لفاتورة';
  static const String dq0903Guidance = 'التحويل من المقبول حصراً. أرسل العرض وانتظر قبوله ثم حوّله.';
  static const String dq0904Title = 'عرض ما بعد المسودة مجمّد';
  static const String dq0904Guidance = 'ما خرج للطرف لا يُمسّ. أنشئ عرضاً جديداً إن احتجت تعديلاً.';
  static const String dq1017Title = 'ملف الاستيراد ليس UTF-8 سليماً';
  static const String dq1017Guidance = 'الترميز صارم بلا تخمين معنى. من Excel: حفظ باسم ← CSV UTF-8 ثم أعد المحاولة.';
  static const String dq1018Title = 'قالب الاستيراد غير معروف';
  static const String dq1018Guidance = 'الترويسة تعرّف القالب وإصداره. نزّل القالب الفارغ من شاشة الاستيراد واملأه على بنته.';
  static const String dq1019Title = 'فاصل الملف غير معلوم';
  static const String dq1019Guidance = 'لا فاصلة ولا منقوطة تطابق عدد أعمدة القالب بكل الصفوف — استخدم القالب المنزّل من التطبيق.';
  static const String dq1020Title = 'صف استيراد مرفوض';
  static const String dq1020Guidance = 'راجع تفصيل الرفض بتقرير الأخطاء: رقم الصف والعمود والقيمة والإجراء المقترح.';
  static const String dq1021Title = 'مرجع مفقود في الاستيراد';
  static const String dq1021Guidance = 'قيمة تشير إلى عملة غير معرفة. أضف العملة من شاشة العملات أو صحّح الكود.';
  static const String dq1022Title = 'تكرار داخلي بملف الاستيراد';
  static const String dq1022Guidance = 'الكود أو الاسم مكرر داخل الملف نفسه — خطأ فادح. وحّد الصفوف ثم أعد الاستيراد.';
  static const String dq1023Title = 'تعارض مع بيانات قائمة';
  static const String dq1023Guidance = 'الاسم مستخدم لكيان آخر بكود مختلف. غيّر الاسم أو استخدم سياسة التحديث.';
  static const String dq1024Title = 'ملف الاستيراد يتجاوز الحد';
  static const String dq1024Guidance = 'الحد 10,000 صف لكل وحدة. قسّم الملف على ملفات أصغر ثم استوردها كل على حدة.';
  static const String dq1025Title = 'الافتتاحي ليس أول المرحّل';
  static const String dq1025Guidance = 'يوجد قيد مرحّل لا يتقدمه تاريخ الافتتاحي. قدّم تاريخه قبل أقدم مرحّل أو استورد بقاعدة جديدة قبل أي ترحيل.';
  static const String dq1026Title = 'تاريخ افتتاحي غير صالح';
  static const String dq1026Guidance = 'التاريخ ليس ISO صالحاً أو لا تحضنه فترة مفتوحة. اكتب بداية سنة مالية مفتوحة بصيغته كاملة.';
  static const String dq1027Title = 'الدخول مقفل مؤقتاً';
  static const String dq1027Guidance = 'محاولات دخول فاشلة متكررة أقفلت بوابة الجهاز مؤقتاً. انتظر انتهاء المدة المعروضة ثم أعد المحاولة.';
  static const String dq0999Title = 'خطأ غير مصنف';
  static const String dq0999Guidance = 'خطأ خارج الرموز المعروفة. شارك نصه من شاشة التشخيص ليُرقَّم بدفعة قادمة.';

  // ── س386 (الدفعة الآلية للصلاحيات 3/4): مفاتيح الدفعة — إفصاحات
  // الواقع F-016 (البوابة المعلنة وتأكيد التعطيل وقائمة تعذّرت
  // وتقديم لا يعتمد بيد صاحبه) لا شروح ثابتة (قانون D-320). ──
  static const String settingsManagerOnlyPolicies = 'تغيير سياسات المنشأة الحساسة هنا بيد المدير حصراً — القيم مقروءة والقلم معطَّل بيد غيره.';
  static String gateNeededReason(Object? p1) => 'هذا الفعل ببوابة «${p1}» — بيد من يحملها حصراً.';
  static String usersDisableConfirmBody(Object? p1) => 'تعطيل «${p1}» يمنع دخوله ولا يمس أثره القيدي — هل تنفّذ التعطيل؟';
  static const String usersListLoadFailed = 'تعذّرت قراءة القائمة — أعد فتح الشاشة ثم جرّب من جديد.';
  static const String vouchersSelfHeldNote = 'تقديمك أنت — اعتماده بيد غيرك.';
  // ── س409 (ج-2 — الاستثناءات فوق الدور وتدرج الإجراء بقرار س1 الشامل) ──
  // تسميات الأفعال الثلاثة والثلاثين (وحدة.فعل — لسان الشل لعرضها
  // بحوار الأذونات وشاشة الاستثناءات) ثم لسان شاشة الاستثناءات ذاته.
  static const String actionPartiesCreate = 'إنشاء طرف';
  static const String actionPartiesEdit = 'تعديل الطرف وتفعيله';
  static const String actionItemsCreate = 'إنشاء صنف';
  static const String actionItemsEdit = 'تعديل الصنف وتفعيله';
  static const String actionItemsPrice =
      'تغيير الأسعار (التسعير الجماعي وأسعار مستويات التعبئة)';
  static const String actionCurrenciesManage =
      'إدارة العملات (إضافة وتعطيل)';
  static const String actionCurrenciesRate = 'تسجيل أسعار الصرف';
  static const String actionUnitsCreate = 'إنشاء وحدة قياس ومجموعة تعبئة';
  static const String actionUnitsEdit = 'تعديل مستويات التعبئة';
  static const String actionWarehousesCreate = 'إنشاء مستودع';
  static const String actionWarehousesEdit = 'تعديل المستودع وتفعيله';
  static const String actionInvoicesCreate = 'إنشاء فاتورة';
  static const String actionInvoicesEdit = 'تعديل أسطر المسودة';
  static const String actionInvoicesDelete = 'حذف مسودة فاتورة';
  static const String actionInvoicesPost = 'ترحيل فاتورة';
  static const String actionVouchersCreate = 'إنشاء سند وقالب';
  static const String actionVouchersEdit = 'تعديل السند والقالب';
  static const String actionVouchersDelete = 'حذف مسودة السند والقالب';
  static const String actionVouchersPost = 'ترحيل السند وسلسلته';
  static const String actionOrdersCreate = 'إنشاء طلب';
  static const String actionOrdersEdit = 'تعديل طلب';
  static const String actionOrdersDelete = 'حذف مسودة طلب';
  static const String actionOrdersPost = 'تأكيد الطلب وإلغاؤه وإقفاله';
  static const String actionQuotationsCreate = 'إنشاء عرض';
  static const String actionQuotationsEdit = 'تعديل عرض';
  static const String actionQuotationsDelete = 'حذف مسودة عرض';
  static const String actionQuotationsPost = 'إرسال العرض وقبوله ورفضه';
  static const String actionBoxesCreate = 'إنشاء صندوق';
  static const String actionBoxesDisable = 'تعطيل صندوق';
  static const String actionLedgerCreate = 'إنشاء قيد ومسودة عكسه';
  static const String actionLedgerDelete = 'حذف مسودة قيد';
  static const String actionLedgerPost = 'ترحيل قيد';
  static const String actionFollowupsEdit = 'تعليم المتابعات مقروءة';
  static const String actionRolesCreate = 'إنشاء دور';
  static const String actionRolesEdit = 'تعديل أذونات دور';
  static const String actionRolesAssign = 'تعيين دور مستخدم';
  static const String userExceptionsTitle = 'صلاحيات المستخدم فوق دوره';
  static String userExceptionsOf(Object? p1) => 'صلاحيات «${p1}» فوق دوره';
  static const String userExceptionsIntro = 'الدور أساس الصلاحيات، وفوقه هنا استثناءات خاصة بيدك حصراً: «منح» يظهر ما ليس بدوره، و«منع» يخفي ما هو فيه، و«مثل دوره» يتبع الدور أياً كان — والمنع أقوى من المنح عند التعارض.';
  static const String userExceptionsStateInherit = 'مثل دوره';
  static const String userExceptionsStateGrant = 'منح';
  static const String userExceptionsStateDeny = 'منع';
  static const String userExceptionsUnitsSection = 'الوحدات العشرون';
  static const String userExceptionsGatesSection = 'البوابات الفرعية';
  static const String userExceptionsActionsHint = 'أفعال الوحدة (تدرج الإجراء) — تُفتح بسهم بجانب الوحدة بحوار الأذونات.';
  static const String userExceptionsSaveAction = 'حفظ الاستثناءات';
  static const String userExceptionsSaved = 'حُفظت استثناءاته — تُحسب لحظة دخوله القادم';
  static const String userExceptionsLoadFailed = 'تعذّرت قراءة الاستثناءات — أعد فتح الشاشة ثم جرّب من جديد.';
  static const String userExceptionsStarNote = 'كامل الوحدات لا يُقيَّد بمنع أبداً — حارس الاستعادة لا يُنقض.';
  static const String userExceptionsSelfNote = 'استثناءاتك أنت بيد من سواك — لا تُعدَّل بيدها أبداً.';
  static const String rolesActionsArrowHint = 'أفعال الوحدة';
  static const String rolesActionsFullNote = 'بلا تحديد = كل الأفعال (العرف القائم لكل الأدوار).';
  static const String dq1130Title = 'فعل ناقص بالصلاحية';
  static const String dq1130Guidance = 'دور الجلسة يملك الوحدة لكن فعلاً من أفعالها خارج مدرجته أو ممنوع باستثناء فوقه. عدّل تدرج الأفعال بحوار الأذونات أو الاستثناء بيد المدير.';
  static const String dq1131Title = 'لا يعدّل أحد صلاحياته بيده';
  static const String dq1131Guidance = 'استثناءات المستخدم لا تُضبط بيده هو — ولو كان المدير نفسه. اطلبها من سواك ممن يملك وحدة الأدوار.';
  static const String dq1132Title = 'كامل الوحدات لا يُقيَّد';
  static const String dq1132Guidance = 'صاحب النجمة (كامل الوحدات) لا يُقيَّد بمنع أبداً كي لا يضيع آخر مدير — حارس الاستعادة لا يُنقض. المنح عليه بلا أثر والكامل كما هو.';
  // ── س410 (ج-3 — سقف الاعتماد ونطاقا البيانات) ──
  static const String rolesApprovalLimitLabel = 'سقف الاعتماد';
  static const String rolesApprovalLimitHint = 'اتركه فارغاً فلا سقف (العرف القائم). المبلغ فوق سقف دوره يُرفض ترحيله فيعلق للاعتماد بيد أعلى — والصفر صانع-مدقق صرف: كل ترحيله بيد ثانٍ.';
  static const String scopeUsersTitle = 'نطاق من يراه';
  static const String scopeUsersIntro = 'اختر من يرى هذا البند حصراً — لا اختيار فالجميع يرونه. جلستك أنت مخفاة من القائمة: لا أحد يضبط نطاقه بيده.';
  static const String scopeSaveAction = 'حفظ النطاق';
  static const String scopeSaved = 'حُفظ النطاق';
  static const String scopeLoadFailed = 'تعذّرت قراءة النطاق — أعد فتح الشاشة ثم جرّب من جديد.';
  static const String dq1133Title = 'فوق سقف الاعتماد';
  static const String dq1133Guidance = 'مبلغ المستند فوق سقف اعتماد دورك فيُرحَّل بيد أعلى سقفاً أو بلا سقف. المسودة باقية ينتظر من يعتمدها — أو ارفع سقف دورك من شاشة الصلاحيات.';
  static const String dq1134Title = 'مستودع خارج نطاقك';
  static const String dq1134Guidance = 'هذا المستودع خارج مستودعاتك المسموحة لك — راجع نطاقك مع من يملك وحدة الأدوار.';
  static const String dq1135Title = 'طرف خارج نطاقك';
  static const String dq1135Guidance = 'هذا الطرف خارج أطرافك المسموحة لك — راجع نطاقك مع من يملك وحدة الأدوار.';
  /// س487 (BC-1 — موجة النسخ من مراجعة 0.311).
  static const String dq1136Title = 'قفل النسخ غير مقروء';
  static const String dq1136Guidance = 'تعذّر قراءة قفل النسخ من خزنة الجهاز فانخفضت النسخ المجدولة إلى مفتاح البرنامج — راجع خزنة جهازك (الإعدادات ثم البيانات والأمان).';
  static const String dq1137Title = 'مواد الخزنة غير مقروءة';
  static const String dq1137Guidance = 'تعذّرت قراءة مواد خزنة النسخ من خزنة الجهاز فانخفضت النسخ المجدولة إلى مفتاح البرنامج — راجع خزنة جهازك.';
  // س490 (MN-2/MN-1 — الأداء والتجربة): الرمزان الجديدان أعلاه.
  static const String dq1138Title = 'مركز النسخ لم يبدأ';
  static const String dq1138Guidance = 'فشل تشغيل مركز النسخ التلقائي عند الإقلاع فلا تُؤخذ نسخ تلقائية حتى إعادة تشغيل البرنامج — أعد المحاولة أو أنشئ نسخة يدوية من الإعدادات.';
  static const String dq1139Title = 'مفتاح الصور متعذر';
  static const String dq1139Guidance = 'تعذر تحميل مفتاح تشفير الصور من خزنة الجهاز فأكمل البرنامج الافتتاح بلا صور لهذه الجلسة — أعد تشغيل البرنامج أو راجع خزنة جهازك.';
  // س491 (أولوية البيانات): رمزا النسخ والاسترجاع.
  static const String dq1140Title = 'نسخة بلا صور';
  static const String dq1140Guidance = 'تعذّر ضم صور الأصناف فأُنشئت النسخة ببياناتها حصراً — البيانات محفوظة سليمة، وحاول الصور بإنشاء نسخة يدوية تضمها لاحقاً.';
  static const String dq1141Title = 'بيانات بلا صور';
  static const String dq1141Guidance = 'استُرجعت البيانات بنجاح وتعذّر شأن الصور (جمعها أو استبدالها) — راجع رسالة الإفصاح وملف الصور القائم، ويمكن إعادة المحاولة بإنشاء نسخة تضمها.';
  static const String restoreImagesIssueNote = 'تنبيه: البيانات استُرجعت سليمة — وتعذّر شأن الصور:';
  static const String backupImagesIssueNote = 'تنبيه: النسخة أُنشئت ببياناتها — وتعذّر ضم الصور:';
  static String backupsImagesIssueOf(Object? p1) => 'تعذر ضم الصور — النسخة بيانات حصراً: $p1';
  static String backupCenterImagesIssueOf(Object? p1) => 'تعذر ضم الصور فالنسخة بيانات حصراً: $p1';
  static const String mainBackupCenterFailed = 'فشل تشغيل مركز النسخ التلقائي عند الإقلاع — لا نسخ تلقائية حتى إعادة التشغيل: ';
  static const String mainImagesKeyFailed = 'تعذر مفتاح تشفير الصور من خزنة الجهاز — أكمل الافتتاح بلا صور لهذه الجلسة: ';
  static const String clipboardSensitiveCopied = 'نُسخ — يُمسح من الحافظة تلقائياً بعد دقيقة';
  static const String remindersCenterDownTitle = 'تعذر تشغيل مركز النسخ';
  static const String remindersCenterDownBody = 'فشل بدء مركز النسخ عند الإقلاع فلا تُؤخذ نسخ تلقائية حتى إعادة تشغيل البرنامج — الفشل مسجل برمز DQ بالسجل.';
  static const String gateErrorStageLabel = 'المرحلة التي توقف عندها الافتتاح:';
}
