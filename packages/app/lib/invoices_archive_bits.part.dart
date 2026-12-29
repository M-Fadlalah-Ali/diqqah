part of 'invoices_screen.dart';

// جزء من هذه المكتبة (invoices_screen.dart — قُسِّم نقلًا حرفياً بالخطوة 8-ب):
// مساعدات الأرشيف: مرشح الطرف ومنتقي المردود وبطاقة السطر وتحذير الذمم ونمط الخصم.
// تاريخ القرارات والتجارب بسجل العمل.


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
