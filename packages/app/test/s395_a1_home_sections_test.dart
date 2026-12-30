import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/main.dart';

import 'boot_gate.dart';
import 'test_guard.dart';

/// اختبارات س395 (أ-1 المعدَّلة — بأمر المالك «نفذ أ-1 المعدلة» بعد
/// موافقته على النقاط السبع): التجميع الخمسي بعناوين معنونة (المفضلة
/// فالمالية والمحاسبة فالمخزون والمستودعات فالعلاقات والمتابعات
/// فالإدارة والنظام)، وسقوط صندوق الوصول السريع بهجرة لاصقاته إلى قسم
/// المفضلة بلا فقدان (مفتاح التخزين ذاته home_quick_access — وحدّه
/// الستة وبلاطاته المنسوخة وإزالتها المطوّلة بس397 أ-2 المعدَّلة)،
/// والتسميات الثلاث «العملات وأسعار الصرف» و«الصناديق والبنوك»
/// و«التقارير»، والذمم ضمن المالية والمحاسبة، وبلاطتا المستخدمين
/// والصلاحيات متجاورتان بالإدارة والنظام (دُمجت شاشتهما بس397).
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً) —
/// وتلاطات المفضلة بس397 بلاطات منسوخة بإزالة مطوّلة.
///
/// نمط القاعدة inMemorySyncClose حصراً وضخّات محدودة بعد فتح الشاشات
/// (درس س22..س26 الموثق) — والتنقل الحتمي س191.
void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار (درس الجولات الموثق).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// زلقة البشّارة المعروضة لحظياً (نمط س203 نفسه).
  void popSnackbar(WidgetTester tester) {
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .removeCurrentSnackBar();
  }

  /// الضخّات الموحدة بعد كل فعل (لا pumpAndSettle بعد فتح الشاشات).
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('س395 أ-1: الأقسام الخمسة بعناوينها — والوصول السريع ساقط', () {
    testWidgets('العناوين الخمسة حاضرة ولا أثر لصندوق الوصول السريع',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      // الأقسام الخمسة بعناوينها المعنونة (س390 التصور الحاكم بس395
      // بصيغته الخماسية) — والكل مبنيّ بالشجرة فالطلب يجده دون تمرير.
      expect(find.text('المفضلة'), findsOneWidget);
      expect(find.text('المالية والمحاسبة'), findsOneWidget);
      expect(find.text('المخزون والمستودعات'), findsOneWidget);
      expect(find.text('العلاقات والمتابعات'), findsOneWidget);
      expect(find.text('الإدارة والنظام'), findsOneWidget);

      // صندوق الوصول السريع سقط: لا عنوانه ولا تلميحه القديم.
      expect(find.text('الوصول السريع'), findsNothing);
      expect(
          find.byTooltip(
              'اضغط مطولاً على أي بلاطة لتثبيتها هنا — الحد أربعة'),
          findsNothing);

      // والإرشاد الجديد بتلميه على ترويسة المفضلة (عرف س270: تلميح
      // طويل الضغط على الترويسة — لا نص مستقل) — بس397: الحد ستة.
      expect(
          find.byTooltip(
              'اضغط مطولاً على أي بلاطة لإضافتها إلى المفضلة — الحد ستة'),
          findsOneWidget);
      expect(find.textContaining('اضغط مطولاً'), findsNothing);
    });

    testWidgets('لاصقات الوصول السريع المحفوظة هاجرت إلى المفضلة بلا فقدان',
        (tester) async {
      // مفتاح التخزين ذاته (D-104) — لا ترحيلة ولا مساس ببيانات الجهاز.
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['sales', 'items'],
      });
      final db = DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);
      await settle(tester);

      // البلاطتان المنسوختان داخل قسم المفضلة (القسم بمفتاحه البنيوي).
      final tiles = find.descendant(
          of: find.byKey(const Key('home_favorites')),
          matching: find.byType(InkWell));
      expect(tiles, findsNWidgets(2));
      expect(find.text('المبيعات'), findsNWidgets(2),
          reason: 'بلاطة المجموعة وبلاطة المفضلة المنسوخة');
      expect(find.text('الأصناف'), findsNWidgets(2),
          reason: 'بلاطة المجموعة وبلاطة المفضلة المنسوخة');

      // والتخزين لم يُمسّ: المفتاح ذاته بقيمته.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('home_quick_access'), ['sales', 'items']);

      // والبلاطة المنسوخة تفتح وحدتها (وجه حقيقي لا ميت نقر).
      await tester.tap(tiles.first);
      await settle(tester);
      expect(find.byType(InvoicesScreen), findsOneWidget,
          reason: 'بلاطة المبيعات المنسوخة فتحت أرشيف فواتير البيع');
    });
  });

  group('س395 أ-1 (بس397 وس398): التثبيت والإلغاء والحد بلسان المفضلة', () {
    testWidgets('الضغطة المطولة تثبت بالمفضلة والحد ستة برسالة',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      int favTiles() => tester
          .widgetList<InkWell>(find.descendant(
              of: find.byKey(const Key('home_favorites')),
              matching: find.byType(InkWell)))
          .length;

      // التثبيت بالضغطة المطولة على بلاطة ظاهرة — بلسان المفضلة
      // الجديد (الأطراف بقسم العلاقات أسفل الشاشة بعد التجميع فتُمرَّر
      // إليها أولاً بعرف س203 نفسه).
      await tester.scrollUntilVisible(
        find.text('الأطراف'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.longPress(find.text('الأطراف'));
      await settle(tester);
      expect(find.byKey(const Key('home_favorites')), findsOneWidget);
      expect(find.textContaining('أُضيفت إلى المفضلة'), findsOneWidget);
      expect(find.text('الأطراف'), findsNWidgets(2));
      final prefs1 = await SharedPreferences.getInstance();
      expect(prefs1.getStringList('home_quick_access'), ['parties']);

      // خمسة أخرى بالتمرير — الأصناف والصناديق والبنوك والعملات
      // والتقارير والمستودعات (بأسمائها بس395 — والوحدات سقطت بس398
      // فالمستودعات بدلها) فتكتمل الستة.
      Future<void> pinVisibleTile(String title) async {
        popSnackbar(tester);
        await tester.scrollUntilVisible(
          find.text(title),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
        await tester.longPress(find.text(title));
        await settle(tester);
      }

      await pinVisibleTile('الأصناف');
      await pinVisibleTile('الصناديق والبنوك');
      await pinVisibleTile('العملات وأسعار الصرف');
      await pinVisibleTile('التقارير');
      await pinVisibleTile('المستودعات');
      expect(favTiles(), 6, reason: 'ست مثبتة — حد أ-2 بس397');

      // السابع يُرفض برسالة لا صمت — والحد فرض صارم (الطلبات — الوحدات
      // والمزامنة سقطتا بس398 فالطلبات بدلهما).
      popSnackbar(tester);
      await pinVisibleTile('الطلبات');
      expect(find.textContaining('ستة كحد'), findsOneWidget,
          reason: 'رسالة الامتلاء بلسان الستة ظاهرة');
      expect(favTiles(), 6, reason: 'السابع لم يدخل');

      // الإزالة بالضغطة المطولة على بلاطة المفضلة (س397 — كانت بعلامة
      // الحذف فسقطت مع اللاصقة) — والمفضلة أول الأقسام فوق موضع التمرير
      // الحالي فتُرْجَع إليها صعوداً أولاً ثم تُضغط بلاطتها المنسوخة
      // ضغطاً مطولاً (درس الجولة: النقر خارج الشاشة لا يصل بلاطته).
      popSnackbar(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('home_favorites')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.longPress(find
          .descendant(
              of: find.byKey(const Key('home_favorites')),
              matching: find.byType(InkWell))
          .first);
      await settle(tester);
      expect(favTiles(), 5, reason: 'أُزيلت واحدة');
      expect(find.textContaining('أُزيلت من المفضلة'), findsOneWidget);
      final prefsAfter = await SharedPreferences.getInstance();
      expect(prefsAfter.getStringList('home_quick_access')!.length, 5);
    });
  });

  group('س395 أ-1 (بس398): التسميات الثلاث والذمم والسبع عشرة بلا فقدان', () {
    testWidgets('الأسماء الجديدة حاضرة والقديمة سقطت', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      // النقاط ١ و٢ و٤ بس395.
      expect(find.text('العملات وأسعار الصرف'), findsOneWidget);
      expect(find.text('الصناديق والبنوك'), findsOneWidget);
      expect(find.text('التقارير'), findsOneWidget);

      // والقديمة سقطت عن البلاطات.
      expect(find.text('التقارير اليومية'), findsNothing);
      expect(find.text('الصناديق'), findsNothing);
      expect(find.text('العملات'), findsNothing);
    });

    testWidgets('الذمم ضمن المالية والمحاسبة والبلاطة الموحدة بالإدارة',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      // النقطة ٦: الذمم (أرصدة) ضمن قسم المال لا العلاقات — ترويسة
      // المالية والمحاسبة فوقها وترويسة المخزون والمستودعات بعدها.
      final receivablesRect = tester.getRect(find.text('الذمم'));
      final financeTop = tester.getRect(find.text('المالية والمحاسبة')).top;
      final inventoryTop =
          tester.getRect(find.text('المخزون والمستودعات')).top;
      expect(receivablesRect.top, greaterThan(financeTop),
          reason: 'الذمم داخل المالية والمحاسبة');
      expect(receivablesRect.top, lessThan(inventoryTop),
          reason: 'الذمم ليست في قسم أدنى');

      // النقطة ٥ بتمامها بس398 (دمج البلاطتين): البلاطة الموحدة
      // «المستخدمون والصلاحيات» بالإدارة والنظام — آخر الأقسام.
      final adminTop = tester.getRect(find.text('الإدارة والنظام')).top;
      expect(
          tester.getRect(find.text('المستخدمون والصلاحيات')).top,
          greaterThan(adminTop),
          reason: 'البلاطة الموحدة بالإدارة والنظام');

      // والسبع عشرة بلا فقدان — شبكتها بمفتاحها القائم (كانت عشرين:
      // دمج البلاطتين وسحب الوحدات والمزامنة بس398).
      final tiles = tester.widgetList<InkWell>(find.descendant(
          of: find.byKey(const Key('home_modules_grid')),
          matching: find.byType(InkWell)));
      expect(tiles.length, 27); // س456: + بلاطة سجل التدقيق (26 بس455 + التدقيق)
    });
  });

  group('س395 أ-1: الأقسام تخفى بلا صلاحيات والبطاقات على العريض', () {
    testWidgets('دور بائع: المال والعلاقات فقط — لا ترويسة لقسم فارغ',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      // دور قائم لا اختراع: «بائع» (الأطراف والفواتير والسندات) — عرف
      // s384 بالإسناد المباشر للجلسة.
      final userId = await db.createUser(
          name: 'مختبر', login: 'tester', passwordHash: 'h');
      await db.updateUserRole(
          userId,
          (await db.customSelect("SELECT id FROM roles WHERE name = 'بائع'")
                  .getSingle())
              .data['id'] as int);
      await db.setCurrentUserId(userId);

      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
      ));
      await tester.pumpAndSettle();
      await settle(tester);

      // المفضلة إرشاد دائم (فراغها هادئ بعرف F-162) — والمجموعات
      // بأقسامها الظاهرة حصراً: لا ترويسة لقسم بلا بلاطة له.
      expect(find.text('المفضلة'), findsOneWidget);
      expect(find.text('المالية والمحاسبة'), findsOneWidget,
          reason: 'المبيعات والمشتريات والسندات له');
      expect(find.text('العلاقات والمتابعات'), findsOneWidget,
          reason: 'الأطراف له');
      expect(find.text('المخزون والمستودعات'), findsNothing);
      expect(find.text('الإدارة والنظام'), findsNothing);

      // وبلاطاته الأربع حصراً: المبيعات والمشتريات والسندات بالمالية
      // والمحاسبة والأطراف بالعلاقات والمتابعات — ولا بلاطة في المخزون
      // ولا الإدارة (تصويب التوقع الأول: الأطراف غابت عن الحساب).
      final tiles = tester.widgetList<InkWell>(find.descendant(
          of: find.byKey(const Key('home_modules_grid')),
          matching: find.byType(InkWell)));
      expect(tiles.length, 9); // س400 (ب-1): عائلة السندات كاملة له (المقبوضات والمدفوعات والمصاريف والتحويلات والتسويات والسندات) فالمبيعات والمشتريات معها
    });

    testWidgets('العريض: بطاقات بسبع عشرة وبطاقة القسم الأول بعرضها القائم',
        (tester) async {
      tester.view.physicalSize = const Size(1600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      // قانون العرض القائم (س209): البطاقات السبع عشرة بأعمدتها المحسوبة
      // (كانت عشرين — دمج البلاطتين وسحب الوحدات والمزامنة بس398)
      // — والترويسات فوقها بلا Card (لا تفسد العدّ القائم).
      final gridCards = find.descendant(
          of: find.byKey(const Key('home_modules_grid')),
          matching: find.byType(Card));
      expect(gridCards, findsNWidgets(27)); // س456: + بلاطة سجل التدقيق
      expect(tester.getRect(gridCards.first).width, 188);
      expect(find.text('المفضلة'), findsOneWidget);
      expect(find.text('الإدارة والنظام'), findsOneWidget);
    });
  });
}
