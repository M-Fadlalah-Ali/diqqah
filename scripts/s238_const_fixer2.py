#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س238 — جولة إصلاح const الثانية (تكميلية للأولى): تعريفات const
بقيم تحوي S تصير final (المحلية والحقول)، والماسح صار واعياً بالأدوية
(const Foo<int>(...)) و`const <T>[...]`، ومعرّف جهة الأرشيف يفك قيمه
إلى موصلات زمن تشغيل (قيم المعرّف ثوابت ترجمة حصراً)."""
import io
import re

FILES = [
    "lib/reports_screen.dart",
    "lib/invoices_screen.dart",
    "lib/settings/backup_section.dart",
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
APP = "packages/app/"
S_REF = re.compile(r"\bS\.[A-Za-z_]\w*")


def balanced_end(src, i):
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
                    d = 0
                    k = j + 1
                    while k < n:
                        if src[k] == "{":
                            d += 1
                        elif src[k] == "}":
                            d -= 1
                            if d == 0:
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
        if c in "([{<":
            stack.append(c)
        elif c in ")]}>":
            # القوس القافل يقفل فاتحه المتناظر فقط.
            opener = {"(": ")", "[": "]", "{": "}"}.get(c)
            if opener and stack and stack[-1] == pairs[c]:
                stack.pop()
                if not stack:
                    return i + 1
            elif c == ">" and stack and stack[-1] == "<":
                stack.pop()
                if not stack:
                    return i + 1
            else:
                return i + 1
        i += 1
    return n


def extent_end(src, k):
    """نهاية التعبير الأولي عند k — بوعي الأدوية (Foo<int>(..))."""
    n = len(src)
    i = k
    if src[i] == "<":
        return balanced_end(src, i)
    if src[i] in "([{":
        return balanced_end(src, i)
    while i < n and (src[i].isalnum() or src[i] in "_$."):
        i += 1
    # أدوية النوع: <...> متوازنة (قد تتداخل).
    if i < n and src[i] == "<":
        j = balanced_end(src, i)
        i = j
    if i < n and src[i] == "(":
        return balanced_end(src, i)
    return i


def strip_governing_consts(src):
    out = []
    i, n = 0, len(src)
    changed = 0
    while i < n:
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
                if src.startswith("${", j):
                    d = 0
                    k = j + 1
                    while k < n:
                        if src[k] == "{":
                            d += 1
                        elif src[k] == "}":
                            d -= 1
                            if d == 0:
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
                and (i + 5 >= n
                     or not (src[i + 5].isalnum() or src[i + 5] in "_$"))):
            k = i + 5
            while k < n and src[k] in " \t\r\n":
                k += 1
            if k < n and (src[k] in "([{<" or src[k].isalpha() or src[k] == "_"):
                end = extent_end(src, k)
                if S_REF.search(src[i:end]):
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


# تعريف const بقيمة تحوي S: (static )? const TYPE NAME = VALUE; → final
DECL = re.compile(r"\b(const)\s+([A-Za-z_][\w.<>, ]*)=\s*", re.M)


def fix_declarations(src):
    """const X = [S..]; → final X = [S..]; — القيمة حتى ; متوازنة."""
    out = []
    i, n = 0, len(src)
    changed = 0
    while i < n:
        # السلاسل والتعليقات لا تُفحص (الوثائق تذكر const كثيراً).
        if src[i] in "'\"":
            j = i + 1
            while j < n:
                if src[j] == "\\":
                    j += 2
                    continue
                if src[j] == src[i]:
                    break
                j += 1
            j = min(j + 1, n)
            out.append(src[i:j])
            i = j
            continue
        if src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j < 0 else j
            out.append(src[i:j])
            i = j
            continue
        m = DECL.match(src, i)
        if m:
            j = m.end()
            k = j
            depth = 0
            while k < n:
                c = src[k]
                if c in "'\"":
                    k += 1
                    while k < n:
                        if src[k] == "\\":
                            k += 2
                            continue
                        if src[k] == c:
                            break
                        k += 1
                    k += 1
                    continue
                if c in "([{":
                    depth += 1
                elif c in ")]}":
                    depth -= 1
                elif c == ";" and depth == 0:
                    break
                k += 1
            if S_REF.search(src[j:k]):
                out.append("final ")
                out.append(src[m.end(1):k])
                i = k
                changed += 1
                continue
        out.append(src[i])
        i += 1
    return "".join(out), changed


def main():
    # معرّف جهة الأرشيف: قيم بثوابت ترجمة لا تجوز مع S — تفك إلى
    # موصلات زمن تشغيل (الاسم واللسان يُحلّان وقت القراءة عبر S).
    p = APP + "lib/invoices_screen.dart"
    s = io.open(p, encoding="utf-8").read()
    old = """enum InvoiceArchiveSide {
  sales(S.salesLabel, S.salesAndReturns),
  purchases(S.purchasesLabel, S.purchasesAndReturns);

  /// اسم الجهة بلسان البلاطة — عنوان الشاشة به.
  final String title;

  /// لسان الجهة بورقة الإدخال.
  final String laneLabel;

  const InvoiceArchiveSide(this.title, this.laneLabel);
}"""
    new = """enum InvoiceArchiveSide {
  sales,
  purchases;

  /// س238 (المرحلة د-1): قيم المعرّف ثوابت ترجمة حصراً فلا تحمل S —
  /// الاسم واللسان يُحلّان وقت القراءة عبر الوكيل فيتبعان اللغة
  /// الفعالة (نقض موثق لثابت الترجمة — §79/D-241/1).

  /// اسم الجهة بلسان البلاطة — عنوان الشاشة به.
  String get title => switch (this) {
        sales => S.salesLabel,
        purchases => S.purchasesLabel,
      };

  /// لسان الجهة بورقة الإدخال.
  String get laneLabel => switch (this) {
        sales => S.salesAndReturns,
        purchases => S.purchasesAndReturns,
      };
}"""
    assert old in s, "معرّف جهة الأرشيف لم يُطابق"
    s = s.replace(old, new, 1)
    io.open(p, "w", encoding="utf-8").write(s)
    print("معرّف جهة الأرشيف: فُكّت قيمه إلى موصلات")

    total = 0
    decl_total = 0
    for p in FILES:
        src = io.open(APP + p, encoding="utf-8").read()
        src, d = fix_declarations(src)
        src, c = strip_governing_consts(src)
        io.open(APP + p, "w", encoding="utf-8").write(src)
        total += c
        decl_total += d
    print("الجولة الثانية: %d تعريفاً صارت final و%d موضع const نُزع"
          % (decl_total, total))


if __name__ == "__main__":
    main()
