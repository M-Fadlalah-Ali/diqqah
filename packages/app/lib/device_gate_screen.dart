import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:local_auth/local_auth.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'app_theme.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart' show S;
import 'l10n/language_prefs.dart'
    show applyUiLanguage, resolveUiLanguageFromDb;

/// بوابة الجهاز — س212 (دفعة 2 من خطة الجلسة والمستخدمين، D-215) بنقض
/// س216 لأحد قرارَي U-005 بأمر المالك («ما السبب في إبقائك على قائمة
/// الأسماء في شاشة الدخول؟»): شاشة الحالة «مقفلة خارج الجلسة» بإدخال
/// يدوي حصراً — اسمُ الدخول وكلمة المرور لا بلاطات أسماء، عرف تطبيقات
/// المصادقة الكبيرة (لا تعداد حساباتٍ من شاشة الدخول: مَن يلتقط الجهاز
/// لا يرى أصحابه ولا يستهدف كلمة أحد بعينه، ونقض بلاطات U-005 موثق
/// بworklog س216). لا بيانات خلفها ولا رئيسية ولا قوائم، والدخول
/// بتحقق الكلمة حصراً (لا جلسة بلا تحقق D-100) عبر resumeSessionByLogin
/// (س216) فكل الفشل برسالة واحدة عامة «بيانات الدخول غير صحيحة» بلا
/// تفرقة بين اسم مجهول ومعطل وكلمة خاطئة، وصاحب الراية
/// `must_change_password` لا يدخل جلسه قبل كلمة جديدة بحوار غير قابل
/// للرصد (D-216 الضابط الثالث) — والراية تفنجان ثم تُزال بopenSession
/// حصراً فأي موت للعملية قبل الاكتمال يعيد البوابة لا رئيسية.
///
/// الأفعال الثلاثة مسارات انتقال لا حالات (D-215): القفل فتح سريع
/// لنفس المستخدم (بالبصمة إن نال)، والتبديل قفلٌ ثم دخول باسم آخر،
/// والخروج قفل بلا مستخدم مستأنف — والبوابة وجهة الأفعال الثلاثة
/// كلها والفرق بينها ما يفعله صاحب الشاشة بعدها.
///
/// س240 (D-243 — بأمر المالك «أوافق على الدمج مع شاشة أولية 1.5 ثانية
/// تتحرك إلى الأعلى ثم تظهر حقول الإدخال... مع المحافظة على شريط
/// التحضير»): البوابة الموحدة — وجهان لشاشة واحدة لا شاشتان. وجهُ
/// التحضير (خلافة شاشة البدء س233/D-233 الملغاة بالدمج): اللوجو
/// محور الشاشة بنبض هادئ على الانطلاقة الفحمية (س229) ولسان مرحلة
/// الافتتاح الجارية بذيل الشاشة (خطوات التحضير بأمر المالك الأسبق —
/// بذيلها لا تحت اللوجو). ووجهُ الدخول: اللوجو ينزلق أعلى الشاشة
/// (الفجوة فوقه تتقلص 600مث) وحقولا اسم الدخول وكلمة المرور تنكشفان
/// تحته بانتقالة واحدة — العنصر ذاته في الخانة ذاتها فحالة البوابة
/// باقية عبر الكشف فتقود الانتقالة (لا نطة شاشة ثانية)، وشريط
/// التحضير مقيم بذيل الشاشة («مع المحافظة على شريط التحضير») بلسان
/// آخر خطوة اكتملت — حصراً لمن شهد تحضيراً: إقفال وسط الجلسة (أفعال
/// الثلاثة) بوابةُ دخول خالصة بلا شريط (لا افتتاح جديد شهدته).
///
/// س240 (D-244 — بأمر المالك «كل إقلاع بارد يمر عبر شاشة الدخول»):
/// قفل الإقلاع البارد ببوابة الافتتاح (main) يجعل هذا الوجه وجهَ كل
/// افتتاح حقيقي — لا بيانات قبل البوابة أياً كان موت العملية السابقة.
///
/// س240 (D-245 — بأمر المالك «حافظ على البصمة كخيار متابعة»): زر
/// البصمة باقٍ للمعلق حصراً (س213) — متابعةُ جلسةٍ قائمة لا تجاوزٌ
/// مستقل، فلا بصة تفتح غير المستأنف ولا صاحب الإلزام.
class DeviceGateScreen extends StatefulWidget {
  /// س240 (D-243): القاعدة لاحقة أثناء التحضير — وجهُ التحضير لا
  /// يحتاج قاعدة (لوجو ولسان مرحلة فقط)، وبوصولها عند اكتمال افتتاح
  /// بوابة الجذر ينزل اللوجو أعلى الشاشة وتنكشف حقولا الدخول. الحقن
  /// المباشر بقاعدة (بوابة إقفال وسط الجلسة، واختبارات البوابة ذاتها)
  /// وجهُ دخول خالص من أول بناء.
  final DiqqahDatabase? db;

  /// تكرارات الهاش لكلمة المرور الجديدة في الحوار الإلزامي —
  /// الافتراض العتبة الآمنة، والاختبارات تحقن قيماً صغيرة
  /// بنمط first_run والشاشة الإدارية الموثق.
  final int hasherIterations;

  /// يُنادى بعد إزالة الراية اكتمالاً — البوابة الإلكترونية للإقلاع
  /// تعيد بناء الجذر فتظهر الرئيسية بصاحب الجلسة الجديد.
  final VoidCallback onUnlocked;

  /// س213: حقن الاختبارات للبيومتري — «ما يُختبر هو ما يُشغّل حرفاً»
  /// (عرف saveOverride الموثق س207): التوفّر والتحقق يُحقنان فتُختبر
  /// الواجهة والآلة على المنصتين، والإنتاج بلا حقن فيمرّ بالقناة
  /// الحقيقية local_auth على أندرويد حصراً (الويندوز بلا قناة أصلاً
  /// فلا بصة عنده — الحد الصادق بالسجل).
  final Future<bool> Function()? biometricAvailability;

  /// س213: حقن نتيجة التحقق البيومتري ذاته — true: أنجز، false: رفض
  /// أو إلغاء — فالمسار الحي بلا حقن يستدعي local_auth مباشرة.
  final Future<bool> Function()? biometricAuthenticate;

  /// س240 (D-243): شريط التحضير بذيل الشاشة — لسان مرحلة الافتتاح
  /// (خلافة س233/D-233) من منبِّه بوابة الجذر: يُعرض حياً بوجه
  /// التحضير (خطوة جارية تتلو خطوتها) ويقيم بعد الكشف بلسان آخر
  /// خطوة اكتملت («مع المحافظة على شريط التحضير» بأمر المالك) — حصراً
  /// لمن شهد تحضيراً، فبوابة إقفال وسط الجلسة بلا شريط (بلا افتتاح).
  final ValueListenable<String>? stageListenable;

  const DeviceGateScreen({
    super.key,
    required this.db,
    this.hasherIterations = PasswordHasher.secureIterations,
    required this.onUnlocked,
    this.biometricAvailability,
    this.biometricAuthenticate,
    this.stageListenable,
  });

  @override
  State<DeviceGateScreen> createState() => _DeviceGateScreenState();
}

class _DeviceGateScreenState extends State<DeviceGateScreen>
    with SingleTickerProviderStateMixin {
  /// هل يوجد مستخدم نشط واحد على الأقل — لسان الفراغ الموحد حين لا
  /// أحد (س216: وجودُ حساباتٍ لا يعني عرضَ أسمائها — لا تعداد).
  bool? _hasActiveUsers;

  /// المستخدم المستأنف بلسان الفتح السريع — قفلُ جلسةٍ قائمة (D-215:
  /// «القفل فتح سريع لنفس المستخدم») يُقرأ بالمفتاح current_user_id
  /// حصراً لا بتصفير الأسماء، فالبصمة للمعلق ذاته ولا شيء يظهر
  /// عن غيره من الحسابات.
  AppUser? _resumable;
  final TextEditingController _login = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;

  /// س213: توفّر البيومتري على الجهاز — أندرويد حصراً بحسّاسَي
  /// local_auth (مدعوم وقابل للفحص)، والاختبارات بالحقن.
  bool _biometricAvailable = false;

  /// س240 (D-243): وجه التحضير جارٍ — اللوجو محور الشاشة ولسان
  /// المرحلة بذيلها ولا قاعدة بعد. يبدأ صحيحاً لمن بُني بلا قاعدة
  /// (بوابة الجذر أثناء الافتتاح) فينقلب كاذباً ببلوغ القاعدة
  /// (didUpdateWidget) بانتقالة الدمج الواحدة.
  bool _prep = false;

  /// س240 (D-243): هل شهدت هذه البوابة تحضيراً؟ — شريط التحضير
  /// بذيل الشاشة لمن شهد وجه التحضير حصراً: يبقى بعد الكشف بأمر
  /// المالك، ولا يولد لبوابة إقفال وسط الجلسة (لا افتتاح شهدته).
  bool _witnessedPrep = false;

  /// س233 (خلافة شاشة البدء): نبض اللوجو الهادئ بوجه التحضير —
  /// يتردد شفافيته ببطء فلا صمت ولا صخب؛ يقف ويُفك ببلوغ القاعدة.
  AnimationController? _pulse;

  @override
  void initState() {
    super.initState();
    _prep = widget.db == null;
    _witnessedPrep = _prep;
    if (_prep) {
      _pulse = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1600),
      )..repeat(reverse: true);
    } else {
      _reload();
      _checkBiometric();
    }
  }

  @override
  void didUpdateWidget(covariant DeviceGateScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // س240 (D-243): بلوغ القاعدة — اكتمال الافتتاح ووجه التحضير
    // ينقلب وجه الدخول بانتقالة الدمج الواحدة: النبض يقف ويُفك
    // (عنصر اللوجو ذاته يبقى فلا تنبثق شاشة)، والمستأنفون يُقرؤون
    // للبصمة، والمرحلة الأخيرة مقيمة بالشريط بذيل الشاشة.
    if (oldWidget.db == null && widget.db != null) {
      final pulse = _pulse;
      if (pulse != null) {
        pulse
          ..stop()
          ..dispose();
        _pulse = null;
      }
      _prep = false;
      _reload();
      _checkBiometric();
    }
  }

  @override
  void dispose() {
    _pulse?.dispose();
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _checkBiometric() async {
    bool available = false;
    final probe = widget.biometricAvailability;
    try {
      if (probe != null) {
        available = await probe();
      } else if (Platform.isAndroid) {
        final auth = LocalAuthentication();
        available = await auth.isDeviceSupported() &&
            await auth.canCheckBiometrics;
      }
    } on MissingPluginException {
      available = false;
    } catch (_) {
      available = false;
    }
    if (!mounted) return;
    setState(() => _biometricAvailable = available);
  }

  /// قراءة واحدة عند الفتح — المستأنف بالمفتاح لا بتصفير قائمة،
  /// ووجودُ نشطٍ واحد محسوباً للسان الفراغ. قارئة واحدة بلا تدفق حي
  /// ولا مؤقتات (درس CI الموثق س212).
  Future<void> _reload() async {
    final db = widget.db;
    if (db == null) return;
    // س481 (DG-5): صف المستأنف وحده يُحمَّل لا كتالوج المستخدمين
    // بتجزئاته كله (كان يسحب الجميع للذاكرة بلا حاجة) — والحساب
    // بتعداد لا بحمل الصفوف — وكل فشل يظهر برسالة لا نموذجاً بلا
    // حالة.
    try {
      final resumableId = await db.currentUserId();
      final resumable = resumableId == null
          ? null
          : (await (db.select(db.appUsers)
                ..where((t) => t.id.equals(resumableId))
                ..where((t) => t.isActive.equals(true))
                ..where((t) => t.isDeleted.equals(false)))
              .getSingleOrNull());
      // س481 (DG-5): تعداد بالخام — بلا حمل صفوف التجزئة أصلاً.
      final hasActive =
          ((await db.customSelect('SELECT COUNT(*) AS n FROM app_users '
                      'WHERE is_active = 1 AND is_deleted = 0')
                  .getSingle())
              .data['n'] as int) >
          0;
      if (!mounted) return;
      setState(() {
        _hasActiveUsers = hasActive;
        _resumable = resumable;
        _error = null;
      });
    } catch (e) {
      await dqLog(db, e, context: 'gate.reload');
      if (!mounted) return;
      setState(() => _error = S.gateTechnicalError(e, dqTag(e)));
    }
  }

  /// س238 (D-241/3): مبدّل البوابة — يكتب لغة هذا الجهاز المعتمدة
  /// (المفتاح العام ui_language) ويطبّقها فوراً؛ وفشل الكتابة لا يمنع
  /// التطبيق الحي (نمط الحفظ اللاحق بsaveThemeMode الموثق).
  Future<void> _switchLanguage(String code) async {
    final db = widget.db;
    if (db == null) return;
    applyUiLanguage(code);
    try {
      await db.setUiLanguageGlobal(code);
    } catch (_) {}
  }

  /// س238 (D-241/2): حسم لغة من فتح جلسته — لغته الشخصية فما فوقها
  /// (نفس سلسلة الجذر عند الإقلاع) قبل إيقاظ الجذر؛ والفشل لا يمنع
  /// الدخول (لغة البوابة باقية — درس الأمن لا يحبس الباب).
  Future<void> _applyUserLanguage(int userId) async {
    final db = widget.db;
    if (db == null) return;
    try {
      applyUiLanguage(await resolveUiLanguageFromDb(db, userId: userId));
    } catch (_) {}
  }

  /// الفتح — الانتقال مقفلة→نشطة بنصفَيه الموثقين بالتخزين:
  /// resumeSessionByLogin بالتحقق حصراً فلا جلسة بلا كلمة (س216)،
  /// ثم الحوار الإلزامي لصاحب الراية (غير قابل للرصد — لا يُعاد منه
  /// إلا بنجاح)، ثم openSession إزالة الراية فلا ثقب عودة بكل خطوة.
  Future<void> _unlock() async {
    final db = widget.db;
    if (db == null) return;
    final login = _login.text.trim();
    if (login.isEmpty) {
      setState(() => _error = S.gateLoginRequired);
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _error = S.gatePasswordRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final typed = _password.text;
      final user = await db.resumeSessionByLogin(login: login, password: typed);
      if (user.mustChangePassword) {
        final changed =
            await _showForcedPasswordDialog(user, verifiedCurrent: typed);
        if (!mounted) return;
        if (changed != true) {
          // الحوار غير قابل للرصد — لا يُعاد إلا بنجاح، والبقاء هنا
          // على البوابة والراية مقفلة حرسٌ لا عيب.
          setState(() => _busy = false);
          return;
        }
      }
      await db.openSession();
      await _applyUserLanguage(user.id);
      if (!mounted) return;
      widget.onUnlocked();
    } on GateLoginLockedException catch (e) {
      // س481 (DG-2): القفل مطبوع النوع — لا مطابقة نص عربي بين حزمتين
      // (كان تعديل كلمة يقلب الرسالة إلى «بيانات غير صحيحة» فيجهل
      // صاحب الحال قفله ويزيد المحاولة).
      if (!mounted) return;
      await dqLog(db, e, context: 'gate.unlock');
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } on GateWrongCredentialsException {
      // س216: الرفض الموحد حصراً — بلا تفرقة (اسم مجهول/معطل/كلمة
      // خاطئة) فلا معلومات تسريب من شاشة الدخول، والتفصيل الحقيقي
      // بسجل الأخطاء المحلي بيد صاحب الجهاز.
      if (!mounted) return;
      setState(() {
        _busy = false;
        // س481 (DG-6): الكلمة تُفرَّغ بعد الفشل — لا تبقى على الشاشة
        // فوق خطئها.
        _password.clear();
        _error = S.gateWrongCredentials;
      });
    } catch (e) {
      // س481 (DG-1): الفني لا يتنكر بلسان «بيانات خاطئة» — عطل محرك
      // التجزئة أو خطأ نظام يظهر ب اسمه ورمزه فلا يظن صاحب كلمةٍ
      // صحيحة أنه أخطأ فيها ويكرر حتى القفل.
      if (!mounted) return;
      await dqLog(db, e, context: 'gate.unlock');
      setState(() {
        _busy = false;
        _password.clear();
        _error = S.gateTechnicalError(e, dqTag(e));
      });
    }
  }

  /// الفتح بالبصمة — **للمعلق حصراً** (س213، وبقاؤه متابعةً D-245):
  /// التحقق البيومتري على الجهاز يثبت هوية صاحب الجلسة المعلقة
  /// فتخزينُ resumeSessionBiometric يرد غيره (لا بصة تفتح غير
  /// المستأنف ولا صاحب الإلزام)، ثم openSession بعقد س212 حصراً
  /// فلا ثقب عودة بكل خطوة، والرفض أو الإلغاء بلسانه والبوابة باقية
  /// والكلمة مسراها.
  Future<void> _unlockBiometric() async {
    final db = widget.db;
    final resumable = _resumable;
    if (db == null ||
        _busy ||
        resumable == null ||
        resumable.mustChangePassword) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ok = widget.biometricAuthenticate != null
          ? await widget.biometricAuthenticate!()
          : await LocalAuthentication().authenticate(
              localizedReason: S.gateBiometricPending,
              options: const AuthenticationOptions(
                biometricOnly: true,
                stickyAuth: true,
              ),
            );
      if (!ok) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = S.gateBiometricFailed;
        });
        return;
      }
      await db.resumeSessionBiometric(userId: resumable.id);
      await db.openSession();
      await _applyUserLanguage(resumable.id);
      if (!mounted) return;
      widget.onUnlocked();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e${dqTag(e)}';
      });
    }
  }

  /// حوار إلزام تغيير الكلمة بعد التحقق — بنمط الحوار الإلزامي الموثق
  /// س211 حرفاً: بلا حقل حالي (الكلمة المتحققة بالبوابة هي الحالية)
  /// وبلا إلغاء ولا رصد خارجي، والنجاح فنجانُ الراية بالتخزين حصراً
  /// (changeOwnPassword) فلا إلزام يتيمة.
  Future<bool?> _showForcedPasswordDialog(
    AppUser user, {
    required String verifiedCurrent,
  }) {
    // س481 (DG-4): الحوار صار عنصراً حياً يملك متحكماته ([_ForcedPasswordDialog])
    // — يلفها عند موته (كانت تُترك) لا بمستقبل يسبق انتهاء انتقالة الخروج
    // (علّة اللف الزائد: استخدام بعد التلف أثناء انسحاب الحوار).
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: _ForcedPasswordDialog(
          user: user,
          verifiedCurrent: verifiedCurrent,
          db: widget.db!,
          hasherIterations: widget.hasherIterations,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final login = !_prep;
    final theme = Theme.of(context);
    final stageListenable = widget.stageListenable;
    return Scaffold(
      // لا AppBar — اللوجو هو الترويسة (س240/D-243): انتقالة الدمج
      // واحدة متصلة، وشريط يظهر فجأة أعلى الشاشة عند الكشف يكسر وهم
      // الشاشة الواحدة، والبوابة حارسة لا رجوع منها إلى شيء.
      body: Semantics(
        // عنوان البوابة بلسان الوصولية — كان عنوان الشريط قبل الدمج؛
        // العين ترى اللوجو وقارئ الشاشة يسمع «بوابة الجهاز».
        label: S.gateTitle,
        header: true,
        child: AnimatedContainer(
          // س229 (توحيد الانطلاقة): الفحمية (30,30,30) بوجه التحضير —
          // فلا وميض أبيض بين انطلاقة النظام والتطبيق — وتذوب في
          // خلفية الثيم بانتقالة الدمج ذاتها (600مث) فوجه الدخول
          // ثيمُه ثيمُ الجذر (نهاري/ليلي بخيار المظهر س182).
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
          color: login
              ? theme.scaffoldBackgroundColor
              : const Color(0xFF1E1E1E),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // س240 (D-243): الفجوة فوق اللوجو — بوجه
                      // التحضير تدفعه لمركز الشاشة (محور التركيز
                      // الوحيد)، وبوجه الدخول حاشية صغيرة أعلاها بعد
                      // انزلاقه: الحاوية المتحركة (600مث) تحمل
                      // الانتقالة — العنصر ذاته يعلو فلا تنبثق شاشة.
                      var topGap = (constraints.maxHeight - 64) / 2;
                      if (login || topGap < 24) topGap = 24;
                      if (login) topGap = 12;
                      return ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeInOutCubic,
                            height: topGap,
                          ),
                          // اللوجو — العنصر الدائم ذاته (المفتاح الثابت
                          // شاهدُ الجدارة): نبض هادئ بوجه التحضير (س233)
                          // وثبات تام بوجه الدخول، وحجمه يذوب مع الانزلاق
                          // (44→30) فلا يبقى أكبر من حقوله، ولونه بنيُّ
                          // الهوية — الفاتح فوق الخلفيات الفاتحة والداكن
                          // فوق الفحمية (س182).
                          KeyedSubtree(
                            key: const ValueKey('gate_logo'),
                            child: FadeTransition(
                              opacity: _pulse == null
                                  ? const AlwaysStoppedAnimation<double>(1.0)
                                  : CurvedAnimation(
                                      parent: _pulse!,
                                      curve: Curves.easeInOut,
                                    ),
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 600),
                                curve: Curves.easeInOutCubic,
                                style: TextStyle(
                                  fontSize: login ? 30 : 44,
                                  fontWeight: FontWeight.bold,
                                  color: login
                                      ? theme.colorScheme.primary
                                      : kDarkIdentityBrown,
                                ),
                                child: Text(
                                  S.splashAppName,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                          // حقولا الدخول — تنكشف تحت اللوجو بعد اكتمال
                          // التحضير (D-243): المفتاح يحجبها عن الشجرة
                          // بوجه التحضير فلا تُرى ولا تُعَدُّ حاضرة قبل
                          // أوانها (لا وصول لبيانات قبل البوابة D-244).
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 450),
                            switchInCurve: Curves.easeOutCubic,
                            child: login
                                ? _buildLoginForm(context)
                                : const SizedBox(
                                    width: double.infinity, height: 0),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                // شريط التحضير بذيل الشاشة (س240/D-243): خطوة التحضير
                // الجارية حياً (لسان المرحلة — خلافة س233/D-233)،
                // وبعد الكشف آخر خطوة اكتملت مقيمة («مع المحافظة على
                // شريط التحضير» بأمر المالك) — حصراً لمن شهد تحضيراً:
                // بوابة إقفال وسط الجلسة بلا افتتاح جديد بلا شريط.
                if (_witnessedPrep && stageListenable != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!login) ...[
                          const SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: kDarkIdentityBrown,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        ValueListenableBuilder<String>(
                          valueListenable: stageListenable,
                          builder: (context, stage, _) => Text(
                            stage,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: login
                                  ? theme.colorScheme.onSurfaceVariant
                                  : kDarkIdentityBrown,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// وجه الدخول (D-243) — خلاصة نموذج البوابة القائم بحرفها: مبدّل
  /// اللغة (س238/D-241/3) ولسان الجلسة المقفلة وحقولا الدخول اليدوي
  /// (س216) وزر البصمة للمعلق (س213/D-245) وزر الفتح ومؤشر الجريان
  /// ولسان الخطأ — بلا تغيير عقدٍ واحد منها.
  Widget _buildLoginForm(BuildContext context) {
    final resumable = _resumable;
    final hasActiveUsers = _hasActiveUsers;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // س238 (D-241/3 — المرحلة د-1): مبدّل بوابة الدخول —
            // لغة هذا الجهاز المعتمدة (المفتاح العام، قبل أي مستخدم):
            // يطبّق فوراً فتستيقظ البوابة والاتجاه معها (والجذر إن كان
            // حياً) — ومن يدخل بعدُ بلغته الشخصية إن اختارها (سلسلة
            // الحسم D-241/2).
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                for (final (code, label) in [
                  ('ar', S.languageArabicName),
                  ('en', S.languageEnglishName),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: S.languageCode == code,
                    onSelected: (_) => _switchLanguage(code),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              S.gateLockedSessionLine,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (hasActiveUsers == false) ...[
              const SizedBox(height: 16),
              Text(S.gateNoActiveUsers),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('gate_login_field'),
              controller: _login,
              // س481 (DG-6): الحقل يبقى فعّالاً أثناء الانشغال (كان
              // يُعطَّل فيضيع التركيز بعد كل محاولة فاشلة ويضطر
              // المستخدم للنقر ثانية) — والإرسال وحده محروس ب_busy.
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: (_) => _busy ? null : _unlock(),
              decoration:  InputDecoration(
                labelText: S.gateLoginNameLabel,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('gate_password_field'),
              controller: _password,
              obscureText: true,
              onSubmitted: (_) => _busy ? null : _unlock(),
              decoration:  InputDecoration(
                labelText: S.gatePasswordLabel,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            // س213 (D-245 — بقاؤه متابعةً بأمر المالك): زر البصمة
            // للمعلق حصراً — بلا راية إلزام (حواره يحتاج كلمة متحققة)
            // والجهاز بحسّاس فعّال — غير ذلك الكلمة هي المسار.
            if (_biometricAvailable &&
                resumable != null &&
                !resumable.mustChangePassword) ...[
              OutlinedButton.icon(
                key: const ValueKey('gate_biometric_button'),
                onPressed: _busy ? null : _unlockBiometric,
                icon: const Icon(Icons.fingerprint),
                label: Text(S.gateBiometricButton),
              ),
              const SizedBox(height: 4),
              Text(
                S.gateBiometricHint,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
            ],
            FilledButton.icon(
              key: const ValueKey('gate_unlock_button'),
              onPressed: _busy ? null : _unlock,
              icon: const Icon(Icons.lock_open_outlined),
              label: Text(S.gateUnlockAction),
            ),
            // س219: مؤشر الجريان أثناء التحقق — التجزئة صارت بعزل
            // الخلفية فالمؤشر يتحرك فعلاً مهما كانت التكرارات (قبلها
            // كان أي مؤشر سيتجمّد مع الخيط المحجوب 600,000 تكراراً —
            // القياس الحي b73).
            if (_busy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// س481 (DG-4): حوار إلزام تغيير الكلمة — عنصر حي يملك متحكماته
/// فيلفها عند موته حصراً (كانت تُترك أوفراً لكل إلزام، واللف بمستقبل
/// الحوار يسبق انتهاء انتقالة خروجه فيستخدم بعد التلف). وبحارس
/// انشغاله (نقرتان كانتا تطلقان تجزئتين والثانية تنادي حالة فوق
/// حوار مغلق) وبتركيز أولي وEnter للإرسال — بنمط الحوار الإلزامي
/// الموثق س211: بلا حقل حالي (كلمة البوابة هي الحالية) وبلا إلغاء.
class _ForcedPasswordDialog extends StatefulWidget {
  final AppUser user;
  final String verifiedCurrent;
  final DiqqahDatabase db;
  final int hasherIterations;

  const _ForcedPasswordDialog({
    required this.user,
    required this.verifiedCurrent,
    required this.db,
    required this.hasherIterations,
  });

  @override
  State<_ForcedPasswordDialog> createState() => _ForcedPasswordDialogState();
}

class _ForcedPasswordDialogState extends State<_ForcedPasswordDialog> {
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_next.text.isEmpty) {
      setState(() => _error = S.newPasswordRequired);
      return;
    }
    if (_next.text != _confirm.text) {
      setState(() => _error = S.passwordConfirmMismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final salt = PasswordHasher.newSalt();
      // س219: التجزئة بعزل الخلفية — لا تجميد واجهة بالحوار الإلزامي
      // (عقد قابلية الإرسال س218 بالمدار ذاته: الإغلاق قيم بسيطة حصراً).
      final hash = await PasswordHasher.hashInBackground(_next.text, salt,
          iterations: widget.hasherIterations);
      await widget.db.changeOwnPassword(
        userId: widget.user.id,
        currentPassword: widget.verifiedCurrent,
        newPasswordHash: PasswordHasher.formatStored(
            salt, hash, widget.hasherIterations),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      await dqLog(widget.db, e, context: 'gate.password');
      if (mounted) {
        setState(() => _error = '$e${dqTag(e)}');
      }
    } finally {
      // الحارس يتحرر والنجاح والفشل معاً — والحوار المغلق فوق حالة ميتة
      // لا يُنادى (mounted حارس).
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(S.gateMustChangeTitle),
      content: SizedBox(
        width: 420,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(S.gateMustChangeBody),
            const SizedBox(height: 12),
            TextField(
              controller: _next,
              autofocus: true,
              obscureText: true,
              textInputAction: TextInputAction.next,
              decoration:  InputDecoration(
                labelText: S.newPasswordField,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirm,
              obscureText: true,
              onSubmitted: (_) => _submit(),
              decoration:  InputDecoration(
                labelText: S.confirmPasswordField,
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          // الإرسال وحده محروس — والزر لا يتعطل (الحارس كافٍ).
          onPressed: _submit,
          child: Text(S.saveNewPassword),
        ),
      ],
    );
  }
}
