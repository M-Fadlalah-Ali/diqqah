import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'app_theme.dart' show diqqahLanesOf;
import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'reports_screen.dart' show formatMinorAmount;

/// شاشة الموازنات التقديرية (س455 — تنفيذ D-222 بقالبه الخفيف): سطر
/// لكل حساب ورقة بسنة مالية — والفعلي المقارن محسوب من القيود
/// المُرحّلة القائمة لحظة العرض (لا أرقام مخزنة — D-089) — والانحراف
/// باتجاهه الصادق (فوق الموازنة موجب وتحتها سالب).
class BudgetsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const BudgetsScreen({super.key, required this.db});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  late Future<List<BudgetRow>> _future;
  String _yearName = '';

  /// متحكمات حوار الإضافة حقولَ حالة تُفرَّغ عند فتحه — وتتخلص منها
  /// الشاشة مع تفكيكها (عُدة المشروع — درس جولة س453 الثانية).
  final TextEditingController _bgAccount = TextEditingController();
  final TextEditingController _bgAmount = TextEditingController();

  @override
  void initState() {
    super.initState();
    _yearName = _currentYear();
    _future = _read();
  }

  @override
  void dispose() {
    _bgAccount.dispose();
    _bgAmount.dispose();
    super.dispose();
  }

  String _currentYear() => todayIsoDate().substring(0, 4);

  Future<List<BudgetRow>> _read() =>
      widget.db.budgetsOfYear(yearName: _yearName);

  void _reload() => setState(() {
        _future = _read();
      });

  /// لسان خطأ المدقق النوعي (الواجهة وحدها تصيغ — عرف المشروع).
  String? _validate({
    required String accountCode,
    required int amountMinor,
  }) {
    final errors = validateBudgetLineDraft(
      accountCode: accountCode,
      yearName: _yearName,
      amountMinor: amountMinor,
    );
    if (errors.isEmpty) return null;
    final e = errors.first;
    if (e is BudgetLineAccountInvalid) return S.budgetsErrorAccount;
    if (e is BudgetLineAmountInvalid) return S.budgetsErrorAmount;
    if (e is BudgetLineYearInvalid) return S.budgetsErrorYear;
    return S.budgetsErrorAccount;
  }

  /// حوار الإضافة — حقله ومدققه النقي (F-010) والتأكيد الصادق قبل
  /// أي كتابة (عرف CR-4 بلا حفظ صامت).
  Future<void> _openAdd() async {
    final account = _bgAccount..clear();
    final amount = _bgAmount..clear();
    String? error;
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: Text(S.budgetsAddAction),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(S.budgetsYearNote(_yearName),
                    style: Theme.of(dialogContext).textTheme.bodySmall),
                const SizedBox(height: 8),
                TextField(
                  controller: account,
                  decoration: InputDecoration(
                      labelText: S.budgetsAccountLabel, hintText: '541'),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: S.budgetsAmountLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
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
                final amountMinor = parseMoneyMinor(
                    amount.text.trim(), 2); // ل.س بخانتين صغريتين
                final err = _validate(
                  accountCode: account.text.trim(),
                  amountMinor: amountMinor,
                );
                if (err != null) {
                  setDialog(() => error = err);
                  return;
                }
                // التأكيد الصادق (CR-4): يسمي الحساب والسنة والمبلغ.
                final confirmed = await showDialog<bool>(
                  context: dialogContext,
                  builder: (confirmContext) => AlertDialog(
                    title: Text(S.budgetsConfirmTitle),
                    content: Text(S.budgetsConfirmBody(
                        account.text.trim(),
                        _yearName,
                        formatMinorAmount(amountMinor))),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.of(confirmContext).pop(false),
                        child: Text(S.storageBackOut),
                      ),
                      FilledButton(
                        onPressed: () =>
                            Navigator.of(confirmContext).pop(true),
                        child: Text(S.budgetsAddAction),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                try {
                  await widget.db.upsertBudgetLine(BudgetLineDraft(
                    accountCode: account.text.trim(),
                    yearName: _yearName,
                    amountMinor: amountMinor,
                  ));
                  Navigator.of(dialogContext).pop(true);
                } catch (e) {
                  await dqLog(widget.db, e, context: 'budgets.upsert');
                  setDialog(() => error = '$e${dqTag(e)}');
                }
              },
              child: Text(S.budgetsAddAction),
            ),
          ],
        ),
      ),
    );
    // المتحكمات حقول حالة — تُفرَّغ عند فتح الحوار التالي وتتخلص منها
    // الشاشة مع تفكيكها (لا تخلص هنا: الحوار ما زال بحركة خروجه).
    if (saved == true) {
      messenger.showSnackBar(SnackBar(
          content: Text(S.budgetsSavedDone(account.text.trim()))));
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.budgetsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdd,
        icon: const Icon(Icons.rule_outlined),
        label: Text(S.budgetsAddAction),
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
                  Row(
                    children: [
                      Text(S.budgetsTitle,
                          style: Theme.of(context).textTheme.titleMedium),
                      const Spacer(),
                      // مفتاح السنة: عرضه حصراً (الموازنة سنة جارية).
                      Text(_yearName,
                          style: Theme.of(context).textTheme.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(S.budgetsIntro,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<BudgetRow>>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }
                final lines = snapshot.data!;
                if (lines.isEmpty) {
                  return Center(child: Text(S.budgetsEmpty));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                  itemCount: lines.length,
                  itemBuilder: (context, i) {
                    final b = lines[i];
                    final variance = budgetVarianceMinor(
                        actualMinor: b.actualMinor,
                        budgetedMinor: b.budgetedMinor);
                    final over = variance > 0;
                    final lanes = diqqahLanesOf(context);
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          over
                              ? Icons.trending_up_outlined
                              : Icons.trending_flat_outlined,
                          color: over ? lanes.negative.fg : null,
                        ),
                        title: Text(
                            '${b.accountName} (${b.accountCode})'),
                        subtitle: Text(S.budgetsActualOf(
                            formatMinorAmount(b.actualMinor),
                            formatMinorAmount(b.budgetedMinor))),
                        trailing: Text(
                          '${variance > 0 ? '+' : ''}'
                          '${formatMinorAmount(variance)}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                  color: over
                                      ? lanes.negative.fg
                                      : lanes.positive.fg),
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
