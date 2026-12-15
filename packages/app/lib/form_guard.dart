import 'package:flutter/material.dart';

import 'l10n/app_strings.dart';

// ═══════════════════════════════════════════════════════════════════
// س251 (D-280 — بكلمة المالك «28. نفذ حماية الفقدان» و«نفذ ما هو عليه
// العرف»): حماية الفقدان لنماذج المستندات — مغادرة نموذجٍ فيه محتوى
// غير محفوظ تُوقف على نافذة قرار لا تُضيعه بصمت الزر الراجع.
//
// العرف القياسي بالصناعة (Odoo وQuickBooks وERPNext): كل نموذج تحريرٍ
// يحرس مغادرته ما دام متسخاً بمحتوى لم يُحفظ — «متابعة التحرير» تبقي
// النموذج و«تجاهل والمغادرة» تضيعه بقرار صريح لا بضغطة عابرة. والحفظ
// الناجح يغلق بلا حرس (مساره pop مباشر لا يمر بالبوابة).
// ═══════════════════════════════════════════════════════════════════

/// نافذة قرار مغادرة نموذج متسخ — تُستدعى من onPopInvokedWithResult حين
/// اعترض PopScope مغادرةً بمحتوى غير محفوظ: «متابعة التحرير» تبقى
/// و«تجاهل والمغادرة» تغلق بقرار صريح.
Future<void> confirmDiscardDraftForm(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(S.discardEditsTitle),
      content: Text(S.discardEditsBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(S.keepEditingAction),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(S.discardAndLeaveAction),
        ),
      ],
    ),
  );
  if (leave == true && context.mounted) {
    Navigator.of(context).pop();
  }
}

/// س329 (مسار التجربة الموحد — لوحة الشل لنموذج البطاقة): قرار مغادرة
/// **بلا إغلاق** — الأخت القائمة أعلاه تغلق الطريق بنفسها (سياق
/// PopScope)، أما مالك اللوحة فلا يملك إغلاقاً أصلاً: تبديل اختيار لوحة
/// الشل يسأل عن محتوى البطاقة المتسخة فتُعاد له إجابته صريحة (true =
/// تجاهل المحتوى وبدّل، false = متابعة التحرير) والإغلاق بيد السائل
/// وحده — النصان والأزرار ذاتها حرفاً لا مفاتيح جديدة.
Future<bool> confirmDiscardDraftFormChoice(BuildContext context) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(S.discardEditsTitle),
      content: Text(S.discardEditsBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(S.keepEditingAction),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(S.discardAndLeaveAction),
        ),
      ],
    ),
  );
  return discard ?? false;
}
