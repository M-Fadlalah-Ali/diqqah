#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س325 (موجة التنظيم — سادساً): تقسيم الملفات العملاقة إلى أجزاء
مكتبة (parts) داخل مجلداتها — عربون «التحرير لا يغيّر السلوك»:
المكتبة الواحدة تحفظ العقد العام بأسمائه نفسها والخاصة المشتركة بين
طبقاتها (المحلل يفحصها كملف واحد حرفاً) — وكل ملف تحت 600 سطر
(مقترح كلود — ملحق أ §م حرفياً).

  import_core (4,120) → 14 جزءاً داخل import/
  invoice (1,376)     → 4 أجزاء داخل documents/invoice/ (الأخطاء
                        منفصلة — IV-11: invoice_errors.dart)
  voucher (889)        → 3 أجزاء داخل documents/voucher/
  journal (803)       → chart منفصل بمكتبة حقيقية (accounting/chart)
"""
import os
import pathlib
import sys

SRC = pathlib.Path(__file__).resolve().parent.parent / \
    'packages/domain/lib/src'


def split_parts(library_rel: str, parts: list, parts_note: str) -> None:
    """يقسم ملفاً إلى أجزاء مكتبة بالمدى المطلق (1-based شامل)."""
    lib_path = SRC / library_rel
    lines = lib_path.read_text(encoding='utf-8').split('\n')
    # (0-based): المدى [start-1, end)
    for name, start, end in parts:
        assert 1 <= start <= end <= len(lines), f'{name}: مدى خارج الملف'
        part_dir = lib_path.parent
        part_path = part_dir / f'{name}.dart'
        body = '\n'.join(lines[start - 1:end]).rstrip('\n')
        part_path.write_text(
            f"part of '{lib_path.name}';\n\n{body}\n",
            encoding='utf-8')
    # الملف الأم: الرأس والاستيرادات ثم توابع الأجزاء
    first_part_start = min(p[1] for p in parts)
    head = lines[:first_part_start - 1]
    directives = [f"part '{name}.dart';" for name, _s, _e in parts]
    while head and head[-1].strip() == '':
        head.pop()
    new_content = '\n'.join(head) + '\n\n' + parts_note + '\n' + \
        '\n'.join(directives) + '\n'
    lib_path.write_text(new_content, encoding='utf-8')
    print(f'{library_rel}: {len(parts)} أجزاء — الأم صار '
          f'{len(new_content.splitlines())} سطراً')


def doc_start(lines: list, decl_line: str) -> int:
    """سطر بداية الكتلة (توثيق الصنف أو تصريحه) قبل تصريح معطى.

    يمشي فوق رأس التصريح حتى أول سطر تعليق توثيقي /// (أو التصريح
    نفسه إن لم يوثَّق) — فالقطع يحمل التوثيق مع جسده.
    """
    i = next(idx for idx, l in enumerate(lines)
             if l.startswith(decl_line))
    j = i
    while j - 1 >= 0 and lines[j - 1].lstrip().startswith('///'):
        j -= 1
    # إن كان فوق التوثيق سطر لافتة قسم فليُحمل معه (سطر // وليس ///).
    while j - 1 >= 0 and (lines[j - 1].lstrip().startswith('// ═') or
                          (lines[j - 1].lstrip().startswith('// ──'))):
        j -= 1
    return j + 1  # 1-based


def main() -> int:
    os.chdir(SRC)

    # ── import_core (يتجنب الإعادة إن قُسِّم) ──
    if not (SRC / 'import/templates.dart').exists():
        split_parts(
            'import/import_core.dart',
            [
                ('templates', 52, 197),
                ('errors', 198, 249),
                ('csv_parser', 250, 602),
                ('decimals', 603, 700),
                ('policy', 701, 764),
                ('parties', 765, 1260),
                ('items_file', 1261, 1449),
                ('items_plan', 1450, 1891),
                ('reports_csv', 1892, 1954),
                ('opening_shared', 1955, 2120),
                ('party_balances', 2121, 2690),
                ('opening_full_file', 2691, 3137),
                ('opening_full_plan', 3138, 3684),
                ('opening_qty', 3685, 4120),
            ],
            '// س325 (موجة التنظيم): التقسيم بأجزاء المكتبة الواحدة — '
            'السلوك والعقد العام والأسماء نفسها (مقترح كلود §م — '
            'كل ملف تحت 600 سطر).')

    # ── invoice (يتجنب الإعادة إن قُسِّم) ──
    if not (SRC / 'documents/invoice/invoice_errors.dart').exists():
        inv = SRC / 'documents/invoice/invoice.dart'
        lines = inv.read_text(encoding='utf-8').split('\n')
        lines_start = doc_start(lines, 'class InvoiceLineDraft {')
        errors_start = doc_start(
            lines, 'sealed class InvoiceValidationError {')
        validation_start = doc_start(
            lines,
            'List<InvoiceValidationError> validateInvoiceDraftStructure(')
        split_parts(
            'documents/invoice/invoice.dart',
            [
                ('invoice_lines', lines_start, errors_start - 1),
                # IV-11: ملف أخطاء الفاتورة منفصلاً (تنظيم — ن-66).
                ('invoice_errors', errors_start, validation_start - 1),
                ('invoice_validation', validation_start, len(lines)),
            ],
            '// س325 (موجة التنظيم): أجزاء المكتبة الواحدة — النموذج '
            'هنا والأخطاء المنفصلة (IV-11) والمدقق — والسلوك والعقد '
            'نفسهما.')
        print(f'invoice: lines={lines_start} errors={errors_start} '
              f'validation={validation_start}')

    # ── voucher (يتجنب الإعادة إن قُسِّم) ──
    if not (SRC / 'documents/voucher/voucher_errors.dart').exists():
        vch = SRC / 'documents/voucher/voucher.dart'
        lines = vch.read_text(encoding='utf-8').split('\n')
        errors_start = doc_start(
            lines, 'sealed class VoucherValidationError {')
        validation_start = doc_start(
            lines,
            'List<VoucherValidationError> validateVoucherDraftStructure(')
        split_parts(
            'documents/voucher/voucher.dart',
            [
                ('voucher_errors', errors_start, validation_start - 1),
                ('voucher_validation', validation_start, len(lines)),
            ],
            '// س325 (موجة التنظيم): أجزاء المكتبة الواحدة — الأخطاء '
            'منفصلة (نمط IV-11) والمدقق بعده — والسلوك والعقد نفسهما.')
        print(f'voucher: errors={errors_start} '
              f'validation={validation_start}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
