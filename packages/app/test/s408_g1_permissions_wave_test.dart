import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/roles_screen.dart' show RolesScreen, subGateLabelOf;
import 'package:diqqah_app/periods_screen.dart' show PeriodsScreen;
import 'package:diqqah_app/reports_screen.dart' show ReportsScreen;
import 'package:diqqah_app/share_flow.dart';

import 'dart:typed_data';

import 'test_guard.dart';

/// اختبارات س408 (ج-1 — بأمر المالك «انتقل إلى تنفيذ ج-1»): الموجة ج
/// المرحلة الأولى من كتالوق الصلاحيات بالواجهة:
///
/// - حوار أذونات الدور بعلم «قراءة فقط» وبوابتَي التصدير والفترات
///   الجديدتين (28 مفتاحاً صارت 30).
/// - سجل الرقابة يفتح من الشاشة الموحدة ويعرض أحداثه (من/ماذا/لمن).
/// - إعادة تعيين كلمة المرور من صف المستخدم بيد المدير.
/// - بلاطة الفترات والإقفال ببابها المستقل PE-1 (حارسان: التقارير
///   والبوابة) — لا كسر لحاملها الممنوح.
/// - مسار المشاركة: بوابة «تصدير البيانات» تعطّل CSV وأكسل بسطر
///   إفصاح لغير حاملها بالأسطح الجماعية — وPDF وال PDF وحده والمستند
///   للعميل (س5 الشطر الثنائي) معفيان.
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

  /// مستخدم بدور مخصص — التأسيس بجلسة خالية (عرف س366/س386/س387).
  Future<int> userWithCustomRole(DiqqahDatabase db, String roleName,
      String permissions) async {
    await db.setCurrentUserId(null);
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('$roleName', '$permissions', 'r-s408', 0, 0, 0)");
    final roleId = await roleIdOf(db, roleName);
    final userId = await db.createUser(
        name: 'مختبر $roleName',
        login: 'tester-${roleName.codeUnits.length}',
        passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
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

  group('ج-1 — الشاشة الموحدة', () {
    testWidgets('حوار الأذونات بعلم القراءة فقط وبوابتَي التصدير '
        'والفترات — والحفظ يضبط العلم', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await openRoles(tester, db);

      final accountantTile =
          find.widgetWithText(ListTile, 'محاسب').first;
      await tester.tap(find.descendant(
          of: accountantTile, matching: find.byTooltip(S.rolesEditPermissions)));
      await tester.pumpAndSettle();

      // علم القراءة فقط أعلى الحوار — يُفعَّل مباشرة ثم يُحفظ فيضبط
      // عمود الدور (الحفظ قبل التمرير كي لا يضيع الزر بالسحب).
      await tester.tap(find.byKey(const ValueKey('role_read_only_switch')));
      await tester.pump();
      await tester.tap(find.text(S.rolesSavePermissions));
      await tester.pumpAndSettle();

      // ثم يُعاد فتح الحوار وتُمرَّر مفاتيحه إلى بوابتَي الجديدتين
      // بسحب يدوي داخله (نمط roles_screen_test — السرد الكسول يوجب
      // تمريراً قبل فحص الغائب).
      await tester.tap(find.descendant(
          of: accountantTile, matching: find.byTooltip(S.rolesEditPermissions)));
      await tester.pumpAndSettle();
      final dialogList = find.descendant(
          of: find.byType(AlertDialog), matching: find.byType(ListView));
      var gatePeriodsFound = false;
      // س454: وحدتا الموجة الجديدتان (assets/payroll) أطالت القائمة
      // فزاد التمرير عن الثماني القائمة.
      for (var i = 0; i < 10 && !gatePeriodsFound; i++) {
        await tester.drag(dialogList, const Offset(0, -300));
        await tester.pump(const Duration(milliseconds: 100));
        gatePeriodsFound =
            find.text(S.subGateLabelPeriods).evaluate().isNotEmpty;
      }
      expect(find.text(S.subGateLabelPeriods), findsOneWidget,
          reason: 'بوابة الفترات والإقفال (PE-1) بجدول البوابات');
      var gateExportFound = false;
      for (var i = 0; i < 4 && !gateExportFound; i++) {
        await tester.drag(dialogList, const Offset(0, -300));
        await tester.pump(const Duration(milliseconds: 100));
        gateExportFound =
            find.text(S.subGateLabelDataExport).evaluate().isNotEmpty;
      }
      expect(find.text(S.subGateLabelDataExport), findsOneWidget,
          reason: 'بوابة تصدير البيانات (س5 الشطر الثنائي)');
      await tester.tap(find.text(S.stockCountCancelShort));
      await tester.pumpAndSettle();

      final stored = (await db.customSelect(
          "SELECT is_read_only FROM roles WHERE name = 'محاسب'",
      ).getSingle());
      expect(stored.data['is_read_only'], 1,
          reason: 'المحاسب صار دوره للقراءة فقط بعلمه');
    });

    testWidgets('سجل الرقابة يفتح من الشاشة الموحدة ويعرض أحداثه '
        '(من/ماذا/لمن)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 'h');
      await db.setCurrentUserId(managerId);
      await db.createRole(
          name: 'مخزون قارئ', permissions: 'items,reports', readOnly: true);
      await db.setCurrentUserId(null);
      final userId = await db.createUser(
          name: 'سامي', login: 'sami', passwordHash: 'h');
      await db.setCurrentUserId(managerId);
      await db.updateUserRole(userId, await roleIdOf(db, 'مخزون قارئ'));

      await openRoles(tester, db);
      await tester.tap(find.byTooltip(S.rolesAuditLogTitle));
      await settle(tester);
      await until(tester, find.text(S.auditActionRoleCreated));

      expect(find.textContaining('owner'), findsWidgets,
          reason: 'من: صاحب الجلسة نصاً');
      expect(find.text(S.auditActionRoleCreated), findsOneWidget,
          reason: 'ماذا: إنشاء الدور بلسان فعله');
      expect(find.textContaining('مخزون قارئ'), findsWidgets,
          reason: 'لمن/الهدف باسمه');
      expect(find.text(S.auditActionUserRoleAssigned), findsOneWidget,
          reason: 'تعيين الدور حدث رقابي ثانٍ');
    });

    testWidgets('إعادة تعيين كلمة المرور من صف المستخدم — كلمة جديدة '
        'وراية إلزام التغيير عند أول دخول', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      tallViewport(tester);
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 'old-h');
      await db.setCurrentUserId(null);
      final userId = await db.createUser(
          name: 'ياسر', login: 'yaser', passwordHash: 'first-h');
      await db.setCurrentUserId(managerId);

      await tester.pumpWidget(MaterialApp(
          home: RolesScreen(db: db, hasherIterations: 50)));
      await settle(tester);
      // قسم المستخدمين أسفل الأدوار — السرد الكسول يوجب تمريراً إلى
      // الصف قبل فحصه (درس الجولات الموثق).
      final yaserRow = find.byKey(ValueKey('user_row_$userId'));
      await tester.scrollUntilVisible(yaserRow, 300,
          scrollable: find.byType(Scrollable).first);
      expect(yaserRow, findsOneWidget);
      await tester.tap(find.descendant(
          of: yaserRow,
          matching: find.byTooltip(S.usersResetPasswordTitle)));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.widgetWithText(TextField, S.usersResetPasswordField), 'new-pass');
      await tester.enterText(
          find.widgetWithText(TextField, S.usersResetPasswordConfirmField),
          'new-pass');
      await tester.tap(find.text(S.usersResetPasswordAction));
      // التجزئة بعزل الخلفية (س219) — انتظار إتمامها بصوت النجاح.
      await until(tester,
          find.text(S.usersResetPasswordDone('ياسر')));

      final user = (await db.customSelect(
          'SELECT password_hash, must_change_password FROM app_users '
          'WHERE id = $userId',
      ).getSingle());
      expect(user.data['password_hash'], isNot('first-h'),
          reason: 'الكلمة الأولى سقطت — الجديدة بصيغتها المصوغة');
      expect(user.data['password_hash'], isNotEmpty);
      expect(user.data['must_change_password'], 1,
          reason: 'إلزام التغيير عند أول دخول — راية س211');
    });
  });

  group('ج-1 — بوابة الفترات والإقفال (PE-1)', () {
    testWidgets('بلا البوابة يُمنع برسالة تسمّيها — وبحاملها تُفتح '
        'شاشة الفترات', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      tallViewport(tester);
      await userWithCustomRole(db, 'قارئ تقارير', 'reports');

      await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
      await settle(tester);

      await tester.tap(find.text(S.periodsClosingTitle));
      await settle(tester);
      expect(
          find.text(S.subGateGateDenied(subGateLabelOf(kPeriodsGateKey))),
          findsOneWidget,
          reason: 'رسالة البوابة المستقلة تسمّي «الفترات والإقفال»');
      expect(find.byType(PeriodsScreen), findsNothing,
          reason: 'لا تُفتح الشاشة بلا البوابة الممنوحة');

      // بمنح البوابة يفتح — حرسان معاً (الوحدة والبوابة) وبلا مساس
      // للقاعدة (الجلسة الحية تقرأ لحظة الفتح).
      await db.customStatement(
          "UPDATE roles SET permissions = 'reports,reports.periods' "
          "WHERE name = 'قارئ تقارير'");
      await tester.tap(find.text(S.periodsClosingTitle));
      await settle(tester);
      expect(find.byType(PeriodsScreen), findsOneWidget,
          reason: 'حامل الوحدة والبوابة معاً يفتح — عقد البوابات §2');
    });
  });

  group('ج-1 — بوابة تصدير البيانات بمسار المشاركة (س5 الشطر الثنائي)',
      () {
    testWidgets('بجلسة بلا البوابة: CSV وأكسل معطلان بسطر إفصاح — '
        'وPDF سليم — والمستند للعميل معفى بأصنامه الثلاثة',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await userWithCustomRole(db, 'بلا تصدير', 'parties');

      Widget harness(VoidCallback onOpen) => MaterialApp(
            home: Scaffold(
              body: Center(
                child: IconButton(
                  key: const ValueKey('open_share'),
                  icon: const Icon(Icons.ios_share),
                  onPressed: onOpen,
                ),
              ),
            ),
          );

      // سطح جماعي (تقرير/كشف/قائمة) — البوابة تحرس بياناته الخارجة.
      await tester.pumpWidget(harness(() => showDiqqahShareFlow(
            tester.element(find.byKey(const ValueKey('open_share'))),
            db: db,
            pdfName: 'سجل.pdf',
            csvName: 'سجل.csv',
            excelName: 'سجل.xlsx',
            logContext: 'test.share',
            scopes: DiqqahShareScope.values,
            buildPdf: (scope) async => Uint8List.fromList(const [1]),
            buildCsv: (scope, separator) async => '',
            buildExcel: (scope) async => Uint8List.fromList(const [1]),
          )));
      await tester.tap(find.byKey(const ValueKey('open_share')));
      await settle(tester);

      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget);
      expect(find.text(S.shareExportGateReason), findsOneWidget,
          reason: 'سطر الإفصاح يسمّي البوابة — قلم معطل لا مخفي (F2)');
      final csvTile =
          tester.widget<ListTile>(find.byKey(const ValueKey('share_format_csv')));
      expect(csvTile.onTap, isNull, reason: 'CSV خلف بوابة التصدير');
      final excelTile = tester.widget<ListTile>(
          find.byKey(const ValueKey('share_format_excel')));
      expect(excelTile.onTap, isNull, reason: 'أكسل خلف بوابة التصدير');
      final pdfTile =
          tester.widget<ListTile>(find.byKey(const ValueKey('share_format_pdf')));
      expect(pdfTile.onTap, isNotNull,
          reason: 'PDF الطباعة ليست تصدير بيانات — تبقى لحامل وحدته');

      // المستند الواحد للعميل — معفى بأصنامه الثلاثة (س5: طباعة/مشاركة
      // المستند للعميل لحامل وحدته).
      // إغلاق ورقة القاع بالنقر على الحاجز (لا زر إغلاق — نمطها القائم).
      await tester.tapAt(const Offset(20.0, 20.0));
      await settle(tester);
      await tester.pumpWidget(harness(() => showDiqqahShareFlow(
            tester.element(find.byKey(const ValueKey('open_share'))),
            db: db,
            pdfName: 'سند.pdf',
            csvName: 'سند.csv',
            excelName: 'سند.xlsx',
            logContext: 'test.doc_share',
            clientDocument: true,
            buildPdf: (scope) async => Uint8List.fromList(const [1]),
            buildCsv: (scope, separator) async => '',
            buildExcel: (scope) async => Uint8List.fromList(const [1]),
          )));
      await tester.tap(find.byKey(const ValueKey('open_share')));
      await settle(tester);
      for (final k in const [
        'share_format_pdf',
        'share_format_csv',
        'share_format_excel'
      ]) {
        final tile = tester.widget<ListTile>(find.byKey(ValueKey(k)));
        expect(tile.onTap, isNotNull,
            reason: 'مستند العميل بلا باب — $k معفى كله');
      }
    });
  });
}
