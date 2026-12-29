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

/// قراءة بايتات صورة صنف للمطبوع — المسار النسبي مع جذر المجلد، والغائب
/// null فتعرض الصورة النائب البصري (س-127: بلا صورة يعرض النائب).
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

/// زوق نوع الفاتورة من **عائلة الوثيقة** (D-251 — نسخ خريطة س186:
/// الهوى اتجاهُ محاسبة والعبءُ عودةٌ): الانتماء للعائلة والعودُ للمخطط —
/// البيع ومردوده زيتونيان (المردود مخطط)، والشراء ومردوده طينيان
/// (المردود مخطط) — فالأحمر/الأخضر خرجا من هوية الوثائق إلى الخلايا
/// المالية الصغيرة حصراً (الوثيقة التصميمية docs/20 §1).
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

/// D-273 (س250): أيقونة رقائق فلتر النوع بورقة القُمع — للأنواع
/// أيقونتها القائمة، ولجهتي المبيعات والمشتريات سهم خروج القيم
/// ودخولها، وللكل لانهاية القياسية (رقائق أيقونة+لسان حرفاً).
IconData invoiceKindFilterIcon(String? value) => switch (value) {
      null => Icons.all_inclusive_outlined,
      kSideFilterSales => Icons.north_east_outlined,
      kSideFilterPurchases => Icons.south_west_outlined,
      _ => invoiceKindIcon(InvoiceKind.fromStorage(value)),
    };

/// لسان حالة سطر الاستلام بتفاصيل الفاتورة (الدفعة 21/F-168 — تعميم
/// مربع «مستلم» D-131 على كل الأنواع بكلمة المالك): لسان البيع المعتمد
/// باقٍ حرفاً والأنواع الأخرى بلسان الاستلام لا التسليم.
String receiptLineStatusFor(InvoiceKind kind, bool delivered) => delivered
    ? S.receivedLabel
    : kind == InvoiceKind.sale
        ? S.awaitingDelivery
        : S.awaitingReceipt;

/// بناء قسيمة الفاتورة — نقطة واحدة لكل مسارات إخراج الفاتورة (س-133/
/// D-127، دفعة 11): زر التفاصيل النصي وزر القائمة السريع والمشاركة كلها
/// تستدعيها فلا يختلف مطبوع عن مطبوع. البيانات تُجلب هنا حصراً من
/// القاعدة، والصور بمفتاحها المفعّل (D-123)، وعمود «مستلم» بسطر
/// خلاصته «مستلم X من Y» — كان بقسيمة البيع حصراً (س-140/D-134 دفعة
/// 12) فعّم لكل الأنواع بالدفعة 21 (F-168) مع تعميم العلم بكلمة
/// المالك —
/// عِلماً توضيحياً للزبون لا يمس أرقام الفاتورة بحال. لسان العمود
/// كلمات لا رموز: خط الطباعة المدمج لا يحمل رسمة الصحّ ✓ فما كان
/// ليعرضها — و«سُلِّم» أوضح للزبون من رمز أصلاً.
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

  // س119 (قوالب الطباعة ونسخة أمين المستودع — بكلمة المالك): القالب
  // يقرر ما يظهر بالورقة لا ما يُحسب — وأعلام الظهور من تفضيلات النوع
  // والغائب كلها ظاهر مطابقاً السلوك القائم حرفاً (حارس انحدار)،
  // والقياس والاتجاه من قالب النوع مع تجاوز لحظي بنافذة النسختين
  // (التحويل الحر D-101). ونسخة أمين المستودع قالب كمّي مشتق لا
  // محفوظ: رقم الصنف واسمه والكمية بلا أسعار ولا مجاميع قيمية ولا تفقيط —
  // بمجموع الكميات بوحداته (جمع وحدات مختلفة ممنوع) وخانتَي توقيع
  // ومعرفات المصدر (المستند والتاريخ والطرف) فهي مرجعة لفاتورة الأم
  // لا مستند يتيم — وعنوانها يميزها «بلا أسعار» كي لا تدور بين
  // الأيدي وثيقة سعرية (عرف Packing Slip: Odoo وQuickBooks وTryton).
  final showDelivered =
      templateFlagForKind(kind, PrintTemplateFlag.delivered);
  final showNotesFlag =
      templateFlagForKind(kind, PrintTemplateFlag.deliveryNotes);
  final showTafqit = templateFlagForKind(kind, PrintTemplateFlag.tafqit);
  // س162 (الشطر الثاني D-103/م-45): أوزان أعمدة النوع — وحرس الطول
  // عند النداء (طول الأوزان يجب أن يطابق أعمدة القسيمة الفعلية).
  final tplWeights = columnWeightsForKind(kind);

  // س-153/D-151 (دفعة 15): عمود «ملاحظة» بقسيمة البيع حصراً حين
  // وُجدت ملاحظة على أسطر غير مستلمة — فلا عمود فارغ يعمّم الضجيج.
  // س119: عمود «ملاحظة» تحت رأي قالب النوع أيضاً — واللسان القائم
  // باقٍ (فواتير البيع حصراً وحين وُجدت ملاحظة أصلاً).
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

  // س-140/D-134: عمود «مستلم» — «سُلِّم» للمحدد بفواتير البيع
  // ولسان الاستلام للأنواع الأخرى (تعميم الدفعة 21/F-168)، وسطر
  // الخلاصة تحت الجدول بكل الأنواع.
  // س-153/D-151 (دفعة 15): وعمود «ملاحظة» بقسيمة البيع حصراً حين
  // وُجدت ملاحظة تسليم على أسطرها — فلا عمود فارغ يعمّم الضجيج.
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
        formatMinorAmount(line.unitPriceMinor),
        formatMinorAmount(line.lineTotalDocMinor),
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
    // س-148/D-138: الافتراضي «مجموع الكميات بالواحدة» بقاعدة الوحدة
    // الموثقة — والقسيمة المطبوعة على الافتراضي دائماً (القائمة
    // المنسدلة عرضُ شاشة لا سياسة مطبوع).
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
  final currencies = await db.currenciesOf();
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
  // س-158/D-156 (دفعة 17): الرمز مكان اللفظ (س50/6 بلفظ المالك:
  // «بالأساسية تُستبدل برمز العملة — ل.س تُكتب مباشرة أو $») — الرمز
  // من جدول العملات لا لفظ ثابت، والغريب الكود يبقى كوده حرفاً.
  final docSymbol = currencySymbol(currencyFields?['code'] as String?);
  final docSuffix = docSymbol.isEmpty ? S.inDocumentCurrency : docSymbol;
  final baseSymbol = currencySymbol(baseCode);
  // س-156/D-154 (دفعة 17): المدفوع من محرك المطابقة ذاته — فواتير
  // السندات المرحّلة بوحدات المستند (س50/4 بلفظ المالك:
  // «في الخاتمة تكتب الدفعة والباقي»).
  final covered = await db.invoiceCoveredDocMinor(invoiceId);

  // ── س119: نسخة أمين المستودع — قالب كمّي مشتق لا محفوظ ──
  // بلا أسعار ولا مجاميع قيمية ولا تفقيط ولا سطر «مستلم» — الصنف
  // والكمية بوحدتها ومجموع الكميات بوحداته (quantitiesByUnit — جمع
  // وحدات مختلفة ممنوع)، وخانتَي التوقيع، ومعرفات المصدر بالترويسة
  // (المستند والتاريخ والطرف) فهي مرجعة لفاتورة الأم.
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
      // س-156/D-154: لسان المالك — «نحن صنفنا الفواتير نقدية وذمة
      // فلتكتب كذلك» (س50/4): السداد بالتصنيف المعتمد عند الإدخال
      // (النقدي بصندوقه والآجل بطرفه — لا صندوق ولا طرف مرفوضان
      // بالمحرك)، والمسودة تُنادى بمسودتها كي لا تُباع ورقة غير
      // مرحّلة بلا إنذار.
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
          '${formatMinorAmount(invoice.taxDocMinor)} $docSuffix',
        ),
      (
        S.totalLabel,
        '${formatMinorAmount(invoice.totalDocMinor)} $docSuffix',
      ),
      // س-159/D-157 (دفعة 17): المكافئ بغير عملة الأساس حصراً — بعملة
      // الأساس كان يكرر سطر الإجمالي بلا فائدة (س50/7 «لا بأس»)،
      // وتسميته برمز الأساس لا بلفظ «المكافئ الأساسي».
      if (invoice.currencyId != 1)
        (
          S.equivalentIn(baseSymbol),
          formatMinorAmount(invoice.totalBaseMinor),
        ),
      // س-156/D-154: المدفوع والباقي بقراءة المحرك — وبرمز العملة.
      (
        S.paidLabel,
        '${formatMinorAmount(covered)} $docSuffix',
      ),
      (
        S.remainingLabel,
        '${formatMinorAmount(invoice.totalDocMinor - covered)} $docSuffix',
      ),
    ],
    // س-160/D-158 (دفعة 17): التفقيط سطراً مستقلاً بلا تسمية — عرف
    // الشيكات وفواتير البرمجيات العربية (س50/8 «تمام»): «فقط ...
    // لا غير» يقف وحده لا يسبقه لفظ يضاعف الكلام. وسقوط العملة من
    // الجدول يسقط السطر سكوتاً لا بلفظ مفبرك (عهد س-149 باقٍ) —
    // وس119: بإمكان قالب النوع إخفاء السطر من الإعدادات.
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
    // س162 (الشطر الثاني D-103/م-45): أوزان الأعمدة والنصان الحرّان
    // من قالب النوع — وحرس الطول: الأوزان لا تُطبق إلا بطولها مطابقاً
    // أعمدة القسيمة الفعلية (تغير الأعلام أو غياب الملاحظات يعيدها
    // للمتساوي حرفاً)، والنص الفراغ لا يطبع شيئاً. ونسخة أمين
    // المستودع قالب كمّي ثابت لا تدخلها الأوزان ولا النصوص الحرة.
    columnWeights: (tplWeights != null && tplWeights.length == columns.length)
        ? tplWeights
        : null,
    freeHeaderText: freeHeaderTextForKind(kind),
    freeFooterText: freeFooterTextForKind(kind),
  );
}
