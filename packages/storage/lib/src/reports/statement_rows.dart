// مكتبة صفوف كشفي الصندوق والمستودع — س331 (بقرار المالك بس330
// «يمكن إفراد كشف الصندوق والمستودع بدفعة لاحقة» وأمره «إن كان
// بإمكانك تنفيذ كشف الصندوق والمستودع وم7 قبل المزامنة دون
// تعارضات مع بناء النسخة 0.314 فافعل»): انفصلت عن rows.dart ليبقى
// كل ملف تحت حد م6 (600 سطر) — ومصدرها واحد فالتصدير من
// database.dart يعرضها بذات الأسماء (نمط ج1 القائم حرفاً).
//
// صفوف عرض خالصة: قراءة فوق ما رُحّل حصراً بلا جلب جديد ولا حساب
// موازٍ — وكل صف مستنده رقمه ونوعه ليبني الوجه تسميته من المفاتيح
// ودوال المجال لا من نص مخزن (عقد D-089 نفسه).

/// سطر في كشف الصندوق — حركة نقد بتاريخ مستندها المرحّل واتجاهها
/// ومقدارها والرصيد التراكمي بعدها (س7: الرصيد الجاري بجانب كل
/// سطر في كشف الصندوق).
class BoxStatementEntry {
  /// تاريخ الحركة = تاريخ مستندها المرحّل (نمط فلتر الرصيد ن-36) —
  /// والحركة اليتيمة بلا مستند مرحّل تُدرج بتاريخ ولادتها فلا
  /// يُسقط ما لا تاريخ له من الرصيد (رصيد متحفظ كما بالمعادلة).
  final String dateText;

  /// نوع المستند المرجِع: 'voucher' و'box_transfer' و
  /// 'cash_adjustment' و'bank_reconciliation' و'invoice' و'opening'
  /// (استيراد أرصدة) — والحركة اليتيمة 'orphan'.
  final String docType;

  /// النوع الفرعي الخام للمستندات ذات أنواع (السند: قبض/دفع —
  /// والفاتورة: بيع/شراء/مردوداهما) ليصنع الوجه تسميته بدال المجال.
  final String? docKind;

  /// رقم المستند كما خُزن — والغائب يبقى فارغاً فتعرضه الواجهة '—'.
  final String? docNumber;

  /// الاتجاه: داخل ('in' و'transfer_in') أو خارج.
  final bool isIn;

  /// المقدار بالأساسية — موجب دائماً والاتجاه في isIn.
  final int amountBaseMinor;

  /// الرصيد الجاري بعد الحركة: الافتتاحي + الداخل − الخارج تراكمياً.
  final int runningBalanceMinor;

  const BoxStatementEntry({
    required this.dateText,
    required this.docType,
    required this.docKind,
    required this.docNumber,
    required this.isIn,
    required this.amountBaseMinor,
    required this.runningBalanceMinor,
  });
}

/// كشف الصندوق كاملاً — ضابطه: خاتمته رصيد الصندوق بمعادلته
/// (الافتتاحي + الداخل − الخارج) بعينها لا حساباً موازياً.
class BoxStatementReport {
  final int boxId;
  final String boxName;
  final int openingBalanceBaseMinor;
  final List<BoxStatementEntry> entries;
  final int totalInMinor;
  final int totalOutMinor;

  /// الرصيد الختامي — يطابق رصيد الصندوق المعروض بقائمته حرفاً.
  final int closingBalanceMinor;

  const BoxStatementReport({
    required this.boxId,
    required this.boxName,
    required this.openingBalanceBaseMinor,
    required this.entries,
    required this.totalInMinor,
    required this.totalOutMinor,
    required this.closingBalanceMinor,
  });
}

/// سطر في كشف المستودع — حركة مخزون بصنفها ومستندها وكميتها وقيمتها
/// المخزنتين وقت الترحيل، والقيمة التراكمية للمخزون بعدها.
class WarehouseStatementEntry {
  /// تاريخ الحركة = تاريخ مستندها (الفاتورة/الإذن/التحويل/الجرد/
  /// التجميع) — واليتيمة (بلا مستند) بتاريخ ولادتها.
  final String dateText;

  /// نوع المستند المرجِع: 'invoice' و'stock_receipt' و'stock_issue'
  /// و'stock_transfer' و'stock_count' و'assembly' — واليتيمة 'orphan'.
  final String docType;

  /// النوع الفرعي للفاتورات (بيع/شراء/مردوداهما).
  final String? docKind;

  final String? docNumber;

  /// الصنف بجسمه كما يعرضه المجال (الاسم (الكود)).
  final String itemLabel;

  /// الاتجاه من واقع سطر الحركة: إلى هذا المستودع داخل ومنه خارج.
  final bool isIn;

  /// الكمية بالأساسية — مقدار موجب والاتجاه في isIn.
  final int qtyBase;

  /// القيمة المخزنة وقت الترحيل بالأساسية — مقدار موجب كذلك.
  final int valueBaseMinor;

  /// القيمة الجارية لمخزون المستودع بعد الحركة (ثابت المطابقة
  /// D-067: رصيد 113 = قيمة المخزون).
  final int runningValueMinor;

  const WarehouseStatementEntry({
    required this.dateText,
    required this.docType,
    required this.docKind,
    required this.docNumber,
    required this.itemLabel,
    required this.isIn,
    required this.qtyBase,
    required this.valueBaseMinor,
    required this.runningValueMinor,
  });
}

/// كشف المستودع كاملاً — ضابطه: خاتمته قيمة مخزون المستودع من
/// stock_balances بعينها (لا حساباً موازياً) — ومعها أصنافه ذات
/// الرصيد لتكتمل صورة «رصيد المستودع».
class WarehouseStatementReport {
  final int warehouseId;
  final String warehouseName;
  final List<WarehouseStatementEntry> entries;
  final int totalInValueMinor;
  final int totalOutValueMinor;

  /// قيمة مخزون المستودع الختامية — من الأرصدة بعينها.
  final int closingValueMinor;

  /// عدد الأصناف ذات الرصيد في هذا المستودع.
  final int itemsWithStock;

  const WarehouseStatementReport({
    required this.warehouseId,
    required this.warehouseName,
    required this.entries,
    required this.totalInValueMinor,
    required this.totalOutValueMinor,
    required this.closingValueMinor,
    required this.itemsWithStock,
  });
}
