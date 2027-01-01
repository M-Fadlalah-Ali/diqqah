/// محرك الطباعة والتصدير (D-016، دفعة إغلاق النواة س37 — محدث بدفعة 8 س39).
///
/// الطباعة وعدٌ معتمد قديم بقي في النواة (09 §2 حرفاً): «PDF وطباعة
/// بمقاسي A4/A5 (طولي/عرضي) لكل مستندات المرحلة وتقاريرها بتحويل
/// تلقائي للتخطيط بين القياسين وافتراضيات قياس لكل نوع مستند، ومشاركة
/// الملف عبر أدوات النظام».
///
/// البناء هنا نقي حصراً: الدوال تستلم بيانات جاهزة (سلاسل وأرقاماً
/// موسومة) وتعيد بايتات PDF — يختبرها flutter_test بلا قنوات منصة،
/// والأفعال (المشاركة/الطباعة) منفصلة أدناه بتعليقها للاختبار.
///
/// D-101: افتراضيات القياس لكل نوع — الفواتير والسندات A5 طولياً
/// (قسيمة كاونتر)، والتقارير A4 عرضياً (جداول أعمدة) — مع تجاوز
/// صريح بالمعاملين حيث يختار المالك غير الافتراضي.
///
/// D-103 (دفعة 8 س39) — مبدأ النسب المئوية بلفظ المالك: «في موضوع
/// تصميم الفاتورة أرى أن نعتمد مبدأ النسب المئوية لا القياسات
/// والأبعاد المحددة، فلو تغير قياس الورق تبقى النسب ثابتة» — فكل
/// قياسات التخطيط مشتقة من عرض الصفحة وارتفاعها لا قيم مطلقة، والأحجام
/// النصية نسب الارتفاع بسقف قراءة (لا يتلاشى الحرف ولا يتضخم) —
/// الافتراضيات (A5/A4) لا تتغير، والافتراضيات ثابتة الآن وتخصيص
/// الفاتورة بالنسب بيد المستخدم مؤجل (قائمة الانتظار 09 §8).
///
/// D-104 (دفعة 8 س39 — مُحدَّث بD-212 س158 ثم بقرار المالك 2026-12-10
/// «الخطان، أدرجهما مع المحرك gsub») — الخط: ساحل افتراضياً
/// للطباعة ومع العرض خيار واحد، والمكتبة المدمجة الآن بست عائلات
/// (ساحل وIBM Plex Sans Arabic وNoto Sans Arabic وVazirmatn بلفظ
/// المالك «أدرج الخطوط المتبقية» — ثم الداخلان Rubik وReadex Pro
/// بمحرك التشكيل GSUB فيمران بمسار CID الهوي أدناه فصحت طباعتهما
/// بلا أشكال عرض جاهزة) — لا خطوط جهاز ولا تحميل خارجي،
/// وتجوال خرج بD-212 فحُذفت أصوله وترحّل محفوظه إلى ساحل.
/// رخص MIT/OFL مرفقة مع الأصول.
library;

import 'dart:io' show File;
import 'dart:isolate' show Isolate;
import 'dart:typed_data' show ByteData, Uint8List;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'company_profile.dart';
import 'l10n/app_strings.dart' show S;
import 'ui_fonts.dart';
import 'gsub_engine.dart';
import 'gsub_font.dart';
import 'dq_log.dart';
import 'session_guard.dart';

/// بيتات أزواج الخط (عادي/عريض) لكل مفتاح — تحميل مرة واحدة المخزّنة
/// كي لا تُقرأ الأصول كل طباعة.
///
/// س418 (جولة العلاج الثانية): العزل الخلفي يستهلك البيتات الخام لا
/// الخطوط الجاهزة — فمحرك GSUB يُبنى داخل العزل من البيتات نفسها
/// (توحيد س413/س414 قائم بالمسار ذاته — GsubFont من البيتات)،
/// وذاكرة الخطوط الجاهزة ([_gsubFontCache] ومسار [\_fontsFor] القديم)
/// سقطت بسقوط مسارها فلا حاضر يُبنى مرتين.
final Map<String, (ByteData, ByteData)> _fontDataCache = {};

Future<(ByteData, ByteData)> _fontDataFor(String fontKey) async {
  final cached = _fontDataCache[fontKey];
  if (cached != null) return cached;
  final family = appFontFamily(fontKey);
  final regular = await rootBundle.load('assets/fonts/$family-Regular.ttf');
  final bold = await rootBundle.load('assets/fonts/$family-Bold.ttf');
  final pair = (regular, bold);
  _fontDataCache[fontKey] = pair;
  return pair;
}

/// بايتات أصول العلامة (شعار الترويسة والخاتمة) — تحميل مرة واحدة
/// والغائب null مخزّناً فلا محاولة كل طباعة.
final Map<String, Uint8List?> _brandCache = {};

/// شعار العلامة صورة لا نص (س50/3 بلفظ المالك «ألا يوجد علاج؟» —
/// س-157/D-155): علة التشوه أن خط ساحل المدمج بتمثيل مكتبة pdf
/// يرسم الحركات (الكسرة والشدّة في «دِقّة») في غير موضعها، والشاشة
/// بمحرك تشكيل كامل فسليمة — فالعلاج الجذري: الاسم يُرسم مرة واحدة
/// بمحرك تشكيل كامل ويدخل الورقة صورة عالية الوضوح فحروفه وحركاته
/// ثابتة لا تفسّر ولا تُرسم عند كل طباعة، بساحل التطبيق نفسه. الغائب
/// (أصل فاسد مثلاً) يعود للسطر النصي بلا حركات كي لا تُكسر الطباعة.
Future<Uint8List?> brandAsset(String key) async {
  if (_brandCache.containsKey(key)) return _brandCache[key];
  Uint8List? bytes;
  try {
    final data = await rootBundle.load('assets/brand/$key.png');
    bytes = data.buffer.asUint8List();
  } catch (_) {
    bytes = null; // فاسد لا يكسر الطباعة أبداً — النص البديل مكانه
  }
  _brandCache[key] = bytes;
  return bytes;
}

/// سحب محرك GSUB من زوج الخط إن كان منه — التشكيل برموز النسختين
/// متطابق (مثيلات Google الثابتة تحفظ ترتيب الرموز بين الوزنين —
/// قياس مباشر 10/10 و1061/1061) فمحرك الواحد يخدم الزوج.
GsubFont? _gsubPairOf(pw.Font font) =>
    font is GsubFont ? font : null;

/// س418 (جولة العلاج الثانية): أصول البناء المحقونة للعزل الخلفي —
/// الخطان والعلامتان وبيانات المنشأة ولغة المطبوعة تُحل على خيط
/// الواجهة (جذورها الخيطية: الخطان والعلامة بrootBundle وبيانات
/// المنشأة بقاعدة البيانات واللغة بساكنها) ثم يبنى المستند كله بعزل
/// خلفي فلا يجمد الواجهة ولا يضغطها ضغط الذاكرة — بأمر المالك
/// «من المهم وجود زر للإلغاء ومؤشر تقدم ورسالة النتيجة» على طريق
/// علاج بُعد الحجم من PD-1 (س417 بند 6).
class PdfBuildAssets {
  /// زوج بيتات الخط (عادي وعريض) — ByteData قابلة للعبور للعزل.
  final ByteData regularData;
  final ByteData boldData;

  /// شعارا الترويسة والخاتمة (null حين لا أصل).
  final Uint8List? headerBrand;
  final Uint8List? footerBrand;

  /// بيانات المنشأة (س203) المحلولة مسبقاً — null حين لا توجد.
  final CompanyProfile? company;

  /// س418: لغة المطبوعة تُحل هنا — ساكن اللغة بعزل جديد يقرأ العربية
  /// افتراضاً فيكذب على مطبوعة إنجليزية لو قرئت هناك.
  final bool isEnglish;

  const PdfBuildAssets({
    required this.regularData,
    required this.boldData,
    this.headerBrand,
    this.footerBrand,
    this.company,
    required this.isEnglish,
  });
}

/// س418: حل أصول البناء على خيط الواجهة — الخطان بذاكرة
/// [_fontDataCache] القائمة حصراً (لا تنزيل جديد) والعلامتان
/// بذاكرة [_brandCache] وبيانات المنشأة من المصدر بلا كاش (عرف س203:
/// القراءة من المصدر عند كل طباعة فالاستعادة تعيد البيانات) —
/// والغائب يعيد null بأمان (لا كلمة تعيّن أصلها بلا موضع).
Future<PdfBuildAssets> loadPdfBuildAssets({
  String? fontKey,
  DiqqahDatabase? db,
}) async {
  final key = fontKey ?? activeFontKey;
  final (regularData, boldData) = await _fontDataFor(key);
  final headerBrand = await brandAsset('wordmark-header');
  final footerBrand = await brandAsset('wordmark-footer');
  CompanyProfile? company;
  if (db != null) {
    try {
      company = await loadCompanyProfile(db);
    } catch (_) {
      company = null; // فاسد لا يكسر الطباعة أبداً — عرف س203.
    }
  }
  return PdfBuildAssets(
    regularData: regularData,
    boldData: boldData,
    headerBrand: headerBrand,
    footerBrand: footerBrand,
    company: company,
    isEnglish: S.isEnglish,
  );
}

/// خط الطباعة بالخيار الحي من الإعدادات — الشاشات تمرره من المُنبِّه،
/// والافتراضي ساحل.
String get activeFontKey => appFontChoice.value;

/// افتراضيات القياس لكل نوع مستند (D-101 معروض) — والمفاتيح بأسماء
/// الأنواع المعروفة: فواتير وسندات A5 طولي، تقارير A4 عرضي.
PdfPageFormat defaultPageFormatFor(String docKind) {
  switch (docKind) {
    case 'invoice':
    case 'voucher':
      return PdfPageFormat.a5; // طولي
    default: // تقارير
      return PdfPageFormat.a4.copyWith(
          width: PdfPageFormat.a4.height, height: PdfPageFormat.a4.width);
  }
}

/// تجاوز القياس صراحة — «a4»/«a5» مع اتجاه اختياري، وأي قيمة غريبة
/// تعيد الافتراضي للنوع (لا استثناء في قراءة عرضية).
PdfPageFormat resolvePageFormat({
  required String docKind,
  String? sizeOverride,
  bool? landscapeOverride,
}) {
  final base = defaultPageFormatFor(docKind);
  PdfPageFormat format;
  switch (sizeOverride) {
    case 'a4':
      format = PdfPageFormat.a4;
      break;
    case 'a5':
      format = PdfPageFormat.a5;
      break;
    default:
      format = base;
  }
  final landscape = landscapeOverride ?? base.width > base.height;
  if (landscape && format.width < format.height) {
    format = format.copyWith(width: format.height, height: format.width);
  } else if (!landscape && format.width > format.height) {
    format = format.copyWith(width: format.height, height: format.width);
  }
  return format;
}

/// قياسات التخطيط النسبية (D-103) — كل قيمة دالة في مقاس الصفحة:
/// الهوامش والحواشي من العرض، والأحجام النصية من الارتفاع بسقف قراءة
/// (min/max) كي تبقى النسبة ثابتة على أي ورق والحرف مقروءاً دائماً.
class _PdfMetrics {
  final double margin;
  final double labelWidth;
  final double boxPadding;
  final double boxGap;
  final double titleSize;
  final double brandSize;
  final double headerTextSize;
  final double tableHeaderSize;
  final double tableCellSize;
  final double footerStampSize;
  final double smallGap;

  const _PdfMetrics._({
    required this.margin,
    required this.labelWidth,
    required this.boxPadding,
    required this.boxGap,
    required this.titleSize,
    required this.brandSize,
    required this.headerTextSize,
    required this.tableHeaderSize,
    required this.tableCellSize,
    required this.footerStampSize,
    required this.smallGap,
  });

  factory _PdfMetrics.fromPage(PdfPageFormat f) {
    double clampAbs(double v, double min, double max) =>
        v < min ? min : (v > max ? max : v);
    return _PdfMetrics._(
      margin: clampAbs(f.width * 0.05, 14, 40),
      labelWidth: f.width * 0.22,
      boxPadding: clampAbs(f.width * 0.022, 5, 12),
      boxGap: clampAbs(f.height * 0.014, 6, 16),
      titleSize: clampAbs(f.height * 0.026, 12, 20),
      brandSize: clampAbs(f.height * 0.013, 7, 10),
      headerTextSize: clampAbs(f.height * 0.017, 8, 11),
      tableHeaderSize: clampAbs(f.height * 0.015, 7, 10),
      tableCellSize: clampAbs(f.height * 0.015, 7, 10),
      footerStampSize: clampAbs(f.height * 0.011, 6, 8),
      smallGap: clampAbs(f.height * 0.006, 3, 8),
    );
  }
}

/// تنظيم أوزان أعمدة الجدول (س162 — الشطر الثاني D-103/م-45 — دالة نقية
/// كنمط rtlColumnOrder): الوارد أوزانٌ نسبية بيد المستخدم فتُنظَّم لمجموع
/// واحد — والفاسد (لا نهاية/NaN) والسالب والصفر يُمسح ثم يُعاد التنظيم،
/// وكل عمود له حد أدنى (minShare) كي لا يتلاشى عمود كلياً فتُصبح
/// القيمة مقروءة دائماً، والغائب والفارغ والصفر كله يعود null فيبقى
/// السلوك القائم (أعمدة متساوية) حرفاً — حارس انحدار القالب القديم.
List<double>? normalizedColumnWeights(List<double>? raw,
    {double minShare = 0.05}) {
  if (raw == null || raw.isEmpty) return null;
  final cleaned = [for (final w in raw) (w.isFinite && w > 0) ? w : 0.0];
  if (cleaned.every((w) => w == 0)) return null;
  final sum = cleaned.fold<double>(0, (a, b) => a + b);
  final floored = [
    for (final w in cleaned) (w / sum) < minShare ? minShare : (w / sum),
  ];
  final fsum = floored.fold<double>(0, (a, b) => a + b);
  return [for (final w in floored) w / fsum];
}

/// قلب ترتيب أعمدة الجدول إلى العربية (س-134، D-128 — دفعة 11) —
/// الدالة النقية الوحيدة التي يمرر بها البنّاءان كل جدول: علة المالك
/// «التقارير تصدر بدون مراعاة الاتجاه العربي في الأعمدة» جذرها أن
/// بنّاء الجداول بمكتبة pdf يبني الأعمدة يساراً←يميناً رغم كون النص
/// عربياً والاتجاه rtl حوله — فالعلاج بنقطة واحدة هنا: قلب القائمة
/// قبل البناء فيصير العمود الأول (الحساب/الصنف/الطرف) أقصى اليمين
/// ثم المدين ثم الدائن ثم الرصيد بلفظه الحرفي — ويخرج منه كل مطبوعات
/// البرنامج (الفواتير والسندات والتقارير الست) بلا مساس بأي نداء.
List<String> rtlColumnOrder(List<String> columns) =>
    columns.reversed.toList(growable: false);

/// قلب خلايا كل صف بنفس الدالة العلوية — تركيب الأعمدة المقلوبة.
List<List<String>> rtlRowOrder(List<List<String>> rows) => [
      for (final row in rows) row.reversed.toList(growable: false),
    ];

/// س418 (جولة العلاج الثانية — بأمر المالك «مشكلة القوسين ليست محصورة
/// في دليل الحسابات... فهي مشكلة عامة، قم بالإصلاح»): قلب أزواج
/// الأقواس الانعكاسية بالاتجاه العربي حصراً — بنمط [rtlColumnOrder]
/// ذاته: تحويل مشترك بنقطة واحدة يخدم كل نص المطبوعة (العنوان
/// والترويسة وخلايا الجدول والخلاصة والنص الحر) فلا معالجة لكل شاشة
/// ولا لكل حقل.
///
/// الجذر المشخّص (س417 بند 4): الأقواس محارف انعكاسية بالعرض العربي
/// (Bidi Mirroring — القوس يُرسم مرآته في السياق العربي) والمسار
/// الموحد س414 لا يعكسها فتُرسم «(» حيث ينتظر القارئ «)» فتُقرأ
/// الأقواس مقلوبة («العملاء (ذمم مدينة)» تُرسم بالعملاء) ذمم مدينة(»).
/// والعلاج: قلب الزوج بالمصدر قبل التشكيل فيرسمه المسار الموحد صواباً.
///
/// الحدود الصادقة: حصراً حين يحمل النص حروفاً عربية (خلايا لاتينية
/// وأرقام خالصة تبقى بلا مساس — أرقام السيناريوهات المعروفة تُرى كما
/// هي D-092) وحصراً بغير اللغة الإنجليزية للمطبوعة (مطبوعتها بالاتجاه
/// اللاتيني لا انعكاس فيه أصلاً) — والمجموعة المنعكسة أزواج الأقواس
/// الثلاثة ( ) و[ ] و{ } حصراً.
final RegExp _arabicLettersRe = RegExp(
    '[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]');

bool _hasArabicLetters(String s) => _arabicLettersRe.hasMatch(s);

String mirrorBracketsForRtl(String s, {bool? isEnglish}) {
  final english = isEnglish ?? S.isEnglish;
  if (english || !_hasArabicLetters(s)) return s;
  final buf = StringBuffer();
  for (final cu in s.codeUnits) {
    switch (cu) {
      case 0x28: // (
        buf.writeCharCode(0x29); // )
        break;
      case 0x29: // )
        buf.writeCharCode(0x28); // (
        break;
      case 0x5B: // [
        buf.writeCharCode(0x5D); // ]
        break;
      case 0x5D: // ]
        buf.writeCharCode(0x5B); // [
        break;
      case 0x7B: // {
        buf.writeCharCode(0x7D); // }
        break;
      case 0x7D: // }
        buf.writeCharCode(0x7B); // {
        break;
      default:
        buf.writeCharCode(cu);
    }
  }
  return buf.toString();
}

/// س418: تحويل النص الواحد بكل مكوناته (قلب الأقواس ثم التشكيل) —
/// نقطة التحويل الموحدة التي يمر عليها كل نص المطبوعة داخل البنّاء
/// ([buildDocumentPdf] يبني بها لسانه `t`) — دالة عامة خالصة
/// قابلة للاختبار المباشر بمحرك حقيقي.
String shapedPdfText(GsubFont gsub, String s, {required bool isEnglish}) =>
    gsub.shapeToCarriers(mirrorBracketsForRtl(s, isEnglish: isEnglish));

/// صف ترويسة أو خلاصة — سطر «تسمية: قيمة» بمساحة تسمية نسبية.
/// transform: تشكيل GSUB للداخلين بمحرك gsub (2026-12-10) — والقيمة
/// المولدة النقية هي الأصل حين المسار القائم.
List<pw.Widget> _pairLines(
  List<(String, String)> pairs,
  pw.Font regular,
  pw.Font bold,
  double fontSize,
  double labelWidth, {
  String Function(String)? transform,
}) {
  final t = transform ?? (String s) => s;
  return [
    for (final (label, value) in pairs)
      pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: labelWidth,
                child: pw.Text(t('$label:'),
                    style: pw.TextStyle(font: bold, fontSize: fontSize)),
              ),
              pw.Expanded(
                child: pw.Text(t(value),
                    style: pw.TextStyle(font: regular, fontSize: fontSize)),
              ),
            ],
          ),
        ),
  ];
}

/// البنّاء العام الموحد لكل مستندات المرحلة وتقاريرها — عنوان ومجموعة
/// أزواج ترويسة (تسمية: قيمة) وجدول أعمدة وأسطر وسطور خلاصة، كله RTL
/// بخط المكتبة المدمجة المختار، والتخطيط كله بنسب الصفحة (D-103)،
/// والأعمدة الرقمية تمتد يساراً لا تُقطع.
Future<Uint8List> buildDocumentPdf({
  required String title,
  required List<(String, String)> headerPairs,
  required List<String> columns,
  required List<List<String>> rows,
  required List<(String, String)> footerPairs,
  required PdfPageFormat format,

  /// س203: قاعدة البيانات لقراءة بيانات المنشأة — الطباعة التجارية
  /// (الاسم ووسائل الاتصال أول الورقة حين حُفظت) والغائب يعيد
  /// الترويسة القائمة حرفاً بلا كسر. القراءة من المصدر عند كل طباعة
  /// فلا كاش يَقْدَم (الاستعادة تعيد البيانات والترويسة تتبعها).
  DiqqahDatabase? db,
  String? fontKey,

  /// س418 (جولة العلاج الثانية): أصول البناء المحلولة مسبقاً (الخطان
  /// والعلامتان وبيانات المنشأة ولغة المطبوعة) للبناء بعزل خلفي —
  /// [PdfBuildAssets]. الغائب (الافتراضي) يبني على خيط الواجهة بالسلوك
  /// القائم حرفاً — والبنّاء نفسه حين يُستدعى بلا أصول يحلها هنا ثم
  /// يعيد بناء المستند بعزل خلفي (انظر أول جسمه) فلا مساس بأي مستدعٍ
  /// قائم.
  PdfBuildAssets? assets,

  /// س-127/س-128 (دفعة 10، D-123): صور بنود الصف الأول — يُمرر غير null
  /// حصراً حين مفتاح نوع المستند مفعّل من الإعدادات (الافتراضي معطل
  /// في كل المستندات بلفظ المالك). العمود مربع قبل اسم الصنف بنمط
  /// النسب (D-103)، والاحتواء لا القص (D-121)، وبلا صورة يعرض النائب
  /// البصري بأول حرف (س-125/D-122).
  List<Uint8List?>? rowLeadingImages,

  /// أول حرف اسم الصنف لكل صف — حرف النائب البصري بالحالات بلا صورة.
  List<String>? rowPlaceholderLetters,

  /// س-140 (D-134 — دفعة 12): سطر خلاصة تحت الجدول مباشرة — عمود
  /// «مستلم» بقسيمة البيع يلخصه «مستلم X من Y» توضيحاً للزبون لا
  /// يغيّر أرقاماً. null في المطبوعات الأخرى فلا شيء يظهر.
  String? summaryText,
  /// س50/8 (س-160/D-158): سطر التفقيط المستقل بلا تسمية — عرف الشيكات
  /// وفواتير البرمجيات العربية: «فقط ... لا غير» يقف وحده لا يسبقه
  /// لفظ «بالكلمات» يضاعف الكلام. null في المطبوعات الأخرى فلا شيء.
  String? standoutLine,

  /// س162 (الشطر الثاني D-103/م-45): أوزان أعمدة الجدول النسبية بيد
  /// المستخدم — بنفس ترتيب `columns` المنطقي (قبل القلب)، وتُنظَّم
  /// بnormalizedColumnWeights ويُتجاهل الطول غير المطابق فلا كسر،
  /// والغائب يعيد الأعمدة المتساوية القائمة حرفاً (حارس انحدار).
  List<double>? columnWeights,

  /// س162: النص الحر أعلى الورقة (بعد صندوق الترويسة وقبل الجدول) —
  /// الفراغ أو المسافات لا يطبع شيئاً فالغائب مطابق القائم حرفاً.
  String? freeHeaderText,

  /// س162: النص الحر أسفل الورقة (بعد الخلاصات وقبل توقيع العلامة) —
  /// عرف «شكراً لتعاملكم معنا» بفواتير البرمجيات.
  String? freeFooterText,
}) async {
  final key = fontKey ?? activeFontKey;
  // س418 (جولة العلاج الثانية — بأمر المالك «من المهم وجود زر للإلغاء
  // ومؤشر تقدم ورسالة النتيجة» علاجاً لبُعد الحجم من PD-1 س417 بند 6):
  // العزل الخلفي التلقائي — الأصول الثقيلة الجذور الخيطية (الخطان
  // بrootBundle والعلامتان بذاكرتهما وبيانات المنشأة بقاعدة البيانات
  // ولغة المطبوعة بساكنها) تُحل هنا على خيط الواجهة ثم يُبنى المستند
  // كله بعزل خلفي بذاكرة مستقلة فلا يجمد الخيط خلال إعداد الملف الكبير
  // ولا يضغطه ضغط ذاكرته — والاستدعاء الداخلي بالأصول المحمّلة يبني
  // مباشرة فلا تكرار — والحزمة كلها بيانات خالصة تعبر العزل بأمان
  // (لا db ولا سياق واجهة داخل الإغلاق — عرف البروتوكول الصريح).
  if (assets == null) {
    final resolved = await loadPdfBuildAssets(fontKey: fontKey, db: db);
    final resolvedKey = key;
    return Isolate.run(() => buildDocumentPdf(
          title: title,
          headerPairs: headerPairs,
          columns: columns,
          rows: rows,
          footerPairs: footerPairs,
          format: format,
          fontKey: resolvedKey,
          rowLeadingImages: rowLeadingImages,
          rowPlaceholderLetters: rowPlaceholderLetters,
          summaryText: summaryText,
          standoutLine: standoutLine,
          columnWeights: columnWeights,
          freeHeaderText: freeHeaderText,
          freeFooterText: freeFooterText,
          assets: resolved,
        ));
  }
  final english = assets.isEnglish;
  final (regular, bold) = (
    GsubFont(GsubShapingEngine.parse(assets.regularData)),
    GsubFont(GsubShapingEngine.parse(assets.boldData)),
  );
  // س413/س414 (التوحيد): محرك GSUB حاضر دائماً — كل العائلات بمساره
  // (بأمر المالك «وحد آلية الطباعة بين الخطوط كلها») — فدوال التشكيل
  // تعبره لكل نص بالمطبوعة، وToUnicode يملأ لكل الخطوط فيسلم النسخ.
  final gsub = (_gsubPairOf(regular) ?? _gsubPairOf(bold))!;
  // س418: اللسان الموحد بنقطة التحويل الواحدة — قلب الأقواس الانعكاسية
  // بالعربية ثم التشكيل — فيخدم كل نص المطبوعة (بنمط rtlColumnOrder).
  final t = (String s) => shapedPdfText(gsub, s, isEnglish: english);
  final m = _PdfMetrics.fromPage(format);
  // س203: بيانات المنشأة — بالأصول المحمّلة هي المحلولة مسبقاً على
  // الخيط الرئيسي (الفشل هناك سقوط آمن بالقيمة null فلا طباعة تُكسر —
  // عرف brandAsset ذاته)، وdb لا يُعبّر العزل فلا مسار قراءة هنا.
  final CompanyProfile? company = assets.company;
  // س162: الأوزان المنظمة تُحسب مرة واحدة — والطول غير المطابق يتجاهلها
  // فلا كسر، والغائب يعيد الأعمدة المتساوية القائمة حرفاً.
  final weightsNorm = normalizedColumnWeights(columnWeights);
  final useWeightsTable = weightsNorm != null &&
      columnWeights != null &&
      columnWeights.length == columns.length;
  // س418: بعد فحص الأصول المبكر أعلاه [assets] محال للنوع — فلا
  // مقارنة زائدة ولا مسار ميت: العلامتان ببيتاتهما المحمولة والشركة
  // بحلها المسبق (db لا يُعبُر العزل أصلاً — الإغلاق لا يمرره).
  final headerBrand = assets.headerBrand;
  final footerBrand = assets.footerBrand;

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );

  doc.addPage(
    pw.MultiPage(
      // س413 (جلسة المعالجة — بأمر المالك «لا بد من علاج الطباعة فهو
      // أمر ضروري» و«وحد آلية الطباعة بين الخطوط كلها»): الطباعة
      // الطويلة (PD-1) كانت على الصفحة المفردة تسقط الجدول الأطول منها
      // كله مع كل ما بعده (مسبار س413 بكل العائلات الست: 120 سطراً →
      // ورقة بالعنوان والعلامة فقط) — وMultiPage يمتد بالجدول (Table
      // من SpanningWidget) عبر الصفحات فيخرج السجل كاملاً: رؤوس
      // الأعمدة بصفه الأول وأسطره تتوالى حتى آخره وسطر العدد والخاتمة.
      pageFormat: format,
      margin: pw.EdgeInsets.all(m.margin),
      maxPages: 500,
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      // س238 (D-241/3 — المرحلة د-1): اتجاه الورقة تبع اللغة الفعالة
      // — العربية من اليمين كما كانت، والإنكليزية من اليسار (عكس
      // الاتجاه تلقائياً يسري على المطبوعات كما على الشاشات). س418:
      // تُحل على الخيط الرئيسي وتعبر بالأصول (ساكنها بعزل جديد
      // يقرأ العربية افتراضاً).
      textDirection:
          english ? pw.TextDirection.ltr : pw.TextDirection.rtl,
      // س413: خاتمة العلامة بأسفل كل صفحة (كانت أسفل الورقة الوحيدة
      // بالمسافة المرنة — عرف المطبوعات: العلامة بأسفل كل ورقة).
      footer: (context) => footerBrand != null
          ? pw.Center(
              child: pw.Image(pw.MemoryImage(footerBrand),
                  height: m.footerStampSize * 2.6),
            )
          : pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: pw.Text(t(S.printPrintedBy),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                      font: regular,
                      fontSize: m.footerStampSize,
                      color: PdfColors.grey600)),
            ),
      build: (context) => [
            pw.Text(t(title),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(font: bold, fontSize: m.titleSize)),
            pw.SizedBox(height: m.smallGap),
            if (company != null)
              // س203: الطباعة التجارية — هوية المنشأة أول الورقة:
              // الاسم بخط عريض وتحته وسائل الاتصال كما دُخلت، والعلامة
              // ونصها النائب حين لا بيانات محفوظة (س-157/D-155).
              pw.Column(children: [
                pw.Text(t(company.name),
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(font: bold, fontSize: m.brandSize)),
                for (final line in _companyContactLines(company))
                  pw.Text(t(line),
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          font: regular,
                          fontSize: m.headerTextSize,
                          color: PdfColors.grey700)),
              ])
            else if (headerBrand != null)
              pw.Center(
                child: pw.Image(pw.MemoryImage(headerBrand),
                    height: m.brandSize * 2.6),
              )
            else
              pw.Text(t(S.printAppBranding),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: regular, fontSize: m.brandSize)),
            pw.SizedBox(height: m.boxGap),
            if (headerPairs.isNotEmpty) ...[
              pw.Container(
                padding: pw.EdgeInsets.all(m.boxPadding),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: _pairLines(
                        headerPairs, regular, bold, m.headerTextSize, m.labelWidth,
                        transform: t),
                  ),
              ),
              pw.SizedBox(height: m.boxGap),
            ],
            // س162: النص الحر أعلى الورقة — والفراغ لا يطبع شيئاً حرفاً.
            if (freeHeaderText != null &&
                freeHeaderText.trim().isNotEmpty) ...[
              pw.Text(t(freeHeaderText.trim()),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                      font: regular, fontSize: m.headerTextSize)),
              pw.SizedBox(height: m.boxGap),
            ],
            if (rows.isEmpty)
              pw.Padding(
                padding: pw.EdgeInsets.symmetric(vertical: m.boxGap),
                child: pw.Text(t(S.printNoLines),
                    textAlign: pw.TextAlign.center,
                    style:
                        pw.TextStyle(font: regular, fontSize: m.headerTextSize)),
              )
            else if (rowLeadingImages != null)
              _imageTable(
                columns: columns,
                rows: rows,
                images: rowLeadingImages,
                letters: rowPlaceholderLetters,
                regular: regular,
                bold: bold,
                imageColWidth: m.tableCellSize * 4.2,
                headerSize: m.tableHeaderSize,
                cellSize: m.tableCellSize,
                // س162: أوزان الأعمدة النصية — المساحة النصية هي عرض
                // المحتوى مطروحاً منه عمود الصورة الثابت، والوزن المنطقي
                // يُقلب مع الأعمدة فلا انزياح.
                weights: useWeightsTable ? columnWeights : null,
                textSpace: format.width - 2 * m.margin - m.tableCellSize * 4.2,
                transform: t,
              )
            else if (useWeightsTable)
              // س162: جدول الأوزان الحرّة — بديل المتساوي بنفس الزينة
              // (الحدود والترويسة الرمادية والصفوف المتبادلة والمحاذاة
              // يميناً) حصراً فلا جديد إلا العرض.
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400),
                columnWidths: {
                  for (var i = 0; i < columns.length; i++)
                    i: pw.FractionColumnWidth(
                        weightsNorm[columns.length - 1 - i]),
                },
                children: [
                  pw.TableRow(
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      for (final c in rtlColumnOrder(columns))
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: pw.Text(t(c),
                              textAlign: pw.TextAlign.right,
                              style: pw.TextStyle(
                                  font: bold,
                                  fontSize: m.tableHeaderSize)),
                        ),
                    ],
                  ),
                  for (var i = 0; i < rtlRowOrder(rows).length; i++)
                    pw.TableRow(
                      decoration: i.isOdd
                          ? const pw.BoxDecoration(color: PdfColors.grey50)
                          : null,
                      children: [
                        for (final cell in rtlRowOrder(rows)[i])
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: pw.Text(t(cell),
                                textAlign: pw.TextAlign.right,
                                style: pw.TextStyle(
                                    font: regular,
                                    fontSize: m.tableCellSize)),
                          ),
                      ],
                    ),
                ],
              )
            else
              pw.TableHelper.fromTextArray(
                // س-134/D-128: القلب هنا نقطة الإصلاح الوحيدة — أعمدة
                // الجدول النصي تمرر مقلوبة فيصير الأول أقصى اليمين.
                headers: [for (final c in rtlColumnOrder(columns)) t(c)],
                data: [
                  for (final row in rtlRowOrder(rows))
                    [for (final cell in row) t(cell)],
                ],
                border: pw.TableBorder.all(color: PdfColors.grey400),
                headerStyle: pw.TextStyle(
                    font: bold, fontSize: m.tableHeaderSize),
                cellStyle: pw.TextStyle(
                    font: regular, fontSize: m.tableCellSize),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                cellAlignment: pw.Alignment.centerRight,
                oddRowDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey50),
              ),
            // س-140/D-134: سطر خلاصة «مستلم X من Y» تحت الجدول مباشرة
            // — عرضٌ توضيحي للزبون لا رقم محاسبي.
            if (summaryText != null && summaryText.isNotEmpty) ...[
              pw.Padding(
                padding: pw.EdgeInsets.only(top: m.smallGap),
                child: pw.Text(t(summaryText),
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                        font: bold, fontSize: m.tableCellSize)),
              ),
              pw.SizedBox(height: m.boxGap),
            ],
            pw.SizedBox(height: m.boxGap),
            if (footerPairs.isNotEmpty)
              pw.Container(
                padding: pw.EdgeInsets.all(m.boxPadding),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: _pairLines(
                      footerPairs, regular, bold, m.headerTextSize, m.labelWidth,
                      transform: t),
                ),
              ),
            if (standoutLine != null && standoutLine.isNotEmpty) ...[
              pw.SizedBox(height: m.smallGap),
              pw.Text(t(standoutLine),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                      font: bold, fontSize: m.headerTextSize)),
            ],
            // س162: النص الحر أسفل الورقة — بعد التفقيط وقبل توقيع العلامة.
            if (freeFooterText != null &&
                freeFooterText.trim().isNotEmpty) ...[
              pw.SizedBox(height: m.smallGap),
              pw.Text(t(freeFooterText.trim()),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                      font: bold, fontSize: m.headerTextSize)),
            ],
      ],
    ),
  );

  // gsub: تعبئة خريطة ToUnicode العكسية قبل الحفظ (النسخ من المطبوعة
  // سليم بالعربي المشكَّل) — س413/س414: بالتوحيد صارت لكل العائلات
  // (كانت حكراً على الداخلين) فيسلم النسخ من كل مطبوعة.
  gsub.fillUnicodeCmaps();
  return doc.save();
}

/// جدول الطباعة بعمود الصورة (س-127/س-128، دفعة 10) — العمود مربع
/// بعرض نسبي من قياس الصفحة (D-103)، والصورة فيه بالاحتواء لا
/// القص (D-121)، وبلا صورة دائرة النائب بأول حرف (س-125/D-122).
/// ارتفاع الصف ثابت بعرض العمود فلا يتفاضل الجدول (س-127).
/// س-134/D-128 (دفعة 11): عمود الصورة أقصى **اليمين** بقلب التركيب
/// ذاته — الأعمدة النصية تمرر مقلوبة الدالة النقية وخلية الصورة
/// تُلحق آخراً فيركب الصف من اليمين: [الأعمدة المقلوبة…، الصورة].
pw.Widget _imageTable({
  required List<String> columns,
  required List<List<String>> rows,
  required List<Uint8List?>? images,
  required List<String>? letters,
  required pw.Font regular,
  required pw.Font bold,
  required double imageColWidth,
  required double headerSize,
  required double cellSize,
  // س162: أوزان الأعمدة النصية المنطقية (قبل القلب) ومساحتها الكلية —
  // الغائب يعود FlexColumnWidth المتساوي القائم حرفاً.
  List<double>? weights,
  double? textSpace,
  // تشكيل GSUB للداخلين بمحرك gsub (2026-12-10) — والنقية الأصل حين
  // المسار القائم.
  String Function(String)? transform,
}) {
  final t = transform ?? (String s) => s;
  pw.Widget imageCell(int index) {
    final side = imageColWidth - 6;
    final bytes = images != null && index < images.length
        ? images[index]
        : null;
    if (bytes != null && bytes.isNotEmpty) {
      return pw.Padding(
        padding: const pw.EdgeInsets.all(3),
        child: pw.Center(
          child: pw.SizedBox(
            width: side,
            height: side,
            child: pw.Image(
              pw.MemoryImage(bytes),
              fit: pw.BoxFit.contain, // D-121: احتواء لا قص ولا تمدد
            ),
          ),
        ),
      );
    }
    final letter = letters != null && index < letters.length
        ? letters[index]
        : S.stockCountQuestionAlone;
    return pw.Padding(
      padding: const pw.EdgeInsets.all(3),
      child: pw.Center(
        child: pw.Container(
          width: side,
          height: side,
          alignment: pw.Alignment.center,
          decoration: const pw.BoxDecoration(
            color: PdfColors.grey200,
            shape: pw.BoxShape.circle,
          ),
          child: pw.Text(
            letter.isEmpty ? S.stockCountQuestionAlone : letter.characters.first,
            style: pw.TextStyle(
              font: bold,
              fontSize: cellSize * 1.3,
              color: PdfColors.grey700,
            ),
          ),
        ),
      ),
    );
  }

  pw.Widget textCell(String text, {required bool header}) => pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(
          t(text),
          textAlign: pw.TextAlign.right,
          style: pw.TextStyle(
            font: header ? bold : regular,
            fontSize: header ? headerSize : cellSize,
          ),
        ),
      );

  // س-134/D-128: الأعمدة النصية مقلوبة والصورة آخر خلية (أقصى اليمين)
  // — وعرض العمود الثابت يُفهرس بموضعه الجديد آخر الجدول.
  final orderedColumns = rtlColumnOrder(columns);
  final orderedRows = rtlRowOrder(rows);
  final imageColIndex = orderedColumns.length; // آخر عمود = أقصى اليمين
  final useWeights = weights != null &&
      textSpace != null &&
      weights.length == columns.length;
  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey400),
    columnWidths: {
      imageColIndex: pw.FixedColumnWidth(imageColWidth),
      // س162: النصية بالأوزان المقلوبة مع الأعمدة أو المتساوية القائمة.
      if (useWeights)
        for (var i = 0; i < orderedColumns.length; i++)
          i: pw.FixedColumnWidth(
              weights[columns.length - 1 - i] * textSpace)
      else
        for (var i = 0; i < orderedColumns.length; i++)
          i: const pw.FlexColumnWidth(1),
    },
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          for (final c in orderedColumns) textCell(c, header: true),
          textCell(S.printImageWord, header: true),
        ],
      ),
      for (var i = 0; i < orderedRows.length; i++)
        pw.TableRow(
          decoration: i.isOdd
              ? const pw.BoxDecoration(color: PdfColors.grey50)
              : null,
          children: [
            for (final cell in orderedRows[i]) textCell(cell, header: false),
            imageCell(i),
          ],
        ),
    ],
  );
}

/// تعقيم اسم ملف المشاركة (س-154/D-152 — دفعة 16، علّة المالك الحية
/// 2026-11-02): تسمية العرض المعتمدة للفواتير والسندات (م-44/D-071)
/// تحمل المائل `/` بين السنة والرقم — «فاتورة بيع 2026/000003» —
/// والنظام الملفي في كل المنصات يفسره فاصل مجلد فيتولد مسار
/// «cache/فاتورة بيع 2026/000003.pdf» بمجلد لا وجود له فتقعد
/// PathNotFoundException (errno = 2) وتُمنع مشاركة طباعة فاتورة
/// المالك كما بلغ بصورته. العلاج بنقطة واحدة كما عادة الدوال النقية
/// (نمط rtlColumnOrder): كل اسم ملف مشاركة يمر من هنا قبل كتابته —
/// محارف المسار المحجوزة في المنصات الثلاث `\ / : * ? " < > |`
/// ومحارف التحكم تصير شرطة، والمتواليات تنقل لشرطة واحدة، وأطراف
/// النقطة والشرطة والفراغ تنظف (فلا ملف مخفي بنقطة أولى ولا اسم
/// ينتهي بشرطة)، والخالي يعود «مستند». تسمية العرض على الشاشات
/// وداخل الورقة المطبوعة كما هي بلا مساس — العلة في حدّ الملف
/// لا في الصيغة المعتمدة.
String safeFileName(String name) {
  var out = name
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '-')
      .replaceAll(RegExp(r'-{2,}'), '-')
      .trim();
  out = out
      .replaceAll(RegExp(r'^[.\-]+'), '')
      .replaceAll(RegExp(r'[.\s\-]+$'), '');
  return out.isEmpty ? S.printDocumentWord : out;
}

/// س203: أسطر اتصال المنشأة تحت اسمها — الهاتف والعنوان والرقم
/// الضريبي كما دخلها المالك، والفارغ يسقط سطراً فلا شرطات عذراء.
List<String> _companyContactLines(CompanyProfile company) => [
      if (company.phone != null && company.phone!.trim().isNotEmpty)
        company.phone!.trim(),
      if (company.address != null && company.address!.trim().isNotEmpty)
        company.address!.trim(),
      if (company.taxNumber != null && company.taxNumber!.trim().isNotEmpty)
        S.printTaxNumberOf(company.taxNumber!.trim()),
    ];

/// مشاركة ملف PDF بنافذة النظام (نمط D-056 المعتمد للنسخ الاحتياطية:
/// إخراج الملف من مجلد التطبيق إلى مكان يختاره المالك) — يُكتب ملف
/// مؤقت بمجلد التخزين المؤقت ويُشارك باسمه، والاسم يعقَّم بـ
/// safeFileName حصراً قبل الكتابة (س-154/D-152) فلا مائل تسمية
/// العرض ولا محرف مسار يمرر للنظام الملفي.
Future<void> sharePdfBytes(
  Uint8List bytes,
  String fileName,
) async {
  final dir = await getTemporaryDirectory();
  final safeName = safeFileName(fileName);
  final file = File(p.join(dir.path, safeName));
  await file.writeAsBytes(bytes, flush: true);
  await SessionIdleGuard.instance.suspendWhile(() => Share.shareXFiles(
    [XFile(file.path, mimeType: 'application/pdf')],
    subject: safeName,
    text: S.printDocumentFrom,
  ));
}

/// مشاركة ملف CSV بنافذة النظام (F-166 — الدفعة 20) — نفس مسار PDF
/// المعتمد: ملف مؤقت بمجلد التخزين المؤقت واعتمام الاسم بـsafeFileName
/// حصراً قبل الكتابة (س-154/D-152)، والنوع text/csv. النص الوارد يحمل
/// BOM ضمنه (من buildCsvSnapshot) فتُكتب البايتات بعربي سليم في Excel.
Future<void> shareCsvBytes(
  String csv,
  String fileName,
) async {
  final dir = await getTemporaryDirectory();
  final safeName = safeFileName(fileName);
  final file = File(p.join(dir.path, safeName));
  await file.writeAsString(csv, flush: true);
  await SessionIdleGuard.instance.suspendWhile(() => Share.shareXFiles(
    [XFile(file.path, mimeType: 'text/csv')],
    subject: safeName,
    text: S.printDocumentFrom,
  ));
}

/// الطباعة المباشرة بحوار الطباعة — حيثما لا تدعم المنصة تُغلف بلطف
/// برسالة عربية (D-101 معروض: التصدير والمشاركة أولًا على كل منصة،
/// والطباعة المباشرة ميزة المنصة الداعمة).
Future<void> printPdfBytes(
  BuildContext context,
  Uint8List bytes,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  } catch (e) {
    messenger.showSnackBar(SnackBar(
      content: Text(S.printDirectUnsupported(e, dqTag(e))),
    ));
  }
}
