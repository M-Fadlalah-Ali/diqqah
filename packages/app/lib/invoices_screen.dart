import 'dart:async' show Timer;
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'item_images.dart';
import 'app_theme.dart';
import 'adaptive.dart';
// D-255 (الموجة 5 س299): شل سطح المكتب المزدوج — Master-Detail.
import 'desktop_shell.dart';
import 'dq_log.dart';
import 'doc_labels.dart';
import 'print_copies.dart';
import 'print_image_prefs.dart';
import 'print_service.dart';
import 'share_flow.dart';
import 'input_formatters.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'drilldown.dart' show showItemSheet;
import 'session.dart';
import 'tafqit.dart';
import 'delivery_summary.dart';
import 'doc_bar.dart';
import 'currency_display.dart';
import 'date_picker.dart';
import 'context_menu.dart';
import 'cost_mechanism_display.dart';
import 'hijri_display.dart';
import 'list_display.dart';
import 'empty_state.dart';
import 'filter_sheet.dart';
import 'form_guard.dart';
import 'form_feedback.dart';
import 'item_search_field.dart';
import 'party_search_field.dart';
// D-299 (س275): مقرّ السحبة — إجمالي السطر وإجمالي الفاتورة يكشفان
// ربحهما المكتوم بسحبة واحدة من اليمين إلى اليسار حصراً.
import 'swipe_reveal.dart';
// D-286: بطاقتا الإضافة الفورية — الكاملتان القائمتان نفسهما.
import 'items_screen.dart' show ItemEditScreen;
import 'parties_screen.dart' show PartyEditScreen;
import 'l10n/app_strings.dart';
import 'money_field.dart' show MoneyInputFormatter;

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

/// شاشة الفواتير — دفعة (6-ج) واجهات الإدخال (س-86..س-88، D-094 معروض):
/// الوحدة مفتوحة من الهيكلية بعد اعتماد المالك لبوابة (6-ب) بلفظه
/// «اعتمدها» (س36)، والقائمة قراءة لحظية من المرحّل حصراً (لا جداول
/// تجميع — D-089)، والمدى والفلتر تحسينان للعرض لا قراراً — والمدى
/// المُدخل يُدقق قبل لمس القاعدة (D-077).
/// جهة الأرشيف (س202 — بأمر المالك «قم بتنفيذ المطلوب 1-5»): بلاطتا
/// «المبيعات»/«المشتريات» بالرئيسية تفتحان الأرشيف بجهته — البيع
/// ومردوده معاً أو الشراء ومردوده معاً — والفراغ مدخل الأرشيف المحايد
/// بكل الأنواع (مرجع الاختبارات والروابط الأخرى).
enum InvoiceArchiveSide {
  sales,
  purchases;

  /// س238 (المرحلة د-1): قيم المعرّف ثوابت ترجمة حصراً فلا تحمل S —
  /// الاسم واللسان يُحلّان وقت القراءة عبر الوكيل فيتبعان اللغة
  /// الفعالة (نقض موثق لثابت الترجمة — §79/D-241/1).

  /// اسم الجهة بلسان البلاطة — عنوان الشاشة به.
  String get title => switch (this) {
        sales => S.salesLabel,
        purchases => S.purchasesLabel,
      };

  /// لسان الجهة بورقة الإدخال.
  String get laneLabel => switch (this) {
        sales => S.salesAndReturns,
        purchases => S.purchasesAndReturns,
      };
}

/// قيمة فلتر الجهة بالمنسدل — المجموعتان المقبولتان بreport التخزين
/// حرفاً (س202)، فوراء كل منهما نوعاها معاً.
const String kSideFilterSales = 'sales';
const String kSideFilterPurchases = 'purchases';

class InvoicesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س202: الجهة المبدئية من بلاطة الرئيسية — تضبط الفلتر عند الفتح
  /// وتحوّل ورقة الإدخال إلى نوعَي الجهة حصراً، والفراغ الأرشيف المحايد.
  final InvoiceArchiveSide? initialSide;

  /// س245 (D-261 — «اليوم» الافتراض بكلمة المالك «أطلب منك تعيين اليوم
  /// ليكون الافتراضي في سجل الفواتير والطلبات وعروض الأسعار»): مدى
  /// التاريخ عند افتتاح السجل — الافتراض «اليوم» فأول قائمة تصل محكومة
  /// به، وnull الصريح يعني المدى الفارغ (القائمة الكاملة) — عقد
  /// الاختبارات التي تريد السجل كاملاً وسبيل مسح الفلاتر ذاته.
  final DiqqahRangePreset? initialDatePreset;

  const InvoicesScreen(
      {super.key,
      required this.db,
      this.initialSide,
      this.initialDatePreset = DiqqahRangePreset.today});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  /// س408 (ج-1 — كتالوق §6): أزرار الكتابة تختفي من واجهة دور
  /// القراءة فقط (الآلية المزدوجة — والمحرك يرفض الكتابة وحده):
  /// زر إنشاء هذا السطح يغيب لصاحب الدور القارئ.
  /// س409 (ج-2): وزيادة — فعل الإنشاء الفعّال (الدور + الاستثناء)
  /// تدرجه: من لا يملك إنشاء الفواتير لا يرى زره (المحرك يرفضه
  /// وحده — الآلية المزدوجة).
  late final Future<bool> _writesBlocked = loadSession(widget.db)
      .then((s) =>
          (s?.isReadOnly ?? false) ||
          !(s?.allowsAction('invoices', kInvoicesCreateKey) ?? true));


  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  /// D-273 (س250 — بكلمة المالك «إذن انقل الأيقونات إلى الشريط العلوي»
  /// وهدفه «الهدف من ذلك ضغط ما يعرض قدر الإمكان»): لقطة السذاجة الأولى
  /// — المدى والنوع كما دخل السجل — يُحاسب عليها عدّاد القُمع فلا يعدّ
  /// الافتراض («اليوم» وفلتر جهة الدخول) نشطاً ويعدّ كل انحراف عنه
  /// (العدّاد يصعد بمدى أو فلتر وينزل بالمسح إلى صفره).
  late final String _initialFrom;
  late final String _initialTo;
  late final String? _initialKind;

  /// D-273: عدسة البحث — حقل البحث يقيم مكان عنوان الشريط العلوي
  /// (الإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي) والجسم للقائمة وحده.
  bool _searchOpen = false;

  /// س210 (بحث م11 — بأمر المالك «انتقال أرشيف الفواتير للقاعدة
  /// الزمنية الموحدة مع بحث م11»): حقل البحث المكتوب ينتظر زر
  /// «عرض» بعرف D-077 (الجاهز لحظي والمكتوب بزر عرض — قرار س208
  /// الموثق)، والنمط م11 بعنوانه الدائم وأيقونته المسبقة بنمط بحث
  /// الأطراف س206 حرفاً.
  final TextEditingController _search = TextEditingController();

  /// قيمة البحث المطبّقة لحظة آخر إعادة تحميل (عرض أو اختيار جاهز)
  /// — فالعرض المطبوع والمصدّر صورة العرض ذاتها (عرف F-166).
  String _appliedQuery = '';

  /// س301 (درس جولة CI 621): حالة فراغ الصفوف التي تحكم تمكين زر
  /// مشاركة الأرشيف بالشريط العلوي — تُتَتبَّع لتُعاد بناء الشاشة إن
  /// انقلبت فقط (مرة واحدة لا حلقة).
  bool _rowsEmptyBeforeBuild = true;

  /// قيمة التخزين لنوع الفلتر — null يعني الكل.
  String? _kind;

  /// س221 — حد العرض المتدرج للقائمة (إعادة تشكيل قوائم المستندات):
  /// شحنة [kListDisplayPageSize] صفّاً ثم توسيع بضغطة، ويصفر مع كل
  /// استعلام جديد فالفلتر المنعش يبدأ من أعلى القائمة.
  int _displayLimit = kListDisplayPageSize;

  /// الدفعة 21 (F-168): قيمة فلتر الاستلام — null الكل وإلا
  /// 'undelivered' أو 'partial' أو 'received'.
  String? _receipt;

  /// س164: فلتر الحالة — null الكل وإلا 'draft' (المسودات) أو
  /// 'posted' (المرحّلة) — لسان صاحب البوابة الذي يبحث عن مسودات
  /// الآخرين (التعليق ملغى س164).
  String? _state;

  /// س235: شريط المدى الفوري الموحد — المصدر الواحد لأزرار التاريخ
  /// الخمسة وحقلي من/إلى بحرسيه (التلوين والديبونس) — والمسح الشامل
  /// يفرّغه بمفتاحه (clear) فلا تكرار تحميل.
  final GlobalKey<DiqqahInstantRangeBarState> _rangeBarKey =
      GlobalKey<DiqqahInstantRangeBarState>();

  /// س234 (المرحلة ب/3): ديبونس البحث — زر «عرض» رُفع فالكتابة
  /// تُطبَّق بتأخير قصير (نصف ثانية بلا ضغط آخر حرف).
  Timer? _applyDebounce;

  /// D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): معرف الفاتورة
  /// المختارة بلوحة التفاصيل على العريض — null قبل أول اختيار (بديل
  /// الفراغ بلسانه) والاختيار يستبدل اللوحة فوراً بلا شاشة منبثقة —
  /// وعند الحد وأدنه لا قيمة له (المسار القائم شاشةً كاملة كما كان).
  int? _desktopDetailId;

  /// س101: خيارات فلتر الحالة — الثلاثية المألوفة.
  static final List<(String?, String)> _stateChoices = [
    (null, S.allStatuses),
    ('draft', S.draftsLabel),
    ('posted', S.postedLabel),
  ];

  /// س164: جلسة صاحب الأرشيف — أصحاب بوابة «ترحيل مسودات الآخرين»
  /// يرون زر الترحيل على المسودات، والفراغ (فشل قراءة أو لا دور) لا زر
  /// — الترحيل عملٌ مال فسقوطه مغلق لا مفتوح، ومسودة صاحب اليد
  /// تُرحَّل بيده من التفاصيل بلا بوابة (فصل الأيدي).
  SessionInfo? _session;

  bool get _canPostOthers => _session?.canPostOthersInvoices ?? false;
  /// الدفعة 21 (F-168): الصفوف المعروضة حالياً — بطاقة أزرار الطباعة
  /// والتصدير في الشريط العلوي تقرؤها، فالمطبوع والمصدّر صورة العرض
  /// ذاتها (عرف F-166).
  List<InvoiceListRow>? _listRows;

  Future<List<InvoiceListRow>>? _rows;

  /// س221 (عزل النوع بأمر المالك «النوع يعرض 7 خيارات نصفها للبيع
  /// ونصفها للمشتريات دون تمييز ينبغي العزل»): خيارات النوع بجهة
  /// الأرشيف — الجهة المفتوحة لا ترى أنواع الجهة الأخرى إطلاقاً
  /// (المبيعات ببيعها ومردوده والمشتريات بشرائها ومردوده، و«الكل»
  /// فيها جهتها كلها لا القاعدة كلها)، والدخول الحيادي (سجل الفواتير)
  /// يبقى جامعاً بألسنة معلّمة بالجهة فلا خيار بلا تمييز.
  List<(String?, String)> get _kindChoices => switch (widget.initialSide) {
        InvoiceArchiveSide.sales => [
          (kSideFilterSales, S.salesAllFilter),
          (InvoiceKind.sale.storageValue, InvoiceKind.sale.label),
          (InvoiceKind.saleReturn.storageValue, InvoiceKind.saleReturn.label),
        ],
        InvoiceArchiveSide.purchases => [
          (kSideFilterPurchases, S.purchasesAllFilter),
          (InvoiceKind.purchase.storageValue, InvoiceKind.purchase.label),
          (InvoiceKind.purchaseReturn.storageValue,
              InvoiceKind.purchaseReturn.label),
        ],
        null => [
          (null, S.allTypes),
          (kSideFilterSales, S.salesTypeFilter),
          (kSideFilterPurchases, S.purchasesTypeFilter),
          (InvoiceKind.sale.storageValue, S.salesInvoiceType),
          (InvoiceKind.saleReturn.storageValue, S.salesReturnType),
          (InvoiceKind.purchase.storageValue, S.purchaseInvoiceType),
          (InvoiceKind.purchaseReturn.storageValue, S.purchaseReturnType),
        ],
      };

  /// الدفعة 21 (F-168): خيارات فلتر الاستلام — ثلاث حالات لا اثنتان
  /// لأن الثنائية تخفي الجزئي (فاتورة سُلّم نصفها تظهر «غير مستلم»
  /// كذباً).
  static final List<(String?, String)> _receiptChoices = [
    (null, S.allLabel),
    ('undelivered', S.notReceived),
    ('partial', S.partialLabel),
    ('received', S.fullyReceived),
  ];

  @override
  void initState() {
    super.initState();
    // س202: بلاطة الجهة تفتح الأرشيف بفلتر جهتها من أول لحظة — المبيعات
    // تُرى ببيعها ومردودها والمشتريات بشرائها ومردودها بلا تبديل يدوي.
    _kind = switch (widget.initialSide) {
      InvoiceArchiveSide.sales => kSideFilterSales,
      InvoiceArchiveSide.purchases => kSideFilterPurchases,
      null => null,
    };
    // س245 (D-261): «اليوم» الافتراض — الحقلان يملآن قبل أول تحميل
    // فأول قائمة تصل محكومة به من غير ازدواج استعلام، والشريط يُخبره
    // بinitialPreset فيتلون اختصاره من أول بناء.
    if (widget.initialDatePreset != null) {
      final (f, t) =
          diqqahRangeShortcutDates(widget.initialDatePreset!);
      _from.text = f;
      _to.text = t;
    }
    // D-273 (س250): لقطة السذاجة الأولى بعد ملء الافتراضات — عدّاد
    // القُمع يحاسب الانحراف عنها فلا يعدّ الافتراض فلتراً نشطاً.
    _initialFrom = _from.text;
    _initialTo = _to.text;
    _initialKind = _kind;
    _reload();
    _loadSession();
    // س234 (المرحلة ب/3): التطبيق الفوري — البحث يستمع للكتابة
    // فيطبقها بتأخير قصير (والمدى بشريطه الموحد س235).
    _search.addListener(_onSearchTyped);
  }

  @override
  void dispose() {
    _applyDebounce?.cancel();
    _from.dispose();
    _to.dispose();
    _search.dispose();
    super.dispose();
  }

  /// س234: الكتابة بالبحث — تأخير قصير ثم التحميل (الديبونس بلا ضغط).
  void _onSearchTyped() {
    _applyDebounce?.cancel();
    _applyDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _reload();
    });
  }

  /// D-273 (س250): إغلاق عدسة البحث — يمسح الكلمة فلا يبقى شرط تصفية
  /// خفي بعد إخفاء الحقل، ويلغي الديبونس المعلق ثم يطبق الفراغ فوره
  /// (لا عودة متأخرة بعد الإغلاق).
  void _closeSearch() {
    setState(() => _searchOpen = false);
    _search.clear();
    _applyDebounce?.cancel();
    _reload();
  }

  /// D-273 (س250): اختصار المدى الحالي — أيّ قائمة القانون الخمسة
  /// يطابق موعدي الحقلين حرفاً (للتلوين الصادق عند فتح ورقة القُمع)،
  /// وnull لمدى مخصص أو فارغ.
  DiqqahRangePreset? get _currentRangePreset {
    final f = _from.text.trim();
    final t = _to.text.trim();
    for (final p in const [
      DiqqahRangePreset.today,
      DiqqahRangePreset.yesterday,
      DiqqahRangePreset.last7Days,
      DiqqahRangePreset.thisMonth,
      DiqqahRangePreset.lastMonth,
    ]) {
      final (pf, pt) = diqqahRangeShortcutDates(p);
      if (f == pf && t == pt) return p;
    }
    return null;
  }

  /// D-273 (س250): عدّاد الفلاتر النشطة على القُمع — الانحراف عن السذاجة
  /// الأولى: المدى إن خالف موعدي الافتتاح، والنوع إن خالف جهة الدخول،
  /// والاستلام والحالة إن خُتما بغير الكل — يصعد بواحد وينزل بالمسح
  /// الشامل (البحث ليس فلتر قُمع — للعدسة إغلاقها ومسحها المستقلان).
  int get _activeFilterCount {
    var n = 0;
    if (_from.text.trim() != _initialFrom || _to.text.trim() != _initialTo) {
      n++;
    }
    if (_kind != _initialKind) n++;
    if (_receipt != null) n++;
    if (_state != null) n++;
    // D-285: فلتر الطرف فلتر قُمع كامل العدّ (عقد D-273).
    if (_partyFilterId != null) n++;
    return n;
  }

  /// D-273 (س250): ورقة القُمع الموحدة — ورقة سفلية واحدة تجمع المدى
  /// بشريطه القائم والفلاتر الثلاثة رقائق أيقونة+لسان بلا زر تطبيق
  /// (عقد D-234 يسري داخلها كما يسري خارجها)، و«مسح الفلاتر» بالقاع
  /// عقداً واحداً موحداً (يمسح ويغلق) — والجسم للقائمة وحده لا سطر
  /// قبله.
  Future<void> _openFilterSheet() {
    return showDiqqahFilterSheet(
      context: context,
      title: Text(S.filtersAction),
      // D-285 (س272): خانة الطرف — المكوّن المحلي المستقل يحمل حالته
      // داخل الورقة (الفوري كالرقائق بعقد D-273) ويبلغ الشاشة فتطبق.
      partySection: _ArchivePartyFilter(
        db: widget.db,
        initialPartyId: _partyFilterId,
        onChanged: (partyId) {
          setState(() => _partyFilterId = partyId);
          _reload();
        },
      ),
      rangeBar: DiqqahInstantRangeBar(
        key: _rangeBarKey,
        from: _from,
        to: _to,
        onReload: _reload,
        initialPreset: widget.initialDatePreset,
        selectedPreset: _currentRangePreset,
        presets: const [
          DiqqahRangePreset.today,
          DiqqahRangePreset.yesterday,
          DiqqahRangePreset.last7Days,
          DiqqahRangePreset.thisMonth,
          DiqqahRangePreset.lastMonth,
        ],
      ),
      sectionsBuilder: () => [
        DiqqahFilterSection(
          keyName: 'kind',
          label: S.typeLabel,
          selected: _kind,
          choices: [
            for (final (v, label) in _kindChoices)
              DiqqahFilterChoice(
                value: v,
                label: label,
                icon: invoiceKindFilterIcon(v),
                keyName: v ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _kind = v as String?);
            _reload();
          },
        ),
        DiqqahFilterSection(
          keyName: 'receipt',
          label: S.receiptLabel,
          selected: _receipt,
          choices: [
            for (final (v, label) in _receiptChoices)
              DiqqahFilterChoice(
                value: v,
                label: label,
                icon: v == null
                    ? Icons.all_inclusive_outlined
                    : Icons.local_shipping_outlined,
                keyName: v ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _receipt = v as String?);
            _reload();
          },
        ),
        DiqqahFilterSection(
          keyName: 'state',
          label: S.statusLabel,
          selected: _state,
          choices: [
            for (final (v, label) in _stateChoices)
              DiqqahFilterChoice(
                value: v,
                label: label,
                icon: v == null
                    ? Icons.all_inclusive_outlined
                    : Icons.description_outlined,
                keyName: v ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _state = v as String?);
            _reload();
          },
        ),
      ],
      onClear: _clearFilters,
    );
  }

  /// س234 (المرحلة ب/3): مسح الفلاتر — البحث والمدى والنوع والاستلام
  /// والحالة إلى سذاجتها الأولى (النوع بجهة الدخول إن دخل ببلاطة
  /// جهة) ثم التحميل — فالبداية النظيفة بضغطة واحدة بلا تفكيك يدوي.
  void _clearFilters() {
    // D-273 (س250): المسح يستدعي مستمع البحث فيجدول ديبونساً جديداً —
    // فالإلغاء بعد المسح لا قبله (لا عودة متأخرة بعد الضغطة).
    _search.clear();
    _applyDebounce?.cancel();
    // س235: الشريط الموحد يفرّغ حقليه وتلوينه بلا تحميل (clear)
    // — والشاشة تفرغ ما عندها وتحمل مرة واحدة.
    _rangeBarKey.currentState?.clear();
    setState(() {
      _kind = switch (widget.initialSide) {
        InvoiceArchiveSide.sales => kSideFilterSales,
        InvoiceArchiveSide.purchases => kSideFilterPurchases,
        null => null,
      };
      _receipt = null;
      _state = null;
      // D-285: الطرف مع المسح الشامل.
      _partyFilterId = null;
    });
    _reload();
  }

  void _reload() {
    // المدى الفاسد يرمي داخل الـFuture فيُعرض بلسان المدقق من الـFutureBuilder
    // — لا صمت ولا انهيار (D-077: المدقق حرس أول).
    setState(() {
      // س210 (بحث م11): البحث المكتوب يُطبّق لحظة إعادة التحميل حصراً
      // — الكتابة وحدها لا تعيد شيئاً (القاعدة الزمنية الموحدة).
      _appliedQuery = _search.text.trim();
      // س221: استعلام جديد فالحد المتدرج يصفر — البدء من أعلى القائمة.
      _displayLimit = kListDisplayPageSize;
      // س202: مجموعتا الجهة تمرّان بفلتر الجهة لا بنوع مفرد — والنوع
      // الفردي يمرّ حرفاً كما كان.
      final isSide = _kind == kSideFilterSales || _kind == kSideFilterPurchases;
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
      _rows = dqLogged(
          widget.db,
          'invoices.list',
          () => widget.db.invoicesListReport(
                fromText: _from.text.trim(),
                toText: _to.text.trim(),
                kindStorageValue: isSide ? null : _kind,
                sideFilter: isSide ? _kind : null,
                // الدفعة 21 (F-168): فلتر الاستلام يمرّ للقاعدة مع البقية.
                receiptFilter: _receipt,
                // س101: فلتر الحالة — معلّقات المندوبين بلسان المعتمد.
                stateFilter: _state,
                // D-285 (س272): فلتر الطرف بعينه — بوابة س-147 القائمة.
                partyId: _partyFilterId,
              ));
    });
  }

  /// D-285 (س272): فلتر الطرف المختار بعينه (null الكل).
  int? _partyFilterId;

  /// س101: قراءة الجلسة مرة واحدة — من يملك الاعتماد يرى زره.
  Future<void> _loadSession() async {
    final s = await loadSession(widget.db);
    if (!mounted) return;
    setState(() => _session = s);
  }

  /// س164: نافذة تأكيد الترحيل — الترحيل يمس المخزون والدفتر
  /// والذمة فالقرار بضغطة واعية لا بصمت زر.
  Future<bool> _confirmApprove(InvoiceListRow row) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:  Text(S.postDraftTitle),
        content: Text(
          S.postDraftBody(invoiceRowDisplayLabel(row), formatMinorAmount(row.totalDocMinor), row.currencyCode),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:  Text(S.keepAsDraft),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:  Text(S.postNow),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  /// س164: الترحيل من الأرشيف — المحرك ذاته (postInvoice) فلا مسار
  /// موازٍ، والخطأ بلسان مدققه والنجاح تحديثاً للقائمة.
  Future<void> _approve(InvoiceListRow row) async {
    if (!await _confirmApprove(row)) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.db.postInvoice(row.id);
      final posted = await widget.db.invoiceById(row.id);
      messenger.showSnackBar(SnackBar(
        content: Text(posted == null || posted.number.isEmpty
            ? S.invoicePosted
            : S.postedWithNumber(posted.number)),
      ));
      _reload();
      // س119: الترحيل من الأرشيف يفتح أمر الطباعة بنسختَيه أيضاً.
      if (!mounted) return;
      await showInvoicePrintCopiesDialog(context, widget.db, row.id);
    } on InvoiceValidationException catch (e) {
      await dqLog(widget.db, e, context: 'invoices.post');
      // الرمز DQ-1001 للسجل والمرجع لا نص المستخدم (س204 — م03) —
      // ن-78 (م10): ومبالغ الرسائل بلسان عملتي المستند والأساس
      // (كود الفاتورة الظاهر يفتح خاناته من جدول العملات).
      final currencies = await widget.db.currenciesOf();
      final doc = _archiveMessageCurrency(currencies, row.currencyCode);
      final base = _baseOf(currencies);
      messenger.showSnackBar(SnackBar(
        content: Text(
          S.postRejected(
            [
              for (final err in e.errors)
                describeInvoiceValidationError(err, doc: doc, base: base)
            ].join(' · ')
          ),
        ),
        duration: const Duration(seconds: 5),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoices.post');
      messenger.showSnackBar(SnackBar(
        content: Text(S.postFailed(e, dqTag(e))),
      ));
    }
  }

  void _openNew() async {
    // عزل الإدخال من الأرشيف أيضاً (س-163/D-161): النوع بالضغط الصريح لا
    // قائمة انتقاء بالنموذج، وورقة الاختيار سطور قائمة (D-272) بنمط
    // الطلبات وعروض الأسعار ذاته لا أزرار — فالورقة قائمة اختيار لا
    // إجراء موضعي، وبالأسر الأربعة نمط واحد: ورقة الإنشاء سطور.
    // س202: ورقة الاختيار بإدراك الجهة — من بلاطة المبيعات نوعاها حصراً
    // (البيع ثم مردوده) ومن المشتريات نوعاها، والبلا المحايد الأربعة
    // عرف س-163 — والضغط الصريح لا يزال هو التحديد لا انتقاء بالنموذج.
    final kinds = <InvoiceKind>[
      ...switch (widget.initialSide) {
        InvoiceArchiveSide.sales => [
            InvoiceKind.sale,
            InvoiceKind.saleReturn,
          ],
        InvoiceArchiveSide.purchases => [
            InvoiceKind.purchase,
            InvoiceKind.purchaseReturn,
          ],
        null => [
            InvoiceKind.sale,
            InvoiceKind.purchase,
            InvoiceKind.saleReturn,
            InvoiceKind.purchaseReturn,
          ],
      },
    ];
    final kind = await showModalBottomSheet<InvoiceKind>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // س249/D-272: ترويسة عادية كترقيمة الطلبات وعروض الأسعار —
            // بلا عريض فالورقة سطور هادئة والجاذب الأوحد زر الإضافة.
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                widget.initialSide == null
                    ? S.newInvoiceChooseType
                    : S.newInvoiceOfType(widget.initialSide!.laneLabel),
              ),
            ),
            for (final k in kinds) _sheetKindRow(sheetContext, k),
          ],
        ),
      ),
    );
    if (kind == null || !mounted) return;
    final created = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
          builder: (_) => InvoiceEditScreen(db: widget.db, initialKind: kind)),
    );
    if (created == true) {
      _reload();
    } else if (created is int) {
      // س119: أمر الطباعة الواحد بعد إضافة/ترحيل الفاتورة — النسختان
      // مفعلتان افتراضياً والإزالة لهذه المرة فقط (الحالة لا تُكتب).
      _reload();
      if (!mounted) return;
      await showInvoicePrintCopiesDialog(context, widget.db, created);
    }
  }

  /// سطر نوع بورقة الإنشاء السفلية — س249/D-272: نمط سطور الطلبات
  /// وعروض الأسعار (اختيار بقائمة لا أزرار — الورقة قائمة اختيار لا
  /// إجراء موضعي)، والأيقونة بلون عائلة النوع (س186) إشارة دلالية
  /// هادئة بلا تلوين السطر كله، وبلا عنوان فرعي — فالفرق بين الفاتورة
  /// ومردودها بديهي لمحاسب (اتساقاً مع قوس تقليم النصوص D-270).
  Widget _sheetKindRow(BuildContext sheetContext, InvoiceKind kind) {
    final lane = invoiceKindLane(sheetContext, kind);
    return ListTile(
      leading: Icon(invoiceKindIcon(kind), color: lane.fg),
      title: Text(kind.label),
      onTap: () => Navigator.of(sheetContext).pop(kind),
    );
  }

  void _openDetail(int invoiceId) {
    // D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): فوق حد م06 تفتح
    // البطاقةُ تفاصيلَها بلوحة الشل لا بشاشة منبثقة — نص القرار: «الاختيار
    // من القائمة يفتح التفاصيل في اللوحة لا بشاشة منبثقة» — وعنده وأدنه
    // الدفع بشاشة كاملة كما كان حرفاً فلا موضع مختبر يتحرك.
    if (diqqahDesktopShellActive(context)) {
      if (_desktopDetailId == invoiceId) return;
      setState(() => _desktopDetailId = invoiceId);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoiceDetailScreen(db: widget.db, invoiceId: invoiceId),
      ),
    );
  }

  /// س-133 (D-127، دفعة 11): الطباعة السريعة من القائمة مباشرة —
  /// كانت الطباعة أيقونتين مدفونتين بأعلى التفاصيل فلم يجدها المالك
  /// بلفظه «طباعة الفاتورة غير متاحة» — فالقسيمة الواحدة الآن بضغطة
  /// من كل صف (والآن خلف زر (⋯) بعقد D-246)، والفشل رسالة لا صمت.
  Future<void> _quickPrint(BuildContext context, int invoiceId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await buildInvoicePrintoutBytes(widget.db, invoiceId);
      if (!context.mounted) return;
      await printPdfBytes(context, bytes);
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.quick_print');
      messenger.showSnackBar(
        SnackBar(content: Text(S.printFailed(e, dqTag(e)))),
      );
    }
  }

  /// بطاقة سجل الأرشيف المزدوجة (D-246/D-252 — ملزمة بقرار المالك
  /// الخماسي 2026-12-02 + شريط العائلة D-251): سطران لا غير — الأول:
  /// الرقم (باسم نوعه) والتاريخ بادئين والمبلغ بالطرف المقابل برقم
  /// جدولي بفواصل الآلاف لا يتراكب أبداً، والثاني: اسم الزبون/المورد
  /// وشارة الحالة — والطباعة والتصدير خلف زر (⋯) لا أعمدة دائمة،
  /// وشريط العائلة الرفيع (4px) يحمل الهوية قبل قراءة أي نص، وزر
  /// ترحيل مسودة الآخرين (س164) ظاهر بعرف «فعل لا عرض»، والافتراضي
  /// نقر البطاقة عرض التفاصيل.
  Widget _archiveCard(BuildContext context, InvoiceListRow row) {
    final kind = InvoiceKind.fromStorage(row.kind);
    final familyColor =
        diqqahFamilyColor(context, invoiceKindFamily(kind));
    final neutral = diqqahLanesOf(context).neutral;
    return Card(
      key: ValueKey('invoice_row_${row.id}'),
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ClipRRect(
        // نفس زوايا البطاقة (س203) — يقصّ الشريط والموجة لحدّها.
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // D-251: شريط العائلة الرفيع — 4px بحافة البداية.
              Container(width: kDiqqahFamilyStripWidth, color: familyColor),
              Expanded(
                child: InkWell(
                  onTap: () => _openDetail(row.id),
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // السطر الأول (D-246 وس245/D-260 — كلمة المالك
                        // «إلغاء عبارة مردود بيع والاكتفاء بالرمز، الهدف
                        // أن يظهر تاريخ الفاتورة»): الرقم وحده بادئ
                        // السطر فالتاريخ يظهر معه — النوع تحمله أيقونته
                        // وشريط عائلته (والمردودان مخططان بعائلتيهما
                        // D-251) فلا ازدحام نصي، والمسودة بلا رقم فلسان
                        // حالتها القائم.
                        Row(children: [
                          Icon(invoiceKindIcon(kind),
                              color: familyColor, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${row.number.isEmpty ? invoiceRowStateLabel(row) : row.number}'
                              ' · ${displayDate(row.invoiceDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${formatMinorAmount(row.totalDocMinor)}'
                            ' ${row.currencyCode}',
                            maxLines: 1,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontFeatures: [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ]),
                        const SizedBox(height: 4),
                        // السطر الثاني (D-246): اسم الطرف بادئاً وشارة
                        // الحالة مقابلة — وحالة الاستلام لسانها القائم
                        // (الدفعة 21/F-168 — لسان القائمة هو ذاته لسان
                        // المطبوع والCSV).
                        Row(children: [
                          Expanded(
                            child: Text(
                              '${row.counterpartLabel}'
                              ' · ${invoiceRowReceiptLabel(row)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                            ),
                          ),
                          // س164: زر الترحيل على المسودات لأصحاب
                          // البوابة حصراً — نفس المحرك لا مسار موازٍ.
                          if (row.state == 'draft' && _canPostOthers)
                            IconButton(
                              key: ValueKey('invoice_post_${row.id}'),
                              tooltip: S.postAction,
                              visualDensity: VisualDensity.compact,
                              icon:
                                  const Icon(Icons.task_alt_outlined),
                              onPressed: () => _approve(row),
                            ),
                          // شارة الحالة (D-246) — محايدة لا أحمر/أخضر
                          // (D-251: الهوية للعائلة والحالة يفرّقها النص).
                          Container(
                            key: ValueKey('invoice_state_${row.id}'),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: neutral.bg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: neutral.border),
                            ),
                            child: Text(
                              invoiceRowStateLabel(row),
                              style: TextStyle(
                                color: neutral.fg,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // D-246: الطباعة والتصدير خلف زر (⋯) لا
                          // أعمدة دائمة.
                          _rowOverflowMenu(context, row),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// قائمة (⋯) لسجل الأرشيف (D-246): التفاصيل والطباعة السريعة ونسخ
  /// المعرّف — مفاتيحها المستقلة (س234) باقية داخل القائمة، وفعالياتها
  /// الأصل نفسها لا مسار جديد.
  Widget _rowOverflowMenu(BuildContext context, InvoiceListRow row) {
    PopupMenuItem<String> item(
      String value,
      Key key,
      IconData icon,
      String label,
    ) {
      return PopupMenuItem<String>(
        key: key,
        value: value,
        child: Row(children: [
          Icon(icon, size: 18),
          const SizedBox(width: 10),
          Text(label),
        ]),
      );
    }

    return PopupMenuButton<String>(
      key: ValueKey('invoice_more_${row.id}'),
      tooltip: S.moreActionsLabel,
      icon: const Icon(Icons.more_vert_outlined),
      onSelected: (value) async {
        switch (value) {
          case 'view':
            _openDetail(row.id);
          case 'print':
            await _quickPrint(context, row.id);
          case 'copy':
            await Clipboard.setData(
                ClipboardData(text: '${row.id}'));
            if (!mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                  SnackBar(content: Text(kCopiedSnack)));
        }
      },
      itemBuilder: (menuContext) => [
        item('view', ValueKey('invoice_view_${row.id}'),
            Icons.visibility_outlined, S.invoiceDetailsTitle),
        item('print', ValueKey('invoice_print_${row.id}'),
            Icons.print_outlined, S.quickPrint),
        item('copy', ValueKey('invoice_copy_${row.id}'),
            kCopyIdIcon, kCopyIdLabel),
      ],
    );
  }

  /// س210 (بحث م11): مطابقة صف الأرشيف بالاستعلام على ألسنة العرض
  /// الثلاثة (الطرف والرقم والنوع) بتطبيع المجال الموثق D-064 —
  /// عرضٌ حصر فلا مساس بالمجال والتخزين حرفاً.
  ///
  /// D-303 (الموجة 6 — مفاتيح البحث أ و ب بإذن المالك «أوافق على
  /// تنفيذ ال3: أ و ب و ج...»): مفتاح أ (الملاحظة) — بيان الفاتورة
  /// وملاحظات أسطرها يُبحثان بذات التطبيع (الهمزات والتشكيل والأرقام
  /// الهندية) — ومفتاح ب (المبلغ) — أرقام مجموع الفاتورة المعروضة
  /// بلا فواصل الآلاف تطابق ما كُتب (بالفاصلة أو بالأرقام الهندية
  /// كلتاهما تُوحَّدان قبل المطابقة). ج (البحث بالصنف داخل الأسطر)
  /// بانتظار كلمة المالك فليس هنا.
  static bool _matchesArchiveQuery(InvoiceListRow row, String query) {
    final q = normalizeArabicForSearch(query);
    return normalizeArabicForSearch(row.counterpartLabel).contains(q) ||
        normalizeArabicForSearch(row.number).contains(q) ||
        normalizeArabicForSearch(invoiceRowDisplayLabel(row)).contains(q) ||
        normalizeArabicForSearch(row.narration ?? '').contains(q) ||
        normalizeArabicForSearch(row.lineNotes).contains(q) ||
        _matchesArchiveAmount(row, q);
  }

  /// D-303 (مفتاح ب): مطابقة المبلغ — الرقم المعروض بالبطاقة بفواصله
  /// يُقارن بالكتابة بلا فواصل، ف«115,000» يصيبها من كتب «115000» أو
  /// «١١٥٠٠٠» أو «115,000». الفارغ بعد التنظيف لا يطابق شيئاً حصراً
  /// (لا سطرًا بلا كلمة يظفر بالكل).
  static bool _matchesArchiveAmount(InvoiceListRow row, String normalizedQuery) {
    final q = normalizedQuery.replaceAll(',', '');
    if (q.isEmpty) return false;
    final digits =
        normalizeArabicForSearch(formatMinorAmount(row.totalDocMinor))
            .replaceAll(',', '');
    return digits.contains(q);
  }

  /// د7 (س316 — D-280)… ن-20 (س322): أعمدة أرشيف الفواتير — getter
  /// حي لا حقل مأسور: النصوص المبنية عند الإقلاع كانت تبقى بلغة
  /// الإقلاع بعد تبديل اللغة زمن التشغيل (س238) — والgetter يُبنى
  /// عند كل قراءة فيتبدل معها.
  static List<String> get _archiveColumns => [
        S.typeLabel,
        S.numberLabel,
        S.dateLabel,
        S.partyOrBoxLabel,
        S.statusLabel,
        S.receiptLabel,
        S.amountLabel,
      ];

  static List<List<String>> _archiveRows(List<InvoiceListRow> rows) => [
        for (final row in rows)
          [
            invoiceKindLabel(row.kind),
            row.number.isEmpty ? '—' : row.number,
            // الدفعة 23 (F-167/D-183): الهجري بجانب الميلادي حين يُفعَّل
            // الخيار — عرض لا إدخال والميلادي أساس التخزين دائماً.
            displayDate(row.invoiceDate),
            row.counterpartLabel,
            invoiceRowStateLabel(row),
            invoiceRowReceiptLabel(row),
            '${formatMinorAmount(row.totalDocMinor)} ${row.currencyCode}',
          ],
      ];

  /// الدفعة 21 (F-168) ثم D-258 (س244): مشاركة القائمة المعروضة
  /// بفلاترها كلها بمسار المشاركة — الصيغة (PDF أو CSV أو أكسل — D-313)
  /// فالنطاق فالوجهة (تنزيل أو حفظ على الجهاز) — فالزران المستقلان
  /// صارا أيقونة واحدة (D-257: الأيقونة لا النص، والبطاقة بلا أعمدة
  /// دائمة).
  ///
  /// D-313 (الموجة 6 — مرشح النطاقات): الثلاثة بترتيب الأوسع أولاً —
  /// (ج) كل السجلات من البداية بإعادة استعلام بلا مدى ولا فلاتر ولا
  /// بحث (الأوسط الافتراضي بطلب المالك «أريد النطاق الأوسع من البداية»)
  /// و(ب) نتيجة الفلاتر والمدى كاملة — عين التصدير القائم حرفاً —
  /// و(أ) المعروض حالياً — صفح العرض المعروضة بتدريجها لا كاملتها.
  Future<List<InvoiceListRow>> _shareScopeRows(
      DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.displayed:
        final current = _listRows;
        if (current == null) return const [];
        // صفح العرض المعروضة الآن — تدريج القائمة القائم حرفاً.
        return listDisplayPage(current, limit: _displayLimit);
      case DiqqahShareScope.filtered:
        // نتيجة الفلاتر والمدى والبحث السارية كاملة — عين القائم.
        return _listRows ?? const [];
      case DiqqahShareScope.allRecords:
        // كل السجلات من البداية — استعلام جديد بلا مدى ولا فلاتر.
        return await widget.db.invoicesListReport();
    }
  }

  Future<void> _shareList() async {
    final rows = _listRows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: S.invoicesLogPdf,
      csvName: S.invoicesLogCsv,
      excelName: S.invoicesLogXlsx,
      logContext: 'invoice.archive_share',
      scopes: DiqqahShareScope.values,
      buildPdf: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return buildDocumentPdf(
          db: widget.db,
          title: S.invoicesLog,
          headerPairs: const [],
          columns: _archiveColumns,
          rows: _archiveRows(scoped),
          footerPairs: [
            (S.invoicesCount, '${scoped.length}'),
          ],
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _shareScopeRows(scope);
        // ن-91 (م10): الفاصل من الإعدادات — والعملة بلسان المبلغ
        // القائم (رسم الشاشة حرفاً F-166).
        return buildCsvSnapshot(
          title: S.invoicesLog,
          columns: _archiveColumns,
          // ن-45 (س322): الطرف/الصندوق (3) عمود اسم حر.
          textColumns: const [false, false, false, true, false, false, false],
          rows: _archiveRows(scoped),
          footer: [(S.invoicesCount, '${scoped.length}')],
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _shareScopeRows(scope);
        // D-313: أكسل بصورة العرض ذاتها — البنية التي يحملها CSV
        // والمطبوع حرفاً (باني المجال النقي).
        return buildXlsxSnapshot(
          title: S.invoicesLog,
          columns: _archiveColumns,
          rows: _archiveRows(scoped),
          footer: [(S.invoicesCount, '${scoped.length}')],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): فوق حد م06
    // (800) يسكن سجل الفواتير شلَّ سطح المكتب — قائمة البطاقات
    // المزدوجة عموداً أول ولوحة تفاصيل السجل المختار ثانياً — وعنده
    // وأدنه البنية القائمة كما هي حرفاً فلا موضع مختبر يتحرك (docs/20
    // §5 بند 5: اختبارات الشاشات القائمة تجري تحت الحد).
    final desktopShell = diqqahDesktopShellActive(context);
    final listBody = _archiveListBody(desktopShell);
    return Scaffold(
      appBar: AppBar(
        // س202: عنوان الجهة بلسان بلاطتها — المبيعات/المشتريات من البلاطتين
        // والأرشيف المحايد بلسانه القائم.
        // D-273 (س250 — بكلمة المالك «إذن انقل الأيقونات إلى الشريط العلوي»):
        // العدسة تفتح البحث مكان العنوان (الإغلاق يمسح الكلمة فلا يبقى شرط
        // تصفية خفي) والقُمع يفتح ورقة الفلاتر الموحدة — والجسم للقائمة
        // وحده لا سطر قبله (ضغط ما يعرض قدر الإمكان).
        title: _searchOpen
            ? TextField(
                key: const ValueKey('archive_search_field'),
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: S.searchPartyOrNumber,
                  isDense: true,
                  border: InputBorder.none,
                ),
              )
            : Text(widget.initialSide?.title ?? S.invoicesTitle),
        actions: [
          // D-273: العدسة والإغلاق وجهان لعملة واحدة — الفتح يقيم الحقل
          // والإغلاق يمسح كلمته فلا يبقى شرط تصفية خفي بعد إخفائه.
          if (_searchOpen)
            IconButton(
              key: const ValueKey('archive_search_close'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            )
          else
            IconButton(
              key: const ValueKey('archive_search_open'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _searchOpen = true),
            ),
          // D-273: القُمع وعلى كتفه عدّاد الفلاتر النشطة — لا زر ولا
          // سطر بالجسم (يصعد بمدى أو فلتر وينزل بالمسح الشامل).
          DiqqahFilterFunnelButton(
            activeCount: _activeFilterCount,
            onPressed: _openFilterSheet,
          ),
          // D-258 (س244): مسار المشاركة الثنائي — أيقونة مشاركة واحدة
          // بالشريط العلوي سطراً مستقلاً لا حشواً بصف فلاتر (درس س67)،
          // تفتح الخطوتين (الصيغة PDF/CSV فالوجهة تنزيل/حفظ) — وتعطيلها
          // بلا صفوف فلا زر ميت (عرف زر تسليم الكل). الزران القديمان
          // (طباعة القائمة وتصدير CSV) دخلا المسار فصارا خيارَي صيغته.
          IconButton(
            tooltip: S.shareAction,
            icon: const Icon(Icons.ios_share),
            onPressed: (_listRows == null || _listRows!.isEmpty)
                ? null
                : _shareList,
          ),
        ],
      ),
      floatingActionButton: FutureBuilder<bool>(
        future: _writesBlocked,
        builder: (fabContext, writes) =>
            (writes.data ?? false)
                ? const SizedBox.shrink()
                : FloatingActionButton.extended(
        onPressed: _openNew,
        icon: const Icon(Icons.receipt_long_outlined),
        label:  Text(S.newInvoice),
      ),      ),
      // D-255 (الموجة 5 س299): على العريض زر الإنشاء يقيم جهة البداية
      // فوق عمود القائمة (اليمين بالعربية) لا فوق لوحة التفاصيل — وعلى
      // الضيّق موضعه القائم حرفاً (endFloat الافتراضي بلا مساس).
      floatingActionButtonLocation: desktopShell
          ? FloatingActionButtonLocation.startFloat
          : null,
      // D-273 (س250 — بكلمة المالك «إذن انقل الأيقونات إلى الشريط العلوي»
      // وهدفه «الهدف من ذلك ضغط ما يعرض قدر الإمكان»): الجسم للقائمة
      // وحده لا سطر قبله — البحث خلف العدسة بالشريط العلوي والمدى
      // والفلاتر الثلاثة خلف القُمع بورقة سفلية واحدة فورية الاختيار
      // — وسطر الجسم القديم (البحث والمدى والمنسدلات الثلاث) انتقل
      // كله فلا يعود له موضع هنا (عقد D-257: مكان واحد للسجلات الثلاثة).
      // D-255 (الموجة 5 س299): وعلى العريض جسم الشاشة شلُّ العمودين —
      // القائمة عموداً أول ولوحة التفاصيل عموداً ثانياً (docs/20 §5).
      body: desktopShell
          ? DiqqahDesktopShell(
              master: listBody,
              detail: _desktopDetailBody(),
            )
          : listBody,
    );
  }

  /// D-255 (الموجة 5 س299): جسم القائمة — الـFutureBuilder القائم بعينه
  /// (بادئه وأخطاؤه وفراغه وقائمته) — يُستعمل جسماً مفرداً على الضيّق
  /// وعمودَ القائمة الرئيسية على العريض.
  Widget _archiveListBody(bool desktopShell) {
    return FutureBuilder<List<InvoiceListRow>>(
      future: _rows,
      builder: (context, snapshot) {
                if (snapshot.hasError) {
                  // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        dqLoadErrorText(snapshot.error!, S.invoicesTitle),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rows = snapshot.data!;
                // س210 (بحث م11): البحث المطبّق يُرشّح ألسنة العرض الثلاثة
                // بتطبيع المجال الموثق D-064 — والرشّح هنا لا في الاستعلام
                // فالمدى والفلاتر يبقيان حصتهما (عرضٌ لا قرار).
                final q = _appliedQuery;
                final visible = q.isEmpty
                    ? rows
                    : rows
                        .where((r) => _matchesArchiveQuery(r, q))
                        .toList();
                // الدفعة 21 (F-168): بطاقة الشريط العلوي تقرأ الصفوف
                // المعروضة ذاتها — والمطبوع والمصدّر صورة العرض.
                _listRows = visible;
                // س301 (درس جولة CI 621 — عيب حقيقي كشفه اختبار
                // المشاركة الجديد): زر مشاركة الأرشيف بالشريط العلوي
                // يقيّم تمكينه لحظة بناء الشريط — والشريط خارج بناء
                // FutureBuilder فلا يعيد تمكينه حين يصل البيانات إلا
                // بإعادة بناء الشاشة (كان معطلاً بإقلاع نظيف حتى أول
                // setState) — فإذا انقلبت حالة الفراغ (التي وحدها تحكم
                // التمكين) أعيد البناء بإطار تالٍ مرة واحدة لا حلقة.
                final nowEmpty = visible.isEmpty;
                if (_rowsEmptyBeforeBuild != nowEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() => _rowsEmptyBeforeBuild = nowEmpty);
                    }
                  });
                } else {
                  _rowsEmptyBeforeBuild = nowEmpty;
                }
                if (visible.isEmpty) {
                  return Center(
                    // س225 (خ6): حالة الفراغ الحية — القرص البني
                    // الهويّي بدل النص العائم، واللسان القائم حرفاً.
                    child: DiqqahEmptyState(
                      icon: rows.isEmpty
                          ? Icons.receipt_long_outlined
                          : Icons.search_off,
                      message: rows.isEmpty
                          ? S.noInvoicesYet
                          : S.noSearchResults,
                    ),
                  );
                }
                return ListView(
                  // D-255 (الموجة 5 س299): فوق الحد تسكن القائمة عمودها
                  // بهامشها الأساسي — التوسيط سقط عن الشاشة المهاجرة
                  // لأن العرض الواسع يُستثمر عمودين (docs/20 §5) — وعنده
                  // وأدنه هامش م06 التكيفي القائم حرفاً.
                  padding: EdgeInsets.symmetric(
                      horizontal: desktopShell
                          ? kDiqqahAdaptiveBaseMargin
                          : diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    // س210 (بحث م11): القائمة تصيّر المُرشَّح حصراً —
                    // فالعرض المطبوع والمصدّر صورة العرض ذاتها (F-166).
                    for (final row in listDisplayPage(visible,
                        limit: _displayLimit))
                      // D-246/D-252 (قرار المالك الخماسي 2026-12-02):
                      // أثر السجل بطاقة مزدوجة بشريط عائلتها وأفعالها
                      // خلف (⋯) — لا أزراراً دائمة ولا عموداً يفيض.
                      _archiveCard(context, row),
                    if (visible.length > _displayLimit)
                      listDisplayExpandButton(
                        context: context,
                        remaining: visible.length - _displayLimit,
                        onExpand: () => setState(() =>
                            _displayLimit += kListDisplayPageSize),
                      ),
                  ],
                );
              },
    );
  }

  /// D-255 (الموجة 5 س299): جسم لوحة التفاصيل — الفراغ بلسانه قبل أول
  /// اختيار، وشاشة التفاصيل القائمة بعينها بعده (تضمين لا تعديل —
  /// «لا هدم للبنية قبل بديلها»: أزرارها وأفعالها القائمة حرفاً).
  Widget _desktopDetailBody() {
    final id = _desktopDetailId;
    if (id == null) {
      return DiqqahEmptyState(
        icon: Icons.receipt_long_outlined,
        message: S.desktopShellPickInvoice,
      );
    }
    // س326: اللوحة المضمّنة بلا رجوع — شريط المستند embedded حصراً.
    return InvoiceDetailScreen(
        db: widget.db, invoiceId: id, embedded: true);
  }
}

/// ورقة منتقي المردود (م04 — س205): مرشحو الأصل ببحثٍ حي على القائمة
/// المحمّلة — الرقم أو التاريخ أو اسم الطرف — وكل مرشح بسطره برقمه
/// وتاريخه وطرفه وإجماله بعملة المستند، والاختيار يعيد معرف الأصل
/// للنموذج فيبذره. لا قراءة داخل البناء — المرشحون محمّلون سلفاً
/// (درس لا Future داخل build).
/// D-285 (س272): خانة الطرف بورقة قُمع سجل الفواتير — مكوّن محلي
/// مستقل يحمل حالته داخل الورقة (الاختيار الفوري بعقد D-273: النقر
/// يطبق لحظته بالشاشة) — الحقل القابل للكتابة بتصفية فورية وتطبيع
/// عربي وترتيب الإعدادات الموحد و«عرض الكل» بمنتقي ملء الشاشة،
/// والمسح يعيد الكل — ولا إضافة فورية هنا (فلتر استعلام لا مستند).
class _ArchivePartyFilter extends StatefulWidget {
  final DiqqahDatabase db;
  final int? initialPartyId;
  final void Function(int? partyId) onChanged;

  const _ArchivePartyFilter({
    required this.db,
    this.initialPartyId,
    required this.onChanged,
  });

  @override
  State<_ArchivePartyFilter> createState() => _ArchivePartyFilterState();
}

class _ArchivePartyFilterState extends State<_ArchivePartyFilter> {
  List<Party> _parties = const [];
  SearchResultOrder _order = SearchResultOrder.closest;
  Party? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await widget.db.select(widget.db.parties).get();
    final orderKey = await widget.db.searchResultOrderKey();
    if (!mounted) return;
    setState(() {
      _parties = rows.where((p) => p.isActive).toList();
      _order = SearchResultOrder.fromStorage(orderKey);
      if (widget.initialPartyId != null) {
        for (final p in _parties) {
          if (p.id == widget.initialPartyId) _selected = p;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.partyFilterSectionTitle,
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        PartySearchField(
          parties: _parties,
          selected: _selected,
          order: _order,
          label: S.partyFilterSectionTitle,
          onSelected: (p) {
            setState(() => _selected = p);
            widget.onChanged(p.id);
          },
          onCleared: () {
            setState(() => _selected = null);
            widget.onChanged(null);
          },
        ),
      ],
    );
  }
}

class _ReturnPickerSheet extends StatefulWidget {
  final List<InvoiceReturnCandidate> candidates;
  final String searchHint;

  const _ReturnPickerSheet({
    required this.candidates,
    required this.searchHint,
  });

  @override
  State<_ReturnPickerSheet> createState() => _ReturnPickerSheetState();
}

class _ReturnPickerSheetState extends State<_ReturnPickerSheet> {
  String _query = '';

  List<InvoiceReturnCandidate> get _visible {
    final q = _query.trim();
    if (q.isEmpty) return widget.candidates;
    // D-253 (س244): البحث بالاسم/المادة انضم للطرف والرقم — والتطبيع
    // العربي ذاته عرف أرشيف الفواتير (س234) فلا يفوّت الهمزات والتشكيل.
    final nq = normalizeArabicForSearch(q);
    return [
      for (final c in widget.candidates)
        if ('${c.id}'.contains(q) ||
            c.invoiceDate.contains(q) ||
            normalizeArabicForSearch(c.partyName ?? '').contains(nq) ||
            normalizeArabicForSearch(c.itemNames).contains(nq))
          c,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return SafeArea(
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: 480,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: widget.searchHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Expanded(
                child: visible.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            S.returnNoMatchingOrigin,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView(
                        children: [
                          for (final c in visible)
                            ListTile(
                              leading: const Icon(
                                  Icons.receipt_long_outlined),
                              title: Text(
                                  S.invoiceOfNumber(c.id, c.invoiceDate)),
                              subtitle: Text(c.partyName ?? S.noParty),
                              trailing: Text(
                                  formatMinorAmount(c.totalDocMinor)),
                              onTap: () =>
                                  Navigator.of(context).pop(c.id),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// سطر بند في نموذج الإدخال — تحكمات النص أعضاء الحالة وتُفكك عند
/// التفكيك (عرف الشاشات)، والصنف والكمية والسعر والخصم حقوله.
///
/// D-110 (دفعة 8 س39): عقد التركيز لكل حقل كي يعمل الإدخال بلوحة
/// المفاتيح — Enter في أي حقل من البنود يضيف بنداً جديداً وينقل
/// المؤشر إليه، وTab ينتقل داخل البند وفي آخره يضيف بلا قفزة خارج
/// البطاقة، والسهم السفلي يضيف (س-109).
class _LineUi {
  int? itemId;

  /// س237 (D-235 — المرحلة ج): السطر الحر — بوصفه وسعره اليدوي ولا
  /// صنف له ولا حركة مخزون (موسوم بصرياً ببطاقته).
  bool isFree = false;

  /// س237: كتابة الصنف الفورية — الاستعلام الحي بالاسم أو الرمز.
  final TextEditingController itemQuery = TextEditingController();
  final TextEditingController description = TextEditingController();
  final TextEditingController note = TextEditingController();
  final FocusNode itemFocus = FocusNode();

  /// س237: ملاحظة السطر — حقل صغير قابل للتوسيع.
  bool noteVisible = false;

  /// مستوى التعبئة المختار للسطر — null للوحدة الأساسية (س-10/D-031:
  /// لقطة الوحدة والعامل في السطر). تغيير الصنف يعيده للأساسية.
  int? unitLevelId;

  /// وسم مصدر السعر حين جاء اقتراح «آخر سعر فعلي» أو اختير من قائمة
  /// أسعار الطرف (F-146/D-183 → D-287 → D-293) — يُعرض صغيراً ليصدر السعر
  /// من أين جاء، ويصمت حين عدّله الإنسان أو جاء من المرجعي كالعادة.
  String? priceSource;

  // ── D-288 (س272): وسم حقول السطر الناقصة عند فشل الحفظ — الإشارة
  // تظهر تحت حقلها ذاته والكشف التلقائي يصل إليها.
  final GlobalKey<State<StatefulWidget>> lineKey = GlobalKey();
  String? qtyError;
  String? priceError;
  String? descError;

  final TextEditingController qty = TextEditingController();
  final TextEditingController price = TextEditingController();
  final TextEditingController discount = TextEditingController();

  /// س304 (الموجة 6 الدفعة 3/ب — D-307): نسبة ضريبة السطر لقطةً —
  /// تعبّأ من تخصيص الصنف وإلا افتراض المنشأة (D-305) وتقبل التعديل
  /// (نص عشري كالخصم — 3.5 = 3.5%) — وبلا نسب معرّفة يخفى الحقل
  /// فالسطر صفر كالقائم (D-306).
  /// س304: وسم مصدر بذرة ضريبة السطر — «من تخصيص الصنف» أو «من
  /// افتراض المنشأة» (نمط وسم مصدر السعر F-146) — ويصمت بعد تعديل
  /// بشري فالرقم بعده رقمه هو.
  String? taxSource;

  final TextEditingController tax = TextEditingController();

  /// س304: ترتيب الحقول — الخصم فالضريبة فالإضافة.
  final FocusNode taxFocus = FocusNode();

  final FocusNode qtyFocus = FocusNode();
  final FocusNode priceFocus = FocusNode();
  final FocusNode discountFocus = FocusNode();

  void dispose() {
    qty.dispose();
    price.dispose();
    discount.dispose();
    // س304: حقل ضريبة السطر مع سطره.
    tax.dispose();
    taxFocus.dispose();
    qtyFocus.dispose();
    priceFocus.dispose();
    discountFocus.dispose();
    // س237: كتابة الصنف والوصف والملاحظة مع السطر.
    itemQuery.dispose();
    description.dispose();
    note.dispose();
    itemFocus.dispose();
  }
}

/// نموذج فاتورة موحد للأنواع الأربعة (س-86/س-87/س-88): «نقدي يطلب
/// صندوقاً والآجل يطلب طرفاً» — والنقدية استدلال من وجود الصندوق حرفاً
/// (InvoiceDraft.isCash)، والمردود يطلب أصلياً (س-05/س-11)، والإدخال
/// بالوحدة الأساسية حصراً في م1 (09 §2). المحرك حرس الحدود: مدقق
/// البنية قبل الكتابة وفحوص الترحيل بعدها والقاعدة ثالثاً — والواجهة
/// تعرض رسائل المدقق العربية كما هي فتُرى سبب الرفض لا خطأ غامضاً.

/// حقيقة تنبيه F-164 المعروضة في النافذة — أرقام جاهزة للعرض لا حسابات.
class _CreditWarning {
  final String partyName;
  final int limitMinor;
  final int netAfterMinor;
  final int excessMinor;

  const _CreditWarning({
    required this.partyName,
    required this.limitMinor,
    required this.netAfterMinor,
    required this.excessMinor,
  });
}

/// D-298 (س275 — بكلمة المالك «يجب إتاحة خصم الفاتورة بالنسبة وبالمبلغ»):
/// نمطا خصم الفاتورة — النسبة القائمة (س-06/س7/س-117) والمبلغ الثابت —
/// والمكتوب بالمبلغ يُقيَّد بالمبلغ حرفاً لا تقريباً بنسبة.
enum _DiscountMode { rate, fixed }

/// D-301 (س276 — بطلب المالك الحرفي «أريد وضع زري الاختيار في سطر
/// الخصم نفسه»): زر اختيار نمط الخصم — مفتاح دائري (Radio) بتسميته
/// داخل سطر الخصم نفسه بجوار حقه لا فوقه: النقر على الدائرة أو
/// تسميتها يقلب النمط بالترجمة القائمة (D-298) فلا يضيع ما كتب
/// المالك — والقيمة المختارة يديرها السلف RadioGroup (لا معاملات
/// مهجرة) والزر المختار لا ينقر (لا أثر بلا تغيير).
class _DiscountModeRadioButton extends StatelessWidget {
  const _DiscountModeRadioButton({
    super.key,
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final _DiscountMode value;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: selected ? null : onSelected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Radio<_DiscountMode>(
              value: value,
              visualDensity: VisualDensity.compact,
            ),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class InvoiceEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// عزل الإدخال (س-163/D-161): النوع يُحدد بزر القائمة الرئيسية ولا
  /// مبدّل نوع بالنموذج — والافتراضي شراء عرف النموذج الموحد قبل الأزرار
  /// (فتح برمجي مباشر كالاختبارات والأرشيف يمرره صريحاً).
  final InvoiceKind initialKind;

  /// س123: بذرة التحويل النافذ من أمر مؤكد (07 §3.2/D-026) — النافذة
  /// بشاشة الطلبات تفتح النموذج معبأً بالمتبقي من الأمر بأسعاره
  /// المرجعية فتخرج الفاتورة مرجعةً لأمرها (`order_id` بالمسودة) ولا
  /// سطر فيها يتجاوز متبقيه (حرسا التخزين). الغائب فاتورة حرة كما
  /// كانت كلها قبل س123 فلا مساس بالقائم حرفاً.
  final OrderConversionPreview? conversionSeed;

  /// س203: بذرة «مردود من هذه الفاتورة» — معرّف الأصل معبّأً في حقل
  /// الإلزام للمردود (س-05/س-11) فلا يدخل المالك يدوياً ما هو مرئي
  /// أمامه. الغائب فراغ كالقديم حرفاً.
  final int? initialOriginalInvoiceId;

  const InvoiceEditScreen({
    super.key,
    required this.db,
    this.initialKind = InvoiceKind.purchase,
    this.initialOriginalInvoiceId,
    this.conversionSeed,
  });

  @override
  State<InvoiceEditScreen> createState() => _InvoiceEditScreenState();
}

class _InvoiceEditScreenState extends State<InvoiceEditScreen> {
  late InvoiceKind _kind = widget.initialKind;

  /// النقدية استدلال من الصندوق — هذا المبدّل يحدد أي الحقلين يظهر
  /// (صندوق أو طرف) ولا يغذّي المسودة بنوع مستقل أبداً.
  bool _isCash = true;
  int? _boxId;
  int? _partyId;
  int? _warehouseId;
  int _currencyId = 1;

  /// ن-78 (م10): لسان عملة المستند لرسائل المدقق — من صفوف العملات
  /// الحية المحملة، والغائب بلا لسان فتبقى الأرقام خاماً صادقة.
  MessageCurrency? _messageCurrencyOf(int id) {
    for (final c in _currencies) {
      if (c.id == id) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  /// ن-78 (م10): لسان عملة الأساس — رصيد الصندوق بالأساسية.
  MessageCurrency? get _baseMessageCurrency {
    for (final c in _currencies) {
      if (c.isBase) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  final TextEditingController _date = TextEditingController();
  final TextEditingController _due = TextEditingController();
  final TextEditingController _fxRate = TextEditingController();
  final TextEditingController _discount = TextEditingController();

  /// D-298 (س275): نمط الخصم — نسبة افتراضاً (القائم كله)، والمبلغ
  /// بجواب المالك «يجب إتاحة خصم الفاتورة بالنسبة وبالمبلغ».
  _DiscountMode _discountMode = _DiscountMode.rate;
  final TextEditingController _original = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  /// اقتراحات الإدخال (F-146/D-183): الطرف الأكثر تداولاً (يُحمّل مرة
  /// واحدة عند الفتح من المرحّل) وآخر سعر فعلي لكل صنف مع الطرف المختار
  /// (يُحمّل عند تعيينه ويُمسح مع تغيّره) — اقتراح بقبول بشري لا قرار.
  int? _mostActivePartyId;
  Map<int, List<LastPriceSuggestion>> _lastPrices = {};

  /// D-296 (س275): مجاميع تاريخ الشراء لكل صنف (كل التاريخ بلا سقف —
  /// شراء يخصم مردوده) — أساس تكلفة الوحدة للربح التقديري بالمجال.
  Map<int, PurchaseHistoryTotals> _purchaseTotals = {};

  // ── س304 (الموجة 6 الدفعة 3/ب — D-305/D-306/D-307): طبقة الضريبة ──
  /// النسب المفعلة (لسان البذرة والتعبئة) — وبلا نسب معرّفة أصلاً يخفى
  /// حقل ضريبة السطر فكل سطر صفر كالقائم (D-306: بلا افتراضات).
  List<TaxRateRow> _taxRates = const [];

  /// نسبة افتراض المنشأة المخزنة ×100 — لتعبئة السطر الجديد (0 بلا
  /// افتراض أو لافتراض «معفى» صفر).
  int _taxDefaultRate100 = 0;

  /// س304: الطبقة حية — حقل ضريبة السطر يظهر متى عُرّفت نسبة واحدة
  /// (والغياب الكامل يخفيه — الصدق بالعرض لا واجهة ضريبة فارغة).
  bool get _taxActive => _taxRates.isNotEmpty;

  // ── س305 (الموجة 6 الدفعة 3/ج — D-308): شريحة التسعير بالترويسة ──
  /// الشرائح المفعلة — جهة البيع حصراً (الشراء ببطاقته لا شريحة له
  /// — بطاقة الشراء ليست شريحة تسعير) — وبلا شرائح معرّفة أصلاً يخفى
  /// منتقي الشريحة كله (عرف D-306: الصدق بالعرض).
  List<PriceTierRow> _priceTiers = const [];

  /// الشريحة المختارة بترويسة المستند — null بلا شريحة (سعر البطاقة
  /// كما كان حرفاً) — والافتراض من الإعدادات عند الفتح (D-308:
  /// «وتحديد الافتراضي من الإعدادات»).
  int? _tierId;

  /// د4 (س312): الشريحة الافتراضية الجارية — لسانها بلسان «افتراضي»
  /// بدل نسبتها بمنتقي الترويسة (بقرار الطابور المعتمد 2026-12-10).
  int? _tierDefaultId;

  /// تجاوزات الأصناف المطلقة — itemId ← (tierId ← السعر) — لتعبئة سعر
  /// السطر عند تثبيت صنفه وإعادة التسعير عند تبديل الشريحة.
  Map<int, Map<int, int>> _tierOverrides = {};

  /// س305 (D-308): سعر الصنف بشريحته — تجاوزه المطلق أولى (الوضع
  /// المختلط) ثم اشتقاق سعر الأساس بنسبتها بمحرك المجال (tierPriceMinor)
  /// — والصفر عند غياب الأساس (عرف «بلا سعر بعد» س6: الحقل فارغ).
  int _tierPriceOf(Item item) {
    final tierId = _tierId;
    if (tierId == null) return 0;
    final own = _tierOverrides[item.id]?[tierId];
    if (own != null && own > 0) return own;
    for (final tr in _priceTiers) {
      if (tr.id == tierId) {
        if (item.salePriceMinor <= 0) return 0;
        // د4 (س312): السعر المشتق بتقريب الشريحة (خطوة واتجاه).
        return tierPriceMinor(
            basePriceMinor: item.salePriceMinor,
            rate100: tr.rate100,
            roundStepMinor: tr.roundStepMinor,
            roundMode: tr.roundMode);
      }
    }
    return 0;
  }

  /// س305: اسم الشريحة بمعرفها — لسان وسم مصدر السعر (F-146 عرفه).
  String _tierName(int id) {
    for (final tr in _priceTiers) {
      if (tr.id == id) return tr.name;
    }
    return '';
  }

  /// س304 (D-305): النسبة الفاعلة لصنف — تخصيصه أولى وافتراض المنشأة
  /// ثانياً وصفر الغياب — لِتعبئة سطره عند تثبيته.
  int _effectiveTaxRate100(Item item) {
    final own = item.defaultTaxId;
    if (own != null) {
      for (final t in _taxRates) {
        if (t.id == own) return t.rate100;
      }
    }
    return _taxDefaultRate100;
  }

  /// س304 (D-307): تعبئة ضريبة السطر بتثبيت صنفه — لقطة قابلة للتعديل
  /// بعدها (معدل السطر بيد صاحبه) والصفر يبقى فارغاً (عرف الحقول) —
  /// مع وسم مصدرها كعرف وسم مصدر السعر (F-146).
  void _fillDefaultTax(_LineUi line, Item item) {
    final own = item.defaultTaxId;
    final hasOwn = own != null && _taxRates.any((t) => t.id == own);
    final rate = _effectiveTaxRate100(item);
    line.tax.text = rate > 0 ? formatPercentRate(rate) : '';
    line.taxSource = rate > 0
        ? (hasOwn ? S.lineTaxSourceItem : S.lineTaxSourceDefault)
        : null;
  }

  final List<_LineUi> _lines = [_LineUi()];

  List<CashBoxReportRow> _boxes = [];
  List<Party> _parties = [];
  List<WarehouseRow> _warehouses = [];
  List<CurrencyRow> _currencies = [];

  /// س245 (D-262 — عملة الحركة بكل مكان بكلمة المالك): رمز عملة
  /// المستند بجوار إجمالي السطر — بمصادر بطاقة المجاميع ذاتها
  /// (_currencies و_currencyId) فلا مساران لواحد.
  String get _docSymbol {
    for (final c in _currencies) {
      if (c.id == _currencyId) return currencySymbol(c.code);
    }
    return '';
  }
  List<Item> _items = [];
  Map<int, String> _unitNames = {};

  /// س-10 (الدفعة 30): مستويات التعبئة وأسعارها لأصناف النموذج —
  /// قائمة الوحدة بالسطر وتعبئة سعر وحدة الاختيار (سعر المخزن لقطة
  /// الدفعة 27 وغيابه اشتقاق لحظي من الأساسية بعامل المستوى).
  List<UnitGroupLevel> _groupLevels = const [];
  Map<int, Map<int, (int, int)>> _levelPrices = {};
  Map<int, String> _levelNameById = {};

  /// فهرس الباركودات (س-132 — D-126): البحث السريع والمطابقة الكاملة
  /// بقارئ البلوتوث.
  Map<int, List<String>> _barcodesByItem = {};

  /// IT-1/IT-4 (س345 — م8-2): فهرس البحث المطبَّع — يُبنى مرة مع تحميل
  /// الأصناف والباركودات فلا يطبع البحث حرفاً بكل ضغطة مفتاح.
  ItemSearchIndex? _itemSearchIndex;

  // ── D-284 (س272): حقل الصنف الموحد — لا بحث سريع مستقل بعد اليوم
  // (بكلمة المالك: «حقل إدخال الصنف هو بحث بالرقم والاسم والباركود،
  // ومن خلاله تعرض شاشة المنتقي لاختيار أكثر من صنف») ولا اقتراحات
  // مسبقة بالفراغ («تستهلك المساحة ولا تقدم فائدة تذكر») — النتائج
  // المصغرة أثناء الكتابة حصراً (خمسة + عرض الكل + الإضافة الفورية)
  // والمنتقي ملء الشاشة للصبّ الجماعي بعقد س225/D-274 حرفاً.
  // والتحديد المتعدد والصبّ انتقلا إلى منتقي ملء الشاشة (س225
  // بمعقده: لمسة طويلة تدخل الوضع ثم النقر يحدد — والدخول مع
  // التحديد) — فالوضع القديم بأسطر النموذج زال بزوال حقله.

  /// D-283 (س272): خيار الترتيب الموحد من الإعدادات — يسري على
  /// الأصناف والأطراف معاً (يُقرأ عند الفتح: «الأقرب مطابقة» افتراضاً).
  SearchResultOrder _searchOrder = SearchResultOrder.closest;

  /// D-287 (س272): خيار «تبنّي آخر سعر للطرف» — الافتراضي المعتمد
  /// بكلمة المالك سعر البطاقة دائماً («الافتراضي دائماً سعر البطاقة»).
  bool _adoptLastPrice = false;

  /// D-310/D-312 (س280/س281 — الموجة 6 الدفعة 3): آلية الكلفة المشتقة
  /// المعتمدة — تُعدّ من الإعدادات حصراً (لا زر إعادة احتساب بوجهٍ
  /// من الواجهات) فكل كشف ربح تالٍ يعرض أساسها أساسَه الساري (جواب
  /// س280 النافذ: فاتورة الشهر الرابع تُفتح بالشهر الثامن فترى ربحها
  /// التقديري بآلية الكلفة السارية وقت العرض والمعطيات القائمة حينه).
  CostMechanism _costMechanism = CostMechanism.average;

  // ── D-288 (س272): وسم حقول الرأس الناقصة + مفاتيح الكشف التلقائي.
  final GlobalKey<State<StatefulWidget>> _dateKey = GlobalKey();
  // ن-54 (م8-4): مفتاح كشف الاستحقاق ووسم خطئه — بعين نمط D-288.
  final GlobalKey<State<StatefulWidget>> _dueKey = GlobalKey();
  final GlobalKey<State<StatefulWidget>> _partyKey = GlobalKey();
  final GlobalKey<State<StatefulWidget>> _boxKey = GlobalKey();
  final GlobalKey<State<StatefulWidget>> _fxKey = GlobalKey();
  String? _dateError;
  String? _dueError;
  String? _partyError;
  String? _boxError;
  String? _fxError;


  /// المتاح لكل صنف من المستودع المختار (D-106 قراءة خالصة — س-108).
  Map<int, int> _stockAvail = {};

  /// س102: خيار حجز المعلّقات وخريطته — بالإعداد المعتمد تُخصم حجوزات
  /// فواتير المندوب المعلّقة من العرض فيرى البائع والمندوب الحقيقة:
  /// المتاح (بعد الحجز) ومحجوز (مطالبات المعلّقات). الغائب صفر ولا
  /// عرض بلا إعداد (سلوك س101 القائم باقٍ مطفأً افتراضاً).
  bool _reserveEnabled = false;
  Map<int, int> _reservedQty = const {};

  bool _busy = false;

  /// بوابة التحميل: النموذج لا يُبنى قبل اكتمال القوائم الأولية —
  /// فقيم الحقول الابتدائية (initialValue) جاهزة قبل أول بناء (درس
  /// إبادة DropdownButtonFormField.value في Flutter الجديد: النماذج
  /// القديمة كله بها initialValue وitems_screen نمطها الموثق).
  bool _loaded = false;

  /// س164: جلسة صاحب النموذج — بهويتها يُسجل حدثُ إنشاء المسودة
  /// (فصل الأيدي: مسودة كل يد بيدِها)، والفراغ سقوط آمن بعرف
  /// الرئيسية (السلوك القديم بلا دور).
  SessionInfo? _session;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ معبأ افتراضياً بتاريخ اليوم قابلاً للتعديل
    // — بلفظ المالك «حقل التاريخ في الفواتير أو السندات أو التقارير
    // يملأ افتراضياً بتاريخ اليوم» — ويذهب جذرو درس س-90.
    _date.text = todayIsoDate();
    // س203: معرّف الأصل المعبأ من «مردود من هذه الفاتورة» — للحقل
    // المرئي بالمردود حصراً والغائب فراغ كالقديم حرفاً.
    if (widget.initialOriginalInvoiceId != null) {
      _original.text = '${widget.initialOriginalInvoiceId}';
    }
    // س-120 (D-115): المجاميع وإجمالي السطر تتجدد مع كل ضغطة —
    // مستمعو الحقول يستدعون _touch فتُعاد البطاقات لحظياً.
    _discount.addListener(_touch);
    for (final l in _lines) {
      _listenLine(l);
    }
    _load();
  }

  /// س123: تطبيق بذرة التحويل — يُنادى بعد جاهزية القوائم (_load)
  /// لأن بذر الأسطر يحتاج أصنافها موجودة بالقوائم المحمّلة. النوع
  /// باتجاه الأمر (بيع من بيع وشراء من شراء — لا انعكاس اتجاه)،
  /// والطرف والمستودع والعملة من رأس الأمر، والأسطر بالمتبقي مجمعةً
  /// بالصنف (الصنف بسطرين يصير سطراً واحداً — عرف الوفاء المحسوب)
  /// بالمكافئ الأساسي ووحدة الإدخال للواجهة تختار — لا اقتران مستوى
  /// تعبئة في التحويل الآني (حد الدفعة الموثق س121). والأسعار من
  /// أسعار الأمر المرجعية قيمَ قابلة للتعديل قبل الترحيل بلفظ الدفعة
  /// الموثق، وما موفي صنفٌ كاملاً فلا سطر له بالنموذج (الأمانة:
  /// ما ليس له متبقٍ لا يمر عبر التحويل).
  void _applyConversionSeed() {
    final seed = widget.conversionSeed;
    if (seed == null) return;
    final dir = OrderDirection.fromStorage(seed.order.direction);
    _kind = dir == OrderDirection.sale
        ? InvoiceKind.sale
        : InvoiceKind.purchase;
    _isCash = false;
    // الطرف حاضر بقائمة الأطراف وإلا مسحٌ آمن — فالطرف المعطل بعد
    // تأكيد أمره لا يكسر قائمة النموذج (القيمة خارج القائمة علة
    // Dropdown معروفة).
    final pid = seed.order.partyId;
    _partyId =
        pid != null && _parties.any((p) => p.id == pid) ? pid : null;
    if (seed.order.warehouseId != null) {
      _warehouseId = seed.order.warehouseId;
    }
    _currencyId = seed.order.currencyId;
    // س421 (ب — ترحيلة v56): جسر الأمر→الفاتورة — لقطة الأمر الموعودة
    // تعبّئ حقل لقطة الصرف (بلسان الإنسان) قبل الجلب الأحدث فتخرج
    // الفاتورة بسعر وعد الأمر لا بالأحدث (والقديم المفترض NULL فلا
    // تعبئة فيبقى الجلب الأحدث واليد الآدمية كما كانا — والجسر أصل
    // اللقطة والجدول ملء الافتراض فحسب عرف D-070).
    if (seed.order.fxRate != null) {
      _fxRate.text = displayRateToBase(seed.order.fxRate!);
    }
    final remainingByItem = <int, int>{};
    final priceByItem = <int, int>{};
    for (final l in seed.lines) {
      final rem = seed.remainingQtyBaseOf(l.itemId);
      if (rem <= 0) continue; // الموفي كاملاً لا يُبذر
      remainingByItem[l.itemId] = rem;
      if (!priceByItem.containsKey(l.itemId) && l.unitPriceMinor > 0) {
        priceByItem[l.itemId] = l.unitPriceMinor;
      }
    }
    for (final l in _lines) {
      l.dispose();
    }
    _lines.clear();
    final seedItems = remainingByItem.keys
        .where((id) => _items.any((it) => it.id == id))
        .toList();
    for (final itemId in seedItems) {
      final line = _LineUi()
        ..itemId = itemId
        ..unitLevelId = null; // لا اقتران مستوى تعبئة في التحويل الآني
      line.qty.text = groupDigits(remainingByItem[itemId]!);
      final p = priceByItem[itemId] ?? 0;
      if (p > 0) {
        line.price.text = groupDigits(p);
        line.priceSource =
            S.orderReferencePrice(seed.order.number);
      }
      _lines.add(line);
      _listenLine(line);
    }
    if (_lines.isEmpty) {
      // أمر موفى كاملاً فُتحت نافذته — نموذج فارغ عادي والتحويل الحقيقي
      // حرسه الإغلاق (لا فاتورة على متبقٍ صفري).
      final line = _LineUi();
      _lines.add(line);
      _listenLine(line);
    }
  }

  /// م04 منتقي المردود (س205 — الدفعة الثالثة من فحص الواجهات وفق M3
  /// بأمر المالك «تابع في م06 التكيفي ثم بقية الرابعة»): أصل المردود
  /// من سجله لا من معرفه — نافذة مرشحي الأصل (المرحّل بنوعه المطلوب
  /// حصراً: بيع لمردود البيع وشراء لمردود الشراء) وبحثٌ على القائمة
  /// المحمّلة، والاختيار يبذر النموذج ببذرة الأصل بنمط بذرة التحويل
  /// (س123): المعرف والطرف والمستودع والعملة والأسطر بالمتبقي بعد
  /// مردودات المرحّل (حساب المحرك ذاته) وأسعار الأصل قابلة للتعديل.
  /// **والمسار القائم باقٍ حرفاً**: اليدوي خيار ثانٍ (عرف م02)،
  /// وفتح المردود من تفاصيل الأصل (س203) كما هو، وحرس المحرك
  /// (كمية السطر فوق المتبقي) حارسه الحقيقي بعد التعبئة.
  Future<void> _openReturnPicker() async {
    final expectedKind = _kind == InvoiceKind.saleReturn
        ? InvoiceKind.sale
        : InvoiceKind.purchase;
    final candidates = await widget.db
        .invoiceReturnCandidatesOf(expectedKind.storageValue);
    if (!mounted) return;
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _ReturnPickerSheet(
        candidates: candidates,
        // D-253 (س244): البحث بالرقم أو الطرف أو المادة — اللسان الموحد
        // للجهتين لأن المادة تُبحث في كلتيهما الآن.
        searchHint: S.searchReturnOriginHint,
      ),
    );
    if (picked == null || !mounted) return;
    final seed = await widget.db.invoiceReturnSeedOf(
      originalInvoiceId: picked,
      returnKind: _kind,
    );
    if (!mounted) return;
    if (seed == null) {
      ScaffoldMessenger.of(context).showSnackBar( SnackBar(
        content: Text(
            S.returnSeedFailed),
      ));
      return;
    }
    _applyReturnSeed(seed);
  }

  /// بذرة المردود من الأصل المنتقى — النقدية لا تُمسّ (خيار صاحب
  /// النموذج: مردود نقدي يدخل صندوقه وآجل بذمته) والطرف بحاضر
  /// قائمة الأطراف وإلا مسحٌ آمن (علم بذرة التحويل س123).
  void _applyReturnSeed(InvoiceReturnSeed seed) {
    final pid = seed.partyId;
    setState(() {
      _original.text = '${seed.originalId}';
      _partyId =
          pid != null && _parties.any((p) => p.id == pid) ? pid : null;
      if (seed.warehouseId != null) {
        _warehouseId = seed.warehouseId;
      }
      _currencyId = seed.currencyId;
      for (final l in _lines) {
        l.dispose();
      }
      _lines.clear();
      for (final sl in seed.lines) {
        if (!_items.any((it) => it.id == sl.itemId)) continue;
        final line = _LineUi()
          ..itemId = sl.itemId
          ..unitLevelId = null; // الإدخال بالأساسية كما هو بالتحويل
        line.qty.text = groupDigits(sl.remainingQtyBase);
        if (sl.unitPriceMinor > 0) {
          line.price.text = groupDigits(sl.unitPriceMinor);
          line.priceSource = S.originReferencePrice;
        }
        // س304 (D-307): المردود يرد ضريبته — بذرة سطره لقطة ضريبة
        // الأصل كعرف سعره ذاته (قابلة للتعديل قبل الحفظ).
        if (sl.taxRate > 0) {
          line.tax.text = formatPercentRate(sl.taxRate);
        }
        _lines.add(line);
        _listenLine(line);
      }
      if (_lines.isEmpty) {
        // أصله موفى بمردودات المرحّل كله — نموذج فارغ عادي وحرس
        // المحرك ذو الفحص الحي (كمية السطر فوق المتبقي) حارسه.
        final line = _LineUi();
        _lines.add(line);
        _listenLine(line);
      }
    });
    _prefillFxFromLedger(_currencyId);
    _reloadStock();
  }

  /// تحديث لحظي أثناء الكتابة (س-120/D-115) — كانت بطاقة المجاميع
  /// تتجدد عند تغيّرات القوائم حصراً لا مع كل ضغطة في الحقول.
  void _touch() {
    if (mounted) setState(() {});
  }

  void _listenLine(_LineUi l) {
    l.qty.addListener(_touch);
    l.price.addListener(_touch);
    l.discount.addListener(_touch);
    // س304: ضريبة السطر تجدد المجاميع لحظة كتابتها كأخواتها.
    l.tax.addListener(_touch);
  }

  Future<void> _load() async {
    final boxes = (await widget.db.cashBoxesReport())
        .where((b) => b.isActive)
        .toList();
    final warehouses =
        (await widget.db.warehousesOf()).where((w) => w.isActive).toList();
    final parties = await widget.db.select(widget.db.parties).get();
    final currencies = await widget.db.currenciesOf();
    final items = await widget.db.select(widget.db.items).get();
    final units = await widget.db.select(widget.db.units).get();
    // س-10 (الدفعة 30): مستويات المجموعات وأسعار الأصناف بها — قراءة
    // واحدة عند الفتح كأخواتها (درس لا Future داخل build).
    final groupLevels =
        await widget.db.select(widget.db.unitGroupLevels).get();
    final levelPrices = await widget.db
        .itemLevelPricesForItems([for (final i in items) i.id]);
    // س-132: فهرس الباركودات للبحث السريع — قراءة واحدة عند الفتح،
    // والإضافة من البطاقات تتجدد بفتح جديد للنموذج.
    final barcodes = await widget.db.barcodeIndexByItem();
    // المتاح لكل صنف من المستودع المختار (س-108/D-106 قراءة خالصة) —
    // إصلاح علة س-119 (D-114): القراءة كانت قبل تعيين المستودع الافتراضي
    // فتُقرأ خريطة فارغة أولَ فتح وتبقى حتى تبديل المستودع يدوياً —
    // صار التعيين قبل القراءة فيرى المالك متاح ما رحّله فور فتح النموذج
    // (بلفظه «لم يحدث التطبيق الكمية المتاحة» بعد فاتورة الشراء).
    final wid =
        _warehouseId ?? (warehouses.isEmpty ? null : warehouses.first.id);
    final avail = wid == null
        ? const <int, int>{}
        : await widget.db.stockQuantitiesByItem(warehouseId: wid);
    // س102: خيار الحجز وخريطته مع القراءات الأولى — من البذرة نفسها
    // فلا Future داخل build (درس القوائم الأولية الموثق أعلاه).
    final reserveOn = await widget.db.heldInvoicesReserveQty();
    final reserved = reserveOn && wid != null
        ? await widget.db.heldSaleReservationsByItem(warehouseId: wid)
        : const <int, int>{};
    // اقتراح «الأكثر تداولاً» (F-146/D-183): من المرحّل بعائلة الجهة
    // خلال آخر 90 يوماً — قراءة لا كتابة والقبول بضغطة.
    final sinceIso = DateTime.now()
        .subtract(const Duration(days: 90))
        .toIso8601String()
        .substring(0, 10);
    final usage = await widget.db.partyUsageCounts(
        salesSide: _kind.isSalesSide, sinceIso: sinceIso);
    // س101: الجلسة مع القراءات الأولى — من في الدخول يحدد زرّي الحفظ.
    final session = await loadSession(widget.db);
    // س237 (المرحلة ج — D-235): خيارا سطور الفاتورة مع القراءات
    // الأولى — السطر الحر وملاحظات السطور.
    final freeLineAllowed = await widget.db.invoiceFreeLineAllowed();
    final lineNotesEnabled = await widget.db.invoiceLineNotesEnabled();
    // D-283/D-287 (س272): خيارا الترتيب الموحد وتبنّي آخر سعر.
    final searchOrderKey = await widget.db.searchResultOrderKey();
    final adoptLast = await widget.db.adoptLastPartyPrice();
    // D-312 (س281 — الموجة 6 الدفعة 3): آلية الكلفة المشتقة المعتمدة —
    // الوسطي الافتراضي المعتمد (D-310) والغريب كالغائب بيد المجال.
    final costKey = await widget.db.costMechanismKey();
    // س304 (الموجة 6 الدفعة 3/ب — D-305/D-306): طبقة الضريبة — النسب
    // المفعلة وافتراض المنشأة (للتعبئة عند تثبيت الصنف).
    final taxRates = (await widget.db.taxesOf())
        .where((t) => t.isActive)
        .toList();
    final taxDefaultId = await widget.db.taxDefaultRateId();
    // س305 (الموجة 6 الدفعة 3/ج — D-308): الشرائح المفعلة وافتراض
    // المنشأة وتجاوزات الأصناف كلها (جدول صغير) — الشريحة بجهة البيع
    // حصراً فالشراء ببطاقته (null دوماً).
    final priceTiers = (await widget.db.tiersOf())
        .where((tr) => tr.isActive)
        .toList();
    final tierDefaultId = await widget.db.priceTierDefaultId();
    final tierOverrides = await widget.db.itemTierPriceOverrides();
    var taxDefaultRate100 = 0;
    if (taxDefaultId != null) {
      // تعبئة السطر بالنسبة الفاعلة لا بمعرفها — المعرف اختيار الإعدادات
      // وحقل السطر لسانه نسبته.
      for (final t in taxRates) {
        if (t.id == taxDefaultId) taxDefaultRate100 = t.rate100;
      }
    }
    // D-296 (س275): مجاميع تاريخ الشراء لكل صنف — أساس تكلفة الربح
    // التقديري (كل التاريخ بلا سقف — شراء يخصم مردوده).
    final purchaseTotals = await widget.db.purchaseHistoryTotalsByItem();
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _warehouses = warehouses;
      _parties = parties.where((p) => p.isActive).toList();
      _currencies = currencies;
      _items = items.where((i) => i.isActive).toList();
      _unitNames = {for (final u in units) u.id: u.name};
      _groupLevels = groupLevels;
      _levelPrices = levelPrices;
      _levelNameById = {
        for (final l in groupLevels) l.id: l.name,
      };
      _barcodesByItem = barcodes;
      // IT-1/IT-4 (س345 — م8-2): الفهرس يُبنى مرة هنا مع كل تحميل — لا بكل ضغطة.
      _itemSearchIndex = ItemSearchIndex.build(_items, _barcodesByItem);
      _stockAvail = avail;
      _reserveEnabled = reserveOn;
      _reservedQty = reserved;
      // س237: الخياران مع أخويهما في الحالة.
      _freeLineAllowed = freeLineAllowed;
      _lineNotesEnabled = lineNotesEnabled;
      // D-283/D-287 (س272): الخياران الموحدان مع أخويهما.
      _searchOrder = SearchResultOrder.fromStorage(searchOrderKey);
      _adoptLastPrice = adoptLast;
      // D-312: الآلية السارية مع أخواتها عند الفتح (كل كشف تالٍ
      // يعرض أساسها أساسَه الساري — جواب س280 النافذ).
      _costMechanism = CostMechanism.fromStorage(costKey);
      // س304: الطبقة مع القراءات الأولى — كما أخواتها من الإعدادات.
      _taxRates = taxRates;
      _taxDefaultRate100 = taxDefaultRate100;
      // س305: الشرائح مع أخواتها — والشريحة الجارية افتراض المنشأة
      // عند جهة البيع (D-308) وبلا شريحة بالشراء حرفاً.
      _priceTiers = priceTiers;
      _tierId = _kind.isSalesSide ? tierDefaultId : null;
      _tierDefaultId = tierDefaultId;
      _tierOverrides = tierOverrides;
      // D-296 (س275): المجاميع مع أخواتها — قراءة واحدة عند الفتح.
      _purchaseTotals = purchaseTotals;
      // الافتراضي المعقول لصاحب المنشأة: أول صندوق وأول مستودع نشط —
      // والمستودع المعين قبل قراءة المتاح (إصلاح س-119/D-114 أعلاه).
      _boxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      _warehouseId = wid;
      final base =
          _currencies.where((c) => c.isBase).toList();
      _currencyId = base.isEmpty ? 1 : base.first.id;
      _mostActivePartyId = suggestMostActiveParty(usage);
      _session = session;
      _loaded = true;
    });
    // س123: بذرة التحويل بعد جاهزية القوائم — النوع والطرف والمستودع
    // والعملة والأسطر، ثم قراءة المتاح والحجز بالمستودع المبذور (القراءة
    // الأولى كانت بقدر الافتراضي قبل البذرة) ولقطة الصرف بعملته.
    if (widget.conversionSeed != null) {
      setState(() => _applyConversionSeed());
      await _reloadStock();
      await _prefillFxFromLedger(_currencyId);
    }
    // س251/D-280 (بكلمة المالك «نفذ حماية الفقدان» و«نفذ ما هو عليه
    // العرف»): لقطة النقاوة بعد اكتمال التحميل والبذرة — حرس المغادرة
    // يقارن صورة النموذج بها فما تغير عنها محتوى غير محفوظ يُوقف على
    // نافذة القرار لا يُضيع بصمت الزر الراجع (عرف الصناعة القياسي).
    _capturePristineFormState();
  }

  /// س251/D-280: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// س251/D-280: صورة المحتوى القابل للتحرير — الأطراف والتواريخ
  /// والعملة والنقدية والوصف والخصم وأسطر البنود (بحث الصنف عابر فلا
  /// يدخل الصورة — والسطر الحر وصفه محتوى فيدخل).
  String _serializeFormState() => [
        '$_partyId|$_warehouseId|$_currencyId|$_isCash|$_boxId|$_tierId',
        _date.text,
        _narration.text,
        _discount.text,
        _fxRate.text,
        for (final l in _lines)
          '${l.isFree}|${l.itemId}|${l.unitLevelId}|'
          '${l.qty.text}|${l.price.text}|${l.discount.text}|'
          '${l.note.text}|${l.description.text}',
      ].join('¶');

  void _capturePristineFormState() =>
      _pristineSnapshot = _serializeFormState();

  /// س251/D-280: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  /// تحديث خريطة المتاح بعد تبديل المستودع (س-108/D-106) — وس102:
  /// وخريطة الحجز معها فلا يرى المستخدم حجوزات مستودع غريب.
  Future<void> _reloadStock() async {
    final wid = _warehouseId;
    if (wid == null) return;
    final avail = await widget.db.stockQuantitiesByItem(warehouseId: wid);
    final reserveOn = await widget.db.heldInvoicesReserveQty();
    final reserved = reserveOn
        ? await widget.db.heldSaleReservationsByItem(warehouseId: wid)
        : const <int, int>{};
    if (!mounted) return;
    setState(() {
      _stockAvail = avail;
      _reserveEnabled = reserveOn;
      _reservedQty = reserved;
    });
  }

  /// إعادة تحميل آخر الأسعار الفعلية للطرف المختار (F-146/D-183) —
  /// تُستدعى عند تعيين الطرف أو مسحه، وبلا طرف تكون الخريطة فارغة في
  /// يُقترح المرجعي كالعادة. قراءة لا كتابة.
  Future<void> _reloadLastPrices() async {
    final pid = _partyId;
    if (pid == null) {
      if (mounted) setState(() => _lastPrices = {});
      return;
    }
    final prices = await widget.db.lastPricesForParty(
        partyId: pid, salesSide: _kind.isSalesSide);
    if (!mounted) return;
    setState(() => _lastPrices = prices);
  }

  /// اسم الطرف من قائمة الجهة — وسم الاقتراح وحده لا منطق.
  String? _partyName(int? id) {
    if (id == null) return null;
    for (final p in _parties) {
      if (p.id == id) return p.name;
    }
    return null;
  }

  @override
  void dispose() {
    _date.dispose();
    _due.dispose();
    _fxRate.dispose();
    _discount.dispose();
    _original.dispose();
    _narration.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  /// الأطراف المناسبة لجهة الفاتورة: البيع ومردوده عملاء والشراء
  /// ومردوده موردون (خريطة الترحيل 05 §6 — الذمة على 112 أو 211).
  List<Party> get _sideParties => _parties
      .where((p) =>
          p.kind == (_kind.isSalesSide ? 'customer' : 'supplier'))
      .toList();

  /// الوحدة الأساسية للصنف المختار — إدخال م1 بها حصراً.
  int? _baseUnitIdOf(int? itemId) {
    if (itemId == null) return null;
    for (final i in _items) {
      if (i.id == itemId) return i.baseUnitId;
    }
    return null;
  }

  /// مستويات مجموعة الصنف — مرشّحو قائمة الوحدة بالسطر (س-10).
  List<UnitGroupLevel> _levelsOfItem(int? itemId) {
    final gid = _itemOf(itemId)?.unitGroupId;
    if (gid == null) return const [];
    return _groupLevels.where((l) => l.groupId == gid).toList();
  }

  /// عامل مستوى التعبئة من الحمولة الأولية — والأساسية 1 (المستويات
  /// لا تُحذف نمط المراجع 03 §6-3 فالغائب فقط بيانات تالفة يعامل
  /// كالأساسية حفاظاً على المسار).
  int _factorOfLevel(int levelId) {
    for (final l in _groupLevels) {
      if (l.id == levelId) return l.factor;
    }
    return 1;
  }

  /// لقطة الصرف: الأساسية لقطتها المحايدة (D-082) وغيرها من الحقل
  /// — والفراغ صفر يلتقطه مدقق البنية برسالته (InvoiceFxRateInvalid).
  /// س418 (الدولرة — معالجة الثغرات): الإدخال إنساني عشري (15000 أو
  /// 15000.5) كشاشة العملات ذاتها — المقياس ×10⁶ يبقى تخزيناً خالصاً.
  int get _fx => _currencyId == 1
      ? baseCurrencyFxRate
      : parseMoneyMinor(_fxRate.text.trim(), fxRateMinorDigits);

  /// تعبئة لقطة الصرف من آخر سعر مسجل بالجدول (F-121/D-194) — الجدول
  /// يملأ الافتراض فحسب: الحقل المكتوب يدوياً لا يُمس (D-070 اللقطة
  /// اليدوية باقية) وبلا سجل يبقى الحقل فارغاً ليدخله المالك.
  Future<void> _prefillFxFromLedger(int currencyId) async {
    if (currencyId == 1) return;
    if (_fxRate.text.trim().isNotEmpty) return;
    final rate = await widget.db.latestExchangeRate(currencyId);
    if (!mounted || rate == null) return;
    if (_fxRate.text.trim().isNotEmpty) return;
    // س418: المعَبأ بلسان الإنسان (15000) لا المكبَّر (15000000).
    setState(() => _fxRate.text = displayRateToBase(rate.rateToBase));
  }

  int _parsed(TextEditingController c) => parseGroupedInt(c.text.trim());

  /// D-298 (س275): المبلغ الثابت من الحقل بالنمط الحالي — null خارجه
  /// (نمط النسبة أو فراغ/صفر فلا خصم: الموجب حصراً هو المعتمد).
  int? _fixedDiscountOrNull() {
    if (_discountMode != _DiscountMode.fixed) return null;
    final v = _parsed(_discount);
    return v > 0 ? v : null;
  }

  /// D-298 (س275): مجموع قيم الأسطر الخام — مفتاح ترجمة النمطين
  /// بينهما (عرض فحسب؛ الحساب المقيَّد بمحرك المجال حصراً).
  int _linesGrossSumMinor() {
    var sum = 0;
    for (final l in _lines) {
      sum += _parsed(l.qty) * _parsed(l.price) - _parsed(l.discount);
    }
    return sum;
  }

  /// D-298 (س275): تبديل نمط الخصم — القيمة القائمة تُترجم للنمط
  /// الجديد فلا يضيع ما كتب المالك: النسبة تترجم مبلغها المقيَّد
  /// بصيغة المجال ذاتها (النصف بعيداً عن الصفر)، والمبلغ يترجم نسبته
  /// المكافئة بخانتين عشريتين (تقديرٌ للعرض فالتحرير بعده للإنسان،
  /// والمقيَّد بالنمط لا يمس) — وبطاقة المجاميع تري الصادق فوراً.
  void _switchDiscountMode(_DiscountMode mode) {
    if (mode == _discountMode) return;
    final subtotal = _linesGrossSumMinor();
    if (mode == _DiscountMode.fixed) {
      final rate100 = parsePercentRate100(_discount.text);
      final amount = (subtotal * rate100 + 5000) ~/ 10000;
      _discount.text = amount > 0 ? groupDigits(amount) : '';
    } else if (subtotal > 0) {
      final amount = _parsed(_discount);
      if (amount > 0) {
        final rate100 = (amount * 10000 + subtotal ~/ 2) ~/ subtotal;
        _discount.text = _percentText(rate100);
      } else {
        _discount.text = '';
      }
    } else {
      _discount.text = '';
    }
    _discountMode = mode;
  }

  /// D-298 (س275): نص النسبة بخانتين عشريتين بلا أذناب الأصفار —
  /// (350 → «3.5» و333 → «3.33» و1000 → «10»).
  String _percentText(int rate100) {
    if (rate100 % 100 == 0) return '${rate100 ~/ 100}';
    var t = (rate100 / 100).toStringAsFixed(2);
    while (t.endsWith('0')) {
      t = t.substring(0, t.length - 1);
    }
    if (t.endsWith('.')) t = t.substring(0, t.length - 1);
    return t;
  }

  /// السعر الافتراضي (D-287 بس272 — بكلمة المالك «الافتراضي دائماً
  /// سعر البطاقة» وبموافقته): **المرجعي (سعر البطاقة) هو الافتراضي
  /// دوماً** وآخر سعر فعلي مع الطرف لا يُقترض إلا بخيار الإعدادات
  /// «تبنّي آخر سعر للطرف» (نسخٌ لافتراض F-146/D-183 القديم بلا خيار)
  /// — بلسان س-108/D-107 ذاته: بيع ومردوده ← اتجاه البيع، شراء
  /// ومردوده ← اتجاه الشراء — و«بلا سعر بعد» (الصفر س6) يبقى الحقل
  /// فارغاً لا صفراً. ومصدر السعر المُقترض أو المختار من قائمة آخر
  /// ثلاثة يوسم على السطر ليُرى لا يُخفى، وبعد تعديل الإنسان يبقى
  /// رقمه هو رقمه (قبول بشري دائماً) — والقائمة نفسها معروضة تحت
  /// حقل السعر للطرف فالاختيار منها صريح بنقرة.
  void _fillDefaultPrice(_LineUi line) {
    final item = _itemOf(line.itemId);
    if (item == null) return;
    // س305 (D-308): الشريحة المختارة بترويسة المستند أساس تسعير أسطر
    // البيع — بذر السطر سعر شريحته (تجاوز الصنف المطلق أولى ثم الاشتقاق
    // من سعر الأساس) بوسم مصدره — وتبنّي آخر سعر للطرف يسري بلا شريحة
    // (قائمة السعر المختارة أولاً بأسعارها — D-287 كامل بوضعه).
    if (_kind.isSalesSide && _tierId != null) {
      final minor = _tierPriceOf(item);
      line.price.text = minor > 0 ? groupDigits(minor) : '';
      line.priceSource =
          minor > 0 ? S.linePriceSourceTier(_tierName(_tierId!)) : null;
      return;
    }
    final reference =
        _kind.isSalesSide ? item.salePriceMinor : item.purchasePriceMinor;
    final last = _lastPrices[line.itemId]?.firstOrNull;
    // ن-69 (م8-4): الاقتراض بعملته ووحدته — لا يُقترض تلقائياً سعر
    // بعملة أخرى (ليرة في فاتورة دولار) ولا سعر وحدة تعبئة (كرتونة)
    // في سطر أساسي: رقمٌ بلسان غير لسانه لا يُلصق تخميناً، فيسقط
    // الاقتراح إلى سعر البطاقة — والقائمة تحت حقل السعر باقية
    // للاختيار الصريح بنقرة (D-278).
    final adoptableLast = (last != null &&
            last.currencyId == _currencyId &&
            last.factor == 1)
        ? last
        : null;
    final minor = suggestLinePriceMinor(
        lastActualPriceMinor: adoptableLast?.priceMinor,
        referencePriceMinor: reference,
        adoptLastPartyPrice: _adoptLastPrice);
    line.price.text = minor > 0 ? groupDigits(minor) : '';
    line.priceSource =
        (_adoptLastPrice && adoptableLast != null && adoptableLast.priceMinor > 0 && minor == adoptableLast.priceMinor)
            ? S.lastPriceWithParty(_partyName(_partyId) ?? S.partyLabel, adoptableLast.docLabel)
            : null;
  }

  /// تعبئة سعر وحدة الاختيار (س-10): من أسعار المستويات المخزنة (لقطة
  /// الدفعة 27 — آلياً مشتقة ويدوياً مكتوبة)، وغيابها اشتقاق لحظي من
  /// الأساسية بعامل المستوى بمحرك المجال ذاته (D-187) — واقتراحٌ
  /// بقبول بشري كالسعر الافتراضي، والتعديل بعده رقم الإنسان هو رقمه
  /// (لقطة السعر في سطر المستند كما هي بلا مساس — D-187).
  void _fillLevelPrice(_LineUi line) {
    final levelId = line.unitLevelId;
    if (levelId == null) {
      _fillDefaultPrice(line);
      return;
    }
    // س305 (D-308): الشريحة أساس التسعير كله — سعر الشريحة تُشتق منه
    // مستويات التعبئة بعاملها (وليس أسعار المستويات المخزنة — ذاك
    // تسعير البطاقة بلا شريحة) بلسان الشريحة وسمَ مصدره.
    final tierId = _tierId;
    if (_kind.isSalesSide && tierId != null) {
      final factor = _factorOfLevel(levelId);
      final item = _itemOf(line.itemId);
      final tierBase = item == null ? 0 : _tierPriceOf(item);
      final minor = derivedLevelPriceMinor(
          basePriceMinor: tierBase, factor: factor);
      line.price.text = minor > 0 ? groupDigits(minor) : '';
      line.priceSource = minor > 0
          ? S.linePriceSourceTier(_tierName(tierId))
          : null;
      return;
    }
    final factor = _factorOfLevel(levelId);
    final stored = _levelPrices[line.itemId]?[levelId];
    final item = _itemOf(line.itemId);
    final baseMinor = _kind.isSalesSide
        ? (item?.salePriceMinor ?? 0)
        : (item?.purchasePriceMinor ?? 0);
    final minor = stored != null
        ? (_kind.isSalesSide ? stored.$1 : stored.$2)
        : derivedLevelPriceMinor(basePriceMinor: baseMinor, factor: factor);
    line.price.text = minor > 0 ? groupDigits(minor) : '';
    line.priceSource = stored != null
        ? S.storedPriceOf(_levelNameById[levelId] ?? S.levelLabel)
        : S.derivedFromBase(factor);
  }

  /// س305 (D-308): تبديل الشريحة بترويسة الفاتورة يعيد تسعير أسطر
  /// الأصناف كلها بسعر شريحتها («مع إمكانية تغييره في الفاتورة من
  /// الترويسة» بحرفه) — والسطر الحر لا يُمس (بلا صنف) والكميات
  /// والخصومات وضريبة السطر لا تتغير حرفاً — والاختيار الفارغ
  /// (بلا شريحة) يعيد سعر البطاقة كما كان قبل الدفعة.
  void _switchTier(int? newTierId) {
    setState(() => _tierId = newTierId);
    for (final line in _lines) {
      if (line.itemId == null) continue;
      if (line.unitLevelId == null) {
        _fillDefaultPrice(line);
      } else {
        _fillLevelPrice(line);
      }
    }
  }

  /// إجمالي السطر الخام — الكمية بوحدة الاختيار × سعرها − خصم السطر
  /// (س-120/D-115 وس-10: السعر لوحدة الاختيار) — وبالأساسية مطابق
  /// القائم، ويُعرض لحظياً في بطاقة البند.
  int _lineGrossMinor(_LineUi line) =>
      _parsed(line.qty) * _parsed(line.price) - _parsed(line.discount);

  /// D-294 (س274) وD-296 (س275) وD-300 (س276 — بجواب المالك على
  /// تجربة 0.308 «أعرض أربعة أرقام: حسب التكلفة الوسطي/آخر شراء/أعلى
  /// شراء/أدنى شراء»): أسس تكلفة وحدة السطر الأربعة — متوسط أسعار
  /// الشراء الفعلية من التاريخ كله بمرجحية الكمية (شراء يخصم مردوده
  /// — D-296) وقيمة سطر الشراء الأحدث وأقصى وأدنى كلفة وحدة فعلية
  /// بين أسطر الشراء (D-300)، كل غائب من تاريخه فسعر البطاقة — بمحرك
  /// المجال النقي (purchaseCostBasesMinor) مشتقاً لوحدة السطر بمحرك
  /// الاشتقاق ذاته (D-187)، أو أسس null حين لا مصدر معروف — فبلا
  /// سعر شراء لا ربح يُخمَّن.
  PurchaseCostBases? _lineCostBasesMinor(_LineUi line) {
    final item = _itemOf(line.itemId);
    if (item == null) return null;
    final totals = _purchaseTotals[line.itemId];
    final factor = line.unitLevelId == null
        ? 1
        : _factorOfLevel(line.unitLevelId!);
    int? derive(int? minor) {
      if (minor == null || minor <= 0) return null;
      return derivedLevelPriceMinor(basePriceMinor: minor, factor: factor);
    }
    final bases = purchaseCostBasesMinor(
      purchaseSpendMinor: totals?.spendBaseMinor,
      purchaseQtyBase: totals?.qtyBase ?? 0,
      lastPurchaseLineTotalMinor: totals?.lastLineTotalBaseMinor,
      lastPurchaseLineQtyBase: totals?.lastLineQtyBase ?? 0,
      highestPurchaseLineUnitCost: totals?.highestLineUnitCostBase,
      lowestPurchaseLineUnitCost: totals?.lowestLineUnitCostBase,
      cardPurchasePriceMinor: item.purchasePriceMinor,
    );
    return PurchaseCostBases(
      averageUnitCostMinor: derive(bases.averageUnitCostMinor),
      lastPurchaseUnitCostMinor: derive(bases.lastPurchaseUnitCostMinor),
      highestPurchaseUnitCostMinor: derive(bases.highestPurchaseUnitCostMinor),
      lowestPurchaseUnitCostMinor: derive(bases.lowestPurchaseUnitCostMinor),
    );
  }

  /// س276 (D-300): هل لهذا السطر محل في مسودة البناء؟ — الأسطر
  /// المجهزة (لا صنف ولا كمية ولا سعر ولا حر) لا تدخل المسودة متى
  /// وجد محتوى (عقد _buildDraft ذاته حرفاً — فربح الإجمالي يطابق
  /// المجاميع المعروضة حرفاً).
  bool _lineEntersDraft(_LineUi l) =>
      l.isFree ||
      l.itemId != null ||
      _parsed(l.qty) != 0 ||
      _parsed(l.price) != 0;

  /// س276 (D-300): أسطر المسودة بترتيبها — الفارغة كلها تدخل (فيرفضها
  /// المدقق برسالته) وذات المحتوى يدخل أسطرها المعبأة فقط — مرآة
  /// _buildDraft حرفاً فلا انفراج بين ربح الإجمالي المعروض والمجاميع
  /// المحسوبة.
  Iterable<_LineUi> _draftLineUis() {
    if (!_lines.any(_lineEntersDraft)) return _lines;
    return _lines.where(_lineEntersDraft);
  }

  /// س276 (D-300): أزواج الأسس الأربعة بمفاتيحها وترتيبها الثابت —
  /// الوسطي فآخر شراء فأعلى فأدنى (ترتيب جواب المالك بكلمته).
  List<(String, int?)> _basisEntries(PurchaseCostBases bases) => [
        ('avg', bases.averageUnitCostMinor),
        ('last', bases.lastPurchaseUnitCostMinor),
        ('high', bases.highestPurchaseUnitCostMinor),
        ('low', bases.lowestPurchaseUnitCostMinor),
      ];

  /// إضافة بند جديد وتركيز حقل الكمية فيه (س-109/D-110) — الإدخال
  /// بلوحة المفاتيح كاملاً بلا مسك الفأرة عند نهاية كل بند.

  /// س237 (D-235 — المرحلة ج): خانتا سياسات البيع — السطر الحر
  /// وملاحظات السطور (تُقرآن مع قراءات _load الأولى).
  bool _freeLineAllowed = false;
  bool _lineNotesEnabled = false;

  void _addLineFocused() {
    setState(() {
      _lines.add(_LineUi());
    });
    _listenLine(_lines.last);
    // بعد إعادة البناء — التأجيل يعطي الإطار فرصة التركيب.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_lines.last.qtyFocus);
      }
    });
  }

  /// البنود ذات الصنف الفارغ — مسار البحث السريع يملأ الأول أولاً.
  _LineUi? get _firstEmptyLine {
    for (final l in _lines) {
      if (l.itemId == null) return l;
    }
    return null;
  }

  /// D-274 (عقد الصبّ القائم حرفاً بس225): صبّ المحدد من منتقي ملء
  /// الشاشة أسطراً — كل صنف بترتيب اختياره، يملأ أول سطر فارغ أولاً
  /// ثم يضيف الجديد، بحقل كمية فارغ يملؤه المستخدم بنفسه (بلا كمية
  /// افتراضية) وسعره الافتراضي (س-108/D-287)، والتركيز بعد البناء
  /// على كمية أول مضاف فتمرّ الكميات بالتوالي — وحرس الحفظ القائم
  /// يمنع الصفر والسالب فلا يُحفظ سطر بلا كمية.
  void _addItemsToLines(List<int> itemIds) {
    if (itemIds.isEmpty) return;
    _LineUi? firstAdded;
    setState(() {
      for (final id in itemIds) {
        var target = _firstEmptyLine;
        if (target == null) {
          final line = _LineUi();
          _lines.add(line);
          _listenLine(line);
          target = line;
        }
        target.itemId = id;
        target.unitLevelId = null; // تغيير الصنف يعيد الوحدة للأساسية
        _fillDefaultPrice(target);
        // س304 (D-307): ضريبة السطر تُبذر مع سعره بتثبيت صنفه.
        final item = _items.where((it) => it.id == id).toList();
        if (item.isNotEmpty) _fillDefaultTax(target, item.first);
        target.qty.text = '';
        firstAdded ??= target;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final added = firstAdded;
      if (added != null) {
        FocusScope.of(context).requestFocus(added.qtyFocus);
      }
    });
  }

  /// D-284 (س272): بوابة الصبّ الجماعي المستقلة — زر «اختيار أصناف
  /// متعددة» بجوار «إضافة سطر» يفتح المنتقي بلا مرشّح (من دون نص
  /// بحث يبدأ المستخدم من القائمة كلها).
  Future<void> _openMultiPick() async {
    final picked = await Navigator.of(context).push<List<int>>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ItemPickerSheet(
          items: _items,
          barcodesByItem: _barcodesByItem,
          order: _searchOrder,
          subtitleOf: _itemSubtitle,
          searchIndex: _itemSearchIndex,
        ),
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      _addItemsToLines(picked);
    }
  }

  /// D-286 (س272 — الإضافة الفورية للصنف): بطاقة الصنف **الكاملة**
  /// القائمة نفسها (بلا نموذج مكرر — وفاء «عرض البطاقة كاملة» بكلمة
  /// المالك «لأن المستخدم كسول وقد لا يعود») معبأة الاسم من البحث،
  /// موسومة العجالة للمتابعة — وبعد الحفظ يعود معرفها فيثبت في سطره
  /// الطالب فوراً بلا فقد سياق.
  Future<int?> _quickCreateItemFor(int index, String typed) async {
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ItemEditScreen(
          db: widget.db,
          prefillName: typed,
          quickCreate: true,
        ),
      ),
    );
    if (id == null || !mounted) return null;
    await _load();
    if (!mounted) return null;
    final it = _itemOf(id);
    if (it != null && index >= 0 && index < _lines.length) {
      _fixItemLine(index, it);
    }
    return id;
  }

  /// D-286 (س272 — الإضافة الفورية للطرف): بطاقة الطرف الكاملة معبأة
  /// الاسم والنوع من جهة المستند (بيع ← عميل، شراء ← مورد — استنتاج
  /// قابل للتغيير بيد المستخدم) — وبعد الحفظ يعود معرفها فيُختار في
  /// الحقل فوراً.
  Future<int?> _quickCreateParty(String typed) async {
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PartyEditScreen(
          db: widget.db,
          prefillName: typed,
          prefillKind: _kind.isSalesSide ? 'customer' : 'supplier',
          quickCreate: true,
        ),
      ),
    );
    if (id == null || !mounted) return null;
    await _load();
    if (!mounted) return null;
    setState(() => _partyId = id);
    await _reloadLastPrices();
    return id;
  }

  /// D-286: السطر الحر من صفه في لوحة النتائج (س237 D-235 بنمطه
  /// القائم — الوصف معبأ من النص المدخل).
  void _makeFreeLine(int index, String typed) {
    final line = _lines[index];
    setState(() {
      line.isFree = true;
      line.description.text = typed;
      line.itemId = null;
      line.unitLevelId = null;
      line.itemQuery.clear();
    });
    FocusScope.of(context).requestFocus(line.qtyFocus);
  }

  /// D-285: الطرف المختار من قائمة الجهة (لسان الحقل الموحد).
  Party? _partyOf(int? id) {
    if (id == null) return null;
    for (final p in _parties) {
      if (p.id == id) return p;
    }
    return null;
  }

  Item? _itemOf(int? itemId) {
    if (itemId == null) return null;
    for (final i in _items) {
      if (i.id == itemId) return i;
    }
    return null;
  }

  CashBoxReportRow? _boxOf(int? boxId) {
    if (boxId == null) return null;
    for (final b in _boxes) {
      if (b.boxId == boxId) return b;
    }
    return null;
  }

  InvoiceDraft _buildDraft() {
    // س237 (D-235): الأسطر الفارغة المجهزة (لا صنف ولا كمية ولا
    // حر — سطر Enter التالي بعينه) لا تدخل المسودة متى وجد محتوى —
    // فجهيز السطر التالي إعداد واجهة لا بند فاتورة — وبالنموذج
    // الفارغ كله يبقى سطره فيُرفض برسالته المعهودة (س-87 كما كان).
    // س276 (D-300): المرآة _draftLineUis ذاتها تُغذي ربح الإجمالي
    // فلا انفراج بين المجاميع والربح المعروض (عقد واحد للطرفين).
    final lines = [
      for (final l in _draftLineUis())
        InvoiceLineDraft(
            // س237: السطر الحر بلا صنف — صفر توكيدياً (المجمعات
            // تجريه والخطة تتخطاه) ووصفه وملاحظته مع السطر.
            itemId: l.isFree ? 0 : (l.itemId ?? 0),
            unitId: l.isFree ? 0 : (_baseUnitIdOf(l.itemId) ?? 0),
            // س-10 (الدفعة 30): بالتعبئة الكمية بوحدة المستوى والأساسية
            // بعاملها واللقطة بالمستوى، وبالأساسية ما اعتاد م1 حرفاً
            // (qty = null فتساوي qtyBase).
            qty: l.unitLevelId == null ? null : _parsed(l.qty),
            unitLevelId: l.unitLevelId,
            qtyBase: _parsed(l.qty) *
                (l.unitLevelId == null
                    ? 1
                    : _factorOfLevel(l.unitLevelId!)),
            unitPriceMinor: _parsed(l.price),
            discountMinor: _parsed(l.discount),
            // س304 (D-307): لقطة ضريبة السطر — وبلا طبقة معرّفة
            // صفر دوماً (خارج يُدقق بالمجال برسالته).
            taxRate:
                _taxActive ? parsePercentRate100(l.tax.text) : 0,
            isFree: l.isFree,
            description: l.isFree ? l.description.text : null,
            note: l.note.text.trim().isEmpty ? null : l.note.text.trim(),
          ),
    ];
    return InvoiceDraft(
      kind: _kind,
      dateText: _date.text.trim(),
      dueDateText:
          _due.text.trim().isEmpty ? null : _due.text.trim(),
      partyId: _isCash ? null : _partyId,
      cashBoxId: _isCash ? _boxId : null,
      warehouseId: _warehouseId,
      currencyId: _currencyId,
      fxRate: _fx,
      // س-117/D-112: النسبة تُقرأ عشرية وتُخزن ×100 (3.5 → 350) —
      // وD-298 (س275): نمط المبلغ يقيَّد بالمبلغ حرفاً والنسبة صفراً
      // (الحصر متبادل بمدقق المجال).
      discountRate: _discountMode == _DiscountMode.rate
          ? parsePercentRate100(_discount.text)
          : 0,
      discountFixedDocMinor: _fixedDiscountOrNull(),
      originalInvoiceId: _kind.isReturn
          ? (int.tryParse(_original.text.trim()))
          : null,
      // س123: مرجع أمر التحويل — من البذرة حصراً ففاتورة الأزرار
      // الأربعة والأرشيف حرة كما كانت (الغائب null فلا مساس).
      orderId: widget.conversionSeed?.order.id,
      // س305 (D-308): شريحة التسعير المختارة بالترويسة — سجلُّ المستند
      // أيَّ شريحة سعّرته (جهة البيع حصراً — الشراء null دوماً) بلا أي
      // أثر حسابي (الأسطر أسعارها لقطاتها كما كانت دائماً).
      priceTierId: _kind.isSalesSide ? _tierId : null,
      narration:
          _narration.text.trim().isEmpty ? null : _narration.text.trim(),
      lines: lines,
    );
  }

  // ═══ F-164: تنبيه حد الائتمان — «البائع يرى ويقرر» (رسالة لا منع) ═══

  /// فحص السقف قبل الترحيل — نطاقه الصادق: **بيع آجل** (طرف بلا صندوق)
  /// لطرف له سقف معرف. فالشراء ذمّتُنا على المورد لا ائتمانُ عميل،
  /// والنقدي لا ذمة له، والمسودة لا تولد ذمة أصلاً. الرصيد من تقرير
  /// الذمم ذاته (منبع س-105/D-106 الواحد — لا حساب موازٍ).
  Future<_CreditWarning?> _creditLimitWarning(InvoiceDraft draft) async {
    if (draft.kind != InvoiceKind.sale) return null;
    if (draft.partyId == null || draft.cashBoxId != null) return null;
    Party? party;
    for (final p in _parties) {
      if (p.id == draft.partyId) party = p;
    }
    if (party == null || party.creditLimitBaseMinor == null) return null;
    final rows = await widget.db.receivablesPayablesReport();
    var net = 0;
    for (final r in rows) {
      if (r.partyId == party.id) {
        net = r.direction == PartyBalanceDirection.theyOweUs
            ? r.amountMinor
            : -r.amountMinor;
      }
    }
    // الإجمالي بمحرك المجال النقي ذاته — الرقم المُخزَّن لاحقاً حرفاً
    // (بالخصم الموزع ومكافئ الأساس) لا تقديرٌ موازٍ له.
    final totals = computeInvoiceTotals(draft);
    final excess = creditLimitExcessBaseMinor(
      creditLimitBaseMinor: party.creditLimitBaseMinor,
      netDebitBaseMinor: net,
      invoiceTotalBaseMinor: totals.totalBaseMinor,
    );
    if (excess == null) return null;
    return _CreditWarning(
      partyName: party.name,
      limitMinor: party.creditLimitBaseMinor!,
      netAfterMinor: net + totals.totalBaseMinor,
      excessMinor: excess,
    );
  }

  /// نافذة الرسالة: الأرقام كلها معروضة (الحصيلة والسقف والفائض) —
  /// و«حفظ على أي حال» مفتاحٌ صريح بالقرار، والرجوع يترك النموذج كما هو.
  Future<bool> _confirmCreditLimit(_CreditWarning w) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:  Text(S.creditLimitExceededTitle),
        content: Text(
          S.creditLimitExceededBody(w.partyName, formatMinorAmount(w.netAfterMinor), formatMinorAmount(w.limitMinor), formatMinorAmount(w.excessMinor)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:  Text(S.backToEdit),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:  Text(S.saveAnyway),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  Future<void> _save({required bool post}) async {
    if (_busy) return;
    final draft = _buildDraft();
    // الحرس الأول بالواجهة — مدقق البنية النقي ذاته الذي يمسك المحرك
    // فتُعرض الأخطاء العربية ذاتها مرتين متسقتين لا اختلافَ بينهما.
    final structure = validateInvoiceDraftStructure(draft);
    if (structure.isNotEmpty) {
      // D-288 (س272): الأخطاء الموحدة — لا بطاقة صامتة بأعلى النموذج
      // (شكوى المالك: «تظهر رسالة الخطأ في أعلى الشاشة وهي غير مرئية،
      // أكرر الضغط دون استجابة») بل إشعار قرب الزر يسمّي السبب ووسم
      // الحقل تحت نفسه والكشف التلقائي إلى أوله.
      _applySaveErrors(structure);
      return;
    }
    // F-164: تنبيه حد الائتمان عند الترحيل حصراً — المسودة لا تولد ذمة
    // أصلاً، والرسالة لا منع: «البائع يرى ويقرر» (الوجه اللين، س2).
    if (post) {
      final warning = await _creditLimitWarning(draft);
      if (warning != null) {
        if (!mounted) return;
        final proceed = await _confirmCreditLimit(warning);
        if (!proceed) return; // «رجوع للتعديل» — لا كتابة ولا انشغال
      }
    }
    setState(() {
      _busy = true;
    });
    try {
      final id = await widget.db.createInvoiceDraft(draft);
      if (post) {
        await widget.db.postInvoice(id);
      } else if (_session != null) {
        // س164: حدث هوية المنشئ على كل مسودة (كانت تقديم المعلقات
        // س101) — تدقيقٌ وبوابةُ فصل الأيدي لا شرطُ حفظ: فشلُه لا
        // يُفشل المسودة المحفوظة أصلاً (المسودة هي المستند)، والترحيل
        // يتحقق بحالة الفاتورة لا بحدثه — والغائب «غير معروف» صادق
        // والبوابة تحكمه.
        try {
          await widget.db.recordInvoiceSubmission(id,
              userId: _session!.user.id,
              userName: _session!.user.name,
              roleName: _session!.role.name);
        } catch (e) {
          await dqLog(widget.db, e, context: 'invoice.submission');
        }
      }
      if (!mounted) return;
      // س119: الترحيل يعيد معرف الفاتورة كي يفتح أمرَ الطباعة بنسختَيه
      // عند المنادي، والمسودة والإرسال للاعتماد يعيدان true كالقائم.
      Navigator.of(context).pop(post ? id : true);
    } on InvoiceValidationException catch (e) {
      await dqLog(widget.db, e, context: 'invoice.save');
      if (!mounted) return;
      // D-288: أخطاء المحرك بالإشعار الموحد كذلك — الزر لا يفشل
      // صامتاً أبداً — ن-78 (م10): ومبالغها بلسان عملتيها.
      setState(() => _busy = false);
      showSaveErrorsBar(
          context,
          [
            for (final err in e.errors)
              describeInvoiceValidationError(err,
                  doc: _messageCurrencyOf(draft.currencyId),
                  base: _baseMessageCurrency)
          ]);
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.save');
      if (!mounted) return;
      setState(() => _busy = false);
      showSaveErrorsBar(context, ['$e${dqTag(e)}']);
    }
  }

  /// D-288 (س272): تطبيق أخطاء الحفظ — الإشعار يسمّي أولها ويلحق
  /// عدد البقية، وكل خطأ يوسم حقل نفسه (الرأس أو سطره)، والكشف
  /// التلقائي إلى أول حقل موسوم (بحسب ترتيب الأخطاء ذاته).
  void _applySaveErrors(List<InvoiceValidationError> errors) {
    // ن-78 (م10): مبالغ الرسائل بلسان عملتي المستند والأساس.
    final texts = [
      for (final e in errors)
        describeInvoiceValidationError(e,
            doc: _messageCurrencyOf(_currencyId),
            base: _baseMessageCurrency)
    ];
    final ordered = <GlobalKey<State<StatefulWidget>>>[];
    setState(() {
      _dateError = null;
      _dueError = null;
      _partyError = null;
      _boxError = null;
      _fxError = null;
      for (final l in _lines) {
        l.qtyError = null;
        l.priceError = null;
        l.descError = null;
      }
      for (var i = 0; i < errors.length; i++) {
        final e = errors[i];
        final t = texts[i];
        if (e is InvoiceDateInvalid) {
          _dateError = t;
          ordered.add(_dateKey);
        } else if (e is InvoiceDueDateInvalid) {
          // ن-54 (م8-4): خطأ الاستحقاق بحقله — مرساة التنبيهات.
          _dueError = t;
          ordered.add(_dueKey);
        } else if (e is InvoiceMissingPaymentSide) {
          if (_isCash) {
            _boxError = t;
            ordered.add(_boxKey);
          } else {
            _partyError = t;
            ordered.add(_partyKey);
          }
        } else if (e is InvoiceFxRateInvalid) {
          _fxError = t;
          ordered.add(_fxKey);
        } else if (e is InvoiceLineQtyInvalid) {
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].qtyError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceLineQtyAboveCeiling) {
          // ن-70 (م8-4): سقف الكمية بحقل كميته — بعين أخيه السالب.
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].qtyError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceLinePriceAboveCeiling) {
          // ن-70 (م8-4): سقف السعر بحقل سعره — بعين أخيه السالب.
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].priceError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceFreeLinePriceRequired) {
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].priceError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceLinePriceInvalid) {
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].priceError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceLineDescriptionRequired) {
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].descError = t;
            ordered.add(_lines[idx].lineKey);
          }
        }
        // ما سوى ذلك (لا أسطر، والصفر الإجمالي، والخصم الكلي،
        // والعملة، وأخطاء المجاميع) بالإشعار وحده — لا حقل له بعينه.
      }
    });
    showSaveErrorsBar(context, texts);
    if (ordered.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) revealFirstInvalid(ordered);
      });
    }
  }

  /// س123: عنوان النموذج — المبذّر من أمر يُعرف بعنوانه «فاتورة من
  /// أمر رقمها» فيرى المالك سياقه لا نموذجاً يتما، والحر فاتورة جديدة.
  String get _editTitle => widget.conversionSeed == null
      // د3 (توحيد الشريط العلوي): النوع بلسان الشريط — «فاتورة بيع
      // — جديد» بنادِ العائلات الموحد (نمط ordersNewBadge للطلبات والعروض).
      ? S.invoiceNewBadge(_kind.label)
      : S.invoiceFromOrder(widget.conversionSeed!.order.number);

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(_editTitle)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final showFx = _currencyId != 1;
    // س251/D-280 — حماية الفقدان: المغادرة بمحتوى غير محفوظ تُوقف على
    // نافذة القرار («متابعة التحرير» أو «تجاهل والمغادرة») — والحفظ
    // الناجح يغلق بمساره المباشر فلا يمر بالبوابة (pop لا maybePop).
    return PopScope<Object?>(
      // canPop زائف دوماً والقرار في البوابة ذاتها — فالكتابة في حقلٍ
      // لا تُعيد بناء النموذج فلو قُرئت الحراسة وقت البناء لبقيت ساذجة
      // قديمة (درس الجولة المحلية) — البوابة تقرأ اللقطة لحظة المغادرة.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!_hasUnsavedEdits) {
          Navigator.of(context).pop();
          return;
        }
        confirmDiscardDraftForm(context);
      },
      child: Scaffold(
      appBar: AppBar(title: Text(_editTitle)),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى
          // والضيّق بهامشه الأساسي كما كان حرفاً.
          : ListView(
              padding: EdgeInsets.symmetric(
                  horizontal: diqqahAdaptiveHorizontalMargin(context),
                  vertical: 12),
              children: [
                // D-288 (س272): لا بطاقة أخطاء علوية بعد اليوم — شكوى
                // المالك حرفاً: «أضغط مثلاً حفظ وترحيل ... فتظهر رسالة
                // الخطأ في أعلى الشاشة وهي غير مرئية، أكرر الضغط دون
                // استجابة للتنفيذ» — فالإشعار الآن أسفل الشاشة قرب
                // موضع الضغط يسمّي السبب، وكل حقل ناقص موسوم تحت نفسه،
                // والكشف التلقائي ينقل إلى أوله (_applySaveErrors).
                // عزل الإدخال (س-163/D-161): لا مبدّل نوع بالنموذج حصراً —
                // النوع من زر الدخول (بلاطة الرئيسية ثم ورقة الأرشيف —
                // س202) فلا انزلاق جهة بعد كتابة الأسطر، وعلة س-113
                // (الطرف القديم بعد تبديل الجهة) زالت بزوال التبديل ذاته،
                // والتعبئة الآلية والترحيل تلتزم نوع الدخول من أول سطر.
                Builder(builder: (laneContext) {
                  final lane = invoiceKindLane(laneContext, _kind);
                  // لافتة النوع بزوقه الدلالي (س186): الأصل معبأ والمردود
                  // مخطط الإطار بلا تعبئة — وزواياها 12 كالبطاقات سواء
                  // (س248/D-271: كانت حادة صفراً خرقاً لقاعدة حواف 12
                  // فصُححت بأمر المالك «هذا خرق مباشر لقاعدة التوحيد»).
                  return Card(
                    color: lane.bg,
                    shape: lane.outlined
                        ? RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: lane.border))
                        : null,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(invoiceKindIcon(_kind), color: lane.fg),
                      title: Text(_kind.label,
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: lane.fg)),
                    ),
                  );
                }),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: _dateKey,
                        controller: _date,
                        keyboardType: TextInputType.datetime,
                        decoration: InputDecoration(
                            // D-288: النجمة للإلزامي بلون النص نفسه.
                            // D-291 (س273): التسمية قصيرة فلا تلتف بنصف
                            // العرض — والصيغة انتقلت إلى التلميح.
                            label: requiredLabel(S.dateLabel),
                            hintText: S.dateFormatHint,
                            errorText: _dateError,
                            suffixIcon:
                                calendarPickerSuffix(context, _date)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: _dueKey,
                        controller: _due,
                        keyboardType: TextInputType.datetime,
                        decoration: InputDecoration(
                            labelText: S.dueDateOptional,
                            errorText: _dueError,
                            suffixIcon:
                                calendarPickerSuffix(context, _due)),
                      ),
                    ),
                  ],
                ),
                // D-288 (س272 — طريقة الدفع بتصميم قابل للتوسع، بكلمة
                // المالك «أوافقك على طريقة الدفع من أجل التوسع مستقبلاً»):
                // التسمية الصريحة «طريقة الدفع» وقيمتها قائمة خيارات
                // قابلة للزيادة (بطاقة/حوالة/شيك بكلمته لاحقاً) لا مبدّل
                // نقدية ضمني — والتخزين القائم (صندوق = نقد، بلا صندوق
                // وطرف = آجل) لا يمس حرفاً في هذه الدفعة، فالتوسع
                // المستقبلي يضيف خياراً بعموده حين يبنيه بقراره.
                DropdownButtonFormField<bool>(
                  initialValue: _isCash,
                  decoration:  InputDecoration(
                      labelText: S.paymentMethodLabel),
                  items:  [
                    DropdownMenuItem<bool>(value: true, child: Text(S.cashOption)),
                    DropdownMenuItem<bool>(value: false, child: Text(S.creditOption)),
                  ],
                  onChanged: (value) => setState(() => _isCash = value ?? true),
                ),
                if (_isCash) ...[
                  DropdownButtonFormField<int>(
                    key: _boxKey,
                    initialValue: _boxId,
                    decoration:  InputDecoration(
                        label: requiredLabel(S.cashBoxLabel),
                        errorText: _boxError),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) => setState(() => _boxId = value),
                  ),
                  // س-106 (D-106): الرصيد الآن من تقرير الصناديق ذاته —
                  // يرى البائع قبل الحفظ أن الصندوق لا يكفي، بلا جداول
                  // جديدة ولا تخزين (روح D-088/D-089).
                  if (_boxOf(_boxId) != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        S.balanceNow(formatMinorAmount(_boxOf(_boxId)!.balanceBaseMinor), kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ] else ...[
                  // اقتراح «الأكثر تداولاً» (F-146/D-183): رقاقة قبول
                  // بضغطة فوق القائمة — والقائمة تبقى يدوية كاملة،
                  // والاقتراح من المرحّل خلال آخر 90 يوماً لا قرار.
                  // (س272: اقتراحٌ واحد استباقي باقٍ بعقده — ليس ترتيب
                  // نتائج بحث فلا تمسه D-283 التي تنسخ «الأكثر تداولاً»
                  // من الترتيب حصراً بلسان المالك «لا أفضل فكرة الأكثر
                  // تداولاً لا في الأطراف ولا الأصناف» على الترتيب.)
                  if (_partyId == null && _mostActivePartyId != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ActionChip(
                          avatar: const Icon(Icons.tips_and_updates_outlined,
                              size: 18),
                          label: Text(
                              S.suggestionMostUsed(_partyName(_mostActivePartyId!) ?? '')),
                          onPressed: () {
                            setState(
                                () => _partyId = _mostActivePartyId);
                            _reloadLastPrices();
                          },
                        ),
                      ),
                    ),
                  // D-285 (س272): حقل الطرف القابل للكتابة — تصفية فورية
                  // أثناء الكتابة بالتطبيع العربي القائم (PartySearchFields)
                  // وترتيب الإعدادات الموحد و«عرض الكل» بمنتقي ملء
                  // الشاشة والإضافة الفورية آخر الصفوف (استنساخ شكوى
                  // المالك: حقل الطرف كان قائمة منسدلة بلا كتابة).
                  KeyedSubtree(
                    key: _partyKey,
                    child: PartySearchField(
                      parties: _sideParties,
                      selected: _partyOf(_partyId),
                      order: _searchOrder,
                      label: _kind.isSalesSide
                          ? S.customerNeedsParty
                          : S.supplierNeedsParty,
                      requiredField: true,
                      errorText: _partyError,
                      onSelected: (p) {
                        setState(() => _partyId = p.id);
                        // إعادة تحميل آخر الأسعار للطرف الجديد (F-146).
                        _reloadLastPrices();
                      },
                      onCleared: () {
                        setState(() => _partyId = null);
                        _reloadLastPrices();
                      },
                      onQuickCreate: _quickCreateParty,
                    ),
                  ),
                ],
                // م10 نموذج الفاتورة (س205 — الدفعة الثالثة من فحص
                // الواجهات وفق M3): حقول الرأس المزدوجة بنمط التاريخ
                // والاستحقاق القائم (صفاً عمودين) — فالنموذج الطويل
                // المتراكَم رأسياً يُختصر نصفَ ارتفاعه بلا مساس بأي
                // لسان ولا فحص؛ والصف والنقدية بطاقة رأسه كما هي.
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _warehouseId,
                        decoration:  InputDecoration(
                            labelText:
                                S.warehouseForGoods),
                        items: [
                          for (final w in _warehouses)
                            DropdownMenuItem<int>(
                                value: w.id, child: Text(w.name)),
                        ],
                        onChanged: (value) {
                          setState(() => _warehouseId = value);
                          _reloadStock();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _currencyId,
                        decoration:  InputDecoration(
                            labelText: S.documentCurrency),
                        items: [
                          for (final c in _currencies)
                            DropdownMenuItem<int>(
                                value: c.id,
                                child: Text('${c.code} ${c.name}')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _currencyId = value ?? 1;
                          });
                          _prefillFxFromLedger(_currencyId);
                        },
                      ),
                    ),
                  ],
                ),
                // س305 (الموجة 6 الدفعة 3/ج — D-308): شريحة التسعير
                // بترويسة الفاتورة — جهة البيع حصراً (الشراء ببطاقته
                // لا شريحة له) وبلا شرائح معرّفة أصلاً يخفى المنتقي
                // (عرف D-306: الصدق بالعرض) — والافتراض من الإعدادات
                // عند الفتح والتبديل يعيد تسعير أسطر الأصناف كلها.
                if (_kind.isSalesSide && _priceTiers.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DropdownButtonFormField<int?>(
                      key: const ValueKey('invoice_price_tier'),
                      initialValue: _tierId,
                      isExpanded: true,
                      decoration: InputDecoration(
                          labelText: S.invoicePriceTierLabel),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(S.invoiceNoPriceTier),
                        ),
                        for (final tr in _priceTiers)
                          DropdownMenuItem<int?>(
                            value: tr.id,
                            // د4 (س312): الافتراضية بلسان «افتراضي»
                            // بدل نسبتها — والبقية بنسبتها.
                            child: Text(tr.id == _tierDefaultId
                                ? '${tr.name} ${S.priceTierDefaultBadge}'
                                : '${tr.name} ${formatPercentRate(tr.rate100)}%'),
                          ),
                      ],
                      onChanged: (v) => _switchTier(v),
                    ),
                  ),
                // م10 (س205): لقطة الصرف وأصل المردود جنباً إلى جنب
                // حين يحضران معاً — وواحدُهما حاضر فهو بعرضه الكامل.
                Row(
                  children: [
                    if (showFx)
                      Expanded(
                        child: TextField(
                          key: _fxKey,
                          controller: _fxRate,
                          keyboardType: TextInputType.number,
                          // س418: إدخال إنساني عشري بست خانات (15000.5)
                          // كشاشة العملات — لا المكبَّر بفواصل.
                          inputFormatters: [
                            MoneyInputFormatter(
                                minorUnits: fxRateMinorDigits)
                          ],
                          decoration:  InputDecoration(
                              labelText:
                                  S.exchangeRateScaleHint,
                              errorText: _fxError),
                        ),
                      ),
                    if (showFx && _kind.isReturn)
                      const SizedBox(width: 8),
                    if (_kind.isReturn)
                      Expanded(
                        child: TextField(
                          controller: _original,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          // س206 (تصويب الجولة #404 — علّة س205 الموروثة):
                          // const InputDecoration لا تحتمل نداء توقيع
                          // الحالة _openReturnPicker (invalid_constant
                          // بعمود 42 كشفه المحلل على أول دفع للدفعة) —
                          // فالـconst مرفوع عن التزيين وحده والأيقونة
                          // الثابتة ولسان الزر باقيان بلا مساس بالسلوك.
                          decoration: InputDecoration(
                            // D-253 (س244 — نسخ س-05/س-11/F-056):
                            // الأصل اختياري للمردود — والمنتقي طرف الحقل
                            // بابٌ مساعد لا شرط دخول.
                            labelText:
                                S.originInvoiceIdOptional,
                            // م04 منتقي المردود (س205): زر المنتقي طرفي
                            // الحقل — فتح أصل المردود من سجله لا كتابة
                            // معرفه يدوياً، واليدوي خيار ثانٍ باقٍ حرفاً
                            // (عرف م02: اليدوي خيار ثانٍ).
                            suffixIcon: IconButton(
                              tooltip: S.returnPicker,
                              icon: const Icon(Icons.fact_check_outlined),
                              onPressed: _openReturnPicker,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                // س-110 (D-109): خصم الفاتورة في التذييل إلى جانب المجاميع
                // — بلفظ المالك «الخصم في التذييل» — فالقراءة الطبيعية:
                // المجموع ← الخصم ← الصافي، والمدققات كما هي.
                TextField(
                  controller: _narration,
                  decoration:  InputDecoration(
                      labelText: S.descriptionOptional),
                ),
                const SizedBox(height: 12),
                Text(S.linesBaseUnitOnly,
                    style: Theme.of(context).textTheme.titleMedium),
                for (var i = 0; i < _lines.length; i++) _lineCard(i),
                // D-284 (س272): بوابتا الإضافة جنباً إلى جنب — «إضافة
                // سطر» (سطر فارغ واحد) و«اختيار أصناف متعددة» (المنتقي
                // ملء الشاشة باب الصبّ الجماعي الذي كان للبحث السريع
                // الملغى — عقد س225/D-274 باقٍ حرفاً ببابه الجديد).
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _addLineFocused,
                      icon: const Icon(Icons.add),
                      label:  Text(S.addLine),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      key: const ValueKey('multi_item_pick_button'),
                      onPressed: _openMultiPick,
                      icon: const Icon(Icons.grid_view_outlined),
                      label:  Text(S.multiItemPick),
                    ),
                  ],
                ),
                // س-110 (D-109): حقل الخصم إلى جانب بطاقة المجاميع في
                // التذييل — وله نمطان منذ س275 (D-298 — بجواب المالك
                // «يجب إتاحة خصم الفاتورة بالنسبة وبالمبلغ»): زرا
                // اختيار دائريان داخل سطر الخصم نفسه منذ س276 (D-301 —
                // بطلبه «أريد وضع زري الاختيار في سطر الخصم نفسه»):
                // الحقل يفتح السطر وزراه بتسميتيه تقلبان النمط
                // والقيمة تترجم بينهما فلا تضيع، والمكتوب بالمبلغ
                // يُقيَّد بالمبلغ حرفاً (المعروض مطابق المؤزر).
                // س-117 (D-112): الفاصلة العشرية مقبولة حتى خانتين
                // (3.5% مثال المالك) — ولا تناقض مع منع فواصل الألوف
                // عن النسب فهما فاصلتان مختلفتان (D-102 قائم: النسبة
                // بلا فواصل ألوف والمبلغ بها).
                //
                // D-284 (س272): خانة البحث السريع المستقلة أُلغيت بكلمة
                // المالك («أريد دمج خصائصه كاملة في حقل إدخال الصنف»)
                // — البحث بالاسم والكود والباركود والرمز الكامل يجلب
                // الصنف والمسح بكاميرا الجوال: كله الآن في حقل السطر
                // نفسه (ItemSearchField) ومنتقاه ملء الشاشة — فما بعد
                // البنود نظيف لا خانة عائمة.
                // D-301 (س276): زرا الاختيار في سطر الخصم نفسه — النسبة
                // أول ما يُقرأ ثم المبلغ بتسميته (D-298 قائم حرفاً:
                // الترجمة بين النمطين فلا يضيع ما كتب المالك) — والسلف
                // RadioGroup يدير الاختيار (لا معاملات مهجرة).
                RadioGroup<_DiscountMode>(
                  groupValue: _discountMode,
                  onChanged: (mode) {
                    if (mode == null) return;
                    setState(() => _switchDiscountMode(mode));
                  },
                  child: Row(
                    key: const ValueKey('discount_mode_switch'),
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('discount_field'),
                          controller: _discount,
                          keyboardType: _discountMode == _DiscountMode.rate
                              ? const TextInputType.numberWithOptions(
                                  decimal: true)
                              : TextInputType.number,
                          inputFormatters: [
                            if (_discountMode == _DiscountMode.rate)
                              const PercentDecimalInputFormatter()
                            else
                              const ThousandsSeparatorInputFormatter(),
                          ],
                          decoration: InputDecoration(
                              labelText: _discountMode == _DiscountMode.rate
                                  ? S.invoiceDiscountPercentHint
                                  : S.invoiceDiscountAmountHint),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _DiscountModeRadioButton(
                        key: const ValueKey('discount_mode_rate'),
                        label: S.discountModeRateLabel,
                        value: _DiscountMode.rate,
                        selected: _discountMode == _DiscountMode.rate,
                        onSelected: () => setState(
                            () => _switchDiscountMode(_DiscountMode.rate)),
                      ),
                      const SizedBox(width: 4),
                      _DiscountModeRadioButton(
                        key: const ValueKey('discount_mode_fixed'),
                        label: S.discountModeAmountLabel,
                        value: _DiscountMode.fixed,
                        selected: _discountMode == _DiscountMode.fixed,
                        onSelected: () => setState(
                            () => _switchDiscountMode(_DiscountMode.fixed)),
                      ),
                    ],
                  ),
                ),
                _totalsCard(),
                const SizedBox(height: 8),
                // س164: إفصاح المسودة قبل الحفظ — حفظُها لا يمس
                // المخزون والدفتر والذمة حتى تُرحَّل، وترحيلها بيده
                // من التفاصيل أو بيد من مُنح بوابة ترحيل مسودات
                // الآخرين (إظهار الواقع F-016).
                Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      S.draftExplainer(_reserveEnabled && _kind == InvoiceKind.sale ? S.draftHoldsStockNote : ''),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
                Row(
                  children: [
                    // س164: زرا الحفظ لكل الأدوار — التعليق ملغى فكل
                    // يد ترحّل ما تحفظه فوراً أو تُرجّئه مسودةً
                    // (فصل الأيدي على المحفوظ: ترحيلُه بيده من
                    // التفاصيل أو بيد البوابة).
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _save(post: true),
                        child:  Text(S.saveAndPost),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _save(post: false),
                        child:  Text(S.saveAsDraft),
                      ),
                    ),
                  ],
                ),
              ],
            ),
      ),
    );
  }

  /// سطر معلومات الصنف في قائمة الاختيار (س-108/D-107) — بترتيب
  /// المالك المعتمد حرفاً: «رقم الصنف – الاسم – الكمية – السعر»،
  /// والسعر بنوعه («سعر بيع» في البيع و«سعر شراء» في الشراء) مفصولاً
  /// (D-102)، والمتاح من المستودع المختار لحظياً (D-106).
  String _itemSubtitle(Item it) {
    final minor =
        _kind.isSalesSide ? it.salePriceMinor : it.purchasePriceMinor;
    final priceText =
        minor > 0 ? formatMinorAmount(minor) : S.noPriceYet;
    final priceLabel = _kind.isSalesSide ? S.salePriceLabel : S.purchasePriceLabel;
    final avail = _stockAvail[it.id] ?? 0;
    // التجميعي مخزوني برصيد جاهز (F-034) — فالمتاح عنده «الجاهز»
    // بلفظها، والبضاعة كما هي بحرفها القائم (D-106/س-108).
    final availLabel = it.kind == 'bundle' ? S.availableReady : S.availableLabel;
    // س102: بالإعداد المعتمد وبالبيع حصراً يظهر المحجوز حقيقةً (F-016):
    // «المتاح: 4 (محجوز 6)» — فيعلم البائع لماذا رُفض فوق المتاح،
    // ويعلم المندوب أن فاتورته المعلّقة تحجز فعلاً.
    final rsv = (_reserveEnabled && _kind == InvoiceKind.sale)
        ? (_reservedQty[it.id] ?? 0)
        : 0;
    final availText = rsv > 0
        ? S.availableWithReserved(groupDigits(avail), groupDigits(rsv))
        : groupDigits(avail);
    return it.kind == 'service'
        ? '$priceLabel: $priceText'
        : '$availLabel: $availText · $priceLabel: $priceText';
  }


  // D-284 (س272): اقتراحات الصنف الفورية وEnter وثبوت الأعلى — كلها
  // انتقلت إلى حقل السطر الموحد (ItemSearchField) بتطبيع المجال
  // القائم (ItemSearchFields — الاسم والكود والتصنيف والباركود
  // بالتطبيع العربي) بدل المطابقة الخام الحرفية القديمة، وبترتيب
  // الإعدادات الموحد (D-283) وبسلوك Enter الموحد (الباركود الكامل
  // فالمطابق الوحيد فالمنتقي) — وبلا اقتراحات مسبقة بالفراغ (D-284).

  /// س237: تثبيت الصنف — ينتقل للكمية (وبمسار Enter يجهز سطراً تالياً
  /// إن كان الأخير).
  void _fixItemLine(int index, Item it, {bool prepareNext = false}) {
    final line = _lines[index];
    setState(() {
      line.itemId = it.id;
      line.unitLevelId = null;
      line.itemQuery.clear();
      _fillDefaultPrice(line);
      // س304 (D-307): ضريبة السطر تُبذر بتثبيت صنفه — تخصيصه (D-305)
      // وإلا افتراض المنشأة، لقطةً قابلة للتعديل بعدها.
      _fillDefaultTax(line, it);
    });
    if (prepareNext && index == _lines.length - 1) _addLineFocused();
    FocusScope.of(context).requestFocus(line.qtyFocus);
  }

  // D-286 (س272): نافذتا «الصنف غير الموجود» و«البطاقة السريعة»
  // أُلغيتا — الإضافة الفورية صارت صفاً في لوحة نتائج حقل السطر
  // نفسه («إنشاء «X» صنفاً جديداً» آخر الصفوف دوماً — يظهر بلا نتائج
  // وبوجودها) وتفتح **البطاقة الكاملة** القائمة نفسها معبأة الاسم
  // (بكلمة المالك: «لأن المستخدم كسول وقد لا يعود» — فالبطاقة كاملة
  // أمامه من أول مرة) — والسطر الحر صفاً كذلك إن نافذ خياره.

  Widget _lineCard(int index) {
    final line = _lines[index];
    final unitId = _baseUnitIdOf(line.itemId);
    final unitName =
        unitId == null ? '' : (_unitNames[unitId] ?? '');
    return Card(
      key: line.lineKey,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            // س237 (D-235 — المرحلة ج/حقل الصنف): الكتابة الفورية
            // داخل السطر بالاسم أو الرمز باقتراحات فورية — وEnter يثبت
            // أعلى المطابقات وينتقل للكمية ويجهز سطراً تالياً، والصريح
            // الغائب يفتح نافذة الصنف غير الموجود (خياراتها الثلاثة) —
            // والبحث السريع متعدد الإدراج والباركود كما هما.
            if (line.isFree)
              TextField(
                controller: line.description,
                decoration:  InputDecoration(
                    label: requiredLabel(S.freeLineDescriptionLabel),
                    // د2 (س309): وسم «سطر حر» حامل بيانات حالة لا شرحاً —
                    // انتقل من خانة الشرح (helperText) إلى خانة البيانات
                    // (suffixText) فلا يبقى شرح ثابت داخل الواجهة.
                    suffixText: S.freeLineBadge,
                    errorText: line.descError),
                onSubmitted: (_) =>
                    FocusScope.of(context).requestFocus(line.qtyFocus),
              )
            else if (line.itemId == null)
              // D-284 (س272): حقل الصنف الموحد — بحث بالاسم والكود
              // والتصنيف والباركود بتطبيع المجال القائم (بلا اقتراحات
              // مسبقة بالفراغ — «تستهلك المساحة ولا تقدم فائدة تذكر»
              // بلفظ المالك)، ونتائج مصغرة أثناء الكتابة (خمسة +
              // «عرض الكل» + السطر الحر إن نافذ + الإضافة الفورية
              // آخراً) وEnter الموحد والمنتقي ملء الشاشة للصبّ
              // الجماعي — موحد في البيع والشراء والطلب والعرض
              // (وفاء توحيد D-257 الذي نقصته الطلبات والعروض).
              ItemSearchField(
                controller: line.itemQuery,
                items: _items,
                barcodesByItem: _barcodesByItem,
                order: _searchOrder,
                searchIndex: _itemSearchIndex,
                subtitleOf: _itemSubtitle,
                onSelected: (it, prepareNext) =>
                    _fixItemLine(index, it, prepareNext: prepareNext),
                onMultiSelected: _addItemsToLines,
                onQueryChanged: () => setState(() {}),
                onQuickCreate: (typed) => _quickCreateItemFor(index, typed),
                freeLineAllowed: _freeLineAllowed,
                onFreeLine: (typed) => _makeFreeLine(index, typed),
              )
            else
              InputDecorator(
                decoration: InputDecoration(
                  labelText: S.itemLabel,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: S.changeItemTooltip,
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      line.itemId = null;
                      line.unitLevelId = null;
                      line.itemQuery.clear();
                    }),
                  ),
                ),
                child: Text(
                  // س237: التسمية المركبة القائمة بترتيب المالك س-108
                  // («الرقم – الاسم – المتاح – السعر» بوسم اللواحق)
                  // — بحد سطرين كما جرت الجولات (لا تفقد معلومة).
                  '${_itemOf(line.itemId)!.sku} ${_itemOf(line.itemId)!.name}'
                  '${_itemOf(line.itemId)!.kind == 'service' ? S.serviceSuffix : _itemOf(line.itemId)!.kind == 'bundle' ? S.assemblySuffix : ''}'
                  ' — ${_itemSubtitle(_itemOf(line.itemId)!)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (line.noteVisible)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextField(
                  controller: line.note,
                  decoration:  InputDecoration(
                      labelText: S.lineNoteLabel, isDense: true),
                ),
              ),
            if (line.itemId != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // س-126 (D-118): مصغر الصورة بجوار اسم الصنف فور
                    // اختياره — المشتق المصغر حصراً لا الأصل (أداء
                    // القوائم الطويلة).
                    ItemImageBox(
                      imagePath: _itemOf(line.itemId)?.imageThumb,
                      itemName: _itemOf(line.itemId)!.name,
                      size: 44,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                                _itemSubtitle(_itemOf(line.itemId)!),
                                style:
                                    Theme.of(context).textTheme.bodySmall),
                          ),
                          if (unitName.isNotEmpty)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                  line.unitLevelId == null
                                      ? S.unitBase(unitName)
                                      : S.unitWithFactor(_levelNameById[line.unitLevelId] ?? '', _factorOfLevel(line.unitLevelId!)),
                                  style: Theme.of(context).textTheme.bodySmall),
                            ),
                          if (line.unitLevelId != null &&
                              _parsed(line.qty) > 0)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                // س-10 (السير الموثق 06): السعر يُدخل لوحدة
                                // الاختيار مع عرض مكافئ الأساسية — والفرق
                                // الحي بonChanged (درس س79).
                                S.equivalentInBase(groupDigits(_parsed(line.qty) * _factorOfLevel(line.unitLevelId!)), unitName),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            // D-299 (س275): إجمالي السطر مقرّ السحبة — سحب
                            // واحد من اليمين إلى اليسار عليه يكشف ربح السطر
                            // المكتوم كشفاً صلباً صاعداً ورفع الإصبع
                            // يبقيه ثلاث ثوانٍ للقراءة ثم يخفيه (D-302) —
                            // وبلا ربح معروف يبقى الإجمالي وحده كما كان.
                            child: _lineTotalWithProfitReveal(
                              line,
                              Text(
                                // س-120 (D-115): إجمالي السطر لحظياً — الكمية × السعر
                                // − خصم السطر، ويتجدد مع كل ضغطة (مستمعو الحقول أعلاه).
                                // س245 (D-262 — عملة الحركة بكل مكان): رمز
                                // عملة المستند بجوار المبلغ فلا رقم يتيم.
                                S.lineTotal(
                                    '${formatMinorAmount(_lineGrossMinor(line))}'
                                    '${_docSymbol.isEmpty ? '' : ' $_docSymbol'}'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (line.itemId != null &&
                _levelsOfItem(line.itemId).isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: DropdownButtonFormField<int?>(
                  // س-10 (الدفعة 30): قائمة الوحدة — الأساسية ومستوياها،
                  // واختيار المستوى يعبّئ سعره ويظهر المكافئ اللحظي.
                  initialValue: line.unitLevelId,
                  isExpanded: true,
                  decoration:  InputDecoration(labelText: S.unitLabel),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(
                          S.baseUnitSuffix(_unitNames[_baseUnitIdOf(line.itemId)] ?? S.baseLabel)),
                    ),
                    for (final lv in _levelsOfItem(line.itemId))
                      DropdownMenuItem<int?>(
                        value: lv.id,
                        child: Text('${lv.name} ×${lv.factor}'),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    line.unitLevelId = value;
                    _fillLevelPrice(line);
                  }),
                ),
              ),
            Row(
              children: [
                Expanded(
                  // س-109 (D-110): Enter ينقل للحقل التالي، وTab/السهم
                  // السفلي يضيفان بنداً جديداً بلا قفزة خارج البطاقة.
                  child: KeyboardAddLine(
                    onAdd: _addLineFocused,
                    child: TextField(
                      controller: line.qty,
                      focusNode: line.qtyFocus,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        // الكميات من أهل الفواصل أيضاً (تنبيه المالك:
                        // «الفاصلة أيضاً تشمل الكميات والمبالغ»).
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: InputDecoration(
                        // D-288: النجمة للإلزامي بلون النص نفسه.
                        label: requiredLabel(S.quantityLabel),
                        errorText: line.qtyError,
                        // س-10: الكمية بوحدة الاختيار حينها — واسمها على
                        // الحقل ليُدخل بها لا بالأساسية.
                        helperText: line.unitLevelId == null
                            ? null
                            : S.inUnit(_levelNameById[line.unitLevelId] ?? ''),
                      ),
                      onSubmitted: (_) => FocusScope.of(context)
                          .requestFocus(line.priceFocus),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KeyboardAddLine(
                    onAdd: _addLineFocused,
                    child: TextField(
                      controller: line.price,
                      focusNode: line.priceFocus,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: InputDecoration(
                        labelText: S.unitPriceMinorUnit,
                        errorText: line.priceError,
                        // F-146/D-183 → D-287/D-293: وسم مصدر السعر
                        // (المُقترض بالخيار أو المختار من قائمة الأسعار)
                        // يُرى لا يُخفى، ويصمت بأول تعديل بشري فالرقم
                        // بعده رقمه هو.
                        helperText: line.priceSource,
                        helperMaxLines: 2,
                      ),
                      onChanged: (_) {
                        if (line.priceSource != null) {
                          setState(() => line.priceSource = null);
                        }
                      },
                      onSubmitted: (_) => FocusScope.of(context)
                          .requestFocus(line.discountFocus),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KeyboardAddLine(
                    onAdd: _addLineFocused,
                    child: TextField(
                      controller: line.discount,
                      focusNode: line.discountFocus,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration:  InputDecoration(
                          labelText: S.lineDiscountOptional),
                      onSubmitted: (_) {
                        if (!_taxActive) {
                          _addLineFocused();
                          return;
                        }
                        FocusScope.of(context)
                            .requestFocus(line.taxFocus);
                      },
                    ),
                  ),
                ),
                // س304 (الموجة 6 الدفعة 3/ب — D-307): معدل السطر
                // ضريبته — يظهر متى عُرّفت نسبة واحدة (وبلا نسب
                // معرّفة يخفى فالسطر صفر كالقائم — D-306) — نص عشري
                // كالخصم (3.5 = 3.5%) تعبّأ من الصنف عند تثبيته.
                if (_taxActive)
                  Expanded(
                    child: KeyboardAddLine(
                      onAdd: _addLineFocused,
                      child: TextField(
                        controller: line.tax,
                        focusNode: line.taxFocus,
                        keyboardType: TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          const PercentDecimalInputFormatter(),
                        ],
                        decoration: InputDecoration(
                          labelText: S.lineTaxRateOptional,
                          helperText: line.taxSource,
                        ),
                        // س304: وسم مصدر البذرة يصمت بأول تعديل بشري
                        // فالرقم بعده رقمه هو (عرف مصدر السعر F-146).
                        onChanged: (_) {
                          if (line.taxSource != null) {
                            setState(() => line.taxSource = null);
                          }
                        },
                        onSubmitted: (_) => _addLineFocused(),
                      ),
                    ),
                  ),
                // س237 (D-235): ملاحظة السطر — حقل صغير قابل
                // للتوسيع (خيار سياسات البيع).
                if (_lineNotesEnabled)
                  IconButton(
                    tooltip: S.lineNoteLabel,
                    icon: Icon(line.noteVisible
                        ? Icons.sticky_note_2
                        : Icons.sticky_note_2_outlined),
                    onPressed: () => setState(
                        () => line.noteVisible = !line.noteVisible),
                  ),
                IconButton(
                  tooltip: S.deleteLine,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _lines.length <= 1
                      ? null
                      : () => setState(() {
                            _lines[index].dispose();
                            _lines.removeAt(index);
                          }),
                ),
              ],
            ),
            // D-287 (س272) وD-296 (س275 — بلفظ المالك: «أما أن نعرض
            // أسعار البيع كلها تحت السطر فهذا قتل للشاشة وهدر للوظيفة
            // التي وضعت لأجلها» فيعود سقف «آخر ثلاثة» ناسخاً فتح D-293):
            // تحت حقل السعر بلسان الصف — آخر ثلاثة أسعار «كمية · سعر ·
            // تاريخ» بالترتيب المحاسبي (الكمية سابقة) والأحدث أولاً،
            // السعر بلون النص الأساسي شبه عريض والكمية والتاريخ بلون
            // ثانوي أضعف مقروء (تمييز لا إخفاء) — والنقر يختار السعر
            // صراحة بلسان مصدره. وبلا طرف لا قائمة (بكلمته: «الفاتورة
            // بدون طرف بدون تاريخ للأسعار») وبلا سجل كذلك — وأما التاريخ
            // كله بلا سقف فأساسٌ لاحتساب أسعار الشراء (D-296) لا للعرض
            // — وأما ربح السطر فمكتوم منذ D-299 (س275) يكشفه سحبٌ واحد
            // من اليمين إلى اليسار على إجمالي السطر ذاته (SwipeReveal).
            ..._priceHistoryBlock(line),
          ],
        ),
      ),
    );
  }

  /// D-294 (س274) وD-296 وD-299 (س275) وD-300 (س276 — بجواب المالك
  /// على تجربة 0.308 «أعرض أربعة أرقام: حسب التكلفة الوسطي/آخر شراء/
  /// أعلى شراء/أدنى شراء»): إجمالي السطر مقرّ السحبة — سحب واحد من
  /// اليمين إلى اليسار عليه يكشف ربح السطر المكتوم على الأسس الأربعة
  /// («حسب كذا: X ل.س - P٪» بكل أساس — مقدار الربح وهامشه على صافي
  /// بيع السطر) كشفاً صلباً صاعداً ورفعه يبقيه ثلاث ثوانٍ للقراءة
  /// ثم يخفيه (SwipeReveal — D-302): أسس تكلفة الشراء الأربعة (متوسط التاريخ كله وقيمة
  /// آخر شراء وأقصاه وأدناه — D-300) فسعر البطاقة عند غيابها مشتقة
  /// لوحدة السطر مقابل سعر سطره، والربح التقديري بينهما بالمجال النقي
  /// — قراءة لحظية لا قيد ولا تخزين، مكتومة افتراضاً لا تُعلنها شجرة
  /// الدلالة — وبلا مصدر معروف (لا كمية ولا سعر موجب ولا تكلفة) لا
  /// كاشف فالإجمالي وحده كما كان (لا تخمين ولا صفر أعمى — D-294
  /// بحرفه)، والمشتريات والمردود جهة تكلفة لا ربح فيها فلا كاشف بها
  /// البتة.
  Widget _lineTotalWithProfitReveal(_LineUi line, Widget total) {
    if (_kind != InvoiceKind.sale) return total;
    // س386 (IS-7 — جانب الصلاحية): أسرار التكلفة والهامش ببوابة
    // «التقارير المالية» كالقوائم المالية المحروسة بها — فالبائع
    // والمندوب لا كاشف بأسطرهم، والجلسة الخالية تمر بعرفها (س332
    // — الجهاز الواحد بلا أبواب)، والباقون كالحقيقة المحاسبية.
    // (معالجة عملة الهامش محجوزة لجلسة الدولرة — قسم 7-3 بالسجل.)
    if (_session != null && !_session!.canSeeFinancialReports) {
      return total;
    }
    final bases = _lineCostBasesMinor(line);
    final price = _parsed(line.price);
    final qty = _parsed(line.qty);
    if (bases == null || price <= 0 || qty <= 0) return total;
    final net = _lineGrossMinor(line);
    final rows = [
      for (final e in _basisEntries(bases))
        if (e.$2 != null && e.$2! > 0)
          _profitBasisRowText(
              e.$1,
              estimatedLineProfitMinor(
                  lineGrossMinor: net, qty: qty, unitCostMinor: e.$2!),
              net,
              // س303 (D-312): أساس الآلية السارية — عريض تمييزاً.
              active: e.$1 == _costMechanism.storageKey)
    ];
    if (rows.isEmpty) return total;
    return SwipeReveal(
      key: ValueKey('line_total_${line.itemId}'),
      revealKey: ValueKey('line_profit_${line.itemId}'),
      reveal: _profitRevealColumn(S.lineProfitCaption, rows),
      child: total,
    );
  }

  /// س276 (D-300): تسمية الأسس الأربعة بمفاتيحها الثابتة.
  String _basisLabel(String key) => switch (key) {
        'avg' => S.profitBasisAverageLabel,
        'last' => S.profitBasisLastPurchaseLabel,
        'high' => S.profitBasisHighestPurchaseLabel,
        _ => S.profitBasisLowestPurchaseLabel,
      };

  /// س276 (D-300 — بصيغة المالك «الربح = صافي سعر البيع (سعر البيع −
  /// الخصم) − الكلفة»): صف أساس واحد «حسب كذا: X ل.س - P٪» — مقدار
  /// الربح وهامشه على صافي البيع المحسوب بالمجال النقي
  /// (estimatedProfitMarginRate100) — وبلا صافي بيع موجب فالمقدار وحده
  /// (لا قسمة على صفر ولا صفر أعمى)، والسالب خسارة برقمها الصادق —
  /// وس303 (D-312): أساس الآلية السارية **عريضٌ تمييزاً** (أساسُ
  /// الكلفة المعتمدة وقت العرض — جواب س280 النافذ) والأسس الأربعة
  /// كلها معروضة بحرف D-300.
  Text _profitBasisRowText(String key, int profit, int netSaleMinor,
      {bool active = false}) {
    final margin = estimatedProfitMarginRate100(
        profitMinor: profit, netSaleMinor: netSaleMinor);
    return Text(
      key: ValueKey('profit_basis_$key'),
      margin == null
          ? S.profitByBasisAmountOnly(
              _basisLabel(key), formatMinorAmount(profit))
          : S.profitByBasisRow(_basisLabel(key),
              formatMinorAmount(profit), _percentText(margin)),
      style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 13,
          fontWeight: active ? FontWeight.w700 : null),
    );
  }

  /// س276 (D-300): عمود الكشف — ترويسة المقرّ تسمّي المعروض (ربح
  /// السطر/ربح الفاتورة التقديري) وتحتها صفوف الأسس الأربعة بترتيب
  /// جواب المالك — وس303 (D-310/D-312): سطر الآلية السارية من
  /// الإعدادات تحت الترويسة (الكلفة مشتقة حية فأساس آليتها السارية
  /// وقت العرض هو المعتمد — الجديد بعد التغيير بلا إعادة حساب)،
  /// والكاشف دائماً بعتامة صفر خارج شجرة الدلالة
  /// (SwipeReveal/ExcludeSemantics) فلا يعلنه قارئ الشاشة.
  Widget _profitRevealColumn(String caption, List<Widget> rows) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            caption,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          Text(
            key: const ValueKey('profit_mechanism_note'),
            S.profitActiveMechanismNote(costMechanismLabel(_costMechanism)),
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12),
          ),
          ...rows,
        ],
      );

  /// D-287 (س272) وD-296 (س275): كتلة أسعار الطرف — آخر ثلاثة أسعار
  /// للصنف مع هذا الطرف (الأحدث أولاً — سقف العرض عاد بلفظ المالك
  /// «قتل للشاشة وهدر للوظيفة التي وضعت لأجلها»)، أو قائمة فارغة حين
  /// لا تُعرض (بلا طرف أو بلا سجل — بكلمة المالك: «الفاتورة بدون طرف
  /// بدون تاريخ للأسعار»).
  List<Widget> _priceHistoryBlock(_LineUi line) {
    if (_partyId == null || line.itemId == null) return const [];
    final list = _lastPrices[line.itemId];
    if (list == null || list.isEmpty) return const [];
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    final primary = Theme.of(context).colorScheme.onSurface;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(S.priceHistoryCaption,
            style: Theme.of(context).textTheme.bodySmall),
      ),
      for (var i = 0; i < list.length; i++)
        InkWell(
          key: ValueKey('price_history_${line.itemId}_$i'),
          borderRadius: BorderRadius.circular(6),
          onTap: () {
            final p = list[i];
            setState(() {
              line.price.text = groupDigits(p.priceMinor);
              line.priceSource = S.lastPriceWithParty(
                  _partyName(_partyId) ?? S.partyLabel, p.docLabel);
            });
          },
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                Text(groupDigits(list[i].qty),
                    style: TextStyle(
                        color: secondary,
                        fontSize: 13)),
                const Text(' · '),
                Text(formatMinorAmount(list[i].priceMinor),
                    style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
                Text(' · ${list[i].date}',
                    style: TextStyle(
                        color: secondary, fontSize: 13)),
              ],
            ),
          ),
        ),
    ];
  }


  /// المجاميع اللحظية بحساب المجال ذاته (computeInvoiceTotals) — تظهر
  /// حين تكتمل المدخلات فترى الإجمالي قبل الحفظ، وصمتها لا خطأ.
  ///
  /// س204 (م01 مرحلته الأولى — عناوين المبالغ ومعاينات «تعادل»):
  /// كل مبلغ بعنوانه الظاهر (عنوان صغير وقيمة كبيرة — نمط M3)،
  /// والإجمالي بأبرز دور مطبعي، والعملة برمزها المعتمد (س50/6)،
  /// والتعادل بالأساسية بغير عملة الأساس حصراً (س-159/D-157) بقيمة
  /// totalBaseMinor المحسوبة بالمجال ذاته لا إعادة حساب في العرض.
  /// D-294 (س274) وD-296 وD-299 (س275) وD-300 (س276 — بجواب المالك
  /// «والأمر نفسه للفاتورة كاملة»): إجمالي الفاتورة مقرّ السحبة —
  /// سحب واحد من اليمين إلى اليسار عليه يكشف ربح الفاتورة التقديري
  /// المكتوم على الأسس الأربعة كشفاً صلباً صاعداً ورفعه يبقيه ثلاث
  /// ثوانٍ للقراءة ثم يخفيه (D-302 — SwipeReveal): لكل أساس مجموع أرباح
  /// أسطر البيع ذات الصنف
  /// بسعر موجب، بصيغة المالك «الربح = صافي سعر البيع (سعر البيع − الخصم)
  /// − الكلفة» — فصافي السطر نصيبه من خصم الفاتورة (netDocMinor
  /// بالمحرك ذاته computeInvoiceTotals فلا توزيع مكرر) — قراءة محسوبة
  /// من أسس التاريخ الأربعة فالبطاقة احتياطاً (D-296/D-300) لا رقم
  /// محفوظ، وبلا سطر بربح معروف لأي أساس لا كاشف (لا صفر أعمى ولا
  /// تخمين سعر شراء غائب — D-294 بحرفه) — والمشتريات والمردود جهة
  /// تكلفة لا ربح فيها فإجماليها بلا كاشف البتة.
  Widget _invoiceTotalWithProfitReveal(Widget total, InvoiceTotals totals) {
    if (_kind != InvoiceKind.sale) return total;
    // س386 (IS-7 — جانب الصلاحية): البوابة ذاتها على كشف إجمالي
    // الفاتورة — أسرار التكلفة لا تُجزّأ باباً دون باب.
    if (_session != null && !_session!.canSeeFinancialReports) {
      return total;
    }
    final active = _draftLineUis().toList();
    final profitByKey = <String, int>{};
    final netByKey = <String, int>{};
    for (var i = 0; i < active.length; i++) {
      final line = active[i];
      final qty = _parsed(line.qty);
      final price = _parsed(line.price);
      if (qty <= 0 || price <= 0) continue;
      final bases = _lineCostBasesMinor(line);
      if (bases == null) continue;
      final netDoc = totals.lines[i].netDocMinor;
      for (final e in _basisEntries(bases)) {
        if (e.$2 == null || e.$2! <= 0) continue;
        profitByKey[e.$1] =
            (profitByKey[e.$1] ?? 0) + (netDoc - qty * e.$2!);
        netByKey[e.$1] = (netByKey[e.$1] ?? 0) + netDoc;
      }
    }
    if (profitByKey.isEmpty) return total;
    final rows = [
      for (final key in const ['avg', 'last', 'high', 'low'])
        if (profitByKey.containsKey(key))
          _profitBasisRowText(key, profitByKey[key]!, netByKey[key]!,
              // س303 (D-312): أساس الآلية السارية — عريض تمييزاً.
              active: key == _costMechanism.storageKey)
    ];
    return SwipeReveal(
      key: const ValueKey('invoice_total'),
      revealKey: const ValueKey('invoice_estimated_profit'),
      reveal: _profitRevealColumn(S.invoiceProfitCaption, rows),
      child: total,
    );
  }

  Widget _totalsCard() {
    try {
      final totals = computeInvoiceTotals(_buildDraft());
      final docMatches =
          _currencies.where((c) => c.id == _currencyId).toList();
      final docSymbol =
          docMatches.isEmpty ? '' : currencySymbol(docMatches.first.code);
      final showBase = _currencyId != 1;
      final labelStyle = Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.sumLabel, style: labelStyle),
                        Text(
                          '${formatMinorAmount(totals.subtotalDocMinor)} $docSymbol',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.discountLabel, style: labelStyle),
                        Text(
                          '${formatMinorAmount(totals.discountDocMinor)} $docSymbol',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // س304 (الموجة 6 الدفعة 3/ب — D-314): ضريبة المستند
              // بجملته سطر ثالث في المجاميع — والإجمالي المستحق بعدها
              // (الصافي + الضريبة) — وبلا ضريبة يخفى السطر فالمعروض
              // كالقائم حرفاً.
              if (totals.taxDocMinor != 0) ...[
                Text(S.taxLabel, style: labelStyle),
                Text(
                  '${formatMinorAmount(totals.taxDocMinor)} $docSymbol',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
              ],
              Text(S.totalLabel, style: labelStyle),
              // D-299 (س275) وD-300 (س276): إجمالي الفاتورة مقرّ
              // السحبة — سحب واحد من اليمين إلى اليسار عليه يكشف ربح
              // الفاتورة التقديري المكتوم على الأسس الأربعة كشفاً صلباً
              // صاعداً ورفع الإصبع يبقيه ثلاث ثوانٍ (SwipeReveal — D-302)
              // — وبلا ربح معروف يبقى
              // الإجمالي وحده كما كان (D-294 كذلك).
              _invoiceTotalWithProfitReveal(
                Text(
                  '${formatMinorAmount(totals.totalDocMinor)} $docSymbol',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                totals,
              ),
              if (showBase)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    S.equalsInBase(formatMinorAmount(totals.totalBaseMinor), kBaseCurrencySymbol),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }
}

/// تفاصيل فاتورة — دفعة (11) ودفعة (12) معاً:
///
/// س-133 (D-127، دفعة 11): زرا «طباعة / PDF» و«مشاركة PDF» ظاهران بنصهما
/// أعلى التفاصيل — كانت أيقونتين صغيرتين بلا نص فلم يجدهما المالك بلفظه
/// «طباعة الفاتورة غير متاحة»، والقسيمة واحدة للجميع من نقطة واحدة
/// (buildInvoicePrintoutBytes).
///
/// س-137 (D-131، دفعة 12): عمود «مستلم» بسطور الفاتورة — مربع واحد
/// بلفظ المالك «أفضل عمود بعنوان "مستلم" تحته في كل سطر مربع يحدد عند
/// التسليم، وما ليس محدد يكون غير مستلم، أظن هذا يكفي» — التحديد يحفظ
/// بقاعدة البيانات فوراً ويتحدث على المرحّلة بلا فك إقفال (علم عمل لا
/// محاسبة). الدفعة 21 (F-168 بكلمة المالك): عمّم المربع لكل الأنواع
/// — بيعاً وشراءً ومردودات — ليكون فلتر الاستلام بالأرشيف ذا معنى
/// لكل النوع، وخانة المورد المسؤول باقت للبيع حصراً (D-132).
///
/// س-138 (D-132، دفعة 12): المورد المسؤول بكل سطر — اختيار يدوي من
/// الموردين مع اقتراح من آخر فاتورة شراء مرحّلة للصنف، والاختيار يُخزَّن
/// على السطر لا يُخمَّن لحظة العرض.
///
/// زر «تسليم الكل» (قرار المالك «يوجد زر تسليم الكل — لا بأس»، س43):
/// تعليم كل سطور الفاتورة مستلمة بضغطة — تسهيل البيع الذي يُسلَّم
/// دفعة واحدة. وبأمره ذاته بقت خانة «ملاحظة التسليم» خارج الدفعة.
class InvoiceDetailScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final int invoiceId;

  /// س326 (مسار التجربة الموحد): هل الشاشة مضمّنة بلوحة شل سطح المكتب
  /// المزدوج؟ — اللوحة المضمّنة بلا زر رجوع (الشل يملك التنقل: القائمة
  /// بجوار اللوحة أبداً لا تختفي)، والشاشة الكاملة على الضيّق برجوعها
  /// القائم حرفاً (الجوال لا يُمس).
  final bool embedded;

  const InvoiceDetailScreen({
    super.key,
    required this.db,
    required this.invoiceId,
    this.embedded = false,
  });

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  InvoiceDocument? _invoice;
  List<InvoiceLineDocument> _lines = [];
  Map<int, Item> _itemById = {};

  /// س-148/D-138 (دفعة 14): أساس عدّاد التسليم — الافتراضي الكميات
  /// بالواحدة بقائمة منسدلة في نفس السطر بقرار المالك، وأسماء الوحدات
  /// لتجميعها.
  DeliveryBasis _deliveryBasis = DeliveryBasis.quantities;
  Map<int, String> _unitNames = {};

  /// س-10 (الدفعة 30): أسماء مستويات التعبئة — الخلاصة «بالواحدة»
  /// بوحدة اللقطة لكل سطر.
  Map<int, String> _levelNameById = {};

  /// الموردون النشطون لخانة «المورد المسؤول» (س-138/D-132).
  List<Party> _suppliers = [];

  /// س-156/D-154 (دفعة 17): المدفوع من محرك المطابقة، ورمزا العملتين
  /// (المستند والأساس) من جدولهما — لسان نقدية/ذمة والمدفوع والباقي.
  int _covered = 0;
  String _docSuffix = '';
  String _baseSymbol = kBaseCurrencySymbol;

  /// اقتراح المورد لكل صنف — من آخر شراء مرحّل (قراءة عند التحميل
  /// حصراً؛ من يختار يُخزَّن فلا يعاد الاقتراح فوق اختيار).
  Map<int, int> _supplierSuggestion = {};

  bool _loaded = false;
  String? _error;
  bool _busy = false;

  /// س164: جلسة الصاحب وصورة آخر تقديم (هوية المنشئ) — فصل الأيدي:
  /// صاحب المسودة يرى زر الترحيل على مسودته، وصاحب البوابة على
  /// مسودات كل الأيدي (إفصاح لا حجب F-016).
  SessionInfo? _session;
  InvoiceSubmissionInfo? _submission;

  bool get _canPostOthers => _session?.canPostOthersInvoices ?? false;
  bool get _isCreator =>
      _session != null &&
      _submission != null &&
      _submission!.userId == _session!.user.id;
  bool get _canPostDraft => _canPostOthers || _isCreator;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPerms();
  }

  /// س368 (الموجة المجمّعة دفعة الأمان 4): صلاحية الجلسة لشاشة تفاصيل
  /// الفاتورة — مدخلها القائمة وقائمة طرفه يحرسانها من قبلُ، وهذا حرس
  /// النفس لكل مدخل قادم (مثال المراجعة: من يبلغ التفاصيل من درب غير
  /// محرس لا ينشئ منها مرتجعاً). الجلسة الخالية تمر (عرف س332).
  RolePermissions? _perms;

  Future<void> _loadPerms() async {
    final perms = await widget.db.sessionPermissions();
    if (!mounted) return;
    setState(() => _perms = perms);
  }

  /// س326 (مسار التجربة الموحد — عيب اللوحة الجامدة): لوحة الشل تضمّن
  /// الشاشة ذاتها ويتبدّل معرفها بتبدّل الاختيار — فبدون هذه البوابة
  /// كانت القراءة عند الإنشاء حصراً فتتجمد اللوحة على أول فاتورة مهما
  /// تبدّل الاختيار بعدها. تغيّر المعرف يعيد القراءة، والمحتوى القائم
  /// يبقى ظاهراً حتى يصل الجديد (لا وميض انتظار بين اختيارين).
  @override
  void didUpdateWidget(covariant InvoiceDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.invoiceId != widget.invoiceId) _load();
  }

  /// التحميل الأول — كل بيانات الشاشة دفعة واحدة (درس السرد الكسول:
  /// لا Future يُنشأ داخل build).
  Future<void> _load() async {
    try {
      final invoice = await widget.db.invoiceById(widget.invoiceId);
      final lines = invoice == null
          ? const <InvoiceLineDocument>[]
          : await widget.db.invoiceLines(widget.invoiceId);
      final items = await widget.db.select(widget.db.items).get();
      final parties = await widget.db.select(widget.db.parties).get();
      // س-156/D-154: المغطى بالمحرك ورمز العملتين من جدولهما.
      final covered = invoice == null
          ? 0
          : await widget.db.invoiceCoveredDocMinor(widget.invoiceId);
      final currencies = await widget.db.currenciesOf();
      String baseCode = 'SYP';
      String docCode = '';
      for (final c in currencies) {
        if (c.id == 1) baseCode = c.code;
        if (invoice != null && c.id == invoice.currencyId) docCode = c.code;
      }
      final docSymbol = currencySymbol(docCode);
      // س-148/D-138: أسماء الوحدات لتجميع عدّاد التسليم «بالواحدة».
      final units = await widget.db.select(widget.db.units).get();
      // س-10 (الدفعة 30): أسماء المستويات لتجميع أسطر التعبئة بوحدتها.
      final groupLevels =
          await widget.db.select(widget.db.unitGroupLevels).get();
      final suggestions = <int, int>{};
      for (final line in lines) {
        final s = await widget.db
            .latestSupplierPartyIdForItem(line.itemId);
        if (s != null) suggestions[line.itemId] = s;
      }
      // س101: الجلسة وآخر تقديم معلق — زر الاعتماد بلسان دوره، والمانح
      // بلسانه على المسودة.
      final session = await loadSession(widget.db);
      final submission = invoice == null
          ? null
          : await widget.db.invoiceSubmissionOf(widget.invoiceId);
      if (!mounted) return;
      setState(() {
        _invoice = invoice;
        _lines = lines;
        _itemById = {for (final it in items) it.id: it};
        _suppliers = parties
            .where((p) => p.kind == 'supplier' && p.isActive)
            .toList();
        _supplierSuggestion = suggestions;
        _unitNames = {for (final u in units) u.id: u.name};
        _levelNameById = {for (final l in groupLevels) l.id: l.name};
        _covered = covered;
        _docSuffix = docSymbol.isEmpty ? S.inDocumentCurrency : docSymbol;
        _baseSymbol = currencySymbol(baseCode);
        _session = session;
        _submission = submission;
        _loaded = true;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.detail_load');
      if (!mounted) return;
      setState(() {
        _error = '$e${dqTag(e)}';
        _loaded = true;
      });
    }
  }

  /// إعادة قراءة السطور بعد تحديث علم التسليم أو المورد — الشاشة تعرض
  /// ما خُزّن حصراً.
  Future<void> _reloadLines() async {
    final lines = await widget.db.invoiceLines(widget.invoiceId);
    if (!mounted) return;
    setState(() => _lines = lines);
  }

  bool get _isSale =>
      _invoice != null &&
      InvoiceKind.fromStorage(_invoice!.kind) == InvoiceKind.sale;

  bool get _hasUndelivered => _lines.any((l) => !l.delivered);

  /// س-137/D-131: تحديد المربع يحفظ فوراً — لا علم مؤقت يضيع بإغلاق
  /// الشاشة، والرسالة عند الفشل لا صمت.
  Future<void> _toggleDelivered(InvoiceLineDocument line, bool value) async {
    setState(() => _busy = true);
    try {
      await widget.db.setInvoiceLineDelivered(line.id, delivered: value);
      await _reloadLines();
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.deliver');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.deliveryFlagFailed(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// زر «تسليم الكل» (س43 «لا بأس»): تعليم كل السطور غير المستلمة
  /// بضغطة واحدة.
  Future<void> _deliverAll() async {
    setState(() => _busy = true);
    try {
      for (final line in _lines.where((l) => !l.delivered)) {
        await widget.db.setInvoiceLineDelivered(line.id, delivered: true);
      }
      await _reloadLines();
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.deliver_all');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.deliveryFlagFailed(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// س-138/D-132: اختيار المورد يُخزَّن على السطر فوراً.
  Future<void> _setSupplier(InvoiceLineDocument line, int? partyId) async {
    setState(() => _busy = true);
    try {
      await widget.db.setInvoiceLineSupplier(line.id, supplierPartyId: partyId);
      await _reloadLines();
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.supplier');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.responsibleSupplierFailed(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _print() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes =
          await buildInvoicePrintoutBytes(widget.db, widget.invoiceId);
      if (!mounted) return;
      await printPdfBytes(context, bytes);
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.print');
      messenger.showSnackBar(
        SnackBar(content: Text(S.printFailed(e, dqTag(e)))),
      );
    }
  }

  /// D-258 (س244): مشاركة المستند بمسار المشاركة — الخطوة الأولى
  /// الصيغة (PDF للمطبوع القائم أو CSV أو أكسل لجدول أسطره — D-313)
  /// والوجهة (تنزيل أو حفظ على الجهاز) — القسيمة واحدة للجميع (س-133)
  /// والمسار موحد بكل السجلات (D-257: توحيد المكان والسلوك) — ولا
  /// خطوة نطاق للمستند الواحد (نطاقه ذاته — لا خيارات كاذبة).
  Future<void> _share() async {
    final invoice = await widget.db.invoiceById(widget.invoiceId);
    if (invoice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.noInvoiceWithId)),
      );
      return;
    }
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${invoiceDisplayLabelOf(invoice)}.pdf',
      csvName: '${invoiceDisplayLabelOf(invoice)}.csv',
      excelName: '${invoiceDisplayLabelOf(invoice)}.xlsx',
      logContext: 'invoice.share',
    clientDocument: true,
      buildPdf: (scope) =>
          buildInvoicePrintoutBytes(widget.db, widget.invoiceId),
      buildCsv: (scope, csvSeparator) =>
          _invoiceLinesCsv(invoice, csvSeparator),
      buildExcel: (scope) async => buildXlsxSnapshot(
        title: invoiceDisplayLabelOf(invoice),
        columns: [
          S.itemLabel,
          S.unitLabel,
          S.quantityLabel,
          S.unitPriceLabel,
          S.discountLabel,
          S.netLabel,
        ],
        rows: await _invoiceLineGrid(invoice),
        footer: [
          // س304 (D-314): ضريبة المستند بجملته فوق الإجمالي — وبلا
          // ضريبة يخفى فالتصدير كالقائم حرفاً.
          if (invoice.taxDocMinor != 0)
            (S.taxLabel, formatMinorAmount(invoice.taxDocMinor)),
          (S.totalLabel, formatMinorAmount(invoice.totalDocMinor)),
        ],
      ),
    );
  }

  /// CSV أسطر المستند (D-258 — س244): جدول الأسطر بباني المجال النقي
  /// ذاته (UTF-8 مع BOM) — الصنف (أو وصف السطر الحر) ووحدته وكميته
  /// وسعره وخصمه وصافيه — والوحدة اسم مستوى التعبئة عند الدخول بها.
  /// وD-313: أكسل أسطر المستند بالبنية ذاتها (شبكة الأسطر نفسها
  /// بباني المجال النقي XLSX) — فالثلاثة صورٌ واحدة لعرضٍ واحد (F-166).
  Future<String> _invoiceLinesCsv(InvoiceDocument invoice,
      String csvSeparator) async {
    // ن-91 (م10): الفاصل من الإعدادات — المستند الواحد بعملته.
    return buildCsvSnapshot(
      title: invoiceDisplayLabelOf(invoice),
      separator: csvSeparator,
      columns: [
        S.itemLabel,
        S.unitLabel,
        S.quantityLabel,
        S.unitPriceLabel,
        S.discountLabel,
        S.netLabel,
      ],
      // ن-45 (س322): الصنف/الوصف الحر (0) والوحدة (1) نصان حران.
      textColumns: const [true, true, false, false, false, false],
      rows: await _invoiceLineGrid(invoice),
      footer: [
        // س304 (D-314): ضريبة المستند بجملته فوق الإجمالي — وبلا
        // ضريبة يخفى فالتصدير كالقائم حرفاً.
        if (invoice.taxDocMinor != 0)
          (S.taxLabel, formatMinorAmount(invoice.taxDocMinor)),
        (S.totalLabel, formatMinorAmount(invoice.totalDocMinor)),
      ],
    );
  }

  /// شبكة أسطر المستند (D-313) — الصفوف ذاتها التي يكتبها CSV بذاتها
  /// حرفاً: الصنف (أو وصف السطر الحر) ووحدته وكميته وسعره وخصمه
  /// وصافيه — مصدر واحد للصيغتين فلا انحراف بينهما (عرف F-166).
  Future<List<List<String>>> _invoiceLineGrid(
      InvoiceDocument invoice) async {
    final lines = await widget.db.invoiceLines(widget.invoiceId);
    final items = await widget.db.select(widget.db.items).get();
    final itemById = {for (final it in items) it.id: it};
    final units = await widget.db.select(widget.db.units).get();
    final unitNameById = {for (final u in units) u.id: u.name};
    final levels =
        await widget.db.select(widget.db.unitGroupLevels).get();
    final levelNameById = {for (final l in levels) l.id: l.name};
    return [
      for (final l in lines)
        [
          l.isFree
              ? (l.description ?? '')
              : (itemById[l.itemId]?.name ?? ''),
          l.unitLevelId != null
              ? (levelNameById[l.unitLevelId] ?? '')
              : (unitNameById[l.unitId] ?? ''),
          groupDigits(l.qty),
          formatMinorAmount(l.unitPriceMinor),
          l.discountMinor > 0 ? formatMinorAmount(l.discountMinor) : '',
          formatMinorAmount(l.lineTotalDocMinor),
        ],
    ];
  }

  /// س164: الترحيل من التفاصيل — المحرك ذاته، والنجاح يعيد
  /// قراءة الشاشة فيظهر الرقم والحالة المرحّلة.
  Future<void> _approve() async {
    final invoice = _invoice;
    if (invoice == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.db.postInvoice(widget.invoiceId);
      messenger.showSnackBar(SnackBar(
        content: Text(S.postedWithNumber((await widget.db.invoiceById(widget.invoiceId))?.number ?? '')),
      ));
      await _load();
      // س119: الترحيل من التفاصيل يفتح أمر الطباعة بنسختَيه أيضاً.
      if (!mounted) return;
      await showInvoicePrintCopiesDialog(
          context, widget.db, widget.invoiceId);
    } on InvoiceValidationException catch (e) {
      await dqLog(widget.db, e, context: 'invoice.post');
      if (!mounted) return;
      setState(() => _busy = false);
      // ن-78 (م10): مبالغ الرسائل بلسان عملتي المستند والأساس.
      final currencies = await widget.db.currenciesOf();
      final invoice = _invoice;
      final doc = invoice == null
          ? null
          : _messageCurrencyById(currencies, invoice.currencyId);
      final base = _baseOf(currencies);
      messenger.showSnackBar(SnackBar(
        content: Text(
          S.postRejectedWithReason(
            [
              for (final err in e.errors)
                describeInvoiceValidationError(err, doc: doc, base: base)
            ].join(' · ')
          , dqTag(e)),
        ),
        duration: const Duration(seconds: 5),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.post');
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(content: Text(S.postFailed(e, dqTag(e)))));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        // س326: اللوحة المضمّنة بلا رجوع بحالاتها الثلاث كذلك —
        // انتظاراً كانت أم خطأً أم غياباً.
        appBar: AppBar(
            title:  Text(S.invoiceDetailsTitle),
            automaticallyImplyLeading: !widget.embedded),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    // س368: حارس الجسم — التفاصيل بيد وحدة الفواتير فلا محتوى ولا
    // أزرار إنشاء لمن لا يملكها (رسالة لا صمت).
    if (_perms != null && !_perms!.allows('invoices')) {
      return Scaffold(
        appBar: AppBar(
            title:  Text(S.invoiceDetailsTitle),
            automaticallyImplyLeading: !widget.embedded),
        body: Center(child: Text(S.drillTileDenied(S.invoiceDetailsTitle))),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
            title:  Text(S.invoiceDetailsTitle),
            automaticallyImplyLeading: !widget.embedded),
        body: Center(child: Text(_error!)),
      );
    }
    final invoice = _invoice;
    if (invoice == null) {
      return Scaffold(
        appBar: AppBar(
            title:  Text(S.invoiceDetailsTitle),
            automaticallyImplyLeading: !widget.embedded),
        body:  Center(child: Text(S.noInvoiceWithId)),
      );
    }
    return Scaffold(
      // د3 (توحيد الشريط العلوي لشاشات التحرير والتفصيل): التسمية
      // بالنوع والرقم — والطباعة والمشاركة انتقلا من جسم التفاصيل
      // (س-133/D-127 كانا أعلى التفاصيل بنصيهما) إلى أيقونتَي الشريط
      // بعرف الأرشيف القائم (D-257: الأيقونة لا النص).
      appBar: diqqahDocTopBar(
        label: invoiceDisplayLabelOf(invoice),
        onPrint: _print,
        onShare: _share,
        busy: _busy,
        embedded: widget.embedded,
      ),
      // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى.
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context),
            vertical: 12),
        children: [
          // س203: «مردود من هذه الفاتورة» — لكل أصل مُرحَّل حصراً
          // (المرحّلة وأولادها مدفوعة وجزئية فالأصل المرجع في المحرك
          // مرحَّل — س-05/س-11) ولبيعٍ وشراء أصليين فلا مردوداً على
          // مردود — يفتح النموذج بجهة الأصل ومعرّفه معبّأً حرفاً.
          if (invoice.state != 'draft' &&
              (invoice.kind == 'sale' ||
                  invoice.kind == 'purchase'))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: () {
                  final returnKind = invoice.kind == 'sale'
                      ? InvoiceKind.saleReturn
                      : InvoiceKind.purchaseReturn;
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => InvoiceEditScreen(
                      db: widget.db,
                      initialKind: returnKind,
                      initialOriginalInvoiceId: invoice.id,
                    ),
                  ));
                },
                icon: const Icon(Icons.assignment_return_outlined),
                label:  Text(S.returnFromThisInvoice),
              ),
            ),
          // س164: شريط المسودة فوق التفاصيل — لسان حالة المسودة
          // بهوية منشئها، وزر الترحيل للبوابة أو لصاحب اليد
          // بنفس المحرك.
          if (invoice.state == 'draft')
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _submission == null
                          ? S.draftBanner
                          : S.draftSavedBy(_submission!.userName, _submission!.roleName),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (_canPostDraft) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _busy ? null : _approve,
                        icon: const Icon(Icons.task_alt_outlined),
                        label:  Text(S.postAction),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ListTile(
            title: Text(invoiceDisplayLabelOf(invoice)),
            subtitle: Text(
                S.dateAndPayment(invoice.invoiceDate, invoice.cashBoxId != null ? S.cashLabel : S.onAccountLabel, invoice.state == 'draft' ? S.draftSuffix : '')),
          ),
          ListTile(
            title: Text(S.totalWithAmount(formatMinorAmount(invoice.totalDocMinor), _docSuffix)),
            subtitle: Text(
                S.paidAndRemaining(invoice.currencyId != 1 ? S.equivalentTrailing(_baseSymbol, formatMinorAmount(invoice.totalBaseMinor)) : '', formatMinorAmount(_covered), formatMinorAmount(invoice.totalDocMinor - _covered))),
          ),
          // س304 (الموجة 6 الدفعة 3/ب — D-314): ضريبة المستند بجملته
          // لسان ثانٍ فوق الإجمالي — وبلا ضريبة يخفى فالتفصيل كالقائم.
          if (invoice.taxDocMinor != 0)
            ListTile(
              title: Text(S.taxLabel),
              subtitle: Text(
                  '${formatMinorAmount(invoice.taxDocMinor)} $_docSuffix'),
              dense: true,
            ),
          // س-148/D-138 (دفعة 14): عدّاد التسليم «مستلم X من Y»
          // بأساسه الافتراضي (الكميات بالواحدة) وقائمة التبديل
          // بخيارَيها في نفس السطر — بقرار المالك الحرفي.
          // الدفعة 21 (F-168): بكل الأنواع بعد تعميم العلم.
          if (_lines.isNotEmpty) _deliveryCounterRow(),
          // زر «تسليم الكل» (س43 «لا بأس») — يظهر ما دام سطر غير مستلم
          // ويُسحب كلياً من الشاشة عند اكتمال التسليم (لا زر ميت معطل).
          // الدفعة 21 (F-168): بكل الأنواع بعد تعميم العلم.
          if (_lines.isNotEmpty && _hasUndelivered)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: FilledButton.tonalIcon(
                  onPressed: _busy ? null : _deliverAll,
                  icon: const Icon(Icons.done_all_outlined),
                  label:  Text(S.deliverAll),
                ),
              ),
            ),
          const Divider(),
          for (final line in _lines) _lineTile(line),
          if (_lines.isEmpty)  ListTile(title: Text(S.noLines)),
        ],
      ),
    );
  }

  /// س-10 (الدفعة 30): وحدة سطر الفاتورة بلقطته — مستوى التعبئة عند
  /// الإدخال بها والأساسية وإلا، فتتجمع الكميات بوحدة كل سطر لا
  /// بالأساسية كلها (نمط D-138 «بالواحدة» على لقطة السطر).
  String _lineUnitLabel(InvoiceLineDocument l) => l.unitLevelId == null
      ? (_unitNames[l.unitId] ?? '')
      : (_levelNameById[l.unitLevelId] ?? '');

  /// س-148/D-138: عدّاد التسليم وقائمة التبديل في نفس السطر —
  /// النص بأساس العد المختار والقائمة بخيارَيها (الكميات/الأسطر).
  Widget _deliveryCounterRow() {
    final deliveredQty = quantitiesByUnit([
      for (final l in _lines)
        if (l.delivered) (l.qty, _lineUnitLabel(l)),
    ]);
    final totalQty = quantitiesByUnit(
        [for (final l in _lines) (l.qty, _lineUnitLabel(l))]);
    final text = invoiceDeliverySummary(
      deliveredLines: _lines.where((l) => l.delivered).length,
      totalLines: _lines.length,
      deliveredQtyByUnit: deliveredQty,
      totalQtyByUnit: totalQty,
      basis: _deliveryBasis,
    );
    return Row(
      children: [
        Expanded(child: Text(text)),
        // س198 (م15 من تقرير فحص الواجهات وفق M3): كان المنسدل عارياً
        // بلا عنوان ولا تسمية وصولية فيقرأه قارئ الشاشة قيمةً بلا اسم
        // — فصار DropdownButtonFormField بعنوان «أساس العد» الدائم
        // بعرض محدود لا يزيح نص العدّاد (نمط حقول النموذج ذاتها).
        // والعرض 232 وعلامة isExpanded درس الجولة #376: بـ190 فيض
        // أفقي 14 بكسلاً بقيمة «حسب الكميات» وأيقونتها (نمط درس
        // س-108 RenderFlex)، وisExpanded يقص القيمة الطويلة لا فيض.
        SizedBox(
          width: 232,
          child: DropdownButtonFormField<DeliveryBasis>(
            initialValue: _deliveryBasis,
            isDense: true,
            isExpanded: true,
            decoration:  InputDecoration(labelText: S.countingBasis),
            items: [
              for (final b in deliveryBasisChoices)
                DropdownMenuItem(
                    value: b, child: Text(S.byBasis(deliveryBasisLabel(b)))),
            ],
            onChanged: (b) {
              if (b != null) setState(() => _deliveryBasis = b);
            },
          ),
        ),
      ],
    );
  }

  /// سطر الفاتورة — بعمود «مستلم» في كل الأنواع (الدفعة 21/F-168)
  /// وخانة المورد في البيع حصراً (س-137/س-138) وباسم الصنف لا رقمه
  /// (المبدأ المؤسسي س-143: كل اسم مدخلاً — والنقر يفتح ورقة الصنف
  /// بدفعة 13).
  Widget _lineTile(InvoiceLineDocument line) {
    final item = _itemById[line.itemId];
    final itemName = item?.name ?? S.itemWithNumber(line.itemId);
    final title =
        '$itemName — ${line.qty} × ${formatMinorAmount(line.unitPriceMinor)}';
    final isSale = _isSale;
    final kind = _invoice == null
        ? InvoiceKind.sale
        : InvoiceKind.fromStorage(_invoice!.kind);
    final suggestion = isSale ? _supplierSuggestion[line.itemId] : null;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            ListTile(
              title: Text(title),
              subtitle: Text(
                  S.amountWith(formatMinorAmount(line.lineTotalDocMinor))),
              // س-137/D-131: مربع «مستلم» الواحد — غير محدد افتراضاً
              // لكل سطر، والتحديد يحفظ فوراً. الدفعة 21 (F-168): بكل
              // الأنواع بعد تعميم العلم بكلمة المالك.
              trailing: Checkbox(
                value: line.delivered,
                onChanged: _busy
                    ? null
                    : (value) => _toggleDelivered(line, value ?? false),
              ),
              // س-144/D-136: سطر الفاتورة من مواضع ورقة الصنف الخمسة.
              // س375: العودة من الورقة تجدد القراءة — اسم الصنف بالسطر
              // قد تغيّر بيد الورقة (إظهار الواقع F-016).
              onTap: () => showItemSheet(context, widget.db, line.itemId,
                  itemName, onEdited: _load),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  // الدفعة 21 (F-168): لسان الحالة من المنبع الموحد —
                  // البيع بلفظه المعتمد والأنواع الأخرى بلسان الاستلام.
                  receiptLineStatusFor(kind, line.delivered),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            // س-138/D-132: خانة المورد المسؤول بفواتير البيع حصراً —
            // عهدها D-132 ولم يمسه تعميم الدفعة 21.
            if (isSale)
              DropdownButtonFormField<int>(
                initialValue: line.supplierPartyId,
                isExpanded: true,
                decoration:  InputDecoration(
                  labelText: S.responsibleSupplier,
                  border: InputBorder.none,
                ),
                items: [
                   DropdownMenuItem<int>(
                      value: null, child: Text(S.noSupplier)),
                  for (final p in _suppliers)
                    DropdownMenuItem<int>(value: p.id, child: Text(p.name)),
                ],
                onChanged:
                    _busy ? null : (value) => _setSupplier(line, value),
              ),
            // س-138/D-132: الاقتراح من آخر شراء مرحّل — عرضاً لا كتابة،
            // ومن اختار فاختياره هو المخزّن.
            if (isSale &&
                line.supplierPartyId == null &&
                suggestion != null) ...[
              for (final p in _suppliers)
                if (p.id == suggestion)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Text(
                        S.suggestedLastPurchase(p.name),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}
