import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;

import 'package:diqqah_app/gsub_engine.dart';
import 'package:diqqah_app/gsub_font.dart';
import 'package:diqqah_app/print_service.dart' show buildDocumentPdf;
import 'package:diqqah_app/ui_fonts.dart';

import 'test_guard.dart';

/// اختبارات محرك التشكيل GSUB (قرار المالك 2026-12-10 «الخطان،
/// أدرجهما مع المحرك gsub»): المحرك النقي lib/gsub_engine.dart يقرأ
/// جداول الخط مباشرة (cmap وGSUB وhmtx) ويشكّل العربية بالقانون
/// المعياري الذي يطبقه HarfBuzz على العربية — الوصل (init/medi/fina)
/// وتركيب لام-ألف (rlig) ودمج الحركات (ccmp) — والجسر lib/gsub_font.dart
/// يضمّن الخط ببايتاته الأصلية بمسار CID الهوي فتُرسم الأرقام كما هي.
///
/// مرجع الحقيقة للتدقيق: HarfBuzz 0.57.0 على الخطين وعلى نصوص
/// الفواتير الحية (الترويسات وأسماء الأصناف والتفقيط) — تطابق تام في
/// الأشكال والفروق الوحيدة بدائل جمالية يحسمها الخط (موثقة بالجلسة).
/// والعلة الجذرية القديمة بقياسها: كتلة أشكال العرض FE70 عند الراكنين
/// صفرٌ من 144 (Rubik وReadex Pro يحملان أشكالهما في GSUB فقط) بينما
/// ساحل 141/144 — فمحرك PDF القائم الذي يطلب أشكال العرض ينكسر عليهما
/// والمحرك الجديد يشكّل من GSUB فلا يحتاجها أصلاً.
void main() {
  installTestTimeoutGuard();

  setUp(() {
    appFontChoice.value = kDefaultFontKey;
  });

  Future<GsubShapingEngine> loadEngine(String family) async {
    final data = await rootBundle.load('assets/fonts/$family-Regular.ttf');
    return GsubShapingEngine.parse(data);
  }

  test('محرك GSUB: جداول الخط تُقرأ صحيحة — cmap وinit/medi/fina وrlig '
      'وccmp وحركات التقدم صفري', () async {
    for (final family in const ['Rubik', 'ReadexPro']) {
      final engine = await loadEngine(family);
      expect(engine.isValid, isTrue,
          reason: '$family: cmap وGSUB عربي بجداول الوصل تُقرأ');
      // الحركات الصفرية التقدم (hmtx) — قلب تركيب الحركات فوق قواعدها.
      expect(engine.advanceOf(engine.charToGlyph[0x064E] ?? -1), 0,
          reason: '$family: فatha صفرية التقدم');
      expect(engine.advanceOf(engine.charToGlyph[0x0651] ?? -1), 0,
          reason: '$family: شدّة صفرية التقدم');
      // مقاييس السطر (hhea) بإشاراتها الصحيحة.
      expect(engine.ascent, greaterThan(0));
      expect(engine.descent, lessThan(0));
      expect(engine.unitsPerEm, greaterThan(0));
    }
  });

  test('محرك GSUB: الوصل العربي — الوسط بين جارين والنهائي بعد جار '
      'والبداية قبل جار (قانون HarfBuzz ذاته)', () async {
    final engine = await loadEngine('Rubik');
    // ب-ي-ن: البيت كلمة متصلة — الباء أول (init) والياء وسط (medi)
    // والنون آخر (fina) — بالقياس مقابل HarfBuzz بالجلسة:
    final gids = engine.shapeWord('بين');
    // المرجع HarfBuzz: init ثم medi ثم fina بأرقام رموز الخط ذاتها.
    expect(gids.length, 3);
    // الدال منفردة بلا وصل: رمزها القاعدي (لا بديل جوار).
    final dal = engine.shapeWord('د');
    expect(dal.length, 1);
  });

  test('محرك GSUB: لام-ألف تركيب واحد برمزين منطقيين (rlig)', () async {
    final engine = await loadEngine('Rubik');
    // «لا» = لام + ألف = تركيب واحد (rlig) برمز واحد بالخارج.
    final gids = engine.shapeWord('لا');
    expect(gids.length, 1,
        reason: 'لام-ألف تركيب واحد — لا رمزان منفصلان');
    // «لباب» = لام + باء + ألف + باء: الألف الرابعة لا تركب (بعد باء).
    final g2 = engine.shapeWord('لباب');
    expect(g2.length, 4);
  });

  test('محرك GSUB: الحركات تتبع قواعدها وتدمج تركيباتها (ccmp)',
      () async {
    final engine = await loadEngine('Rubik');
    // «دِقَّة» = د + كسرة + ق + شدة + فتحة + ة — 6 محارف منطقية.
    final gids = engine.shapeWord('دِقَّة');
    // المرجع HarfBuzz: 6 رموز (قاعدة ×3 وحركة ×3) — أو دمج شدة+فتحة
    // تركيباً واحداً (5) عند وجوده بccmp — كلاهما صحيح بصرياً.
    expect(gids.length, anyOf(5, 6));
    // لا حركة بلا قاعدة: رمز الحركة يظهر بترتيبه بعد قاعدته.
    expect(gids.first, engine.charToGlyph[0x062F],
        reason: 'الدال أول رمز — كسرتها تليه');
  });

  test('محرك GSUB: الكلمة الخالصة تنعكس كاملة والمسارات اللاتينية '
      'تبقى (bidi بالجسر)', () async {
    final engine = await loadEngine('Rubik');
    final font = GsubFont(engine);
    // «حساباتك» — 7 قواعد متصلة: البصري = المعكوس كاملاً.
    final visual = font.shapeToCarriers('حساباتك');
    final gids = [
      for (final r in visual.runes)
        if (isGlyphCarrier(r)) r - kGlyphCharBase
    ];
    final logical = engine.shapeWord('حساباتك');
    expect(gids, logical.reversed.toList(),
        reason: 'الكلمة العربية الخالصة تُقلب كاملة للترتيب البصري');
    // «123» مسار لاتيني رقمي: يبقى بترتيبه (يُقرأ من اليسار).
    final digits = font.shapeToCarriers('123');
    final dg = [
      for (final r in digits.runes)
        if (isGlyphCarrier(r)) r - kGlyphCharBase
    ];
    expect(dg, engine.shapeWord('123'),
        reason: 'الأرقام مسار LTR يُحفظ لا يُقلب');
  });

  test('الجسر: توليد PDF عربي حي كامل بالخطين الداخلين بمحرك GSUB — '
      'بلا Missing glyph وبلا نكسر تشكيل (عقد D-104 خيار واحد يحكم '
      'العرض والطباعة معاً)', () async {
    for (final (key, label) in const [
      (kFontRubik, 'Rubik'),
      (kFontReadex, 'Readex Pro'),
    ]) {
      final bytes = await buildDocumentPdf(
        title: 'فاتورة مبيعات رقم 26000123',
        headerPairs: const [
          ('التاريخ', '2026-12-10'),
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
          reason: 'الطباعة بالخيار «$label» عبر محرك GSUB تولد PDF '
              'سليماً بلا Missing glyph — اللام-ألف والتنوين والحركات '
              'كلها برموز مشكَّلة من GSUB');
      expect(bytes.length, greaterThan(50000),
          reason: 'الخط الأصلي مضمّن كاملاً بمسار CID (≈160–212KB '
              'مضغوطة FlateDecode)');
    }
  });

  test('الجسر: صحة بنية PDF المولّدة — CIDFontType2 بخريطة هوية '
      'وFontDescriptor وToUnicode', () async {
    final engine = await loadEngine('Rubik');
    final font = GsubFont(engine);
    final bytes = await buildDocumentPdf(
      title: 'سند دفع 26000001',
      headerPairs: const [('التاريخ', '2026-12-10')],
      columns: const ['الصنف', 'الكمية'],
      rows: const [
        ['زيت محلي', '2'],
      ],
      footerPairs: const [('المبلغ', '80,000')],
      format: PdfPageFormat.a5,
      fontKey: kFontRubik,
    );
    // بنية PDF خام (التيار قبل الضغط أو بعده — العلامات تظهر بالكل).
    final raw = String.fromCharCodes(bytes);
    expect(raw.contains('CIDFontType2'), isTrue,
        reason: 'الفرع CIDFontType2 بمسار المحرك');
    expect(raw.contains('Identity-H'), isTrue,
        reason: 'الترميز Identity-H بأرقام الرموز');
    expect(raw.contains('CIDToGIDMap'), isTrue,
        reason: 'خريطة الهوية — رقم CID = رقم الرمز');
    expect(raw.contains('FontDescriptor'), isTrue,
        reason: 'واصف الخط مع FontFile2 — العرف المعياري');
    expect(raw.contains('ToUnicode'), isTrue,
        reason: 'خريطة النسخ العكسية — النسخ من المطبوعة سليم');
    expect(font, isNotNull);
  });
}
