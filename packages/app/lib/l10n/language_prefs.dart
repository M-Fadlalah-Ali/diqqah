// س238 (المرحلة د-1 — D-241/2 وD-241/3): حالة اللغة بجذر التطبيق —
// منبّه القيمة بنمط المظهر والخطوف والتقويم (س182/س233)، وسلسلة حسم
// «لغة لكل مستخدم مع احتياط الجهاز»، والتطبيق اللحظي الذي يوقظ الجذر
// كله فوراً بلا إقلاع جديد. الشاشات لا تعرف هذا الملف — تقرأ «S»
// وحده (فهرس الوكيل)، والجذر وحده يستمع للمنبّه (نمط appThemeMode).
library;

import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart' show ValueNotifier;

import 'package:diqqah_storage/diqqah_storage.dart';

import 'app_strings.dart' show S;

/// س238: محلية الجهاز — خلفية قابلة للحقن (عرف biometricAvailability
/// الموثق س213: «ما يُختبر هو ما يُشغّل حرفاً»): الإنتاج يقرأ محلية
/// المنصة، وإعداد الاختبارات (test/flutter_test_config.dart) يثبّتها
/// عربية فسلسلة الاحتياط لا تقلب الواجهة داخل الاختبارات (محلية رابط
/// الاختبار en_US والسلسلة تقرؤها حرفاً بلا تثبيت).
Locale Function() deviceLocaleOf = () => PlatformDispatcher.instance.locale;

/// س238: منبّه اللغة الفعالة على الجذر ('ar'/'en') — بطاقتا المبدّل
/// (الإعدادات وبوابة الدخول) تكتبان قيمته بتطبيق applyUiLanguage
/// فتستيقظ شاشات التطبيق كله (المحلية تتغير فينعكس الاتجاه تلقائياً
/// بوفد GlobalWidgetsLocalizations القائم على الجذر).
final ValueNotifier<String> uiLanguage = ValueNotifier<String>('ar');

/// س238 (D-241/2): سلسلة حسم اللغة — لغة لكل مستخدم مع احتياط الجهاز:
/// اختيار المستخدم الصريح (مفتاح `ui_language_u_<id>` من بطاقة
/// الإعدادات) ← لغة هذا الجهاز المعتمدة (مفتاح ui_language من مبدّل
/// بوابة الدخول قبل أي مستخدم) ← محلية الجهاز (ar/en فحسب) ← العربية
/// (لغة المنشأ). المحلية تُمرر طلباً (deviceLocale) لا تُقرأ هنا:
/// الإنتاج يمرر محلية المنصة والاختبارات تحقن قيمتها فالحسم الصافي
/// قابل للفحص بلا منصة (عرف حقن biometricAvailability الموثق س213).
String resolveUiLanguage({
  String? userChoice,
  String? deviceChoice,
  Locale deviceLocale = const Locale('ar'),
}) {
  if (userChoice == 'en' || userChoice == 'ar') {
    // التضييق الصريح — قفز «||» لا يضيّق String? بمقارنتين مزدوجتين
    // (نمط saved! الموثق بloadThemeMode).
    return userChoice!;
  }
  if (deviceChoice == 'en' || deviceChoice == 'ar') {
    return deviceChoice!;
  }
  return deviceLocale.languageCode == 'en' ? 'en' : 'ar';
}

/// س238: قراءة السلسلة من القاعدة — الجاري (جلسة مفتوحة) فلغته
/// الشخصية، وبلا جارٍ فلغة الجهاز المعتمدة، والمحلية من المنصة.
Future<String> resolveUiLanguageFromDb(
  DiqqahDatabase db, {
  int? userId,
  Locale? deviceLocale,
}) async {
  final userChoice =
      userId == null ? null : await db.uiLanguageOfUser(userId);
  final deviceChoice = await db.uiLanguageGlobal();
  return resolveUiLanguage(
    userChoice: userChoice,
    deviceChoice: deviceChoice,
    deviceLocale: deviceLocale ?? deviceLocaleOf(),
  );
}

/// س238 (D-241/3): تطبيق اللغة — الوكيل أولاً (فيصير كل قارئ لS
/// باللغة الجديدة فوراً ولو بلا جذر) ثم المنبّه فيستيقظ الجذر
/// والمحلية والاتجاه (نمط saveThemeMode: التطبيق حي دائماً، والمحفوظ
/// — الذي تكتبه البطاقتان قبل هذا — إن فشل أعيد محاولته في الإقلاع
/// التالي فلا يكسر التبديل شيئاً).
void applyUiLanguage(String code) {
  S.setLanguage(code);
  uiLanguage.value = S.languageCode;
}
