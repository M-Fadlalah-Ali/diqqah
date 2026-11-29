#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س239 (د-2 — D-242/1): إلحاق أعضاء المسح بفهرسَي البيانات SAr وSEn
دفعة واحدة — يقرأ s239_key_map.py (قالب → (اسم، ترجمة)) ويلحق قسماً
واحداً بأسفل كل فهرس بنفس الأسماء والترتيب (عقد التكافؤ حرفاً — حارس
l10n_parity_s238.py يضبطهما بعده) — القيم العربية من مفتاح القالب
والإنجليزية من ترجمته، والوسائط {N} → ${pN} بنمط س232 ذاته."""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "scripts"))
import s232_extract_strings as base  # esc + القواعد الحرفية ذاتها

from s239_key_map import KEY_MAP

AR = os.path.join(ROOT, "packages", "app", "lib", "l10n", "strings_ar.dart")
EN = os.path.join(ROOT, "packages", "app", "lib", "l10n", "strings_en.dart")


def member_src(name, value):
    """سطر/سطور عضو واحد بالقيمة المعطاة (قالب معياري → Dart)."""
    params = []
    m = 1
    while ("{%d}" % m) in value:
        params.append(m)
        m += 1
    if params:
        sig = ", ".join("Object? p%d" % p for p in params)
        val = re.sub(r"\{(\d+)\}",
                     lambda mm: "${p%s}" % mm.group(1), base.esc(value))
        return "  static String %s(%s) => '%s';" % (name, sig, val)
    return "  static const String %s = '%s';" % (name, base.esc(value))


def append_section(path, title, values, tag):
    src = io.open(path, encoding="utf-8").read()
    # القسم التراكمي: كل قسم س239 سابق (بعلامته أيّاً كانت صيغته) يُحذف
    # ويعاد كتابته كاملاً — القيم بالخريطة التراكمية، لا مضاعفة أبداً.
    src = re.sub(r"\n  // (?:===== )+س239 \(د-2.*?(?=\n}\n?\Z)",
                 "", src, flags=re.S)
    # تخطّ الأعضاء المعرفة أصلاً خارج قسم س239 (القوالب الأصلية
    # المشتركة كس232): تُدار بأسمائها الأصلية ولا تكرر أبداً.
    pre = set(re.findall(
        r"(?:static const String|static String)\s+([A-Za-z0-9_]+)", src))
    values = [(n, v) for (n, v) in values if n not in pre]
    block = ["\n  // ===== %s =====" % tag]
    for (name, value) in values:
        block.append(member_src(name, value))
    body = "\n".join(block) + "\n"
    # الإلحاق قبل إغلاق الصنف الأخير حرفياً.
    idx = src.rstrip("\n").rfind("\n}")
    assert idx > 0, "إغلاق الصنف غير موجود ب%s" % path
    out = src[:idx] + body + src[idx:]
    io.open(path, "w", encoding="utf-8").write(out)
    print("%s: +%d عضواً بقسم «%s»" % (
        os.path.basename(path), len(values), title))


def main():
    # الترتيب = ترتيب ظهور أسماء الخريطة (إدراج بايثون مرتب).
    items = sorted(KEY_MAP.items(), key=lambda kv: kv[1][0])
    ar_vals = [(name, template) for template, (name, _en) in items]
    en_vals = [(name, en) for _t, (name, en) in items]
    tag = "س239 (د-2 — D-242/1): مسح شاشات المرحلة — الطلبات فما بعدها"
    append_section(AR, tag, ar_vals, tag)
    append_section(EN, tag, en_vals, tag)


if __name__ == "__main__":
    main()
