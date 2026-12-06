import 'dart:async' show Timer;

import 'package:flutter/material.dart';

/// D-299 (س275 — بجواب المالك على تجربته الحية «الربح السطري والإجمالي
/// معروض بدون أي إخفاء» ثم جلسة التصميم التي اعتمد فيها **السحب حصراً
/// دون النقر الثلاثي**، وباتجاه واحد حصراً): كاشف السحب — يلفّ عنصر
/// الإجمالي (مقرّ السحبة) ويكشف مضمونه المكتوم بسحبة واحدة من اليمين
/// إلى اليسار حصراً:
///
/// - **إيماءة واحدة**: السحب حصراً — لا نقر ثلاثي ولا ضغطة طويلة —
///   واتجاه واحد حصراً: من اليمين إلى اليسار، فاليمينية (يسار→يمين)
///   لا تكشف شيئاً (التقدم يبقى صفراً).
/// - **البدء على العنصر نفسه وبعيداً عن حافتي الشاشة**: نقطة اللمس
///   يجب أن تقع داخل مقرّ السحبة وعلى بعد [edgeGuard] بكسلاً فأكثر من
///   حافتي الشاشة معاً — فلا تُبتلع سحبة النظام (الرجوع/التنقل) حقّه.
/// - **كشف تدريجي (نمط Slide-to-Reveal)**: التقدم 0→1 على مسافة
///   [minDistance] (50 بكسلاً افتراضاً) فالمضمون يظهر بتعتيم يتبع
///   الإصبع — والرجوع بالسحب نحو اليمين يخفض التعتيم بالعدل نفسه.
/// - **رفع الإصبع يخفي فوراً**: رفع الإصبع أو إلغاء السحبة يعيد
///   التعتيم صفراً لحظة النفض — فلا يبقى شيء بعد اليد.
/// - **مؤقّت أمان ثلاث ثوانٍ**: إن بدأ الكشف وضاع حدث الرفع (حالات
///   نادرة) أخفاه المؤقّت بنفسه فلا يبقى مكتومه مكشوفاً فوق يديه.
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
    this.safetyTimeout = const Duration(seconds: 3),
  });

  /// مقرّ السحبة — عنصر الإجمالي الظاهر دائماً (إجمالي السطر أو
  /// إجمالي الفاتورة): البدء عليه حصراً فلا إيماءة على جوار غيره.
  final Widget child;

  /// المضمون المكتوم — الربح التقديري: يُبنى دائماً وبتعتيم التقدم
  /// (صفر افتراضاً) فوق بداية المقرّ برقاقة معتمة مقروءة.
  final Widget reveal;

  /// مفتاح شفافية المضمون — ترصّده الاختبارات فتقرأ تعتيمه صادقاً.
  final Key? revealKey;

  /// حرس الحواف: أقل مسافة بالنقطة الأولى عن حافتي الشاشة (24 بكسلاً).
  final double edgeGuard;

  /// مسافة السحبة الكاملة بالبكسل (50 افتراضاً) — التقدم 0→1 عليها.
  final double minDistance;

  /// مؤقّت الأمان (ثلاث ثوانٍ افتراضاً) — يخفي إن ضاع حدث الرفع.
  final Duration safetyTimeout;

  @override
  State<SwipeReveal> createState() => _SwipeRevealState();
}

class _SwipeRevealState extends State<SwipeReveal> {
  double _progress = 0;
  double? _startDx;
  int? _activePointer;
  Timer? _safetyTimer;

  @override
  void dispose() {
    _safetyTimer?.cancel();
    super.dispose();
  }

  /// الإخفاء الفوري: صفر التعتيم وسحب المقعد وإلغاء المؤقّت —
  /// لا يبقى شيء بعد اليد (رفع الإصبع أو إلغاؤه أو الأمان الثلاثي).
  void _hide() {
    _safetyTimer?.cancel();
    _safetyTimer = null;
    if (_progress == 0 && _startDx == null && _activePointer == null) return;
    setState(() {
      _progress = 0;
      _startDx = null;
      _activePointer = null;
    });
  }

  void _onPointerDown(PointerDownEvent event, double screenWidth) {
    // إصبع واحد حصراً: لمسة ثانية أثناء سحبة قائمة لا تعكّرها.
    if (_activePointer != null) return;
    // حرس الحواف: البدء بعيداً عن حافتي الشاشة فلا تُبتلع سحبة النظام.
    if (event.position.dx < widget.edgeGuard ||
        event.position.dx > screenWidth - widget.edgeGuard) {
      return;
    }
    _safetyTimer?.cancel();
    _safetyTimer = null;
    setState(() {
      _activePointer = event.pointer;
      _startDx = event.position.dx;
      _progress = 0;
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer) return;
    final start = _startDx;
    if (start == null) return;
    // يمين→يسار حصراً: التقدم بمقدار المسافة نحو اليسار على 50 بكسلاً —
    // واليمينية (dx موجب) لا ترفعه والرجوع بالسحب يخفضه بالعدل نفسه.
    final dx = event.position.dx - start;
    final progress = (-dx / widget.minDistance).clamp(0.0, 1.0);
    if (progress == _progress) return;
    setState(() {
      _progress = progress;
      // مؤقّت الأمان: منذ أول ظهور للمضمون — إن ضاع حدث الرفع أخفى
      // بنفسه بعد ثلاث ثوانٍ فلا يبقى مكشوفاً بلا يدين عليه.
      if (progress > 0 && _safetyTimer == null) {
        _safetyTimer = Timer(widget.safetyTimeout, _hide);
      }
    });
  }

  void _onPointerEnd(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    _hide();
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
          PositionedDirectional(
            start: 0,
            top: 0,
            child: IgnorePointer(
              child: ExcludeSemantics(
                // المخفي (تعتيم صفر) خارج شجرة الدلالة فلا يعلنه قارئ
                // الشاشة — والكشف وحده يُعلن.
                excluding: _progress <= 0,
                child: Opacity(
                  key: widget.revealKey,
                  opacity: _progress,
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
