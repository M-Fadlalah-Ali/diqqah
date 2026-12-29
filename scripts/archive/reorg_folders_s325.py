#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س325 (موجة التنظيم — سادساً من خطة التقرير الموحد v2.00): إعادة تنظيم
مجلدات نواة المجال حرفياً على مقترح كلود (ملحق أ §م — نقل حرفي):

  common/ (dates موحدة، text_utils من party، error_codes، search_order،
          suggest، hijri) · money/ · accounting/ (chart من journal،
          move_validation، reversal، sequences، periods، year_close،
          financials، bank_reconciliation) · documents/ (invoice/ وvoucher/
          مع ملفات أخطائهما) · inventory/ · parties/ · reports/ · import/ ·
          security/ · backup/ · sync/ · infra/ (item_image وcsv_export و
          sync_http_transport وxlsx_export — خارج منطقة النقاء بلا dart:io
          في منطق الدخل).

القاعدة الملزمة (نص المقترح): «التحرير لا يغيّر السلوك — نقل الملفات
وإبقاء diqqah_domain.dart يصدّر الأسماء نفسها». السكربت:
  (1) git mv لكل ملف إلى وجهته (تاريخ محفوظ).
  (2) يصحح الاستيرادات/التصديرات النسبية داخل src حصراً (المسارات
      الحزمة package:diqqah_domain لا تتغير أصلاً — القشرة والتخزين
      لا يريان شيئاً).
  (3) يجدد مسارات التصدير بdiqqah_domain.dart بأسمائها نفسها.
لا يحذف ولا يضيف رمزاً واحداً — البوابة: التحليل الثلاثي والمصفوفة
كاملة خضراء بنفس أعدادها قبل النقل وبعده.
"""
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(REPO, 'packages', 'domain', 'lib', 'src')
ENTRY = os.path.join(REPO, 'packages', 'domain', 'lib', 'diqqah_domain.dart')

# (1) خريطة النقل — الملف ← وجهته. shock_corpus يبقى مكانه هذه الدفعة
# (رحيله خارج lib بند قائم بنفسه: SK-1).
FOLDERS = {
    'common': ['error_codes.dart', 'hijri.dart', 'search_order.dart',
               'suggest.dart'],
    'money': ['currencies.dart', 'iso4217_catalog.dart',
              'iso4217_lookup.dart', 'money.dart'],
    'accounting': ['bank_reconciliation.dart', 'financials.dart',
                   'integrity.dart', 'journal.dart', 'periods.dart',
                   'setup.dart', 'tax.dart', 'year_close.dart'],
    'documents/invoice': ['invoice.dart'],
    'documents/voucher': ['voucher.dart'],
    'documents': ['orders.dart', 'quotations.dart'],
    'inventory': ['assembly.dart', 'bulk_price.dart', 'bundle.dart',
                  'item.dart', 'pricing.dart', 'stock_count.dart',
                  'stock_doc.dart', 'stock_transfer.dart', 'unit_group.dart',
                  'warehouses.dart'],
    'parties': ['follow_ups.dart', 'party.dart'],
    'reports': ['reports.dart'],
    'import': ['import_core.dart'],
    'security': ['log_cipher.dart', 'permissions.dart'],
    'backup': ['backup.dart', 'backup_schedule.dart', 'rollback_window.dart'],
    'sync': ['sync_adapter.dart', 'sync_bundle.dart', 'sync_cloud_archive.dart',
             'sync_devices.dart', 'sync_file_bridge.dart',
             'sync_membership.dart'],
    'infra': ['csv_export.dart', 'item_image.dart', 'sync_http_transport.dart',
              'xlsx_export.dart'],
}

OLD_TO_NEW = {}
for folder, files in FOLDERS.items():
    for f in files:
        OLD_TO_NEW[f] = folder + '/' + f

_DIRECTIVE = re.compile(
    r"^(?P<dir>import|export|part)\s+'(?P<path>[^']+)'(?P<rest>.*)$")


def rel_import(from_new_path: str, target_new: str) -> str:
    """المسار النسبي من ملف جديد إلى هدفه الجديد."""
    rel = os.path.relpath(
        os.path.join(SRC, target_new),
        os.path.dirname(from_new_path))
    return rel.replace(os.sep, '/')


def rewrite_file(new_path: str) -> bool:
    """يصحح المسارات النسبية داخل ملف واحد بعد النقل.

    كل استيراد نسبي كان يشير (والشجرة مسطحة) إلى src/<X>.dart — فيُعاد
    توجيهه إلى وجهة <X> الجديدة من موقع الملف الجديد. المسارات
    الحزمية وdart: لا تُمس.
    """
    with open(new_path, encoding='utf-8') as fh:
        lines = fh.readlines()
    changed = False
    for i, line in enumerate(lines):
        m = _DIRECTIVE.match(line)
        if m is None:
            continue
        path = m.group('path')
        if path.startswith('package:') or path.startswith('dart:'):
            continue
        # كان الهدف مسطحاً بجذر src — يُحل من جذر src (موضع كل
        # الملفات قبل النقل) لا من مجلد الملف ذاته.
        old_target = os.path.normpath(os.path.join(SRC, path))
        if not old_target.startswith(SRC):
            print(f'  !! استيراد خارج src يتجاهله النقل: {line.strip()}')
            continue
        name = os.path.basename(old_target)
        if name not in OLD_TO_NEW:
            # هدف لم يتحرك (shock_corpus) — من موضعه القائم.
            new_target = name
        else:
            new_target = OLD_TO_NEW[name]
        new_rel = rel_import(new_path, new_target)
        if new_rel != path:
            lines[i] = f"{m.group('dir')} '{new_rel}'{m.group('rest')}\n"
            changed = True
    if changed:
        with open(new_path, 'w', encoding='utf-8') as fh:
            fh.writelines(lines)
    return changed


def main() -> int:
    os.chdir(REPO)
    rewrite_only = '--rewrite-only' in sys.argv

    # (1) النقل بتاريخ محفوظ.
    if not rewrite_only:
        for name, target in sorted(OLD_TO_NEW.items()):
            old = os.path.join(SRC, name)
            new = os.path.join(SRC, target)
            if not os.path.exists(old):
                print(f'مفقود قبل النقل: {old}')
                return 1
            os.makedirs(os.path.dirname(new), exist_ok=True)
            r = subprocess.run(['git', 'mv', old, new], capture_output=True,
                                text=True)
            if r.returncode != 0:
                print(f'فشل git mv {old}: {r.stderr}')
                return 1

    # (2) تصحيح الاستيرادات في كل ملفات src الجديدة (والباقية بمكانها).
    fixed = 0
    for root, _dirs, files in os.walk(SRC):
        for f in files:
            if not f.endswith('.dart'):
                continue
            p = os.path.join(root, f)
            if rewrite_file(p):
                fixed += 1

    # (3) تجديد مسارات التصدير بباب الحزمة — الأسماء نفسها.
    if not rewrite_only:
        with open(ENTRY, encoding='utf-8') as fh:
            entry_lines = fh.readlines()
        out = []
        for line in entry_lines:
            m = re.match(r"^export 'src/(?P<name>[^']+)'(?P<rest>.*)$", line)
            if m is None:
                out.append(line)
                continue
            name = m.group('name')
            target = OLD_TO_NEW.get(name, name)
            out.append(f"export 'src/{target}'{m.group('rest')}\n")
        with open(ENTRY, 'w', encoding='utf-8') as fh:
            fh.writelines(out)

    mode = 'تصحيح الاستيرادات فقط' if rewrite_only else 'النقل الكامل'
    print(f'[{mode}] نُقلت {len(OLD_TO_NEW)} ملفاً وصُححت استيرادات '
          f'{fixed} ملفاً.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
