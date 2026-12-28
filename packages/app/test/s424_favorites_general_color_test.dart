import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/app_theme.dart';
import 'package:diqqah_app/home_screen.dart';

import 'boot_gate.dart';
import 'test_guard.dart';

/// اختبارات س424 (بكلمة المالك «فقط جعل البلاطات في المفضلة بنفس اللون
/// العام، وتمييز اللوحات المثبتة فقط عن البقية باللون والدبوس»):
///
/// 1. **المفضلة باللون العام نهاراً**: نسخة المفضلة كان قرصها نهاراً
///    بحاوية الثيمة الفاتحة (primaryContainer) فخالف قرص البلاطة العامة
///    البنيّ — فصار بقرص بنيّ الهوية 8B5A3C بأيقونة بيضاء كسائر غير
///    المثبتة بمجموعتها (القرص المصدر الواحد يعطيها القرص العام).
/// 2. **المثبتة وحدها تتميز**: بلاطة المجموعة المثبتة بقرص كريمي
///    D4A57E بأيقونة قهوة 5A3E28 مع الدبوس — ولا دبوس على نسخة
///    المفضلة (س397 القائم).
/// 3. **الوضع الليلي بلا مساس**: النسخة والمفتوحة غير المثبتة بحاوية
///    الثيمة القائمة (primaryContainer) والمثبتة بالثانية (secondaryContainer)
///    كما كانت — فالتغيير نهاري حصراً.
///
/// كُتبت حمراء أولاً بعرف الدفعات القائم — نمط inMemorySyncClose حصراً
/// والضخّات الموحدة بعد كل فعل (درس س22..س26).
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

  /// ثيمة بذرة فاتحة — أي ثيمة نهارية تكفي: ألوان القرص النهارية
  /// ثوابت هوية معتمدة لا مشتقة بذرة، والحاوية الفاتحة القديمة تتميز
  /// عنها فمحك التغيير صادق.
  ThemeData lightTheme() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E6FDB),
          brightness: Brightness.light,
        ),
      );

  ThemeData darkTheme() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E6FDB),
          brightness: Brightness.dark,
        ),
      );

  /// لون دائرة القرص (الحاوية المحيطة بالأيقونة) بمفتاحه البنيوي —
  /// القرص مصدر واحد فمفتاحه واحد.
  Color discColorOf(WidgetTester tester, String k) =>
      (tester.widget<Container>(find.byKey(ValueKey(k)))
              .decoration as BoxDecoration)
          .color!;

  /// لون أيقونة القرص بمفتاحه البنيوي.
  Color? discIconColorOf(WidgetTester tester, String k) {
    final icon = find
        .descendant(
          of: find.byKey(ValueKey(k)),
          matching: find.byType(Icon),
        )
        .first;
    return tester.widget<Icon>(icon).color;
  }

  /// تمرير القرص إلى المسرح قبل فحصه (السرد كسول — عرف س-81).
  Future<void> scrollTo(WidgetTester tester, String k) async {
    await tester.scrollUntilVisible(
      find.byKey(ValueKey(k)),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
  }

  group('س424: المفضلة باللون العام والمثبتة وحدها تتميز', () {
    testWidgets('نهاراً: نسخة المفضلة بقرص البلاطة العام البني بأيقونة بيضاء',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['sales'],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(MaterialApp(
          theme: lightTheme(),
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);
      final s =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!.colorScheme;

      // نسخة المفضلة أولاً (أعلى الشاشة): بقرص بنيّ الهوية 8B5A3C
      // بأيقونة بيضاء — القرص العام نفسه لا حاوية الثيمة الفاتحة.
      expect(discColorOf(tester, 'favorite_disc_sales'), kLightIdentityBrown,
          reason: 'س424: نسخة المفضلة بقرص البلاطة العام بنيّ الهوية');
      expect(discColorOf(tester, 'favorite_disc_sales'), isNot(s.primaryContainer),
          reason: 'س424: لا حاوية الثيمة الفاتحة على نسخة المفضلة بعد اليوم');
      expect(discIconColorOf(tester, 'favorite_disc_sales'),
          kLightUnpinnedDiscIconWhite,
          reason: 'س424: أيقونة نسخة المفضلة بيضاء على البني كالعموم');
      expect(
          find.descendant(
              of: find.byKey(const Key('home_favorites')),
              matching: find.byKey(const ValueKey('pinned_badge_sales'))),
          findsNothing,
          reason: 'س397 القائم: لا دبوس على نسخة المفضلة');

      // والمثبتة (المبيعات) بمجموعتها: القرص الكريمي D4A57E بأيقونة
      // قهوة 5A3E28 مع الدبوس — التمييز للمثبتة وحدها (س418 القائم).
      await scrollTo(tester, 'module_disc_sales');
      expect(discColorOf(tester, 'module_disc_sales'), kLightPinnedIconBrown,
          reason: 'س418 القائم: قرص المثبتة الكريمي على بلاطة مجموعتها');
      expect(discIconColorOf(tester, 'module_disc_sales'),
          kLightPinnedDiscIconCoffee,
          reason: 'س418 القائم: أيقونة المثبتة قهوة داكنة على الكريمي');
      expect(find.byKey(const ValueKey('pinned_badge_sales')), findsOneWidget,
          reason: 'الدبوس على بلاطة المجموعة المثبتة وحدها');

      // وأخوها غير المثبت (المستودعات): بالقرص العام نفسه — فالمفضلة
      // والعموم قرص واحد والمثبتة وحدها شاذّة التمييز.
      await scrollTo(tester, 'module_disc_warehouses');
      expect(discColorOf(tester, 'module_disc_warehouses'), kLightIdentityBrown,
          reason: 'س418 القائم: قرص غير المثبتة بنيّ الهوية');
      expect(discIconColorOf(tester, 'module_disc_warehouses'),
          kLightUnpinnedDiscIconWhite,
          reason: 'س418 القائم: أيقونة غير المثبتة بيضاء على البني');
    });

    testWidgets('ليلاً: بلا مساس — النسخة والعموم بحاوية الثيمة القائمة',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['sales'],
      });
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(MaterialApp(
          theme: darkTheme(),
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);
      final s =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!.colorScheme;

      expect(discColorOf(tester, 'favorite_disc_sales'), s.primaryContainer,
          reason: 'س424: الليلي بلا مساس — النسخة بحاوية الثيمة القائمة');
      await scrollTo(tester, 'module_disc_sales');
      expect(discColorOf(tester, 'module_disc_sales'), s.secondaryContainer,
          reason: 'س397/س399 القائم: المثبتة ليلاً باللون الثاني');
      await scrollTo(tester, 'module_disc_warehouses');
      expect(discColorOf(tester, 'module_disc_warehouses'), s.primaryContainer,
          reason: 'س424: الليلي بلا مساس — غير المثبتة بحاوية الثيمة القائمة');
    });
  });
}
