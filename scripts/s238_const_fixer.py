#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س238 (D-241/1): نزع مواضع const الحاكمة عن التعبيرات التي تحوي S.

بعد صيرورة أعضاء S موصلات زمن التشغيل (getters) لا ثوابت ترجمة، كسرت
مواضع const التي تحويها (الحاصرة بالمحلل: ~357) — والمصلح يزيل كلمة
const الحاكمة عن كل تعبير يحوي S. داخل نطاقه بماسح أقواس متوازن
يتخطى السلاسل النصية والتعليقات، ويثبت قاعدة الثوابت المعرفة بعضو
S (static const String x = S.y → static String get x => S.y). نزع
const هنا تغيير ترجمة لا دلالة (§79/D-241/1) — والعبارات الخالية من
S لا تُمس."""
import io
import re
import sys

FILES = [
    "lib/reports_screen.dart",
    "lib/settings/backup_section.dart",
    "lib/invoices_screen.dart",
    "lib/settings/identity_section.dart",
    "lib/settings/display_section.dart",
    "lib/settings/operations_section.dart",
    "lib/settings/sales_section.dart",
    "lib/boxes_screen.dart",
    "lib/bank_recon_screen.dart",
    "lib/device_gate_screen.dart",
    "lib/settings/security_section.dart",
    "lib/splash_screen.dart",
    "lib/settings_screen.dart",
]

S_REF = re.compile(r"\bS\.[A-Za-z_]\w*")
# ثابت معرف بعضو S — يصير موصلاً (قاعدة الثوابت الحاكمة ذاتها).
CONST_DECL = re.compile(
    r"static const String (\w+) = (S\.[A-Za-z_]\w*);")


def strip_governing_consts(src):
    """يزيل const الحاكمة عن التعبيرات التي تحوي S. — ماسح متوازن."""
    out = []
    i, n = 0, len(src)
    changed = 0
    while i < n:
        # تعليقات وسلاسل تُنقل حرفياً
        if src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j < 0 else j
            out.append(src[i:j])
            i = j
            continue
        if src[i] in "'\"":
            j = i + 1
            while j < n:
                if src[j] == "\\":
                    j += 2
                    continue
                if src[j] == src[i]:
                    break
                # استيفاء ${...}: يقفز لتوازن القوس الحاصر بعمق بسيط
                # (استيفاء بسلاسل متداخلة نادر هنا — والكاشف الحاسم
                # للمواضع هو إعادة التحليل بعد التنظيف).
                if src.startswith("${", j):
                    depth = 0
                    k = j + 1
                    while k < n:
                        if src[k] == "{":
                            depth += 1
                        elif src[k] == "}":
                            depth -= 1
                            if depth == 0:
                                break
                        k += 1
                    j = k
                    continue
                j += 1
            j = min(j + 1, n)
            out.append(src[i:j])
            i = j
            continue
        if (src.startswith("const", i)
                and (i == 0 or not (src[i - 1].isalnum() or src[i - 1] in "_$"))
                and (i + 5 >= n or not (src[i + 5].isalnum() or src[i + 5] in "_$"))):
            # مدى التعبير: المعترض التالي بعد الفراغات
            k = i + 5
            while k < n and src[k] in " \t\r\n":
                k += 1
            if k < n and (src[k] in "([{"
                          or src[k].isalpha() or src[k] == "_"):
                end = extent_end(src, k)
                extent = src[i:end]
                if S_REF.search(extent):
                    # نزع const الحاكمة — التعبير يبقى كما هو.
                    out.append("")
                    out.append(src[i + 5:end])
                    i = end
                    changed += 1
                    continue
            out.append("const")
            i += 5
            continue
        out.append(src[i])
        i += 1
    return "".join(out), changed


def extent_end(src, k):
    """نهاية التعبير الأولي الذي يبدأ عند k: معرف/استدعاء متوازن أو
    قوس حاصر متوازن — مع تخطي السلاسل والتعليقات داخل المدى."""
    n = len(src)
    i = k
    if src[i] in "([{":
        return balanced_end(src, i)
    # معرف (قد يكون مركباً A.b.c) فاستدعاء اختياري بأقواس متوازنة،
    # فمحددات لاحقة بسيطة (لا حاجة لأبعد من الاستدعاء الأول هنا).
    while i < n and (src[i].isalnum() or src[i] in "_$."):
        i += 1
    if i < n and src[i] == "(":
        return balanced_end(src, i)
    return i


def balanced_end(src, i):
    """نهاية القوس المتوازن الذي يفتتح عند i — بتخطي السلاسل."""
    n = len(src)
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    while i < n:
        c = src[i]
        if c in "'\"":
            j = i + 1
            while j < n:
                if src[j] == "\\":
                    j += 2
                    continue
                if src[j] == c:
                    break
                if src.startswith("${", j):
                    depth = 0
                    k = j + 1
                    while k < n:
                        if src[k] == "{":
                            depth += 1
                        elif src[k] == "}":
                            depth -= 1
                            if depth == 0:
                                break
                        k += 1
                    j = k
                    continue
                j += 1
            i = min(j + 1, n)
            continue
        if src.startswith("//", i):
            j = src.find("\n", i)
            i = n if j < 0 else j
            continue
        if c in "([{":
            stack.append(c)
        elif c in ")]}":
            if stack and stack[-1] == pairs[c]:
                stack.pop()
                if not stack:
                    return i + 1
            else:
                return i + 1
        i += 1
    return n


APP = "packages/app/"


def main():
    total = 0
    decls = 0
    for p in FILES:
        src = io.open(APP + p, encoding="utf-8").read()
        # القاعدة الثانية: الثوابت المعرفة بعضو S تصير موصلات.
        new = CONST_DECL.sub(r"static String get \1 => \2;", src)
        decls += len(CONST_DECL.findall(src))
        new, changed = strip_governing_consts(new)
        if new != src:
            io.open(APP + p, "w", encoding="utf-8").write(new)
        total += changed
        print("%-42s نُزعت %3d موضعاً" % (p, changed))
    print("المجموع: %d موضع const حاكم + %d ثابت تعريف صار موصلاً"
          % (total, decls))


if __name__ == "__main__":
    main()
