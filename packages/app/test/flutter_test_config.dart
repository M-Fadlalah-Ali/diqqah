// س238 (المرحلة د-1 — D-241/2): إعداد الاختبارات العالمي — لغة
// الاختبارات عربية حصراً.
//
// محلية رابط الاختبار الافتراضية en_US — وسلسلة حسم اللغة
// (احتياط الجهاز: اختيار شخصي ← عام ← محلية الجهاز ← العربية)
// تقرؤها عند الإقلاع فيقلب AppGateُ الواجهة إنكليزية داخل الاختبارات،
// فتنكسر توقعات النصوص العربية بالجذر والبوابة والرئيسية والإعدادات
// والتقارير (درس جولة س238 الأولى: 33 فشلاً بجذر واحد). فتُثبَّت
// المحلية هنا عربية لكل ملف اختبار قبل أي شيء، والوكيل معه —
// واختبارات اللغة ذاتها (س238) تختبر التبديل بS مباشرة وتعيده.
import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/l10n/language_prefs.dart'
    show applyUiLanguage, deviceLocaleOf;

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  // محلية الجهاز في الاختبارات عربية — فاحتياط الجهاز لا يقلب شيئاً
  // (س238: بالخلفية القابلة للحقن deviceLocaleOf — فمحلية رابط
  // الاختبار en_US والسلسلة تقرؤها حرفاً فتقلب الواجهة إنكليزية
  // وتكسر توقعات العربية بالجذر والبوابة والرئيسية والتقارير).
  binding.platformDispatcher.localeTestValue = const Locale('ar');
  deviceLocaleOf = () => const Locale('ar');
  // والوكيل نفسه عربيّاً من الانطلاق (وبين الملفات لو سرّب ملف شيئاً).
  applyUiLanguage('ar');
  await testMain();
}
