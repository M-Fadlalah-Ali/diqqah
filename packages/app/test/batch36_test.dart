import 'package:flutter/services.dart' show rootBundle;

import 'package:flutter_test/flutter_test.dart';

import 'package:pdf/pdf.dart' show PdfPageFormat;

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_app/print_service.dart' show buildDocumentPdf;
import 'package:diqqah_app/ui_fonts.dart';

import 'test_guard.dart';

/// اختبارات س158 — دفعة الخطوط بقرار D-212 (بلفظ المالك الحرفي:
/// «انقل الخطين ومحرك gsub إلى الأفكار التطويرية المؤجلة — أدرج
/// الخطوط المتبقية») ثم المحدّثة بقرار المالك 2026-12-10 «الخطان،
/// أدرجهما مع المحرك gsub»: المكتبة المدمجة صارت ست عائلات (ساحل
/// الافتراضي وIBM Plex Sans Arabic وNoto Sans Arabic وVazirmatn
/// + الداخلان Rubik وReadex Pro بمحرك التشكيل GSUB النقي
/// lib/gsub_engine.dart عبر جسر lib/gsub_font.dart فصحت طباعتهما
/// بلا أشكال عرض جاهزة — العلة الجذرية للنكسر القديم) وتجوال خرج
/// بأصوله ورخصته بD-212 فترحّل محفوظه إلى ساحل إقلاعاً.
///
/// الحارس الطباعي الجديد يمارس العربية الحية كما تُطبع فعلاً بكل
/// خيار من الخيارات الستة (الأربعة بأشكال العرض الجاهزة والداخلان
/// بمحرك GSUB) — أي غياب رمز يرمي استثناء Missing glyph (بالمسار
/// القائم) أو نكسر تشكيل (بمسار المحرك) فيُحمرّ الجولة قبل أن يصل
/// للمالك (نص التقرير §6.2). والنواقص الهامشية الموثقة (الشدة
/// المركبة FC5E-FC63 وأشكال الفارسية في بلكس ووزيرمتن) خارج
/// المحتوى الحي عمداً — نصوص الإنتاج بلا تشكيل غالباً والتقرير حكم
/// عليها هامشية بحدوده الصادقة §9.
void main() {
  installTestTimeoutGuard();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    appFontChoice.value = kDefaultFontKey;
  });

  test('D-212 (ومُحدّث بقرار المالك 2026-12-10 «الخطان، أدرجهما مع '
      'المحرك gsub»): أصول الخط الست موجودة Regular/Bold ورخصها الست '
      'مرفقة، وأصول تجوال ورخصته حذفت لا تُحمَّل', () async {
    for (final family in <String>[
      'Sahel',
      'IBMPlexSansArabic',
      'NotoSansArabic',
      'Vazirmatn',
      'Rubik',
      'ReadexPro',
    ]) {
      for (final suffix in const ['-Regular.ttf', '-Bold.ttf']) {
        final data = await rootBundle.load('assets/fonts/$family$suffix');
        expect(data.lengthInBytes, greaterThan(10000),
            reason: '$family$suffix أصل مدمج حقيقي');
      }
    }
    for (final license in <String>[
      'LICENSE-sahel.txt',
      'LICENSE-ibmplexsansarabic.txt',
      'LICENSE-notosansarabic.txt',
      'LICENSE-vazirmatn.txt',
      'LICENSE-rubik.txt',
      'LICENSE-readexpro.txt',
    ]) {
      final data = await rootBundle.load('assets/fonts/$license');
      expect(data.lengthInBytes, greaterThan(1000),
          reason: '$license رخصة مرفقة التزاماً بها');
    }
    var tajawalThrew = false;
    try {
      await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    } catch (_) {
      tajawalThrew = true;
    }
    expect(tajawalThrew, isTrue,
        reason: 'تجوال خرج بD-212 — أصوله حذفت فلا تُحمَّل');
    var tajawalLicenseThrew = false;
    try {
      await rootBundle.load('assets/fonts/LICENSE-tajawal.txt');
    } catch (_) {
      tajawalLicenseThrew = true;
    }
    expect(tajawalLicenseThrew, isTrue,
        reason: 'ورخصته حذفت معه فلا أثر لها');
  });

  test('D-212: الترحيل الصامت — المحفوظ القديم tajawal يعود ساحل فوراً '
      'ويُكتب المحفوظ من جديد فلا يُعاد الترحيل كل إقلاع، والخيار '
      'السليم يمر بلا مساس', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kFontChoicePrefsKey: kFontLegacyTajawal,
    });
    await loadFontChoice();
    expect(appFontChoice.value, kDefaultFontKey,
        reason: 'صاحب الخط المحذوف يعود الافتراضي بلا كسر سلوك');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kFontChoicePrefsKey), kDefaultFontKey,
        reason: 'المحفوظ هُجر إلى ساحل فلا إعادة ترحيل كل إقلاع');
    // الخيار السليم من الخيارات الجديدة يمر كما هو.
    SharedPreferences.setMockInitialValues(<String, Object>{
      kFontChoicePrefsKey: kFontVazir,
    });
    await loadFontChoice();
    expect(appFontChoice.value, kFontVazir);
    // والداخلان بمحرك GSUB (2026-12-10) يمرّان كذلك.
    SharedPreferences.setMockInitialValues(<String, Object>{
      kFontChoicePrefsKey: kFontRubik,
    });
    await loadFontChoice();
    expect(appFontChoice.value, kFontRubik);
    SharedPreferences.setMockInitialValues(<String, Object>{
      kFontChoicePrefsKey: kFontReadex,
    });
    await loadFontChoice();
    expect(appFontChoice.value, kFontReadex);
  });

  test('D-212/2026-12-10 الحارس الطباعي: توليد PDF عربي حي كامل بكل '
      'خيار من الستة (الأربعة بأشكال العرض والداخلان بمحرك GSUB) — أي '
      'غياب رمز يرمي Missing glyph فيحمرّ الجولة '
      '(عقد D-104 خيار واحد يحكم العرض والطباعة معاً)', () async {
    for (final (key, label) in kFontChoices) {
      final bytes = await buildDocumentPdf(
        title: 'فاتورة مبيعات رقم 26000123',
        headerPairs: const [
          ('التاريخ', '2026-11-17'),
          ('العميل', 'مؤسسة النور للألبان'),
        ],
        columns: const ['الصنف', 'الكمية', 'الإجمالي'],
        rows: const [
          ['لبان حملي فاخر', '12', '36,000'],
          ['أرز بسمتي أصلان', '5', '11,250'],
          ['زيت زيتون بكر', '3', '8,400'],
        ],
        footerPairs: const [
          ('المجموع', '55,650'),
          ('تفقيط', 'خمسة وخمسون ألفاً وستمائة وخمسون ريالاً لا غير'),
        ],
        format: PdfPageFormat.a5,
        fontKey: key,
      );
      expect(bytes, isNotEmpty,
          reason: 'الطباعة بالخيار «$label» تولد PDF سليماً — '
              'واللام-ألف والتنوين وأرقام القيم كلها بلا Missing glyph');
    }
  });
}
