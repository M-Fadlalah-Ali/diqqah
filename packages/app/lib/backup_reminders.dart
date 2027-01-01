/// تذكيرات النسخ الذكية — الواجهة الأغنى (تكليف 2026-11-13 §3 و§8-8
/// و§10-1، دفعة 2 من نظام النسخ): لوحة صفوف داخل بطاقة النسخ المجدول
/// بالإعدادات، كل صف رسالة مبنية على حالة البيانات الفعلية (عدد
/// الأيام وتاريخ آخر نسخة ونسبة الحصة الحية) لا تذكيراً عاماً — ومعه
/// زر فعل مباشر: «أنشئ نسخة الآن (مع المرفقات)» أو «افتح الكتالوج».
///
/// فصل الطبقات (F-010): منطق الاستحقاق نقيٌّ بمجال بلا Flutter أصلاً
/// (noBackupFor30Days وattachmentsReminderDue — backup_schedule.dart)
/// وهذه الطبقة عرض خالص فوق شارة BackupHealth التي يحسبها المركز بعد
/// كل نسخة وكل إقلاع — فتتجدد اللوحة لحظة تجدد الشارة
/// (ValueListenableBuilder على notifier المركز).
///
/// س487 (BG-3): والتواريخ تُعرض بالتوقيت المحلي للجهاز (تحويل صريح
/// من UTC المخزنة) — معيار واحد في شاشات النسخ كلها (نمط شاشة المزامنة)،
/// فلا يظهر «أمس» لنسخة وُلدت بعد منتصف الليل بتوقيت مكان صاحبها.
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'auto_backup_prefs.dart';
import 'backup_center.dart';
import 'l10n/app_strings.dart';

/// هوية التذكير — والترتيب بالقائمة بترتيب الأولوية الموثق (الفشل
/// أولًا ثم انقطاع الحماية ثم المرفقات ثم الحصة فالبطارية).
enum BackupReminderId {
  failure,
  stale30,
  attachments,
  hourlyQuota,
  quotaWarn,
  hourlyBattery,

  /// س487 (AB-2): النسخ التلقائي متوقف بيد صاحبه (المفتاح الرئيسي أو
  /// كل الدورات) — إفصاح دائم لا ينتظر تحذير الثلاثين يوماً.
  autoOff,

  /// س487 (BC-1): خزنة الجهاز غير مقروءة فالنسخ الجارية بمفتاح
  /// البرنامج — «نسخ غير محمية» بالمتلقي نفسه.
  vaultDown,

  /// س490 (MN-2): تعذر تشغيل مركز النسخ عند الإقلاع — لا نسخ تلقائية
  /// حتى إعادة التشغيل (فشل البدء مسجل DQ-1138).
  centerDown
}

/// شدة التذكير تقرر لون الصف وأيقونته (ق-ن8: أحمر للفشل، برتقالي
/// للتذكيرات، معلوماتي لما لا يطلب فعلًا).
enum BackupReminderSeverity { urgent, warn, info }

/// فعل التذكير المباشر — زر واحد بحد أقصى لكل صف لا قائمة أزرار:
/// الإنشاء مع المرفقات (غنى نقطة الاستعادة) أو فتح الكتالوج (تصدير/
/// حذف/تحقق) أو بلا فعل للإعلامي الصرف.
enum BackupReminderAction { createNowWithImages, openCatalog, none }

/// صف تذكير جاهز للعرض — باني البناء النقي يملؤه بالرسائل الحية.
class BackupReminder {
  final BackupReminderId id;
  final BackupReminderSeverity severity;
  final String title;
  final String message;
  final BackupReminderAction action;
  final String actionLabel;

  const BackupReminder({
    required this.id,
    required this.severity,
    required this.title,
    required this.message,
    required this.action,
    required this.actionLabel,
  });
}

/// س487 (BG-3): تاريخ يومي بتوقيت الجهاز المحلي — المخزن UTC يُحوَّل
/// للعرض فلا يظهر «أمس» لنسخة بين منتصف الليل والثالثة فجراً.
String _fmtDay(DateTime? utc) {
  if (utc == null) return '';
  final t = utc.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)}';
}

/// نسبة مئوية صحيحة مقربة — لا كسور عشرية تخدش القراءة.
int _pct(double fraction) => (fraction * 100).round();

/// بناء صفوف التذكير من شارة الصحة — نقي قابل للاختبار بلا واجهة.
/// القاعدة: كل صف بياناته الحية في رسالته (§3: «رسالة مبنية على حالة
/// البيانات الفعلية»)؛ وتخطي السارية بالحصة (≥95%) يغني عن تحذير
/// عتبة 80% المتكرر في الحالة ذاتها — صف أقوى واحد خير من صفين
/// يقولان الشيء نفسه.
List<BackupReminder> buildBackupReminders(
  BackupHealth h, {
  /// س487 (AB-2): هل النسخ التلقائي متوقف بيد صاحبه؟ (المفتاح الرئيسي
  /// مطفأ أو كل الدورات مفرغة) — صف الإفصاح الدائم.
  bool autoOff = false,
}) {
  final out = <BackupReminder>[];
  if (h.failureMessage != null) {
    out.add(BackupReminder(
      id: BackupReminderId.failure,
      severity: BackupReminderSeverity.urgent,
      title: S.remindersBackupFailedTitle,
      message:
          S.remindersBackupFailedBody(h.failureMessage),
      action: BackupReminderAction.openCatalog,
      actionLabel: S.remindersOpenCatalog,
    ));
  }
  if (h.noBackupFor30Days) {
    out.add(BackupReminder(
      id: BackupReminderId.stale30,
      severity: BackupReminderSeverity.urgent,
      title: S.remindersNoRecentSnapshot,
      message: h.lastAnyUtc == null
          ? S.remindersNoneYet
          : S.remindersStale(h.computedAtUtc.difference(h.lastAnyUtc!).inDays, _fmtDay(h.lastAnyUtc)),
      action: BackupReminderAction.createNowWithImages,
      actionLabel: S.remindersBackupNow,
    ));
  }
  if (h.attachmentsStale) {
    out.add(BackupReminder(
      id: BackupReminderId.attachments,
      severity: BackupReminderSeverity.warn,
      title: S.remindersAttachmentsOut,
      message: h.latestWithImagesUtc == null
          ? S.remindersAttachmentsNone
          : S.remindersAttachmentsSince(_fmtDay(h.latestWithImagesUtc)),
      action: BackupReminderAction.createNowWithImages,
      actionLabel: S.remindersBackupWithAttachments,
    ));
  }
  if (h.hourlySkippedQuota) {
    out.add(BackupReminder(
      id: BackupReminderId.hourlyQuota,
      severity: BackupReminderSeverity.warn,
      title: S.remindersQuotaPaused,
      message: S.remindersQuotaPausedBody(_pct(h.quotaUsedFraction)),
      action: BackupReminderAction.openCatalog,
      actionLabel: S.remindersOpenCatalog,
    ));
  } else if (h.quotaUsedFraction >= kBackupQuotaWarnFraction) {
    out.add(BackupReminder(
      id: BackupReminderId.quotaWarn,
      severity: BackupReminderSeverity.warn,
      title: S.remindersQuotaNear,
      message: S.remindersQuotaNearBody(_pct(h.quotaUsedFraction)),
      action: BackupReminderAction.openCatalog,
      actionLabel: S.remindersOpenCatalog,
    ));
  }
  if (h.hourlySkippedBattery) {
    out.add(BackupReminder(
      id: BackupReminderId.hourlyBattery,
      severity: BackupReminderSeverity.info,
      title: S.remindersAwaitingCharge,
      message: S.remindersBatteryBody,
      action: BackupReminderAction.none,
      actionLabel: '',
    ));
  }
  // س487 (AB-2): الإيقاف اليدوي مُفصح دائماً — أول تحذير بعد اليوم ليس
  // «لا نسخة منذ 30 يوماً».
  if (autoOff) {
    out.add(BackupReminder(
      id: BackupReminderId.autoOff,
      severity: BackupReminderSeverity.info,
      title: S.remindersAutoOffTitle,
      message: S.remindersAutoOffBody,
      action: BackupReminderAction.none,
      actionLabel: '',
    ));
  }
  // س487 (BC-1): راية الخزنة — النسخ الجارية بمفتاح البرنامج (التحذير
  // الدائم بالرئيسية قائم بن-44؛ هذا شطر المتابعات).
  if (h.vaultDowngrade) {
    out.add(BackupReminder(
      id: BackupReminderId.vaultDown,
      severity: BackupReminderSeverity.warn,
      title: S.remindersVaultDownTitle,
      message: S.remindersVaultDownBody,
      action: BackupReminderAction.none,
      actionLabel: '',
    ));
  }
  return out;
}

/// لوحة التذكيرات — تُغرس داخل بطاقة النسخ المجدول بالإعدادات.
/// أفعالها محقونة لا استدعاء مباشر (الفصل يبقيها قابلة للاختبار
/// بمعزل عن الشاشة والمركز معاً): الإنشاء يمر بمسار النسخة اليدوية
/// القائم بمحركه وشروطه، والفتح بمسار الكتالوج القائم.
class BackupRemindersPanel extends StatelessWidget {
  final ValueListenable<BackupHealth?> healthListenable;
  final Future<void> Function() onCreateNow;
  final VoidCallback onOpenCatalog;

  /// تعطيل زر الإنشاء أثناء نسخة جارية — لا ازدحام عمليتين.
  final bool busy;

  const BackupRemindersPanel({
    super.key,
    required this.healthListenable,
    required this.onCreateNow,
    required this.onOpenCatalog,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    // س487 (AB-2): اللوحة تسمع حالة النسخ التلقائي مع شارة الصحة — فسطر
    // الإيقاف يظهر لحظة قلب المفتاح لا عند أول شارة تالية.
    return ListenableBuilder(
      listenable: Listenable.merge([healthListenable, autoBackupEnabled,
          autoBackupKinds, BackupCenter.startFailed]),
      builder: (context, _) {
        // س490 (MN-2): مركز لم يبدأ عند الإقلاع = لا شارة صحته أصلاً —
        // فالإفصاح هنا لا داخل buildBackupReminders (التي تُبنى على شارة
        // حي): الراية تظهر فور فتح المتابعات وتسمع إعادة التشغيل.
        if (BackupCenter.startFailed.value) {
          return _reminderRow(
              context,
              BackupReminder(
                id: BackupReminderId.centerDown,
                severity: BackupReminderSeverity.warn,
                title: S.remindersCenterDownTitle,
                message: S.remindersCenterDownBody,
                action: BackupReminderAction.none,
                actionLabel: '',
              ));
        }
        final h = healthListenable.value;
        if (h == null) return const SizedBox.shrink();
        final reminders = buildBackupReminders(h,
            autoOff: !autoBackupEnabled.value ||
                autoBackupKinds.value.isEmpty);
        if (reminders.isEmpty) return _healthyRow(context, h);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in reminders) _reminderRow(context, r),
          ],
        );
      },
    );
  }

  /// الحالة السليمة سطر أخضر هادئ واحد — الشكر لا الضجيج (لا بطاقة
  /// فارغة تحسبها العين منطقة ميتة) — بزوق الإيجابي الدلالي (س186).
  Widget _healthyRow(BuildContext context, BackupHealth h) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: diqqahLanesOf(context).positive.bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: scheme.onSurface),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              S.remindersHealthy(_fmtDay(h.lastAnyUtc)),
              style: TextStyle(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reminderRow(BuildContext context, BackupReminder r) {
    final scheme = Theme.of(context).colorScheme;
    // أزقة دِقّة الدلالية (س186): العاجل سلبي أحمر، والتنبيه انتباه
    // أزرق، والمعلومة محايدة باهتة — لا برتقالي خام بعد اليوم.
    final lanes = diqqahLanesOf(context);
    final color = switch (r.severity) {
      BackupReminderSeverity.urgent => lanes.negative.bg,
      BackupReminderSeverity.warn => lanes.attention.bg,
      BackupReminderSeverity.info => lanes.neutral.bg,
    };
    final icon = switch (r.severity) {
      BackupReminderSeverity.urgent => Icons.error_outline,
      BackupReminderSeverity.warn => Icons.warning_amber,
      BackupReminderSeverity.info => Icons.info_outline,
    };
    // س487 (BR-1): لون الأيقونة لون الخطر ذاته (أزقة دِقّة) لا لون النص
    // — والعجلة عين الخطر والتنبيه عين الانتباه والمعلومة محايدة.
    final iconColor = switch (r.severity) {
      BackupReminderSeverity.urgent => lanes.negative.fg,
      BackupReminderSeverity.warn => lanes.attention.fg,
      BackupReminderSeverity.info => lanes.neutral.fg,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  r.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(r.message, style: TextStyle(color: scheme.onSurface)),
          if (r.action != BackupReminderAction.none) ...[
            const SizedBox(height: 4),
            // س487 (BR-1): وتيرة واحدة لفعل الصف الواحد أياً كان صفه —
            // لا تبادل مملوء/مفرغ بين بطاقة وأخرى.
            FilledButton.tonal(
              onPressed:
                  busy && r.action == BackupReminderAction.createNowWithImages
                      ? null
                      : (r.action == BackupReminderAction.createNowWithImages
                          ? onCreateNow
                          : onOpenCatalog),
              child: Text(r.actionLabel),
            ),
          ],
        ],
      ),
    );
  }
}
