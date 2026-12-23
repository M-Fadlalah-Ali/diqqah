/// قسم سياسات البيع بالإعدادات (س233 — D-230، المرحلة أ/1 من خارطة
/// الطريق الخماسية): بطاقتا مسودات البيع (س102/س164) وسقف عهدة
/// المندوبين (س105) — المتن بنصوص دفعاته حرفاً والقسم بقائمة D-218
/// القائمة (وخانتا المرحلة ج — السطر الحر وملاحظات السطور —
/// تلحقان به لاحقاً بقرار D-235).
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import '../input_formatters.dart';
import '../cost_mechanism_display.dart';
import '../l10n/app_strings.dart';

/// قسم سياسات البيع — خيارا المنشأة ببطاقة المسودات وسقف العهدة.
///
/// س386 (الدفعة الآلية للصلاحيات 3/4 — SE-1): سياسات المنشأة الحساسة
/// (سقف العهدة ضابط فصل مهام، والمسودة فوق المتاح، والسطر الحر،
/// وتبنّي آخر سعر، وحجز المسودات، وآلية الكلفة) بيد المدير حصراً —
/// فغير المدير يرى القيم ظاهرة بقلمٍ معطّل وسطر إفصاح يسمّي الحقيقة
/// (إظهار الواقع F-016 — لا إخفاء ولا صمت)، والمحرك يحرس الكتابة
/// بنفسه من درب آخر (نمط ث-12)، والجلسة الخالية تمر بعرفها.
class SalesSection extends StatefulWidget {
  final DiqqahDatabase db;

  /// س386/SE-1: المدير وحده يحمل القلم — القيم مقروءة لكل من يفتح.
  final bool isManager;

  const SalesSection({super.key, required this.db, required this.isManager});

  @override
  State<SalesSection> createState() => _SalesSectionState();
}

class _SalesSectionState extends State<SalesSection> {
  bool _busy = false;

  /// س102 ثم س164: خيار حجز كميات مسودات البيع — يُقرأ النافذ عند
  /// الفتح من app_meta (نمط عرض العدّاد)، والغائب مطفأ (السلوك القائم).
  bool _heldReserve = false;

  /// س164: خيار «مسودة أكبر من المتاح» — يُقرأ النافذ عند الفتح
  /// (نمط أخيه أعلاه)، والغائب مطفأ (فحص الإنشاء القائم باقٍ).
  bool _draftOverStock = false;

  /// س237 (المرحلة ج — D-235): خانتا سطور الفاتورة — السطر الحر
  /// وملاحظات السطور (تقرؤهما شاشة التحرير فور فتحها).
  bool _freeLine = false;
  bool _lineNotes = false;

  /// س105: سقف عهدة المندوبين — يُقرأ النافذ عند الفتح (نمط العدّاد
  /// D-169)، والفراغ أو الصفر بلا سقف (سلوك س104 القائم افتراضاً).
  final _custodyCapController = TextEditingController();

  /// D-287 (س272): خيار «تبنّي آخر سعر للطرف» — الافتراضي المعتمد
  /// بكلمة المالك سعر البطاقة دائماً («الافتراضي دائماً سعر البطاقة»)
  /// — فالخيار استثناء يفعله من شاء.
  bool _adoptLastPrice = false;
  String? _custodyCapResult;

  /// D-312 (س281 — الموجة 6 الدفعة 3): آلية الكلفة المشتقة المعتمدة —
  /// تُعدّ من هنا حصراً (لا زر إعادة احتساب بوجهٍ من الواجهات — لا
  /// شيء يُعاد احتسابه أصلاً فالكلفة مشتقة حية وقت العرض D-310) —
  /// والغائب الافتراضي المعتمد: الوسطي (D-310 بحرفه).
  CostMechanism _costMechanism = CostMechanism.average;

  @override
  void initState() {
    super.initState();
    _loadHeldReserve();
    _loadCustodyCap();
  }

  @override
  void dispose() {
    _custodyCapController.dispose();
    super.dispose();
  }

  /// قراءة خيارَي مسودات البيع النافذَين عند الفتح وبعد كل استعادة
  /// (onRestored يعيد بناء الشاشة فتُقرأ من جديد) — نمط _loadCounterWidth ذاته.
  Future<void> _loadHeldReserve() async {
    final on = await widget.db.heldInvoicesReserveQty();
    final over = await widget.db.invoiceDraftOverStock();
    // س237 (المرحلة ج): خانتا سطور الفاتورة تُقرآن معهما.
    final free = await widget.db.invoiceFreeLineAllowed();
    final notes = await widget.db.invoiceLineNotesEnabled();
    // D-287: خيار تبنّي آخر سعر مع القراءات الأولى.
    final adoptLast = await widget.db.adoptLastPartyPrice();
    // D-312: آلية الكلفة المشتقة مع القراءات الأولى (الغريب كالغائب
    // يعيد الافتراضي الوسطي بيد المجال — D-310).
    final costKey = await widget.db.costMechanismKey();
    if (!mounted) return;
    setState(() {
      _heldReserve = on;
      _draftOverStock = over;
      _freeLine = free;
      _lineNotes = notes;
      _adoptLastPrice = adoptLast;
      _costMechanism = CostMechanism.fromStorage(costKey);
    });
  }

  /// س105: قراءة السقف النافذ عند الفتح وبعد كل استعادة — الوحّدة
  /// الصغرى معروضة مفصولة (D-102) والصفر فراغاً بلسان «بلا سقف».
  Future<void> _loadCustodyCap() async {
    final cap = await widget.db.heldReceiptCustodyCap();
    if (!mounted) return;
    setState(() {
      _custodyCapController.text = cap > 0 ? groupDigits(cap) : '';
      _custodyCapResult = null;
    });
  }

  /// س303 (D-310/D-312): لسان آلية الكلفة — المشترك بلسان الأسس
  /// القائم (costMechanismLabel) فالخيارات بلسان واحد مع البطاقة
  /// والكشوف.
  String _mechanismLabel(CostMechanism m) => costMechanismLabel(m);

  /// حفظ السقف بعد تدقيقه — الفراغ صفر (بلا سقف) والمشوّه رفضٌ بلسان
  /// عربي بلا كتابة (وحرز التخزين ثانٍ بالسالب — نمط العدّاد D-169).
  Future<void> _saveCustodyCap() async {
    final text = _custodyCapController.text.trim();
    final cap = text.isEmpty ? 0 : parseGroupedInt(text, fallback: -1);
    if (cap < 0) {
      setState(() => _custodyCapResult =
          S.custodyCapInvalid);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.db.setHeldReceiptCustodyCap(cap);
      if (!mounted) return;
      setState(() {
        _custodyCapController.text = cap > 0 ? groupDigits(cap) : '';
        _custodyCapResult = cap > 0
            ? S.custodyCapSaved(groupDigits(cap))
            : S.custodyCapCleared;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // س386/SE-1: سطر الإفصاح لغير المدير — القيم ظاهرة والقلم
        // معطّل والسبب معلن (إظهار الواقع F-016).
        if (!widget.isManager)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              S.settingsManagerOnlyPolicies,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        // ── س303 (الموجة 6 الدفعة 3 — D-310/D-312): بطاقة الكلفة
        // المشتقة وآليتها — الآلية تُعدّ من هنا حصراً فلا زر إعادة
        // احتساب بوجهٍ من الواجهات (لا شيء يُعاد احتسابه أصلاً —
        // الكلفة مشتقة حية وقت العرض بجواب س280 النافذ). ──
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(S.costMechanismCardTitle,
                    style: Theme.of(context).textTheme.titleMedium),
                // د2 (س309): الشرح الثابت حُذف — لا شرح داخل الواجهة.
                const SizedBox(height: 8),
                DropdownButtonFormField<CostMechanism>(
                  key: const ValueKey('cost_mechanism_setting'),
                  initialValue: _costMechanism,
                  decoration: InputDecoration(
                    labelText: S.costMechanismSettingLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final m in CostMechanism.values)
                      DropdownMenuItem<CostMechanism>(
                        value: m,
                        child: Text(_mechanismLabel(m)),
                      ),
                  ],
                  onChanged: (_busy || !widget.isManager)
                      ? null
                      : (m) async {
                          if (m == null) return;
                          // D-312: الضبط من الإعدادات حصراً — القيمة
                          // النصية حرفاً والتفسير بيد المجال عند القراءة.
                          await widget.db.setCostMechanismKey(m.storageKey);
                          if (!mounted) return;
                          setState(() => _costMechanism = m);
                        },
                ),
              ],
            ),
          ),
        ),

        // ── س237 (المرحلة ج — D-235): بطاقة سطور الفاتورة — خانتا
        // سياسات البيع: السطر الحر وملاحظات السطور. ──
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(S.invoiceLinesCardTitle,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(S.freeLineSettingTitle),
                  value: _freeLine,
                  onChanged: widget.isManager
                      ? (v) async {
                          await widget.db.setInvoiceFreeLineAllowed(v);
                          if (!mounted) return;
                          setState(() => _freeLine = v);
                        }
                      : null,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(S.lineNotesSettingTitle),
                  value: _lineNotes,
                  onChanged: widget.isManager
                      ? (v) async {
                          await widget.db.setInvoiceLineNotesEnabled(v);
                          if (!mounted) return;
                          setState(() => _lineNotes = v);
                        }
                      : null,
                ),
                // D-287 (س272): تبنّي آخر سعر للطرف — الافتراضي سعر
                // البطاقة (نسخٌ لافتراض F-146/D-183 القديم الذي كان
                // يقدّم الأخير على المرجعي بلا خيار).
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(S.adoptLastPriceTitle),
                  value: _adoptLastPrice,
                  onChanged: widget.isManager
                      ? (v) async {
                          await widget.db.setAdoptLastPartyPrice(v);
                          if (!mounted) return;
                          setState(() => _adoptLastPrice = v);
                        }
                      : null,
                ),
              ],
            ),
          ),
        ),

        // ── س164: بطاقة مسودات البيع — خيارا المنشأة معاً: الحجز
        // (س102 بمفتاحه الباقي حرفاً) صار بتابع المسودة بعد إلغاء
        // التعليق، و«مسودة أكبر من المتاح» نقطة المالك الخامسة:
        // تُحفظ المسودة التزاماً غير معلن والحاكم لحظة الترحيل.
        // إعدادا منشأة في القاعدة (app_meta) لا جهاز، والحجز محسوب
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  S.salesDraftsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                // د2 (س309): الشرح الثابت حُذف — لا شرح داخل الواجهة.
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title:  Text(S.draftsHoldStock),
                  value: _heldReserve,
                  onChanged: (_busy || !widget.isManager)
                      ? null
                      : (v) async {
                          await widget.db.setHeldInvoicesReserveQty(v);
                          if (mounted) setState(() => _heldReserve = v);
                        },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title:  Text(S.allowDraftOverStock),
                  value: _draftOverStock,
                  onChanged: (_busy || !widget.isManager)
                      ? null
                      : (v) async {
                          await widget.db.setInvoiceDraftOverStock(v);
                          if (mounted) setState(() => _draftOverStock = v);
                        },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // ── س105: بطاقة سقف عهدة المندوبين — دفعة المندوب الرابعة:
        // ما يحمله المندوب الواحد من تحصيلات معلقة له سقفٌ من المنشأة
        // لا سكوت شيفرة، إعداد قاعدةٍ (app_meta) فيسري على كل مستخدميها
        // (عرف س102)، والفرض عند التعليق بالمحرك ذاته لا الواجهة.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  S.agentCollectionsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                // د2 (س309): الشرح الثابت حُذف — لا شرح داخل الواجهة.
                const SizedBox(height: 8),
                TextField(
                  controller: _custodyCapController,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [ThousandsSeparatorInputFormatter()],
                  readOnly: !widget.isManager,
                  decoration:  InputDecoration(
                    labelText: S.custodyCapLabel,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: (_busy || !widget.isManager) ? null : _saveCustodyCap,
                  child:  Text(S.saveCustodyCap),
                ),
                if (_custodyCapResult != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_custodyCapResult!),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
