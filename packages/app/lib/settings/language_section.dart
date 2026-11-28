// س238 (المرحلة د-1 — D-241/3): بطاقة «اللغة والاتجاه» بالإعدادات —
// خيار المستخدم الصريح (لغة لكل مستخدم D-241/2): الاختيار يكتب مفتاح
// المستخدم الشخصي بapp_meta ويُطبَّق لحظياً بمنبّه الجذر فيستيقظ
// التطبيق كله (المحلية ثم الاتجاه تلقائياً) بلا إقلاع جديد — والمطبوعات
// تبعُع باتجاه ورقتها (D-241/3). ومبدّل بوابة الدخول يكتب المفتاح
// العام (لغة الجهاز) — فكل مستخدم بلغته على الجهاز نفسه، ومن لم يختر
// فبلغة جهازه المعتمدة فمحلية جهازه فالعربية (سلسلة الحسم الموثقة
// بl10n/language_prefs.dart).
library;

import 'package:flutter/material.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import '../l10n/app_strings.dart';
import '../l10n/language_prefs.dart' show applyUiLanguage, uiLanguage;

/// قسم اللغة والاتجاه — خيار المستخدم الصريح ببطاقة اختيار واحدة.
class LanguageSection extends StatefulWidget {
  final DiqqahDatabase db;

  const LanguageSection({super.key, required this.db});

  @override
  State<LanguageSection> createState() => _LanguageSectionState();
}

class _LanguageSectionState extends State<LanguageSection> {
  /// س238: صاحب الجلسة — لغته الشخصية هي التي تُكتب هنا (والبلاطات
  /// بنمط خيار المظهر: المعيّن بعلامة الاختيار حي من المنبّه).
  int? _userId;

  @override
  void initState() {
    super.initState();
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    try {
      final user = await widget.db.currentUser();
      if (mounted) setState(() => _userId = user?.id);
    } catch (_) {
      // بلا صاحب جلسة — الاختيار يسري بالجلسة الحية والمفتاح الشخصي
      // لا يُكتب (نمط noSessionUser الموثق: الفشل لا يُسقط الشاشة).
    }
  }

  /// س238: الاختيار — التطبيق أولاً فالجذر يستيقظ فوراً (نمط المظهر)،
  /// ثم المحفوظ الشخصي (فشله لا يرد التطبيق: خيارك حي والمحفوظ يعاد
  /// عند التغيير التالي — نمط saveThemeMode الموثق).
  Future<void> _choose(String code) async {
    applyUiLanguage(code);
    final userId = _userId;
    if (userId == null) return;
    try {
      await widget.db.setUiLanguageOfUser(userId, code);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.languageDirectionTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(S.languageSettingBody,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            // قائمة الخيارين بلسانيهما (اسم اللغة لا يترجم — عرف
            // المعايير: كل لغة تعرض اسمها بلسانها فتُعرف من قائمتها)
            // والمعيّن بعلامة الاختيار حي من المنبّه — بنمط المظهر.
            for (final (code, label, icon) in [
              ('ar', S.languageArabicName, Icons.translate),
              ('en', S.languageEnglishName, Icons.language),
            ])
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon),
                title: Text(label),
                trailing: Icon(
                  uiLanguage.value == code
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                ),
                onTap: () => _choose(code),
              ),
          ],
        ),
      ),
    );
  }
}
