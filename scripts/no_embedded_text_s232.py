#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""حارس النصوص المضمنة — من س232 إلى تعميم س239.

س232 (د12): بدأ بالشاشات الثلاث الكبرى صفراً وخط أساس مجمّد لغيرها.
س238 (د-1 — D-241/3): بوابة الجهاز رابعة قائمة الصفر.
س239 (د-2 — D-242/1): **التعميم الشامل** — كل ملف packages/app/lib
صفر نصوص عربية مضمنة حتماً (كل نص ظاهر للمستخدم من فهرس l10n بلغة
العرض عبر الوكيل «S») — والمعذورون بيانات لا نصوص واجهة حصراً:

  - l10n/ (الفهارس الثلاثة: strings_ar وstrings_en والوكيل المولد)
  - calendar_prefs.dart: قوائم أسماء الأشهر (شامية/دولية/إنجليزية)
    بيانات تقويمية معذورة (D-242/1) — والفهرسة توصلها بلغة العرض
  - tafqit.dart وtafqit_en.dart: كلمات التفقيط وصيغ العملات بيانات
    محركين مفروزين للغتين (D-242/3) — كل عمل بشاشة لا يجوز فيها
    نص مضمن، وهذان بيتا البيانات لا شاشات.

البوابة لا تفشل ليست بوابات: أي عربي مضمن بغير المعذورين = جولة
حمراء بصوت عالٍ.
"""
import io
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
# س239: المحلل الحرفي الموثوق ذاته من س232 (توازن الأقواس واستيفاءات
# Dart المتشعبة) — لا نسخة مبسطة لهذا الحارس.
from s232_extract_strings import Lexer, has_arabic

APP_LIB = os.path.join("packages", "app", "lib")
ARABIC = re.compile(
    r"[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]")


def count_arabic(src):
    """عدّ النصوص العربية المضمنة بكل الأعماق (المحتوى الحرفي حصراً)."""
    sink = []

    def walk(toks):
        for t in toks:
            if has_arabic(t):
                sink.append(t)
            for p in t.parts:
                if p[0] == "interp":
                    walk(p[2])

    walk(Lexer(src).parse())
    return len(sink)


# المعذورون بيانات لا نصوص واجهة (التوثيق برأس الوحدة).
DATA_EXEMPT = {
    "calendar_prefs.dart",
    "tafqit.dart",
    "tafqit_en.dart",
}


def main():
    problems = []
    seen = 0
    zero_files = 0
    for root, dirs, files in os.walk(APP_LIB):
        dirs[:] = [d for d in dirs if d != "l10n"]
        for f in sorted(files):
            if not f.endswith(".dart"):
                continue
            rel = os.path.relpath(os.path.join(root, f), APP_LIB)
            rel = rel.replace(os.sep, "/")
            seen += 1
            if rel in DATA_EXEMPT:
                continue
            src = io.open(os.path.join(root, f),
                          encoding="utf-8").read()
            n = count_arabic(src)
            if n:
                zero_files += 1
                problems.append(
                    "%s: %d نصاً عربياً مضمناً — صفر حتماً بفهرس l10n"
                    % (rel, n))
    if problems:
        print("حارس النصوص (س239 المعمم): أحمر — %d ملفاً:" % len(problems))
        for p in problems:
            print("  -", p)
        sys.exit(1)
    print("حارس النصوص (س239 المعمم): CLEAN — كل ملفات lib صفراً"
          " (%d ملفاً — المعذورون بيانات: %s)"
          % (seen, "، ".join(sorted(DATA_EXEMPT))))


if __name__ == "__main__":
    main()
