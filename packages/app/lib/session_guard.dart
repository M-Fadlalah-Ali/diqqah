import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'dq_log.dart';

/// س213 (دفعة 3 من خطة الجلسة والمستخدمين — D-217): حارس الخمول وقفل
/// مغادرة التطبيق — إعداد جهاز في قسم «البيانات والأمان» بيد المدير
/// لا تفضيل شخصي فلا يعطّله الكاشير.
///
/// القانون الموثق:
/// - مدة الخمول من المستويات المغلقة 1/5/10/15/30 دقيقة (الافتراض 10
///   حسمُ F-147 الموثق) — تُقرأ من القاعدة عند كل نبضة فتغييرُ
///   الإعداد من البطاقة يسري حياً بلا إقلاع.
/// - **قفل فوري عند مغادرة التطبيق** قانوناً لا خياراً: حالةُ
///   `hidden` (النافذة مخفية كلياً — تصغير ويندوز أو إخفاء أندرويد)
///   و`paused` (الخلفية) تُقفلان الجلسة فوراً — و`inactive` لا يقفل
///   (حوارات النظام والمكالمات لا مغادرة).
/// - **قانون الخمول بساعة الحائط (س387/TS-3 — علاج SG-2):** الفحص
///   بنبضة دورية خفيفة كل خمس ثوان، والقياس بالزمن الفعلي المنقضي
///   منذ آخر نشاط لا بعدّ النبضات — فسبات الجهاز أو قفل النظام
///   يجمّدان المؤقت لا الساعة، وجهاز عاد من سباته يجد المنقضي
///   بجدّه فتُقفل الجلسة عند أول استفتاء. والساعة قابلة للحقن
///   اختباراً (debugNowOverride بعرف saveOverride: ما يُختبر هو ما
///   يُشغّل حرفاً) فدرس الساعة الوهمية القائم (DateTime.now لا
///   يتقدم بها) حُلّ بالحقن لا بالتنازل عن القياس الفعلي.
/// - النشاط الذي يمدّ العدّ: لمس الشاشة وحركته وعجلة التمرير
///   وحركة الفأرة بلا ضغط (س387/TS-3 — علاج SG-3: العجلة إشارة
///   PointerSignal والحركة بلا ضغط Hover، وكان التوثيق يعد بهما
///   والمستمع لا يسمعهما)، والمفاتيح الصلبة (HardwareKeyboard —
///   لوحات سطح المكتب) بمستمع المؤشر على جذر MaterialApp.
///   **الحد الصادق**: الكتابة بلوحة اللمس الناعمة على الهاتف بلا
///   لمس شاشة لا تُرصد إشارةَ إطارٍ نقية في Flutter — فمدة الخمول
///   لا تُمدّ بها (الفعل العملي مصحوب لمسات حقول، والفتح السريع
///   بالبصمة ردٌّ فوري إن نال) — موثقة هنا وسجل العمل لا يُخفى.
///
/// القفل عبر آلة الحالتين حصراً (س212/D-215): `lockSession(via: …)`
/// تكتب الراية بالقاعدة فموتُ العملية بعدها يرد البوابة لا الرئيسية
/// — والحاكم البصري (onLocked) يعرض بوابة الجهاز بغلٍّ واحد في
/// AppGate. الحارس يسكت ذاتياً حين لا جلسة نشطة (البوابة أو
/// التهيئة أو فحص الاستعادة) فلا قفل على وجه بلا جلسة.
class SessionIdleGuard {
  SessionIdleGuard._();

  static SessionIdleGuard? _instance;
  static SessionIdleGuard get instance => _instance ??= SessionIdleGuard._();

  /// فترة النبض — فحص دوري خفيف يقرأ المدة النافذة ويسائل الخمول
  /// (قراءة صف واحد بapp_meta كل نبضة فلا تكلفة تُذكر).
  static const Duration _tickPeriod = Duration(seconds: 5);

  Timer? _ticker;
  AppLifecycleListener? _lifecycle;
  DiqqahDatabase? _db;
  VoidCallback? _onLocked;
  bool _locking = false;

  /// س491 (SG-1 — علاج المراجعة بأمر المالك): عمق التعليق أثناء مسار
  /// خارجي يفتحه التطبيق نفسه (منتقي ملفات، كاميرا، مشاركة، ماسح) —
  /// القفل القائم عند `paused` كان يضرب المسارَ ذاته: يهدم الشاشة
  /// ومسودتها قبل عودة نتيجة المنتقي. بالتعليق: المسار القصير يعود
  /// سالماً، والغياب الذي تجاوز مدة الخمول يُقفل عند العودة (الباب
  /// لا يبقى مفتوحاً لمن نسي نفسه في تطبيق آخر).
  int _suspendDepth = 0;
  DateTime? _suspendStartedAt;

  /// س387 (الدفعة الآلية للصلاحيات 4/4 — TS-3/SG-2): ساعة الحائط
  /// المحقونة — الإنتاج `DateTime.now` والاختبار يسوق ساعته فيُقاس
  /// السبات والخمول بحق (عرف saveOverride: ما يُختبر هو ما يُشغّل
  /// حرفاً).
  @visibleForTesting
  static DateTime Function()? debugNowOverride;

  DateTime _now() => debugNowOverride?.call() ?? DateTime.now();

  /// لحظة آخر نشاط بساعة الحائط (س387/TS-3): النشاط يجدّدها والنبضة
  /// تسائل المنقضي منها — فالقياس زمن فعلي لا عدّ نبضات يجمّده سبات
  /// الجهاز (علة SG-2: ثماني ساعات سبات لم تزد إلا بما قبل النوم).
  DateTime _lastActivityAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// الحارس قائم بجلسة نشطة — يُنادى من initState الرئيسية حصراً
  /// (وجه الجلسة النشطة) فالبوابة والتهيئة والاستعادة بلا حارس.
  void start(DiqqahDatabase db, {required VoidCallback onLocked}) {
    stop();
    _db = db;
    _onLocked = onLocked;
    _locking = false;
    // افتتاح الجلسة نشاطٌ بذاته — ساعة آخر نشاط تبدأ الآن.
    _lastActivityAt = _now();
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycleState);
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
    _ticker = Timer.periodic(_tickPeriod, (_) => _checkIdle());
  }

  /// مصفوفة المفاتيح الصلبة — سطح المكتب أساساً: كل ضغطة تمدّ العدّ
  /// ولا تستهلك الحدث (شاهد لا مستهلك بعرف المستمع السطحي).
  bool _onKeyEvent(KeyEvent event) {
    noteActivity();
    return false;
  }

  /// يُنادى من dispose الرئيسية — القفل (يدوي أو آلي) يحوّل الوجه
  /// لبوابة الجهاز فتنحل الرئيسية ويتوقف الحارس ذاتياً.
  void stop() {
    _ticker?.cancel();
    _ticker = null;
    _lifecycle?.dispose();
    _lifecycle = null;
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _db = null;
    _onLocked = null;
  }

  /// نبض النشاط من مستمع المؤشر على جذر MaterialApp — اللمس
  /// والحركة والعجلة كلها تمدّ العدّ بلا تمييز عنصر.
  void noteActivity() {
    _lastActivityAt = _now();
  }

  void _onLifecycleState(AppLifecycleState state) {
    // D-217: القفل الفوري عند مغادرة التطبيق — hidden (النافذة
    // مخفية كلياً) وpaused (الخلفية) مغادرة، وinactive حوارُ نظام
    // أو انتقال عابر فلا قفل به.
    // س491 (SG-1): والمسار الخارجي المعلَّق (منتقي/كاميرا/مشاركة
    // بيد التطبيق) مغادرةٌ مشروعة مؤقتة — حارسها هو قفل العودة أدناه.
    if (_suspendDepth > 0) return;
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _lockNow('app_left');
    }
  }

  /// س491 (SG-1): تعليق القفل حول مسار خارجي — الاستدعاء الواحد
  /// يلف به منتقيُ الملفات أو الكاميرا أو المشاركة، فلا يُقفل خلاله
  /// (مسودتك تعيش)، وعند العودة: الغياب الذي بلغ مدة الخمول يقفل
  /// فوراً (الطويل يُقفل لا يُنسى).
  Future<T> suspendWhile<T>(Future<T> Function() action) async {
    final db = _db;
    if (db == null) {
      // لا حارس (بوابة/تهيئة/استعادة) — المسار كما هو بلا لف.
      return action();
    }
    if (_suspendDepth == 0) _suspendStartedAt = _now();
    _suspendDepth++;
    try {
      return await action();
    } finally {
      _suspendDepth--;
      if (_suspendDepth == 0) {
        final started = _suspendStartedAt;
        _suspendStartedAt = null;
        _lastActivityAt = _now();
        if (started != null) {
          var minutes = 0;
          try {
            // القاعدة الملتقطة قبل المسار — أُغلقت أثناءه فالخمول
            // الافتراضي (10) حكمُه وحوارُ العودة لاحقاً هو الحارس.
            minutes = await db.sessionIdleMinutes();
          } catch (_) {}
          if (_now().difference(started) >= Duration(minutes: minutes)) {
            await _lockNow('app_left');
          }
        }
      }
    }
  }

  Future<void> _checkIdle() async {
    final db = _db;
    if (db == null || _locking) return;
    // س491 (SG-1): المسار الخارجي المعلَّق بلا خمول — ساعة الغياب
    // تُقاس من عودته (suspendWhile أعلاه).
    if (_suspendDepth > 0) return;
    try {
      if (await db.sessionLocked()) return;
      final minutes = await db.sessionIdleMinutes();
      // س387/TS-3 (SG-2): القياس بساعة الحائط — المنقضي الفعلي منذ
      // آخر نشاط يقابل المدة النافذة، فسبات الجهاز يُحصى عند اليقظة
      // (المؤقط المجمّد لا يخفي الزمن) والإعداد يُقرأ حياً كل نبضة.
      if (_now().difference(_lastActivityAt) >=
          Duration(minutes: minutes)) {
        _lockNow('idle');
      }
    } catch (e) {
      // فحص الحارس أقصى جهد — فشل قراءة لا يُسقط الجلسة النشطة.
      // س493 (SG-4): لكنه لم يبق صمتاً — يُسجَّل أفضل جهد بالتشخيص
      // (قاعدة قارئها عطبٌ قد يرفض كتابته أيضاً، فالتسجيل نفسه أقصى
      // جهد بعقد dqLog لا رمي فوق الرمي).
      await dqLog(db, e, context: 'session.idle_check');
    }
  }

  /// س493 (SG-4/SG-5 — علاج مراجعة 0.311): القفل البصري أولاً ثم
  /// الكتابة. الكتابة كانت تسبق البصريَ داخل try واحد بصمت — ففشلُ
  /// `lockSession` كان يفشل القفلَ كله مفتوحاً بلا حدث ولا سجل ولا
  /// واجهة (النبضة التالية وحدها تجرب)، وعند `paused` قد تُجمَّد
  /// العملية قبل اكتمال الكتابة فتعود النافذة مفتوحة والراية غير
  /// محفوظة. اليوم: `onLocked` متزامنٌ أولَ العمل (وجه الجلسة يُقفل
  /// مهما حدث بالقاعدة)، والراية تُكتب بعده أفضل جهد — فشلها يُسجَّل
  /// بالتشخيص ولا يُسكت، والقفلُ الإقلاعي (lockSession via boot في
  /// main) يعوّض الراية إن ماتت العملية قبل كتابتها.
  Future<void> _lockNow(String via) async {
    final db = _db;
    final callback = _onLocked;
    if (db == null || callback == null || _locking) return;
    _locking = true;
    try {
      callback();
      try {
        // الجلسة مقفلة أصلاً؟ فلا حدث مكرر ولا كتابة ثانية — الراية
        // القائمة تكفي (والبصري حصل فوقُ فالوجه لا يبقى مفتوحاً).
        if (!await db.sessionLocked()) {
          await db.lockSession(via: via);
        }
      } catch (e) {
        await dqLog(db, e, context: 'session.lock');
      }
    } finally {
      _locking = false;
    }
  }

  /// مستمع المؤشر الموحد — يُركَّب فوق MaterialApp في الجذر فيلتقط
  /// النشاط على كل الطبقات حصراً (القوائم والحوار والمصفوفة) بلا
  /// مساس بسلوك اللمس ذاته (المستمع شاهد لا مستهلك).
  static Widget pointerActivityListener({required Widget child}) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => instance.noteActivity(),
      onPointerMove: (_) => instance.noteActivity(),
      onPointerPanZoomUpdate: (_) => instance.noteActivity(),
      // س387 (الدفعة الآلية للصلاحيات 4/4 — TS-3/SG-3): عجلة الفأرة
      // حدث إشارة (PointerScrollEvent يصل إلى onPointerSignal) وحركتها
      // بلا ضغط حدث Hover — كان الوعد بهما بالترويسة والمستمع لا
      // يسمعهما فيُقفل قارئ التقرير الطويل بعجلة الفأرة بعد المدة.
      onPointerSignal: (_) => instance.noteActivity(),
      onPointerHover: (_) => instance.noteActivity(),
      child: child,
    );
  }
}
