#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س309 (د2 من طابور ما بعد الهوية — نقاش المالك 2026-12-10): حارس
«لا شرح داخل الواجهة» بCI.

القانون المرقّم (D-320 بلسان الطابور المعتمد): **«لا شرح داخل الواجهة
إلا بقرار مرقّم من المالك»** — فالدليل مرجعه الخارجي (دليل المستخدم
docs/manuals/04) لا شروح ثابتة داخل الشاشات.

يحرس ثلاث طبقات (بوابةٌ لا تفشل ليست بوابات — عرف السجل):
(1) مفاتيح الشروح المحذوفة (66 مفتاحاً — الـ41 helperText الثابتة
    والبطاقات الثلاث «كيف يعمل؟» وشروحها والشروح الثابتة بالإعدادات):
    لا يجوز عودة أيٍّ منها لفهارس l10n الثلاثة — قائمة الاستثناء
    **فارغة عمداً** (تُمدّ حصراً بقرار مرقّم جديد من المالك يسجَّل
    هنا بسنده).
(2) صنف الكشف التدريجي ExplanationDisclosure محذوف كاملاً — لا
    يجوز عوده لشيفرة الواجهة.
(3) خانة helperText حصراً للتعبير الحي (بيانات أو خطأ): لا يُقبل
    ثابت ساكن (S.key المجرد أو النص الحرفي) — الباقيات ست حصراً
    (وسم مصدر السعر والضريبة واسم الوحدة والافتراضي ISO وحالة لا
    وحدات وخطأ النسبة) وكلها تعبير حي.

الحدود الصادقة: الحارس يحرس المكتشف آلياً (المفاتيح المحذوفة والصنف
المحذوف وخانة helperText) — شرحٌ جديدٌ بمفتاح جديد بغير helperText
وبغير الكشف يُحكم بالقانون الإجرائي (القرار المرقّم) لا بمسح آلي.
"""
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L10N = os.path.join(ROOT, "packages", "app", "lib", "l10n")
APP_LIB = os.path.join(ROOT, "packages", "app", "lib")

# (1) مفاتيح الشروح المحذوفة بد2 (س309) — 66 مفتاحاً.
BANNED_KEYS = [
    "adoptLastPriceBody", "agentCollectionsBody", "allowDraftOverStockBody",
    "appFontBody", "assemblyComponentsNote", "bankNameFieldHelper",
    "boxesAccountNote", "companyDataBody", "costMechanismCardBody",
    "currenciesBody", "dataImportBody", "dataImportMigrationBody",
    "diagnosticsBody", "displayDensityBody", "draftsHoldStockBody",
    "freeLineSettingBody", "fullBackupBody", "fullBackupBodyLong",
    "fullRestoreBody", "hideExplanation", "hijriBesideGregorianBody",
    "howItWorks", "idleLockBody", "importOpeningDateNote",
    "integrityChecksBody", "itemImagesInPrintsBody",
    "itemTaxRateHint", "itemsBaseUnitIntegersNote", "itemsCategoryNote",
    "itemsCodeEditableNote", "itemsCodeRequiredNote", "itemsInBaseUnit",
    "itemsMinLevelNote", "itemsNameHint", "itemsPackGroupNote",
    "itemsPriceMinorIntHint", "itemsSalePriceNote", "itemsServiceCostEmpty",
    "languageSettingBody", "lineNotesSettingBody", "numberingBody",
    "partiesCreditLimitHint", "partiesCurrencyNote", "partiesNameHint",
    "partiesNumberEditableNote", "partiesNumberSuggestionNote",
    "partiesPaymentDaysHint", "periodsReopenReasonHint",
    "priceTiersCardBody", "priceUpdatePercentHint",
    "priceUpdateScopeNote", "priceUpdateTargetNote", "rolesNameHint",
    "salesDraftsBody", "scheduledBackupBody", "scheduledBackupPeriods",
    "searchOrderSettingBody", "standaloneImagesBody",
    "statementBalanceHelper", "stockDocsInReasonHint",
    "stockDocsOutReasonHint", "stockDocsUnitHint", "syncRevokeReasonHint",
    "taxRatesCardBody", "themeBody", "unitGroupsNameHint",
]
assert len(BANNED_KEYS) == 66, len(BANNED_KEYS)

# قائمة الاستثناء — فارغة عمداً (D-320): لا يُمدّ إلا بقرار مرقّم من
# المالك يُسجَّل هنا بسنده وبتاريخه.
EXCEPTIONS = {}  # مفتاح -> رقم القرار الداعم لوجوده


def main():
    problems = []

    # (1) المفاتيح المحظورة لا تعود للفهارس.
    for fname in ("strings_ar.dart", "strings_en.dart", "app_strings.dart"):
        path = os.path.join(L10N, fname)
        src = io.open(path, encoding="utf-8").read()
        for key in BANNED_KEYS:
            if key in EXCEPTIONS:
                continue
            if re.search(r"\b%s\b" % re.escape(key), src):
                problems.append(
                    "مفتاح شرح محذوف عاد للفهرس %s: %s (د2/س309 — لا "
                    "عودة إلا بقرار مرقّم)" % (fname, key))

    # (2) صنف الكشف التدريجي لا يعود لشيفرة الواجهة.
    for dirpath, _, files in os.walk(APP_LIB):
        for f in files:
            if not f.endswith(".dart"):
                continue
            src = io.open(os.path.join(dirpath, f), encoding="utf-8").read()
            if "ExplanationDisclosure" in src:
                problems.append(
                    "ExplanationDisclosure ب%s — صنف الكشف محذوف بد2 "
                    "(س309) ولا يعود إلا بقرار مرقّم" % f)

    # (3) helperText حصراً بتعبير حي — لا ثابت ساكن ولا نص حرفي.
    static_const = re.compile(r"^S\.\w+$")
    bare_literal = re.compile(r"^(?:'[^']*'|\"[^\"]*\")$")
    for dirpath, _, files in os.walk(APP_LIB):
        for f in files:
            if not f.endswith(".dart"):
                continue
            path = os.path.join(dirpath, f)
            lines = io.open(path, encoding="utf-8").readlines()
            for i, line in enumerate(lines):
                if "helperText" not in line or "helperTextStyle" in line:
                    continue
                m = re.search(r"helperText\s*:\s*(.*)$", line)
                if not m:
                    continue
                expr = m.group(1).strip().rstrip(",").strip()
                # تعبير ممتد؟ — يُلحق حتى سطر يُغلق الفاصلة/القوس.
                if expr and not expr.endswith((",", ")", " null", "?")):
                    j = i + 1
                    while j < len(lines):
                        nxt = lines[j].strip().rstrip(",").strip()
                        expr = (expr + " " + nxt).strip()
                        if lines[j].rstrip().endswith((",", ")")):
                            break
                        j += 1
                if static_const.match(expr) or bare_literal.match(expr):
                    problems.append(
                        "helperText ثابت ساكن ب%s سطر %d: %s — الخانة "
                        "للبيانات والخطأ حصراً (د2/س309 — البديل "
                        "suffixText لوسوم البيانات)" % (f, i + 1, expr))

    if problems:
        sys.stdout.write("حارس لا شرح داخل الواجهة (س309): RED\n")
        for p in problems:
            sys.stdout.write("  - %s\n" % p)
        return 1
    sys.stdout.write(
        "حارس لا شرح داخل الواجهة (س309): CLEAN — "
        "المفاتيح الـ66 مقبرة والكشف معدوم وhelperText حي كله "
        "وقائمة الاستثناء فارغة (قانون D-320)\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
