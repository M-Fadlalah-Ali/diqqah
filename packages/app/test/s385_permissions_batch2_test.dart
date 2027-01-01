import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/backups_catalog_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/roles_screen.dart'
    show RolesScreen, moduleLabelOf;
import 'package:diqqah_app/session.dart';
import 'package:diqqah_app/settings/backup_section.dart';

import 'test_guard.dart';

/// س385 — الدفعة الآلية للصلاحيات 2/4 (الأدوار والنسخ)، بأمر المالك
/// «تابع إلى تنفيذ الدفعة الثانية»: UR-2 وBX-1 وBG-2 وBX-3.
///
/// - **UR-2 (تصعيد صلاحيات بوحدة الأدوار)**: من يحمل مربع «الأدوار»
///   كان يستطيع تعديل دوره هو إلى النجمة، وإسناد نفسه دور المدير،
///   وتجريد دور المدير من صلاحياته. المنجز: قاعدة «لا يُمَس كامل
///   الصلاحيات بيد ناقصة» تُستدعى الآن في المسارات الثلاثة واجهةً
///   ومحركاً، برسالة تسمّي الواقع (إظهار الواقع F-016)، وعمل الوحدة
///   النظامي لا يُكسر.
/// - **BX-1 (وحدة النسخ تمنح كل شيء)**: الأفعال الحساسة بالقسم
///   (رموز الاسترداد، النسخة غير المشفرة، الاستعادة) كانت خلف بوابة
///   الوحدة وحدها. المنجز: بوابة المدير الموحدة `roleCanManageBackups`
///   (ث-12) على كل فعل حساس، وإعادة إدخال كلمة المرور لعرض رمز
///   الاسترداد.
/// - **BG-2 (التصدير بلا بوابة)**: تصدير النسخ من الكتالوج ومن
///   الإعدادات كان بلا فحص — صار ببوابة المدير ذاتها.
/// - **BX-3 (تنفيذان للاستعادة)**: استعادة الإعدادات صارت تفوّض
///   إلى المسار الموحد `runRestoreFlow` (تأكيد واحد بملخص اسم الملف،
///   إيقاف مركز النسخ وإعادة تدوير اللقطات، إعلان محتوى الصور قبل أي
///   تنفيذ، وأخطاء موحدة) — التنفيذ الثاني زال.
///
/// عرف I/O الملفات (درس الجولة 128): إنشاء القاعدة الملفية بمجموعتها
/// في setUp/tearDown خارج المنطقة الزائفة، وكل عملية ملف حقيقية داخل
/// جسد الاختبار بنافذة runAsync — لا await خارجها.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// جذر المستودع — عرف s221 (الاختبارات تعمل من packages/app).
  Directory repoRoot() {
    var dir = Directory.current;
    for (var i = 0; i < 4; i++) {
      if (File('${dir.path}/worklog.md').existsSync()) return dir;
      dir = dir.parent;
    }
    fail('جذر المستودع غير موجود من ${Directory.current.path}');
  }

  /// مدير وحده بالجلسة — الأرضية لأي بذر أدوار/مستخدمين بعده.
  Future<int> seedManager(DiqqahDatabase db) async {
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    return managerId;
  }

  /// مستخدم بدور مخصص بصيغة صلاحياته كما تُخزَّن — عرف s366/s384.
  Future<int> userWithCustomRole(
      DiqqahDatabase db, String permissions) async {
    await seedManager(db);
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('دور الاختبار', '$permissions', 'r-s385', 0, 0, 0)");
    final roleId = (await db.customSelect(
            "SELECT id FROM roles WHERE name = 'دور الاختبار'")
        .getSingle())
      .data['id'] as int;
    final userId =
        await db.createUser(name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  Future<String> rolePermissionsOf(DiqqahDatabase db, String name) async =>
      (await db
              .customSelect("SELECT permissions FROM roles WHERE name = '$name'")
              .getSingle())
          .data['permissions'] as String;

  Future<int> roleIdOf(DiqqahDatabase db, String name) async => (await db
          .customSelect("SELECT id FROM roles WHERE name = '$name'")
          .getSingle())
      .data['id'] as int;

  Future<void> openRoles(WidgetTester tester, DiqqahDatabase db) async {
    await tester.pumpWidget(MaterialApp(home: RolesScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Widget backupSectionHarness(
          DiqqahDatabase db, String dbPath, SessionInfo? session,
          {void Function()? onRestored}) =>
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BackupSection(
              db: db,
              dbPath: dbPath,
              onRestored: onRestored ?? () {},
              session: session,
            ),
          ),
        ),
      );

  /// ضخّ حتى يظهر المنتظر — نمط widget_test الموثق (درس الجولة 128).
  Future<void> until(WidgetTester tester, Finder target,
      {int rounds = 80}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.pump();
      if (target.evaluate().isNotEmpty) return;
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    fail('لم يظهر المنتظر خلال المهلة');
  }

  Future<void> openCatalog(WidgetTester tester, DiqqahDatabase db,
      String dbPath) async {
    await tester.pumpWidget(MaterialApp(
        home: BackupsCatalogScreen(
            db: db, dbPath: dbPath, onRestored: () {})));
    for (var i = 0; i < 60; i++) {
      await tester.pump();
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  // ═════════════════ UR-2 — واجهة الأدوار (قاعدة ذاكرة) ═════════════════

  testWidgets('س385 UR-2-و1: صاحب وحدة الأدوار يحفظ تعديل دوره هو — '
      'يُمنع برسالة تسمّي الواقع والدور لا يتغير', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(() async {
      try {
        await db.close();
      } catch (_) {}
    });
    await userWithCustomRole(db, 'roles');

    await openRoles(tester, db);
    // دور الاختبار سابع القائمة — تحت الطية فلا يُبنى أصلاً: تمرير
    // حتى يظهر قبل أي لمس (عرف س-81).
    await tester.scrollUntilVisible(find.text('دور الاختبار'), 200);
    await tester.pump(const Duration(milliseconds: 200));
    final ownCard = find
        .ancestor(of: find.text('دور الاختبار'), matching: find.byType(Card))
        .first;
    await tester.tap(find
        .descendant(
            of: ownCard, matching: find.byTooltip(S.rolesEditPermissions))
        .first);
    await tester.pumpAndSettle();

    // حفظ بلا أي تغيير: اليد الناقصة لا تلمس دورها أصلاً.
    await tester.tap(find.text(S.rolesSavePermissions));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('حرس المجال'), findsOneWidget,
        reason: 'رسالة المنع تسمّي الباب (إظهار الواقع F-016)');
    expect(await rolePermissionsOf(db, 'دور الاختبار'), 'roles',
        reason: 'الدور لم يتغير — دورك ليس ذراعك');
  });

  testWidgets('س385 UR-2-و2: صاحب وحدة الأدوار يحفظ تعديل دور المدير — '
      'يُمنع والنجمة باقية', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(() async {
      try {
        await db.close();
      } catch (_) {}
    });
    await userWithCustomRole(db, 'roles');

    await openRoles(tester, db);
    final managerCard = find
        .ancestor(of: find.text('مدير'), matching: find.byType(Card))
        .first;
    await tester.tap(find
        .descendant(
            of: managerCard, matching: find.byTooltip(S.rolesEditPermissions))
        .first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.rolesSavePermissions));
    await tester.pump(const Duration(milliseconds: 400));
    // س486 (UR-3): بلوغ النجمة قرار صريح — فتأكيدها واجب العبور قبل
    // حرس المجال (سند تحديث اختبار مجمد: المعنى باقٍ والحاجز الجديد
    // بجولة س486).
    expect(find.text(S.rolesStarConfirmTitle), findsOneWidget,
        reason: 'حفظ دور النجمة يسأل أولاً — لا نجمة صامتة');
    await tester.tap(find.text(S.rolesStarConfirmAction));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('حرس المجال'), findsOneWidget,
        reason: 'المساس بدور قائم على النجمة بيد كامل الوحدات حصراً');
    expect(await rolePermissionsOf(db, 'مدير'), '*',
        reason: 'الإدارة لا تُقفل بيد ناقصة (شطر ج من UR-2)');
  });

  testWidgets('س385 UR-2-و3: المدير يعدّل دوراً فينجز — المسار السليم '
      'لا يُكسر (البائع يُمنح العملات)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(() async {
      try {
        await db.close();
      } catch (_) {}
    });
    await seedManager(db);

    await openRoles(tester, db);
    final sellerCard = find
        .ancestor(of: find.text('بائع'), matching: find.byType(Card))
        .first;
    await tester.tap(find
        .descendant(
            of: sellerCard, matching: find.byTooltip(S.rolesEditPermissions))
        .first);
    await tester.pumpAndSettle();

    // البائع لا يملك الأصناف افتراضاً — إذن النقر يمنحها لا يسلبها،
    // وموضعها بأعلى الحوار فلا تمرير.
    await tester.tap(find.text(moduleLabelOf('items')).first);
    await tester.pump();
    await tester.tap(find.text(S.rolesSavePermissions));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('حرس المجال'), findsNothing,
        reason: 'المدير الكامل لا يُمنع');
    expect(
        (await rolePermissionsOf(db, 'بائع')).split(',').contains('items'),
        isTrue,
        reason: 'التعديل نُفِّذ فعلاً');
  });

  testWidgets('س385 UR-2-و4: صاحب وحدة الأدوار يسند نفسه دور المدير — '
      'يُمنع ودوره باقٍ', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(() async {
      try {
        await db.close();
      } catch (_) {}
    });
    final actorId = await userWithCustomRole(db, 'roles');

    await openRoles(tester, db);
    // المستخدمون أسفل الأدوار الستة — س397: بطاقة إرشاد القسم صارت
    // فوق صفوفه بالشاشة الموحدة فتُمرَّر إليه بالوصول لا بالسحب الثابت
    // (عرف س-81 — والمعنى واحد: الصف يُبنى قبل اللمس).
    await tester.scrollUntilVisible(
      find.text('مختبر'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    final userCard = find
        .ancestor(of: find.text('مختبر'), matching: find.byType(Card))
        .first;
    await tester.tap(find
        .descendant(of: userCard, matching: find.byTooltip(S.rolesChangeRole))
        .first);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('مدير').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.rolesAssignAction));
    await tester.pump(const Duration(milliseconds: 400));
    // س486 (UR-4): تغيير الدور بتأكيد يسمّي الدورين — فالتأكيد واجب
    // العبور قبل حرس المجال (سند تحديث اختبار مجمد بالمعنى ذاته).
    expect(find.text(S.rolesChangeConfirmTitle), findsOneWidget,
        reason: 'إسناد الدور يسأل أولاً — أثره فوري');
    await tester.tap(find.text(S.rolesAssignAction).last);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('حرس المجال'), findsOneWidget,
        reason: 'إسناد النجمة (أو دورك أنت) بيد كاملة حصراً');
    final stored = await db.customSelect(
        "SELECT role_id FROM app_users WHERE id = $actorId").getSingle();
    expect(stored.data['role_id'], isNot(await roleIdOf(db, 'مدير')),
        reason: 'لم يُسند دور المدير — شطر ب من UR-2');
  });

  // ═══════════ BX-1/BX-3/BG-2 — قاعدة ملفية (عرف الجولة 128) ═══════════

  group('س385 — نسخ واستعادة (قاعدة ملفية)', () {
    late Directory tempDir;
    late DiqqahDatabase db;
    late String dbPath;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('diqqah_s385_t_');
      dbPath = p.join(tempDir.path, 'diqqah.db');
      db = DiqqahDatabase.fileSyncClose(
          filePath: dbPath,
          passwordUpgradeIterations: PasswordHasher.legacyIterations);
    });

    tearDown(() async {
      try {
        await db.close();
      } catch (_) {}
      // س496: حذف بمحاولات — ويندوز يمسك القاعدة المغلقة حديثاً لحظة.
      await deleteTempDirWithRetry(tempDir);
    });

    testWidgets('س385 BX-1-و1: دور بوحدة النسخ يستعيد من الإعدادات — '
        'يُمنع ولا حوار استعادة يُفتح أصلاً', (tester) async {
      await userWithCustomRole(db, 'backup');
      final session = await loadSession(db);

      await tester.pumpWidget(backupSectionHarness(db, dbPath, session));
      await until(tester, find.text(S.restoreEllipsis));
      // القسم أطول من الشاشة — إظهار الهدف قبل اللمس وإلا ضاعت النقرة.
      await tester.ensureVisible(find.text(S.restoreEllipsis));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(
          find.widgetWithText(TextField, S.backupFilePathLabel), 'x.dqk');
      await tester.tap(find.text(S.restoreEllipsis));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.textContaining('حرس المجال'), findsOneWidget,
          reason: 'الاستعادة بيد المدير حصراً (بوابة ث-12 الموحدة)');
      expect(find.text(S.restoreBackupTitle), findsNothing,
          reason: 'حوار الاستعادة القديم لم يُفتح — المنع قبل أي حوار');
      expect(find.text(S.restoreConfirmTitle), findsNothing,
          reason: 'ولا حوار المسار الموحد فُتح خلف باب مقفول');
    });

    testWidgets('س385 BX-1-و2: دور بوحدة النسخ يفك التشفير لنسخة مجردة — '
        'يُمنع ولا تحذير يُفتح', (tester) async {
      await userWithCustomRole(db, 'backup');
      final session = await loadSession(db);

      await tester.pumpWidget(backupSectionHarness(db, dbPath, session));
      await until(tester, find.text(S.createBackupAction));
      await tester.ensureVisible(
          find.widgetWithText(CheckboxListTile, S.programKeyEncryption).first);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(
          find.widgetWithText(CheckboxListTile, S.programKeyEncryption).first);
      await tester.pump();
      await tester.ensureVisible(find.text(S.createBackupAction));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text(S.createBackupAction));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.textContaining('حرس المجال'), findsOneWidget,
          reason: 'النسخة غير المشفرة للمدير حصراً (BX-1)');
      expect(find.text(S.unencryptedBackup), findsNothing,
          reason: 'تحذير النسخة المجردة لم يُفتح — المنع قبله');
    });

    testWidgets('س385 BX-1-كلمة-أ: كلمة خاطئة — لا تأكيد ورسالة صادقة',
        (tester) async {
      // مدير بكلمة حقيقية بعقد الإرث السريع (نمط restore_gate_rollback).
      const password = 'gate-385';
      final hasher =
          PasswordHasher(iterations: PasswordHasher.legacyIterations);
      final salt = PasswordHasher.newSalt();
      final stored = '$salt:${hasher.hash(password, salt)}';
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: stored);
      await db.setCurrentUserId(managerId);
      final session = await loadSession(db);
      expect(session, isNotNull);

      var confirmed = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () async {
                confirmed = await confirmSessionPassword(ctx,
                    db: db, session: session!);
              },
              child: const Text('confirm-entry'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('confirm-entry'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'wrong-pass');
      await tester.tap(find.text(S.okAction));
      // س219: التحقق بعزل الخلفية — استطلاع بنوافذ واقعية حتى رسالة
      // الرد الصادقة (نمط س217 الموثق — لا pumpAndSettle).
      var replied = false;
      for (var i = 0; i < 60 && !replied; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
        replied =
            find.textContaining('غير مطابقة').evaluate().isNotEmpty;
      }

      expect(confirmed, isFalse, reason: 'الكلمة الخاطئة لا تؤكد');
      expect(replied, isTrue,
          reason: 'رسالة الرد الصادقة على الكلمة الخاطئة');
      // مؤقت فك المتحكم (400ms) — دفع الساعة أمامه فلا مؤقت معلق بالنهاية.
      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets('س385 BX-1-كلمة-ب: الكلمة الصحيحة — التأكيد يمر',
        (tester) async {
      const password = 'gate-385';
      final hasher =
          PasswordHasher(iterations: PasswordHasher.legacyIterations);
      final salt = PasswordHasher.newSalt();
      final stored = '$salt:${hasher.hash(password, salt)}';
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: stored);
      await db.setCurrentUserId(managerId);
      final session = await loadSession(db);
      expect(session, isNotNull);

      var confirmed = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () async {
                confirmed = await confirmSessionPassword(ctx,
                    db: db, session: session!);
              },
              child: const Text('confirm-entry'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('confirm-entry'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), password);
      await tester.tap(find.text(S.okAction));
      // س219: التحقق بعزل الخلفية — استطلاع بنوافذ واقعية (نمط س217).
      for (var i = 0; i < 60 && !confirmed; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }

      expect(confirmed, isTrue, reason: 'الكلمة الصحيحة تفتح العرض');
      // مؤقت فك المتحكم (400ms) — دفع الساعة أمامه فلا مؤقت معلق بالنهاية.
      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets('س385 BX-3-و: المدير يستعيد من الإعدادات بمسار الكتالوج '
        'الموحد — حوار واحد بملخص اسم الملف ثم إعلان الصور ثم الإتمام',
        (tester) async {
      await seedManager(db);
      final session = await loadSession(db);
      final target = p.join(tempDir.path, 'b385.dqk');
      await tester.runAsync(() async {
        await backupTo(db, target);
      });

      var restoredCalled = false;
      await tester.pumpWidget(backupSectionHarness(db, dbPath, session,
          onRestored: () => restoredCalled = true));
      await until(tester, find.text(S.restoreEllipsis));
      await tester.ensureVisible(find.text(S.restoreEllipsis));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(
          find.widgetWithText(TextField, S.backupFilePathLabel), target);
      await tester.tap(find.text(S.restoreEllipsis));

      // المسار الموحد: حوار واحد عنوانه للملف باسمه (الملخص).
      await until(tester, find.text(S.restoreConfirmTitle));
      expect(find.text(S.restoreBackupTitle), findsNothing,
          reason: 'حوارا التأكيد القديمان بلا ملخص زالا (BX-3)');
      expect(
          find.descendant(
              of: find.byType(AlertDialog),
              matching: find.textContaining('b385.dqk')),
          findsOneWidget,
          reason: 'الملخص باسم الملف حاضر بحوار المسار الموحد');

      await tester.tap(find.text(S.restoreAction));
      // إعلان محتوى النسخة بالصور قبل أي تنفيذ — لا فجوة صامتة (س-130).
      await until(tester, find.text(S.backupContentTitle));
      expect(find.text(S.restoreNoImages), findsOneWidget);

      await tester.tap(find.text(S.continueAction));
      await until(tester, find.text(S.restoreDone));

      // حوار الإتمام يُقفل بزر متابعة — وبعده يستدعي المسار onRestored.
      await tester.tap(find.text(S.storageProceed));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(restoredCalled, isTrue,
          reason: 'الإتمام استدعى onRestored — القاعدة استُبدلت');
    });

    testWidgets('س385 BG-2-و1: دور بوحدة النسخ يصدّر من الكتالوج — '
        'يُمنع برسالة المدير ولا مشاركة تُحاول', (tester) async {
      await userWithCustomRole(db, 'backup');
      final tag = backupDeviceTag(await db.deviceId());
      final hourlyName = scheduledBackupFileName(
          kind: BackupScheduleKind.hourly,
          deviceTag: tag,
          atUtc: DateTime.utc(2026, 12, 23, 9));
      await tester.runAsync(() async {
        final store = await GfsBackupStore.open(
          backupsDir: Directory(p.join(tempDir.path, 'backups')),
          dbDir: tempDir,
          deviceIdFull: await db.deviceId(),
          schemaVersion: DiqqahDatabase.schemaVersionValue,
          appVersion: 'test',
        );
        await store.createScheduled(db, BackupScheduleKind.hourly,
            atUtc: DateTime.utc(2026, 12, 23, 9));
      });

      await openCatalog(tester, db, dbPath);
      await tester.tap(find.textContaining(hourlyName).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.backupsExportAction));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.textContaining('حرس المجال'), findsOneWidget,
          reason: 'تصدير النسخ للمدير حصراً (BG-2)');
      expect(find.textContaining('تعذر إخراج النسخة'), findsNothing,
          reason: 'لا محاولة مشاركة خلف الباب المقفول');
      await tester.pumpAndSettle();
    });

    testWidgets('س385 BG-2-و2: المدير يصدّر من الكتالوج — البوابة تمر '
        'والمشاركة تُحاول (تفشل ببيئة الاختبار برسالة التصدير لا المنع)',
        (tester) async {
      await seedManager(db);
      final tag = backupDeviceTag(await db.deviceId());
      final hourlyName = scheduledBackupFileName(
          kind: BackupScheduleKind.hourly,
          deviceTag: tag,
          atUtc: DateTime.utc(2026, 12, 23, 10));
      await tester.runAsync(() async {
        final store = await GfsBackupStore.open(
          backupsDir: Directory(p.join(tempDir.path, 'backups')),
          dbDir: tempDir,
          deviceIdFull: await db.deviceId(),
          schemaVersion: DiqqahDatabase.schemaVersionValue,
          appVersion: 'test',
        );
        await store.createScheduled(db, BackupScheduleKind.hourly,
            atUtc: DateTime.utc(2026, 12, 23, 10));
      });

      await openCatalog(tester, db, dbPath);
      await tester.tap(find.textContaining(hourlyName).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.backupsExportAction));
      await until(tester, find.textContaining('تعذر إخراج النسخة'),
          rounds: 40);

      expect(find.textContaining('تعذر إخراج النسخة'), findsOneWidget,
          reason: 'المشاركة حُوصلت وفشلت ببيئة الاختبار — البوابة مرّت');
      expect(find.textContaining('حرس المجال'), findsNothing,
          reason: 'لا منع للمدير');
      await tester.pumpAndSettle();
    });
  });

  // ═════════════════ البنيويان (فحص مصدر — نمط HM-1ب) ═════════════════

  test('س385 BX-1-بنيوي: رموز الاسترداد وقفل النسخ والتصدير — كلها خلف '
      'بوابة المدير (roleCanManageBackups) قبل أي قراءة سر', () {
    final src = File(
            '${repoRoot().path}/packages/app/lib/settings/backup_section.dart')
        .readAsStringSync();

    for (final signature in [
      'Future<void> _viewRecoveryCode()',
      'Future<void> _viewVaultRecoveryCode()',
      'Future<void> _clearBackupLock()',
      'Future<void> _exportBackup(',
    ]) {
      final at = src.indexOf(signature);
      expect(at, isNonNegative, reason: 'الدالة موجودة: $signature');
      final next = src.indexOf('Future<void> _', at + signature.length);
      final body = src.substring(at, next == -1 ? src.length : next);
      expect(body.contains('roleCanManageBackups'), isTrue,
          reason: 'بوابة المدير داخل جسد $signature — لا سر بلا نجمة');
    }
    expect(src.contains('confirmSessionPassword'), isTrue,
        reason: 'إعادة إدخال كلمة المرور لعرض رمز الاسترداد (علاج BX-1)');
  });

  test('س385 BX-3-بنيوي: مسار واحد للاستعادة — الإعدادات تفوّض إلى '
      'runRestoreFlow ولا تنفيذ applyRestore ثانٍ فيها', () {
    final sectionSrc = File(
            '${repoRoot().path}/packages/app/lib/settings/backup_section.dart')
        .readAsStringSync();
    final gateSrc = File(
            '${repoRoot().path}/packages/app/lib/restore_gate_screen.dart')
        .readAsStringSync();

    expect(sectionSrc.contains('runRestoreFlow('), isTrue,
        reason: 'استعادة الإعدادات تفوّض إلى المسار الموحد');
    expect(sectionSrc.contains('applyRestore('), isFalse,
        reason: 'التنفيذ الثاني (تطبيق الاستعادة داخل القسم) زال');
    expect(gateSrc.contains('S.backupContentTitle'), isTrue,
        reason: 'إعلان محتوى الصور صار بالمسار الموحد قبل أي تنفيذ (س-130)');
  });
}
