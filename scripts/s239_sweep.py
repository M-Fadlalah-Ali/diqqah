#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س239 (د-2 — D-242/1): تعميم مسح س232 على بقية ملفات lib — يستورد
محلل س232 وأدواته حرفاً (المحلل الحرفي + تجميع المجاورات + القالب
المعياري) ويعمل على قائمة ملفات من سطر الأوامر:

  python3 scripts/s239_sweep.py dump   f1.dart f2.dart ...
  python3 scripts/s239_sweep.py apply  f1.dart ...   (بالخريطة s239_key_map.py)
  python3 scripts/s239_sweep.py check  f1.dart ...

apply هنا يكتفي بإعادة كتابة الشاشات (استبدال → S.key) — أعضاء الفهرس
تُلحق بفهرسَي البيانات بسكربت s239_catalog.py الذي يعرف كيف يضيف قسماً
جديداً بأسفل SAr وSEn دفعة واحدة (خريطة س239 تحمل الاسم والترجمة)."""
import io
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import s232_extract_strings as base

ROOT = base.ROOT
LIB = base.LIB
KEY_MAP_PATH = os.path.join(ROOT, "scripts", "s239_key_map.py")


def load_key_map():
    sys.path.insert(0, os.path.dirname(KEY_MAP_PATH))
    mod = __import__("s239_key_map")
    km = {}
    inv = {}
    for t, entry in mod.KEY_MAP.items():
        key, en = entry
        if not base.IDENT.match(key):
            sys.exit("ERR: مفتاح غير صالح: %r" % key)
        if key in inv:
            sys.exit("ERR: مفتاح مكرر: %s" % key)
        if sorted(re.findall(r"\{(\d+)\}", t)) != sorted(
                re.findall(r"\{(\d+)\}", en)):
            sys.exit("ERR: ترجمة بوسائط لا تطابق: %s" % key)
        inv[key] = t
        km[t] = key
    return mod, km


def files_from_argv():
    fs = sys.argv[2:]
    if not fs:
        sys.exit("الاستعمال: s239_sweep.py dump|apply|check <ملفات...>")
    bad = [f for f in fs
           if not os.path.exists(os.path.join(LIB, f))]
    if bad:
        sys.exit("ERR: ملفات غير موجودة: %s" % bad)
    return fs


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    fs = files_from_argv()
    if mode == "dump":
        uniq = {}
        order = []
        for fname in fs:
            _, runs = base.collect(fname)
            for run in runs:
                t = base.run_template(run)
                if t not in uniq:
                    uniq[t] = {"n": 0, "params": base.run_param_count(run),
                               "files": set()}
                    order.append(t)
                uniq[t]["n"] += 1
                uniq[t]["files"].add(fname)
        print("القوالب الفريدة: %d — المواضع: %d" % (
            len(order), sum(uniq[t]["n"] for t in order)))
        for k, t in enumerate(order, 1):
            m = uniq[t]
            fl = "+".join(x[:2] for x in sorted(m["files"]))
            print("[%d] (%s|p%d|%d) %s" % (
                k, fl, m["params"], m["n"],
                t.replace("\n", "\\n")))
    elif mode == "apply":
        mod, km = load_key_map()
        base.KEY_MAP = km
        for fname in fs:
            src, toks, runs = base.collect_top(fname)
            new = base.transform_region(src, toks)
            new = base.add_import(new, fname)
            io.open(os.path.join(LIB, fname), "w",
                    encoding="utf-8").write(new)
            print("%s: استُبدلت %d موضعاً علوياً" % (fname, len(runs)))
    elif mode == "check":
        problems = 0
        used = set()
        for fname in fs:
            src, runs = base.collect(fname)
            if runs:
                problems += 1
                print("%s: بقيت %d مواضع!" % (fname, len(runs)))
                for r in runs[:3]:
                    print("  مثال: %r" % base.run_template(r)[:60])
            stripped = base.re.sub(
                r"/\*.*?\*/", "",
                base.re.sub(r"//[^\n]*", "", src), flags=base.re.S)
            for k in base.SREF.findall(stripped):
                used.add(k)
            try:
                base.Lexer(src).parse()
            except SyntaxError as e:
                problems += 1
                print("%s: كسر نحوي: %s" % (fname, e))
        cat_ar = io.open(os.path.join(LIB, "l10n", "strings_ar.dart"),
                         encoding="utf-8").read()
        cat_s = io.open(os.path.join(LIB, "l10n", "app_strings.dart"),
                        encoding="utf-8").read()
        defined = set(base.re.findall(
            r"\b(?:static const String|static String)"
            r"\s+([A-Za-z][A-Za-z0-9]*)\b", cat_ar)) | set(
            base.re.findall(r"\bstatic\s+(?:String|void|bool)"
                            r"(?:\s+get)?\s+([A-Za-z][A-Za-z0-9]*)\b",
                            cat_s))
        missing = used - defined
        if missing:
            problems += 1
            print("مفاتيح مستعملة غير معرفة: %s" % sorted(missing))
        print("CHECK: %s" % ("CLEAN" if problems == 0
                             else "علل: %d" % problems))
        sys.exit(0 if problems == 0 else 1)
    else:
        sys.exit("الأنماط: dump | apply | check")


if __name__ == "__main__":
    main()
