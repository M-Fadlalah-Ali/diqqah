/// بوابة الاستعادة (تكليف 2026-11-13 §5/§6 — قرار ق-ن1-أ): بعد كل
/// استعادة تُمسح الجلسة قسراً ويزرع applyRestore مفتاح البوابة، فلا
/// تُعرض أي بيانات قبل دخول بمدير نشط من النسخة المستعادة ذاتها —
/// 5 محاولات ثم قفل بمخرجَي اختيار نسخة أخرى أو إعادة محاولة لاحقاً.
///
/// هذا قفل رحلة لا قفل خزانة: نموذج التهديد هو عابر يفتح جهازاً
/// يجده مضبوقاً (D-060)، والخصم التقني المتفرغ خارج عهدتها أصلاً —
/// فالقاعدة نص صريح والقرار R-18 مؤجل مستقل.
library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import 'backup_center.dart';
import 'db_key_vault.dart';
import 'hijri_display.dart' show displayDate;
import 'item_images.dart';
import 'session.dart';
import 'dq_log.dart';
import 'app_theme.dart';
import 'l10n/app_strings.dart';
import 'session_guard.dart';

/// تنفيذ الاستعادة المشترك (الإعدادات/الكتالوج/البوابة المقفلة/التراجع) —
/// تأكيد مزدوج ثم التهيئة والفحص والاستبدال الذري بترتيب F-013/F-154
/// القائم، مع تمرير المصدر للبوابة (§5-3) وإيقاف المجدول (§8-5).
///
/// د-3 (§25.7، س136): قبل أي لمس تُقرأ حالة نافذة التراجع القائمة —
/// فإن كانت مفتوحة ثُبّتت لقطتها من تدوير آخر-5 (د-3-2) — وبعد النجاح
/// تُدوَّر اللقطات بالتثبيت ثم يُوقَف المركز على القاعدة القديمة ليعود
/// مبدأً على الجديدة مع الإقلاع (لا استئناف فوق قاعدة قديمة).
Future<bool> runRestoreFlow(
  BuildContext context, {
  required DiqqahDatabase db,
  required String dbPath,
  required String backupPath,
  required void Function() onRestored,
  String? password,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  // س477 (RS-4/هـ — د): وقائع النسخة المختارة من الملف نفسه (تاريخ
  // تعديل وحجم) — يقرأها الحوار قبل السؤال فيرى صاحب القرار ماذا
  // يستبدل لا اسم ملف وحده. قراءة وصفية متزامنة رخيصة (نمط الكتالوج
  // القائم) فلا يؤخر الحوار إطاراً — والفشل يسقط السطر (وقائع كمال لا
  // شرط استعادة).
  String? factsLine;
  try {
    final stat = FileStat.statSync(backupPath);
    final kb = (stat.size / 1024).round();
    factsLine = S.restoreConfirmFacts(
        displayDate(stat.modified.toIso8601String().substring(0, 10)),
        S.sizeKb(kb));
  } catch (_) {}
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title:       Text(S.restoreConfirmTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.restoreConfirmBody(p.basename(backupPath))),
          if (factsLine != null) ...[
            const SizedBox(height: 8),
            Text(factsLine,
                style: const TextStyle(fontSize: 12)),
          ],
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child:       Text(S.storageBackOut)),
        FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child:       Text(S.restoreAction)),
      ],
    ),
  );
  if (confirmed != true) return false;
  // س385 (BX-3): إيقاف المجدول وقراءة نافذة التراجع تأخراً إلى ما بعد
  // إعلان محتوى النسخة أدناه — فتراجع المستخدم قبل الإعلان لا يترك
  // شيئاً موقوفاً وراءه ولا يلمس قاعدةً أصلاً (إلغاء آمن كامل).
  try {
    // P1-أ (س149): الجيل المقفل v3 يُفك بأسرار خزنة هذا الجهاز أولاً —
    // وفشلها يعيد المحاولة بما كتبه المالك (الكلمة أو رمز الاسترداد —
    // كلتاهما تُجرّبان). v1/v2 بمساريهما القديمين حرفاً. قراءة الخزنة
    // الفاشلة (قناة غائبة بالاختبارات) = بلا أسرار — فشل الفك اللاحق
    // يعرض رسالته الصريحة لا استثناء خزنة يطغى عليه.
    // د11 (س229/D-225 الجزء الأول): وجيل الخزنة v4 يُفك بمفتاح هذا
    // الجهاز صامتاً كذلك — ونسخة جهاز آخر يُطلب رمزها بحوار الطلب
    // (الحقل يقبل الكلمة أو الرمز — بوسم GCM حاكم).
    BackupLock? stored;
    if (password == null || password.isEmpty) {
      try {
        stored = await BackupSecretsStore().loadLock();
      } catch (_) {
        stored = null;
      }
    }
    // س230 (د11 الجزء الثاني): مواد خزنة هذا الجهاز تُحل دائماً — كلمة
    // المستخدم المكتوبة للمصدر لا للقطة الرجوع (اللقطة تُغلَّف بخزنة
    // الجهاز ذاته — v5 بالجذر الحي — فتسافر سجلاتها ويعمل التراجع)،
    // والجذر الحي لتحقق سجلات النسخة وإعادة ختمها بجذر الجهاز بعد
    // الاستعادة (خاتماً لا قارئاً فقط).
    BackupVaultKeys? storedVault;
    try {
      storedVault = await VaultBackupKeys().load();
    } catch (_) {
      storedVault = null;
    }
    final liveLogRoot = await loadLiveLogRootOrNull();
    RestoreCandidate candidate;
    try {
      candidate = await prepareRestore(
        backupPath,
        password: password ?? stored?.password,
        recoveryCode: password ?? stored?.recoveryCode,
        vaultRootKey: storedVault?.rootKey,
        localLogRootKey: liveLogRoot,
        appSchemaVersion: DiqqahDatabase.schemaVersionValue,
      );
    } on BackupCipherException {
      if (password != null && password.isNotEmpty) rethrow;
      // نسخة جهاز آخر (v4/v5 أو مقفلة v3/v6) — طلب الرمز/الكلمة بحوار
      // واحد ثم إعادة المحاولة بها حصراً لا فوق أسرار الخزنة.
      final typed = await promptRestoreSecret(context);
      if (typed == null || typed.isEmpty) rethrow;
      candidate = await prepareRestore(
        backupPath,
        password: typed,
        recoveryCode: typed,
        vaultRootKey: storedVault?.rootKey,
        localLogRootKey: liveLogRoot,
        appSchemaVersion: DiqqahDatabase.schemaVersionValue,
      );
    }
    // س385 (BX-3 — الدفعة الآلية للصلاحيات 2/4): تصريح محتوى النسخة
    // بالصور **قبل** أي تنفيذ — كان شطر الإعدادات وحده يُصارح فصار
    // المسار الموحد يصارح دائماً (س-130/D-124: لا فجوة صمتة أبداً).
    // والإلغاء هنا لم يُمسّ شيئاً بعد والمركز لم يتوقف — فلا شيء
    // يُترك موقوفاً وراء تراجع.
    final currentImages = Directory(imagesDirFor(dbPath));
    final currentHasFiles = currentImages.existsSync() &&
        currentImages.listSync(recursive: true).any((e) => e is File);
    final declare = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(S.backupContentTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(candidate.hasImages
                ? S.restoreIncludesImages(candidate.imagesFiles.length)
                : S.restoreNoImages),
            if (!candidate.hasImages && currentHasFiles) ...[
              const SizedBox(height: 8),
              Text(S.restoreImagesWillEmpty),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(S.revertAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(S.continueAction),
          ),
        ],
      ),
    );
    if (declare != true) {
      candidate.dispose();
      return false; // إلغاء آمن — لم يُمسّ شيئاً
    }
    // §8-5: إيقاف المجدول قبل الاستبدال — ود-3-2: النافذة المفتوحة
    // تُقرأ قبل أي مساس بقاعدة قديمة تُغلق، فتثبيت لقطتها من التدوير
    // أثناء الفجوة حتى نافذة الاستعادة الجديدة.
    BackupCenter.instance?.pause();
    RollbackWindowState? openWindow;
    try {
      final w = await db.rollbackWindow();
      if (w != null && !w.closed) openWindow = w;
    } catch (_) {}
    // س491 (أولوية البيانات — أمر المالك): تعذر شأن الصور لا يهدم
    // الاستعادة — يُفصح بحوار النتيجة ويُسجل DQ-1140/1141 بأقصى جهد
    // (قبل إغلاق القاعدة؛ وبعده يبقى حوار النتيجة صوتَ المستخدم).
    final imagesIssues = <String>[];
    try {
      await applyRestore(
        db: db,
        candidate: candidate,
        currentDbPath: dbPath,
        imagesDir: Directory(imagesDirFor(dbPath)),
        sourcePath: backupPath,
        vaultKeys: storedVault,
        logRootKey: liveLogRoot,
        imagesCipher: ItemImagesStore.cipher,
        onImagesIssue: (message) async {
          imagesIssues.add(message);
          try {
            await db.logError(
                code: 'DQ-1141', message: message, context: 'restore');
          } catch (_) {
            // القاعدة أُغلقت بعد الاستبدال — حوار النتيجة هو الصوت.
          }
        },
      );
      // تدوير لقطات ما قبل الاستعادة (آخر 5) مع تثبيت مثبت النافذة
      // المفتوحة (د-3-2) — ثم إيقاف المركز على القاعدة القديمة.
      try {
        await BackupCenter.instance?.afterRestore(
            protectFileName: openWindow?.snapshotFileName);
      } catch (_) {}
      await BackupCenter.instance?.shutdown();
      if (!context.mounted) return true;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title:       Text(S.restoreDone),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.restoreDoneBody),
              // س491: إفصاح الصور بلسان صريح — لا نصر فوق بيانات سليمة.
              if (imagesIssues.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(S.restoreImagesIssueNote,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error)),
                for (final issue in imagesIssues)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(issue,
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
              ],
            ],
          ),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child:       Text(S.storageProceed)),
          ],
        ),
      );
      onRestored();
      return true;
    } finally {
      candidate.dispose();
    }
  } on CorruptBackupException catch (e) {
    // س477 (RS-1): فشل الاستعادة لا يوقف النسخ الدورية — المجدول
    // أُوقف فوق (§8-5) فكل فرع فاشل يعيده فوراً — إلا قاعدةً غلقتها
    // applyRestore في منتصف الاستبدال (جسّ النبض أدناه يكشفها فلا
    // يُستأنف مجدولٌ فوق ميتة).
    if (await _dbAlive(db)) BackupCenter.instance?.resume();
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text('$e${dqTag(e)}')));
    }
    return false;
  } on BackupNewerSchemaException catch (e) {
    if (await _dbAlive(db)) BackupCenter.instance?.resume();
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text('$e${dqTag(e)}')));
    }
    return false;
  } catch (e) {
    if (await _dbAlive(db)) BackupCenter.instance?.resume();
    if (context.mounted) {
      messenger.showSnackBar(
          SnackBar(content: Text(S.restoreFailed(e, dqTag(e)))));
    }
    return false;
  } finally {
    // س477 (RS-1): نجاح الاستعادة وحده يترك الإيقاف دائماً — القاعدة
    // القديمة غُلقت والمركز أُطفئ فوقه فالعودة بإقلاع جديد حصراً.
  }
}

/// س477 (RS-1): جسّ نبض القاعدة — استعلام «SELECT 1» رخيص يكشف الميتة
/// (المغلقة بيد applyRestore ترمي StateError حارسةً) فلا يُستأنف مجدول
/// فوقها. drift لا يكشف الميتة بموصل عام (isOpen يبقى صادقاً بعد الغلق)
/// فالجسّ العملي الصادق هذا هو الطريق.
Future<bool> _dbAlive(DiqqahDatabase db) async {
  try {
    await db.customSelect('SELECT 1').get();
    return true;
  } catch (_) {
    return false;
  }
}

/// س479 (GE-1): الاستعادة الطارئة على مستوى الملف — من شاشة فشل
/// الافتتاح حين لا تفتح القاعدة أصلاً (مفتاح ضاع أو ملف تالف أو ترقية
/// فاشلة) فلا كائن قاعدة يعمل عليه المسار المشترك [runRestoreFlow].
/// المنتقي ثم التأكيد بوقائع النسخة وتصريح صورها، فالفك والتحقق
/// (prepareRestore عينه — سر جهاز آخر يُطلب بحواره) ثم التطبيق
/// الملفي [applyEmergencyRestore] — فإعادة المحاولة تفتح البرنامج
/// على النسخة المستعادة ويدخل صاحبها ببوابة مديرها كالعادة.
Future<bool> fileLevelRestoreFlow(
  BuildContext context, {
  required String dbPath,
  required void Function() onRestored,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  String? path;
  try {
    final result = await SessionIdleGuard.instance.suspendWhile(() => FilePicker.platform.pickFiles());
    path = result?.paths.single;
  } catch (e) {
    if (context.mounted) {
      messenger.showSnackBar(
          SnackBar(content: Text(S.restorePickerFailed(e, dqTag(e)))));
    }
    return false;
  }
  if (path == null || path.isEmpty || !context.mounted) return false;
  final backupPath = path;
  // وقائع النسخة من الملف نفسه (نمط حوار التأكيد المشترك س477).
  String? factsLine;
  try {
    final stat = FileStat.statSync(path);
    final kb = (stat.size / 1024).round();
    factsLine = S.restoreConfirmFacts(
        displayDate(stat.modified.toIso8601String().substring(0, 10)),
        S.sizeKb(kb));
  } catch (_) {}
  final currentImages = Directory(imagesDirFor(dbPath));
  final currentHasFiles = currentImages.existsSync() &&
      currentImages.listSync(recursive: true).any((e) => e is File);
  // أسرار هذا الجهاز أولاً (نسخه تُفك صامتاً) — وسر جهاز آخر يُطلب
  // بحواره الواحد عند الحاجة (عين المسار المشترك).
  BackupLock? stored;
  try {
    stored = await BackupSecretsStore().loadLock();
  } catch (_) {}
  BackupVaultKeys? storedVault;
  try {
    storedVault = await VaultBackupKeys().load();
  } catch (_) {}
  final liveLogRoot = await loadLiveLogRootOrNull();
  RestoreCandidate candidate;
  try {
    candidate = await prepareRestore(
      path,
      password: stored?.password,
      recoveryCode: stored?.recoveryCode,
      vaultRootKey: storedVault?.rootKey,
      localLogRootKey: liveLogRoot,
      appSchemaVersion: DiqqahDatabase.schemaVersionValue,
    );
  } on BackupCipherException {
    final typed = await promptRestoreSecret(context);
    if (typed == null || typed.isEmpty) return false;
    candidate = await prepareRestore(
      path,
      password: typed,
      recoveryCode: typed,
      vaultRootKey: storedVault?.rootKey,
      localLogRootKey: liveLogRoot,
      appSchemaVersion: DiqqahDatabase.schemaVersionValue,
    );
  }
  // تأكيد واحد جامع: جسم الطوارئ + الوقائع + تصريح الصور.
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(S.emergencyRestoreTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.emergencyRestoreConfirmBody(p.basename(backupPath))),
          if (factsLine != null) ...[
            const SizedBox(height: 8),
            Text(factsLine, style: const TextStyle(fontSize: 12)),
          ],
          const SizedBox(height: 8),
          Text(candidate.hasImages
              ? S.restoreIncludesImages(candidate.imagesFiles.length)
              : S.restoreNoImages),
          if (!candidate.hasImages && currentHasFiles) ...[
            const SizedBox(height: 8),
            Text(S.restoreImagesWillEmpty),
          ],
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.storageBackOut)),
        FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.restoreAction)),
      ],
    ),
  );
  if (confirmed != true) {
    candidate.dispose();
    return false; // إلغاء آمن — لم يُمسّ شيئاً
  }
  // س491 (أولوية البيانات): عين مسار البوابة — إفصاح لا هدم.
  final imagesIssues = <String>[];
  try {
    await applyEmergencyRestore(
      candidate: candidate,
      currentDbPath: dbPath,
      sourcePath: backupPath,
      liveLogRootKey: liveLogRoot,
      imagesCipher: ItemImagesStore.cipher,
      imagesDir: Directory(imagesDirFor(dbPath)),
      onImagesIssue: (message) async => imagesIssues.add(message),
    );
  } catch (e) {
    if (context.mounted) {
      messenger.showSnackBar(
          SnackBar(content: Text(S.restoreFailed(e, dqTag(e)))));
    }
    return false;
  } finally {
    candidate.dispose();
  }
  if (!context.mounted) return true;
  await showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(S.emergencyRestoreDoneTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.emergencyRestoreDoneBody),
          if (imagesIssues.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(S.restoreImagesIssueNote,
                style:
                    TextStyle(color: Theme.of(context).colorScheme.error)),
            for (final issue in imagesIssues)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(issue,
                    style: Theme.of(context).textTheme.bodySmall),
              ),
          ],
        ],
      ),
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(S.storageProceed)),
      ],
    ),
  );
  onRestored();
  return true;
}

/// د11 (س229/D-225 الجزء الأول وس230 للثاني): حوار طلب سر فك نسخة من
/// جهاز آخر — نسخة الخزنة (v4/v5) من غير هذا الجهاز أو مقفلة (v3/v6)
/// بلا أسرار محلية: حقل واحد يقبل رمز الاسترداد أو كلمة المرور
/// (كلتاهما تُجرّبان بوسم GCM حاكم بprepareRestore) — والإلغاء يرمي
/// الأصل فتظهر رسالته الصريحة لا صمتاً ولا أثراً. س479: صار عاماً
/// (تستدعيه الاستعادة الطارئة من شاشة الخطأ كذلك).
Future<String?> promptRestoreSecret(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title:       Text(S.restoreUnlockSecret),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
                Text(
              S.restoreSecretHint),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autofocus: true,
            decoration:       InputDecoration(
              labelText: S.restoreSecretField,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.of(context).pop(v),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child:       Text(S.stockCountCancelShort),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child:       Text(S.restoreUnlockAction),
        ),
      ],
    ),
  ).then((v) {
    controller.dispose();
    return v;
  });
}

/// شاشة البوابة ذاتها.
class RestoreGateScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final String dbPath;
  final VoidCallback onCleared;

  /// د-3 (س136): بعد استعادة ناجحة من داخل البوابة نفسها (تراجعاً
  /// أو اختيار نسخة أخرى) تُعاد بنية الجذر — القاعدة القديمة مغلقة
  /// والملف استُبدل فلا تُترك الشاشة على قاعدة ميتة.
  final VoidCallback? onRestored;

  const RestoreGateScreen({
    super.key,
    required this.db,
    required this.dbPath,
    required this.onCleared,
    this.onRestored,
  });

  @override
  State<RestoreGateScreen> createState() => _RestoreGateScreenState();
}

class _RestoreGateScreenState extends State<RestoreGateScreen> {
  RestoreGateState? _gate;
  List<(AppUser, Role)> _managers = const [];
  int? _selectedUserId;
  final _password = TextEditingController();
  bool _busy = false;
  String? _notice;

  /// د-3 (§25.7، س136): زر «تراجع» لحظي بعد كل استعادة — متاح بوجود
  /// لقطة ما قبل الاستعادة المزروعة بالبوابة والملف حاضر فعلاً على
  /// القرص، ويستدعي مسار الاستعادة المشترك ذاته (تأكيده المزدوج
  /// وبوابة مديره — لا مسار خاص).
  bool _rollbackAvailable = false;
  String? _rollbackSnapshotName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final gate = await widget.db.restoreGate();
    // د-3: توفّر التراجع = لقطة مزروعة بالبوابة وملفها حاضر لا اسمٌ يتيم.
    var rollbackAvailable = false;
    final snap = gate?.snapshot;
    if (snap != null && snap.isNotEmpty) {
      try {
        rollbackAvailable = await File(
                p.join(p.dirname(widget.dbPath), snap))
            .exists();
      } catch (_) {
        rollbackAvailable = false;
      }
    }
    final managers = <(AppUser, Role)>[];
    try {
      final users = await widget.db.select(widget.db.appUsers).get();
      for (final u in users) {
        if (u.isDeleted || !u.isActive) continue;
        final role = await widget.db.roleOf(u);
        if (role == null) continue;
        // §5-5: مدير من النسخة المستعادة — النجمة (كامل الوحدات
        // بمثابه — حرس المجال roleCanManageBackups).
        if (RolePermissions(role.permissions).isAll) {
          managers.add((u, role));
        }
      }
    } catch (e) {
      await dqLog(widget.db, e, context: 'restore.load');
    }
    if (!mounted) return;
    setState(() {
      _gate = gate;
      _managers = managers;
      _selectedUserId =
          managers.isEmpty ? null : managers.first.$1.id;
      _rollbackAvailable = rollbackAvailable;
      _rollbackSnapshotName = rollbackAvailable ? snap : null;
    });
  }

  /// د-3: التراجع عن الاستعادة — غلاف فوق «نسخة ما قبل الاستعادة» عبر
  /// مسار الاستعادة المشترك ذاته: تأكيده المزدوج وبوابة مديره القائمة
  /// لا مسار خاص، والاستعادة الجديدة تزرع بوابتها ولقطتها الخاصة
  /// (النافذة تعود لآخر استعادة — نتيجة إعادة استخدام المسار).
  Future<void> _rollback() async {
    final snap = _rollbackSnapshotName;
    if (snap == null) return;
    await runRestoreFlow(
      context,
      db: widget.db,
      dbPath: widget.dbPath,
      backupPath: p.join(p.dirname(widget.dbPath), snap),
      onRestored: () {
        // البوابة تُعاد بنيًا على القاعدة الجديدة بمفتاحها المزروع —
        // إعادة البناء بيد الجذر (onRestored) فلا شاشة على قاعدة ميتة.
        widget.onRestored?.call();
      },
    );
  }

  Future<void> _tryLogin() async {
    final gate = _gate;
    if (gate == null || gate.locked || _busy) return;
    final userId = _selectedUserId;
    if (userId == null || _password.text.isEmpty) {
      setState(() => _notice = S.restorePickManager);
      return;
    }
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final user = await widget.db.verifyUserPassword(
          userId, _password.text);
      if (!mounted) return;
      if (user == null) {
        final attempts = await widget.db.bumpRestoreGateAttempts();
        final reloaded = await widget.db.restoreGate();
        if (!mounted) return;
        setState(() {
          _busy = false;
          _notice = attempts >= 5
              ? S.restoreAttemptsExhausted
              : S.restoreWrongPassword(attempts);
          _gate = reloaded;
        });
        return;
      }
      await _completeLogin(user);
    } catch (e) {
      await dqLog(widget.db, e, context: 'restore.login');
      if (mounted) {
        setState(() {
          _busy = false;
          _notice = S.restoreVerifyFailed(e, dqTag(e));
        });
      }
    }
  }

  /// اجتياز البوابة: جلسة جديدة + فحص سلامة + ملخص مصفّى + أحداث
  /// تدقيق (§5-7/§6) ثم مسح المفتاح فلا سؤال ثانية بعدها.
  Future<void> _completeLogin(AppUser user) async {
    await widget.db.setCurrentUserId(user.id);
    final gate = _gate;
    // فحص السلامة — شارة الجميع (§6): أخضر/أحمر.
    String integrity = 'ok';
    try {
      final rows = await widget.db
          .customSelect('PRAGMA integrity_check')
          .get();
      integrity =
          rows.isEmpty ? 'ok' : '${rows.first.data.values.first}';
    } catch (e) {
      await dqLog(widget.db, e, context: 'restore.integrity');
      integrity = 'unknown';
    }
    final facts = await widget.db.restoreSummaryFacts();
    final deviceName = await widget.db.deviceName();
    final session = await loadSession(widget.db);
    final canSeeDetails = session != null &&
        session.permissions.allows('reports');
    await widget.db.recordSystemEvent(
      'restore_performed',
      userId: user.id,
      payload: {
        'source': gate?.source ?? '',
        'result': 'success',
        'device': deviceName ?? '',
        'integrity': integrity,
      },
    );
    // د-3 (§25.7، س136): لقطة التراجع تُقرأ هنا — التسليح بعد إغلاق
    // الملخص (س477/د أعلاه) لا قبله.
    final snap = gate?.snapshot ?? '';
    if (!mounted) return;
    setState(() => _busy = false);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RestoreSummaryDialog(
        facts: facts,
        integrity: integrity,
        backupAt: gate?.at,
        sourceName:
            gate == null || gate.source.isEmpty ? null : p.basename(gate.source),
        deviceName: deviceName,
        canSeeDetails: canSeeDetails,
        onDone: () => Navigator.pop(context),
      ),
    );
    // س477 (RS-4/د): حدث «عرض الملخص» يُسجَّل بعد عرضه فعلاً — كان
    // يُكتب قبل الحوار فيثبت عرضاً لم يحدث لو قُتل التطبيق فوقه. وترتيب
    // الحدث قبل تسليح نافذة التراجع محفوظ حرفاً (أول كتابة بعد خط
    // الأساس تغلق النافذة — الحارس سجل الأحداث).
    final shownFields = [
      'last_document',
      'users_count',
      'invoices_count',
      'integrity_badge',
      if (canSeeDetails) 'details_full',
    ];
    await widget.db.recordSystemEvent(
      'restore_summary_shown',
      userId: user.id,
      payload: {'fields': shownFields},
    );
    if (snap.isNotEmpty) {
      try {
        await widget.db.armRollbackWindow(snapshotFileName: snap);
      } catch (_) {
        // فشل التسليح لا يمنع الاجتياز — النافذة رفاهية حماية لا شرط عمل.
      }
    }
    await widget.db.clearRestoreGate();
    widget.onCleared();
  }

  Future<void> _reloadGate() async {
    final gate = await widget.db.restoreGate();
    if (!mounted) return;
    setState(() => _gate = gate);
  }

  Future<void> _retryLater() async {
    // س477 (RS-2): «لاحقاً» صارت لاحقاً فعلاً — فتح القفل بمهلة تهدئة
    // (kRestoreGateCooldown) لا بتصفير آنيّ بلا مصادقة يجعل سقف
    // المحاولات الخمس شكلياً. داخل المهلة يبقى القفل ويُعرض الباقي
    // منها؛ وبعدها يفتح ويُصفَّر العداد.
    final opened = await widget.db.resetRestoreGateAttempts();
    _password.clear();
    if (!mounted) return;
    if (!opened) {
      final gate = _gate;
      final since = gate?.lockedAt ?? gate?.at;
      final remain = since == null
          ? kRestoreGateCooldown
          : kRestoreGateCooldown - DateTime.now().difference(since);
      final minutes = remain.isNegative
          ? 0
          : remain.inMinutes + (remain.inSeconds % 60 == 0 ? 0 : 1);
      setState(() => _notice = S.restoreRetryCooldown(minutes));
      return;
    }
    await _reloadGate();
    if (mounted) {
      setState(() => _notice = null);
    }
  }

  Future<void> _pickAnotherBackup() async {
    try {
      final result = await SessionIdleGuard.instance.suspendWhile(() => FilePicker.platform.pickFiles());
      final path = result?.paths.single;
      if (path == null || !mounted) return;
      await runRestoreFlow(
        context,
        db: widget.db,
        dbPath: widget.dbPath,
        backupPath: path,
        onRestored: () {
          // القاعدة القديمة مغلقة والملف استُبدل — البوابة تُعاد بناءً
          // على الجديدة بمفتاحها المزروع (إصلاح س136: كانت تترك الشاشة
          // على قاعدة ميتة حتى إعادة تشغيل اليد).
          widget.onRestored?.call();
        },
      );
    } catch (e) {
      await dqLog(widget.db, e, context: 'restore.pick');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(S.restorePickerFailed(e, dqTag(e)))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gate = _gate;
    final locked = gate?.locked ?? false;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title:       Text(S.restoreGateTitle),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                color: cs.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    locked
                        ? S.restoreLoginExhausted
                        : S.restoreRestoredLoginHint,
                    style: TextStyle(color: cs.onErrorContainer),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // د-3 (§25.7، س136): زر «تراجع» لحظي بعد كل استعادة —
              // يستعيد لقطة ما قبل الاستعادة بمسار الاستعادة ذاته،
              // ومتاح حتى أول عملية كتابة (حارس سجل الأحداث) — والقاعدة
              // خلف البوابة لا تقبل كتابة قبل الاجتياز أصلاً.
              if (_rollbackAvailable) ...[
                Card(
                  color: cs.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                              Text(S.restoreUndoWindowOpen,
                            style: TextStyle(
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(
                            S.restoreUndoWindowBody(_gate?.source.isEmpty ?? true ? S.restoreExternalFile : p.basename(_gate!.source), _rollbackSnapshotName ?? ''),
                            style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _rollback,
                          icon: const Icon(Icons.undo),
                          label:       Text(S.restoreUndoAction),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (!locked) ...[
                if (_managers.isEmpty)
                        Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                        S.restoreNoActiveManager),
                  )
                else ...[
                  DropdownButtonFormField<int>(
                    initialValue: _selectedUserId,
                    decoration:       InputDecoration(
                        labelText: S.restoreUserField),
                    items: [
                      for (final (u, _) in _managers)
                        DropdownMenuItem(
                            value: u.id, child: Text(u.name)),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedUserId = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration:       InputDecoration(
                        labelText: S.firstRunPasswordField),
                    onSubmitted: (_) => _tryLogin(),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy || _managers.isEmpty ? null : _tryLogin,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      :       Text(S.restoreLoginAction),
                ),
              ] else ...[
                FilledButton.icon(
                  onPressed: _pickAnotherBackup,
                  icon: const Icon(Icons.restore),
                  label:       Text(S.restoreOtherSnapshot),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _retryLater,
                  icon: const Icon(Icons.lock_open),
                  label:       Text(S.restoreRetryLater),
                ),
              ],
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_notice!,
                      style: TextStyle(color: cs.error)),
                ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _pickAnotherBackup,
                icon: const Icon(Icons.folder_open),
                label:       Text(S.restorePickOther),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ملخص ما بعد الاستعادة (§6) — سطر واحد مبسّط، مصفّى بالصلاحيات،
/// بشارة سلامة للجميع وزر تفاصيل لصاحب التقارير.
///
/// س477 (RS-4/أ): البشارة ثلاث حالات لا اثنتين — «سليمة» خضراء، و«غير
/// سليمة» حمراء (فحص أراد نصاً غير ok: تلف حقيقي)، و«غير مؤكدة» رمادية
/// (تعذر تشغيل الفحص نفسه) — فما كان «مجهول» واحداً يخفي التلف عن
/// صاحب القرار. ونتيجة الفحص الخام تُعرض لصاحب التقارير تحتها.
class _RestoreSummaryDialog extends StatelessWidget {
  final RestoreSummaryFacts facts;
  final String integrity;
  final DateTime? backupAt;
  final String? sourceName;
  final String? deviceName;
  final bool canSeeDetails;
  final VoidCallback onDone;

  const _RestoreSummaryDialog({
    required this.facts,
    required this.integrity,
    required this.backupAt,
    required this.sourceName,
    required this.deviceName,
    required this.canSeeDetails,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final checked = integrity != 'unknown';
    final corrupt = checked && integrity != 'ok';
    final badgeColor = corrupt
        ? cs.error
        : (integrity == 'ok' ? diqqahLanesOf(context).positive.fg : cs.outline);
    final badgeLabel = corrupt
        ? S.restoreDbIntegrityCorrupt
        : (integrity == 'ok'
            ? S.restoreDbIntegrityOk
            : S.restoreDbIntegrityUnknown);
    final metaDate = backupAt == null
        ? S.restoreNoMetaDate
        : displayDate(backupAt!.toIso8601String().substring(0, 10));
    return AlertDialog(
      title:       Text(S.restoreSucceeded),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.circle, color: badgeColor, size: 12),
              const SizedBox(width: 8),
              Expanded(child: Text(badgeLabel)),
            ],
          ),
          if (corrupt && canSeeDetails) ...[
            const SizedBox(height: 4),
            Text(S.restoreIntegrityDetail(integrity),
                style: const TextStyle(fontSize: 12)),
          ],
          const SizedBox(height: 12),
          Text(
            S.restoreSnapshotStats(facts.lastDocumentDateText ?? S.restoreNoDocuments, facts.usersCount, facts.invoicesCount),
          ),
          if (canSeeDetails) ...[
            const Divider(),
            Text(
              S.restoreSnapshotMeta(metaDate, sourceName ?? S.restoreNoMetaDate, deviceName ?? S.restoreUnnamed, DiqqahDatabase.schemaVersionValue),
            ),
          ],
        ],
      ),
      actions: [
        FilledButton(
          onPressed: onDone,
          child:       Text(S.storageProceed),
        ),
      ],
    );
  }
}
