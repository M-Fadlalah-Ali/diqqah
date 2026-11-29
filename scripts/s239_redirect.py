#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س239 (د-2): التوجيه الشامل للقوالب المشتركة — يفحص كل الشاشات
الممسوحة، وكل مفتاح مستعمل غير معرف بالفهرس يستخرج قيمته العربية من
سجل git (فهارس الدفعات السابقة المدفوعة) ثم يوجهه للعضو القائم بنفس
القالب من الخريطة الحالية — حارس قائم بذاته يُشغل قبل كل دفع."""
import io
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB = os.path.join(ROOT, "packages", "app", "lib")
sys.path.insert(0, os.path.join(ROOT, "scripts"))
from s239_key_map import KEY_MAP  # noqa: E402

SWEPT = [
    "orders_screen.dart", "vouchers_screen.dart", "items_screen.dart",
    "import_screen.dart", "stock_counts_screen.dart", "home_screen.dart",
    "drilldown.dart", "periods_screen.dart", "currencies_screen.dart",
    "sync_work_screen.dart", "restore_gate_screen.dart",
    "storage_manager_screen.dart", "print_copies.dart",
    "warehouses_screen.dart", "backups_catalog_screen.dart",
    "parties_screen.dart", "price_update_screen.dart",
    "roles_screen.dart", "users_screen.dart", "stock_docs_screen.dart",
    "delivery_screen.dart",
]

AR = os.path.join(LIB, "l10n", "strings_ar.dart")


def git_old_value(name):
    """القيمة العربية لعضو من آخر تعريف مدفوق له بسجل git."""
    out = subprocess.run(
        ["git", "log", "--all", "-S", "String %s = " % name,
         "--format=%H", "--", "packages/app/lib/l10n/strings_ar.dart"],
        cwd=ROOT, capture_output=True, text=True).stdout.split()
    for sha in out:
        blob = subprocess.run(
            ["git", "show", "%s:packages/app/lib/l10n/strings_ar.dart"
             % sha],
            cwd=ROOT, capture_output=True, text=True).stdout
        m = re.search(
            r"static (?:const String|String) %s(?:\(.*?\))? (=|=>) '(.*?)';"
            % re.escape(name), blob)
        if m:
            v = m.group(1)
            # فك إفلاتات التوليد (\n → سطر, \$ → $, '' → ')
            v = v.replace("\\n", "\n").replace("\\$", "$").replace(
                "\\'", "'").replace('\\\\', '\\')
            return v
    return None


def main():
    defined = set(re.findall(
        r"(?:static const String|static String)\s+([A-Za-z0-9_]+)",
        io.open(AR, encoding="utf-8").read()))
    used = {}
    for f in SWEPT:
        src = io.open(os.path.join(LIB, f), encoding="utf-8").read()
        stripped = re.sub(r"//[^\n]*", "", src)
        for k in re.findall(r"\bS\.([A-Za-z][A-Za-z0-9]*)", stripped):
            used.setdefault(k, []).append(f)
    missing = sorted(set(used) - defined)
    if not missing:
        print("التوجيه: نظيف — لا مفاتيح مفقودة")
        return
    # قيمة كل مفقود من التاريخ ثم القالب → العضو القائم
    redirect = {}
    unresolved = []
    for name in missing:
        val = git_old_value(name)
        if val is not None and val in KEY_MAP:
            cur = KEY_MAP[val][0]
            if cur != name:
                redirect[name] = cur
        else:
            unresolved.append(name)
    n = 0
    for f in SWEPT:
        p = os.path.join(LIB, f)
        s = io.open(p, encoding="utf-8").read()
        for old, new in redirect.items():
            s2, k = re.subn(r"\bS\.%s\b" % re.escape(old),
                            "S.%s" % new, s)
            n += k
            s = s2
        io.open(p, "w", encoding="utf-8").write(s)
    print("التوجيه: %d استعمالاً أُعيد توجيهها (%d مفتاحاً)"
          % (n, len(redirect)))
    for old, new in sorted(redirect.items()):
        print("  %s → %s" % (old, new))
    if unresolved:
        print("غير محلول (بلا قيمة تاريخية): %s" % unresolved)
        sys.exit(1)


if __name__ == "__main__":
    main()
