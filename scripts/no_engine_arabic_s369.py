#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""حارس عربية المحرك — س369 (الموجة المجمّعة، نقطة اللغة 3).

عقد النقطة: المحرك (المجال والتخزين) يخرج مسودات مهيكلة (أكواداً
وبياناً) والشل وحده يحمل ألسنة العرض الثنائية بمفاتيح l10n — فلا
يجوز أن يدخل المحركَ نصٌّ عربيٌّ جديدٌ يُرى أو يُخزَّن لساناً.

النطاقان:
  - packages/domain/lib — المحرك النقي (F-010: بلا Flutter).
  - packages/storage/lib — طبقة التخزين وحدودها.

المعذورون بياناتٍ لا ألساناً (كعذر الواجهة نفسه بس239 — البيانات
تولَّد آلياً أو تُبذر أعمالاً فلا تُهاجى ولا تنمو بيد شيفرة):
  - money/iso4217_catalog.dart: كتالوج العملات المولَّد (nameAr/nameEn
    بلسان CLDR) — توليد آلي بscripts/gen_iso4217_catalog.py فلا تحرير
    يدوياً عليه أصلاً.

خط الأساس المجمّد (scripts/engine_arabic_baseline_s369.json): عدّ
النصوص العربية المضمنة لكل ملف لحظة س369 — العودة للنمو فوقه جولة
حمراء (بوابة لا تفشل ليست بوابات)، والنزول تحته قفزٌ يُقفل بتحديث
الخط بذات الدفعة فلا يرتد. رسائل الاستثناءات القائمة عربيةً هي
الدَّين الموثق بالخط — تُسدد دفعة دفعات (نقطة 7 «الرسائل الودية»
ومن بعدها) ولا تنمو أبداً.

الحارس يقرأ بالمحلل الحرفي ذاته من س232 (توازن الأقواس واستيفاءات
Dart المتشعبة) — لا نسخة مبسطة له.
"""
import io
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from s232_extract_strings import Lexer, has_arabic

ROOTS = [
    os.path.join("packages", "domain", "lib"),
    os.path.join("packages", "storage", "lib"),
]

# المعذورون بيانات مولَّدة لا ألسان واجهة (التوثيق برأس الوحدة) —
# المفاتيح نسبةً لجذر الحزمة (lib/src/...) بعرف أسفل الحارس.
DATA_EXEMPT = {
    "domain/lib/src/money/iso4217_catalog.dart",
}

BASELINE_PATH = os.path.join(
    os.path.dirname(os.path.abspath(__file__)),
    "engine_arabic_baseline_s369.json")


def count_arabic_literals(src):
    """عدّ النصوص العربية المضمنة (المحتوى الحرفي حصراً — لا تعليقات)."""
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


def main():
    baseline = json.load(io.open(BASELINE_PATH, encoding="utf-8")) \
        if os.path.exists(BASELINE_PATH) else {}
    problems = []
    total = 0
    files_with_debt = 0
    seen = 0
    for root in ROOTS:
        pkg = os.path.basename(os.path.dirname(root))  # domain | storage
        for r, dirs, files in os.walk(root):
            for f in sorted(files):
                if not f.endswith(".dart"):
                    continue
                path = os.path.join(r, f)
                # المفتاح باسم الحزمة (domain|storage) فلا تصادم بين
                # ملفين باسم واحد بين الحزم (درس التشغيل الأول).
                rel = os.path.relpath(path, "packages")
                rel = rel.replace(os.sep, "/")
                seen += 1
                if rel in DATA_EXEMPT:
                    continue
                src = io.open(path, encoding="utf-8").read()
                n = count_arabic_literals(src)
                if not n:
                    continue
                total += n
                files_with_debt += 1
                cap = baseline.get(rel)
                if cap is None:
                    problems.append(
                        "%s: %d نصاً عربياً بم файл جديد خارج خط الأساس — "
                        "المحرك مسودات مهيكلة واللسان للشل (س369)" % (rel, n))
                elif n > cap:
                    problems.append(
                        "%s: %d نصاً عربياً فوق خط الأساس %d — لا نمو "
                        "لعربية المحرك (س369)" % (rel, n, cap))
    if problems:
        print("حارس عربية المحرك (س369): أحمر — %d:" % len(problems))
        for p in problems:
            print("  -", p)
        sys.exit(1)
    print("حارس عربية المحرك (س369): CLEAN — لا نمو فوق الخط "
          "(الدَّين القائم مجمَّد بـ%d نصاً في %d ملفاً، والمعذور بيانات: "
          "%s، والملفات المفحوصة %d) — الرحيل ينزل بالخط بذات الدفعة"
          % (total, files_with_debt,
             "، ".join(sorted(DATA_EXEMPT)), seen))


if __name__ == "__main__":
    main()
