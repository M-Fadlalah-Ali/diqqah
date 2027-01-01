/// مساعد مجلدات الاختبار (س496 — TS-4/مشغّل ويندوز): حذف المجلد المؤقت
/// بمحاولات — ويندوز يمسك الملف المغلق حديثاً لحظةً (فحص أمان النظام
/// والفهرسة يمسكان ما أُغلق للتو بلا ذنبٍ من اتصالاتنا) فالحذف بضغطة
/// واحدة يفشل بerrno 32. المحاولات المتتابعة القصيرة عجينة المنصة لا
/// تسامحاً للتسرب: كل اتصالات الاختبار تُغلق قبله بعرف tearDowns.
/// (ليس ملف _test.dart فلا يُشغَّل وحده — مساعدة يستوردها الاختبارات.)
library;

import 'dart:io';

/// حذف مجلد مؤقت بمحاولات متتابعة (١٠ × ٥٠٠مث) — والفشل بعد استنفادها
/// يُرمى كما كان صادقاً.
Future<void> deleteTempDirWithRetry(Directory dir,
    {int attempts = 10}) async {
  for (var i = 0; i < attempts; i++) {
    try {
      if (!await dir.exists()) return;
      await dir.delete(recursive: true);
      return;
    } on FileSystemException {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }
}
