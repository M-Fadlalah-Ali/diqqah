#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س239 (د-2): نزع «const» عن كل تعبير يحوي وكيل الفهرس «S.» — درس س238
الموثق (الموصلات ليست ثوابت) بنزع آلي قوسي متوازن: عند كل كلمة const
يتتبع تعبيرها حتى إغلاقه متخطياً النصوص والتعليقات، فإن حمل «S.» نُزعت
كلمتها — يعالج الملفات المعطاة ويطبع ما نُزع."""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB = os.path.join(ROOT, "packages", "app", "lib")

CONST = re.compile(r"\bconst\b")
OPEN = "([{"


def expression_end(src, i):
    """نهاية التعبير الذي يبدأ عند i: إغلاق متوازن متخطياً النصوص
    والتعليقات (الرمز الأول قد يكون معرفاً/قوساً فتُقاس من أول قوس)."""
    depth = 0
    started = False
    n = len(src)
    while i < n:
        c = src[i]
        if c == "/" and src[i + 1:i + 2] == "/":
            j = src.find("\n", i)
            i = n if j < 0 else j + 1
            continue
        if c == "/" and src[i + 1:i + 2] == "*":
            j = src.find("*/", i)
            i = n if j < 0 else j + 2
            continue
        if c in "'\"":
            q = c
            triple = src.startswith(q * 3, i)
            delim = q * 3 if triple else q
            i += len(delim)
            while i < n:
                if src[i] == "\\" and not triple:
                    i += 2
                    continue
                if src.startswith(delim, i):
                    i += len(delim)
                    break
                if not triple and src[i] == "\n":
                    break
                i += 1
            continue
        if c in OPEN:
            depth += 1
            started = True
            i += 1
            continue
        if c in ")]}":
            depth -= 1
            i += 1
            if started and depth == 0:
                return i
            continue
        if started and depth == 0 and (c in ",;" or src[i:i + 2] == "\n\n"):
            return i
        i += 1
    return n


def deconst_file(path):
    src = io.open(path, encoding="utf-8").read()
    matches = list(CONST.finditer(src))
    removed = []
    # عكسي كي لا تُزاح المواضع قبل معالجتها.
    for m in reversed(matches):
        start = m.end()
        j = start
        while j < len(src) and src[j] in " \t\n":
            j += 1
        end = expression_end(src, j)
        body = src[j:end]
        if "S." in body and re.search(r"\bS\.", body):
            # نزع الكلمة فقط — الاستبدال بمسافة يحفظ فواصل الأسطر.
            src = src[:m.start()] + "     " + src[m.end():]
            removed.append(src.count("\n", 0, m.start()) + 1)
    if removed:
        io.open(path, "w", encoding="utf-8").write(src)
    return len(removed), sorted(set(removed))[:6]


def main():
    for fname in sys.argv[1:]:
        path = os.path.join(LIB, fname)
        n, lines = deconst_file(path)
        print("%s: نُزعت %d مواضع const (أسطر مثل %s)"
              % (fname, n, lines))


if __name__ == "__main__":
    main()
