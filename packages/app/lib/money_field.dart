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
        normalizeDigits,
        normalizeMinorSeparators;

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
        }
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

/// حقل مبلغ جاهز — يعمل بمنسّق [MoneyInputFormatter] بلوحة أرقام
/// تطلب الكسور فقط حين لعملته كسور.
class AmountField extends StatelessWidget {
  final TextEditingController controller;
  final int minorUnits;
  final String label;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  const AmountField({
    super.key,
    required this.controller,
    required this.minorUnits,
    required this.label,
    this.onChanged,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: TextInputType.numberWithOptions(
        decimal: minorUnits > 0,
      ),
      inputFormatters: [MoneyInputFormatter(minorUnits: minorUnits)],
      decoration: InputDecoration(labelText: label),
      onChanged: onChanged,
    );
  }
}
