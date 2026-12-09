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

النضج الثامن (ج5 — الطبقة ب — 2026-12-09): الوعي بالعمق بتصريحات
المكتبة العلوية — أسطر داخل كتلة تصريح مفتوحة ليست تصريحات علوية
قط: 78 سطراً كان يُعدّ زوراً بالخط v47 (57 توقيع عضو سكن بعمود
صفر بجسد الصنف — نمط النقل التاريخي المختلط الموثق بتطوير ب3 —
و21 توقيع عضو بخلطة القراءات الخامسة التي سكنت أعضاءها بعمود صفر
— نمط ب5)، وكلها أعضاء صنف معدودة بعدّ أعضاء الصنف من جهة الأداة
(تطوير ب3) فكان عدّها العلوي تعدداً مزدوجاً — فصار العدّ واعياً
بالعمق: لا يُعدّ من التصريحات العلوية إلا ما كان خارج كل كتلة
(العمق قبل السطر صفر)، وبرهان النضج بالالتقاطين «قبل/بعد»
بايت-مطابقين على شجرتي ما قبل دفعة ج5 وما بعدها (خط الأساس v48:
269/91) — فالسطح الحقيقي لم يتغير قيد أنملة.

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


def _brace_delta_aware(line: str, state: dict) -> int:
    """تغير عمق الأقواس بسطر — واعٍ بالنصوص والتعليقات (نضج سادس — ج3):
    أقواس داخل نصوص SQL/interpolation لا تعدّ عمقاً بنيوياً، فكان
    العدّ الخام يلتقط أسطر معاملات زائفة ويفوّت أعضاء حقيقيين حين
    يتزحزح العمق بأقواس نصية — العدّان قبل/بعد كانا يتلفان معاً فبقيت
    البوابة صادقة (الحتمية تلغي ذاتها)، لكنه حجب الرؤية الصحيحة
    للسطح وأعجز خط أساس ج3 عن رصد أعضاء المحركات المنقولة.
    الحالة عبر الأسطر: in_str (داخل نص) وquote (نوع الاقتباس)."""
    delta = 0
    i = 0
    n = len(line)
    while i < n:
        c = line[i]
        if state.get('in_str'):
            if c == '\\':
                i += 2
                continue
            if c == state['quote']:
                state['in_str'] = False
            i += 1
            continue
        if c in ("'", '"'):
            state['in_str'] = True
            state['quote'] = c
            i += 1
            continue
        if c == '/' and i + 1 < n and line[i + 1] == '/':
            break
        if c == '{':
            delta += 1
        elif c == '}':
            delta -= 1
        i += 1
    return delta


_SIG_START_RE = re.compile(
    r'^(?:Future<[^=]*?>|Stream<[^=]*?>|'
    r'[A-Z][\w<>?, .]*(?:>\s*)*|void)\s+\w+\s*[\({=]')


def _member_starts(line: str) -> bool:
    """سطر يبدأ تعريفَ عضو (نوع ثم اسم ثم قوس/سهم/يساوي)؟ — النضج
    السادس: أسطر المعاملات المتابعة للتواقيع المتعددة الأسطر لا تبدأ
    بنمط نوع-فاسم فتُرفض؛ وسطر معاملات يبدأ بقوس مركّب { أو قوس
    إغلاق ) ليس بداية توقيع قط (كان '{int? cashBoxId})...' يلتقط
    زوراً فيُلقي التوقيع الجاري ويستبدله برأس فاسد)؛ وبادئة العضو
    تكون سطرين أو صفراً (نمط النقل التاريخي المختلط بب2..ب5)."""
    s = line.strip()
    if s.startswith('{') or s.startswith(')'):
        return False
    return bool(_SIG_START_RE.match(s))


def _collect_members(lines, start):
    """تجميع تواقيع الأعضاء العامة متعددة الأسطر حتى قوس الجسد { أو
    نهاية التصريح ; أو السهم => — بالنضج السادس (ج3): التوقيع الكامل
    (اسم + معاملات) هو السطح الحقيقي لا أول سطر، والعدّ واعٍ للنصوص
    (أقواس SQL لا تكسر العمق) والفحص بالعمق قبل دلتا السطر. منطق
    ثلاثي صريح: سطر يبدأ توقيعاً (بأي بادئة سطرين/صفر) يفتح التجميع؛
    سطر متابعة لا يبدأ توقيعاً يُتراكم على الجاري؛ وأسطر المعاملات
    المسماة عبر أسطر لا تُلتقط زوراً كتوقيعات فتُلقي الجاري."""
    depth = 0
    state = {'in_str': False, 'quote': None}
    members = []
    i = start
    current = None
    while i < len(lines):
        before = depth
        depth += _brace_delta_aware(lines[i], state)
        if depth == 0 and i > start:
            break
        line = lines[i]
        s = line.strip()
        starts_sig = _member_starts(line) and not _is_abstract_decl(line) \
            and not _is_private_decl(line) and not _is_string_fragment(line)
        if before == 1 and starts_sig and current is None:
            current = s
        elif 1 <= before <= 2 and current is not None \
                and not starts_sig \
                and is_code_line(line) \
                and not (s == '}' or s.startswith('} ') or s == '});') \
                and current.count('(') > current.count(')'):
            # سطر متابعة داخل توقيع جارٍ — وحتى عمق 2: قوس المعاملات
            # المسماة { يرفع العمق فيقع باقي التوقيع بعمق 2. حرسان:
            # (1) '}' إغلاق الجسد وحده يُتجاهل بينما '})...' إغلاق
            # المعاملات يدخل التراكم؛ (2) التراكم فقط ما دام التوقيع
            # غير متوازن الأقواس الدائرية — فأول أسطر الجسد (بعد
            # اكتمال التوازن) عمقُها 2 لكنها جسد لا توقيع (كانت
            # تلوث العضو invoiceReturnSeedOf بأسطر جسده).
            current += ' ' + s
        i += 1
        # إنهاء التجميع عند علامة النهاية — الفحص بلا إضافات اصطناعية
        # (نضج سادس ج3): ';' زوراً على الرأس المقطوع كانت تُصنِّفه
        # متطلباً مجرداً فتُسقط عضواً سهمياً حقيقياً (invoiceById)؛
        # و'{' فاتحُ المعاملاتِ المسماة داخلَ أقواسٍ غير مغلقة ليس قوسَ
        # جسد — قوس الجسد يتبع أقواساً متوازنة (عدّ '(' == ')').
        if current is not None:
            balanced = current.count('(') == current.count(')')
            ends_body = current.endswith('{') and balanced
            ends_arrow_body = ' async {' in current and balanced
            if ends_body or current.endswith(';') \
                    or current.endswith('=>') or ends_arrow_body:
                for cut in ('{', ' async {', ';'):
                    if current.endswith(cut):
                        current = current[:-len(cut)].rstrip()
                        break
                if '=>' in current:
                    head, _, _ = current.partition('=>')
                    current = head.rstrip()
                if current and _member_starts(current) \
                        and not _is_private_decl(current) \
                        and not _is_abstract_decl(current):
                    members.append(re.sub(r'\s+', ' ', current).strip())
                current = None
    if current:
        members.append(re.sub(r'\s+', ' ', current).strip())
    return [m for m in members
            if _member_starts(m)
            and not _is_private_decl(m)
            and not _is_abstract_decl(m)]


def class_public_members(lines):
    """تواقيع الأعضاء العامة لجسم الصنف كاملةً متعددة الأسطر — النضج
    السادس (ج3): العدّ واعٍ للنصوص، والفحص بالعمق قبل دلتا السطر،
    والتوقيع يجمع حتى قوس الجسد فيبقى السطح الموعوم كاملاً حرفياً."""
    start = next(i for i, l in enumerate(lines) if CLASS_RE.match(l))
    return _collect_members(lines, start)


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
    ذاته الذي يُعدّ به أعضاء الصنف: أعضاء الخلطة أعضاء صنف للمستورِد
    بتطبيقها بـwith — وبالنضج السادس (ج3): التواقيع كاملة متعددة
    الأسطر والعدّ واعٍ للنصوص والبادئة المختلطة مقبولة."""
    pat = re.compile(r'^mixin\s+' + re.escape(name) + r'\b')
    if not any(pat.match(l) for l in lines):
        return []
    start = next(i for i, l in enumerate(lines) if pat.match(l))
    return _collect_members(lines, start)


def top_level_public(lines):
    """تصريحات المكتبة العلوية العامة (0 مسافة) بملف أو بجزء part —
    مع تطبيع سطر النوع إلى اسمه (بلا عبارات التوصيل الداخلية).
    النضج الثامن (ج5): الوعي بالعمق — الأسطر داخل كتلة تصريح مفتوحة
    (كأعضاء خلطة سكنت بعمود صفر — نمط ب5) ليست تصريحات علوية:
    لا يُعدّ إلا ما كان خارج كل كتلة (العمق قبل السطر صفر)."""
    out = []
    state = {'in_str': False, 'quote': None}
    depth = 0
    for l in lines:
        before = depth
        depth += _brace_delta_aware(l, state)
        if before != 0:
            continue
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
