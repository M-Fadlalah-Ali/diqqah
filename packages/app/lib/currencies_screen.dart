import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'app_theme.dart' show diqqahLanesOf;
import 'input_formatters.dart';
import 'dq_log.dart';
import 'date_picker.dart';
import 'l10n/app_strings.dart';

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
class CurrenciesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const CurrenciesScreen({super.key, required this.db});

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

  // قسم أسعار الصرف — العملة المختارة وسجلها وحقلا التسجيل.
  int? _rateCurrencyId;
  List<ExchangeRateEntry>? _rates;
  final _rateDate = TextEditingController(text: todayIsoDate());
  final _rateValue = TextEditingController();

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
    final currencies = await widget.db.currenciesOf();
    List<ExchangeRateEntry>? rates;
    if (_rateCurrencyId != null) {
      final live = currencies.any((c) => c.id == _rateCurrencyId);
      rates = live ? await widget.db.exchangeRatesOf(_rateCurrencyId!) : null;
      if (!live) _rateCurrencyId = null;
    }
    if (!mounted) return;
    setState(() {
      _currencies = currencies;
      _rates = rates;
      _error = null;
      // _notice لا تُمسح هنا — نمط الصناديق: بطاقة النجاح تبقى حتى
      // الإجراء التالي، وإلا ومضت وأفلتت قبل أن يراها المالك.
    });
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.currenciesDisableTitle(currency.code)),
        content:       Text(
          S.currenciesDisableBody,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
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

  Future<void> _recordRate() async {
    final cid = _rateCurrencyId;
    if (cid == null) {
      setState(() => _error = S.currenciesPickNonBaseFirst);
      return;
    }
    final rate = parseGroupedInt(_rateValue.text.trim());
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
                        FilledButton.icon(
                          onPressed: _openAdd,
                          icon: const Icon(Icons.add),
                          label:       Text(S.currenciesAddCurrency),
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
                                    icon: const Icon(
                                        Icons.toggle_off_outlined),
                                    onPressed: () => _deactivate(c),
                                  ),
                          ),
                      ],
                    ),
                  ),
                ),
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
                            child: TextField(
                              controller: _rateValue,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                ThousandsSeparatorInputFormatter()
                              ],
                              decoration:       InputDecoration(
                                  labelText: S.currenciesRateLabel),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _recordRate,
                          icon: const Icon(Icons.save_outlined),
                          label:       Text(S.currenciesSaveRate),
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
