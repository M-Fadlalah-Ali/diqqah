/// اختبارات س492 (الأداء والتجربة — الدفعة الثانية، بأمر المالك «نفذ
/// np-1 بإضافة حد زمني قصير... ويمكنك دمج أكثر من بند»): مهلة النواة
/// المثبتة (NP-1 — القناة العالقة تفك وتسقط للبديل الخالص)، ولسان
/// الحالة بلغة العرض الجارية (NP-1)، ومخبأ استعلامات التشخيص فلا
/// وميض ولا إعادة استعلام بإعادة البناء (DI-2)، وقناع رموز الانضمام
/// لغير المدير (SW-1)، وصوت فشل إجراء المزامنة برسالة مسمّاة (SW-3)،
/// وبوابة كلمة المرور قبل حذف قفل النسخ (BX-5).
library;

import 'dart:async' show Completer;
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/diagnostics_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/l10n/strings_en.dart' show SEn;
import 'package:diqqah_app/native_pbkdf2.dart';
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

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// معالج القناة المحاكى — يقلّد الجانب الأصيل بالرياضيات الخالصة.
  void mockChannel(Future<Object?>? Function(MethodCall call)? handler) {
    TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(NativePbkdf2Engine.channel, handler);
  }

  tearDown(() {
    mockChannel(null);
    NativePbkdf2Engine.uninstall();
  });

  // ═══════════ NP-1: القناة العالقة لا تعلّق الدخول ═══════════

  testWidgets(
      'س492/NP-1: القناة العالقة بعد التثبيت تفك النواة وتسقط للبديل '
      'الخالص — الدخول لا يعلق', (tester) async {
    // التثبيت بمحاكاة صحيحة (نمط س221).
    mockChannel((call) async {
      final args = call.arguments as Map<Object?, Object?>;
      final password = utf8.decode(base64.decode(args['password'] as String));
      final salt = utf8.decode(base64.decode(args['salt'] as String));
      return base64.encode(PasswordHasher.pbkdf2Bytes(
          utf8.encode(password), utf8.encode(salt),
          args['iterations'] as int, args['dkLen'] as int));
    });
    final installed =
        await tester.runAsync(() => NativePbkdf2Engine.probeAndInstall());
    expect(installed, isTrue, reason: 'التمهيد: تثبيت سليم بمتجه مطابق');

    // ثم قناة تعلّق — بمهلة محقونة قصيرة (عرف saveOverride).
    NativePbkdf2Engine.debugDeriveTimeoutOverride =
        const Duration(milliseconds: 90);
    addTearDown(
        () => NativePbkdf2Engine.debugDeriveTimeoutOverride = null);
    mockChannel((call) => Completer<Object?>().future);

    final salt = PasswordHasher.newSalt();
    final result = await tester.runAsync(
        () => PasswordHasher.hashInBackground('م-س492', salt, iterations: 60));
    expect(result, isNotNull,
        reason: 'NP-1: الدخول اكتمل بالبديل الخالص — لم يعلق أبداً');
    expect(NativePbkdf2Engine.installed, isFalse,
        reason: 'NP-1: النواة فُكّت فلا انتظار ثانٍ لمستخدمٍ بعده');
    expect(PasswordHasher.nativeCore, isNull);
    expect(NativePbkdf2Engine.installNote, contains('علّقت'),
        reason: 'NP-1: لسان الحالة يسمّي ما وقع — لا صمت تشخيصياً');
  });

  testWidgets('س492/NP-1: لسان الحالة يتبع لغة العرض الجارية لا لغة '
      'الإقلاع', (tester) async {
    NativePbkdf2Engine.uninstall();
    S.setLanguage('en');
    addTearDown(() => S.setLanguage('ar'));
    expect(NativePbkdf2Engine.installNote,
        anyOf(equals(SEn.pbkdf2UnattestedForTests), contains('tests')),
        reason: 'NP-1: الحالة تُحلّ لحظة القراءة بلغة العرض — القيمة '
            'الساكنة كانت تتقادم بلغة الإقلاع');
  });

  // ═══════════ DI-2: الاستعلامات المخبأة لا وميض بها ═══════════

  testWidgets(
      'س492/DI-2: إعادة البناء (تبديل المظهر) لا تعيد الاستعلامات ولا '
      'تومض تحميلاً', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.deviceId();

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(brightness: Brightness.dark),
      home: DiagnosticsScreen(db: db),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(S.diagnosticsLogCryptoLoading), findsNothing,
        reason: 'التمهيد: البيانات استقرت بعد أول تحميل');

    // إعادة البناء بإعادة بناء الجذر بمظهر آخر — بلا settle: اللحظة
    // الأولى بعد إعادة البناء كان الوميض يظهر فيها بالمستقبلات
    // الجديدة، فغيابه برهان المخبأ.
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(brightness: Brightness.light),
      home: DiagnosticsScreen(db: db),
    ));
    await tester.pump();
    expect(find.text(S.diagnosticsLogCryptoLoading), findsNothing,
        reason: 'DI-2: المستقبلات مخبأة بinitState — FutureBuilder بنفس '
            'المستقبل يحفظ لقطته فلا وميض تحميل');
  });

  // ═══════════ SW-1: قناع الرموز لغير المدير ═══════════

  testWidgets(
      'س492/SW-1: غير المدير لا يرى نص رموز الانضمام — والمدير يراها',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final userId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(userId);

    final book = JoinCodeBook();
    final record = book.issue(
      issuedByDeviceId: 'D1',
      nowUtc: DateTime.utc(2027, 1, 2, 8),
      issuedByManager: true,
    );
    await db.saveJoinCodeBookText(book.toJson());
    final codeText = formatJoinCode(record.code);

    SyncWorkSnapshot snapshotOf(bool manager) => SyncWorkSnapshot(
          deviceId: 'D1',
          isManager: manager,
          userId: null,
          book: book,
          registry: null,
          archive: const CloudArchiveUiState(),
        );

    // غير المدير: القناع لا النص (مفتاح مميز — الحالة تُنشأ من جديد
    // لكل وجه: initState لا يعاد بpumpWidget لذات النوع).
    await tester.pumpWidget(MaterialApp(
        home: SyncWorkScreen(
            key: const ValueKey('sync_non_manager_view'),
            db: db, loadOverride: () async => snapshotOf(false))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(codeText), findsNothing,
        reason: 'SW-1: الرمز سر انضمام لمرة واحدة — غير المدير لا يراه');
    expect(find.text(S.syncCodeMasked), findsOneWidget);

    // المدير: النص ظاهر كما كان (مفتاح مميز — وجه جديد بلقحة جديدة).
    await tester.pumpWidget(MaterialApp(
        home: SyncWorkScreen(
            key: const ValueKey('sync_manager_view'),
            db: db, loadOverride: () async => snapshotOf(true))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(codeText), findsOneWidget,
        reason: 'SW-1: المدير يرى رموزه كاملة');
  });

  // ═══════════ SW-3: فشل إجراء المزامنة صوت لا صمت ═══════════

  testWidgets(
      'س492/SW-3: رفض المحرك (إبطال جهاز غير مسجل) يصل المستخدم برسالة '
      'مسمّاة — لا استثناء خام بلا أثر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final userId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(userId);
    // سجل القاعدة فارغ — والإبطال سيقرؤه منها فيرمي المحرك المصنف.
    await db.saveDeviceRegistryText(SyncDeviceRegistry().toJson());

    // واللقحة تعرض جهازاً وهمياً (سجل اللقحة غير سجل القاعدة).
    final snapRegistry = SyncDeviceRegistry()
      ..register(deviceId: 'ROGUE-9', atUtc: DateTime.utc(2027, 1, 2, 8));
    final snapshot = SyncWorkSnapshot(
      deviceId: 'D1',
      isManager: true,
      userId: null,
      book: null,
      registry: snapRegistry,
      archive: const CloudArchiveUiState(),
    );

    await tester.pumpWidget(MaterialApp(
        home: SyncWorkScreen(
            db: db, loadOverride: () async => snapshot)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('sync_revoke_ROGUE-9')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
        find.byKey(const ValueKey('sync_revoke_ROGUE-9')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sync_revoke_ROGUE-9')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // حوار السبب: تأكيد بلا سبب يكفي.
    await tester.tap(find.text(S.syncRevokeAction).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('تعذّر إتمام الإجراء'), findsOneWidget,
        reason: 'SW-3: رسالة مسمّاة للمستخدم — لا صمت استثناء خام');
    expect(tester.takeException(), isNull,
        reason: 'SW-3: الاستثناء ملتقط لا يهوي على إطار الاختبار');
  });

  // ═══════════ BX-5: بوابة كلمة المرور قبل حذف القفل ═══════════

  test('س492/BX-5-بنيوي: حذف قفل النسخ يمر بتأكيد كلمة المرور قبل حواره '
      '— عين بوابة عرض رمز الاسترداد (الأخطر يستحقها)', () {
    final src = File('${repoRoot().path}/'
            'packages/app/lib/settings/backup_section.dart')
        .readAsStringSync();
    final at = src.indexOf('Future<void> _clearBackupLock()');
    expect(at, isNonNegative);
    final next = src.indexOf('Future<void> _', at + 10);
    final body = src.substring(at, next == -1 ? src.length : next);
    final gate = body.indexOf('confirmSessionPassword(');
    final dialog = body.indexOf('showDialog<bool>(');
    expect(gate, isNonNegative,
        reason: 'BX-5: بوابة كلمة المرور داخل جسد الحذف');
    expect(dialog, isNonNegative);
    expect(gate, lessThan(dialog),
        reason: 'BX-5: البوابة قبل حوار التأكيد — لا حذف قفل ورمز استرداده '
            'بكلمة مرور لم تُطلب');
  });
}
