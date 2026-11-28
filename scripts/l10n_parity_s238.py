#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س238 (المرحلة د-1 — D-241/4): حارس تكافؤ الفهرسين بCI.

يعمّم حارس النصوص (س232) من «الشاشات الثلاث صفراً والبقية سقف» إلى
بوابة تكافؤ اللغتين: فهرسا البيانات (strings_ar بصنف SAr وstrings_en
بصنف SEn) متطابقان اسماً وترتيباً ووسائط قوالبها حرفاً، ووكيل
app_strings.dart يفوّض كل عضو منهما بلا نقص ولا زيادة — فلا ترجمة
مفقودة ولا عضو يُيمم تدخل البناء (الدفع بغير هذا يفشل: بوابة لا
تفشل ليست بوابات — عرف السجل).

(المولد scripts/gen_s238_delegates.py يفحص التكافؤ ذاته وقت التوليد
عند المطور — وهذا الحارس يعيد الفحص على الشجرة المدفوعة: دفاع
بعمق، فالتوليد المحلي لا يضمن ما دُفع.)
"""
import io
import os
import re
import sys

L10N = os.path.join("packages", "app", "lib", "l10n")
AR = os.path.join(L10N, "strings_ar.dart")
EN = os.path.join(L10N, "strings_en.dart")
DELEGATES = os.path.join(L10N, "app_strings.dart")

_MEMBER = re.compile(
    r"^\s*static\s+(?:const\s+)?String\s+(\w+)\s*(?:\(([^)]*)\))?\s*(?:=|=>)",
    re.M)
_DELEGATE_GET = re.compile(
    r"^\s*static String get (\w+) => _code == 'en' \? SEn\.\w+ : SAr\.\w+;",
    re.M)
_DELEGATE_FN = re.compile(
    r"^\s*static String (\w+)\(([^)]*)\) => _code == 'en' \? "
    r"SEn\.\w+\(([^)]*)\) : SAr\.\w+\(([^)]*)\);",
    re.M)


def members(path):
    src = io.open(path, encoding="utf-8").read()
    return [(m.group(1), m.group(2)) for m in _MEMBER.finditer(src)]


def main():
    ar = members(AR)
    en = members(EN)
    problems = []

    if ar != en:
        ar_names = [n for n, _ in ar]
        en_names = [n for n, _ in en]
        for n in ar_names:
            if n not in en_names:
                problems.append("عضو بالعربي بلا ترجمة إنكليزية: %s" % n)
        for n in en_names:
            if n not in ar_names:
                problems.append("عضو بالإنكليزي بلا أصل عربي: %s" % n)
        if len(ar) != len(en):
            problems.append("عدد الأعضاء %d مقابل %d" % (len(ar), len(en)))
        else:
            for (a_name, a_params), (e_name, e_params) in zip(ar, en):
                if a_name == e_name and (a_params or "") != (e_params or ""):
                    problems.append(
                        "وسائط القالب مختلفة: %s (%s مقابل %s)"
                        % (a_name, a_params, e_params))

    src = io.open(DELEGATES, encoding="utf-8").read()
    gets = [m.group(1) for m in _DELEGATE_GET.finditer(src)]
    fns = [(m.group(1), m.group(2)) for m in _DELEGATE_FN.finditer(src)]
    data = {n: p for n, p in ar}
    for name in gets:
        if name not in data:
            problems.append("وكيل بلا عضو بيانات: %s" % name)
    fn_names = {n for n, _ in fns}
    get_names = set(gets)
    for name, params in ar:
        if params:
            if name not in fn_names:
                problems.append("قالب بلا وكيل دالة: %s" % name)
        elif name not in get_names:
            problems.append("ثابت بلا وكيل موصل: %s" % name)
    for name in fn_names & get_names:
        problems.append("عضو له وكيلان (موصل ودالة): %s" % name)
    for name in fn_names - {n for n, _ in ar}:
        problems.append("وكيل دالة بلا عضو بيانات: %s" % name)

    if problems:
        print("حارس التكافؤ (س238): فشل — %d مشكلة" % len(problems))
        for t in problems:
            print("  ✗ " + t)
        sys.exit(1)
    print("حارس التكافؤ (س238): CLEAN — الفهران متطابقان (%d عضواً) "
          "وكل وكيل يفوّض عضوه" % len(ar))


if __name__ == "__main__":
    main()
