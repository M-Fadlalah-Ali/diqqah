import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'app_theme.dart' show diqqahLanesOf;
import 'dq_log.dart';
import 'date_picker.dart';
import 'l10n/app_strings.dart';
import 'money_field.dart' show AmountField;
import 'reports_screen.dart' show formatMinorAmount;

/// شاشة الأصول الثابتة والإهلاك (س453 — تنفيذ D-220 بأمر المالك):
/// بطاقات الأصول بكلفتها وعمرها وأقساطها المسددة — والشراء سند دفع
/// على 121 من صندوق (محرك السند القائم)، والقسط الشهري قيد عام
/// 599/122 بتسلسل صارم — وترحيل الأقساط زرٌّ واحد بلحاق الأصول كلها.
class FixedAssetsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const FixedAssetsScreen({super.key, required this.db});

  @override
  State<FixedAssetsScreen> createState() => _FixedAssetsScreenState();
}

class _FixedAssetsScreenState extends State<FixedAssetsScreen> {
  late Future<List<FixedAssetRow>> _future;

  /// متحكمات حوار الإضافة حقولَ حالة تُفرَّغ عند فتحه — وتتخلص منها
  /// الشاشة مع تفكيكها (عُدة المشروع): التخلص عقب عودة showDialog مباشرة
  /// يقتل الحقول بينما حوارها ما زال بحركة خروجه (درس جولة س453 الثانية).
  final TextEditingController _faName = TextEditingController();
  final TextEditingController _faCost = TextEditingController();
  final TextEditingController _faSalvage = TextEditingController();
  final TextEditingController _faLife = TextEditingController();
  final TextEditingController _faDate = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = _read();
  }

  @override
  void dispose() {
    _faName.dispose();
    _faCost.dispose();
    _faSalvage.dispose();
    _faLife.dispose();
    _faDate.dispose();
    super.dispose();
  }

  Future<List<FixedAssetRow>> _read() =>
      widget.db.fixedAssetsOf();

  void _reload() => setState(() {
        _future = _read();
      });

  /// لسان خطأ المدقق النوعي (الواجهة وحدها تصيغ — عرف المشروع).
  String? _validate({
    required String name,
    required int costMinor,
    required int salvageMinor,
    required int lifeMonths,
    required String purchaseDate,
  }) {
    final errors = validateFixedAssetDraft(
      name: name,
      costMinor: costMinor,
      salvageValueMinor: salvageMinor,
      usefulLifeMonths: lifeMonths,
      purchaseDateText: purchaseDate,
      todayIso: todayIsoDate(),
    );
    if (errors.isEmpty) return null;
    final e = errors.first;
    if (e is FixedAssetNameInvalid) return S.fixedAssetsErrorName;
    if (e is FixedAssetCostInvalid) return S.fixedAssetsErrorCost;
    if (e is FixedAssetSalvageInvalid) return S.fixedAssetsErrorSalvage;
    if (e is FixedAssetLifeInvalid) return S.fixedAssetsErrorLife;
    if (e is FixedAssetDateFuture || e is FixedAssetDateInvalid) {
      return S.fixedAssetsErrorDate;
    }
    return S.fixedAssetsErrorName;
  }

  /// حوار الإضافة — حقله ومدققه النقي (F-010) والتأكيد الصادق قبل
  /// أي كتابة (عرف CR-4 بلا حفظ صامت).
  Future<void> _openAdd() async {
    final name = _faName..clear();
    final cost = _faCost..clear();
    final salvage = _faSalvage..clear();
    final life = _faLife..text = '60';
    final date = _faDate..text = todayIsoDate();
    String? error;
    int? boxId;
    List<CashBoxReportRow> boxes = const [];
    try {
      boxes = (await widget.db.cashBoxesReport())
          .where((b) => b.isActive)
          .toList();
      boxId = boxes.isNotEmpty ? boxes.first.boxId : null;
    } catch (e) {
      await dqLog(widget.db, e, context: 'fixedAssets.boxes');
    }
    final messenger = ScaffoldMessenger.of(context);
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: Text(S.fixedAssetsAddAction),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: InputDecoration(
                      labelText: S.fixedAssetsNameLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                AmountField(
                  controller: cost,
                  minorUnits: 2,
                  decoration: InputDecoration(
                      labelText: S.fixedAssetsCostLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                AmountField(
                  controller: salvage,
                  minorUnits: 2,
                  decoration: InputDecoration(
                      labelText: S.fixedAssetsSalvageLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: life,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: S.fixedAssetsLifeLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: date,
                  decoration: InputDecoration(
                      labelText: S.dateWithFormatHint,
                      suffixIcon:
                          calendarPickerSuffix(dialogContext, date)),
                ),
                const SizedBox(height: 8),
                if (boxes.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: boxId,
                    decoration: InputDecoration(
                        labelText: S.fixedAssetsBoxLabel),
                    items: [
                      for (final b in boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId, child: Text(b.name)),
                    ],
                    onChanged: (v) => boxId = v,
                  ),
                if (boxes.isEmpty)
                  Text(S.noBoxesYet,
                      style: Theme.of(dialogContext).textTheme.bodySmall),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(error!,
                        style: TextStyle(
                            color: Theme.of(dialogContext)
                                .colorScheme
                                .error)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(S.storageBackOut),
            ),
            FilledButton(
              onPressed: () async {
                final costMinor = parseMoneyMinor(
                    cost.text.trim(), 2); // س453: عملة الأساس ل.س بخانتين صغريتين
                final salvageMinor = parseMoneyMinor(
                    salvage.text.trim().isEmpty
                        ? '0'
                        : salvage.text.trim(),
                    2);
                final lifeMonths =
                    int.tryParse(life.text.trim()) ?? 0;
                final err = _validate(
                  name: name.text,
                  costMinor: costMinor,
                  salvageMinor: salvageMinor,
                  lifeMonths: lifeMonths,
                  purchaseDate: date.text.trim(),
                );
                if (err != null) {
                  setDialog(() => error = err);
                  return;
                }
                if (boxId == null) {
                  setDialog(() => error = S.noBoxesYet);
                  return;
                }
                // المعاينة الحية (س204): القسط الشهري قبل الالتزام.
                final plan = straightLinePlan(
                  costMinor: costMinor,
                  salvageValueMinor: salvageMinor,
                  usefulLifeMonths: lifeMonths,
                );
                final confirmedAdd = await showDialog<bool>(
                  context: dialogContext,
                  builder: (confirmContext) => AlertDialog(
                    title: Text(S.fixedAssetsConfirmTitle),
                    content: Text(S.fixedAssetsConfirmBody(
                        name.text.trim(),
                        formatMinorAmount(costMinor),
                        lifeMonths,
                        formatMinorAmount(
                            plan.installmentMinor(1)))),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.of(confirmContext).pop(false),
                        child: Text(S.storageBackOut),
                      ),
                      FilledButton(
                        onPressed: () =>
                            Navigator.of(confirmContext).pop(true),
                        child: Text(S.fixedAssetsAddAction),
                      ),
                    ],
                  ),
                );
                if (confirmedAdd != true) return;
                try {
                  await widget.db.createFixedAsset(FixedAssetDraft(
                    name: name.text,
                    purchaseDateText: date.text.trim(),
                    costMinor: costMinor,
                    salvageValueMinor: salvageMinor,
                    usefulLifeMonths: lifeMonths,
                    cashBoxId: boxId!,
                  ));
                  Navigator.of(dialogContext).pop(true);
                } catch (e) {
                  await dqLog(widget.db, e,
                      context: 'fixedAssets.create');
                  setDialog(
                      () => error = '$e${dqTag(e)}');
                }
              },
              child: Text(S.fixedAssetsAddAction),
            ),
          ],
        ),
      ),
    );
    // المتحكمات حقول حالة — تُفرَّغ عند فتح الحوار التالي وتتخلص منها
    // الشاشة مع تفكيكها (لا تخلص هنا: الحوار ما زال بحركة خروجه).
    if (created == true) {
      messenger.showSnackBar(SnackBar(
          content: Text(
              S.fixedAssetsCreatedDone(name.text.trim()))));
      _reload();
    }
  }

  /// ترحيل أقساط الإهلاك — تأكيد يسمي العدد ثم نتيجة صادقة.
  Future<void> _postMonth() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final assets = await widget.db.fixedAssetsOf();
      final due = assets
          .where((a) => !a.fullyDepreciated)
          .length;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(S.fixedAssetsPostMonthConfirmTitle),
          content: Text(S.fixedAssetsPostMonthConfirmBody(due)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(S.storageBackOut),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(S.fixedAssetsPostMonthAction),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      final n = await widget.db.postFixedAssetNextDepreciations();
      messenger.showSnackBar(SnackBar(
        content: Text(n == 0
            ? S.fixedAssetsPostMonthNone
            : S.fixedAssetsPostMonthDone(n)),
      ));
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'fixedAssets.postMonth');
      messenger.showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.fixedAssetsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdd,
        icon: const Icon(Icons.add_business_outlined),
        label: Text(S.fixedAssetsAddAction),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            color: diqqahLanesOf(context).neutral.bg,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.fixedAssetsTitle,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(S.fixedAssetsIntro,
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _postMonth,
                    icon: const Icon(Icons.auto_mode_outlined),
                    label: Text(S.fixedAssetsPostMonthAction),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<FixedAssetRow>>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }
                final assets = snapshot.data!;
                if (assets.isEmpty) {
                  return Center(child: Text(S.fixedAssetsEmpty));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                  itemCount: assets.length,
                  itemBuilder: (context, i) {
                    final a = assets[i];
                    final plan = straightLinePlan(
                      costMinor: a.costMinor,
                      salvageValueMinor: a.salvageValueMinor,
                      usefulLifeMonths: a.usefulLifeMonths,
                    );
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          a.fullyDepreciated
                              ? Icons.verified_outlined
                              : Icons.domain_outlined,
                          color: a.fullyDepreciated
                              ? diqqahLanesOf(context).positive.fg
                              : null,
                        ),
                        title: Text(a.name),
                        subtitle: Text(
                          '${S.fixedAssetsBoughtOn(a.purchaseDateText)} — '
                          '${S.fixedAssetsDepreciatedOf(
                              a.postedInstallments, a.usefulLifeMonths)} '
                              '(${formatMinorAmount(plan.installmentMinor(1))})',
                        ),
                        trailing: a.fullyDepreciated
                            ? Text(S.fixedAssetsFullyDeprecipated)
                            : Text(
                                formatMinorAmount(a.costMinor),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium,
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
