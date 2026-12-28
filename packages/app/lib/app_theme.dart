/// نظام ألوان دِقَّة — نهاري/ليلي/نظامي (س182 — م05 من تقرير فحص
/// الواجهات وفق M3، بأمر المالك الحرفي):
/// «انشئ نظام ألوان نهاري/ليلي/نظام واعتمد للنهاري #ffffff ولليلي
/// #1e1e1e» ثم «اعتمد الألوان الستة: الليلي: الأخضر 8ACCA1 الأحمر
/// EDB0B0 الأزرق A2C2E2 / النهاري: الأخضر 21452C الأحمر 781C1C
/// الأزرق 1F4061».
///
/// العقد:
/// - **ستة ألوان معتمدة بلسان المالك حصراً** — ثلاثة أدوار دلالية
///   (الأخضر أساساً والأحمر خطأً والأزرق ثانوية) بقرينين: نهاري غامق
///   على فاتح، وليلي فاتح على داكن — عرف M3 في tone mapping (النهاري
///   درجات داكنة والليلي درجات فاتحة) فلا لون خام خارج الطبقة.
/// - **خلفيتان معتمدتان**: النهاري #FFFFFF والليلي #1E1E1E — تثبتان
///   scaffoldBackground لا غير، وما عداهما من أدوار الحاويات يتوالد
///   من بذرة المادة الثالثة (ColorScheme.fromSeed) فتنسجم الهوية
///   بلا اختراع ألوان لم يعتمدها المالك.
/// - **ثلاثة أوضاع**: «نظام» يتبع إعداد الجهاز (الافتراضي)، و«نهاري»
///   و«ليلي» بخيار صريح — تخزين بالإعدادات المشتركة بنمط الخطوط
///   (D-104): المُنبِّه يقرؤه جذر التطبيق فتتغير الشاشة فوراً بلا
///   إقلاع، وفشل المخزن يعيد الافتراضي بلا كسر.
/// - الخط يمر من خارج الطبقة (خيار الخط الموحد D-104) فالثيم يبني
///   بعائلة الخط المختار والطبقة لا تعرف الخطوط.
///
/// **مراجعة س203 (بأمر المالك الحرفي «البني للهوية فقط لا غير»):**
/// البني لون الهوية والتفاعل بالوضعين (نهاري `#8B5A3C` وليلي
/// `#D4A57E`): البذرة وprimary والأزرار والمختارات — **والأخضر
/// المعتمد دلالي حصراً** لا يلوّن تفاعلاً عاماً: أزقة س186 الإيجابية
/// تُشتق من ثوابت الأخضر ذاتها لا من primary، فلا يُرى أخضر إلا
/// دائناً لنا أو سليماً أو مطابقاً. البني للمسة فقط لا غير ولا يدخل
/// الأزقة الدلالية أبداً.
library;

import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_strings.dart';

/// مفتاح الإعدادات المشتركة لوضع المظهر.
const String kThemeModePrefsKey = 'app_theme_mode';

/// مفاتيح الأوضاع الثلاثة بالتخزين والعرض.
const String kThemeModeSystem = 'system';
const String kThemeModeLight = 'light';
const String kThemeModeDark = 'dark';

/// الافتراضي: «نظام» — يتبع إعداد الجهاز بلا فرض.
const String kDefaultThemeModeKey = kThemeModeSystem;

/// خيارات الوضع بالواجهة: (المفتاح، التسمية، الأيقونة).
final List<(String, String, IconData)> kThemeModeChoices = [
  (kThemeModeSystem, S.themeSystem, Icons.brightness_auto_outlined),
  (kThemeModeLight, S.themeLight, Icons.light_mode_outlined),
  (kThemeModeDark, S.themeDark, Icons.dark_mode_outlined),
];

/// مُنبِّه الوضع الحالي — يقرؤه جذر التطبيق، وتحديثه يعيد بناء الجذر
/// فوراً فتتبدل الشاشة كلها بخيار واحد بلا إقلاع (نمط الخط D-104).
final ValueNotifier<String> appThemeMode =
    ValueNotifier<String>(kDefaultThemeModeKey);

/// ترجمة مفتاح الوضع إلى ThemeMode — أي قيمة غريبة تعيد «نظام»
/// بلا استثناء (نمط resolvePageFormat الموثق).
ThemeMode themeModeOf(String key) => switch (key) {
      kThemeModeLight => ThemeMode.light,
      kThemeModeDark => ThemeMode.dark,
      _ => ThemeMode.system,
    };

/// قراءة الوضع المحفوظ عند الإقلاع — وأي فشل (اختبارات بلا مخزن أو
/// منصة بلا إعدادات) يعيد الافتراضي «نظام» بلا استثناء يكسر إقلاعاً.
Future<void> loadThemeMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(kThemeModePrefsKey);
    if (saved == kThemeModeLight ||
        saved == kThemeModeDark ||
        saved == kThemeModeSystem) {
      // التضييق الصريح — الدليل لا يضيّق String? بمقارنات const المزدوجة.
      appThemeMode.value = saved!;
    }
  } catch (_) {
    // الافتراضي باقٍ — بلا كسر.
  }
}

/// حفظ الوضع بعد تغييره من الإعدادات — والفشل يحتمل: الوضع تغيّر
/// بالجلسة أصلاً والمحفوظ يعاد محاولته في الإقلاع التالي.
Future<void> saveThemeMode(String key) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kThemeModePrefsKey, key);
  } catch (_) {
    // بلا كسر — الخيار حي بالذاكرة.
  }
}

// ── الألوان الستة المعتمدة بلسان المالك حرفاً (س182) ──

/// النهاري الأخضر — الدور الأساسي بالنهار: هوية دِقَّة الغامقة.
const Color kLightGreen = Color(0xFF21452C);

/// النهاري الأحمر — دور الخطأ بالنهار.
const Color kLightRed = Color(0xFF781C1C);

/// النهاري الأزرق — الدور الثانوي بالنهار.
const Color kLightBlue = Color(0xFF1F4061);

/// الليلي الأخضر — الدور الأساسي بالليل: فاتح على الداكن.
const Color kDarkGreen = Color(0xFF8ACCA1);

/// الليلي الأحمر — دور الخطأ بالليل.
const Color kDarkRed = Color(0xFFEDB0B0);

/// الليلي الأزرق — الدور الثانوي بالليل.
const Color kDarkBlue = Color(0xFFA2C2E2);

/// البني النهاري — لون الهوية والتفاعل حصراً (س203 بأمر المالك
/// «البني للهوية فقط لا غير»): بذرة النهار وprimary فوق الأبيض
/// بتباين > 4.5:1 (اختبار theme_test) — ولا يدخل الأزقة الدلالية
/// أبداً.
const Color kLightIdentityBrown = Color(0xFF8B5A3C);

/// البني الليلي — لون الهوية والتفاعل بالليل (س203): بذرة الليل
/// وprimary الفاتح فوق الداكن بتباين > 4.5:1 — ولا يدخل الأزقة
/// الدلالية أبداً.
const Color kDarkIdentityBrown = Color(0xFFD4A57E);

/// لون أيقونة البلاطة المثبتة النهاري (س413 — بأمر المالك «اللون
/// الذي أردته هو d4a57e» بعد تصويب «d4a57r» غير الصالحة خانات):
/// ظل بني فاتح للسان الأيقونة للمثبتة حصراً بالوضع النهاري —
/// قيمته رقمياً ظِل البني الليلي ذاته (0xFFD4A57E) من عائلة البني
/// الواحدة لا خلط عائلات، والدبوس علامة التثبيت الثانية معه فلا
/// اعتماد على اللون وحده (عرف س397) — والوضع الليلي والمحايد
/// (المعطلة) لا يمسان (بكلمته «حالياً الليلي مقبول فلا تغيير»).
const Color kLightPinnedIconBrown = Color(0xFFD4A57E);

/// س418 (جولة العلاج الثانية — مواصفة القرص المصححة بكلمة المالك بعد
/// تجربته b127): المتغيّر نهاراً هو **الدائرة المحيطة بالأيقونة**
/// ببلاطات الوحدات حصراً — غير المثبتة بقرص بني الهوية 8B5A3C
/// (kLightIdentityBrown) بأيقونة بيضاء (تباين 5.8:1 على البني)
/// والمثبتة بقرص كريمي D4A57E (kLightPinnedIconBrown) بأيقونة قهوة
/// داكنة 5A3E28 (تباين 4.4:1 على الكريمي) — بقيمة ألوان الأيقونتين
/// باقتراح المستشار بموافقته «أوافق ترشيحاتك اللونية» — والوضع
/// الليلي والمحايد (المعطلة) ونسخ المفضلة بلا مساس (بند 3 بس417 —
/// ثم سُوِيت نسخ المفضلة بالقرص العام نهاراً بس424 بكلمة المالك
/// «فقط جعل البلاطات في المفضلة بنفس اللون العام»).
const Color kLightUnpinnedDiscIconWhite = Color(0xFFFFFFFF);
const Color kLightPinnedDiscIconCoffee = Color(0xFF5A3E28);

/// حاوية الخطأ الليلية الهادئة (س202 — بأمر المالك الحرفي «عدل الأحمر
/// كما اقترحت» على شكواه «الأحمر بالليلي قوي وملمّع»): كانت الشريطية
/// الليلية تقرأ errorContainer من بذرة المادة فصار الشريط أحمر صريحاً
/// يلمع فوق خلفية الليل. الضبط الصريح بتون داكن من عائلة الخطأ M3
/// (#8C1D18) أدنى درجة وقرب خلفية الليل فيهدأ الشريط مع بقاء الدلالة،
/// ولسانه الوردي الفاتح باقٍ فوقه بتباين > 4.5:1 (اختبار theme_test).
/// الأزقة الدلالية لا تمسّ — مشتقة من scheme.error لا من الحاوية.
const Color kDarkErrorContainer = Color(0xFF421D17);

/// لسان النص فوق حاوية الخطأ الليلية الهادئة — وردي فاتح مخفف عن
/// قرين M3 الافتراضي (#F9DEDC) فيبقى الزوج مقروءاً هادئاً معاً.
const Color kDarkOnErrorContainer = Color(0xFFE8C0BB);

// ── قواعد التلميح المركزية (س207 — تنظيف ويندوز، بند 4 من نقاش
// المالك المعتمد: «شرح وظيفة الأيقونات على ويندوز يغطي على اسمها») ──
//
// العقد:
// - **التأخير 500ms**: التلميح لا يبزغ عند العبور العابر — عرف سطح
//   المكتب الناضج (Windows/Fluent والويب) فلا ضجيج تلميحات بالممر.
// - **الظهور فوق لا تحت**: الافتراضي المادة يظهر التلميح أسفل الأيقونة
//   فيغطي نص اسمها تحتها (شكوى المالك بند 4) — فالقاعدة المركزية
//   preferBelow:false فيظهر فوق الأيقونة فالتسمية باقية مقروءة دائماً،
//   والمادة تعكس آلياً عند الحافة إن لم يتسع فوق.
// - **ثلاث ثوانٍ عرضاً**: قراءة مريحة ثم هدوء.
// - **لا تلميح يكرر اسم ظاهر**: قاعدة كتابية على الشاشات — والفحص
//   الحي: التلميح الوحيد بالشجرة (بلاطة الرئيسية) يحمل مرحلة الوحدة
//   لا اسمها (الاسم نص ظاهر مستقل) فالقاعدة محققة، والتلميح الوحيد
//   الآخر بشاشة الفواتير (tooltip: على أزرار أيقونية بلا اسم ظاهر)
//   مشروع لأن الاسم غير ظاهر أصلاً.
const Duration kTooltipWaitDuration = Duration(milliseconds: 500);
const Duration kTooltipShowDuration = Duration(seconds: 3);

/// سمة التلميح الموحدة — تمر للثيمين معاً حرفاً (immutable مشترك).
const TooltipThemeData kDiqqahTooltipTheme = TooltipThemeData(
  waitDuration: kTooltipWaitDuration,
  showDuration: kTooltipShowDuration,
  preferBelow: false,
);

// ── قاعدة حواف 12 (س248 — D-271 بتوجيه المالك التنفيذي لتوحيد
// شكل أزرار الإجراءات، وأحكامه الستة على أسئلة التنفيذ) ──
//
// الشكل البيضوي (Stadium — نصف القطر الدائري الكامل) ممنوع على
// أزرار الإجراءات الرئيسية منعاً باتاً: هو شكل الفلاتر والوسوم في
// معايير Material Design، وشكل البطاقة (زوايا معتدلة) أوفر مساحة
// لمس وأليق بطابع تطبيق محاسبي مؤسسي — والقاعدة: زوايا 12 هي ذات
// زوايا البطاقات (س203) فلا قامتان بصريتان في التطبيق.
//
// النطاق بكلمة المالك حرفاً: Filled وOutlined (وElevated بموضعه
// الوحيد بشاشة الخطأ عملاً بالحظر الأصلي للبيضوي على أزرار الإجراءات
// — وإن أراده المالك بيضوياً فكلمته الناسخة تنسخه فوراً) —
// **ولا تشمل القاعدة**: TextButton (حوارات M3 نصاً صافياً بلا خلفية
// بيضوية — بكلمته «لا تحوّله إلى بطاقة، ولا إلى أي شكل آخر»)،
// وSegmentedButton ومكوّنات الاختيار (Chips وTabs — «دلالتها
// مختلفة»)، والشارات (عرفها الدائري/50%)، والأيقونات القرصية.
//
// التنفيذ مركزي بالثيمين معاً حصراً: لا موضعاً واحداً في الشاشات
// يضبط شكل زر بنفسه (جرد س271: صفر تجاوز شكل محلي) فالثيم هو
// المصدر الأوحد — و12 قيمة ثابتة في دستور التصميم لا استثناءات
// فيها بكلمة المالك «لا استثناءات».
const OutlinedBorder kDiqqahActionButtonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(12)),
);

/// خلفية النهار المعتمدة: أبيض خالص.
const Color kLightBackground = Color(0xFFFFFFFF);

/// خلفية الليل المعتمدة: داكن بدرجة #1E1E1E.
const Color kDarkBackground = Color(0xFF1E1E1E);

/// ثيم النهار — الأدوار الثلاثة المعتمدة فوق خلفية بيضاء، والحاويات
/// من بذرة المادة الثلاثة فتنسجم بلا ألوان مبتدعة — ومعها أزقة دِقَّة
/// الدلالية (س186) مشتقة من الأدوار الدلالية المعتمدة لا من primary
/// بعد مراجعة س203.
/// D-295 (س274 — الخيار ج من نقطة معالجة الازدحام واقتراح تصغير
/// الخط بطلبه بس273): درجة كثافة العرض تُطبق عند بناء الثيم — معامل
/// حجم الخط على نصوصه وكثافة مسافاته معاً، والافتراضي (متوازن: 1.0
/// بلا كثافة) يعيد الثيم بحاله القائمة حرفاً فلا يتغير سلوك بلا طلب.
ThemeData buildLightTheme(String fontFamily,
    {double fontScale = 1.0, VisualDensity? visualDensity}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: kLightIdentityBrown,
    brightness: Brightness.light,
  ).copyWith(
    primary: kLightIdentityBrown,
    onPrimary: kLightBackground,
    secondary: kLightBlue,
    onSecondary: kLightBackground,
    error: kLightRed,
    onError: kLightBackground,
    surface: kLightBackground,
  );
  final theme = ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: kLightBackground,
    // س203 (صقل M3): بطاقات مسطحة بزوايا موحدة — بلا ظل يزاحم
    // الأزقة الدلالية وبلا هوامش مفروضة تُغيّر ما ضبطته المواضع.
    cardTheme: const CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    // س248 (D-271): قاعدة حواف 12 لأزرار الإجراءات الرئيسية —
    // الثيم المصدر الأوحد فلا بيضوي بإجراء، والاستثناءات بالنطاق
    // المقنن حرفاً (TextButton وSegmentedButton والوسوم والشارات).
    filledButtonTheme: const FilledButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll<OutlinedBorder>(
            kDiqqahActionButtonShape),
      ),
    ),
    outlinedButtonTheme: const OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll<OutlinedBorder>(
            kDiqqahActionButtonShape),
      ),
    ),
    elevatedButtonTheme: const ElevatedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll<OutlinedBorder>(
            kDiqqahActionButtonShape),
      ),
    ),
    // س207: قواعد التلميح المركزية — فوق الأيقونة لا تحت فلا تلميح
    // يغطي اسم ظاهراً، وبتأخير 500ms فلا بزغ عبور.
    tooltipTheme: kDiqqahTooltipTheme,
    extensions: [diqqahLanesFromScheme(scheme)],
  );
  // D-295 (س274): الكثافة تطبق آخر بناء الثيم — متوازن يعود كما هو.
  return _applyDisplayDensity(theme, fontScale, visualDensity);
}

/// D-295 (س274): تطبيق كثافة العرض على الثيم — معامل حجم الخط على
/// نصوصه وكثافة مسافاته معاً، والمتوازن (الافتراضي) يعود بحاله حرفاً
/// فلا شيء يتغير بلا طلب (كثافة الجهاز التكيفية القائمة باقية).
ThemeData _applyDisplayDensity(
    ThemeData theme, double fontScale, VisualDensity? visualDensity) {
  if (fontScale == 1.0 && visualDensity == null) return theme;
  return theme.copyWith(
    textTheme: _scaledTextTheme(theme.textTheme, fontScale),
    primaryTextTheme: _scaledTextTheme(theme.primaryTextTheme, fontScale),
    visualDensity: visualDensity,
  );
}

/// D-295 (س274): التحجيم الآمن — أسلوب الثيم الخام كله وارث بلا حجم
/// صريح (سواد M3 ألوان بلا هندسة، والهندسة تُدمج عند تثبيت الثيم
/// بThemeData.localize من Typography.englishLike2021) وTextStyle.apply
/// يرفض معامل الحجم على الوارث فيكسر التأكيد البناء — فالأسلوب الصريح
/// الحجم يُضرب حجمه بالمعامل، والوارث يُموَّل من الهندسة المعيارية
/// ذاتها (14 لbodyMedium و16 لtitleMedium...) فلا رقم مخترع بيدنا —
/// والوكيل الأساسي كذلك فلا ينشق ثيم النصوص على الأسطح الأولية.
TextTheme _scaledTextTheme(TextTheme t, double f) {
  const geo = Typography.englishLike2021;
  TextStyle? s(TextStyle? x, TextStyle? g) {
    if (x == null) return null;
    final base = x.fontSize ?? g?.fontSize;
    if (base == null) return x;
    return x.copyWith(fontSize: base * f);
  }

  return t.copyWith(
    displayLarge: s(t.displayLarge, geo.displayLarge),
    displayMedium: s(t.displayMedium, geo.displayMedium),
    displaySmall: s(t.displaySmall, geo.displaySmall),
    headlineLarge: s(t.headlineLarge, geo.headlineLarge),
    headlineMedium: s(t.headlineMedium, geo.headlineMedium),
    headlineSmall: s(t.headlineSmall, geo.headlineSmall),
    titleLarge: s(t.titleLarge, geo.titleLarge),
    titleMedium: s(t.titleMedium, geo.titleMedium),
    titleSmall: s(t.titleSmall, geo.titleSmall),
    bodyLarge: s(t.bodyLarge, geo.bodyLarge),
    bodyMedium: s(t.bodyMedium, geo.bodyMedium),
    bodySmall: s(t.bodySmall, geo.bodySmall),
    labelLarge: s(t.labelLarge, geo.labelLarge),
    labelMedium: s(t.labelMedium, geo.labelMedium),
    labelSmall: s(t.labelSmall, geo.labelSmall),
  );
}

/// ثيم الليل — الأدوار الثلاثة الفاتحة فوق خلفية داكنة، ونصوص الأدوار
/// بلون الخلفية الداكن نفسها فتبقى الأزواج الثلاثة مقروءة — ومعها
/// أزقتاه الدلالية (س186) المشتقة منها.
/// D-295 (س274): ذات المعاملين بثيم الليل — درجة واحدة تحكم الثيمين
/// معاً (المساعد ذاته بنهاية النهار).
ThemeData buildDarkTheme(String fontFamily,
    {double fontScale = 1.0, VisualDensity? visualDensity}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: kDarkIdentityBrown,
    brightness: Brightness.dark,
  ).copyWith(
    primary: kDarkIdentityBrown,
    onPrimary: kDarkBackground,
    secondary: kDarkBlue,
    onSecondary: kDarkBackground,
    error: kDarkRed,
    onError: kDarkBackground,
    // س202: حاوية الخطأ الليلية الهادئة بأمر المالك «عدل الأحمر كما
    // اقترحت» — شريط المتابعة/التنبيه الليلي كان يلمع بصرياً فهدأ
    // بتون داكن قرب الخلفية مع بقاء الدلالة وتباين اللسان > 4.5:1.
    errorContainer: kDarkErrorContainer,
    onErrorContainer: kDarkOnErrorContainer,
    surface: kDarkBackground,
    // س225 (خ7 من الدفعة الأولى للحيوية بأمر المالك «الليل يكتسب
    // عمقاً»): سلالم الحاويات الخمس تُشتق بمزج البذرة البنية على
    // الخلفية المعتمدة بنسب متدرجة فتطفو البطاقات والأقراص فوق
    // السطح بدفء الهوية لا بلون خام — عقد س182 باقٍ حرفاً: الخلفية
    // المعتمدة وسطح المخطط لا يُمسّان، والأدوار الدلالية وأزقتها
    // لا تُمسّ، والنهار بأدواره المشتقة كما كان.
    surfaceContainerLowest:
        Color.lerp(kDarkBackground, kDarkIdentityBrown, 0.02)!,
    surfaceContainerLow:
        Color.lerp(kDarkBackground, kDarkIdentityBrown, 0.055)!,
    surfaceContainer:
        Color.lerp(kDarkBackground, kDarkIdentityBrown, 0.09)!,
    surfaceContainerHigh:
        Color.lerp(kDarkBackground, kDarkIdentityBrown, 0.13)!,
    surfaceContainerHighest:
        Color.lerp(kDarkBackground, kDarkIdentityBrown, 0.18)!,
  );
  final theme = ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: kDarkBackground,
    // س203 (صقل M3): نفس البلاط المسطح بالليل انسجاماً مع النهار.
    cardTheme: const CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    // س248 (D-271): ذات قاعدة حواف 12 بالليل — الثيمان بتطابق حرفي.
    filledButtonTheme: const FilledButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll<OutlinedBorder>(
            kDiqqahActionButtonShape),
      ),
    ),
    outlinedButtonTheme: const OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll<OutlinedBorder>(
            kDiqqahActionButtonShape),
      ),
    ),
    elevatedButtonTheme: const ElevatedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll<OutlinedBorder>(
            kDiqqahActionButtonShape),
      ),
    ),
    // س207: قواعد التلميح المركزية — نفس السمة بالوضعين حرفاً.
    tooltipTheme: kDiqqahTooltipTheme,
    extensions: [diqqahLanesFromScheme(scheme)],
  );
  // D-295 (س274): الكثافة تطبق آخر بناء الليل كذلك.
  return _applyDisplayDensity(theme, fontScale, visualDensity);
}

// ── الأزقة الدلالية (س186 — بقية م05 من تقرير فحص M3) ──
//
// العقد: لكل موضع لوني دلالي (نوع فاتورة، حالة أمر، جدة سطر، صحة نسخ)
// زوقٌ واحد من ثلاثة أدوار معتمدة لا غير: الإيجابي الأخضر (دائن لنا /
// سليم / مطابق)، والسلبي الأحمر (مدين علينا / خطأ / فشل)، والانتباه
// الأزرق (معلومة / التزام معلن / تنبيه بلا فشل) — بقرين مخطط لكل دور
// (بلا تعبئة) يفرّق المردودَ عن أصله، وقرين محايد باهت بلا دلالة.
// التعبئة والإطار يُشتقان بألفا من لون الدور فوق خلفية المخطط نفسها،
// فلا تُخترع عائلة لونية لم يعتمدها المالك (عقد س182 باقٍ حرفاً)،
// والتباين يُفحص اختباراً بحد WCAG 4.5:1 بالوضعين.

/// زوق دلالي واحد — نص وتعبئة وإطار، والتعبئة الشفافة تعني زوقاً
/// مخططاً (المردودات) يقرأ إطاره دون غمر خلفية.
@immutable
class DiqqahLane {
  const DiqqahLane({
    required this.fg,
    required this.bg,
    required this.border,
    this.outlined = false,
  });

  /// لون النص والأيقونة فوق التعبئة.
  final Color fg;

  /// تعبئة الخلفية — شفافة للزوق المخطط.
  final Color bg;

  /// لون الإطار المحيط.
  final Color border;

  /// زوق مخطط (مردود) — بلا تعبئة وإطاره بلون الدور كاملاً.
  final bool outlined;
}

/// أزقة دِقَّة السبعة — مسجلة بامتداد الثيم فتتبدل بالوضعين معه.
@immutable
class DiqqahLanes extends ThemeExtension<DiqqahLanes> {
  const DiqqahLanes({
    required this.positive,
    required this.negative,
    required this.attention,
    required this.positiveOutline,
    required this.negativeOutline,
    required this.attentionOutline,
    required this.neutral,
  });

  /// الإيجابي — الأخضر المعتمد: دائن لنا / سليم / مطابق / وفّى.
  final DiqqahLane positive;

  /// السلبي — الأحمر المعتمد: مدين علينا / خطأ / فشل / ملغى.
  final DiqqahLane negative;

  /// الانتباه — الأزرق المعتمد: معلومة / معلن / تنبيه بلا فشل.
  final DiqqahLane attention;

  /// مردود الاتجاه الإيجابي (مردود شراء) — أخضر بإطار بلا تعبئة.
  final DiqqahLane positiveOutline;

  /// مردود الاتجاه السلبي (مردود بيع) — أحمر بإطار بلا تعبئة.
  final DiqqahLane negativeOutline;

  /// انتباه مخطط — أزرق بإطار (سيُنشأ آلياً بعد الاعتماد).
  final DiqqahLane attentionOutline;

  /// المحايد — بلا دلالة: باهت من أدوار المخطط ذاته.
  final DiqqahLane neutral;

  @override
  DiqqahLanes copyWith({
    DiqqahLane? positive,
    DiqqahLane? negative,
    DiqqahLane? attention,
    DiqqahLane? positiveOutline,
    DiqqahLane? negativeOutline,
    DiqqahLane? attentionOutline,
    DiqqahLane? neutral,
  }) =>
      DiqqahLanes(
        positive: positive ?? this.positive,
        negative: negative ?? this.negative,
        attention: attention ?? this.attention,
        positiveOutline: positiveOutline ?? this.positiveOutline,
        negativeOutline: negativeOutline ?? this.negativeOutline,
        attentionOutline: attentionOutline ?? this.attentionOutline,
        neutral: neutral ?? this.neutral,
      );

  @override
  DiqqahLanes lerp(DiqqahLanes? other, double t) {
    if (other == null) return this;
    DiqqahLane lerpLane(DiqqahLane a, DiqqahLane b) => DiqqahLane(
          fg: Color.lerp(a.fg, b.fg, t)!,
          bg: Color.lerp(a.bg, b.bg, t)!,
          border: Color.lerp(a.border, b.border, t)!,
          outlined: t < 0.5 ? a.outlined : b.outlined,
        );
    return DiqqahLanes(
      positive: lerpLane(positive, other.positive),
      negative: lerpLane(negative, other.negative),
      attention: lerpLane(attention, other.attention),
      positiveOutline: lerpLane(positiveOutline, other.positiveOutline),
      negativeOutline: lerpLane(negativeOutline, other.negativeOutline),
      attentionOutline: lerpLane(attentionOutline, other.attentionOutline),
      neutral: lerpLane(neutral, other.neutral),
    );
  }
}

/// بناء زوق معبأ من لون الدور — التعبئة مزج 10% والحد 34% فوق خلفية
/// المخطط فتبقى الأزواج فاتحة النهار داكنة الليل بتباين مقروء.
DiqqahLane _filledLane(Color role, Color surface) => DiqqahLane(
      fg: role,
      bg: Color.lerp(surface, role, 0.10)!,
      border: Color.lerp(surface, role, 0.34)!,
    );

/// بناء زوق مخطط — بلا تعبئة وإطاره بلون الدور كاملاً فيقرأ عوداً.
DiqqahLane _outlineLane(Color role) => DiqqahLane(
      fg: role,
      bg: const Color(0x00000000),
      border: role,
      outlined: true,
    );

/// اشتقاق الأزقة السبعة من مخطط ألوان.
///
/// **س203:** الإيجابي من ثوابت الأخضر المعتمدة ذاتها بحسب الوضع لا من
/// `scheme.primary` — فprimary صار بُنياً للهوية لا غير بأمر المالك
/// والأخضر دلالي حصراً. الأحمر والأزرق من أدوارهما القائمة.
Color _laneSemanticGreenOf(ColorScheme scheme) =>
    scheme.brightness == Brightness.light ? kLightGreen : kDarkGreen;
DiqqahLanes diqqahLanesFromScheme(ColorScheme scheme) => DiqqahLanes(
      positive: _filledLane(_laneSemanticGreenOf(scheme), scheme.surface),
      negative: _filledLane(scheme.error, scheme.surface),
      attention: _filledLane(scheme.secondary, scheme.surface),
      positiveOutline: _outlineLane(_laneSemanticGreenOf(scheme)),
      negativeOutline: _outlineLane(scheme.error),
      attentionOutline: _outlineLane(scheme.secondary),
      neutral: DiqqahLane(
        fg: scheme.onSurfaceVariant,
        bg: Color.lerp(scheme.surface, scheme.onSurfaceVariant, 0.10)!,
        border: scheme.outlineVariant,
      ),
    );

/// قراءة الأزقة من الثيم الحاكم — وسقوط الثيم القديم (اختبارات بلا
/// طبقتنا) يشتقها من مخطط المادة القائم فلا كسر أبداً.
DiqqahLanes diqqahLanesOf(BuildContext context) {
  final theme = Theme.of(context);
  return theme.extension<DiqqahLanes>() ??
      diqqahLanesFromScheme(theme.colorScheme);
}

// ── ألوان عائلات الوثائق الدلالية (D-251 — الوثيقة التصميمية docs/20 §1،
// قرار المالك الخماسي 2026-12-02) ──
//
// العقد: هوية التفاعل Teak (البني المعتمد س203) باقية بذاتها، وهوية
// الوثائق — ما يعرّف السجل بلون صارخ — ثلاث عائلات دلالية تُطبق
// بالشريط الرفيع (4px) والشارات لا غير:
// - **المبيعات** زيتوني (Moss/Olive): فاتورة البيع ومردودها.
// - **المشتريات** طيني (Terracotta): فاتورة الشراء ومردودها.
// - **الطلبات** رمادي مزرق (Slate Blue): بيعُ الطلبات وشراؤها معاً
//   (العائلة تصنف نوع المستند لا اتجاهه — والأيقونة تفرّق الجهة).
// والمردودان **مخططان بلون عائلتهما** فيُقرأ الانتماء والعود معاً.
//
// **والنسخ الصريح (D-251)**: خريطة ألوان أنواع الفواتير من س186 (البيع
// أخضر والشراء أحمر والمردودان مخططان بالاتجاه المحاسبي) منسوخة بهذا
// القرار، وكذلك توظيف الألوان الستة (س182) في تلوين هوية الوثائق —
// أما الأدوار الستة ذاتها فباقية بحكمها المالي الصغير حصراً (دائن/مدين،
// مطابق ✓، ميل دفتري — داخل الخلايا المالية) وشارات الحالة تحيّدها
// النصوص فلا أحمر/أخضر فيها بعد اليوم.
//
// **القيم مقيسة**: تباين لون النص فوق تعبئة الزوق (مزج 10% فوق
// الخلفية) ≥ 4.5:1 في الوضعين (5.82/7.40 و5.53/6.25 و5.99/7.09 —
// أداة القياس scripts/d251_color_contrast.py بسجل س242) — واختبار
// الثيم يحرسها حرفاً.

/// عائلات الوثائق الثلاث — هوية السجل لا اتجاهه المحاسبي.
enum DiqqahDocFamily {
  /// المبيعات: فاتورة البيع ومردودها — زيتوني Moss/Olive.
  sales,

  /// المشتريات: فاتورة الشراء ومردودها — طيني Terracotta.
  purchases,

  /// الطلبات: بيعها وشراؤها معاً — رمادي مزرق Slate Blue.
  orders,
}

/// عرض الشريط الرفيع للعائلة على حافة بطاقة السجل (D-251) — 4 وحدات
/// منطقية ثابتة بالوضعين وعلى كل الشاشات.
const double kDiqqahFamilyStripWidth = 4;

/// النهاري زيتوني — عائلة المبيعات فوق الأبيض (تباين فوق تعبئة
/// الزوق 5.82:1).
const Color kLightSalesFamily = Color(0xFF55603C);

/// الليلي زيتوني — عائلة المبيعات فوق الداكن (7.40:1).
const Color kDarkSalesFamily = Color(0xFFB2C598);

/// النهاري طيني — عائلة المشتريات فوق الأبيض (5.53:1).
const Color kLightPurchasesFamily = Color(0xFF96482E);

/// الليلي طيني — عائلة المشتريات فوق الداكن (6.25:1).
const Color kDarkPurchasesFamily = Color(0xFFD8A18C);

/// النهاري رمادي مزرق — عائلة الطلبات فوق الأبيض (5.99:1).
const Color kLightOrdersFamily = Color(0xFF4B5A76);

/// الليلي رمادي مزرق — عائلة الطلبات فوق الداكن (7.09:1).
const Color kDarkOrdersFamily = Color(0xFFA9BBD8);

/// لون عائلة الوثائق بالوضع الحاكم — النهاري فوق الأبيض والليلي فوق
/// الداكن، بأزواجهما المقيسة.
Color diqqahFamilyColor(BuildContext context, DiqqahDocFamily family) {
  final light = Theme.of(context).brightness == Brightness.light;
  return switch (family) {
    DiqqahDocFamily.sales =>
      light ? kLightSalesFamily : kDarkSalesFamily,
    DiqqahDocFamily.purchases =>
      light ? kLightPurchasesFamily : kDarkPurchasesFamily,
    DiqqahDocFamily.orders => light ? kLightOrdersFamily : kDarkOrdersFamily,
  };
}

/// زوق عائلة الوثائق (D-251) — بوصفة الأزقة البنائية ذاتها (عقد س186):
/// معبأ بتعبئة مزج 10% وحد مزج 34% فوق خلفية المخطط، أو مخططاً بإطار
/// اللون كاملاً للمردودات — فتبدو الشارات من عائلة بنودها بنفس الوصفة
/// التي بُنيت بها الأزقة الدلالية.
DiqqahLane diqqahFamilyLane(
  BuildContext context,
  DiqqahDocFamily family, {
  bool outlined = false,
}) {
  final color = diqqahFamilyColor(context, family);
  if (outlined) return _outlineLane(color);
  return _filledLane(color, Theme.of(context).colorScheme.surface);
}
