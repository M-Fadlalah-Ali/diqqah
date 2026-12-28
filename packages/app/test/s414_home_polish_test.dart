import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/app_theme.dart';
import 'package:diqqah_app/home_screen.dart';

import 'boot_gate.dart';
import 'test_guard.dart';

/// اختبارات س414 (جلسة المعالجة س413): لمسات الرئيسية بأمر المالك —
///
/// 1. **الإطار الرفيع** («أريد إطاراً رفيعاً يميز المجموعات ويجمع
///    البلاطات»): الظرف المحكم والتعبئة الخفيفة للمجموعات الأربع
///    والمفضلة — حافة outlineVariant بسُمك 1 وتعبئة surfaceContainerLow
///    وزوايا 12 — كلها أدوار ثيم فلا لون خام خارج الطبقة.
/// 2. **لون الأيقونات النهاري** («جعل الأيقونات في النمط النهاري بلون
///    8b5a3c بدون تثبيت وبعد التثبيت تصبح d4a57e»): غير المثبتة
///    ببنيّ الهوية 8B5A3C والمثبتة بالظل الفاتح D4A57E — والوضع
///    الليلي («حالياً الليلي مقبول فلا تغيير عليه») والمحايد (المعطلة)
///    بألوانهما القائمة لا تمس، والدبوس علامة التثبيت الثانية معه
///    فلا اعتماد على اللون وحده (عرف س397).
///
/// كُتبت حمراء أولاً بعرف الدفعات القائم — الضخّات الموحدة بعد كل فعل.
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

  /// ثيمة بذرة فاتحة — أي ثيمة نهارية تكفي: ألوان الأيقونة النهارية
  /// الجديدة ثوابت هوية معتمدة لا مشتقة بذرة (بعكس أقراص الحاوية).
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

  /// لون أيقونة القرص بمفتاحه البنيوي — القرص مصدر واحد فمفتاحه واحد.
  Color? discIconColorOf(WidgetTester tester, String k) {
    final icon = find
        .descendant(
          of: find.byKey(ValueKey(k)),
          matching: find.byType(Icon),
        )
        .first;
    return tester.widget<Icon>(icon).color;
  }

  /// س418: لون دائرة القرص (الحاوية المحيطة بالأيقونة) بمفتاحه.
  Color? discColorOf(WidgetTester tester, String k) =>
      (tester.widget<Container>(find.byKey(ValueKey(k)))
              .decoration as BoxDecoration)
          .color;

  /// لون حاوية الظرف الرفيع بمفتاحه البنيوي.
  Color frameFillColorOf(WidgetTester tester, String k) =>
      (tester.widget<Container>(find.byKey(ValueKey(k)))
              .decoration as BoxDecoration)
          .color!;

  Future<void> scrollTo(WidgetTester tester, String k) async {
    await tester.scrollUntilVisible(
      find.byKey(ValueKey(k)),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
  }

  group('س414: الإطار الرفيع لمجموعات الرئيسية', () {
    testWidgets('الأقسام الأربعة والمفضلة بأظرفها المحكمة بألوان الثيم',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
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

      for (final id in const [
        'favorites',
        'finance',
        'inventory',
        'relations',
        'admin',
      ]) {
        final frame = find.byKey(ValueKey('home_section_frame_$id'));
        expect(frame, findsOneWidget,
            reason: 'س413: القسم $id محكم بالظرف الرفيع');
        expect(frameFillColorOf(tester, 'home_section_frame_$id'),
            s.surfaceContainerLow,
            reason: 'تعبئة خفيفة من الثيم — لا لون خام خارج الطبقة');
        expect(
            (tester.widget<Container>(frame).decoration as BoxDecoration)
                .border!
                .top
                .color,
            s.outlineVariant,
            reason: 'حافة رفيعة outlineVariant بسُمك 1');
      }
    });
  });

  group('س414: لون الأيقونات النهاري بأمر المالك', () {
    testWidgets('غير المثبتة ببنيّ الهوية 8B5A3C — نهاراً حصراً',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await createManagerWithPassword(db);

      await tester.pumpWidget(MaterialApp(
          theme: lightTheme(),
          home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {})));
      await tester.pumpAndSettle();
      await settle(tester);

      // المبيعات أول المجموعة المالية — فوق طيّ التمرير.
      // س418 (مواصفة القرص المصححة): أيقونة بلاطة غير المثبتة بيضاء
      // على قرص بني الهوية 8B5A3C (تباين 5.8:1).
      expect(discIconColorOf(tester, 'module_disc_sales'),
          kLightUnpinnedDiscIconWhite,
          reason: 'س418: أيقونة غير المثبتة بيضاء على القرص البني —'
              ' كانت بلسان بنيّ الهوية بس414 قبل تصحيح مواصفة القرص');
      expect(discColorOf(tester, 'module_disc_sales'), kLightIdentityBrown,
          reason: 'س418: قرص غير المثبتة بنيّ الهوية 8B5A3C');
      await scrollTo(tester, 'module_disc_items');
      expect(discIconColorOf(tester, 'module_disc_items'),
          kLightUnpinnedDiscIconWhite,
          reason: 'س418: الأصناف غير المثبتة كذلك — أيقونة بيضاء على البني');
      expect(discColorOf(tester, 'module_disc_items'), kLightIdentityBrown,
          reason: 'س418: القرص بنيّ الهوية لكل غير المثبتة نهاراً');
    });

    testWidgets('المثبتة بالظل الفاتح D4A57E — والدبوس معها ونسخة المفضلة بالبنيّ',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'home_quick_access': <String>['items'],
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

      // نسخة المفضلة أولاً (أعلى الشاشة): بأيقونة بيضاء على قرص البلاطة
      // العام البنيّ — س424 (بكلمة المالك «فقط جعل البلاطات في المفضلة
      // بنفس اللون العام»): كانت الأيقونة ببنيّ الهوية على حاوية الثيمة
      // الفاتحة فخالفت قرص العموم — فسُوِيت بالقرص العام (توقع مجمد
      // محدَّث بسند).
      expect(discIconColorOf(tester, 'favorite_disc_items'),
          kLightUnpinnedDiscIconWhite,
          reason: 'س424: أيقونة نسخة المفضلة بيضاء على قرص البلاطة العام');

      await scrollTo(tester, 'module_disc_items');
      // س418: أيقونة المثبتة قهوة داكنة 5A3E28 على قرص كريمي D4A57E
      // (تباين 4.4:1) — كانت الظل الفاتح بس414 قبل تصحيح المواصفة.
      expect(discIconColorOf(tester, 'module_disc_items'),
          kLightPinnedDiscIconCoffee,
          reason: 'س418: أيقونة المثبتة قهوة داكنة على القرص الكريمي — '
              'والدبوس علامة التثبيت الثانية معها فلا اعتماد على اللون وحده');
      expect(discColorOf(tester, 'module_disc_items'),
          kLightPinnedIconBrown,
          reason: 'س418: قرص المثبتة كريمي D4A57E (مواصفة القرص المصححة)');
      expect(find.byKey(const ValueKey('pinned_badge_items')), findsOneWidget,
          reason: 'الدبوس حاضر مع اللون');
    });

    testWidgets('الليلي لا يمس — بأدوار الثيمة كما كان', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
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

      expect(discIconColorOf(tester, 'module_disc_sales'),
          s.onPrimaryContainer,
          reason: 'بكلمته «حالياً الليلي مقبول فلا تغيير عليه» — أدوار '
              'الثيمة كما كانت حرفاً');
    });
  });
}
