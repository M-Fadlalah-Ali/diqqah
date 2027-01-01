/// س490 (MN-4 + MN-3 — الأداء والتجربة من مراجعة 0.311): حوار رمز
/// استرداد الخزنة — عنصر مستقل قابل للاختبار.
///
/// عقد الحوار: لا يُغلق بالنقر خارجه (barrierDismissible: false)، ولا
/// يُعدّ «مُسجَّلاً» إلا بزر «سجّلته» — فإغلاقه بأي طريق آخر يعيده عند
/// الافتتاح التالي (والرمز يبقى قابلاً للعرض من الإعدادات قائماً —
/// التخفيف الموثق بالمراجعة نفسها). وزر النسخ يمسح الحافظة بعد دقيقة
/// (MN-3 بمسار [copySensitiveWithAutoClear] المشترك).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'clipboard_guard.dart';
import 'l10n/app_strings.dart';

/// يعرض رمز الاسترداد ويعيد true حصراً إذا أقفله صاحبه بـ«سجّلته».
Future<bool> showVaultRecoveryCodeDialog(
  BuildContext context,
  String code,
) async {
  final recorded = await showDialog<bool>(
    context: context,
    // س490 (MN-4): النقر خارج الحوار لا يغلقه — الرمز استردادُ خزنة
    // لا يمر بنقرة طائشة.
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(S.mainRecoveryCodeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.mainRecoveryCodeBody),
          const SizedBox(height: 12),
          SelectableText(code,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5)),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () {
            // س490 (MN-3): نسخ حساس بمسح تلقائي بعد دقيقة — الحافظة لا
            // تحفظ مفتاح كل النسخ إلى الأبد.
            unawaited(copySensitiveWithAutoClear(code));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(S.clipboardSensitiveCopied)),
            );
          },
          icon: const Icon(Icons.copy),
          label: Text(S.mainCopyAction),
        ),
        FilledButton(
          key: const ValueKey('vault_recovery_recorded'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(S.mainRecordedAction),
        ),
      ],
    ),
  );
  return recorded == true;
}
