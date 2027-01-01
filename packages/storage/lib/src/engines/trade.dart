// مكتبة محرك التجارة — الوحدة الحقيقية الرابعة بدفعة ج4 من الطبقة ب
// (وثيقة 17 §2-2/§3-ب — تنفيذ 2026-12-08). كانت خلطة خاصة جزءاً من
// مكتبة database.dart منذ ب4، واليوم مكتبة حقيقية مستقلة تستورد
// المجال ودرِفت وdatabase.dart — استيراد دائري قانوني أثبتته
// التجربة الحدّية الرابعة (عرف ب3/ب4 — س285).
//
// القرار الهندسي الفرعي (عرف §6-4): 81 جسد العنقود صارت دوال علوية
// عامة بمعامل أول db من نوع DiqqahDatabase — يقدم بالوراثة جداول
// درِفت وبأعضاء الجسد عبر جسوره — بأسماء مميزة بسابقة t+كبير، وكل
// استدعاء داخلي بينها صار db.X — فالوصول للقاعدة بمعامل واحد حيث
// لسلوك يُنقل. متطلباتها الـ16 لم تُنقل: تشبعها أجساد/جسور j1/j3
// القائمة بجسد الصنف، والجسران الداخليان invoiceById/warehouseById
// صارا جسرين بجسد الصنف (لهما مستدعون حقيقيون بالتطبيق).
//
// العوائق البنيوية الموثقة بالتجارب (س285): الرابع (ج2) الخلطات
// لا تنتقل لمكتبة أخرى، والخامس (ج3) دوران تناسلي ممنوع، والسادس:
// الخصوصية بمستوى المكتبة — الخاصة عبر db محظورة فتستدعى دوال v_
// العامة مباشرة (لا v_ بأجساد هذه الخلطة أصلاً — جرد س287).
import 'dart:convert';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import 'vouchers.dart';
/// استعلام رأس العرض بأعمدة القائمة المشتركة (اسم الطرف وعد الأسطر).
const String _quotationHeadSelect =
    'SELECT q.*, p.name AS party_name, '
    '(SELECT COUNT(*) FROM quotation_lines ql WHERE ql.quotation_id = q.id '
    ' AND ql.is_deleted = 0) AS lines_count '
    'FROM quotations q '
    'LEFT JOIN parties p ON p.id = q.party_id ';

/// قيمة مخزون محاكاة داخل التخطيط — تُقرأ مرة وتتطور بكل سطر على حدة
/// فتطابق الكتابة المتسلسلة حرفاً (تكلفة الخروج بالترتيب — D-067).
class _StockSim {
/// قارئ رصيد الصنف — يمرر من محرك الفواتير (نسخ دالة عضو الفئة) كي
/// يبقى الصنف أعلى المستوى بلا اعتماد على مثال القاعدة.
final Future<(int, int)> Function(int itemId, int warehouseId) readBalance;
final int warehouseId;
final Map<int, (int, int)> _byItem = {};

_StockSim(this.readBalance, this.warehouseId);

Future<(int, int)> of(int itemId) async {
  final existing = _byItem[itemId];
  if (existing != null) return existing;
  final balance = await readBalance(itemId, warehouseId);
  _byItem[itemId] = balance;
  return balance;
}

void apply(int itemId, int qtyDelta, int valueDelta) {
  final current = _byItem[itemId] ?? (0, 0);
  _byItem[itemId] = (current.$1 + qtyDelta, current.$2 + valueDelta);
}
}

/// خطة سطر مخزني داخل فاتورة — قيمه محسوبة مقدماً فالكتابة تكرر
/// المحاكاة حرفاً ولا تعيد الحساب (لا فجوة بين الفحص والتنفيذ).
class _StockLinePlan {
final int lineIndex;
final int itemId;
final int qtyBase;

/// قيمة حركة المخزون ودلتا الرصيد القيمية: دخول الشراء صافي السطر،
/// خروج البيع تكلفته المحمولة، دخول مردود البيع لقطة الأصل (م-25)،
/// خروج مردود الشراء القيمة الدفترية الجارية (D-067).
final int stockValueMinor;

/// نظير سطر التكلفة 51: تكلفة البيع أو المتوسط الجاري للمردود —
/// والفرق بينه وبين [stockValueMinor] يجمع على 58 فروق التكلفة.
/// (الدفعة 28: سطر التجميعي خططه تُجمع في سطر 51 واحد بالمبلغ
/// المركب — F-034 — فالنظير صار لكل سطر فاتورة لا لكل خطة.)
final int counterpartMinor;

/// علم «جاهز/فُكِّك» (F-034/الدفعة 28): «ready» لخروج التجميعي
/// الجاهز و«broken» لحركات مكونات الفكك — وNULL لبقية الحركات.
final String? detail;

const _StockLinePlan({
  required this.lineIndex,
  required this.itemId,
  required this.qtyBase,
  required this.stockValueMinor,
  required this.counterpartMinor,
  this.detail,
});
}

Future<Map<String, Object?>?> t_itemByIdTx(DiqqahDatabase db, int id) async {
  final rows = await db.customSelect(
    // س-10 (الدفعة 30): unit_group_id مع القراءة — مدقق مستوى التعبئة
    // يفحص انتماء المستوى لمجموعة الصنف من هذه القراءة ذاتها.
    // ن-50 (س323): price_currency_id كذلك — تقييم الرصيد الصفري بعملة
    // سعر الصنف محوَّلاً بآخر سعر معروف.
    'SELECT id, sku, name, kind, base_unit_id, is_active, '
    'purchase_price_minor, price_currency_id, unit_group_id FROM items '
    'WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  return rows.isEmpty ? null : rows.first.data;
}

Future<WarehouseRow?> t_warehouseByIdTx(DiqqahDatabase db, int id) async {
  final rows = await db.customSelect(
    'SELECT id, name, is_active FROM warehouses '
    'WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  if (rows.isEmpty) return null;
  final d = rows.first.data;
  return WarehouseRow(
    id: d['id'] as int,
    name: d['name'] as String,
    isActive: (d['is_active'] as int) == 1,
  );
}

/// جلب معرفات حسابات عدة بجولة معلنة — نفس قراءات [_accountIdByCodeTx]
/// بالترتيب نفسه (نقل وتنظيم حصراً 2026-12-07: الاستعلامات ذاتها
/// بلا دمج، فسلوك الرفض بالكود الناقص وقع في موضعه ذاته) مجمّعة بخريطة
/// كود ← معرف — عقد المحركات التي تقيد على أرجل معلومة الكود.
Future<Map<String, int>> t_accountIdsByCodesTx(DiqqahDatabase db, List<String> codes) async {
  final out = <String, int>{};
  for (final code in codes) {
    out[code] = await v_accountIdByCodeTx(db, code);
  }
  return out;
}

/// رصيد صنف في مستودعه (كمية، قيمة) — مصدر الترصيد القيمة الإجمالية
/// (D-067) والغائب صفر.
Future<(int, int)> t_stockBalanceTx(DiqqahDatabase db, int itemId, int warehouseId) async {
  final rows = await db.customSelect(
    'SELECT qty_base, total_value_minor FROM stock_balances '
    'WHERE item_id = ? AND warehouse_id = ?',
    variables: [Variable.withInt(itemId), Variable.withInt(warehouseId)],
  ).get();
  if (rows.isEmpty) return (0, 0);
  final d = rows.first.data;
  return (d['qty_base'] as int, d['total_value_minor'] as int);
}

/// كمية الأصل لكل صنف (مجموع أسطره — التكرار مشروع فيتجمّع).
Future<Map<int, int>> t_origQtyByItemTx(DiqqahDatabase db, int originalInvoiceId) async {
  final rows = await db.customSelect(
    'SELECT item_id, SUM(qty_base) AS q FROM invoice_lines '
    'WHERE invoice_id = ? GROUP BY item_id',
    variables: [Variable.withInt(originalInvoiceId)],
  ).get();
  return {for (final r in rows) r.data['item_id'] as int: r.data['q'] as int};
}

/// كمية المردودات المرحّلة للأصل لكل صنف بنوعها (س-05/س-11: المتبقي
/// من الأصل مطروحاً منه مردوداته).
Future<Map<int, int>> t_returnedQtyByItemTx(DiqqahDatabase db, 
  int originalInvoiceId,
  String returnKindValue,
) async {
  final rows = await db.customSelect(
    'SELECT il.item_id AS item_id, SUM(il.qty_base) AS q '
    'FROM invoice_lines il JOIN invoices i ON i.id = il.invoice_id '
    "WHERE i.original_invoice_id = ?1 AND i.kind = ?2 AND i.state <> 'draft' "
    'GROUP BY il.item_id',
    variables: [
      Variable.withInt(originalInvoiceId),
      Variable.withString(returnKindValue),
    ],
  ).get();
  return {for (final r in rows) r.data['item_id'] as int: r.data['q'] as int};
}

/// حركات خروج الأصل لكل صنف (كمية، قيمة) — مصدر لقطة التكلفة لمردود
/// البيع (م-25: «لقطة تكلفة خروج الأصل المخزنة في حركة الخروج»).
Future<(Map<int, int>, Map<int, int>)> t_originalOutMovesByItemTx(DiqqahDatabase db, 
  int originalInvoiceId,
) async {
  final rows = await db.customSelect(
    "SELECT item_id, SUM(-qty_base) AS q, SUM(value_base_minor) AS v "
    "FROM stock_moves WHERE ref_doc_type = 'invoice' AND ref_doc_id = ?1 "
    'AND qty_base < 0 GROUP BY item_id',
    variables: [Variable.withInt(originalInvoiceId)],
  ).get();
  final qty = <int, int>{};
  final value = <int, int>{};
  for (final r in rows) {
    qty[r.data['item_id'] as int] = r.data['q'] as int;
    value[r.data['item_id'] as int] = r.data['v'] as int;
  }
  return (qty, value);
}

/// قيم الاستعادة الممنوحة سلفاً لمردودات أصل بيع (دخول المخزون) لكل
/// صنف — كي يمتص آخر مردود ما تبقى من قيمة الأصل بلا غبار (D-067).
Future<Map<int, int>> t_returnedRestoreByItemTx(DiqqahDatabase db, int originalInvoiceId) async {
  final rows = await db.customSelect(
    "SELECT sm.item_id AS item_id, SUM(sm.value_base_minor) AS v "
    "FROM stock_moves sm JOIN invoices i ON i.id = sm.ref_doc_id "
    "WHERE sm.ref_doc_type = 'invoice' AND i.original_invoice_id = ?1 "
    "AND i.kind = 'sale_return' AND sm.qty_base > 0 GROUP BY sm.item_id",
    variables: [Variable.withInt(originalInvoiceId)],
  ).get();
  return {for (final r in rows) r.data['item_id'] as int: r.data['v'] as int};
}

/// س111: كميات الدخول المرجعة بمردودات أصل بيع لكل صنف — موازين
/// الجاهز والفكك بالمرآة النسبية (كميات لا قيم).
Future<Map<int, int>> t_returnedInQtyByItemTx(DiqqahDatabase db, int originalInvoiceId) async {
  final rows = await db.customSelect(
    "SELECT sm.item_id AS item_id, SUM(sm.qty_base) AS q "
    "FROM stock_moves sm JOIN invoices i ON i.id = sm.ref_doc_id "
    "WHERE sm.ref_doc_type = 'invoice' AND i.original_invoice_id = ?1 "
    "AND i.kind = 'sale_return' AND sm.qty_base > 0 GROUP BY sm.item_id",
    variables: [Variable.withInt(originalInvoiceId)],
  ).get();
  return {for (final r in rows) r.data['item_id'] as int: r.data['q'] as int};
}

/// س111: رجل 211 الدائنة بقيد أصل البيع (D-190) — لقطة تكلفة
/// الخدمات المفككة التي عُدّلت على المورد الخارجي.
Future<int> t_originalServiceCreditTx(DiqqahDatabase db, int originalInvoiceId) async {
  final acc211 = await v_accountIdByCodeTx(db, '211');
  final row = await db.customSelect(
    'SELECT COALESCE(SUM(ml.credit_minor), 0) AS v '
    'FROM move_lines ml JOIN moves m ON m.id = ml.move_id '
    "WHERE m.ref_doc_type = 'invoice' AND m.ref_doc_id = ?1 "
    'AND ml.account_id = ?2',
    variables: [
      Variable.withInt(originalInvoiceId),
      Variable.withInt(acc211),
    ],
  ).getSingle();
  return row.data['v'] as int;
}

/// س111: ما عُكس سلفاً من رجل 211 بمردودات أصل بيع — كي لا يتجاوز
/// العكسُ الرجلَ الأصلية مهما تعددت المردودات.
Future<int> t_returnedServiceReversalTx(DiqqahDatabase db, int originalInvoiceId) async {
  final acc211 = await v_accountIdByCodeTx(db, '211');
  final row = await db.customSelect(
    'SELECT COALESCE(SUM(ml.debit_minor), 0) AS v '
    'FROM move_lines ml JOIN moves m ON m.id = ml.move_id '
    'JOIN invoices i ON i.id = m.ref_doc_id '
    "WHERE m.ref_doc_type = 'invoice' AND i.original_invoice_id = ?1 "
    "AND i.kind = 'sale_return' AND ml.account_id = ?2",
    variables: [
      Variable.withInt(originalInvoiceId),
      Variable.withInt(acc211),
    ],
  ).getSingle();
  return row.data['v'] as int;
}

Future<List<InvoiceLineDocument>> t_invoiceLinesTx(DiqqahDatabase db, int invoiceId) async {
  final rows = await db.customSelect(
    'SELECT id, invoice_id, item_id, unit_id, factor_at_entry, '
    'unit_level_id, qty, '
    'qty_base, unit_price_minor, discount_minor, tax_rate, '
    'line_total_doc_minor, line_total_base_minor, '
    'COALESCE(tax_doc_minor, 0) AS tax_doc_minor, '
    'COALESCE(tax_base_minor, 0) AS tax_base_minor, '
    'uuid, delivered, '
    'supplier_party_id, delivery_note, '
    'is_free, description, note '
    'FROM invoice_lines WHERE invoice_id = ? ORDER BY id',
    variables: [Variable.withInt(invoiceId)],
  ).get();
  return [
    for (final r in rows)
      InvoiceLineDocument(
        id: r.data['id'] as int,
        invoiceId: r.data['invoice_id'] as int,
        itemId: r.data['item_id'] as int,
        unitId: r.data['unit_id'] as int,
        factorAtEntry: r.data['factor_at_entry'] as int,
        // v21 (س-10): لقطة الوحدة مع السطر — null للأساسية.
        unitLevelId: r.data['unit_level_id'] as int?,
        qty: r.data['qty'] as int,
        qtyBase: r.data['qty_base'] as int,
        unitPriceMinor: r.data['unit_price_minor'] as int,
        discountMinor: r.data['discount_minor'] as int,
        taxRate: r.data['tax_rate'] as int,
        lineTotalDocMinor: r.data['line_total_doc_minor'] as int,
        lineTotalBaseMinor: r.data['line_total_base_minor'] as int,
        // الموجة 6 الدفعة 3/ب (D-307): مبلغا ضريبة السطر لقطةً.
        taxDocMinor: r.data['tax_doc_minor'] as int,
        taxBaseMinor: r.data['tax_base_minor'] as int,
        uuid: r.data['uuid'] as String,
        delivered: (r.data['delivered'] as int? ?? 0) == 1,
        supplierPartyId: r.data['supplier_party_id'] as int?,
        // س-153/D-151 (دفعة 15): خانة «ملاحظة التسليم» مع السطر.
        deliveryNote: r.data['delivery_note'] as String?,
        // س237 (المرحلة ج): الحرة الثلاثة مع السطر.
        isFree: (r.data['is_free'] as int? ?? 0) == 1,
        description: r.data['description'] as String?,
        note: r.data['note'] as String?,
      ),
  ];
}

/// لقطة الفاتورة الكاملة JSON للسجل (07 §2.3/D-067) — تُكتب لحظة الحدث.
Future<String> t_invoiceSnapshotTx(DiqqahDatabase db, int invoiceId) async {
  final inv = (await v_invoiceRowTx(db, invoiceId))!;
  final lines = await t_invoiceLinesTx(db, invoiceId);
  return jsonEncode(<String, Object?>{
    'id': inv.id,
    'kind': inv.kind,
    'number': inv.number,
    'party_id': inv.partyId,
    'cash_box_id': inv.cashBoxId,
    'warehouse_id': inv.warehouseId,
    'date': inv.invoiceDate,
    'due_date': inv.dueDate,
    'currency_id': inv.currencyId,
    'fx_rate': inv.fxRate,
    'discount_rate': inv.discountRate,
    'discount_fixed_doc_minor': inv.discountFixedDocMinor,
    'total_doc_minor': inv.totalDocMinor,
    'total_base_minor': inv.totalBaseMinor,
    'state': inv.state,
    'move_id': inv.moveId,
    'original_invoice_id': inv.originalInvoiceId,
    'lines': [
      for (final l in lines)
        <String, Object?>{
          'item_id': l.itemId,
          'unit_id': l.unitId,
          'factor_at_entry': l.factorAtEntry,
          'unit_level_id': l.unitLevelId,
          'qty': l.qty,
          'qty_base': l.qtyBase,
          'unit_price_minor': l.unitPriceMinor,
          'discount_minor': l.discountMinor,
          'line_total_doc_minor': l.lineTotalDocMinor,
          'line_total_base_minor': l.lineTotalBaseMinor,
          // س-153/D-151: الملاحظة بلقطة السطر الكاملة (07 §2.3).
          'delivery_note': l.deliveryNote,
          'uuid': l.uuid,
        }
    ],
  });
}

Future<void> t_recordInvoiceEventTx(DiqqahDatabase db, {
  required int invoiceId,
  required String action,
  String? payload,
}) async {
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: 'invoice',
      entityId: Value(invoiceId),
      action: action,
      payload: await db.sealLogText(payload ?? await t_invoiceSnapshotTx(db, invoiceId)),
      uuid: const Uuid().v4(),
    ),
  );
}

/// إعادة بناء مسودة الفاتورة من صفوفها — التحقق على ما خُزّن لا على ما
/// قيل (07 §1.1: لا ثقة بالمدخلات بعد كتابتها).
InvoiceDraft t_draftFromRows(DiqqahDatabase db, InvoiceDocument inv, List<InvoiceLineDocument> lines) {
  return InvoiceDraft(
    kind: InvoiceKind.fromStorage(inv.kind),
    dateText: inv.invoiceDate,
    dueDateText: inv.dueDate,
    partyId: inv.partyId,
    cashBoxId: inv.cashBoxId,
    warehouseId: inv.warehouseId,
    currencyId: inv.currencyId,
    fxRate: inv.fxRate,
    discountRate: inv.discountRate,
    // D-298 (س275): الترحيل يتحقق على ما خُزن — فالمبلغ الثابت يعود
    // للمسودة المعاد بناؤها كنسبته (لا ثقب يبتلعه بين الدفعتين).
    discountFixedDocMinor: inv.discountFixedDocMinor,
    originalInvoiceId: inv.originalInvoiceId,
    narration: inv.narration,
    lines: [
      for (final l in lines)
        InvoiceLineDraft(
          itemId: l.itemId,
          unitId: l.unitId,
          qtyBase: l.qtyBase,
          // v21 (س-10): اللقطة المخزنة تعود للمسودة كما خزنت — الكمية
          // بوحدة الاختيار ومستواها، والتحقق على ما خُزّن لا على ما قيل.
          qty: l.qty,
          unitLevelId: l.unitLevelId,
          unitPriceMinor: l.unitPriceMinor,
          discountMinor: l.discountMinor,
          taxRate: l.taxRate,
          // س237: الحرة الثلاثة تعود مع المسودة — فالترحيل يعيد
          // بناءها من الصفوف لا من الذاكرة.
          isFree: l.isFree,
          description: l.description,
          note: l.note,
        ),
    ],
  );
}

/// تخطيط الأسطر المخزنية لكل أنواع الفواتير — البضاعة والتجميعي حصراً
/// (الخدمة بلا مخزون ولا تكلفة — س-08): دخول الشراء صافي السطر (والتجميعي
/// يدخل الجاهز مباشرة بلا فكك — F-034)، وخروج البيع والمردود الشرائي
/// بالمتوسط الجاري المتسلسل (D-067)، ودخول مردود البيع بلقطة كلفة الأصل
/// ويمتص آخر مردود ما تبقى من قيمتها (م-25/D-067) — وبيع التجميعي
/// بالجاهز أولاً ثم الفكك بمكوناته (F-034/الدفعة 28). أخطاء الاكتفاء
/// تضاف إلى [errors] (منع السالب — F-042).
///
/// س102: بالإعداد المعتمد (heldInvoicesReserveQty) وفاتورة البيع حصراً
/// تُخصم حجوزات المعلّقات من رصيد الفحص فلا بيعٌ مباشر ولا مسودةٌ
/// معلّقة جديدة تبتلع حجزَ غيرها — و[excludeReservationOfInvoiceId]
/// يستثني الفاتورة قيد الترحيل حتى لا يحجزها القديم ضدّ اعتمادها
/// (اعتماد المعلّقة يحرر حجزها إلى الخصم الفعلي). وبالإعداد المطفأ
/// الفحص كما كان س101 حرفاً: مسودة لا مساس بالكمية.
Future<List<_StockLinePlan>> t_planStockLines(DiqqahDatabase db, 
  InvoiceDraft draft,
  List<InvoiceLineResult> results,
  List<InvoiceValidationError> errors, {
  int? excludeReservationOfInvoiceId,

  /// س110 (D-190): تكلفة الخدمات المفككة لسطر التجميعي — تجمعها الخريطة
  /// (lineIndex ← مجموع تكاليف الخدمات المفككة بالأساسية) لتُقيد
  /// 51 مديناً ضمن السطر المركب و211 دائناً بلا طرف في postInvoice
  /// حصراً — والفراغ (خدمة بلا خانة تكلفة) بند بيعي ضمن السعر فلا قيد.
  Map<int, int>? serviceCostsByLine,

  /// س111: عكس تكلفة الخدمات المفككة بمردود بيع التجميعي —
  /// (lineIndex ← الحصة المرجعة) تُقيد 211 مديناً و51 دائناً في
  /// postInvoice حصراً — من رجل الأصل 211 لا بإعادة حساب.
  Map<int, int>? serviceRestoreByLine,
}) async {
  final plans = <_StockLinePlan>[];
  if (draft.warehouseId == null) return plans;
  final sim = _StockSim((int itemId, int warehouseId) => t_stockBalanceTx(db, itemId, warehouseId), draft.warehouseId!);
  // س102: خريطة الحجز تُقرأ مرة واحدة هنا فيصدق الفحص المتسلسل كلّه
  // عليها — والمردود الشرائي (خروج مخزني برفقه البيع) يفحص الرصيد
  // الفعلي حصراً بلا حجز (حد الدفعة، موثق بالحدود الصادقة).
  final reserveOn = draft.kind == InvoiceKind.sale &&
      await db.heldInvoicesReserveQty();
  final reserved = reserveOn
      ? await db.heldSaleReservationsByItem(
          warehouseId: draft.warehouseId!,
          excludeInvoiceId: excludeReservationOfInvoiceId)
      : const <int, int>{};
  int reservedOf(int itemId) => reserveOn ? (reserved[itemId] ?? 0) : 0;
  final origMoveQty = <int, int>{};
  final origMoveVal = <int, int>{};
  final returnedQty = <int, int>{};
  // س111: موازين المرآة النسبية لمردود التجميعي.
  final restoredQty = <int, int>{};
  final origLineQty = <int, int>{};
  final restoredVal = <int, int>{};
  if (draft.kind.isReturn && draft.originalInvoiceId != null) {
    returnedQty.addAll(await t_returnedQtyByItemTx(db, 
        draft.originalInvoiceId!, draft.kind.storageValue));
    if (draft.kind == InvoiceKind.saleReturn) {
      final (qty, value) =
          await t_originalOutMovesByItemTx(db, draft.originalInvoiceId!);
      origMoveQty.addAll(qty);
      origMoveVal.addAll(value);
      restoredVal.addAll(await t_returnedRestoreByItemTx(db, draft.originalInvoiceId!));
      // س111: موازين المرآة النسبية — كميات الدخول المرجعة لكل صنف
      // (حركات المردودات السابقة) وكميات أسطر الأصل المبيعة.
      restoredQty.addAll(await t_returnedInQtyByItemTx(db, draft.originalInvoiceId!));
      origLineQty.addAll(await t_origQtyByItemTx(db, draft.originalInvoiceId!));
    }
  }
  for (var i = 0; i < draft.lines.length; i++) {
    final line = draft.lines[i];
    final item = await t_itemByIdTx(db, line.itemId);
    if (item == null) continue;
    final kind = item['kind'] as String;
    // الخدمة بلا مخزون ولا تكلفة — والبضاعة والتجميعي مخزونيان.
    if (kind == 'service') continue;
    final label =
        itemDisplayLabel(item['name'] as String, item['sku'] as String);

    // س111: مردود بيع التجميعي — المرآة النسبية فوق اللقطات القائمة
    // (م-25 لكل صنف بعينه): ما خرج جاهزاً يعود للتجميعي وما فُكك
    // يعود لمكوناته بأعرافها، وتكلفة الخدمات المفككة تُعكس من 211
    // (عكس D-190) — والقيم من لقطات حركات الأصل بالآلية القائمة.
    // س111: مردود بيع التجميعي — بمرجع أصل حصراً (D-253): المرآة
    // النسبية تحتاج لقطات الأصل، وبلا أصل يسقط إلى الفرع العام أدناه
    // فيدخل التجميعي الجاهز بذاته بالمتوسط الجاري (عرف D-256).
    if (draft.kind == InvoiceKind.saleReturn &&
        kind == 'bundle' &&
        draft.originalInvoiceId != null) {
      final originalId = draft.originalInvoiceId!;
      final soldQty = origLineQty[line.itemId] ?? 0;
      final readyExited = origMoveQty[line.itemId] ?? 0;
      final remainingReady = readyExited - (restoredQty[line.itemId] ?? 0);
      final brokenExited = soldQty - readyExited;
      // الحصة الجاهزة نسبةً لبنية خروج الأصل مقيدةً بالمتبقي الجاهز.
      var readyShare = soldQty <= 0
          ? 0
          : roundHalfAwayFromZeroRatio(line.qtyBase * readyExited, soldQty);
      if (readyShare > remainingReady) readyShare = remainingReady;
      if (readyShare < 0) readyShare = 0;
      var brokenShare = line.qtyBase - readyShare;
      // سعة الفكك المتبقية: أضيق مكوّن بضاعة بكمية وصفته — وحصة
      // الفكك لا تتجاوزها وإلا رُفض السطر بالمتبقي القابل للاستعادة.
      final recipe = await t_bundleRecipeTx(db, line.itemId);
      int? capacity;
      for (final r in recipe) {
        if ((r['kind'] as String) == 'service') continue;
        final per = r['qty_base'] as int;
        if (per <= 0) continue;
        final cid = r['component_item_id'] as int;
        final remainingC =
            (origMoveQty[cid] ?? 0) - (restoredQty[cid] ?? 0);
        final cap = remainingC > 0 ? remainingC ~/ per : 0;
        if (capacity == null || cap < capacity) capacity = cap;
      }
      final effective = remainingReady + (capacity ?? 0);
      if (line.qtyBase > effective) {
        errors.add(InvoiceReturnQtyExceedsRemaining(i, label, effective));
        continue;
      }
      if (brokenShare > (capacity ?? 0)) brokenShare = capacity ?? 0;
      // الجاهز: دخول بلقطة خروج الأصل (م-25) والنظير بالمتوسط الجاري
      // والفرق على 58 — بالصيغة العامة ذاتها بكمية الحصة الجاهزة.
      if (readyShare > 0) {
        final (qty, value) = await sim.of(line.itemId);
        final wac = wacExitValue(value, qty, readyShare);
        final vOrig = origMoveVal[line.itemId] ?? 0;
        final remainingValue = vOrig - (restoredVal[line.itemId] ?? 0);
        final restore = readyShare >= remainingReady
            ? remainingValue
            : (readyExited <= 0
                ? 0
                : roundHalfAwayFromZeroRatio(
                    vOrig * readyShare, readyExited));
        sim.apply(line.itemId, readyShare, restore);
        plans.add(_StockLinePlan(
          lineIndex: i,
          itemId: line.itemId,
          qtyBase: readyShare,
          stockValueMinor: restore,
          counterpartMinor: wac,
        ));
      }
      // مكونات الفكك: تعود بأعرافها بكمياتها الوصفية × حصة الفكك
      // وبلقطات خروجها ذاتها.
      if (brokenShare > 0) {
        for (final r in recipe) {
          if ((r['kind'] as String) == 'service') continue;
          final per = r['qty_base'] as int;
          if (per <= 0) continue;
          final cid = r['component_item_id'] as int;
          final qRestore = per * brokenShare;
          final (qty, value) = await sim.of(cid);
          final wac = wacExitValue(value, qty, qRestore);
          final qOrigC = origMoveQty[cid] ?? 0;
          final vOrigC = origMoveVal[cid] ?? 0;
          final remainingC = qOrigC - (restoredQty[cid] ?? 0);
          final remainingValueC = vOrigC - (restoredVal[cid] ?? 0);
          final restoreC = qRestore >= remainingC
              ? remainingValueC
              : (qOrigC <= 0
                  ? 0
                  : roundHalfAwayFromZeroRatio(vOrigC * qRestore, qOrigC));
          sim.apply(cid, qRestore, restoreC);
          plans.add(_StockLinePlan(
            lineIndex: i,
            itemId: cid,
            qtyBase: qRestore,
            stockValueMinor: restoreC,
            counterpartMinor: wac,
            detail: 'broken',
          ));
        }
        // عكس تكلفة الخدمات المفككة (عكس D-190): من رجل الأصل 211
        // دائناً حصراً لا بإعادة حساب — والحصة نسبةً لحصة الفكك
        // المرجعة، مقيدة بمتبقي الرجل عن مردودات الأصل كلها.
        final sOrig = await t_originalServiceCreditTx(db, originalId);
        if (sOrig > 0 && brokenExited > 0) {
          final reversed = await t_returnedServiceReversalTx(db, originalId);
          final remainingService = sOrig - reversed;
          if (remainingService > 0) {
            var rev = roundHalfAwayFromZeroRatio(
                sOrig * brokenShare, brokenExited);
            if (rev > remainingService) rev = remainingService;
            if (rev > 0) {
              serviceRestoreByLine?[i] =
                  (serviceRestoreByLine[i] ?? 0) + rev;
            }
          }
        }
      }
      continue;
    }

    if (draft.kind == InvoiceKind.purchase) {
      // الدخول بقيمة السطر الصافية (بعد خصمه — «لا يمس كلفة المخزون»
      // معناه الخصم يخفض الكلفة لا يفصل حساباً — 05 §4.1) — والتجميعي
      // يدخل الجاهز مباشرة بلا فكك (الوصفة لا تفعل شيئاً في الشراء
      // الجاهز — F-034).
      plans.add(_StockLinePlan(
        lineIndex: i,
        itemId: line.itemId,
        qtyBase: line.qtyBase,
        stockValueMinor: results[i].baseMinor,
        counterpartMinor: results[i].baseMinor,
      ));
      continue;
    }

    // بيع التجميعي — الجاهز أولاً ثم الفكك (F-034/الدفعة 28 حرفاً)،
    // وس102: الحجز على كمية سطر الأب فيخصم من الجاهز المعروض للغير
    // (وإن فاض المطلوب على الجاهز بعد الخصم فالفكك بعرفه القائم).
    if (draft.kind == InvoiceKind.sale && kind == 'bundle') {
      final (bundleQty, bundleValue) = await sim.of(line.itemId);
      if (line.qtyBase <= bundleQty - reservedOf(line.itemId)) {
        // الجاهز يكفي — لا فكك ولا مساس بالوصفة والمكونات، وخروج
        // بالمتوسط الحاكم (F-047/D-067) بعلم «جاهز».
        final exit = wacExitValue(bundleValue, bundleQty, line.qtyBase);
        sim.apply(line.itemId, -line.qtyBase, -exit);
        plans.add(_StockLinePlan(
          lineIndex: i,
          itemId: line.itemId,
          qtyBase: line.qtyBase,
          stockValueMinor: exit,
          counterpartMinor: exit,
          detail: 'ready',
        ));
        continue;
      }
      // النقص يفكك — الوصفة إلزاماً وسلامة مكوناتها شرطاً (س-09/F-034).
      final recipe = await t_bundleRecipeTx(db, line.itemId);
      if (recipe.isEmpty) {
        errors.add(InvoiceBundleRecipeRequired(i, label));
        continue;
      }
      final inputs = <BundleComponentStockInput>[];
      final componentLabels = <int, String>{};
      var recipeInvalid = false;
      for (final r in recipe) {
        final compId = r['component_item_id'] as int;
        final compKind = r['kind'] as String;
        final compLabel = itemDisplayLabel(
            r['name'] as String, r['sku'] as String);
        componentLabels[compId] = compLabel;
        if ((r['is_active'] as int) == 0) {
          errors.add(InvoiceBundleInvalid(
              i, label, 'المكوّن «$compLabel» معطل'));
          recipeInvalid = true;
          continue;
        }
        if (compKind == 'bundle') {
          errors.add(InvoiceBundleInvalid(i, label,
              'المكوّن «$compLabel» تجميعي — لا تداخل وصفة (بضاعة أو خدمة حصراً)'));
          recipeInvalid = true;
          continue;
        }
        final isService = compKind == 'service';
        final (sq, sv) = isService ? (0, 0) : await sim.of(compId);
        inputs.add(BundleComponentStockInput(
          itemId: compId,
          isService: isService,
          qtyPerBundle: r['qty_base'] as int,
          serviceCostMinor: r['cost_minor'] as int?,
          stockQty: sq,
          stockValue: sv,
        ));
      }
      if (recipeInvalid) continue;

      final outcome = planBundleSaleBreakdown(
        saleQtyBase: line.qtyBase,
        bundleReadyQty: bundleQty,
        bundleReadyValue: bundleValue,
        components: inputs,
      );
      var blocked = false;
      for (final e in outcome.errors) {
        switch (e) {
          case BundleSaleRecipeRequired():
            errors.add(InvoiceBundleRecipeRequired(i, label));
            blocked = true;
          case BundleSaleComponentInsufficient(
              :final componentItemId,
              :final neededQty,
              :final availableQty
            ):
            errors.add(InvoiceBundleComponentInsufficient(
              i,
              componentLabels[componentItemId] ??
                  'معرف $componentItemId',
              neededQty,
              availableQty,
            ));
            blocked = true;
        }
      }
      if (blocked) continue;

      final bp = outcome.plan;
      // الجاهز أولاً — خروج التجميعي بعلمه (F-034: علم «جاهز»).
      if (bp.readyQty > 0) {
        sim.apply(line.itemId, -bp.readyQty, -bp.readyValueMinor);
        plans.add(_StockLinePlan(
          lineIndex: i,
          itemId: line.itemId,
          qtyBase: bp.readyQty,
          stockValueMinor: bp.readyValueMinor,
          counterpartMinor: bp.readyValueMinor,
          detail: 'ready',
        ));
      }
      // النقص يفكك — مكونات البضاعة بحركاتها بعلم «فُكِّك»، والخدمة
      // بلا حركة ولا خطة (بلا مساس قيمةً ولا كميةً — F-212) — وتكلفتها
      // × المفكك تُجمع لخريطة D-190 (س110) فتقيد 51/211 بلا طرف عند
      // الترحيل حصراً، والفراغ بند بيعي ضمن السعر فلا قيد له.
      for (final c in bp.components) {
        if (c.isService) {
          if (c.valueMinor > 0) {
            serviceCostsByLine?[i] =
                (serviceCostsByLine[i] ?? 0) + c.valueMinor;
          }
          continue;
        }
        if (c.qtyOut == 0) continue;
        sim.apply(c.itemId, -c.qtyOut, -c.valueMinor);
        plans.add(_StockLinePlan(
          lineIndex: i,
          itemId: c.itemId,
          qtyBase: c.qtyOut,
          stockValueMinor: c.valueMinor,
          counterpartMinor: c.valueMinor,
          detail: 'broken',
        ));
      }
      continue;
    }

    if (draft.kind == InvoiceKind.sale ||
        draft.kind == InvoiceKind.purchaseReturn) {
      // الخروج بالقيمة الدفترية الجارية — متسلسل بالترتيب (D-067)،
      // وس102: بالبيع حصراً يُخصم حجز المعلّقات فيقول الخطأ صادقاً
      // بالمتاح بعد الحجز لا بالرصيد الخام (F-042 بلسان الواقع).
      final (qty, value) = await sim.of(line.itemId);
      final reservedOut = reservedOf(line.itemId);
      // سادساً (س325): قرار كفاية المخزون النقي — س165 (المتاح المعلن
      // لا يكون سالباً) وF-042 (الفحص بالمتاح بعد الحجز) عقد واحد
      // بالقشرة كان محسوباً هنا بيدٍ.
      final sufficiency = decideStockSufficiency(
        requestedQty: line.qtyBase,
        availableQty:
            declaredAvailableQty(onHandQty: qty, reservedQty: reservedOut),
      );
      if (!sufficiency.sufficient) {
        errors.add(
            InvoiceStockInsufficient(i, label, sufficiency.availableQty));
        continue;
      }
      final exit = wacExitValue(value, qty, line.qtyBase);
      sim.apply(line.itemId, -line.qtyBase, -exit);
      plans.add(_StockLinePlan(
        lineIndex: i,
        itemId: line.itemId,
        qtyBase: line.qtyBase,
        stockValueMinor: exit,
        counterpartMinor:
            draft.kind == InvoiceKind.sale ? exit : results[i].baseMinor,
      ));
      continue;
    }
    // مردود البيع: دخول بلقطة كلفة الأصل (م-25) والنظير بالمتوسط الجاري
    // والفرق على 58 — وعلى مخزون فارغ النظير صفر فالفرق كله على 58 (س-56)
    // — وD-256 (س244): بلا أصل يدخل المخزون بالمتوسط المرجح الجاري
    // حرفاً (لا لقطة أصل فلا فرق 58 على مستوى السطر — وكل فرق قيمة عن
    // الطرف يقيمه القيد المركب بالفرق المجمع على 58).
    final (qty, value) = await sim.of(line.itemId);
    final wac = wacExitValue(value, qty, line.qtyBase);
    final qOrig = origMoveQty[line.itemId] ?? 0;
    final vOrig = origMoveVal[line.itemId] ?? 0;
    final returned = returnedQty[line.itemId] ?? 0;
    final remaining = qOrig - returned;
    final remainingValue = vOrig - (restoredVal[line.itemId] ?? 0);
    // D-256 (س244): بلا أصل يدخل بالمتوسط المرجح الجاري — المتوسط
    // بوحدته مضروباً بالكمية بلا سقف الاستنزاف (سقف wacExitValue لخروج
    // لا لدخول): فالاستعادة الكاملة للكمية الزائدة عن المتاح تدخل
    // بمتوسط الوحدة ذاته لا بقيمة المخزون كلها.
    final noOriginAverage = qty > 0
        ? roundHalfAwayFromZeroRatio(value * line.qtyBase, qty)
        : 0;
    final restore = draft.originalInvoiceId == null
        ? noOriginAverage
        : (line.qtyBase >= remaining
            ? remainingValue
            : (qOrig <= 0
                ? 0
                : roundHalfAwayFromZeroRatio(vOrig * line.qtyBase, qOrig)));
    sim.apply(line.itemId, line.qtyBase, restore);
    plans.add(_StockLinePlan(
      lineIndex: i,
      itemId: line.itemId,
      qtyBase: line.qtyBase,
      stockValueMinor: restore,
      counterpartMinor: wac,
    ));
  }
  return plans;
}

/// قراءة وصفة تجميعي بمكوناتها من القاعدة — انعكاس مستخدم بالمخطط
/// (نمط القراءات الداخلية للمحرك): نوع كل مكوّن وتفعيله واسمه وكمية
/// الوصفة وتكلفة الخدمة (F-212).
Future<List<Map<String, Object?>>> t_bundleRecipeTx(DiqqahDatabase db, int bundleItemId) async {
  final rows = await db.customSelect(
    'SELECT bc.component_item_id, bc.qty_base, bc.cost_minor, '
    'i.kind, i.name, i.sku, i.is_active '
    'FROM bundle_components bc '
    'JOIN items i ON i.id = bc.component_item_id '
    'WHERE bc.bundle_item_id = ?1 AND bc.is_deleted = 0 '
    'ORDER BY bc.id',
    variables: [Variable.withInt(bundleItemId)],
  ).get();
  return [for (final r in rows) r.data];
}

/// جمع أخطاء الفاتورة بمعطيات القاعدة — التسلسل التدريجي المعتمد:
/// البنية ثم الزمن (عند الترحيل) ثم الأسطر (الوجود والتفعيل والوحدة
/// والنوع) ثم المستودع ثم جهة الدفع ثم الأصل والمتبقي للمردود ثم
/// الاكتفاء (المخزون والصندوق). «رسالة واحدة أول خطأ» عرضاً (نمط س-36)
/// والقائمة كاملة للفحص.
Future<List<InvoiceValidationError>> t_collectInvoiceErrors(DiqqahDatabase db, 
  InvoiceDraft draft, {
  required bool forPosting,

  /// س102: فاتورة قيد الترحيل تُستثنى من حجزها القديم (الاعتماد يحرر
  /// حجز المعلّقة إلى الخصم الفعلي) — وnull عند الإنشاء فلا ذات بعد.
  int? excludeReservationOfInvoiceId,
}) async {
  final errors = validateInvoiceDraftStructure(draft);
  if (errors.isNotEmpty) return errors;

  // س-أ1 (س323 — قرار المالك بفتح الفوترة لكل عملات الجدول): فحص
  // الوجود بجدول العملات شأن المحرك حصراً — البنية لا تعرف الجدول،
  // والغائب عنه يُرفض برسالة صريحة لا بكسر قيد غامض عند الكتابة.
  {
    final currencyRow = await db.customSelect(
      'SELECT id FROM currencies WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(draft.currencyId)],
    ).get();
    if (currencyRow.isEmpty) {
      errors.add(InvoiceCurrencyInvalid(draft.currencyId));
      return errors;
    }
  }

  if (forPosting) {
    final period = findPeriodForDate(await db.ledgerPeriods(), draft.dateText);
    if (period == null) {
      errors.add(InvoiceNoPeriod(draft.dateText));
    } else if (!period.isOpen) {
      errors.add(InvoiceClosedPeriod(draft.dateText));
    }
  }

  final itemByLine = <Map<String, Object?>?>[];
  var hasStock = false;
  for (final line in draft.lines) {
    final item = await t_itemByIdTx(db, line.itemId);
    itemByLine.add(item);
    // البضاعة والتجميعي مخزونيان — والتجميعي رصيده الجاهز (F-034).
    if (item != null &&
        ((item['kind'] as String) == 'good' ||
            (item['kind'] as String) == 'bundle')) {
      hasStock = true;
    }
  }
  for (var i = 0; i < draft.lines.length; i++) {
    final item = itemByLine[i];
    final line = draft.lines[i];
    // س237 (المرحلة ج): السطر الحر بلا صنف أصلاً — فحص الصنف
    // يخطاه وعقده البنيوية فُحصت بالمدقق (وصف وسعر يدوي موجب)،
    // والخطة والمجاميع تجريانه بلا مخزون.
    if (item == null) {
      if (!line.isFree) {
        errors.add(InvoiceItemNotFound(i, line.itemId));
      }
      continue;
    }
    final label =
        itemDisplayLabel(item['name'] as String, item['sku'] as String);
    if ((item['is_active'] as int) == 0) {
      errors.add(InvoiceItemInactive(i, label));
    }
    if (line.unitId != (item['base_unit_id'] as int)) {
      errors.add(InvoiceUnitMismatch(i, label));
    }
    // س-10 (الدفعة 30): مسار مستوى التعبئة — المستوى من مجموعة الصنف
    // حصراً والتحويل بعامله الحالي، والكمية بالأساسية محسوبة به فلا
    // يمر سطرٌ لا يلتقي حواملُه. والتحقق على ما خُزّن لا على ما قيل:
    // فاتورة تُرحّل بعد تغيّر العامل تُرفض فتعاد مسودتها (المسودة
    // حرة الحذف والفاصل موثق برسالته).
    if (line.unitLevelId != null) {
      final groupId = item['unit_group_id'] as int?;
      var levelValid = false;
      int levelFactor = 0;
      if (groupId != null) {
        final levelRows = await db.customSelect(
          'SELECT group_id, factor FROM unit_group_levels '
          'WHERE id = ? AND is_deleted = 0',
          variables: [Variable.withInt(line.unitLevelId!)],
        ).get();
        if (levelRows.isNotEmpty) {
          final level = levelRows.first.data;
          if (level['group_id'] as int == groupId) {
            levelFactor = level['factor'] as int;
            levelValid = levelFactor >= 2;
          }
        }
      }
      if (!levelValid) {
        errors.add(InvoiceUnitLevelInvalid(i, label));
      } else {
        final chosenQty = line.qty ?? line.qtyBase;
        if (chosenQty * levelFactor != line.qtyBase) {
          errors.add(InvoiceUnitFactorMismatch(
              i, label, chosenQty, levelFactor, line.qtyBase));
        }
      }
    } else if ((line.qty ?? line.qtyBase) != line.qtyBase) {
      // سطر بلا مستوى فكميته بالأساسية ذاتها — اختلافهما بيانات لا
      // تلتقي (حرس بيانات لا يلمسه المسار الطبيعي).
      errors.add(InvoiceUnitFactorMismatch(
          i, label, line.qty ?? line.qtyBase, 1, line.qtyBase));
    }
    final kind = item['kind'] as String;
    // التجميعي يُشترى جاهزاً ويُبَع بالجاهز أولاً ثم الفكك (F-034) —
    // ومردود بيعه قاعدةُ المرآة النسبية (س111) فخطته أسفله تحكم.
    if (draft.kind == InvoiceKind.purchase && kind == 'service') {
      errors.add(InvoiceServiceInPurchase(i, label));
    }
  }

  if (hasStock) {
    final warehouse = draft.warehouseId == null
        ? null
        : await t_warehouseByIdTx(db, draft.warehouseId!);
    if (warehouse == null || !warehouse.isActive) {
      errors.add(InvoiceWarehouseMissing(draft.warehouseId));
    }
  }

  if (draft.isCash) {
    final box = await v_cashBoxByIdTx(db, draft.cashBoxId!);
    if (box == null) {
      errors.add(InvoiceBoxMissing(draft.cashBoxId!));
    } else if (box.currencyId != draft.currencyId) {
      errors.add(InvoiceBoxCurrencyMismatch(
          box.name, box.currencyId, draft.currencyId));
    }
  } else if (draft.partyId != null) {
    final party = await (db.select(db.parties)
          ..where((t) => t.id.equals(draft.partyId!)))
        .getSingleOrNull();
    if (party == null) {
      errors.add(InvoicePartyMissing(draft.partyId!));
    }
  }

  // س121 — حرس مرجع الأمر (07 §3.2/D-026): الفاتورة المرجعة لأمر
  // تتطلب الأمر مؤكداً (DQ-0707 عرفاً) وأسطرها لا تتجاوز متبقي كل
  // صنف (الوفاء لا يتجاوز الالتزام) — بنمط فحص المردود عن الأصل
  // حرفاً، والمتبقي محسوبٌ من بقية فواتير الأمر فلا تحسب فاتورةٌ
  // نفسها مرتين (إنشاءً أو ترحيلاً بالاستثناء الممرر).
  if (draft.orderId != null) {
    final orderRow = await db.customSelect(
      'SELECT id, state, direction FROM orders WHERE id = ? '
      'AND is_deleted = 0',
      variables: [Variable.withInt(draft.orderId!)],
    ).getSingleOrNull();
    if (orderRow == null) {
      errors.add(InvoiceOrderNotFound(draft.orderId!));
    } else if ((orderRow.data['state'] as String) !=
        OrderState.confirmed.storageValue) {
      errors.add(InvoiceOrderNotConfirmed(
          draft.orderId!,
          OrderState.fromStorage(orderRow.data['state'] as String).label));
    } else {
      final fulfilled = await db.orderFulfilledQtyByItem(draft.orderId!,
          excludeInvoiceId: excludeReservationOfInvoiceId);
      final orderedRows = await db.customSelect(
        'SELECT item_id, SUM(qty_base) AS ordered FROM order_lines '
        'WHERE order_id = ? AND is_deleted = 0 GROUP BY item_id',
        variables: [Variable.withInt(draft.orderId!)],
      ).get();
      final orderedByItem = <int, int>{
        for (final r in orderedRows)
          r.data['item_id'] as int: (r.data['ordered'] as num).toInt(),
      };
      for (var i = 0; i < draft.lines.length; i++) {
        final line = draft.lines[i];
        final item = itemByLine[i];
        final label = item == null
            ? 'معرف ${line.itemId}'
            : itemDisplayLabel(item['name'] as String, item['sku'] as String);
        final remaining = (orderedByItem[line.itemId] ?? 0) -
            (fulfilled[line.itemId] ?? 0);
        if (line.qtyBase > remaining) {
          errors.add(InvoiceOrderQtyExceedsRemaining(i, label, remaining));
        }
      }
    }
  }

  if (draft.kind.isReturn && draft.originalInvoiceId != null) {
    final original = await v_invoiceRowTx(db, draft.originalInvoiceId!);
    if (original == null) {
      errors.add(InvoiceOriginalNotFound(draft.originalInvoiceId!));
    } else {
      if (!original.isCommitted) {
        errors.add(InvoiceOriginalNotPosted(original.id, original.state));
      }
      final expected = draft.kind == InvoiceKind.saleReturn
          ? InvoiceKind.sale
          : InvoiceKind.purchase;
      if (InvoiceKind.fromStorage(original.kind) != expected) {
        errors.add(InvoiceOriginalKindMismatch(original.id, expected.label));
      }
      final origQty = await t_origQtyByItemTx(db, original.id);
      final returnedQty = await t_returnedQtyByItemTx(db, 
          original.id, draft.kind.storageValue);
      for (var i = 0; i < draft.lines.length; i++) {
        final line = draft.lines[i];
        final item = itemByLine[i];
        final label = item == null
            ? 'معرف ${line.itemId}'
            : itemDisplayLabel(item['name'] as String, item['sku'] as String);
        final remaining =
            (origQty[line.itemId] ?? 0) - (returnedQty[line.itemId] ?? 0);
        if (line.qtyBase > remaining) {
          errors.add(
              InvoiceReturnQtyExceedsRemaining(i, label, remaining));
        }
      }
    }
  }

  if (errors.isNotEmpty) return errors;

  // الاكتفاء: خروج المخزون (بيع/مردود شراء) يفحص بالتخطيط نفسه —
  // وس164 بالإنشاء حصراً: خيار «مسودة أكبر من المتاح» المعتمد
  // يُسقط فحص التخطيط عن الحفظ فتُحفظ المسودة التزاماً غير معلن
  // (عرف الأوامر) ويفحصها الترحيل كاملة فالحاكم لحظة الترحيل.
  // وبقية فحوص الإنشاء (البنية والمراجع والأصل والأمر والصندوق)
  // باقية حرفاً فلا مسودة فاسدة البنية مهما فُعل.
  final totals = computeInvoiceTotals(draft);
  final skipStockPlan = !forPosting && await db.invoiceDraftOverStock();
  if (!skipStockPlan) {
    await t_planStockLines(db, draft, totals.lines, errors,
        excludeReservationOfInvoiceId: excludeReservationOfInvoiceId);
    if (errors.isNotEmpty) return errors;
  }

  // منع سالب الصندوق للأرجل الخارجة (شراء نقدي ورد مردود بيع — 05 §7-2)
  if (draft.isCash &&
      (draft.kind == InvoiceKind.purchase ||
          draft.kind == InvoiceKind.saleReturn)) {
    final box = await v_cashBoxByIdTx(db, draft.cashBoxId!);
    if (box != null) {
      final balance = await v_cashBoxBalanceTx(db, box.id);
      if (balance < totals.totalBaseMinor) {
        errors.add(InvoiceBoxInsufficient(box.name, balance));
      }
    }
  }
  return errors;
}

/// س121 — سطر الأحداث المصرية (07 §2.3): لقطة الأمر الكاملة بمعاملة
/// العملية ذاتها فلا حدث بلا عملية ولا عملية بلا حدث.
Future<void> t_recordOrderEvent(DiqqahDatabase db, {
  required int orderId,
  required String action,
}) async {
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: 'order',
      entityId: Value(orderId),
      action: action,
      payload: await db.sealLogText(await t_orderSnapshot(db, orderId)),
      uuid: const Uuid().v4(),
    ),
  );
}

/// لقطة الأمر الكاملة للحدث (الرأس وأسطره) — JSON حرفاً.
Future<String> t_orderSnapshot(DiqqahDatabase db, int orderId) async {
  final orderRow = await db.customSelect(
    'SELECT * FROM orders WHERE id = ?',
    variables: [Variable.withInt(orderId)],
  ).getSingleOrNull();
  if (orderRow == null) return '{}';
  final lines = await db.customSelect(
    'SELECT * FROM order_lines WHERE order_id = ? ORDER BY id',
    variables: [Variable.withInt(orderId)],
  ).get();
  return jsonEncode({
    ...orderRow.data,
    'lines': lines.map((l) => l.data).toList(),
  });
}

/// حصة الوفاء بالمكافئ الأساسي لكل صنف من فواتير الأمر الحية —
/// محسوبة لا مخزنة (عرف س102/س104). فواتير الأمر بنوعَي البيع
/// والشراء حصراً (المردودات لا تأخذ مرجع الأمر أبداً)، وكل الحيّة
/// تحسباً (مسودة أو معلقة أو مرحّلة — كلها التزام قائم حتى تحذف)،
/// و[excludeInvoiceId] يستثني الفاتورة ذاتها عند الترحيل فلا تحسب
/// ضد نفسها.
Future<Map<int, int>> tOrderFulfilledQtyByItem(DiqqahDatabase db, int orderId,
    {int? excludeInvoiceId}) async {
  final rows = await db.customSelect(
    'SELECT il.item_id AS item_id, SUM(il.qty_base) AS fulfilled '
    'FROM invoice_lines il '
    'JOIN invoices inv ON inv.id = il.invoice_id '
    'WHERE inv.order_id = ? AND inv.is_deleted = 0 '
    "AND inv.kind IN ('sale', 'purchase') "
    "${excludeInvoiceId == null ? '' : 'AND inv.id <> ? '}"
    'GROUP BY il.item_id',
    variables: [
      Variable.withInt(orderId),
      if (excludeInvoiceId != null) Variable.withInt(excludeInvoiceId),
    ],
  ).get();
  return {
    for (final r in rows)
      r.data['item_id'] as int: (r.data['fulfilled'] as num).toInt(),
  };
}

/// س121: إنشاء أمر مسودة — المدقق حرس التخزين الثاني بعد مدقق
/// الواجهة: لا مسار يكتب أمراً غير مدقق. الأمر وأسطره وحدثه
/// («created» بلقطته) معاملة واحدة (07 §2.4). المسودة بلا رقم:
/// الترقيم لحظة التأكيد حصراً (لحظة الالتزام — 07 §1.9).
Future<int> tCreateOrderDraft(DiqqahDatabase db, OrderDraft draft) async {
  final errors = validateOrderSpec(OrderSpec(
    direction: draft.direction,
    orderDate: draft.orderDate,
    partyId: draft.partyId,
    warehouseId: draft.warehouseId,
    expectedDate: draft.expectedDate,
    // ن-74 (م9): العملة الخيار الصريح — يفحصها المدقق موجبةً
    // والمحرك معروفةً بالجدول شأن الفواتير (س-أ1) حرفاً.
    currencyId: draft.currencyId,
    // س421 (ب — v56): لقطة الصرف عين الفاتورة — المدقق حرس التخزين
    // الثاني بعد مدقق الواجهة فلا يُكتب أمر بلقطة صفر أو أساسية كاذبة.
    fxRate: draft.fxRate,
    lines: draft.lines
        .map((l) => OrderLineSpec(
              itemId: l.itemId,
              unitId: l.unitId,
              unitLevelId: l.unitLevelId,
              factorAtEntry: l.factorAtEntry,
              qty: l.qty,
              qtyBase: l.qtyBase,
              unitPriceMinor: l.unitPriceMinor,
            ))
        .toList(),
  ));
  // ن-74 (م9): فحص وجود العملة بجدول العملات شأن الفواتير — الغائب
  // عنه يُرفض برسالة صريحة لا بكسر قيد غامض عند التحويل لفاتورة.
  if (errors.isEmpty) {
    final curRow = await db.customSelect(
      'SELECT id FROM currencies WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(draft.currencyId)],
    ).get();
    if (curRow.isEmpty) {
      throw const OrderValidationException([OrderCurrencyInvalid()]);
    }
  }
  if (errors.isNotEmpty) {
    throw OrderValidationException(errors);
  }
  final orderId = await db.transaction(() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      "INSERT INTO orders (direction, number, party_id, warehouse_id, "
      "order_date, expected_date, currency_id, fx_rate, state, narration, "
      "quotation_id, uuid, created_at, updated_at, is_deleted) "
      "VALUES (?, '', ?, ?, ?, ?, ?, ?, 'draft', ?, ?, ?, ?, ?, 0)",
      [
        draft.direction.storageValue,
        draft.partyId,
        draft.warehouseId,
        draft.orderDate,
        draft.expectedDate,
        draft.currencyId,
        // س421 (ب — v56): لقطة الصرف تكتب دائماً (الأساسية 1,000,000
        // والأجنبية لقطة المدقق) — القديم المفترض وحده NULL.
        draft.fxRate,
        draft.narration,
        // س246: مرجع عرض الأصل عند التحويل — المرجع المزدوج.
        draft.quotationId,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final orderId = (await db.customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).data['id'] as int;
    for (final l in draft.lines) {
      await db.customStatement(
        'INSERT INTO order_lines (order_id, item_id, unit_id, '
        'unit_level_id, factor_at_entry, qty, qty_base, '
        'unit_price_minor, uuid, created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          orderId,
          l.itemId,
          l.unitId,
          l.unitLevelId,
          l.factorAtEntry,
          l.qty,
          l.qtyBase,
          l.unitPriceMinor,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
    await t_recordOrderEvent(db, orderId: orderId, action: 'created');
    return orderId;
  });
  // س246: ولادة ابن من عرض مقبول تحدّث حالته — فإذا حُوّل آخر بنده
  // صار «محوّلاً» نهائياً (docs/21 §3/1).
  final qid = draft.quotationId;
  if (qid != null) {
    await db.syncQuotationConvertedState(qid);
  }
  return orderId;
}

/// س121: تعديل أمر مسودة — المسودة حرة التحرير والمؤكد مجمّد (حاجز
/// SQL trg_orders_frozen الظهير الدائم، والفحص الصريح هنا يرفض
/// بأصحّ لسان). الحدث «updated» بلقطته داخل المعاملة ذاتها.
Future<void> tUpdateOrderDraft(DiqqahDatabase db, int orderId, OrderDraft draft) async {
  final errors = validateOrderSpec(OrderSpec(
    direction: draft.direction,
    orderDate: draft.orderDate,
    partyId: draft.partyId,
    warehouseId: draft.warehouseId,
    expectedDate: draft.expectedDate,
    // ن-74 (م9): عين فحص الإنشاء — العملة الصريحة بحرسيها.
    currencyId: draft.currencyId,
    // س421 (ب — v56): عين فحص الإنشاء — اللقطة الصريحة بحارسها
    // (فالتعديل يحدّث اللقطة كما يحدّث العملة).
    fxRate: draft.fxRate,
    lines: draft.lines
        .map((l) => OrderLineSpec(
              itemId: l.itemId,
              unitId: l.unitId,
              unitLevelId: l.unitLevelId,
              factorAtEntry: l.factorAtEntry,
              qty: l.qty,
              qtyBase: l.qtyBase,
              unitPriceMinor: l.unitPriceMinor,
            ))
        .toList(),
  ));
  // ن-74 (م9): وجود العملة بالجدول — عين حراسة الإنشاء.
  if (errors.isEmpty) {
    final curRow = await db.customSelect(
      'SELECT id FROM currencies WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(draft.currencyId)],
    ).get();
    if (curRow.isEmpty) {
      throw const OrderValidationException([OrderCurrencyInvalid()]);
    }
  }
  if (errors.isNotEmpty) {
    throw OrderValidationException(errors);
  }
  return db.transaction(() async {
    final row = await db.customSelect(
      'SELECT state FROM orders WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(orderId)],
    ).getSingleOrNull();
    if (row == null) {
      throw OrderValidationException(const [OrderFrozen()]);
    }
    if ((row.data['state'] as String) != 'draft') {
      throw OrderValidationException(const [OrderFrozen()]);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      'UPDATE orders SET direction = ?, party_id = ?, warehouse_id = ?, '
      'order_date = ?, expected_date = ?, currency_id = ?, fx_rate = ?, '
      'narration = ?, quotation_id = COALESCE(?, quotation_id), '
      'updated_at = ? '
      'WHERE id = ?',
      [
        draft.direction.storageValue,
        draft.partyId,
        draft.warehouseId,
        draft.orderDate,
        draft.expectedDate,
        draft.currencyId,
        // س421 (ب — v56): التعديل يحدّث اللقطة (المسودة حرة التحرير).
        draft.fxRate,
        draft.narration,
        // س246: مرجع عرض الأصل يُكتب من البذرة وحدها (المحرر المبذر
        // يحمله) — وبلا بذرة يبقى الرابط القائم على ما كان (COALESCE).
        draft.quotationId,
        now,
        orderId,
      ],
    );
    await db.customStatement(
      'DELETE FROM order_lines WHERE order_id = ?',
      [orderId],
    );
    for (final l in draft.lines) {
      await db.customStatement(
        'INSERT INTO order_lines (order_id, item_id, unit_id, '
        'unit_level_id, factor_at_entry, qty, qty_base, '
        'unit_price_minor, uuid, created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          orderId,
          l.itemId,
          l.unitId,
          l.unitLevelId,
          l.factorAtEntry,
          l.qty,
          l.qtyBase,
          l.unitPriceMinor,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
    await t_recordOrderEvent(db, orderId: orderId, action: 'updated');
  });
}

/// س121: حذف أمر مسودة — المسودة وحدها تحذف (حاجز trg_orders_no_delete
/// الظهير) والأسطر معها في المعاملة ذاتها.
Future<void> tDeleteOrderDraft(DiqqahDatabase db, int orderId) async {
  // س246: الرابط يُقرأ قبل الحذف الصلب — فحذف الابن يعيد كلمته للعرض
  // الأصل فتُزامَن حالته (docs/21 §3/1).
  final linkRow = await db.customSelect(
    'SELECT quotation_id FROM orders WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(orderId)],
  ).getSingleOrNull();
  final quotationId = linkRow?.data['quotation_id'] as int?;
  await db.transaction(() async {
    final row = await db.customSelect(
      'SELECT state FROM orders WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(orderId)],
    ).getSingleOrNull();
    if (row == null) {
      throw OrderValidationException(const [OrderFrozen()]);
    }
    if ((row.data['state'] as String) != 'draft') {
      throw OrderValidationException(const [OrderFrozen()]);
    }
    await db.customStatement(
      'DELETE FROM order_lines WHERE order_id = ?',
      [orderId],
    );
    await db.customStatement(
      'DELETE FROM orders WHERE id = ?',
      [orderId],
    );
  });
  // س246: المزامنة بعد الحذف — المتبقي عاد للعرض فيقيم على «مقبول»
  // (الطرف النهائي لا يتحرك).
  if (quotationId != null) {
    await db.syncQuotationConvertedState(quotationId);
  }
}

/// س121: تأكيد الأمر — لحظة الالتزام: فحصٌ مزدوج (المحرك ثم الحواجز)
/// وترقيم بمعاملة التأكيد ذاتها (07 §1.9 — لا رقم يُصدر بلا أمر
/// مؤكد مكتوب) وحدث «confirmed» بلقطته الرقمية.
Future<String> tConfirmOrder(DiqqahDatabase db, int orderId) async {
  return db.transaction(() async {
    final orderRow = await db.customSelect(
      'SELECT * FROM orders WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(orderId)],
    ).getSingleOrNull();
    if (orderRow == null) {
      throw OrderValidationException(const [OrderFrozen()]);
    }
    final state = OrderState.fromStorage(orderRow.data['state'] as String);
    if (!isOrderTransitionAllowed(state, OrderState.confirmed)) {
      throw OrderValidationException(
          [OrderTransitionInvalid(state, OrderState.confirmed)]);
    }
    final direction = OrderDirection.fromStorage(
        orderRow.data['direction'] as String);
    final lineRows = await db.customSelect(
      'SELECT * FROM order_lines WHERE order_id = ? AND is_deleted = 0 '
      'ORDER BY id',
      variables: [Variable.withInt(orderId)],
    ).get();
    if (lineRows.isEmpty) {
      // حرس التأكيد الأول — الأسطر إلزاماً (DQ-0705 بنصه).
      throw const OrderValidationException([OrderLinesRequired()]);
    }
    final spec = OrderSpec(
      direction: direction,
      orderDate: orderRow.data['order_date'] as String,
      partyId: orderRow.data['party_id'] as int?,
      warehouseId: orderRow.data['warehouse_id'] as int?,
      expectedDate: orderRow.data['expected_date'] as String?,
      lines: lineRows
          .map((r) => OrderLineSpec(
                itemId: r.data['item_id'] as int,
                unitId: r.data['unit_id'] as int,
                unitLevelId: r.data['unit_level_id'] as int?,
                factorAtEntry: (r.data['factor_at_entry'] as num).toInt(),
                qty: (r.data['qty'] as num).toInt(),
                qtyBase: (r.data['qty_base'] as num).toInt(),
                unitPriceMinor:
                    (r.data['unit_price_minor'] as num).toInt(),
              ))
          .toList(),
    );
    final errors = validateOrderSpec(spec);
    if (errors.isNotEmpty) {
      // ما بقي من حرس التأكيد: الطرف والكميات (DQ-1016 عرفاً).
      throw OrderValidationException(errors);
    }
    final year =
        int.tryParse(orderRow.data['order_date'].toString().split('-').first) ??
            DateTime.now().year;
    final nextNumber = await v_advanceSequenceWithinTx(db, 
        orderSequenceKind(direction), year);
    final numberText = formatDocumentNumber(year, nextNumber);
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      "UPDATE orders SET state = 'confirmed', number = ?, updated_at = ? "
      'WHERE id = ?',
      [numberText, now, orderId],
    );
    await t_recordOrderEvent(db, orderId: orderId, action: 'confirmed');
    return numberText;
  });
}

/// س121: إلغاء الأمر — من المسودة والمؤكدة حصراً (آلة الحالات) وما
/// كان قد حُوِّل من فواتير يبقى قائماً بذاته فلا مساس بالقلب.
/// س246: إلغاء ابن من عرض يعيد كلمته للعرض الأصل فتُزامَن حالته —
/// فالملغاة لا تُحسب تحويلاً (docs/21 §3/1).
Future<void> tCancelOrder(DiqqahDatabase db, int orderId) async {
  final linkRow = await db.customSelect(
    'SELECT quotation_id FROM orders WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(orderId)],
  ).getSingleOrNull();
  final quotationId = linkRow?.data['quotation_id'] as int?;
  await db.transaction(() async {
    final orderRow = await db.customSelect(
      'SELECT state FROM orders WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(orderId)],
    ).getSingleOrNull();
    if (orderRow == null) {
      throw OrderValidationException(const [OrderFrozen()]);
    }
    final state = OrderState.fromStorage(orderRow.data['state'] as String);
    if (!isOrderTransitionAllowed(state, OrderState.cancelled)) {
      throw OrderValidationException(
          [OrderTransitionInvalid(state, OrderState.cancelled)]);
    }
    await db.customStatement(
      "UPDATE orders SET state = 'cancelled', updated_at = ? WHERE id = ?",
      [DateTime.now().millisecondsSinceEpoch, orderId],
    );
    await t_recordOrderEvent(db, orderId: orderId, action: 'cancelled');
  });
  if (quotationId != null) {
    await db.syncQuotationConvertedState(quotationId);
  }
}

/// س121: إغلاق الأمر — بعد الوفاء الكامل حصراً (حرس DQ-0706: المتبقي
/// أكبر من صفر مرفوض) والوفاء محسوب من فواتير الأمر لحظة الإغلاق.
Future<void> tCloseOrder(DiqqahDatabase db, int orderId) async {
  return db.transaction(() async {
    final orderRow = await db.customSelect(
      'SELECT state FROM orders WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(orderId)],
    ).getSingleOrNull();
    if (orderRow == null) {
      throw OrderValidationException(const [OrderFrozen()]);
    }
    final state = OrderState.fromStorage(orderRow.data['state'] as String);
    if (!isOrderTransitionAllowed(state, OrderState.closed)) {
      throw OrderValidationException(
          [OrderTransitionInvalid(state, OrderState.closed)]);
    }
    final lines = await db.customSelect(
      'SELECT * FROM order_lines WHERE order_id = ? AND is_deleted = 0',
      variables: [Variable.withInt(orderId)],
    ).get();
    final fulfilled = await db.orderFulfilledQtyByItem(orderId);
    final fulfilment = computeOrderFulfilment(
      lines
          .map((r) => OrderLineSpec(
                itemId: r.data['item_id'] as int,
                unitId: r.data['unit_id'] as int,
                unitLevelId: r.data['unit_level_id'] as int?,
                factorAtEntry: (r.data['factor_at_entry'] as num).toInt(),
                qty: (r.data['qty'] as num).toInt(),
                qtyBase: (r.data['qty_base'] as num).toInt(),
              ))
          .toList(),
      fulfilled,
    );
    final closeErrors = validateOrderClose(fulfilment);
    if (closeErrors.isNotEmpty) {
      throw OrderValidationException(closeErrors);
    }
    await db.customStatement(
      "UPDATE orders SET state = 'closed', updated_at = ? WHERE id = ?",
      [DateTime.now().millisecondsSinceEpoch, orderId],
    );
    await t_recordOrderEvent(db, orderId: orderId, action: 'closed');
  });
}

/// ن-75 (س358): الإغلاق الجزئي لأمر نُفِّذ بعضه — بكلمة المالك فُتح
/// بابه: المتبقي يُعفى صراحةً بحدث موثق (closed_partial) فلا يبقى
/// معلقاً أبداً، والوفاء محسوب لحظة الإغلاق من فواتير الأمر المرجعة
/// (عرف س102 — الحساب لا التخزين)، وما لم يُنفَّذ منه شيء فإلغاؤه
/// طريقه ([OrderPartialCloseNothingFulfilled] حارسه)، والفاتورة
/// المرجعة القائمة لا يُمس قيدُها بشيء (الأمر عقد تشغيلي فوق
/// الفاتورة — 07 §3.2) فالإغلاق الجزئي تهمة حالة لا حركة مال.
Future<void> tCloseOrderPartially(DiqqahDatabase db, int orderId) async {
  return db.transaction(() async {
    final orderRow = await db.customSelect(
      'SELECT state FROM orders WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(orderId)],
    ).getSingleOrNull();
    if (orderRow == null) {
      throw OrderValidationException(const [OrderFrozen()]);
    }
    final state = OrderState.fromStorage(orderRow.data['state'] as String);
    if (!isOrderTransitionAllowed(state, OrderState.closed)) {
      throw OrderValidationException(
          [OrderTransitionInvalid(state, OrderState.closed)]);
    }
    final lines = await db.customSelect(
      'SELECT * FROM order_lines WHERE order_id = ? AND is_deleted = 0',
      variables: [Variable.withInt(orderId)],
    ).get();
    final fulfilled = await db.orderFulfilledQtyByItem(orderId);
    final fulfilment = computeOrderFulfilment(
      lines
          .map((r) => OrderLineSpec(
                itemId: r.data['item_id'] as int,
                unitId: r.data['unit_id'] as int,
                unitLevelId: r.data['unit_level_id'] as int?,
                factorAtEntry: (r.data['factor_at_entry'] as num).toInt(),
                qty: (r.data['qty'] as num).toInt(),
                qtyBase: (r.data['qty_base'] as num).toInt(),
              ))
          .toList(),
      fulfilled,
    );
    final closeErrors = validateOrderPartialClose(fulfilment);
    if (closeErrors.isNotEmpty) {
      throw OrderValidationException(closeErrors);
    }
    await db.customStatement(
      "UPDATE orders SET state = 'closed', updated_at = ? WHERE id = ?",
      [DateTime.now().millisecondsSinceEpoch, orderId],
    );
    await t_recordOrderEvent(
        db, orderId: orderId, action: 'closed_partial');
  });
}

/// س121: قائمة الطلبات بالأحدث — بفلتر الاتجاه والحالة اختيارياً
/// (والقائمة تُعرض للدور صاحب وحدة «طلبات الشراء والبيع» حصراً —
/// المفتاح جاهز بpermissions منذ اليوم الأول).
///
/// س245 (D-261 — «اليوم» الافتراض بسجل الطلبات بكلمة المالك): مدى
/// تاريخ الأمر بعقد مدى الفواتير ذاته — الفارغان معاً فلا فلتر، وإلا
/// فمدقق التقارير أولاً (D-077: المدقق حرس أول فالفاسد يرمي بلسانه لا
/// بصمت) والمقارنة نصية بISO على الصيغة المخزنة YYYY-MM-DD.
Future<List<OrderListRow>> tListOrders(DiqqahDatabase db, {
  OrderDirection? direction,
  OrderState? state,
  String? dateFrom,
  String? dateTo,
  int limit = 200,
}) async {
  final from = dateFrom?.trim() ?? '';
  final to = dateTo?.trim() ?? '';
  if (from.isNotEmpty || to.isNotEmpty) {
    final errors = validateReportRange(from, to);
    if (errors.isNotEmpty) {
      throw ReportValidationException(errors);
    }
  }
  final where = <String>['o.is_deleted = 0'];
  final args = <Object?>[];
  if (direction != null) {
    where.add('o.direction = ?');
    args.add(direction.storageValue);
  }
  if (state != null) {
    where.add('o.state = ?');
    args.add(state.storageValue);
  }
  if (from.isNotEmpty) {
    where.add('o.order_date >= ?');
    args.add(from);
  }
  if (to.isNotEmpty) {
    where.add('o.order_date <= ?');
    args.add(to);
  }
  final rows = await db.customSelect(
    'SELECT o.*, p.name AS party_name, '
    '(SELECT COUNT(*) FROM order_lines ol WHERE ol.order_id = o.id '
    ' AND ol.is_deleted = 0) AS lines_count, '
    '(SELECT COALESCE(SUM(ol.qty_base), 0) FROM order_lines ol '
    ' WHERE ol.order_id = o.id AND ol.is_deleted = 0) AS total_qty_base '
    'FROM orders o '
    'LEFT JOIN parties p ON p.id = o.party_id '
    'WHERE ${where.join(' AND ')} '
    'ORDER BY o.id DESC LIMIT ?',
    variables: [
      for (final a in args)
        a is int ? Variable.withInt(a) : Variable.withString(a as String),
      Variable.withInt(limit),
    ],
  ).get();
  return rows
      .map((r) => OrderListRow(
            id: r.data['id'] as int,
            direction: r.data['direction'] as String,
            number: r.data['number'] as String,
            partyId: r.data['party_id'] as int?,
            partyName: r.data['party_name'] as String?,
            warehouseId: r.data['warehouse_id'] as int?,
            orderDate: r.data['order_date'] as String,
            expectedDate: r.data['expected_date'] as String?,
            currencyId: (r.data['currency_id'] as num).toInt(),
            // س421 (ب — v56): اللقطة مع الرأس — NULL للقديم المفترض.
            fxRate: r.data['fx_rate'] as int?,
            state: r.data['state'] as String,
            narration: r.data['narration'] as String?,
            linesCount: (r.data['lines_count'] as num).toInt(),
            totalQtyBase: (r.data['total_qty_base'] as num).toInt(),
            // س246: مرجع عرض الأصل — null للأوامر المستقلة.
            quotationId: r.data['quotation_id'] as int?,
          ))
      .toList();
}

/// س242 (D-252 — تجربة سطر الملخص بسجل الطلبات حصراً): كميات الأوامر
/// المطلوبة مجمعةً بوحدة كل سطر حي — زوج (الكمية، اسم الوحدة) لكل
/// أمر، والاستعلام الواحد يخدم الصفحة المعروضة كلها فلا استعلام لكل
/// صف. التجميع النهائي بقاعدة الوحدة (D-138: لا عدد مفبرك يجمع قلماً
/// بعلبة) يعمل بالواجهة فوق هذه الأزواج الخام. قراءة خالصة — لا
/// ترحيلة ولا مساس بالجداول.
Future<Map<int, List<(int, String)>>> tOrderQtyPairsByOrder(DiqqahDatabase db, 
    List<int> orderIds) async {
  if (orderIds.isEmpty) return const {};
  final rows = await db.customSelect(
    'SELECT ol.order_id AS order_id, ol.qty AS qty, u.name AS unit_name '
    'FROM order_lines ol '
    'LEFT JOIN units u ON u.id = ol.unit_id '
    'WHERE ol.is_deleted = 0 AND ol.order_id IN '
    '(${List.filled(orderIds.length, '?').join(', ')}) '
    'ORDER BY ol.order_id, ol.id',
    variables: [for (final id in orderIds) Variable.withInt(id)],
  ).get();
  final result = <int, List<(int, String)>>{};
  for (final r in rows) {
    final orderId = r.data['order_id'] as int;
    final qty = (r.data['qty'] as num).toInt();
    final unitName = (r.data['unit_name'] as String?) ?? '—';
    (result[orderId] ??= []).add((qty, unitName));
  }
  return result;
}

/// س121: تفصيل الأمر — الرأس وأسطره بأسماء الأصناف للعرض.
Future<(OrderListRow, List<OrderLineRow>)?> tGetOrderWithLines(DiqqahDatabase db, 
    int orderId) async {
  final headRows = await db.customSelect(
    'SELECT o.*, p.name AS party_name, '
    '(SELECT COUNT(*) FROM order_lines ol WHERE ol.order_id = o.id '
    ' AND ol.is_deleted = 0) AS lines_count, '
    '(SELECT COALESCE(SUM(ol.qty_base), 0) FROM order_lines ol '
    ' WHERE ol.order_id = o.id AND ol.is_deleted = 0) AS total_qty_base '
    'FROM orders o '
    'LEFT JOIN parties p ON p.id = o.party_id '
    'WHERE o.id = ? AND o.is_deleted = 0',
    variables: [Variable.withInt(orderId)],
  ).get();
  if (headRows.isEmpty) return null;
  final h = headRows.first;
  final head = OrderListRow(
    id: h.data['id'] as int,
    direction: h.data['direction'] as String,
    number: h.data['number'] as String,
    partyId: h.data['party_id'] as int?,
    partyName: h.data['party_name'] as String?,
    warehouseId: h.data['warehouse_id'] as int?,
    orderDate: h.data['order_date'] as String,
    expectedDate: h.data['expected_date'] as String?,
    currencyId: (h.data['currency_id'] as num).toInt(),
    // س421 (ب — v56): اللقطة مع الرأس — NULL للقديم المفترض.
    fxRate: h.data['fx_rate'] as int?,
    state: h.data['state'] as String,
    narration: h.data['narration'] as String?,
    linesCount: (h.data['lines_count'] as num).toInt(),
    totalQtyBase: (h.data['total_qty_base'] as num).toInt(),
    // س246: مرجع عرض الأصل — null للأوامر المستقلة.
    quotationId: h.data['quotation_id'] as int?,
  );
  final lineRows = await db.customSelect(
    'SELECT ol.*, i.sku AS item_sku, i.name AS item_name '
    'FROM order_lines ol '
    'LEFT JOIN items i ON i.id = ol.item_id '
    'WHERE ol.order_id = ? AND ol.is_deleted = 0 ORDER BY ol.id',
    variables: [Variable.withInt(orderId)],
  ).get();
  final lines = lineRows
      .map((r) => OrderLineRow(
            id: r.data['id'] as int,
            orderId: r.data['order_id'] as int,
            itemId: r.data['item_id'] as int,
            itemSku: r.data['item_sku'] as String?,
            itemName: r.data['item_name'] as String?,
            unitId: r.data['unit_id'] as int,
            unitLevelId: r.data['unit_level_id'] as int?,
            factorAtEntry: (r.data['factor_at_entry'] as num).toInt(),
            qty: (r.data['qty'] as num).toInt(),
            qtyBase: (r.data['qty_base'] as num).toInt(),
            unitPriceMinor: (r.data['unit_price_minor'] as num).toInt(),
          ))
      .toList();
  return (head, lines);
}

/// س121: خلاصة التحويل — فحص صلاحية التحويل (المؤكد حصراً) ثم
/// الوفاء محسوباً لحظة الاستدعاء فترى الواجهة المتبقي الحقيقي.
Future<OrderConversionPreview> tPrepareOrderConversion(DiqqahDatabase db, 
    int orderId) async {
  final detail = await db.getOrderWithLines(orderId);
  if (detail == null) {
    throw OrderValidationException(const [OrderFrozen()]);
  }
  final (head, lines) = detail;
  final state = OrderState.fromStorage(head.state);
  final convertErrors = validateOrderConvertible(state);
  if (convertErrors.isNotEmpty) {
    throw OrderValidationException(convertErrors);
  }
  final fulfilled = await db.orderFulfilledQtyByItem(orderId);
  final fulfilment = computeOrderFulfilment(
    lines
        .map((l) => OrderLineSpec(
              itemId: l.itemId,
              unitId: l.unitId,
              unitLevelId: l.unitLevelId,
              factorAtEntry: l.factorAtEntry,
              qty: l.qty,
              qtyBase: l.qtyBase,
            ))
        .toList(),
    fulfilled,
  );
  return OrderConversionPreview(
    order: head,
    lines: lines,
    fulfilment: fulfilment,
  );
}

/// س246 — سطر الأحداث المصرية للعروض (07 §2.3 بنمط الطلبات): لقطة
/// العرض الكاملة بمعاملة العملية ذاتها فلا حدث بلا عملية.
Future<void> t_recordQuotationEvent(DiqqahDatabase db, {
  required int quotationId,
  required String action,
}) async {
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: 'quotation',
      entityId: Value(quotationId),
      action: action,
      payload: await db.sealLogText(await t_quotationSnapshot(db, quotationId)),
      uuid: const Uuid().v4(),
    ),
  );
}

/// لقطة العرض الكاملة للحدث (الرأس وأسطره) — JSON حرفاً.
Future<String> t_quotationSnapshot(DiqqahDatabase db, int quotationId) async {
  final quotationRow = await db.customSelect(
    'SELECT * FROM quotations WHERE id = ?',
    variables: [Variable.withInt(quotationId)],
  ).getSingleOrNull();
  if (quotationRow == null) return '{}';
  final lines = await db.customSelect(
    'SELECT * FROM quotation_lines WHERE quotation_id = ? ORDER BY id',
    variables: [Variable.withInt(quotationId)],
  ).get();
  return jsonEncode({
    ...quotationRow.data,
    'lines': lines.map((l) => l.data).toList(),
  });
}

/// س246 — خريطة صف quotations الخام إلى صف القائمة (بنمط الأوامر —
/// الاستعلامات كلها تمر من هنا فلا ازدواج).
QuotationListRow t_quotationRowOf(DiqqahDatabase db, dynamic data) {
  final d = data as Map<String, dynamic>;
  return QuotationListRow(
    id: d['id'] as int,
    direction: d['direction'] as String,
    number: d['number'] as String,
    partyId: d['party_id'] as int?,
    partyName: d['party_name'] as String?,
    quoteDate: d['quote_date'] as String,
    validUntil: d['valid_until'] as String,
    currencyId: (d['currency_id'] as num).toInt(),
    // س421 (ب — v56): اللقطة مع الرأس — NULL للقديم المفترض (كل
    // استعلامات العروض تمر من هنا فلا ازدواج).
    fxRate: d['fx_rate'] as int?,
    state: d['state'] as String,
    narration: d['narration'] as String?,
    totalDocMinor: (d['total_doc_minor'] as num?)?.toInt() ?? 0,
    linesCount: (d['lines_count'] as num?)?.toInt() ?? 0,
  );
}

/// س246 — إنشاء عرض مسودة (docs/21 §2 قاعدة 2): المدقق حرس التخزين
/// الثاني بعد مدقق الواجهة، والعرض وأسطره وحدثه معاملة واحدة، والمسودة
/// بلا رقم — الترقيم لحظة الإرسال حصراً (قاعدة 3 بنمط الطلبات 07 §1.9).
/// الصلاحية لقطة تاريخ انتهاء (المحسوبة من مدخل الأيام D-264) تُخزن
/// مع المستند، والمجموع بعملة العرض لعرضه بجوار أسعاره (D-262).
Future<int> tCreateQuotationDraft(DiqqahDatabase db, QuotationDraft draft) async {
  final errors = validateQuotationSpec(QuotationSpec(
    direction: draft.direction,
    quoteDate: draft.quoteDate,
    validUntil: draft.validUntil,
    partyId: draft.partyId,
    // ن-74 (م9): العملة الخيار الصريح بحرسيها كالأوامر والفواتير.
    currencyId: draft.currencyId,
    // س421 (ب — v56): لقطة الصرف عين الفاتورة — المدقق حرس التخزين
    // الثاني بعد مدقق الواجهة (الوعد أصل السلسلة فلا وعد بلقطة كاذبة).
    fxRate: draft.fxRate,
    lines: draft.lines
        .map((l) => QuotationLineSpec(
              itemId: l.itemId,
              unitId: l.unitId,
              unitLevelId: l.unitLevelId,
              factorAtEntry: l.factorAtEntry,
              qty: l.qty,
              qtyBase: l.qtyBase,
              unitPriceMinor: l.unitPriceMinor,
            ))
        .toList(),
  ));
  // ن-74 (م9): فحص وجود العملة بجدول العملات شأن الفواتير — والوعد
  // أصل الفاتورة فلا يصير بعملة غريبة.
  if (errors.isEmpty) {
    final curRow = await db.customSelect(
      'SELECT id FROM currencies WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(draft.currencyId)],
    ).get();
    if (curRow.isEmpty) {
      throw const QuotationValidationException([
        QuotationCurrencyInvalid(),
      ]);
    }
  }
  if (errors.isNotEmpty) {
    throw QuotationValidationException(errors);
  }
  return db.transaction(() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      "INSERT INTO quotations (direction, number, party_id, quote_date, "
      "valid_until, currency_id, fx_rate, state, total_doc_minor, "
      "narration, uuid, created_at, updated_at, is_deleted) "
      "VALUES (?, '', ?, ?, ?, ?, ?, 'draft', ?, ?, ?, ?, ?, 0)",
      [
        draft.direction.storageValue,
        draft.partyId,
        draft.quoteDate,
        draft.validUntil,
        draft.currencyId,
        // س421 (ب — v56): اللقطة تكتب دائماً (الأساسية 1,000,000
        // والأجنبية لقطة المدقق) — القديم المفترض وحده NULL.
        draft.fxRate,
        computeQuotationTotalMinor(draft.lines
            .map((l) => QuotationLineSpec(
                  itemId: l.itemId,
                  unitId: l.unitId,
                  unitLevelId: l.unitLevelId,
                  factorAtEntry: l.factorAtEntry,
                  qty: l.qty,
                  qtyBase: l.qtyBase,
                  unitPriceMinor: l.unitPriceMinor,
                ))
            .toList()),
        draft.narration,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final quotationId = (await db.customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).data['id'] as int;
    for (final l in draft.lines) {
      await db.customStatement(
        'INSERT INTO quotation_lines (quotation_id, item_id, unit_id, '
        'unit_level_id, factor_at_entry, qty, qty_base, '
        'unit_price_minor, uuid, created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          quotationId,
          l.itemId,
          l.unitId,
          l.unitLevelId,
          l.factorAtEntry,
          l.qty,
          l.qtyBase,
          l.unitPriceMinor,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
    await t_recordQuotationEvent(db, quotationId: quotationId, action: 'created');
    return quotationId;
  });
}

/// س246 — تعديل عرض مسودة (قاعدة 2: المسودة وحدها حرة التحرير — الحاجز
/// trg_quotations_frozen الظهير الدائم والفحص الصريح هنا يرفض بأصحّ
/// لسان). الحدث «updated» بلقطته داخل المعاملة ذاتها.
Future<void> tUpdateQuotationDraft(DiqqahDatabase db, 
    int quotationId, QuotationDraft draft) async {
  final errors = validateQuotationSpec(QuotationSpec(
    direction: draft.direction,
    quoteDate: draft.quoteDate,
    validUntil: draft.validUntil,
    partyId: draft.partyId,
    // ن-74 (م9): عين فحص الإنشاء — العملة الصريحة بحرسيها.
    currencyId: draft.currencyId,
    // س421 (ب — v56): عين فحص الإنشاء — اللقطة الصريحة بحارسها
    // (فالتعديل يحدّث اللقطة كما يحدّث العملة).
    fxRate: draft.fxRate,
    lines: draft.lines
        .map((l) => QuotationLineSpec(
              itemId: l.itemId,
              unitId: l.unitId,
              unitLevelId: l.unitLevelId,
              factorAtEntry: l.factorAtEntry,
              qty: l.qty,
              qtyBase: l.qtyBase,
              unitPriceMinor: l.unitPriceMinor,
            ))
        .toList(),
  ));
  // ن-74 (م9): وجود العملة بالجدول — عين حراسة الإنشاء.
  if (errors.isEmpty) {
    final curRow = await db.customSelect(
      'SELECT id FROM currencies WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(draft.currencyId)],
    ).get();
    if (curRow.isEmpty) {
      throw const QuotationValidationException([
        QuotationCurrencyInvalid(),
      ]);
    }
  }
  if (errors.isNotEmpty) {
    throw QuotationValidationException(errors);
  }
  return db.transaction(() async {
    final row = await db.customSelect(
      'SELECT state FROM quotations WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(quotationId)],
    ).getSingleOrNull();
    if (row == null) {
      throw const QuotationValidationException([QuotationFrozen()]);
    }
    if ((row.data['state'] as String) != 'draft') {
      throw const QuotationValidationException([QuotationFrozen()]);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      'UPDATE quotations SET direction = ?, party_id = ?, quote_date = ?, '
      'valid_until = ?, currency_id = ?, fx_rate = ?, total_doc_minor = ?, '
      'narration = ?, updated_at = ? WHERE id = ?',
      [
        draft.direction.storageValue,
        draft.partyId,
        draft.quoteDate,
        draft.validUntil,
        draft.currencyId,
        // س421 (ب — v56): التعديل يحدّث اللقطة (المسودة حرة التحرير).
        draft.fxRate,
        computeQuotationTotalMinor(draft.lines
            .map((l) => QuotationLineSpec(
                  itemId: l.itemId,
                  unitId: l.unitId,
                  unitLevelId: l.unitLevelId,
                  factorAtEntry: l.factorAtEntry,
                  qty: l.qty,
                  qtyBase: l.qtyBase,
                  unitPriceMinor: l.unitPriceMinor,
                ))
            .toList()),
        draft.narration,
        now,
        quotationId,
      ],
    );
    await db.customStatement(
      'DELETE FROM quotation_lines WHERE quotation_id = ?',
      [quotationId],
    );
    for (final l in draft.lines) {
      await db.customStatement(
        'INSERT INTO quotation_lines (quotation_id, item_id, unit_id, '
        'unit_level_id, factor_at_entry, qty, qty_base, '
        'unit_price_minor, uuid, created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          quotationId,
          l.itemId,
          l.unitId,
          l.unitLevelId,
          l.factorAtEntry,
          l.qty,
          l.qtyBase,
          l.unitPriceMinor,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
    await t_recordQuotationEvent(db, quotationId: quotationId, action: 'updated');
  });
}

/// س246 — حذف عرض مسودة (قاعدة 2: المسودة وحدها تحذف — حاجز
/// trg_quotations_no_delete الظهير) والأسطر معها في المعاملة ذاتها.
Future<void> tDeleteQuotationDraft(DiqqahDatabase db, int quotationId) async {
  return db.transaction(() async {
    final row = await db.customSelect(
      'SELECT state FROM quotations WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(quotationId)],
    ).getSingleOrNull();
    if (row == null) {
      throw const QuotationValidationException([QuotationFrozen()]);
    }
    if ((row.data['state'] as String) != 'draft') {
      throw const QuotationValidationException([QuotationFrozen()]);
    }
    await db.customStatement(
      'DELETE FROM quotation_lines WHERE quotation_id = ?',
      [quotationId],
    );
    await db.customStatement(
      'DELETE FROM quotations WHERE id = ?',
      [quotationId],
    );
  });
}

/// س246 — إرسال العرض — لحظة الخروج والترقيم معاً (قاعدة 3): التسلسل
/// السنوي الواحد للجهتين (docs/21 §4/2) بمعاملة الإرسال ذاتها فلا يُحرق
/// رقم عند الرفض، وحدث «sent» بلقطته الرقمية. والصلاحية لقطة المستند
/// (المحسوبة من مدخل الأيام) فلا تُمسّ عند الإرسال — والفحص الخامل
/// (قاعدة 4) يتكفل بمنتهيها لحظة قراءته (مستند مؤرَّخ خلفياً يُقرأ
/// «منتهياً» بلسانه الصادق).
Future<String> tSendQuotation(DiqqahDatabase db, int quotationId) async {
  return db.transaction(() async {
    final quotationRow = await db.customSelect(
      'SELECT * FROM quotations WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(quotationId)],
    ).getSingleOrNull();
    if (quotationRow == null) {
      throw const QuotationValidationException([QuotationFrozen()]);
    }
    final state =
        QuotationState.fromStorage(quotationRow.data['state'] as String);
    if (!isQuotationTransitionAllowed(state, QuotationState.sent)) {
      throw QuotationValidationException(
          [QuotationTransitionInvalid(state, QuotationState.sent)]);
    }
    final lineRows = await db.customSelect(
      'SELECT * FROM quotation_lines WHERE quotation_id = ? '
      'AND is_deleted = 0 ORDER BY id',
      variables: [Variable.withInt(quotationId)],
    ).get();
    if (lineRows.isEmpty) {
      throw const QuotationValidationException([QuotationLinesRequired()]);
    }
    final year = int.tryParse(
            (quotationRow.data['quote_date'] as String).split('-').first) ??
        DateTime.now().year;
    final nextNumber =
        await v_advanceSequenceWithinTx(db, kQuotationSequenceKind, year);
    final numberText = formatDocumentNumber(year, nextNumber);
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      "UPDATE quotations SET state = 'sent', number = ?, "
      'updated_at = ? WHERE id = ?',
      [numberText, now, quotationId],
    );
    await t_recordQuotationEvent(db, quotationId: quotationId, action: 'sent');
    return numberText;
  });
}

/// س246 — قبول العرض (قاعدة 1: لا قبول إلا بعد إرسال): اتفاق مسجَّل —
/// قال الطرف نعم فيبقى العرض وثيقة الحقيقة الحية تنتظر لحظة إنشاء
/// الطلب (docs/21 §2).
Future<void> tAcceptQuotation(DiqqahDatabase db, int quotationId) async {
  return db.transaction(() async {
    final quotationRow = await db.customSelect(
      'SELECT state FROM quotations WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(quotationId)],
    ).getSingleOrNull();
    if (quotationRow == null) {
      throw const QuotationValidationException([QuotationFrozen()]);
    }
    final state =
        QuotationState.fromStorage(quotationRow.data['state'] as String);
    if (!isQuotationTransitionAllowed(state, QuotationState.accepted)) {
      throw QuotationValidationException(
          [QuotationTransitionInvalid(state, QuotationState.accepted)]);
    }
    await db.customStatement(
      "UPDATE quotations SET state = 'accepted', updated_at = ? WHERE id = ?",
      [DateTime.now().millisecondsSinceEpoch, quotationId],
    );
    await t_recordQuotationEvent(db, quotationId: quotationId, action: 'accepted');
  });
}

/// س246 — رفض العرض (قاعدة 1: من المُرسَل حصراً): قال الطرف لا — نهاية
/// قراءة فقط.
Future<void> tRejectQuotation(DiqqahDatabase db, int quotationId) async {
  return db.transaction(() async {
    final quotationRow = await db.customSelect(
      'SELECT state FROM quotations WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(quotationId)],
    ).getSingleOrNull();
    if (quotationRow == null) {
      throw const QuotationValidationException([QuotationFrozen()]);
    }
    final state =
        QuotationState.fromStorage(quotationRow.data['state'] as String);
    if (!isQuotationTransitionAllowed(state, QuotationState.rejected)) {
      throw QuotationValidationException(
          [QuotationTransitionInvalid(state, QuotationState.rejected)]);
    }
    await db.customStatement(
      "UPDATE quotations SET state = 'rejected', updated_at = ? "
      'WHERE id = ?',
      [DateTime.now().millisecondsSinceEpoch, quotationId],
    );
    await t_recordQuotationEvent(db, quotationId: quotationId, action: 'rejected');
  });
}

/// س246 — المحوَّل من الأوامر الحية لكل صنف بالعرض (التحويل محسوب لا
/// مخزن — عرف الوفاء المحسوب الموثق): كل أمر حي مرجع للعرض (مسودة أو
/// مؤكدة أو مغلقة — كلها التزام قائم حتى يُلغى أو يُحذف) يحسب كميته
/// المحوَّلة، فالملغاة تُعيد كلمتها للعرض ليتحول باقيها بعرضٍ واحد
/// (docs/21 §3/1).
Future<Map<int, int>> tQuotationConvertedQtyByItem(DiqqahDatabase db, int quotationId) async {
  final rows = await db.customSelect(
    'SELECT ol.item_id AS item_id, SUM(ol.qty_base) AS converted '
    'FROM order_lines ol '
    'JOIN orders o ON o.id = ol.order_id '
    'WHERE o.quotation_id = ? AND o.is_deleted = 0 '
    "AND o.state <> 'cancelled' AND ol.is_deleted = 0 "
    'GROUP BY ol.item_id',
    variables: [Variable.withInt(quotationId)],
  ).get();
  return {
    for (final r in rows)
      r.data['item_id'] as int: (r.data['converted'] as num).toInt(),
  };
}

/// س246 — مزامنة حالة التحويل بعد ولادة أمر ابن (docs/21 §3/1): إذا
/// حُوِّل آخر بنده صار «محوَّلاً» نهائياً — تستدعيها كتابة الأوامر
/// المرجعة للعرض (ولادة وتعديل وحذف وإلغاء) فتلتئم الحالة بلا
/// مؤقتات. الطرف النهائي لا يتحرك (قاعدة 1) فالملغاة تُعيد الكمية
/// للعرض المقيم على «مقبول» لا على «محوَّل».
Future<void> tSyncQuotationConvertedState(DiqqahDatabase db, int quotationId) async {
  return db.transaction(() async {
    final quotationRow = await db.customSelect(
      'SELECT state FROM quotations WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(quotationId)],
    ).getSingleOrNull();
    if (quotationRow == null) return;
    final state =
        QuotationState.fromStorage(quotationRow.data['state'] as String);
    if (state != QuotationState.accepted) return;
    final lineRows = await db.customSelect(
      'SELECT * FROM quotation_lines WHERE quotation_id = ? '
      'AND is_deleted = 0',
      variables: [Variable.withInt(quotationId)],
    ).get();
    final converted = await db.quotationConvertedQtyByItem(quotationId);
    final conversion = computeQuotationConversion(
      lineRows
          .map((r) => QuotationLineSpec(
                itemId: r.data['item_id'] as int,
                unitId: r.data['unit_id'] as int,
                unitLevelId: r.data['unit_level_id'] as int?,
                factorAtEntry: (r.data['factor_at_entry'] as num).toInt(),
                qty: (r.data['qty'] as num).toInt(),
                qtyBase: (r.data['qty_base'] as num).toInt(),
              ))
          .toList(),
      converted,
    );
    if (!isQuotationFullyConverted(conversion)) return;
    await db.customStatement(
      "UPDATE quotations SET state = 'converted', updated_at = ? "
      'WHERE id = ?',
      [DateTime.now().millisecondsSinceEpoch, quotationId],
    );
    await t_recordQuotationEvent(db, 
        quotationId: quotationId, action: 'converted');
  });
}

/// س246 — إغلاق التحويل بكلمة صريحة (docs/21 §3/1: «أو أُغلق بكلمة
/// صريحة»): من «مقبول» إلى «محوَّل» ولو بقي متبقٍ — قرار المالك أن
/// الوعد انتهى فلا تحويل بعده.
Future<void> tMarkQuotationConverted(DiqqahDatabase db, int quotationId) async {
  return db.transaction(() async {
    final quotationRow = await db.customSelect(
      'SELECT state FROM quotations WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(quotationId)],
    ).getSingleOrNull();
    if (quotationRow == null) {
      throw const QuotationValidationException([QuotationFrozen()]);
    }
    final state =
        QuotationState.fromStorage(quotationRow.data['state'] as String);
    if (!isQuotationTransitionAllowed(state, QuotationState.converted)) {
      throw QuotationValidationException(
          [QuotationTransitionInvalid(state, QuotationState.converted)]);
    }
    await db.customStatement(
      "UPDATE quotations SET state = 'converted', updated_at = ? "
      'WHERE id = ?',
      [DateTime.now().millisecondsSinceEpoch, quotationId],
    );
    await t_recordQuotationEvent(db, 
        quotationId: quotationId, action: 'converted');
  });
}

/// س246 — قائمة العروض بالأحدث (الافتتاح «اليوم» D-261 بعقد مدى
/// الفواتير والطلبات ذاته — الفارغان معاً فلا فلتر وإلا فمدقق
/// التقارير أولاً)، وبفحص الصلاحية الخامل (قاعدة 4): المُرسَل الذي
/// مضت صلاحيته يُنقل «منتهياً» لحظة قراءته فتظهر القائمة واقعها.
Future<List<QuotationListRow>> tListQuotations(DiqqahDatabase db, {
  QuotationDirection? direction,
  QuotationState? state,
  String? dateFrom,
  String? dateTo,
  int limit = 200,
}) async {
  final from = dateFrom?.trim() ?? '';
  final to = dateTo?.trim() ?? '';
  if (from.isNotEmpty || to.isNotEmpty) {
    final errors = validateReportRange(from, to);
    if (errors.isNotEmpty) {
      throw ReportValidationException(errors);
    }
  }
  final where = <String>['q.is_deleted = 0'];
  final args = <Object?>[];
  if (direction != null) {
    where.add('q.direction = ?');
    args.add(direction.storageValue);
  }
  if (state != null) {
    where.add('q.state = ?');
    args.add(state.storageValue);
  }
  if (from.isNotEmpty) {
    where.add('q.quote_date >= ?');
    args.add(from);
  }
  if (to.isNotEmpty) {
    where.add('q.quote_date <= ?');
    args.add(to);
  }
  final rows = await db.customSelect(
    '$_quotationHeadSelect'
    'WHERE ${where.join(' AND ')} '
    'ORDER BY q.id DESC LIMIT ?',
    variables: [
      for (final a in args)
        a is int ? Variable.withInt(a) : Variable.withString(a as String),
      Variable.withInt(limit),
    ],
  ).get();
  final result = [for (final r in rows) t_quotationRowOf(db, r.data)];
  await t_lazyExpireSentQuotations(db, result);
  return result;
}

/// س246 — الفحص الخامل (قاعدة 4): ينقل المُرسَل المنتهي صلاحيته إلى
/// «منتهي» لحظة قراءته — داخل معاملة واحدة لكل ما انتهى بلا حدث
/// لكل صف (حدث واحد جماعي لقطته قائمة المعرفات).
Future<void> t_lazyExpireSentQuotations(DiqqahDatabase db, List<QuotationListRow> rows) async {
  final today = todayIsoDate();
  final expiredIds = <int>[];
  for (final q in rows) {
    if (q.state == QuotationState.sent.storageValue &&
        shouldLazyExpireSent(QuotationState.sent, q.validUntil, today)) {
      expiredIds.add(q.id);
    }
  }
  if (expiredIds.isEmpty) return;
  await db.transaction(() async {
    for (final id in expiredIds) {
      await db.customStatement(
        "UPDATE quotations SET state = 'expired', updated_at = ? "
        'WHERE id = ? AND state = ?',
        [
          DateTime.now().millisecondsSinceEpoch,
          id,
          QuotationState.sent.storageValue,
        ],
      );
      await t_recordQuotationEvent(db, quotationId: id, action: 'expired');
    }
  });
  for (final q in rows) {
    if (expiredIds.contains(q.id)) {
      q.state = QuotationState.expired.storageValue;
    }
  }
}

/// س246 — تفصيل العرض — الرأس وأسطره بأسماء الأصناف للعرض، وبالفحص
/// الخامل (قاعدة 4) عند قراءة الواحد.
Future<(QuotationListRow, List<QuotationLineRow>)?> tGetQuotationWithLines(DiqqahDatabase db, 
    int quotationId) async {
  final headRows = await db.customSelect(
    '$_quotationHeadSelect'
    'WHERE q.id = ? AND q.is_deleted = 0',
    variables: [Variable.withInt(quotationId)],
  ).get();
  if (headRows.isEmpty) return null;
  final head = t_quotationRowOf(db, headRows.first.data);
  await t_lazyExpireSentQuotations(db, [head]);
  final lineRows = await db.customSelect(
    'SELECT ql.*, i.sku AS item_sku, i.name AS item_name '
    'FROM quotation_lines ql '
    'LEFT JOIN items i ON i.id = ql.item_id '
    'WHERE ql.quotation_id = ? AND ql.is_deleted = 0 ORDER BY ql.id',
    variables: [Variable.withInt(quotationId)],
  ).get();
  final lines = lineRows
      .map((r) => QuotationLineRow(
            id: r.data['id'] as int,
            quotationId: r.data['quotation_id'] as int,
            itemId: r.data['item_id'] as int,
            itemSku: r.data['item_sku'] as String?,
            itemName: r.data['item_name'] as String?,
            unitId: r.data['unit_id'] as int,
            unitLevelId: r.data['unit_level_id'] as int?,
            factorAtEntry: (r.data['factor_at_entry'] as num).toInt(),
            qty: (r.data['qty'] as num).toInt(),
            qtyBase: (r.data['qty_base'] as num).toInt(),
            unitPriceMinor: (r.data['unit_price_minor'] as num).toInt(),
          ))
      .toList();
  return (head, lines);
}

/// س246 — خلاصة التحويل (D-265: الخياران والافتراضي كل العرض): فحص
/// صلاحية التحويل (المقبول حصراً — لا تحويل إلا بعد قبول) ثم المحوَّل
/// محسوباً لحظة الاستدعاء فترى الواجهة المتبقي الحقيقي وتفتح النموذج
/// ببنود المتبقي محددة سلفاً (الافتراض: كل العرض).
Future<QuotationConversionPreview> tPrepareQuotationConversion(DiqqahDatabase db, 
    int quotationId) async {
  final detail = await db.getQuotationWithLines(quotationId);
  if (detail == null) {
    throw const QuotationValidationException([QuotationFrozen()]);
  }
  final (head, lines) = detail;
  final state = QuotationState.fromStorage(head.state);
  final convertErrors = validateQuotationConvertible(state);
  if (convertErrors.isNotEmpty) {
    throw QuotationValidationException(convertErrors);
  }
  final converted = await db.quotationConvertedQtyByItem(quotationId);
  final conversion = computeQuotationConversion(
    lines
        .map((l) => QuotationLineSpec(
              itemId: l.itemId,
              unitId: l.unitId,
              unitLevelId: l.unitLevelId,
              factorAtEntry: l.factorAtEntry,
              qty: l.qty,
              qtyBase: l.qtyBase,
            ))
        .toList(),
    converted,
  );
  return QuotationConversionPreview(
    quotation: head,
    lines: lines,
    conversion: conversion,
  );
}

/// س246 — الأوامر الأبناء للعرض (المرجع المزدوج: الطلب يحمل عرضه
/// بorders.quotation_id — والعرض يعرض أبناءه محسوبين فالتحويل الجزئي
/// يولد أكثر من ابن).
Future<List<QuotationChildOrder>> tQuotationChildOrders(DiqqahDatabase db, 
    int quotationId) async {
  final rows = await db.customSelect(
    'SELECT id, number, state, order_date FROM orders '
    'WHERE quotation_id = ? AND is_deleted = 0 '
    'ORDER BY id DESC',
    variables: [Variable.withInt(quotationId)],
  ).get();
  return [
    for (final r in rows)
      QuotationChildOrder(
        orderId: r.data['id'] as int,
        number: r.data['number'] as String,
        state: r.data['state'] as String,
        orderDate: r.data['order_date'] as String,
      )
  ];
}

/// س246 — رقم عرض الأصل لأمر محوَّل منها (لعرض رابط الأصل بتفصيل
/// الأمر) — null للأوامر المستقلة والعرض المحذوف.
Future<String?> tQuotationNumberOf(DiqqahDatabase db, int quotationId) async {
  final rows = await db.customSelect(
    'SELECT number FROM quotations '
    'WHERE id = ? AND is_deleted = 0 AND number <> \'\'',
    variables: [Variable.withInt(quotationId)],
  ).get();
  if (rows.isEmpty) return null;
  return rows.first.data['number'] as String?;
}

/// س-51..س-59: إنشاء فاتورة مسودة — المدقق حرس التخزين الثاني بعد مدقق
/// الواجهة: لا مسار يكتب مستنداً غير مدقق. المسودة والأسطر وحدثها
/// («created» بلقطتها) معاملة واحدة (07 §2.4) — والمسودة بلا رقم:
/// الترقيم لحظة الترحيل حصراً (07 §1.9).
Future<int> tCreateInvoiceDraft(DiqqahDatabase db, InvoiceDraft draft) async {
  final structureErrors = validateInvoiceDraftStructure(draft);
  if (structureErrors.isNotEmpty) {
    throw InvoiceValidationException(structureErrors);
  }
  return db.transaction(() async {
    final errors = await t_collectInvoiceErrors(db, draft, forPosting: false);
    if (errors.isNotEmpty) {
      throw InvoiceValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final totals = computeInvoiceTotals(draft);
    await db.customStatement(
      'INSERT INTO invoices (kind, number, party_id, cash_box_id, '
      'warehouse_id, invoice_date, due_date, currency_id, fx_rate, '
      'discount_rate, discount_fixed_doc_minor, subtotal_doc_minor, '
      'discount_doc_minor, tax_doc_minor, tax_base_minor, '
      'price_tier_id, '
      'total_doc_minor, total_base_minor, state, '
      'move_id, original_invoice_id, order_id, narration, uuid, '
      'created_at, updated_at, is_deleted) VALUES '
      "(?, '', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, "
      "'draft', NULL, ?, ?, ?, ?, ?, ?, 0)",
      [
        draft.kind.storageValue,
        draft.partyId,
        draft.cashBoxId,
        draft.warehouseId,
        draft.dateText,
        draft.dueDateText,
        draft.currencyId,
        draft.fxRate,
        draft.discountRate,
        // D-298 (س275): المبلغ المكتوب يُخزن كما كُتب — والترجمة والحساب
        // بمحرك المجال (computeInvoiceTotals) حصراً.
        draft.discountFixedDocMinor,
        totals.subtotalDocMinor,
        totals.discountDocMinor,
        // الموجة 6 الدفعة 3/ب (D-314): ضريبة المستند بجملته — والإجمالي
        // المستحق (total) يشملها فالإجمالي المخزن هو المطالب به.
        totals.taxDocMinor,
        totals.taxBaseMinor,
        // الموجة 6 الدفعة 3/ج (D-308): شريحة التسعير المختارة بترويسة
        // المستند — سجلّ لا حساب (الأسطر أسعارها لقطاتها كما كانت).
        draft.priceTierId,
        totals.totalDocMinor,
        totals.totalBaseMinor,
        draft.originalInvoiceId,
        draft.orderId,
        draft.narration,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final invoiceId = (await db.customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).data['id'] as int;
    for (final r in totals.lines) {
      // س-10 (الدفعة 30): لقطة العامل مشتقة من السطر المتسق المدقق —
      // القسمة تامة بالضبط لأن المدقق اشترط qtyBase == qty × عامل
      // المستوى الحالي داخل المعاملة ذاتها، وبالأساسية العامل 1
      // كالقائم (qty = qtyBase).
      final factorAtEntry =
          r.line.qtyBase ~/ (r.line.qty ?? r.line.qtyBase);
      await db.customStatement(
        'INSERT INTO invoice_lines (invoice_id, item_id, unit_id, '
        'factor_at_entry, unit_level_id, qty, qty_base, '
        'unit_price_minor, discount_minor, '
        'tax_rate, tax_doc_minor, tax_base_minor, '
        'is_free, description, note, '
        'line_total_doc_minor, line_total_base_minor, uuid, '
        'created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          invoiceId,
          // س237 (المرحلة ج): السطر الحر بلا صنف — صفر توكيدياً
          // فالمجمعات تسري والخطة تتخطاه.
          r.line.isFree ? 0 : r.line.itemId,
          r.line.isFree ? 0 : r.line.unitId,
          factorAtEntry,
          r.line.unitLevelId,
          r.line.qty ?? r.line.qtyBase,
          r.line.qtyBase,
          r.line.unitPriceMinor,
          r.line.discountMinor,
          r.line.taxRate,
          // الموجة 6 الدفعة 3/ب (D-307): مبلغا ضريبة السطر لقطةً.
          r.taxDocMinor,
          r.taxBaseMinor,
          r.line.isFree ? 1 : 0,
          r.line.isFree ? (r.line.description ?? '') : null,
          r.line.note,
          r.netDocMinor,
          r.baseMinor,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
    await t_recordInvoiceEventTx(db, invoiceId: invoiceId, action: 'created');
    return invoiceId;
  });
}

/// س-51..س-59: ترحيل الفاتورة — المحرك الحاكم كاملاً في معاملة واحدة:
/// التحقق (بنية + زمن + مرجعية + اكتفاء) ثم رقم الفاتورة من تسلسل نوعها
/// (D-080 معروض) ثم حركات المخزون بلقطاتها ثم القيد المتوازن من دفتر
/// جهته بترقيمه المركزي ثم أرصدة المخزون وحركة الصندوق ثم حالة الفاتورة
/// ورقمها ثم حدث «posted» بلقطته — وأي رفض يتراجع كل شيء (07 §2.4).
///
/// خريطة الترحيل (05 §6/03 §4 حرفاً):
/// - شراء: 113 مدين بكل سطر (مرتبط بحركته) / الصندوق أو 211 دائن.
/// - بيع: الصندوق أو 112 مدين / 411 (بضاعة) و412 (خدمة) دائن + 51/113
///   بالتكلفة المتسلسلة لكل سطر بضاعة.
/// - مردود بيع: 42 مدين / الصندوق أو 112 دائن + 113 بلقطة الأصل / 51
///   بالمتوسط الجاري والفرق على 58 (م-25).
/// - مردود شراء: الصندوق أو 211 مدين / 113 بالقيمة الدفترية والفرق على
///   58 (س-05/D-067).
/// ترقيم رصيد المخزون التجميعي — الدلتا الموقعة الواحدة (F-042/س7/D-067):
/// بيان UPSERT الموحد نفسه الذي كان منسوخاً بثمانية مواضع حرفاً (مراجعة
/// النواة 2026-12-07: نقل وتنظيم حصراً بلا أي تغيير سلوك — الحاجز يفحص
/// كل خطوة كما هي، و`now` يمر بمعلمة فيلزم الطابع الزمني للحاضنة ذاتها).
Future<void> t_upsertStockBalance(DiqqahDatabase db, {
  required int itemId,
  required int warehouseId,
  required int qtyBaseDelta,
  required int valueMinorDelta,
  required int now,
}) async {
  await db.customStatement(
    'INSERT INTO stock_balances (item_id, warehouse_id, qty_base, '
    'total_value_minor, uuid, created_at, updated_at, is_deleted) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, 0) '
    'ON CONFLICT(item_id, warehouse_id) DO UPDATE SET '
    'qty_base = qty_base + excluded.qty_base, '
    'total_value_minor = total_value_minor + excluded.total_value_minor, '
    'updated_at = excluded.updated_at',
    [
      itemId,
      warehouseId,
      qtyBaseDelta,
      valueMinorDelta,
      const Uuid().v4(),
      now,
      now,
    ],
  );
}

Future<int> tPostInvoice(DiqqahDatabase db, int invoiceId) async {
  return db.transaction(() async {
    final inv = await v_invoiceRowTx(db, invoiceId);
    if (inv == null) {
      throw StateError('لا فاتورة بالمعرف $invoiceId');
    }
    if (inv.state != 'draft') {
      throw InvoiceValidationException([InvoiceStateNotDraft(inv.state)]);
    }
    final lineRows = await t_invoiceLinesTx(db, invoiceId);
    final draft = t_draftFromRows(db, inv, lineRows);
    // س102: فاتورة قيد الترحيل تُستثنى من حجزها القديم — الاعتماد يحرر
    // حجز المعلّقة إلى الخصم الفعلي فلا تعترضها مطالبتها السابقة.
    final errors = await t_collectInvoiceErrors(db, draft, forPosting: true,
        excludeReservationOfInvoiceId: invoiceId);
    if (errors.isNotEmpty) {
      throw InvoiceValidationException(errors);
    }
    final totals = computeInvoiceTotals(draft);
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(draft.dateText);

    final invoiceNumber = formatDocumentNumber(year,
        await v_advanceSequenceWithinTx(db, invoiceSequenceKind(draft.kind), year),
        counterWidth: await v_counterWidth(db, ));

    final journalCode = draft.kind.isSalesSide ? 'sales' : 'purchase';
    final journalId = await v_journalIdByCodeTx(db, journalCode);
    final moveSeqKind = moveSequenceKindForJournal(journalCode);

    // أرجل القيد المعتمدة بأكوادها (03 §4) — جولة واحدة معلنة الكود
    // بترتيب ثابت (نقل وتنظيم 2026-12-07: قراءات الدليل الثمانية
    // ذاتها بلا دمج — سلوك الرفض بالكود الناقص في موضعه).
    // الموجة 6 الدفعة 3/ب (D-314): الحساب الرئيسي الواحد «الضريبة
    // المستحقة» 215 تاسع الأرجل — يشترك بالأنواع الأربعة فيستدعى
    // دوماً وإن خلت الفاتورة من ضريبة (للسطر صفر — لا رجل له).
    final acc = await t_accountIdsByCodesTx(db, 
        ['113', '112', '211', '411', '412', '42', '51', '58',
         taxPayableAccountCode]);
    final acc113 = acc['113']!,
        acc112 = acc['112']!,
        acc211 = acc['211']!,
        acc411 = acc['411']!,
        acc412 = acc['412']!,
        acc42 = acc['42']!,
        acc51 = acc['51']!,
        acc58 = acc['58']!,
        acc215 = acc[taxPayableAccountCode]!;
    final box =
        draft.isCash ? (await v_cashBoxByIdTx(db, draft.cashBoxId!))! : null;

    final planErrors = <InvoiceValidationError>[];
    // س110 (D-190): خريطة تكاليف الخدمات المفككة لأسطر التجميعي —
    // تُقيد في فرع البيع أدناه 51 مديناً ضمن السطر المركب و211 دائناً.
    final serviceCostsByLine = <int, int>{};
    // س111: خريطة عكس تكلفة الخدمات المفككة بمردود التجميعي.
    final serviceRestoreByLine = <int, int>{};
    final plan = await t_planStockLines(db, draft, totals.lines, planErrors,
        excludeReservationOfInvoiceId: invoiceId,
        serviceCostsByLine: serviceCostsByLine,
        serviceRestoreByLine: serviceRestoreByLine);
    if (planErrors.isNotEmpty) {
      throw InvoiceValidationException(planErrors);
    }
    final goodsLineIndexes = <int>{for (final p in plan) p.lineIndex};

    // فرق 58 المجمّع: مردود البيع (الاستعادة − المتوسط الجاري) ومردود
    // الشراء (الائتمان − القيمة الدفترية) — الموجب يُدائن به والعكس
    // مدين به (03 §3: «العكس دائن به»).
    var diffMinor = 0;
    if (draft.kind == InvoiceKind.saleReturn) {
      for (final p in plan) {
        diffMinor += p.stockValueMinor - p.counterpartMinor;
      }
    } else if (draft.kind == InvoiceKind.purchaseReturn) {
      for (final p in plan) {
        diffMinor += totals.lines[p.lineIndex].baseMinor - p.stockValueMinor;
      }
    }

    // حركات المخزون أولاً (داخل المعاملة) لأخذ معرفاتها لربط أسطر 113
    // — وعلم «جاهز/فُكِّك» يحملته خطط التجميعي (F-034/الدفعة 28).
    final stockMoveIds = <int>[];
    final stockIn =
        draft.kind == InvoiceKind.purchase || draft.kind == InvoiceKind.saleReturn;
    for (final p in plan) {
      await db.customStatement(
        "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
        "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
        "ref_doc_type, ref_doc_id, move_detail, uuid, created_at, "
        "updated_at, is_deleted) "
        "VALUES (?, ?, ?, ?, ?, ?, 'posted', 'invoice', ?, ?, ?, ?, ?, 0)",
        [
          p.itemId,
          stockIn ? p.qtyBase : -p.qtyBase,
          stockIn ? null : draft.warehouseId,
          stockIn ? draft.warehouseId : null,
          p.stockValueMinor,
          roundHalfAwayFromZeroRatio(p.stockValueMinor, p.qtyBase),
          invoiceId,
          p.detail,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      stockMoveIds.add((await db.customSelect(
        'SELECT last_insert_rowid() AS id',
      ).getSingle()).data['id'] as int);
    }

    // أسطر القيد — لقطة العملة على أرجل المستند (F-122/D-082) وأرجل
    // التكلفة بالأساسية الخالصة
    final docCur = draft.currencyId;
    final fx = draft.fxRate;
    final moveLines = <MoveLineDraft>[];
    if (draft.kind == InvoiceKind.purchase) {
      for (var k = 0; k < plan.length; k++) {
        final p = plan[k];
        // ن-09 (س322): سطر 113 بشرط موجب كأخواته في البيع (2706)
        // والمردودين (2759/2835) — المدقق يجيز السعر صفر صراحة («والصفر
        // مشروع»)، فسطر هدية صافيه صفر كان يمر إنشاءً ثم يُرفض ترحيله
        // برسالة قيد غريبة (بلا جانب) تراجع الفاتورة كاملة. السلوك
        // الصحيح: الكمية تدخل المخزون بلا مقابل مالي — السطر القيدي
        // يُسقط لا الفاتورة.
        if (p.stockValueMinor > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc113,
            debitMinor: p.stockValueMinor,
            currencyId: docCur,
            amountMinor: totals.lines[p.lineIndex].netDocMinor,
            fxRate: fx,
            refStockMoveId: stockMoveIds[k],
          ));
        }
      }
      moveLines.add(MoveLineDraft(
        accountId: box != null ? box.accountId : acc211,
        creditMinor: totals.totalBaseMinor,
        partyId: box != null ? null : draft.partyId,
        currencyId: docCur,
        amountMinor: totals.totalDocMinor,
        fxRate: fx,
      ));
      // الموجة 6 الدفعة 3/ب (D-314): ضريبة الشراء مدينةً على الحساب
      // الرئيسي الواحد 215 (ضريبة المدخلات تقابل المستحقة) — والمورد
      // يُسدد الصافي+الضريبة فالرجل المقابلة (الصندوق/211) بالكامل
      // المستحق — و113 بلا ضريبة (التكلفة صافية — عرف الصناعة).
      if (totals.taxBaseMinor > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc215,
          debitMinor: totals.taxBaseMinor,
          currencyId: docCur,
          amountMinor: totals.taxDocMinor,
          fxRate: fx,
        ));
      }
    } else if (draft.kind == InvoiceKind.sale) {
      moveLines.add(MoveLineDraft(
        accountId: box != null ? box.accountId : acc112,
        debitMinor: totals.totalBaseMinor,
        partyId: box != null ? null : draft.partyId,
        currencyId: docCur,
        amountMinor: totals.totalDocMinor,
        fxRate: fx,
      ));
      var goodsDoc = 0, goodsBase = 0, servDoc = 0, servBase = 0;
      for (var i = 0; i < totals.lines.length; i++) {
        final r = totals.lines[i];
        if (goodsLineIndexes.contains(i)) {
          goodsDoc += r.netDocMinor;
          goodsBase += r.baseMinor;
        } else {
          servDoc += r.netDocMinor;
          servBase += r.baseMinor;
        }
      }
      if (goodsBase > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc411,
          creditMinor: goodsBase,
          currencyId: docCur,
          amountMinor: goodsDoc,
          fxRate: fx,
        ));
      }
      if (servBase > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc412,
          creditMinor: servBase,
          currencyId: docCur,
          amountMinor: servDoc,
          fxRate: fx,
        ));
      }
      // الموجة 6 الدفعة 3/ب (D-314): ضريبة البيع دائنةً على الحساب
      // الرئيسي الواحد 215 («الضريبة المستحقة» التزاماً — تُقيد بحسابها
      // الخاص لا تختلط بالإيراد) — والإيراد صافي الضريبة والطرف يدين
      // بالإجمالي المستحق (الصافي + الضريبة).
      if (totals.taxBaseMinor > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc215,
          creditMinor: totals.taxBaseMinor,
          currencyId: docCur,
          amountMinor: totals.taxDocMinor,
          fxRate: fx,
        ));
      }
      // سطر التكلفة الواحد لكل سطر فاتورة (F-034: «سطر تكلفة واحد
      // بالمبلغ المركب»): البضاعة العادية خطة واحدة فلا تغيير، وسطر
      // التجميعي خططُه (الجاهز + مكونات الفكك) تُجمع في سطر 51 واحد —
      // و113 دائناً بحركة كل خطة مربوطة بها فمجموعها المركب حرفاً.
      final planByLine = <int, List<int>>{};
      for (var k = 0; k < plan.length; k++) {
        planByLine.putIfAbsent(plan[k].lineIndex, () => []).add(k);
      }
      // س110 (D-190): اتحاد أسطر التكلفة — خطط المخزون وأسطر الخدمات
      // المفككة (وصفة خدمات فقط لا خطة مخزنية لها — D-190 شاملها).
      final costLineIndexes = <int>{...planByLine.keys, ...serviceCostsByLine.keys};
      for (final li in costLineIndexes) {
        final ks = planByLine[li] ?? const <int>[];
        final lineInventory = ks.fold(0, (s, k) => s + plan[k].stockValueMinor);
        final lineService = serviceCostsByLine[li] ?? 0;
        // سطر التكلفة الواحد لكل سطر فاتورة (F-034: «سطر تكلفة واحد
        // بالمبلغ المركب») — والمركب صار حرفياً بالقيد (س110): الخروج
        // المخزني + تكلفة الخدمات المفككة (D-190) — و113 دائناً بحركة
        // كل خطة مربوطة بها فمجموعها المخزني حرفاً.
        final lineCost = lineInventory + lineService;
        if (lineCost > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc51,
            debitMinor: lineCost,
            currencyId: 1,
            amountMinor: lineCost,
          ));
        }
        for (final k in ks) {
          final p = plan[k];
          if (p.stockValueMinor > 0) {
            moveLines.add(MoveLineDraft(
              accountId: acc113,
              creditMinor: p.stockValueMinor,
              currencyId: 1,
              amountMinor: p.stockValueMinor,
              refStockMoveId: stockMoveIds[k],
            ));
          }
        }
        // D-190 (س110): نظير التكلفة الخدمية — 211 دائناً بلا طرف
        // (دائن الخدمة الخارجية — بذر الدليل 211 ولا طرف على الرجل)
        // والفراغ بند بيعي ضمن السعر فلا رجل له.
        if (lineService > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc211,
            creditMinor: lineService,
            currencyId: 1,
            amountMinor: lineService,
          ));
        }
      }
    } else if (draft.kind == InvoiceKind.saleReturn) {
      // الموجة 6 الدفعة 3/ب (D-307/D-314): مردود البيع يرد الإيراد
      // الصافي بلا ضريبة (42 بالصافي — المردود ليس وعاء ضريبة إنشاء)
      // وضريبته المردودة مدينةً على 215 (إنقاص المستحقة) — فالطرف
      // يسترد الإجمالي المستحق (الصافي + الضريبة) متوازناً حرفاً.
      moveLines.add(MoveLineDraft(
        accountId: acc42,
        debitMinor: totals.totalBaseMinor - totals.taxBaseMinor,
        currencyId: docCur,
        amountMinor: totals.totalDocMinor - totals.taxDocMinor,
        fxRate: fx,
      ));
      if (totals.taxBaseMinor > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc215,
          debitMinor: totals.taxBaseMinor,
          currencyId: docCur,
          amountMinor: totals.taxDocMinor,
          fxRate: fx,
        ));
      }
      moveLines.add(MoveLineDraft(
        accountId: box != null ? box.accountId : acc112,
        creditMinor: totals.totalBaseMinor,
        partyId: box != null ? null : draft.partyId,
        currencyId: docCur,
        amountMinor: totals.totalDocMinor,
        fxRate: fx,
      ));
      for (var k = 0; k < plan.length; k++) {
        final p = plan[k];
        if (p.stockValueMinor > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc113,
            debitMinor: p.stockValueMinor,
            currencyId: 1,
            amountMinor: p.stockValueMinor,
            refStockMoveId: stockMoveIds[k],
          ));
        }
        if (p.counterpartMinor > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc51,
            creditMinor: p.counterpartMinor,
            currencyId: 1,
            amountMinor: p.counterpartMinor,
          ));
        }
      }
      if (diffMinor > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc58,
          creditMinor: diffMinor,
          currencyId: 1,
          amountMinor: diffMinor,
        ));
      } else if (diffMinor < 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc58,
          debitMinor: -diffMinor,
          currencyId: 1,
          amountMinor: -diffMinor,
        ));
      }
      // س111: عكس تكلفة الخدمات المفككة عن مردود التجميعي — 211 مديناً
      // (إنقاص دائن الخدمة الخارجية) و51 دائناً (إنقاص المصروف) —
      // من رجل الأصل 211 حصراً فلا إعادة حساب ولا فجوة.
      for (final rev in serviceRestoreByLine.values) {
        if (rev > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc211,
            debitMinor: rev,
            currencyId: 1,
            amountMinor: rev,
          ));
          moveLines.add(MoveLineDraft(
            accountId: acc51,
            creditMinor: rev,
            currencyId: 1,
            amountMinor: rev,
          ));
        }
      }
    } else {
      // مردود الشراء
      moveLines.add(MoveLineDraft(
        accountId: box != null ? box.accountId : acc211,
        debitMinor: totals.totalBaseMinor,
        partyId: box != null ? null : draft.partyId,
        currencyId: docCur,
        amountMinor: totals.totalDocMinor,
        fxRate: fx,
      ));
      // الموجة 6 الدفعة 3/ب (D-314): ضريبة المردود دائنةً على 215
      // (عكس المدخلات التي دُفعت) — والمورد يرد الإجمالي المستحق
      // (الصافي + الضريبة) و113 يخرج بلا ضريبة.
      if (totals.taxBaseMinor > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc215,
          creditMinor: totals.taxBaseMinor,
          currencyId: docCur,
          amountMinor: totals.taxDocMinor,
          fxRate: fx,
        ));
      }
      for (var k = 0; k < plan.length; k++) {
        final p = plan[k];
        if (p.stockValueMinor > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc113,
            creditMinor: p.stockValueMinor,
            currencyId: 1,
            amountMinor: p.stockValueMinor,
            refStockMoveId: stockMoveIds[k],
          ));
        }
      }
      if (diffMinor > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc58,
          creditMinor: diffMinor,
          currencyId: 1,
          amountMinor: diffMinor,
        ));
      } else if (diffMinor < 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc58,
          debitMinor: -diffMinor,
          currencyId: 1,
          amountMinor: -diffMinor,
        ));
      }
    }

    final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: draft.dateText,
      narration: draft.narration ?? draft.kind.label,
      refDocType: 'invoice',
      refDocId: invoiceId,
      lines: moveLines,
    ));
    await v_postMoveWithinTx(db, moveId, sequenceKind: moveSeqKind);

    // أرصدة المخزون — دلتا كل سطر على حدة بالترتيب فالحاجز يفحص كل خطوة
    for (final p in plan) {
      await t_upsertStockBalance(db, 
        itemId: p.itemId,
        warehouseId: draft.warehouseId!,
        qtyBaseDelta: stockIn ? p.qtyBase : -p.qtyBase,
        valueMinorDelta: stockIn ? p.stockValueMinor : -p.stockValueMinor,
        now: now,
      );
    }

    // حركة الصندوق للنقدي بمصدرها (05 §4.2): البيع ومردود الشراء داخل
    // والشراء ومردود البيع خارج
    if (box != null) {
      final cashIn = draft.kind == InvoiceKind.sale ||
          draft.kind == InvoiceKind.purchaseReturn;
      await db.customStatement(
        "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
        "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
        "uuid, created_at, updated_at, is_deleted) "
        "VALUES (?, ?, ?, ?, ?, 'invoice', ?, NULL, ?, ?, ?, 0)",
        [
          box.id,
          cashIn ? 'in' : 'out',
          totals.totalDocMinor,
          totals.totalBaseMinor,
          draft.fxRate,
          invoiceId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }

    // أسطر الفاتورة بمجاميعها النهائية — قبل تغيير الحالة كي لا يجمد
    // المُشغِّل تحديثها (نمط الحواجز: الترتيب جزء من الصحة)
    for (var i = 0; i < totals.lines.length; i++) {
      await db.customStatement(
        'UPDATE invoice_lines SET line_total_doc_minor = ?, '
        'line_total_base_minor = ?, tax_doc_minor = ?, '
        'tax_base_minor = ?, updated_at = ? WHERE id = ?',
        [
          totals.lines[i].netDocMinor,
          totals.lines[i].baseMinor,
          // الموجة 6 الدفعة 3/ب (D-307): لقطة ضريبة السطر النهائية.
          totals.lines[i].taxDocMinor,
          totals.lines[i].taxBaseMinor,
          now,
          lineRows[i].id,
        ],
      );
    }

    // حالة الفاتورة ورقمها وقيدُها — النقدية «مدفوعة» فوراً (س-03/س-06)
    // والمردودات والآجل «مرحّلة»
    final newState = draft.isCash && !draft.kind.isReturn ? 'paid' : 'posted';
    await db.customStatement(
      'UPDATE invoices SET state = ?, number = ?, move_id = ?, '
      'subtotal_doc_minor = ?, discount_doc_minor = ?, '
      'tax_doc_minor = ?, tax_base_minor = ?, '
      'total_doc_minor = ?, '
      'total_base_minor = ?, updated_at = ? WHERE id = ?',
      [
        newState,
        invoiceNumber,
        moveId,
        totals.subtotalDocMinor,
        totals.discountDocMinor,
        // الموجة 6 الدفعة 3/ب (D-314): لقطة ضريبة المستند بجملته مع
        // الإجمالي المستحق (الصافي + الضريبة).
        totals.taxDocMinor,
        totals.taxBaseMinor,
        totals.totalDocMinor,
        totals.totalBaseMinor,
        now,
        invoiceId,
      ],
    );
    await t_recordInvoiceEventTx(db, invoiceId: invoiceId, action: 'posted');
    return invoiceId;
  });
}

/// س-59: حذف مسودة فاتورة — المسودة حصراً وباللقطة الكاملة في سجل
/// الأحداث (السجل يوثق حتى إلغاء المسودات — نمط القيود المعتمد)،
/// والمرحّلة مستحيلة الحذف حرساً هنا ومشغلاً في القاعدة.
Future<void> tDeleteInvoiceDraft(DiqqahDatabase db, int invoiceId) async {
  return db.transaction(() async {
    final inv = await v_invoiceRowTx(db, invoiceId);
    if (inv == null) return;
    if (inv.state != 'draft') {
      throw InvoiceValidationException([InvoiceStateNotDraft(inv.state)]);
    }
    final snapshot = await t_invoiceSnapshotTx(db, invoiceId);
    await db.customStatement(
      'DELETE FROM invoice_lines WHERE invoice_id = ?',
      [invoiceId],
    );
    await db.customStatement('DELETE FROM invoices WHERE id = ?', [invoiceId]);
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: DateTime.now().millisecondsSinceEpoch,
        deviceId: await db.deviceId(),
        entityType: 'invoice',
        entityId: Value(invoiceId),
        action: 'draft_deleted',
        payload: await db.sealLogText(snapshot),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

Future<List<InvoiceLineDocument>> tInvoiceLines(DiqqahDatabase db, int invoiceId) =>
    t_invoiceLinesTx(db, invoiceId);

/// تسجيل تقديم مسودة فاتورة للاعتماد بهوية المانِح — المسودة حصراً
/// (المرحّلة لا تُقدَّم)، والفاتورة الغائبة برسالته. الحدث تدقيقٌ لا
/// شرط ترحيل: المحرك (postInvoice) يتحقق بحالته لا بحدثه.
Future<void> tRecordInvoiceSubmission(DiqqahDatabase db, 
  int invoiceId, {
  required int userId,
  required String userName,
  required String roleName,
}) async {
  return db.transaction(() async {
    final inv = await v_invoiceRowTx(db, invoiceId);
    if (inv == null) {
      throw StateError('لا فاتورة بالمعرف $invoiceId');
    }
    if (inv.state != 'draft') {
      throw InvoiceValidationException([InvoiceStateNotDraft(inv.state)]);
    }
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: DateTime.now().millisecondsSinceEpoch,
        deviceId: await db.deviceId(),
        entityType: 'invoice',
        entityId: Value(invoiceId),
        userId: Value(userId),
        action: 'submitted_for_approval',
        payload: await db.sealLogText(jsonEncode(<String, Object?>{
          'by_user_id': userId,
          'by_user_name': userName,
          'by_role_name': roleName,
        })),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

/// آخر تقديم معلق لفاتورة — من أحداثها بالأحدث فوزاً، والغائب null
/// (مسودة قديمة سبقت الدفعة أو مسودة صاحب صلاحية لا يعلّق).
Future<InvoiceSubmissionInfo?> tInvoiceSubmissionOf(DiqqahDatabase db, int invoiceId) async {
  final rows = await db.customSelect(
    "SELECT user_id, payload, event_at FROM events "
    "WHERE entity_type = 'invoice' AND entity_id = ? "
    "AND action = 'submitted_for_approval' "
    'ORDER BY event_at DESC, id DESC LIMIT 1',
    variables: [Variable.withInt(invoiceId)],
  ).get();
  if (rows.isEmpty) return null;
  final r = rows.single;
  final payload =
      jsonDecode(await db.openLogText(r.data['payload'] as String))
          as Map<String, dynamic>;
  return InvoiceSubmissionInfo(
    invoiceId: invoiceId,
    userId: (payload['by_user_id'] as num).toInt(),
    userName: (payload['by_user_name'] as String?) ?? '',
    roleName: (payload['by_role_name'] as String?) ?? '',
    submittedAtMs: r.data['event_at'] as int,
  );
}

/// ── س102 ثم س164: خريطة الحجز — كميات مسودات البيع المحجوزة لكل صنف ──
/// مجموع كميات أسطر بيع المسودات الحيّة بلا الخدمات (لا مخزون لها —
/// س-08) وبلا المحذوف من الفواتير والأسطر. بنقاط المالك س164 صار
/// الحجز بتابع المسودة لا «التعليق»: التعليق ألغى وكل مسودة بيع
/// تحجز بالإعداد المعتمد من كانت المعلقات وحدها — فالشرط حدثُ التقديم
/// (submitted_for_approval) أُسقط من القراءة والهوية بهوية المنشئ
/// باقية للتدقيق والفصل (invoiceSubmissionOf) لا للحجز. قراءة خالصة
/// تُحسب لحظة النداء لا حالة مخزنة: الترحيل يُخرجها (حالتها لم تعد
/// draft) والحذف يُخرجها (is_deleted) فلا حجز يتيم يُنسى — ولا عمود
/// جديد ولا مخطط.
///
/// و[excludeInvoiceId] يستثني فاتورة قيد الترحيل حتى لا يحجزها حجزُها
/// القديم ضدّ ترحيلها — حجزها لحظة الترحيل يتحرك خصماً فعلياً
/// بالمحرك (postInvoice) لا حساباً معلقاً.
Future<Map<int, int>> tHeldSaleReservationsByItem(DiqqahDatabase db, {
  required int warehouseId,
  int? excludeInvoiceId,
}) async {
  final rows = await db.customSelect(
    'SELECT il.item_id AS item_id, SUM(il.qty_base) AS qty '
    'FROM invoice_lines il '
    'JOIN invoices inv ON inv.id = il.invoice_id '
    'JOIN items it ON it.id = il.item_id '
    "WHERE inv.kind = 'sale' AND inv.state = 'draft' "
    'AND inv.is_deleted = 0 AND il.is_deleted = 0 '
    'AND inv.warehouse_id = ?1 '
    "AND it.kind <> 'service' "
    'AND (?2 IS NULL OR inv.id <> ?2) '
    'GROUP BY il.item_id',
    variables: [
      Variable.withInt(warehouseId),
      Variable(excludeInvoiceId),
    ],
  ).get();
  return {
    for (final r in rows)
      r.data['item_id'] as int: r.data['qty'] as int? ?? 0,
  };
}

/// ن-35 (س323): المتاح الموحد — الرصيد الخام ناقص محجوز مسودات البيع
/// (س102 بالإعداد المعتمد heldInvoicesReserveQty) — يُخصم اليوم في كل
/// مسار خروج لا البيع حده (كلود 30/SD-1/ST-1/AS-1/FU-3): إذن الإخراج
/// والتحويل وسحب مكونات التجميع، فبضاعة محجوزة لمسودة بيع لا
/// يُتاح ابتلاعها بمستند يفشل فاتورتها لاحقاً بنقص. والمتاح المعلن
/// لا يكون سالباً (عرف س165: الإفراط حجزٌ لا بيع).
Future<(int availableQty, int onHandQty)> t_availableQtyTx(
  DiqqahDatabase db, {
  required int itemId,
  required int warehouseId,

  /// خريطة الحجز المقروءة مسبقاً لمستند كامل (تفادي N+1) — وnull
  /// يقرأها هنا من القاعدة بالإعداد الحاكم.
  Map<int, int>? reservations,
}) async {
  final (qty, _) = await t_stockBalanceTx(db, itemId, warehouseId);
  var reservedOut = reservations?[itemId] ?? 0;
  if (reservations == null && await db.heldInvoicesReserveQty()) {
    final map =
        await tHeldSaleReservationsByItem(db, warehouseId: warehouseId);
    reservedOut = map[itemId] ?? 0;
  }
  // سادساً (س325): تصفية س165 (المتاح المعلن لا يكون سالباً) بالعقد
  // النقي — كانت باليد هنا.
  final available =
      declaredAvailableQty(onHandQty: qty, reservedQty: reservedOut);
  return (available, qty);
}

/// ن-35 (س323): خريطة الحجز لمستند كامل — تُقرأ مرة واحدة فيصدق
/// الفحص المتسلسل كله عليها (نمط س102 نفسه بمساراته الجديدة).
Future<Map<int, int>> tHeldSaleReservationsMapFor(DiqqahDatabase db,
    {required int warehouseId}) async {
  if (!await db.heldInvoicesReserveQty()) return const {};
  return tHeldSaleReservationsByItem(db, warehouseId: warehouseId);
}

/// ن-50 (س323 — مؤكد تشغيلياً بم0): كلفة الوحدة بلا متوسط (رصيد
/// صفري) = سعر الشراء المسجل بعملة سعر الصنف محوَّلاً بالوحدة
/// الأساسية بآخر سعر صرف معروف للعملة — لا خاماً بوحدتها الصغرى
/// (10.50 دولار كانت تُقيَّم 1050 ليرةً فيتلوث المتوسط المرجح
/// اللاحق — كلود 32/SD-4/SC-3). والعملة الأجنبية بلا سعر معروف
/// لا تُقيَّن خاماً — صفر صادق لا تلف صامت.
Future<int> t_zeroBalanceUnitCostBaseTx(
    DiqqahDatabase db, Map<String, Object?>? item) async {
  final purchase = (item?['purchase_price_minor'] as int?) ?? 0;
  if (purchase <= 0) return 0;
  final priceCurrencyId = (item?['price_currency_id'] as int?) ?? 1;
  if (priceCurrencyId == 1) return purchase;
  final rate = await db.latestExchangeRate(priceCurrencyId);
  if (rate == null) return 0;
  return convertToBaseMinor(purchase, rate.rateToBase);
}

/// س-137/D-131: تحديد/إزالة تحديد مربع «مستلم» على سطر — يحفظ فوراً
/// بقاعدة البيانات على المرحّلة كما على المسودة، والسطر الغائب
/// برسالته (لا صمت على معرف فاسد).
Future<void> tSetInvoiceLineDelivered(DiqqahDatabase db, 
  int lineId, {
  required bool delivered,
}) async {
  final existing = await db.customSelect(
    'SELECT id FROM invoice_lines WHERE id = ?',
    variables: [Variable.withInt(lineId)],
  ).get();
  if (existing.isEmpty) {
    throw StateError('لا سطر فاتورة بالمعرف $lineId');
  }
  await db.customStatement(
    'UPDATE invoice_lines SET delivered = ?, updated_at = ? WHERE id = ?',
    [delivered ? 1 : 0, DateTime.now().millisecondsSinceEpoch, lineId],
  );
  // س486 (DV-1/HP-2): حدث التسليم بهوية مسلّمه — كان التبديل يمر بلا أثر
  // فلا يُعلم من سُلِّم على يده (نمط أحداث النظام القائمة).
  await db.recordSystemEvent(
    'invoice_line_delivered',
    payload: <String, Object?>{
      'line_id': lineId,
      'delivered': delivered,
    },
  );
}

/// س-138/D-132: تعيين المورد المسؤول على السطر — اختيار المالك يُخزَّن
/// كما هو (ولا تخمين لحظة العرض)، والسطر الغائب برسالته.
Future<void> tSetInvoiceLineSupplier(DiqqahDatabase db, 
  int lineId, {
  required int? supplierPartyId,
}) async {
  final existing = await db.customSelect(
    'SELECT id FROM invoice_lines WHERE id = ?',
    variables: [Variable.withInt(lineId)],
  ).get();
  if (existing.isEmpty) {
    throw StateError('لا سطر فاتورة بالمعرف $lineId');
  }
  await db.customStatement(
    'UPDATE invoice_lines SET supplier_party_id = ?, updated_at = ? '
    'WHERE id = ?',
    [supplierPartyId, DateTime.now().millisecondsSinceEpoch, lineId],
  );
}

/// س-153/D-151 (دفعة 15): خانة «ملاحظة التسليم» القصيرة على السطر —
/// تُحرَّر من شاشة «متابعة التسليم» على السطر غير المستلم (س-139)
/// وتظهر في شاشة المتابعة والمطبوع بلفظ بوابة دفعة (12) §3. علم عمل
/// لا محاسبة نمط D-131: الحرس يجمّد المال والبنية حصراً فالملاحظة
/// تُحدّث على المرحّلة بلا فك إقفال — والسطر الغائب برسالته،
/// والفراغ (نص فارغ أو null) يمحو الملاحظة ولا يخزّن فارغاً.
Future<void> tSetInvoiceLineDeliveryNote(DiqqahDatabase db, 
  int lineId, {
  required String? note,
}) async {
  final existing = await db.customSelect(
    'SELECT id FROM invoice_lines WHERE id = ?',
    variables: [Variable.withInt(lineId)],
  ).get();
  if (existing.isEmpty) {
    throw StateError('لا سطر فاتورة بالمعرف $lineId');
  }
  final trimmed = note?.trim();
  await db.customStatement(
    'UPDATE invoice_lines SET delivery_note = ?, updated_at = ? WHERE id = ?',
    [
      (trimmed == null || trimmed.isEmpty) ? null : trimmed,
      DateTime.now().millisecondsSinceEpoch,
      lineId,
    ],
  );
}

/// س-138/D-132: اقتراح المورد — آخر فاتورة شراء مرحّلة فيها الصنف
/// فطرفها هو المقترح، وبلا شراء سابق null (فيُدخل يدوياً بلفظ
/// اختيار المالك «٢. أ»).
Future<int?> tLatestSupplierPartyIdForItem(DiqqahDatabase db, int itemId) async {
  final rows = await db.customSelect(
    'SELECT inv.party_id AS party_id '
    'FROM invoice_lines il '
    'JOIN invoices inv ON inv.id = il.invoice_id '
    "WHERE il.item_id = ?1 AND inv.kind = 'purchase' "
    "AND inv.state <> 'draft' AND inv.is_deleted = 0 "
    'AND il.is_deleted = 0 AND inv.party_id IS NOT NULL '
    'ORDER BY inv.invoice_date DESC, inv.id DESC LIMIT 1',
    variables: [Variable.withInt(itemId)],
  ).get();
  if (rows.isEmpty) return null;
  return rows.first.data['party_id'] as int?;
}

/// س-139/D-133: قارئة سطور البيع غير المستلمة — من المرحّل حصراً
/// (المسودة ليست بيعاً واقعياً بعد)، والمردودات ليست تسليم زبون فلا
/// تدخل، والأقدم أولاً بلفظ البوابة، والقراءة خالصة بلا جداول جديدة
/// (D-089 روحاً).
Future<List<UndeliveredLineRow>> tUndeliveredSaleLinesReport(DiqqahDatabase db, ) async {
  final rows = await db.customSelect(
    'SELECT il.id AS line_id, inv.id AS invoice_id, inv.kind AS kind, '
    'inv.number AS number, inv.invoice_date AS invoice_date, '
    'il.item_id AS item_id, i.sku AS sku, i.name AS item_name, '
    'il.qty_base AS qty_base, p.name AS party_name, '
    'il.supplier_party_id AS supplier_party_id, sp.name AS supplier_name, '
    // س-148/D-138: اسم وحدة السطر لتجميع الكميات «بالواحدة».
    // س-153/D-151: خانة «ملاحظة التسليم» مع صف المتابعة.
    'u.name AS unit_name, il.delivery_note AS delivery_note '
    'FROM invoice_lines il '
    'JOIN invoices inv ON inv.id = il.invoice_id '
    'LEFT JOIN items i ON i.id = il.item_id '
    'JOIN units u ON u.id = il.unit_id '
    'LEFT JOIN parties p ON p.id = inv.party_id '
    'LEFT JOIN parties sp ON sp.id = il.supplier_party_id '
    "WHERE inv.kind = 'sale' AND inv.state <> 'draft' "
    'AND inv.is_deleted = 0 AND il.is_deleted = 0 '
    // س486 (DV-1/HP-3): الخدمة لا تُسلَّم — فلها وجهها الحسابي وحده
    // فإخراجها من متابعة التسليم صدقٌ لا حذف بيانات.
    "AND (i.kind IS NULL OR i.kind <> 'service') "
    'AND il.delivered = 0 '
    'ORDER BY inv.invoice_date ASC, il.id ASC',
  ).get();
  return [
    for (final r in rows)
      UndeliveredLineRow(
        lineId: r.data['line_id'] as int,
        invoiceId: r.data['invoice_id'] as int,
        invoiceKind: r.data['kind'] as String,
        invoiceNumber: r.data['number'] as String,
        invoiceDate: r.data['invoice_date'] as String,
        itemId: r.data['item_id'] as int,
        itemSku: r.data['sku'] as String,
        itemName: r.data['item_name'] as String,
        qtyBase: r.data['qty_base'] as int,
        partyName: r.data['party_name'] as String?,
        supplierPartyId: r.data['supplier_party_id'] as int?,
        supplierName: r.data['supplier_name'] as String?,
        unitName: r.data['unit_name'] as String,
        deliveryNote: r.data['delivery_note'] as String?,
      ),
  ];
}

/// رصيد صنف في مستودعه (كمية، قيمة إجمالية — D-067) للقراءة والفحص.
Future<(int, int)> tStockBalanceOf(DiqqahDatabase db, {
  required int itemId,
  required int warehouseId,
}) =>
    t_stockBalanceTx(db, itemId, warehouseId);

/// كميات الأصناف المتاحة في مستودع واحد — خريطة (صنف ← كمية) للقراءة
/// الخالصة من stock_balances حصراً (D-106، دفعة 8 س39): عرض المتاح في
/// قائمة اختيار الأصناف بالفاتورة (س-108) — قراءة لا جداول تجميع ولا
/// أرقام مخزنة، والمستودع غير الموجود بالخريطة متاحه صفر.
Future<Map<int, int>> tStockQuantitiesByItem(DiqqahDatabase db, {required int warehouseId}) async {
  final rows = await db.customSelect(
    'SELECT item_id, SUM(qty_base) AS qty FROM stock_balances '
    'WHERE warehouse_id = ? GROUP BY item_id',
    variables: [Variable.withInt(warehouseId)],
  ).get();
  return {
    for (final r in rows)
      r.data['item_id'] as int: r.data['qty'] as int? ?? 0,
  };
}

/// أقدم تاريخ مستند مرحّل (فواتير وسندات) — قراءة عرض خالصة (س-118/D-113
/// دفعة 9): افتراضيات المدى في التقارير — «من» أول السنة الحالية أو أول
/// مستند أيهما أحدث (بلفظ المالك «تاريخ أول المدة المحدد إن لم يكن هو
/// بداية العام»). المسودات خارجها (التقارير لا تراها أصلاً)، ولا مستندات
/// فالعدم null ويقع الافتراض على أول السنة.
Future<String?> tEarliestDocumentDate(DiqqahDatabase db, ) async {
  final rows = await db.customSelect(
    "SELECT MIN(d) AS d FROM ("
    "SELECT MIN(invoice_date) AS d FROM invoices "
    "WHERE is_deleted = 0 AND state <> 'draft' "
    "UNION ALL "
    "SELECT MIN(voucher_date) AS d FROM vouchers "
    "WHERE is_deleted = 0 AND state <> 'draft')",
  ).get();
  return rows.first.data['d'] as String?;
}

/// إنشاء مستودع جديد (س-18 مركز الرفض: الاسم فريد بغير فارغ — نمط
/// الصناديق). بلا حساب ورقي: المخزون حساب 113 موحداً على الشركة.
Future<int> tWarehouseCreate(DiqqahDatabase db, {required String name}) async {
  final err = warehouseNameError(name);
  if (err != null) throw StateError(err);
  final trimmed = name.trim();
  final dup = await db.customSelect(
    'SELECT id FROM warehouses WHERE name = ? AND is_deleted = 0',
    variables: [Variable.withString(trimmed)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم المستودع «$trimmed» مستخدم سلفاً — '
        'وأسماء المستودعات فريدة');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.customStatement(
    'INSERT INTO warehouses (name, is_active, uuid, created_at, '
    'updated_at, is_deleted) VALUES (?, 1, ?, ?, ?, 0)',
    [trimmed, const Uuid().v4(), now, now],
  );
  return (await db.customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
}

/// إعادة تسمية مستودع قائم — الاسم الذاتي يمر (الاستثناء الذاتي نمط
/// D-153) والغير مكرر يقبل فلا يُحبس تعديل مستودع قديم باسمه نفسه.
Future<void> tWarehouseRename(DiqqahDatabase db, {
  required int id,
  required String name,
}) async {
  final err = warehouseNameError(name);
  if (err != null) throw StateError(err);
  final trimmed = name.trim();
  final row = await t_warehouseByIdTx(db, id);
  if (row == null) throw StateError('لا مستودع بالمعرف $id');
  final dup = await db.customSelect(
    'SELECT id FROM warehouses WHERE name = ? AND is_deleted = 0 '
    'AND id <> ?',
    variables: [Variable.withString(trimmed), Variable.withInt(id)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم المستودع «$trimmed» مستخدم سلفاً — '
        'وأسماء المستودعات فريدة');
  }
  await db.customStatement(
    'UPDATE warehouses SET name = ?, updated_at = ? WHERE id = ?',
    [trimmed, DateTime.now().millisecondsSinceEpoch, id],
  );
}

/// تعطيل/تفعيل مستودع — بلا حذف أبداً (المرجع المحاسبي المرتبط
/// بحركات لا يُحذف). الحراسة على التعطيل حصراً بنمط الصناديق
/// (03 §6-3): لا يُعطَّل آخر مستودع نشط (يبقى باب الإدخال مغلقاً
/// وإلا رحلت كل فاتورة بلا مستودع) ولا مستودع برصيد قائم — يُفرَّغ
/// أولاً بالتحويل أو تسوية الجرد. الأرصدة باقية مهما فعلت.
Future<void> tWarehouseSetActive(DiqqahDatabase db, {
  required int id,
  required bool active,
}) async {
  final row = await t_warehouseByIdTx(db, id);
  if (row == null) throw StateError('لا مستودع بالمعرف $id');
  if (!active && row.isActive) {
    final activeCount = (await db.customSelect(
      'SELECT COUNT(*) AS c FROM warehouses '
      'WHERE is_active = 1 AND is_deleted = 0',
    ).getSingle()).data['c'] as int;
    if (activeCount <= 1) {
      throw StateError('المستودع «${row.name}» آخر مستودع نشط — '
          'لا يُعطَّل حتى يُنشأ مستودع آخر');
    }
    final bal = await db.customSelect(
      'SELECT qty_base FROM stock_balances '
      'WHERE warehouse_id = ? AND (qty_base <> 0 OR total_value_minor <> 0) '
      'LIMIT 1',
      variables: [Variable.withInt(id)],
    ).get();
    if (bal.isNotEmpty) {
      throw StateError('المستودع «${row.name}» برصيد قائم — تعطيله غير '
          'آمن (نمط 03 §6-3): يُفرَّغ أولاً بالتحويل أو تسوية الجرد');
    }
    // س486 (WH-1): جلسة جرد جارية على المستودع — تعطيله يحبسها (ترحيلها
    // يرفضه حارس المستودع المعطل) فتُحسم أولاً: ترحيل أو إلغاء.
    final openCount = await db.customSelect(
      "SELECT COUNT(*) AS c FROM stock_counts "
      "WHERE warehouse_id = ? AND state = 'open' AND is_deleted = 0",
      variables: [Variable.withInt(id)],
    ).getSingle();
    final openCountSessions = openCount.data['c'] as int;
    if (openCountSessions > 0) {
      throw StateError('المستودع «${row.name}» عليه $openCountSessions '
          'جلسة جرد جارية — حُسمت أولاً (ترحيلاً أو إلغاءً) قبل تعطيله: '
          'تعطيله يحبس الجلسة بلا طريق');
    }
  }
  await db.customStatement(
    'UPDATE warehouses SET is_active = ?, updated_at = ? WHERE id = ?',
    [active ? 1 : 0, DateTime.now().millisecondsSinceEpoch, id],
  );
}

/// التحويل بين مستودعين (س-18/F-045): مستند يُنشأ مرحّلاً بلا مسودة،
/// وحركتا مخزون متقابلتان بلا قيد محاسبي (05 §6)، والقيمة تنتقل كما
/// هي بالمتوسط الجاري المتسلسل للمصدر (D-067) فلا فروق تكلفة ولا
/// غبار تقريب (الخروج بكل الكمية يمتص القيمة كلها)، ورقم من التسلسل
/// السنوي داخل المعاملة ذاتها (07 §1.9)، وحدث «posted» بلقطة الصف
/// الكاملة في المعاملة نفسها (07 §2.3). لا فحص فترة: لا قيد بذاك
/// التاريخ أصلاً وأرصدته حالية دائماً لا تاريخية.
Future<int> tStockTransferPost(DiqqahDatabase db, StockTransferDraft draft) async {
  final structural =
      validateStockTransferStructure(draft);
  if (structural.isNotEmpty) {
    throw StockTransferValidationException(structural);
  }
  return db.transaction(() => t_stockTransferPostWithinTx(db, draft));
}

  /// ن-75 (س358): الشطر الداخلي لترحيل التحويل — داخل معاملة قائمة
  /// حصراً: عكس التحويل يمر به داخل معاملته الواحدة فلا مسار كتابة
  /// ثانٍ ولا عكس بلا حراسه (روح س141 لإذن الإدخال — 07 §1.1).
Future<int> t_stockTransferPostWithinTx(DiqqahDatabase db, StockTransferDraft draft) async {
    final errors = await t_collectStockTransferErrors(db, draft);
    if (errors.isNotEmpty) {
      throw StockTransferValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(draft.dateText);
    final number = formatDocumentNumber(year,
        await v_advanceSequenceWithinTx(db, 'stock_transfer', year),
        counterWidth: await v_counterWidth(db, ));
    await db.customStatement(
      "INSERT INTO stock_transfers (number, transfer_date, "
      "from_warehouse_id, to_warehouse_id, narration, state, uuid, "
      "created_at, updated_at, is_deleted) "
      "VALUES (?, ?, ?, ?, ?, 'posted', ?, ?, ?, 0)",
      [
        number,
        draft.dateText,
        draft.fromWarehouseId,
        draft.toWarehouseId,
        draft.narration,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final transferId = (await db.customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).data['id'] as int;
    for (final line in draft.lines) {
      final (qty, value) =
          await t_stockBalanceTx(db, line.itemId, draft.fromWarehouseId);
      final exitValue = wacExitValue(value, qty, line.qtyBase);
      final unitCost = roundHalfAwayFromZeroRatio(exitValue, line.qtyBase);
      await db.customStatement(
        'INSERT INTO stock_transfer_lines (transfer_id, item_id, '
        'qty_base, unit_level_id, qty_doc, factor_at_entry, '
        'unit_cost_base_minor, value_base_minor, uuid, '
        'created_at, updated_at, is_deleted) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          transferId,
          line.itemId,
          line.qtyBase,
          line.unitLevelId,
          line.qtyDoc,
          line.factorAtEntry,
          unitCost,
          exitValue,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      // حركتا المخزون المتقابلتان — الخروج سالب الإشارة بنمط الفواتير
      // (05 §117: qty_base موجب/سالب بالاتفاقية) والمرجعية «stock_transfer».
      for (final entry in [
        (-line.qtyBase, draft.fromWarehouseId, null),
        (line.qtyBase, null, draft.toWarehouseId),
      ]) {
        await db.customStatement(
          'INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, '
          'to_warehouse_id, value_base_minor, unit_cost_base_minor, '
          "state, ref_doc_type, ref_doc_id, uuid, created_at, "
          "updated_at, is_deleted) "
          "VALUES (?, ?, ?, ?, ?, ?, 'posted', 'stock_transfer', "
          '?, ?, ?, ?, 0)',
          [
            line.itemId,
            entry.$1,
            entry.$2,
            entry.$3,
            exitValue,
            unitCost,
            transferId,
            const Uuid().v4(),
            now,
            now,
          ],
        );
      }
      // دلتا أرصدة الطرفين — upsert بالنمط القائم (05 §117) والحاجز
      // يحرس السالب (F-042)؛ القيمة تنتقل كما هي فمجموع 113 ثابت.
      for (final delta in [
        (draft.fromWarehouseId, -line.qtyBase, -exitValue),
        (draft.toWarehouseId, line.qtyBase, exitValue),
      ]) {
        await t_upsertStockBalance(db, 
          itemId: line.itemId,
          warehouseId: delta.$1,
          qtyBaseDelta: delta.$2,
          valueMinorDelta: delta.$3,
          now: now,
        );
      }
    }
    await v_recordDocEventTx(db, 
      entityType: 'stock_transfer',
      table: 'stock_transfers',
      entityId: transferId,
      action: 'posted',
    );
    return transferId;
}

  /// ن-75 (س358): عكس تحويل مرحّل — مستند جديد كامل الأركان بأسطر
  /// الأصل ولقطاته واتجاهين معكوسين (المستلِم مصدراً والمُرسِل مورداً)
  /// يُرحَّل بمحرك التحويل ذاته وحراسه كافة (كفايته بالمستلِم بعد
  /// الحجز — ن-35)، وملاحظته تصل بأصله (لا عمود ربط فالملاحظة
  /// سنده)، وعكسٌ واحد لكل تحويل حصراً (حرس حدث «reversed» على
  /// الأصل — سجل الأحداث ملحق لا يُمس D-005)، وعكسُ العكس جائز
  /// فوثيقة العكس مستند قائم كغيره — وبلا أي مساس للمستند الأصلي
  /// (F-140: لا تعديل ولا حذف — العكس بمستند لا بمحو).
Future<int> tStockTransferReverse(DiqqahDatabase db, {
  required int transferId,
  required String dateText,
}) async {
  final structuralDate = isValidIsoDate(dateText);
  if (!structuralDate) {
    throw StockTransferValidationException(
        [StockTransferDateInvalid(dateText)]);
  }
  return db.transaction(() async {
    final row = await db.customSelect(
      'SELECT * FROM stock_transfers WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(transferId)],
    ).getSingleOrNull();
    if (row == null) {
      throw StockTransferValidationException(
          [StockTransferReverseTargetMissing(transferId)]);
    }
    final number = row.data['number'] as String;
    if (await t_docReversedTx(db,
        entityType: 'stock_transfer', entityId: transferId)) {
      throw StockTransferValidationException(
          [StockTransferReverseAlreadyReversed(number)]);
    }
    final lineRows = await db.customSelect(
      'SELECT * FROM stock_transfer_lines '
      'WHERE transfer_id = ? AND is_deleted = 0 ORDER BY id',
      variables: [Variable.withInt(transferId)],
    ).get();
    final draft = StockTransferDraft(
      dateText: dateText,
      fromWarehouseId: row.data['to_warehouse_id'] as int,
      toWarehouseId: row.data['from_warehouse_id'] as int,
      narration: reversedTransferNarration(number),
      lines: [
        for (final l in lineRows)
          TransferLineDraft(
            itemId: l.data['item_id'] as int,
            qtyBase: l.data['qty_base'] as int,
            unitLevelId: l.data['unit_level_id'] as int?,
            qtyDoc: l.data['qty_doc'] as int?,
            factorAtEntry: l.data['factor_at_entry'] as int?,
          ),
      ],
    );
    final structural = validateStockTransferStructure(draft);
    if (structural.isNotEmpty) {
      throw StockTransferValidationException(structural);
    }
    final reverseId = await t_stockTransferPostWithinTx(db, draft);
    await v_recordDocEventTx(db, 
      entityType: 'stock_transfer',
      table: 'stock_transfers',
      entityId: transferId,
      action: 'reversed',
    );
    return reverseId;
  });
}

  /// ن-75 (س358): هل عُكس المستند من قبل؟ — سؤال سجل الأحداث
  /// (action = 'reversed' بكيانه) فلا عمود جديد ولا ترحيلة: الملحق
  /// هو الذاكرة (D-005).
Future<bool> t_docReversedTx(DiqqahDatabase db, {
  required String entityType,
  required int entityId,
}) async {
  final rows = await db.customSelect(
    "SELECT COUNT(*) AS n FROM events "
    "WHERE entity_type = ? AND entity_id = ? AND action = 'reversed' "
    'AND is_deleted = 0',
    variables: [Variable.withString(entityType), Variable.withInt(entityId)],
  ).getSingle();
  return (rows.data['n'] as int) > 0;
}

/// فحوص التحويل بقاعدة البيانات — س-18: المستودعان موجودان نشطان،
/// والأصناف موجودة نشطة بضاعة (الخدمة بلا مخزون — س-08)، ورصيد
/// المصدر يكفي (منع السالب — F-042).
Future<List<StockTransferValidationError>> t_collectStockTransferErrors(DiqqahDatabase db, 
    StockTransferDraft draft) async {
  final errors = <StockTransferValidationError>[];
  final from = await t_warehouseByIdTx(db, draft.fromWarehouseId);
  if (from == null) {
    errors.add(StockTransferWarehouseMissing(draft.fromWarehouseId));
  } else if (!from.isActive) {
    errors.add(StockTransferWarehouseInactive(from.name));
  }
  final to = await t_warehouseByIdTx(db, draft.toWarehouseId);
  if (to == null) {
    errors.add(StockTransferWarehouseMissing(draft.toWarehouseId));
  } else if (!to.isActive) {
    errors.add(StockTransferWarehouseInactive(to.name));
  }
  // ن-35 (س323): حجز مسودات البيع يُقرأ مرة للمستند كله (نمط س102).
  final transferReservations =
      await tHeldSaleReservationsMapFor(db,
          warehouseId: draft.fromWarehouseId);
  for (var i = 0; i < draft.lines.length; i++) {
    final line = draft.lines[i];
    final item = await t_itemByIdTx(db, line.itemId);
    if (item == null) {
      errors.add(StockTransferItemMissing(line.itemId, i));
      continue;
    }
    final label =
        itemDisplayLabel(item['name'] as String, item['sku'] as String);
    if ((item['is_active'] as int) != 1) {
      errors.add(StockTransferItemInactive(label, i));
      continue;
    }
    if ((item['kind'] as String) != 'good') {
      errors.add(StockTransferItemNotGood(label, i));
      continue;
    }
    // س113: حرس مستوى التعبئة (نمط الفواتير س89) — المستوى من مجموعة
    // الصنف حصراً وعاملُه يطابق الكمية المدخلة، والمخالف مرفوض بلا
    // كتابة (الرفض قبل الترحيل حصراً — نمط س-18).
    if (line.unitLevelId != null) {
      final groupId = item['unit_group_id'] as int?;
      var levelValid = false;
      var levelFactor = 0;
      if (groupId != null) {
        final levelRows = await db.customSelect(
          'SELECT group_id, factor FROM unit_group_levels '
          'WHERE id = ? AND is_deleted = 0',
          variables: [Variable.withInt(line.unitLevelId!)],
        ).get();
        if (levelRows.isNotEmpty &&
            levelRows.first.data['group_id'] as int == groupId) {
          levelFactor = levelRows.first.data['factor'] as int;
          levelValid = levelFactor >= 2;
        }
      }
      final qtyDoc = line.qtyDoc ?? 0;
      final factor = line.factorAtEntry ?? 0;
      if (!levelValid ||
          qtyDoc <= 0 ||
          factor != levelFactor ||
          line.qtyBase != qtyDoc * factor) {
        errors.add(StockTransferLevelInvalid(i, label));
      }
    }
    // ن-35 (س323): التحويل يفحص المتاح بعد الحجز لا الرصيد الخام
    // (كان البيع وحده يخصم الحجز فتحوّل بضاعة معلّقة فاتورتها).
    final (available, onHand) = await t_availableQtyTx(db,
        itemId: line.itemId,
        warehouseId: draft.fromWarehouseId,
        reservations: transferReservations);
    // سادساً (س325): القرار النقي الموحد (F-042).
    final transferSufficiency =
        decideStockSufficiency(requestedQty: line.qtyBase, availableQty: available);
    if (!transferSufficiency.sufficient) {
      errors.add(StockTransferStockInsufficient(
        itemLabel: label,
        onHandQty: transferSufficiency.availableQty,
        requestedQty: line.qtyBase,
        lineIndex: i,
      ));
    }
  }
  return errors;
}

/// سجل التحويلات — الرؤوس بأسماء المستودعين وعدد الأسطر ومجاميعها
/// (قراءة عرض خالصة — التخزين يقرأ لا يحسب).
Future<List<StockTransferListRow>> tStockTransfersOf(DiqqahDatabase db, ) async {
  final rows = await db.customSelect(
    'SELECT t.id, t.number, t.transfer_date, t.state, t.narration, '
    't.from_warehouse_id, t.to_warehouse_id, '
    'wf.name AS from_name, wt.name AS to_name, '
    'COUNT(l.id) AS line_count, '
    'COALESCE(SUM(l.qty_base), 0) AS total_qty, '
    'COALESCE(SUM(l.value_base_minor), 0) AS total_value '
    'FROM stock_transfers t '
    'LEFT JOIN warehouses wf ON wf.id = t.from_warehouse_id '
    'LEFT JOIN warehouses wt ON wt.id = t.to_warehouse_id '
    'LEFT JOIN stock_transfer_lines l '
    'ON l.transfer_id = t.id AND l.is_deleted = 0 '
    'WHERE t.is_deleted = 0 '
    'GROUP BY t.id ORDER BY t.id DESC',
  ).get();
  return [
    for (final r in rows)
      StockTransferListRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        transferDate: r.data['transfer_date'] as String,
        state: r.data['state'] as String,
        narration: r.data['narration'] as String?,
        fromWarehouseId: r.data['from_warehouse_id'] as int,
        toWarehouseId: r.data['to_warehouse_id'] as int,
        fromName: r.data['from_name'] as String?,
        toName: r.data['to_name'] as String?,
        lineCount: r.data['line_count'] as int,
        totalQtyBase: r.data['total_qty'] as int,
        totalValueMinor: r.data['total_value'] as int,
      ),
  ];
}

/// أسطر تحويل قائم — للعرض التفصيلي (اللقطة المخزنة لا حساب جديد).
Future<List<StockTransferLineRow>> tStockTransferLinesOf(DiqqahDatabase db, 
    int transferId) async {
  final rows = await db.customSelect(
    'SELECT l.item_id, i.name AS item_name, i.sku, l.qty_base, '
    'l.unit_cost_base_minor, l.value_base_minor '
    'FROM stock_transfer_lines l '
    'LEFT JOIN items i ON i.id = l.item_id '
    'WHERE l.transfer_id = ? AND l.is_deleted = 0 ORDER BY l.id',
    variables: [Variable.withInt(transferId)],
  ).get();
  return [
    for (final r in rows)
      StockTransferLineRow(
        itemId: r.data['item_id'] as int,
        itemName: r.data['item_name'] as String?,
        sku: r.data['sku'] as String?,
        qtyBase: r.data['qty_base'] as int,
        unitCostBaseMinor: r.data['unit_cost_base_minor'] as int,
        valueBaseMinor: r.data['value_base_minor'] as int,
      ),
  ];
}

/// افتتاح جلسة جرد (س-19): رأس بحالة «جارٍ» وأسطر مزروعة آلياً من
/// أرصدة المستودع داخل النطاق (الصنف النشط بضاعة برصيد كمية قائم
/// سطرٌ إلزامي العدّ؛ الأرصدة الأصفارية بلا عدّ بلا معنى ولا سطر —
/// ما وُجد فعلاً يضاف يدياً «صنف وجدناه»). الرقم من التسلسل السنوي
/// داخل المعاملة ذاتها (07 §1.9) فرفض الافتتاح لا يحرق رقماً،
/// وحدث «created» بلقطة (07 §2.3). ومنع الجلستين المتوازيتين على
/// مستودع واحد (سجل الرسائل: StockCountOpenSessionExists).
Future<int> tStockCountStart(DiqqahDatabase db, StockCountStartDraft draft) async {
  final structural = validateStockCountStartStructure(draft);
  if (structural.isNotEmpty) {
    throw StockCountValidationException(structural);
  }
  return db.transaction(() async {
    final errors = <StockCountValidationError>[];
    final warehouse = await t_warehouseByIdTx(db, draft.warehouseId);
    if (warehouse == null) {
      errors.add(StockCountWarehouseMissing(draft.warehouseId));
    } else if (!warehouse.isActive) {
      errors.add(StockCountWarehouseInactive(warehouse.name));
    }
    final openSession = await db.customSelect(
      "SELECT id FROM stock_counts WHERE warehouse_id = ? AND state = "
      "'open' AND is_deleted = 0 LIMIT 1",
      variables: [Variable.withInt(draft.warehouseId)],
    ).get();
    if (openSession.isNotEmpty && warehouse != null) {
      errors.add(StockCountOpenSessionExists(warehouse.name));
    }
    if (errors.isNotEmpty) {
      throw StockCountValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(draft.dateText);
    final number = formatDocumentNumber(
        year,
        await v_advanceSequenceWithinTx(db, 'stock_count', year),
        counterWidth: await v_counterWidth(db, ));
    await db.customStatement(
      "INSERT INTO stock_counts (number, count_date, warehouse_id, scope, "
      "scope_category, narration, state, uuid, created_at, updated_at, "
      "is_deleted) VALUES (?, ?, ?, ?, ?, ?, 'open', ?, ?, ?, 0)",
      [
        number,
        draft.dateText,
        draft.warehouseId,
        draft.scope == StockCountScope.group ? 'group' : 'all',
        draft.scope == StockCountScope.group
            ? draft.scopeCategory!.trim()
            : null,
        draft.narration,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final sessionId = (await db.customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).data['id'] as int;
    // بذر الأسطر من أرصدة المستودع داخل النطاق — المجموعة بتصنيفها
    // والكل بكل بضاعة نشطة برصيد قائم.
    final categoryFilter =
        draft.scope == StockCountScope.group ? 'AND i.category = ?' : '';
    final vars = <Object>[
      draft.warehouseId,
      if (draft.scope == StockCountScope.group) draft.scopeCategory!.trim(),
    ];
    final seed = await db.customSelect(
      'SELECT b.item_id AS item_id FROM stock_balances b '
      'JOIN items i ON i.id = b.item_id '
      'WHERE b.warehouse_id = ? AND b.is_deleted = 0 '
      'AND b.qty_base <> 0 AND i.is_deleted = 0 AND i.is_active = 1 '
      "AND i.kind = 'good' $categoryFilter",
      variables: [
        Variable.withInt(vars[0] as int),
        if (vars.length > 1) Variable.withString(vars[1] as String),
      ],
    ).get();
    for (final row in seed) {
      // ن-34 (س323 — مؤكد تشغيلياً بم0): لقطة الرصيد لحظة فتح الجلسة —
      // الفرق عند الترحيل يُحسب على هذه اللقطة لا على الرصيد الآني،
      // فحركة مشروعة أثناء الجلسة المفتوحة (بيع/إدخال) لا تصنع
      // فائضاً/عجزاً وهمياً. القيمة تبقى بالمتوسط الجاري لحظة الترحيل
      // (لقطة القيمة تحتاج عموداً وترحيلة — تُطلب عند حاجتها).
      final (seedQty, _) = await t_stockBalanceTx(
          db, row.data['item_id'] as int, draft.warehouseId);
      await db.customStatement(
        'INSERT INTO stock_count_lines (count_id, item_id, counted_qty_base, '
        'system_qty_base, '
        'uuid, created_at, updated_at, is_deleted) '
        'VALUES (?, ?, NULL, ?, ?, ?, ?, 0)',
        [
          sessionId,
          row.data['item_id'] as int,
          seedQty,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
    await v_recordDocEventTx(db, 
      entityType: 'stock_count',
      table: 'stock_counts',
      entityId: sessionId,
      action: 'created',
    );
    return sessionId;
  });
}

/// حفظ العدّات المتكرر على جلسة جارٍ — العدّة موجبة أو صفر (الصفر
/// «الرف فارغ» شرعي)، والمفاتيح أسطر الجلسة بمعرفات أصنافها، وما لا
/// يُذكر في الخريطة يبقى كما هو. الفروقات لا تُحسب هنا إطلاقاً —
/// لقطة الترحيل وحدها تحسب ضد الأرصدة الآنية.
/// س115: العدّ بالتعبئة بلقطة اختيارية [levelsByItemId] (نمط الفواتير
/// س89 والإذنين والتحويل س113): المستوى من مجموعة الصنف حصراً وعاملُه
/// يطابق العدّة المدخلة بالمخزونية، والمخالف مرفوض بلا كتابة —
/// وإعادة العدّ بالأساسية تمحو اللقطة (NULL) فآخر عدّ هو المعروض.
Future<void> tStockCountSaveCounts(DiqqahDatabase db, 
    int sessionId, Map<int, int> countsByItemId,
    {Map<int, StockCountLevelSnapshot> levelsByItemId = const {}}) async {
  final structural = validateStockCountCounts(countsByItemId);
  if (structural.isNotEmpty) {
    throw StockCountValidationException(structural);
  }
  await db.transaction(() async {
    final session = await t_stockCountByIdTx(db, sessionId);
    if (session == null) {
      throw StockCountValidationException([StockCountNotFound(sessionId)]);
    }
    if (session['state'] == 'posted') {
      throw StockCountValidationException([const StockCountAlreadyPosted()]);
    }
    // س115: حرس مستوى التعبئة على العدّات — الرفض قبل أي كتابة
    // (نمط س-18: الرفض قبل الكتابة حصراً).
    final levelErrors = <StockCountValidationError>[];
    var levelIndex = 0;
    for (final entry in countsByItemId.entries) {
      final snapshot = levelsByItemId[entry.key];
      if (snapshot != null) {
        final invalid = await t_countLevelInvalidTx(db, entry.key, entry.value,
            snapshot);
        if (invalid) {
          final item = await t_itemByIdTx(db, entry.key);
          levelErrors.add(StockCountLevelInvalid(
            levelIndex,
            item == null
                ? '؟'
                : itemDisplayLabel(
                    item['name'] as String, item['sku'] as String),
          ));
        }
      }
      levelIndex++;
    }
    if (levelErrors.isNotEmpty) {
      throw StockCountValidationException(levelErrors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final entry in countsByItemId.entries) {
      final snapshot = levelsByItemId[entry.key];
      // س115: الأعمدة الثلاثة nullable فالكتابة بقيم خام عبر
      // customStatement (نمط الإدراجات — Variable لا يحمل null)،
      // والوجود يُتحقق قبلها فالرفض بلا كتابة عينَ السابق.
      final existing = await db.customSelect(
        'SELECT id FROM stock_count_lines '
        'WHERE count_id = ? AND item_id = ? AND is_deleted = 0',
        variables: [
          Variable.withInt(sessionId),
          Variable.withInt(entry.key),
        ],
      ).get();
      if (existing.isEmpty) {
        throw StockCountValidationException([
          StockCountItemMissing(entry.key, countsByItemId.keys
              .toList()
              .indexOf(entry.key)),
        ]);
      }
      await db.customStatement(
        'UPDATE stock_count_lines SET counted_qty_base = ?, '
        'unit_level_id = ?, qty_doc = ?, factor_at_entry = ?, '
        'updated_at = ? WHERE id = ?',
        [
          entry.value,
          snapshot?.unitLevelId,
          snapshot?.qtyDoc,
          snapshot?.factorAtEntry,
          now,
          existing.first.data['id'] as int,
        ],
      );
    }
  });
}

/// س115: فحص لقطة عدّ بالتعبئة — المستوى من مجموعة الصنف حصراً
/// وعاملُه ≥2 والعدّة بالمخزونية تساوي المدخل × العامل (نمط حرس
/// الفواتير س89). TRUE = غير صالحة.
Future<bool> t_countLevelInvalidTx(DiqqahDatabase db, 
    int itemId, int countedQtyBase, StockCountLevelSnapshot snapshot) async {
  final item = await t_itemByIdTx(db, itemId);
  final groupId = item == null ? null : item['unit_group_id'] as int?;
  var levelValid = false;
  var levelFactor = 0;
  if (groupId != null) {
    final levelRows = await db.customSelect(
      'SELECT group_id, factor FROM unit_group_levels '
      'WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(snapshot.unitLevelId)],
    ).get();
    if (levelRows.isNotEmpty &&
        levelRows.first.data['group_id'] as int == groupId) {
      levelFactor = levelRows.first.data['factor'] as int;
      levelValid = levelFactor >= 2;
    }
  }
  return !levelValid ||
      snapshot.qtyDoc <= 0 ||
      snapshot.factorAtEntry != levelFactor ||
      countedQtyBase != snapshot.qtyDoc * snapshot.factorAtEntry;
}

/// إضافة «صنف وجدناه» لجلسة جارٍ — صنف برصيد صفير وُجد فعلاً على
/// الرف، داخل النطاق حصراً (المجموعة بتصنيفها) وبضاعة نشطة وعدّته
/// موجبة (وجوده فعلاً يعني عدّة). رصيد الصفير يعني زيادة من الصفر
/// وتكلفتها بمرجع التكلفة المتاح لحظة الترحيل (قرار D-186).
Future<void> tStockCountAddFoundItem(DiqqahDatabase db, 
    int sessionId, StockCountLineDraft line) async {
  final structural = validateStockCountFoundLine(line);
  if (structural.isNotEmpty) {
    throw StockCountValidationException(structural);
  }
  await db.transaction(() async {
    final session = await t_stockCountByIdTx(db, sessionId);
    if (session == null) {
      throw StockCountValidationException([StockCountNotFound(sessionId)]);
    }
    if (session['state'] == 'posted') {
      throw StockCountValidationException([const StockCountAlreadyPosted()]);
    }
    final errors = <StockCountValidationError>[];
    final item = await t_itemByIdTx(db, line.itemId);
    if (item == null) {
      throw StockCountValidationException(
          [StockCountItemMissing(line.itemId, 0)]);
    }
    final label = itemDisplayLabel(item['name'] as String, item['sku'] as String);
    if ((item['is_active'] as int) != 1) {
      errors.add(StockCountItemInactive(label, 0));
    } else if ((item['kind'] as String) != 'good') {
      errors.add(StockCountItemNotGood(label, 0));
    }
    // س115: حرس مستوى التعبئة لسطر المكتشف (نمط العدّات أعلاه) —
    // والمخالف مرفوض بلا كتابة.
    if (line.unitLevelId != null &&
        await t_countLevelInvalidTx(db, 
          line.itemId,
          line.countedQtyBase,
          StockCountLevelSnapshot(
            unitLevelId: line.unitLevelId!,
            qtyDoc: line.qtyDoc ?? 0,
            factorAtEntry: line.factorAtEntry ?? 0,
          ),
        )) {
      errors.add(StockCountLevelInvalid(0, label));
    }
    final scope = session['scope'] as String;
    if (scope == 'group') {
      final category = session['scope_category'] as String?;
      if ((item['category'] as String?) != category) {
        errors.add(StockCountItemOutsideScope(
          itemLabel: label,
          scopeCategory: category ?? '',
          lineIndex: 0,
        ));
      }
    }
    final existing = await db.customSelect(
      'SELECT id FROM stock_count_lines WHERE count_id = ? AND item_id = ? '
      'AND is_deleted = 0',
      variables: [
        Variable.withInt(sessionId),
        Variable.withInt(line.itemId),
      ],
    ).get();
    if (existing.isNotEmpty) {
      errors.add(const StockCountItemDuplicated(0));
    }
    if (errors.isNotEmpty) {
      throw StockCountValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    // ن-34 (س323): لقطة الرصيد لحظة إضافة الصنف المكتشف — عين لقطة
    // الأسطر المزروعة بفتح الجلسة.
    final (foundQty, _) =
        await t_stockBalanceTx(db, line.itemId, session['warehouse_id'] as int);
    await db.customStatement(
      'INSERT INTO stock_count_lines (count_id, item_id, counted_qty_base, '
      'unit_level_id, qty_doc, factor_at_entry, '
      'system_qty_base, '
      'uuid, created_at, updated_at, is_deleted) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
      [
        sessionId,
        line.itemId,
        line.countedQtyBase,
        line.unitLevelId,
        line.qtyDoc,
        line.factorAtEntry,
        foundQty,
        const Uuid().v4(),
        now,
        now,
      ],
    );
  });
}

/// ترحيل جلسة الجرد (س-19) — قلب الدفعة: لكل صنف الفرق ضد الرصيد
/// الآني لحظة الترحيل، عجزاً كان أو زيادة:
/// - **عجز** (النظام أكثر من المعدود): قيمة الخروج بالامتصاص
///   (wacExitValue نمط D-067 — العدّ بكامل الكمية يمتص القيمة كلها)
///   وقيدُه **56 عجز الجرد مدين / 113 دائن** وحركة تسوية نزول.
/// - **زيادة** (المعدود أكثر من النظام): تكلفتها بالمتوسط المرجح
///   الحالي للمستودع (F-047: كلفة الوحدة مشتقة من القيمة الإجمالية
///   D-067) وعند رصيد صفير بلا متوسط تُقيَّم بآخر سعر دخول معروف
///   (سعر الشراء المسجل بالصنف — قرار D-186)، وقيدُها **113 مدين /
///   43 إيرادات أخرى دائن** وحركة تسوية صعود. والزيادة بلا مرجع
///   تكلفة إطلاقاً (رصيد صفير وسعر شراء صفر) تمر قيمتها صفراً —
///   حركة ورصيد بلا سطر قيد (سطر صفر مرفوض بالمدقق المحاسبي 07 §2.1).
/// - الفروقات الصفرية لا حركة ولا قيد لها — لا قيمة مالية.
/// القيد قيدٌ واحد للجلسة «مجمع بمرجعها» (س-19: ref_doc_type=
/// 'stock_count') بدفتر المخزون بنوعه move_stock، بأسطر لكل صنف
/// (زوج عجز أو زوج زيادة) كل 113 مربوط بحركته (نمط الفواتير)،
/// ويرحّل بالمحرك الموحد _postMoveWithinTx ففحص الفترة المقفلة
/// والتوازن والترقيم المركزي من منظامه (07 §1.5/§1.9/§2.1) —
/// والحاجز الثالث مُشغِّلات الفترة على الرأس نفسه. أسطر الجلسة
/// تخزن لقطة الترحيل كاملة (system/diff/direction/value) فالشاشة
/// بعد الترحيل قراءة لا حساب. حدث «posted» بلقطة الرأس والأسطر.
/// س112: إلغاء جلسة عدٍّ مفتوحة مهجورة — حذف منطقي للرأس وأسطره
/// (روح D-043: الإلغاء حذف منطقي) فالجلسة بلا ترحيل لا أثر لها ولا
/// لأسطرها — والمرحّلة لقطة تاريخية لا تُلغى (نمط F-140) — والإلغاء
/// يحرر مستودعَها لجلسة جديدة (حرس الجلسة المفتوحة الواحدة).
Future<void> tStockCountCancel(DiqqahDatabase db, int sessionId) async {
  await db.transaction(() async {
    final session = await t_stockCountByIdTx(db, sessionId);
    if (session == null) {
      throw StockCountValidationException([StockCountNotFound(sessionId)]);
    }
    if (session['state'] != 'open') {
      throw StockCountValidationException([const StockCountNotOpen()]);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      'UPDATE stock_counts SET is_deleted = 1, updated_at = ? '
      'WHERE id = ? AND state = \'open\' AND is_deleted = 0',
      [now, sessionId],
    );
    await db.customStatement(
      'UPDATE stock_count_lines SET is_deleted = 1, updated_at = ? '
      'WHERE count_id = ?',
      [now, sessionId],
    );
  });
}

Future<void> tStockCountPost(DiqqahDatabase db, int sessionId) async {
  await db.transaction(() async {
    final session = await t_stockCountByIdTx(db, sessionId);
    if (session == null) {
      throw StockCountValidationException([StockCountNotFound(sessionId)]);
    }
    if (session['state'] == 'posted') {
      throw StockCountValidationException([const StockCountAlreadyPosted()]);
    }
    final warehouseId = session['warehouse_id'] as int;
    final warehouse = await t_warehouseByIdTx(db, warehouseId);
    if (warehouse == null) {
      throw StockCountValidationException(
          [StockCountWarehouseMissing(warehouseId)]);
    }
    if (!warehouse.isActive) {
      throw StockCountValidationException(
          [StockCountWarehouseInactive(warehouse.name)]);
    }
    final lineRows = await db.customSelect(
      'SELECT l.id, l.item_id, l.counted_qty_base, l.system_qty_base, '
      'i.name, i.sku, i.kind, i.is_active, i.category, '
      'i.purchase_price_minor, i.price_currency_id '
      'FROM stock_count_lines l JOIN items i ON i.id = l.item_id '
      'WHERE l.count_id = ? AND l.is_deleted = 0 ORDER BY l.id',
      variables: [Variable.withInt(sessionId)],
    ).get();
    if (lineRows.isEmpty) {
      throw StockCountValidationException([const StockCountNoLines()]);
    }
    // لا تسوية جزئية: كل سطر مُعدّ (الصفر شرعي) والصنف نشط بضاعة.
    final errors = <StockCountValidationError>[];
    for (var i = 0; i < lineRows.length; i++) {
      final row = lineRows[i].data;
      final label =
          itemDisplayLabel(row['name'] as String, row['sku'] as String);
      if (row['counted_qty_base'] == null) {
        errors.add(StockCountLineNotCounted(label, i));
        continue;
      }
      if ((row['is_active'] as int) != 1) {
        errors.add(StockCountItemInactive(label, i));
      } else if ((row['kind'] as String) != 'good') {
        errors.add(StockCountItemNotGood(label, i));
      }
    }
    if (errors.isNotEmpty) {
      throw StockCountValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    // ن-76 (م9): قيد التسوية بتاريخ الترحيل لا بتاريخ فتح الجلسة —
    // جلسة تُعدّ على تاريخ قديم تُرحَّل بعد إقفال فترته فتفشل أو تدخل
    // قيداً بأثر رجعي بلا حارس؛ اليوم الحاضر يحتويه، وحركات المخزون
    // المادية تبقى بلقطتها (created_at) والجلسة بتاريخها القائم.
    final postDateText = todayIsoDate();
    final acc113 = await v_accountIdByCodeTx(db, '113');
    final acc43 = await v_accountIdByCodeTx(db, '43');
    final acc56 = await v_accountIdByCodeTx(db, '56');
    final journalId = await v_journalIdByCodeTx(db, 'stock');
    // حركات المخزون أولاً لأخذ معرفاتها لربط أسطر 113 (نمط الفواتير)
    // ثم القيد المجمع ثم دلتا الأرصدة — كله بالمعاملة ذاتها.
    final moveLines = <MoveLineDraft>[];
    for (final row in lineRows) {
      final d = row.data;
      final itemId = d['item_id'] as int;
      final counted = d['counted_qty_base'] as int;
      final (currentQty, systemValue) =
          await t_stockBalanceTx(db, itemId, warehouseId);
      // ن-34 (س323): الفرق على لقطة الرصيد لحظة فتح الجلسة — لا على
      // الرصيد الآني — فحركة أثناء الجلسة لا تصنع فائضاً/عجزاً وهمياً.
      // القيمة بالمتوسط الجاري (البيع لا يغير المتوسط، والإدخال يدخله
      // بقيمته الحقيقية فلا يشوه القياس).
      final systemQty = (d['system_qty_base'] as int?) ?? currentQty;
      final diff = counted - systemQty;
      if (diff == 0) {
        // فرق صفري: لقطة اتجاهها none بلا حركة ولا قيد
        await db.customStatement(
          'UPDATE stock_count_lines SET system_qty_base = ?, '
          "diff_qty_base = 0, direction = 'none', value_base_minor = 0, "
          'unit_cost_base_minor = 0, updated_at = ? WHERE id = ?',
          [systemQty, now, d['id'] as int],
        );
        continue;
      }
      if (diff < 0) {
        // عجز — الخروج بالامتصاص (D-067)
        final qtyOut = -diff;
        final exitValue = wacExitValue(systemValue, currentQty, qtyOut);
        await db.customStatement(
          "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
          "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
          "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
          "is_deleted) VALUES (?, ?, ?, NULL, ?, ?, 'posted', "
          "'stock_count', ?, ?, ?, ?, 0)",
          [
            itemId,
            -qtyOut,
            warehouseId,
            exitValue,
            roundHalfAwayFromZeroRatio(exitValue, qtyOut),
            sessionId,
            const Uuid().v4(),
            now,
            now,
          ],
        );
        final moveId = (await db.customSelect(
          'SELECT last_insert_rowid() AS id',
        ).getSingle()).data['id'] as int;
        if (exitValue > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc56,
            debitMinor: exitValue,
            currencyId: 1,
            amountMinor: exitValue,
          ));
          moveLines.add(MoveLineDraft(
            accountId: acc113,
            creditMinor: exitValue,
            currencyId: 1,
            amountMinor: exitValue,
            refStockMoveId: moveId,
          ));
        }
        await t_upsertStockBalance(db, 
          itemId: itemId,
          warehouseId: warehouseId,
          qtyBaseDelta: -qtyOut,
          valueMinorDelta: -exitValue,
          now: now,
        );
        await db.customStatement(
          'UPDATE stock_count_lines SET system_qty_base = ?, '
          'diff_qty_base = ?, direction = ?, value_base_minor = ?, '
          'unit_cost_base_minor = ?, updated_at = ? WHERE id = ?',
          [
            systemQty,
            diff,
            'deficit',
            exitValue,
            roundHalfAwayFromZeroRatio(exitValue, qtyOut),
            now,
            d['id'] as int,
          ],
        );
      } else {
        // زيادة — بالمتوسط المرجح الحالي (F-047/D-067) وبلا رصيد
        // بآخر سعر دخول معروف (D-186) وبلا مرجع تكلفتها صفراً.
        final qtyIn = diff;
        final int valueIn;
        final int unitCost;
        if (currentQty > 0) {
          valueIn =
              roundHalfAwayFromZeroRatio(systemValue * qtyIn, currentQty);
          unitCost = roundHalfAwayFromZeroRatio(valueIn, qtyIn);
        } else {
          // ن-50 (س323): بلا متوسط — كلفة الوحدة بعملة سعر الصنف
          // محوَّلة بآخر سعر معروف لا خاماً بوحدتها الصغرى.
          unitCost = await t_zeroBalanceUnitCostBaseTx(db, d);
          valueIn = unitCost * qtyIn;
        }
        await db.customStatement(
          "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
          "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
          "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
          "is_deleted) VALUES (?, ?, NULL, ?, ?, ?, 'posted', "
          "'stock_count', ?, ?, ?, ?, 0)",
          [
            itemId,
            qtyIn,
            warehouseId,
            valueIn,
            unitCost,
            sessionId,
            const Uuid().v4(),
            now,
            now,
          ],
        );
        final moveId = (await db.customSelect(
          'SELECT last_insert_rowid() AS id',
        ).getSingle()).data['id'] as int;
        if (valueIn > 0) {
          moveLines.add(MoveLineDraft(
            accountId: acc113,
            debitMinor: valueIn,
            currencyId: 1,
            amountMinor: valueIn,
            refStockMoveId: moveId,
          ));
          moveLines.add(MoveLineDraft(
            accountId: acc43,
            creditMinor: valueIn,
            currencyId: 1,
            amountMinor: valueIn,
          ));
        }
        await t_upsertStockBalance(db, 
          itemId: itemId,
          warehouseId: warehouseId,
          qtyBaseDelta: qtyIn,
          valueMinorDelta: valueIn,
          now: now,
        );
        await db.customStatement(
          'UPDATE stock_count_lines SET system_qty_base = ?, '
          'diff_qty_base = ?, direction = ?, value_base_minor = ?, '
          'unit_cost_base_minor = ?, updated_at = ? WHERE id = ?',
          [
            systemQty,
            diff,
            'surplus',
            valueIn,
            unitCost,
            now,
            d['id'] as int,
          ],
        );
      }
    }
    // القيد المجمع بمرجع الجلسة — بأسطر لا يمرر صفراً (الزيادة بلا
    // تكلفة حركة بلا قيد) فجلسة فروقاتها كلها صفرية القيمة بلا قيد.
    if (moveLines.isNotEmpty) {
      final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
        journalId: journalId,
        // ن-76: تاريخ القيد يوم الترحيل — والجلسة نفسها بلا مساس.
        dateText: postDateText,
        narration: session['narration'] as String? ??
            'تسوية جرد المستودع «${warehouse.name}»',
        refDocType: 'stock_count',
        refDocId: sessionId,
        lines: moveLines,
      ));
      await v_postMoveWithinTx(db, moveId, sequenceKind: 'move_stock');
    }
    await db.customStatement(
      "UPDATE stock_counts SET state = 'posted', updated_at = ? "
      'WHERE id = ?',
      [now, sessionId],
    );
    await v_recordDocEventTx(db, 
      entityType: 'stock_count',
      table: 'stock_counts',
      entityId: sessionId,
      action: 'posted',
    );
  });
}

/// رأس جلسة جرد بالمعرف داخل معاملة قائمة (نمط القلب — الأداة المشتركة).
Future<Map<String, Object?>?> t_stockCountByIdTx(DiqqahDatabase db, int id) async {
  final rows = await db.customSelect(
    'SELECT id, number, count_date, warehouse_id, scope, scope_category, '
    "narration, state FROM stock_counts WHERE id = ? AND is_deleted = 0",
    variables: [Variable.withInt(id)],
  ).get();
  return rows.isEmpty ? null : rows.first.data;
}

/// سجل جلسات الجرد — الرؤوس بأسماء مستودعاتها وعدّاداتها المجمعية
/// (قراءة عرض خالصة — التخزين يقرأ لا يحسب)، الأحدث أولاً.
Future<List<StockCountListRow>> tStockCountsOf(DiqqahDatabase db, ) async {
  final rows = await db.customSelect(
    'SELECT c.id, c.number, c.count_date, c.warehouse_id, c.scope, '
    'c.scope_category, c.narration, c.state, '
    'w.name AS warehouse_name, '
    'COUNT(l.id) AS line_count, '
    "COUNT(l.counted_qty_base) AS counted_count, "
    "COALESCE(SUM(CASE WHEN l.direction = 'deficit' THEN 1 ELSE 0 END), 0) "
    'AS deficit_count, '
    "COALESCE(SUM(CASE WHEN l.direction = 'surplus' THEN 1 ELSE 0 END), 0) "
    'AS surplus_count, '
    "COALESCE(SUM(CASE WHEN l.direction = 'deficit' THEN l.value_base_minor "
    'ELSE 0 END), 0) AS deficit_value, '
    "COALESCE(SUM(CASE WHEN l.direction = 'surplus' THEN l.value_base_minor "
    'ELSE 0 END), 0) AS surplus_value '
    'FROM stock_counts c '
    'LEFT JOIN warehouses w ON w.id = c.warehouse_id '
    'LEFT JOIN stock_count_lines l ON l.count_id = c.id AND l.is_deleted = 0 '
    'WHERE c.is_deleted = 0 '
    'GROUP BY c.id ORDER BY c.id DESC',
  ).get();
  return [
    for (final r in rows)
      StockCountListRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        countDate: r.data['count_date'] as String,
        warehouseId: r.data['warehouse_id'] as int,
        warehouseName: r.data['warehouse_name'] as String? ?? '؟',
        scope: r.data['scope'] as String,
        scopeCategory: r.data['scope_category'] as String?,
        narration: r.data['narration'] as String?,
        state: r.data['state'] as String,
        lineCount: r.data['line_count'] as int,
        countedCount: r.data['counted_count'] as int,
        deficitCount: r.data['deficit_count'] as int,
        surplusCount: r.data['surplus_count'] as int,
        deficitValueMinor: r.data['deficit_value'] as int,
        surplusValueMinor: r.data['surplus_value'] as int,
      ),
  ];
}

/// أسطر جلسة جرد — للعدّ المتكرر قبل الترحيل (بالرصيد الآني ليسحق
/// الفرق على الشاشة) وللقطة بعد الترحيل (اللقطة المخزنة لا حساب جديد).
Future<List<StockCountLineRow>> tStockCountLinesOf(DiqqahDatabase db, int sessionId) async {
  final rows = await db.customSelect(
    'SELECT l.item_id, i.name AS item_name, i.sku, i.category, '
    'l.counted_qty_base, l.unit_level_id, l.qty_doc, l.factor_at_entry, '
    'l.system_qty_base, l.diff_qty_base, '
    'l.direction, l.value_base_minor, l.unit_cost_base_minor '
    'FROM stock_count_lines l '
    'LEFT JOIN items i ON i.id = l.item_id '
    'WHERE l.count_id = ? AND l.is_deleted = 0 ORDER BY l.id',
    variables: [Variable.withInt(sessionId)],
  ).get();
  return [
    for (final r in rows)
      StockCountLineRow(
        itemId: r.data['item_id'] as int,
        itemName: r.data['item_name'] as String?,
        sku: r.data['sku'] as String?,
        itemCategory: r.data['category'] as String?,
        countedQtyBase: r.data['counted_qty_base'] as int?,
        unitLevelId: r.data['unit_level_id'] as int?,
        qtyDoc: r.data['qty_doc'] as int?,
        factorAtEntry: r.data['factor_at_entry'] as int?,
        systemQtyBase: r.data['system_qty_base'] as int?,
        diffQtyBase: r.data['diff_qty_base'] as int?,
        direction: r.data['direction'] as String?,
        valueBaseMinor: r.data['value_base_minor'] as int,
        unitCostBaseMinor: r.data['unit_cost_base_minor'] as int,
      ),
  ];
}

  /// ترحيل إذن إدخال المخزون (F-209) — بلا مسودة (نمط س-18: الرفض قبل
  /// الكتابة حصراً). الزيادة بتقييم زيادة الجرد المقرر (D-186): المتوسط
  /// الحالي عند رصيد موجب فلا يمس المتوسط، وسعر الشراء المسجل عند رصيد
  /// صفير، وصفر بلا مرجعين فلا سطر قيد لها (حركة بقيمة صفر). المقابل
  /// افتراضه 43 من الواجهة وقابل التغيير من الحسابات المفعلة حصراً.
Future<int> tStockReceiptPost(DiqqahDatabase db, StockReceiptDraft draft) async {
  final structural = validateStockReceiptStructure(draft);
  if (structural.isNotEmpty) {
    throw StockDocValidationException(structural);
  }
  return db.transaction(() => t_stockReceiptPostWithinTx(db, draft));
}

  /// س141: الشطر الداخلي لترحيل إذن الإدخال — داخل معاملة قائمة حصراً:
  /// استيراد الأرصدة الكاملة يمر به داخل معاملته الواحدة فلا مسار
  /// ترحيل ثاني ولا إذن يُكتب خارج المحرك الموحد (07 §1.1).
Future<int> t_stockReceiptPostWithinTx(DiqqahDatabase db, StockReceiptDraft draft) async {
    final errors = await t_collectStockDocErrors(db, 
      dateText: draft.dateText,
      warehouseId: draft.warehouseId,
      reason: draft.reason,
      counterAccountId: draft.counterAccountId,
      lines: draft.lines,
      direction: 'receipt',
    );
    if (errors.isNotEmpty) {
      throw StockDocValidationException(errors);
    }
    final docId = await t_insertStockDocHeadWithinTx(db, 
      table: 'stock_receipts',
      dateColumn: 'receipt_date',
      sequenceKind: 'stock_receipt',
      dateText: draft.dateText,
      warehouseId: draft.warehouseId,
      reason: draft.reason,
      counterAccountId: draft.counterAccountId,
      narration: draft.narration,
    );
    final acc113 = await v_accountIdByCodeTx(db, '113');
    final moveLines = <MoveLineDraft>[];
    var totalValue = 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final line in draft.lines) {
      // تقييم الزيادة بروح D-186 — المتوسط الحاكم لا يتغير بإضافة
      // كمية بتكلفته (05: الترصيد بالقيمة الإجمالية D-067) — إلا سطر
      // القيمة الصريحة (س141): رصيد أول المدة قيمة تاريخية من الملف
      // لا زيادة جرد تُقيَّن، فتُصدَّق كما وردت.
      final (systemQty, systemValue) =
          await t_stockBalanceTx(db, line.itemId, draft.warehouseId);
      final item = await t_itemByIdTx(db, line.itemId);
      final int valueIn;
      final int unitCost;
      if (line.valueBaseMinor != null) {
        valueIn = line.valueBaseMinor!;
        unitCost = roundHalfAwayFromZeroRatio(valueIn, line.qtyBase);
      } else if (systemQty > 0) {
        valueIn = roundHalfAwayFromZeroRatio(
            systemValue * line.qtyBase, systemQty);
        unitCost = roundHalfAwayFromZeroRatio(valueIn, line.qtyBase);
      } else {
        // ن-50 (س323): بلا متوسط — كلفة الوحدة بعملة سعر الصنف
        // محوَّلة بآخر سعر معروف لا خاماً بوحدتها الصغرى (صنف دولار
        // كان يُقيَّم بالسنتات ليرةً فيتلوث المتوسط اللاحق).
        unitCost = await t_zeroBalanceUnitCostBaseTx(db, item);
        valueIn = unitCost * line.qtyBase;
      }
      await db.customStatement(
        'INSERT INTO stock_receipt_lines (doc_id, item_id, qty_base, '
        'unit_level_id, qty_doc, factor_at_entry, '
        'unit_cost_base_minor, value_base_minor, uuid, created_at, '
        'updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          docId,
          line.itemId,
          line.qtyBase,
          line.unitLevelId,
          line.qtyDoc,
          line.factorAtEntry,
          unitCost,
          valueIn,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      await db.customStatement(
        "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
        "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
        "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
        "is_deleted) VALUES (?, ?, NULL, ?, ?, ?, 'posted', "
        "'stock_receipt', ?, ?, ?, ?, 0)",
        [
          line.itemId,
          line.qtyBase,
          draft.warehouseId,
          valueIn,
          unitCost,
          docId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      final moveId = (await db.customSelect(
        'SELECT last_insert_rowid() AS id',
      ).getSingle()).data['id'] as int;
      if (valueIn > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc113,
          debitMinor: valueIn,
          currencyId: 1,
          amountMinor: valueIn,
          refStockMoveId: moveId,
        ));
      }
      totalValue += valueIn;
      await t_upsertStockBalance(db, 
        itemId: line.itemId,
        warehouseId: draft.warehouseId,
        qtyBaseDelta: line.qtyBase,
        valueMinorDelta: valueIn,
        now: now,
      );
      // لقطة التكلفة على سطر المستند — لقطة تاريخية مجمدة بمُشغّل
      // الجدول (نمط F-140) فلا تحديث لاحق عليها.
    }
    // القيد — 113 مدين بحركاته / المقابل دائن بمجموع القيم — والزيادة
    // بلا مرجع تكلفة كلها بلا قيد (D-186: قيمة صفر بلا سطر قيد).
    if (totalValue > 0) {
      moveLines.add(MoveLineDraft(
        accountId: draft.counterAccountId,
        creditMinor: totalValue,
        currencyId: 1,
        amountMinor: totalValue,
      ));
      final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
        journalId: await v_journalIdByCodeTx(db, 'stock'),
        dateText: draft.dateText,
        narration: draft.narration ?? 'إذن إدخال مخزون (${draft.reason})',
        refDocType: 'stock_receipt',
        refDocId: docId,
        lines: moveLines,
      ));
      await v_postMoveWithinTx(db, moveId, sequenceKind: 'move_stock');
    }
    await v_recordDocEventTx(db, 
      entityType: 'stock_receipt',
      table: 'stock_receipts',
      entityId: docId,
      action: 'posted',
    );
    return docId;
}

  /// ترحيل إذن إخراج المخزون (F-210) — بلا مسودة، والخروج بتكلفة
  /// المتوسط الحاكم بالامتصاص (F-047/D-067) وبحماية السالب (F-042):
  /// الفحص على ما خُزّن قبل الكتابة والحاجز في القاعدة احتياطاً.
  /// المقابل افتراضه 596 من الواجهة وقابل التغيير من الحسابات المفعلة.
Future<int> tStockIssuePost(DiqqahDatabase db, StockIssueDraft draft) async {
  final structural = validateStockIssueStructure(draft);
  if (structural.isNotEmpty) {
    throw StockDocValidationException(structural);
  }
  return db.transaction(() async {
    final errors = await t_collectStockDocErrors(db, 
      dateText: draft.dateText,
      warehouseId: draft.warehouseId,
      reason: draft.reason,
      counterAccountId: draft.counterAccountId,
      lines: draft.lines,
      direction: 'issue',
    );
    if (errors.isNotEmpty) {
      throw StockDocValidationException(errors);
    }
    final docId = await t_insertStockDocHeadWithinTx(db, 
      table: 'stock_issues',
      dateColumn: 'issue_date',
      sequenceKind: 'stock_issue',
      dateText: draft.dateText,
      warehouseId: draft.warehouseId,
      reason: draft.reason,
      counterAccountId: draft.counterAccountId,
      narration: draft.narration,
    );
    final acc113 = await v_accountIdByCodeTx(db, '113');
    final moveLines = <MoveLineDraft>[];
    var totalValue = 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final line in draft.lines) {
      final (systemQty, systemValue) =
          await t_stockBalanceTx(db, line.itemId, draft.warehouseId);
      // الخروج بالامتصاص (D-067) — ما خرج يحمل قيمته كاملة
      // والباقي بمتوسطه السابق بلا غبار تقريب.
      final exitValue =
          wacExitValue(systemValue, systemQty, line.qtyBase);
      final unitCost =
          roundHalfAwayFromZeroRatio(exitValue, line.qtyBase);
      await db.customStatement(
        'INSERT INTO stock_issue_lines (doc_id, item_id, qty_base, '
        'unit_level_id, qty_doc, factor_at_entry, '
        'unit_cost_base_minor, value_base_minor, uuid, created_at, '
        'updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          docId,
          line.itemId,
          line.qtyBase,
          line.unitLevelId,
          line.qtyDoc,
          line.factorAtEntry,
          unitCost,
          exitValue,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      await db.customStatement(
        "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
        "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
        "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
        "is_deleted) VALUES (?, ?, ?, NULL, ?, ?, 'posted', "
        "'stock_issue', ?, ?, ?, ?, 0)",
        [
          line.itemId,
          -line.qtyBase,
          draft.warehouseId,
          exitValue,
          unitCost,
          docId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      final moveId = (await db.customSelect(
        'SELECT last_insert_rowid() AS id',
      ).getSingle()).data['id'] as int;
      if (exitValue > 0) {
        moveLines.add(MoveLineDraft(
          accountId: acc113,
          creditMinor: exitValue,
          currencyId: 1,
          amountMinor: exitValue,
          refStockMoveId: moveId,
        ));
      }
      totalValue += exitValue;
      await t_upsertStockBalance(db, 
        itemId: line.itemId,
        warehouseId: draft.warehouseId,
        qtyBaseDelta: -line.qtyBase,
        valueMinorDelta: -exitValue,
        now: now,
      );
      // لقطة التكلفة على سطر المستند — لقطة تاريخية مجمدة بمُشغّل
      // الجدول (نمط F-140) فلا تحديث لاحق عليها.
    }
    // القيد — المقابل مدين بمجموع القيم / 113 دائن بحركاته — والخروج
    // بلا قيمة (رصيد صفيري القيمة) بلا قيد.
    if (totalValue > 0) {
      moveLines.add(MoveLineDraft(
        accountId: draft.counterAccountId,
        debitMinor: totalValue,
        currencyId: 1,
        amountMinor: totalValue,
      ));
      final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
        journalId: await v_journalIdByCodeTx(db, 'stock'),
        dateText: draft.dateText,
        narration: draft.narration ?? 'إذن إخراج مخزون (${draft.reason})',
        refDocType: 'stock_issue',
        refDocId: docId,
        lines: moveLines,
      ));
      await v_postMoveWithinTx(db, moveId, sequenceKind: 'move_stock');
    }
    await v_recordDocEventTx(db, 
      entityType: 'stock_issue',
      table: 'stock_issues',
      entityId: docId,
      action: 'posted',
    );
    return docId;
  });
}

  /// رأس الإذن — إدراج مرحّل برقمه من التسلسل السنوي داخل المعاملة
  /// ذاتها (07 §1.9: لا رقم بلا ترحيل ناجح) بكل شطرَي الإذنين.
Future<int> t_insertStockDocHeadWithinTx(DiqqahDatabase db, {
  required String table,
  required String dateColumn,
  required String sequenceKind,
  required String dateText,
  required int warehouseId,
  required String reason,
  required int counterAccountId,
  required String? narration,
}) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  final year = yearOfIsoDate(dateText);
  final number = formatDocumentNumber(year,
      await v_advanceSequenceWithinTx(db, sequenceKind, year),
      counterWidth: await v_counterWidth(db, ));
  await db.customStatement(
    'INSERT INTO $table (number, $dateColumn, warehouse_id, reason, '
    "counter_account_id, narration, state, uuid, created_at, updated_at, "
    "is_deleted) VALUES (?, ?, ?, ?, ?, ?, 'posted', ?, ?, ?, 0)",
    [
      number,
      dateText,
      warehouseId,
      reason.trim(),
      counterAccountId,
      narration,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  return (await db.customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
}

  /// فحوص الإذنين بقاعدة البيانات — المستودع موجود نشط، والحساب المقابل
  /// موجود مفعّل (F-209/F-210: من الحسابات المفعلة حصراً)، والأصناف
  /// موجودة نشطة بضاعة (س-08)، والإخراج بحماية السالب (F-042) على ما
  /// خُزّن لا على ما قيل.
Future<List<StockDocValidationError>> t_collectStockDocErrors(DiqqahDatabase db, {
  required String dateText,
  required int warehouseId,
  required String reason,
  required int counterAccountId,
  required List<StockDocLineDraft> lines,
  required String direction,
}) async {
  final errors = <StockDocValidationError>[];
  // ن-35 (س323): حجز مسودات البيع يُقرأ مرة للمستند كله — الإخراج
  // يفحص المتاح بعد الحجز لا الرصيد الخام (نمط س102 بمساره الجديد).
  final issueReservations = direction == 'issue'
      ? await tHeldSaleReservationsMapFor(db, warehouseId: warehouseId)
      : const <int, int>{};
  final warehouse = await t_warehouseByIdTx(db, warehouseId);
  if (warehouse == null) {
    errors.add(StockDocWarehouseMissing(warehouseId, direction: direction));
  } else if (!warehouse.isActive) {
    errors.add(StockDocWarehouseInactive(warehouse.name,
        direction: direction));
  }
  final accRows = await db.customSelect(
    'SELECT code, name, type, is_active FROM accounts '
    'WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(counterAccountId)],
  ).get();
  if (accRows.isEmpty) {
    errors.add(StockDocCounterAccountMissing(counterAccountId,
        direction: direction));
  } else {
    final accRow = accRows.first.data;
    final label = '${accRow['name']} (${accRow['code']})';
    if ((accRow['is_active'] as int) != 1) {
      errors.add(StockDocCounterAccountInactive(label, direction: direction));
    }
    // ن-77 (م9): قائمة أنواع للحساب المقابل بإذن الإخراج — المقابل
    // مصروف حصراً (التصرفات المعلنة كلها مدين مصروف)، فحساب آخر نوعاً
    // (كالمخزون 113 نفسه) يُخرج الكمية بلا مقابل مالي: مدين 113 ودائن
    // 113 محوٌ لا قيد. الإدخال على صنفه القائم المقابلَ الافتراضي 43
    // إيراداً — لا مساس بهذه القاعدة القائمة (بوابة النقد للفحص عند
    // بابه إن اقتضى كلمة مالك لاحقة). واللسان عربي بلسان الدليل.
    final accType = (accRow['type'] as String).trim();
    final accTypeLabel = AccountType.values
            .where((t) => t.name == accType)
            .isEmpty
        ? accType
        : AccountType.values.byName(accType).label;
    if (direction == 'issue' && accType != 'expense') {
      errors.add(StockDocCounterAccountTypeInvalid(
          label, accTypeLabel, direction: direction));
    }
  }
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final item = await t_itemByIdTx(db, line.itemId);
    if (item == null) {
      errors.add(StockDocItemMissing(line.itemId, i, direction: direction));
      continue;
    }
    final label =
        itemDisplayLabel(item['name'] as String, item['sku'] as String);
    if ((item['is_active'] as int) != 1) {
      errors.add(StockDocItemInactive(label, i, direction: direction));
      continue;
    }
    if ((item['kind'] as String) != 'good') {
      errors.add(StockDocItemNotGood(label, i, direction: direction));
      continue;
    }
    // س113: حرس مستوى التعبئة (نمط الفواتير س89) — المستوى من
    // مجموعة الصنف حصراً وعاملُه يطابق الكمية المدخلة، والتحويل
    // المخالف مرفوض بلا كتابة.
    if (line.unitLevelId != null) {
      final groupId = item['unit_group_id'] as int?;
      var levelValid = false;
      var levelFactor = 0;
      if (groupId != null) {
        final levelRows = await db.customSelect(
          'SELECT group_id, factor FROM unit_group_levels '
          'WHERE id = ? AND is_deleted = 0',
          variables: [Variable.withInt(line.unitLevelId!)],
        ).get();
        if (levelRows.isNotEmpty &&
            levelRows.first.data['group_id'] as int == groupId) {
          levelFactor = levelRows.first.data['factor'] as int;
          levelValid = levelFactor >= 2;
        }
      }
      final qtyDoc = line.qtyDoc ?? 0;
      final factor = line.factorAtEntry ?? 0;
      if (!levelValid ||
          qtyDoc <= 0 ||
          factor != levelFactor ||
          line.qtyBase != qtyDoc * factor) {
        errors.add(StockDocLevelInvalid(i, label, direction: direction));
      }
    }
    if (direction == 'issue') {
      // ن-35 (س323): المتاح بعد الحجز — فلا يخرج محجوز مسودة بيع.
      final (available, _) = await t_availableQtyTx(db,
          itemId: line.itemId,
          warehouseId: warehouseId,
          reservations: issueReservations);
      // سادساً (س325): القرار النقي الموحد (F-042).
      final issueSufficiency =
          decideStockSufficiency(requestedQty: line.qtyBase, availableQty: available);
      if (!issueSufficiency.sufficient) {
        errors.add(StockDocStockInsufficient(
          itemLabel: label,
          onHandQty: issueSufficiency.availableQty,
          requestedQty: line.qtyBase,
          lineIndex: i,
          direction: direction,
        ));
      }
    }
  }
  return errors;
}

  /// سجل إذن — الرؤوس باسم مستودعه وعدد أسطره ومجاميعه وسببه (قراءة
  /// عرض خالصة — التخزين يقرأ لا يحسب) باتجاه واحد لكل نداء.
Future<List<StockDocListRow>> t_stockDocsOf(DiqqahDatabase db, {
  required String table,
  required String linesTable,
  required String dateColumn,
}) async {
  final rows = await db.customSelect(
    'SELECT d.id, d.number, d.$dateColumn AS doc_date, d.state, '
    'd.reason, d.narration, d.warehouse_id, w.name AS warehouse_name, '
    'COUNT(l.id) AS line_count, '
    'COALESCE(SUM(l.qty_base), 0) AS total_qty, '
    'COALESCE(SUM(l.value_base_minor), 0) AS total_value '
    'FROM $table d '
    'LEFT JOIN warehouses w ON w.id = d.warehouse_id '
    'LEFT JOIN $linesTable l ON l.doc_id = d.id AND l.is_deleted = 0 '
    'WHERE d.is_deleted = 0 '
    'GROUP BY d.id ORDER BY d.id DESC',
  ).get();
  return [
    for (final r in rows)
      StockDocListRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        dateText: r.data['doc_date'] as String,
        state: r.data['state'] as String,
        reason: r.data['reason'] as String,
        narration: r.data['narration'] as String?,
        warehouseId: r.data['warehouse_id'] as int,
        warehouseName: r.data['warehouse_name'] as String?,
        lineCount: r.data['line_count'] as int,
        totalQtyBase: r.data['total_qty'] as int,
        totalValueMinor: r.data['total_value'] as int,
      ),
  ];
}

  /// سجل إذون الإدخال — الأحدث أولاً.
Future<List<StockDocListRow>> tStockReceiptsOf(DiqqahDatabase db, ) => t_stockDocsOf(db, 
    table: 'stock_receipts',
    linesTable: 'stock_receipt_lines',
    dateColumn: 'receipt_date');

  /// سجل إذون الإخراج — الأحدث أولاً.
Future<List<StockDocListRow>> tStockIssuesOf(DiqqahDatabase db, ) => t_stockDocsOf(db, 
    table: 'stock_issues',
    linesTable: 'stock_issue_lines',
    dateColumn: 'issue_date');

  /// أسطر إذن معين بتفصيله — للسجل والتفصيل (قراءة خالصة).
Future<List<StockDocLineRow>> t_stockDocLinesOf(DiqqahDatabase db, {
  required String linesTable,
  required int docId,
}) async {
  final rows = await db.customSelect(
    'SELECT l.item_id, l.qty_base, l.unit_cost_base_minor, '
    'l.value_base_minor, i.name, i.sku '
    'FROM $linesTable l JOIN items i ON i.id = l.item_id '
    'WHERE l.doc_id = ? AND l.is_deleted = 0 ORDER BY l.id',
    variables: [Variable.withInt(docId)],
  ).get();
  return [
    for (final r in rows)
      StockDocLineRow(
        itemId: r.data['item_id'] as int,
        itemName: r.data['name'] as String?,
        sku: r.data['sku'] as String?,
        qtyBase: r.data['qty_base'] as int,
        unitCostBaseMinor: r.data['unit_cost_base_minor'] as int,
        valueBaseMinor: r.data['value_base_minor'] as int,
      ),
  ];
}

  /// أسطر إذن إدخال بالمعرف.
Future<List<StockDocLineRow>> tStockReceiptLinesOf(DiqqahDatabase db, int docId) =>
    t_stockDocLinesOf(db, linesTable: 'stock_receipt_lines', docId: docId);

  /// أسطر إذن إخراج بالمعرف.
Future<List<StockDocLineRow>> tStockIssueLinesOf(DiqqahDatabase db, int docId) =>
    t_stockDocLinesOf(db, linesTable: 'stock_issue_lines', docId: docId);

  /// معاينة مستند تجميع — قراءة خالصة لا كتابة (نمط المعاينة هي
  /// التنفيذ D-183 والفرق الحي D-106): أسطر المكونات المطلوبة بالوصفة
  /// × العدد ومتاحها وقيمتها التقديرية بالمتوسط الحاكم لحظة النداء،
  /// وأخطاء الصلاحية والاكتفاء كاملةً فما يُرى هو ما سينفذ حرفاً.
Future<AssemblyPreviewResult> tAssemblyPreview(DiqqahDatabase db, {
  required String dateText,
  required int warehouseId,
  required int bundleItemId,
  required int qtyBundles,
  int? unitLevelId,
  int? qtyDoc,
  int? factorAtEntry,
}) async {
  final draft = AssemblyDraft(
    dateText: dateText,
    warehouseId: warehouseId,
    bundleItemId: bundleItemId,
    qtyBundles: qtyBundles,
    unitLevelId: unitLevelId,
    qtyDoc: qtyDoc,
    factorAtEntry: factorAtEntry,
  );
  final structural = validateAssemblyStructure(draft);
  if (structural.isNotEmpty) {
    return AssemblyPreviewResult(
      bundleLabel: null,
      totalValueMinor: 0,
      lines: const [],
      errors: structural,
    );
  }
  final errors = <AssemblyValidationError>[];
  final lines = <AssemblyPreviewLine>[];
  String? bundleLabel;
  var totalValue = 0;
  final warehouse = await t_warehouseByIdTx(db, warehouseId);
  if (warehouse == null) {
    errors.add(AssemblyWarehouseMissing(warehouseId));
  } else if (!warehouse.isActive) {
    errors.add(AssemblyWarehouseInactive(warehouse.name));
  }
  final bundle = await t_itemByIdTx(db, bundleItemId);
  if (bundle == null) {
    errors.add(AssemblyBundleItemMissing(bundleItemId));
  } else {
    bundleLabel =
        itemDisplayLabel(bundle['name'] as String, bundle['sku'] as String);
    if ((bundle['is_active'] as int) == 0) {
      errors.add(AssemblyBundleItemInactive(bundleLabel));
    } else if ((bundle['kind'] as String) != 'bundle') {
      errors.add(AssemblyBundleItemNotBundle(bundleLabel));
    } else {
      // س115: حرس مستوى الناتج بالمعاينة أيضاً — المعاينة هي
      // التنفيذ (D-183) فما يُرى من الأخطاء هو ما سيرفض بالترحيل.
      final levelError = await t_assemblyLevelErrorTx(db, draft, bundle);
      if (levelError != null) {
        errors.add(levelError);
      }
    }
  }
  if (errors.isEmpty) {
    final recipe = await t_bundleRecipeTx(db, bundleItemId);
    if (recipe.isEmpty) {
      errors.add(const AssemblyRecipeRequired());
    }
    for (var i = 0; i < recipe.length; i++) {
      final r = recipe[i];
      final compId = r['component_item_id'] as int;
      final kind = r['kind'] as String;
      final label =
          itemDisplayLabel(r['name'] as String, r['sku'] as String);
      if ((r['is_active'] as int) == 0) {
        errors.add(AssemblyComponentInactive(i, label));
        continue;
      }
      if (kind == 'bundle') {
        errors.add(AssemblyComponentIsBundle(i, label));
        continue;
      }
      if (kind == 'service') {
        // F-212/F-211 — الحد الصادق: المكوّن الخدمي لا يُسحب في
        // التجميع (لا مخزون له ولا قيمة داخل 113 — قيمته من صميم
        // البيع لا البناء) فيظهر بالمعاينة عِلمَه بلا قيمة ولا طلب.
        lines.add(AssemblyPreviewLine(
          itemId: compId,
          label: label,
          isService: true,
          qtyNeeded: 0,
          qtyAvailable: 0,
          valueMinor: 0,
        ));
        continue;
      }
      final needed = (r['qty_base'] as int) * qtyBundles;
      final (qty, value) = await t_stockBalanceTx(db, compId, warehouseId);
      final estimate = wacExitValue(value, qty, needed);
      // ن-35 (س323): المعاينة تعلن المتاح بعد الحجز لا الرصيد الخام.
      final (previewAvailable, _) = await t_availableQtyTx(db,
          itemId: compId, warehouseId: warehouseId);
      lines.add(AssemblyPreviewLine(
        itemId: compId,
        label: label,
        isService: false,
        qtyNeeded: needed,
        qtyAvailable: previewAvailable,
        valueMinor: estimate,
      ));
      totalValue += estimate;
      // سادساً (س325): القرار النقي الموحد (F-042).
      final previewSufficiency =
          decideStockSufficiency(requestedQty: needed, availableQty: previewAvailable);
      if (!previewSufficiency.sufficient) {
        errors.add(AssemblyComponentInsufficient(
          index: i,
          componentLabel: label,
          neededQty: needed,
          onHandQty: previewAvailable,
        ));
      }
    }
  }
  return AssemblyPreviewResult(
    bundleLabel: bundleLabel,
    totalValueMinor: totalValue,
    lines: lines,
    errors: errors,
  );
}

  /// ترحيل مستند التجميع (F-211) — بلا مسودة (نمط س-18): المكونات
  /// تُسحب من رصيد المستودع بكميات الوصفة × العدد بالمتوسط الحاكم
  /// بالامتصاص (F-047/D-067) بحماية السالب (F-042)، والناتج يدخل
  /// جاهزاً بقيمة مكوناته المسحوبة حصراً — **بلا قيد محاسبي** فمجموع
  /// قيمة 113 ثابت قبل وبعد (الثابت F-178، بروح النقل D-185)، والرقم
  /// من التسلسل السنوي المستقل داخل المعاملة ذاتها (07 §1.9).
Future<int> tAssemblyPost(DiqqahDatabase db, AssemblyDraft draft) async {
  final structural = validateAssemblyStructure(draft);
  if (structural.isNotEmpty) {
    throw AssemblyValidationException(structural);
  }
  return db.transaction(() async {
    final errors = await t_collectAssemblyErrors(db, draft);
    if (errors.isNotEmpty) {
      throw AssemblyValidationException(errors);
    }
    final recipe = await t_bundleRecipeTx(db, draft.bundleItemId);
    final now = DateTime.now().millisecondsSinceEpoch;
    // خطة الخروج أولاً بقراءات الآنية — قيمة الناتج مجموع الخارج
    // حصراً فالرأس يُزرع بقيَمته النهائية (الرأس مجمّد لا يُحدَّث —
    // نمط F-140) والمكوّن الواحد سطراً واحداً بتفرد الوصفة.
    final exits = <(int, int, int)>[]; // (componentItemId, needed, exit)
    var totalValue = 0;
    for (final r in recipe) {
      if ((r['kind'] as String) == 'service') {
        // F-212/F-211 — الحد الصادق: الخدمة بلا مخزون ولا قيمة
        // بنائية (عِلمَها بالمعاينة) — لا سطر ولا حركة ولا قيمة.
        continue;
      }
      final compId = r['component_item_id'] as int;
      final needed = (r['qty_base'] as int) * draft.qtyBundles;
      final (qty, value) =
          await t_stockBalanceTx(db, compId, draft.warehouseId);
      final exit = wacExitValue(value, qty, needed);
      exits.add((compId, needed, exit));
      totalValue += exit;
    }
    final year = yearOfIsoDate(draft.dateText);
    final number = formatDocumentNumber(
        year,
        await v_advanceSequenceWithinTx(db, 'assembly', year),
        counterWidth: await v_counterWidth(db, ));
    await db.customStatement(
      "INSERT INTO assemblies (number, assembly_date, warehouse_id, "
      "bundle_item_id, qty_base, unit_level_id, qty_doc, factor_at_entry, "
      "total_value_minor, state, uuid, "
      "created_at, updated_at, is_deleted) "
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'posted', ?, ?, ?, 0)",
      [
        number,
        draft.dateText,
        draft.warehouseId,
        draft.bundleItemId,
        draft.qtyBundles,
        draft.unitLevelId,
        draft.qtyDoc,
        draft.factorAtEntry,
        totalValue,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final docId = (await db.customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).data['id'] as int;
    for (final (compId, needed, exit) in exits) {
      final unitCost =
          needed > 0 ? roundHalfAwayFromZeroRatio(exit, needed) : 0;
      await db.customStatement(
        'INSERT INTO assembly_lines (assembly_id, item_id, qty_base, '
        'unit_cost_base_minor, value_base_minor, uuid, created_at, '
        'updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [
          docId,
          compId,
          needed,
          unitCost,
          exit,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      await db.customStatement(
        "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
        "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
        "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
        "is_deleted) VALUES (?, ?, ?, NULL, ?, ?, 'posted', "
        "'assembly', ?, ?, ?, ?, 0)",
        [
          compId,
          -needed,
          draft.warehouseId,
          -exit,
          unitCost,
          docId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      await t_upsertStockBalance(db, 
        itemId: compId,
        warehouseId: draft.warehouseId,
        qtyBaseDelta: -needed,
        valueMinorDelta: -exit,
        now: now,
      );
    }
    // الناتج يدخل جاهزاً بقيمة مكوناته المسحوبة حصراً — حتى بقيمة
    // صفرية (مكونات بلا مرجع تكلفة روح D-186) فالكمية تدخل ولا
    // القيمة، وفي الحالتين يثبت مجموع 113 (F-178).
    final bundleUnitCost = draft.qtyBundles > 0
        ? roundHalfAwayFromZeroRatio(totalValue, draft.qtyBundles)
        : 0;
    await db.customStatement(
      "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
      "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
      "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
      "is_deleted) VALUES (?, ?, NULL, ?, ?, ?, 'posted', "
      "'assembly', ?, ?, ?, ?, 0)",
      [
        draft.bundleItemId,
        draft.qtyBundles,
        draft.warehouseId,
        totalValue,
        bundleUnitCost,
        docId,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    await t_upsertStockBalance(db, 
      itemId: draft.bundleItemId,
      warehouseId: draft.warehouseId,
      qtyBaseDelta: draft.qtyBundles,
      valueMinorDelta: totalValue,
      now: now,
    );
    await v_recordDocEventTx(db, 
      entityType: 'assembly',
      table: 'assemblies',
      entityId: docId,
      action: 'posted',
    );
    return docId;
  });
}

  /// فحوص التجميع بقاعدة البيانات — المستودع موجود نشط، والصنف
  /// التجميعي موجود نشطاً تجميعياً صاحب وصفة، ومكونات الوصفة صالحة
  /// (نشطة بضاعة أو خدمة — لا تداخل تجميعي)، ومكونات البضاعة كافية
  /// (منع السالب F-042) على ما خُزّن لا على ما قيل.
Future<List<AssemblyValidationError>> t_collectAssemblyErrors(DiqqahDatabase db, 
    AssemblyDraft draft) async {
  final errors = <AssemblyValidationError>[];
  final warehouse = await t_warehouseByIdTx(db, draft.warehouseId);
  if (warehouse == null) {
    errors.add(AssemblyWarehouseMissing(draft.warehouseId));
  } else if (!warehouse.isActive) {
    errors.add(AssemblyWarehouseInactive(warehouse.name));
  }
  final bundle = await t_itemByIdTx(db, draft.bundleItemId);
  if (bundle == null) {
    errors.add(AssemblyBundleItemMissing(draft.bundleItemId));
    return errors;
  }
  final bundleLabel =
      itemDisplayLabel(bundle['name'] as String, bundle['sku'] as String);
  if ((bundle['is_active'] as int) == 0) {
    errors.add(AssemblyBundleItemInactive(bundleLabel));
    return errors;
  }
  if ((bundle['kind'] as String) != 'bundle') {
    errors.add(AssemblyBundleItemNotBundle(bundleLabel));
    return errors;
  }
  // س115: حرس مستوى الناتج بالتعبئة (نمط الفواتير س89 والإذنين
  // والتحويل س113) — المستوى من مجموعة التجميعي حصراً وعاملُه
  // يطابق العدد المدخل بالمخزونية، والمخالف مرفوض بلا كتابة —
  // والوصفة بالأساسية نص F-211 ثابت لا مساس بها.
  final levelError = await t_assemblyLevelErrorTx(db, draft, bundle);
  if (levelError != null) {
    errors.add(levelError);
    return errors;
  }
  final recipe = await t_bundleRecipeTx(db, draft.bundleItemId);
  if (recipe.isEmpty) {
    errors.add(const AssemblyRecipeRequired());
    return errors;
  }
  for (var i = 0; i < recipe.length; i++) {
    final r = recipe[i];
    final kind = r['kind'] as String;
    final label =
        itemDisplayLabel(r['name'] as String, r['sku'] as String);
    if ((r['is_active'] as int) == 0) {
      errors.add(AssemblyComponentInactive(i, label));
      continue;
    }
    if (kind == 'bundle') {
      errors.add(AssemblyComponentIsBundle(i, label));
      continue;
    }
    if (kind == 'service') continue; // F-212 — بلا مخزون ولا قيمة
    final needed = (r['qty_base'] as int) * draft.qtyBundles;
    // ن-35 (س323): سحب المكونات يفحص المتاح بعد الحجز لا الرصيد
    // الخام — فلا يُفكك محجوز مسودة بيع (كلود AS-1).
    final (componentAvailable, _) = await t_availableQtyTx(db,
        itemId: r['component_item_id'] as int,
        warehouseId: draft.warehouseId);
    if (needed > componentAvailable) {
      errors.add(AssemblyComponentInsufficient(
        index: i,
        componentLabel: label,
        neededQty: needed,
        onHandQty: componentAvailable,
      ));
    }
  }
  return errors;
}

  /// س115: فحص لقطة الناتج بالتعبئة — المستوى من مجموعة التجميعي
  /// حصراً وعاملُه ≥2 والعدد بالمخزونية يساوي المدخل × العامل
  /// (نمط حرس الفواتير س89). NULL = صالحة، وإلا خطأها الجاهز.
Future<AssemblyValidationError?> t_assemblyLevelErrorTx(DiqqahDatabase db, 
    AssemblyDraft draft, Map<String, Object?> bundle) async {
  final levelId = draft.unitLevelId;
  if (levelId == null) return null;
  final groupId = bundle['unit_group_id'] as int?;
  var levelValid = false;
  var levelFactor = 0;
  if (groupId != null) {
    final levelRows = await db.customSelect(
      'SELECT group_id, factor FROM unit_group_levels '
      'WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(levelId)],
    ).get();
    if (levelRows.isNotEmpty &&
        levelRows.first.data['group_id'] as int == groupId) {
      levelFactor = levelRows.first.data['factor'] as int;
      levelValid = levelFactor >= 2;
    }
  }
  final qtyDoc = draft.qtyDoc ?? 0;
  final factor = draft.factorAtEntry ?? 0;
  if (!levelValid ||
      qtyDoc <= 0 ||
      factor != levelFactor ||
      draft.qtyBundles != qtyDoc * factor) {
    return AssemblyLevelInvalid(itemDisplayLabel(
        bundle['name'] as String, bundle['sku'] as String));
  }
  return null;
}

  /// سجل التجميعات — الأحدث أولاً برأسه بأسمائه المحسوبة ومجاميعه
  /// (قراءة عرض خالصة — التخزين يقرأ لا يحسب، نمط قراءة الإذنين)
  /// وبلقطة الناتج بالتعبئة س115 للعرض («2 (بالمستوى) = 24»).
Future<List<AssemblyListRow>> tAssembliesOf(DiqqahDatabase db, ) async {
  final rows = await db.customSelect(
    'SELECT a.id, a.number, a.assembly_date, a.state, a.qty_base, '
    'a.unit_level_id, a.qty_doc, a.factor_at_entry, '
    'a.total_value_minor, a.warehouse_id, w.name AS warehouse_name, '
    'a.bundle_item_id, i.name AS bundle_name, i.sku AS bundle_sku, '
    'COUNT(l.id) AS line_count '
    'FROM assemblies a '
    'LEFT JOIN warehouses w ON w.id = a.warehouse_id '
    'LEFT JOIN items i ON i.id = a.bundle_item_id '
    'LEFT JOIN assembly_lines l ON l.assembly_id = a.id '
    'AND l.is_deleted = 0 '
    'WHERE a.is_deleted = 0 '
    'GROUP BY a.id ORDER BY a.id DESC',
  ).get();
  return [
    for (final r in rows)
      AssemblyListRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        assemblyDate: r.data['assembly_date'] as String,
        state: r.data['state'] as String,
        qtyBase: r.data['qty_base'] as int,
        unitLevelId: r.data['unit_level_id'] as int?,
        qtyDoc: r.data['qty_doc'] as int?,
        factorAtEntry: r.data['factor_at_entry'] as int?,
        totalValueMinor: r.data['total_value_minor'] as int,
        warehouseId: r.data['warehouse_id'] as int,
        warehouseName: r.data['warehouse_name'] as String?,
        bundleItemId: r.data['bundle_item_id'] as int,
        bundleName: r.data['bundle_name'] as String?,
        bundleSku: r.data['bundle_sku'] as String?,
        lineCount: r.data['line_count'] as int,
      ),
  ];
}

  /// أسطر تجميع معين — لقطة الكلفة المخزنة (F-140) قراءة خالصة.
Future<List<AssemblyLineRow>> tAssemblyLinesOf(DiqqahDatabase db, int assemblyId) async {
  final rows = await db.customSelect(
    'SELECT l.item_id, l.qty_base, l.unit_cost_base_minor, '
    'l.value_base_minor, i.name, i.sku '
    'FROM assembly_lines l JOIN items i ON i.id = l.item_id '
    'WHERE l.assembly_id = ? AND l.is_deleted = 0 ORDER BY l.id',
    variables: [Variable.withInt(assemblyId)],
  ).get();
  return [
    for (final r in rows)
      AssemblyLineRow(
        itemId: r.data['item_id'] as int,
        itemName: r.data['name'] as String?,
        sku: r.data['sku'] as String?,
        qtyBase: r.data['qty_base'] as int,
        unitCostBaseMinor: r.data['unit_cost_base_minor'] as int,
        valueBaseMinor: r.data['value_base_minor'] as int,
      ),
  ];
}

  /// ن-75 (س358): عكس مستند تجميع مرحّل — «فك التجميع»: الجاهز يخرج
  /// بمتوسطه الجاري والمكونات تعود لخطوط مستنده (لا وصفة اليوم —
  /// الوصفة قد تتغير والعكس يتبع مستنده) بقيم «المرآة النسبية»
  /// (روح D-199): حصص متناسبة مع قيم أسطر المستند الأصلية والمجموع
  /// عين قيمة الخروج حرفاً — فثابت 113 محفوظ (F-178) وبلا أي قيد
  /// محاسبي (F-211). والمستند الجديد مرآة سالبة لأعداد معكوسه بكل
  /// حقوله (رأسٌ وكميات وقيم بإشارات معاكسة) فلا يُلتبس فكٌ بتجميع،
  /// وعكسٌ واحد لكل مستند حصراً (حرس حدث «reversed» — D-005)، وعكسُ
  /// العكس جائز فتصحيح خطأ العكس طريقه (وهو إعادة تجميع بمتوسطات
  /// اليوم: المكونات تخرج بمتوسطها الجاري والجاهز يدخل بمجموعها —
  /// عين منطق التجميع القائم). والأصل لا يُمس (F-140: لا تعديل ولا
  /// حذف — العكس بمستند لا بمحو)، وحد صادق: تجميعٌ مكوناته بلا قيمة
  /// والجاهز له قيمة قائمة يُرفض صراحةً [AssemblyReverseZeroValueConflict]
  /// — فتوزيع قيمة على أوزان صفر تسريبٌ لا يعوَّض.
Future<int> tAssemblyReverse(DiqqahDatabase db, {
  required int assemblyId,
  required String dateText,
}) async {
  if (!isValidIsoDate(dateText)) {
    throw AssemblyValidationException([AssemblyDateInvalid(dateText)]);
  }
  return db.transaction(() async {
    final doc = await db.customSelect(
      'SELECT * FROM assemblies WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(assemblyId)],
    ).getSingleOrNull();
    if (doc == null) {
      throw AssemblyValidationException(
          [AssemblyReverseTargetMissing(assemblyId)]);
    }
    final number = doc.data['number'] as String;
    if (await t_docReversedTx(db,
        entityType: 'assembly', entityId: assemblyId)) {
      throw AssemblyValidationException(
          [AssemblyReverseAlreadyReversed(number)]);
    }
    final qty = doc.data['qty_base'] as int;
    final qtyAbs = qty.abs();
    final warehouseId = doc.data['warehouse_id'] as int;
    final bundleItemId = doc.data['bundle_item_id'] as int;
    final lineRows = await db.customSelect(
      'SELECT * FROM assembly_lines '
      'WHERE assembly_id = ? AND is_deleted = 0 ORDER BY id',
      variables: [Variable.withInt(assemblyId)],
    ).get();
    final bundleRow = await t_itemByIdTx(db, bundleItemId);
    final bundleLabel = bundleRow == null
        ? '$bundleItemId'
        : itemDisplayLabel(bundleRow['name'] as String,
            bundleRow['sku'] as String? ?? '');
    // حصص المكونات: (معرف، كمية موقعة، قيمة موقعة) — الإشارة اتجاه
    // الحركة (عودة موجبة لفك التجميع وسالبة لإعادة تجميع العكس).
    final components = <(int, int, int)>[];
    int bundleMoveValue;
    if (qty > 0) {
      // فك تجميع: الجاهز يخرج بمتوسطه الجاري (بعد الحجز — ن-35) —
      // والمكونات تعود بحصص «المرآة النسبية» من قيمة الخروج.
      final (bundleQty, bundleValue) =
          await t_stockBalanceTx(db, bundleItemId, warehouseId);
      final (bundleAvailable, _) = await t_availableQtyTx(db,
          itemId: bundleItemId, warehouseId: warehouseId);
      if (qtyAbs > bundleAvailable) {
        throw AssemblyValidationException([AssemblyReverseBundleInsufficient(
          bundleLabel: bundleLabel,
          neededQty: qtyAbs,
          onHandQty: bundleAvailable,
        )]);
      }
      final exitValue = wacExitValue(bundleValue, bundleQty, qtyAbs);
      var totalWeight = 0;
      for (final l in lineRows) {
        totalWeight += (l.data['value_base_minor'] as int).abs();
      }
      if (exitValue > 0 && totalWeight == 0) {
        throw const AssemblyValidationException(
            [AssemblyReverseZeroValueConflict()]);
      }
      final plan = planAssemblyReverse(
        bundleQty: qtyAbs,
        bundleExitValueMinor: exitValue,
        lines: [
          for (final l in lineRows)
            AssemblyReverseLineInput(
              componentItemId: l.data['item_id'] as int,
              qtyBack: (l.data['qty_base'] as int).abs(),
              weightMinor: (l.data['value_base_minor'] as int).abs(),
            ),
        ],
      );
      for (final c in plan.components) {
        components.add((c.componentItemId, c.qtyBack, c.valueMinor));
      }
      bundleMoveValue = -exitValue;
    } else {
      // عكس العكس — إعادة تجميع: المكونات تخرج بمتوسطاتها الجارية
      // (بعد الحجز) والجاهز يدخل بمجموعها (عين منطق التجميع F-211).
      var bundleTotal = 0;
      for (var i = 0; i < lineRows.length; i++) {
        final l = lineRows[i];
        final compId = l.data['item_id'] as int;
        final needed = (l.data['qty_base'] as int).abs();
        final compRow = await t_itemByIdTx(db, compId);
        final compLabel = compRow == null
            ? '$compId'
            : itemDisplayLabel(compRow['name'] as String,
                compRow['sku'] as String? ?? '');
        final (compAvailable, _) = await t_availableQtyTx(db,
            itemId: compId, warehouseId: warehouseId);
        if (needed > compAvailable) {
          throw AssemblyValidationException([AssemblyComponentInsufficient(
            index: i,
            componentLabel: compLabel,
            neededQty: needed,
            onHandQty: compAvailable,
          )]);
        }
        final (compQty, compValue) =
            await t_stockBalanceTx(db, compId, warehouseId);
        final exit = wacExitValue(compValue, compQty, needed);
        components.add((compId, -needed, -exit));
        bundleTotal += exit;
      }
      bundleMoveValue = bundleTotal;
    }
    // المستند الجديد: مرآة سالبة لأعداد معكوسه — رأسٌ وكميات وقيم
    // (total_value عين القيمة المنقولة على الجاهز بإشارتها: فكٌ يخصم
    // وإعادةُ تجميع تضيف).
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(dateText);
    final newNumber = formatDocumentNumber(
        year,
        await v_advanceSequenceWithinTx(db, 'assembly', year),
        counterWidth: await v_counterWidth(db, ));
    final newQty = -qty;
    await db.customStatement(
      "INSERT INTO assemblies (number, assembly_date, warehouse_id, "
      "bundle_item_id, qty_base, unit_level_id, qty_doc, factor_at_entry, "
      "total_value_minor, state, uuid, created_at, updated_at, is_deleted) "
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'posted', ?, ?, ?, 0)",
      [
        newNumber,
        dateText,
        warehouseId,
        bundleItemId,
        newQty,
        doc.data['unit_level_id'] as int?,
        doc.data['qty_doc'] as int?,
        doc.data['factor_at_entry'] as int?,
        bundleMoveValue,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final newId = (await db.customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).data['id'] as int;
    // حركة الجاهز بإشارة رأس المستند الجديد وقيمته المنقولة معه —
    // والاتجاه بعرف الحركات (05 §117): الخروج من المستودع إلى العدم
    // والدخول من العدم إليه (عين صورتي التجميع القائم).
    if (newQty < 0) {
      await db.customStatement(
        "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
        "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
        "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
        "is_deleted) VALUES (?, ?, ?, NULL, ?, ?, 'posted', "
        "'assembly', ?, ?, ?, ?, 0)",
        [
          bundleItemId,
          newQty,
          warehouseId,
          bundleMoveValue,
          qtyAbs > 0
              ? roundHalfAwayFromZeroRatio(bundleMoveValue.abs(), qtyAbs)
              : 0,
          newId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    } else {
      await db.customStatement(
        "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
        "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
        "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
        "is_deleted) VALUES (?, ?, NULL, ?, ?, ?, 'posted', "
        "'assembly', ?, ?, ?, ?, 0)",
        [
          bundleItemId,
          newQty,
          warehouseId,
          bundleMoveValue,
          qtyAbs > 0
              ? roundHalfAwayFromZeroRatio(bundleMoveValue.abs(), qtyAbs)
              : 0,
          newId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
    await t_upsertStockBalance(db,
      itemId: bundleItemId,
      warehouseId: warehouseId,
      qtyBaseDelta: newQty,
      valueMinorDelta: bundleMoveValue,
      now: now,
    );
    // حركات المكونات وأرصدتها — الكمية والقيمة بإشارتيهما معاً
    // (عودة موجبة لفك التجميع وسالبته لإعادة تجميع العكس)، والاتجاه
    // بعرف الحركات كالجاهز: الخروج من المستودع والدخول إليه.
    for (final (compId, qtySigned, valueSigned) in components) {
      final unitCost = qtySigned != 0
          ? roundHalfAwayFromZeroRatio(valueSigned.abs(), qtySigned.abs())
          : 0;
      await db.customStatement(
        'INSERT INTO assembly_lines (assembly_id, item_id, qty_base, '
        'unit_cost_base_minor, value_base_minor, uuid, created_at, '
        'updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)',
        [newId, compId, qtySigned, unitCost, valueSigned,
         const Uuid().v4(), now, now],
      );
      if (qtySigned < 0) {
        await db.customStatement(
          "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
          "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
          "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
          "is_deleted) VALUES (?, ?, ?, NULL, ?, ?, 'posted', "
          "'assembly', ?, ?, ?, ?, 0)",
          [compId, qtySigned, warehouseId, valueSigned, unitCost,
           newId, const Uuid().v4(), now, now],
        );
      } else {
        await db.customStatement(
          "INSERT INTO stock_moves (item_id, qty_base, from_warehouse_id, "
          "to_warehouse_id, value_base_minor, unit_cost_base_minor, state, "
          "ref_doc_type, ref_doc_id, uuid, created_at, updated_at, "
          "is_deleted) VALUES (?, ?, NULL, ?, ?, ?, 'posted', "
          "'assembly', ?, ?, ?, ?, 0)",
          [compId, qtySigned, warehouseId, valueSigned, unitCost,
           newId, const Uuid().v4(), now, now],
        );
      }
      await t_upsertStockBalance(db,
        itemId: compId,
        warehouseId: warehouseId,
        qtyBaseDelta: qtySigned,
        valueMinorDelta: valueSigned,
        now: now,
      );
    }
    await v_recordDocEventTx(db,
      entityType: 'assembly',
      table: 'assemblies',
      entityId: newId,
      action: 'posted',
    );
    await v_recordDocEventTx(db,
      entityType: 'assembly',
      table: 'assemblies',
      entityId: assemblyId,
      action: 'reversed',
    );
    return newId;
  });
}

