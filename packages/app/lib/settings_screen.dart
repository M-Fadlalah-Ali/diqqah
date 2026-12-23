import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show PasswordHasher;
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'l10n/app_strings.dart';
import 'session.dart';
import 'settings/backup_section.dart' show BackupSection;
import 'settings/display_section.dart' show DisplaySection;
import 'settings/identity_section.dart' show IdentitySection;
import 'settings/operations_section.dart' show OperationsSection;
import 'settings/security_section.dart' show SecuritySection;
import 'settings/language_section.dart' show LanguageSection;
import 'settings/sales_section.dart' show SalesSection;
import 'settings/price_tiers_section.dart' show PriceTiersSection;
import 'settings/tax_section.dart' show TaxSection;

/// مساعدات النسخ الخالصة — مكانها الأصلي بذات نصوصها، وتصديرها من
/// هنا باقٍ لمستهلكيها (الاختبارات النقية س229/س-129).
export 'settings/backup_section.dart'
    show freeBackupPath, formatImagesBytes;

/// Task 51: هوية الإصدار تُحقن زمن الترجمة من CI (--dart-define) —
/// مصدر الحقيقة pubspec.yaml، ويظهر السطر للمالك أسفل شاشة الإعدادات
/// فيعرف أي نسخة مثبتة عنده. فارغ في التطوير والاختبار فلا ضجيج ولا كسر.
const String kAppVersion = String.fromEnvironment('APP_VERSION');
const String kBuildNumber = String.fromEnvironment('BUILD_NUMBER');

/// D-213 (كلمة المالك 2026-11-21 «b60 ينتقل ليصبح 0.260 دون الإضافات
/// الأخرى»): الإصدارات الجديدة شطران «0.2N» فالعرض بالإصدار وحده بلا
/// لاحقة البناء (الرقم التشغيلي داخل الحزمة versionCode لا نصاً) —
/// وبالبادئة المُشعرة «v.» بكلمة المالك اللاحقة «أضف قبل رقم الإصدار
/// ما يوحي بأنه رقم الإصدار v.0.260» فالعرض «دِقَّة v.0.260» يُقرأ
/// مُشعراً لا رقماً مجرداً — والبادئة عرضية حصراً: APP_VERSION
/// وكتالوج الإصدار والمرشّح البايتي ⑤ بالصيغة التقنية كما هي فحارس
/// البناء لا ينزلق.
/// والصيغة القديمة الثلاثية (D-058) بلسانها التاريخي: التبطين ومرقّ
/// البناء كما كانت.
String diqqahVersionLine(String version, String build) {
  if (version.isEmpty) return '';
  final parts = version.split('.');
  if (parts.length == 2) return S.appVersionLine(version);
  final display =
      '${parts[0]}.${parts[1]}.${parts[2].padLeft(2, '0')}';
  return build.isEmpty ? S.appTitleWith(display) : S.appTitleWithMinor(display, build);
}

/// د5 (طابور ما بعد الهوية — توصيف المالك الحرفي 2026-12-10): لون
/// الورقة المطوية — «أوراق مطوية داكنة» فالأغمق من درجات الحاوية في
/// الوضعين: بالإضاءة `surfaceContainerHighest` وفي العتمة
/// `surfaceContainerLowest` — فتبدو الورقة داكنةً في كل وضع.
Color diqqahSheetFoldedColor(ColorScheme scheme) =>
    scheme.brightness == Brightness.light
        ? scheme.surfaceContainerHighest
        : scheme.surfaceContainerLowest;

/// د5 (ذات البند): لون تفاصيل الورقة المفتوحة — «تفتح تفاصيلها بلون
/// أفتح» فالأفتح من لون الورقة في الوضعين وبما تتميز به بطاقات الأقسام
/// القائمة (لونها القائم `surfaceContainerLow`): بالإضاءة
/// `surfaceContainerLowest` (الأفتح درجات الحاوية) وفي العتمة
/// `surfaceContainerHigh` — فالتفاصيل أفتح من الورقة والبطاقات
/// بارزة فيها في كل وضع.
Color diqqahSheetOpenColor(ColorScheme scheme) =>
    scheme.brightness == Brightness.light
        ? scheme.surfaceContainerLowest
        : scheme.surfaceContainerHigh;

/// شاشة الإعدادات — د5 (طابور ما بعد الهوية — توصيف المالك الحرفي
/// 2026-12-10): «أوراق مطوية داكنة بسهم أسفل تفتح تفاصيلها بلون أفتح
/// وفتح ورقة يغلق غيرها والتمرير يثبت عنوان الورقة عند حدود الشاشة
/// والشريط العلوي «الإعدادات» بزر الرجوع»:
///
/// - الأوراق التسع (س233 D-230 بعدها س238 وس304 وس305) مطوية داكنة
///   بسهم أسفل — لا تُبنى تفاصيلها إلا بفتحها (فتح واحدة يغلق غيرها
///   فورقة واحدة مفتوحة أبداً).
/// - التمرير يثبت عنوان الورقة عند حدود الشاشة — رأس الورقة المفتوحة
///   `SliverPersistentHeader` مثبت (pinned) فيعلق عنوانها بأعلى حدود
///   الشاشة لحظة تجاوزه ويبقى مثبتاً ما دامت مفتوحة (تجربة س313
///   الموثقة: تثبيت الرؤوس جميعاً يراكمها ركاماً أعلى الشاشة — فالتوصيف
///   الصادق حرفاً تثبيت عنوان الورقة المقروءة)، ورؤوس المطوية صفوف
///   عادية تجري مع التمرير.
/// - الشريط العلوي «الإعدادات» بزر الرجوع — القائم حرفاً (الرجوع
///   تلقائيّ الشريط).
///
/// وبطاقات كل قسم بمتنها ونصوصها ومفاتيحها حرفاً لم تُمس (ملفات
/// settings/) — التنظيم خارجها حصراً — فلا مفتاح نص جديد ولا شرح
/// جديد (قانون D-320) والاختبارات القائمة على المتن تصحّ بمواضعها.
///
/// الأصل التاريخي: س233 (D-230) جمعتها بقشرة واحدة بترويسات داخل
/// القائمة ذاتها (عرف D-218 الخيار أ) — فد5 ألغى الترويسات الشريطية
/// لصالح الأكورديون بقرار المالك، والخيار ب (الجانب الكاشف) باقٍ
/// مؤجلاً كما وثّق D-218. والأصل الأول (F-012/F-013 — س-01): نسخة
/// الاحتياطي الأولى متاحة فور التهيئة والاستعادة بتأكيد مزدوج.
class SettingsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// مسار ملف القاعدة الحي — منه يشتق مجلد النسخ ولقطات الرجوع.
  final String dbPath;

  /// بعد استعادة ناجحة: البوابة تعيد بناء القاعدة والشاشات من الملف الجديد.
  final VoidCallback onRestored;

  /// س212 (D-215): نداء الغلق للتبديل عبر آلة الحالتين — الزر
  /// «قفل وتبديل المستخدم» يكتب الراية بالقاعدة بlockSession ثم
  /// ينادي به فتعيد بوابة الإقلاع الجذر على بوابة الجهاز (التبديل
  /// قفلٌ ثم بلاطة أخرى — فلا تبديل مباشر يتجاوز الآلة بعد اليوم).
  /// اختياري — الاختبارات المباشرة لا تمرره.
  final VoidCallback? onSessionLocked;

  /// س211 (D-216): تكرارات الهاش لتغيير الكلمة الذاتي والولادة —
  /// الافتراض العتبة الآمنة والاختبارات تحقن الصغيرة بنمط first_run.
  final int hasherIterations;

  const SettingsScreen({
    super.key,
    required this.db,
    required this.dbPath,
    required this.onRestored,
    this.onSessionLocked,
    this.hasherIterations = PasswordHasher.secureIterations,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// جلسة القارئ — بوابات بطاقات الأقسام (المدير ووحدة النسخ).
  SessionInfo? _session;

  /// الورقة المفتوحة (د5) — ولا ورقة مفتوحة ابتداءً: المطوية حالة
  /// الراحة ففتحها فعل المالك باللمس، وفتح ورقة يغلق غيرها حرفاً.
  int _openSheet = -1;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    final session = await loadSession(widget.db);
    if (!mounted) return;
    setState(() => _session = session);
  }

  void _toggleSheet(int index) {
    setState(() => _openSheet = _openSheet == index ? -1 : index);
  }

  @override
  Widget build(BuildContext context) {
    final isManager = _session?.permissions.isAll ?? false;

    // ── الأوراق التسعة بترتيبها القائم حرفاً (س233 D-230 ثم س238
    // D-241/3 وس304 D-304 وس305 D-308) — متنها بمكانها لم يُمس.
    final sheets = <_SettingsSheet>[
      _SettingsSheet(S.identitySectionTitle, () => IdentitySection(
        db: widget.db,
        hasherIterations: widget.hasherIterations,
        onSessionLocked: widget.onSessionLocked,
        isManager: isManager,
      )),
      _SettingsSheet(S.securitySessionTitle,
          () => SecuritySection(db: widget.db, isManager: isManager)),
      _SettingsSheet(S.backupRestoreTitle, () => BackupSection(
        db: widget.db,
        dbPath: widget.dbPath,
        onRestored: widget.onRestored,
        session: _session,
      )),
      // س386/SE-1: سياسات البيع الحساسة بيد المدير — فالقسم صار
      // يستقبل هوية المدير كأخوته (الهوية والأمان).
      _SettingsSheet(S.salesPoliciesTitle,
          () => SalesSection(db: widget.db, isManager: isManager)),
      _SettingsSheet(S.taxSettingsSectionTitle,
          () => TaxSection(db: widget.db)),
      _SettingsSheet(S.priceTiersSettingsSectionTitle,
          () => PriceTiersSection(db: widget.db)),
      _SettingsSheet(S.languageDirectionTitle,
          () => LanguageSection(db: widget.db)),
      _SettingsSheet(S.displaySectionTitle, () => const DisplaySection()),
      _SettingsSheet(S.operationsTitle,
          () => OperationsSection(db: widget.db, isManager: isManager)),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(S.settingsTitle)),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          for (var i = 0; i < sheets.length; i++) ...[
            // التمرير يثبت عنوان الورقة عند حدود الشاشة (د5) — رأس
            // الورقة المفتوحة وحده يُثبَّت (تجربة س313 الموثقة: تثبيت
            // الرؤوس جميعاً يراكمها ركاماً أعلى الشاشة فلا يدفع بعضها —
            // فتثبيت عنوان الورقة المقروءة هو التوصيف الصادق حرفاً)،
            // ورؤوس المطوية صفوف عادية تجري مع التمرير.
            SliverPersistentHeader(
              pinned: _openSheet == i,
              delegate: _SheetHeaderDelegate(
                title: sheets[i].title,
                open: _openSheet == i,
                onTap: () => _toggleSheet(i),
              ),
            ),
            if (_openSheet == i)
              SliverToBoxAdapter(
                child: _SheetBody(child: sheets[i].builder()),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
          ],
          if (diqqahVersionLine(kAppVersion, kBuildNumber).isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 16),
                child: Text(
                  diqqahVersionLine(kAppVersion, kBuildNumber),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// ورقة أكورديون واحدة — عنوانها ومتنها (د5). المتن لا يُبنى إلا
/// بفتح الورقة فالقسم المطفأ لا يستهلك شجرة أصلاً.
class _SettingsSheet {
  final String title;
  final Widget Function() builder;
  const _SettingsSheet(this.title, this.builder);
}

/// د5: رأس الورقة المطوية — داكن (diqqahSheetFoldedColor) بعنوان
/// القسم وسهم أسفل يدور لأعلى بالفتح. اللمس يقلب الورقة (فتح/طي)
/// بنداء [onTap] من الشاشة ففتح ورقة يغلق غيرها هناك.
class _SheetHeader extends StatelessWidget {
  final String title;
  final bool open;
  final VoidCallback onTap;

  const _SheetHeader({
    required this.title,
    required this.open,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final margin = diqqahAdaptiveHorizontalMargin(context, baseMargin: 16);
    return Material(
      color: diqqahSheetFoldedColor(scheme),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: margin),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: scheme.onSurface,
                        ),
                  ),
                ),
                // السهم أسفل مطويةً (توصيف المالك) يدور لأعلى مفتوحةً —
                // زخرفي فحسب فدلالة اللمس بالعنوان ذاته (ExcludeSemantics
                // كي لا يقرأه القارئ لغةً لم تُعرَّف له).
                ExcludeSemantics(
                  child: AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: const Icon(Icons.keyboard_arrow_down),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// د5: رأس الورقة بوصفه مندوب رأس ثابت — `SliverPersistentHeader`
/// مثبت (pinned) فالتمرير يثبت عنوان الورقة عند حدود الشاشة.
class _SheetHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final bool open;
  final VoidCallback onTap;

  const _SheetHeaderDelegate({
    required this.title,
    required this.open,
    required this.onTap,
  });

  static const double _height = 56;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return _SheetHeader(title: title, open: open, onTap: onTap);
  }

  @override
  bool shouldRebuild(_SheetHeaderDelegate oldDelegate) =>
      title != oldDelegate.title ||
      open != oldDelegate.open ||
      onTap != oldDelegate.onTap;
}

/// د5: متن الورقة المفتوحة — تفاصيلها بلون أفتح
/// (diqqahSheetOpenColor) بعرض الشاشة كاملة، وبطاقات القسم بمكانها
/// حرفاً (لم تُمس) فوق هوامشها القائمة.
class _SheetBody extends StatelessWidget {
  final Widget child;

  const _SheetBody({required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final margin = diqqahAdaptiveHorizontalMargin(context, baseMargin: 16);
    return Material(
      color: diqqahSheetOpenColor(scheme),
      child: Padding(
        padding: EdgeInsets.fromLTRB(margin, 12, margin, 4),
        child: child,
      ),
    );
  }
}
