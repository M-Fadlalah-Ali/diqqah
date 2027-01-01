import 'dart:async' show unawaited;
import 'dart:io' show Directory, File;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show PasswordHasher, kReviewerPermissionsSeed;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'aging_prefs.dart';
import 'app_theme.dart';
import 'auto_backup_prefs.dart';
import 'backup_center.dart';
import 'boot_images.dart';
import 'calendar_localizations.dart';
import 'calendar_prefs.dart';
import 'csv_export_prefs.dart';
import 'db_key_vault.dart';
import 'device_gate_screen.dart';
import 'display_density.dart';
import 'gate_error_screen.dart';
import 'hijri_display.dart';
import 'l10n/language_prefs.dart' show applyUiLanguage, resolveUiLanguageFromDb, uiLanguage;
import 'first_run_screen.dart';
import 'home_screen.dart';
import 'item_images.dart';
import 'l10n/app_strings.dart';
import 'l10n/strings_ar.dart' show SAr;
import 'native_pbkdf2.dart';
import 'print_copies.dart';
import 'privacy_cover.dart';
import 'print_image_prefs.dart';
import 'restore_gate_screen.dart';
import 'session_guard.dart';
import 'ui_fonts.dart';
import 'vault_recovery_dialog.dart';
import 'dq_log.dart';

/// D-104 (دفعة 8 س39): تسجيل عائلتي الخط (ساحل/تجوال) وقراءة الخيار
/// المحفوظ قبل الإقلاع — والخطوط مدمجة حصراً (لا خطوط جهاز) بلفظ
/// المالك، وفشل كل خطوة محاط — إقلاع التطبيق أقدس من خط.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadFontChoice();
  await loadPrintImagePrefs();
  // س119: قوالب طباعة الفواتير ونسخة أمين المستودع — قراءتها عند
  // الإقلاع بالنمط ذاته (D-104/D-123) والفاسد يعيد الافتراضي لا يكسر.
  await loadPrintTemplatePrefs();
  // س-151/D-149 (دفعة 15): فوهج أعمار الذمم المخزنة — قراءتها عند
  // الإقلاع بنمط مفاتيح الصور، والفاسد يعيد الافتراضي لا يكسر.
  await loadAgingPrefs();
  // الدفعة 23 (F-167/D-183): خيار عرض الهجري بجانب الميلادي — قراءته
  // عند الإقلاع بالنمط ذاته، والافتراض مطفأ فلا شيء يتغير بلا طلب.
  await loadHijriDisplayPref();
  // ن-91 (م10): فاصل ملفات CSV المختار — قراءته عند الإقلاع بالنمط
  // ذاته، والافتراض الفاصلة (عقد الملفات القائمة) فلا ملف يتغير
  // بلا طلب.
  await loadCsvExportSeparatorPref();
  // س233 (D-231 — المرحلة أ/2): خيارا التقويم — أسماء الأشهر وأول
  // الأسبوع — قراءتهما عند الإقلاع بالنمط ذاته، والافتراض سلوك القائم.
  await loadCalendarPrefs();
  // س233 (D-232 — المرحلة أ/3): خيارات النسخ الآلي — المفتاح الرئيسي
  // وخانات الدورات — قراءتها عند الإقلاع فتراها مرشحة المركز من أول
  // لحاق، والافتراض مفعّل بكل الخانات فلا يتغير سلوك بلا طلب.
  await loadAutoBackupPrefs();
  // س182 (م05 — نظام ألوان نهاري/ليلي/نظامي بأمر المالك): قراءة
  // الوضع المحفوظ قبل الإقلاع بنمط الخطوط — والفاسد يعيد «نظام» بلا كسر.
  await loadThemeMode();
  // D-295 (س274 — الخيار ج من نقطة معالجة الازدحام واقتراح تصغير
  // الخط): كثافة العرض تُقرأ عند الإقلاع بالنمط ذاته — والافتراضي
  // «متوازن» بحالته القائمة فلا يتغير سلوك بلا طلب.
  await loadDisplayDensity();
  await preloadAppFonts();
  // س221 (دفعة سرعة الدخول — المؤجل س219 «تسريع التجزئة بتنفيذ أصلي»
  // بأمر المالك «ابدأ بتنفيذ الدفعات الخمسة بالتسلسل الذي عرضته»):
  // تثبيت النواة الأصيلة للتجزئة قبل أي شاشة — قناة المنصة بتحقق ذاتي
  // بمتجه معياري (لحظياً بتكرارات صغيرة ومهلة قصيرة فالإقلاع أقدس)،
  // وأي فشل أو قناة غائبة (ويندوز/الاختبارات) يبقي عزل الخلفية
  // الخالص بعقد س219 حرفاً.
  await NativePbkdf2Engine.probeAndInstall();
  runApp(const DiqqahApp());
}

/// إطار دِقَّة — واجهة واحدة تعمل على أندرويد وWindows (F-001).
///
/// س-135 (D-129 — دفعة 11): لغة التطبيق عربية فيثبت اتجاه الواجهة
/// من اليمين في كل الشاشات — القوائم والأسهم الراجعة وترتيب العناصر
/// تنعكس كالتقارير العربية تماماً بلفظ المالك «أولاً موافق» على
/// اقتراح المستشار. الوفدون من حزمة SDK الرسمية flutter_localizations
/// حصراً بلا حزمة خارجية (شرط البوابة)، واللغة المثبتة العربية
/// الوحيدة فيسمد الاتجاه على كل جهاز بلا خيارات ولا قوائم.
class DiqqahApp extends StatelessWidget {
  final DiqqahDatabase? db;

  /// تجاوز مسار القاعدة (اختبارات) — الإنتاج يشتقه من مجلد الدعم.
  final String? dbPath;

  /// عدد تكرارات PBKDF2 — حقن للاختبارات، الافتراضي الإنتاجي.
  final int hasherIterations;

  /// س233 (D-233) ثم س240 (D-243 بأمر المالك «شاشة أولية 1.5 ثانية»):
  /// الحد الأدنى لوجه التحضير قبل أي كشف — الإنتاج ثانية ونصف،
  /// واختبارات فشل الافتتاح تحقن الصفر فتصل شاشة الخطأ فوراً.
  final Duration splashMinimum;

  const DiqqahApp({
    super.key,
    this.db,
    this.dbPath,
    this.hasherIterations = PasswordHasher.secureIterations,
    this.splashMinimum = const Duration(milliseconds: 1500),
  });

  @override
  Widget build(BuildContext context) {
    // D-104: خيار واحد يغيّر العرض والطباعة معاً (جواب المالك «واحد»)
    // — ValueListenableBuilder يعيد بناء الجذر فور تغيير الخيار من
    // الإعدادات فتتغير الشاشات والمطبوعات لحظياً دون إقلاع جديد.
    //
    // س182 (م05): المُنبِّه الثاني لوضع المظهر — نهاري/ليلي/نظام بأمر
    // المالك — بذات النمط: الجذر يعاد بناؤه فور تغيير الوضع من
    // الإعدادات فتتبدل الشاشة كلها بلا إقلاع جديد.
    // س213 (D-217): مستمع نشاط الجلسة على الجذر — اللمس والحركة
    // والعجلة على كل الطبقات تمدّ عدّ الحارس فلا قفل أثناء استخدام
    // حي. الحارس ذاته يبدأ بالرئيسية حصراً (جلسة نشطة) ويصمت
    // على البوابة والتهيئة والاستعادة.
    return SessionIdleGuard.pointerActivityListener(
      child: ValueListenableBuilder<String>(
        valueListenable: appThemeMode,
        builder: (context, modeKey, _) => ValueListenableBuilder<String>(
          valueListenable: appFontChoice,
          builder: (context, fontKey, _) => ListenableBuilder(
            // س233 (D-231 — المرحلة أ/2): الجذر يعاد بناؤه بتغير خيارَي
            // التقويم — وفد الترجمة الحاكم يُبنى بقيمتيهما الجاريتين
            // فيرى منتقي التاريخ الشهر المختار وأول الأسبوع فوراً.
            listenable: Listenable.merge([
              // D-295 (س274): كثافة العرض مدمجة بالجذر — تغيير الدرجة
              // من الإعدادات يعيد بناء الجذر كله فوراً فتتبدل الشاشات
              // بخطوطها ومسافاتها معاً (نمط الخطوط والمظهر ذاته).
              calendarMonthNames,
              calendarWeekStart,
              uiLanguage,
              appDisplayDensity,
            ]),
            builder: (context, _) => MaterialApp(
              title: S.mainAppWord,
              // س491 (SG-6 — بأمر المالك «أوافق على اقتراحك للغلاف
              // البسيط»): غلاف الخصوصية داخل التطبيق (تحت الاتجاه
              // والثيم) — معاينة مبدّل التطبيقات ترى الغلاف لا الأرقام
              // المالية، واللقطة اليدوية (D-248) لا تتأثر أبداً.
              builder: (context, child) =>
                  AppPrivacyCover(child: child!),
              // س-135/D-129 وس238 (D-241/3): الاتجاه تلقائي بالمحلية
              // الآن — عربية من اليمين وإنكليزية من اليسار (وفد
              // GlobalWidgetsLocalizations القائم يقرر Directionality
              // من المحلية) والقوائم والأسهم والشاشات كلها تبع الاتجاه
              // — والمنبّه من مبدّلَي اللغة (الإعدادات وبوابة الدخول)
              // يوقظ الجذر كله بلا إقلاع جديد (نمط المظهر س182).
              locale: Locale(uiLanguage.value),
              supportedLocales: const [Locale('ar'), Locale('en')],
              // س233 (D-231): وفد التقويم الحاكم أولاً — المفوّضون
              // الأوائل بالقائمة لهم الأسبقية فيرتج هذا الوفد على الجذر
              // العالمي، فيتحكم بشهر رأس المنتقي وأول أيام أسبوعه
              // بأسماء الأشهر واليوم المختارَين (دروس الجولة المحلية).
              localizationsDelegates: [
                DiqqahCalendarMaterialLocalizationsDelegate(
                  monthNames: calendarMonthNames.value,
                  weekStart: calendarWeekStart.value,
                ),
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              // س182 (م05): الثيمان المعتمدان بالألوان الستة وخلفيتَي
              // #FFFFFF و#1E1E1E، والوضع من اختيار المظهر (نظام/نهاري/ليلي).
              // D-295 (س274): الثيمان بدرجة الكثافة الجارية — متوازن
              // افتراضياً بحاله القائمة حرفاً، والمتراص أصغر خطاً وأضيق
              // مسافات (درجة واحدة تجمع الخط والمسافات معاً).
              theme: buildLightTheme(appFontFamily(fontKey),
                  fontScale: displayDensityScaleOf(appDisplayDensity.value),
                  visualDensity:
                      displayDensityVisualOf(appDisplayDensity.value)),
              darkTheme: buildDarkTheme(appFontFamily(fontKey),
                  fontScale: displayDensityScaleOf(appDisplayDensity.value),
                  visualDensity:
                      displayDensityVisualOf(appDisplayDensity.value)),
              themeMode: themeModeOf(modeKey),
              home: AppGate(
                db: db,
                dbPath: dbPath,
                hasherIterations: hasherIterations,
                // س240 (D-243): الحد الأدنى ثانية ونصف بالإنتاج
                // حصراً — والحقن الاختباري (قاعدة محقونة) يتجاوزه
                // فلا يبطئ اختباراً واحداً.
                splashMinimum:
                    db == null ? splashMinimum : Duration.zero,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// بوابة أول التشغيل (F-014، س-01): لا شاشة قبل إنشاء المدير —
/// بلا مستخدمين تُفتح شاشة التهيئة، وبمدير موجود تُفتح الهيكلية (F-016).
class AppGate extends StatefulWidget {
  final DiqqahDatabase? db;
  final String? dbPath;
  final int hasherIterations;

  /// س240 (D-243 — بأمر المالك «شاشة أولية 1.5 ثانية»): الحد الأدنى
  /// لوجه التحضير قبل أي كشف — الإنتاج ثانية ونصف (لا وميض انطلاقة)،
  /// والاختبارات حقن الصفر أو القاعدة المحقونة فتتجاوزه.
  final Duration splashMinimum;

  const AppGate({
    super.key,
    this.db,
    this.dbPath,
    this.hasherIterations = PasswordHasher.secureIterations,
    this.splashMinimum = const Duration(milliseconds: 1500),
  });

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  DiqqahDatabase? _db;
  String? _dbPath;

  /// س479 (GE-1): مسار آخر محاولة افتتاح — يُثبَّت فور معرفته ليصل
  /// شاشة الخطأ (وجهة الاستعادة الطارئة) ولو فشل الافتتاح قبل
  /// تعيين [_dbPath].
  String? _attemptedDbPath;
  bool? _hasAnyUser;

  /// ق-ن1-أ (تكليف 2026-11-13 §5): بوابة معلقة بعد استعادة — يقرأها
  /// كل _resolve من مفتاح restore.gate الذي يزرعه applyRestore فلا
  /// تُعرض بيانات قبل دخول مدير النسخة المستعادة، ولا تنجو بإعادة
  /// التشغيل في منتصف البوابة (المفتاح بالقاعدة نفسها).
  bool _restoreGatePending = false;

  /// س212 (D-215): الحالة «مقفلة خارج الجلسة» — الراية session_locked
  /// بapp_meta تُقرأ في كل _resolve فالإقلاع على جلسة مقفلة يعرض
  /// بوابة الجهاز لا الرئيسية فلا ثقب عودة بعد موت العملية، وأفعال
  /// الثلاثة بالرئيسية تعيد كتابتها وتحمل البوابة بغلٍّ واحد هنا.
  bool _sessionLocked = false;

  /// د11 (س229/D-225 الجزء الأول): حارس الطباعة الواحدة لرمز استرداد
  /// الخزنة — مرة واحدة لكل إقلاع جذر على الأكثر، والراية القاطعة
  /// بخزنة الجهاز (لا هذه الراية) فلا يتكرر بكل بناء.
  bool _vaultRecoveryPromptTried = false;

  /// س233 (D-233 — المرحلة أ/4): لسان المرحلة الجارية لشاشة البدء —
  /// منبِّه قيمة لا setState (المراحل تعبر داخل _resolve قبل أول بناء
  /// وبعده بسلام)، وكلاء الافتتاح وحدهم هنا (لا نسخ ولا مزامنة:
  /// مؤشراهما الصغيران بتذييل الرئيسية لا شاشة انتظار).
  final ValueNotifier<String> _splashStage =
      ValueNotifier<String>(S.splashStageAppDir);

  /// س233 (D-233): بدء العد لحساب الحد الأدنى لشاشة البدء.
  final DateTime _bootStarted = DateTime.now();

  /// D-197 (دفعة التحصين الافتتاحي — س96): فشل الافتتاح المعروض بدل
  /// الدورة الأبدية — نصه الحقيقي كامل على شاشة الخطأ.
  String? _error;
  // س490 (MN-5): ملخص المرحلة لشاشة الخطأ — منفصل عن النص الخام.
  String? _errorStage;

  @override
  void initState() {
    super.initState();
    // س241 (D-248): راية FLAG_SECURE أُلغيت بأمر المالك «السماح
    // بلقطة الشاشة» — لا نداء أمنياً عند الافتتاح بعد اليوم.
    _resolve();
  }

  /// س478 (KV-1): فاحص ضياع مفتاح القاعدة — هل على القرص قاعدة
  /// مشفرة قائمة؟ قاعدة نص صريح (هجرة الإرث حديثاً أو لقطة نصية)
  /// تحتاج المفتاح المولَّد فتفتح طريق التوليد، والغائب أو الصغير
  /// أولُ تشغيل حقيقي. الفحص بالترويسة القائمة من التخزين
  /// (fileIsPlaintextSqlite — بيانات وصفية رخيقة لا فتح ملف).
  static bool _existingEncryptedDb(String dbPath) {
    try {
      final f = File(dbPath);
      if (!f.existsSync() || f.lengthSync() < 100) return false;
      return !fileIsPlaintextSqlite(dbPath);
    } catch (_) {
      return false;
    }
  }

  Future<void> _resolve() async {
    // D-197: كل خطوة افتتاح محاطة حرساً — درس العلة الميدانية
    // (تحديث b24→b26 فشلَ ولو أظهر دورة أبدية بلا كلمة): أي رمي
    // في أي مرحلة يظهر على شاشة الخطأ برسالته الحقيقية وزرَّي
    // إعادة المحاولة والمشاركة، فلا دورة بلا كلمة بعد اليوم.
    String stage = S.splashStageAppDir;
    // س233 (D-233): لسان المرحلة يُحدَّث بالمنبِّه فتراه شاشة البدء
    // حياً — والحالات المعطِّلة حصراً (فتح القاعدة وترقيتها ولقطة
    // أمانها وفتح الخزن وفحص التهيئة) بعقد الخطة.
    _splashStage.value = stage;
    try {
      final DiqqahDatabase db;
      final String dbPath;
      final injected = widget.db;
      if (injected != null) {
        // حقن الاختبارات — لا قنوات منصة هنا أبداً.
        db = injected;
        dbPath = widget.dbPath ?? 'diqqah.db';
      } else {
        // مسار الإنتاج (قرار موثق — جلسة م0 الثالثة): ملف القاعدة الوحيد
        // F-012 في مجلد الدعم الخاص بالتطبيق على المنصتين. وتبنّي ملف
        // الجيل السابق «heseb.db» عند أول فتح بعد التسمية (D-053).
        final dir = await getApplicationSupportDirectory();
        dbPath = p.join(dir.path, 'diqqah.db');
        // س479 (GE-1): مسار المحاولة يُثبَّت فور معرفته — فشلٌ بعده
        // يعرض شاشة الخطأ ومعها وجهة الاستعادة الطارئة الصحيحة
        // (كان المسار يضيع مع فشل الحل فتعود الشاشة بلا مخرج).
        _attemptedDbPath = dbPath;
        stage = S.splashStageLegacyAdopt;
        _splashStage.value = stage;
        await adoptLegacyHesebDatabase(dbPath);
        stage = S.splashStageUpgradeSnapshot;
        _splashStage.value = stage;
        // D-197: أول فتح بعد ترقية يحمل ترحيلات على قاعدة حقيقية —
        // اللقطة تسبق مساسها فأي فشل لاحق يبقى قابلاً للاسترجاع.
        await snapshotBeforeUpgrade(
            dbPath, DiqqahDatabase.schemaVersionValue);
        // د11 الجزء الثاني (س230/D-225): جذر سجلات الأحداث والأخطاء
        // من خزنة الجهاز — يُحمل **قبل** فتح القاعدة فالترحيلات نفسها
        // تختتم بالجذر (v28 تختم القائمة الموجودة عند الترقية) وأول
        // كتابة بعدها. فشل الخزنة = الجذر الإرثي المضمّن انخفاضاً
        // موثقاً (يُسجل بالسجل بعد الفتح لا يُسقط الافتتاح — نمط مواد
        // النسخ عينه: أمن النسخ لا يحبس الباب).
        stage = S.splashStageLogRootVault;
        _splashStage.value = stage;
        Object? logRootFailure;
        List<int>? liveLogRoot;
        try {
          liveLogRoot = await LogRootVault().loadOrCreate();
        } catch (e) {
          logRootFailure = e;
        }
        stage = S.splashStageOpenDatabase;
        _splashStage.value = stage;
        // F-150/D-210 P0-ب (س148): خزنة الجهاز تُمرّر للفتح — المفتاح
        // العشوائي 256-bit يُحمل/يُولد من الخزنة (Keystore/DPAPI) ويُرحَّل
        // النص الصريح للمثبتين فوق حزم سابقة عند أول فتح (لقطة preenc
        // ثم VACUUM INTO ثم rekey ثم إعادة تسمية — فشل آمن بأي خطوة).
        db = DiqqahDatabase(
            // س478 (KV-1): فاحص الضياع — قراءة الخزنة الفارغة مع قاعدة
            // مشفرة قائمة على القرص مفتاحٌ ضائع لا «أول تشغيل»، فترمي
            // الخزنة برسالتها إلى شاشة الخطأ بدل توليد صامت فوق بيانات
            // مقفلة إلى الأبد.
            keyVault: SecureStorageKeyVault(
                null, () => _existingEncryptedDb(dbPath)),
            logRootKey: liveLogRoot);
        // د-197: تسخين الاتصال هنا حصراً كي يقع تحميل المفتاح والترحيل
        // والتشفير تحت حرس هذه المرحلة بلا استثناء صامت لاحق.
        await db.customStatement('SELECT 1');
        // س408 (ج-1 — كتالوق س3/§6): بذر دور «مراجع» النمطي السابع
        // (قراءة خمس عشرة وحدة وبوابة التقارير المالية) بعلم القراءة
        // فقط — بذر بيانٍ آمن التكرار بعرف ensureDefaultRoles فأي قاعدة
        // قائمة تضمنه أول فتح، والأدوار القائمة لا تُمسّ أبداً. والاسم
        // من الفهرس العربي للشل حصراً (بيان الدور بلسانه العربي الثابت
        // لا بلسان العرض — عرف أسماء الأدوار بياناتِ دوائر لا مفاتيح
        // عرض)، وفشله أقصى جهد مسجلاً لا يحبس الافتتاح (الدور يضمنه
        // الفتح التالي بالفحص ذاته).
        try {
          await db.ensureRoleSeed(
              name: SAr.rolesReviewerRoleName,
              permissions: kReviewerPermissionsSeed,
              readOnly: true);
        } catch (e) {
          try {
            await db.logError(
                code: 'DQ-0999',
                message: e.toString(),
                context: 'reviewer.seed');
          } catch (_) {}
        }
        // س230: خزنة الجذر الفاشلة تُسجل بصوت عالٍ — والافتتاح يكمل
        // بالجذر الإرثي المضمّن (انخفاض موثق لا صمت).
        if (logRootFailure != null) {
          try {
            await db.logError(
                code: 'DQ-1125',
                message: S.mainVaultRootFailed(logRootFailure),
                context: 'bootstrap');
          } catch (_) {}
        }
        // F-150/D-210 P1-ب (س149): مفتاح الملفات المصاحبة من خزنة الجهاز
        // (KEC مستقل عن مفتاح القاعدة) — س490 (MN-1): المفتاح بأقصى جهد
        // لا يحبس الباب (فشله DQ-1139 والافتتاح يكمل بلا صور لهذه
        // الجلسة)، ومسح ترحيل الصور خلف أول إطار لا قبله (آلاف الصور
        // كانت تُنتظر قبل أي شاشة) — والملف النص الصريح يبقى مقروءاً
        // بالعرض وجمع النسخ حتى يُرحَّل بعقد الجدار الثاني القائم.
        final imagesCipher = await BootImages.loadCipher(
          () => SecureStorageKeyVault.forImages().loadOrCreateKey(),
          onKeyFailure: (e) async {
            try {
              await db.logError(
                  code: 'DQ-1139',
                  message: '${S.mainImagesKeyFailed}$e',
                  context: 'bootstrap');
            } catch (_) {}
          },
        );
        ItemImagesStore.cipher = imagesCipher;
        if (imagesCipher != null) {
          BootImages.scheduleMigration(
            afterFrame: () async => WidgetsBinding.instance.endOfFrame,
            scan: () => migratePlainImagesToEncrypted(
                Directory(imagesDirFor(dbPath)), imagesCipher),
            onMigrationFailures: (migratedImages, failedImages) async {
              try {
                await db.logError(
                    code: 'DQ-1124',
                    message: S.mainImagesMigration(migratedImages, failedImages),
                    context: 'bootstrap');
              } catch (_) {}
            },
          );
        }
      }
      stage = S.splashStageSetupCheck;
      _splashStage.value = stage;
      final hasAnyUser = await db.hasAnyUser();
      if (!mounted) return;
      // دفعة (10): جذر مسارات الصور هو مجلد القاعدة لا مجلد الصور نفسه —
      // لأعمدة القاعدة مسارات نسبية لمجلد القاعدة («images/item-N.jpg»)
      // والقراءة تضمها على الجذر (D-125)؛ ومجلد الصور نفسه يشتق منه
      // النسخ والاستعادة (imagesDirFor). الاختبارات تضبطه يدوياً.
      ItemImagesStore.root = p.dirname(dbPath);
      // تكليف 2026-11-13: فحص بوابة الاستعادة بعد فتح القاعدة — قبل
      // أي عرض بيانات (ق-ن1-أ).
      final gatePending = await db.restoreGate();
      // س212 (D-215): حالة الجلسة بعد فحص الاستعادة — الراية بالقاعدة
      // نفسها فقراءتها هنا تحكم وجه الإقلاع كله.
      var sessionLocked = await db.sessionLocked();
      // س240 (D-244 بأمر المالك «كل إقلاع بارد يمر عبر شاشة الدخول»):
      // حالة «نشطة داخل الجلسة» عمرُها عمرُ العملية لا ما بينها —
      // رايةٌ غائبة عند الإقلاع مع مستخدمين معناها أن العملية السابقة
      // ماتت وجلستها حية (ثقب الموت الشاذ: قتل النظام أو انقطاع أو
      // انهيار)، فتُقفل هنا فوراً قبل أي كشف وجه — حدث صدق تدقيقي
      // («boot») يفرّقه عن أفعال صاحب الجلسة والحارس الآلي، والمستأنف
      // باقٍ للبصمة (D-245: القفل لا يمس current_user_id) — وبلا
      // مستخدمين لا قفلَ إقلاعاً: لا جلسة كانت ولا بيانات خلف التهيئة
      // الأولى فتُعرض شاشة إنشاء المدير بلا حدثٍ دخيل.
      if (!sessionLocked && hasAnyUser) {
        await db.lockSession(via: 'boot');
        sessionLocked = true;
      }
      // س238 (D-241/2 — المرحلة د-1): حسم اللغة بعد فتح القاعدة وقبل
      // أي كشف — الجاري (جلسة مفتوحة لا مقفلة) بلغته الشخصية، وبلا
      // جارٍ فلغة الجهاز المعتمدة فمحلية الجهاز فالعربية. الفشل لا
      // يكسر الافتتاح (العربية القائمة افتراضاً — نمط مواد النسخ:
      // الأمن لا يحبس الباب) ويعاد الحسم عند فتح الجلسة بالبوابة.
      try {
        final current =
            sessionLocked ? null : await db.currentUser();
        applyUiLanguage(
            await resolveUiLanguageFromDb(db, userId: current?.id));
      } catch (_) {}
      final startCenter = widget.db == null;
      // س233 (D-233 — المرحلة أ/4): لا كشف قبل مرور الحد الأدنى لشاشة
      // البدء — فتُرى الانطلاقة لا وميضاً يمر (والاختبار المinject صفره).
      await _respectSplashMinimum();
      if (!mounted) return;
      setState(() {
        _db = db;
        _dbPath = dbPath;
        _hasAnyUser = hasAnyUser;
        _restoreGatePending = gatePending != null;
        _sessionLocked = sessionLocked;
        _error = null;
      });
      if (startCenter && BackupCenter.instance == null) {
        // س216: مركز النسخ خارج مسار الافتتاح المحجوب — لحاق النسخ
        // المستحقة (VACUUM INTO وبصمة وتشفير قاعدة كاملة) كان يجرى
        // قبل أن تتنفس أول إطار فذاك جذر «ثقل الدقائق الأولى» مع
        // علة عزل المحرك (س216 database.dart). الآن يبدأ بعد استقرار
        // أول إطار ومهلة قصيرة فالرئيسية تظهر فوراً والنسخ يجري
        // خلفياً بعزله (المحرك بعزل خلفي وحساب البايتات Isolate.run
        // بنمط س216). العقد القائم باقٍ حرفاً: نظامي فوق أي بوابة
        // (§7) وفشله أقصى جهد لا يعطل شيئاً واليدوي بالإعدادات
        // يبقى بلا مجدول.
        unawaited(Future(() async {
          await WidgetsBinding.instance.endOfFrame;
          await Future<void>.delayed(const Duration(seconds: 3));
          try {
            await BackupCenter.start(db: db, dbPath: dbPath);
          } catch (e) {
            // س490 (MN-2): فشل بدء المركز صوت لا صمت — راية بالمتابعات
            // (تظهر لحظة فتح الإعدادات) وسجل DQ-1138: لا نسخ تلقائية
            // حتى إعادة التشغيل، واليدوي بالإعدادات قائم بلا مركز.
            BackupCenter.startFailed.value = true;
            try {
              await db.logError(
                  code: 'DQ-1138',
                  message: '${S.mainBackupCenterFailed}$e',
                  context: 'boot');
            } catch (_) {}
          }
        }));
      }
    } catch (e) {
      // س233 (D-233): الصدق ينتظر الحد الأدنى أيضاً — فلا وميض انطلاقة
      // يقفز إلى شاشة الخطأ قبل أن تُرى.
      await _respectSplashMinimum();
      if (!mounted) return;
      setState(() {
        _error = '$stage: $e${dqTag(e)}';
        _errorStage = stage;
        _hasAnyUser = null;
      });
    }
  }

  /// س233 (D-233 — المرحلة أ/4): احترام الحد الأدنى لشاشة البدء — ما
  /// بقي من نصف الثانية يُنتظر قبل أي كشف، والحقن الاختباري صفّره فلا
  /// انتظار أصلاً.
  Future<void> _respectSplashMinimum() async {
    final elapsed = DateTime.now().difference(_bootStarted);
    final remaining = widget.splashMinimum - elapsed;
    if (remaining > Duration.zero) {
      await Future<void>.delayed(remaining);
    }
  }

  @override
  void dispose() {
    // س233: منبِّه المرحلة يُفك مع البوابة — لا نداء على حالة ميتة.
    _splashStage.dispose();
    super.dispose();
  }

  /// بعد استعادة ناجحة (F-013): القاعدة القديمة مغلقة والملف استُبدل —
  /// تعيد البوابة فتح قاعدة جديدة من الملف نفسه (الإنتاج)، ويقرأ حكم
  /// بوابة الاستعادة من المفتاح المزروع (ق-ن1-أ).
  void _onRestored() {
    if (widget.db != null) {
      // قاعدة محقونة (اختبارات) — إعادة البناء بيد صاحب الاختبار.
      return;
    }
    setState(() {
      _db = null;
      _dbPath = null;
      _hasAnyUser = null;
      _restoreGatePending = false;
      _sessionLocked = false;
    });
    _resolve();
  }

  /// س479 (GE-1): بعد استعادة طارئة ناجحة من شاشة الخطأ — الخطأ
  /// يُمسح والحل يعود من أوله على النسخة المستعادة (زر «أعد المحاولة»
  /// نفسه يدخل عبرها فلا فرق بين الطريقين بعد نجاح الاستبدال).
  void _onEmergencyRestored() {
    setState(() {
      _error = null;
      _db = null;
      _dbPath = null;
      _hasAnyUser = null;
      _restoreGatePending = false;
      _sessionLocked = false;
    });
    _resolve();
  }

  /// س212 (D-215): وجه أفعال الثلاثة (القفل والتبديل والخروج) —
  /// الرئيسية نادت بالغلق بعد كتابة الراية بالقاعدة فتُعرض بوابة
  /// الجهاز فوراً، وبوابةُ الجهاز نادت بالفتح بعد إزالتها فتعود
  /// الرئيسية بصاحب الجلسة الجديد.
  void _setSessionLocked(bool locked) {
    setState(() => _sessionLocked = locked);
  }

  @override
  Widget build(BuildContext context) {
    // D-197: فشل الافتتاح شاشة لا دورة — الرسالة الحقيقية وزرّا
    // الإعادة والمشاركة، والتفاصيل في gate_error_screen.dart.
    final error = _error;
    if (error != null) {
      return GateErrorScreen(
        message: error,
        // س490 (MN-5): الملخص المرحلي ظاهر والخام خلف كشف تفاصيل — لا
        // مسارات ولا استثناءات بحاجة صاحب الجهاز.
        stageSummary: _errorStage,
        onRetry: _resolve,
        // س479 (GE-1): مخرج الطوارئ — استعادة ملفية حين لا تفتح القاعدة.
        dbPath: _dbPath ?? _attemptedDbPath ?? widget.dbPath,
        onFileRestored: _onEmergencyRestored,
      );
    }
    final hasAnyUser = _hasAnyUser;
    if (hasAnyUser == null) {
      // س240 (D-243 — بأمر المالك «الدمج»): شاشة واحدة للبدء والدخول —
      // التحضير وجهُها الأول (اللوجو محور الشاشة ولسان المرحلة بذيلها)
      // فإذا اكتمل نزل اللوجو أعلى الشاشة وانكشفت حقولا الدخول تحته
      // بانتقالة واحدة — البوابةُ العنصرُ ذاته في الخانة ذاتها فحالتها
      // باقية عبر الكشف فتقود الانتقالة (لا نطة شاشة ثانية).
      return DeviceGateScreen(
        db: null,
        hasherIterations: widget.hasherIterations,
        onUnlocked: () => _setSessionLocked(false),
        stageListenable: _splashStage,
      );
    }
    final db = _db!;
    final dbPath = _dbPath ?? widget.dbPath ?? 'diqqah.db';
    if (!hasAnyUser) {
      return FirstRunScreen(
        db: db,
        dbPath: dbPath,
        hasherIterations: widget.hasherIterations,
        onSetupDone: () => setState(() => _hasAnyUser = true),
        // س480 (FR-1): استعادة من أول تشغيل تعيد بناء الجذر على
        // القاعدة المستعادة (بوابة مديرها).
        onRestored: _onRestored,
      );
    }
    if (_restoreGatePending) {
      return RestoreGateScreen(
        db: db,
        dbPath: dbPath,
        onCleared: () => setState(() => _restoreGatePending = false),
        // س136 (د-3): استعادة من داخل البوابة (تراجعاً أو اختيار نسخة
        // أخرى) تعيد بناء الجذر على القاعدة الجديدة — لا شاشة على قاعدة ميتة.
        onRestored: _onRestored,
      );
    }
    // س212 (D-215): الجلسة مقفلة — بوابة الجهاز هي الوجه حصراً
    // (ق-ن1-أ نفسه ترتيباً: بوابة الاستعادة أولاً إن كانت معلقة).
    // س240 (D-244): وكل إقلاع بارد مقفلٌ حصراً (قفل الإقلاع أعلاه)
    // فالبوابة وجهُ كل افتتاح — والشاشة ذاتها التي تحضّرت ينكشف وجهها
    // الثاني بانتقالة الدمج (D-243): العنصر ذاته فلا نطة.
    if (_sessionLocked) {
      return DeviceGateScreen(
        db: db,
        hasherIterations: widget.hasherIterations,
        onUnlocked: () => _setSessionLocked(false),
        stageListenable: _splashStage,
      );
    }
    if (!_vaultRecoveryPromptTried) {
      // مرة واحدة لكل إقلاع — والراية القاطعة بخزنة الجهاز لا هنا.
      _vaultRecoveryPromptTried = true;
      _revealVaultRecoveryOnce();
    }
    return HomeScreen(
      db: db,
      dbPath: dbPath,
      onRestored: _onRestored,
      onLocked: () => _setSessionLocked(true),
    );
  }

  /// د11 (س229/D-225 الجزء الأول): الطباعة الواحدة لرمز استرداد الخزنة
  /// — عند أول دخول للرئيسية (بعد إعداد جديد أو أول إقلاع بعد التحديث):
  /// إن لم يُطبع بعد تُقرأ المواد (تُولَّد إن غابت — أول تشغيل حقيقي)
  /// ويُعرض الرمز مرة واحدة بحوار «سجّلته» (نسخ + إثبات) ثم يُوسم
  /// بالخزنة فلا يعود تلقائياً — ويعاد عرضه من الإعدادات متى شاء
  /// المالك (عرف الصدق الموثق بv3 ذاته). الإنتاج حصراً (قاعدة محقونة
  /// = اختبار فلا قناة خزنة هنا)، وكل فشل صامت موثق: الخزنة الغائبة
  /// تعني نسخاً بجيل v2 المنخفض الموثق بالفحص والإعدادات.
  Future<void> _revealVaultRecoveryOnce() async {
    if (widget.db != null) return; // اختبار محقون — لا خزنة هنا.
    try {
      final store = VaultBackupKeys();
      if (await store.recoveryRevealed()) return;
      final keys = await store.loadOrCreate();
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      // س490 (MN-4): لا يُوسم «معروضاً» إلا بـ«سجّلته» — إغلاق الحوار
      // بأي طريقة أخرى (خارج الحوار لا يغلقه الآن أصلاً) يعيد غير
      // موسماً فيعود عند الافتتاح التالي (والرمز يبقى بمتناول
      // الإعدادات قائماً — التخفيف الموثق بالمراجعة نفسها).
      final recorded =
          await showVaultRecoveryCodeDialog(context, keys.recoveryCode);
      if (recorded) await store.markRecoveryRevealed();
    } catch (_) {
      // خزنة غائبة/فاشلة — انخفاض v2 موثق لا صمت استثناء هنا.
    }
  }
}
