/// س491 (SG-6 — بأمر المالك «أوافق على اقتراحك للغلاف البسيط»):
/// غلاف خصوصية يظهر لحظة فقدان التركيز — فمعاينة مبدّل التطبيقات
/// (Recents) تعرض الغلاف لا الشاشة المالية تحته، واللقطات اليدوية
/// (قرار المالك D-248 «السماح بلقطة الشاشة») لا تتأثر لأنها تُؤخذ
/// والشاشة حية بتركيزها (غلافُنا يظهر عند inactive فما بعده حصراً).
///
/// الغلاف بلا نصوص (أيقونة فقط) فلا مفاتيح ترجمة ولا حاجة لسان —
/// وعنصر واحد خفيف فوق الشجرة كلها بلا مساس أي شاشة.
library;

import 'package:flutter/material.dart';

/// يلف الجذر — الغلاف يغطي كل شيء عند مغادرة التركيز.
class AppPrivacyCover extends StatefulWidget {
  final Widget child;

  const AppPrivacyCover({super.key, required this.child});

  @override
  State<AppPrivacyCover> createState() => _AppPrivacyCoverState();
}

class _AppPrivacyCoverState extends State<AppPrivacyCover> {
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onStateChange: (state) {
      // الغلاف عند فقدان التركيز فما بعده: inactive (فقد التركيز —
      // لحظة التقاط المصغرة للمبدّل) ثم hidden وpaused (الخلفية).
      // resumed = العودة الحية فيرفع الغلاف. الحالة الابتدائية
      // (اختبارات بلا دورة حياة) لا غلاف فيها.
      final covered = state != AppLifecycleState.resumed;
      if (covered != _covered) setState(() => _covered = covered);
    });
  }

  AppLifecycleListener? _listener;

  @override
  void dispose() {
    _listener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // (المحاذاة الصريحة تحصين موثق: الغلاف داخل builder لـMaterialApp
    // فالاتجاه حاضر — لكن نُبقيها غير اتجاهية فلا اعتماد على السماء.)
    return Stack(alignment: Alignment.topLeft, children: [
      widget.child,
      if (_covered)
        Positioned.fill(
          child: ColoredBox(
            key: const ValueKey('privacy_cover'),
            color: Theme.of(context).colorScheme.surface,
            child: Center(
              child: Icon(
                Icons.account_balance_outlined,
                size: 56,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
    ]);
  }
}
