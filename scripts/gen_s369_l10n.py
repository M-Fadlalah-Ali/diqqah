#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س369 — مولّد مفاتيح نقطة اللغة 3 (توليد آلي لمرة واحدة).

يستخرج العربية حرفاً من مصادرها بالمحرك (تسميات الوحدات والبوابات
وتلميحاتها من permissions.dart — وأنواع التسلسل من journal.dart —
وكتالوج الأخطاء من error_codes.dart) ويصوغ كتلة مفاتيح l10n الجديدة
للفهرسين معاً: العربي بنص المصدر بلا تحريف، والإنجليزي بترجمة
الدفعـة المدوَّنة أدناه. الباب «المحرك مسودات مهيكلة والشل مفاتيح
ثنائية» — س369 من الموجة المجمّعة.
"""
import io
import re

AR_FILE = "packages/app/lib/l10n/strings_ar.dart"
EN_FILE = "packages/app/lib/l10n/strings_en.dart"
# المصادر تُقرأ من HEAD حصراً: النقطة أخرجت الألسنة من المحرك إلى
# مفاتيح الشل فصار الأصل التاريخي بوثيقة الرأس الذي رُحِّل عنه —
# إعادة تشغيل المولد تعيد ولادة المفاتيح ذاتها من أصلها الموثق.
PERMS = "packages/domain/lib/src/security/permissions.dart"
JOURNAL = "packages/domain/lib/src/accounting/journal.dart"
CODES = "packages/domain/lib/src/common/error_codes.dart"


def _read(path):
    """يقرأ من HEAD (المصدر التاريخي للمفاتيح لا الشجرة المهاجرة)."""
    import subprocess
    return subprocess.run(
        ["git", "show", "HEAD:" + path],
        capture_output=True, text=True, check=True).stdout

SECTION = ("  // ===== س369 — الموجة المجمّعة نقطة اللغة 3: المحرك "
           "مسودات مهيكلة والشل مفاتيح ثنائية =====")


def dart_escape(s):
    return s.replace("\\", "\\\\").replace("'", "\\'")


def const_member(name, text):
    return "  static const String %s = '%s';" % (name, dart_escape(text))


def fn_member(name, params, template):
    return "  static String %s(%s) => '%s';" % (
        name, ", ".join("Object? p%d" % (i + 1) for i in range(params)),
        dart_escape(template).replace("${", "${"))


def extract_map(path, var):
    src = _read(path)
    m = re.search(
        r"const Map<String, String> %s = (?:<String, String>\s*)?\{(.*?)\n\};" % var,
        src, re.S)
    body = m.group(1)
    # المفاتيح إما ثوابت kXxxKey (تُحل بقيمها) أو نصية حرفية — والقيمة
    # قد تتصل من مقاطع متجاورة ('...' '...') فتُضمّ كاملة بلا اقتطاع
    # (درس البوابة: الاختبار كشف اقتطاع تلميحات س367 فأُصلح المستخرج).
    kmap = resolve_constants(body, src)
    out = []
    for mm in re.finditer(
            r"(k\w+|'[\w.]+'):\s*((?:\s*'(?:[^'\\]|\\.)*')+)", body):
        key = mm.group(1)
        if key.startswith("k"):
            key = kmap.get(key, key)
        else:
            key = key.strip("'")
        parts = re.findall(r"'((?:[^'\\]|\\.)*)'", mm.group(2))
        out.append((key, "".join(parts)))
    return out


def resolve_constants(body, src):
    out = {}
    for mm in re.finditer(r"\b(k\w+Key)\s*=\s*'([\w.]+)'", src):
        out[mm.group(1)] = mm.group(2)
    return out


def extract_catalog(path):
    src = _read(path)
    pat = re.compile(
        r"DiqqahErrorCode\(\s*'(DQ-\d{4})'\s*,\s*'"
        r"((?:[^'\\]|\\.)*)'\s*,\s*'((?:[^'\\]|\\.)*)'\s*\)")
    return [(m.group(1), m.group(2), m.group(3)) for m in pat.finditer(src)]


def unescape_dart(s):
    return s.replace("\\'", "'").replace('\\\\', '\\')


# ── الترجمات الإنجليزية — ترجمة الدفعة المدوَّنة ──
MODULE_EN = {
    'parties': 'Parties', 'items': 'Items',
    'units': 'Units & packing', 'warehouses': 'Warehouses',
    'invoices': 'Invoices', 'vouchers': 'Vouchers',
    'orders': 'Purchase & sale orders', 'receivables': 'Receivables',
    'delivery': 'Delivery tracking', 'boxes': 'Cash boxes',
    'ledger': 'General ledger', 'currencies': 'Currencies',
    'roles': 'Roles & permissions', 'reports': 'Daily reports',
    'sync': 'Sync', 'settings': 'Settings', 'backup': 'Backup',
    'followups': 'Follow-ups', 'users': 'Users',
    'quotations': 'Quotations',
}
SUBGATE_KEY_NAMES = {
    'invoices.post_others': 'PostOthersInvoices',
    'users.create': 'CreateUsers',
    'users.deactivate': 'DeactivateUsers',
    'reports.financials': 'FinancialReports',
    'vouchers.hold_receipts': 'HoldReceipts',
    'vouchers.approve_receipts': 'ApproveHeldReceipts',
    'items.moves': 'ItemMoves',
    'parties.statement': 'PartyStatement',
}
SUBGATE_LABEL_EN = {
    'invoices.post_others': "Post others' draft invoices",
    'users.create': 'Create a new user',
    'users.deactivate': 'Deactivate & reactivate a user',
    'reports.financials': 'Financial reports (trial balance, boxes, '
        'receivables, aging, currencies & statements)',
    'vouchers.hold_receipts': 'Hold collections for approval '
        '(held receipts)',
    'vouchers.approve_receipts': 'Approve held collections',
    'items.moves': 'Item movement (per-item move detail)',
    'parties.statement': 'Party account statement',
}
SUBGATE_HINT_EN = {
    'invoices.post_others': "Post invoice drafts saved by other users — "
        "your own draft is posted by you from its details without a "
        "gate (separation of hands).",
    'users.create': 'Create a new user — born with no permissions under '
        'the "User" role, forced to change their password at first '
        'sign-in, and their role is assigned later from the roles '
        'screen (least privilege at birth).',
    'users.deactivate': 'Deactivate & reactivate a user by toggling '
        'status — the current session is not deactivated by its own '
        'hand, the last active user is never deactivated, and a user '
        'with all modules is not touched by a hand without full '
        'modules.',
    'reports.financials': 'All financial reports — trial balance, '
        'boxes, receivables & aging, currency centers, and the income & '
        'balance statements — granted on top of the reports module, so '
        'its holder sees them while others do not (the default '
        'warehouse keeper sees inventory & movement reports only — '
        '"no money, ever" س227, and the gate widened س367).',
    'vouchers.hold_receipts': "Receipts of roles holding this gate are "
        "saved pending on the in-transit account awaiting approval — "
        "they do not enter the box directly — and the star does not "
        "hold: the manager's receipt is direct.",
    'vouchers.approve_receipts': "Approve others' pending collections "
        'and release them to the box — the granter does not approve '
        'their own collection (guarded by session with submission '
        'identity).',
    'items.moves': 'Per-item move detail — inbound and outbound with '
        'their documents, warehouse and value — granted on top of the '
        'items module, so whoever lacks it sees the item card without '
        'the movement face (س366).',
    'parties.statement': 'Party account statement with its entries and '
        'running balance — granted on top of the parties module, so '
        'whoever lacks it sees the party card without the statement '
        '(س366).',
}
KIND_EN = {
    'move_general': 'General entry', 'move_sales': 'Sales entry',
    'move_purchase': 'Purchases entry', 'move_cash': 'Cash entry',
    'move_stock': 'Inventory entry', 'invoice_sale': 'Sales invoice',
    'invoice_purchase': 'Purchase invoice',
    'invoice_sale_return': 'Sales return',
    'invoice_purchase_return': 'Purchase return',
    'voucher_receipt': 'Receipt voucher',
    'voucher_payment': 'Payment voucher',
    'box_transfer': 'Box transfer',
    'stock_transfer': 'Warehouse transfer',
    'stock_count': 'Count session',
    'cash_adjustment': 'Cash adjustment',
    'bank_reconciliation': 'Bank reconciliation',
    'order_sale': 'Sales order', 'order_purchase': 'Purchase order',
    'quotation': 'Quotation',
}
CATALOG_EN = {
    'DQ-0101': ('Unbalanced journal entry',
        'Total debit does not equal total credit. Review the entry '
        'lines and their values, then post again.'),
    'DQ-0102': ('Posted entry with fewer than two lines',
        'A posted entry needs at least two lines (debit and credit). '
        'Complete its lines before posting.'),
    'DQ-0103': ('Posted entry cannot be edited',
        'A posted entry is a historical snapshot. Correct it with a '
        'reversing entry, not by editing the original.'),
    'DQ-0104': ('Posted entry cannot be deleted',
        'A posted entry is a historical snapshot. Reverse it with a '
        'reversing entry; do not delete it.'),
    'DQ-0105': ('Lines of a posted entry cannot be added',
        'No new lines are added to a posted entry. Correct with a '
        'reversing entry.'),
    'DQ-0106': ('Lines of a posted entry cannot be edited',
        'Lines of a posted entry are frozen. Correct with a reversing '
        'entry.'),
    'DQ-0107': ('Lines of a posted entry cannot be deleted',
        'Lines of a posted entry are frozen. Correct with a reversing '
        'entry.'),
    'DQ-0108': ('Posted entry cannot be inserted directly',
        "Posting is the engine's path alone: balance, lines and "
        'numbering before state. Use the app, not direct writes.'),
    'DQ-0201': ('Negative inventory balance rejected',
        'The requested quantity exceeds what is available in the '
        'warehouse. Issue a return or change the quantity.'),
    'DQ-0202': ('Inventory move is a snapshot, not editable',
        'Posted inventory moves are historical and untouchable. '
        'Correct with a reversing document.'),
    'DQ-0203': ('Inventory move cannot be deleted',
        'Inventory moves are historical. The remedy is a reversing '
        'document, not deletion.'),
    'DQ-0204': ('Posted invoice cannot be edited',
        'A posted invoice is a snapshot. Correct it with a return, not '
        'by editing the original.'),
    'DQ-0205': ('Lines of a posted invoice cannot be added',
        'No lines are added to a posted invoice. Add via a return or a '
        'new invoice.'),
    'DQ-0206': ('Lines of a posted invoice cannot be edited',
        'Lines of a posted invoice are frozen. Correct with a return.'),
    'DQ-0207': ('Lines of a posted invoice cannot be deleted',
        'Lines of a posted invoice are frozen. Correct with a return.'),
    'DQ-0208': ('Posted invoice cannot be deleted',
        'A posted invoice is historical. Reverse it with a return; do '
        'not delete it.'),
    'DQ-0301': ('Box balance insufficient',
        'No spending above what the box holds (unified negative '
        'prevention). Collect first or change the amount.'),
    'DQ-0302': ('Box move cannot be deleted',
        'Box moves are historical. The remedy is an opposite move, '
        'not deletion.'),
    'DQ-0303': ('Posted voucher cannot be edited',
        'A posted voucher is a snapshot. Correct with a supplementary '
        'allocation or an opposite document.'),
    'DQ-0304': ('Posted voucher cannot be deleted',
        'A posted voucher is historical. The remedy is an opposite '
        'document, not deletion.'),
    'DQ-0305': ('Allocations of a posted voucher cannot be added',
        'No new allocations on a posted voucher. Add them with a '
        'supplementary allocation voucher.'),
    'DQ-0306': ('Allocations of a posted voucher cannot be edited',
        'Allocations of a posted voucher are frozen. Correct with a '
        'supplementary allocation.'),
    'DQ-0307': ('Allocations of a posted voucher cannot be deleted',
        'Allocations of a posted voucher are frozen. Correct with a '
        'supplementary allocation.'),
    'DQ-0308': ('No allocation on a draft invoice',
        'The invoice is a draft and has not been posted. Post it '
        'first, then allocate its payment.'),
    'DQ-0309': ('Posted transfer cannot be edited',
        'A posted box transfer is a snapshot. Correct with an '
        'opposite transfer.'),
    'DQ-0310': ('Posted transfer cannot be deleted',
        'A posted box transfer is historical. Reverse it with an '
        'opposite transfer; do not delete it.'),
    'DQ-0311': ('Posted adjustment cannot be edited',
        'A posted cash adjustment is a snapshot. Correct with an '
        'opposite adjustment.'),
    'DQ-0312': ('Posted adjustment cannot be deleted',
        'A posted cash adjustment is historical. Reverse it with an '
        'opposite adjustment; do not delete it.'),
    'DQ-0401': ('Warehouse transfer is a historical snapshot',
        'A posted transfer cannot be edited or deleted. The remedy is '
        'an opposite transfer.'),
    'DQ-0402': ('Warehouse transfer cannot be deleted',
        'A posted transfer is historical; reversal is by return, not '
        'deletion.'),
    'DQ-0403': ('Transfer line is a historical snapshot',
        'Lines of a posted transfer are frozen. Correct with an '
        'opposite transfer.'),
    'DQ-0404': ('Transfer line cannot be deleted',
        'Lines of a posted transfer are historical. The remedy is an '
        'opposite transfer.'),
    'DQ-0405': ('Posted count session is a historical snapshot',
        'A posted count session cannot be edited. The remedy is a '
        'later adjustment session.'),
    'DQ-0406': ('Posted count session cannot be deleted',
        'A posted count session is historical, and its settlement is '
        'by return, not deletion.'),
    'DQ-0407': ('Line of a posted session is a historical snapshot',
        'Lines of a posted session are frozen. Correct with a later '
        'session.'),
    'DQ-0408': ('Line of a posted session cannot be deleted',
        'Lines of a posted session are historical. The remedy is a '
        'later session.'),
    'DQ-0501': ('Posted stock order is a historical snapshot',
        'A posted stock order cannot be edited. The remedy is an '
        'opposite order.'),
    'DQ-0502': ('Posted stock order cannot be deleted',
        'A posted stock order is historical; reversal is by return, '
        'not deletion.'),
    'DQ-0503': ('Stock order line is a historical snapshot',
        'Lines of a posted stock order are frozen. Correct with an '
        'opposite order.'),
    'DQ-0504': ('Stock order line cannot be deleted',
        'Lines of a posted stock order are historical. The remedy is '
        'an opposite order.'),
    'DQ-0505': ('Assembly document is a historical snapshot',
        'A posted assembly document cannot be edited. The remedy is a '
        'reverse document.'),
    'DQ-0506': ('Assembly document cannot be deleted',
        'An assembly document is historical; the remedy is a reverse '
        'document only.'),
    'DQ-0507': ('Assembly line is a historical snapshot',
        'Lines of a posted assembly are frozen. Correct with a '
        'reverse document.'),
    'DQ-0508': ('Assembly line cannot be deleted',
        'Lines of a posted assembly are historical. The remedy is a '
        'reverse document.'),
    'DQ-0509': ('Saved exchange rate cannot be edited',
        "Daily exchange rates are historical. Enter a new rate for "
        "the operation's day."),
    'DQ-0510': ('Saved exchange rate cannot be deleted',
        'The exchange-rate log is historical. Enter a new rate; do '
        'not delete the old one.'),
    'DQ-0601': ('Closed period: no posting inside it',
        'The period was closed for the year. Redo the operation in an '
        'open period or reopen the year.'),
    'DQ-1001': ('Invoice validation rejected',
        'The invoice did not pass its accounting check. Review the '
        'rejection detail shown with it.'),
    'DQ-1002': ('Voucher validation rejected',
        'The voucher did not pass its check. Review the rejection '
        'detail shown with it.'),
    'DQ-1003': ('Box transfer rejected',
        'The box transfer did not pass its check. Review the '
        'rejection detail shown with it.'),
    'DQ-1004': ('Cash adjustment rejected',
        'The adjustment did not pass its check. Review the rejection '
        'detail shown with it.'),
    'DQ-1005': ('Negative balance rejected',
        'A negative quantity or amount was not accepted. Check '
        'availability before the operation.'),
    'DQ-1006': ('Period closing rejected',
        'The period closing did not complete. Review the rejection '
        'detail shown with it.'),
    'DQ-1007': ('Year closing rejected',
        'The year closing did not complete. Review the rejection '
        'detail shown with it.'),
    'DQ-1008': ('Recipe validation rejected',
        'The assembly recipe did not pass its check. Review its '
        'components and quantities.'),
    'DQ-1009': ('Assembly validation rejected',
        'The assembly document did not pass its check. Review the '
        'rejection detail shown with it.'),
    'DQ-1010': ('Count validation rejected',
        'The count session did not pass its check. Review its lines '
        'and quantities.'),
    'DQ-1011': ('Stock order validation rejected',
        'The stock order did not pass its check. Review the rejection '
        'detail shown with it.'),
    'DQ-1012': ('Transfer validation rejected',
        'The warehouse transfer did not pass its check. Review its '
        'lines and warehouses.'),
    'DQ-1013': ('Report validation rejected',
        'Report inputs are missing or invalid. Review your selections '
        'and regenerate.'),
    'DQ-1014': ('Backup encryption error',
        'The encryption key is wrong or the backup file is corrupt. '
        'Check the key and the file.'),
    'DQ-1015': ('Item image error',
        'The image could not be read or saved. Check the file and '
        'try again.'),
    'DQ-1101': ('Database newer than the app',
        'This device opened the database with a newer version. '
        'Update the app here and do not delete anything.'),
    'DQ-1102': ('Packing factor frozen',
        'A packing-level factor was used in snapshots. It cannot be '
        'edited after first use.'),
    'DQ-1103': ('Ledger engine validation rejected',
        'The entry did not pass the engine check. Review the '
        'rejection detail shown with it.'),
    'DQ-1104': ('Backup corrupt or not a backup',
        'The restore file is not a valid Diqqah backup. Verify the '
        'file and try again.'),
    'DQ-1105': ('Backup schema newer than the app',
        'The backup is from a newer version. Update the app, then '
        'restore.'),
    'DQ-1106': ('Import execution failed',
        'The database changed between preview and approval, or a '
        'write failed — nothing was written. Preview again and '
        'approve anew.'),
    'DQ-1107': ('No approval without a fresh backup',
        'Import is not approved before a successful fresh backup. '
        'Check the backup folder and try again.'),
    'DQ-1108': ('Encrypted log corrupt or tampered',
        'The integrity tag of the event or error log failed — '
        'evidence of tampering or corruption. Make a backup and '
        'contact support.'),
    'DQ-1119': ('Event log cannot be edited',
        'The event log is append-only history — what was logged is '
        'never edited. If this appears during normal use, share the '
        'text from diagnostics.'),
    'DQ-1120': ('Event log cannot be deleted',
        'The event log is append-only with no deletion. Size is '
        'managed from storage management only when needed.'),
    'DQ-1121': ('Error log cannot be edited',
        'The error log is append-only history — old messages are '
        'never edited. Share them from diagnostics as they are.'),
    'DQ-1122': ('Error log cannot be deleted',
        'The error log is append-only with no deletion. Size is '
        'managed from storage management only when needed.'),
    'DQ-1123': ('Backup could not complete',
        'Creating, verifying or deleting the backup failed. Review '
        'the message, try again and check disk space.'),
    'DQ-1124': ('Partial failure migrating images',
        'Some item images are not yet encrypted — migration retries '
        'automatically at next launch, so nothing is lost.'),
    'DQ-1125': ('Failed to load log root from vault',
        'Event and error logs remained under the embedded legacy '
        'root — a documented downgrade, not data loss. Restart; if '
        'it repeats, share diagnostics.'),
    'DQ-1126': ('Orphan rows with broken references',
        'The v43 key sweep found rows referencing missing parents. '
        'Nothing is deleted by the migration and existing data is '
        'preserved — share diagnostics with support.'),
    'DQ-1109': ('Not a sync bundle, or its envelope is corrupt',
        'Missing DIQQSYNC header, or the envelope integrity tag '
        'failed. Make sure the file is a Diqqah sync bundle and try '
        'again.'),
    'DQ-1110': ('Sync bundle tampered',
        'The bundle signature or its events digest failed — tampering '
        'or transfer corruption. Take a fresh bundle from the source '
        'device and reject this one.'),
    'DQ-1111': ('Sync bundle structure invalid',
        'A format version or field is missing, a sequence break or a '
        'duplicate inside the bundle. A bundle from a newer version '
        'needs the app updated first.'),
    'DQ-1112': ('Sync bundle from another company',
        'The bundle belongs to a company other than your current one. '
        'Switch company or take a bundle from a device of your '
        'company.'),
    'DQ-1113': ('Sync adapter connection failed',
        'The server did not respond or the TLS handshake failed. '
        'Check the network and server address and try again — your '
        'local work is untouched.'),
    'DQ-1114': ('Sync server refused the operation',
        'The server refused explicitly (permissions or data '
        'rejected). Check your access and the rejection message — '
        'nothing was written anywhere.'),
    'DQ-1115': ('Sync bundle parts missing or conflicting',
        'A split bundle imports all its parts in order per §10 — '
        'fetch the missing parts from the source device, or the '
        'bundle is not split, so import it as one file.'),
    'DQ-1116': ('Join code rejected',
        'The code is unknown, expired (24 hours), already consumed '
        'or malformed. Ask the manager for a fresh code from their '
        'trusted device.'),
    'DQ-1117': ('Revoked device attempting sync',
        "This device's access is revoked immediately and its work is "
        'rejected — its event history remains without deletion per '
        'م-33. Re-trusting is an explicit manager decision.'),
    'DQ-1118': ('Archive is not a standard encrypted backup',
        'Cloud archiving keeps the same backup format as the local '
        'restore gate with no second mechanism — the rejected file '
        'is not a Diqqah encrypted backup of its current version.'),
    'DQ-0701': ('Order lines frozen',
        'Order lines cannot be edited after confirmation. Cancel the '
        'order and create a new one if you need changes.'),
    'DQ-0702': ('Confirmed order frozen',
        'A confirmed order is edited only by changing its state. '
        'Cancel it and create a new one if you need a correction.'),
    'DQ-0703': ('Order state transition not allowed',
        'An order moves: draft to confirmed or cancelled, and '
        'confirmed to closed or cancelled — no return from the final '
        'state.'),
    'DQ-0704': ('Deleting a confirmed order is forbidden',
        'A confirmed order deletes; it is never deleted — use '
        'cancellation from the order screen.'),
    'DQ-0705': ('Order with no lines',
        'Confirming an order requires at least one item line, a '
        'party and valid quantities.'),
    'DQ-0706': ('Closing an order with a remaining quantity above zero',
        'The order closes after it is fulfilled in full by invoices — '
        'convert the remainder to an invoice first.'),
    'DQ-1016': ('Order engine validation',
        'The order did not pass the engine check. Review the '
        'rejection detail shown with it.'),
    'DQ-0901': ('Quotation validation rejected',
        'The quotation did not pass its check. Review the rejection '
        'detail shown with it.'),
    'DQ-0902': ('Quotation state transition not allowed',
        'A quotation moves: draft to sent to accepted or rejected, '
        'and the accepted one converts alone. No return from the '
        'final state.'),
    'DQ-0903': ('Quotation not convertible to an invoice',
        'Conversion is from the accepted state only. Send the '
        'quotation, await acceptance, then convert.'),
    'DQ-0904': ('Post-draft quotation frozen',
        'What went out to the party is untouchable. Create a new '
        'quotation if you need a change.'),
    'DQ-1017': ('Import file is not valid UTF-8',
        'Encoding is strict with no guessing. From Excel: Save As → '
        'CSV UTF-8, then try again.'),
    'DQ-1018': ('Unknown import template',
        'The header identifies the template and its version. '
        'Download the blank template from the import screen and '
        'fill it as structured.'),
    'DQ-1019': ('Unknown file delimiter',
        "No comma or semicolon matches the template's column count "
        'across all rows — use the template downloaded from the '
        'app.'),
    'DQ-1020': ('Import row rejected',
        'Review the rejection detail in the error report: row '
        'number, column, value and suggested action.'),
    'DQ-1021': ('Missing reference in import',
        'A value points to an undefined currency. Add the currency '
        'from the currencies screen or fix the code.'),
    'DQ-1022': ('Internal duplicate in the import file',
        'The code or name is duplicated within the same file — a '
        'fatal error. Unify the rows and import again.'),
    'DQ-1023': ('Conflict with existing data',
        'The name is used by another entity with a different code. '
        'Change the name or use the update policy.'),
    'DQ-1024': ('Import file exceeds the limit',
        'The limit is 10,000 rows per unit. Split the file into '
        'smaller ones and import them one by one.'),
    'DQ-1025': ('Opening entry is not the earliest posted',
        "A posted entry exists that is not preceded by the opening "
        "entry's date. Advance its date before the earliest posted "
        'entry, or import into a fresh database before any '
        'posting.'),
    'DQ-1026': ('Invalid opening date',
        'The date is not a valid ISO date or is not covered by an '
        'open period. Enter the start of an open fiscal year in its '
        'full format.'),
    'DQ-1027': ('Sign-in temporarily locked',
        'Repeated failed sign-in attempts locked the device gate '
        'temporarily. Wait for the displayed period to end, then '
        'try again.'),
    'DQ-0999': ('Unclassified error',
        'An error outside the known codes. Share its text from the '
        'diagnostics screen so it gets a code in a coming batch.'),
}


def camel(key):
    return ''.join(p.capitalize() for p in key.split('_'))


def build_ar_block():
    L = [SECTION]
    L.append('  // ── الاستهلاك 1: تسميات الوحدات والبوابات الفرعية '
             'ولسان ملخص الدور (كانت بالمجال) ──')
    for key, text in extract_map(PERMS, 'moduleLabels'):
        L.append(const_member('moduleLabel' + camel(key), text))
    for key, text in extract_map(PERMS, 'subGateLabels'):
        L.append(const_member(
            'subGateLabel' + SUBGATE_KEY_NAMES[key], text))
    for key, text in extract_map(PERMS, 'subGateHints'):
        L.append(const_member(
            'subGateHint' + SUBGATE_KEY_NAMES[key], text))
    L.append(const_member('rolesSummaryAll', 'كل الوحدات'))
    L.append(const_member('rolesSummaryNone', 'لا وحدات'))
    L.append(fn_member('rolesSummaryWithGates', 2, '${p1} + ${p2}'))
    L.append(const_member('rolesSummarySeparator', '، '))
    L.append('')
    L.append('  // ── الاستهلاك 2: تسميات أنواع المستندات وحالاتها '
             'ولسان الاستلام (كانت بالمحرك) ──')
    for key, text in extract_map(JOURNAL, 'sequenceKindLabels'):
        L.append(const_member('docKind' + camel(key), text))
    L.append(fn_member('docLabelNumbered', 2, '${p1} ${p2}'))
    L.append(fn_member('docLabelDraft', 1, '${p1} — مسودة'))
    L.append(fn_member('voucherLabelHeldDraft', 1, '${p1} — معلّق في الطريق'))
    L.append(fn_member('voucherDirectAccountLabel', 1, 'حساب ${p1}'))
    L.append(const_member('docStateDraft', 'مسودة'))
    L.append(const_member('docStatePostedM', 'مرحّل'))
    L.append(const_member('docStatePostedF', 'مرحّلة'))
    L.append(const_member('voucherStateRejected', 'مرفوض'))
    L.append(const_member('voucherStateHeld', 'معلّق — في الطريق'))
    L.append(const_member('invoiceStatePaid', 'مدفوعة'))
    L.append(const_member('invoiceStatePartiallyPaid', 'جزئية'))
    L.append(const_member('invoiceReceiptFull', 'مكتمل الاستلام'))
    L.append(fn_member('invoiceReceiptPartial', 2,
                       'جزئي: مستلم ${p1} من ${p2}'))
    L.append(const_member('invoiceReceiptNone', 'غير مستلم'))
    L.append(const_member('cashAdjustmentDirectionShortage', 'عجز'))
    L.append(const_member('cashAdjustmentDirectionOverage', 'زيادة'))
    L.append('')
    L.append('  // ── الاستهلاك 3: كتالوج الأخطاء ثنائي اللغة — عنوان '
             'كل رمز وإرشاده (كان بالمحرك — سلطة الترقيم باقية به '
             'واللسان هنا) ──')
    for code, title, guidance in extract_catalog(CODES):
        slug = code.replace('DQ-', 'dq')
        L.append(const_member(slug + 'Title', unescape_dart(title)))
        L.append(const_member(slug + 'Guidance', unescape_dart(guidance)))
    return '\n'.join(L)


def build_en_block():
    L = [SECTION]
    L.append('  // ── Consumption 1: module & sub-gate labels and role '
             'summary wording (were in the engine) ──')
    for key, _ in extract_map(PERMS, 'moduleLabels'):
        L.append(const_member('moduleLabel' + camel(key), MODULE_EN[key]))
    for key, _ in extract_map(PERMS, 'subGateLabels'):
        L.append(const_member(
            'subGateLabel' + SUBGATE_KEY_NAMES[key], SUBGATE_LABEL_EN[key]))
    for key, _ in extract_map(PERMS, 'subGateHints'):
        L.append(const_member(
            'subGateHint' + SUBGATE_KEY_NAMES[key], SUBGATE_HINT_EN[key]))
    L.append(const_member('rolesSummaryAll', 'All modules'))
    L.append(const_member('rolesSummaryNone', 'No modules'))
    L.append(fn_member('rolesSummaryWithGates', 2, '${p1} + ${p2}'))
    L.append(const_member('rolesSummarySeparator', ', '))
    L.append('')
    L.append('  // ── Consumption 2: document kind & state labels and '
             'receipt wording (were in the engine) ──')
    for key, _ in extract_map(JOURNAL, 'sequenceKindLabels'):
        L.append(const_member('docKind' + camel(key), KIND_EN[key]))
    L.append(fn_member('docLabelNumbered', 2, '${p1} ${p2}'))
    L.append(fn_member('docLabelDraft', 1, '${p1} — Draft'))
    L.append(fn_member('voucherLabelHeldDraft', 1, '${p1} — Held in transit'))
    L.append(fn_member('voucherDirectAccountLabel', 1, 'Account ${p1}'))
    L.append(const_member('docStateDraft', 'Draft'))
    L.append(const_member('docStatePostedM', 'Posted'))
    L.append(const_member('docStatePostedF', 'Posted'))
    L.append(const_member('voucherStateRejected', 'Rejected'))
    L.append(const_member('voucherStateHeld', 'Held — in transit'))
    L.append(const_member('invoiceStatePaid', 'Paid'))
    L.append(const_member('invoiceStatePartiallyPaid', 'Partial'))
    L.append(const_member('invoiceReceiptFull', 'Fully received'))
    L.append(fn_member('invoiceReceiptPartial', 2,
                       'Partial: received ${p1} of ${p2}'))
    L.append(const_member('invoiceReceiptNone', 'Not received'))
    L.append(const_member('cashAdjustmentDirectionShortage', 'Shortage'))
    L.append(const_member('cashAdjustmentDirectionOverage', 'Overage'))
    L.append('')
    L.append('  // ── Consumption 3: bilingual error catalog — title and '
             'guidance per code (numbering authority stays in the '
             'engine; the wording lives here) ──')
    for code, _, _ in extract_catalog(CODES):
        slug = code.replace('DQ-', 'dq')
        t, g = CATALOG_EN[code]
        L.append(const_member(slug + 'Title', t))
        L.append(const_member(slug + 'Guidance', g))
    return '\n'.join(L)


def patch(path, block):
    src = io.open(path, encoding="utf-8").read()
    assert src.rstrip().endswith('}'), path
    idx = src.rstrip().rfind('\n}')
    out = src[:idx + 1] + block + '\n}\n'
    io.open(path, 'w', encoding="utf-8").write(out)
    print('patched:', path)


if __name__ == '__main__':
    patch(AR_FILE, build_ar_block())
    patch(EN_FILE, build_en_block())
