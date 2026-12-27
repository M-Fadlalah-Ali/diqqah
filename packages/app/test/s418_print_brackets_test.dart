import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:diqqah_app/gsub_engine.dart';
import 'package:diqqah_app/gsub_font.dart';
import 'package:diqqah_app/print_service.dart';

/// اختبارات س418 (جولة العلاج الثانية — بأمر المالك «مشكلة القوسين
/// ليست محصورة في دليل الحسابات، يمكن أن أدخل الأقواس في اسم المادة
/// فأقع في المسكلة ذاتها، او أكتبها في السطر الحر او ملاحظات
/// الفواتير أو السندات... فهي مشكلة عامة، قم بالإصلاح»): قلب أزواج
/// الأقواس الانعكاسية بنقطة التحويل الموحدة الواحدة — بالاتجاه
/// العربي حصراً — بنمط rtlColumnOrder (تحويل مشترك واحد يخدم كل نص
/// المطبوعة: أسماء الحسابات والأصناف والسطور الحرة والملاحظات).
///
/// الجذر المشخّص (س417 بند 4): القوس محرف انعكاسي لا يُعكس بالمسار
/// الموحد س414 فيُرسم مقلوباً («العملاء (ذمم مدينة)» تُرسم بالعملاء)
/// ذمم مدينة(») — والعلاج قلب الزوج بالمصدر قبل التشكيل فيرسم صواباً.
void main() {
  // درس CI الموثق بس414: rootBundle يحتاج تهيئة الاختبار الرسومية.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('س418/الأقواس: القلب بالاتجاه العربي حصراً — كل الأزواج الثلاثة',
      () {
    expect(mirrorBracketsForRtl('العملاء (ذمم مدينة)', isEnglish: false),
        'العملاء )ذمم مدينة(',
        reason: 'زوج الأقواس المستديرة يُقلب بالمصدر ليرسم صواباً');
    expect(mirrorBracketsForRtl('مواد [خام] متوفرة', isEnglish: false),
        'مواد ]خام[ متوفرة',
        reason: 'الزوج المربع يُقلب كذلك');
    expect(mirrorBracketsForRtl('مجموعة {أ} واحدة', isEnglish: false),
        'مجموعة }أ{ واحدة',
        reason: 'الزوج المعقوف يُقلب كذلك');
  });

  test('س418/الأقواس: النص بلا عربية لا يُمس — والمطبوعة الإنجليزية كذلك',
      () {
    expect(mirrorBracketsForRtl('(net 30)', isEnglish: false), '(net 30)',
        reason: 'لاتيني خالص بلا عربية: أقواسه كما كتبها صاحبها');
    expect(mirrorBracketsForRtl('1,234.50', isEnglish: false), '1,234.50',
        reason: 'الأرقام الخالصة لا عربية فيها فلا مساس (D-092)');
    expect(mirrorBracketsForRtl('العملاء (ذمم مدينة)', isEnglish: true),
        'العملاء (ذمم مدينة)',
        reason: 'مطبوعة إنجليزية باتجاه لاتيني — لا انعكاس فيه أصلاً');
  });

  test('س418/الأقواس: القلب تراجعي — قلب المقلوب يعيد الأصل', () {
    final src = 'العملاء (ذمم مدينة) [شروط] {أ}';
    final flipped = mirrorBracketsForRtl(src, isEnglish: false);
    expect(flipped, isNot(equals(src)), reason: 'القلب حصل فعلاً');
    expect(mirrorBracketsForRtl(flipped, isEnglish: false), src,
        reason: 'قلب النص المقلوب يعيد الأصل حرفاً — تناظر صادق');
  });

  test('س418/الناقل: لسان التحويل الموحد يقلب الأقواس قبل التشكيل',
      () async {
    final data = await rootBundle.load('assets/fonts/Sahel-Regular.ttf');
    final gsub = GsubFont(GsubShapingEngine.parse(data));
    // الأقواس تصير حروفاً حاملة بالناقل — فالمحك الصادق: ناقل النص
    // بأقواسه الأصلية = ناقل نصه مقلوب الأقواس (القلب قبله حرفاً).
    expect(
        shapedPdfText(gsub, 'العملاء (ذمم مدينة)', isEnglish: false),
        gsub.shapeToCarriers('العملاء )ذمم مدينة('),
        reason: 'القلب يسبق التشكيل فالناقل واحد للنص ولمقلوبه');
    expect(
        shapedPdfText(gsub, 'العملاء (ذمم مدينة)', isEnglish: false),
        isNot(equals(gsub.shapeToCarriers('العملاء (ذمم مدينة)'))),
        reason: 'بلا قلب كان الناقل غيره — فالفرق دليل العلاج');
    // وبالعربية بلا أقواس: الناقل لا يمس شيئاً (نص واحد بناقل واحد).
    final plain = shapedPdfText(gsub, 'ذمم مدينة', isEnglish: false);
    expect(plain, gsub.shapeToCarriers('ذمم مدينة'),
        reason: 'النص بلا أقواس يمر كما كان حرفاً');
  });

  test('س418/البنّاء: مطبوعة بأقواس عربية تخرج سليمة — بالعزل الخلفي',
      () async {
    final bytes = await buildDocumentPdf(
      title: 'ميزان المراجعة',
      headerPairs: const [],
      columns: const ['الحساب', 'المدين', 'الدائن'],
      rows: const [
        ['112 العملاء (ذمم مدينة)', '1,000', '—'],
        ['211 الموردون (ذمم دائنة)', '—', '2,000'],
      ],
      footerPairs: const [],
      format: PdfPageFormat.a4,
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-',
        reason: 'البنّاء الموحد خرج PDF كاملاً بأقواس عربية — والمسار '
            'ذاته العزل الخلفي التلقائي فدخلَه وخروجه دليلان معاً');
  });
}
