#!/usr/bin/env python3
"""حارس مؤشرات النواة (2026-12-07) — يغلق ثغرة G-09 حوكميّاً.

الغرض: انزياح الوثائق عن الشيفرة (README يقول vNN والمخطط vMM، وأعداد
الاختبارات تتخلف عن المقيس) يرفض هنا قبل الدفع — فالمرجع الوحيد للنسخة
هو ثابت الشيفرة `schemaVersionValue` والأعداد المقيسة من الشجرة ذاتها.

القسوة (بوابةٌ لا تفشل ليست بوابات):
- قاسٍ: رقم الترحيل بREADME == `schemaVersionValue` من الشيفرة حرفياً.
- قاسٍ: أعداد الاختبارات الساكنة (عدّ test(/testWidgets( بملفات الاختبار)
  لا تنزل تحت الحد الأدنى الموثق أدناه — فالتناقص إرادة معلنة لا صمتاً.
- قاسٍ: نظافة الشجرة — لا ملفات مولّدة (.g.dart) مودوعة ولا __pycache__.
- ناعم (يُطبع للرصد بلا حكم): أسطر العملاق وأعداد SQL وآخر DQ والساعة
  والكتل الفارغة — لوحة مؤشرات بسجل الجولة لا بوابات.

حدود الأداة: عدّ ساكن لا تشغيل اختبارات — الأعداد الفعلية بالتشغيل
أعلى أو يساوي الساكنة (809 فعلياً بالمجال يوم اعتماد الحد مقابل 752
ساكنة)؛ فالحد الأدنى هنا سراية الأرض لا سقف السماء.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# الحدود الدنيا الموثقة يوم الاعتماد 2026-12-07 (تُرفع بقرار معلن فقط).
MIN_DOMAIN_TESTS = 752
MIN_STORAGE_TESTS = 514
MIN_APP_TESTS = 630


def git_files() -> set:
    out = subprocess.run(
        ['git', 'ls-files'], cwd=ROOT, capture_output=True, text=True)
    return set(out.stdout.split())


def measure_static_tests(pkg: str, extra: tuple = ()) -> int:
    total = 0
    for f in (ROOT / 'packages' / pkg / 'test').glob('*.dart'):
        src = f.read_text(encoding='utf-8')
        # قوس مباشر بلا فسحة: كي لا تُحسب ذكريات نصية بالتعليقات
        # (مثل «...الموثق في testWidgets (درس الجولات...» نثراً لا نداءً).
        total += len(re.findall(r'\b(?:test|testWidgets)\(', src))
    return total


def main() -> int:
    failures = []
    db = ROOT / 'packages' / 'storage' / 'lib' / 'src' / 'database.dart'
    db_src = db.read_text(encoding='utf-8')

    # (1) نسخة المخطط: الشيفرة مصدر الحقيقة الوحيد.
    m = re.search(r'schemaVersionValue\s*=\s*(\d+)', db_src)
    schema_v = int(m.group(1)) if m else None
    if schema_v is None:
        failures.append('ثابت schemaVersionValue غير موجود بالشيفرة — فحص معطوب')
    readme = (ROOT / 'README.md').read_text(encoding='utf-8')
    rm = re.search(r'ترحيلات v1\.\.v(\d+)', readme)
    readme_v = int(rm.group(1)) if rm else None
    if readme_v != schema_v:
        failures.append(
            f'انزياح نسخة: README يقول v1..v{readme_v} '
            f'والشيفرة schemaVersionValue = {schema_v}')

    # (2) أرضية الاختبارات الساكنة.
    counts = {
        'domain': measure_static_tests('domain'),
        'storage': measure_static_tests('storage'),
        'app': measure_static_tests('app'),
    }
    floors = {
        'domain': MIN_DOMAIN_TESTS,
        'storage': MIN_STORAGE_TESTS,
        'app': MIN_APP_TESTS,
    }
    for pkg, n in counts.items():
        if n < floors[pkg]:
            failures.append(
                f'اختبارات {pkg} الساكنة {n} تحت الحد الأدنى {floors[pkg]} '
                '— التناقص إرادة تُعلن بالوثيقة والأداة معاً لا صمت')

    # (3) نظافة الشجرة: لا مولّد مودوع ولا __pycache__ مرفوع.
    tracked = git_files()
    generated = [f for f in tracked if f.endswith('.g.dart')]
    if generated:
        failures.append(f'ملفات مولّدة مودوعة بالشجرة: {generated[:3]}')
    pyc = [f for f in tracked if '__pycache__' in f or f.endswith('.pyc')]
    if pyc:
        failures.append(f'بقايا بايثون مرفوعة بالشجرة: {pyc[:3]}')

    # (4) لوحة رصد ناعمة — تُطبع بلا حكم (على مكتبتي النواة كاملتين).
    db_lines = db_src.count('\n') + 1
    raw_sql = len(re.findall(r'customStatement|customSelect', db_src))
    create_table = len(re.findall(r'CREATE TABLE', db_src))
    dq_all = re.findall(r'DQ-(\d{4})', db_src)
    dq_max = f'DQ-{max(int(d) for d in dq_all)}' if dq_all else '—'
    core_lib = ''.join(
        f.read_text(encoding='utf-8')
        for pkg in ('domain', 'storage')
        for f in (ROOT / 'packages' / pkg / 'lib').rglob('*.dart'))
    clock = len(re.findall(r'DateTime\.now\(\)', core_lib))
    empty_catch = len(re.findall(r'catch\s*\([^)]*\)\s*\{\s*\}', core_lib))
    print('== لوحة مؤشرات النواة (رصد بلا حكم) ==')
    print(f'  database.dart: {db_lines} سطراً | v{schema_v} | '
          f'CREATE TABLE={create_table} | نداءات SQL خام={raw_sql}')
    print(f'  أعلى DQ بالملف: {dq_max} | '
          f'DateTime.now() بالنواة كلها={clock} | catch فارغة={empty_catch}')
    print(f'  اختبارات ساكنة: مجال={counts["domain"]} تخزين={counts["storage"]} '
          f'واجهة={counts["app"]} (حدود: {MIN_DOMAIN_TESTS}/{MIN_STORAGE_TESTS}/{MIN_APP_TESTS})')

    if failures:
        print('== حارس المؤشرات: رفض ==')
        for f in failures:
            print(f'  - {f}')
        return 1
    print('== حارس المؤشرات: CLEAN ==')
    return 0


if __name__ == '__main__':
    sys.exit(main())
