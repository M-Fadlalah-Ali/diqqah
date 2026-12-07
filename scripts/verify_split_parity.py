#!/usr/bin/env python3
"""بوابة السطح العام للتقسيم (2026-12-07) — أداتان بملف واحد.

عقد بوابة التطابق بوثيقة التقسيم (17 §4-1): «أسماء وتواقيع الأعضاء
العامة لـDiqqahDatabase من الرأس قبل الدفعة وبعدها تُقارن بالتساوي
الحرفي — أي اختلاف يُسقط الدفعة». هذه الأداة هيها:

- الوضع dump: يلتقط السطح الحالي (أعضاء الصنف العامة + تصريحات
  المكتبة العلوية العامة بملف العملاق وأجزائه part) إلى ملف مرجعي.
- الوضع check: يقارن السطح الحالي بملف مرجعي — حرفياً؛ أول سطر
  مختلف أو غائب أو زائد = رفض بخروج 1 وقائمة أوجه الاختلاف.

النقاء عمداً: عدّ ساكن بالنص — نفس منطق الاستخراج قبل الدفعة وبعدها
هو الضمان (الاستخراج الحتمي يلغي ذاته عند التطابق)، والملفات المولدة
(.g.dart) مستثناة فلا يدخل المولَّد بالبوابة. أجزاء part الحالية
والمستقبلية (دفعات ب1..ب5) تُضمّ آلياً بقراءة توجيهات part الملف.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DB = ROOT / 'packages' / 'storage' / 'lib' / 'src' / 'database.dart'

CLASS_RE = re.compile(r'^class\s+DiqqahDatabase\b')


def _is_private_decl(line: str) -> bool:
    """تصريح خاص؟ — إمّا بادئة السطر باسم _ وإمّا اسم معلن بعد نمط
    الإرجاع يبدأ بـ_ (الأعضاء الصفرية البادئة تمرّ بسلة العلوية)،
    وإمّا تصريح نوع (mixin/class/extension/…) اسمه يبدأ بـ_ — عرف
    المكتبة نفسه (تطوير ب2: خلطات التقسيم الخاصة بهذا العرف)."""
    stripped = line.lstrip()
    if stripped.startswith('_'):
        return True
    m = re.match(
        r'^(?:mixin|extension|abstract\s+class|sealed\s+class|'
        r'final\s+class|base\s+class|mixin\s+class|class)\s+(_\w+)',
        stripped)
    if m:
        return True
    m = re.match(r'^(?:[\w<>?,.\[\]\s]+?\s+)?(_\w+)\s*[({;=]', stripped)
    return bool(m)


def _normalize_type_decl(stripped: str) -> str:
    """تطبيع سطر تصريح النوع إلى اسمه حصراً (class X / mixin X / …):
    عبارات extends/with/implements التنفيذية ليست واجهة عامة
    للمستورِد — فالخلطات الخاصة المسلَّمة للصنف بـwith لا يراها
    مستورِد ولا يستهلكها (تطوير ب2 — يمنع الانذار الكاذب بتغيير
    التوصيل الداخلي دون أي تغيير بالاسم أو الأعضاء)."""
    m = re.match(
        r'^(mixin|extension|abstract\s+class|sealed\s+class|'
        r'final\s+class|base\s+class|mixin\s+class|class)\s+([A-Za-z_]\w*)',
        stripped)
    if m:
        return f'{m.group(1)} {m.group(2)}'
    return stripped


def is_code_line(line: str) -> bool:
    s = line.strip()
    return bool(s) and not s.startswith('//') and not s.startswith('/*') \
        and not s.startswith('*')


def part_files(src: str):
    """ملفات part المصرّح بها بغير المولد (لا .g.dart أبداً)."""
    out = []
    for m in re.finditer(r"^part\s+'([^']+)';", src, re.M):
        p = m.group(1)
        if not p.endswith('.g.dart'):
            out.append(DB.parent / p)
    return [p for p in out if p.exists()]


def class_public_members(lines):
    """أسطر التصريح العامة (بادئة سطرتين داخل جسم الصنف) — التواقيع
    بسطرها الأول مطبّعة الفراغات."""
    start = next(i for i, l in enumerate(lines) if CLASS_RE.match(l))
    depth = 0
    members = []
    for i in range(start, len(lines)):
        depth += lines[i].count('{') - lines[i].count('}')
        if depth == 0 and i > start:
            break
        if depth == 1 and re.match(r'^  ', lines[i]) \
                and is_code_line(lines[i]) \
                and not re.match(r'^\s*[@}]', lines[i]) \
                and not _is_private_decl(lines[i]):
            members.append(re.sub(r'\s+', ' ', lines[i]).strip().rstrip(','))
    return members


def top_level_public(lines):
    """تصريحات المكتبة العلوية العامة (0 مسافة) بملف أو بجزء part —
    مع تطبيع سطر النوع إلى اسمه (بلا عبارات التوصيل الداخلية)."""
    out = []
    for l in lines:
        if re.match(r'^[A-Za-z]', l) and is_code_line(l):
            # تجاوز توجيهات المكتبة والملفات والاستيراد
            if re.match(r"^(library|import|part|export)\b", l):
                continue
            if _is_private_decl(l):
                continue
            out.append(_normalize_type_decl(re.sub(r'\s+', ' ', l).strip().rstrip(',')))
    return out


def current_surface():
    src = DB.read_text(encoding='utf-8')
    lines = src.split('\n')
    members = class_public_members(lines)
    tops = top_level_public(lines)
    for p in part_files(src):
        plines = p.read_text(encoding='utf-8').split('\n')
        tops += top_level_public(plines)
    return {
        'class_public_members': sorted(members),
        'library_top_level_public': sorted(tops),
        'counts': {
            'class_public_members': len(members),
            'library_top_level_public': len(tops),
        },
    }


def main() -> int:
    if len(sys.argv) != 3 or sys.argv[1] not in ('dump', 'check'):
        print(__doc__)
        print('الاستعمال: verify_split_parity.py dump <ملف-مرجعي.json>')
        print('           verify_split_parity.py check <ملف-مرجعي.json>')
        return 2
    mode, ref = sys.argv[1], Path(sys.argv[2])
    surface = current_surface()
    if mode == 'dump':
        ref.write_text(
            json.dumps(surface, ensure_ascii=False, indent=1, sort_keys=True),
            encoding='utf-8')
        print(f'== dump: السطح العام ملتقط إلى {ref.name} ==')
        print(f'  أعضاء الصنف العامة: {surface["counts"]["class_public_members"]}')
        print(f'  تصريحات المكتبة العلوية: '
              f'{surface["counts"]["library_top_level_public"]}')
        return 0
    baseline = json.loads(ref.read_text(encoding='utf-8'))
    diffs = []
    for key in ('class_public_members', 'library_top_level_public'):
        old = set(baseline.get(key, []))
        new = set(surface[key])
        for gone in sorted(old - new):
            diffs.append(f'غائب [{key}]: {gone[:90]}')
        for came in sorted(new - old):
            diffs.append(f'زائد [{key}]: {came[:90]}')
    if diffs:
        print('== بوابة السطح العام: رفض — السطح تغيّر ==')
        for d in diffs[:40]:
            print(f'  - {d}')
        print(f'  المجموع: {len(diffs)} اختلافاً')
        return 1
    print('== بوابة السطح العام: مطابق حرفياً ==')
    print(f'  أعضاء الصنف: {surface["counts"]["class_public_members"]} | '
          f'علوية: {surface["counts"]["library_top_level_public"]}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
