import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'form_feedback.dart' show confirmImmediatePost;
import 'adaptive.dart';
import 'money_field.dart' show AmountField;
import 'date_picker.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';

/// سطر إدخال خام — حساب وأحد جانبيه (مدين أو دائن) لا الاثنان معاً
/// (عرف المحرك 07 §2.1: السطر جهة واحدة).
class _JournalLine {
  int? accountId;
  final TextEditingController debit = TextEditingController();
  final TextEditingController credit = TextEditingController();

  void dispose() {
    debit.dispose();
    credit.dispose();
  }
}

/// شاشة قيد اليومية — س400 (ب-1) بأمر المالك «انتقل إلى تنفيذ ب-1»
/// وقرار الجولة الثالثة س392 (منحه بلاطة لأجل الوضوح) وترجيحه الملازم:
/// تسمية موحدة «قيد اليومية» بين البلاطة والشاشة.
///
/// شاشة إدخال جديدة على المحرك الكامل القائم منذ م1 — لا ترحيلة ولا
/// محرك جديد: [DiqqahDatabase.createMoveDraft] بمدققه البنيوي وحرس
/// المحرك ن-28 (القيد اليدوي بوحدة الدفتر حصراً) ثم
/// [DiqqahDatabase.postMove] بفترته المفتوحة وترقيمه المركزي — وحفظها
/// إنشاءٌ وترحيل بضغطة واحدة (المالك: «القيد اليدوي قائم» محركاً لا
/// شاشةً — فالبلاطة تستلزم شاشة إدخال جديدة والمحرك جاهز لها).
///
/// رسائل الرفض بلسان رسائل القائمة (describeMoveValidationError —
/// ن-28/DQ-0101 «قيد غير متوازن»): رسالة واحدة أول خطأ (نمط س-36)
/// ولا كتابة أصلاً قبل صلاح السطور (الرفض قبل الكتابة حصراً — س-43).
///
/// التاريخ افتراضه اليوم قابلاً للتعديل (عرف س-111/D-108) — والمثال
/// المرجعي باب البلاطة: راتب عليه سلفة تُستقطع فقيد واحد بثلاثة أطراف
/// لا سندات ثنائية تفتري على الدفاتر.
class JournalEntryScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const JournalEntryScreen({super.key, required this.db});

  @override
  State<JournalEntryScreen> createState() => _JournalEntryScreenState();
}

class _JournalEntryScreenState extends State<JournalEntryScreen> {
  /// بوابة التحميل — قيم الحقول الابتدائية جاهزة قبل أول بناء.
  bool _loaded = false;

  /// الحسابات الورقية المفعلة — خيارات منسدل الأسطر (المدقق لا يقبل
  /// غير الورقية المفعلة).
  List<AccountInfo> _accounts = [];

  /// معرف دفتر القيد العام — قيود اليومية اليدوية دفترُها (05 §5).
  int _generalJournalId = 0;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  /// سطران ابتداءً (05 §7-1: قيدان فأكثر) — والإضافة والنقص باليد.
  List<_JournalLine> _lines = [_JournalLine(), _JournalLine()];

  /// س470: خانات عملة الأساس (القيد اليدوي بوحدة الدفتر — الحقل
  /// الموحد يقرأ بها بلسان الإنسان) — الغائب اثنتان عرف الليرة.
  int _baseMinorUnits = 2;

  /// رسالة الرفض الواحدة — أول خطأ فقط (نمط س-36).
  String? _error;

  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ الافتراضي بتاريخ اليوم قابلاً للتعديل.
    _date.text = todayIsoDate();
    _load();
  }

  Future<void> _load() async {
    final accounts = await widget.db.allLedgerAccounts();
    final journalId = await widget.db.journalIdByCode('general');
    // س470: خانات عملة الأساس لقراءة الحقل الموحد.
    for (final c in await widget.db.currenciesOf()) {
      if (c.isBase) _baseMinorUnits = c.minorUnits;
    }
    if (!mounted) return;
    setState(() {
      _accounts = accounts.where((a) => a.isActive && a.isLeaf).toList();
      _generalJournalId = journalId;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _date.dispose();
    _narration.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  /// س400 (ب-1): الحفظ — إنشاءٌ وترحيل بضغطة واحدة على المحرك الكامل:
  /// مدقق المجال أولاً برسالته الأولى، فالإنشاء (createMoveDraft بحرسه
  /// المحركي ن-28)، فالترحيل (postMove بفترته وترقيمه) — ورسالة نجاح
  /// عربية بعدها، والنموذج يعود ساذجاً لقيد جديد.
  Future<void> _save() async {
    final draft = MoveDraft(
      journalId: _generalJournalId,
      dateText: _date.text.trim(),
      narration:
          _narration.text.trim().isEmpty ? null : _narration.text.trim(),
      lines: [
        for (final line in _lines)
          MoveLineDraft(
            accountId: line.accountId ?? 0,
            debitMinor: parseMoneyMinor(line.debit.text.trim(), _baseMinorUnits),
            creditMinor: parseMoneyMinor(line.credit.text.trim(), _baseMinorUnits),
          ),
      ],
    );
    // المدقق الأول (س-43..س-45): قبل أي كتابة — ورسالة واحدة أول خطأ.
    final errors = validateMoveDraft(
      draft,
      index: LedgerAccountIndex.build(_accounts),
    );
    if (errors.isNotEmpty) {
      setState(() => _error = describeMoveValidationError(errors.first));
      return;
    }
    // س482 (DC-2): تأكيد قبل الترحيل الفوري.
    if (!await confirmImmediatePost(
        context, S.journalEntryTitle)) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final moveId = await widget.db.createMoveDraft(
        journalId: draft.journalId,
        dateText: draft.dateText,
        narration: draft.narration,
        lines: draft.lines,
      );
      await widget.db.postMove(moveId);
      if (!mounted) return;
      messenger.showSnackBar(
          SnackBar(content: Text(S.journalPostedDone)));
      // ساذج جديد بعد النجاح — القيد المرحّل لا يُعدل (07 §1.3).
      setState(() {
        _busy = false;
        for (final line in _lines) {
          line.dispose();
        }
        _lines = [_JournalLine(), _JournalLine()];
        _narration.clear();
        _date.text = todayIsoDate();
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'journal_entry.save');
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(S.journalEntryTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(S.journalEntryTitle)),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى
          // والضيّق بهامشه الأساسي — بنمط نماذج السندات القائم.
          : ListView(
              padding: EdgeInsets.symmetric(
                  horizontal: diqqahAdaptiveHorizontalMargin(context),
                  vertical: 12),
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_error!,
                        style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.error)),
                  ),
                // التاريخ — افتراضه اليوم قابلاً للتعديل (عرف س-111).
                TextField(
                  key: const ValueKey('journal_date'),
                  controller: _date,
                  keyboardType: TextInputType.datetime,
                  decoration: InputDecoration(
                      labelText: S.currenciesDateHint,
                      suffixIcon: calendarPickerSuffix(context, _date)),
                ),
                TextField(
                  key: const ValueKey('journal_narration'),
                  controller: _narration,
                  decoration: InputDecoration(
                      labelText: S.vouchersDescriptionLabel),
                ),
                const SizedBox(height: 8),
                Text(S.journalLinesLabel,
                    style: Theme.of(context).textTheme.titleSmall),
                for (var i = 0; i < _lines.length; i++)
                  _lineCard(i),
                const SizedBox(height: 4),
                // إضافة سطر — القيد قيدان فأكثر واليد تطول ما تشاء.
                OutlinedButton.icon(
                  key: const ValueKey('journal_add_line'),
                  onPressed: () => setState(() => _lines.add(_JournalLine())),
                  icon: const Icon(Icons.add),
                  label: Text(S.journalAddLine),
                ),
                const SizedBox(height: 12),
                // الحفظ — إنشاءٌ وترحيل بضغطة واحدة.
                FilledButton(
                  key: const ValueKey('journal_save'),
                  onPressed: _save,
                  child: Text(S.saveAndPost),
                ),
              ],
            ),
    );
  }

  /// سطر القيد — منسدل الحساب وميدانا الجانبين (السطر جهة واحدة:
  /// مدين أو دائن — التعبئة في أحدهما تكفي والآخر يبقى فارغاً صفراً).
  Widget _lineCard(int index) {
    final line = _lines[index];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('journal_line_${index}_account'),
                    initialValue: line.accountId,
                    isExpanded: true,
                    decoration: InputDecoration(
                        labelText: S.accountLabel,
                        hintText: S.journalPickAccountHint),
                    items: [
                      for (final a in _accounts)
                        DropdownMenuItem<int>(
                            value: a.id,
                            child: Text('${a.code} ${a.name}')),
                    ],
                    onChanged: (value) =>
                        setState(() => line.accountId = value),
                  ),
                ),
                if (_lines.length > 2)
                  IconButton(
                    key: ValueKey('journal_remove_line_$index'),
                    tooltip: S.journalRemoveLine,
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => setState(() {
                          line.dispose();
                          _lines.removeAt(index);
                        }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AmountField(
                    key: ValueKey('journal_line_${index}_debit'),
                    controller: line.debit,
                    minorUnits: _baseMinorUnits,
                    decoration: InputDecoration(labelText: S.debitLabel),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AmountField(
                    key: ValueKey('journal_line_${index}_credit'),
                    controller: line.credit,
                    minorUnits: _baseMinorUnits,
                    decoration: InputDecoration(labelText: S.creditLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
