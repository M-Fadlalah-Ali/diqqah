import 'package:flutter/material.dart';

import 'l10n/app_strings.dart';

// ═══════════════════════════════════════════════════════════════════
// س250 (D-273 — بكلمة المالك «إذن انقل الأيقونات إلى الشريط العلوي»
// وهدفه «الهدف من ذلك ضغط ما يعرض قدر الإمكان»): ورقة الفلاتر السفلية
// الموحدة لسجلات المستندات الثلاثة (الفواتير والطلبات وعروض الأسعار —
// توحيد D-257) — قُمع الشريط العلوي يفتحها فتجمع المدى بشريطه القائم
// والفلاتر رقائقَ أيقونة+لسان، **والتطبيق فوري بلا زر «تطبيق»** (عقد
// D-234 يسري داخلها كما يسري خارجها — نقلُ زر التطبيق قلبٌ لنمط قائم
// رفضناه في رأينا المعروض على الوثيقة)، والفلاتر النشطة عدّادٌ على
// القُمع لا زرٌّ ولا سطرٌ بالجسم — فالجسم للقائمة وحده لا سطر قبله،
// و«مسح الفلاتر» بالقاع عقداً واحداً موحداً بين السجلات الثلاثة،
// والأيقونتان قياسيتان (عدسة وقُمع M3 — لا ⏳ غير القياسية).
// ═══════════════════════════════════════════════════════════════════

/// خيار رقيقة بورقة الفلاتر — قيمة ولسان وأيقونة واسم مفتاح قصير
/// (رقائق أيقونة+لسان): المفتاح صريح ثابت لا اشتقاق من القيمة — فقيم
/// التعداد تُسقط أسماءها الطويلة بالمفتاح المشتق (درس جولة س250).
class DiqqahFilterChoice {
  final Object? value;
  final String label;
  final IconData icon;

  /// اسم المفتاح القصير — يصير مفتاح الرقاقة
  /// `filter_chip_<القسم>_<الاسم>`.
  final String keyName;

  const DiqqahFilterChoice({
    required this.value,
    required this.label,
    required this.icon,
    required this.keyName,
  });
}

/// قسم فلاتر بورقة القُمع — عنوان القسم ورقائقه وقيمته المختارة
/// ومعامل التطبيق: اختيار الرقيقة يطبق فوره (بلا زر تطبيق). القيم
/// Object? عمداً (نمط المنسدلات القائمة): الشاشة تصبّ القيمة بلا نوعه
/// في لامدا التطبيق لا بالقسم ذاته.
class DiqqahFilterSection {
  final String keyName;
  final String label;
  final List<DiqqahFilterChoice> choices;
  final Object? selected;
  final ValueChanged<Object?> onSelected;

  const DiqqahFilterSection({
    required this.keyName,
    required this.label,
    required this.choices,
    required this.selected,
    required this.onSelected,
  });
}

/// رقائق قسم واحد — المختار معبَّأ والبقية محددة، والنقر يطبق لحظته
/// (والنقر على المختار ذاته لا يعيد التطبيق — فالقيمة واحدة كالمذياع
/// لا تُلغى بلمسة ثانية، و«الكل» رقيقة كسواها للعودة).
class DiqqahFilterChips extends StatelessWidget {
  final DiqqahFilterSection section;

  const DiqqahFilterChips({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            section.label,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in section.choices)
                FilterChip(
                  key: ValueKey(
                      'filter_chip_${section.keyName}_${c.keyName}'),
                  avatar: Icon(c.icon, size: 18),
                  label: Text(c.label),
                  selected: section.selected == c.value,
                  onSelected: (picked) {
                    // D-273: التطبيق فوري — النقر يطبق القيمة لحظته
                    // (بلا زر تطبيق) والمختار ذاته لا يفعل شيئاً.
                    if (!picked) return;
                    section.onSelected(c.value);
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// زر القُمع بالشريط العلوي — الأيقونة القياسية (filter_alt M3) وعلى
/// كتفها عدّاد الفلاتر النشطة (Badge بمعيار M3 — رقم صغير لا زر ولا
/// سطر بالجسم): يصعد بمدى أو فلتر وينزل بالمسح الشامل.
class DiqqahFilterFunnelButton extends StatelessWidget {
  final int activeCount;
  final VoidCallback onPressed;

  const DiqqahFilterFunnelButton({
    super.key,
    required this.activeCount,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const ValueKey('archive_filter_funnel'),
      tooltip: S.filtersAction,
      onPressed: onPressed,
      icon: activeCount > 0
          ? Badge(
              key: const ValueKey('archive_filter_badge'),
              label: Text('$activeCount'),
              child: const Icon(Icons.filter_alt_outlined),
            )
          : const Icon(Icons.filter_alt_outlined),
    );
  }
}

/// فتح ورقة الفلاتر الموحدة — ورقة سفلية واحدة بالسجلات الثلاثة
/// (D-257): الترويسة عادية بلا عريض (نمط D-272 — الورقة سطور هادئة)،
/// والمدى بشريطه القائم بحاله (س235) وأقسام الفلاتر رقائق لحظية،
/// و«مسح الفلاتر» بالقاع عقداً واحداً موحداً (يمسح ويغلق فتعود
/// القائمة نظيفة بضغطة واحدة).
///
/// بنية StatefulBuilder داخلية: اختيار رقيقة يطبق بالشاشة أولاً ثم
/// يبني الورقة ذاتها فترى المختار معبأً لحظته — والأقسام تُبنى ببانٍ
/// يقرأ حالة الشاشة الحية لا بلقطة مأسورة وقت الفتح.
Future<void> showDiqqahFilterSheet({
  required BuildContext context,
  required Widget title,

  /// س318 (D-321 — د8): الشريط صار اختيارياً — أرشيفات ثانوية بلا مدى
  /// (أرصدة الذمم والتسليم) لا تُحشى شريطاً كاذباً ولا فراغاً مرئياً —
  /// الغائب يبني الورقة بأقسامها و«مسح الفلاتر» وحدها (بلا خيارات
  /// كاذبة — عرف المستند الواحد بس301 ذاته).
  Widget? rangeBar,
  required List<DiqqahFilterSection> Function() sectionsBuilder,
  required VoidCallback onClear,

  /// D-285 (س272): خانة الطرف الموحدة — حقل قابل للكتابة بتصفية فورية
  /// (اختيار الطرف بعينه من المشتبهات — سجل الفواتير حصراً الآن) —
  /// اختيار فوري كالرقائق (عقد D-273 يسري داخلها).
  Widget? partySection,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) {
        final sections = sectionsBuilder();
        return SafeArea(
          child: ConstrainedBox(
            key: const ValueKey('archive_filter_sheet'),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: title,
                ),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // س318 (D-321): المدى حيث يوجد — الشاشات بلا مدى
                        // (أرصدة الذمم والتسليم) لا تُبنى لها فقاعة فراغ.
                        if (rangeBar != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: rangeBar,
                          ),
                        // D-285: خانة الطرف الموحدة بعد المدى (إن
                        // مررتها الشاشة) — اختيار فوري كالرقائق.
                        if (partySection != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                            child: partySection,
                          ),
                        // D-273: التطبيق الفوري داخل الورقة — كل رقيقة
                        // تبلغ الشاشة فتطبق خلفها ثم تبني الورقة
                        // (فترى المختار معبأ لحظته بلا زر تطبيق).
                        for (final s in sections)
                          DiqqahFilterChips(
                            section: DiqqahFilterSection(
                              keyName: s.keyName,
                              label: s.label,
                              choices: s.choices,
                              selected: s.selected,
                              onSelected: (value) {
                                s.onSelected(value);
                                setSheetState(() {});
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: OutlinedButton.icon(
                    key: const ValueKey('filter_sheet_clear'),
                    onPressed: () {
                      onClear();
                      Navigator.of(sheetContext).pop();
                    },
                    icon: const Icon(Icons.filter_alt_off_outlined),
                    label: Text(S.clearFiltersLabel),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
