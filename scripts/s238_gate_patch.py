#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""س238: ترقيع بوابة الجهاز — استخراج نصوصها إلى فهرس S (الصفر)،
ومبدّل اللغة قبل الدخول، وحسم لغة المستخدم بعد فتح جلسته."""
import io

P = "packages/app/lib/device_gate_screen.dart"
s = io.open(P, encoding="utf-8").read()

def sub(old, new, count=1):
    global s
    assert s.count(old) == count, "النص غير فريد (%d): %r" % (s.count(old), old[:60])
    s = s.replace(old, new, count)

# ── ١) الاستيرادات: فهرس الوكيل + حالة اللغة + SAr لمطابقة رسالة
#       قفل المحاولات العربية القادمة من التخزين (مطابقة عقد بيانات
#       لا نص واجهة — الرسالة عربية دوماً حتى مسح د-2). ──
sub("import 'package:diqqah_storage/diqqah_storage.dart';\nimport 'dq_log.dart';",
    "import 'package:diqqah_storage/diqqah_storage.dart';\n"
    "import 'dq_log.dart';\n"
    "import 'l10n/app_strings.dart' show S;\n"
    "import 'l10n/language_prefs.dart'\n"
    "    show applyUiLanguage, resolveUiLanguageFromDb;\n"
    "import 'l10n/strings_ar.dart' show SAr;")

# ── ٢) استخراج النصوص إلى الفهرس (نصوص الحوار الثلاثة الموجودة
#       بأعضائها القائمة: newPasswordRequired/passwordConfirmMismatch/
#       newPasswordField/confirmPasswordField/saveNewPassword). ──
sub("setState(() => _error = 'اسم الدخول إلزامي');",
    "setState(() => _error = S.gateLoginRequired);")
sub("setState(() =>\n          _error = 'كلمة المرور إلزامية — لا جلسة بلا تحقق');",
    "setState(() => _error = S.gatePasswordRequired);")
sub("e.message.startsWith('الدخول مقفل مؤقتاً بعد محاولات فاشلة')",
    "// س238: مطابقة عقد بيانات لا نص واجهة — رسالة القفل من التخزين\n"
    "          // عربية دوماً فتُقابل بالفهرس العربي (SAr) لا بالوكيل.\n"
    "          e.message.startsWith(SAr.gateLockedTemporarily)")
sub("_error = lockout ? e.message : 'بيانات الدخول غير صحيحة';",
    "_error = lockout ? e.message : S.gateWrongCredentials;")
sub("localizedReason: 'أكمل التحقق لفتح الجلسة المعلقة',",
    "localizedReason: S.gateBiometricPending,")
sub("_error = 'لم يُكمل التحقق البيومتري — أدخل كلمة المرور';",
    "_error = S.gateBiometricFailed;")
sub("setDialogState(() => error = 'الكلمة الجديدة إلزامية — لا فراغات');",
    "setDialogState(() => error = S.newPasswordRequired);")
sub("setDialogState(() => error = 'التأكيد لا يطابق الكلمة الجديدة');",
    "setDialogState(() => error = S.passwordConfirmMismatch);")
sub("title: const Text('غيّر كلمة مرورك لمتابعة الجلسة'),",
    "title: Text(S.gateMustChangeTitle),")
sub("const Text('كلمتك تحقق البوابة — اكتب الجديدة فقط.'),",
    "Text(S.gateMustChangeBody),")
sub("labelText: 'كلمة المرور الجديدة',",
    "labelText: S.newPasswordField,")
sub("labelText: 'تأكيد كلمة المرور الجديدة',",
    "labelText: S.confirmPasswordField,")
sub("child: const Text('حفظ الكلمة الجديدة'),",
    "child: Text(S.saveNewPassword),")
sub("title: const Text('بوابة الجهاز'),",
    "title: Text(S.gateTitle),")
sub("""                    Text(
                      'الجلسة مقفلة — أدخل اسم الدخول وكلمة المرور',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),""",
    """                    Text(
                      S.gateLockedSessionLine,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),""")
sub("const Text('لا مستخدمين نشطين على هذا الجهاز'),",
    "Text(S.gateNoActiveUsers),")
sub("labelText: 'اسم الدخول',",
    "labelText: S.gateLoginNameLabel,")
sub("labelText: 'كلمة المرور',",
    "labelText: S.gatePasswordLabel,")
sub("label: const Text('فتح بالبصمة'),",
    "label: Text(S.gateBiometricButton),")
sub("""                      Text(
                        'البصمة لصاحب الجلسة المعلقة حصراً — غيره ببيانات دخوله',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),""",
    """                      Text(
                        S.gateBiometricHint,
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),""")
sub("label: const Text('دخول'),",
    "label: Text(S.gateUnlockAction),")

# ── ٣) مبدّل ما قبل الدخول — فوق سطر الجلسة المقفلة. ──
sub("""                  children: [
                    Text(
                      S.gateLockedSessionLine,""",
    """                  children: [
                    // س238 (D-241/3 — المرحلة د-1): مبدّل بوابة الدخول —
                    // لغة هذا الجهاز المعتمدة (المفتاح العام، قبل أي
                    // مستخدم): يطبّق فوراً فتستيقظ البوابة والاتجاه
                    // معها (والجذر إن كان حياً) — ومن يدخل بعدُ
                    // بلغته الشخصية إن اختارها (سلسلة الحسم D-241/2).
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final (code, label) in [
                          ('ar', S.languageArabicName),
                          ('en', S.languageEnglishName),
                        ])
                          ChoiceChip(
                            label: Text(label),
                            tooltip: S.languageToggleTooltip,
                            selected: S.languageCode == code,
                            onSelected: (_) => _switchLanguage(code),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      S.gateLockedSessionLine,""")

# ── ٤) المبدّل نفسه + حسم لغة المستخدم بعد فتح جلسته (المساران). ──
sub("""  /// الفتح — الانتقال مقفلة→نشطة بنصفَيه الموثقين بالتخزين:""",
    """  /// س238 (D-241/3): مبدّل البوابة — يكتب لغة هذا الجهاز المعتمدة
  /// (المفتاح العام ui_language) ويطبّقها فوراً؛ وفشل الكتابة لا يمنع
  /// التطبيق الحي (نمط الحفظ اللاحق بsaveThemeMode الموثق).
  Future<void> _switchLanguage(String code) async {
    applyUiLanguage(code);
    try {
      await widget.db.setUiLanguageGlobal(code);
    } catch (_) {}
  }

  /// س238 (D-241/2): حسم لغة من فتح جلسته — لغته الشخصية فما فوقها
  /// (نفس سلسلة الجذر عند الإقلاع) قبل إيقاظ الجذر؛ والفشل لا يمنع
  /// الدخول (لغة البوابة باقية — درس الأمن لا يحبس الباب).
  Future<void> _applyUserLanguage(int userId) async {
    try {
      applyUiLanguage(await resolveUiLanguageFromDb(widget.db, userId: userId));
    } catch (_) {}
  }

  /// الفتح — الانتقال مقفلة→نشطة بنصفَيه الموثقين بالتخزين:""")

sub("""      await widget.db.openSession();
      if (!mounted) return;
      widget.onUnlocked();
    } catch (e) {
      // س216: الفشل العام حصراً — «بيانات الدخول غير صحيحة» بلا تفرقة""",
    """      await widget.db.openSession();
      await _applyUserLanguage(user.id);
      if (!mounted) return;
      widget.onUnlocked();
    } catch (e) {
      // س216: الفشل العام حصراً — «بيانات الدخول غير صحيحة» بلا تفرقة""")

sub("""      await widget.db.resumeSessionBiometric(userId: resumable.id);
      await widget.db.openSession();
      if (!mounted) return;
      widget.onUnlocked();""",
    """      await widget.db.resumeSessionBiometric(userId: resumable.id);
      await widget.db.openSession();
      await _applyUserLanguage(resumable.id);
      if (!mounted) return;
      widget.onUnlocked();""")

io.open(P, "w", encoding="utf-8").write(s)
print("بوابة الجهاز: استُخرجت نصوصها إلى الفهرس وأضيف المبدّل وحسم اللغة")
