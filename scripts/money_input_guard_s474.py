#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""حارس مدخلات المال (س474 — خاتمة موجة إدخال المال).

منع عودة الخام: بعد اكتمال الموجة (س469..س473) كل قراءة مالٍ من حقل
تجتاز بيت المال (parseMoneyMinor) — و«parseGroupedInt» و«int.tryParse»
بقيتا لعوالم الكميات والأيام والعدّادات حصراً. الحارس يفحص كل نداء
عليهما بواجهة التطبيق: إن ذكر عامله اسمَ مالٍ (amount/price/cost/…)
فهو حقل مالٍ خام عاد — يُرفض لا يُسكَت عنه.

عمداً لا يوسَّع إلى 'value' و'rate' و'original' (كميات ونسب وأرقام
مستندات لا مال) — القائمة محكمة بأسماء المال الصريحة.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LIB = ROOT / 'packages' / 'app' / 'lib'

# أسماء المال الصريحة — تُطابق بادئةَ اسمٍ في نص النداء.
MONEY_NOUNS = (
    'amount', 'price', 'cost', 'credit', 'paid', 'debit',
    'salary', 'salvage', 'budget', 'custody', 'cash', 'statement',
)

CALL = re.compile(r'(parseGroupedInt|int\.tryParse)\s*\(', re.S)


def call_argument(text: str, start: int) -> str:
    """نص الوسيط حتى قوس النداء المقفل (توازن الأقواس) — لا يتجاوزه."""
    depth = 1
    i = start
    while i < len(text) and depth:
        ch = text[i]
        if ch == '(':
            depth += 1
        elif ch == ')':
            depth -= 1
        i += 1
    return text[start:i - 1]


def is_money_argument(arg: str) -> str | None:
    for noun in MONEY_NOUNS:
        # اسم متحكم/متغير يحمل اسم المال (بادئة سفلية أو طليعة كلمة).
        if re.search(r'[_\w]' + noun + r'\b', arg) or re.search(
                r'\b' + noun + r'[_A-Za-z]', arg):
            return noun
    return None


def main() -> int:
    bad = []
    files = sorted(LIB.rglob('*.dart'))
    for path in files:
        text = path.read_text(encoding='utf-8')
        # استثناء عمداً: بيت أدوات التجميع نفسه (تعريف parseGroupedInt).
        if path.name == 'input_formatters.dart':
            continue
        for m in CALL.finditer(text):
            arg = call_argument(text, m.end())
            noun = is_money_argument(arg)
            if noun:
                line = text[:m.start()].count('\n') + 1
                bad.append(f'{path.relative_to(ROOT)}:{line}: '
                           f'نداء خام ({m.group(1)}) على مال ({noun}) — '
                           f'يجتاز بيت المال parseMoneyMinor (عقد الوثيقة 25)')
    if bad:
        print('حارس مدخلات المال (س474): RED —')
        for b in bad:
            print(' ', b)
        return 1
    print(f'حارس مدخلات المال (س474): CLEAN — {len(files)} ملفاً — '
          'لا قراءة خام على اسم مالٍ (parseMoneyMinor وحده)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
