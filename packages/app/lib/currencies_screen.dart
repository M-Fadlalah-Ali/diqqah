import 'package:flutter/material.dart';

import 'dart:convert' show utf8;
import 'dart:io' show Platform;
import 'package:file_picker/file_picker.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'session.dart';

import 'adaptive.dart';
import 'app_theme.dart' show diqqahLanesOf;
// parseMoneyMinor وdisplayRateToBase وfxRateScaleConst من المجال
// أعلاه — وMoneyInputFormatter من بيت المبالغ الموحد (م-0-1).
import 'money_field.dart' show AmountField;
import 'dq_log.dart';
import 'date_picker.dart';
import 'device_status.dart' show defaultImportDirectory;
import 'l10n/app_strings.dart';
import 'session_guard.dart';

/// شاشة العملات وأسعار الصرف — الدفعة 34 «تعدد العملات الفعلي»
/// (F-120/F-121، D-194): القائمة من currenciesOf لحظياً والإدارة بها
/// — وس146/D-209: الإضافة من الكتالوج العالمي ISO 4217 المضمّن حصراً
/// (بحث ثنائي اللغة وانتقاء يملأ الكود والاسم والرمز تلقائياً وخانات
/// الوحدة الصغرى باقتراح ISO قابل للتعديل قبل الحفظ وبعده لا تعديل
/// D-194) والمسار اليدوي (عملة خارج الكتالوج) مغلق بقرار المالك
/// ومسجل بالأفكار التطويرية المؤجلة (09 §8) — والتعطيل بحرستيه بلا
/// حذف أبداً — وأسعار الصرف التاريخية
/// مسجلة بيوم واحد لا يقبل ثانية والسجل المحفوظ لا يُعدل ولا يُحذف
/// (التجميد نمط F-140 بطبقة القاعدة — رسالة المحرك برسالتها لا صياغة
/// واجهة موازية). ولقطة المستند اليدوية باقية (D-070): الجدول يملأ
/// الافتراض فحسب — يقرأه مُدخل الفاتورة والسند من latestExchangeRate.
/// وأزرار الإضافة ظاهرة لا مدفونة (درس D-098).
/// س383 — م-0-4/CR-1: خانات كسور سعر الصرف الجائزة بالكتابة —
/// المقياس fxRateScale = 10^6 فخاناته ست، والقراءة العشرية (م-0-1)
/// تُكبَّر بهن ثم ×10^6 داخلها. (درس الجولة: تمرير المقياس مكان
/// الخانات فرشاها بمليون صفر فأفشل التحليل — الخانات لا المقياس.)
const int _fxRateMinorDigits = 6;

class CurrenciesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س444 — اختيار ملف أسعار CSV في الاختبارات بلا منتقي النظام
  /// الحقيقي (نمط pickOverride الموثق بشاشة الاستيراد).
  final Future<({String name, List<int> bytes})?> Function()? ratesCsvPickOverride;

  const CurrenciesScreen({super.key, required this.db, this.ratesCsvPickOverride});

  @override
  State<CurrenciesScreen> createState() => _CurrenciesScreenState();
}

class _CurrenciesScreenState extends State<CurrenciesScreen> {
  List<CurrencyRow>? _currencies;
  String? _notice;
  String? _error;

  // محاور حوار الإضافة (س146/D-209) — تُنشأ كل فتح وتُرمى بتفكيك
  // الحالة كله (الحقول حية حتى انقضاء حركة إغلاق الحوار — درس
  // التحكم بعد التفكيك الموثق بهذا التشطيب نفسه).
  TextEditingController? _addSearchCtrl;
  TextEditingController? _addMinorCtrl;

  // س383 — م-0-4/CR-5: المعطَّلات تُعرض بقسمهن فلا اختفاء بلا طريق.
  List<CurrencyRow>? _disabled;

  // قسم أسعار الصرف — العملة المختارة وسجلها وحقلا التسجيل.
  int? _rateCurrencyId;
  List<ExchangeRateEntry>? _rates;
  final _rateDate = TextEditingController(text: todayIsoDate());
  final _rateValue = TextEditingController();

  /// س486 (CR-3): إدارة العملات وتسجيل أسعارها فعلان مستقلان داخل
  /// الوحدة — من لا يملكهما يرى القراءة حصراً (المحرك يرفضه وحده —
  /// الآلية المزدوجة).
  late final Future<bool> _canManage = loadSession(widget.db).then(
      (s) => s?.allowsAction('currencies', kCurrenciesManageKey) ?? true);

  /// س486 (CR-3): لقطة القدرة للصفوف المبنية بلا FutureBuilder.
  bool _canManageSnapshot = true;
  late final Future<bool> _canRate = loadSession(widget.db).then(
      (s) => s?.allowsAction('currencies', kCurrenciesRateKey) ?? true);

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _rateDate.dispose();
    _rateValue.dispose();
    _addSearchCtrl?.dispose();
    _addMinorCtrl?.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final session = await loadSession(widget.db);
    _canManageSnapshot =
        session?.allowsAction('currencies', kCurrenciesManageKey) ?? true;
    final currencies = await widget.db.currenciesOf();
    final disabled = await widget.db.currenciesDisabled();
    List<ExchangeRateEntry>? rates;
    if (_rateCurrencyId != null) {
      final live = currencies.any((c) => c.id == _rateCurrencyId);
      rates = live ? await widget.db.exchangeRatesOf(_rateCurrencyId!) : null;
      if (!live) _rateCurrencyId = null;
    }
    if (!mounted) return;
    setState(() {
      _currencies = currencies;
      _disabled = disabled;
      _rates = rates;
      _error = null;
      // _notice لا تُمسح هنا — نمط الصناديق: بطاقة النجاح تبقى حتى
      // الإجراء التالي، وإلا ومضت وأفلتت قبل أن يراها المالك.
    });
  }

  /// كود عملة الأساسية من الشحنة المحملة — لسان المعاينة والحوار.
  String get _baseCode {
    for (final c in _currencies ?? const <CurrencyRow>[]) {
      if (c.isBase) return c.code;
    }
    return '';
  }

  /// س383 — م-0-4/CR-1: المعاينة الحية لسعر التسجيل — «1 USD =
  /// 13000 SYP» بسعر المقروء؛ وبلا عملة مختارة أو سعر مقروء موجب
  /// لا معاينة (لا نص كاذب بحقل فارغ).
  String? _ratePreview() {
    if (_rateCurrencyId == null) return null;
    final text = _rateValue.text.trim();
    if (text.isEmpty) return null;
    final scaled = parseMoneyMinor(text, _fxRateMinorDigits);
    if (scaled <= 0) return null;
    return S.currenciesRatePreview(
        _rateCode, displayRateToBase(scaled), _baseCode);
  }

  /// س383 — م-0-4/CR-1: كود العملة المختارة للتسجيل (فارغ بلا اختيار).
  String get _rateCode {
    final cid = _rateCurrencyId;
    if (cid == null) return '';
    for (final c in _currencies ?? const <CurrencyRow>[]) {
      if (c.id == cid) return c.code;
    }
    return '';
  }

  Future<void> _openAdd() async {
    // س146/D-209: حوار الانتقاء من الكتالوج — بلا حقول يدوية للكود
    // والاسم أصلاً (المسار اليدوي مغلق بقرار المالك)، والخانات معبأة
    // باقتراح ISO وقابلة للتعديل قبل الحفظ حصراً.
    final takenCodes = {
      for (final c in _currencies ?? const <CurrencyRow>[])
        normalizeCurrencyCode(c.code),
    };
    _addSearchCtrl?.dispose();
    _addMinorCtrl?.dispose();
    final search = _addSearchCtrl = TextEditingController();
    final minor = _addMinorCtrl = TextEditingController();
    IsoCurrency? selected;
    var results = isoCurrenciesSearch('');
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title:       Text(S.currenciesNewFromIso),
          content: SizedBox(
            width: 420,
            height: 470,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: search,
                  autofocus: true,
                  decoration:       InputDecoration(
                    labelText: S.currenciesSearchHint,
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (q) =>
                      setDialogState(() => results = isoCurrenciesSearch(q)),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: results.isEmpty
                      ?       Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            S.currenciesNoResults,
                            style: TextStyle(fontSize: 13),
                          ),
                        )
                      : ListView.builder(
                          itemCount: results.length,
                          itemBuilder: (context, index) {
                            final c = results[index];
                            final taken = takenCodes.contains(c.code);
                            final isSel = selected?.code == c.code;
                            return ListTile(
                              dense: true,
                              enabled: !taken,
                              leading: Text(
                                c.code,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              title: Text(c.nameAr),
                              subtitle: Text(
                                S.currenciesIsoRow(c.nameEn, c.symbol.isEmpty ? c.code : c.symbol, c.minorUnits),
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: taken
                                  ?       Text(S.currenciesSavedBadge,
                                      style: TextStyle(fontSize: 12))
                                  : (isSel
                                      ? const Icon(Icons.check_circle,
                                          size: 20)
                                      : null),
                              onTap: taken
                                  ? null
                                  : () => setDialogState(() {
                                        selected = c;
                                        minor.text = '${c.minorUnits}';
                                      }),
                            );
                          },
                        ),
                ),
                if (selected != null) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: minor,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: S.currenciesMinorDigitsField,
                      helperText: S.currenciesIsoDefaultNote(selected!.minorUnits),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child:       Text(S.storageBackOut)),
            FilledButton(
              onPressed: selected == null
                  ? null
                  : () {
                      final minorUnits = int.tryParse(minor.text.trim());
                      final errors = validateCurrencySpec(
                        CurrencySpec(
                          code: selected!.code,
                          name: selected!.nameAr,
                          minorUnits: minorUnits ?? -1,
                        ),
                        existingCodes: takenCodes,
                      );
                      if (minorUnits == null && errors.isEmpty) {
                        ScaffoldMessenger.of(dialogContext)
                            .showSnackBar(      SnackBar(
                                content: Text(
                                    S.currenciesMinorDigitsInt)));
                        return;
                      }
                      if (errors.isNotEmpty) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                                content: Text(describeCurrencyError(
                                    errors.first))));
                        return;
                      }
                      Navigator.of(dialogContext).pop(true);
                    },
              child:       Text(S.currenciesAddAction),
            ),
          ],
        ),
      ),
    );
    final minorText = minor.text.trim();
    final entry = selected;
    // المتحكمات لا تُفك هنا — حقول الحوار حية حتى انقضاء حركة
    // الإغلاق (درس التحكم بعد التفكيك) — فتفكيكها بتفكيك الحالة.
    if (created != true || entry == null) return;
    try {
      await widget.db.currenciesAdd(
        code: entry.code,
        name: entry.nameAr,
        minorUnits: int.parse(minorText),
      );
      if (!mounted) return;
      setState(() =>
          _notice = S.currenciesAddedDone(entry.code, entry.nameAr));
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'currency.add');
      if (!mounted) return;
      // رسالة المحرك برسالتها (تفرد الكود على ما خُزّن).
      setState(() => _error = '$e${dqTag(e)}');
    }
  }

  Future<void> _deactivate(CurrencyRow currency) async {
    // س383 — م-0-4/CR-5: المراجع تُعدّ قبل الحوار فيُذكر عددها —
    // لا نص عام أعمى — والزر معطول حيث المحرك رافض أصلاً.
    final refs = await widget.db.currenciesReferenceCount(currency.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.currenciesDisableTitle(currency.code)),
        content: Text(
          refs > 0
              ? S.currenciesDisableUsageBody(refs)
              : S.currenciesDisableBody,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: refs > 0
                  ? null
                  : () => Navigator.of(dialogContext).pop(true),
              child:       Text(S.warehousesDisableAction)),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.db.currenciesDeactivate(currency.id);
      if (!mounted) return;
      setState(() => _notice = S.currenciesDisabledDone(currency.code));
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'currency.deactivate');
      if (!mounted) return;
      setState(() => _error = '$e${dqTag(e)}');
    }
  }

  /// س383 — م-0-4/CR-5: إعادة تفعيل عملة معطَّلة — بكلمة واحدة من
  /// قسم المعطَّلات (كانت تختفي بلا طريق للعودة من الشاشة).
  Future<void> _reactivate(CurrencyRow currency) async {
    try {
      await widget.db.currenciesReactivate(currency.id);
      if (!mounted) return;
      setState(() => _notice = S.currenciesReactivateDone(currency.code));
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'currency.reactivate');
      if (!mounted) return;
      setState(() => _error = '$e${dqTag(e)}');
    }
  }

  Future<void> _recordRate() async {
    final cid = _rateCurrencyId;
    if (cid == null) {
      setState(() => _error = S.currenciesPickNonBaseFirst);
      return;
    }
    // س383 — م-0-4/CR-1: القراءة العشرية بالبيت الموحد (م-0-1)
    // بمقياسه 10^6 — «13000» تُخزَّن 13000×10^6 لا الخام، والكسر
    // «13000.5» مقبول فلم تعد الفاصلة تُمسح صامتاً.
    final rate = parseMoneyMinor(_rateValue.text.trim(), _fxRateMinorDigits);
    final date = _rateDate.text.trim();
    final cur = _currencies!
        .where((c) => c.id == cid)
        .map((c) => (isBase: c.isBase, code: c.code))
        .toList();
    // CU-3 (م10): آخر سعر مسجّل للعملة — به يَحرس المدقق خطأَ الخانة
    // (15000 بدل 1500)، والغائب (بلا سجل سابق) يعول على السقف المطلق.
    final latest = await widget.db.latestExchangeRate(cid);
    final errors = validateExchangeRateRecord(
      rateToBase: rate,
      date: date,
      todayIso: todayIsoDate(),
      isBase: cur.isNotEmpty && cur.first.isBase,
      previousRateToBase: latest?.rateToBase,
    );
    if (errors.isNotEmpty) {
      setState(() => _error = describeCurrencyError(errors.first));
      return;
    }
    // س383 — م-0-4/CR-4: لا حفظ صامت — حوار يسمي السعر والتاريخ
    // ويذكر التجميد (لا تعديل بعد الحفظ) فاليد تعي ما تلتزم به.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.currenciesRateConfirmTitle),
        content: Text(S.currenciesRateConfirmBody(
            cur.first.code, displayRateToBase(rate), _baseCode, date)),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child:       Text(S.currenciesSaveRate)),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.db.exchangeRateRecord(
        currencyId: cid,
        date: date,
        rateToBase: rate,
      );
      if (!mounted) return;
      setState(() => _notice =
          S.currenciesRateSaved(cur.first.code, date));
      _rateValue.clear();
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'currency.rate');
      if (!mounted) return;
      setState(() => _error = '$e${dqTag(e)}');
    }
  }

  // ═══ س444 (تحسين معتمد): استيراد أسعار عملة من ملف CSV ═══
  // (تاريخ،سعر بلسان الإنسان) — عرف الاستيراد القائم حرفاً: الصف
  // كله أو لا شيء، فمرفوض واحد بالتحليل أو بالدفتر (يوم مسجل سلفاً
  // F-121) يمنع الكل ويسمّي الصف وسببه — والسليم يدخل بمعاملة واحدة.

  /// اختيار ملف الأسعار — المنتقي الحقيقي أو حصانة الاختبارات
  /// (ratesCsvPickOverride) — والإلغاء null لا شيء (عرف موثق).
  Future<({String name, List<int> bytes})?> _pickRatesCsv() async {
    if (widget.ratesCsvPickOverride != null) {
      return widget.ratesCsvPickOverride!();
    }
    final result = await SessionIdleGuard.instance.suspendWhile(() => FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
      initialDirectory: defaultImportDirectory(
        userProfile: Platform.environment['USERPROFILE'],
        home: Platform.environment['HOME'],
        // س491 (DS-1): مسار لينكس الصريح عند إعلانه.
        xdgDownloadDir: Platform.environment['XDG_DOWNLOAD_DIR'],
      ),
      withData: true,
    ));
    final f = result?.files.single;
    if (f == null || f.bytes == null) return null; // إلغاء — لا شيء
    return (name: f.name, bytes: f.bytes!);
  }

  Future<void> _importRatesCsv() async {
    final cid = _rateCurrencyId;
    if (cid == null) {
      setState(() => _error = S.currenciesPickNonBaseFirst);
      return;
    }
    final code = _rateCode;
    final messenger = ScaffoldMessenger.of(context);
    ({String name, List<int> bytes})? picked;
    try {
      picked = await _pickRatesCsv();
    } catch (e) {
      await dqLog(widget.db, e, context: 'currency.ratesImport.pick');
      messenger.showSnackBar(
        SnackBar(content: Text(S.importPickerFailed(e, dqTag(e)))),
      );
      return;
    }
    if (picked == null) return; // إلغاء — لا شيء
    if (!mounted) return;
    final parse = parseExchangeRatesCsv(utf8.decode(picked.bytes));
    if (parse.rejects.isNotEmpty) {
      // ردة الفعل بالـSnackBar لا ببطاقة الأعلى: الزر تحت طية القائمة
      // الكسولة فالبطاقة العلوية قد تكون خارج البناء/المنظر — والبشرية
      // المرئية عرف شاشة الاستيراد الصادق.
      messenger.showSnackBar(SnackBar(
        content: Text(S.ratesImportRejects(parse.rejects.length) +
            parse.rejects.map((r) => r.reason).join('\n')),
      ));
      return;
    }
    if (parse.rows.isEmpty) {
      messenger.showSnackBar(
          SnackBar(content: Text(S.ratesImportEmpty)));
      return;
    }
    final dates = parse.rows.map((r) => r.date).toList()
      ..sort();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.ratesImportConfirmTitle),
        content: Text(S.ratesImportConfirmBody(code, parse.rows.length,
            dates.first, dates.last)),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(S.ratesImportAction)),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final n = await widget.db.importExchangeRates(
        currencyId: cid,
        rows: parse.rows,
      );
      if (!mounted) return;
      messenger.showSnackBar(
          SnackBar(content: Text(S.ratesImportDone(code, n))));
      _reload();
    } on ExchangeRatesImportException catch (e) {
      // اليوم المسجل سلفاً — مرفوض صادق بلا تعديل (F-121).
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
        content: Text(S.ratesImportRejects(e.rejects.length) +
            e.rejects.map((r) => r.reason).join('\n')),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'currency.ratesImport');
      if (!mounted) return;
      messenger.showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencies = _currencies;
    return Scaffold(
      appBar: AppBar(title:       Text(S.currenciesTitle)),
      body: currencies == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                  diqqahAdaptiveHorizontalMargin(context),
                  12,
                  diqqahAdaptiveHorizontalMargin(context),
                  12),
              children: [
                if (_notice != null)
                  Card(
                    color: diqqahLanesOf(context).positive.bg,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_notice!),
                    ),
                  ),
                if (_error != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_error!),
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          S.currenciesTab,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium,
                        ),
                        const SizedBox(height: 4),
                              Text(
                          S.currenciesIntro,
                        ),
                        const SizedBox(height: 8),
                        FutureBuilder<bool>(
                          future: _canManage,
                          builder: (context, canManage) => FilledButton.icon(
                            // س486 (CR-3): الإضافة فعل «الإدارة».
                            onPressed: (canManage.data ?? true)
                                ? _openAdd
                                : null,
                            icon: const Icon(Icons.add),
                            label:       Text(S.currenciesAddCurrency),
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final c in currencies)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              c.isBase
                                  ? Icons.star
                                  : Icons.currency_exchange_outlined,
                              size: 22,
                            ),
                            title: Text(
                                '${c.code} — ${c.name}'
                                '${c.isBase ? S.currenciesBaseSuffix : ''}'),
                            subtitle:
                                Text(S.currenciesMinorDigitsOf(c.minorUnits)),
                            trailing: c.isBase
                                ? null
                                : IconButton(
                                    tooltip: S.warehousesDisableAction,
                                    // س383 — م-0-4/CR-5: block فعلٌ
                                    // واضح — وtoggle_off كانت تُقرأ
                                    // «معطَّلة أصلاً» لا «عطِّل».
                                    icon: const Icon(
                                        Icons.block_outlined),
                                    // س486 (CR-3): التعطيل فعل «الإدارة»
                                    // — بيد من يملكه.
                                    onPressed: _canManageSnapshot == true
                                        ? () => _deactivate(c)
                                        : null,
                                  ),
                          ),
                      ],
                    ),
                  ),
                ),
                // س383 — م-0-4/CR-5: قسم المعطَّلات — كنّ يختفين بلا
                // طريق للعودة — والآن أُراهن بكلمة «تفعيل» ترجعهن.
                if (_disabled != null && _disabled!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            S.currenciesDisabledSection,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium,
                          ),
                          const SizedBox(height: 4),
                          for (final c in _disabled!)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                  Icons.toggle_off_outlined,
                                  size: 22),
                              // هنا toggle_off حالةٌ صادقة — الصف
                              // معطَّل فعلاً (بقائمة الحية كان فعلاً).
                              title: Text('${c.code} — ${c.name}'),
                              subtitle: Text(
                                  S.currenciesMinorDigitsOf(c.minorUnits)),
                              trailing: TextButton.icon(
                                onPressed: () => _reactivate(c),
                                icon: const Icon(
                                    Icons.power_settings_new),
                                label:
                                    Text(S.currenciesReactivateAction),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          S.currenciesHistoricalRates,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium,
                        ),
                        const SizedBox(height: 4),
                              Text(
                          // س207 (بند 5 من نقش المالك المعتمد): تسمية
                          // الحقل المكبَّرة بالتنظيف المعتمد أُزيلت هنا
                          // — والاصطلاح الوظيفي باقٍ بلسان لقطة
                          // المستندات الموحد لا بإعادة.
                          S.currenciesRatesNote,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: _rateCurrencyId,
                          decoration:       InputDecoration(
                              labelText: S.currenciesNonBaseField),
                          items: [
                            for (final c in currencies)
                              if (!c.isBase)
                                DropdownMenuItem<int>(
                                    value: c.id,
                                    child: Text('${c.code} — ${c.name}')),
                          ],
                          onChanged: (value) async {
                            setState(() {
                              _rateCurrencyId = value;
                              _rates = null;
                            });
                            if (value != null) {
                              final rates =
                                  await widget.db.exchangeRatesOf(value);
                              if (!mounted) return;
                              setState(() => _rates = rates);
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(
                            child: TextField(
                              controller: _rateDate,
                              decoration: InputDecoration(
                                  labelText: S.currenciesDateHint,
                                  suffixIcon: calendarPickerSuffix(
                                      context, _rateDate)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            // س473: الحقل الموحد ذاته (ست خانات عشرية —
                            // س383 — م-0-4/CR-1).
                            child: AmountField(
                              controller: _rateValue,
                              minorUnits: _fxRateMinorDigits,
                              decoration:       InputDecoration(
                                  labelText: S.currenciesRateLabel),
                              // س383: إعادة البناء بالكتابة — تنعش
                              // المعاينة الحية حرفاً بحرف.
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ]),
                        // س383 — م-0-4/CR-1: المعاينة الحية — بسعر
                        // المقروء لا المكبَّر، فترى العين قبل اليد.
                        Builder(builder: (context) {
                          final preview = _ratePreview();
                          if (preview == null) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                preview,
                                style:
                                    Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        FutureBuilder<bool>(
                          future: _canRate,
                          builder: (context, canRate) => OutlinedButton.icon(
                            // س486 (CR-3): التسجيل فعل «السعر» المستقل.
                            onPressed: (canRate.data ?? true)
                                ? _recordRate
                                : null,
                            icon: const Icon(Icons.save_outlined),
                            label:       Text(S.currenciesSaveRate),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // س444: استيراد الأسعار من ملف CSV — بجوار التسجيل
                        // اليدوي (أزرار ظاهرة لا مدفونة — درس D-098).
                        OutlinedButton.icon(
                          onPressed: _importRatesCsv,
                          icon: const Icon(Icons.file_upload_outlined),
                          label:       Text(S.ratesImportAction),
                        ),
                        const SizedBox(height: 8),
                        if (_rates != null)
                          for (final r in _rates!)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading:
                                  const Icon(Icons.history, size: 20),
                              title: Text(r.date),
                              trailing: Text(
                                  S.currenciesPerUnitOf(displayRateToBase(r.rateToBase))),
                            ),
                        if (_rates != null && _rates!.isEmpty)
                                Text(
                            S.currenciesNoRatesYet,
                            style: TextStyle(fontSize: 13),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// صياغة لفظ خطأ العملة — الواجهة وحدها تقرر الصياغة المعروضة
/// (فصل المجال عن العرض — نمط الوحدات والتجميعي).
String describeCurrencyError(CurrencyValidationError error) {
  if (error is CurrencyCodeInvalid) {
    return S.currenciesCodeInvalid(error.raw);
  }
  if (error is CurrencyCodeTaken) {
    return S.currenciesCodeDuplicate(error.code);
  }
  if (error is CurrencyNameRequired) {
    return S.currenciesNameRequired;
  }
  if (error is CurrencyMinorUnitsInvalid) {
    return S.currenciesMinorOutOfRange(error.value);
  }
  if (error is CurrencyRateInvalid) {
    return S.currenciesRatePositive;
  }
  if (error is CurrencyRateImplausible) {
    // CU-3 (م10): السقف المطلق أو حارس الخانة مع السابق — بسانهما
    // المقروء لا المكبَّر الخام.
    final rate = displayRateToBase(error.rateToBase);
    final previous = error.previousRateToBase;
    return previous == null
        ? S.currenciesRateCeiling(rate)
        : S.currenciesRateDigitGuard(rate, displayRateToBase(previous));
  }
  if (error is CurrencyRateDateInvalid) {
    return S.currenciesDateInvalid(error.raw);
  }
  if (error is CurrencyRateDateFuture) {
    return S.currenciesNoFutureRate;
  }
  if (error is CurrencyBaseProtected) {
    return S.currenciesBaseNoRates;
  }
  if (error is CurrencyInUse) {
    return S.currenciesHasReferences(error.references);
  }
  return S.currenciesInvalid;
}
