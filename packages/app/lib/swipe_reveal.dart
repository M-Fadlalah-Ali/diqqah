import 'dart:async' show Timer;

import 'package:flutter/material.dart';

/// D-299 (س275) ثم D-302 (س277 — بجواب المالك على تجربته الحية لـ0.309
/// بكلماته الثلاث: «الشفافية تعيق الرؤية في الربح السطري، وتختفي خلف
/// حقل التنبيهات في الربح الإجمالي، والأرقام تحتاج إلى 3 ثوانٍ
/// للاختفاء بعد رفع اليد لتتيح القراءة» وبأمره «نفّذ، الصاعد»):
/// كاشف السحبة — يلفّ عنصر الإجمالي (مقرّ السحبة) ويكشف مضمونه
/// المكتوم بسحبة واحدة من اليمين إلى اليسار حصراً:
///
/// - **إيماءة واحدة**: السحب حصراً — لا نقر ثلاثي ولا ضغطة طويلة —
///   واتجاه واحد حصراً: من اليمين إلى اليسار، فاليمينية (يسار→يمين)
///   لا تكشف شيئاً.
/// - **البدء على العنصر نفسه وبعيداً عن حافتي الشاشة**: نقطة اللمس
///   يجب أن تقع داخل مقرّ السحبة وعلى بعد [edgeGuard] بكسلاً فأكثر من
///   حافتي الشاشة معاً — فلا تُبتلع سحبة النظام (الرجوع/التنقل) حقّه.
/// - **كشف صلب (D-302)**: بلوغ ربع مسافة السحبة نحو اليسار (12.5
///   بكسلاً على المقياس الافتراضي 50) يكشف المضمون كاملاً — لا تعتيم
///   يتبع الإصبع فلا شفافية تعيق القراءة أبداً، والرجوع بالسحب نحو
///   اليمين ما دامت اليد لا يخفي ما كُشف، والنقرة الملسوعة ببضع
///   بكسلات لا تبلغ الربع فلا تكشف شيئاً.
/// - **نمو صاعد (D-302)**: الكشف يُرسم صاعداً من أسفل مقرّه — فوق ما
///   رُسم قبله حصراً — فلا يختفي خلف بطاقةٍ مرسومة بعده (بطاقة
///   الإفصاح وزرا الحفظ تحت بطاقة المجاميع) ولا خلف أسطر القائمة
///   التي تحت كشف السطر.
/// - **مهلة القراءة ثلاث ثوانٍ (D-302)**: رفع الإصبع أو إلغاء السحبة
///   يبقي الأرقام ثلاث ثوانٍ كاملة تتيح القراءة ثم يخفيها — فلا
///   يختفي شيء بلا مهلة بعد اليد.
/// - **مؤقّت أمان ثلاث ثوانٍ**: إن بدأ الكشف وضاع حدث الرفع (حالات
///   نادرة) أخفاه المؤقّت بنفسه فلا يبقى مكتومه مكشوفاً بلا يدين
///   عليه.
/// - **التمرير العمودي حر**: مستمع خام (Listener) خارج حلبة الإيماءات
///   لا يستهلك شيئاً — فالتمرير العمودي كامل الأهليّة لا ينافسه شيء
///   (نظير pan-y بالويب) — وإصبع واحد حصراً: الثاني لا يعكّر الأول.
///
/// نقاء العرض حصراً: لا قيد ولا تخزين ولا رقم يُولّد هنا — والمضمون
/// [reveal] يُبنى دائماً (والمخفي بتعتيم صفر خارج شجرة الدلالة
/// بExcludeSemantics فلا يعلنه قارئ الشاشة) كي يجده اختبار الواجهة
/// ويقرأ فاحص الشجرة قيمته لحظة الكشف فقط.
class SwipeReveal extends StatefulWidget {
  const SwipeReveal({
    super.key,
    required this.child,
    required this.reveal,
    this.revealKey,
    this.edgeGuard = 24.0,
    this.minDistance = 50.0,
    this.holdDuration = const Duration(seconds: 3),
  });

  /// مقرّ السحبة — عنصر الإجمالي الظاهر دائماً (إجمالي السطر أو
  /// إجمالي الفاتورة): البدء عليه حصراً فلا إيماءة على جوار غيره.
  final Widget child;

  /// المضمون المكتوم — الربح التقديري: يُبنى دائماً وبتعتيم صادق
  /// (صفر مكتوماً وكاملاً مكشوفاً — D-302 الكشف الصلب) فوق مقرّه
  /// برقاقة معتمة مقروءة.
  final Widget reveal;

  /// مفتاح شفافية المضمون — ترصّده الاختبارات فتقرأ تعتيمه صادقاً.
  final Key? revealKey;

  /// حرس الحواف: أقل مسافة بالنقطة الأولى عن حافتي الشاشة (24 بكسلاً).
  final double edgeGuard;

  /// مقياس مسافة السحبة بالبكسل (50 افتراضاً) — عتبة الكشف الصلب ربعُه
  /// (12.5 بكسلاً): ما دونها لا كشف وما فوقها كشف كامل (D-302).
  final double minDistance;

  /// مدة الإبقاء الثلاثية (ثلاث ثوانٍ افتراضاً): مهلة القراءة بعد
  /// رفع اليد وأمان ضياع حدث الرفع معاً.
  final Duration holdDuration;

  @override
  State<SwipeReveal> createState() => _SwipeRevealState();
}

class _SwipeRevealState extends State<SwipeReveal> {
  bool _revealed = false;
  double? _startDx;
  int? _activePointer;
  Timer? _holdTimer;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  /// الإخفاء: صفر التعتيم وسحب المقعد وإلغاء المؤقّت —
  /// (انقضاء المهلة أو أمان الضياع أو مسّة جديدة على المقرّ).
  void _hide() {
    _holdTimer?.cancel();
    _holdTimer = null;
    if (!_revealed && _startDx == null && _activePointer == null) return;
    setState(() {
      _revealed = false;
      _startDx = null;
      _activePointer = null;
    });
  }

  /// تسليح مؤقّت الإبقاء الثلاثي — مهلة القراءة بعد اليد وأمان ضياع
  /// الحدث معاً: يُسلّح من أول كشف ويعاد تسليحه عند كل رفع.
  void _armHold() {
    _holdTimer?.cancel();
    _holdTimer = Timer(widget.holdDuration, _hide);
  }

  void _onPointerDown(PointerDownEvent event, double screenWidth) {
    // إصبع واحد حصراً: لمسة ثانية أثناء سحبة قائمة لا تعكّرها.
    if (_activePointer != null) return;
    // حرس الحواف: البدء بعيداً عن حافتي الشاشة فلا تُبتلع سحبة النظام.
    if (event.position.dx < widget.edgeGuard ||
        event.position.dx > screenWidth - widget.edgeGuard) {
      return;
    }
    // مسّة جديدة على المقرّ تختم كشفاً سابقاً باقياً بمهلة قراءته —
    // فتُفتح سحبة جديدة نظيفة (والكشف إن شاء سحبها من جديد).
    _holdTimer?.cancel();
    _holdTimer = null;
    setState(() {
      _activePointer = event.pointer;
      _startDx = event.position.dx;
      _revealed = false;
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer) return;
    final start = _startDx;
    if (start == null) return;
    // يمين→يسار حصراً: بلوغ ربع مسافة السحبة نحو اليسار يكشف كشفاً
    // صلباً كاملاً (D-302 — لا تعتيم يتبع الإصبع فلا شفافية تعيق
    // القراءة) — وما دون الربع (النقرة الملسوعة) لا يكشف، واليمينية
    // (dx موجب) لا تكشف، والرجوع بالسحب ما دامت اليد لا يخفي ما كُشف
    // (الإخفاء بالمهلة بعد اليد حصراً).
    final dx = event.position.dx - start;
    final progress = (-dx / widget.minDistance).clamp(0.0, 1.0);
    // عتبة الكشف الربعية: ربع المسافة على المقياس (12.5 بكسلاً على
    // الافتراضي 50).
    if (progress < 0.25) return;
    if (_revealed) return;
    setState(() {
      _revealed = true;
      // مؤقّت الأمان: منذ أول ظهور للمضمون — إن ضاع حدث الرفع أخفى
      // بنفسه بعد ثلاث ثوانٍ فلا يبقى مكشوفاً بلا يدين عليه.
      _armHold();
    });
  }

  void _onPointerEnd(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    if (!_revealed) {
      _hide();
      return;
    }
    // مهلة القراءة (D-302): رفع الإصبع أو إلغاء السحبة يبقي المضمون
    // ثلاث ثوانٍ كاملة تتيح القراءة ثم يخفيه — فلا يختفي بلا مهلة
    // بعد اليد — والمؤقّت يُعاد تسليحه من لحظة الرفع.
    setState(() {
      _activePointer = null;
      _startDx = null;
    });
    _armHold();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return Listener(
      onPointerDown: (event) => _onPointerDown(event, screenWidth),
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerEnd,
      onPointerCancel: _onPointerEnd,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          // النمو الصاعد (D-302): الكشف مثبّت بأسفل المقرّ يعلو فوق ما
          // رُسم قبله — فبطاقة الإفصاح وزرا الحفظ (المرسومان بعد بطاقة
          // المجاميع) وأسطر القائمة التي تحت كشف السطر (المبنية بعده)
          // لا تحجبه أبداً.
          PositionedDirectional(
            start: 0,
            bottom: 0,
            child: IgnorePointer(
              child: ExcludeSemantics(
                // المخفي (تعتيم صفر) خارج شجرة الدلالة فلا يعلنه قارئ
                // الشاشة — والكشف وحده يُعلن.
                excluding: !_revealed,
                child: Opacity(
                  key: widget.revealKey,
                  // الكشف الصلب (D-302): كامل التعتيم بمجرد الكشف —
                  // لا تدرجاً ولا شفافية.
                  opacity: _revealed ? 1.0 : 0.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: widget.reveal,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
