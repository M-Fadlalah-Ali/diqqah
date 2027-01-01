/// كتالوج النسخ (تكليف §8-7): قائمة النسخ كلها — المدارة والممسوحة
/// (يدوية/قبل-استعادة/preup) بتاريخها ونوعها وحجمها وحالة تحققها
/// ومسارها — وأزرار: تحقق (ب طبقة النوع)، استعادة (مدير بتأكيد مزدوج)،
/// تصدير (نافذة المشاركة D-056)، حذف (مدير بتأكيد).
library;

import 'dart:io';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import 'adaptive.dart';
import 'backup_center.dart';
import 'app_theme.dart';
import 'restore_gate_screen.dart' show runRestoreFlow;
import 'session.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'session_guard.dart';

/// شارة لافتة النافذة المفتوحة بالكتالوج — س487 (BG-4): موصلة تتبع
/// تبديل اللغة (كانت تُحسب مرة عند أول استعمال فتتجمد على لغتها).
String get _rollbackBannerTitle => S.backupsUndoWindowOpen;

/// رسالة انتهاء النافذة — لفظ §25.7 الموثق حرفاً — موصلة كذلك.
String get _rollbackClosedMessage => S.backupsNoMoreUndo;

class BackupsCatalogScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final String dbPath;
  final void Function() onRestored;

  const BackupsCatalogScreen({
    super.key,
    required this.db,
    required this.dbPath,
    required this.onRestored,
  });

  @override
  State<BackupsCatalogScreen> createState() => _BackupsCatalogScreenState();
}

class _BackupsCatalogScreenState extends State<BackupsCatalogScreen> {
  GfsBackupStore? _store;
  List<ScannedSnapshotRow> _snapshots = const [];
  bool _loading = true;

  /// د-3 (س136): حالة نافذة التراجع — مفتوحة زرٌ، مغلقة رسالة صريحة،
  /// غائبة لا لافتة إطلاقاً.
  RollbackWindowState? _window;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    // س487 (BG-1): فتح بلا مركز صار بمحملاته الثلاثة (عين مركز النسخ) —
    // المخزن بلا محملات كان يحفظ «فشل تحقق» لنسخ سليمة بالفهرس.
    final store = BackupCenter.instance?.store ??
        await openGfsStoreWithSecrets(
            db: widget.db, dbPath: widget.dbPath);
    final snaps = await store.scanSnapshots();
    // الحارس يقيّم هنا: أول كتابة تتجاوز خط الأساس تُغلق وتسجل الحدث.
    RollbackWindowState? window;
    try {
      window = await widget.db.rollbackWindow();
    } catch (e) {
      await dqLog(widget.db, e, context: 'backups.reload');
      window = null;
    }
    if (!mounted) return;
    setState(() {
      _store = store;
      _snapshots = snaps;
      _window = window;
      _loading = false;
    });
  }

  /// أسماء أرضية النسخ المحمية (د-4) — آخر نسخة من كل نوع لا تُحذف
  /// من داخل التطبيق مطلقاً.
  Set<String> _floorNames() =>
      protectedFloorFileNames(_store?.catalog.entries ?? const []);

  /// س487 (BG-4): انشغال التحقق — تحقق كامل ثقيل فلا نقرات متزاحمة
  /// ولا استثناء يضيع بلا سجل.
  bool _verifyBusy = false;

  Future<void> _verify(BackupCatalogEntry entry) async {
    final store = _store;
    if (store == null || _verifyBusy) return;
    setState(() => _verifyBusy = true);
    try {
      final outcome = entry.kind == BackupScheduleKind.hourly ||
              entry.kind == BackupScheduleKind.manual
          ? await store.verifyQuick(_pathOf(entry))
          : await store.verifyFull(_pathOf(entry));
      store.catalog.addEntry(entry.copyWith(
        verifyState: outcome.ok ? outcome.state : BackupVerifyState.failed,
        sha256Hex: outcome.sha256Hex ?? entry.sha256Hex,
        schemaVersion: outcome.schemaVersion ?? entry.schemaVersion,
      ));
      await store.saveCatalog();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(outcome.ok
              ? S.backupsVerifyOk(outcome.state == BackupVerifyState.full ? S.backupsVerifyFull : S.backupsVerifyQuick)
              : S.backupsVerifyFailed(outcome.reason ?? ''))));
    } catch (e) {
      // س487 (BG-4): الخطأ مسمّى مسجلاً — ولا كتابة «فشل» بالفهرس فالفشل
      // هنا فشل تنفيذ لا فشل نسخة.
      await dqLog(widget.db, e, context: 'backups.verify');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.backupsVerifyFailed(dqTag(e)))));
    } finally {
      _verifyBusy = false;
      await _reload();
    }
  }

  String _pathOf(BackupCatalogEntry e) => p.join(
      e.folderId == 'backups'
          ? _store!.backupsDir.path
          : _store!.dbDir.path,
      e.fileName);

  Future<void> _restore(BackupCatalogEntry entry) async {
    final session = await loadSession(widget.db);
    if (session == null || !session.permissions.isAll) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
            content: Text(S.backupsRestoreManagerOnly)));
      }
      return;
    }
    await runRestoreFlow(
      context,
      db: widget.db,
      dbPath: widget.dbPath,
      backupPath: _pathOf(entry),
      onRestored: widget.onRestored,
    );
  }

  Future<void> _export(BackupCatalogEntry entry) async {
    // س385 (BG-2 — الدفعة الآلية للصلاحيات 2/4): التصدير يخرج ملف
    // النسخة ببيانات المنشأة كلها إلى أي تطبيق خارجي — بوابة المدير
    // الموحدة (ث-12: roleCanManageBackups) كالاستعادة والحذف حوله،
    // والجلسة الخالية تمر بعرفها (س332).
    final session = await loadSession(widget.db);
    if (session != null && !roleCanManageBackups(session.permissions)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
            content: Text(S.backupsExportManagerOnly)));
      }
      return;
    }
    try {
      await SessionIdleGuard.instance.suspendWhile(() => Share.shareXFiles(
        [XFile(_pathOf(entry))],
        subject: entry.fileName,
        text: S.backupsDiqqahSnapshot,
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'backups.export');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(S.backupsExportFailed(e, dqTag(e)))));
      }
    }
  }

  Future<void> _delete(BackupCatalogEntry entry) async {
    final session = await loadSession(widget.db);
    if (session == null || !session.permissions.isAll) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
            content: Text(S.backupsDeleteManagerOnly)));
      }
      return;
    }
    // الأرضية النظامية (د-4): آخر نسخة من كل نوع لا تُحذف من داخل
    // التطبيق مطلقاً — الحرس هنا قبل الحائط الصلب بالمخزن.
    if (_floorNames().contains(entry.fileName)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
            content: Text(
                S.backupsFloorProtected)));
      }
      return;
    }
    // التأكيد الأول — تعميم نمط السنوية القائم.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:       Text(S.backupsDeleteTitle),
        content: Text(entry.kind == BackupScheduleKind.annual
            ? S.backupsYearlyDeleteWarning
            : S.backupsDeleteFile(entry.fileName)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child:       Text(S.backupsDeleteAction)),
        ],
      ),
    );
    if (confirmed != true || _store == null) return;
    // التأكيد الثاني (د-4: حذف مديري بتأكيد مزدوج) — بعده فقط ينفَّذ.
    final finalConfirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:       Text(S.backupsFinalConfirm),
        content:       Text(
            S.backupsDeleteConfirmBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child:       Text(S.backupsDeleteNow)),
        ],
      ),
    );
    if (finalConfirmed != true) return;
    try {
      await _store!.deleteBackupManually(
          fileName: entry.fileName, folderId: entry.folderId);
    } catch (e) {
      // س487 (BG-4): كل الأخطاء مسمّاة مسجلة — لا GfsBackupException وحده
      // (خطأ نظام الملفات كان يضيع صامتاً).
      await dqLog(widget.db, e, context: 'backups.delete');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(S.backupsDeleteFailed(dqTag(e)))));
      }
    }
    await _reload();
  }

  /// د-3: التراجع عن آخر استعادة من الكتالوج — مدير حرس المجال ثم
  /// مسار الاستعادة المشترك ذاته (تأكيده المزدوج وبوابة مديره).
  Future<void> _rollbackLastRestore() async {
    final session = await loadSession(widget.db);
    if (session == null || !session.permissions.isAll) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
            content: Text(S.backupsRestoreManagerOnly)));
      }
      return;
    }
    final snap = _window?.snapshotFileName ?? '';
    if (snap.isEmpty) return;
    await runRestoreFlow(
      context,
      db: widget.db,
      dbPath: widget.dbPath,
      backupPath: p.join(
          Directory(widget.dbPath).parent.path, snap),
      onRestored: widget.onRestored,
    );
  }

  @override
  Widget build(BuildContext context) {
    final window = _window;
    return Scaffold(
      appBar: AppBar(title:       Text(S.backupsTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: EdgeInsets.symmetric(
                    horizontal: diqqahAdaptiveHorizontalMargin(context)),
                children: [
                  // د-3 (§25.7، س136): لافتة النافذة — مفتوحة زرٌ معلن،
                  // مغلقة الرسالة الصريحة بلا زر، وغائبة لا لافتة إطلاقاً.
                  if (window != null && !window.closed) ...[
                    _rollbackBanner(context, window),
                    const SizedBox(height: 4),
                  ],
                  if (window != null && window.closed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Card(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_rollbackClosedMessage),
                        ),
                      ),
                    ),
                  for (final e in _store?.catalog.entries ?? [])
                    _entryTile(e),
                  if (_snapshots.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(S.backupsEventSnapshotsNote,
                          style: Theme.of(context).textTheme.titleSmall),
                    ),
                  for (final s in _snapshots) _snapshotTile(s),
                ],
              ),
            ),
    );
  }

  /// لافتة النافذة المفتوحة: بيان السريان وزر التراجع عن آخر استعادة.
  Widget _rollbackBanner(BuildContext context, RollbackWindowState window) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Card(
        color: cs.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_rollbackBannerTitle,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
                    Text(
                  S.backupsUndoNote,
                  style: TextStyle(fontSize: 12)),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _rollbackLastRestore,
                icon: const Icon(Icons.undo),
                label:       Text(S.backupsUndoLastRestore),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entryTile(BackupCatalogEntry e) {
    final floor = _floorNames().contains(e.fileName);
    final verifyLabel = switch (e.verifyState) {
      BackupVerifyState.full => S.backupsFullVerify,
      BackupVerifyState.quick => S.backupsQuickVerify,
      BackupVerifyState.failed => S.backupsVerifyFailedBadge,
      BackupVerifyState.none => S.backupsUnverifiedBadge,
    };
    // أزقة دِقَّة الدلالية (س186): كامل إيجابي وسريع انتباه وفاشل سلبي
    // وبلا تحقق محايد — لا درجات خام.
    final verifyColor = switch (e.verifyState) {
      BackupVerifyState.full => diqqahLanesOf(context).positive.fg,
      BackupVerifyState.quick => diqqahLanesOf(context).attention.fg,
      BackupVerifyState.failed => diqqahLanesOf(context).negative.fg,
      BackupVerifyState.none => diqqahLanesOf(context).neutral.fg,
    };
    return ListTile(
      leading: Icon(
        e.kind == BackupScheduleKind.annual
            ? Icons.event_repeat
            : Icons.backup,
        color: verifyColor,
      ),
      title: Text('${e.kind.label} — ${e.fileName}'),
      subtitle: Text(
          '${_formatUtc(e.atUtc)} • ${formatBackupSize(e.sizeBytes)}'
          '${e.includesImages ? S.backupsWithAttachmentsSuffix : ''}'
          '${e.deviceTag.isNotEmpty ? S.backupsDeviceSuffix(e.deviceTag) : ''}'
          ' • $verifyLabel'
          '${e.appVersion != null && e.appVersion!.isNotEmpty ? ' • ${e.appVersion}' : ''}'
          '${floor ? S.backupsFloorSuffix : ''}'),
      isThreeLine: true,
      onTap: () => _showActions(e),
    );
  }

  Widget _snapshotTile(ScannedSnapshotRow s) {
    // د-3-2: اللقطة المثبتة نافذةَ تراجعٍ مفتوحة تُوسم على صفها.
    final pinned = _window != null &&
        !_window!.closed &&
        _window!.snapshotFileName == s.fileName;
    return ListTile(
      leading: Icon(
        pinned ? Icons.push_pin : Icons.history,
        color: pinned ? Theme.of(context).colorScheme.primary : null,
      ),
      title: Text('${s.typeLabel} — ${s.fileName}'),
      subtitle: Text(
          '${_formatUtc(s.modifiedUtc)} • ${formatBackupSize(s.sizeBytes)}'
          '${pinned ? S.backupsPinnedSuffix : S.backupsStandingSuffix}'),
    );
  }

  Future<void> _showActions(BackupCatalogEntry e) async {
    final floor = _floorNames().contains(e.fileName);
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              enabled: !_verifyBusy,
              leading: const Icon(Icons.fact_check),
              title:       Text(S.backupsVerifyAction),
              onTap: () {
                Navigator.pop(sheet);
                _verify(e);
              },
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title:       Text(S.backupsRestoreManagerAction),
              onTap: () {
                Navigator.pop(sheet);
                _restore(e);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title:       Text(S.backupsExportAction),
              onTap: () {
                Navigator.pop(sheet);
                _export(e);
              },
            ),
            if (floor)
              ListTile(
                enabled: false,
                leading: const Icon(Icons.push_pin),
                title:       Text(
                    S.backupsFloorNote),
                subtitle:       Text(
                    S.backupsNeverDeletedNote),
              )
            else
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title:       Text(S.backupsDeleteManagerAction),
                onTap: () {
                  Navigator.pop(sheet);
                  _delete(e);
                },
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title:       Text(S.homeCloseAction),
              onTap: () => Navigator.pop(sheet),
            ),
          ],
        ),
      ),
    );
  }

  /// س487 (BG-3): بتوقيت الجهاز المحلي — معيار شاشات النسخ الموحد
  /// (نمط المزامنة) لا لاحقة UTC كاذبة عن وقت محلي.
  String _formatUtc(DateTime utc) {
    final t = utc.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}';
  }
}
