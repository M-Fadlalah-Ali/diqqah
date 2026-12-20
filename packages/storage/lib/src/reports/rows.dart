// مكتبة صفوف عرض التقارير — الوحدة الحقيقية الخامسة بدفعة ج5
// من الطبقة ب (وثيقة 17 §2-2/§3-ب — تنفيذ 2026-12-09). كانت هذه
// التصريحات العلوية بجزء reports/reports.dart (خلطة القراءات الخامسة
// منذ ب5) فانفصلت اليوم مكتبةً حقيقية مستوردة ومصدَّرة من
// database.dart (نمط ج1: المستورد يرى ذات الأسماء — فبوابة السطح
// العام بخط أساس v47 مطابقة حرفاً) — وأجساد القارئات بمكتبتها
// reports/reports.dart المستوردة بلا تصدير (نمط ج3/ج4).
// البانِيان: JournalBookBuilder عام كما كان (واجهة مرصودة بالسطح
// العامة تبقى عاماً) و_AgingPartyBuilder خاص فسكن مكتبة الأجساد.

import 'package:diqqah_domain/diqqah_domain.dart';

/// سطر في كشف الحساب (س-146/D-137) — قيدٌ بتاريخه ورقمه وبيانه
/// ومدينه ودائنه والرصيد التراكمي بعده.
class AccountStatementEntry {
  final int moveId;
  final String moveDate;
  final String moveNumber;
  final String? narration;
  final int debitMinor;
  final int creditMinor;

  /// الرصيد التراكمي بعد القيد باتجاه الحساب الطبيعي (نمط الميزان:
  /// موجب على جانبه الطبيعي وسالب على المعاكس — لا يُقلب خفية).
  final int runningBalanceMinor;

  const AccountStatementEntry({
    required this.moveId,
    required this.moveDate,
    required this.moveNumber,
    required this.narration,
    required this.debitMinor,
    required this.creditMinor,
    required this.runningBalanceMinor,
  });
}


/// كشف الحساب كاملاً (س-146/D-137) — «دفتر الأستاذ» المعروف: كل قيود
/// الحساب بترتيب الزمن، والمجاميع والرصيد النهائي يطابقان صف الحساب
/// في ميزان المراجعة حصراً.
class AccountStatementReport {
  final AccountInfo account;
  final List<AccountStatementEntry> entries;
  final int totalDebitMinor;
  final int totalCreditMinor;
  final int closingBalanceMinor;

  const AccountStatementReport({
    required this.account,
    required this.entries,
    required this.totalDebitMinor,
    required this.totalCreditMinor,
    required this.closingBalanceMinor,
  });
}


/// سطر في كشف حساب الطرف (س-147) — قيدٌ على طرف بذمّته.
class PartyStatementEntry {
  final int moveId;
  final String moveDate;
  final String moveNumber;
  final String? narration;
  final String accountCode;
  final int debitMinor;
  final int creditMinor;

  /// الصافي التراكمي بعد القيد: موجب «هم يدينون لنا» وسالب «نحن
  /// مدينون لهم» — بصيغة الذمم ذاتها (مدين − دائن).
  final int runningNetDebitMinor;

  const PartyStatementEntry({
    required this.moveId,
    required this.moveDate,
    required this.moveNumber,
    required this.narration,
    required this.accountCode,
    required this.debitMinor,
    required this.creditMinor,
    required this.runningNetDebitMinor,
  });
}


/// كشف حساب الطرف كاملاً (س-147) — ضابطه: صافيه النهائي يطابق صف
/// الطرف في تقرير الذمم حصراً (مدين − دائن على أرجل طرفه).
class PartyStatementReport {
  final int partyId;
  final String partyName;
  final List<PartyStatementEntry> entries;
  final int totalDebitMinor;
  final int totalCreditMinor;
  final int closingNetDebitMinor;

  const PartyStatementReport({
    required this.partyId,
    required this.partyName,
    required this.entries,
    required this.totalDebitMinor,
    required this.totalCreditMinor,
    required this.closingNetDebitMinor,
  });
}


/// حركة الصنف الواحد (س-145/D-136) — لقطات مخزونه من سجل الحركات
/// حصراً بفاتورتها وتاريخها، بترتيب الورود (لقطات لا تعدل — F-140).
class ItemStockMoveRow {
  final int moveId;
  final bool isIn;
  final int qtyBase;
  final String? warehouseName;
  final int valueBaseMinor;
  final String dateText;
  final String? docLabel;

  /// س366 (الموجة المجمّعة دفعة الأمان 1): طرف المستند واسمه — لحركة
  /// المادة تعرض الطرف بعمودها (فواتير البيع والشراء حصراً تحمل طرفاً
  /// — المستندات المخزنية الأخرى بلا طرف فتبقى فارغة)، والعرض يحجب
  /// الاسم عمن لا يملك رؤية الأطراف (حكم الواجهة لا القارئة).
  final int? partyId;
  final String? partyName;

  const ItemStockMoveRow({
    required this.moveId,
    required this.isIn,
    required this.qtyBase,
    required this.warehouseName,
    required this.valueBaseMinor,
    required this.dateText,
    required this.docLabel,
    this.partyId,
    this.partyName,
  });
}


// ═══ دفعة (15) «ما قبل إغلاق م1» — صفوف التقريرَين الجديدَين ═══
// (درس بنية الملف الكبرى س43: الأصناف الجديدة خارج الصنف العملاق
// DiqqahDatabase حصراً بعد إقفاله — فتوليد database.g.dart يبقى سالماً)

/// س-151/D-149: فاتورة مفتوحة داخل أعمار طرف — رصيدها المفتوح
/// بوحدات المستند والأساسية، وأيام تجاوزها عن موعد الاستحقاق
/// (سالب = لم يستحق بعد، وصفر = استحقاق اليوم).
class AgingInvoiceRow {
  final int invoiceId;
  final String number;
  final String invoiceDate;
  final String? dueDate;
  final int remainingDocMinor;
  final int remainingBaseMinor;
  final int daysOver;
  final String currencyCode;

  const AgingInvoiceRow({
    required this.invoiceId,
    required this.number,
    required this.invoiceDate,
    required this.dueDate,
    required this.remainingDocMinor,
    required this.remainingBaseMinor,
    required this.daysOver,
    required this.currencyCode,
  });
}


/// س-151/D-149: صف طرف واحد بتقرير الأعمار — مبالغه موزعة على الفوهج
/// بمؤشر الفوهة (0 = غير مستحق، ثم الفوهج بالترتيب، وأخيراً «أكثر من
/// آخر فوهة»)، والاتجاهان بمجال الذمم (05 §5): هم يدينون لنا / نحن
/// مدينون لهم، وفواتيره المفتوحة مدخلها (D-135).
class AgingPartyRow {
  final int partyId;
  final String partyName;
  final bool theyOweUs;

  /// المبالغ بالأساسية بمؤشر الفوهة — بطول الفوهج + 2 دائماً.
  final List<int> bucketMinor;
  final List<AgingInvoiceRow> invoices;

  int get totalMinor => bucketMinor.fold(0, (a, b) => a + b);

  const AgingPartyRow({
    required this.partyId,
    required this.partyName,
    required this.theyOweUs,
    required this.bucketMinor,
    required this.invoices,
  });
}


/// س-151/D-149: تقرير الأعمار كاملاً — الفوهج بنسخها المعتمدة
/// ولسانها المحسوب («حتى 30 يوماً»...)، وصفوف الأطراف بترتيب
/// المدينة ثم الدائنة (D-130)، ومجاميع الفوهج والإجمالي.
class AgingReport {
  final List<int> thresholds;
  final List<String> bucketLabels;
  final List<AgingPartyRow> parties;
  final List<int> bucketTotalsMinor;

  int get totalMinor => bucketTotalsMinor.fold(0, (a, b) => a + b);

  const AgingReport({
    required this.thresholds,
    required this.bucketLabels,
    required this.parties,
    required this.bucketTotalsMinor,
  });
}


/// س-152/D-150: سطر قيد بدفتر اليومية — الحساب الورقي والطرف
/// والجانبتان كما خُزّنت.
class JournalBookLine {
  final String accountCode;
  final String accountName;
  final String? partyName;
  final int debitMinor;
  final int creditMinor;

  const JournalBookLine({
    required this.accountCode,
    required this.accountName,
    required this.partyName,
    required this.debitMinor,
    required this.creditMinor,
  });
}


/// س-152/D-150: قيد واحد بدفتر اليومية — ترويسته (التاريخ والرقم
/// والدفتر والبيان) وأسطره، بمجاميع جانبَيه من أسطره حصراً.
class JournalBookEntry {
  final int moveId;
  final String moveDate;
  final String moveNumber;
  final String journalName;
  final String? narration;
  final List<JournalBookLine> lines;
  final int totalDebitMinor;
  final int totalCreditMinor;

  const JournalBookEntry({
    required this.moveId,
    required this.moveDate,
    required this.moveNumber,
    required this.journalName,
    required this.narration,
    required this.lines,
    required this.totalDebitMinor,
    required this.totalCreditMinor,
  });
}


/// س-152/D-150: دفتر اليومية كاملاً — القيود بترتيب الزمن ومجموعا
/// الجانبين، وضابط توازنهما روح F-068: المجموعان متساويان حصراً.
class JournalBookReport {
  final List<JournalBookEntry> entries;
  final int totalDebitMinor;
  final int totalCreditMinor;

  bool get isBalanced => totalDebitMinor == totalCreditMinor;

  const JournalBookReport({
    required this.entries,
    required this.totalDebitMinor,
    required this.totalCreditMinor,
  });
}


/// بانِي قيد دفتر اليومية — يبني الصف عند أول سطر ثم يملاه ببقية
/// الأسطر (أداة داخلية للقارئة لا واجهة عامة).
class JournalBookBuilder {
  final int moveId;
  final String moveDate;
  final String moveNumber;
  final String journalName;
  final String? narration;
  final List<JournalBookLine> lines = [];
  int _debit = 0;
  int _credit = 0;

  JournalBookBuilder({
    required this.moveId,
    required this.moveDate,
    required this.moveNumber,
    required this.journalName,
    required this.narration,
  });

  /// القيد يُبنى بعد اكتمال الأسطر حصراً — مجاميعه من أسطره المخزونة
  /// لا من لقطة مبكرة.
  JournalBookEntry build() => JournalBookEntry(
        moveId: moveId,
        moveDate: moveDate,
        moveNumber: moveNumber,
        journalName: journalName,
        narration: narration,
        lines: List<JournalBookLine>.unmodifiable(lines),
        totalDebitMinor: _debit,
        totalCreditMinor: _credit,
      );

  void addLine(JournalBookLine line) {
    lines.add(line);
    _debit += line.debitMinor;
    _credit += line.creditMinor;
  }
}


/// صورة مستودع (05 §3.3) — المستودع الواحد في م1 ببنية تعددية.
class WarehouseRow {
  final int id;
  final String name;
  final bool isActive;

  const WarehouseRow({
    required this.id,
    required this.name,
    required this.isActive,
  });
}


/// صف قائمة فواتير للتصفح (05 §4.1).
class InvoiceListRow {
  final int id;
  final String kind;

  /// فارغ للمسودة — الترقيم لحظة الترحيل حصراً (07 §1.9).
  final String number;
  final String invoiceDate;
  final String state;
  final int totalDocMinor;
  final int totalBaseMinor;
  final String currencyCode;

  /// الطرف للآجل واسم صندوق النقدية للنقدي — أحدهما فأعلى.
  final String? partyName;
  final String? boxName;

  /// الدفعة 21 (F-168): عدّادا أسطر الفاتورة من القاعدة — الكلي
  /// وغير المستلم منه. الأساس الذي يُبنى عليه لسان الحالة والفلتر،
  /// فلا إعادة حساب عند العرض ولا انحراف بين الشاشة والمطبوع.
  final int linesTotal;
  final int linesUndelivered;

  /// D-303 (الموجة 6 — مفاتيح البحث أ): بيان الفاتورة (ملاحظتها)
  /// — للبحث بألسنة العرض حصراً لا عمود عرض جديد: المطبوع والمصدّر
  /// والمطبوع صورة العرض القائمة (F-166).
  final String? narration;

  /// D-303: ملاحظات أسطر الفاتورة مجموعة نصاً واحداً (فارغ إن لا
  /// ملاحظات) — للبحث حصراً بذات حكم البيان أعلاه.
  final String lineNotes;

  const InvoiceListRow({
    required this.id,
    required this.kind,
    required this.number,
    required this.invoiceDate,
    required this.state,
    required this.totalDocMinor,
    required this.totalBaseMinor,
    required this.currencyCode,
    required this.partyName,
    required this.boxName,
    required this.linesTotal,
    required this.linesUndelivered,
    required this.narration,
    required this.lineNotes,
  });

  /// «فاتورة بيع » + الرقم المخزن كما هو (قديم أو جديد — D-169) —
  /// والمسودة بلا رقم بعد فتسميتها «— مسودة».
  String get displayLabel {
    final k = InvoiceKind.fromStorage(kind);
    final kindLabel =
        sequenceKindLabels[invoiceSequenceKind(k)] ?? k.label;
    return number.isEmpty ? '$kindLabel — مسودة' : '$kindLabel $number';
  }

  String get stateLabel => InvoiceState.fromStorage(state).label;

  InvoiceKind get kindValue => InvoiceKind.fromStorage(kind);

  /// الطرف أو الصندوق بالعرض — الآجل طرفاً والنقدي صندوقاً (س-03/س-06).
  String get counterpartLabel =>
      partyName ?? boxName ?? '—';

  /// لسان حالة الاستلام للقائمة والمطبوع والCSV (الدفعة 21/F-168) —
  /// ثلاث حالات لا اثنتان: الثنائية تخفي الجزئي فتظهر فاتورة سُلِّم
  /// نصفها «غير مستلم» وكأن لم يُسلَّم منها شيء.
  String get receiptLabel {
    if (linesTotal > 0 && linesUndelivered == 0) return 'مكتمل الاستلام';
    final delivered = linesTotal - linesUndelivered;
    if (delivered > 0) return 'جزئي: مستلم $delivered من $linesTotal';
    return 'غير مستلم';
  }
}


/// صف قائمة سندات القبض والدفع للتصفح (05 §4.2/D-105).
class VoucherListRow {
  final int id;
  final String kind;
  final String number;
  final String voucherDate;
  final String state;
  final int amountDocMinor;
  final String? narration;
  final String currencyCode;

  /// طرف السند الطرفي — وحسابه المباشر لغير الطرفي (س-13/س-15).
  final String? partyName;
  final String? directAccountCode;
  final String boxName;

  const VoucherListRow({
    required this.id,
    required this.kind,
    required this.number,
    required this.voucherDate,
    required this.state,
    required this.amountDocMinor,
    required this.narration,
    required this.currencyCode,
    required this.partyName,
    required this.directAccountCode,
    required this.boxName,
  });

  String get displayLabel {
    final k = VoucherKind.fromStorage(kind);
    final kindLabel =
        sequenceKindLabels[voucherSequenceKind(k)] ?? k.label;
    // س104: المعلّق بلسانه «معلّق — في الطريق» لا «مسودة» — إنه قيد
    // الطريق مقيد وذمة الطرف صفت فكذبُ «مسودة» يخفي حقيقته (F-016).
    if (number.isEmpty) {
      return state == 'held'
          ? '$kindLabel — معلّق في الطريق'
          : '$kindLabel — مسودة';
    }
    return '$kindLabel $number';
  }

  String get stateLabel => switch (state) {
        'held' => 'معلّق — في الطريق',
        'posted' => 'مرحّل',
        'rejected' => 'مرفوض',
        _ => 'مسودة',
      };

  /// الجهة المعروضة بالسطر: طرفاً بلسان الطرفية أو حساباً بالكود
  /// للسند بغير طرف — والفراغ لا يظهر.
  String get counterpartLabel =>
      partyName ??
      (directAccountCode == null ? '—' : 'حساب $directAccountCode');
}


/// صف قائمة تحويلات الصناديق للتصفح (س-16/05 §6).
class BoxTransferListRow {
  final int id;
  final String number;
  final String transferDate;
  final String state;
  final int amountDocMinor;
  final String? narration;
  final String currencyCode;
  final String fromBoxName;
  final String toBoxName;

  const BoxTransferListRow({
    required this.id,
    required this.number,
    required this.transferDate,
    required this.state,
    required this.amountDocMinor,
    required this.narration,
    required this.currencyCode,
    required this.fromBoxName,
    required this.toBoxName,
  });

  String get displayLabel {
    final kindLabel = sequenceKindLabels['box_transfer'] ?? 'تحويل بين صناديق';
    return number.isEmpty ? '$kindLabel — مسودة' : '$kindLabel $number';
  }

  String get stateLabel =>
      state == 'posted' ? 'مرحّل' : 'مسودة';
}


class CashAdjustmentListRow {
  final int id;
  final String number;
  final String adjustmentDate;
  final String direction;
  final String state;
  final String reason;
  final int amountDocMinor;
  final String currencyCode;
  final String boxName;

  const CashAdjustmentListRow({
    required this.id,
    required this.number,
    required this.adjustmentDate,
    required this.direction,
    required this.state,
    required this.reason,
    required this.amountDocMinor,
    required this.currencyCode,
    required this.boxName,
  });

  String get displayLabel {
    final kindLabel =
        sequenceKindLabels['cash_adjustment'] ?? 'تسوية صندوق';
    return number.isEmpty ? '$kindLabel — مسودة' : '$kindLabel $number';
  }

  String get directionLabel =>
      CashAdjustmentDirection.fromStorage(direction).label;

  String get stateLabel =>
      state == 'posted' ? 'مرحّل' : 'مسودة';
}

/// سطر كشف الضريبة (الموجة 6 الدفعة 3/ب — D-314 «تفصيلها بالكشوف»):
/// نوع المستند ونسبته (×100) بمجموع الأساس الخاضع وضريبته بالوحدة
/// الصغرى الأساسية من أسطر الفواتير المرحّلة لقطاتها — قراءة خالصة.
class TaxStatementRow {
  final String kindStorage;
  final int rate100;

  /// الأساس الخاضع بالأساسية — مجموع صافي أسطر النوع والنسبة.
  final int baseMinor;

  /// الضريبة بالأساسية — مجموع لقطات ضريبة أسطرها.
  final int taxMinor;

  /// عدد الفواتير المرحّلة بالنوع والنسبة.
  final int invoiceCount;

  const TaxStatementRow({
    required this.kindStorage,
    required this.rate100,
    required this.baseMinor,
    required this.taxMinor,
    required this.invoiceCount,
  });
}

/// كشف الضريبة الكامل (D-314): صفوف النسب بأنواعها — والمركز الصافي
/// المستحق (ما تجتمع به النسب كلها على الحساب الرئيسي الواحد 215)
/// — ورصيد 215 بالدفتر يطابقه حرفاً (كاتباه واحد فالتطابق بنيوي).
class TaxStatementReport {
  final List<TaxStatementRow> rows;

  /// رصيد 215 «الضريبة المستحقة» بالدفتر — بجهة طبيعته الدائنة
  /// (دائن − مدين) فالموجب ضريبة مستحقة صافية.
  final int ledgerBalanceMinor;

  const TaxStatementReport({
    required this.rows,
    required this.ledgerBalanceMinor,
  });
}
