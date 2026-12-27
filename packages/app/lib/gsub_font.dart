/// جسر خط GSUB بمحرك PDF (قرار المالك 2026-12-10 — «الخطان، أدرجهما
/// مع المحرك gsub»): صنف خط CID خلف واجهة pdf widget نفسها يُدمج فيه
/// الخط ببايتاته الأصلية بلا إعادة ترتيب ولا تقليم (مسار TtfWriter
/// القائم يعيد ترتيب الرموز ويطلب أشكال العرض الجاهزة كتلة FE70 — علة
/// نكسر Rubik وReadex Pro المدوّنة بقرار D-212 وققياسها 0/144 من
/// أشكال العرض)، والتشكيل يمر بمحرك GSUB (lib/gsub_engine.dart)
/// فيخرج النص بأرقام الرموز الحقيقية:
///
/// - /Type0 + /CIDFontType2 + /CIDToGIDMap /Identity: رقم CID = رقم
///   الرمز في الخط الأصلي حرفاً فالمستعرض يرسم الرمز المشكَّل الصحيح.
/// - /W من hmtx للرموز المعروضة (وDW افتراضي 1000 عرف PDF).
/// - الحركات (كسرة وشدّة...) تقدمها صفر بوحدات الخط فتُركّب فوق
///   قاعدتها كما يفعل HarfBuzz — والفراغ واللاتيني وأرقام الفواتير
///   تمرّ بالمسار ذاته.
///
/// نقل أرقام الرموز عبر سلسلة النص القائمة: محارف منطقة الاستخدام
/// الخاص 0xF0E0+gid — **س414 (جلسة المعالجة — تصويب الوصف القائم لا
/// يسكت عنه): كانت الوثيقة تقول إن الناقلات «تُعامل معاملة العربية
/// تماماً في المرحلة البصرية» — والقياس القاطع بمسبار س413/س414
/// (تيار المحتوى الخام + المعايرة المباشرة) يفصل بين المعالجتين:
/// logicalToVisual على النص العربي الخام يحفظ ترتيب الكلمات ويشكّل
/// داخلها، وعلى الناقلات يقلب ترتيب الكلمات ويحفظ داخلها — فليست
/// معاملة واحدة.** وعليه كان الداخلان (روبِك وريدكس) يرسمان العنوان
/// معكوساً: shapeToCarriers كانت تسلّم الكلمات بترتيبها المنطقي فقلبها
/// المشغّل، والتخطيطة العربية بالمكتبة تضع الكلمة الأولى أقصى
/// اليمين — فقرئ «الفواتير سجل» بدل «سجل الفواتير» (عين علة المالك
/// بخطه من الداخلين — وخط ساحل سليماً لأن الخام بمعالجة أخرى).
/// **فالعلاج بس414 (بأمر المالك «وحد آلية الطباعة بين الخطوط كلها»):
/// تسليم الكلمات بترتيبها البصري هنا (آخرها منطقياً أولاً) فيقلبها
/// المشغّل إلى المنطقي فتوضع الأولى أقصى اليمين صواباً — مع اختبار
/// حارس يعاير سلوك المشغّل المقفول فلو تغير بترقية pdf/bidi صار
/// أحمر ووجب إعادة فحص بناء الناقلات.** والخطين الراكنين عدد
/// رموزهما (1174 و1061) دون السقف 0x800 فالمجال يكفيهما، وهي دون
/// FB50 فلا تتقاطع مع كتل أشكال العرض.
///
/// الواجهة العلوية (GsubFont بنمط pw.Font) تشكّل النص عربياً بمحرك
/// GSUB وتصنع لكل كلمة ترتيبها البصري (المسارات العربية تُقلب والمسارات
/// اللاتينية-الرقمية تُحفظ بقاعدة bidi ذاتها) — **وس414 يقلب ترتيب
/// الكلمات كذلك فتخرج السلسلة بصرية كاملة لا يوكل ترتيبها للمكتبة**
/// — ثم تحوّل كل شيء إلى محارف ناقلة، وputText يفكّها CIDs سداسية
/// عشرية في تيار المحتوى. المسار الأربعة الآمنة (ساحل والثلاثة) كانت
/// تمر بمحرك pdf الداخلي — وبس413/س414 وُحّد المسار بالكل على المحرك
/// هذا (بأمر المالك «وحد آلية الطباعة بين الخطوط كلها»).
///
/// تكافؤ الرموز بين الوزنين (العادي والعريض): مثيلات Google الثابتة
/// تحفظ ترتيب الرموز بين الوزنين (قياس مباشر على عشرة محارف عربية
/// وأرقام وفراغ 10/10 و1061=1061) فمحرك الواحد يخدم الزوج للتشكيل،
/// وكل PdfGsubFont يضمّن بايتات وزنه فيرسم العريض برموزه ذاتها.
library;

import 'dart:convert' show latin1;
import 'dart:typed_data' show ByteData;

import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/src/pdf/obj/object_stream.dart';
import 'package:pdf/src/pdf/obj/unicode_cmap.dart';
import 'package:pdf/src/pdf/format/array.dart';
import 'package:pdf/src/pdf/format/dict.dart';
import 'package:pdf/src/pdf/format/name.dart';
import 'package:pdf/src/pdf/format/num.dart';
import 'package:pdf/src/pdf/format/string.dart';
// ignore_for_file: implementation_imports
// الجسر يعتمد عمداً على طبقة pdf الداخلية (ObjectStream/UnicodeCmap
// والأنماط) — لا واجهة عامة تكشفها لخيار الشكل المخصص (مسار CID
// الهوي بمحرك GSUB) — فالاستثناء هذا موثق ومرصود للمراجعة عند
// أي ترقية كبرى لحزمة pdf (عرف المشروع: تحليل بلا أي ملاحظة).
import 'package:pdf/widgets.dart' as pw;

import 'gsub_engine.dart';

/// جذر منطقة الاستخدام الخاص لنقل رقم الرمز عبر النص.
const int kGlyphCharBase = 0xF0E0;

/// سقف المجال — رموز الخطوط المدمجة دونه بعشرات المئات (قياس مباشر).
const int kGlyphCharLimit = kGlyphCharBase + 0x0800;

/// هل المحرف ناقل رقم رمز؟
bool isGlyphCarrier(int rune) =>
    rune >= kGlyphCharBase && rune < kGlyphCharLimit;

/// خط PDF لمحرك GSUB — المستوى السفلي (PdfFont): تضمين أصلي + CID
/// بخريطة هوية، والعرض /W من hmtx، وputText يفك المحارف الناقلة
/// فيكتب أرقام الرموز CIDs سداسية عشرية بتيار المحتوى.
class PdfGsubFont extends pdf.PdfFont {
  PdfGsubFont(super.pdfDocument, this.engine)
      : super.create(subtype: '/Type0') {
    file = PdfObjectStream(pdfDocument, isBinary: true);
    unicodeCMap = PdfUnicodeCmap(pdfDocument, false);
  }

  final GsubShapingEngine engine;

  late final PdfObjectStream file;
  late final PdfUnicodeCmap unicodeCMap;

  /// خريطة عكسية (رقم رمز -> محرف) لToUnicode — النسخ من المطبوعة
  /// سليم بالعربي المشكَّل.
  final Map<int, int> _cidToUnicode = {};

  /// رموز مرّت بputText أو بالقياس — لعرض /W بعد prepare.
  final Set<int> _usedGlyphs = {};

  @override
  String get fontName => _familyName;

  late String _familyName;

  @override
  void prepare() {
    _familyName = _readFamilyName(engine.fontData) ?? 'GsubFont';
    super.prepare();
    // واصف الخط (FontDescriptor) بمقاييسه من جداول الخط مباشرة —
    // وFontFile2 يسكن هنا بالعرف المعياري (لا في قاموس الفرع) فتتعرف
    // عليه العارضات كلها والخط مضمّن ملفياً.
    final fd = PdfDict.values({
      '/Type': const PdfName('/FontDescriptor'),
      '/FontName': PdfName('/$_familyName'),
      '/Flags': const PdfNum(4), // Symbolic — ترميز هوية مخصص
      '/FontBBox': PdfArray(
          [for (final v in _fontBBox()) PdfNum(v)]),
      '/ItalicAngle': const PdfNum(0),
      '/Ascent': PdfNum((engine.ascent * 1000 ~/ engine.unitsPerEm)),
      '/Descent': PdfNum((engine.descent * 1000 ~/ engine.unitsPerEm)),
      '/CapHeight': PdfNum((engine.ascent * 700 ~/ engine.unitsPerEm)),
      '/StemV': const PdfNum(80),
      '/FontFile2': file.ref(),
    });
    params['/BaseFont'] = PdfName('/$_familyName');
    params['/Encoding'] = const PdfName('/Identity-H');
    params['/DescendantFonts'] = PdfArray([
      PdfDict.values({
        '/Type': const PdfName('/Font'),
        '/BaseFont': PdfName('/$_familyName'),
        '/FontDescriptor': fd,
        '/Subtype': const PdfName('/CIDFontType2'),
        '/CIDSystemInfo': PdfDict.values({
          '/Registry': PdfString.fromString('Adobe'),
          '/Ordering': PdfString.fromString('Identity'),
          '/Supplement': const PdfNum(0),
        }),
        '/CIDToGIDMap': const PdfName('/Identity'),
        '/DW': const PdfNum(1000),
        '/W': _buildWidths(),
      }),
    ]);
    params['/ToUnicode'] = unicodeCMap.ref();
  }

  /// إطار الخط (head: xMin/yMin/xMax/yMax) بوحدات الألف.
  List<int> _fontBBox() {
    final d = engine.fontData;
    final numTables = d.getUint16(4);
    for (var i = 0; i < numTables; i++) {
      final base = 12 + 16 * i;
      final tag = String.fromCharCodes(
          [d.getUint8(base), d.getUint8(base + 1), d.getUint8(base + 2), d.getUint8(base + 3)]);
      if (tag != 'head') continue;
      final off = d.getUint32(base + 8);
      final xMin = d.getInt16(off + 36);
      final yMin = d.getInt16(off + 38);
      final xMax = d.getInt16(off + 40);
      final yMax = d.getInt16(off + 42);
      final k = 1000 / engine.unitsPerEm;
      return [
        (xMin * k).round(),
        (yMin * k).round(),
        (xMax * k).round(),
        (yMax * k).round(),
      ];
    }
    return [0, -200, 1000, 800];
  }

  /// بناء /W — الشكل المعياري «CID الأول ثم مصفوفة التقدم»: [0 [w0 w1
  /// ...]] حتى أعلى رمز مستعمل (بساطة كافية لخط مدمج كامل: ≈1174).
  PdfArray _buildWidths() {
    final maxGid =
        _usedGlyphs.isEmpty ? 0 : _usedGlyphs.reduce((a, b) => a > b ? a : b);
    final values = <PdfNum>[
      for (var gid = 0; gid <= maxGid; gid++)
        PdfNum(
            (engine.advanceOf(gid) * 1000 / engine.unitsPerEm).round()),
    ];
    return PdfArray([const PdfNum(0), PdfArray(values)]);
  }

  /// وضع نص محارف ناقلة — يفكها أرقام رموز ويكتبها CIDs سداسية.
  @override
  void putText(pdf.PdfStream stream, String text) {
    // putBytes حصراً (المؤكدة بواجهة المكتبة) — لا putByte.
    stream.putBytes(const [0x3c]);
    for (final rune in text.runes) {
      if (!isGlyphCarrier(rune)) continue;
      final gid = rune - kGlyphCharBase;
      _usedGlyphs.add(gid);
      stream.putBytes(
          latin1.encode(gid.toRadixString(16).padLeft(4, '0')));
    }
    stream.putBytes(const [0x3e]);
  }

  @override
  pdf.PdfFontMetrics glyphMetrics(int charCode) {
    if (isGlyphCarrier(charCode)) {
      final gid = charCode - kGlyphCharBase;
      _usedGlyphs.add(gid);
      final adv = engine.advanceOf(gid) / engine.unitsPerEm;
      return pdf.PdfFontMetrics(
        left: 0,
        top: engine.descent / engine.unitsPerEm,
        right: adv,
        bottom: engine.ascent / engine.unitsPerEm,
        advanceWidth: adv,
      );
    }
    // الفراغ (وبقية المحارف الحرفية) — تقدم الخط من cmap مباشرة.
    final gid = engine.charToGlyph[charCode] ?? engine.charToGlyph[0x20] ?? 0;
    final adv = engine.advanceOf(gid) / engine.unitsPerEm;
    return pdf.PdfFontMetrics(
      left: 0,
      top: engine.descent / engine.unitsPerEm,
      right: adv,
      bottom: engine.ascent / engine.unitsPerEm,
      advanceWidth: adv,
    );
  }

  @override
  bool isRuneSupported(int charCode) =>
      isGlyphCarrier(charCode) || engine.charToGlyph.containsKey(charCode);

  /// قياس السلسلة برموزها الحقيقية — الأساس العام يمرر latin1 فينكسر
  /// بالمحارف الناقلة فوق 0xFF فنزيّره هنا بمقاييس الرموز مباشرة.
  @override
  pdf.PdfFontMetrics stringMetrics(String s, {double letterSpacing = 0}) {
    if (s.isEmpty) return pdf.PdfFontMetrics.zero;
    final metrics = <pdf.PdfFontMetrics>[
      for (final rune in s.runes) glyphMetrics(rune),
    ];
    return pdf.PdfFontMetrics.append(metrics, letterSpacing: letterSpacing);
  }

  @override
  double get ascent => engine.ascent / engine.unitsPerEm;

  @override
  double get descent => engine.descent / engine.unitsPerEm;

  @override
  int get unitsPerEm => engine.unitsPerEm;

  /// تسجيل خريطة عكسية (رقم رمز -> محرف الأصل) — يستدعيه التشكيل.
  void noteUnicode(int gid, int rune) => _cidToUnicode[gid] = rune;

  /// تضمين بايتات الخط الأصلية — جوهر مسار GSUB بلا إعادة ترتيب.
  void embedFontBytes() {
    file.buf.putBytes(engine.fontData.buffer.asUint8List());
    file.params['/Length1'] = PdfNum(engine.fontData.lengthInBytes);
  }

  /// تعبئة ToUnicode بعد آخر تشكيل — فهرس الترتيب = CID (بعد الصفر).
  void fillCmap() {
    final cmap = unicodeCMap.cmap;
    cmap
      ..clear()
      ..add(0);
    final sorted = _cidToUnicode.keys.toList()..sort();
    for (final gid in sorted) {
      cmap.add(_cidToUnicode[gid] ?? 0);
    }
  }
}

/// واجهة الخط بمستوى widgets (نمط pw.Font) — تشكّل النص العربي
/// بمحرك GSUB وتحوّل أرقام الرموز إلى محارف ناقلة بالترتيب البصري
/// الصحيح (المسارات العربية مقلوبة والمسارات اللاتينية-الرقمية محفوظة
/// — قاعدة bidi ذاتها)، ثم تسلمها لسلسلة pdf القائمة (logicalToVisual
/// يقلب ترتيب الكلمات فيكتمل الترتيب البصري على الورق — قياس مباشر
/// بالمحارف الناقلة: الكلمات تُقلب وداخل الكلمة يُحفظ).
class GsubFont extends pw.Font {
  GsubFont(this.engine);

  final GsubShapingEngine engine;

  /// الخريطة العكسية (رمز -> محرف) تُبنى مع كل تشكيل وتُفرّغ عند
  /// الاستدعاء اليدوي — تعبير ToUnicode يجمعها من كل الخطوط المبنية.
  final Map<int, int> _unicodeMap = {};

  /// الخطوط المبنية لكل مستند (يُبنى عند أول استعمال).
  final List<PdfGsubFont> _builtFonts = [];

  /// تشكيل كامل النص إلى محارف ناقلة — **الكلمات بترتيبها البصري
  /// (الأولى منطقياً تُكتب آخر السلسلة فترسم أقصى اليمين — س414) **
  /// وكل كلمة بترتيب أحرفها البصري — عام للاختبار والقياس والاستعمال
  /// اليدوي.
  String shapeToCarriers(String text) {
    final sb = StringBuffer();
    final words = text.split(' ');
    // س414: الكلمات من آخرها إلى أولها (ترتيب بصري) — المشغّل
    // logicalToVisual يقلبها إلى المنطقي والتخطيطة العربية بالمكتبة
    // تضع الكلمة الأولى أقصى اليمين فيُقرأ «سجل الفواتير» صواباً
    // (كانت منطقية فانقلبت فوضعت الثانية أقصى اليمين = العلة)،
    // والفراغ بين الكلمات كما كان حامل الفصل.
    for (var w = words.length - 1; w >= 0; w--) {
      if (w < words.length - 1) sb.writeCharCode(0x20);
      for (final (gid, rune) in _visualGlyphRun(words[w])) {
        sb.writeCharCode(kGlyphCharBase + gid);
        _unicodeMap.putIfAbsent(gid, () => rune);
      }
    }
    return sb.toString();
  }

  /// رموز الكلمة الواحدة بترتيب بصري مع محارفها الأصلية — مسارات
  /// متناوبة حسب فئة المحرف (عربي R / لاتيني-رقمي L): المسارات تُرتَّب
  /// من آخر الكلمة المنطقي إلى أولها (بقاعدة bidi للسياق RTL)، والمسار
  /// العربي يُقلب داخلياً (يُقرأ من اليمين — والحركة الصفرية التقدم
  /// تسبق قاعدتها بالعكس فيرسمها المستعرض فوق موضعها) والمسار
  /// اللاتيني-الرقمي يُحفظ (يُقرأ من اليسار).
  List<(int, int)> _visualGlyphRun(String word) {
    if (word.isEmpty) return const [];
    final units = engine.shapeWordStructured(word);
    if (units.isEmpty) return const [];

    // (1) مسارات الوحدات بفئة قاعدتها (عربي / لاتيني-رقمي).
    final runs = <(bool arabic, List<({int rune, int gid, List<int> marks})>)>[];
    for (final u in units) {
      final arabic = _isArabic(u.rune);
      if (runs.isEmpty || runs.last.$1 != arabic) {
        runs.add((arabic, [u]));
      } else {
        runs.last.$2.add(u);
      }
    }

    // (2) التركيب البصري: المسارات من آخرها إلى أولها؛ العربي يُقلب
    // داخلياً (القاعدة ثم حركاتها تنعكس فتصير الحركات قبلها بالرسم
    // في تركب فوقها لتقدمها الصفري) واللاتيني-الرقمي يُحفظ.
    final out = <(int, int)>[];
    for (final (arabic, runUnits) in runs.reversed) {
      if (arabic) {
        for (final u in runUnits.reversed) {
          for (final mark in u.marks.reversed) {
            out.add((mark, u.rune));
          }
          out.add((u.gid, u.rune));
        }
      } else {
        for (final u in runUnits) {
          out.add((u.gid, u.rune));
          for (final mark in u.marks) {
            out.add((mark, u.rune));
          }
        }
      }
    }
    return out;
  }

  /// تعبئة ToUnicode لكل الخطوط المبنية — تستدعى قبل الحفظ.
  void fillUnicodeCmaps() {
    for (final f in _builtFonts) {
      f.noteMap(_unicodeMap);
    }
  }

  @override
  PdfGsubFont buildFont(pdf.PdfDocument pdfDocument) {
    // المستند مباشر بالمعامل (نمط getFont) — نبني الجسر مرة لكل مستند
    // ونضمن بايتات الخط مضمّنة.
    final existing = _builtFonts
        .where((f) => identical(f.pdfDocument, pdfDocument))
        .toList();
    if (existing.isNotEmpty) return existing.first;
    final built = PdfGsubFont(pdfDocument, engine);
    built.embedFontBytes();
    _builtFonts.add(built);
    return built;
  }

  static bool _isArabic(int r) =>
      (r >= 0x0600 && r <= 0x06FF) ||
      (r >= 0x0750 && r <= 0x077F) ||
      (r >= 0xFB50 && r <= 0xFDFF) ||
      (r >= 0xFE70 && r <= 0xFEFF);
}

/// امتداد تعبئة الخريطة العكسية على PdfGsubFont (خاص بالملف).
extension PdfGsubFontToUnicode on PdfGsubFont {
  /// نسخ الخريطة العكسية المجمعة من التشكيل إلى ToUnicode.
  void noteMap(Map<int, int> unicodeMap) {
    for (final e in unicodeMap.entries) {
      noteUnicode(e.key, e.value);
    }
    fillCmap();
  }
}

/// قراءة اسم العائلة من جدول name — أفضل جهد (nameID 1 منصة 3).
String? _readFamilyName(ByteData d) {
  try {
    final numTables = d.getUint16(4);
    for (var i = 0; i < numTables; i++) {
      final base = 12 + 16 * i;
      final tag = String.fromCharCodes(
          [d.getUint8(base), d.getUint8(base + 1), d.getUint8(base + 2), d.getUint8(base + 3)]);
      if (tag != 'name') continue;
      final off = d.getUint32(base + 8);
      final count = d.getUint16(off + 2);
      final stringOffset = d.getUint16(off + 4);
      for (var r = 0; r < count; r++) {
        final rec = off + 6 + 12 * r;
        final platform = d.getUint16(rec);
        final nameId = d.getUint16(rec + 6);
        final length = d.getUint16(rec + 8);
        final offset = d.getUint16(rec + 10);
        if (nameId != 1 || length == 0 || length > 128) continue;
        final dataStart = off + stringOffset + offset;
        if (platform == 3) {
          final units = <int>[
            for (var u = 0; u < length ~/ 2; u++) d.getUint16(dataStart + 2 * u)
          ];
          return String.fromCharCodes(units);
        } else if (platform == 1) {
          return String.fromCharCodes(
              [for (var b = 0; b < length; b++) d.getUint8(dataStart + b)]);
        }
      }
    }
    return null;
  } catch (_) {
    return null;
  }
}
