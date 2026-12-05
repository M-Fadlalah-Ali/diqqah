/// كثافة العرض — D-295 (س274، الخيار ج من نقطة معالجة الازدحام
/// واقتراح تصغير الخط بطلبه بس273): إعداد واحد بقسم العرض والمظهر
/// يضبط حجم الخط وكثافة المسافات معاً — ثلاث درجات:
///
/// - **متراص**: خط أصغر ومعامل مسافات سالب — يعالج الازدحام بأثر
///   مزدوج فيعرض محتوى أكثر بالشاشة ذاتها.
/// - **متوازن (الافتراضي)**: الثيم بحاله حرفاً — معامل 1.0 وكثافة
///   الجهاز التكيفية القائمة، فلا شيء يتغير بلا طلب.
/// - **مريح**: خط أكبر بلا مساس بالمسافات — لمن يريد نفساً أوسع.
///
/// العقد بنمط الخطوط والمظهر (D-104 وس182): خيار واحد بالإعدادات
/// المشتركة يقرؤه جذر التطبيق عند الإقلاع، وتحديثه من البطاقة يوقظ
/// الجذر فوراً فتتبدل الشاشة كلها بلا إقلاع — وفشل المخزن يعيد
/// الافتراضي بلا كسر، وأي قيمة غريبة تعيد «متوازن» (نمط
/// resolvePageFormat الموثق).
library;

import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_strings.dart';

/// مفتاح الإعدادات المشتركة لكثافة العرض.
const String kDisplayDensityPrefsKey = 'app_display_density';

/// مفاتيح الدرجات الثلاث بالتخزين والعرض.
const String kDensityCompact = 'compact';
const String kDensityBalanced = 'balanced';
const String kDensityComfortable = 'comfortable';

/// الافتراضي: متوازن — الثيم بحاله القائمة حرفاً (لا فرض بلا طلب).
const String kDefaultDisplayDensityKey = kDensityBalanced;

/// خيارات الدرجات بالواجهة — (المفتاح، التسمية).
final List<(String, String)> kDisplayDensityChoices = [
  (kDensityCompact, S.densityCompact),
  (kDensityBalanced, S.densityBalanced),
  (kDensityComfortable, S.densityComfortable),
];

/// مُنبِّه الدرجة الحالية — يقرؤه جذر التطبيق، وتحديثه يعيد بناء الجذر
/// فوراً فتتغير الشاشة كلها بلا إقلاع (نمط الخطوط D-104).
final ValueNotifier<String> appDisplayDensity =
    ValueNotifier<String>(kDefaultDisplayDensityKey);

/// معامل حجم الخط لكل درجة — يُطبق على textTheme بالثيمين معاً.
double displayDensityScaleOf(String key) => switch (key) {
      kDensityCompact => 0.92,
      kDensityComfortable => 1.06,
      _ => 1.0,
    };

/// كثافة المسافات لكل درجة — null يعني كثافة الجهاز التكيفية القائمة
/// (متوازن ومريح)، والمتراص وحده يضيّق المسافات بأثر مزدوج.
VisualDensity? displayDensityVisualOf(String key) => switch (key) {
      kDensityCompact =>
        const VisualDensity(horizontal: -1.5, vertical: -1.5),
      _ => null,
    };

/// قراءة الدرجة المحفوظة عند الإقلاع — وأي فشل (اختبارات بلا مخزن أو
/// منصة بلا إعدادات) يعيد الافتراضي «متوازن» بلا استثناء يكسر إقلاعاً،
/// وأي قيمة غريبة كذلك (نمط الخطوط D-104 ذاته).
Future<void> loadDisplayDensity() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(kDisplayDensityPrefsKey);
    if (saved == kDensityCompact ||
        saved == kDensityBalanced ||
        saved == kDensityComfortable) {
      // التضييق الصريح — الدليل لا يضيّق String? بمقارنات const المزدوجة.
      appDisplayDensity.value = saved!;
    }
  } catch (_) {
    // الافتراضي باقٍ — بلا كسر.
  }
}

/// حفظ الدرجة بعد تغييرها من الإعدادات — والفشل يحتمل: الدرجة تغيّرت
/// بالجلسة أصلاً والمحفوظ يعاد محاولته في الإقلاع التالي.
Future<void> saveDisplayDensity(String key) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kDisplayDensityPrefsKey, key);
  } catch (_) {
    // بلا كسر — الخيار حي بالذاكرة.
  }
}
