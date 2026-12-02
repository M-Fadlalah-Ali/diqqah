// D-258 (س244 — بمقترح المالك وبموافقة المستشار): مسار المشاركة الثنائي
// — بعد الضغط على أيقونة المشاركة تظهر الخطوة الأولى (اختيار الصيغة:
// PDF أو CSV) ثم الخطوة الثانية (اختيار الوجهة: التنزيل إلى مجلد
// التنزيلات أو الحفظ على الجهاز بمنتقي النظام) — فالتصدير CSV صار
// الخطوةَ الثانية من المشاركة لا زراً مستقلاً بجانبها، والبطاقة
// نظيفة بلا أعمدة دائمة (عرف D-246: الأفعال خلف الأيقونات لا
// الأعمدة الدائمة).
//
// D-257 (س244): الاعتماد على الأيقونات لا النصوص — الخطوتان بلاطات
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
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'print_service.dart';

/// صيغة الملف المشترك — الخطوة الأولى (D-258).
enum DiqqahShareFormat { pdf, csv }

/// وجهة المشاركة — الخطوة الثانية (D-258): تنزيل صامت إلى مجلد
/// التنزيلات أو حفظ على الجهاز بمنتقي النظام.
enum DiqqahShareDestination { downloads, saveOnDevice }

/// مسار المشاركة الثنائي كاملاً (D-258): خطوة الصيغة فخطوة الوجهة
/// فالتسليم — والبناءان مؤجلان إلى ما بعد الاختيارين فلا يُبنى ملف
/// بلا وجهة (لا عمل ضائع بلا اختيار).
///
/// [db] لتسجيل الأخطاء بالتشخيص (dqLog بعرف الشاشات) و[logContext]
/// لسانُ مصدر الخطأ بالسجل.
Future<void> showDiqqahShareFlow(
  BuildContext context, {
  required DiqqahDatabase db,
  required Future<Uint8List> Function() buildPdf,
  required Future<String> Function() buildCsv,
  required String pdfName,
  required String csvName,
  String logContext = 'share_flow',
}) async {
  final format = await _pickShareFormat(context);
  if (format == null || !context.mounted) return;
  final destination = await _pickShareDestination(context);
  if (destination == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final isPdf = format == DiqqahShareFormat.pdf;
  final fileName = isPdf ? pdfName : csvName;
  try {
    final bytes = isPdf
        ? await buildPdf()
        : Uint8List.fromList(utf8.encode(await buildCsv()));
    if (destination == DiqqahShareDestination.downloads) {
      final quiet = await downloadDocumentFile(bytes, fileName);
      if (quiet) {
        messenger.showSnackBar(SnackBar(
          content: Text(S.shareDownloadedDone(fileName)),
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
  } catch (e) {
    await dqLog(db, e, context: logContext);
    messenger.showSnackBar(SnackBar(
      content: Text(S.shareFlowFailed(e, dqTag(e))),
    ));
  }
}

/// الخطوة الأولى — صيغة الملف (D-257: أيقونة أولاً ولسان ثانياً).
Future<DiqqahShareFormat?> _pickShareFormat(BuildContext context) =>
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
              onTap: () =>
                  Navigator.of(sheetContext).pop(DiqqahShareFormat.csv),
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

/// «تنزيل» — نزول صامت إلى مجلد التنزيلات بلا حوار: يعود true إن نزل
/// صامتاً وfalse إن سقط إلى نافذة مشاركة النظام (فالنافذة جوابُها
/// الأصيل فلا رسالة فوقها).
///
/// - **أندرويد**: قناة `diqqah/files/download` الصغيرة بMediaStore
///   Downloads (API 29+ بلا إذن) — والقناة غائبة (اختبارات) أو
///   المنصة أقدم أو الفشل كله يسقط إلى نافذة المشاركة.
/// - **سطح المكتب**: مجلد تنزيلات المستخدم مباشرة (path_provider)
///   بالاسم المعقّم — التعارض استبدالٌ لا تكرار (المستند يتجدد
///   بمحتواه فالأحدث أصدق).
Future<bool> downloadDocumentFile(Uint8List bytes, String fileName) async {
  final safeName = safeFileName(fileName);
  final mime =
      safeName.toLowerCase().endsWith('.csv') ? 'text/csv' : 'application/pdf';
  if (Platform.isAndroid) {
    final uri = await _androidDownloadsInsert(safeName, mime, bytes);
    if (uri != null) return true;
    await _shareBytesFallback(bytes, safeName, mime);
    return false;
  }
  try {
    final dir = await getDownloadsDirectory();
    if (dir != null) {
      final file = File(p.join(dir.path, safeName));
      await file.writeAsBytes(bytes, flush: true);
      return true;
    }
  } catch (_) {
    // السقوط إلى المشاركة — لا خروج بلا ملف.
  }
  await _shareBytesFallback(bytes, safeName, mime);
  return false;
}

/// «حفظ على الجهاز» — منتقي حفظ النظام بالاسم المقترح (file_picker
/// saveFile: SAF بأندرويد وحوار أصيل بويندوز): يعود true إن حُفظ
/// وfalse إن أُلغي أو سقط إلى نافذة المشاركة.
Future<bool> saveDocumentFileToDevice(Uint8List bytes, String fileName) async {
  final safeName = safeFileName(fileName);
  final mime =
      safeName.toLowerCase().endsWith('.csv') ? 'text/csv' : 'application/pdf';
  try {
    final path = await FilePicker.platform.saveFile(
      dialogTitle: S.shareDestinationSave,
      fileName: safeName,
      bytes: bytes,
    );
    if (path == null || path.isEmpty) return false;
    // ويندوز يعيد المسار ويكتب بنفسه؛ والمنصات الأخرى قد تعيد مساراً
    // بلا كتابة فالاستبانة كتابةٌ إن بقي الملف غائباً.
    final file = File(path);
    if (!await file.exists()) {
      await file.writeAsBytes(bytes, flush: true);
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
  await Share.shareXFiles(
    [XFile(file.path, mimeType: mime)],
    subject: safeName,
    text: S.printDocumentFrom,
  );
}
