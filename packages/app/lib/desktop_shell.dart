import 'package:flutter/material.dart';

import 'adaptive.dart';

/// شل سطح المكتب المزدوج (D-255 — docs/20 §5 — الموجة 5 س299 بإذن
/// المالك «تمام تابع التنفيذ» الممدد لإذن «ابدأ التنفيذ» بس282): نافذة
/// سطح المكتب عمودان — قائمة رئيسية (Master) للسجلات ببطاقاتها
/// المزدوجة وشرائطها، ولوحة تفاصيل (Detail) للسجل المختار بنوده
/// وأفعاله — الاختيار من القائمة يفتح التفاصيل في اللوحة لا بشاشة
/// منبثقة، والتوسيط يسقط لأن العرض الواسع يُستثمر عمودين لا يُحصر
/// عموداً (نص القرار حرفاً).
///
/// **حد الشل = حد م06 ذاته (800 — س205) بلا حدّ مبتدع**: «لا سلوكان
/// للحدين» معكوساً بأمانة — عند الحد وأدنه (الجوال وساحة الاختبار
/// الافتراضية 800×600) البنية القائمة كما هي حرفاً فلا موضع مختبر
/// يتحرك، وفوقه يظهر العمودان — واختبارات الشل الجديدة تقيس العمودين
/// فوق الحد بعرف س209 (قياس `tester.view` بدقة 1.0 بنمط _bigView
/// الموثق batch27/28/30).
///
/// **التدرج لا انقلاب** (عرف «لا هدم للبنية قبل بديلها»): الشل يهجر
/// الشاشةَ الشاشةَ بأمر المالك بعرف الإيقاع (docs/18 §1.5) — أول
/// شاشتين مهاجرتين الفواتير ثم الطلبات (أكبر السجلات أثراً)، وم06
/// يبقى حكماً للشاشات غير المهاجرة حتى هجرتها، والجوال لا يمسه شيء
/// (لكل حده بنيته — docs/20 §5 بند 4).
///
/// **القرار الهندسي الفرعي المعروض مع الدفعة (عرف وثيقة 17 §6-4)**:
/// لوحة التفاصيل نافذةٌ صغيرة — المحتوى المضمّن (شاشة التفاصيل
/// القائمة بعينها بلا تعديل حرف) يُقيَّد بقياس اللوحة عبر MediaQuery
/// فحساب هوامش م06 التكيفية يجري داخل قياس اللوحة لا على نافذة الشل
/// كلها: فالقائمة الرئيسية تملأ عمودها بهامشها الأساسي (التوسيط
/// سقط عنها بنص القرار)، ولوحة التفاصيل تعامل شاشتها المضمّنة
/// معاملة نافذة قائمة بذاتها (فم06 يبقى قانونها المحلي — قانون
/// القراءة لا يُهدم بل يُعاد توطينه).

/// حد شل سطح المكتب — حد م06 نفسه (س205) لا حدّ مبتدع.
const double kDiqqahDesktopShellBreakpoint = kDiqqahAdaptiveMaxWidth;

/// هل الشل المزدوج قائم لهذا السياق؟ فوق الحد فقط — وعنده وأدنه
/// البنية القائمة القائمة (الجوال وساحة الاختبار الافتراضية).
bool diqqahDesktopShellActive(BuildContext context) =>
    MediaQuery.sizeOf(context).width > kDiqqahDesktopShellBreakpoint;

/// شل سطح المكتب المزدوج: العمود الأول القائمة الرئيسية (Master)
/// والعمود الثاني لوحة التفاصيل (Detail) بفاصل رأسي رفيع بينهما —
/// وعند الحد وأدنه يمرر القائمة وحدها بلا أي غلاف إضافي (سلوك الضيّق
/// القائم حرفاً).
class DiqqahDesktopShell extends StatelessWidget {
  /// عمود القائمة الرئيسية — بطاقات السجلات المزدوجة وشرائطها.
  final Widget master;

  /// عمود لوحة التفاصيل — شاشة تفاصيل السجل المختار أو بديل الفراغ
  /// قبل أول اختيار.
  final Widget detail;

  /// موازنة الأعمدة — القائمة 2 واللوحة 3: أسطر السجل المختار
  /// وجماعاته تستهلك العرض الأوفر فلوحة التفاصيل أوسع.
  final int masterFlex;
  final int detailFlex;

  const DiqqahDesktopShell({
    super.key,
    required this.master,
    required this.detail,
    this.masterFlex = 2,
    this.detailFlex = 3,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // عند الحد وأدنه: القائمة وحدها كما كانت حرفاً — بلا غلاف إضافي
    // (درس م06 ذاته: التوسيط عرضٌ فوق البنية لا بنية جديدة).
    if (width <= kDiqqahDesktopShellBreakpoint) return master;
    return Row(
      // الاتجاه منطقي (م18): العمود الأول يبدأ جهة البداية فالقائمة
      // الرئيسية بموضعها القرائي الصحيح بالعربية (اليمين) وتتمه لوحة
      // التفاصيل — بلا تثبيت اتجاه حرفي بأي موضع (قانون س210 بند 6).
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: masterFlex, child: master),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(
          flex: detailFlex,
          // لوحة التفاصيل نافذةً صغيرة — القرار الفرعي أعلاه.
          child: _DetailPanelScope(child: detail),
        ),
      ],
    );
  }
}

/// حصر لوحة التفاصيل: قياس اللوحة يُقيّد به MediaQueryُ المحتوى
/// المضمّن (نسخةً فوق بنيته لا تعديلاً فيها) — فحساب م06 التكيفي
/// (الهوامش والتوسيط) يجري داخل قياس اللوحة لا على نافذة الشل كلها،
/// فشاشة التفاصيل القائمة تعمل في اللوحة عملها في نافذة قائمة بذاتها.
class _DetailPanelScope extends StatelessWidget {
  final Widget child;

  const _DetailPanelScope({required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      final data = MediaQuery.of(context);
      // قيدٌ محدود فقط — والهويةُ الممحاة لا معنى لها (فلا MediaQuery
      // زائف بلا داعٍ).
      if (!size.isFinite || size == data.size) return child;
      return MediaQuery(data: data.copyWith(size: size), child: child);
    });
  }
}
