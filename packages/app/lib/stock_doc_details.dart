import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'reports_screen.dart' show formatMinorAmount;
import 'l10n/app_strings.dart';

/// س328 — تتميم الدفعة الثانية من مسار التجربة الموحد (بسؤال المالك
/// «كيف سأستعرضها؟» وأمره «تابع إلى الدفعة 2» 2026-12-15): «عرض
/// الإذن المرحّل» — الخيار المؤجل بس37 يفتح بكلمته الآن.
///
/// نافذتا تفاصيل مستندات المخزون المرحّلة بمصدر واحد (عرف F-166):
/// قراءة خالصة فوق ما رُحّل حصراً — لا جلب جديد ولا حساب ولا مساس
/// قيد: الأسطر تُقرأ بأسطر المستند ذاتها (stockReceiptLinesOf
/// وstockIssueLinesOf وstockTransferLinesOf — القارئات القائمة
/// «للسجل والتفصيل» منذ يومها) — والبنية نمط نافذتي التحويل بسجل
/// المستودعات وجلسة الجرد القائمتين حرفاً: عنوان بالرقم فسطر
/// تعريف فأسطر السطر الواحد (الصنف بكميته وقيمته المخزنتين وقت
/// الترحيل) وزر إغلاق.
///
/// نقل التحويل هنا يوحّد مصدره: سجل المستودعات وقائمة «آخر
/// التحويلات» بنموذج التحويل نافذة واحدة لا نسختين — والإذنان
/// (الإدخال والإخراج) كانا قائمة ملخص بلا تفاصيل أصلاً فصارا
/// بنقرة البطاقة تفاصيل كاملة (عقد D-246 بسجلات المستندات:
/// الافتراضي نقر البطاقة عرض التفاصيل).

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
/// الترحيل) وزر إغلاق — والأسطر بقارئها القائم (assemblyLinesOf —
/// «للسجل والتفصيل» منذ يومها) بلا جلب جديد ولا حساب ولا مساس قيد.
Future<void> showAssemblyDetails(
  BuildContext context,
  DiqqahDatabase db,
  AssemblyListRow doc,
) async {
  final lines = await db.assemblyLinesOf(doc.id);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(S.assemblyDetailsOf(doc.number)),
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

/// نافذة تفصيل تحويل مرحّل — المصدر الموحد لسجل المستودعات وقائمة
/// «آخر التحويلات» بنموذج التحويل (كانت بسجل المستودعات وحده).
Future<void> showStockTransferDetails(
  BuildContext context,
  DiqqahDatabase db,
  StockTransferListRow transfer,
) async {
  final lines = await db.stockTransferLinesOf(transfer.id);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(S.warehousesTransferOf(transfer.number)),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                '${transfer.fromName ?? S.stockCountQuestionAlone} ← ${transfer.toName ?? S.stockCountQuestionAlone}'
                ' — ${transfer.transferDate}'),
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
