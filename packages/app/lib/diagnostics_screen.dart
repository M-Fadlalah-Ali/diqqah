/// شاشة التشخيص ومرجع الأخطاء — س107 (أساس الأخطاء، قرار المالك الخامس).
///
/// ثلاث بطاقات قراءة بحتة لا إجراء فيها على البيانات:
/// (1) النظام: سطر الإصدار المحقون زمن الترجمة (Task 51) وإصدار المخطط
///     ومعرف الجهاز — هوية النافذة التي يشاركها المالك مع أي بلاغ —
///     وس146 (p3 خط التشفير) يضيف سطر حالة الإحكام حياً: فحص الحواجز
///     الرباعية والملح والختم من القاعدة ذاتها لا نص ثابت.
/// (2) آخر الأخطاء: ذيل سجل error_log (الأحدث أولاً، حد 50) بالرمز
///     والرسالة والسياق والزمن — append-only لا حذف ولا تفريغ —
///     والرسالة والسياق مفكّان شفافاً من ختم p3 (p3_log_text عرف
///     التوافق: الخام يمر والتلف يعرض برسالة DQ-1108 لا انهيار).
/// (3) مرجع الرموز: سجل DQ-xxxx كاملاً من سلطة الترقيم بالمجال
///     (error_codes.dart) — الشاشة والوثيقة 08 يقرآن المصدر نفسه.
///
/// وزر المشاركة يبني نصاً من البطاقات الثلاث (بديل السجل — عرف D-197:
/// النص المشارك يحمل ما كان سطرُ logcat يحمله) — وس146 يضيف حالة
/// الإحكام للنص المشارك كي يوثق البلاغ حالة الحماية مع الهوية.
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:share_plus/share_plus.dart';

import 'adaptive.dart';
import 'dq_catalog.dart';
import 'settings_screen.dart'
    show diqqahVersionLine, kAppVersion, kBuildNumber;
import 'l10n/app_strings.dart';
import 'session_guard.dart';

/// شاشة التشخيص — قراءة لا إجراء.
///
/// س492 (DI-2 — الأداء والتجربة من مراجعة 0.311): الاستعلامات الثلاثة
/// (معرف الجهاز، وحالة الإحكام بأربعة استعلامات، وآخر الأخطاء) كانت
/// تُنشأ مستقبلاتها داخل build فتتكرر عند كل إعادة بناء (تدوير الجهاز
/// أو لوحة المفاتيح أو تبديل المظهر) وتومض الشاشة — صارت تُنشأ مرة
/// بinitState وتُعاد قراءتها بفتح الشاشة من جديد (الشاشة قراءة صرفة
/// لا زر تحديث فيها، وحدث المشاركة يجلب نسخته الطازجة بنفسه).
class DiagnosticsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const DiagnosticsScreen({super.key, required this.db});

  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  late final Future<String> _deviceId;
  late final Future<String> _p3Status;
  late final Future<List<Map<String, Object?>>> _recentErrors;

  @override
  void initState() {
    super.initState();
    _deviceId = widget.db.deviceId();
    _p3Status = _p3StatusLine();
    _recentErrors = widget.db.recentErrors(limit: 50);
  }

  Future<void> _share(
    String versionText,
    List<Map<String, Object?>> errors,
  ) async {
    final buf = StringBuffer(S.diagnosticsTitle);
    buf.writeln(S.diagnosticsVersionOf(versionText));
    buf.writeln(S.diagnosticsSchemaOf(DiqqahDatabase.schemaVersionValue));
    final deviceId = await widget.db.deviceId();
    buf.writeln(S.diagnosticsDeviceIdOf(deviceId));
    buf.writeln(await _p3StatusLine());
    buf.writeln(S.diagnosticsErrorCountOf(await widget.db.errorLogCount()));
    buf.writeln();
    buf.writeln(S.diagnosticsRecentErrorsPrefix);
    if (errors.isEmpty) {
      buf.writeln(S.diagnosticsNoRecordsInline);
    }
    for (final e in errors.take(20)) {
      final at = DateTime.fromMillisecondsSinceEpoch(
        e['created_at'] as int? ?? 0,
      );
      buf.writeln(
          '  [${e['code']}] ${e['message']}'
          '${e['context'] == null ? '' : ' — ${e['context']}'}'
          ' — $at');
    }
    final text = buf.toString();
    // س493 (DI-1): معاينة وموافقة قبل مغادرة النص الجهاز — النص خام
    // كامل بعقد D-197 حرفاً (لا تنقية ولا قصّ: النص المشارك يحمل ما
    // كان سطرُ logcat يحمله)، لكن أحداً لا يرسله نيابة عن صاحبه: حوار
    // يعرض المرسَل بعينه (معرّف الجهاز وسجل الأخطاء الخام قد يحمل أسماء
    // ومبالغ من بيانات صاحبه) فتكون المشاركة بوعي لا بضغطة سبق.
    final go = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.diagnosticsSharePreviewTitle),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                S.diagnosticsSharePreviewNote,
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: SelectableText(
                    text,
                    key: const ValueKey('diagnostics_share_preview'),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('diagnostics_share_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.storageBackOut),
          ),
          FilledButton.icon(
            key: const ValueKey('diagnostics_share_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.share),
            label: Text(S.diagnosticsShareConfirmAction),
          ),
        ],
      ),
    );
    if (go != true) return;
    await SessionIdleGuard.instance.suspendWhile(() => Share.share(text));
  }

  /// p3 (س146): حالة الإحكام حية من القاعدة — الحواجز الرباعية
  /// بsqlite_master والملح بapp_meta وصف مختوم بالسجل: أيها غاب
  /// يُعلن بالاسم لا «مفعّل» عامة — فالعرض الصادق لا يطمئن بلا دليل.
  Future<String> _p3StatusLine() async {
    final guards = (await widget.db.customSelect(
          "SELECT name FROM sqlite_master WHERE type='trigger' AND name IN "
          "('trg_events_no_update','trg_events_no_delete',"
          "'trg_error_log_no_update','trg_error_log_no_delete')",
        ).get())
        .length;
    if (guards != 4) {
      return S.diagnosticsLogCryptoOffBarriers(guards);
    }
    final saltRow = await (widget.db.select(widget.db.appMeta)
          ..where((t) =>
              t.key.equals(DiqqahDatabase.p3LogSaltMetaKey)))
        .getSingleOrNull();
    if (saltRow == null || saltRow.value.isEmpty) {
      return S.diagnosticsLogCryptoOffSalt;
    }
    final sealed = await widget.db.customSelect(
          "SELECT COUNT(*) c FROM events WHERE payload LIKE 'dq3log1:%'",
        ).getSingleOrNull();
    final sealedCount = sealed?.data['c'] as int? ?? 0;
    // س493 (DI-3): «مفعّل» كانت تجامل — الجذر الإرثي المضمّن (خزنة
    // الجهاز غائبة — انخفاض DQ-1125 الموثق) يختم أيضاً فكان اللسان
    // يطمئن صاحب البلاغ بجذرٍ معروفٍ للجميع كأنه جذر جهازه. اللسان
    // اليوم يسمّي الجذر الحاكم فيعرف صاحب البلاغ حاله بصدق.
    if (widget.db.logCipherUsesLegacyRoot) {
      return S.diagnosticsLogCryptoLegacyOn(sealedCount);
    }
    return S.diagnosticsLogCryptoOn(sealedCount);
  }

  @override
  Widget build(BuildContext context) {
    final versionText = diqqahVersionLine(kAppVersion, kBuildNumber).isEmpty
        ? S.diagnosticsDevBuild
        : diqqahVersionLine(kAppVersion, kBuildNumber);

    return Scaffold(
      key: const ValueKey('diagnostics_screen'),
      appBar: AppBar(title:       Text(S.diagnosticsTab)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
            16,
            diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
            16),
        children: [
          // ── بطاقة النظام ──
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                key: const ValueKey('diagnostics_system'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                        Text(S.diagnosticsSystemTab,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(S.diagnosticsVersionOf(versionText)),
                  Text(S.diagnosticsSchemaOf(DiqqahDatabase.schemaVersionValue)),
                  FutureBuilder<String>(
                    future: _deviceId,
                    builder: (context, snap) => Text(
                        S.diagnosticsDeviceIdOf(snap.data ?? '…')),
                  ),
                  FutureBuilder<String>(
                    key: const ValueKey('diagnostics_p3_status'),
                    future: _p3Status,
                    builder: (context, snap) =>
                        Text(snap.data ?? S.diagnosticsLogCryptoLoading),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // ── بطاقة آخر الأخطاء ──
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                key: const ValueKey('diagnostics_errors'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                        Text(S.diagnosticsErrorsTab,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  FutureBuilder<List<Map<String, Object?>>>(
                    future: _recentErrors,
                    builder: (context, snap) {
                      final rows = snap.data ?? const [];
                      if (rows.isEmpty) {
                        return       Text(
                            S.diagnosticsNoErrors);
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.diagnosticsRecordCount(rows.length)),
                          const SizedBox(height: 8),
                          for (final r in rows)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '[${r['code']}] ${r['message']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${r['context'] == null ? '' : S.diagnosticsContextPrefix(r['context'])}'
                                    '${DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int? ?? 0)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // ── بطاقة مرجع الرموز ──
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                key: const ValueKey('diagnostics_registry'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                        Text(S.diagnosticsCodesReference,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    S.diagnosticsCodesNote(diqqahUnclassifiedError.code),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  for (final e in [...diqqahErrorCodes, diqqahUnclassifiedError])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${e.code} — ${dqTitleOf(e.code)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600)),
                          Text(dqGuidanceOf(e.code),
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const ValueKey('diagnostics_share'),
            onPressed: () async {
              // س492 (DI-2): حدث المشاركة يجلب نسخته الطازجة بنفسه —
              // بيانات البلاغ لحظة زرّها لا لحظة فتح الشاشة.
              final rows = await widget.db.recentErrors(limit: 50);
              await _share(versionText, rows);
            },
            icon: const Icon(Icons.share),
            label:       Text(S.diagnosticsShareAction),
          ),
        ],
      ),
    );
  }
}
