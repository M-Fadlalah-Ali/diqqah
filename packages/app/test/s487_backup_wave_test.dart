/// اختبارات س487 (موجة النسخ من مراجعة 0.311 — عائلة AB/BC/BG/BX/BR):
/// تعطيل الدورات يبقى بعد إعادة التشغيل (AB-1)، وإفصاح إيقاف النسخ
/// التلقائي وراية الخزنة بالمتلبيات (AB-2/BC-1)، والرايات اللاصقة
/// يمسحها النجاح (BC-2)، وشبكة الأمان قبل الإقفال مسموعة (BC-3)،
/// والكتالوج بلا مركز لا يحفظ «فشل تحقق» مزيفاً (BG-1)، والأحجام
/// الإنسانية (BG-4)، ووتيرة أزرار المتلبيات ولون خطرها (BR-1).
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/backup_center.dart';
import 'package:diqqah_app/backup_reminders.dart';
import 'package:diqqah_app/auto_backup_prefs.dart';
import 'package:diqqah_app/backups_catalog_screen.dart';

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  final now = DateTime.utc(2027, 1, 1, 10, 0);

  // ═══════════════ AB-1: الدورات المعطلة تبقى معطلة ═══════════════

  group('س487/AB-1: تعطيل كل أنواع الجدولة يبقى بعد إعادة التشغيل', () {
    test('القيمة الفارغة تُقرأ مجموعة فارغة — لا عودة للافتراض', () async {
      SharedPreferences.setMockInitialValues(
          {'auto_backup_kinds': ''});
      await loadAutoBackupPrefs();
      expect(autoBackupKinds.value, isEmpty,
          reason: 'AB-1: المجموعة الفارغة قرار صاحبها — النص الفارغ ليس '
              '«بلا قيمة»');
    });

    test('ولفّتها: تعطيل الدورات واحداً واحداً ثم قراءة جديدة تبقى فارغة',
        () async {
      SharedPreferences.setMockInitialValues(const {});
      await loadAutoBackupPrefs();
      for (final k in const [
        BackupScheduleKind.hourly,
        BackupScheduleKind.daily,
        BackupScheduleKind.weekly,
        BackupScheduleKind.monthly,
      ]) {
        await setAutoBackupKind(k, false);
      }
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('auto_backup_kinds'), '',
          reason: 'المخزن يحمل القيمة الفارغة نصاً');
      // إعادة التشغيل: القارئ يعيد الافتراض ثم يقرأ — فالقراءة تحكم.
      autoBackupKinds.value = const {
        BackupScheduleKind.hourly,
        BackupScheduleKind.daily,
        BackupScheduleKind.weekly,
        BackupScheduleKind.monthly,
      };
      await loadAutoBackupPrefs();
      expect(autoBackupKinds.value, isEmpty,
          reason: 'AB-1: التعطيل عبر خانات الدورات قائم بعد إعادة '
              'التشغيل — والمفتاح الرئيسي ليس طريقه الوحيد');
      // إعادة الوضع للمجموعات اللاحقة — لا تلوث حالة عبر الاختبارات.
      autoBackupEnabled.value = true;
      autoBackupKinds.value = const {
        BackupScheduleKind.hourly,
        BackupScheduleKind.daily,
        BackupScheduleKind.weekly,
        BackupScheduleKind.monthly,
      };
    });
  });

  // ═════════ AB-2 وBC-1: صفّا الإفصاح الدائم بالمتلبيات ═════════

  group('س487/AB-2 وBC-1: بناء التذكيرات', () {
    test('AB-2: إيقاف النسخ التلقائي صف معلوماتي دائم', () {
      final rs = buildBackupReminders(
          BackupHealth(computedAtUtc: now),
          autoOff: true);
      expect(rs.map((r) => r.id), contains(BackupReminderId.autoOff),
          reason: 'AB-2: أول تحذير ليس «لا نسخة منذ 30 يوماً»');
      final row = rs.firstWhere((r) => r.id == BackupReminderId.autoOff);
      expect(row.severity, BackupReminderSeverity.info);
      expect(row.action, BackupReminderAction.none);
    });

    test('BC-1: راية الخزنة — «نسخ غير محمية» بالمتلبيات', () {
      final rs = buildBackupReminders(
          BackupHealth(computedAtUtc: now, vaultDowngrade: true));
      expect(rs.map((r) => r.id), contains(BackupReminderId.vaultDown),
          reason: 'BC-1: انخفاض الخزنة يظهر بالمتابعات لا الرئيسية وحدها');
      final row = rs.firstWhere((r) => r.id == BackupReminderId.vaultDown);
      expect(row.severity, BackupReminderSeverity.warn);
      expect(row.action, BackupReminderAction.none);
    });
  });

  // ═════════ BG-4: الأحجام الإنسانية ═════════

  test('س487/BG-4: الأحجام بسلمها الثلاث — لا كيلوبايت خام', () {
    expect(formatBackupSize(512), contains('كيلوبايت'));
    expect(formatBackupSize(524288 * 1024), contains('ميغابايت'),
        reason: 'BG-4: 524288KB كانت تُعرض خاماً — الآن 512 ميغابايت');
    expect(formatBackupSize(3 * 1024 * 1024 * 1024), contains('غيغابايت'));
  });

  // ═════════ BC-2 وBC-3: الشارات اللاصقة وشبكة الأمان ═════════

  group('س487/BC-2 وBC-3: فشل حقيقي بمجلد للقراءة فقط', () {
    late Directory tempDir;
    late String dbPath;
    late DiqqahDatabase db;

    setUp(() async {
      // لا تلوث حالة عبر المجموعات — سياسة الدورات الافتراضية قائمة.
      autoBackupEnabled.value = true;
      autoBackupKinds.value = const {
        BackupScheduleKind.hourly,
        BackupScheduleKind.daily,
        BackupScheduleKind.weekly,
        BackupScheduleKind.monthly,
      };
      tempDir = await Directory.systemTemp.createTemp('diqqah_s487_');
      dbPath = p.join(tempDir.path, 'diqqah.db');
      db = DiqqahDatabase.fileSyncClose(filePath: dbPath);
    });

    tearDown(() async {
      await BackupCenter.instance?.shutdown();
      BackupCenter.instance = null;
      await Process.run('chmod', ['-R', 'u+rwX', tempDir.path]);
      try {
        await db.close();
      } catch (_) {}
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    });

    test('BC-2: الفشل يرفع الراية ثم النجاح يمسحها — لا لصق بعد اليوم',
        // س496 (TS-4): حقن الفشل بchmod POSIX حصراً — سمة «للقراءة فقط»
        // لمجلد ويندوز لا تمنع الإنشاء فيه (عرف المنصة) فما كان ليفشل
        // أصلاً؛ السلوك نفسه محكم بمنصة الحكم الأولى والاستبدال المقام
        // بجسد applyRestore (مسرح ن-04) يُختبر بويندوز بجولات أخرى.
        skip: Platform.isWindows
            ? 'حقن الفشل بمجلد للقراءة فقط POSIX حصراً — سمته لا تمنع '
              'الكتابة على ويندوز'
            : null,
        () async {
      // درس جولة CI س487: الساعة المحقونة الثابتة جعلت استحقاق الجولة
      // الثانية رهن موضع الساعة الحقيقية (فارقها عنها دون الساعة فلم
      // تُستحق السارية) — فالحقن ديناميكي: ساعتان فوق الحقيقية تجعلان
      // السارية مستحقة في كل نداء (ن-62 عينه) فيصير القوس حتمياً على
      // أي عدّاء بأي ساعة.
      final clock = () =>
          DateTime.now().toUtc().add(const Duration(hours: 2));
      final center = await BackupCenter.start(
        db: db,
        dbPath: dbPath,
        nowUtcProvider: clock,
        nowLocalProvider: () =>
            DateTime.now().add(const Duration(hours: 2)),
        batteryProvider: () async => null,
        scheduleTimer: false,
      );
      // فشل حقيقي: مجلد النسخ للقراءة فقط — القراءة (usageBytes) تمر
      // والإنشاء فيه يفشل.
      final backupsPath = p.join(tempDir.path, 'backups');
      await Process.run('chmod', ['500', backupsPath]);
      await center.runCatchUp();
      expect(center.health.value?.failureMessage, isNotNull,
          reason: 'BC-2/BC-3: الفشل يرفع الراية لا يتركها صامتة');
      // عودة الكتابة: النجاح يمسحها.
      await Process.run('chmod', ['700', backupsPath]);
      await center.runCatchUp();
      expect(center.health.value?.failureMessage, isNull,
          reason: 'BC-2: النجاح يمسح الراية اللاصقة — كانت تبقى إلى '
              'إعادة التشغيل');
      expect(center.health.value?.noBackupFor30Days, isFalse);
    });

    test('BC-2: راية البطارية يمسحها نجاح السارية نفسها حصراً', () async {
      final center = await BackupCenter.start(
        db: db,
        dbPath: dbPath,
        nowUtcProvider: () => now,
        nowLocalProvider: () => DateTime(2027, 1, 1, 12),
        batteryProvider: () async => 15,
        scheduleTimer: false,
      );
      // اللحاق الأول: اليومية والأسبوعية والشهرية تنجح — والسارية
      // تتخطى ببطاريتها.
      expect(center.health.value?.hourlySkippedBattery, isTrue,
          reason: 'BC-2: نجاح سواها لا يمسح رايتها');
      // عودة البطارية: الساعية لا تزال مستحقة فتنجح — الآن تُمسح.
      center.battery = () async => 100;
      await center.runCatchUp();
      expect(center.health.value?.hourlySkippedBattery, isFalse,
          reason: 'BC-2: نجاح السارية يمسح رايتها — لا بقاؤها إلى إعادة '
              'التشغيل');
    });

    test('BC-3: الحدثية قبل الإقفال — الفشل بسجل DQ وبالشارة معاً',
        skip: Platform.isWindows
            ? 'حقن الفشل بمجلد للقراءة فقط POSIX حصراً — سمته لا تمنع '
              'الكتابة على ويندوز'
            : null,
        () async {
      // الساعة الديناميكية عين درس BC-2 — لا رهن لموضع الساعة الحقيقية.
      final center = await BackupCenter.start(
        db: db,
        dbPath: dbPath,
        nowUtcProvider: () =>
            DateTime.now().toUtc().add(const Duration(hours: 2)),
        nowLocalProvider: () =>
            DateTime.now().add(const Duration(hours: 2)),
        batteryProvider: () async => null,
        scheduleTimer: false,
      );
      final backupsPath = p.join(tempDir.path, 'backups');
      await Process.run('chmod', ['500', backupsPath]);
      final entry = await center.createYearCloseEventBackup();
      expect(entry, isNull, reason: 'شبكة الأمان تعيد null — الإقفال يمضي');
      expect(center.health.value?.failureMessage, isNotNull,
          reason: 'BC-3: الفشل الصامت صار مسموعاً بالشارة');
      // السياق مختوم بالسجل (sealLogText) فالاستعلام بالرمز الصريح —
      // وهو عين برهان «سجل DQ مخصص لحظة الفشل».
      final logs = await db.customSelect(
        "SELECT code FROM error_log WHERE code = 'DQ-1123'",
      ).get();
      expect(logs, isNotEmpty,
          reason: 'BC-3: سجل DQ لحظة فشل شبكة الأمان — لا صمت');
      await Process.run('chmod', ['700', backupsPath]);
    });
  });

  // ═════════ BR-1 وAB-2: لوحة التذكيرات ═════════

  group('س487/BR-1 وAB-2: اللوحة', () {
    testWidgets('فشل النسخ — وتيرة واحدة لزر الفعل ولون الخطر بأيقونته',
        (tester) async {
      final health = ValueNotifier<BackupHealth?>(BackupHealth(
        failureMessage: '(DQ-1123)',
        computedAtUtc: now,
      ));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BackupRemindersPanel(
            healthListenable: health,
            onCreateNow: () async {},
            onOpenCatalog: () {},
          ),
        ),
      ));
      await tester.pump();
      // BR-1: وتيرة واحدة — لا TextButton مفرغ ببطاقة وFilledButton
      // مملوء بأخرى.
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
      addTearDown(health.dispose);
    });

    testWidgets('AB-2: قلب المفتاح يظهر صف الإيقاف لحظياً', (tester) async {
      autoBackupEnabled.value = true;
      autoBackupKinds.value = const {
        BackupScheduleKind.hourly,
        BackupScheduleKind.daily,
        BackupScheduleKind.weekly,
        BackupScheduleKind.monthly,
      };
      final health = ValueNotifier<BackupHealth?>(BackupHealth(
        lastAnyUtc: now,
        computedAtUtc: now,
      ));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BackupRemindersPanel(
            healthListenable: health,
            onCreateNow: () async {},
            onOpenCatalog: () {},
          ),
        ),
      ));
      await tester.pump();
      expect(find.text('النسخ التلقائي متوقف'), findsNothing,
          reason: 'الوضع الافتراضي: لا صف إيقاف');
      autoBackupEnabled.value = false;
      await tester.pump();
      expect(find.text('النسخ التلقائي متوقف'), findsOneWidget,
          reason: 'AB-2: اللوحة تسمع المفتاح — لا انتظار شارة تالية');
      autoBackupEnabled.value = true;
      await tester.pump();
      expect(find.text('النسخ التلقائي متوقف'), findsNothing);
      addTearDown(health.dispose);
    });
  });

  // ═════════ BG-1: كتالوج بلا مركز ═════════

  group('س487/BG-1: كتالوج النسخ بلا مركز — لا «فشل تحقق» مزيف', () {
    late Directory tempDir;
    late String dbPath;
    late DiqqahDatabase db;

    setUp(() async {
      // الإعداد بنطاق حقيقي (درس الجولة: جسم testWidgets الزائف لا
      // يكمل عمليات ملفات حقيقية — نمط اختبار التراجع القائم عينه).
      tempDir = await Directory.systemTemp.createTemp('diqqah_s487c_');
      dbPath = p.join(tempDir.path, 'diqqah.db');
      db = DiqqahDatabase.fileSyncClose(
          filePath: dbPath,
          passwordUpgradeIterations: PasswordHasher.legacyIterations);
      final hasher =
          PasswordHasher(iterations: PasswordHasher.legacyIterations);
      final salt = PasswordHasher.newSalt();
      final userId = await db.createManager(
          name: 'المالك', login: 'owner',
          passwordHash: '$salt:${hasher.hash('cat-123', salt)}');
      await db.setCurrentUserId(userId);
      // نسخة يومية سليمة بمفتاح البرنامج (جيل v2 — خزنة الاختبارات غائبة).
      final store = await GfsBackupStore.open(
        backupsDir: Directory(p.join(tempDir.path, 'backups')),
        dbDir: tempDir,
        deviceIdFull: await db.deviceId(),
        schemaVersion: DiqqahDatabase.schemaVersionValue,
        appVersion: 'test',
      );
      await store.createScheduled(db, BackupScheduleKind.daily);
    });

    tearDown(() async {
      await BackupCenter.instance?.shutdown();
      BackupCenter.instance = null;
      try {
        await db.close();
      } catch (_) {}
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    });

    testWidgets('نسخة سليمة تُفتح وتتحقق سليمة — الفتح البديل بمحملاته',
        (tester) async {
      // لا مركز — الكتالوج يفتح مخزنه بنفسه (الفتح البديل س487/BG-1
      // بمحملاته الثلاثة).
      expect(BackupCenter.instance, isNull);
      await tester.pumpWidget(MaterialApp(
        home: BackupsCatalogScreen(
            db: db, dbPath: dbPath, onRestored: () {}),
      ));
      for (var i = 0; i < 60; i++) {
        await tester.pump();
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
          break;
        }
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
      }
      await tester.pump(const Duration(milliseconds: 200));

      // صف النسخة ظاهر — والتحقق السريع عليه ينجح (نمط اختبار التراجع
      // القائم: سحب إن لزم ثم pumpAndSettle بعد كل فتح).
      final tile = find.textContaining(BackupScheduleKind.daily.label);
      expect(tile, findsWidgets);
      await tester.ensureVisible(tile.first);
      await tester.pump();
      await tester.tap(tile.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('تحقق').first);
      await tester.pumpAndSettle();
      for (var i = 0; i < 60; i++) {
        await tester.pump();
        if (find.textContaining('التحقق ناجح').evaluate().isNotEmpty ||
            find.byType(SnackBar).evaluate().isNotEmpty) {
          break;
        }
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
      }
      expect(find.textContaining('التحقق ناجح'), findsOneWidget,
          reason: 'BG-1: نسخة سليمة تتحقق سليمة بلا مركز — لا «فشل '
              'تحقق» محفوظ بالفهرس');
      expect(find.text('فشل تحقق'), findsNothing);
    });
  });
}
