import 'package:flutter/material.dart';

import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'reports_screen.dart' show formatMinorAmount;
import 'l10n/app_strings.dart';

/// س328 — تتميم الدفعة الثانية من مسار التجربة الموحد (بسؤال المالك
/// «كيف سأستعرضها؟» وأمره «تابع إلى الدفعة 2» 2026-12-15): «عرض
/// الإذن المرحّل» — الخيار المؤجل بس37 يفتح بكلمته الآن.
///
/// نافذتا تفاصيل مستندات المخزون المرحّلة بمصدر واحد (عرف F-166):
/// قراءة خالصة فوق ما رُحّل حصراً — الأسطر تُقرأ بأسطر المستند ذاتها
/// (stockReceiptLinesOf وstockIssueLinesOf وstockTransferLinesOf —
/// القارئات القائمة «للسجل والتفصيل» منذ يومها) — والبنية نمط نافذتي
/// التحويل بسجل المستودعات وجلسة الجرد القائمتين حرفاً: عنوان بالرقم
/// فسطر تعريف فأسطر السطر الواحد (الصنف بكميته وقيمته المخزنتين وقت
/// الترحيل) وزر إغلاق.
///
/// ن-75 (س358): زر «عكس التحويل» بنافذة التحويل وزر «عكس التجميع»
/// بنافذة التجميع — تأكيدٌ صريح قبل العكس (عين نمط تأكيد الإغلاق
/// والحذف القائم)، والعكس يُرحَّل بتاريخ اليوم (حد صادق معروض
/// بتأكيده)، والرفض بلسان المحرك بأول وصفه داخل النافذة ذاتها فلا
/// حاجة لنافذة ثالثة — وonChanged يُحدِّث سجل الشاشة المستضيفة بعد
/// نجاح العكس (قراءة الشاشة بياناتٍ معلنة لا شائخة).

/// نافذة تفصيل إذن إدخال/إخراج مرحّل — [isReceipt] يختار قارئ
/// الأسطر وعنوان الاتجاه (شاشة الإذن الواحدة باتجاهها تمرره).
Future<void> showStockPermitDetails(
  BuildContext context,
  DiqqahDatabase db, {
  required bool isReceipt,
  required StockDocListRow doc,
}) async {
  final lines = isReceipt
      ? await db.stockReceiptLinesOf(doc.id)
      : await db.stockIssueLinesOf(doc.id);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(isReceipt
          ? S.stockDocsInPermitOf(doc.number)
          : S.stockDocsOutPermitOf(doc.number)),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                '${doc.warehouseName ?? S.stockCountQuestionAlone} — ${doc.dateText} — ${doc.reason}'),
            const SizedBox(height: 8),
            ...[
              for (final line in lines)
                ListTile(
                  dense: true,
                  title: Text(itemDisplayLabel(
                      line.itemName ?? S.stockCountQuestionAlone,
                      line.sku ?? '')),
                  subtitle: Text(S.warehousesQtyValueLine(
                      line.qtyBase, formatMinorAmount(line.valueBaseMinor))),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(S.homeCloseAction),
        ),
      ],
    ),
  );
}

/// س330 (موافقة المالك السابقة على نقر «آخر التجميعات» — «نعم»):
/// نافذة تفصيل تجميع مرحّل بنمط أخواتها حرفاً — عنوان بالرقم فسطر
/// تعريف فأسطر السطر الواحد (المكوّن بكميته وقيمته المخزنتين وقت
/// الترحيل) — والأسطر بقارئها القائم (assemblyLinesOf — «للسجل
/// والتفصيل» منذ يومها) بلا جلب جديد ولا حساب ولا مساس قيد.
///
/// ن-75 (س358): مستند العكس مرآة سالبة — عنوانه «عكس التجميع رقم
/// كذا» وأسطره تُعرض بمقاديرها (اتجاه العكس في عنوانه فلا لبس)،
/// وزر «عكس التجميع» بالأصل حصراً (المعكوس نفسه يُعكس بموضعه هذا
/// أيضاً — فتصحيح خطأ العكس طريقه).
Future<void> showAssemblyDetails(
  BuildContext context,
  DiqqahDatabase db,
  AssemblyListRow doc, {
  VoidCallback? onChanged,
}) async {
  final lines = await db.assemblyLinesOf(doc.id);
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final isReversal = doc.qtyBase < 0;
  var reverseError = '';
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(isReversal
            ? S.assemblyReversalDetailsOf(doc.number)
            : S.assemblyDetailsOf(doc.number)),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  '${doc.warehouseName ?? S.stockCountQuestionAlone} — ${doc.assemblyDate}'),
              const SizedBox(height: 8),
              ...[
                for (final line in lines)
                  ListTile(
                    dense: true,
                    title: Text(itemDisplayLabel(
                        line.itemName ?? S.stockCountQuestionAlone,
                        line.sku ?? '')),
                    subtitle: Text(S.warehousesQtyValueLine(
                        line.qtyBase.abs(),
                        formatMinorAmount(line.valueBaseMinor.abs()))),
                  ),
              ],
              if (reverseError.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    reverseError,
                    style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          // ن-75: عكس التجميع — تأكيدٌ صريح فتنفيذ بالمحرك.
          TextButton(
            onPressed: () => _confirmReverseAssembly(
              dialogContext,
              db,
              doc,
              messenger,
              (e) => setDialogState(() => reverseError = e),
              onChanged,
            ),
            child: Text(S.assemblyReverseAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(S.homeCloseAction),
          ),
        ],
      ),
    ),
  );
}

/// نافذة تفصيل تحويل مرحّل — المصدر الموحد لسجل المستودعات وقائمة
/// «آخر التحويلات» بنموذج التحويل (كانت بسجل المستودعات وحده).
Future<void> showStockTransferDetails(
  BuildContext context,
  DiqqahDatabase db,
  StockTransferListRow transfer, {
  VoidCallback? onChanged,
}) async {
  final lines = await db.stockTransferLinesOf(transfer.id);
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  var reverseError = '';
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(S.warehousesTransferOf(transfer.number)),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  '${transfer.fromName ?? S.stockCountQuestionAlone} ← ${transfer.toName ?? S.stockCountQuestionAlone}'
                  ' — ${transfer.transferDate}'),
              if ((transfer.narration ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(transfer.narration!,
                        style: Theme.of(dialogContext).textTheme.bodySmall),
                  ),
                ),
              const SizedBox(height: 8),
              ...[
                for (final line in lines)
                  ListTile(
                    dense: true,
                    title: Text(itemDisplayLabel(
                        line.itemName ?? S.stockCountQuestionAlone,
                        line.sku ?? '')),
                    subtitle: Text(S.warehousesQtyValueLine(
                        line.qtyBase, formatMinorAmount(line.valueBaseMinor))),
                  ),
              ],
              if (reverseError.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    reverseError,
                    style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          // ن-75: عكس التحويل — تحويل معاكس كامل الأركان بتأكيد صريح.
          TextButton(
            onPressed: () => _confirmReverseTransfer(
              dialogContext,
              db,
              transfer,
              messenger,
              (e) => setDialogState(() => reverseError = e),
              onChanged,
            ),
            child: Text(S.transfersReverseAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(S.homeCloseAction),
          ),
        ],
      ),
    ),
  );
}

/// ن-75 (س358): تأكيد عكس التحويل ثم تنفيذه — الرفض بلسان المحرك
/// داخل نافذة التفاصيل (لا نافذة ثالثة)، والنجاح يُغلق التفاصيل
/// ويُطلع بالرقم الجديد ويُحدِّث سجل الشاشة المستضيفة.
Future<void> _confirmReverseTransfer(
  BuildContext dialogContext,
  DiqqahDatabase db,
  StockTransferListRow transfer,
  ScaffoldMessengerState messenger,
  void Function(String) showError,
  VoidCallback? onChanged,
) async {
  final proceed = await showDialog<bool>(
    context: dialogContext,
    builder: (ctx) => AlertDialog(
      title: Text(S.transfersReverseTitle),
      content: Text(S.transfersReverseBody(transfer.number)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(S.priceUpdateBack),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(S.transfersReverseAction),
        ),
      ],
    ),
  );
  if (proceed != true) return;
  try {
    final newId = await db.stockTransferReverse(
      transferId: transfer.id,
      dateText: DateTime.now().toIso8601String().substring(0, 10),
    );
    final numberRow = await db.customSelect(
      'SELECT number FROM stock_transfers WHERE id = ?',
      variables: [Variable.withInt(newId)],
    ).getSingle();
    final newNumber = numberRow.data['number'] as String;
    Navigator.of(dialogContext).pop();
    messenger.showSnackBar(SnackBar(
      duration: const Duration(seconds: 5),
      content: Text(S.transfersReverseDone(newNumber)),
    ));
    onChanged?.call();
  } on StockTransferValidationException catch (e) {
    showError(firstStockTransferError(e.errors));
  } catch (e) {
    showError('$e');
  }
}

/// ن-75 (س358): تأكيد عكس التجميع ثم تنفيذه — عين نمط عكس التحويل:
/// الرفض بلسان المحرك داخل النافذة، والنجاح يُغلقها ويُطلع ويُحدِّث.
Future<void> _confirmReverseAssembly(
  BuildContext dialogContext,
  DiqqahDatabase db,
  AssemblyListRow doc,
  ScaffoldMessengerState messenger,
  void Function(String) showError,
  VoidCallback? onChanged,
) async {
  final proceed = await showDialog<bool>(
    context: dialogContext,
    builder: (ctx) => AlertDialog(
      title: Text(S.assemblyReverseTitle),
      content: Text(S.assemblyReverseBody(doc.number)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(S.priceUpdateBack),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(S.assemblyReverseAction),
        ),
      ],
    ),
  );
  if (proceed != true) return;
  try {
    final newId = await db.assemblyReverse(
      assemblyId: doc.id,
      dateText: DateTime.now().toIso8601String().substring(0, 10),
    );
    final numberRow = await db.customSelect(
      'SELECT number FROM assemblies WHERE id = ?',
      variables: [Variable.withInt(newId)],
    ).getSingle();
    final newNumber = numberRow.data['number'] as String;
    Navigator.of(dialogContext).pop();
    messenger.showSnackBar(SnackBar(
      duration: const Duration(seconds: 5),
      content: Text(S.assemblyReverseDone(newNumber)),
    ));
    onChanged?.call();
  } on AssemblyValidationException catch (e) {
    showError(firstAssemblyError(e.errors));
  } catch (e) {
    showError('$e');
  }
}
