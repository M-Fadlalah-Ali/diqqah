import 'dart:async';

import 'package:flutter/gestures.dart' show PointerHoverEvent, PointerScrollEvent;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/drilldown.dart' show AccountStatementScreen;
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/main.dart' show DiqqahApp;
import 'package:diqqah_app/periods_screen.dart' show PeriodsScreen;
import 'package:diqqah_app/reports_screen.dart' show ReportsScreen;
import 'package:diqqah_app/session_guard.dart' show SessionIdleGuard;

import 'boot_gate.dart';
import 'test_guard.dart';

/// س387 — الدفعة الآلية للصلاحيات 4/4 (الدفعة الأخيرة)، بأمر المالك
/// «تابع إلى تنفيذ الدفعة الأخيرة»: RS-1 وRS-2 (بوابة التقارير
/// المالية) ثم TS-3 (اختبارات المنصة).
///
/// - **RS-1**: بوابة «القوائم المالية» كانت شكلية — س227 أقامها
///   لقائمتي الدخل والميزانية وس367 وسّعها للميزان والصناديق والذمم
///   وأعمارها ومراكز العملات، وبقي دفتر اليومية ومطابقة دفتر
///   المخزون وكشف الحساب معروضين لكل من يحمل وحدة التقارير (نص
///   البند)، وكشف الضريبة كذلك بامتداد مبدأ س367 «كل ما فيه نقود»
///   (كشفه يجمع قواعد الضريبة ومجاميعها ورصيد مركزها بالدفتر).
///   العلاج بنص البند: ربطها بالبوابة نفسها reports.financials —
///   فالقسم «الدفاتر والمطابقة» كله خلفها، وكشف الحساب يحرس نفسه
///   في جسده (نمط استدراك F6/س367: الحرس عند الوصول لا عند
///   البلاطة وحدها).
/// - **RS-2**: بوابة «التقارير» كانت تفتح الإدارة والتحرير —
///   (أ) بلاطة الفترات والإقفال بلا فحص: صارت ببوابة وحدة وجهتها
///   التي حكمت مسار المتابعات قبله (س384/FU-A: بوابة التقارير،
///   وبابها الفرعي المستقل PE-1 معلق بقرارات المالك على كتالوج
///   الصلاحيات فلا يُسبق حسمه). (ب) ورقتا التفاصيل (تعديل بطاقة
///   الصنف والطرف من دريلداون التقارير): **وُجدتا منجزتين بس366**
///   (الموجة المجمّعة دفعة الأمان 1) — الورقة بيد وحدتها برسالة
///   لا صمت، والقلم معطّل بسطر إفصاح، وحماية مزدوجة قبل شاشة
///   التعديل — وبرهانها القائم اختبارات س366-1..س366-12 بملف
///   s366_security1_drilldown_binding_test.dart فلا تكرار هنا.
/// - **TS-3**: اختبارات المنصة التي أثار أخطر الملاحظات:
///   (1) القفل عند `paused` (SG-1) — السلوك مقصود وقانونه موثق
///   بالحارس («hidden وpaused مغادرة تُقفلان فوراً») وتأجيل SG-1
///   بكلمة المالك عن «تعليق المنتقيات» لا يمس القانون نفسه —
///   فالاختبار يشهد القفل عند الخلفية كما شهد أخوه `hidden` بس213.
///   (2) الخمول بساعة الحائط (SG-2) — الحارس كان يقيس بعدّ النبضات
///   فسبات الجهاز (تجمّد المؤقت) يُبقي الجلسة مفتوحة بعد اليقظة؛
///   صار القياس بالزمن الفعلي منذ آخر نشاط بساعة محقونة (عرف
///   saveOverride — ما يُختبر هو ما يُشغَّل حرفاً) واختبار السبات
///   يقفز الساعة ثماني ساعات بلا نبض ثم نبضة يقظة واحدة تقفل.
///   (3) عجلة الفأرة وحركتها بلا ضغط (SG-3) — التوثيق كان يعد
///   بمدّهما والمستمع لا يسمعهما (الإصلاح سطران بعلاج المراجعة:
///   onPointerSignal وonPointerHover) فاختبار القارئ بعجلة الفأرة
///   يشهد المدّ. (4) فشل قراءة الرئيسية المفتوح (HM-1): **منجز
///   بس384** — HM-1أ (قاعدة تُرمي لحظة الدخول فتغلق لا تفتح) و
///   HM-1ب (الحرس البنيوي ضد عودة السقوط المفتوح) بملف
///   s384_permissions_batch1_test.dart فلا تكرار هنا.
///   (5) الحد الصادق الباقي: مسارات FilePicker وPrinting والمشاركة
///   الحقيقية (SH-1/SH-2/PS-1) لا تُختبر بواجهة الاختبار بقاعدة
///   `:memory:` ومنتقيات محقونة — تبقى بجدول اختبار الجهاز كسوابقها
///   المؤجلة بكلمة المالك (SG-1/PD-1) ولا يُدّعى لها تغطية هنا.
///
/// نمط الجولات القائمة: القاعدة `inMemorySyncClose` وضخّات محدودة
/// والحكم بنصوص مفاتيح فريدة — والاختبارات أمام التنفيذ حمراء
/// عمداً (إلا شاهد `paused` فإن سلوكه القائم هو المقصود فبرهانه
/// تغطيته الجديدة).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // ═══ RS-1 وRS-2: بوابة التقارير المالية ═══

  /// ضخّات الجاهزية — نمط س367.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  /// درس س206 (الوصول بالتمرير لا الافتراض): قائمة التقارير أطول من
  /// شاشة الاختبار الافتراضية — يُضبط العرض طويلاً فتُبنى البنود كلها.
  void tallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// مستخدم بدور مخصص بصيغة صلاحياته — عرف س366/س386 (التأسيس بجلسة
  /// خالية فلا تحرس بوابة users.create نداء سابق).
  Future<int> userWithCustomRole(
      DiqqahDatabase db, String roleName, String permissions) async {
    await db.setCurrentUserId(null);
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('$roleName', '$permissions', 'r-s387', 0, 0, 0)");
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = '$roleName'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'مختبر $roleName', login: 'tester-$roleName', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  /// مستخدم بدور نمطي مزروع — عرف س367.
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

  /// أول حساب من دليل القاعدة المبذور آلياً — لكشف الحساب.
  Future<(int, String)> firstAccount(DiqqahDatabase db) async {
    final row = await db
        .customSelect('SELECT id, code FROM accounts ORDER BY id LIMIT 1')
        .getSingle();
    return (row.data['id'] as int, row.data['code'] as String);
  }

  /// وجوه قسم «الدفاتر والمطابقة» الثلاثة — محل حكم RS-1.
  const booksMatchingTiles = <String>[
    'دفتر اليومية',
    'مطابقة دفتر المخزون',
    'كشف الضريبة',
  ];

  testWidgets('س387 RS-1أ: أمين المستودع لا يرى «الدفاتر والمطابقة» '
      'بعد إغلاق RS-1 — دفتر اليومية والمطابقة وكشف الضريبة خلف '
      'البوابة («بلا نقود باتاً»)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);
    await userWithSeededRole(db, 'أمين مستودع');

    await tester
        .pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    for (final title in booksMatchingTiles) {
      expect(find.text(title), findsNothing,
          reason: 'أمين المستودع لا يملك البوابة فلا يرى «$title»');
    }
    expect(find.text(S.booksMatchingTitle), findsNothing,
        reason: 'القسم كله خلف البوابة فلا يتيم الترويس بلا بنود');
    // ويبقى على تقارير المخزون والحركة حصراً كما كان.
    expect(find.text(S.stockReportTitle), findsOneWidget);
    expect(find.text(S.itemSalesMovementTitle), findsOneWidget);
  });

  testWidgets('س387 RS-1ب: دور مخصص بوحدة التقارير وحدها (بلا البوابة '
      'الفرعية) لا يرى الثلاثة — الحارس بالبوابة لا باسم الدور',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);
    await userWithCustomRole(db, 'قارئ تقارير', 'reports');

    await tester
        .pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    for (final title in booksMatchingTiles) {
      expect(find.text(title), findsNothing,
          reason: 'وحدة التقارير وحدها لا تفتح «$title»');
    }
    expect(find.text(S.booksMatchingTitle), findsNothing);
    // ووحدة التقارير قائمة في يده فبلاطات المخزون والحركة باقية.
    expect(find.text(S.stockReportTitle), findsOneWidget);
  });

  testWidgets('س387 RS-1ج: المحاسب (حامل البوابة القائم) يرى الثلاثة '
      'وقسمها كما كان — لا كسر لمن مُنح الباب', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);
    await userWithSeededRole(db, 'محاسب');

    await tester
        .pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    expect(find.text(S.booksMatchingTitle), findsOneWidget);
    for (final title in booksMatchingTiles) {
      expect(find.text(title), findsOneWidget,
          reason: 'المحاسب يملك البوابة فيرى «$title»');
    }
  });

  testWidgets('س387 RS-1د: بلا جلسة تمر الأقسام كما كانت (الجهاز '
      'الواحد — عرف س332)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);

    await tester
        .pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    expect(find.text(S.booksMatchingTitle), findsOneWidget,
        reason: 'بلا جلسة لا سلطان يحجب');
    for (final title in booksMatchingTiles) {
      expect(find.text(title), findsOneWidget);
    }
  });

  testWidgets('س387 RS-1هـ: كشف الحساب يحرس نفسه في جسده — وحدة '
      'التقارير وحدها ترى رسالة المنع لا القيود (نمط استدراك F6)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await userWithCustomRole(db, 'قارئ تقارير', 'reports');
    final (accountId, accountCode) = await firstAccount(db);

    await tester.pumpWidget(
        MaterialApp(home: AccountStatementScreen(db: db, accountId: accountId)));
    await settle(tester);

    expect(find.text(S.drillTileDenied(S.drillStatementTitle)),
        findsOneWidget,
        reason: 'كشف الحساب قيود دفتر كاملة فلا يدخل بلا البوابة');
    expect(find.textContaining(accountCode), findsNothing,
        reason: 'لا بيانات حساب قبل المنع');
  });

  testWidgets('س387 RS-1و: كشف الحساب لحامل البوابة وبلا جلسة يمر '
      'كما كان — لا كسر بالوجهين الباقيين', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = 'محاسب'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'محاسب الجلسة', login: 'accountant', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);

    // حامل البوابة: المحتوى يعرض.
    await db.setCurrentUserId(userId);
    final (accountId, accountCode) = await firstAccount(db);
    await tester.pumpWidget(
        MaterialApp(home: AccountStatementScreen(db: db, accountId: accountId)));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.drillStatementTitle)), findsNothing);
    expect(find.textContaining(accountCode), findsOneWidget,
        reason: 'المحاسب يرى كشف حسابه كما كان');

    // بلا جلسة: الجهاز الواحد يمر (عرف س332).
    await db.setCurrentUserId(null);
    await tester.pumpWidget(
        MaterialApp(home: AccountStatementScreen(db: db, accountId: accountId)));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.drillStatementTitle)), findsNothing,
        reason: 'بلا جلسة لا سلطان يحجب');
  });

  testWidgets('س387 RS-2أ: بلاطة الفترات والإقفال ببوابة وحدة '
      'التقارير — من بلا الوحدة يُمنع برسالة تسمّيها ولا تُفتح '
      'شاشة الفترات أصلاً (نمط س384/FU-A)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);
    await userWithCustomRole(db, 'أمين أصناف', 'items');

    await tester
        .pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    // البلاطة معروضة (وجه شاشة التقارير) والمنع عند الفتح كعرف
    // HM-2: رسالة تسمّي الوحدة ولا يُفتح شيء.
    await tester.tap(find.text(S.periodsClosingTitle));
    await tester.pump();
    await settle(tester);

    expect(
        find.text(S.moduleGateDenied(S.moduleLabelReports)), findsOneWidget,
        reason: 'رسالة بوابة الوحدة تسمّي «التقارير»');
    expect(find.byType(PeriodsScreen), findsNothing,
        reason: 'لا تُفتح شاشة الفترات بلا وحدة التقارير');
  });

  testWidgets('س387 RS-2ب (محدَّث بس408): الفترات والإقفال ببابها '
      'المستقل PE-1 — المحاسب يرى التقارير بلا إقفال فترة حتى تُمنح '
      'البوابة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    tallViewport(tester);
    await userWithSeededRole(db, 'محاسب');

    await tester
        .pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);

    await tester.tap(find.text(S.periodsClosingTitle));
    await tester.pump();
    await settle(tester);

    // س408 (ج-1 — بسند س408 بعرف س387): حامل وحدة التقارير بلا بوابة
    // الفترات يُمنع برسالة تسمّيها (قرار المالك «باب مستقل» — الإقفال
    // فعل محاسبي خطير لا يتبع عرض التقارير عرضاً).
    expect(find.byType(PeriodsScreen), findsNothing,
        reason: 'المحاسب بلا PE-1 لا يفتح الفترات');

    // وبمنح البوابة يفتح — الحارسان معاً (الوحدة والبوابة).
    await db.customStatement(
        "UPDATE roles SET permissions = "
        "'parties,items,invoices,vouchers,boxes,reports,ledger,settings,"
        "invoices.post_others,reports.financials,vouchers.approve_receipts,"
        "items.moves,parties.statement,reports.periods' "
        "WHERE name = 'محاسب'");
    await tester.tap(find.text(S.periodsClosingTitle));
    await settle(tester);
    expect(find.byType(PeriodsScreen), findsOneWidget,
        reason: 'حامل الوحدة والبوابة معاً يفتح — عقد البوابات §2');
  });

  // ═══ TS-3: اختبارات المنصة (الحارس) ═══

  DiqqahDatabase newGuardDb() =>
      DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);

  Future<void> pumpApp(WidgetTester tester, DiqqahDatabase db) async {
    await tester.pumpWidget(DiqqahApp(db: db, hasherIterations: 50));
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('س387 TS-3أ: القفل الفوري عند الخلفية — paused يكتب '
      'الراية بمصدره app_left ويعرض بوابة الجهاز (شقيق hidden بس213 '
      '— قانون «hidden وpaused مغادرة» موثق بالحارس)', (tester) async {
    final db = newGuardDb();
    addTearDown(db.close);
    final managerId =
        await createManagerWithPassword(db, password: 'owner-pass');
    await db.setCurrentUserId(managerId);

    await pumpApp(tester, db);
    await unlockGate(tester, password: 'owner-pass');
    expect(find.text('الأطراف'), findsOneWidget);

    // hidden أولاً — الشاهد القائم (س213) — لا قفل خاطئ قبله.
    expect(await db.sessionLocked(), isFalse);

    Timer(const Duration(milliseconds: 50), () {
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.paused);
    });
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(await db.sessionLocked(), isTrue);
    final events = await (db.select(db.events)
          ..where((t) => t.action.equals('session_locked')))
        .get();
    // س240/D-244: قفل الإقلاع عند البوابة ثم قفل المغادرة — لا ثالث.
    expect(events, hasLength(2));
    final payloadText = await db.openLogText(events.last.payload);
    expect(payloadText, contains('"via":"app_left"'));
  });

  testWidgets('س387 TS-3ب (SG-2): الخمول بساعة الحائط — سبات الجهاز '
      'ثماني ساعات (المؤقت مجمّد والساعة تمضي) ثم نبضة يقظة واحدة '
      'تقفل الجلسة، فلا جلسة مفتوحة على جهاز عاد من سباته',
      (tester) async {
    var fakeNow = DateTime(2026, 12, 24, 9);
    SessionIdleGuard.debugNowOverride = () => fakeNow;
    addTearDown(() => SessionIdleGuard.debugNowOverride = null);

    final db = newGuardDb();
    addTearDown(db.close);
    final managerId =
        await createManagerWithPassword(db, password: 'owner-pass');
    await db.setCurrentUserId(managerId);

    await pumpApp(tester, db);
    await unlockGate(tester, password: 'owner-pass');
    expect(find.byKey(const ValueKey('gate_login_field')), findsNothing);

    // السبات: الساعة تقفز ثماني ساعات والمؤقت لم ينبض مرة.
    fakeNow = fakeNow.add(const Duration(hours: 8));
    // نبضة يقظة واحدة — استفتاء الحارس بعد العودة.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('gate_login_field')), findsOneWidget,
        reason: 'المنقضي الفعلي منذ آخر نشاط 8 ساعات ≥ المدة النافذة');
    expect(await db.sessionLocked(), isTrue);
    final events = await (db.select(db.events)
          ..where((t) => t.action.equals('session_locked')))
        .get();
    expect(events, hasLength(2));
    final payloadText = await db.openLogText(events.last.payload);
    expect(payloadText, contains('"via":"idle"'));
  });

  testWidgets('س387 TS-3ج (SG-3): عجلة الفأرة وحركتها بلا ضغط تمدّان '
      'الخمول — القارئ بعجلة الفأرة لا يُقفل بعد المدة (علاج '
      'المراجعة: سطران بالمستمع)', (tester) async {
    var fakeNow = DateTime(2026, 12, 24, 9);
    SessionIdleGuard.debugNowOverride = () => fakeNow;
    addTearDown(() => SessionIdleGuard.debugNowOverride = null);

    final db = newGuardDb();
    addTearDown(db.close);
    final managerId =
        await createManagerWithPassword(db, password: 'owner-pass');
    await db.setCurrentUserId(managerId);

    await pumpApp(tester, db);
    await unlockGate(tester, password: 'owner-pass');

    // الزمن يسير بنبضاته وساعته معاً — خطوات خمس ثوان.
    Future<void> flow(Duration d) async {
      var remaining = d;
      while (remaining > Duration.zero) {
        const step = Duration(seconds: 5);
        final take = remaining < step ? remaining : step;
        fakeNow = fakeNow.add(take);
        await tester.pump(take);
        remaining = remaining - take;
      }
    }

    // تسع دقائق قراءة بعجلة الفأرة — أقل من العتبة فلا قفل بعدُ.
    await flow(const Duration(minutes: 9));
    expect(find.byKey(const ValueKey('gate_login_field')), findsNothing);

    // مرور العجلة وحركة الفأرة بلا ضغط — كقارئ التقرير الطويل.
    await tester.sendEventToBinding(
        const PointerHoverEvent(position: Offset(400, 300)));
    await tester.pump();
    await tester.sendEventToBinding(const PointerScrollEvent(
        position: Offset(400, 300), scrollDelta: Offset(0, 120)));
    await tester.pump();

    // تسع دقائق أخرى — المنقضي منذ العجلة 9 دقائق فلا قفل.
    await flow(const Duration(minutes: 9));
    expect(find.byKey(const ValueKey('gate_login_field')), findsNothing,
        reason: 'العجلة والحركة مدّتا العدّ — لا قفل عند 18 دقيقة');

    // دقيقتان أخريان — 11 دقيقة منذ آخر نشاط فالقفل.
    await flow(const Duration(minutes: 2));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('gate_login_field')), findsOneWidget);
    expect(await db.sessionLocked(), isTrue);
    final events = await (db.select(db.events)
          ..where((t) => t.action.equals('session_locked')))
        .get();
    expect(events, hasLength(2));
    final payloadText = await db.openLogText(events.last.payload);
    expect(payloadText, contains('"via":"idle"'));
  });
}
