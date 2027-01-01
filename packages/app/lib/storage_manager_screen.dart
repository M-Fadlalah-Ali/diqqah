/// قسم إدارة التخزين — شاشة مستقلة (د-4/د-8 — §25.8، س136).
///
/// تعرض ستة صفوف: قاعدة البيانات، المرفقات، النسخ حسب نوعها، السجلات،
/// الملفات المؤقتة، التطبيق — مع الأرضية النظامية الموثقة: آخر نسخة من
/// كل نوع لا تُحذف من داخل التطبيق مطلقاً وما عداها حذف مديري بتأكيد
/// مزدوج، وسجل الأحداث append-only مستثنى من الحذف في v1.
///
/// «التنظيف الذكي» هنا اقتراح معروض لا حذف: عند بلوغ منطقة التحذير
/// (80% من السقف — عين العتبة القائمة بلوحة التذكيرات) يقترح حذف
/// الأقدم من القابلة للتدوير مع الإبقاء على الأرضية، والتنفيذ بعرض
/// القائمة واعتمادها بتأكيد مزدوج — لا حذف صامت أبداً.
///
/// الحذف الفردي لكل نسخة مساره كتالوج النسخ (تحقق/استعادة/تصدير/حذف)
/// — هذا القسم نظرة التخزين الكلية لا تكرار لأفعال الصفوف.
library;

import 'dart:io';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import 'adaptive.dart';
import 'backup_center.dart';
import 'dq_log.dart';
import 'session.dart';
import 'l10n/app_strings.dart';

class StorageManagerScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final String dbPath;

  const StorageManagerScreen({
    super.key,
    required this.db,
    required this.dbPath,
  });

  @override
  State<StorageManagerScreen> createState() => _StorageManagerScreenState();
}

class _StorageManagerScreenState extends State<StorageManagerScreen> {
  bool _loading = true;
  bool _manager = false;

  int _dbBytes = 0;
  int _imagesBytes = 0;
  int _eventsCount = 0;
  int _eventsPayloadBytes = 0;
  int _errorLogCount = 0;
  int _tempCount = 0;
  int _tempBytes = 0;

  /// س493 (SMG-1): النسخ غير المشفرة (.preenc) — لقطة القاعدة الأصلية
  /// قبل تفعيل التشفير، وقائمة الملفات المؤقتة بذاتها (لأزرار الحذف).
  int _preencCount = 0;
  int _preencBytes = 0;
  List<File> _preencFiles = const [];
  List<File> _tempFiles = const [];

  final Map<BackupScheduleKind, (int, int)> _byKind = {};
  int _snapshotsCount = 0;
  int _snapshotsBytes = 0;

  int _usageBytes = 0;
  int _capBytes = kDefaultBackupQuotaBytes;
  List<BackupCatalogEntry> _cleanupPlan = const [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final session = await loadSession(widget.db);
    // س487 (BG-1): فتح بلا مركز بمحملاته الثلاثة — عين الكتالوج (لا
    // «فشل تحقق» مزيف لنسخ سليمة).
    final store = BackupCenter.instance?.store ??
        await openGfsStoreWithSecrets(
            db: widget.db, dbPath: widget.dbPath);

    // قاعدة البيانات + جانبياتها (wal/shm) — ملف القاعدة الوحيد F-012.
    var dbBytes = 0;
    for (final suffix in const ['', '-wal', '-shm']) {
      final f = File('${widget.dbPath}$suffix');
      if (await f.exists()) dbBytes += await f.length();
    }

    // المرفقات — مجلد الصور بجوار القاعدة (D-125).
    var imagesBytes = 0;
    final imagesDir = Directory(imagesDirFor(widget.dbPath));
    if (await imagesDir.exists()) {
      await for (final f in imagesDir.list(recursive: true)) {
        if (f is File) imagesBytes += await f.length();
      }
    }

    // النسخ حسب نوعها من الكتالوج + لقطات ما قبل الاستعادة الممسوحة.
    final byKind = <BackupScheduleKind, (int, int)>{};
    for (final e in store.catalog.entries) {
      final cur = byKind[e.kind] ?? (0, 0);
      byKind[e.kind] = (cur.$1 + 1, cur.$2 + e.sizeBytes);
    }
    final snapshots = await store.scanSnapshots();
    var snapshotsBytes = 0;
    for (final s in snapshots) {
      snapshotsBytes += s.sizeBytes;
    }

    // السجلات — سجل الأحداث (append-only) وسجل الأخطاء: عدّ وحمولة
    // تقديرية لا حذف — الاستثناء موثق في v1 (07 §2.3).
    final evRows = await widget.db.customSelect(
      'SELECT COUNT(*) AS c, COALESCE(SUM(LENGTH(payload)), 0) AS p '
      'FROM events',
    ).get();
    final eventsCount = (evRows.first.data['c'] as int? ?? 0);
    final eventsPayload = (evRows.first.data['p'] as int? ?? 0);
    final errors = await widget.db.errorLogCount();

    // الملفات المؤقتة — بمجلد القاعدة ومجلد النسخ معاً: أعلام المسارات
    // العابرة حصراً، ولا مساس بملفات القاعدة أو اللقطات أو النسخ.
    // س493 (SMG-1/BK-1): *.tmp بمجلد النسخ كان غائباً عن العد — كتالوج
    // النسخ يكتب نسخته المؤقتة بجواره قبل الإحلال الذري.
    final tempFiles = <File>[];
    final dbDir = Directory(Directory(widget.dbPath).parent.path);
    if (await dbDir.exists()) {
      await for (final f in dbDir.list()) {
        if (f is! File) continue;
        final name = p.basename(f.path);
        if (name.endsWith('.tmp') || name.endsWith('.restoring')) {
          tempFiles.add(f);
        }
      }
    }
    try {
      await for (final f in store.backupsDir.list()) {
        if (f is! File) continue;
        final name = p.basename(f.path);
        if (name.endsWith('.tmp') || name.endsWith('.restoring')) {
          tempFiles.add(f);
        }
      }
    } catch (_) {
      // مجلد النسخ غائب فلا شيء يُعدّ منه.
    }
    var tempCount = 0;
    var tempBytes = 0;
    for (final f in tempFiles) {
      try {
        tempCount++;
        tempBytes += await f.length();
      } catch (_) {}
    }

    // س493 (SMG-1/EN-1): النسخ غير المشفرة — لقطة القاعدة الأصلية قبل
    // تفعيل التشفير تحفظ للأمان بأمر تصميمها، لكن غيابها عن الشاشة كان
    // يخفي عن المالك وجودها وحجمها (وتنبيه EN-1 في المراجعة): تُعدّ هنا
    // وتُعرض بصفها مع زر حذف مديري بتأكيد مزدوج.
    final preencFiles = <File>[];
    if (await dbDir.exists()) {
      await for (final f in dbDir.list()) {
        if (f is! File) continue;
        if (p.basename(f.path).endsWith('.preenc')) {
          preencFiles.add(f);
        }
      }
    }
    var preencBytes = 0;
    for (final f in preencFiles) {
      try {
        preencBytes += await f.length();
      } catch (_) {}
    }

    final usage = await store.usageBytes();
    final cap = BackupCenter.instance?.quotaBytes ??
        kDefaultBackupQuotaBytes;
    final plan = planSmartCleanup(
        entries: store.catalog.entries,
        usageBytes: usage,
        capBytes: cap);

    if (!mounted) return;
    setState(() {
      _manager = session?.permissions.isAll ?? false;
      _dbBytes = dbBytes;
      _imagesBytes = imagesBytes;
      _byKind
        ..clear()
        ..addAll(byKind);
      _snapshotsCount = snapshots.length;
      _snapshotsBytes = snapshotsBytes;
      _eventsCount = eventsCount;
      _eventsPayloadBytes = eventsPayload;
      _errorLogCount = errors;
      _tempCount = tempCount;
      _tempBytes = tempBytes;
      _tempFiles = tempFiles;
      _preencCount = preencFiles.length;
      _preencBytes = preencBytes;
      _preencFiles = preencFiles;
      _usageBytes = usage;
      _capBytes = cap;
      _cleanupPlan = plan;
      _loading = false;
    });
  }

  /// س487 (BG-4): بالصياغة الإنسانية الموحدة (سلم كيلوبايت/ميغابايت/
  /// غيغابايت بلسان الفهرس) — لا قفزة من KB إلى GB.
  String _fmt(int bytes) => formatBackupSize(bytes);

  Future<void> _showCleanupProposal() async {
    if (_cleanupPlan.isEmpty) return;
    final freed =
        _cleanupPlan.fold<int>(0, (sum, e) => sum + e.sizeBytes);
    final go = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:       Text(S.storageSmartCleanTitle),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  S.storageProposeBody(_cleanupPlan.length, _fmt(freed))),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _cleanupPlan.length,
                  itemBuilder: (_, i) {
                    final e = _cleanupPlan[i];
                    return Text(
                        '• ${e.kind.label} — ${_formatUtc(e.atUtc)} — '
                        '${_fmt(e.sizeBytes)}',
                        style: const TextStyle(fontSize: 12));
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child:       Text(S.storageProceed)),
        ],
      ),
    );
    if (go != true) return;
    // التأكيد النهائي (د-4: حذف مديري بتأكيد مزدوج) — بعده فقط ينفَّذ.
    final sure = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:       Text(S.backupsFinalConfirm),
        content: Text(
            S.storageDeleteConfirm(_cleanupPlan.length)),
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
    if (sure != true) return;
    final store = BackupCenter.instance?.store;
    if (store == null) {
      // س493 (SMG-2): بعد تأكيدين لا خروج صامت — مركز النسخ غاب فجأة
      // (توقفه بين العرض والتنفيذ) فصاحب الجهاز يعرف لماذا لم ينفذ
      // شيئ، لا ضغطة تُبتلع بلا أثر.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(S.storageCleanupUnavailable)));
      }
      return;
    }
    var deleted = 0;
    var skipped = 0;
    for (final e in _cleanupPlan) {
      try {
        await store.deleteBackupManually(
            fileName: e.fileName, folderId: e.folderId);
        deleted++;
      } on GfsBackupException {
        skipped++; // أرضية ظهرت بين العرض والتنفيذ — لا حذف صامت.
      } catch (e) {
        // س493 (SMG-2): خطأ خارج عائلة النسخ (IO عادي) كان يقطع الحلقة
        // بعد حذفٍ جزئي بلا رسالة — اليوم: يُسجَّل بالتشخيص ويُعدّ
        // متخطياً والبقية تمضي (نفس لسان الأرضية الظاهرة).
        skipped++;
        await dqLog(widget.db, e, context: 'storage.cleanup');
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(skipped == 0
              ? S.storageSmartCleanDone(deleted)
              : S.storageDeletedSkipped(deleted, skipped))));
    }
    await _reload();
  }

  /// حجم ملفٍ بلا رمي — ملفٌ رحل بين العرض والتنفيذ لا يكسر الحوار.
  int _lenOf(File f) {
    try {
      return f.lengthSync();
    } catch (_) {
      return 0;
    }
  }

  /// س493 (SMG-1/EN-1): حذف النسخ غير المشفرة — الأصل النقي قبل
  /// التشفير (تحفظ للأمان بأمر تصميمها)؛ حذفه قرار المدير وحده بتأكيد
  /// مزدوج (د-4: حذف البيانات الأصلية أخطر من حذف نسخة تدوير)، وبعده
  /// تبقى البيانات بالمشفرة حصراً (وهو وجه الأمان الذي يحذفها).
  Future<void> _deletePreencCopies() async {
    if (!_manager) return;
    final files = [..._preencFiles];
    if (files.isEmpty) return;
    final bytes = files.fold<int>(0, (s, f) => s + _lenOf(f));
    final go = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:       Text(S.storagePreencDeleteAction),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  S.storagePreencDeleteListIntro(files.length, _fmt(bytes))),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: files.length,
                  itemBuilder: (_, i) => Text(
                    '• ${p.basename(files[i].path)} — '
                    '${_fmt(_lenOf(files[i]))}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child:       Text(S.storageProceed)),
        ],
      ),
    );
    if (go != true) return;
    // التأكيد النهائي (د-4: حذف مديري بتأكيد مزدوج) — بعده فقط ينفَّذ.
    final sure = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:       Text(S.backupsFinalConfirm),
        content: Text(S.storagePreencDeleteFinal(files.length)),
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
    if (sure != true) return;
    var deleted = 0;
    for (final f in files) {
      try {
        await f.delete();
        deleted++;
      } catch (e) {
        await dqLog(widget.db, e, context: 'storage.preenc_delete');
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.storagePreencDeleteDone(deleted))));
    }
    await _reload();
  }

  /// س493 (SMG-1): تنظيف الملفات المؤقتة — الأقدم من ساعة حصراً:
  /// ما دونها قد يكون لعملٍ جارٍ بذاته فلا يُمس (الكتابة لحظية والعَلم
  /// القائم عمرُه دقائق — فما جاوز الساعة يتيمٌ بلا صاحب).
  Future<void> _cleanTempFiles() async {
    if (!_manager) return;
    final cutoff = DateTime.now().subtract(const Duration(hours: 1));
    final files = <File>[];
    for (final f in _tempFiles) {
      try {
        // تزامني عمداً: حوار التنظيف يبنى ببيانات مكتملة بلا نوافذ
        // انتظار — والغائب يرمي فيُلتقط.
        if (f.lastModifiedSync().isBefore(cutoff)) {
          files.add(f);
        }
      } catch (_) {}
    }
    if (files.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(S.storageTempCleanNoneOld)));
      }
      return;
    }
    final bytes = files.fold<int>(0, (s, f) => s + _lenOf(f));
    final go = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title:       Text(S.storageTempCleanAction),
        content: Text(
            S.storageTempCleanListIntro(files.length, _fmt(bytes))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child:       Text(S.storageBackOut)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child:       Text(S.storageProceed)),
        ],
      ),
    );
    if (go != true) return;
    var deleted = 0;
    for (final f in files) {
      try {
        await f.delete();
        deleted++;
      } catch (e) {
        await dqLog(widget.db, e, context: 'storage.temp_clean');
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.storageTempCleanDone(deleted))));
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title:       Text(S.storageTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                  diqqahAdaptiveHorizontalMargin(context),
                  12,
                  diqqahAdaptiveHorizontalMargin(context),
                  12),
              children: [
                Card(
                  color: cs.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      S.storageFloorNote,
                      style: TextStyle(fontSize: 12, color: cs.onSecondaryContainer),
                    ),
                  ),
                ),
                _rowCard(
                  title: S.storageDatabaseSection,
                  icon: Icons.storage,
                  value: _fmt(_dbBytes),
                  hint: S.storageDatabaseNote,
                ),
                _rowCard(
                  title: S.storageAttachmentsSection,
                  icon: Icons.image,
                  value: _fmt(_imagesBytes),
                  hint: S.storageAttachmentsNote,
                ),
                _rowCard(
                  title: S.storageBackupsByType,
                  icon: Icons.backup,
                  value:
                      S.storageTypeRow(_byKind.values.fold<int>(0, (s, e) => s + e.$1), _fmt(_usageBytes), _fmt(_capBytes)),
                  hint: [
                    for (final kind in BackupScheduleKind.values)
                      if (_byKind.containsKey(kind))
                        '${kind.label}: ${_byKind[kind]!.$1} '
                            '(${_fmt(_byKind[kind]!.$2)})',
                    if (_snapshotsCount > 0)
                      S.storagePreRestoreRow(_snapshotsCount, _fmt(_snapshotsBytes)),
                  ].join(' • '),
                ),
                _rowCard(
                  title: S.storagePreencSection,
                  icon: Icons.lock_open_outlined,
                  value: _preencCount == 0
                      ? S.storagePreencNone
                      : S.storagePreencRow(
                          _preencCount, _fmt(_preencBytes)),
                  hint: S.storagePreencNote,
                  action: (_preencCount > 0 && _manager)
                      ? IconButton(
                          key: const ValueKey('storage_preenc_delete'),
                          tooltip: S.storagePreencDeleteAction,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: _deletePreencCopies,
                        )
                      : null,
                ),
                _rowCard(
                  title: S.storageLogsSection,
                  icon: Icons.receipt_long,
                  value:
                      S.storageLogsRow(_eventsCount, _fmt(_eventsPayloadBytes), _errorLogCount),
                  hint: S.storageAppendOnlyNote,
                ),
                _rowCard(
                  title: S.storageTempSection,
                  icon: Icons.cleaning_services,
                  value: _tempCount == 0
                      ? S.storageNoTemp
                      : S.storageTempRow(_tempCount, _fmt(_tempBytes)),
                  hint: S.storageTempNote,
                  // س493 (SMG-1): المؤقتات المعروضة بلا زر حذف كانت
                  // عدّاً بلا فعل — الآن زر مديري بعتبة الساعة.
                  action: (_tempCount > 0 && _manager)
                      ? IconButton(
                          key: const ValueKey('storage_temp_clean'),
                          tooltip: S.storageTempCleanAction,
                          icon: const Icon(Icons.auto_fix_high_outlined),
                          onPressed: _cleanTempFiles,
                        )
                      : null,
                ),
                _rowCard(
                  title: S.storageAppSection,
                  icon: Icons.info_outline,
                  value: kAppVersion,
                  hint: S.storageSchemaNote(DiqqahDatabase.schemaVersionValue),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                              Text(S.storageSmartClean,
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(
                          _cleanupPlan.isEmpty
                              ? S.storageNoCongestion
                              : S.storageOverThreshold(_cleanupPlan.length, _fmt(_cleanupPlan.fold<int>(0, (s, e) => s + e.sizeBytes))),
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        if (_cleanupPlan.isNotEmpty)
                          _manager
                              ? FilledButton.icon(
                                  onPressed: _showCleanupProposal,
                                  icon: const Icon(Icons.auto_delete),
                                  label:       Text(S.storageShowProposal),
                                )
                              : Text(
                                  S.storageManagerOnly,
                                  style: TextStyle(color: cs.error),
                                ),
                        const SizedBox(height: 4),
                        Text(
                          S.storagePerItemNote,
                          style: TextStyle(
                              fontSize: 11,
                              color: cs.onSurface.withValues(alpha: 0.6)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _rowCard({
    required String title,
    required IconData icon,
    required String value,
    required String hint,
    Widget? action,
  }) =>
      Card(
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(hint, style: const TextStyle(fontSize: 12)),
          trailing: action == null
              ? Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(value,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(width: 4),
                    action,
                  ],
                ),
        ),
      );

  /// س487 (BG-3): بتوقيت الجهاز المحلي — معيار شاشات النسخ الموحد.
  String _formatUtc(DateTime utc) {
    final t = utc.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}';
  }
}
