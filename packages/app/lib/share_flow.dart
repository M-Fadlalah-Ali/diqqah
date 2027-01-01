// D-258 (س244 — بمقترح المالك وبموافقة المستشار): مسار المشاركة الثنائي
// — بعد الضغط على أيقونة المشاركة تظهر الخطوة الأولى (اختيار الصيغة:
// PDF أو CSV) ثم الخطوة الثانية (اختيار الوجهة: التنزيل إلى مجلد
// التنزيلات أو الحفظ على الجهاز بمنتقي النظام) — فالتصدير CSV صار
// الخطوةَ الثانية من المشاركة لا زراً مستقلاً بجانبها، والبطاقة
// نظيفة بلا أعمدة دائمة (عرف D-246: الأفعال خلف الأيقونات لا
// الأعمدة الدائمة).
//
// D-313 (الموجة 6 دفعتها الثانية — بكلمتي المالك «التصدير كلاهما»
// و«الخيارات الثلاثة pdf و csv واكسل»): مرشح الصيغ بثلاثته دائماً
// (PDF وCSV وأكسل XLSX بكل سطح مشاركة — والـPDF القائم لا يُحذف)
// ومرشح النطاقات بثلاثته للأرشيف (كل السجلات من البداية الأوسط
// الافتراضي بطلبه / نتيجة الفلاتر والمدى كاملة / المعروض حالياً
// القائم حرفاً) — والمستند الواحد (فاتورة أو أمر أو عرض) لا خطوة
// نطاق له: نطاقه ذاته فالخطوة تسقط عنه بصدق (لا خيارات كاذبة على ما
// لا نطاق فيه) وتُبنى صورته الثلاث بالصيغة المختارة.
//
// D-257 (س244): الاعتماد على الأيقونات لا النصوص — الخطوات ببلاطات
// بأيقوناتها الكبيرة أولاً ولسانها ثانياً، وكل بلاطة تُلخَّص بأيقونتها
// قبل نصها.
//
// الوجهتان:
// - «تنزيل»: الملف ينزل إلى مجلد التنزيلات بلا حوار — أندرويد بقناة
//   MediaStore الصغيرة (API 29+ — وما قبله يسقط إلى نافذة مشاركة
//   النظام فلا يخيب الطريق)، وسطح المكتب بمجلد تنزيلات المستخدم
//   مباشرة.
// - «حفظ على الجهاز»: منتقي حفظ النظام (SAF بأندرويد وحوار الحفظ
//   الأصيل بويندوز) بالاسم المقترح — والإلغاء صمت لا رسالة.
//
// والسقوط الآمن قانونٌ هنا: تعذر التنزيل الصامت أو تعذر المنتقي يسقط
// إلى نافذة مشاركة النظام القائمة (نمط D-056) فلا يخرج المستخدم بلا
// ملفه أبداً — والفشل الحقيقي رسالة عربية لا صمت (عرف الجلسات).
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:diqqah_domain/diqqah_domain.dart'
    show kDataExportKey, xlsxMimeType;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'csv_export_prefs.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'pdf_progress.dart';
import 'print_service.dart';
import 'session_guard.dart';

/// صيغة الملف المشترك — الخطوة الأولى (D-258 ثم D-313: الثلاثة دائماً).
enum DiqqahShareFormat { pdf, csv, excel }

/// نطاق التصدير — مرشح النطاقات (D-313): الأوسع افتراضاً بطلب المالك
/// «أريد النطاق الأوسع من البداية» فترتيب البلاطات الأوسع أولاً —
/// والأسطح ذات المستند الواحد تسقط الخطوة كلها (لا نطاق فيما لا
/// مجموعة فيه — الخيارات الكاذبة محظورة).
enum DiqqahShareScope {
  /// كل السجلات من البداية — الأوسط والافتراضي (طلب المالك الحرفي).
  allRecords,

  /// نتيجة الفلاتر والمدى الحالية كاملة.
  filtered,

  /// المعروض حالياً القائم حرفاً.
  displayed,
}

/// وجهة المشاركة — الخطوة الأخيرة (D-258): تنزيل صامت إلى مجلد
/// التنزيلات أو حفظ على الجهاز بمنتقي النظام.
enum DiqqahShareDestination { downloads, saveOnDevice }

/// مسار المشاركة كاملاً (D-258 ثم D-313): خطوة الصيغة فخطوة النطاق
/// (للأسطح ذات المجموعة) فخطوة الوجهة فالتسليم — والبناء مؤجل إلى ما
/// بعد الاختيارات فلا يُبنى ملف بلا وجهة (لا عمل ضائع بلا اختيار).
///
/// [scopes] يحدد خطوة النطاق: فارغة (المستند الواحد) تُسقط الخطوة
/// ويُبنى بـDiqqahShareScope.displayed الذي لا تبالي به بناة المستند
/// الواحد؛ وغير فارغة تعرض بلاطات نطاقات بترتيب الأوسع أولاً
/// (الافتراضي بطلب المالك).
///
/// ن-91 (م10): بناء CSV يستقبل فاصل الملف المختار من إعدادات الجهاز
/// (csvExportSeparator) لحظة الطلب — فالباني الواحد يكتب بفاصل واحد
/// والأرقام أرقام الشاشة حرفاً (F-166) بلا مساس.
///
/// [db] لتسجيل الأخطاء بالتشخيص (dqLog بعرف الشاشات) و[logContext]
/// لسانُ مصدر الخطأ بالسجل.
Future<void> showDiqqahShareFlow(
  BuildContext context, {
  required DiqqahDatabase db,
  required Future<Uint8List> Function(DiqqahShareScope scope) buildPdf,
  required Future<String> Function(
      DiqqahShareScope scope, String csvSeparator) buildCsv,
  required Future<Uint8List> Function(DiqqahShareScope scope) buildExcel,
  required String pdfName,
  required String csvName,
  required String excelName,
  String logContext = 'share_flow',
  List<DiqqahShareScope> scopes = const [],

  /// س408 (ج-1 — كتالوق س5 الشطر الثنائي): هل هذا السطح مستنداً
  /// واحداً لعميل يخصه؟ المستند الواحد (فاتورة/سند/أمر/عرض)
  /// يبقى بكل صيغه بيد حامل وحدته («طباعة/مشاركة المستند للعميل
  /// لحامل وحدته» — البائع يطبع فاتورة العميل عند التسليم)، وأما
  /// الأسطح الجماعية (تقارير وكشوف وقوائم كبيرة) فتصدير بياناتها
  /// CSV/أكسل خلف بوابة «تصدير البيانات» — المدير حصراً افتراضاً
  /// (النجمة تشملها) ثم منحها يدوياً لمن تثق به — وPDF الطباعة
  /// ليس تصديراً فتبقى بلا باب. الجلسة الخالية تمر بعرفها القائم
  /// (س332 — الجهاز الواحد بلا أبواب).
  bool clientDocument = false,
}) async {
  // س408 (ج-1): بوابة التصدير — صلاحية الجلسة الحية لحظة الفتح لا
  // لقطة قديمة (نمط HM-2) — والمعفي منها المستند الواحد حصراً.
  final exportAllowed = clientDocument ||
      await _sessionCanExportData(db);
  final format = await _pickShareFormat(context,
      dataExportAllowed: exportAllowed);
  if (format == null || !context.mounted) return;
  final DiqqahShareScope scope;
  if (scopes.isNotEmpty) {
    final picked = await _pickShareScope(context, scopes);
    if (picked == null || !context.mounted) return;
    scope = picked;
  } else {
    // المستند الواحد: لا خطوة نطاق — وصورته الثلاث ذات المستند.
    scope = DiqqahShareScope.displayed;
  }
  final destination = await _pickShareDestination(context);
  if (destination == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final isPdf = format == DiqqahShareFormat.pdf;
  final isExcel = format == DiqqahShareFormat.excel;
  final fileName = switch (format) {
    DiqqahShareFormat.pdf => pdfName,
    DiqqahShareFormat.csv => csvName,
    DiqqahShareFormat.excel => excelName,
  };
  try {
    // س418 (جولة العلاج الثانية — بأمر المالك «من المهم وجود زر
    // للإلغاء ومؤشر تقدم ورسالة النتيجة»): بناء PDF خلف حوار تقدم
    // قابل للإلغاء — والبناء نفسه بعزل خلفي داخل buildDocumentPdf
    // فلا خيط واجهة مجمداً خلال إعداد الملف (زر التنزيل بلا كاسر
    // انتظار — س417 بند 1). الإلغاء ينهي المسار برسالة «أُلغي» ولا
    // ملف يُبنى بعدها (لا عمل ضائع بلا اختيار — عرف الد-258 ذاته).
    // CSV وأكسل بلا حوار: بنيتهما خفيفة لحظية لا تستحق كاسر انتظار.
    final Uint8List? pdfBytes = isPdf
        ? await runPdfBuildWithProgress(context, build: () => buildPdf(scope))
        : null;
    if (isPdf && pdfBytes == null) return; // أُلغي — رسالته أُظهرت.
    final bytes = isPdf
        ? pdfBytes!
        : isExcel
            ? await buildExcel(scope)
            // ن-91 (م10): الفاصل المختار من إعدادات الجهاز لحظة
            // البناء — لا نسخة لكل شاشة ولا قيمة حرة.
            : Uint8List.fromList(
                utf8.encode(await buildCsv(scope, csvExportSeparator.value)));
    if (destination == DiqqahShareDestination.downloads) {
      final quiet = await downloadDocumentFile(bytes, fileName);
      if (quiet != null) {
        // س493 (SH-2): الوجهة الكاملة بالرسالة لا الاسم المجرد — فعلى
        // سطح المكتب يجد المالك ملفه بمساره (والاسم وحده يلتبس بكل
        // تنزيل سابق بالاسم ذاته).
        messenger.showSnackBar(SnackBar(
          content: Text(S.shareDownloadedDone(quiet)),
        ));
      }
      // غير الصامت: سقط إلى نافذة مشاركة النظام فالنافذة نفسها جواب
      // — لا رسالة فوق رسالة (فراغ هادئ).
    } else {
      final saved = await saveDocumentFileToDevice(bytes, fileName);
      if (saved) {
        messenger.showSnackBar(SnackBar(
          content: Text(S.shareSavedDone(fileName)),
        ));
      }
      // الإلغاء (null) صمت لا رسالة — عرف منتقي النظام.
    }
    // س488 (RS-6): خروج بيانات من الجهاز له أثر — حدث تدقيق باسم مصدره
    // وصيغته ونطاقه (لا تصدير بصمت)، بأقصى جهد لا حاجز.
    try {
      await db.recordSystemEvent('data_exported', payload: {
        'context': logContext,
        'format': format.name,
        'scope': scope.name,
      });
    } catch (_) {}
  } catch (e) {
    await dqLog(db, e, context: logContext);
    messenger.showSnackBar(SnackBar(
      content: Text(S.shareFlowFailed(e, dqTag(e))),
    ));
  }
}

/// س408 (ج-1): هل تجلس الجلسة الحية بوابة «تصدير البيانات»؟ — بلا
/// جلسة تمر (عرف الجهاز الواحد)، وبدورها تُفحص لحظة الفتح بنمط
/// حرس فتح الوحدات س384 (HM-2) لا بلسان النجمة وحدها (بوابة مفتاح
/// صريح يُمنح من شاشة الصلاحيات).
Future<bool> _sessionCanExportData(DiqqahDatabase db) async {
  try {
    final perms = await db.sessionPermissions();
    return perms == null || perms.allowsSub(kDataExportKey);
  } catch (_) {
    return true;
  }
}

/// الخطوة الأولى — صيغة الملف (D-257: أيقونة أولاً ولسان ثانياً —
/// وD-313: الثلاثة دائماً بكل سطح — PDF القائم لا يُحذف).
/// س408 (ج-1): CSV وأكسل خلف بوابة «تصدير البيانات» بالأسطح
/// الجماعية — بلاطتاهما معطلتان بسطر إفصاح يسمّي البوابة (قلم
/// معطل لا مخفي — F2) وPDF الطباعة سليمة بلا باب.
Future<DiqqahShareFormat?> _pickShareFormat(
    BuildContext context,
    {bool dataExportAllowed = true}) =>
    showModalBottomSheet<DiqqahShareFormat>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                S.shareFormatStepTitle,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            ListTile(
              key: const ValueKey('share_format_pdf'),
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('PDF'),
              subtitle: Text(S.shareFormatPdfSubtitle),
              onTap: () =>
                  Navigator.of(sheetContext).pop(DiqqahShareFormat.pdf),
            ),
            ListTile(
              key: const ValueKey('share_format_csv'),
              leading: const Icon(Icons.table_view_outlined),
              title: const Text('CSV'),
              subtitle: Text(S.shareFormatCsvSubtitle),
              // س408 (ج-1): البوابة تعطّل CSV بالأسطح الجماعية.
              onTap: dataExportAllowed
                  ? () =>
                      Navigator.of(sheetContext).pop(DiqqahShareFormat.csv)
                  : null,
            ),
            ListTile(
              key: const ValueKey('share_format_excel'),
              leading: const Icon(Icons.grid_on_outlined),
              title: const Text('Excel'),
              subtitle: Text(S.shareFormatExcelSubtitle),
              // س408 (ج-1): والبوابة ذاتها تعطّل أكسل.
              onTap: dataExportAllowed
                  ? () =>
                      Navigator.of(sheetContext).pop(DiqqahShareFormat.excel)
                  : null,
            ),
            if (!dataExportAllowed)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  S.shareExportGateReason,
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

/// خطوة النطاق — مرشح النطاقات (D-313): الأوسع أولاً لأنه الافتراضي
/// بطلب المالك — وبلاطات بترتيب القرار حرفاً (ج ثم ب ثم أ).
Future<DiqqahShareScope?> _pickShareScope(
    BuildContext context, List<DiqqahShareScope> scopes) =>
    showModalBottomSheet<DiqqahShareScope>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                S.shareScopeStepTitle,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final scope in scopes)
              ListTile(
                key: ValueKey('share_scope_${scope.name}'),
                leading: Icon(switch (scope) {
                  DiqqahShareScope.allRecords => Icons.all_inclusive,
                  DiqqahShareScope.filtered => Icons.filter_alt_outlined,
                  DiqqahShareScope.displayed => Icons.visibility_outlined,
                }),
                title: Text(switch (scope) {
                  DiqqahShareScope.allRecords => S.shareScopeAllRecords,
                  DiqqahShareScope.filtered => S.shareScopeFiltered,
                  DiqqahShareScope.displayed => S.shareScopeDisplayed,
                }),
                subtitle: Text(switch (scope) {
                  DiqqahShareScope.allRecords =>
                    S.shareScopeAllRecordsSubtitle,
                  DiqqahShareScope.filtered => S.shareScopeFilteredSubtitle,
                  DiqqahShareScope.displayed =>
                    S.shareScopeDisplayedSubtitle,
                }),
                onTap: () => Navigator.of(sheetContext).pop(scope),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

/// الخطوة الثانية — وجهة المشاركة (D-257: أيقونة أولاً ولسان ثانياً).
Future<DiqqahShareDestination?> _pickShareDestination(BuildContext context) =>
    showModalBottomSheet<DiqqahShareDestination>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                S.shareDestinationStepTitle,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            ListTile(
              key: const ValueKey('share_destination_download'),
              leading: const Icon(Icons.download_outlined),
              title: Text(S.shareDestinationDownload),
              subtitle: Text(S.shareDestinationDownloadSubtitle),
              onTap: () => Navigator.of(sheetContext)
                  .pop(DiqqahShareDestination.downloads),
            ),
            ListTile(
              key: const ValueKey('share_destination_save'),
              leading: const Icon(Icons.save_outlined),
              title: Text(S.shareDestinationSave),
              subtitle: Text(S.shareDestinationSaveSubtitle),
              onTap: () => Navigator.of(sheetContext)
                  .pop(DiqqahShareDestination.saveOnDevice),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

/// MIME الوجهة لاسم الملف — الثلاثة القانونية (D-313: أكسل انضم):
/// CSV نصي وXLSX جدول بيانات والباقي PDF مستند.
String documentMimeFor(String safeName) {
  final lower = safeName.toLowerCase();
  if (lower.endsWith('.csv')) return 'text/csv';
  if (lower.endsWith('.xlsx')) return xlsxMimeType;
  return 'application/pdf';
}

/// س493 (SH-2): حاقن مجلد التنزيلات للاختبار حصراً — الإنتاج يعمل
/// بgetDownloadsDirectory وحده (عرف saveOverride: ما يُختبر هو ما
/// يُشغَّل حرفاً)؛ والحقن لازم لأن قناة path_provider على لينكس
/// الاختبار محرّسة بmacOS فلا سبيل لمحاكاتها من القناة.
@visibleForTesting
Future<Directory?> Function()? debugDownloadsDirOverride;

/// «تنزيل» — نزول صامت إلى مجلد التنزيلات بلا حوار: يعود بمسار
/// الوجهة إن نزل صامتاً (بسطح المكتب المسار كاملاً — SH-2)، وبالاسم
/// المعقّم بأندرويد حيث يدير MediaStore الموقع، وnull إن سقط إلى نافذة
/// مشاركة النظام (فالنافذة جوابُها الأصيل فلا رسالة فوقها).
///
/// - **أندرويد**: قناة `diqqah/files/download` الصغيرة بMediaStore
///   Downloads (API 29+ بلا إذن) — والقناة غائبة (اختبارات) أو
///   المنصة أقدم أو الفشل كله يسقط إلى نافذة المشاركة.
/// - **سطح المكتب**: مجلد تنزيلات المستخدم مباشرة (path_provider).
///   س493 (SH-2 — دفعة الرابعة): التعارض لم يبقَ استبدالاً صامتاً —
///   الملف القائم لصاحبه فالجديد باسمٍ فريد (تذييل -2/-3…)، والوجهة
///   تُعرض كاملةً بالرسالة لا اسمًا مجرداً.
Future<String?> downloadDocumentFile(Uint8List bytes, String fileName) async {
  final safeName = safeFileName(fileName);
  final mime = documentMimeFor(safeName);
  if (Platform.isAndroid) {
    final uri = await _androidDownloadsInsert(safeName, mime, bytes);
    if (uri != null) return safeName;
    await _shareBytesFallback(bytes, safeName, mime);
    return null;
  }
  try {
    final dir = await (debugDownloadsDirOverride ?? getDownloadsDirectory)();
    if (dir != null) {
      // SH-2: لا استبدال صامت لملفٍ قائم — الاسم الفريد بتذييل متصل
      // (من شاء الاستبدال فمسار النظام بيده؛ أما نحن فلا نطأ ملفاً
      // قائماً بلا إذن صريح من صاحبه).
      final dot = safeName.lastIndexOf('.');
      final stem = dot > 0 ? safeName.substring(0, dot) : safeName;
      final ext = dot > 0 ? safeName.substring(dot) : '';
      var target = File(p.join(dir.path, safeName));
      for (var n = 2; await target.exists(); n++) {
        target = File(p.join(dir.path, '$stem-$n$ext'));
      }
      await target.writeAsBytes(bytes, flush: true);
      return target.path;
    }
  } catch (_) {
    // السقوط إلى المشاركة — لا خروج بلا ملف.
  }
  await _shareBytesFallback(bytes, safeName, mime);
  return null;
}

/// «حفظ على الجهاز» — منتقي حفظ النظام بالاسم المقترح (file_picker
/// saveFile: SAF بأندرويد وحوار أصيل بويندوز): يعود true إن حُفظ
/// وfalse إن أُلغي أو سقط إلى نافذة المشاركة.
Future<bool> saveDocumentFileToDevice(Uint8List bytes, String fileName) async {
  final safeName = safeFileName(fileName);
  final mime = documentMimeFor(safeName);
  try {
    final path = await SessionIdleGuard.instance.suspendWhile(() => FilePicker.platform.saveFile(
      dialogTitle: S.shareDestinationSave,
      fileName: safeName,
      bytes: bytes,
    ));
    if (path == null || path.isEmpty) return false;
    // س493 (SH-1 — دفعة الرابعة): الكتابة الصريحة دائماً على مسارات
    // الملفات الحقيقية — منتقي سطح المكتب يعيد المسار ولا يكتب
    // البايتات (تصميم الحزمة)، فاختيار ملفٍ قائم مع «استبدال» كان
    // يعلن «تم الحفظ» ولا يكتب شيئاً (القائم يظل قديمه). ومسار
    // content:// (أندرويد SAF) خارج ملكية dart:io فلا نكتبه — الحزمة
    // كتبت بايتاته بنفسها هناك.
    if (!path.startsWith('content://')) {
      await File(path).writeAsBytes(bytes, flush: true);
    }
    return true;
  } catch (_) {
    await _shareBytesFallback(bytes, safeName, mime);
    return false;
  }
}

/// قناة تنزيل أندرويد — إدراج MediaStore Downloads الصغير: ترجع URI
/// الملف أو null عند غياب القناة/قدم المنصة/أي فشل (السقوط الصادق).
Future<String?> _androidDownloadsInsert(
    String name, String mime, Uint8List bytes) async {
  const channel = MethodChannel('diqqah/files/download');
  try {
    return await channel.invokeMethod<String>('insert', {
      'name': name,
      'mime': mime,
      'data': base64Encode(bytes),
    });
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

/// السقوط الآمن: نافذة مشاركة النظام القائمة (نمط D-056) — ملف مؤقت
/// باسم معقّم ونافذة النظام جوابها الأصيل.
Future<void> _shareBytesFallback(
    Uint8List bytes, String safeName, String mime) async {
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, safeName));
  await file.writeAsBytes(bytes, flush: true);
  await SessionIdleGuard.instance.suspendWhile(() => Share.shareXFiles(
    [XFile(file.path, mimeType: mime)],
    subject: safeName,
    text: S.printDocumentFrom,
  ));
}
