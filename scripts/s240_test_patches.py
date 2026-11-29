#!/usr/bin/env python3
# س240 (D-244): تحويل اختبارات الجذر إلى اجتياز البوابة — كل إقلاع
# بارد يمر بشاشة الدخول بأمر المالك، فما كان «قاعدة فيها مدير:
# الرئيسية مباشرة» صار «...: البوابة أولاً»:
#   1) createManager بكلمة مزيفة ('s:h') ← createManagerWithPassword
#      (كلمة حقيقية قابلة للتحقق — helper boot_gate.dart).
#   2) إدراج unlockGate(tester) بعد ضخ الجذر واستقراره.
#   3) عتبة ترقية الكلمة على قاعدة الاختبار (60) في كتل الاختبارات
#      المتأثرة حصراً (لا كتل أول تشغيل الفارغة).
# يعمل على كتل testWidgets حصراً ويطبع تقرير الكتل المتأثرة التي لم
# يدخلها unlockGate (تُراجع يدوياً).
import re
import sys

FILES = [
    "test/widget_test.dart",
    "test/s202_test.dart",
    "test/s203_test.dart",
    "test/s205_test.dart",
    "test/s209_test.dart",
    "test/batch18_test.dart",
    "test/batch35_test.dart",
    "test/s221_pulse_test.dart",
    "test/theme_test.dart",
    "test/s233_test.dart",
]

RE_MANAGER = re.compile(
    r"([ \t]*)await db\.createManager\(\s*"
    r"name: 'المالك', login: 'owner', passwordHash: 's:h'\);",
    re.DOTALL,
)
RE_PUMP = re.compile(
    r"([ \t]*)await tester\.pumpWidget\(DiqqahApp\(db: db\)\);\s*\n"
    r"[ \t]*await tester\.pumpAndSettle\(\);",
)
RE_DB = re.compile(r"DiqqahDatabase\.inMemorySyncClose\(\)")


def patch(path: str) -> None:
    with open(path, encoding="utf-8") as f:
        src = f.read()
    # تقسيم إلى كتل testWidgets مع الحفاظ على الفواصل.
    parts = re.split(r"(?=\btestWidgets\()", src)
    out, touched, missing = [], 0, []
    for part in parts:
        if "testWidgets(" not in part or "DiqqahApp(db" not in part:
            out.append(part)
            continue
        block, n = RE_MANAGER.subn(r"\1await createManagerWithPassword(db);", part)
        if n == 0:
            out.append(part)  # كتلة بلا مدير مزيف (أول تشغيل) — لا تمس
            continue
        touched += n
        block = RE_DB.sub(
            "DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60)",
            block,
        )
        block, m = RE_PUMP.subn(
            r"\1await tester.pumpWidget(DiqqahApp(db: db));\n"
            r"\1await tester.pumpAndSettle();\n"
            r"\1await unlockGate(tester);",
            block,
            count=1,
        )
        if m == 0:
            missing.append(path)
        out.append(block)
    src = "".join(out)
    if "boot_gate.dart" not in src:
        # الإلحاق بجوار استيراد test_guard أو بعد آخر استيراد.
        if "import 'test_guard.dart';" in src:
            src = src.replace(
                "import 'test_guard.dart';",
                "import 'test_guard.dart';\nimport 'boot_gate.dart';",
                1,
            )
        else:
            last = max(src.rfind("import '"), 0)
            end = src.find(";\n", last) + 2
            src = src[:end] + "import 'boot_gate.dart';\n" + src[end:]
    with open(path, "w", encoding="utf-8") as f:
        f.write(src)
    note = " — ** unlockGate مفقود: راجع يدوياً **" if path in missing else ""
    print(f"{path}: {touched} مواضع مدير{note}")


def main() -> None:
    for p in FILES:
        patch(p)


if __name__ == "__main__":
    main()
