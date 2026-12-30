import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:shared_preferences/shared_preferences.dart';

// س209 الطبقة 6: التذييل بنسخة العرض المحقونة من CI (settings_screen)
// لا كتالوج النسخ — فالكتالوج تقني والموجّه للمالك بلسان العرض D-213.
import 'backup_center.dart' hide kAppVersion;
import 'adaptive.dart';
import 'app_theme.dart' show DiqqahLane, diqqahLanesOf;
import 'auto_backup_prefs.dart';
import 'follow_ups_screen.dart';
import 'home_disc.dart';
import 'l10n/app_strings.dart';
import 'settings_screen.dart'
    show SettingsScreen, diqqahVersionLine, kAppVersion, kBuildNumber;
import 'parties_screen.dart';
import 'items_screen.dart';
import 'currencies_screen.dart';
import 'reports_screen.dart';
import 'invoices_screen.dart';
import 'vouchers_screen.dart';
// التحويلات والتسويات شاشتان مستقلتان وقيد اليومية ثالثتهما — بعد سحب
// تبويبيهما من السندات الجامع. (س400 ب-1/قرار س393.)
import 'box_transfers_screen.dart';
import 'cash_adjustments_screen.dart';
import 'journal_entry_screen.dart';
import 'boxes_screen.dart';
import 'roles_screen.dart';
import 'delivery_screen.dart';
import 'warehouses_screen.dart';
import 'orders_screen.dart';
import 'quotations_screen.dart';
import 'fixed_assets_screen.dart';
import 'payroll_screen.dart';
import 'budgets_screen.dart';
import 'audit_screen.dart';
import 'cheques_screen.dart';
import 'receivables_screen.dart';
import 'ledger_screen.dart';
import 'session_guard.dart';
import 'dq_log.dart';

/// س198 (م12 من تقرير فحص الواجهات وفق M3): فعل زر «إغلاق» لافتة
/// الفحص الافتتاحي — كان ينادي hideCurrentMaterialBanner وهي لافتة
/// مضمّنة بالعمود لا معروضة بالرسول فلا فعل له — والإغلاق الحقيقي
/// مسح حالة الخرق من الجذر.
enum HomeAlertAction {
  /// فتح الإعدادات (تفاصيل النسخ والتذكيرات) — فعل لافتات النسخ كلها.
  settings,

  /// إغلاق لافتة خرق الفحص الافتتاحي بمسح حالتها (فعل حقيقي لا ميت).
  closeViolations,
}

/// س198 (م12): بند تنبيه واحد بأولويته ولسانه ودور لونه من الثيم
/// وفعله — الوحدة الحاكمة للّافتة الواحدة ومدخل التنبيهات معاً.
class HomeAlert {
  final int priority;
  final String message;
  final Color color;
  final Color onColor;
  final String actionLabel;
  final HomeAlertAction action;

  const HomeAlert({
    required this.priority,
    required this.message,
    required this.color,
    required this.onColor,
    required this.actionLabel,
    required this.action,
  });
}

/// س198 (م12): قائمة تنبيهات الرئيسية مرتبة بالأولوية — فشل النسخ
/// أولاً (بيانات على المحك بلسان خطأ) ثم خرق الفحص الافتتاحي ثم
/// تحذيرات النسخ الوقائية أخيراً (بلسانها الثانوي secondaryContainer
/// — تقرير م12 سمّى المتابعات من الثلاثة الأولى والتحذيرات أقلها
/// شدة بلونها المعتمد).
///
/// س221 (قرار المالك بتنفيذ دفعة اتساق نبض العمل «أفضل قسماً واحداً
/// فقط وهو نبض العمل»): بند المتابعات الأحمر أُزيل من اللافتات —
/// نبض العمل هو المصدر الواحد لمتابعات الإدارة وبطاقاته مستقلة
/// بأفعالها (المتابعات والأصناف والذمم) فلا ازدواج ولا لسان متكرر
/// ولا وجهان لشيء واحد. الرسائل الباقية حرفاً فلا معلومة تغيرت.
List<HomeAlert> homeAlerts({
  required BuildContext context,
  BackupHealth? health,
  int? violationsCount,
}) {
  final cs = Theme.of(context).colorScheme;
  final alerts = <HomeAlert>[];
  if (health != null && health.hasFailure) {
    alerts.add(HomeAlert(
      priority: 0,
      message: S.homeBackupFailedWithDetails(health.failureMessage),
      color: cs.errorContainer,
      onColor: cs.onErrorContainer,
      actionLabel: S.homeDetailsAction,
      action: HomeAlertAction.settings,
    ));
  }
  if (violationsCount != null) {
    alerts.add(HomeAlert(
      priority: 1,
      message: S.homeConstantsViolations(violationsCount),
      color: cs.errorContainer,
      onColor: cs.onErrorContainer,
      actionLabel: S.homeCloseAction,
      action: HomeAlertAction.closeViolations,
    ));
  }
  // خزنة الجهاز غائبة فحماية النسخ على مفتاح البرنامج: لافتة دائمة (لا
  // وميض) بلسان الخطأ ما دام الانخفاض قائماً، وفعلها فتح مركز النسخ
  // وتشخيصه بالإعدادات. (ن-44/س-أ3/كلمة المالك «التحذير الدائم».)
  if (health != null && health.vaultDowngrade) {
    alerts.add(HomeAlert(
      priority: 2,
      message: S.homeVaultDowngradeWarning,
      color: cs.errorContainer,
      onColor: cs.onErrorContainer,
      actionLabel: S.homeDetailsAction,
      action: HomeAlertAction.settings,
    ));
  }
  if (health != null && health.noBackupFor30Days) {
    alerts.add(HomeAlert(
      priority: 3,
      message: S.homeBackupOverdue,
      color: cs.secondaryContainer,
      onColor: cs.onSecondaryContainer,
      actionLabel: S.homeBackupNow,
      action: HomeAlertAction.settings,
    ));
  }
  if (health != null && health.attachmentsStale) {
    alerts.add(HomeAlert(
      priority: 3,
      message: S.homeImagesUnbacked,
      color: cs.secondaryContainer,
      onColor: cs.onSecondaryContainer,
      actionLabel: S.mainCopyAction,
      action: HomeAlertAction.settings,
    ));
  }
  return alerts;
}

/// الشاشة الهيكلية (F-016): قائمة وحدات — إطار التنقل. الوحدات ومراحل
/// توفرها من جدول النطاق (01 §5) حرفاً، والإعدادات متاحة فوراً بعد
/// التهيئة (س-01)، والأطراف أول وحدة تُفتح في م1 (دفعتها الأولى).
///
/// دفعة (18) — عزل إدخال الفواتير (س-163/D-160/D-161): بطاقة «الفواتير»
/// صارت أربعة أزرار مستقلة (فاتورة بيع / فاتورة شراء / مردود بيع /
/// مردود شراء) يُحدد النوع بالضغط لا بانتقاء من قائمة — ومعروضة
/// المعاينة في س-162 واعتمدها المالك بلفظه «اعتمد الدفعات الأربعة وقم
/// بتنفيذ اقتراحك للفواتير» (س52) — وزر «سجل الفواتير» يفتح الأرشيف
/// الموحد بفلتره (الطبقة الثانية من العزل قائمة أصلاً — س-60/D-080).
///
/// س202 (بأمر المالك «تكتل الفواتير في الأعلى لم يعجبني بصرياً أريد
/// التراجع عنه إلى أيقونتين كالبقية: المبيعات - المشتريات»): البطاقة
/// سُحبت من فوق الشبكة، والفواتير بلاطتا جهتها أول الشبكة بنَسَق البقية
/// تفتحان الأرشيف بجهته (فلتر الجهة س202 بالتخزين والأرشيف)، وإدخالُه
/// زر «فاتورة جديدة» بأعلى الأرشيف بورقة اختيار نوعَي الجهة — وعرف
/// التحديد بالضغط الصريح باقٍ (س-163) لا انتقاء بالنموذج.
///
/// دفعة ما بعد م2 (س98 — D-198 بكلمة المالك «افتحهما»): فتح بلاطتَي
/// «وحدات القياس والتعبئة» و«العملات» في الهيكلية — نُفِّذتا فعلاً
/// بدفعات م2 (الوحدات 27/30 والعملات 34) لكن بلاطتاهما بقيتا مقفلتيه
/// بعرض الواقع التاريخي — فأصبحتا بلاطتين مفتوحتين تفتحان شاشتيهما
/// (UnitGroupsScreen وCurrenciesScreen) وفرض الصلاحية نافذ عليهما.
///
/// دفعة إغلاق النواة (س37) — ثلاثة إضافات:
/// - **مدخل «السندات»** بنداً رئيسياً (D-098): كان مدخل القبض والصرف
///   والتحويل والتسوية زراً مدفوناً بشاشة الصناديق فلم يلمحه المالك
///   (س37: «كأني لم ألمح وجوداً لسندات الدفع») — فصار بنداً ظاهراً
///   بعد «الفواتير» مباشرة.
/// - **فرض الصلاحيات** (F-080/D-100): تُعرض للدور وحداته المفتوحة
///   حصراً — ومعطلات الهيكلية تظهر للجميع كما هي (إظهار الواقع F-016).
/// - **الفحص الافتتاحي الصامت للثوابت** (F-006/D-099): يُنفذ بعد أول
///   إطار خلفياً — نظيفٌ مرّ صامتاً، وخرقٌ شريط تنبيه علوي ثابت يحيل
///   إلى بطاقة الفحص في الإعدادات.
/// س203 — الوصول السريع (بأمر المالك «صندوقاً للوصول السريع بمعزل
/// عن أيقونات البرنامج»): بلاطات مثبتة فوق شبكة الوحدات لا ضمنها —
/// فلا يُمس عرف جدول النطاق ولا عرف شبكة الرئيسية. الحد أربعة
/// بضغطة مطولة على البلاطة، والإلغاء بعلامة حذف اللاصقة، والتخزين
/// بالإعدادات المشتركة بنمط الثيم (D-104): الفشل سقوط آمن لا كسر —
/// والترتيب بترتيب التثبيت (السحب والتدريج لاحقاً بأمر المالك).
///
/// س395 (أ-1 المعدَّلة — نقاط المالك السبع): الصندوق سقط — ولاصقاته
/// هاجرت إلى قسم «المفضلة» أول أقسام الرئيسية الخمسة بلا فقدان:
/// المفتاح ذاته والحد أربعة والرسائل والإلغاء بعلامة الحذف كما
/// كانت حرفاً — وأ-2 (س397) وسّعها ست بلاطات منسوخة بدبوس ولون ثانٍ
/// وإزالة مطوّلة فسقطت اللاصقة وعلامتها معاً.
///
/// س209 — الدفعة 3 (قانون عرض سطح المكتب والرئيسية الست طبقات بأمر
/// المالك «تابع دفعة 3» — تفاصيل بند 6 قواعد الصناعة بيد المجلس
/// س207): الرئيسية ست طبقات بضوء تركيب لوحات Filament القياسي
/// (المراجعة: ترويسة صفحة وبطاقات إحصاء وأدوات سريعة ومحتوى
/// وتنبيهات وتذييل — والاستئناس بAureusERP غير ملزم عرف س182):
///  1) **الترويسة والهوية** — شريط العنوان بالاسم وصاحب الجلسة (قائمة).
///  2) **التنبيهات بالأولوية** — اللافتة والمدخل (س198 م12 قائمة حرفاً).
///  3) **نبض العمل** — بطاقات إحصاء قرائية من لقطة المتابعات المحمّلة
///     أصلاً حصراً (لا استعلام جديد ولا مساس بالمجال والتخزين).
///  4) **المفضلة** — س397 (أ-2 المعدَّلة): ست بلاطات منسوخة (البلاطة
///     بالمفضلة وفي مجموعتها معاً — س390) — النسخة بلونها العام تفتح
///     وحدتها بضغطة وتُزال بضغطة مطولة عليها، والمثبتة بمجموعتها
///     باللون الثاني والدبوس معاً، والمفتاح ذاته home_quick_access
///     والحد ستة برسالة لا صمت (نمط الثيم D-104 بلا ترحيلة) — وس399
///     (أ-4): الأساس لون موحّد بعائلة الهوية لكل المفتوحة غير
///     المثبتة والثاني للتثبيت حصراً.
///  5) **شبكة الأقسام** — س395: الأقسام الأربعة بعناوينها المعنونة
///     (المالية والمحاسبة فالمخزون والمستودعات فالعلاقات والمتابعات
///     فالإدارة والنظام) — والضيّق بلاطاته الأيقونية القائمة حرفاً
///     (س182) والعريض فوق حد التوسيط بطاقات بشبكة أعمدة (قانون
///     العرض: بطاقة لا أيقونة بوصف المرحلة ظاهراً).
///  6) **التذييل** — سطر الإصدار بدالة العرض القائمة diqqahVersionLine
///     (فارغ التطوير والاختبار بعرفها فلا ضجيج ولا كسر).
const String kQuickAccessPrefsKey = 'home_quick_access';

/// الحد الأقصى للبلاطات المثبتة — ستة بس397 (أ-2 المعدَّلة: كان أربعة
/// بس203/س395) — والمفتاح ذاته فلا ترحيلة ولا فقدان للقديم.
const int kQuickAccessLimit = 6;

/// قراءة المثبتات المحفوظة — وأي فشل يعيد فراغاً بلا كسر (نمط
/// loadThemeMode الموثق).
Future<List<String>> loadQuickAccess() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(kQuickAccessPrefsKey);
    if (saved == null) return const <String>[];
    return [
      // التضييق الصريح: مفاتيح لا تكرار — والحد فرضاً هنا أيضاً.
      for (final k in saved)
        if (!saved.sublist(0, saved.indexOf(k)).contains(k) &&
            saved.indexOf(k) < kQuickAccessLimit)
          k,
    ];
  } catch (_) {
    return const <String>[];
  }
}

/// حفظ المثبتات — والفشل يحتمل: الثبّت حي بالذاكرة والجلسة.
Future<void> saveQuickAccess(List<String> keys) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(kQuickAccessPrefsKey, keys);
  } catch (_) {
    // بلا كسر — التثبيت بالجلسة أصلاً.
  }
}

class HomeScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final String dbPath;
  final VoidCallback onRestored;

  /// س212 (D-215): نداء الغلق — أفعال الثلاثة (القفل والتبديل
  /// والخروج) تكتب الراية بالقاعدة ثم تنادي به فتعيد بوابة الإقلاع
  /// الجذر على بوابة الجهاز فلا رئيسية على جلسة مقفلة. الغائب (بعض
  /// الاختبارات الضيقة) يترك الكتابة بلا إعادة وجه.
  final VoidCallback? onLocked;

  const HomeScreen({
    super.key,
    required this.db,
    required this.dbPath,
    required this.onRestored,
    this.onLocked,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// (مفتاح الوحدة، اسمها، مرحلة توفرها في 01، متاحة الآن؟) — إظهار
  /// الواقع لا وعود مبكرة. الإعدادات متاحة فوراً بعد التهيئة (س-01)،
  /// والأطراف فُتحت بدفعة م1 الأولى (F-020..F-023، س-29..س-35) والأصناف
  /// بدفعتها الثانية (F-030/F-031، س-36..س-41) والتقارير اليومية بدفعتها
  /// السادسة وواجهاتها (F-189..F-195، دفعتا 6 و6-ب) والصناديق
  /// والصلاحيات بدفعة واجهات الإدخال (6-ج) بأمر المالك «تنفيذها كلها
  /// معاً» (س36، F-196..F-199) — والسندات دفعة الإغلاق (D-098 معروض).
  /// **الفواتير خرجت من القائمة بدفعة (18)** (س-163/D-161): بطاقتها
  /// بأزرار الأنواع الأربعة فوق القائمة — **وسُحبت البطاقة بكلمتها
  /// س202** («التراجع عنه إلى أيقونتين كالبقية») فصارت بلاطتا
  /// المبيعات والمشتريات أول الشبكة وإدخالها من الأرشيف — وكانت
  /// فُتحت بدفعة 6-ج نفسها (F-196..F-198).
  /// **س178 (تفعيل المزامنة)**: آخر المعطلات خرج من مفرغه بكلمة المالك
  /// «لا زالت بلاطة المزامنة غير مفعلة في نسخة b55» — فلا معطلات بعد.
  /// س395 (أ-1 المعدَّلة — نقاط المالك السبع): عرض الشبكة صار
  /// بأقسامها الخمسة (المفضلة ثم _homeSections الأربعة) — فترتيب
  /// العرض بترتيب أقسامه لا بترتيب هذه القائمة (مصدر البيانات
  /// الواحد للبلاطة واللاصقة والهدف معاً — درس الجولة #385)،
  /// والتعليقات التاريخية على مواضعها القديمة وقائع تاريخ لا ترتيب
  /// راهن.
  static final List<(String, String, String, bool)> _modules = [
    // الفواتير بلاطتا جهتها أول الشبكة — المبيعات ثم المشتريات — لأنها
    // أكثر ما يستعمله صاحب المنشأة، وبصلاحية «الفواتير» ذاتها (مفتاحا
    // البلاطتين يحسمان إليها). (س202.)
    ('sales', S.homeSalesNav,
        S.homeSalesNavDesc, true),
    ('purchases', S.homePurchasesNav,
        S.homePurchasesNavDesc, true),
    // عائلات المستندات الأربع في مكان واحد صدر الشبكة — المبيعات
    // فالمشتريات فالطلبات وعروض الأسعار — فمكان الدخول واحد لا يتفرق
    // بين أول الشبكة ووسطها. (D-257/س244/D-254.)
    ('orders', S.homeOrdersNav,
        S.homeOrdersNavDesc, true),
    // بلاطة عروض الأسعار: رابعة الشبكة المستقلة (مع الطلبات لا
    // الفواتير) بصلاحية «quotations» المستقلة — افتراضها المدير
    // حصراً وقابلة للتفويض. (س246/D-254/D-263/D-267.)
    ('quotations', S.homeQuotationsNav,
        S.homeQuotationsNavDesc, true),
    // س453 (تنفيذ D-220 — موجة الوحدات): بلاطة الأصول الثابتة
    // والإهلاك — نهاية عائلات الوحدات، افتراضها المدير حصراً.
    ('assets', S.homeAssetsNav,
        S.homeAssetsNavDesc, true),
    // س454 (تنفيذ D-221 — موجة الوحدات): بلاطة الرواتب والاستحقاقات
    // المتكررة — تلحق الأصول آخر عائلات الوحدات، افتراضها المدير حصراً.
    ('payroll', S.homePayrollNav,
        S.homePayrollNavDesc, true),
    // س455 (تنفيذ D-222 — موجة الوحدات): بلاطة الموازنات التقديرية —
    // تلحق الرواتب، افتراضها المدير حصراً.
    ('budgets', S.homeBudgetsNav,
        S.homeBudgetsNavDesc, true),
    // س456 (سجل التدقيق — موجة الوحدات): بلاطة عارض الأحداث —
    // بالإدارة والنظام (الرقابة عرف قسمها)، افتراضها المدير حصراً.
    ('audit', S.homeAuditNav,
        S.homeAuditNavDesc, true),
    ('parties', S.homePartiesNav, S.homePartiesNavDesc, true),
    ('items', S.homeItemsNav, S.homeItemsNavDesc, true),
    // الوحدات: مدخلها شريط الأصناف والإعدادات — لا بلاطة لها
    // بالرئيسية. والمستودعات: الإدارة والتحويل بينها بشاشتها.
    // (س398/س77/D-026/س-18/الدفعات 24 و27 و30.)
    ('warehouses', S.warehousesTitle, S.homeWarehousesNavDesc, true),
    ('vouchers', S.homeVouchersNav, S.homeVouchersNavDesc, true),
    // البلاطات السبع من قاعدة «الطرف أو الحساب المباشر»: المقبوضات
    // (كل القبض) والمدفوعات (دفع بطرف جهة) والمصاريف (دفع بحساب
    // مباشر) نوافذ إدخال على أرشيف السندات بفلتر عرض فوق القراءة —
    // والتحويلات والتسويات شاشتان مستقلتان فأرشيف السندات وحده
    // بزره «سند جديد». (س400/قرار الجولة الرابعة س393.)
    ('receipts', S.homeReceiptsNav, S.homeReceiptsNavDesc, true),
    ('payments', S.homePaymentsNav, S.homePaymentsNavDesc, true),
    ('expenses', S.homeExpensesNav, S.homeExpensesNavDesc, true),
    ('transfers', S.homeTransfersNav, S.homeTransfersNavDesc, true),
    ('adjustments', S.homeAdjustmentsNav, S.homeAdjustmentsNavDesc, true),
    // قيد اليومية شاشة إدخال على محركه الكامل (createMoveDraft فpostMove)
    // خلف صلاحية الدفتر. (س400 ب-1/قرار المالك (5).)
    ('journal', S.homeJournalNav, S.homeJournalNavDesc, true),
    // س-139/D-133 (دفعة 12): شاشة متابعة أسطر البيع غير المستلمة —
    // بصلاحية مستقلة افتراضها للمدير حصراً وقابلة للتفويض.
    ('delivery', S.deliveryTitleShort, S.homeDeliveryNavDesc, true),
    // بلاطة الطلبات: أرشيف الأوامر بصلاحية «orders» — موضعها ثالثة
    // الشبكة بعد المبيعات والمشتريات (توحيد موضع عائلات المستندات).
    // وبلاطتا الذمم والدليل المحاسبي: قراءة خالصة فوق م1 — لا ترحيلة
    // ولا مساس بالقلب المحاسبي. (س121..س125/D-257/07 §3.2.)
    ('receivables', S.homePayablesNav,
        S.homePayablesNavDesc, true),
    ('boxes', S.boxesTitle, S.homeCashboxesNavDesc, true),
    // س458 (سجل الشيكات — موجة الوحدات): بلاطة الشيكات تلو الصناديق
    // — بصلاحية الصناديق ذاتها (البنوك فوق الصناديق — س395/D-219).
    ('cheques', S.homeChequesNav, S.homeChequesNavDesc, true),
    ('ledger', S.ledgerTitle,
        S.homeLedgerNavDesc, true),
    ('currencies', S.currenciesTitle,
        S.homeCurrenciesNavDesc, true),
    // بلاطة «المستخدمون والصلاحيات» الواحدة: شاشة موحدة بقسميها —
    // تظهر لحامل أي المفتاحين (roles أو users) والبوابة الفرعية
    // للإنشاء والتغيير تحرس محركها كعهدها. (س397/س398/س211/س37.)
    ('roles', S.rolesUsersMergedTitle, S.homeRolesNavDesc, true),
    ('reports', S.homeReportsNav, S.homeReportsNavDesc, true),
    // س141 (د-7/§25.9 — الوحدة الثامنة عشرة): المتابعات — تجميع عرض فوق
    // المصادر، والشارة الحمراء على الرئيسية حتى تُعالج.
    ('followups', S.followupsTitle,
        S.homeFollowupsNavDesc, true),
    // لا بلاطة مزامنة بالرئيسية — المزامنة ضمن الإعدادات ببطاقة العمل
    // الجماعي بورقة العمليات، وصلاحيتها القائمة كما هي.
    // (س398 أ-3 المعدَّلة/س175/د6/س178.)
    ('settings', S.homeSettingsNav, S.homeSettingsNavDesc, true),
  ];

  /// س395 (أ-1 المعدَّلة) ثم س398 (الدمج وأ-3 المعدَّلة) ثم س400
  /// (ب-1): الأقسام الأربعة بعد المفضلة — المالية والمحاسبة فالمخزون
  /// والمستودعات فالعلاقات والمتابعات فالإدارة والنظام — والبلاطات
  /// مفاتيحها (لا نسخ بيانات — مصدرها _modules الواحد): المالية
  /// والمحاسبة {المبيعات والمشتريات ثم البلاطات السبع بترتيب قرار
  /// الجولة الرابعة: المقبوضات فالمدفوعات فالمصاريف فالتحويلات
  /// فالتسويات فالسندات فقيد اليومية ثم الصناديق والبنوك ودليل
  /// الحسابات والعملات وأسعار الصرف والذمم والتقارير} والمخزون
  /// والمستودعات {الأصناف والمستودعات — الوحدات سُحبت بأ-3 إلى شريط
  /// الأصناف القائم} والعلاقات والمتابعات {الأطراف والطلبات والعروض
  /// ومتابعة التسليم والمتابعات} والإدارة والنظام {بلاطة «المستخدمون
  /// والصلاحيات» الموحدة بس398 فالإعدادات — المزامنة سُحبت بأ-3 إلى
  /// بطاقة العمل الجماعي بالإعدادات القائمة} — **ثلاث وعشرون** بلاطة
  /// (كانت سبع عشرة بس399: + الست الجديدة بب-1).
  static const List<(String, List<String>)> _homeSections = [
    ('finance', [
      'sales', 'purchases', 'receipts', 'payments', 'expenses',
      'transfers', 'adjustments', 'vouchers', 'journal', 'boxes',
      'cheques', 'ledger', 'currencies', 'receivables', 'reports',
    ]),
    ('inventory', ['items', 'warehouses']),
    // س453: عائلة الأصول الثابتة والإهلاك قسماً خامساً مصغراً —
    // الوحدة المالية طويلة الأجل وحدها بعائلتها (الموجود ثم الرأسمال).
    // س454: الرواتب والاستحقاقات المتكررة تلحقها — عائلة الالتزامات
    // الدورية مع الموجود طويل الأجل.
    ('assets', ['assets', 'payroll', 'budgets']),
    ('relations', [
      'parties', 'orders', 'quotations', 'delivery', 'followups',
    ]),
    ('admin', ['roles', 'settings', 'audit']), // س456: التدقيق بالإدارة والنظام (الرقابة عرف قسمها)
  ];

  /// عنوان القسم بمعرّفه — المفضلة أولها ثم المجموعات الخمس (س395؛
  /// والخامس «الأصول» بس453 — الأصول فالرواتب فالموازنات بعائلة
  /// واحدة بس454/س455).
  static String _sectionTitleOf(String id) => switch (id) {
        'finance' => S.homeSectionFinance,
        'inventory' => S.homeSectionInventory,
        'relations' => S.homeSectionRelations,
        'admin' => S.homeSectionAdmin,
        // س453: قسم الأصول الثابتة — الوحدة المالية طويلة الأجل.
        'assets' => S.fixedAssetsTitle,
        _ => S.homeFavoritesTitle,
      };

  /// أيقونة ترويسة القسم — عرف ترويسة النبض نفسه (س209: أيقونة صغيرة
  /// بلون onSurfaceVariant) — والمفضلة بالدبوس.
  static IconData _sectionIconOf(String id) => switch (id) {
        'finance' => Icons.account_balance_outlined,
        'inventory' => Icons.warehouse_outlined,
        'relations' => Icons.diversity_3_outlined,
        'admin' => Icons.settings_outlined,
        'assets' => Icons.domain_outlined, // س453
        _ => Icons.push_pin_outlined,
      };

  /// أيقونات الوحدات المفتوحة — خريطة ثابتة بدل سلسلة الشروط الطويلة،
  /// والغائب يأخذ أيقونة الإعدادات الاعتيادية.
  static const Map<String, IconData> _moduleIcons = {
    // س202: بلاطتا الفواتير بأيقونتا نوعيهما (س186) — المبيعات ورقة
    // البيع والمشتريات عربة الشراء.
    'sales': Icons.receipt_outlined,
    'purchases': Icons.shopping_cart_outlined,
    'parties': Icons.people_outline,
    'items': Icons.inventory_2_outlined,
    'warehouses': Icons.warehouse_outlined, // الدفعة 24 (أولى م2)
    'vouchers': Icons.request_quote_outlined,
    // أيقونات البلاطات السبع: القبض بسهم داخله (عرف سطر السند القائم)
    // والدفع بخروجه والمصاريف فاتورة مصاريف والتحويل بين صندوقين بسهميه
    // المتقابلين والتسوية ميزانها والقيد قلمه المدوّن. (س400 ب-1.)
    'receipts': Icons.south_west_outlined,
    'payments': Icons.north_east_outlined,
    'expenses': Icons.receipt_long_outlined,
    'transfers': Icons.swap_horiz,
    'adjustments': Icons.tune,
    'journal': Icons.edit_note,
    'delivery': Icons.local_shipping_outlined, // متابعة التسليم (D-133)
    'orders': Icons.assignment_outlined, // الطلبات (س123)
    'quotations': Icons.price_check_outlined, // العروض (س246)
    'assets': Icons.domain_outlined, // الأصول الثابتة (س453)
    'payroll': Icons.event_repeat_outlined, // الرواتب المتكررة (س454)
    'budgets': Icons.rule_outlined, // الموازنات (س455)
    'audit': Icons.fact_check_outlined, // سجل التدقيق (س456)
    'receivables': Icons.handshake_outlined, // الذمم (س125)
    'ledger': Icons.menu_book_outlined, // الدفتر المحاسبي (س125)
    'boxes': Icons.account_balance_wallet_outlined,
    'cheques': Icons.receipt_long_outlined, // سجل الشيكات (س458)
    // أيقونة البلاطة الموحدة «المستخدمون والصلاحيات» تجمع إدارة الشخوص
    // وسلطتهم — وبلاطات الوحدات والمستخدمين والمزامنة لا وجود لها
    // بالرئيسية بعد الدمج. (س397/س398/أ-3 المعدَّلة.)
    'roles': Icons.manage_accounts_outlined,
    'reports': Icons.query_stats,
    'currencies': Icons.currency_exchange,
    'followups': Icons.notifications_active_outlined, // س141 (د-7)
  };

  // الألوان ثلاثة أدوار: الأساس (primaryContainer) لكل مفتوحة
  // غير مثبتة وقرص الفراغ عائلته ذاتها، والثاني (secondaryContainer)
  // للتثبيت حصراً على بلاطة المجموعة، والمحايد (surfaceContainerHighest)
  // للمعطلة وحدها — والأخضر والأحمر دلالة حصراً لا هوية.
  // (س399/س390/س397/س203.)

  /// صلاحيات صاحب الجلسة — فراغها «قيد التحميل» فيعرض مؤقت الانتظار
  /// لا قائمة فارغة (الفشل المغلق: لا وحدة تُظهر قبل جواب الدور).
  RolePermissions? _permissions;

  /// اسم المستخدم صاحب الجلسة — للعرض أسفل الهيكلية فيعرف المالك
  /// بمن هو داخل (D-100 معروض).
  String? _sessionLabel;

  /// ن-03 (س321): فشل قراءة الجلسة — اللافتة تظهر وكل الوحدات مقفلة
  /// حتى تنجح إعادة المحاولة (السقوط المغلق لا المفتوح).
  bool _sessionLoadFailed = false;

  /// نتيجة الفحص الافتتاحي الصامت — نظيفة تبقى null فلا شيء ظاهر.
  IntegrityReport? _openingViolations;

  /// س141 (د-7/§25.9): لقطة المتابعات النشطة — الشارة الحمراء على
  /// الرئيسية حتى تُعالج، وتتحدث بكل عودة من وحدة (المتابعة تجميع
  /// عرض فوق مصادر تتغير بالاستعمال).
  /// س209 (الطبقة 3 — نبض العمل): اللقطة كاملة محفوظة فبطاقات النبض
  /// تقرأ عداداتها من مدخلاتها القائمة حصراً (تحت الحد وفوق السقف
  /// والمدة) — لا استعلام جديد ولا مساس بالمجال والتخزين حرفاً.
  FollowUpsSnapshot? _followUpsSnapshot;

  /// عدد المتابعات النشطة من اللقطة — صفر قبل جوابها (الفراغ الهادئ).
  int get _followUpsCount => _followUpsSnapshot?.entries.length ?? 0;

  /// س203: مفاتيح البلاطات المثبتة بالوصول السريع — بترتيب التثبيت.
  List<String> _pinned = <String>[];

  @override
  void initState() {
    super.initState();
    // حارس الخمول على الجلسة النشطة حصراً: القفل (يدوي أو آلي بالخمول أو
    // مغادرة التطبيق) يكتب الراية بالآلة ثم يُنادي بغلّ بوابة الإقلاع
    // فبوابة الجهاز هي الوجه، وانحلال الجلسة هنا يوقف الحارس ذاتياً
    // فلا قفل بلا جلسة. (س213/D-217.)
    SessionIdleGuard.instance.start(
      widget.db,
      onLocked: () => widget.onLocked?.call(),
    );
    _loadSession();
    _openingIntegrityCheck();
    _refreshFollowUps();
    _loadQuickAccess();
    // س233 (D-233 — المرحلة أ/4): قراءة إعداد المزامنة لمؤشرها الصغير
    // بالتذييل — يظهر عند وجود دفتر انضمام حصراً (صمت غير المفعلة).
    _loadSyncConfigured();
    // لقطة النبض تُقرأ من مصدر النسخ حصراً (حصة التخزين ونسخ
    // الطوارئ بمدخلاتها) — فتغيّر صحة النسخ يجدّدها حياً لا قيمة
    // ميتة، والتجديد لا يُسقط الرئيسية أبداً (الإخفاق محروط داخل
    // _refreshFollowUps). (س221.)
    BackupCenter.instance?.health.addListener(_onHealthChanged);
  }

  /// س221 — صحة النسخ تغيّرت فالنبض يُجدد من مصدره.
  void _onHealthChanged() {
    _refreshFollowUps();
  }

  /// س233 (D-233): هل المزامنة مفعلة (دفتر انضمام قائم)؟ — المؤشر
  /// الصغير بالتذييل يظهر حين true حصراً (صمت غير المفعلة).
  bool _syncConfigured = false;

  Future<void> _loadSyncConfigured() async {
    try {
      final book = await widget.db.joinCodeBookText();
      if (!mounted) return;
      setState(() => _syncConfigured = book != null);
    } catch (_) {
      // بلا مؤشر — لا تُسقط الرئيسية أبداً (عقد س221 عينه).
    }
  }

  @override
  void dispose() {
    // س221 — فك مستمع صحة النسخ مع الانحلّ فلا نداء على حالة ميتة.
    BackupCenter.instance?.health.removeListener(_onHealthChanged);
    SessionIdleGuard.instance.stop();
    super.dispose();
  }

  Future<void> _refreshFollowUps() async {
    try {
      final snapshot = await loadFollowUps(widget.db);
      if (!mounted) return;
      // س209: اللقطة كاملة محفوظة — العدد getter منها وبطاقات النبض
      // تقرأ مدخلاتها من المصدر ذاته لا من استعلام ثانٍ.
      setState(() => _followUpsSnapshot = snapshot);
    } catch (e) {
      await dqLog(widget.db, e, context: 'home.followups');
      // المتابعات لا تُسقط الرئيسية أبداً — بلا شارة لا قائمة ميتة.
    }
  }

  Future<void> _openFollowUps() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => FollowUpsScreen(
            db: widget.db,
            dbPath: widget.dbPath,
            onRestored: widget.onRestored)));
    await _refreshFollowUps();
  }

  /// س221 — وجه بطاقة الأصناف: شاشة الأصناف المصدر (استقلال البطاقات
  /// بقرار المالك — كل ملاحظة وجهها الحقيقي لا بوابة واحدة)، والتفصيل
  /// الكامل بالمدخل ذاته بشاشة المتابعات.
  void _openItems() => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ItemsScreen(db: widget.db)));

  /// س221 — وجه بطاقتا الذمم: شاشة الذمم بأرصدتها وأعمارها (تبويباها
  /// القائمان يغطيان السقف المبلغي ومدة السداد معاً).
  void _openReceivables() =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ReceivablesScreen(db: widget.db)));

  /// س198 (م12): بناء قائمة التنبيهات من مصادرها (صحة النسخ الحية
  /// والفحص الافتتاحي — والمتابعات بعقد س221 من نبض العمل حصراً) ثم
  /// عرضها لافتة واحدة ومدخلاً.
  Widget _alertsFor(BuildContext context, BackupHealth? health) {
    final alerts = homeAlerts(
      context: context,
      health: health,
      violationsCount: _openingViolations?.violations.length,
    );
    if (alerts.isEmpty) return const SizedBox.shrink();
    return _alertsBlock(alerts);
  }

  /// س198 (م12): اللافتة الواحدة للأعلى أولوية حصراً، والبقية خلف
  /// مدخل التنبيهات بشارة عدد يفتح حوارها بأفعالها كاملة —
  /// فالمعلومة كلها باقية والانقطاع بقدر الأهمية لا بقدر العدد.
  Widget _alertsBlock(List<HomeAlert> alerts) {
    final top = alerts.first;
    final rest = alerts.sublist(1);
    return Column(children: [
      MaterialBanner(
        backgroundColor: top.color,
        content: Text(top.message, style: TextStyle(color: top.onColor)),
        actions: [
          TextButton(
            onPressed: () => _runAlertAction(top.action),
            child: Text(top.actionLabel),
          ),
        ],
      ),
      if (rest.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(children: [
            Icon(Icons.notifications_active_outlined,
                size: 18,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(S.homeMoreAlerts(rest.length),
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            TextButton(
              onPressed: () => _showOtherAlerts(rest),
              child:       Text(S.homeViewAction),
            ),
          ]),
        ),
    ]);
  }

  /// س198 (م12): تنفيذ فعل التنبيه — والأغلق الآن حقيقي بمسح الحالة
  /// من الجذر (كان hideCurrentMaterialBanner بلا أثر على لافتة
  /// مضمّنة).
  void _runAlertAction(HomeAlertAction action) {
    switch (action) {
      case HomeAlertAction.settings:
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => SettingsScreen(
                  db: widget.db,
                  dbPath: widget.dbPath,
                  onRestored: widget.onRestored)),
        );
      case HomeAlertAction.closeViolations:
        setState(() => _openingViolations = null);
    }
  }

  /// س198 (م12): حوار «التنبيهات الأخرى» — كل بند برسالته وفعلِه
  /// حرفاً كما كانت لافتته، فلا معلومة ضاعت بتكديسها.
  Future<void> _showOtherAlerts(List<HomeAlert> rest) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title:       Text(S.homeAlertsTitle),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rest.length; i++) ...[
                if (i > 0) const Divider(),
                Row(children: [
                  Expanded(child: Text(rest[i].message)),
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _runAlertAction(rest[i].action);
                    },
                    child: Text(rest[i].actionLabel),
                  ),
                ]),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child:       Text(S.homeCloseAction),
          ),
        ],
      ),
    );
  }

  /// س203: قراءة المثبتات من المخزن المحلي بعد أول إطار.
  Future<void> _loadQuickAccess() async {
    final saved = await loadQuickAccess();
    if (!mounted) return;
    setState(() => _pinned = saved);
  }

  /// س203 (بس395): تثبيت بلاطة بالضغطة المطولة — والحد ستة بس397 فرضاً
  /// برسالة عربية لا صمت، والمثبت مسبقاً يعاد تجاهله.
  Future<void> _pinModule(String key) async {
    if (_pinned.contains(key)) return;
    if (_pinned.length >= kQuickAccessLimit) {
      ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
        content: Text(S.homeFavoritesFull),
      ));
      return;
    }
    setState(() => _pinned = <String>[..._pinned, key]);
    await saveQuickAccess(_pinned);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
      content: Text(S.homeAddedToFavorites),
    ));
  }

  /// س203 (بس395): إلغاء التثبيت بعلامة حذف اللاصقة.
  Future<void> _unpinModule(String key) async {
    setState(() => _pinned = [
          for (final k in _pinned)
            if (k != key) k,
        ]);
    await saveQuickAccess(_pinned);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
      content: Text(S.homeRemovedFromFavorites),
    ));
  }

  /// فتح الوحدة بمفتاحها — مسار البلاطة واللاصقة معاً (س203)،
  /// وتحديث شارة المتابعات بعد العودة (س141).
  Future<void> _openModule(String key) async {
    final target = _moduleTarget(key);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => target,
    ));
    if (!mounted) return;
    _refreshFollowUps();
  }

  /// س202: مفتاح صلاحية البلاطة — مفتاحا بلاطتَي الفواتير الجهويان
  /// يحسمان إلى الصلاحية الأم «invoices» والبقية بمفتاحها القائم —
  /// وس398 (الدمج): البلاطة الموحدة «المستخدمون والصلاحيات» تظهر
  /// لحامل أي المفتاحين (roles أو users) فبأمّ حامله بابه —
  /// فالبلاطة الواحدة للشاشة الواحدة بابُ كليهما.
  static bool _tileAllowedFor(RolePermissions permissions, String key) =>
      key == 'roles'
          ? permissions.allows('roles') || permissions.allows('users')
          : permissions.allows(_permissionKeyOf(key));

  /// س397 (أ-2 المعدَّلة — س390/س395): قسم المفضلة بست بلاطات
  /// منسوخة — البلاطة نسخةٌ في المفضلة وفي مجموعتها معاً («البلاطة
  /// في المفضلة وفي مجموعتها الأصلية معاً»): نسخة المفضلة بلونها
  /// العام تفتح وحدتها بضغطة، والإزالة بضغطة مطولة عليها، والتثبيت
  /// بالضغطة المطولة على بلاطة المجموعة كما هو (س203/س395) — والحد
  /// ستة برسالة لا صمت، والتخزين بمفتاحه ذاته (نمط الثيم — D-104)،
  /// واللاصقات مفلترة بالصلاحية (لا نسخة لوحدة من دورك مغلقة)
  /// وبمفاتيح قائمة حصراً فلا مفتاح قديم يكسر، والفراغ إرشاد لا قسم
  /// ميت (F-162 روحاً) — وس270 (D-270): الإرشاد Tooltip طويل الضغط
  /// على ترويسة القسم فلا نص مستقل.
  Widget _favoritesSection(RolePermissions permissions) {
    final pinned = <(String, String, String, bool)>[
      for (final k in _pinned)
        for (final m in _modules)
          if (m.$1 == k && _tileAllowedFor(permissions, k)) m,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      // المفضلة بالظرف الرفيع ذاته كسائر المجموعات (الإطار يجمعها)
      // — وسلوكها كما كان بلا تغيير: ترويستها ودبوسها وإرشادها.
      // (س413.)
      child: _sectionFrame(
        'favorites',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(S.homeFavoritesTitle, Icons.push_pin_outlined,
                hint: S.homeFavoritesHint),
            const SizedBox(height: kDiqqahSpacingS),
            if (pinned.isNotEmpty)
              Wrap(
                key: const ValueKey('home_favorites'),
                spacing: kDiqqahSpacingS,
                runSpacing: kDiqqahSpacingS,
                children: [
                  for (final (key, title, _, __) in pinned)
                    SizedBox(
                      width: 104,
                      height: 100,
                      child: _favoriteTile(key, title),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// س397 (أ-2 المعدَّلة): بلاطة المفضلة المنسوخة — عرف بلاطة الشبكة
  /// الضيّق ذاته (قرص وأسفل الاسم) بكامل الأوضاع فالشريط خفيف لا
  /// بطاقات عريضة تثقل رأس الشاشة (قانون العرض س209: المفضلة شريط
  /// لا شبكة) — والضغطة تفتح وحدتها (وجه حقيقي لا ميت نقر) والضغطة
  /// المطولة تزيلها، والتلميح يشرح الإزالة، وقرصها بلونها العام بلا
  /// دبوس (الدبوس علامة المثبتة بمجموعتها حصراً).
  Widget _favoriteTile(String key, String title) {
    final scheme = Theme.of(context).colorScheme;
    final icon = _moduleIcons[key] ?? Icons.settings_outlined;
    return Tooltip(
      message: S.homeFavoritesRemoveHint,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openModule(key),
        // س397: الإزالة بضغطة مطولة على بلاطة المفضلة — والدبوس
        // بلونها الثاني بمجموعتها إشارتا التثبيت هناك.
        onLongPress: () => _unpinModule(key),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _moduleDisc(key, icon, scheme, 56,
                enabled: true, discKeyPrefix: 'favorite_disc_'),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// س212 (D-215): أفعال الثلاثة مسارات انتقال لا حالات — القفل
  /// والتبديل قفلٌ بفتح سريع لنفس المستخدم (التبديل قفلٌ ثم بلاطة
  /// أخرى تُختار بالبوابة ذاتها فكلاهما lockSession)، والخروج قفل
  /// بلا مستخدم مستأنف فlogoutSession تمسّ المستأنف — والراية
  /// بالقاعدة أولاً ثم نداء الغلق فتعود بوابة الجهاز.
  Future<void> _sessionAction(String action) async {
    switch (action) {
      case 'logout':
        await widget.db.logoutSession();
      case 'lock':
      case 'switch':
        await widget.db.lockSession();
    }
    if (!mounted) return;
    widget.onLocked?.call();
  }

  /// قراءة صاحب الجلسة ودوره وصلاحياته — الحالي المخزن إن وجد وإلا
  /// أول نشط (المدير المُنشأ أول تشغيل).
  /// ن-03 (س321): السقوط المغلق — القراءة الفاشلة (قاعدة مشغولة، صف
  /// دور تالف) أو المستخدم بلا دور لا تفتحان شيئاً: بلا صلاحيات حتى
  /// تثبت قراءة ناجحة، مع لافتة وإعادة محاولة (عرف reports_screen
  /// وusers_screen أنفسهما — كان الأصل يسقط إلى RolePermissions.all
  /// فتُعرض بلاطات المدير كاملة لمن لا يملكها).
  Future<void> _loadSession() async {
    var failed = false;
    AppUser? user;
    Role? role;
    try {
      user = await widget.db.currentUser();
      role = user == null ? null : await widget.db.roleOf(user);
    } catch (e) {
      await dqLog(widget.db, e, context: 'home.session');
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      // الزوج السليم وحده يفتح ما يفتحه الدور: الاستثناء أو غياب
      // المستخدم أو المستخدم بلا دور — مغلق مع لافتة (ن-03).
      final broken = failed || role == null;
      _sessionLoadFailed = broken;
      _permissions = broken
          ? const RolePermissions('')
          : RolePermissions(role.permissions);
      _sessionLabel = (!failed && user != null)
          ? '${user.name} (${role?.name ?? S.homeNoRole})'
          : null;
    });
  }

  /// الفحص الافتتاحي الصامت (F-006/N-009، D-099 معروض): بعد أول إطار
  /// خلفياً — النظيف صامت والخرق شريط علوي ثابت. لا يكتب ولا يمنع
  /// الاستخدام (الإيقاف أثناء الكتابة بيد المحرك والحواجز حصراً).
  Future<void> _openingIntegrityCheck() async {
    try {
      final report = await widget.db.integrityCheckReport();
      if (!mounted || report.isClean) return;
      setState(() => _openingViolations = report);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        duration: const Duration(seconds: 6),
        content: Text(
            S.homeConstantsAlert(report.violations.length)),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'home.integrity');
      // فحص افتتاحي لا يُسقط الرئيسية أبداً — والفحص اليدوي بالإعدادات
      // هو الطريق الموثق عند الشك.
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions = _permissions;
    return Scaffold(
      appBar: AppBar(
        title:       Text(S.mainAppWord),
        // صاحب الجلسة أعلى الهيكلية — وشارة الجلسة قائمة أفعال ثلاثة
        // (القفل والتبديل والخروج)، ومن لا جلسة له فلا قائمة (سقوط
        // صامت). (س203/س212/D-215.)
        actions: [
          if (_sessionLabel != null)
            PopupMenuButton<String>(
              tooltip: S.homeSessionSection,
              onSelected: (action) => _sessionAction(action),
              itemBuilder: (_) =>       [
                PopupMenuItem(
                    value: 'lock', child: Text(S.homeLockSession)),
                PopupMenuItem(
                    value: 'switch', child: Text(S.homeSwitchUser)),
                PopupMenuItem(value: 'logout', child: Text(S.drillOutbound)),
              ],
              child: Padding(
                padding:
                    const EdgeInsetsDirectional.only(end: 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.person_outline,
                      size: 16,
                      color: Theme.of(context)
                          .colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(_sessionLabel!,
                      style: Theme.of(context).textTheme.bodySmall),
                  Icon(Icons.arrow_drop_down,
                      size: 18,
                      color: Theme.of(context)
                          .colorScheme.onSurfaceVariant),
                ]),
              ),
            ),
        ],
      ),
      body: permissions == null
          // الفشل المغلق: مؤقت انتظار جواب الدور — لا قائمة قبل الصلاحيات
          // (شريحة من الثانية على قاعدة محلية).
          ? const Center(child: CircularProgressIndicator())
          // الجسم كله داخل الحزام السفلي: الجلسة وآخر أسطر القائمة
          // فوقه — والعلوي محسوب بAppBar فلا حزام فوق. (س138.)
          : SafeArea(
              top: false,
              child: Column(
              children: [
                // اللافتات قائمة تنبيهات مرتبة بالأولوية: تُعرض الأولى حصراً
                // والبقية خلف مدخل التنبيهات بشارة عدد — فالمعلومة كاملة
                // والشاشة هادئة. (س198/homeAlerts.)
                if (BackupCenter.instance != null)
                  ValueListenableBuilder<BackupHealth?>(
                    valueListenable: BackupCenter.instance!.health,
                    builder: (context, health, _) =>
                        _alertsFor(context, health),
                  )
                else
                  _alertsFor(context, null),
                Expanded(
                  child: SingleChildScrollView(
                    // م06 التكيفي لويندوز (س205): المحتوى يتوسّط بعرضه
                    // الأقصى على العريض فلا يمتد حرفاً من طرفٍ لطرف،
                    // والضيّق (الجوال وقصوى الاختبار) كما كان حرفاً.
                    child: DiqqahAdaptiveCenter(
                      child: Column(
                      children: [
                        // شبكة أيقونات الوحدات (لا قائمة أسطر): فرض الصلاحيات
                        // والمتابعات بشائرتها — والنبض بالوجود لا بالوعد فلا بطاقة
                        // صفرية تزاحم الشاشة. (س182/س141/س209.)
                        _pulseBlock(),
                        // ن-03 (س321): لافتة فشل قراءة الجلسة — الباب
                        // مقفول حتى تنجح إعادة المحاولة.
                        if (_sessionLoadFailed) _sessionFailedBanner(context),
                        // المفضلة أول الأقسام وتحمل لاصقات الوصول السريع
                        // سابقاً بمفاتيحها ذاتها وحدّها الأربعة بلا فقدان.
                        // (س395 أ-1 المعدَّلة/س203.)
                        _favoritesSection(permissions),
                        // شبكة الأقسام الأربعة بعناوينها المعنونة — بطاقات
                        // على العريض وبلاطات قائمة على الضيّق (قانون العرض).
                        // (س395 أ-1 المعدَّلة/س209 الطبقة 5.)
                        _sectionsGrid(permissions),
                        // س209 الطبقة 6: التذييل — سطر الإصدار.
                        _homeFooter(),
                      ],
                    ),
                  ),
                ),
                ),
              ],
            ),
          ),
    );
  }

  /// س202: مفتاح صلاحية البلاطة — مفتاحا بلاطتَي الفواتير الجهويان
  /// يحسمان إلى الصلاحية الأم «invoices» والبقية بمفتاحها القائم —
  /// وس400 (ب-1): نوافذ عائلة السندات الخمس (المقبوضات والمدفوعات
  /// والمصاريف والتحويلات والتسويات) تحسم إلى الصلاحية الأم
  /// «vouchers» كالبلاطتين الجهويتين للفواتير، وقيد اليومية إلى
  /// صلاحية الدفتر «ledger» (بوابة البلاطة [قرر]).
  static String _permissionKeyOf(String key) => switch (key) {
        'sales' || 'purchases' => 'invoices',
        'receipts' ||
        'payments' ||
        'expenses' ||
        'transfers' ||
        'adjustments' => 'vouchers',
        'journal' => 'ledger',
        // س458: الشيكات بصلاحية الصناديق ذاتها (البنوك فوقها — س395).
        'cheques' => 'boxes',
        _ => key,
      };

  /// ن-03 (س321): لافتة فشل قراءة الجلسة — الصلاحيات مقفلة كلها حتى
  /// تنجح إعادة المحاولة (السقوط المغلق)، والخطأ مسجَّل بجذر الجهاز
  /// (dqLog) فلا صمت.
  Widget _sessionFailedBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
      child: Card(
        color: Theme.of(context).colorScheme.errorContainer,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.lock_outline,
                  size: 18,
                  color: Theme.of(context).colorScheme.onErrorContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  S.homeSessionLoadFailed,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer),
                ),
              ),
              TextButton(
                onPressed: _loadSession,
                child: Text(S.gateErrorRetry),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// س209 الطبقة 3 — نبض العمل: بطاقات إحصاء قرائية من لقطة المتابعات
  /// المحمّلة أصلاً حصراً (لا استعلام جديد ولا مساس بالمجال والتخزين
  /// حرفاً): البطاقة الجامعة «متابعات نشطة» بفعلها القائم (فتح
  /// المتابعات) والتفصيلية الثلاث بمعلومها من مدخلات اللقطة القائمة
  /// (د6 المتابعات اليومية س74/D-184) — وبالوجود لا بالوعد: الطبقة
  /// تنطبق بأكملها حين كل العدادات صفر (الصمت الهادئ عرف س198).
  ///
  /// س221 (قرار المالك: التصميم يوحي باستقلال البطاقات فالفعل يطابق):
  /// كل بطاقة وجهها الحقيقي — الأصناف بشاشة الأصناف والذمم بشاشة
  /// الذمم، فلا بطاقة ميتة النقر ولا بوابة واحدة غير معلنة.
  Widget _pulseBlock() {
    final snapshot = _followUpsSnapshot;
    if (snapshot == null) return const SizedBox.shrink();
    final input = snapshot.input;
    // أيقونات النبض وأعدادها بألوان الأزقة الدلالية لا الرمادي —
    // المجموعة الإجمالية والأصناف تحت الحد انتباه أزرق (تنبيه بلا
    // فشل) وفوق السقف والمدى خطر أحمر — والبني والأخضر لا يدخلان
    // النبض. (س225/عقد س186.)
    final lanes = diqqahLanesOf(context);
    final cards = <(String, int, IconData, DiqqahLane, VoidCallback?)>[
      (S.homeActiveFollowups, snapshot.entries.length,
          Icons.notifications_active_outlined, lanes.attention,
          _openFollowUps),
      (S.homeItemsBelowMin, input.belowMinimumItems.length,
          Icons.inventory_2_outlined, lanes.attention, _openItems),
      (S.homePartiesOverCeiling, input.overAmountCapBalances.length,
          Icons.account_balance_wallet_outlined, lanes.negative,
          _openReceivables),
      (S.homePartiesOverdue, input.overTimeCapBalances.length,
          Icons.schedule_outlined, lanes.negative, _openReceivables),
    ];
    final shown = [for (final c in cards) if (c.$2 > 0) c];
    if (shown.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          kDiqqahSpacingM, kDiqqahSpacingS, kDiqqahSpacingM, 0),
      // عرض البطاقتين من قيود التخطيط لا من قراءة MediaQuery — القراءة
      // الصفرية بلا حجم تولد قيوداً سالبة تكسر البناء، وقيود التخطيط هي
      // الحقيقة السارية أبداً فالبطاقة من قيدها لا من قراءة خارجية.
      // (س209.)
      child: LayoutBuilder(builder: (context, constraints) {
        final double cardWidth = constraints.maxWidth.isFinite &&
                constraints.maxWidth > kDiqqahSpacingS
            ? (constraints.maxWidth - kDiqqahSpacingS) / 2
            : 160.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.monitor_heart_outlined,
                  size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: kDiqqahSpacingS),
              Text(S.homePulseTitle,
                  style: Theme.of(context).textTheme.labelMedium),
            ]),
            const SizedBox(height: kDiqqahSpacingS),
            Wrap(
              key: const ValueKey('home_pulse'),
              spacing: kDiqqahSpacingS,
              runSpacing: kDiqqahSpacingS,
              children: [
                for (final (label, count, icon, lane, onTap) in shown)
                  SizedBox(
                      width: cardWidth,
                      height: 56,
                      child: _pulseCard(label, count, icon, lane, onTap)),
              ],
            ),
          ],
        );
      }),
    );
  }

  /// بطاقة نبض واحدة — سطح البطاقة المسطح (س203) بأيقونتها ولسانها
  /// وعدّادها بلون الزوق الدلالي لبطاقتها (س225 خ1 — أدوار الأزقة
  /// المعتمدة لا ألوان خام بعرف م05/س186)، والفعل بعقد س221: كل
  /// بطاقة تفتح وجهها الحقيقي فلا ميت النقر.
  Widget _pulseCard(String label, int count, IconData icon,
      DiqqahLane lane, VoidCallback? onTap) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: kDiqqahSpacingM, vertical: kDiqqahSpacingXs),
          child: Row(children: [
            Icon(icon, size: 20, color: lane.fg),
            const SizedBox(width: kDiqqahSpacingS),
            Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium)),
            const SizedBox(width: kDiqqahSpacingS),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: kDiqqahSpacingS, vertical: kDiqqahSpacingXs),
              decoration: BoxDecoration(
                  color: lane.bg,
                  border: Border.all(color: lane.border, width: 1),
                  borderRadius: BorderRadius.circular(12)),
              constraints: const BoxConstraints(minWidth: 24),
              child: Text('$count',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: lane.fg, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }

  /// س182 (بأمر المالك «اعتمد مبدأ الأيقونات في الواجهة مباشرة لا
  /// القائمة»): بلاطات الوحدات — كل وحدة بلاطة أيقونة دائرية بلسانها
  /// تحت اسمها تفتح شاشتها بضغطة واحدة. فرض الصلاحيات كما كان
  /// (F-080/D-100): وحدات الدور المفتوحة حصراً والمعطلات للجميع
  /// (إظهار الواقع F-016 بأيقونة القفل) — ووصف المرحلة انتقل إلى
  /// تلميح الأيقونة فلا معلومة ضاعت ولا حاشية أثقلت البلاطة.
  ///
  /// س395 (أ-1 المعدَّلة — نقاط المالك السبع): الشبكة صارت أقسامها
  /// الأربعة بعناوينها المعنونة (المفضلة فوقها بند مستقل) — والقسم
  /// بلا بلاطة ظاهرة لدوره يخفى كلَّه (لا ترويسة لقسم فارغ — الصمت
  /// الهادئ عرف س198)، والمفتاح البنيوي home_modules_grid القائم على
  /// جماع الأقسام فلا موضع مختبر يتحرك.
  Widget _sectionsGrid(RolePermissions permissions) {
    // Wrap لا GridView عمداً (الشبكة تخلق Scrollable ثانياً فيكسر
    // عرف اختبارات القائمة) — وفوق 800 البلاطات بطاقات بأربعة
    // أعمدة تُفعّل مع التوسيط بالضبط، وعنده وأدنه الأيقونية القائمة
    // حرفاً. (س209/عرف 104.)
    final width = MediaQuery.sizeOf(context).width;
    final cards = width > kDiqqahAdaptiveMaxWidth;
    final byKey = <String, (String, String, String, bool)>{
      for (final m in _modules) m.$1: m,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        key: const ValueKey('home_modules_grid'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var s = 0; s < _homeSections.length; s++)
            ..._sectionBlock(s, permissions, cards, byKey),
        ],
      ),
    );
  }

  /// بلاطات قسم واحد بترتيبه — ترويسته المعنونة ثم Wrap بلاطاته،
  /// وإن لم يكن له بلاطة ظاهرة لدور الجلسة فلا يُبنى له شيء (س395).
  List<Widget> _sectionBlock(int index, RolePermissions permissions,
      bool cards, Map<String, (String, String, String, bool)> byKey) {
    final (id, keys) = _homeSections[index];
    final visible = <(String, String, String, bool)>[
      for (final k in keys)
        if (!byKey[k]!.$4 || _tileAllowedFor(permissions, k)) byKey[k]!,
    ];
    if (visible.isEmpty) return const <Widget>[];
    return <Widget>[      
      if (index > 0) const SizedBox(height: kDiqqahSpacingM),
      // الظرف الرفيع للمجموعات: حافة outlineVariant بسُمك 1 وتعبئة
      // surfaceContainerLow وزوايا 12 — أدوار ثيم بلا لون خام — يلف
      // ترويسة المجموعة وبلاطاتها (والمفضلة بذاته أدناه). (س413.)
      _sectionFrame(
        id,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(_sectionTitleOf(id), _sectionIconOf(id)),
            const SizedBox(height: kDiqqahSpacingS),
            Wrap(
              spacing: cards ? kDiqqahSpacingS : 4,
              runSpacing: cards ? kDiqqahSpacingS : 4,
              children: [
                for (final (key, title, stage, enabled) in visible)
                  cards
                      ? SizedBox(
                          width: (kDiqqahAdaptiveMaxWidth -
                                  2 * kDiqqahSpacingM -
                                  (kDiqqahModuleGridColumns - 1) *
                                      kDiqqahSpacingS) /
                              kDiqqahModuleGridColumns,
                          height: 156,
                          child: _moduleCard(key, title, stage, enabled))
                      : SizedBox(
                          width: 104,
                          height: 100,
                          child: _moduleTile(key, title, stage, enabled)),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  /// س413: الظرف الرفيع الموحد لمجموعات الرئيسية — حافة رفيعة وتعبئة
  /// خفيفة وزوايا 12، بأدوار الثيم حصراً (لا لون خام خارج الطبقة)،
  /// ومفتاحه البنيوي باسم القسم لقابلية الفحص.
  Widget _sectionFrame(String id, Widget child) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: ValueKey('home_section_frame_$id'),
      width: double.infinity,
      padding: const EdgeInsets.all(kDiqqahSpacingM),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant, width: 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  /// ترويسة قسم — عرف ترويسة النبض نفسه (س209): أيقونة صغيرة بلون
  /// onSurfaceVariant وعنوان labelMedium — وبلا Tooltip للمجموعات
  /// (ترويستها بيانُ نفسها فلا ضجيج — وعرف س270: التلميح حصراً
  /// لترويسة المفضلة إرشاداً للتثبيت).
  Widget _sectionHeader(String title, IconData icon, {String? hint}) {
    final scheme = Theme.of(context).colorScheme;
    final row = Row(children: [
      Icon(icon, size: 16, color: scheme.onSurfaceVariant),
      const SizedBox(width: kDiqqahSpacingS),
      Text(title, style: Theme.of(context).textTheme.labelMedium),
    ]);
    return hint == null ? row : Tooltip(message: hint, child: row);
  }

  /// قرص الوحدة — تفويض إلى `HomeModuleDisc` (ملف home_disc.dart: الموضع
  /// الواحد للون القرص والدبوس والشارة). يبقى هنا إسنادَ حالة الشاشة فقط:
  /// التثبيت من `_pinned` وعدد المتابعات من `_followUpsCount`.
  Widget _moduleDisc(
      String key, IconData icon, ColorScheme scheme, double size,
      {required bool enabled, String discKeyPrefix = 'module_disc_'}) {
    return HomeModuleDisc(
      moduleKey: key,
      icon: icon,
      scheme: scheme,
      size: size,
      enabled: enabled,
      pinned: _pinned.contains(key),
      followUpsCount: _followUpsCount,
      discKeyPrefix: discKeyPrefix,
    );
  }

  /// س209 (قانون العرض — بطاقة لا أيقونة): بلاطة الوحدة على العريض
  /// بطاقة بسطح البطاقة المسطح (س203) بأيقونتها القرصية وعنوانها
  /// ووصف مرحلتها ظاهراً — ما كان تلميحاً حصراً صار معروضاً فالمعلومة
  /// كاملة بلا تلميح يكرر ما ظاهر بعرف بند 4 س207 — وفرض الصلاحيات
  /// والشارة والضغطة المطولة للتثبيت كما هي حرفاً، والبنية اتجاهية.
  Widget _moduleCard(String key, String title, String stage, bool enabled) {
    final scheme = Theme.of(context).colorScheme;
    final icon = !enabled
        ? Icons.lock_outline
        : _moduleIcons[key] ?? Icons.settings_outlined;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? () => _openModule(key) : null,
        // س203 (بس395): الضغطة المطولة تثبت بالمفضلة كما في البلاطة.
        onLongPress: enabled ? () => _pinModule(key) : null,
        child: Padding(
          padding: const EdgeInsets.all(kDiqqahSpacingM),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: _moduleDisc(key, icon, scheme, 48,
                    enabled: enabled),
              ),
              const SizedBox(height: kDiqqahSpacingS),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: kDiqqahSpacingXs),
              Text(
                stage,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// بلاطة وحدة بالشبكة — الأيقونة داخل قرص لوني من أدوار الثيم
  /// (س182/م05 ثم س399/أ-4: الأساس عائلة الهوية الموحدة) فتتبدل
  /// بأدوار الطبقة مع الوضعين لا بألوان خام. وس141: بلاطة المتابعات
  /// تحمل شارة عددها النشط (د-7: حتى تُعالَج).
  Widget _moduleTile(String key, String title, String stage, bool enabled) {
    final scheme = Theme.of(context).colorScheme;
    final icon = !enabled
        ? Icons.lock_outline
        : _moduleIcons[key] ?? Icons.settings_outlined;
    final tip = enabled ? stage : S.homeNavDisabledUntil(stage);
    return Tooltip(
      message: tip,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? () => _openModule(key) : null,
        // س203 (بس395): الضغطة المطولة تثبت بالمفضلة — الحد أربعة
        // والرسالة عند الامتلاء لا صمت.
        onLongPress: enabled ? () => _pinModule(key) : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // شارة المتابعات موضعها ثابت فوق زاوية القرص — والأيقونة مركز
            // القرص حصراً فلا ينزاح مركزها بحضور الشارة أو غيابها —
            // والقرص مصدره الواحد فالبلاطة والبطاقة قرصهما واحد.
            // (س202/س209.)
            _moduleDisc(key, icon, scheme, 56, enabled: enabled),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// هدف فتح الوحدة — بالمفتاح الثابت لا بالاسم الظاهر (س202: التسميتان
  /// «الوحدات»/«الطلبات» اختصرتا بلسان المالك فصار التوجيه بالمفتاح
  /// لا بنص الواجهة المتغير، وبلاطتا الفواتير بجهتيهما).
  /// س398 (أ-3 المعدَّلة + الدمج): البلاطات الساقطة لا أهداف لها
  /// بعد اليوم — الوحدات من شريط الأصناف (س27) والمزامنة من بطاقة
  /// العمل الجماعي بالإعدادات (س175/د6) والبلاطة الموحدة للشاشة
  /// الموحدة — والمفاتيح الساقطة بالمفضلة القديمة لا تُفتح أصلاً
  /// (لا بلاطة لها فلا نسخة بالمفضلة — سقوط س203 القائم).
  Widget _moduleTarget(String key) => switch (key) {
        // س202: بلاطتا الفواتير تفتحان الأرشيف بجهته — فلتر الجهة
        // وورقة الإدخال بإدراك الجهة (س202 بشاشة الفواتير والتخزين).
        'sales' => InvoicesScreen(
            db: widget.db,
            initialSide: InvoiceArchiveSide.sales,
          ),
        'purchases' => InvoicesScreen(
            db: widget.db,
            initialSide: InvoiceArchiveSide.purchases,
          ),
        'parties' => PartiesScreen(db: widget.db),
        'items' => ItemsScreen(db: widget.db),
        'warehouses' => WarehousesScreen(db: widget.db),
        'reports' => ReportsScreen(db: widget.db),
        'vouchers' => VouchersScreen(db: widget.db),
        // نوافذ عائلة السندات: المقبوضات كل القبض والمدفوعات دفع بطرف
        // جهة والمصاريف دفع بحساب مباشر (نطاقات الشاشة الموحدة) —
        // والتحويلات والتسويات شاشتاهما المستقلتان، وقيد اليومية شاشة
        // الإدخال خلف صلاحية الدفتر. (س400/قرار س393.)
        'receipts' => VouchersScreen(db: widget.db, scope: VouchersScope.receipts),
        'payments' => VouchersScreen(db: widget.db, scope: VouchersScope.payments),
        'expenses' => VouchersScreen(db: widget.db, scope: VouchersScope.expenses),
        'transfers' => BoxTransfersScreen(db: widget.db),
        'adjustments' => CashAdjustmentsScreen(db: widget.db),
        'journal' => JournalEntryScreen(db: widget.db),
        'delivery' => DeliveryScreen(db: widget.db),
        'orders' => OrdersScreen(db: widget.db),
        // س246: البلاطة الرابعة — سجل العروض بيعاً وشراءً بـ«اليوم»
        // افتراض الافتتاح (D-261) توحيداً مع سجلّي الفواتير والطلبات.
        'quotations' => QuotationsScreen(db: widget.db),
        // س453: شاشة الأصول الثابتة والإهلاك — بوابتها وحدتها الجديدة.
        'assets' => FixedAssetsScreen(db: widget.db),
        'payroll' => PayrollScreen(db: widget.db),
        'budgets' => BudgetsScreen(db: widget.db),
        'audit' => AuditScreen(db: widget.db),
        // س125 (تفعيل الذمم والدفتر): بلاطتاهما تفتحان شاشتيهما
        // الجديدتين بقراءة خالصة فوق البنية المنجزة م1.
        'receivables' => ReceivablesScreen(db: widget.db),
        'ledger' => LedgerScreen(db: widget.db),
        'boxes' => BoxesScreen(db: widget.db),
        // س458: سجل الشيكات — بوابته صلاحية الصناديق (البنوك فوقها).
        'cheques' => ChequesScreen(db: widget.db),
        // س398 (الدمج): البلاطة الموحدة «المستخدمون والصلاحيات» تفتح
        // الشاشة الموحدة بس397 بقسميها — لحامل أي المفتاحين.
        'roles' => RolesScreen(db: widget.db),
        'currencies' => CurrenciesScreen(db: widget.db),
        // س141 (د-7/§25.9): المتابعات بلاطتها بشائرتها.
        'followups' => FollowUpsScreen(
            db: widget.db,
            dbPath: widget.dbPath,
            onRestored: widget.onRestored),
        _ => SettingsScreen(
            db: widget.db,
            dbPath: widget.dbPath,
            onRestored: widget.onRestored,
            onSessionLocked: () {
              // التبديل عبر الآلة: الإعدادات تُغلق والراية مقفلة فبوابة
              // الجهاز هي الوجه (لا رئيسية على جلسة مقفلة).
              // (س212/D-215.)
              Navigator.of(context).pop();
              widget.onLocked?.call();
            },
          ),
      };

  /// س209 الطبقة 6 — التذييل: سطر الإصدار بدالة العرض القائمة
  /// diqqahVersionLine بنسخة العرض المحقونة من CI (D-213) — فارغ
  /// التطوير والاختبار بعرفها فلا ضجيج ولا كسر، والمفتاح حاضر
  /// لاكتمال الطبقة بنيوياً في الاختبار.
  Widget _homeFooter() {
    final line = diqqahVersionLine(kAppVersion, kBuildNumber);
    return Padding(
      key: const ValueKey('home_footer'),
      padding: const EdgeInsets.fromLTRB(
          kDiqqahSpacingM, kDiqqahSpacingS, kDiqqahSpacingM, kDiqqahSpacingM),
      child: Column(
        children: [
          // مؤشرا الحالة الصغيران — النسخ والمزامنة — داخل طبقة التذييل
          // القائمة ذاتها (لا طبقة سابعة ولا شاشة انتظار) فالست طبقات
          // باقية ستاً. (س233/D-233/س209.)
          _statusChips(),
          if (line.isNotEmpty)
            Text(
              line,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }

  /// س233 (D-233 — المرحلة أ/4): مؤشرا النسخ والمزامنة الصغيران بلغة
  /// التذييل — النسخ: يعمل بآخر نسخة آلية سليمة / متوقف (كهرماني) /
  /// فشلت الأخيرة (أحمر)، والمزامنة تظهر عند وجود دفتر انضمام حصراً
  /// فلا ضجيج لغير المفعلة (عرف الصمت الهادئ س198).
  Widget _statusChips() {
    final lanes = diqqahLanesOf(context);
    return Padding(
      key: const ValueKey('home_status_chips'),
      padding: const EdgeInsets.only(bottom: kDiqqahSpacingS),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: kDiqqahSpacingM,
        runSpacing: 4,
        children: [
          ListenableBuilder(
            // النسخ: المفتاح الرئيسي بالخيارات وصحة المركز معاً فالرقاقة
            // تتجدد لحظة تغير أيهما — والمركز غائب بالاختبارات فتبقى
            // الرقاقة على وجهها الأول بلا استثناء. (س233.)
            listenable: Listenable.merge([
              autoBackupEnabled,
              BackupCenter.instance?.health,
            ]),
            builder: (context, _) {
              if (!autoBackupEnabled.value) {
                return _statusChip(S.homeBackupPaused,
                    Icons.pause_circle_outline, lanes.attention.fg);
              }
              if ((BackupCenter.instance?.health.value)?.hasFailure ??
                  false) {
                return _statusChip(S.homeBackupFailed,
                    Icons.error_outline, lanes.negative.fg);
              }
              return _statusChip(
                  S.homeBackupActive, Icons.check_circle_outline,
                  lanes.positive.fg);
            },
          ),
          if (_syncConfigured)
            _statusChip(
                S.homeSyncActive,
                Icons.sync_outlined,
                Theme.of(context).colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }

  /// س233: رقاقة الحالة الواحدة — أيقونة صغيرة ولسان تذييل بلون زقها.
  Widget _statusChip(String label, IconData icon, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: color),
        ),
      ],
    );
  }
}
