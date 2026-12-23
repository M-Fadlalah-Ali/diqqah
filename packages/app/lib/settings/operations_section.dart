/// قسم العمليات بالإعدادات (س233 — D-230، المرحلة أ/1 من خارطة الطريق
/// الخماسية): الترقيم (D-169 — س56) والعملات (الدفعة 34) وقوالب الطباعة
/// (س119) والعمل الجماعي (د6) واستيراد البيانات (س140) والتشخيص (س107)
/// — المتن بنصوص دفعاته حرفاً والتشخيص أخيرة القائمة بعرف درس
/// D-098/س107 باقياً.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import '../currencies_screen.dart';
import '../diagnostics_screen.dart';
import '../dq_log.dart';
import '../import_screen.dart';
import '../l10n/app_strings.dart';
import '../print_copies.dart' show PrintTemplatesCard;
import '../sync_work_screen.dart' show SyncWorkCard;

/// قسم العمليات — أفعال المنشأة الجارية، والتشخيص آخرها.
class OperationsSection extends StatefulWidget {
  final DiqqahDatabase db;

  /// س140 (D-208/§25.3): استيراد البيانات للمدير حصراً في v1 —
  /// الاستيراد الكبير بالحرس المديري عرف §8-5.
  final bool isManager;

  const OperationsSection({
    super.key,
    required this.db,
    required this.isManager,
  });

  @override
  State<OperationsSection> createState() => _OperationsSectionState();
}

class _OperationsSectionState extends State<OperationsSection> {
  bool _busy = false;

  /// س2 (موجة م8-1): فحص سلامة البيانات — حارس النقر المزدوج عن زره
  /// وبوابته معاً.
  bool _integrityBusy = false;

  /// ── بطاقة الترقيم (D-169 — س56): عرض عدّاد الترقيم بعد السنة —
  /// يُقرأ النافذ عند الفتح ويُحفظ مدققاً 3..8 في app_meta، ومعاينة
  /// حية قبل الحفظ، والأرقام الصادرة لا تُمسّ بالتغيير أبداً.
  final _counterWidthController = TextEditingController();
  int _counterWidth = kDefaultCounterWidth;

  /// D-283 (س272): خيار ترتيب نتائج البحث الموحد — خيار عالمي واحد
  /// يسري على الأطراف والأصناف معاً (يُقرأ عند الفتح).
  SearchResultOrder _searchOrder = SearchResultOrder.closest;

  @override
  void initState() {
    super.initState();
    _loadCounterWidth();
  }

  @override
  void dispose() {
    _counterWidthController.dispose();
    super.dispose();
  }

  /// قراءة العرض النافذ (D-169) عند الفتح وبعد كل استعادة.
  Future<void> _loadCounterWidth() async {
    final width = await widget.db.counterWidth();
    // D-283: خيار الترتيب الموحد مع قراءة العدّاد الأولى.
    final orderKey = await widget.db.searchResultOrderKey();
    if (!mounted) return;
    setState(() {
      _counterWidth = width;
      _searchOrder = SearchResultOrder.fromStorage(orderKey);
      _counterWidthController.text = '$width';
    });
  }

  /// المعاينة الحية — المدخل يعرض إن كان ضمن النطاق وإلا القيمة المحفوظة،
  /// والمثال رقم 1 من سنة اليوم دائماً (formatDocumentNumber نفسها التي
  /// يولّد بها المحرك فلا معاينة تخالف الواقع).
  String _counterWidthPreview() {
    final parsed = int.tryParse(_counterWidthController.text.trim());
    final width = (parsed != null && isValidCounterWidth(parsed))
        ? parsed
        : _counterWidth;
    return formatDocumentNumber(DateTime.now().year, 1, counterWidth: width);
  }

  /// حفظ العرض بعد تدقيقه — خارج 3..8 رفض برسالة عربية بلا كتابة
  /// (وحرس setCounterWidth ثانٍ في التخزين).
  Future<void> _saveCounterWidth() async {
    final parsed = int.tryParse(_counterWidthController.text.trim());
    if (parsed == null || !isValidCounterWidth(parsed)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(S.counterDigitsRange(kCounterWidthMin, kCounterWidthMax)),
      ));
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.db.setCounterWidth(parsed);
      if (!mounted) return;
      setState(() => _counterWidth = parsed);
      ScaffoldMessenger.of(context).showSnackBar( SnackBar(
        content: Text(S.counterDigitsSaved),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// استيراد البيانات (D-208/§25.3 — س140): بطاقة البند وبابها
  /// الوحيد لشاشة الاستيراد — الأطراف والأصناف في دفعة النواة.
  Widget _importDataCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              S.dataImportTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            // د2 (س309): كشف «كيف يعمل؟» حُذف كاملاً — لا شرح داخل
            // الواجهة (قانون الطابور المرقّم) والدليل الخارجي مرجعه.
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ImportScreen(db: widget.db),
                  ),
                );
              },
              icon: const Icon(Icons.import_export),
              label:  Text(S.openImportScreen),
            ),
          ],
        ),
      ),
    );
  }

  /// س2 (موجة م8-1): بطاقة فحص سلامة البيانات — زر فحص عند الطلب
  /// يُري المخالفات القائمة (مكرر بعد توحيد الكتابة / بيانات غير
  /// منقّاة) ثم إصلاح غير المنقّى بموافقة صريحة؛ المكرر قرار المالك
  /// بطاقةً بطاقة. للمدير حصراً كالاستيراد — كتابة محتملة على القاعدة
  /// (عرف §8-5).
  Widget _dataIntegrityCard() {
    return Card(
      key: const ValueKey('settings_data_integrity'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              S.dataIntegrityTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: _integrityBusy ? null : _runIntegrityCheck,
              child: Text(S.dataIntegrityCheckNow),
            ),
          ],
        ),
      ),
    );
  }

  /// الفحص (س2/م8-1): قراءة خالصة — تقرير بالحوار، والإصلاح الآلي
  /// خلف بوابة تأكيد مستقلة فلا كتابة بلا موافقة.
  Future<void> _runIntegrityCheck() async {
    setState(() => _integrityBusy = true);
    try {
      final report = await widget.db.dataIntegrityCheck();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(S.dataIntegrityTitle),
          content: report.isClean
              ? Text(S.dataIntegrityCheckClean)
              : SizedBox(
                  width: double.maxFinite,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.dataIntegrityCheckCounts(
                            report.duplicateCount, report.uncleanCount)),
                        const SizedBox(height: 8),
                        for (final issue in report.issues.take(12))
                          Text('• ${issue.description}'),
                        if (report.issues.length > 12)
                          Text(S.dataIntegrityCheckMore(
                              report.issues.length - 12)),
                      ],
                    ),
                  ),
                ),
          actions: [
            if (report.autoFixable.isNotEmpty)
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  _confirmIntegrityFix(report.autoFixable.length);
                },
                child: Text(S.dataIntegrityFixAction),
              ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(S.homeCloseAction),
            ),
          ],
        ),
      );
    } catch (e) {
      await dqLog(widget.db, e, context: 'settings.integrity_check');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.dataIntegrityCheckFailed(e, dqTag(e)))),
      );
    } finally {
      if (mounted) setState(() => _integrityBusy = false);
    }
  }

  /// بوابة موافقة المالك (س2/م8-1): التأكيد الصريح قبل أي كتابة —
  /// ثم الإصلاح ثم فحص جديد يري النتيجة.
  Future<void> _confirmIntegrityFix(int autoFixableCount) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(S.dataIntegrityFixAction),
        content: Text(S.dataIntegrityFixConfirm(autoFixableCount)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(S.stockCountCancelShort),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(S.dataIntegrityFixProceed),
          ),
        ],
      ),
    );
    if (proceed != true) return;
    setState(() => _integrityBusy = true);
    try {
      final result = await widget.db.dataIntegrityFix();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.dataIntegrityFixDone(result.total))),
      );
      await _runIntegrityCheck();
    } catch (e) {
      await dqLog(widget.db, e, context: 'settings.integrity_fix');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.dataIntegrityCheckFailed(e, dqTag(e)))),
      );
    } finally {
      if (mounted) setState(() => _integrityBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── D-283 (س272): بطاقة ترتيب نتائج البحث الموحد — خيار عالمي
        // واحد يسري على الأطراف والأصناف معاً (بكلمة المالك: «أفضل وجود
        // خيار في الإعدادات لترتيب نتائج البحث هذه حسب الرقم أو حسب
        // اسم المادة» وبموافقته على الثلاثة) — الافتراضي «الأقرب
        // مطابقة» — و«الأكثر تداولاً» منسوخ من الترتيب نهائياً (بكلمته
        // «لا أفضل فكرة الأكثر تداولاً لا في الأطراف ولا الأصناف»).
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  S.searchOrderSettingTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                // د2 (س309): الشرح الثابت حُذف — لا شرح داخل الواجهة.
                const SizedBox(height: 8),
                // س386/SE-1: سطر الإفصاح لغير المدير فوق أول بطاقتين
                // محجوبتين (الترقيم وترتيب البحث) — القيم مقروءة
                // والقلم معطّل والسبب معلن (F-016).
                if (!widget.isManager)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      S.settingsManagerOnlyPolicies,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                // RadioGroup (جيل M3 الحديث) — بلا أعضاء مهجورة فبلا
                // ملاحظات (عرف المشروع: analyze بلا أي ملاحظة).
                // س386/SE-1: جيل RadioGroup هذا لا يقبل onChanged=null
                // فتعطيل غير المدير بغلاف غافل معتّم — القيم مقروءة
                // واللمس لا يكتب والإفصاح فوقه يسمّي الحقيقة (F-016).
                Opacity(
                  opacity: widget.isManager ? 1 : 0.6,
                  child: IgnorePointer(
                    ignoring: !widget.isManager,
                    child: RadioGroup<SearchResultOrder>(
                      groupValue: _searchOrder,
                      onChanged: (v) async {
                        if (v == null) return;
                        await widget.db.setSearchResultOrderKey(v.storageKey);
                        if (!mounted) return;
                        setState(() => _searchOrder = v);
                      },
                      child: Column(
                    children: [
                      for (final order in SearchResultOrder.values)
                        RadioListTile<SearchResultOrder>(
                          contentPadding: EdgeInsets.zero,
                          value: order,
                          title: Text(switch (order) {
                            SearchResultOrder.closest => S.searchOrderClosest,
                            SearchResultOrder.name => S.searchOrderName,
                            SearchResultOrder.number => S.searchOrderNumber,
                          }),
                        ),
                    ],
                  ),
                ),
              ),
            ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // ── بطاقة الترقيم (D-169 — س56): سنة برقمين فالعدّاد بلا فاصل،
        // وعرض العدّاد بعد السنة خانة إعداد المالك (3..8) بمعاينة حية —
        // والأرقام الصادرة لا تُمس فالتغيير للوثائق الجديدة حصراً.
        // س213 (D-218): انتقلت إلى قسم العمليات — المتن حرفاً.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  S.numberingTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                // د2 (س309): الشرح الثابت حُذف — لا شرح داخل الواجهة.
                const SizedBox(height: 12),
                TextField(
                  controller: _counterWidthController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(1),
                  ],
                  readOnly: !widget.isManager,
                  decoration:  InputDecoration(
                    labelText: S.counterDigitsLabel,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 4),
                Text(S.numberingPreview(_counterWidthPreview())),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: (_busy || !widget.isManager) ? null : _saveCounterWidth,
                  child:  Text(S.saveCounterDigits),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // الدفعة 34 (F-120/F-121، D-194): إدارة العملات وأسعار
        // الصرف — بند ظاهر لا مدفون (درس D-098)، والتعطيل بلا
        // حذف والأسعار المحفوظة لا تعدل أبداً.
        Card(
          child: ListTile(
            leading: const Icon(Icons.currency_exchange),
            title:  Text(S.currenciesTitle),
            // د2 (س309): سطر الشرح الثابت حُذف من البطاقة.
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                    builder: (_) => CurrenciesScreen(db: widget.db)),
              );
            },
          ),
        ),
        // ── س119: بطاقة قوالب طباعة الفواتير — بعد بطاقة التشخيص
        // في نهاية القائمة (الوجه الثاني للدرس: الجديد نهاية القائمة
        // فلا تُزيح بنداً ولا ميزانية سحب). فيها مفتاح إلغاء نسخة
        // أمين المستودع وقالب كل نوع بالقياس والاتجاه والأعلام.
        const PrintTemplatesCard(),
        // ── د6 (س175): بطاقة العمل الجماعي والمزامنة — نهاية القائمة
        // (درس D-098/س107: الجديد بنهاية القائمة فلا تُزيح بنداً ولا
        // ميزانية سحب): النافذة الواجهية للانضمام والأرشفة والإبطال
        // المُحالة من د5 بحدّها الصادق الموثق.
        SyncWorkCard(db: widget.db),
        const SizedBox(height: 16),
        // استيراد البيانات (D-208/§25.3 — س140): بند الإعدادات بمسار
        // «استيراد البيانات» — للمدير حصراً في v1: استيراد الانتقال
        // عملية كبرى بمعاملة واحدة تسبقها نسخة حدثية، والاستيراد
        // الكبير بالحرس المديري عرف §8-5. س213 (D-218): قسم العمليات.
        if (widget.isManager) _importDataCard(),
        // س2 (موجة م8-1): فحص سلامة البيانات — آخر القائمة قبل التشخيص
        // الثابت (درس D-098: الجديد نهاية القائمة ولا يُزحزح الأخير).
        if (widget.isManager) ...[
          const SizedBox(height: 16),
          _dataIntegrityCard(),
        ],
        const SizedBox(height: 16),
        // ── س107: بطاقة التشخيص ومرجع الأخطاء — نهاية القائمة عمداً
        // فلا تُزيح بندَ دفعات سابقة (درس ميزانية السحب D-098/س102).
        // قراءة لا إجراء: هوية النافذة وذيل سجل الأخطاء والمرجع الحي.
        // س213 (D-218): بآخر العمليات وأخيرة القائمة — الموضع الأخير
        // بعرف الدرس باقٍ لا يتزحزح.
        Card(
          child: ListTile(
            key: const ValueKey('settings_diagnostics'),
            leading: const Icon(Icons.bug_report_outlined),
            title:  Text(S.diagnosticsTitle),
            // د2 (س309): سطر الشرح الثابت حُذف من البطاقة.
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DiagnosticsScreen(db: widget.db),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
