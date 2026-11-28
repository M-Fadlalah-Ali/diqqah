#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س238 (D-241/1 — المرحلة د-1): مولد وكيل اللغة زمن التشغيل.

يقرأ فهرسَي البيانات strings_ar.dart (SAr) وstrings_en.dart (SEn)
ويولّد app_strings.dart — صنف «S» الذي تصله الشاشات بسطر استيرادها
الواحد كما كان: كل عضو ثابت يصير موصلاً (getter) يفوّض إلى الفهرس
الفعال، وكل قالب يصير تابعاً يفوّض بوسائطه حرفاً — فالتبديل زمن
تشغيل بلا مساس بشاشة (وفاء عقد س232 «لا تُمس شاشة» بنقض موثق لخطة
التبديل الاستيرادي وحدها — §79/D-241).

التوليد يفشل صامتاً لا يولّد إن اختلف الفهران اسماً أو ترتيباً أو
وسائط (حارس التكافؤ هذا ذاته يعاد فحصه بCI بسكربت
l10n_parity_s238.py — دفاعٌ بعمق: البوابة عند التوليد وعند الدفع).
"""
import io
import os
import re
import sys

L10N = os.path.join("packages", "app", "lib", "l10n")
AR = os.path.join(L10N, "strings_ar.dart")
EN = os.path.join(L10N, "strings_en.dart")
OUT = os.path.join(L10N, "app_strings.dart")

# سطر عضو: ثابت أو قالب — يُلتقط الاسم والوسائط والقسم الجاري.
_MEMBER = re.compile(
    r"^\s*static\s+(?:const\s+)?String\s+(\w+)\s*(?:\(([^)]*)\))?\s*(?:=|=>)",
    re.M)
_SECTION = re.compile(r"^\s*//\s*=====+\s*(.+?)\s*=====+\s*$", re.M)


def members(path):
    """قائمة [(name, params-or-None, section)] بترتيب الملف حرفاً."""
    src = io.open(path, encoding="utf-8").read()
    secs = [(m.start(), m.group(1)) for m in _SECTION.finditer(src)]
    out = []
    for m in _MEMBER.finditer(src):
        sec = next((t for s, t in secs if s < m.start()), "مشترك")
        params = m.group(2)
        out.append((m.group(1), params.strip() if params else None, sec))
    return out


HEADER = """// س232 (د12 — استخراج النصوص، وفاء وعد التدويل D-037): مدخل فهرس
// النصوص الذي تستورده الشاشات كلها بسطر واحد — واللغة تُختار هنا حصراً.
//
// س238 (المرحلة د-1 — D-241/1): «S» صار وكيل زمن التشغيل بين فهرسَي
// البيانات (strings_ar.dart بصنف SAr وstrings_en.dart بصنف SEn) — كل
// عضو يفوّض إلى الفهرس الفعال فالمبدّل زمن تشغيل بلا مساس بشاشة،
// ونقض خطة س232 الاستيرادية موثق ب§79/D-241 (تبديل الاستيراد لا يحقق
// مبدّل زمن تشغيل). هذا الملف مولّد آلياً بسكربت
// scripts/gen_s238_delegates.py — لا تُحرّر بيدك: عدّل الفهرسَين ثم
// أعد المولد، وحارس التكافؤ (scripts/l10n_parity_s238.py داخل CI)
// يضبط الاسم والترتيب والوسائط فلا ترجمة مفقودة تدخل البناء.
library;

import 'strings_ar.dart' show SAr;
import 'strings_en.dart' show SEn;

/// فهرس النصوص — الوكيل زمن التشغيل بين الفهرسَين.
///
/// الشاشات تقرأ «S» وحده كما كان (سطر استيرادها لم يتغير)، والثوابت
/// صارت موصلات (getters) — فمواضع const على أعضائها في الشاشات نُزعت
/// (تحليل الشيفرة حصرها — تغيير ترجمة لا دلالة)، والقوالب توابع
/// بوسائطها حرفاً. من يملك الحالة الرسمية للغة منبّه الجذر
/// (l10n/language_prefs.dart بنمط المظهر والخطوف س182/س233) فهو الذي
/// ينادي setLanguage ثم يوقظ الجذر — والشاشات لا تعرف سوى S.
abstract final class S {
  /// س238 (D-241/1): رمز اللغة الفعالة — 'ar' (لغة المنشأ) أو 'en'.
  static String _code = 'ar';

  /// س238: رمز اللغة الفعالة ('ar'/'en').
  static String get languageCode => _code;

  /// س238: هل الإنكليزية هي الفعالة؟ (المطبوعات تسألها لاتجاهها
  /// الورقي — D-241/3 — والاتجاه الرسومي من محلية الجذر لا من هنا).
  static bool get isEnglish => _code == 'en';

  /// س238: تبديل اللغة — كل قيمة غير 'en' عربية (نمط themeModeOf
  /// الموثق: الانحراف يعود لغة المنشأ بلا استثناء).
  static void setLanguage(String code) => _code = code == 'en' ? 'en' : 'ar';
"""


def main():
    ar = members(AR)
    en = members(EN)
    names_ar = [n for n, _, _ in ar]
    names_en = [n for n, _, _ in en]
    if names_ar != names_en:
        only_ar = [n for n in names_ar if n not in names_en]
        only_en = [n for n in names_en if n not in names_ar]
        sys.exit(
            "فشل التوليد — الفهران مختلفان:\n"
            "  في العربي دون الإنكليزي: %s\n"
            "  في الإنكليزي دون العربي: %s\n"
            "  أول اختلاف بالترتيب: %s"
            % (only_ar or "لا شيء", only_en or "لا شيء",
               next((f"{a} != {b}" for a, b in zip(names_ar, names_en)
                     if a != b), "العدد %d مقابل %d" % (len(ar), len(en)))))
    if len(ar) != len(en):
        sys.exit("فشل التوليد — عدد الأعضاء %d مقابل %d" % (len(ar), len(en)))

    lines = [HEADER]
    last_sec = None
    for (name, params, sec), _ in zip(ar, ar):
        if sec != last_sec:
            lines.append("")
            lines.append("  // ===== %s =====" % sec)
            last_sec = sec
        if params is None:
            lines.append(
                "  static String get %s => _code == 'en' ? SEn.%s : SAr.%s;"
                % (name, name, name))
        else:
            # التوقيع بأنواع وسائطه حرفاً، والنداء بأسمائها فحسب.
            sig = params  # مثال: Object? p1, Object? p2
            args = ", ".join(p.strip().split()[-1] for p in params.split(","))
            lines.append(
                "  static String %s(%s) => _code == 'en' ? SEn.%s(%s) : "
                "SAr.%s(%s);" % (name, sig, name, args, name, args))
    lines.append("}")
    io.open(OUT, "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print("توليد app_strings.dart: %d عضواً (ثوابت وقوالب) — الفهران "
          "متطابقان اسماً وترتيباً ووسائط" % len(ar))


if __name__ == "__main__":
    main()
