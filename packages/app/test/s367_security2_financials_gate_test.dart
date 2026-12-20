import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/reports_screen.dart';

import 'test_guard.dart';

/// س367 — الموجة المجمّعة، دفعة الأمان نقطة 2: توسيع باب «التقارير
/// المالية» (بأمر المالك «تابع التنفيذ في نقطة الأمان 2 و4» وقراره
/// المعتمد «توسيع الباب»): ميزان المراجعة وتقرير الصناديق والذمم
/// وأعمارها ومراكز العملات انضمت إلى قائمتي الدخل والميزانية خلف
/// البوابة الفرعية reports.financials — فأمين المستودع الافتراضي
/// («بلا نقود باتاً») لا يرى منها شيئاً ويرى تقارير المخزون والحركة
/// حصراً، والمحاسب يراها كلها، وبلا جلسة تمر (الجهاز الواحد — عرف
/// س332؛ وكانت تخفى بلا جلسة دون سند فُسّر الفراغ بعلم اكتمال).
///
/// ومعه استدراك F6 من مراجعة QA المستقلة: وجهتا حركة المبيعات
/// والمخزون تحميان نفسيهما داخل جسديهما لا عند البلاطة والقائمة
/// وحدهما — فحارس المخزون بدلان (الأصناف أو التقارير) لأن بياناته
/// من الوحدتين، وحارس الحركة التقارير وحدها لأن محتواها مستندات
/// وأطراف ومبالغ.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  /// درس س206 (الوصول بالتمرير لا الافتراض): قائمة التقارير أطول من
  /// شاشة الاختبار الافتراضية فلا تُبنى بنودها البعيدة — فيُضبط العرض
  /// طويلاً ليُبنى كل بند ويصدق العثور والعدم معاً.
  void tallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<int> userWithSeededRole(DiqqahDatabase db, String roleName) async {
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = '$roleName'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  Future<int> userWithCustomRole(DiqqahDatabase db, String permissions) async {
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('دور الاختبار', '$permissions', 'r-test', 0, 0, 0)");
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = 'دور الاختبار'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  /// عناوين التقارير المالية السبعة الخلف البوابة بعد التوسيع.
  const financialTitles = <String>[
    'ميزان المراجعة',
    'قائمة الدخل',
    'الميزانية العمومية',
    'تقرير الصناديق',
  ];

  testWidgets('س367-1: أمين المستودع لا يرى أي تقرير مالي بعد توسيع '
      'الباب — ويرى تقارير المخزون والحركة («بلا نقود باتاً»)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);
    await userWithSeededRole(db, 'أمين مستودع');

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    for (final title in financialTitles) {
      expect(find.text(title), findsNothing,
          reason: 'أمين المستودع لا يملك البوابة فلا يرى «$title»');
    }
    expect(find.text(S.receivablesPayablesTitle), findsNothing);
    expect(find.text(S.agingTitle), findsNothing);
    expect(find.text(S.currencyCentersTitle), findsNothing);
    // ويبقى على تقارير المخزون والحركة حصراً.
    expect(find.text(S.stockReportTitle), findsOneWidget);
    expect(find.text(S.itemSalesMovementTitle), findsOneWidget);
    expect(find.text(S.purchasesReportTitle), findsOneWidget);
  });

  testWidgets('س367-2: المحاسب يرى التقارير المالية كلها بعد توسيع '
      'الباب (حامل البوابة القائم كما كان)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);
    await userWithSeededRole(db, 'محاسب');

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    for (final title in financialTitles) {
      expect(find.text(title), findsOneWidget,
          reason: 'المحاسب يملك البوابة فيرى «$title»');
    }
    expect(find.text(S.receivablesPayablesTitle), findsOneWidget);
    expect(find.text(S.agingTitle), findsOneWidget);
    expect(find.text(S.currencyCentersTitle), findsOneWidget);
    expect(find.text(S.stockReportTitle), findsOneWidget);
  });

  testWidgets('س367-3: بلا جلسة تمر الأقسام كما كانت (الجهاز الواحد — '
      'عرف س332؛ الفشل المغلق أثناء التحميل فقط)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    expect(find.text(S.trialBalanceTitle), findsOneWidget,
        reason: 'بلا جلسة لا سلطان يحجب — عرض القائمة كما كان');
    expect(find.text(S.incomeStatementTitle), findsOneWidget);
    expect(find.text(S.boxesReportTitle), findsOneWidget);
    expect(find.text(S.currencyCentersTitle), findsOneWidget);
  });

  testWidgets('س367-4 (استدراك F6): وجه حركة المبيعات يحمي نفسه — '
      'حامل الأصناف وحدها يرى رسالة المنع لا المحتوى', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await userWithCustomRole(db, 'items,items.moves');

    await tester.pumpWidget(MaterialApp(
      home: MovementView(db: db, sales: true),
    ));
    await settle(tester);

    expect(
        find.text(S.drillTileDenied(S.itemSalesMovementTitle)), findsOneWidget,
        reason: 'الحركة محتواها تقارير فتحتاج وحدة التقارير');
    expect(find.text(S.enterRangeThenView), findsNothing,
        reason: 'لا محتوى قبل المنع');
  });

  testWidgets('س367-5 (استدراك F6): تقرير المخزون يحرس نفسه بحارسين '
      'بدلين — بلا أصناف ولا تقارير يُمنع، وبالأصناف وحدها يمر',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    // دور الولادة الأعرى: لا أصناف ولا تقارير → منع برسالة.
    await userWithSeededRole(db, 'مستخدم');
    await tester.pumpWidget(MaterialApp(
      home: InventoryView(key: UniqueKey(), db: db),
    ));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.stockReportTitle)), findsOneWidget);

    // حامل الأصناف وحدها: المخزون بيانات صنف فيمر.
    final managerId = (await db
            .customSelect("SELECT id FROM app_users WHERE login = 'owner'")
            .getSingle())
        .data['id'] as int;
    await db.setCurrentUserId(managerId);
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('مخزن فقط', 'items', 'r-inv', 0, 0, 0)");
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = 'مخزن فقط'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'مخزن', login: 'keeper2', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);

    await tester.pumpWidget(MaterialApp(
      home: InventoryView(key: UniqueKey(), db: db),
    ));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.stockReportTitle)), findsNothing,
        reason: 'الأصناف وحدها تكفي لرؤية المخزون');
  });
}
