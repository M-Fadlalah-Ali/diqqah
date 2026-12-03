/// منتقي التاريخ الموحد (س182 — م02 من تقرير فحص الواجهات وفق M3،
/// بأمر المالك الحرفي «اعتمد منتقي التاريخ في الأماكن التي فيها إدخال
/// للتاريخ»).
///
/// العقد (بديل م02 الدلالي حرفاً):
/// - **منتقي المادة الثالثة مع الإبقاء على الكتابة اليدوية خياراً
///   ثانياً** — الحقل نصي كما كان (صيغة YYYY-MM-DD) وزر تقويم طرفي
///   يفتح showDatePicker واملأ الحقل بالتاريخ المختار.
/// - المنتقي بلسان الجهاز العربي تلقائياً — وراثة locale من الجذر
///   (س-135/D-129) بلا إعداد هنا.
/// - القيمة الحالية إن صلحت تفتح المنتقي عليها (initialDate) وإلا
///   فاليوم — فلا يبدأ المستخدم من سنة بعيدة بلا سبب.
/// - المدى المعقول 2000..2100 — أوسع من كل سنة مالية يعرفها البرنامج.
/// - بلا مساس بمنطق المدقق حرفاً: الحقل يُملأ كأن المستخدم كتب بنفسه
///   فكل فحوص الصيغة القائمة باقية كما هي (حد م02: تحسين طبقة
///   الإدخال دون لمس منطق المدقق).
library;

import 'dart:async' show Timer;

import 'package:flutter/material.dart';

import 'calendar_prefs.dart';
import 'l10n/app_strings.dart';

/// يفتح منتقي التاريخ ويكتب الاختيار بالمتحكم بصيغة YYYY-MM-DD —
/// والإلغاء لا يمس ما في الحقل شيئاً.
Future<void> pickDateIntoController(
    BuildContext context, TextEditingController controller) async {
  final initial = DateTime.tryParse(controller.text.trim());
  final picked = await showDatePicker(
    context: context,
    initialDate: initial ?? DateTime.now(),
    firstDate: DateTime(2000),
    lastDate: DateTime(2100, 12, 31),
  );
  if (picked != null) {
    controller.text = picked.toIso8601String().substring(0, 10);
    // مؤشر الكتابة لآخر الحقل — فالامتداد اليدوي يكمل من نهايته.
    controller.selection =
        TextSelection.collapsed(offset: controller.text.length);
  }
}

/// زر التقويم الطرفي لحقل التاريخ — أيقونة بتلميح واضح تفتح المنتقي.
Widget calendarPickerSuffix(
    BuildContext context, TextEditingController controller) {
  return IconButton(
    tooltip: S.datePickerTitle,
    icon: const Icon(Icons.edit_calendar_outlined),
    onPressed: () => pickDateIntoController(context, controller),
  );
}

/// اختصارات المدى (س204 — بقيةُ م02 من تقرير فحص الواجهات وفق M3
/// بعد منتقي التاريخ المنفذ س182 — بأمر المالك «ابدأ الدفعة الثانية
/// من m3»): رقائق مدى سريع بجانب أزواج حقلي «من/إلى».
///
/// العقد (بديل البند الدلالي حرفاً):
/// - أربعة اختصارات بلسان المستخدم: «اليوم» و«هذا الشهر» و«الشهر
///   الماضي» و«هذا العام» — تواريخها من اليوم المرجعي بدالة نقية
///   تُختبر بلا قاعدة ولا قنوات (نمط اختبار س182).
/// - الملء بصيغة YYYY-MM-DD ذاتها التي يكتبها المنتقي (س182) فكل
///   فحوص صيغة الحقول القائمة تعمل كما هي.
/// - الملء بصيغة YYYY-MM-DD ذاتها التي يكتبها المنتقي (س182) فكل
///   فحوص صيغة الحقول القائمة تعمل كما هي — (س235: عقد الرقائق
///   «الملء بلا تحميل» عُفّي بالتطبيق الفوري بقرار المالك — الشاشات
///   الثلاث على شريط DiqqahInstantRangeBar الموحد والدوال النقية
///   باقية تخدمه).
enum DiqqahRangePreset {
  today,

  /// D-247 (س242 — قرار المالك الخماسي): «أمس» يوماً كاملاً — والتسمية
  /// المعتمدة في كل الواجهة (كان «العام السابق» انحرافاً فنُسخ).
  yesterday,

  /// D-247: «آخر ٧ أيام» شاملاً اليوم — سبعة أيام تنتهي باليوم.
  last7Days,

  thisMonth,
  lastMonth,
  thisYear,

  /// س234 (D-234 — المرحلة ب/2 من خارطة الطريق الخماسية): السنة
  /// السابقة كاملة — أولها إلى آخرها (سنة «كانون الأول» السابق).
  /// الاختصار الخامس لأزرار التاريخ الجديدة بسجل الفواتير حصراً —
  /// ورقائق DiqqahRangeShortcuts القائمة بشاشاتها الأربع كما هي
  /// (بند مسح الشاشات الأخرى: بلا تعديل بكلمة المالك).
  previousYear,
}

/// تواريخ الاختصار نقيةً — زوج (من، إلى) بصيغة ISO القصيرة، واليوم
/// المرجعي قابل للحقن للاختبار فلا زمن خفٍ في القراءة.
(String, String) diqqahRangeShortcutDates(
  DiqqahRangePreset preset, {
  DateTime? today,
}) {
  final now = today ?? DateTime.now();
  String day(DateTime x) =>
      DateTime(x.year, x.month, x.day).toIso8601String().substring(0, 10);
  switch (preset) {
    case DiqqahRangePreset.today:
      return (day(now), day(now));
    case DiqqahRangePreset.yesterday:
      // D-247: أمس يوماً كاملاً — من أوله إلى آخره.
      final y = now.subtract(const Duration(days: 1));
      return (day(y), day(y));
    case DiqqahRangePreset.last7Days:
      // D-247: آخر ٧ أيام شاملة اليوم — سبعة أيام تنتهي باليوم
      // (فالعد إلى الوراء ستة أيام من اليوم).
      final first = now.subtract(const Duration(days: 6));
      return (day(first), day(now));
    case DiqqahRangePreset.thisMonth:
      return (day(DateTime(now.year, now.month, 1)), day(now));
    case DiqqahRangePreset.lastMonth:
      // آخر يوم من الشهر الماضي = أول هذا الشهر ناقص يوماً — فلا
      // حساب أطوال شهور يدوي ولا كسر عند فبراير والسنين الكبيسة.
      final first = DateTime(now.year, now.month, 1);
      final lastOfPrev = first.subtract(const Duration(days: 1));
      return (
        day(DateTime(lastOfPrev.year, lastOfPrev.month, 1)),
        day(lastOfPrev),
      );
    case DiqqahRangePreset.thisYear:
      return (day(DateTime(now.year, 1, 1)), day(now));
    case DiqqahRangePreset.previousYear:
      // س234: السنة السابقة كاملة — أولها إلى آخرها (وآخرها كانون
      // الأول السابق بعينه، فالشهر السابق دائماً مفعّل بحده الصحيح
      // ولو كانت السنة الحالية جديدة).
      return (
        day(DateTime(now.year - 1, 1, 1)),
        day(DateTime(now.year - 1, 12, 31)),
      );
  }
}

/// س234 (D-234 — المرحلة ب/2): السطر الفعلي الصغير فوق زر اختصار التاريخ
/// — بلا سنة قرب الشهرين (اليوم بيومه واسم شهره، والشهران باسم شهرهما
/// حصراً بأسماء الأشهر المختارة من خيار D-231) وسنوات الزوج الأخير
/// بأرقامها وحدها («سنة كانون الأول السابق وحده») — نقية تُختبر بلا
/// قنوات (نمط س204 عينه)، واليوم المرجعي قابل للحقن. (نُقلت من سجل
/// الفواتير بس235 لتوحيد النمط على الشاشات كلها — عقد واحد مصدر واحد.)
String diqqahPresetSmallLine(
  DiqqahRangePreset preset, {
  DateTime? today,
  DiqqahMonthNames? names,
}) {
  final now = today ?? DateTime.now();
  switch (preset) {
    case DiqqahRangePreset.today:
      return '${now.day} ${diqqahMonthName(now.month, names: names)}';
    case DiqqahRangePreset.yesterday:
      // D-247: سطر أمس الصغير — يوم أمس واسم شهره.
      final y = now.subtract(const Duration(days: 1));
      return '${y.day} ${diqqahMonthName(y.month, names: names)}';
    case DiqqahRangePreset.last7Days:
      // D-247: سطر آخر ٧ أيام الصغير — من يوم البداية إلى اليوم.
      final first = now.subtract(const Duration(days: 6));
      return '${first.day}–${now.day}';
    case DiqqahRangePreset.thisMonth:
      return diqqahMonthName(now.month, names: names);
    case DiqqahRangePreset.lastMonth:
      // آخر يوم من الشهر الماضي — قوس السنة سالك فالشهر السابق مفعّل
      // دائماً ولو كانت السنة جديدة (يناير: كانون الأول السابق).
      final first = DateTime(now.year, now.month, 1);
      final lastOfPrev = first.subtract(const Duration(days: 1));
      return diqqahMonthName(lastOfPrev.month, names: names);
    case DiqqahRangePreset.thisYear:
      return '${now.year}';
    case DiqqahRangePreset.previousYear:
      return '${now.year - 1}';
  }
}

/// س235 (بكلمة المالك «احذف زر العرض وطبق النمط الجديد لتوحيد تجربة
/// المستخدم»): شريط المدى الفوري الموحد — أزرار التاريخ الخمسة بسطر
/// واحد بسطرها الفعلي الصغير وتلوين المختار (عقد D-234/2 من سجل
/// الفواتير س234) فوق حقلي من/إلى، **بلا زر عرض** (عقد D-234/3):
/// الاختيار يطبق لحظته، والمكتوب ديبونس قصير (نصف ثانية بعد آخر حرف)
/// بحرس الزوج (كلاهما فارغان أو كلاهما تاريخان — فالناقص أو الفاسد
/// انتظار كتابة لا تطبيق ولا وميض أخطاء بكل حرف — عرف D-077 بثوب
/// التطبيق الفوري بقرار المالك)، والتحرير اليدوي يفرغ التلوين،
/// والتمرير الأفقي عند الضيق حصراً.
///
/// العقد: الشاشة تملك المتحكمين وتزوّد [onReload] فيُستدعى عند كل
/// تطبيق (اختيار جاهز أو ديبونس زوج صالح) — و[clear] يفرّغ الحقلين
/// والتلوين بلا تحميل (لمسح الفلاتر الشامل) — والديبونس يُلغى عند
/// الخروج فلا استطالة بعد الموت.
class DiqqahInstantRangeBar extends StatefulWidget {
  final TextEditingController from;
  final TextEditingController to;
  final VoidCallback onReload;

  /// س242 (D-247 — قانون النطاقات الست بسجلات المستندات): اختصارات
  /// الشريط — الغائب يحمل الأقاسيس الخمسة القائمة (س234/س235 بقانونها
  /// حتى جلستها)، وسجل الفواتير يمرر قائمة القانون الخمسة:
  /// اليوم/أمس/آخر ٧ أيام/هذا الشهر/الشهر السابق (و«مخصص» هما حقلا
  /// من/إلى أنفسهما — لا رقاقة سادسة).
  final List<DiqqahRangePreset>? presets;

  /// س245 (D-261 — «اليوم» الافتراض بكلمة المالك): الاختصار المختار عند
  /// الافتتاح — الشاشة تملأ الحقلين بموعدَيه قبله فيتفق الحكم والعرض
  /// من أول بناء، وnull يعني بلا اختصار مختار (بداية القوائم الكاملة
  /// القائمة) — ومسح الفلاتر يعيد المختار هنا لا الفراغ فالافتراض
  /// حكم لا زينة (السذاجة الأولى صارت «اليوم» بالسجلات التي تمرره).
  final DiqqahRangePreset? initialPreset;

  /// D-273 (س250): التلوين عند فتح ورقة القُمع — الشريط يعاد بناؤه كل
  /// فتح للورقة فلا يعرف تلوينه السابق: تمرّر الشاشة الاختصار الموافق
  /// لمداها الحالي (طابقت موعديه أو null لمدى مخصص) فيفتح الشريط
  /// بتلوينٍ صادق لما في الحقلين — وinitialPreset يبقى وحده هدف المسح
  /// (السذاجة الأولى) فلا يختلط الحكمان.
  final DiqqahRangePreset? selectedPreset;

  const DiqqahInstantRangeBar({
    super.key,
    required this.from,
    required this.to,
    required this.onReload,
    this.presets,
    this.initialPreset,
    this.selectedPreset,
  });

  @override
  DiqqahInstantRangeBarState createState() => DiqqahInstantRangeBarState();
}

/// الاختصارات الخمسة القائمة (س234/س235) — افتراض الشريط حين لا يمرر
/// موضع استخدامه قائمسته: أشرطة التقارير والسندات بقانونها القائم حتى
/// جلستها، وسجل الفواتير يمرر قائمة القانون الست (D-247).
const List<DiqqahRangePreset> _kDefaultRangePresets = [
  DiqqahRangePreset.today,
  DiqqahRangePreset.thisMonth,
  DiqqahRangePreset.lastMonth,
  DiqqahRangePreset.thisYear,
  DiqqahRangePreset.previousYear,
];

/// تسمية الاختصار بلسان المستخدم — كل اختصار بمفتاحه القائم.
String _presetLabel(DiqqahRangePreset preset) => switch (preset) {
      DiqqahRangePreset.today => S.todayPreset,
      DiqqahRangePreset.yesterday => S.yesterdayPreset,
      DiqqahRangePreset.last7Days => S.last7DaysPreset,
      DiqqahRangePreset.thisMonth => S.thisMonthPreset,
      DiqqahRangePreset.lastMonth => S.lastMonthPreset,
      DiqqahRangePreset.thisYear => S.thisYearPreset,
      DiqqahRangePreset.previousYear => S.previousYearPreset,
    };

/// مفتاح زر الاختصار — بأسمائه القائمة (snake) حرفاً.
Key _presetKey(DiqqahRangePreset preset) => ValueKey(switch (preset) {
      DiqqahRangePreset.today => 'date_preset_today',
      DiqqahRangePreset.yesterday => 'date_preset_yesterday',
      DiqqahRangePreset.last7Days => 'date_preset_last_7_days',
      DiqqahRangePreset.thisMonth => 'date_preset_this_month',
      DiqqahRangePreset.lastMonth => 'date_preset_last_month',
      DiqqahRangePreset.thisYear => 'date_preset_this_year',
      DiqqahRangePreset.previousYear => 'date_preset_previous_year',
    });

/// عام عمداً — زر «مسح الفلاتر» بالشاشات يفرّغ الشريط بمفتاحه
/// (GlobalKey) عبر [clear] فلا تكرار تحميل.
class DiqqahInstantRangeBarState extends State<DiqqahInstantRangeBar> {
  DiqqahRangePreset? _preset;
  Timer? _applyDebounce;

  /// حرس الملء الآلي — تطبيق الاختصار يملا الحقلين برمجياً فيطلق
  /// مستمعيهما؛ فالحرس يمنع الاستطالة المزدوجة.
  bool _suppressFieldListener = false;

  @override
  void initState() {
    super.initState();
    widget.from.addListener(_onRangeTyped);
    widget.to.addListener(_onRangeTyped);
    // س245 (D-261): الافتراض المختار عند الافتتاح — بلا ملء ولا
    // تحميل (الشاشة ملأت الحقلين قبله فلا ازدواج استعلام).
    // D-273 (س250): التلوين الصادق عند فتح ورقة القُمع — اختصار المدى
    // الحالي إن مرّرته الشاشة وإلا فالافتراض.
    _preset = widget.selectedPreset ?? widget.initialPreset;
  }

  @override
  void dispose() {
    _applyDebounce?.cancel();
    // س250 (D-273 — درس اختبارات الجولة): الشريط صار يُبنى ويُفكك مع
    // ورقة القُمع (كان دائماً مركباً بجسم الشاشة فلم يظهر النقص) — فمستمعه
    // على المتحكمين يُنزع عند الفك وإلا نام ميتاً يسمع الكتابة ويجدول
    // ديبونساً لا يُلغى أبداً (Timer معلق بعد الفك — درس الجولة).
    widget.from.removeListener(_onRangeTyped);
    widget.to.removeListener(_onRangeTyped);
    super.dispose();
  }

  /// تحرير المدى يدوياً — تأخير قصير ثم التحميل حين يصلح الزوجان
  /// (كلاهما فارغان بلا مدى أو كلاهما تاريخان سليمان)، والتحرير
  /// يفرغ التلوين.
  void _onRangeTyped() {
    if (_suppressFieldListener) return;
    _applyDebounce?.cancel();
    _applyDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final f = widget.from.text.trim();
      final t = widget.to.text.trim();
      final bothEmpty = f.isEmpty && t.isEmpty;
      final fDate = f.isEmpty ? null : DateTime.tryParse(f);
      final tDate = t.isEmpty ? null : DateTime.tryParse(t);
      if (!bothEmpty && (fDate == null || tDate == null)) return;
      if (_preset != null) setState(() => _preset = null);
      widget.onReload();
    });
  }

  /// تطبيق اختصار التاريخ فوراً — يملأ الحقلين ويتلون المختار ويحمل.
  void _applyPreset(DiqqahRangePreset preset) {
    _applyDebounce?.cancel();
    final (f, t) = diqqahRangeShortcutDates(preset);
    _suppressFieldListener = true;
    widget.from.text = f;
    widget.to.text = t;
    _suppressFieldListener = false;
    setState(() => _preset = preset);
    widget.onReload();
  }

  /// تفريغ الحقلين والتلوين بلا تحميل — لمسح الفلاتر الشامل بالشاشة
  /// (المسح يستدعيه ثم يفرغ ما عنده ويحمل مرة واحدة).
  void clear() {
    _applyDebounce?.cancel();
    _suppressFieldListener = true;
    // س245 (D-261): المسح يعيد السذاجة الأولى — وحيث صار الافتراض
    // «اليوم» فالفراغ ليس سذاجتها: يعيد موعدي الاختصار وتلوينه.
    if (widget.initialPreset != null) {
      final (f, t) = diqqahRangeShortcutDates(widget.initialPreset!);
      widget.from.text = f;
      widget.to.text = t;
      if (_preset != widget.initialPreset) {
        setState(() => _preset = widget.initialPreset);
      }
    } else {
      widget.from.clear();
      widget.to.clear();
      if (_preset != null) setState(() => _preset = null);
    }
    _suppressFieldListener = false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _presetButtons(),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('date_range_from_field'),
                controller: widget.from,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                    labelText: S.fromDateLabel,
                    suffixIcon: calendarPickerSuffix(context, widget.from)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                key: const ValueKey('date_range_to_field'),
                controller: widget.to,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                    labelText: S.toDateLabel,
                    suffixIcon: calendarPickerSuffix(context, widget.to)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// أزرار التاريخ بسطر واحد — فوق كل زر سطره الفعلي الصغير،
  /// والمختار معبأ بلون الثيم والبقية محددة، والتمرير الأفقي عند
  /// الضيق حصراً (نمط س234 منقول حرفاً).
  Widget _presetButtons() {
    final entries = <(DiqqahRangePreset, String, Key)>[
      for (final preset in widget.presets ?? _kDefaultRangePresets)
        (preset, _presetLabel(preset), _presetKey(preset)),
    ];
    Widget button(DiqqahRangePreset preset, String label, Key key) {
      final selected = _preset == preset;
      final buttonChild = Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            diqqahPresetSmallLine(preset),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 36,
            child: selected
                ? FilledButton(
                    key: key,
                    onPressed: () => _applyPreset(preset),
                    child: buttonChild,
                  )
                : OutlinedButton(
                    key: key,
                    onPressed: () => _applyPreset(preset),
                    child: buttonChild,
                  ),
          ),
        ],
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      // التمرير الأفقي عند الضيق حصراً — تحت 480 عرضاً تمرُّ الأزرار
      // أفقياً بعرض ثابت مريح، وفوقه صف ممتد متوازن.
      final narrow = constraints.maxWidth < 480;
      if (narrow) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                SizedBox(
                    width: 104,
                    child: button(
                        entries[i].$1, entries[i].$2, entries[i].$3)),
              ],
            ],
          ),
        );
      }
      return Row(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
                child: button(
                    entries[i].$1, entries[i].$2, entries[i].$3)),
          ],
        ],
      );
    });
  }
}
