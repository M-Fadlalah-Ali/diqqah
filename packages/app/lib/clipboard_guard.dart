/// س490 (MN-3 — الأداء والتجربة من مراجعة 0.311): النسخ الحساس إلى
/// الحافظة يُمسح تلقائياً بعد مهلة.
///
/// رمز استرداد الخزنة (ومثيله بقسم النسخ) كان يبقى بالحافظة بلا مسح
/// — والحافظة على أندرويد مقروءة لتطبيقات أخرى بحسب الإصدار، وتدخل
/// بمزامنة حافظة بعض لوحات المفاتيح وسجل حافظة ويندوز. العلاج
/// المعتمد: النسخ يعمل فوراً، والمسح بعد دقيقة يخلف الحافظة فارغة،
/// والإخفاق في المسح لا يرمي (أفضل جهد — الرفض المطلق للكتابة ليس
/// عقده). الحقن الاختباري بعرف saveOverride: المؤجِّل والماسح
/// قابلان للت.override فلا يُختبر ما لا يُشغَّل.
library;

import 'dart:async';

import 'package:flutter/services.dart';

/// نسخة حساسة تُمسح بعد [delay] (الدقيقة الافتراضية) — [debugDelay]
/// و[debugClear] لحقن الاختبار حصراً (الإنتاج يمر بالمسار الحقيقي).
Future<void> copySensitiveWithAutoClear(
  String text, {
  Duration delay = const Duration(seconds: 60),
  Future<void> Function(Duration)? debugDelay,
  Future<void> Function(String)? debugClear,
}) async {
  await _setClipboard(text, debugClear);
  try {
    if (debugDelay != null) {
      await debugDelay(delay);
    } else {
      await Future<void>.delayed(delay);
    }
    await _setClipboard('', debugClear);
  } catch (_) {
    // مسح الحافظة أفضل جهد: إخفاقه يترك النص بأمانة حافظة النظام
    // صاحبها — لا يرمي على مستدعيه أبداً.
  }
}

Future<void> _setClipboard(
  String text,
  Future<void> Function(String)? debugClear,
) async {
  if (debugClear != null) {
    await debugClear(text);
    return;
  }
  await Clipboard.setData(ClipboardData(text: text));
}
