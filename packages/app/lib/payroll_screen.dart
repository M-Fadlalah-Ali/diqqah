import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'app_theme.dart' show diqqahLanesOf;
import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'money_field.dart' show AmountField;
import 'reports_screen.dart' show formatMinorAmount;

/// شاشة الرواتب والاستحقاقات المتكررة (س454 — تنفيذ D-221 بالقالب
/// الخفيف «سطر استحقاق متكرر»): الاستحقاق قيد عام مدين المصروف /
/// دائن 213 فحسب — والدفع لاحقاً بسند دفع عادي على 213 (لا سداد هنا:
/// عقد الوحدة استحقاقٌ متكرر لا نظام رواتب كامل — D-221 حرفاً).
class PayrollScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const PayrollScreen({super.key, required this.db});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen> {
  late Future<List<RecurringAccrualRow>> _future;

  /// متحكمات حوار الإضافة حقولَ حالة تُفرَّغ عند فتحه — وتتخلص منها
  /// الشاشة مع تفكيكها (عُدة المشروع — درس جولة س453 الثانية).
  final TextEditingController _prName = TextEditingController();
  final TextEditingController _prAccount = TextEditingController();
  final TextEditingController _prAmount = TextEditingController();
  final TextEditingController _prMonth = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = _read();
  }

  @override
  void dispose() {
    _prName.dispose();
    _prAccount.dispose();
    _prAmount.dispose();
    _prMonth.dispose();
    super.dispose();
  }

  Future<List<RecurringAccrualRow>> _read() =>
      widget.db.recurringAccrualsOf();

  void _reload() => setState(() {
        _future = _read();
      });

  /// لسان خطأ المدقق النوعي (الواجهة وحدها تصيغ — عرف المشروع).
  String? _validate({
    required String name,
    required String accountCode,
    required int amountMinor,
    required String monthText,
  }) {
    final errors = validateRecurringAccrualDraft(
      name: name,
      expenseAccountCode: accountCode,
      monthText: monthText,
      amountMinor: amountMinor,
      todayIso: todayIsoDate(),
    );
    if (errors.isEmpty) return null;
    final e = errors.first;
    if (e is RecurringAccrualNameInvalid) return S.payrollErrorName;
    if (e is RecurringAccrualAccountInvalid) return S.payrollErrorAccount;
    if (e is RecurringAccrualMonthInvalid) return S.payrollErrorMonth;
    if (e is RecurringAccrualAmountInvalid) return S.payrollErrorAmount;
    return S.payrollErrorName;
  }

  /// حوار الإضافة — حقله ومدققه النقي (F-010) والتأكيد الصادق قبل
  /// أي كتابة (عرف CR-4 بلا حفظ صامت).
  Future<void> _openAdd() async {
    final name = _prName..clear();
    final account = _prAccount..clear();
    final amount = _prAmount..clear();
    final month = _prMonth..text = '${todayIsoDate().substring(0, 8)}01';
    String? error;
    final messenger = ScaffoldMessenger.of(context);
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: Text(S.payrollAddAction),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: InputDecoration(
                      labelText: S.payrollNameLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: account,
                  decoration: InputDecoration(
                      labelText: S.payrollAccountLabel,
                      hintText: '541'),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                AmountField(
                  controller: amount,
                  minorUnits: 2,
                  decoration: InputDecoration(
                      labelText: S.payrollAmountLabel),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: month,
                  decoration: InputDecoration(
                      labelText: S.payrollMonthLabel),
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
                  name: name.text,
                  accountCode: account.text.trim(),
                  amountMinor: amountMinor,
                  monthText: month.text.trim(),
                );
                if (err != null) {
                  setDialog(() => error = err);
                  return;
                }
                // التأكيد الصادق (CR-4): يسمي الحساب والشهر والمبلغ.
                final confirmed = await showDialog<bool>(
                  context: dialogContext,
                  builder: (confirmContext) => AlertDialog(
                    title: Text(S.payrollConfirmTitle),
                    content: Text(S.payrollConfirmBody(
                        account.text.trim(),
                        month.text.trim(),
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
                        child: Text(S.payrollAddAction),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                try {
                  await widget.db.createRecurringAccrual(
                      RecurringAccrualDraft(
                    name: name.text,
                    expenseAccountCode: account.text.trim(),
                    monthText: month.text.trim(),
                    amountMinor: amountMinor,
                  ));
                  Navigator.of(dialogContext).pop(true);
                } catch (e) {
                  await dqLog(widget.db, e, context: 'payroll.create');
                  setDialog(() => error = '$e${dqTag(e)}');
                }
              },
              child: Text(S.payrollAddAction),
            ),
          ],
        ),
      ),
    );
    // المتحكمات حقول حالة — تُفرَّغ عند فتح الحوار التالي وتتخلص منها
    // الشاشة مع تفكيكها (لا تخلص هنا: الحوار ما زال بحركة خروجه).
    if (created == true) {
      messenger.showSnackBar(SnackBar(
          content: Text(S.payrollCreatedDone(month.text.trim()))));
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.payrollTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdd,
        icon: const Icon(Icons.post_add_outlined),
        label: Text(S.payrollAddAction),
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
                  Text(S.payrollTitle,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(S.payrollIntro,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<RecurringAccrualRow>>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }
                final accruals = snapshot.data!;
                if (accruals.isEmpty) {
                  return Center(child: Text(S.payrollEmpty));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                  itemCount: accruals.length,
                  itemBuilder: (context, i) {
                    final a = accruals[i];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.event_repeat_outlined),
                        title: Text(a.name),
                        subtitle: Text(
                            '${S.payrollAccountOf(a.expenseAccountCode)} — '
                            '${S.payrollMonthOf(a.monthText)}'),
                        trailing: Text(
                          formatMinorAmount(a.amountMinor),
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
