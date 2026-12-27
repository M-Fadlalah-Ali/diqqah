import 'dart:async' show Completer, unawaited;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/material.dart';

import 'l10n/app_strings.dart';

// ═══════════════════════════════════════════════════════════════════
// س418 — جولة العلاج الثانية (بأمر المالك «عرضك مقبول لمعالجة زمن
// إعداد الملف للطباعة، من المهم وجود زر للإلغاء ومؤشر تقدم، ورسالة
// النتيجة» و«أوافق على عرضك لعلاج ضخامة حجم الملف المعد للطباعة»):
// حوار تقدم إعداد ملف الطباعة القابل للإلغاء برسالة نتيجة، وعتبة
// تحذير للكشف الكبير مع تقسيمه أجزاءً — بيت واحد صغير خلف نقاط
// الإخراج الموحدة (printDrilldownDoc وshowDiqqahShareFlow) فكل أسطح
// الطباعة تخدمها بلا نسخ (عرف F-166: مصدر واحد).
// ═══════════════════════════════════════════════════════════════════

/// س418: عتبة تحذير الكشف الكبير — تقدير المستشار بتكليف المالك
/// («انت أقدر على تقدير عتبة التحذير من خلال حساباتك وتقديراتك»):
/// قياس س414 المطبوعي ~16-20 سطرًا بالصفحة A4 عرضيًا، وتجربة المالك
/// المثبتة على جهازه (س417) بطباعة ناجحة لـ44 صفحة — فعتبة 1500
/// سطرًا (~75+ صفحة) تجاوزت المقياس المثبت مرتين فتستحق تحذيرًا قبل
/// البناء، والبناء فوقها يُعرض عليه التقسيم.
const int kStatementWarnRows = 1500;

/// س418: حجم الجزء عند التقسيم — 800 سطرًا (~40-50 صفحة) ضمن مقياس
/// تجربة 44 صفحة المثبتة على الجهاز، فكل جزء يُبنى بذاكرة مريحة
/// وتُشارك الأجزاء دفعة واحدة.
const int kStatementPartRows = 800;

/// س418: تقدير صفحات الكشف — قياس س414: ~20 سطرًا بالصفحة A4 عرضيًا
/// (تقدير إرشادي لعرض التحذير لا وعدًا — التصفيح الفعلي للبنّاء).
int estimatedStatementPages(int rows) => (rows / 20).ceil();

/// س418: تقسيم أسطر الكشف أجزاءً — دالة خالصة بنمط rtlColumnOrder:
/// كل جزء [partSize] سطرًا حصراً (والأخير بما بقي) والقائمة الفارغة
/// جزءًا واحداً فارغاً حرفاً.
List<List<List<String>>> partitionStatementRows(
    List<List<String>> rows, int partSize) {
  if (partSize <= 0) return [rows];
  final parts = <List<List<String>>>[];
  for (var i = 0; i < rows.length; i += partSize) {
    parts.add(
        rows.sublist(i, i + partSize > rows.length ? rows.length : i + partSize));
  }
  if (parts.isEmpty) parts.add([]);
  return parts;
}

/// س418: نتيجة حوار الكشف الكبير — تقسيم أو ملف واحد أو إلغاء.
enum BigStatementChoice { split, singleFile, cancel }

/// س418: حوار تحذير الكشف الكبير — عتبة [kStatementWarnRows] فما فوق
/// تعرض عدد أسطره وتقدير صفحاته وتنصح بالتقسيم: تقسيم أجزاءً أو ملف
/// واحد بإصرار صاحبه أو إلغاء.
Future<BigStatementChoice> confirmBigStatement(
    BuildContext context, int rowCount) async {
  final choice = await showDialog<BigStatementChoice>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      key: const ValueKey('print_big_statement_dialog'),
      title: Text(S.printBigStatementTitle),
      content: Text(S.printBigStatementBody(
          rowCount, estimatedStatementPages(rowCount))),
      actions: [
        TextButton(
          key: const ValueKey('print_big_statement_cancel'),
          onPressed: () =>
              Navigator.of(dialogContext).pop(BigStatementChoice.cancel),
          child: Text(S.cancelAction),
        ),
        TextButton(
          key: const ValueKey('print_big_statement_single'),
          onPressed: () =>
              Navigator.of(dialogContext).pop(BigStatementChoice.singleFile),
          child: Text(S.printBigStatementSingle),
        ),
        FilledButton(
          key: const ValueKey('print_big_statement_split'),
          onPressed: () =>
              Navigator.of(dialogContext).pop(BigStatementChoice.split),
          child: Text(S.printBigStatementSplit),
        ),
      ],
    ),
  );
  return choice ?? BigStatementChoice.cancel;
}

/// س418: حوار تقدم إعداد ملف الطباعة — يُعرض قبل بدء البناء فيبقى
/// مرسوماً حياً (البناء يجري بعزل خلفي — س418 بprint_service — فلا
/// يجمد الخيط) ويغلق عند تمامه:
///
/// - **مؤشر تقدم**: شريط غير محدد الدورة مع عدد أسطر المستند (والجزء
///   الجاري حين التقسيم) — إحراز غير محدد صادق: البنّاء لا ينشر
///   مراحل جزئية فلا يوعد بعددٍ زائف.
/// - **زر إلغاء**: يقطع الانتظار فوراً ويغلق الحوار — والبناء الجاري
///   بعزلٍ مستقل يُترك يتم ثم يُتجاهل نتاجه (دلالة صادقة موثقة: لا
///   إيهام بقتل العزل — النتيجة تُهدر لا تُسلّم).
/// - **رسالة النتيجة**: الإلغاء رسالة «أُلغي إعداد الملف» هنا — والنجاح
///   والفشل بلسان مسار التسليم القائم (رسائل التنزيل والحفظ القائمة
///   وshareFlowFailed للفشل) فلا رسالة فوق رسالة.
///
/// يعيد بايتات الملف عند التمام أو null عند الإلغاء — والبناء الفاشل
/// يرمي ليلتقطه المستدعي بلسانه القائم.
Future<Uint8List?> runPdfBuildWithProgress(
  BuildContext context, {
  int? rowCount,
  required Future<Uint8List> Function() build,
  String? partLabel,
}) async {
  // المستوردان قبل أي انتظار — لا سياق فوق فجوة غير متزامنة.
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);
  var cancelled = false;
  final cancelSignal = Completer<void>();
  // البناء يبدل فوراً — وهو بعزل خلفي فالخيط حر يرسم الحوار حياً.
  final buildFuture = build();
  // الحوار غير قابل للإغلاق خارج زره حصراً (النقر خارجه لا يجيب).
  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: AlertDialog(
        key: ValueKey(
            'print_progress_dialog${partLabel == null ? '' : '_part'}'),
        title: Text(S.printProgressTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LinearProgressIndicator(
              key: ValueKey('print_progress_bar'),
              minHeight: 6,
            ),
            const SizedBox(height: 12),
            if (rowCount != null)
              Text(S.printProgressBody(rowCount),
                  key: const ValueKey('print_progress_rows')),
            if (partLabel != null) ...[
              const SizedBox(height: 4),
              Text(partLabel, key: const ValueKey('print_progress_part')),
            ],
          ],
        ),
        actions: [
          TextButton(
            key: const ValueKey('print_progress_cancel'),
            onPressed: () {
              cancelled = true;
              if (!cancelSignal.isCompleted) cancelSignal.complete();
              Navigator.of(dialogContext).pop();
            },
            child: Text(S.cancelAction),
          ),
        ],
      ),
    ),
  ));
  try {
    // سباق البناء مع الإلغاء: أول الواصلين يحسم — الإلغاء فوري
    // والبناء يُترك يتم بذاته ثم يُتجاهل نتاجه.
    final Uint8List? bytes = await Future.any([
      buildFuture,
      cancelSignal.future.then((_) => null),
    ]);
    if (cancelled) {
      // زر الإلغاء أغلق الحوار بنفسه — ورسالة الإلغاء نتيجة صادقة.
      buildFuture.ignore();
      messenger.showSnackBar(
          SnackBar(content: Text(S.printProgressCancelled)));
      return null;
    }
    navigator.pop(); // إغلاق حوار التقدم عند تمام البناء.
    return bytes;
  } catch (e) {
    navigator.pop(); // فشل البناء: الحوار يغلق والخطأ يرتقي لمستدعيه.
    rethrow;
  }
}
