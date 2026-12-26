import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/roles_screen.dart'
    show RolesScreen, actionLabelOf;
import 'package:diqqah_app/user_exceptions_screen.dart';
import 'package:diqqah_app/invoices_screen.dart';

import 'test_guard.dart';

/// اختبارات س409 (ج-2 — بأمر المالك «انتقل إلى تنفيذ ج-2»): الموجة ج
/// المرحلة الثانية من كتالوق الصلاحيات بالواجهة:
///
/// - استثناءات المستخدم فوق دوره بشاشتها: زر «صلاحيات فلان» بصف
///   غير الجلسة حصراً (قاعدة س6 الأولى — صف الجلسة بلا زر أصلاً)،
///   وثلاثية الحالات (مثل دوره/منح/منع) والحفظ يكتب الصفوف.
/// - حوار أذونات الدور بسهم أفعال الوحدة (تدرج الإجراء س1): نزع فعل
///   من الكامل الضمني يخزن المدرج حصراً.
/// - أزرار الإنشاء الخمسة تغيب لناقص فعل الإنشاء الفعّال (الاستثناء
///   والمدرج معاً — الآلية المزدوجة).
/// - لسان الأفعال الثلاثة والثلاثين كامل بمفاتيحه (لا مفتاح خام
///   بلسانه) — وفهرس الأخطاء بثلاثته الجديدة.
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  void tallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<int> roleIdOf(DiqqahDatabase db, String name) async => (await db
          .customSelect("SELECT id FROM roles WHERE name = '$name'")
          .getSingle())
      .data['id'] as int;

  Future<void> openRoles(WidgetTester tester, DiqqahDatabase db) async {
    await tester.pumpWidget(MaterialApp(home: RolesScreen(db: db)));
    await settle(tester);
  }

  /// ضخّ حتى يظهر المنتظر — نمط widget_test الموثق.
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

  group('ج-2 — الاستثناءات فوق الدور', () {
    testWidgets('زر «صلاحيات فلان» بصف غير الجلسة — وصف الجلسة بلا زر '
        'أصلاً (قاعدة س6 الأولى)', (tester) async {
      tallViewport(tester);
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 's:h');
      await db.setCurrentUserId(null);
      final samiId = await db.createUser(
          name: 'سامي', login: 'sami', passwordHash: 's:h');
      // جلسة المدير ترى زر استثناءات سامي — لا زر لصفها هي.
      await db.setCurrentUserId(managerId);
      await openRoles(tester, db);
      await until(tester, find.byKey(ValueKey('user_row_$samiId')));
      expect(find.byKey(ValueKey('user_exceptions_$samiId')),
          findsOneWidget,
          reason: 'صف غير الجلسة — بلاطة «صلاحيات فلان» ظاهرة');
      expect(find.byKey(ValueKey('user_exceptions_$managerId')),
          findsNothing,
          reason: 'صف الجلسة بلا مدخل أصلاً — لا أحد يعدّل صلاحياته بيده');
    });

    testWidgets('شاشة الاستثناءات: الحالات الثلاث والحفظ يكتب الصفوف '
        'بحدث رقابي', (tester) async {
      tallViewport(tester);
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 's:h');
      await db.setCurrentUserId(null);
      final samiId = await db.createUser(
          name: 'سامي', login: 'sami', passwordHash: 's:h');
      await db.setCurrentUserId(managerId);

      // الدخول من الشاشة الموحدة بصف سامي.
      await openRoles(tester, db);
      await until(tester, find.byKey(ValueKey('user_row_$samiId')));
      await tester.tap(find.byKey(ValueKey('user_exceptions_$samiId')));
      await settle(tester);
      await until(tester,
          find.byKey(const ValueKey('user_exception_reports')));

      // «منح» التقارير فوق دوره (مثال §9 الأول: بائع يرى المخزون).
      await tester.tap(find.descendant(
          of: find.byKey(const ValueKey('user_exception_reports')),
          matching: find.text(S.userExceptionsStateGrant)));
      await settle(tester);
      // «منع» السندات (مثال §9 الثاني: محاسب موسمي) — بند الوحدة.
      await tester.tap(find.descendant(
          of: find.byKey(const ValueKey('user_exception_vouchers')),
          matching: find.text(S.userExceptionsStateDeny)));
      await settle(tester);
      // الوصول للحفظ بالتمرير (القائمة الطويلة — درس D-098) ثم الضغط.
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('user_exceptions_save')), 300,
          scrollable: find.byType(Scrollable));
      await tester.tap(
          find.byKey(const ValueKey('user_exceptions_save')));
      await settle(tester);

      final rows = await db.userPermissionExceptions(samiId);
      final map = {for (final (k, v) in rows) k: v};
      expect(map['reports'], 'grant', reason: 'المنح كُتب');
      expect(map['vouchers'], 'deny', reason: 'المنع كُتب');
      final audit = await db.customSelect(
              "SELECT action FROM permission_audit_log "
              "WHERE action = 'user_exceptions_set'")
          .get();
      expect(audit, isNotEmpty, reason: 'الحدث الرقابي كُتب');
    });

    testWidgets('حوار الأذونات بسهم الأفعال: نزع الحذف من الكامل الضمني '
        'يخزن المدرج حصراً (تدرج الإجراء س1)', (tester) async {
      tallViewport(tester);
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await openRoles(tester, db);
      // زر «دور جديد» بشاشة الأدوار (أيقونته بأداته — س408 نمطه).
      await until(tester, find.byTooltip(S.rolesNewTitle));
      await tester.tap(find.byTooltip(S.rolesNewTitle));
      await settle(tester);
      // اختيار وحدة الفواتير ثم فتح سهم أفعالها.
      await tester.tap(find.text(S.moduleLabelInvoices).last);
      await settle(tester);
      await tester
          .tap(find.byKey(const ValueKey('role_actions_arrow_invoices')));
      await settle(tester);
      // مفتاح فعل الحذف ظاهر — وكلها مختارة (الكامل الضمني).
      expect(find.byKey(ValueKey('role_action_$kInvoicesDeleteKey')),
          findsOneWidget,
          reason: 'سهم الأفعال يعرض مفاتيح وحدته');
      // نزع الحذف — يتحقق التدرج (المدرج حصراً بلا حذف).
      await tester
          .tap(find.byKey(ValueKey('role_action_$kInvoicesDeleteKey')));
      await settle(tester);
      // اسم الدور والحفظ.
      await tester.enterText(
          find.byType(TextField).first, 'بائع مبتدئ فحص');
      await tester.tap(find.text(S.rolesCreateAction));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      final stored = (await db.customSelect(
              "SELECT permissions FROM roles "
              "WHERE name = 'بائع مبتدئ فحص'")
          .getSingle())
          .data['permissions'] as String;
      expect(stored, contains('invoices'),
          reason: 'الوحدة مختارة فمخزنة');
      expect(stored, contains(kInvoicesCreateKey),
          reason: 'بقية الأفعال أثبتت بالتدرج');
      expect(stored, isNot(contains(kInvoicesDeleteKey)),
          reason: 'الحذف المنزوع خارج المدرج');
      final perms = RolePermissions(stored);
      expect(perms.allows('invoices'), isTrue);
      expect(perms.allowsSub(kInvoicesCreateKey), isTrue);
      expect(perms.allowsSub(kInvoicesDeleteKey), isFalse);
    });

    testWidgets('زر إنشاء الفواتير يغيب لجلسة ناقصة فعل الإنشاء — '
        'ويظهر لحاملة والمدرجة (الآلية المزدوجة)', (tester) async {
      tallViewport(tester);
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      // بائع مبتدئ: فواتير بلا إنشاء — لا زر.
      await db.setCurrentUserId(null);
      final roleId = await db.createRole(
          name: 'بائع بلا إنشاء',
          permissions: 'invoices,invoices.edit');
      final juniorId = await db.createUser(
          name: 'صاعد', login: 'junior', passwordHash: 's:h');
      await db.updateUserRole(juniorId, roleId);
      await db.setCurrentUserId(juniorId);
      // مفتاح مميز: ضمّة الثانية لا تعيد استخدام حالة الأولى
      // وحقلها late final المستهل (درس الجولة — الأشجاء المتماثلة
      // تعيد عناصرها).
      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(
              key: const ValueKey('inv_junior'),
              db: db,
              initialDatePreset: null)));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.widgetWithText(FloatingActionButton, S.newInvoice),
          findsNothing,
          reason: 'ناقص فعل الإنشاء — الزر يغيب (والمحرك يرفضه)');
      // والمدير الكامل يراه (التوافق القائم).
      await db.setCurrentUserId(null);
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 's:h');
      await db.setCurrentUserId(managerId);
      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(
              key: const ValueKey('inv_manager'),
              db: db,
              initialDatePreset: null)));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.widgetWithText(FloatingActionButton, S.newInvoice),
          findsOneWidget,
          reason: 'الكامل بلا تدرج — الزر كعرفه');
    });

    test('لسان الأفعال الثلاثة والثلاثين كامل بمفاتيحه — وفهرس '
        'الأخطاء بثلاثته الجديدة', () {
      for (final key in allActionKeys) {
        expect(actionLabelOf(key), isNot(equals(key)),
            reason: 'مفتاح الفعل $key بلا لسانه بلسان الشل');
      }
      expect(allActionKeys, hasLength(33));
      // وفهرس الأخطاء بالواجهة يحمل الثلاثة الجديدة (اللسان المزدوج
      // المعهود — العناوين من الفهرس لا من الشيفرة).
      expect(S.dq1130Title, isNotEmpty);
      expect(S.dq1131Title, isNotEmpty);
      expect(S.dq1132Title, isNotEmpty);
    });
  });
}
