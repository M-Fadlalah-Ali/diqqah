#!/usr/bin/env python3
"""بوابة السطح العام للتقسيم (2026-12-07) — أداتان بملف واحد.

عقد بوابة التطابق بوثيقة التقسيم (17 §4-1): «أسماء وتواقيع الأعضاء
العامة لـDiqqahDatabase من الرأس قبل الدفعة وبعدها تُقارن بالتساوي
الحرفي — أي اختلاف يُسقط الدفعة». هذه الأداة هيها:

- الوضع dump: يلتقط السطح الحالي (أعضاء الصنف العامة + تصريحات
  المكتبة العلوية العامة بملف العملاق وأجزائه part) إلى ملف مرجعي.
- الوضع check: يقارن السطح الحالي بملف مرجعي — حرفياً؛ أول سطر
  مختلف أو غائب أو زائد = رفض بخروج 1 وقائمة أوجه الاختلاف.

النضج الخامس (ج1 — الطبقة ب — 2026-12-08): المكتبات المصدَّرة
export وأجزاؤها تُضم للعدّ — فالجداول الـ19 بمكتبة المخطط الحقيقية
schema/schema.dart (المستوردة المصدَّرة من database.dart بدفعة ج1)
تُعدّ من موضعها الجديد فيبقى السطح الموعوم للمستورد مطابقاً حرفاً
وخط الأساس ذاته صالحاً بلا إعادة الالتقاط.

النقاء عمداً: عدّ ساكن بالنص — نفس منطق الاستخراج قبل الدفعة وبعدها
هو الضمان (الاستخراج الحتمي يلغي ذاته عند التطابق)، والملفات المولدة
(.g.dart) مستثناة فلا يدخل المولَّد بالبوابة. أجزاء part الحالية
والمستقبلية (دفعات ب1..ب5) تُضمّ آلياً بقراءة توجيهات part الملف.

تطوير ب3 (عرف تطوير الأداة الموثق بكل جولة): أعضاء الخلطات الخاصة
المطبقة على الصنف بـwith أعضاءُ صنف للمستورِد حرفاً — فتُضم لعدّ
أعضاء الصنف من ملفات أجزائها — بينما «متطلبات الخلطة المجردة»
(تصريحات بلا أجسام تشبعها أجساد الصنف القائمة) لا تُعدّ سطحاً:
أجسادها المعلنة بالصنف هي السطح ذاته، فلا تكرار ولا عدّ زائف.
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


def _is_abstract_decl(line: str) -> bool:
    """تصريح متطلب مجرد؟ — سطر شكلِ إعلانِ دالةٍ منتهٍ بـ؛ بلا جسم
    (لا «=>» فدوال السهم ذاتها أجسام، ولا كلمات تنفيذ فتلك عبارات
    لا تصاريح): متطلبات الخلطة بلا أجسام (تطوير ب3) فأجسادها
    القائمة بالصنف هي المعدودة لا التصريح."""
    s = line.strip()
    if not s.endswith(';') or '=>' in s or '(' not in s:
        return False
    if not re.match(r'^[A-Za-z_]', s):
        return False
    if re.match(r'^(super|this|return|await|throw|assert|new|const)\b', s):
        return False
    # شكل إعلان: [نوع] اسم(معاملات)؛
    return bool(re.match(
        r'^[A-Za-z_][\w<>,.()\[\]? ]*\s+[_A-Za-z]\w*\s*\([^;]*\)\s*;'
        r'$|^[A-Za-z_]\w*\s*\([^;]*\)\s*;$', s))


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


def parts_of(path: Path):
    """ملفات part المصرّح بها بملف غير العملاق — نسبية إليه هو
    (لا .g.dart أبداً) — لتطوير ج1 (عدّ أجزاء المكتبات المصدَّرة)."""
    out = []
    for m in re.finditer(r"^part\s+'([^']+)';",
                         path.read_text(encoding='utf-8'), re.M):
        p = m.group(1)
        if not p.endswith('.g.dart'):
            out.append(path.parent / p)
    return [p for p in out if p.exists()]


def export_files(src: str):
    """مكتبات export المصرّح بها بملف العملاق (تطوير ج1 — الطبقة ب):
    export يمدّ فضاء أسماء المكتبة للمستوردين بالحرف ذاته فتصريحات
    المكتبة المصدَّرة العلوية العمومية (وأجزائها) جزء من السطح
    الموعوم للمستورد — جداول المخطط بمكتبة schema تُعدّ من موضعها
    الجديد فلا يسقط التصريح من العدّ حين يغادر كونه جزءاً."""
    out = []
    for m in re.finditer(r"^export\s+'([^']+)';", src, re.M):
        p = DB.parent / m.group(1)
        if p.exists() and p.suffix == '.dart':
            out.append(p)
    return out


def _is_string_fragment(line: str) -> bool:
    """سطر شظية نص؟ (تطوير ب4) — لا يبدأ تصريح Dart باقتباس قط،
    فأسطر قيم النصوص المتعددة الأسطر داخل التصاريح (كثوابت SQL
    الممتدة كسلسلة أسطر) ليست تصاريح ولا أعضاء — عدّها السابق
    بالخط الأساس كان عضواً زيفاً (24 سطراً)، وهذا نضج الأداة الرابع
    الموثق بجولته: الماسح يرفضها فلا تدخل العدّ أبداً."""
    return line.strip().startswith(("'", '"'))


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
                and not _is_abstract_decl(lines[i]) \
                and not _is_private_decl(lines[i]) \
                and not _is_string_fragment(lines[i]):
            members.append(re.sub(r'\s+', ' ', lines[i]).strip().rstrip(','))
    return members


def _with_mixins(lines):
    """أسماء الخلطات المطبقة على الصنف بسطر إعلانه (تطوير ب3)."""
    for l in lines:
        if CLASS_RE.match(l):
            m = re.search(
                r'\bwith\s+([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)', l)
            if not m:
                return []
            return [x.strip() for x in m.group(1).split(',')]
    return []


def mixin_public_members(lines, name):
    """الأعضاء العامة بجسد خلطة معلنة بهذا الملف (تطوير ب3) — بالمنطق
    ذاته الذي يُعدّ به أعضاء الصنف (العمق 1 وبادئة سطرتين): أعضاء
    الخلطة أعضاء صنف للمستورِد بتطبيقها بـwith."""
    pat = re.compile(r'^mixin\s+' + re.escape(name) + r'\b')
    if not any(pat.match(l) for l in lines):
        return []
    start = next(i for i, l in enumerate(lines) if pat.match(l))
    depth = 0
    members = []
    for i in range(start, len(lines)):
        depth += lines[i].count('{') - lines[i].count('}')
        if depth == 0 and i > start:
            break
        if depth == 1 and re.match(r'^  ', lines[i]) \
                and is_code_line(lines[i]) \
                and not re.match(r'^\s*[@}]', lines[i]) \
                and not _is_abstract_decl(lines[i]) \
                and not _is_private_decl(lines[i]) \
                and not _is_string_fragment(lines[i]):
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
    # تطوير ب3: أعضاء الخلطات المطبقة بـwith — من العملاق وأجزائه
    part_list = part_files(src)
    all_lines = [lines] + [p.read_text(encoding='utf-8').split('\n')
                           for p in part_list]
    for mixin_name in _with_mixins(lines):
        for cand in all_lines:
            got = mixin_public_members(cand, mixin_name)
            if got:
                members += got
                break
    tops = top_level_public(lines)
    for p in part_list:
        plines = p.read_text(encoding='utf-8').split('\n')
        tops += top_level_public(plines)
    # تطوير ج1 (الطبقة ب): المكتبات المصدَّرة export وأجزاؤها — تصريحاتها
    # العلوية العمومية في فضاء أسماء مستوردي database.dart بالحرف
    # (الجداول الـ19 بمكتبة المخطط تُعدّ من موضعها الجديد بعد ج1).
    for e in export_files(src):
        elines = e.read_text(encoding='utf-8').split('\n')
        tops += top_level_public(elines)
        for ep in parts_of(e):
            tops += top_level_public(
                ep.read_text(encoding='utf-8').split('\n'))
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
