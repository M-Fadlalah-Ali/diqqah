/// صفوف قوائم المستندات (س449 — 8-ج/ج5 بأمر المالك ببدء 8-ج — آخر
/// الدفعات الخمس): صور عرض للتصفح لا للقرار — نقل حرفي من database.dart
/// (بنر دفعة 6-ج وتعليقاتها): تقديم الفاتورة والسند، حامل الباركود
/// المكرر، وصفة التجميع، قائمة التسوية البنكية، وعهدة المندوب
/// بمدخلاتها — والتسميات من دوال المجال الجاهزة حصراً (D-089).
library;

import 'package:diqqah_domain/diqqah_domain.dart';

// ═══ صفوف قوائم المستندات — دفعة (6-ج): صور عرض للتصفح لا للقرار،
// والتسميات من دوال المجال الجاهزة حصراً (لا صياغة مخزنة — D-089).

/// حقيقة تقديم فاتورة للاعتماد (س101) — أرقام وأسماء جاهزة للعرض لا
/// حسابات: من قدّم المسودة بأي دور ومتى، من حدث
/// «submitted_for_approval» الأخير.
class InvoiceSubmissionInfo {
  final int invoiceId;
  final int userId;
  final String userName;
  final String roleName;
  final int submittedAtMs;

  const InvoiceSubmissionInfo({
    required this.invoiceId,
    required this.userId,
    required this.userName,
    required this.roleName,
    required this.submittedAtMs,
  });
}

/// صف حامل رمز باركود مكرر (س-131، دفعة 10) — يحمل عرض الصنف الحامل
/// بصيغة «الاسم (الكود)» المعتمدة كما تحمله رسائل الأصناف.
class BarcodeHolderRow {
  final int barcodeId;
  final int itemId;
  final String sku;
  final String name;

  const BarcodeHolderRow({
    required this.barcodeId,
    required this.itemId,
    required this.sku,
    required this.name,
  });

  /// العرض المعتمد «الاسم (الكود)» — صياغة رسالة الرفض تري صاحبها.
  String get displayLabel => itemDisplayLabel(name, sku);
}

/// صف وصفة تجميعي للعرض — الدفعة 28 (F-034/F-212): المكوّن بمعرفه
/// ونوعه وكميته الوصفية وتكلفته الخدمية إن قُيمت.
class BundleRecipeRow {
  final int componentItemId;
  final int qtyBase;
  final int? costMinor;
  final String kind;
  final String sku;
  final String name;

  const BundleRecipeRow({
    required this.componentItemId,
    required this.qtyBase,
    required this.kind,
    required this.sku,
    required this.name,
    this.costMinor,
  });

  /// العرض المعتمد «الاسم (الكود)».
  String get displayLabel => itemDisplayLabel(name, sku);

  bool get isService => kind == 'service';
}

/// صف قائمة تسويات الصناديق للتصفح (س-17) — والسبب نصي إلزامي ظاهر.
/// س236 (د10): صف قائمة تسوية بنكية — لسان قائمة الصندوق البنكي —
/// وعدد بنوده المعلقة (ن-36 — ج: ما فسّره البنود لا يُقيد على 57).
class BankReconciliationListRow {
  final int id;
  final String number;
  final String dateText;
  final String boxName;
  final CashAdjustmentDirection direction;
  final int statementBalanceDocMinor;
  final int bookBalanceDocMinor;
  final int amountDocMinor;
  final int pendingItemsCount;
  final String reason;
  final String state;
  final String currencyCode;

  const BankReconciliationListRow({
    required this.id,
    required this.number,
    required this.dateText,
    required this.boxName,
    required this.direction,
    required this.statementBalanceDocMinor,
    required this.bookBalanceDocMinor,
    required this.amountDocMinor,
    this.pendingItemsCount = 0,
    required this.reason,
    required this.state,
    required this.currencyCode,
  });

  // س369: التسمية والحالة بلسانهما الثنائي عند الشل — doc_labels.dart.
}


/// ─── س104: صفوف القبض المعلق (دفتر الصفوف آخر الملف — درس س101) ───

/// معلومات تقديم سند معلق بهوية مقدمه — مرآة InvoiceSubmissionInfo
/// (س101) بكيان السند، من أحداث التقديم بالأحدث فوزاً.
class VoucherSubmissionInfo {
  final int voucherId;
  final int userId;
  final String userName;
  final String roleName;
  final int submittedAtMs;

  const VoucherSubmissionInfo({
    required this.voucherId,
    required this.userId,
    required this.userName,
    required this.roleName,
    required this.submittedAtMs,
  });
}

/// صف عهدة مندوب — تحصيلاته المعلقة (في الطريق) مجمعة بهوية مقدمها:
/// العدد والمجموع الأساسي، وطابعا أقدم تقديم وأحدثه (أعمار العهدة
/// س105)، ولسان العرض في بطاقة العهدة.
class HeldCollectionCustodyRow {
  /// معرف مقدم التحصيل — و-1 لمن لا حدث تقديم له (حالة فاسدة مستحيلة
  /// بالمسار المعتمد يجتمع أصحابها تحت «غير معروف» صادقاً لا صامتاً).
  final int userId;
  final String userName;
  final String roleName;
  final int count;
  final int totalBaseMinor;

  /// طابع أقدم تحصيلاته المعلقة (ميلي ثانية) — وnull لمن لا حدث
  /// تقديم له (مجموعة «غير معروف»)، فلغة الأعمار من التطبيق لا نصاً
  /// مخزناً (نمط القلب — عرف س104).
  final int? oldestSubmittedAtMs;

  /// طابع أحدث تحصيلاته المعلقة (ميلي ثانية) — مع الأقدم يرى المعتمد
  /// امتداد العهدة لا مجموعها وحده.
  final int? newestSubmittedAtMs;

  const HeldCollectionCustodyRow({
    required this.userId,
    required this.userName,
    required this.roleName,
    required this.count,
    required this.totalBaseMinor,
    this.oldestSubmittedAtMs,
    this.newestSubmittedAtMs,
  });
  // لسان العهدة يصوغه التطبيق بمهيّئه المعتمد (formatMinorAmount) —
  // التخزين يقرأ ولا يزخرف (نمط القلب).
}

/// مدخل عهدة واحد (س162 — بقية فكرة المندوب: شرائح الأعمار) — تحصيل
/// معلق واحد بهوية آخر مقدمه وطابعه، والتوزيع النقي بالتطبيق
/// (custodyAgeSliceDistribution بالمجال) فلا شرائح مخزنة ولا إعداد.
class HeldCustodyEntry {
  final int voucherId;
  final int amountBaseMinor;

  /// و-1 لمن لا حدث تقديم له (مجموعة «غير معروف» — نمط الصف المجمّع).
  final int userId;
  final String userName;

  /// وnull لمن لا حدث تقديم له فلا شريحة عمر له.
  final int? submittedAtMs;

  const HeldCustodyEntry({
    required this.voucherId,
    required this.amountBaseMinor,
    required this.userId,
    required this.userName,
    required this.submittedAtMs,
  });
}
