import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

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
///    الحالة الفارغة القائم على العائلة ذاتها («الفراغ ليس دلالة» —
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
      expect(discColorOf(tester, 'module_disc_sales'), s.primaryContainer,
          reason: 'س399: الأساس الموحد عائلة الهوية');

      // الأطراف (كانت عائلة العلاقات الثانوية): صارت بالأساس الموحد.
      await scrollTo(tester, 'module_disc_parties');
      expect(discColorOf(tester, 'module_disc_parties'), s.primaryContainer,
          reason: 'س399: سقطت فئة العلاقات — الثاني للتثبيت حصراً');
      expect(discColorOf(tester, 'module_disc_parties'),
          isNot(s.secondaryContainer),
          reason: 'لا ثانوية لهوية وحدة بعد اليوم');

      // الأصناف (كانت عائلة المحايدة): صارت بالأساس الموحد.
      await scrollTo(tester, 'module_disc_items');
      expect(discColorOf(tester, 'module_disc_items'), s.primaryContainer,
          reason: 'س399: سقطت فئة المحايدة — الأساس واحد للكل');

      // والبلاطة الموحدة (كانت محايدة كذلك): بالأساس الموحد أيضاً.
      await scrollTo(tester, 'module_disc_roles');
      expect(discColorOf(tester, 'module_disc_roles'), s.primaryContainer,
          reason: 'الأساس يشمل الإدارة والنظام');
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
      final s =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!.colorScheme;

      // المثبتة (الأصناف) بمجموعتها: القرص بالثاني والدبوس معه (س397 القائم).
      await scrollTo(tester, 'module_disc_items');
      expect(discColorOf(tester, 'module_disc_items'), s.secondaryContainer,
          reason: 'س397/س399: الثاني علامة المثبتة بمجموعها');
      expect(find.byKey(const ValueKey('pinned_badge_items')), findsOneWidget,
          reason: 'الدبوس على بلاطة المجموعة المثبتة');

      // نسخة المفضلة: بالأساس العام لا بلون التثبيت — ولا دبوس عليها
      // (هي ذاتها مصدر الوصول هناك، والعلامة على الأصل بمجموعته).
      expect(discColorOf(tester, 'favorite_disc_items'), s.primaryContainer,
          reason: 'س399: النسخة بالأساس العام — لا لون تثبيت عليها');
      expect(
          find.descendant(
              of: find.byKey(const Key('home_favorites')),
              matching: find.byKey(const ValueKey('pinned_badge_items'))),
          findsNothing,
          reason: 'س397 القائم: لا دبوس على نسخة المفضلة');

      // وأخوها غير المثبت (المستودعات): بالأساس الموحد لا بالمحايد.
      await scrollTo(tester, 'module_disc_warehouses');
      expect(discColorOf(tester, 'module_disc_warehouses'), s.primaryContainer,
          reason: 'س399: غير المثبتة كلها بالأساس الموحد');

      // وغير المثبتة من العلاقات كذلك — فالثاني لا يعود هوية لوحدة.
      await scrollTo(tester, 'module_disc_parties');
      expect(discColorOf(tester, 'module_disc_parties'), s.primaryContainer,
          reason: 'س399: العلاقات بالأساس بعد أن كانت ثانوية');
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
      final s =
          tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!.colorScheme;

      // المحجوبة عن الدور لا تُبنى أصلاً (س395: بلا بلاطة ظاهرة لدوره).
      expect(find.byKey(const ValueKey('module_disc_sales')), findsNothing,
          reason: 'المبيعات خلف صلاحيتها فلا بلاطة لها لهذا الدور');

      // والمفتوحة للأمين (الأصناف): بالأساس الموحد — فالتوحيد يشمل
      // الأدوار المحدودة كالملك تماماً (والمحايد للمعطلة وحدها يبقى
      // حرفاً بالكود — الحارس البنيوي بس225 يشهد فرعه).
      await scrollTo(tester, 'module_disc_items');
      expect(discColorOf(tester, 'module_disc_items'), s.primaryContainer,
          reason: 'س399: الأساس الموحد لكل المفتوحة أياً كان دورها');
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
      final s = tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .theme!
          .colorScheme;

      // نسخة المفضلة: بالأساس العام (بثيمة التطبيق تتطابق القيمتان
      // كما وُثق — فمحك الدور هنا المصدر لا القيمة).
      expect(discColorOf(tester, 'favorite_disc_parties'), s.primaryContainer,
          reason: 'النسخة بالأساس العام');

      // المثبتة (الأطراف) بمجموعتها: بالثاني — والدبوس معه.
      await scrollTo(tester, 'module_disc_parties');
      expect(discColorOf(tester, 'module_disc_parties'), s.secondaryContainer,
          reason: 'الثاني للتثبيت حصراً — بالثيمة الحقيقية كذلك');

      // والمحايدة سابقاً (الأصناف): بالأساس الموحد — محرك الأحمر هنا،
      // وفتح بلاطتها شاهد السلوك القائم (لا يمسه التوحيد).
      await scrollTo(tester, 'module_disc_items');
      expect(discColorOf(tester, 'module_disc_items'), s.primaryContainer,
          reason: 'س399: الأساس الموحد بثيمة التطبيق الحقيقية');
      await tester.tap(find.text('الأصناف'));
      await settle(tester);
      expect(find.byType(ItemsScreen), findsOneWidget,
          reason: 'بلاطة الأصناف فتحت أرشيفها — السلوك قائم');
    });
  });
}
