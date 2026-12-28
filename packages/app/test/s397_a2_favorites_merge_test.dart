import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/app_theme.dart'
    show kLightIdentityBrown, kLightPinnedIconBrown;
import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/main.dart';
import 'package:diqqah_app/roles_screen.dart';

import 'boot_gate.dart';
import 'test_guard.dart';

/// اختبارات س397 (أ-2 المعدَّلة — بأمر المالك «أوافق على الدمج المقترح»
/// و«انتقل إلى تنفيذ أ-2 المعدلة»): الدفعة الثانية من الثلاث عشرة وقد
/// ضُمّت إليها دفعة الدمج الصغيرة بس395 (المستخدمون والصلاحيات شاشة
/// واحدة بقسمين) بدورة بروتوكول واحدة بدل اثنتين.
///
/// **أ-2 (المفضلة بست بلاطات منسوخة — بس390/س395):** الست بلاطات
/// منسوخة من شبكة المجموعات (اللاصقة سقطت)، والتخزين بمفتاحه
/// home_quick_access ذاته (نمط الثيم — D-104)، والامتلاء رسالة لا
/// صمت، والإزالة بضغطة مطولة على بلاطة المفضلة، والسقوط الآمن إن فقد
/// دورٌ وحدةً مثبتة، **والدبوس مع اللون الثاني علامةً للمثبتة ضمن
/// مجموعتها** (تعديل س225/خ2 الموثق بالكتالوج عند تنفيذه): نسخة
/// المفضلة باللون العام (عائلتها) والبلاطة المثبتة بمجموعتها بلونها
/// الثاني — إشارتان معاً (اللون والدبوس) فلا اعتماد على اللون وحده.
///
/// **الدمج (بس395):** شاشة واحدة بقسمين — الأدوار والمستخدمون — تفترها
/// بلاطتا المستخدمين والصلاحيات المتجاورتان، وقسم الأدوار يخفى لمن لا
/// يحمل صلاحية roles (إخفاء القسم الفارغ بروح F-080) ويبقى قسم
/// المستخدمين لحاملها (قدره القائم بشاشة الصلاحيات قبل الدمج).
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً) —
/// نمط القاعدة inMemorySyncClose حصراً وضخّات محدودة (درس س22..س26)
/// والتنقل الحتمي س191.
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

  /// بلاطات المفضلة المنسوخة داخل قسمها — عدّها بمفتاح القسم البنيوي.
  Finder favoriteTiles() => find.descendant(
      of: find.byKey(const Key('home_favorites')),
      matching: find.byType(InkWell));

  group('س397 أ-2: المفضلة بست بلاطات منسوخة', () {
    testWidgets('المحفوظة الست بلاطات منسوخة تفتح وحدتها — والمفتاح لم يُمسّ',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>[
          'sales', 'purchases', 'parties', 'items', 'boxes', 'ledger',
        ],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);
      await settle(tester);

      // الست بلاطات المنسوخة بقسم المفضلة — لا لاصقة InputChip بعد اليوم.
      expect(favoriteTiles(), findsNWidgets(6));
      expect(
          find.descendant(
              of: find.byKey(const Key('home_favorites')),
              matching: find.byType(InputChip)),
          findsNothing,
          reason: 'سقطت اللاصقة فالبلاطة المنسوخة عرف أ-2');

      // النسخ: البلاطة بمجموعتها أيضاً فالعنوان مرتان.
      expect(find.text('المبيعات'), findsNWidgets(2),
          reason: 'بلاطة المجموعة وبلاطة المفضلة المنسوخة');

      // والنسخة تفتح وحدتها (وجه حقيقي لا ميت نقر).
      await tester.tap(favoriteTiles().first);
      await settle(tester);
      expect(find.byType(InvoicesScreen), findsOneWidget,
          reason: 'بلاطة المبيعات المنسوخة فتحت أرشيف فواتير البيع');

      // والتخزين لم يُمسّ (المفتاح ذاته — نمط الثيم).
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('home_quick_access'),
          ['sales', 'purchases', 'parties', 'items', 'boxes', 'ledger']);
    });

    testWidgets('السابع يُرفض برسالة لا صمت — والستة فرض صارم', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>[
          'sales', 'purchases', 'parties', 'items', 'boxes', 'ledger',
        ],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);
      await settle(tester);

      expect(favoriteTiles(), findsNWidgets(6));

      // السابع: بلاطة المستودعات بقسم المخزون — تُمرَّر إليها أولاً.
      await tester.scrollUntilVisible(
        find.text('المستودعات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.longPress(find.text('المستودعات'));
      await settle(tester);
      expect(find.textContaining('ستة كحد'), findsOneWidget,
          reason: 'رسالة الامتلاء بلسان الستة ظاهرة');
      expect(favoriteTiles(), findsNWidgets(6), reason: 'السابع لم يدخل');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('home_quick_access')!.length, 6);
    });

    testWidgets('الإزالة بضغطة مطولة على بلاطة المفضلة — لا علامة حذف بعدها',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['sales', 'items'],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);
      await settle(tester);

      expect(favoriteTiles(), findsNWidgets(2));

      // الإزالة بالضغطة المطولة على بلاطة المفضلة ذاتها.
      await tester.longPress(favoriteTiles().first);
      await settle(tester);
      expect(find.textContaining('أُزيلت من المفضلة'), findsOneWidget);
      expect(favoriteTiles(), findsNWidgets(1));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('home_quick_access'), ['items']);

      // وعلامة الحذف اللاصقة سقطت مع اللاصقة ذاتها.
      expect(find.byIcon(Icons.clear), findsNothing);
    });

    testWidgets('الدبوس واللون الثاني على المثبتة بمجموعها — والنسخة بلونها العام',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['sales'],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);
      await settle(tester);

      Color discColorOf(String k) =>
          (tester.widget<Container>(find.byKey(ValueKey(k)))
                  .decoration as BoxDecoration)
              .color!;

      // المثبتة بمجموعتها: القرص الكريمي D4A57E بس418 (مواصفة القرص
      // المصححة — كان اللون الثاني بس397/س414 قبل تجربة b127) والدبوس
      // معه — والدبوس واحد بالشجرة كلها (بلاطة المجموعة حصراً).
      expect(discColorOf('module_disc_sales'), kLightPinnedIconBrown,
          reason: 'س418: قرص المثبتة الكريمي D4A57E علامة التثبيت '
              'ضمن المجموعة — والدبوس معه');
      expect(find.byKey(const ValueKey('pinned_badge_sales')), findsOneWidget,
          reason: 'الدبوس على بلاطة المجموعة المثبتة');

      // نسخة المفضلة: اللون العام بلا دبوس — والدبوس واحد بالشجرة كلها
      // (بلاطة المجموعة حصراً). س424 (بكلمة المالك «فقط جعل البلاطات في
      // المفضلة بنفس اللون العام»): اللون العام نهاراً هو قرص البلاطة
      // العام بنيّ الهوية 8B5A3C — لا حاوية الثيمة الفاتحة التي كانت
      // تخالف قرص العموم (توقع مجمد محدَّث بسند).
      expect(discColorOf('favorite_disc_sales'), kLightIdentityBrown,
          reason: 'س424: نسخة المفضلة بقرص البلاطة العام بنيّ الهوية');
      expect(
          find.descendant(
              of: find.byKey(const Key('home_favorites')),
              matching: find.byKey(const ValueKey('pinned_badge_sales'))),
          findsNothing,
          reason: 'لا دبوس على نسخة المفضلة');

      // وغير المثبتة بالقرص البني 8B5A3C س418 (كان الأساس الموحد —
      // س399/أ-4 — قبل تصحيح مواصفة القرص بس418).
      expect(discColorOf('module_disc_purchases'), kLightIdentityBrown,
          reason: 'س418: قرص غير المثبتة بنيّ الهوية 8B5A3C نهاراً');
    });

    testWidgets('السقوط الآمن بفقد الدور وحدةً مثبتة — تعود بعودة صلاحيتها',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['sales'],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      final managerId = await createManagerWithPassword(db);

      // دور قائم بلا فواتير — فبلاطة المبيعات محجوبة عنه (عرف s384
      // بالإسناد المباشر للجلسة).
      final keeperRoleId = (await db
              .customSelect("SELECT id FROM roles WHERE name = 'أمين مستودع'")
              .getSingle())
          .data['id'] as int;
      final keeperId = await db.createUser(
          name: 'أمين', login: 'keeper', passwordHash: 'h');
      await db.updateUserRole(keeperId, keeperRoleId);
      await db.setCurrentUserId(keeperId);

      await tester.pumpWidget(MaterialApp(
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);

      // الوحدة المثبتة محجوبة عن الدور: لا بلاطة بالمفضلة — والمفتاح باقٍ.
      expect(favoriteTiles(), findsNothing,
          reason: 'المثبتة المحجوبة لا تُعرض للدور الذي فقد وحدتها');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('home_quick_access'), ['sales'],
          reason: 'السقوط الآمن: التخزين لم يُمسّ');

      // وبعودة الصلاحية (مدير) تعود البلاطة المنسوخة — لا ضياع.
      await db.setCurrentUserId(managerId);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);
      expect(favoriteTiles(), findsNWidgets(1),
          reason: 'عودة الوحدة أعادت بلاطتها المنسوخة');
    });
  });

  group('س397 الدمج: المستخدمون والصلاحيات شاشة واحدة بقسمين', () {
    testWidgets('بلاطتا المستخدمين والصلاحيات تفتران الشاشة الواحدة بقسميها',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);

      // س398 (دمج البلاطتين): البلاطة الموحدة (الإدارة والنظام أسفل
      // الشاشة) تُمرَّر إليها ثم تفتح الشاشة الموحدة بقسميها (كانت
      // بلاطة المستخدمين وبلاطة الصلاحيات قبل الدمج) — وهي باب واحد:
      // لا نص ثانٍ بجوارها داخل الشبكة بعد الدمج.
      await tester.scrollUntilVisible(
        find.text('المستخدمون والصلاحيات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(
          find.descendant(
              of: find.byKey(const Key('home_modules_grid')),
              matching: find.text('المستخدمون والصلاحيات')),
          findsOneWidget,
          reason: 'س398: باب واحد للشاشة الواحدة داخل الشبكة');
      await tester.tap(find.text('المستخدمون والصلاحيات'));
      await settle(tester);
      expect(find.byType(RolesScreen), findsOneWidget);
      expect(find.text('المستخدمون والصلاحيات'),
          findsAtLeastNWidgets(1),
          reason: 'عنوان الشاشة الموحدة الصادق بقسميها (والبلاطة خلفها)');
      expect(find.text('الأدوار'), findsOneWidget,
          reason: 'القسم الأول: الأدوار');

      // القسم الثاني: المستخدمون — بإنشائه وحالته وتغيير دوره كاملة
      // (صف المالك أول صفوفه — تمرير إليه أولاً فالسرد كسول).
      await tester.scrollUntilVisible(
        find.text('المالك'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.byTooltip('مستخدم جديد'), findsOneWidget,
          reason: 'زر إنشاء المستخدم بالشاشة الموحدة');
      expect(find.byTooltip('تعطيل المستخدم'), findsOneWidget,
          reason: 'زر حالة المستخدم بالشاشة الموحدة');
      expect(find.byTooltip('تغيير الدور'), findsOneWidget,
          reason: 'زر تعيين الدور بالشاشة الموحدة');

    });

    testWidgets('حامل users وحده: قسم الأدوار يخفى — وحامله مع users يبقيان معاً',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      final managerId = await createManagerWithPassword(db);

      // مستخدمان بدورين مخصصين — التأسيس بجلسة خالية (عرف س386).
      await db.setCurrentUserId(null);
      await db.customStatement(
          "INSERT INTO roles (name, permissions, uuid, created_at, "
          "updated_at, is_deleted) VALUES "
          "('قارئ مستخدمين', 'users', 'r-u397', 0, 0, 0)");
      final usersOnlyRoleId = (await db.customSelect(
              "SELECT id FROM roles WHERE name = 'قارئ مستخدمين'")
          .getSingle())
          .data['id'] as int;
      final usersOnlyUserId = await db.createUser(
          name: 'قارئ', login: 'users-only', passwordHash: 'h');
      await db.updateUserRole(usersOnlyUserId, usersOnlyRoleId);
      await db.setCurrentUserId(usersOnlyUserId);

      await tester.pumpWidget(MaterialApp(home: RolesScreen(db: db)));
      await settle(tester);

      // قسم الأدوار خلف صلاحية roles — يخفى كله وزره معه (لا ترويسة
      // لقسم فارغ — الصمت الهادئ عرف س198).
      expect(find.text('الأدوار'), findsNothing,
          reason: 'قسم الأدوار خلف صلاحياته');
      expect(find.byTooltip('دور جديد'), findsNothing,
          reason: 'زر الدور مع قسمه');
      expect(find.text('المستخدمون'), findsOneWidget,
          reason: 'قسم المستخدمين له');

      // وحامل الصلاحيات وحدها (roles) يبقي القسمين معاً — قدره القائم
      // بشاشة الصلاحيات قبل الدمج (بقسم المستخدمين فيها) — والتأسيس
      // بجلسة خالية (عرف س386/س332: بوابات المحرك لا تحرس بذر الجهاز).
      await db.setCurrentUserId(null);
      await db.customStatement(
          "INSERT INTO roles (name, permissions, uuid, created_at, "
          "updated_at, is_deleted) VALUES "
          "('مدير أدوار', 'roles', 'r-r397', 0, 0, 0)");
      final rolesOnlyRoleId = (await db
              .customSelect("SELECT id FROM roles WHERE name = 'مدير أدوار'")
          .getSingle())
          .data['id'] as int;
      final rolesOnlyUserId = await db.createUser(
          name: 'مدير أدوار', login: 'roles-only', passwordHash: 'h');
      await db.updateUserRole(rolesOnlyUserId, rolesOnlyRoleId);
      await db.setCurrentUserId(rolesOnlyUserId);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(home: RolesScreen(db: db)));
      await settle(tester);
      expect(find.text('الأدوار'), findsOneWidget);
      // قسم المستخدمون أسفل الأدوار — السرد كسول فتمرير إليه أولاً
      // (عرف س-81: لا فحص الغائب).
      await tester.scrollUntilVisible(
        find.text('المستخدمون'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('المستخدمون'), findsOneWidget,
          reason: 'حامل الصلاحيات يرى قسم المستخدمين كقدره القائم');
      expect((await db.currentUser())!.id, isNot(managerId));
    });
  });
}
