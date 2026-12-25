import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/main.dart';
import 'package:diqqah_app/roles_screen.dart';
import 'package:diqqah_app/settings_screen.dart';
import 'package:diqqah_app/sync_work_screen.dart';
import 'package:diqqah_app/unit_groups_screen.dart';

import 'boot_gate.dart';
import 'settings_sheets_helper.dart';
import 'test_guard.dart';

/// اختبارات س398 (بأمر المالك «أوافق على دمج البلاطتين» و«انتقل إلى
/// تنفيذ أ-3 المعدَّلة»): الدفعة الثالثة من الثلاث عشرة — دمج بلاطتي
/// المستخدمين والصلاحيات بلاطةً واحدة «المستخدمون والصلاحيات» بالإدارة
/// والنظام، وسحب بلاطتي الوحدات والمزامنة حصراً من الرئيسية (أ-3
/// المعدَّلة بس395 «أوافق على تعديل أ-3» — الوحدات ضمن الأصناف
/// والمزامنة ضمن الإعدادات — بصلاحياتها القائمة لا مساس — وبلاطة
/// «العملات وأسعار الصرف» باقية بقسم المالية والمحاسبة بالنقطة ١).
///
/// مدخلا الوحدات والمزامنة قائمان قبل الدفعة (الأصناف شريطه بمجموعات
/// التعبئة بس27/D-026 والإعدادات بطاقة العمل الجماعي بس175/د6) فتُشهد
/// لهما هنا — والسحب أحمر أولاً (البلاطات القائمة تُعدّ وتُنكر أسماؤها).
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم — نمط القاعدة
/// inMemorySyncClose حصراً وضخّات محدودة (درس س22..س26) والتنقل
/// الحتمي س191.
void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار (درس الجولات الموثق).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// الضخّات الموحدة بعد كل فعل (لا pumpAndSettle بعد فتح الشاشات).
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('س398 دمج البلاطتين وسحب الوحدات والمزامنة (أ-3 المعدَّلة)', () {
    testWidgets('البلاطة الموحدة بالإدارة والنظام والبلاطتان سقطتا — سبع عشرة',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      // دمج البلاطتين بأمر المالك: بلاطة واحدة «المستخدمون والصلاحيات»
      // بالإدارة والنظام — فلا بلاطة «المستخدمون» وحدها ولا «الصلاحيات»
      // وحدها.
      expect(find.text('المستخدمون والصلاحيات'), findsOneWidget,
          reason: 'البلاطة الموحدة بأمر المالك «أوافق على دمج البلاطتين»');
      expect(find.text('المستخدمون'), findsNothing,
          reason: 'سقطت بلاطة المستخدمين بالدمج');
      expect(find.text('الصلاحيات'), findsNothing,
          reason: 'سقطت بلاطة الصلاحيات بالدمج');

      // أ-3 المعدَّلة: بلاطتا الوحدات والمزامنة سقطتا من الرئيسية —
      // مدخلاهما قائمان (الأصناف والإعدادات) فلا فقدان.
      expect(find.text('الوحدات'), findsNothing,
          reason: 'أ-3: بلاطة الوحدات سقطت — مدخلها بشريط الأصناف');
      expect(find.text('المزامنة'), findsNothing,
          reason: 'أ-3: بلاطة المزامنة سقطت — مدخلها ببطاقة العمل الجماعي');

      // والعملات باقية بقسم المالية والمحاسبة (النقطة ١).
      expect(find.text('العملات وأسعار الصرف'), findsOneWidget,
          reason: 'أ-3 المعدَّلة: العملات باقية بالرئيسية');

      // والعدد سبع عشرة بلاطة (20 − 1 دمج − 2 سحب).
      final tiles = tester.widgetList<InkWell>(find.descendant(
          of: find.byKey(const Key('home_modules_grid')),
          matching: find.byType(InkWell)));
      expect(tiles.length, 23); // س400 (ب-1): + الست الجديدة بعائلة السندات وقيد اليومية

      // والبلاطة الموحدة تفتح الشاشة الموحدة بقسميها.
      await tester.scrollUntilVisible(
        find.text('المستخدمون والصلاحيات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.text('المستخدمون والصلاحيات'));
      await settle(tester);
      expect(find.byType(RolesScreen), findsOneWidget,
          reason: 'البلاطة الموحدة تفتح الشاشة الموحدة بس397');
      expect(find.text('الأدوار'), findsOneWidget,
          reason: 'قسم الأدوار حاضر بالشاشة الموحدة');
    });

    testWidgets('الوحدات من شريط الأصناف والمزامنة من بطاقة الإعدادات — قائمان',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      // الوحدات: من شريط الأصناف (س27/D-026 — القائم قبل الدفعة).
      await tester.scrollUntilVisible(
        find.text('الأصناف'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.text('الأصناف'));
      await settle(tester);
      expect(find.byType(ItemsScreen), findsOneWidget);
      await tester.tap(find.byTooltip('مجموعات التعبئة'));
      await settle(tester);
      expect(find.byType(UnitGroupsScreen), findsOneWidget,
          reason: 'الوحدات مدخلها شريط الأصناف القائم');
      expect(find.text('مجموعات التعبئة'), findsOneWidget);

      // المزامنة: من الإعدادات — ورقة العمليات فبطاقة العمل الجماعي
      // (س175/د6 — القائم قبل الدفعة) — والرجوع بحالة الملاح مباشرة
      // (المطبوعات Material — نمط widget_test نفسه).
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('الإعدادات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.text('الإعدادات'));
      await settle(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
      await openSettingsSheet(tester, 'العمليات');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('settings_sync_work')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('settings_sync_work')));
      await settle(tester);
      expect(find.byType(SyncWorkScreen), findsOneWidget,
          reason: 'المزامنة مدخلها بطاقة العمل الجماعي بالإعدادات');
      expect(find.text('هذا الجهاز'), findsOneWidget);
    });

    testWidgets('حامل users وحده يرى البلاطة الموحدة — لكل حامل أي المفتاحين بابه',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      // دور قائم ببوابة المستخدمين وحدها — التأسيس بجلسة خالية (س386).
      await db.setCurrentUserId(null);
      await db.customStatement(
          "INSERT INTO roles (name, permissions, uuid, created_at, "
          "updated_at, is_deleted) VALUES "
          "('قارئ مستخدمين س398', 'users', 'r-u398', 0, 0, 0)");
      final roleId = (await db.customSelect(
              "SELECT id FROM roles WHERE name = 'قارئ مستخدمين س398'")
          .getSingle())
          .data['id'] as int;
      final userId = await db.createUser(
          name: 'قارئ', login: 'reader', passwordHash: 'h');
      await db.updateUserRole(userId, roleId);
      await db.setCurrentUserId(userId);

      await tester.pumpWidget(MaterialApp(
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);

      // البلاطة الموحدة لحامل أي المفتاحين — حامل users وحده يراها
      // وتفتح شاشته بقسمه (الإدارة والنظام ظاهرة له بها).
      expect(find.text('الإدارة والنظام'), findsOneWidget);
      expect(find.text('المستخدمون والصلاحيات'), findsOneWidget,
          reason: 'س398: البلاطة الموحدة لحامل أي المفتاحين');
      await tester.tap(find.text('المستخدمون والصلاحيات'));
      await settle(tester);
      expect(find.byType(RolesScreen), findsOneWidget);
      expect(find.text('المستخدمون'), findsOneWidget,
          reason: 'قسم المستخدمين له');
      expect(find.text('الأدوار'), findsNothing,
          reason: 'قسم الأدوار خلف صلاحياته');
    });

    testWidgets('المفضلة بمفاتيح البلاطات الساقطة تسقط بأمان لا فقداناً',
        (tester) async {
      // مفاتيح بلاطات سقطت (الدمج والسحب) في تخزين قديم — لا كسر
      // ولا حذف: ما قائم يظهر وما سقط يسقط بأمان (سقوط س203 القائم).
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['units', 'sync', 'users', 'sales'],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);
      await settle(tester);

      final favTiles = tester.widgetList<InkWell>(find.descendant(
          of: find.byKey(const Key('home_favorites')),
          matching: find.byType(InkWell)));
      expect(favTiles.length, 1, reason: 'المفتاح القائم وحده يظهر');
      expect(find.text('المبيعات'), findsNWidgets(2),
          reason: 'بلاطة المجموعة وبلاطة المفضلة القائمة');

      // والتخزين لم يُمسّ — السقوط عرضي لا حذف.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('home_quick_access'),
          ['units', 'sync', 'users', 'sales']);
    });

    testWidgets('العريض: بطاقات بسبع عشرة وبطاقة القسم الأول بعرضها القائم',
        (tester) async {
      tester.view.physicalSize = const Size(1600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      // قانون العرض القائم (س209): البطاقات السبع عشرة بأعمدتها المحسوبة
      // — والترويسات فوقها بلا Card (لا تفسد العدّ القائم).
      final gridCards = find.descendant(
          of: find.byKey(const Key('home_modules_grid')),
          matching: find.byType(Card));
      expect(gridCards, findsNWidgets(23)); // س400 (ب-1): + الست الجديدة
      expect(tester.getRect(gridCards.first).width, 188);
      expect(find.text('المستخدمون والصلاحيات'), findsOneWidget);
      expect(find.text('الإدارة والنظام'), findsOneWidget);
    });
  });
}
