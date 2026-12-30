part of 'invoices_screen.dart';

// جزء من هذه المكتبة (invoices_screen.dart — قُسِّم نقلًا حرفياً بالخطوة 8-ب):
// مساعدات عملة الرسائل، وبناء طباعة الفواتير، ومساعدات صور الصنف وحالة سطر الاستلام.
// تاريخ القرارات والتجارب بسجل العمل.


/// ن-78 (م10): لسان عملة لرسائل المدقق من صفوف العملات —
/// بالمعرف أو بالكود الظاهر (أرشيف القائمة يحمل الكود حصراً)،
/// والغائب بلا لسان فتبقى الأرقام خاماً صادقة.
MessageCurrency? _messageCurrencyById(List<CurrencyRow> rows, int id) {
  for (final c in rows) {
    if (c.id == id) {
      return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
    }
  }
  return null;
}

MessageCurrency? _archiveMessageCurrency(
    List<CurrencyRow> rows, String code) {
  for (final c in rows) {
    if (c.code == code) {
      return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
    }
  }
  return null;
}

MessageCurrency? _baseOf(List<CurrencyRow> rows) {
  for (final c in rows) {
    if (c.isBase) {
      return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
    }
  }
  return null;
}

/// قراءة بايتات صورة صنف للمطبوع — والغائب null فيعرض النائب البصري.
/// (س-127.)
Future<Uint8List?> loadItemImageBytes(String? relativePath) async {
  final abs = ItemImagesStore.resolve(relativePath);
  if (abs == null || !File(abs).existsSync()) return null;
  try {
    return await File(abs).readAsBytes();
  } catch (_) {
    return null; // فاسد لا يكسر الطباعة أبداً — النائب مكانه
  }
}

/// عائلة نوع الفاتورة (D-251) — البيع ومردوده مبيعات، والشراء ومردوده
/// مشتريات: العائلة هوية السجل لا اتجاهه المحاسبي.
DiqqahDocFamily invoiceKindFamily(InvoiceKind kind) => switch (kind) {
      InvoiceKind.sale || InvoiceKind.saleReturn => DiqqahDocFamily.sales,
      _ => DiqqahDocFamily.purchases,
    };

/// زوق نوع الفاتورة من عائلة الوثيقة: الانتماء للعائلة والعود للمخطط —
/// البيع ومردوده زيتونيان (المردود مخطط) والشراء ومردوده طينيان —
/// فالأحمر/الأخضر خرجا من هوية الوثائق إلى الخلايا المالية الصغيرة
/// حصراً. (س186/D-251 وdocs/20 §1.)
DiqqahLane invoiceKindLane(BuildContext context, InvoiceKind kind) {
  return diqqahFamilyLane(context, invoiceKindFamily(kind),
      outlined: kind.isReturn);
}

/// أيقونة كل نوع — البيع ورقته والشراء عربة والمردودان سهم الرجوع بجهتيهما.
IconData invoiceKindIcon(InvoiceKind kind) => switch (kind) {
      InvoiceKind.sale => Icons.receipt_outlined,
      InvoiceKind.purchase => Icons.shopping_cart_outlined,
      InvoiceKind.saleReturn => Icons.redo_outlined,
      InvoiceKind.purchaseReturn => Icons.undo_outlined,
    };

/// أيقونة رقائق فلتر النوع بورقة القُمع: للأنواع أيقونتها القائمة،
/// ولجهتي المبيعات والمشتريات سهم خروج القيم ودخولها، وللكل لانهائية
/// القياسية (رقائق أيقونة+لسان حرفاً). (س250/D-273.)
IconData invoiceKindFilterIcon(String? value) => switch (value) {
      null => Icons.all_inclusive_outlined,
      kSideFilterSales => Icons.north_east_outlined,
      kSideFilterPurchases => Icons.south_west_outlined,
      _ => invoiceKindIcon(InvoiceKind.fromStorage(value)),
    };

/// لسان حالة سطر الاستلام بتفاصيل الفاتورة: لسان البيع المعتمد باقٍ
/// حرفاً والأنواع الأخرى بلسان الاستلام لا التسليم — لكل الأنواع
/// بمفتاح واحد. (الدفعة 21/F-168.)
String receiptLineStatusFor(InvoiceKind kind, bool delivered) => delivered
    ? S.receivedLabel
    : kind == InvoiceKind.sale
        ? S.awaitingDelivery
        : S.awaitingReceipt;

/// بناء قسيمة الفاتورة — النقطة الواحدة لكل مسارات إخراجها (زر
/// التفاصيل النصي وزر القائمة السريع والمشاركة) فلا يختلف مطبوع عن
/// مطبوع. البيانات تُجلب من القاعدة حصراً، والصور بمفتاحها المفعّل،
/// وعمود «مستلم» بسطره خلاصته «مستلم X من Y» لكل الأنواع — عِلماً
/// توضيحياً للزبون لا يمس أرقام الفاتورة، ولسانه كلمات لا رموز (خط
/// الطباعة المدمج لا يعرض ✓ أصلاً). (س-133/س-140/F-168/D-127.)
Future<Uint8List> buildInvoicePrintoutBytes(
  DiqqahDatabase db,
  int invoiceId, {
  bool warehouseCopy = false,
  String? sizeOverride,
  bool? landscapeOverride,
}) async {
  final invoice = await db.invoiceById(invoiceId);
  if (invoice == null) {
    throw StateError(S.noInvoiceWithId);
  }
  final lines = await db.invoiceLines(invoiceId);
  final items = await db.select(db.items).get();
  final itemById = {for (final item in items) item.id: item};
  // س-148/D-138 (دفعة 14): أسماء الوحدات — الخلاصة «بالواحدة».
  final units = await db.select(db.units).get();
  final unitNameById = {for (final u in units) u.id: u.name};
  // س-10 (الدفعة 30): أسماء مستويات التعبئة — الخلاصة «بالواحدة»
  // بوحدة اللقطة لكل سطر.
  final groupLevels = await db.select(db.unitGroupLevels).get();
  final levelNameById = {for (final l in groupLevels) l.id: l.name};
  final kind = InvoiceKind.fromStorage(invoice.kind);
  final isSale = kind == InvoiceKind.sale;

  // س459 (الفواتير على النواة — الوحدة الثامنة): خانتا عملتي المستند
  // والأساس لبيت المال — تُقرآن هنا مرة فالقسيمة بأسرها بلسان الإنسان
  // (عين هجرة الأوامر والعروض بس380).
  final allCurrencies = await db.currenciesOf();
  var docMinorUnits = 2;
  var baseMinorUnits = 2;
  for (final c in allCurrencies) {
    if (c.id == invoice.currencyId) docMinorUnits = c.minorUnits;
    if (c.id == 1) baseMinorUnits = c.minorUnits;
  }

  // القالب يقرر ما يظهر بالورقة: أعلام التفضيلات والقياس والاتجاه
  // (مع تجاوز لحظي بنافذة النسختين). ونسخة أمين المستودع قالب
  // كمّي مشتق لا محفوظ: صنف وكمية ومجموع بوحدته بلا أسعار ولا
  // تفقيط — بخانتَي توقيع ومعرفات المصدر (مرجعة لفاتورة الأم)
  // وعنوانه «بلا أسعار». (س119/D-101.)
  final showDelivered =
      templateFlagForKind(kind, PrintTemplateFlag.delivered);
  final showNotesFlag =
      templateFlagForKind(kind, PrintTemplateFlag.deliveryNotes);
  final showTafqit = templateFlagForKind(kind, PrintTemplateFlag.tafqit);
  // س162 (الشطر الثاني D-103/م-45): أوزان أعمدة النوع — وحرس الطول
  // عند النداء (طول الأوزان يجب أن يطابق أعمدة القسيمة الفعلية).
  final tplWeights = columnWeightsForKind(kind);

  // عمود «ملاحظة» بقسيمة البيع حصراً حين وُجدت ملاحظة على أسطر غير مستلمة —
  // فلا عمود فارغ يعمّم الضجيج — وتحت رأي قالب النوع أيضاً (فواتير البيع
  // حصراً وحين وُجدت ملاحظة أصلاً). (س-153/D-151/س119.)
  final hasDeliveryNotes = showNotesFlag &&
      isSale &&
      lines.any((l) =>
          l.deliveryNote != null && l.deliveryNote!.trim().isNotEmpty);

  // الصور بمفتاحها المستقل (س-127/D-123) — الافتراضي معطل فلا قراءة ملفات.
  List<Uint8List?>? rowImages;
  List<String>? rowLetters;
  if (printImagesForKind(kind)) {
    rowImages = [
      for (final line in lines)
        await loadItemImageBytes(itemById[line.itemId]?.imageFile),
    ];
    rowLetters = [
      for (final line in lines)
        itemById[line.itemId]?.name ?? S.itemWithNumber(line.itemId),
    ];
  }

  // عمود «مستلم»: «سُلِّم» للمحدد بفواتير البيع ولسان الاستلام
  // للأنواع الأخرى، وسطر الخلاصة تحت الجدول بكل الأنواع — وعمود
  // «ملاحظة» بقسيمة البيع حصراً حين وُجدت ملاحظة تسليم.
  // (س-140/D-134/س-153/D-151.)
  final columns = <String>[
    S.itemLabel,
    S.quantityLabel,
    S.unitPriceLabel,
    // س50/5 (س-161/D-159 دفعة 17): «المبلغ» — عرف البرمجيات
    // الشهيرة لعمود مبلغ السطر، و«الإجمالي» باق للتذييل كله.
    S.amountLabel,
    // الدفعة 21 (F-168): «مستلم» بكل الأنواع بعد تعميم العلم —
    // وس119: بإمكان قالب النوع إخفاؤه من الإعدادات.
    if (showDelivered) S.receivedLabel,
    if (hasDeliveryNotes) S.noteLabel,
  ];
  final rows = [
    for (final line in lines)
      [
        itemById[line.itemId]?.name ?? S.itemWithNumber(line.itemId),
        // س-10 (الدفعة 30): الكمية بوحدة الاختيار — والسعر لوحتها فلا
        // يُعرض بالأساسية رقمٌ لا يلتقي سعرُه (وبالأساسية مطابق القائم).
        '${line.qty}',
        formatMoneyMinor(line.unitPriceMinor, docMinorUnits),
        formatMoneyMinor(line.lineTotalDocMinor, docMinorUnits),
        if (showDelivered)
          line.delivered
              ? (isSale ? S.deliveredShort : S.receivedLabel)
              : (isSale ? S.awaitingDelivery : S.awaitingReceipt),
        if (hasDeliveryNotes) line.deliveryNote ?? '—',
      ],
  ];
  String? summary;
  // الدفعة 21 (F-168): سطر خلاصة «مستلم X من Y» بكل الأنواع بعد
  // تعميم العلم — وس119: بإمكان قالب النوع إخفاءه مع عموده.
  if (lines.isNotEmpty && showDelivered) {
    // الافتراضي «مجموع الكميات بالواحدة» بقاعدة الوحدة الموثقة — والقسيمة
    // المطبوعة على الافتراضي دائماً (القائمة المنسدلة عرضُ شاشة لا سياسة
    // مطبوع). (س-148/D-138.)
    final totalQty = quantitiesByUnit([
      for (final l in lines)
        (
          l.qty,
          l.unitLevelId == null
              ? (unitNameById[l.unitId] ?? '')
              : (levelNameById[l.unitLevelId] ?? '')
        ),
    ]);
    final deliveredQty = quantitiesByUnit([
      for (final l in lines)
        if (l.delivered)
          (
            l.qty,
            l.unitLevelId == null
                ? (unitNameById[l.unitId] ?? '')
                : (levelNameById[l.unitLevelId] ?? '')
          ),
    ]);
    summary = invoiceDeliverySummary(
      deliveredLines: lines.where((l) => l.delivered).length,
      totalLines: lines.length,
      deliveredQtyByUnit: deliveredQty,
      totalQtyByUnit: totalQty,
      basis: DeliveryBasis.quantities,
    );
  }

  // س-149/D-139: عملة المستند من جدولها — التفقيط باسمها وصيغها.
  final currencies = allCurrencies;
  Map<String, dynamic>? currencyFields;
  String baseCode = 'SYP';
  for (final c in currencies) {
    if (c.id == invoice.currencyId) {
      currencyFields = {
        'code': c.code,
        'name': c.name,
        'minorUnits': c.minorUnits,
      };
    }
    if (c.id == 1) baseCode = c.code;
  }
  // الرمز مكان اللفظ («بالأساسية تُستبدل برمز العملة — ل.س تُكتب مباشرة أو $»)
  // — الرمز من جدول العملات لا لفظ ثابت، والغريب الكود يبقى كوده حرفاً.
  // (س-158/D-156/دفعة 17/س50/6.)
  final docSymbol = currencySymbol(currencyFields?['code'] as String?);
  final docSuffix = docSymbol.isEmpty ? S.inDocumentCurrency : docSymbol;
  final baseSymbol = currencySymbol(baseCode);
  // المدفوع من محرك المطابقة ذاته — فواتير السندات المرحّلة بوحدات المستند
  // («في الخاتمة تكتب الدفعة والباقي»). (س-156/D-154/دفعة 17/س50/4.)
  final covered = await db.invoiceCoveredDocMinor(invoiceId);

  // نسخة أمين المستودع: قالب كمّي مشتق لا محفوظ — بلا أسعار ولا
  // مجاميع قيمية ولا تفقيط ولا «مستلم»، ومجموع الكميات بوحداته
  // (جمع وحدات مختلفة ممنوع) وخانتا توقيع ومعرفات المصدر
  // بالترويسة. (س119.)
  if (warehouseCopy) {
    String? partyName;
    if (invoice.partyId != null) {
      final parties = await db.select(db.parties).get();
      for (final party in parties) {
        if (party.id == invoice.partyId) partyName = party.name;
      }
    }
    String unitNameOf(line) => line.unitLevelId == null
        ? (unitNameById[line.unitId] ?? '')
        : (levelNameById[line.unitLevelId] ?? '');
    final totals = quantitiesByUnit([
      for (final l in lines) (l.qty, unitNameOf(l)),
    ]);
    final totalsText = [
      for (final e in totals.entries) '${e.value} ${e.key}',
    ].join(' · ');
    return buildDocumentPdf(
      db: db,
      title: S.deliveryNoteKeeperCopyTitle,
      headerPairs: [
        (S.documentLabel, invoiceDisplayLabelOf(invoice)),
        (S.dateLabel, printDateLine(invoice.invoiceDate)),
        (S.partyLabel, partyName ?? '—'),
        if (invoice.narration != null && invoice.narration!.isNotEmpty)
          (S.descriptionLabel, invoice.narration!),
      ],
      columns:  [S.itemNumberLabel, S.itemNameLabel, S.quantityLabel],
      rows: [
        for (final line in lines)
          [
            (itemById[line.itemId]?.sku ?? '').isEmpty
                ? '—'
                : itemById[line.itemId]!.sku,
            itemById[line.itemId]?.name ?? S.itemWithNumber(line.itemId),
            '${line.qty} ${unitNameOf(line)}'.trim(),
          ],
      ],
      rowLeadingImages: rowImages,
      rowPlaceholderLetters: rowLetters,
      footerPairs: [
        (S.totalQuantities, totalsText.isEmpty ? '0' : totalsText),
        (S.delivererLabel, '................'),
        (S.receiverLabel, '................'),
      ],
      format: resolvePageFormat(
        docKind: 'invoice',
        sizeOverride: sizeOverride ?? templateSizeForKind(kind),
        landscapeOverride:
            landscapeOverride ?? templateLandscapeForKind(kind),
      ),
    );
  }

  return buildDocumentPdf(
    db: db,
    title: invoiceDisplayLabelOf(invoice),
    headerPairs: [
      (S.dateLabel, displayDate(invoice.invoiceDate)),
      // السداد بالتصنيف المعتمد عند الإدخال (النقدي بصندوقه والآجل
      // بطرفه) — والمسودة تُنادى بمسودتها كي لا تُباع ورقة غير
      // مرحّلة بلا إنذار. (س-156/D-154/س50.)
      (S.paymentLabel, invoice.cashBoxId != null ? S.cashLabel : S.onAccountLabel),
      if (invoice.state == 'draft') (S.statusLabel, S.draftLabel),
      if (invoice.narration != null && invoice.narration!.isNotEmpty)
        (S.descriptionLabel, invoice.narration!),
    ],
    columns: columns,
    rows: rows,
    rowLeadingImages: rowImages,
    rowPlaceholderLetters: rowLetters,
    summaryText: summary,
    footerPairs: [
      // س304 (الموجة 6 الدفعة 3/ب — D-314): ضريبة المستند بجملته —
      // سطر فوق الإجمالي وبلا ضريبة يخفى فالقسيمة كالقائم حرفاً.
      if (invoice.taxDocMinor != 0)
        (
          S.taxLabel,
          '${formatMoneyMinor(invoice.taxDocMinor, docMinorUnits)} $docSuffix',
        ),
      (
        S.totalLabel,
        '${formatMoneyMinor(invoice.totalDocMinor, docMinorUnits)} $docSuffix',
      ),
      // المكافئ بغير عملة الأساس حصراً — بعملة الأساس كان يكرر سطر الإجمالي
      // بلا فائدة («لا بأس»)، وتسميته برمز الأساس لا بلفظ «المكافئ الأساسي».
      // (س-159/D-157/دفعة 17/س50/7.)
      if (invoice.currencyId != 1)
        (
          S.equivalentIn(baseSymbol),
          formatMoneyMinor(invoice.totalBaseMinor, baseMinorUnits),
        ),
      // س-156/D-154: المدفوع والباقي بقراءة المحرك — وبرمز العملة.
      (
        S.paidLabel,
        '${formatMoneyMinor(covered, docMinorUnits)} $docSuffix',
      ),
      (
        S.remainingLabel,
        '${formatMoneyMinor(invoice.totalDocMinor - covered, docMinorUnits)} $docSuffix',
      ),
    ],
    // التفقيط سطراً مستقلاً بلا تسمية («فقط ... لا غير» يقف وحده) —
    // وسقوط عملة الجدول يسقط السطر سكوتاً، وبإمكان قالب النوع
    // إخفاؤه من الإعدادات. (س-160/D-158/س50/س119.)
    standoutLine: !showTafqit
        ? null
        : currencyFields == null
            ? null
            : tafqitAmountWords(
                totalMinor: invoice.totalDocMinor,
                currency: tafqitCurrencyFor(
                  code: currencyFields['code'] as String,
                  name: currencyFields['name'] as String,
                  minorUnits: currencyFields['minorUnits'] as int,
                ),
              ),
    // س119: القياس والاتجاه من قالب النوع — الافتراضي a5 طولي
    // مطابق القائم حرفاً، والتجاوز اللحظي من نافذة النسختين.
    format: resolvePageFormat(
      docKind: 'invoice',
      sizeOverride: sizeOverride ?? templateSizeForKind(kind),
      landscapeOverride:
          landscapeOverride ?? templateLandscapeForKind(kind),
    ),
    // أوزان الأعمدة والنصان الحرّان من قالب النوع — والأوزان لا
    // تُطبق إلا بطولها مطابقاً أعمدة القسيمة الفعلية (وإلا المتساوي
    // حرفاً)، والنص الفراغ لا يطبع شيئاً. (س162/D-103/م-45.)
    columnWeights: (tplWeights != null && tplWeights.length == columns.length)
        ? tplWeights
        : null,
    freeHeaderText: freeHeaderTextForKind(kind),
    freeFooterText: freeFooterTextForKind(kind),
  );
}
