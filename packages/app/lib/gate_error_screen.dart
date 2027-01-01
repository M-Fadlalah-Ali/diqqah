/// شاشة فشل الافتتاح — D-197 (دفعة التحصين الافتتاحي، س96).
///
/// العقد الجديد بعد العلة الميدانية (تحديث b24→b26 على جهاز المالك
/// فشلَ ولو أظهر دورة تدوير أبدية بلا كلمة ولا كود): **لا دورة أبدية
/// بعد اليوم** — أي فشل في افتتاح البوابة (المجلد أو التبني أو لقطة
/// الأمان أو فتح القاعدة وترقية المخطط أو فحص التهيئة) يعرض رسالته
/// الحقيقية كاملةً قابلة للتحديد والنسخ، بزري إعادة المحاولة والمشاركة.
///
/// والمشاركة هنا بديل السجل: نص الخطأ يُشارك نصاً حصراً بلا ملفات
/// ولا صلاحيات (share_plus القائمة) — فلقطة المالك للشاشة أو نصها
/// المُشارك يحمل ما كان سطرُ logcat يحمله حرفياً.
///
/// س479 (GE-1): لم تعد طريقاً مسدوداً — زر «استعادة نسخة احتياطية»
/// يستعيد على مستوى الملف (fileLevelRestoreFlow) فلا يحبس فشلُ القاعدة
/// صاحبَ البيانات عن نسخه: منتقي الملف ثم التأكيد بوقائعه ثم التطبيق،
/// فإعادة المحاولة بعدها تفتح البرنامج على النسخة المستعادة.
///
/// التوجيه الأمني مثبت بالشاشة ذاتها: لا حذف للطبيق — بيانات القاعدة
/// بملفها والإعادة آمنة دائماً (الترحيلات آمنة التكرار، ولقطة الأمان
/// preup* تحفظ الأصل النقي — D-197).
library;

import 'package:flutter/material.dart';

import 'package:share_plus/share_plus.dart';

import 'adaptive.dart';
import 'l10n/app_strings.dart';
import 'restore_gate_screen.dart' show fileLevelRestoreFlow;

/// شاشة فشل الافتتاح — رسالة حقيقية وزرّا إعادة ومشاركة، وثالث
/// الاستعادة الطارئة (س479).
class GateErrorScreen extends StatelessWidget {
  /// نص الفشل كاملاً: المرحلة التي رمت ثم الاستثناء الحقيقي.
  final String message;

  /// س490 (MN-5): ملخص المرحلة الظاهر (مثل «فتح قاعدة البيانات») —
  /// النص الخام كاملاً خلف كشف التفاصيل التقنية فلا تُعرض مسارات
  /// الملفات وأسماء الاستثناءات لحاجة صاحب الجهاز، والمشاركة تحمله
  /// كاملاً بيد صاحبه (قيمة الدعم قائمة بلا فضح افتراضي). الغائب =
  /// السلوك القديم كاملاً (شاشات الاستدعاء القديمة).
  final String? stageSummary;

  /// إعادة محاولة الافتتاح من البداية (الترحيلات آمنة التكرار).
  final VoidCallback onRetry;

  /// س479 (GE-1): مسار ملف القاعدة المعطوبة — وجهة الاستعادة الطارئة.
  /// الفارغ = الزر لا يُعرض (حقن الاختبارات بلا مسار حقيقي).
  final String? dbPath;

  /// س479 (GE-1): بعد استعادة طارئة ناجحة — مسح الخطأ وإعادة المحاولة
  /// على النسخة المستعادة (يد الجذر لا محاولة فوق ملف ميت).
  final void Function()? onFileRestored;

  const GateErrorScreen({
    super.key,
    required this.message,
    required this.onRetry,
    this.stageSummary,
    this.dbPath,
    this.onFileRestored,
  });

  Future<void> _share() async {
    // نص حصراً — بلا ملفات ولا صلاحيات، والقناة القائمة share_plus.
    // س479 (GE-2): العنوان التمييزي ثم جسم الرسالة الحقيقي كاملاً
    // (كان يمر بدالة تسميتها المضللة فتقتطع) — والمرسل المفيد كله هنا.
    await Share.share('${S.gateErrorHeading}\n\n$message');
  }

  Future<void> _restore(BuildContext context) async {
    final path = dbPath;
    final restored = onFileRestored;
    if (path == null || restored == null) return;
    await fileLevelRestoreFlow(
      context,
      dbPath: path,
      onRestored: restored,
    );
  }

  @override
  Widget build(BuildContext context) {
    final canRestore = dbPath != null && onFileRestored != null;
    return Scaffold(
      key: const ValueKey('gate_error_screen'),
      body: DiqqahAdaptiveCenter(child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              Icon(
                Icons.error_outline,
                size: 56,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                S.gateErrorHeading,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                S.gateErrorBody,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              // س490 (MN-5): المرحلة الظاهرة بلغة صاحبها — والخام خلف
              // الكشف (مفيد للدعم لكنه يكشف مسار القاعدة واسم المستخدم
              // بالنظام، فلا يُعرض افتراضياً والمشاركة تحمله بيد صاحبه).
              if (stageSummary != null) ...[
                Text(
                  S.gateErrorStageLabel,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  stageSummary!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: stageSummary == null
                    ? Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: SingleChildScrollView(
                          child: SelectableText(message),
                        ),
                      )
                    : SingleChildScrollView(
                        child: ExpansionTile(
                          key: const ValueKey('gate_error_details'),
                          tilePadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(S.gateErrorDetailsToggle),
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: SelectableText(message),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const ValueKey('gate_retry'),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(S.gateErrorRetry),
              ),
              const SizedBox(height: 12),
              if (canRestore) ...[
                OutlinedButton.icon(
                  key: const ValueKey('gate_error_restore'),
                  onPressed: () => _restore(context),
                  icon: const Icon(Icons.restore),
                  label: Text(S.gateErrorRestoreAction),
                ),
                const SizedBox(height: 12),
              ],
              TextButton.icon(
                key: const ValueKey('gate_share'),
                onPressed: _share,
                icon: const Icon(Icons.share),
                label: Text(S.gateErrorShare),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      )),
    );
  }
}
