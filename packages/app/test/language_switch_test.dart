// اختبارات س238 — المرحلة د-1 (D-241): اللغتان — وكيل S زمن التشغيل
// والإنكليزية الكاملة وسلسلة حسم «لغة لكل مستخدم مع احتياط الجهاز»
// والمبدّلان (الإعدادات وبوابة الدخول) وعكس الاتجاه تلقائياً.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/device_gate_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/l10n/language_prefs.dart';
import 'package:diqqah_app/settings/language_section.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// س238: جذر مصغّر بنمط main — منبّه اللغة على الجذر والمحلية والاتجاه
/// تبعانه حرفاً (فيختبر المبدّلان على مسارهما الإنتاجي الحقيقي).
Widget _miniRoot(Widget home) => ValueListenableBuilder<String>(
      valueListenable: uiLanguage,
      builder: (context, languageCode, _) => MaterialApp(
        locale: Locale(languageCode),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: home,
      ),
    );

void main() {
  installTestTimeoutGuard();

  setUp(() {
    // عربية بين الاختبارات — كل اختبار يبدأ من لغة المنشأ.
    applyUiLanguage('ar');
  });

  group('س238/الوكيل: S زمن التشغيل بين الفهرسين', () {
    test('الثوابت والقوالب تتبع اللغة الفعالة بالاتجاهين', () {
      expect(S.itemLabel, 'الصنف');
      expect(S.amountWith('5'), 'المبلغ 5');
      applyUiLanguage('en');
      expect(S.languageCode, 'en');
      expect(S.isEnglish, isTrue);
      expect(S.itemLabel, 'Item');
      expect(S.amountWith('5'), 'Amount 5');
      // عربيّة أسماء اللغتين بلسانيهما في الفهرسين معاً.
      expect(S.languageArabicName, 'العربية');
      expect(S.languageEnglishName, 'English');
      applyUiLanguage('ar');
      expect(S.itemLabel, 'الصنف');
      expect(S.isEnglish, isFalse);
    });

    test('كل قيمة غير en عربية (نمط themeModeOf الموثق)', () {
      applyUiLanguage('de');
      expect(S.languageCode, 'ar');
      applyUiLanguage('EN');
      expect(S.languageCode, 'ar');
    });
  });

  group('س238/السلسلة: لغة لكل مستخدم مع احتياط الجهاز', () {
    test('الشخصي فالعام فمحلية الجهاز فالعربية — بالترتيب', () {
      expect(resolveUiLanguage(userChoice: 'en'), 'en');
      expect(resolveUiLanguage(userChoice: 'ar'), 'ar');
      // الشخصي يغلب العام ومحلية الجهاز.
      expect(resolveUiLanguage(
          userChoice: 'ar', deviceChoice: 'en'), 'ar');
      // بلا شخصي: العام.
      expect(resolveUiLanguage(deviceChoice: 'en'), 'en');
      // بلا شخصي ولا عام: محلية الجهاز.
      expect(resolveUiLanguage(deviceLocale: const Locale('en')), 'en');
      expect(resolveUiLanguage(deviceLocale: const Locale('ar')), 'ar');
      // لا شيء: العربية (لغة المنشأ).
      expect(resolveUiLanguage(deviceLocale: const Locale('fr')), 'ar');
      // قيمة غريبة في أي مفسر: كأنها غائبة.
      expect(resolveUiLanguage(
          userChoice: 'de', deviceChoice: 'fr',
          deviceLocale: const Locale('en')), 'en');
    });

    testWidgets('المفتاحان في القاعدة: العام لكل مستخدم والشخصي لصاحبه',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      expect(await db.uiLanguageGlobal(), isNull,
          reason: 'الافتراضي بلا اختيار — السلسلة تسقط على الجهاز');
      await db.setUiLanguageGlobal('en');
      expect(await db.uiLanguageGlobal(), 'en');
      // الانحراف يُرجع عربية بلا استثناء.
      await db.setUiLanguageGlobal('de');
      expect(await db.uiLanguageGlobal(), 'ar');

      final user = await db.createManager(
          name: 'مدير', login: 'manager', passwordHash: 'x');
      expect(await db.uiLanguageOfUser(user), isNull);
      await db.setUiLanguageOfUser(user, 'en');
      expect(await db.uiLanguageOfUser(user), 'en');
    });

    testWidgets('الحسم من القاعدة: الشخصي يغلب، والجهاز ثم محليته',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final user = await db.createManager(
          name: 'مدير', login: 'manager', passwordHash: 'x');
      // بلا مفاتيح: محلية الجهاز المحقونة فالعربية.
      expect(
          await resolveUiLanguageFromDb(db,
              userId: user, deviceLocale: const Locale('en')),
          'en');
      // المفتاح العام يغلب محلية الجهاز.
      await db.setUiLanguageGlobal('ar');
      expect(
          await resolveUiLanguageFromDb(db,
              userId: user, deviceLocale: const Locale('en')),
          'ar');
      // والشخصي يغلب الجميع.
      await db.setUiLanguageOfUser(user, 'en');
      expect(
          await resolveUiLanguageFromDb(db,
              userId: user, deviceLocale: const Locale('ar')),
          'en');
    });
  });

  group('س238/الواجهة: المبدلان وعكس الاتجاه', () {
    testWidgets('بطاقة الإعدادات تكتب مفتاح المستخدم وتقلب الاتجاه '
        'والنصوص فوراً', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final seededUser = await db.createManager(
          name: 'مدير', login: 'manager', passwordHash: 'x');
      await db.setCurrentUserId(seededUser);

      await tester.pumpWidget(_miniRoot(
          Scaffold(body: SingleChildScrollView(child: LanguageSection(db: db)))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // البطاقة بلسانها واسمَي اللغتين بلسانيهما.
      expect(find.text(S.languageDirectionTitle), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      // الاتجاه يميناً (عربية افتراضاً).
      Directionality dirOf() => tester
          .widget<Directionality>(find.byType(Directionality).first);
      expect(dirOf().textDirection, TextDirection.rtl);

      // اختيار الإنكليزية — الجذر يستيقظ فالنصوص والاتجاه معاً.
      await tester.tap(find.text('English'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(S.languageCode, 'en');
      expect(find.text('Language and direction'), findsOneWidget,
          reason: 'عنوان البطاقة انقلب إنكليزياً بإعادة بناء الجذر');
      expect(dirOf().textDirection, TextDirection.ltr,
          reason: 'عكس الاتجاه تلقائياً بالمحلية');
      // المفتاح الشخصي كُتب لصاحب الجلسة الجاري.
      final user = await db.currentUser();
      expect(await db.uiLanguageOfUser(user!.id), 'en');

      // والعودة إلى العربية تعيد كل شيء.
      await tester.tap(find.text('العربية'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(S.languageCode, 'ar');
      expect(dirOf().textDirection, TextDirection.rtl);
      expect(await db.uiLanguageOfUser(user.id), 'ar');
    });

    testWidgets('مبدّل بوابة الدخول يكتب المفتاح العام ويقلب البوابة '
        'كلها (رابعة قائمة الصفر)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final manager = await db.createManager(
          name: 'مدير', login: 'manager', passwordHash: 'x');
      await db.setCurrentUserId(manager);
      await db.lockSession();

      await tester.pumpWidget(_miniRoot(DeviceGateScreen(
        db: db,
        hasherIterations: 50,
        onUnlocked: () {},
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // البوابة بلسانها العربي قبل الدخول، والمبدّل باسمَي اللغتين.
      expect(find.byKey(const ValueKey('gate_login_field')), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);

      await tester.tap(find.text('English'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(S.languageCode, 'en');
      // المفتاح العام (لغة الجهاز المعتمدة قبل أي مستخدم).
      expect(await db.uiLanguageGlobal(), 'en');
      // والبوابة ذاتها انقلبت — نصوصها المستخرجة إلى الفهرس تتبع.
      // (س240/D-243: العنوان البارز ألغاه الدمج — المسبار سطر الجلسة
      // الظاهر بلسان الفهرس: 'Device gate' صار 'Sign in'.)
      expect(find.text('Sign in'), findsOneWidget,
          reason: 'بوابة الجهاز صفر نص مضمن فتتبع لغتها الفهرس حرفاً');

      // عودة سريعة للعربية للنظافة.
      await tester.tap(find.text('العربية'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(S.languageCode, 'ar');
    });
  });
}
