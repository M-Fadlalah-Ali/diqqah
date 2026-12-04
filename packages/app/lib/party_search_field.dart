/// D-285 (س272): حقل الطرف القابل للكتابة — تصفية فورية أثناء الكتابة
/// في كل قوائم اختيار الطرف (محارف الفاتورة والطلب وعرض السعر وفلتر
/// الطرف بسجل الفواتير) — بكلمة المالك على شكواه: «حقل الطرف لا يفلتر
/// أثناء الكتابة» وبموافقته على التفاصيل.
///
/// المطابقة بحقول الطرف القائمة بتطبيعها العربي (PartySearchFields —
/// الاسم والرقم والهاتف)، والترتيب بخيار الإعدادات الموحد (D-283)،
/// و«عرض الكل» يفتح منتقي الطرف ملء الشاشة، والإضافة الفورية
/// (D-286) آخر الصفوف دوماً.
library;

import 'package:flutter/material.dart';
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'form_feedback.dart';
import 'l10n/app_strings.dart';

/// حقل اختيار الطرف الموحد — حالة الكتابة: حقل بحث بنتائج مصغرة
/// (خمسة + عرض الكل + إضافة فورية)، وحالة الاختيار: الاسم المثبت
/// بزر مسح للعودة إلى الكتابة.
class PartySearchField extends StatelessWidget {
  /// قائمة الأطراف المرشَّحة (الشاشة صفّتها بجهتها).
  final List<Party> parties;

  /// الطرف المختار — null يعني حالة الكتابة.
  final Party? selected;

  /// خيار الترتيب الموحد من الإعدادات (D-283).
  final SearchResultOrder order;

  /// تسمية الحقل (بلسان الشاشة: العميل/المورد).
  final String label;

  /// هل الحقل إلزامي؟ — النجمة بلون النص (D-288).
  final bool requiredField;

  final void Function(Party party)? onSelected;

  /// مسح الاختيار والعودة للكتابة.
  final VoidCallback? onCleared;

  /// الإضافة الفورية (D-286): تفتح بطاقة الطرف الكاملة معبأة الاسم
  /// والنوع من جهة المستند — ملك الشاشة الأم كاملة (البطاقة وإعادة
  /// التحميل والتثبيت).
  final Future<int?> Function(String typedName)? onQuickCreate;

  /// D-288 (س272): وسم خطأ الحقل — يُرى تحت الحقل نفسه لا فوق
  /// النموذج (بشكوى المالك: الرسالة العلوية غير مرئية).
  final String? errorText;

  const PartySearchField({
    super.key,
    required this.parties,
    required this.selected,
    required this.order,
    required this.label,
    this.requiredField = false,
    this.onSelected,
    this.onCleared,
    this.onQuickCreate,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    if (selected != null) {
      // الاختيار المثبت — الاسم وزر مسح للعودة إلى الكتابة.
      return InputDecorator(
        key: const ValueKey('party_selected_box'),
        decoration: InputDecoration(
          label: requiredField ? requiredLabel(label) : Text(label),
          border: const OutlineInputBorder(),
          suffixIcon: onCleared == null
              ? null
              : IconButton(
                  tooltip: S.cancelAction,
                  icon: const Icon(Icons.close),
                  onPressed: onCleared,
                ),
        ),
        child: Text('${selected!.number} ${selected!.name}',
            maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    }
    return PartySearchEntry(
      parties: parties,
      order: order,
      label: label,
      requiredField: requiredField,
      onSelected: onSelected,
      onQuickCreate: onQuickCreate,
      errorText: errorText,
    );
  }
}

/// حالة الكتابة — حقل النص ونتائجه المصغرة (حالة مستقلة لأن النص
/// يحتاج متحكماً حياً).
class PartySearchEntry extends StatefulWidget {
  final List<Party> parties;
  final SearchResultOrder order;
  final String label;
  final bool requiredField;
  final void Function(Party party)? onSelected;
  final Future<int?> Function(String typedName)? onQuickCreate;
  final String? errorText;

  const PartySearchEntry({
    super.key,
    required this.parties,
    required this.order,
    required this.label,
    required this.requiredField,
    this.onSelected,
    this.onQuickCreate,
    this.errorText,
  });

  @override
  State<PartySearchEntry> createState() => _PartySearchEntryState();
}

class _PartySearchEntryState extends State<PartySearchEntry> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<Party> get _matches {
    final q = _query.text.trim();
    if (q.isEmpty) return const [];
    final filtered = widget.parties.where((p) => PartySearchFields(
          name: p.name,
          number: p.number,
          phone: p.phone ?? '',
        ).matchesQuery(q));
    return orderSearchResults(
      results: filtered,
      order: widget.order,
      query: q,
      fieldsOf: (p) => [p.name, p.number],
      nameOf: (p) => p.name,
      numberOf: (p) => p.number,
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim();
    final matches = q.isEmpty ? const <Party>[] : _matches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // النتائج المصغرة فوق الحقل (درس س237) — خمسة أقصى.
        if (q.isNotEmpty) ...[
          for (final p in matches.take(5))
            ListTile(
              key: ValueKey('party_suggest_${p.id}'),
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
              leading: const Icon(Icons.person_outline),
              title: Text('${p.number} ${p.name}',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: (p.phone ?? '').isEmpty
                  ? null
                  : Text(p.phone!,
                      style: Theme.of(context).textTheme.bodySmall),
              onTap: () => _select(p),
            ),
          if (matches.isEmpty)
            Padding(
              key: const ValueKey('party_suggest_empty'),
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(S.partiesNoSearchResults,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          // «عرض الكل» — منتقي الطرف ملء الشاشة (اختيار واحد).
          ListTile(
            key: const ValueKey('party_view_all'),
            dense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
            leading: const Icon(Icons.list_outlined),
            title: Text(S.viewAllResults),
            onTap: () => _openPicker(context),
          ),
          // الإضافة الفورية (D-286) — آخر الصفوف دوماً.
          if (widget.onQuickCreate != null)
            ListTile(
              key: const ValueKey('party_create_new'),
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
              leading: const Icon(Icons.add_circle_outline),
              title: Text(S.createPartyAsNew(q)),
              onTap: () => widget.onQuickCreate!(q),
            ),
          const SizedBox(height: 4),
        ],
        TextField(
          key: const ValueKey('party_search_field'),
          controller: _query,
          decoration: InputDecoration(
            hintText: labelHint(),
            label: widget.requiredField
                ? requiredLabel(widget.label)
                : Text(widget.label),
            errorText: widget.errorText,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _onSubmitted(context),
        ),
      ],
    );
  }

  String labelHint() => S.partiesSearchHint;

  /// Enter: المطابق الوحيد يُختار مباشرة، والمتعدد يفتح المنتقي
  /// مفلتراً، والفراغ وبلا مطابقة لا يفعل شيئاً (الإضافة بالنقر
  /// على صفها صراحة — إنشاء الطرف قرار لا عادة Enter).
  Future<void> _onSubmitted(BuildContext context) async {
    final q = _query.text.trim();
    if (q.isEmpty) return;
    final matches = _matches;
    if (matches.isEmpty) return;
    if (matches.length == 1) {
      _select(matches.first);
      return;
    }
    await _openPicker(context);
  }

  void _select(Party p) {
    _query.clear();
    widget.onSelected?.call(p);
  }

  Future<void> _openPicker(BuildContext context) async {
    final q = _query.text.trim();
    final picked = await Navigator.of(context).push<Party>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _PartyPickerSheet(
          parties: widget.parties,
          order: widget.order,
          initialQuery: q,
        ),
      ),
    );
    if (picked != null) {
      _select(picked);
    }
  }
}

/// منتقي الطرف ملء الشاشة — قائمة مرشَّحة ببحثها وتطبيعها وترتيبها
/// (اختيار واحد ينقص الحقل ويغلق).
class _PartyPickerSheet extends StatefulWidget {
  final List<Party> parties;
  final SearchResultOrder order;
  final String initialQuery;

  const _PartyPickerSheet({
    required this.parties,
    required this.order,
    this.initialQuery = '',
  });

  @override
  State<_PartyPickerSheet> createState() => _PartyPickerSheetState();
}

class _PartyPickerSheetState extends State<_PartyPickerSheet> {
  late final TextEditingController _query;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<Party> get _matches {
    final q = _query.text.trim();
    if (q.isEmpty) return widget.parties;
    final filtered = widget.parties.where((p) => PartySearchFields(
          name: p.name,
          number: p.number,
          phone: p.phone ?? '',
        ).matchesQuery(q));
    return orderSearchResults(
      results: filtered,
      order: widget.order,
      query: q,
      fieldsOf: (p) => [p.name, p.number],
      nameOf: (p) => p.name,
      numberOf: (p) => p.number,
    );
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    return Scaffold(
      appBar: AppBar(title: Text(S.partyPickerTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              key: const ValueKey('party_picker_field'),
              controller: _query,
              autofocus: widget.initialQuery.isEmpty,
              decoration: InputDecoration(
                hintText: S.partiesSearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: S.cancelAction,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() => _query.clear());
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: matches.isEmpty
                ? Center(child: Text(S.partiesNoSearchResults))
                : ListView.builder(
                    itemCount: matches.length,
                    itemBuilder: (context, index) {
                      final p = matches[index];
                      return ListTile(
                        key: ValueKey('party_picker_row_${p.id}'),
                        leading: const Icon(Icons.person_outline),
                        title: Text('${p.number} ${p.name}',
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: (p.phone ?? '').isEmpty
                            ? null
                            : Text(p.phone!,
                                style:
                                    Theme.of(context).textTheme.bodySmall),
                        onTap: () => Navigator.of(context).pop(p),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
