import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

// ignore: implementation_imports
// نمط gsub_font ذاته: طبقة pdf الداخلية بلا واجهة عامة للفحص —
// مشغّل ترتيب الكلمات (logicalToVisual) يقرأ من مصدره للمعايرة.
import 'package:pdf/src/pdf/font/bidi_utils.dart' show logicalToVisual;

import 'package:diqqah_app/gsub_engine.dart';
import 'package:diqqah_app/gsub_font.dart';
import 'package:diqqah_app/print_service.dart';

/// اختبارات س414 (جلسة المعالجة س413 — بأمر المالك «وحد آلية الطباعة
/// بين الخطوط كلها» و«لا بد من علاج الطباعة فهو أمر ضروري»):
///
/// 1. **التوحيد**: العائلات الست كلها بمسار GSUB/CID الواحد (كان
///    الداخلان Rubik وReadex Pro وحدهما عليه والأربع الآمنة بمسار
///    pdf الداخلي الذي انعكس بترتيب الكلمات على جهاز المالك).
/// 2. **ترتيب الكلمات البصري**: قلب ترتيب الكلمات بأيدينا في
///    shapeToCarriers — السلسلة الناقلة بصرية كاملة فلا يوكل ترتيبها
///    للمكتبة (علة الداخلين: «الفواتير سجل» بدل «سجل الفواتير»).
/// 3. **توافق المشغّل**: logicalToVisual يقلب كلمات الناقلات إلى
///    ترتيبها المنطقي ويحفظ داخل الكلمة — فيطابق سلوك النص الخام
///    وتضع تخطيطة RTL الكلمة الأولى أقصى اليمين فيُقرأ صواباً.
/// 4. **الطباعة الطويلة (PD-1)**: صفحات متعددة بعد أن كانت الصفحة
///    المفردة تسقط الجدول الأطول منها كله مع كل ما بعده (مسبار س413
///    بكل العائلات الست: 120 سطراً → ورقة بالعنوان والعلامة فقط —
///    عين تقرير المالك: ملف بسطرين لا ثالث لهما).
/// 5. **السجل الفارغ**: ورقة واحدة صريحة لا ملفاً معرَّى المحتوى.
///
/// كُتبت حمراء أولاً بعرف الدفعات القائم (اختبار أحمر أولاً) —
/// والتوليد النقي يستدعي rootBundle فالربط مهيأ (درس CI الموثق).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('التوحيد: العائلات الست كلها بمسار GSUB/CID (CIDFontType2 بالملف)',
      () async {
    for (final key in const [
      'sahel',
      'plex',
      'noto',
      'vazir',
      'rubik',
      'readex',
    ]) {
      final bytes = await buildDocumentPdf(
        title: 'سجل الفواتير',
        headerPairs: const [],
        columns: const ['الصنف', 'المبلغ'],
        rows: const [
          ['زيت', '300.00'],
        ],
        footerPairs: const [],
        format: resolvePageFormat(docKind: 'report'),
        fontKey: key,
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-',
          reason: 'العائلة $key تولّد PDF صحيحاً');
      expect(String.fromCharCodes(bytes).contains('/CIDFontType2'), isTrue,
          reason: 'س414: العائلة $key بمسار GSUB/CID الموحد — لا TtfWriter');
    }
  });

  test('ترتيب الكلمات البصري: ناقلات «سجل الفواتير» بصرية كاملة', () async {
    final data = await rootBundle.load('assets/fonts/Sahel-Regular.ttf');
    final font = GsubFont(GsubShapingEngine.parse(data));

    final carriers = font.shapeToCarriers('سجل الفواتير');
    final tokens = carriers.split(' ');

    // س414: الكلمة المنطقية الأولى (سجل) تُكتب آخر السلسلة الناقلة
    // فترسم أقصى اليمين — والثانية (الفواتير) أولاً — والتشكيل واحد
    // deterministic فالمساواة الحرفية دليل الترتيب البصري.
    expect(tokens.length, 2);
    expect(tokens[0], font.shapeToCarriers('الفواتير'),
        reason: 'الفواتير بداية السلسلة (تُقرأ من يمين الورقة أولاً)');
    expect(tokens[1], font.shapeToCarriers('سجل'),
        reason: 'سجل نهاية السلسلة (مرسومة إلى يسار الفواتير — بصري)');
  });

  test('توافق المشغّل: logicalToVisual يرجع كلمات الناقلات لترتيبها المنطقي',
      () async {
    final data = await rootBundle.load('assets/fonts/Sahel-Regular.ttf');
    final font = GsubFont(GsubShapingEngine.parse(data));
    final carriers = font.shapeToCarriers('سجل الفواتير');
    final out = logicalToVisual(carriers).split(' ');
    // س414: الناقلات تُبنى بترتيب كلمات بصري، وlogicalToVisual (بقياسه
    // المقفول) يقلب ترتيب كلماتها إلى المنطقي ويحفظ داخل الكلمة — فيطابق
    // سلوك النص العربي الخام تماماً، وتخطيطة السطر RTL بالمكتبة تضع
    // الكلمة الأولى أقصى اليمين فيُقرأ «سجل الفواتير» صواباً — لو تغير
    // سلوك logicalToVisual بترقية pdf/bidi مستقبلاً صار هذا أحمر فيجب
    // إعادة فحص بناء الناقلات.
    expect(out.length, 2);
    expect(out[0], font.shapeToCarriers('سجل'),
        reason: 'الكلمة الأولى (سجل) أولاً بعد مشغّل المكتبة — فتوضع أقصى اليمين');
    expect(out[1], font.shapeToCarriers('الفواتير'),
        reason: 'والثانية (الفواتير) بعدها إلى اليسار');
  });

  test('الطباعة الطويلة: 120 سطراً تخرج بصفحات متعددة لا بسقوط المحتوى',
      () async {
    final rows = [
      for (var i = 1; i <= 120; i++) ['بيع', '2026/$i', '15.00'],
    ];
    final bytes = await buildDocumentPdf(
      title: 'سجل الفواتير',
      headerPairs: const [],
      columns: const ['النوع', 'الرقم', 'المبلغ'],
      rows: rows,
      footerPairs: const [('العدد', '120')],
      format: resolvePageFormat(docKind: 'report'),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final pages =
        RegExp('/Type\\s*/Page(?![s])').allMatches(String.fromCharCodes(bytes)).length;
    expect(
        pages,
        greaterThan(2),
        reason: 'س413/س414: السجل الطويل يمتد بصفحات متعددة — كانت الصفحة '
            'المفردة تسقط كل ما بعد العنوان');
    expect(bytes.lengthInBytes, greaterThan(50 * 1024),
        reason: 'الجدول كامل بالملف — لا ملفاً أعزل');
  });

  test('السجل الفارغ: ورقة واحدة صريحة لا ملفاً معرَّى المحتوى', () async {
    final bytes = await buildDocumentPdf(
      title: 'سجل الفواتير',
      headerPairs: const [],
      columns: const ['النوع'],
      rows: const [],
      footerPairs: const [('العدد', '0')],
      format: resolvePageFormat(docKind: 'report'),
    );
    final s = String.fromCharCodes(bytes);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(RegExp('/Type\\s*/Page(?![s])').allMatches(s).length, 1,
        reason: 'الفراغ ورقة واحدة بسطر «لا أسطر» وسطر العدد');
  });
}
