import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/follow_ups_screen.dart';
import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/import_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/module_gate.dart';
import 'package:diqqah_app/roles_screen.dart' show moduleLabelOf;

import 'test_guard.dart';

/// عدّاد فتح الطرق — يُحَقن بمراقب المتصفح (HM-2: المنع لا يفتح
/// طريقاً أصلاً، لا أن يفتح شاشة فارغة).
class _PushCounter extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

/// س384 — الدفعة الآلية للصلاحيات 1/4 (الأبواب الخلفية)، بأمر المالك
/// «ابدأ بتنفيذ الدفعة الأولى»: HM-1 وHM-2 وFU-A وIP-5.
///
/// - **HM-1 (بقية اختباره — إصلاحه منجز بس321/ن-03)**: السقوط المغلق
///   للرئيسية عند فشل قراءة الجلسة. اختبار «مستخدم بلا دور» قائم
///   بس321؛ ما يُغلق هنا شطرُ الاستثناء (قاعدة تُرمي لحظة الدخول —
///   إسقاط جدول الأدوار) وحرس بنيوي يمنع عودة السقوط المفتوح
///   (`RolePermissions.all` عند الفشل) أبداً.
/// - **HM-2 (حرس فتح الوحدات)**: الصلاحية كانت تُفرض على بلاطة
///   الرئيسية وحدها وكل فتح جانبي يمر بلا فحص. المنجز: حرسٌ يقرأ
///   صلاحية الجلسة الحية لحظة الفتح — من يملك الوحدة يمر، ومن لا
///   يملكها يُمنع برسالة تسمّي وحدته (إظهار الواقع F-016)، والجلسة
///   الخالية تمر (عرف س332 — الجهاز الواحد).
/// - **FU-A (متابعات بلا أبواب خلفية)**: كانت أزرار المتابعات تفتح
///   الفترات والدفتر والأصناف والذمم والإعدادات والاستيراد مباشرة
///   فيصل دورُ المتابعات وحدها إلى ما لا يملك. صار كل فتح ببوابة
///   وحدة وجهته.
/// - **IP-5 (الاستيراد بيد المدير)**: الشاشة ذاتها صارت تفحص الجلسة
///   (D-208/س140: استيراد البيانات للمدير حصراً في v1) فمن أي طريق
///   وصل غيرُ المدير واجه البابَ نفسه بلسان صادق.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester, {int frames = 12}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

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

  /// مستخدم بدور نمطي مزروع (بائع/محاسب...) — عرف s366.
  Future<int> userWithSeededRole(DiqqahDatabase db, String roleName) async {
    await seedManager(db);
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = '$roleName'")
            .getSingle())
        .data['id'] as int;
    final userId =
        await db.createUser(name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  /// مستخدم بدور مخصص بصيغة صلاحياته كما تُخزَّن — عرف s366.
  Future<int> userWithCustomRole(
      DiqqahDatabase db, String permissions) async {
    await seedManager(db);
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('دور الاختبار', '$permissions', 'r-s384', 0, 0, 0)");
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = 'دور الاختبار'")
            .getSingle())
        .data['id'] as int;
    final userId =
        await db.createUser(name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  Widget homeHarness(DiqqahDatabase db) => MaterialApp(
        home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
      );

  Widget gateHarness(DiqqahDatabase db, _PushCounter counter) => MaterialApp(
        navigatorObservers: [counter],
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Column(
              children: [
                TextButton(
                  key: const ValueKey('go-module'),
                  onPressed: () => pushGatedModuleScreen(ctx,
                      db: db,
                      moduleKey: 'ledger',
                      builder: (_) =>
                          const Scaffold(body: Text('MODULE-TARGET'))),
                  child: const Text('go-module'),
                ),
                TextButton(
                  key: const ValueKey('go-manager'),
                  onPressed: () => pushManagerOnlyScreen(ctx,
                      db: db,
                      builder: (_) =>
                          const Scaffold(body: Text('MANAGER-TARGET'))),
                  child: const Text('go-manager'),
                ),
              ],
            ),
          ),
        ),
      );

  FollowUpsSnapshot followUpsSnapshotOf(List<FollowUpEntry> entries) =>
      FollowUpsSnapshot(const FollowUpsInput(), entries);

  Widget followUpsHarness(
          DiqqahDatabase db, _PushCounter counter, FollowUpsSnapshot snapshot) =>
      MaterialApp(
        navigatorObservers: [counter],
        home: FollowUpsScreen(
          db: db,
          loadOverride: () async => snapshot,
        ),
      );

  testWidgets('س384 HM-1أ: قاعدة تُرمي لحظة الدخول (جدول الأدوار ساقط) — '
      'الرئيسية مغلقة كاملة واللافتة حاضرة لا بلاطات المدير', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await seedManager(db);
    final userId = await db.createUser(
        name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(
        userId,
        (await db.customSelect("SELECT id FROM roles WHERE name = 'مدير'")
                .getSingle())
            .data['id'] as int);
    await db.setCurrentUserId(userId);
    expect(managerId, isPositive);
    // عطل عابر لحظة الدخول: جدول الأدوار ذاته يختفي — قراءة الدور ترمي.
    // (فحص الروابط يمنع الإسقاط المباشر فَيُطفأ لحظة الإعداد حصراً —
    // القاعدة اختبارية تُرمى بعد الجملة ولا تُكتب بعدها.)
    await db.customStatement('PRAGMA foreign_keys = OFF');
    await db.customStatement('DROP TABLE roles');

    await tester.pumpWidget(homeHarness(db));
    await settle(tester);

    expect(find.text(S.homeSessionLoadFailed), findsOneWidget,
        reason: 'لافتة السقوط المغلق حاضرة (ن-03 شطر الاستثناء)');
    expect(find.text(S.homeSettingsNav), findsNothing,
        reason: 'لا بلاطة إعدادات لمن تعذرت قراءة دوره');
    expect(find.text(S.homeReportsNav), findsNothing,
        reason: 'لا بلاطة تقارير');
    // س398 (الدمج): البلاطة الموحدة — لحامل أي المفتاحين اسمها الموحد.
    expect(find.text(S.rolesUsersMergedTitle), findsNothing,
        reason: 'لا بلاطة مستخدمين وصلاحيات');
  });

  test('س384 HM-1ب: الحرس البنيوي — السقوط المفتوح لا يعود لرئيسية '
      '(لا RolePermissions.all عند الفشل أبداً)', () {
    final src = File('${repoRoot().path}/packages/app/lib/home_screen.dart')
        .readAsStringSync();
    expect(
        RegExp(r'_permissions\s*=\s*(const\s+)?RolePermissions\.all')
            .hasMatch(src),
        isFalse,
        reason: 'الفشل يغلق (سلسلة فارغة) ولا يفتح كل شيء — HM-1');
    expect(src.contains('_permissions = broken'), isTrue,
        reason: 'الزوج المكسور يسقط إلى بلا صلاحيات — عقد ن-03 باق');
  });

  testWidgets('س384 HM-2أ: من لا يملك الوحدة يُمنع برسالة تسمّيها '
      'ولا يُفتح طريق أصلاً (مثال المراجعة: دور بلا دفتر)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await userWithCustomRole(db, 'parties');
    final counter = _PushCounter();

    await tester.pumpWidget(gateHarness(db, counter));
    final base = counter.pushes; // طريق الشاشة الأساسية يُحتسب عند البدء
    await tester.tap(find.byKey(const ValueKey('go-module')));
    await tester.pump(const Duration(milliseconds: 400));

    expect(
        find.text(S.moduleGateDenied(moduleLabelOf('ledger'))),
        findsOneWidget,
        reason: 'رسالة المنع تسمّي وحدة الدفتر (إظهار الواقع F-016)');
    expect(find.text('MODULE-TARGET'), findsNothing,
        reason: 'لم يُفتح شيء أصلاً');
    expect(counter.pushes, base,
        reason: 'لا دفع طريق خلف البوابة — الطريق الأول للشاشة الأساسية فقط');
  });

  testWidgets('س384 HM-2ب: من يملك الوحدة يمر (المحاسب يفتح الدفتر) '
      '— لا كسر للمسار السليم', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await userWithSeededRole(db, 'محاسب');
    final counter = _PushCounter();

    await tester.pumpWidget(gateHarness(db, counter));
    final base = counter.pushes;
    await tester.tap(find.byKey(const ValueKey('go-module')));
    await settle(tester);

    expect(find.text('MODULE-TARGET'), findsOneWidget,
        reason: 'صاحب الوحدة يفتح شاشتها');
    expect(counter.pushes, base + 1);
  });

  testWidgets('س384 HM-2ج: الجلسة الخالية تمر — عرف الجهاز الواحد (س332)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final counter = _PushCounter();

    await tester.pumpWidget(gateHarness(db, counter));
    final base = counter.pushes;
    await tester.tap(find.byKey(const ValueKey('go-module')));
    await settle(tester);

    expect(find.text('MODULE-TARGET'), findsOneWidget,
        reason: 'بلا مستخدمين لا أبواب — العرف القائم');
    expect(counter.pushes, base + 1);
  });

  testWidgets('س384 HM-2د: شاشة المدير حصراً — من دون النجمة يُمنع '
      'برسالة المدير ولا يُفتح طريق (بوابة الاستيراد D-208)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await userWithCustomRole(db, 'parties,invoices');
    final counter = _PushCounter();

    await tester.pumpWidget(gateHarness(db, counter));
    final base = counter.pushes;
    await tester.tap(find.byKey(const ValueKey('go-manager')));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(S.importManagerOnly), findsOneWidget,
        reason: 'رسالة المدير حصراً حاضرة');
    expect(find.text('MANAGER-TARGET'), findsNothing);
    expect(counter.pushes, base);
  });

  testWidgets('س384 HM-2هـ: المدير يفتح شاشة المدير حصراً بلا حاجز',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedManager(db);
    final counter = _PushCounter();

    await tester.pumpWidget(gateHarness(db, counter));
    final base = counter.pushes;
    await tester.tap(find.byKey(const ValueKey('go-manager')));
    await settle(tester);

    expect(find.text('MANAGER-TARGET'), findsOneWidget);
    expect(counter.pushes, base + 1);
  });

  testWidgets('س384 FU-A: دور المتابعات وحدها — كل الأوجه الجانبية '
      'ممنوعة برسائل تسمّي وحدتها ولا يُفتح طريق (الدفتر والأصناف '
      'والإعدادات وزر تاريخ السنة)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await userWithCustomRole(db, 'followups');
    final counter = _PushCounter();
    final snapshot = followUpsSnapshotOf(const [
      FollowUpEntry(
          id: 'opening_reclassify',
          severity: FollowUpSeverity.attention,
          title: 'افتتاحي غير موزع',
          description: 'وصف',
          actionLabel: 'افتح-الدفتر'),
      FollowUpEntry(
          id: 'daily_below_minimum',
          severity: FollowUpSeverity.urgent,
          title: 'تحت الحد',
          description: 'وصف',
          actionLabel: 'افتح-الأصناف'),
      FollowUpEntry(
          id: 'rollback_window_open',
          severity: FollowUpSeverity.urgent,
          title: 'نافذة التراجع',
          description: 'وصف',
          actionLabel: 'افتح-الإعدادات'),
      FollowUpEntry(
          id: 'fiscal_year_start',
          severity: FollowUpSeverity.attention,
          title: 'بداية السنة',
          description: 'وصف',
          actionLabel: 'أقر-التاريخ'),
    ]);

    await tester.pumpWidget(followUpsHarness(db, counter, snapshot));
    await settle(tester);
    final base = counter.pushes; // طريق الشاشة الأساسية عند البدء

    void hideSnackBar() => tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();

    // الدفتر — بوابة ledger.
    await tester.tap(find.text('افتح-الدفتر'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(S.moduleGateDenied(moduleLabelOf('ledger'))),
        findsOneWidget,
        reason: 'الدور لا يملك الدفتر');
    hideSnackBar();
    await tester.pump(const Duration(milliseconds: 200));

    // الأصناف — بوابة items.
    await tester.tap(find.text('افتح-الأصناف'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(S.moduleGateDenied(moduleLabelOf('items'))),
        findsOneWidget,
        reason: 'الدور لا يملك الأصناف');
    hideSnackBar();
    await tester.pump(const Duration(milliseconds: 200));

    // الإعدادات (نسخ/استعادة من طريق المتابعات) — بوابة settings.
    await tester.tap(find.text('افتح-الإعدادات'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(S.moduleGateDenied(moduleLabelOf('settings'))),
        findsOneWidget,
        reason: 'الدور لا يملك الإعدادات');
    hideSnackBar();
    await tester.pump(const Duration(milliseconds: 200));

    // زر «تعديل تاريخ السنة» بمدخل السنة المالية — بوابته الفترات
    // (وحدة استضافتها التقارير حتى يحسم المالك بابه المستقل PE-1).
    // المدخل رابع القائمة فزرّه تحت الطية — التمرير قبل اللمس (عرف
    // س-81) ثم النقرة.
    await tester.scrollUntilVisible(
        find.text(S.followupsEditDateHint), 200);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text(S.followupsEditDateHint));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(S.moduleGateDenied(moduleLabelOf('reports'))),
        findsOneWidget,
        reason: 'الفترات بابها التقارير — والدور لا يملكها');

    expect(counter.pushes, base,
        reason: 'لا وجهة فُتحت خلف ظهر الصلاحيات — FU-A مغلقة كاملة');
  });

  testWidgets('س384 FU-A (الوجه المأذون): دور يملك الأصناف يفتحها من '
      'المتابعات — المسار السليم لا يُكسر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await userWithCustomRole(db, 'followups,items');
    final counter = _PushCounter();
    final snapshot = followUpsSnapshotOf(const [
      FollowUpEntry(
          id: 'daily_below_minimum',
          severity: FollowUpSeverity.urgent,
          title: 'تحت الحد',
          description: 'وصف',
          actionLabel: 'افتح-الأصناف'),
    ]);

    await tester.pumpWidget(followUpsHarness(db, counter, snapshot));
    await settle(tester);
    final base = counter.pushes; // طريق الشاشة الأساسية عند البدء
    await tester.tap(find.text('افتح-الأصناف'));
    await settle(tester);

    expect(counter.pushes, base + 1,
        reason: 'صاحب وحدة الأصناف يصل لشاشتها من المتابعات');
    expect(find.text(S.moduleGateDenied(moduleLabelOf('items'))), findsNothing,
        reason: 'لا رسالة منع للمأذون');
  });

  testWidgets('س384 IP-5أ: غير المدير يفتح شاشة الاستيراد من أي طريق — '
      'باب مغلق بلسان صادق لا استيراد وراء الباب', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await userWithSeededRole(db, 'بائع');

    await tester.pumpWidget(
        MaterialApp(home: ImportScreen(db: db)));
    await settle(tester);

    expect(find.text(S.importDeniedBody), findsOneWidget,
        reason: 'لسان المنع الصادق حاضر (IP-5)');
    expect(find.text(S.importIntro), findsNothing,
        reason: 'لا متن استيراد خلف الباب المغلق');
  });

  testWidgets('س384 IP-5ب: المدير يفتح الاستيراد كالمعتاد — لا كسر',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedManager(db);

    await tester.pumpWidget(
        MaterialApp(home: ImportScreen(db: db)));
    await settle(tester);

    expect(find.text(S.importIntro), findsOneWidget,
        reason: 'مت الاستيراد قائم للمدير');
    expect(find.text(S.importDeniedBody), findsNothing);
  });

  testWidgets('س384 IP-5ج: الجلسة الخالية تمر للاستيراد — عرف الجهاز '
      'الواحد (س332)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(
        MaterialApp(home: ImportScreen(db: db)));
    await settle(tester);

    expect(find.text(S.importIntro), findsOneWidget,
        reason: 'بلا مستخدمين لا أبواب');
    expect(find.text(S.importDeniedBody), findsNothing);
  });
}
