import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/app_theme.dart'
    show kLightIdentityBrown, kLightPinnedIconBrown;
import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/main.dart';

import 'boot_gate.dart';
import 'test_guard.dart';

/// اختبارات س399 (أ-4 — بأمر المالك «انتقل إلى تنفيذ أ-4»): الدفعة
/// الرابعة من الثلاث عشرة — **توحيد اللون بعائلاته الثلاث أساساً
/// والثاني للتثبيت حصراً** (تعديل س225/خ2 المقرر بس390 وس395):
///
/// 1. **الأساس الموحد**: كل أقراص الوحدات المفتوحة غير المثبتة —
///    بعائلة الهوية البنية (primaryContainer) واحدة — فتلائمت مع قرص
///    الحالة الفارغة القائمة على العائلة ذاتها («الفراغ ليس دلالة» —
///    س225/خ6) وسقطت فئتا المال والمحايدة القديمتان من الكود معاً.
/// 2. **الثاني للتثبيت حصراً**: اللون الثاني (secondaryContainer)
///    للبلاطة المثبتة بمجموعتها وحدها مع الدبوس — فلا وحدة مفتوحة
///    غير مثبتة تحمله بعد اليوم (كانت عائلة العلاقات ثانوية قبله)،
///    ونسخة المفضلة بالأساس العام لا بلون التثبيت (بلاطتها مصدر
///    الوصول لا العلامة — س390/س397).
/// 3. **المحايد للمعطلة وحدها**: المعطلة محايدة حرفاً فالقفل لا يدعو
///    (خ2 القائم لا يمسه التوحيد) — فالعائلات الثلاث صارت ثلاثة
///    أدوار: الأساس والثاني والمحايد، لا ثلاث فئات.
/// 4. الأخضر والأحمر حصراً دلالة (س203) فلا يدخلان الهوية أبداً.
///
/// **س418 (تحديث مجمد بسند — عرف س387)**: مواصفة القرص المصححة بكلمة
/// المالك بعد تجربته b127 غيّرت **الحاوية النهارية** لبلاطات الوحدات
/// (المتغيّر هو الدائرة المحيطة بالأيقونة): غير المثبتة بقرص بنيّ
/// الهوية 8B5A3C صريحاً والمثبتة بقرص كريمي D4A57E — فتوقعات
/// الحاويات النهارية للبلاطات (دون نسخ المفضلة والدون الليلي)
/// حُدّثت هنا إلى الثابتين الصريحين، ودور التمييز (المفتوحة والمثبتة
/// والمعطلة) قائم كما هو — فجوهر التوحيد بس399 (قرص واحد لكل
/// غير المثبتة) صار أشدّ وحدة: قيمة واحدة صريحة لا حاوية ثيمة.
///
/// **س424 (تحديث مجمد بسند — بكلمة المالك «فقط جعل البلاطات في
/// المفضلة بنفس اللون العام، وتمييز اللوحات المثبتة فقط عن البقية
/// باللون والدبوس»)**: نسخ المفضلة نهاراً سُوِيت بقرص البلاطة العام
/// (بنيّ الهوية 8B5A3C بأيقونة بيضاء) كسائر غير المثبتة — كانت بحاوية
/// الثيمة الفاتحة فخالفت قرص العموم — فتوقعات النسخة هنا حُدّثت إلى
/// الثابت الصريح، والمثبتة وحدها تتميز (الكريمي والدبوس) على بلاطة
/// مجموعتها، والوضع الليلي بلا مساس. اختبارها المستقل بس424.
///
/// **ملاحظة موثقة (لا سكوت عن خطأ)**: بذرة التطبيق البنية تجعل
/// primaryContainer وsecondaryContainer متطابقتين تماماً بالوضع
/// النهاري (توليد M3 يسقط التمييز) — فاختبارات الأدوار هنا تُضخّ
/// بثيمة بذرة زرقاء تميز العائلات الثلاث، والاختبار الرابع شاهد
/// بالثيمة الحقيقية للتطبيق (يعمل بالأدوار نفسها — والأدوار محك
/// الكود لا قيم الألوان).
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً) —
/// نمط القاعدة inMemorySyncClose حصراً وضخّات محدودة (درس س22..س26).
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

  /// ثيمة البذرة الزرقاء — تميز عائلات الألوان الثلاث فمحك الأدوار
  /// صادق (بذرة التطبيق متطابقتان بها كما وُثق أعلاه).
  ThemeData blueSeedTheme() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E6FDB),
          brightness: Brightness.light,
        ),
      );

  /// لون قرص بمفتاحه البنيوي — القرص مصدر واحد فمفتاحه واحد.
  Color discColorOf(WidgetTester tester, String k) =>
      (tester.widget<Container>(find.byKey(ValueKey(k)))
              .decoration as BoxDecoration)
          .color!;

  /// تمرير القرص إلى المسرح قبل فحصه (السرد كسول — عرف س-81).
  Future<void> scrollTo(WidgetTester tester, String k) async {
    await tester.scrollUntilVisible(
      find.byKey(ValueKey(k)),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
  }

  group('س399 أ-4: توحيد اللون والثاني للتثبيت حصراً', () {
    testWidgets('الأساس الموحد: كل المفتوحة غير المثبتة بعائلة الهوية',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(MaterialApp(
          theme: blueSeedTheme(),
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);
      final s =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!.colorScheme;

      // المبيعات (كانت عائلة المال البنية): بقيت بالأساس — شاهد الاستمرار.
      // س418 (مواصفة القرص المصححة بعد تجربة b127): بلاطات الوحدات
      // نهاراً بقرص بنيّ الهوية 8B5A3C صريحاً لا بحاوية الثيمة — فكل
      // غير المثبتة بقرص واحد.
      expect(discColorOf(tester, 'module_disc_sales'), kLightIdentityBrown,
          reason: 'س418: كل غير المثبتة نهاراً بقرص بنيّ الهوية 8B5A3C —'
              ' كان الأساس الموحد بحاوية الثيمة بس399 قبل تصحيح المواصفة');

      // الأطراف (كانت عائلة العلاقات الثانوية): بذات القرص البني.
      await scrollTo(tester, 'module_disc_parties');
      expect(discColorOf(tester, 'module_disc_parties'), kLightIdentityBrown,
          reason: 'س418: القرص البني لكل الوحدات نهاراً — سقطت فئة '
              'العلاقات بس399 وسقطت الحاوية بس418');
      expect(discColorOf(tester, 'module_disc_parties'),
          isNot(s.secondaryContainer),
          reason: 'لا ثانوية لهوية وحدة بعد اليوم');

      // الأصناف (كانت عائلة المحايدة): بذات القرص البني.
      await scrollTo(tester, 'module_disc_items');
      expect(discColorOf(tester, 'module_disc_items'), kLightIdentityBrown,
          reason: 'س418: القرص البني لكل غير المثبتة نهاراً — المحايدة '
              'سقطت بس399 والحاوية بس418');

      // والبلاطة الموحدة (كانت محايدة كذلك): بذات القرص البني أيضاً.
      await scrollTo(tester, 'module_disc_roles');
      expect(discColorOf(tester, 'module_disc_roles'), kLightIdentityBrown,
          reason: 'س418: القرص البني يشمل الإدارة والنظام نهاراً');
    });

    testWidgets('الثاني للتثبيت حصراً — والنسخة بالأساس العام بلا دبوس',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['items'],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(MaterialApp(
          theme: blueSeedTheme(),
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);

      // المثبتة (الأصناف) بمجموعتها: القرص الكريمي D4A57E بس418 (كان
      // اللون الثاني بس397/س399) والدبوس معه (س397 القائم).
      await scrollTo(tester, 'module_disc_items');
      expect(discColorOf(tester, 'module_disc_items'), kLightPinnedIconBrown,
          reason: 'س418: قرص المثبتة الكريمي D4A57E — مواصفة القرص '
              'المصححة بعد تجربة b127');
      expect(find.byKey(const ValueKey('pinned_badge_items')), findsOneWidget,
          reason: 'الدبوس على بلاطة المجموعة المثبتة');

      // نسخة المفضلة: باللون العام لا بلون التثبيت — ولا دبوس عليها
      // (هي ذاتها مصدر الوصول هناك، والعلامة على الأصل بمجموعته).
      // س424: اللون العام نهاراً قرص البلاطة العام بنيّ الهوية 8B5A3C
      // (توقع مجمد محدَّث بسند — كان حاوية الثيمة الفاتحة قبله).
      expect(discColorOf(tester, 'favorite_disc_items'), kLightIdentityBrown,
          reason: 'س424: النسخة بقرص البلاطة العام — لا لون تثبيت عليها');
      expect(
          find.descendant(
              of: find.byKey(const Key('home_favorites')),
              matching: find.byKey(const ValueKey('pinned_badge_items'))),
          findsNothing,
          reason: 'س397 القائم: لا دبوس على نسخة المفضلة');

      // وأخوها غير المثبت (المستودعات): بالقرص البني س418.
      await scrollTo(tester, 'module_disc_warehouses');
      expect(discColorOf(tester, 'module_disc_warehouses'), kLightIdentityBrown,
          reason: 'س418: غير المثبتة كلها بقرص بنيّ الهوية نهاراً');

      // وغير المثبتة من العلاقات كذلك — فالقرص واحد للكل نهاراً.
      await scrollTo(tester, 'module_disc_parties');
      expect(discColorOf(tester, 'module_disc_parties'), kLightIdentityBrown,
          reason: 'س418: العلاقات بالقرص البني بعد أن كانت ثانوية بس399');
    });

    testWidgets('المخفي لدوره لا يُبنى — والمفتوحة للأمين بالأساس الموحد',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      // أمين المستودع: يملك الأصناف والتقارير — فالمبيعات محجوبة عنه
      // (بلاطة لدوره لا تُبنى — س395) والأصناف مفتوحة له فتوحّدها
      // كتوحيد المالك تماماً.
      final keeperRoleId = (await db
              .customSelect("SELECT id FROM roles WHERE name = 'أمين مستودع'")
              .getSingle())
          .data['id'] as int;
      final keeperId = await db.createUser(
          name: 'أمين', login: 'keeper', passwordHash: 'h');
      await db.updateUserRole(keeperId, keeperRoleId);
      await db.setCurrentUserId(keeperId);

      await tester.pumpWidget(MaterialApp(
          theme: blueSeedTheme(),
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);

      // المحجوبة عن الدور لا تُبنى أصلاً (س395: بلا بلاطة ظاهرة لدوره).
      expect(find.byKey(const ValueKey('module_disc_sales')), findsNothing,
          reason: 'المبيعات خلف صلاحيتها فلا بلاطة لها لهذا الدور');

      // والمفتوحة للأمين (الأصناف): بالقرص البني س418 — فالقرص النهاري
      // يشمل الأدوار المحدودة كالملك تماماً (والمحايد للمعطلة وحدها
      // يبقى حرفاً بالكود — الحارس البنيوي بس225 يشهد فرعه).
      await scrollTo(tester, 'module_disc_items');
      expect(discColorOf(tester, 'module_disc_items'), kLightIdentityBrown,
          reason: 'س418: القرص البني لكل المفتوحة أياً كان دورها نهاراً');
    });

    testWidgets('الشاهد بالثيمة الحقيقية: الأدوار نفسها والسلوك قائم',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['parties'],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(DiqqahApp(db: db));
      await tester.pumpAndSettle();
      await unlockGate(tester);
      await settle(tester);

      // نسخة المفضلة: باللون العام — س424: قرص البلاطة العام بنيّ الهوية
      // 8B5A3C صريحاً بثيمة التطبيق الحقيقية كذلك (الثابت هو المحك لا
      // حاوية الثيمة).
      expect(discColorOf(tester, 'favorite_disc_parties'), kLightIdentityBrown,
          reason: 'س424: النسخة بقرص البلاطة العام — بالثيمة الحقيقية');

      // المثبتة (الأطراف) بمجموعتها: بالكريمي س418 — والدبوس معه.
      await scrollTo(tester, 'module_disc_parties');
      expect(discColorOf(tester, 'module_disc_parties'), kLightPinnedIconBrown,
          reason: 'س418: قرص المثبتة الكريمي D4A57E — بالثيمة الحقيقية '
              'كذلك (كان الثاني بس399 قبل تصحيح المواصفة)');

      // والمحايدة سابقاً (الأصناف): بالأساس الموحد — محرك الأحمر هنا،
      // وفتح بلاطتها شاهد السلوك القائم (لا يمسه التوحيد).
      await scrollTo(tester, 'module_disc_items');
      expect(discColorOf(tester, 'module_disc_items'), kLightIdentityBrown,
          reason: 'س418: غير المثبتة بثيمة التطبيق الحقيقية بقرص بنيّ '
              'الهوية نهاراً');
      await tester.tap(find.text('الأصناف'));
      await settle(tester);
      expect(find.byType(ItemsScreen), findsOneWidget,
          reason: 'بلاطة الأصناف فتحت أرشيفها — السلوك قائم');
    });
  });
}
