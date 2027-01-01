/// اختبارات س493 (الدفعة الرابعة — بأمر المالك «انطلق في التنفيذ، ولننه
/// هذه النقاط المطلوب ويمكنك دمج أكثر من بند»): الحفظ على الجهاز يكتب
/// صريحاً دائماً فلا «تم الحفظ» بلا كتابة على ملفٍ قائم (SH-1)،
/// والتنزيل بسطح المكتب لا يستبدل قائماً صمتاً بل اسمٌ فريد ووجهة
/// كاملة بالرسالة (SH-2)، ومدير التخزين يرى النسخ غير المشفرة
/// (.preenc) ويحذفها بتأكيد مزدوج وينظف المؤقتات بعتبة الساعة
/// (SMG-1)، والتنظيف الذكي لا يخرج صامتاً بعد تأكيديه (SMG-2 — بنيوي)،
/// ولسان شاشة المزامنة الصادق أول القائمة (SW-2).
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:path/path.dart' as p;

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/share_flow.dart';
import 'package:diqqah_app/storage_manager_screen.dart';
import 'package:diqqah_app/sync_work_screen.dart';

import 'test_guard.dart';

/// جذر المستودع — عرف س385 ذاته (الاختبارات تعمل من packages/app).
Directory repoRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (File('${dir.path}/worklog.md').existsSync()) return dir;
    dir = dir.parent;
  }
  throw StateError('جذر المستودع غير موجود من ${Directory.current.path}');
}

/// منتقي حفظ مزيف — يعيد مساره ولا يكتب شيئاً (عين سلوك منتقي سطح
/// المكتب: يعيد المسار حصراً والكتابة على المستدعي — جذر علة SH-1).
class _FakeSavePicker extends FilePicker {
  final String path;
  _FakeSavePicker(this.path);

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async =>
      path;

  // واجهة المنصة ترفض implements رسمياً (رمز التحقق) — extends وحده،
  // وبقيّة الأعضاء بلا تنفيذ: نداؤها يرمي صوتاً لا يكذب بقيمة.
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // ═══════════ SH-2: التنزيل لا يطأ ملفاً قائماً ═══════════

  test('س493/SH-2: التنزيل بسطح المكتب — الاسم الفريد بلا استبدال '
      'صامت، والوجهة الكاملة تعود للرسالة', () async {
    final dir = await Directory.systemTemp.createTemp('s494_sh2');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    debugDownloadsDirOverride = () async => dir;
    addTearDown(() => debugDownloadsDirOverride = null);

    // الأولى: الاسم الأصلي بوجهة كاملة.
    final first = await downloadDocumentFile(
        Uint8List.fromList(utf8.encode('first-v1')), 'report.pdf');
    expect(first, p.join(dir.path, 'report.pdf'),
        reason: 'SH-2: الوجهة الكاملة — لا اسم مجرد');
    expect(File(first!).readAsStringSync(), 'first-v1');

    // الثانية بالاسم ذاته: ملف فريد لا استبدال صامت — الأول ببايتاته.
    final second = await downloadDocumentFile(
        Uint8List.fromList(utf8.encode('second-v2')), 'report.pdf');
    expect(second, p.join(dir.path, 'report-2.pdf'),
        reason: 'SH-2: التعارض تذييل فريد لا طأ على قائم');
    expect(File(second!).readAsStringSync(), 'second-v2');
    expect(File(first).readAsStringSync(), 'first-v1',
        reason: 'SH-2: ملف صاحبه القائم لم يُستبدل صمتاً');

    // والثالثة تمضي بالتسلسل المتصل.
    final third = await downloadDocumentFile(
        Uint8List.fromList(utf8.encode('third-v3')), 'report.pdf');
    expect(third, p.join(dir.path, 'report-3.pdf'));
  });

  // ═══════════ SH-1: الحفظ الصريح دائماً ═══════════

  test('س493/SH-1: «الحفظ على الجهاز» بملفٍ قائم — الكتابة صريحة '
      'فلا «تم الحفظ» بلا كتابة (علة منتقي سطح المكتب: يعيد المسار '
      'وحده)', () async {
    final dir = await Directory.systemTemp.createTemp('s494_sh1');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    // ملف قائم بمحتوى قديم — المستخدم اختار استبداله بالمنتقي.
    final target = File(p.join(dir.path, 'sheet.xlsx'))
      ..writeAsStringSync('old-content');

    // الحقل late في الواجهة — قراءته قبل أي تعيين ترمي (لا مسجل مثبت
    // بالاختبار) فالتعيين مباشر بلا قراءة أصل (ولا مستعمل آخر بالملف).
    FilePicker.platform = _FakeSavePicker(target.path);

    final saved = await saveDocumentFileToDevice(
        Uint8List.fromList(utf8.encode('new-content-س493')), 'sheet.xlsx');
    expect(saved, isTrue,
        reason: 'SH-1: المنتقي رجع بمسار — المسار ناجح');
    expect(target.readAsStringSync(), 'new-content-س493',
        reason: 'SH-1: الكتابة صريحة دائماً — القائم يُستبدل ببايتات '
            'الجديدة لا «تم الحفظ» على القديم');
  });

  // ═══════════ SMG-1: مدير التخزين يرى النسخ غير المشفرة ═══════════

  group('س493/SMG-1: مدير التخزين والنسخ غير المشفرة والمؤقتات', () {
  late Directory tempDir;
  late String dbPath;
  late DiqqahDatabase db;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('s494_smg1_');
    dbPath = p.join(tempDir.path, 'data.db');
    File(dbPath).writeAsStringSync('db');
    db = DiqqahDatabase.inMemorySyncClose();
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
  });

  tearDown(() async {
    try {
      await db.close();
    } catch (_) {}
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  /// نمط storage_manager_test الموثق (درس CI الجولة 128): I/O الملفات
  /// الحقيقي داخل المنطقة الزائفة يكتمل بنوافذ runAsync متتالية مع ضخ
  /// حتى يتحقق الشرط — مهلة 60×50ms.
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
        home: StorageManagerScreen(db: db, dbPath: dbPath)));
    for (var i = 0; i < 60; i++) {
      await tester.pump();
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('س493/SMG-1: صف «نسخ غير مشفرة» بعد الترقية — الحذف بتأكيد '
      'مزدوج يمحوه ويعيد الشاشة إلى «لا قائمة»', (tester) async {
    // العائلة الثلاثة لعلة EN-1: الأصل وجانبياه.
    File('$dbPath.preenc').writeAsStringSync('plain-original');
    File('$dbPath-wal.preenc').writeAsStringSync('plain-wal');
    File('$dbPath-shm.preenc').writeAsStringSync('plain-shm');

    await open(tester);

    // الصف يعرض الثلاثة بحجمها — بعد أن كانت غائبة عن الشاشة كلها.
    expect(find.text(S.storagePreencSection), findsOneWidget);
    expect(find.textContaining(S.storagePreencRow(3, '')), findsOneWidget,
        reason: 'SMG-1: العدد ثلاثة مع حجمها');

    await tester.ensureVisible(find.byKey(const ValueKey('storage_preenc_delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('storage_preenc_delete')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // الحوار الأول: قائمة الملفات الثلاثة.
    expect(find.text(S.storagePreencDeleteAction), findsOneWidget);
    expect(find.textContaining('data.db.preenc'), findsOneWidget);
    expect(find.textContaining('data.db-wal.preenc'), findsOneWidget);
    await tester.tap(find.text(S.storageProceed));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // الحوار الثاني (د-4: التأكيد المزدوج) ثم التنفيذ.
    expect(find.text(S.backupsFinalConfirm), findsOneWidget);
    await tester.tap(find.text(S.backupsDeleteNow));
    // التنفيذ I/O ملفي حقيقي — استطلاع بنوافذ runAsync حتى يكتمل الحذف
    // (النمط الموثق — درس CI الجولة 128).
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      if (find.text(S.storagePreencNone).evaluate().isNotEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 200));

    expect(File('$dbPath.preenc').existsSync(), isFalse);
    expect(File('$dbPath-wal.preenc').existsSync(), isFalse);
    expect(find.text(S.storagePreencNone), findsOneWidget,
        reason: 'SMG-1: بعد الحذف الشاشة صادقة — لا نسخ قائمة');
    expect(tester.takeException(), isNull);
  });

  testWidgets('س493/SMG-1: تنظيف المؤقتات — الأقدم من ساعة يُحذف '
      'والأحدث يُترك (عمل جارٍ مفترض)', (tester) async {
    final old1 = File(p.join(tempDir.path, 'orphan.tmp'))
      ..writeAsStringSync('old1');
    final old2 = File(p.join(tempDir.path, 'stale.restoring'))
      ..writeAsStringSync('old2');
    final fresh = File(p.join(tempDir.path, 'active.tmp'))
      ..writeAsStringSync('fresh');
    // القديمان قبل ساعة وعشر دقائق؛ والجديد الآن (عمل جارٍ).
    final past = DateTime.now().subtract(const Duration(minutes: 70));
    old1.setLastModifiedSync(past);
    old2.setLastModifiedSync(past);

    await open(tester);
    // س493 (SMG-1): صف النسخ غير المشفرة الجديد دفع صف المؤقتات أسفل
    // الطية — التمرير إليه قبل الحكم (القائمة الكسولة).
    await tester.scrollUntilVisible(
        find.text(S.storageTempSection), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.textContaining(S.storageTempRow(3, '')), findsOneWidget,
        reason: 'الثلاثة معروضة بالعدّ');

    await tester.ensureVisible(find.byKey(const ValueKey('storage_temp_clean')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('storage_temp_clean')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // حوار التنظيف يسمّي القديمين حصراً (الحجم داخل القوسين فالإبرة
    // قبله — الإبرة الكاملة بp2 فارغ لا تطابق نصاً يحمل الحجم).
    expect(find.textContaining('الأقدم من ساعة 2 ('), findsOneWidget,
        reason: 'القديمان حصراً — الجديد خارج القائمة');
    await tester.tap(find.text(S.storageProceed));
    // التنفيذ I/O ملفي حقيقي — استطلاع بنوافذ runAsync (عرف الجولة 128).
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      if (find.textContaining(S.storageTempRow(1, ''))
              .evaluate()
              .isNotEmpty) {
        break;
      }
    }
    await tester.pump(const Duration(milliseconds: 200));

    expect(old1.existsSync(), isFalse);
    expect(old2.existsSync(), isFalse);
    expect(fresh.existsSync(), isTrue,
        reason: 'SMG-1: الأحدث من ساعة لعملٍ جارٍ — لا يُمس');
    expect(tester.takeException(), isNull);
  });
  }); // مجموعة SMG-1

  // ═══════════ SMG-2: لا خروج صامت بعد تأكيدين (بنيوي) ═══════════

  test('س493/SMG-2-بنيوي: غياب مخزن النسخ بعد التأكيدين رسالة لا صمت، '
      'وخطأ IO خارج العائلة يُسجَّل ويُعدّ متخطياً لا يقطع الحلقة', () {
    final src = File(
            '${repoRoot().path}/packages/app/lib/storage_manager_screen.dart')
        .readAsStringSync();
    final at = src.indexOf('Future<void> _showCleanupProposal()');
    expect(at, isNonNegative);
    final next = src.indexOf('Future<void> _', at + 10);
    final body = src.substring(at, next == -1 ? src.length : next);

    final nullAt = body.indexOf('if (store == null)');
    final msgAt = body.indexOf('S.storageCleanupUnavailable');
    expect(nullAt, isNonNegative);
    expect(msgAt, isNonNegative,
        reason: 'SMG-2: غياب المركز بعد التأكيدين — رسالة مسمّاة');
    expect(nullAt, lessThan(msgAt));

    final catchAll = body.indexOf('} catch (e) {');
    expect(catchAll, isNonNegative,
        reason: 'SMG-2: الالتقاط الواسع بعد GfsBackupException — خطأ IO '
            'لا يقطع الحلقة بلا رسالة');
    expect(body.indexOf('storage.cleanup'), greaterThan(catchAll));
  });

  // ═══════════ SW-2: لسان المزامنة الصادق ═══════════

  testWidgets('س493/SW-2: لسان الحد الصادق أول شاشة المزامنة — ما يعمل '
      'محلياً وما ينتظر المزود يُسمّيان معاً', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);

    await tester.pumpWidget(MaterialApp(
      home: SyncWorkScreen(
          db: db, loadOverride: () async => SyncWorkSnapshot(
              deviceId: 'D1',
              isManager: true,
              userId: managerId,
              book: null,
              registry: null,
              archive: const CloudArchiveUiState())),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // اللسان أول القائمة — قبل أي بطاقة.
    expect(find.text(S.syncHonestLimitBanner), findsOneWidget,
        reason: 'SW-2: النصوص المتناثرة الصغيرة لم تعد وحدها — لسان '
            'بارز يفصل المحلي الموصول من غير الموصول');
    expect(find.byKey(const ValueKey('sync_honest_limit_banner')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
