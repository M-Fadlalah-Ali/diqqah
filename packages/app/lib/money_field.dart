/// م-0 (OQ-7) — المرحلة الأولى: بيت المبالغ الموحد (طبقة الواجهة).
///
/// المنطق الخالص (العرض والقراءة والتوحيدهن) في حزمة المجال
/// (money_text.dart — F-010 بلا Flutter)، وهنا طبقة الإدخال الحي
/// فوقه فقط: المنسّق الذي يعرف خانات عملته، والحقل الجاهز، وتعيين
/// المخزون بنص إدخال.
///
/// الجذر الذي يُصلح: الإدخال القائم كان يمسح الفاصلة العشرية صامتاً
/// (CR-2) فتعذّر إدخال كسر. المنسّق هنا يقبل الكسر حتى خانات عملته
/// (الصفر عملة بلا كسور فلا فاصلة أصلاً) ويحفظ المؤشر بعدد الأحرف
/// المعنوية قبله.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show
        formatMoneyMinor,
        groupMinorDigits,
        kMoneyWholeDigitsMax,
        normalizeDigits,
        normalizeMinorSeparators;

import 'l10n/app_strings.dart';

/// منسّق الإدخال الحي للمبالغ — يعرف عدد خانات عملته.
///
/// القواعد: أرقام وفاصلة عشرية واحدة (تُوحَّد إليها العربية ٫ و،)
/// وفواصل آلاف تُعاد بناؤها؛ الكسر لا يتجاوز [minorUnits]؛ العملة
/// بلا كسور (0) لا تقبل فاصلة أصلاً؛ الفراغ يبقى فراغاً؛ غير
/// الأرقام يُمسح (لصق شاذ)؛ المؤشر يُحفظ بعدد الأحرف المعنوية قبله.
///
/// قرار التصميم: **لا حشو** للكسر أثناء الكتابة — يُعرض كما كتبه
/// المستخدم، ولو حُشي لامتلأت الخانات قبل أن يكتب كسره (لو صار
/// «1.» تُعرض «1.00» فتعذّر إدخال الكسر). الحشو عند العرض حصراً
/// في [formatMoneyMinor].
class MoneyInputFormatter extends TextInputFormatter {
  /// خانات العملة الصغرى — الصفر عملة بلا كسور.
  final int minorUnits;

  const MoneyInputFormatter({required this.minorUnits});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final src = normalizeMinorSeparators(normalizeDigits(newValue.text));
    final buf = StringBuffer();
    var dotSeen = false;
    var fracDigits = 0;
    // عملة بلا كسور: ما بعد الفاصلة يسقط كله (كسر بلا قيمة).
    var dropAfterDot = false;
    // س468: عدد خانات الصحيح المقبولة (قيد القراءة — راجع الحلقة).
    var wholeCount = 0;
    for (var i = 0; i < src.length; i++) {
      final cu = src.codeUnitAt(i);
      if (cu == 0x2E) {
        // نقطة: واحدة فقط، وعملة بلا كسور لا تقبلها ولا ما بعدها.
        if (minorUnits <= 0) {
          dropAfterDot = true;
          continue;
        }
        if (dotSeen) continue;
        dotSeen = true;
        buf.write('.');
      } else if (cu >= 0x30 && cu <= 0x39) {
        if (dropAfterDot) continue;
        if (dotSeen) {
          if (fracDigits >= minorUnits) continue;
          fracDigits++;
        } else if (wholeCount >= 18) {
          // س468: قيد أمان القراءة — 18 خانة صحيحة آخر ما يقرأه العدد
          // الكبير بأمان (فوقه يُبنى النص ولا يُقرأ) — والحقل يرفع
          // رسالته المسمّاة من الخانة السادسة عشرة (سقف الكتابة 999
          // تريليون بكلمة المالك).
          continue;
        }
        wholeCount++;
        buf.writeCharCode(cu);
      }
      // الفاصلة اللاتينية وما عدا الأرقام يُتجاهل: الفواصل تُبنى.
    }

    // الفراغ يبقى فراغاً لا «0» (عقد «بلا سعر بعد» القائم).
    if (buf.isEmpty) {
      return const TextEditingValue(
          text: '', selection: TextSelection.collapsed(offset: 0));
    }
    // فصل الجزأين وإعادة التجميع مع تشذيب الأصفار القيادية.
    var out = buf.toString();
    final dot = out.indexOf('.');
    final wholeDigits = dot < 0 ? out : out.substring(0, dot);
    final frac = dot < 0 ? '' : out.substring(dot);
    final trimmed = _trimLeadingZeros(wholeDigits);
    out = dot < 0
        ? groupMinorDigits(int.parse(trimmed.isEmpty ? '0' : trimmed))
        : '${groupMinorDigits(int.parse(trimmed.isEmpty ? '0' : trimmed))}$frac';

    // المؤشر: عدد الأحرف المعنوية (أرقام + النقطة العشرية) قبله في
    // النص الجديد، يُعاد وضعه بعد نفس العدد في النص المنسق.
    var meaningfulBefore = 0;
    final rawOffset = newValue.selection.baseOffset;
    final limit = rawOffset < 0
        ? 0
        : (rawOffset > src.length ? src.length : rawOffset);
    for (var i = 0; i < limit; i++) {
      final cu = src.codeUnitAt(i);
      if ((cu >= 0x30 && cu <= 0x39) || cu == 0x2E) meaningfulBefore++;
    }
    var offset = 0;
    var seen = 0;
    while (offset < out.length && seen < meaningfulBefore) {
      final cu = out.codeUnitAt(offset);
      if ((cu >= 0x30 && cu <= 0x39) || cu == 0x2E) seen++;
      offset++;
    }
    return TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  static String _trimLeadingZeros(String digits) {
    var i = 0;
    while (i < digits.length - 1 && digits[i] == '0') {
      i++;
    }
    return digits.substring(i);
  }
}

/// تعيين مبلغ مخزّن في متحكم حقل بنص إدخال منسّق.
///
/// الصفر يفرّغ الحقل وفاءً بعقد «بلا سعر بعد» القائم (س6)، والمؤشر
/// يوضع بعد آخر خانة.
void setAmountMinor(
    TextEditingController controller, int minor, int minorUnits) {
  final text = minor == 0 ? '' : formatMoneyMinor(minor, minorUnits);
  controller.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}

/// حقل المبلغ الموحّد (س468 — عقد الوثيقة 25): ما يُستبدل به كل خامٍ
/// بجرد الوثيقة 24. خصائصه: لوحة أرقام عشرية مضمونة، تنسيق حي
/// وتطبيع فوري (ب3) وتنقية بلا سالب، سقف الكتابة 999 تريليون
/// (15 خانة صحيحة) برسالة مسمّاة عند تجاوزه، خانات الكسر من عملة
/// سياقه (يمررها عدداً لا هوية عملة — الحقل أعمى عنها)، وتظليل
/// المحتوى كله عند التركيز فالكتابة تستبدل القيمة — والنقرة الثانية
/// داخل الحقل المركّز تضع المؤشر لتصحيح خانة واحدة (الأمران معاً
/// بموافقة المالك — لا أحد منهما بديلاً عن الآخر).
class AmountField extends StatefulWidget {
  final TextEditingController controller;
  final int minorUnits;

  /// التسمية المختصرة — أو [decoration] كاملة لمن يريد لاحقة أو مفتاحاً
  /// (س469: التعامل التبادلي مع أي حقل مال قائم).
  final String? label;
  final InputDecoration? decoration;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final bool? enabled;

  const AmountField({
    super.key,
    required this.controller,
    required this.minorUnits,
    this.label,
    this.decoration,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.enabled,
  });

  @override
  State<AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<AmountField> {
  FocusNode? _ownNode;
  String? _capError;

  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_handleFocus);
  }

  @override
  void dispose() {
    _node.removeListener(_handleFocus);
    _ownNode?.dispose();
    super.dispose();
  }

  /// التظليل عند التركيز (س468): أول دخول للحقل يظلل قيمته كلها
  /// فالكتابة الجديدة تستبدلها فوراً — والنقرة الثانية داخله تضع
  /// المؤشر بموضع الإصبع (سلوك الحقل القائم بعد التركيز). التظليل
  /// يُنفَّذ بعد إطار النقرة ذاته: معالجة النقرة تضع مؤشرها أولاً
  /// ثم يظلل المستمع فوقه فلا يقتضبان.
  void _handleFocus() {
    if (!_node.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_node.hasFocus) return;
      final text = widget.controller.text;
      widget.controller.value = TextEditingValue(
        text: text,
        selection: TextSelection(
          baseOffset: 0,
          extentOffset: text.length,
          isDirectional: false,
        ),
      );
    });
  }

  /// سقف الكتابة: خانات الصحيح من نص الحقل (الفواصل عرضٌ لا خانات).
  int _wholeDigitsOf(String text) {
    final dot = text.indexOf('.');
    final whole = dot < 0 ? text : text.substring(0, dot);
    var count = 0;
    for (var i = 0; i < whole.length; i++) {
      final cu = whole.codeUnitAt(i);
      if (cu >= 0x30 && cu <= 0x39) count++;
    }
    return count;
  }

  void _handleChanged(String text) {
    setState(() {
      _capError =
          _wholeDigitsOf(text) > kMoneyWholeDigitsMax ? S.moneyFieldCapError : null;
    });
    widget.onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: _node,
      enabled: widget.enabled,
      keyboardType: TextInputType.numberWithOptions(
        decimal: widget.minorUnits > 0,
      ),
      inputFormatters: [MoneyInputFormatter(minorUnits: widget.minorUnits)],
      decoration: (widget.decoration ??
              InputDecoration(labelText: widget.label))
          .copyWith(errorText: _capError),
      onChanged: _handleChanged,
      onSubmitted: widget.onSubmitted,
    );
  }
}
