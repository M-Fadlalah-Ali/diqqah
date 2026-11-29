#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س240: فحص حالة بناء b92 وجولات CI الأخيرة — التشغيلات بالمُدد،
وخطوات مهمتي البناء جارياً، والأثرتان بالبايت عند الاكتمال.
الرمز من متغير البيئة GH_TOKEN حصراً (بروتوكول D-173).
الاستخدام: GH_TOKEN=... python3 scripts/s240_build_status.py
"""
import json
import os
import sys
import urllib.request
from datetime import datetime, timezone

REPO = "M-Fadlalah-Ali/diqqah"
TOKEN = os.environ.get("GH_TOKEN") or sys.exit("GH_TOKEN مطلوب")


def api(path):
    req = urllib.request.Request(
        f"https://api.github.com/repos/{REPO}/{path}",
        headers={"Authorization": f"Bearer {TOKEN}",
                 "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req) as r:
        return json.load(r)


def dt(s):
    return datetime.fromisoformat(s.replace("Z", "+00:00")) if s else None


now = datetime.now(timezone.utc)

print("== أحدث التشغيلات ==")
for r in api("actions/runs?per_page=6")["workflow_runs"]:
    st = dt(r.get("run_started_at") or r["created_at"])
    print(f"#{r['run_number']} | {r['name']} | {r['head_sha'][:7]} | "
          f"{r['status']}/{r.get('conclusion')} | منذ الانطلاق "
          f"{(now - st).total_seconds() / 60:.0f} دقيقة")

print("\n== تاريخ «بناء الحزم» (للمقارنة) ==")
b92 = None
for b in api("actions/workflows/build.yml/runs?per_page=5")["workflow_runs"]:
    st = dt(b.get("run_started_at"))
    if b["status"] == "completed":
        dur = f"{(dt(b['updated_at']) - st).total_seconds() / 60:.0f} دقيقة"
    else:
        dur = f"جارٍ منذ {(now - st).total_seconds() / 60:.0f} دقيقة"
    print(f"#{b['run_number']} | {b['status']}/{b.get('conclusion')} | {dur}")
    if b["run_number"] == 92:
        b92 = b

if not b92:
    sys.exit("التشغيل 92 غير موجود بعد")

print(f"\n== مهمات التشغيل 92 (id {b92['id']}) ==")
for j in api(f"actions/runs/{b92['id']}/jobs")["jobs"]:
    js, jc = dt(j["started_at"]), dt(j["completed_at"])
    el = (f"{(jc - js).total_seconds() / 60:.0f} د"
          if jc else f"{(now - js).total_seconds() / 60:.0f} د+")
    print(f"{j['name']}: {j['status']}/{j.get('conclusion')} ({el})")
    for s in j["steps"]:
        ss, sc = dt(s["started_at"]), dt(s["completed_at"])
        live = s["status"] == "in_progress"
        bad = s.get("conclusion") not in ("success", "skipped", None)
        if live or bad:
            e = (f"{(sc - ss).total_seconds() / 60:.0f} د"
                 if sc else f"{(now - ss).total_seconds() / 60:.0f} د+")
            print(f"    - {s['name']}: {s['status']}/{s.get('conclusion')} ({e})")

if b92["status"] == "completed":
    print("\n== أثرتا التشغيل 92 ==")
    arts = api(f"actions/runs/{b92['id']}/artifacts")["artifacts"]
    if not arts:
        print("لا أثرات!")
    for a in arts:
        print(f"{a['name']}: {a['size_in_bytes']:,} بايت")
