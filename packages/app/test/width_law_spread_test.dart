import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/backup_center.dart' as catalog show kAppVersion;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/currencies_screen.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/parties_screen.dart';
import 'package:diqqah_app/transfers_screen.dart';
import 'package:diqqah_app/adaptive.dart';
import 'package:diqqah_app/desktop_shell.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س210 — الدفعة 4 «تعميم قانون العرض على بقية الشاشات
/// وانتقال أرشيف الفواتير للقاعدة الزمنية الموحدة مع بحث م11»
/// بأمر المالك حرفاً:
/// - **القانون معمّم** (بندي القانون الأول والرابع — adaptive.dart):
///   الشاشات المركبة بحاوية DiqqahAdaptiveCenter والقوائم بهامش
///   التكيف الأفقي بقيمته الأساسية المحفوظة — فالقياس الهندسي على
///   العريض 1600 بدقة 1.0 بنمط batch27/28/30 الموثق (س206): البت
///   الأيسر للمحتوى 400 بالضبط (نصف الفائض 800)، وعلى الضيّق
///   (سطح الاختبار الافتراضي 800 ≤ الحد) القيم الأصلية حرفاً
///   فلا موضع مختبر يتحرك (الحد الصادق للقانون الموثق س205/س209).
/// - **القاعدة الزمنية الموحدة للأرشيف** (قرار س208 الموثق —
///   «الجاهز لحظي والمكتوب بزر عرض» بامتداد D-077): الاختيار
///   الجاهز بالمنسدلات يعيد التحميل لحظياً بنمط الطلبات، والحقل
///   المكتوب والمدى ينتظران زر «عرض».
/// - **بحث م11** (نمط بحث الأطراف س206 حرفاً): العنوان الدائم
///   والأيقونة المسبقة، والرشّح بألسنة العرض الثلاثة بتطبيع المجال
///   الموثق D-064، والمطبوع والمصدّر صورة العرض ذاتها (F-166).
/// - **الإصدار**: التثبيت الصلب انتقل من s209 إليه بنمط انتقاله
///   من s208 إلى s209.
///
/// الوصول بالتمرير لا الافتراض (درس D-098) وضخّات محدودة لا
/// pumpAndSettle على القوائم (درس س22..س26) والقوائم المنسدلة لا
/// تستقبل اللمس قبل اكتمال حركة دخولها (درس س207 الموثق).
void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 2800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// ضخّات الجاهزية المعتمدة بعد pumpWidget — المستقبلات اللحظية
/// تكتمل بضخّات الزمن الثابتة (نمط اختبارات الفواتير الموثق).
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  group('س210 — تعميم قانون العرض على بقية الشاشات', () {
    testWidgets('الأطراف على العريض 1600 (بُدّل حكمه بس329/شل العمودين): '
        'المهاجرة سقط توسيطها فسكنت عمود الشل بهامشها الأساسي',
        (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: PartiesScreen(db: db)));
      await _settle(tester);

      // س329 (مسار التجربة الموحد): هجرة سجل الأطراف إلى شل العمودين
      // أسقطت التوسيط عنه كما الطلبات بس299 والسندات بس327 بنص القرار
      // ذاته («الغلاف والتوسيط يزولان عن الشاشات المهاجرة» — العرض
      // الواسع يُستثمر عمودين لا يُحصر عموداً) — فالقائمة وحقل بحثها
      // يسكنان عمودهما الأول بهامشهما الأساسي لا بهامش نصف الفائض.
      expect(find.byType(DiqqahDesktopShell), findsOneWidget,
          reason: 'س329: سجل الأطراف مهاجر إلى شل العمودين');
      final search = tester.getRect(
          find.widgetWithText(TextField, 'بحث بالاسم أو الرقم أو الهاتف'));
      expect(search.left, kDiqqahAdaptiveBaseMargin,
          reason: 'س329: التوسيط سقط — هامش أساسي لا نصف فائض 400 '
              '(القانون موطّن بعمود الشل الأول — القرار الفرعي بس299)');
    });

    testWidgets('الأطراف على الضيّق 800 (حد القانون): القيم الأصلية '
        'حرفاً — البت الأيسر 12 فلا موضع مختبر يتحرك', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: PartiesScreen(db: db)));
      await _settle(tester);

      final search = tester.getRect(
          find.widgetWithText(TextField, 'بحث بالاسم أو الرقم أو الهاتف'));
      expect(search.left, 12,
          reason: 'الضيّق عند الحد وأدنه يمرر الابن كما هو — '
              'الهامش الأساسي 12 الموثق');
    });

    testWidgets('أرشيف الفواتير على العريض 1600: الشريط العلوي بأيقونتيه '
        '— والجسم للقائمة وحده بلا سطر فلاتر (D-273)', (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(
          MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
      await _settle(tester);

      // س250 (D-273 — «ضغط ما يعرض قدر الإمكان»): قسم فلاتر الجسم زال —
      // عدسة البحث وقُمع الفلاتر بالشريط العلوي والقائمة وحدها بالجسم،
      // والقائمة بهامش التكيف الأفقي (م06) وبدون فيض على العريض.
      expect(find.byKey(const ValueKey('archive_search_open')),
          findsOneWidget,
          reason: 'عدسة البحث بالشريط العلوي');
      expect(find.byKey(const ValueKey('archive_filter_funnel')),
          findsOneWidget,
          reason: 'قُمع الفلاتر بالشريط العلوي');
      expect(find.widgetWithText(TextField, 'بحث بالطرف أو الرقم'),
          findsNothing,
          reason: 'لا حقل بحث بالجسم — خلف العدسة');
      expect(find.byKey(const ValueKey('date_range_from_field')),
          findsNothing,
          reason: 'لا شريط مدى بالجسم — خلف القُمع');
      expect(tester.takeException(), isNull,
          reason: 'القائمة على العريض بنية موثوقة — لا فيض RenderFlex');
    });

    testWidgets('دخان العريض 1600 على القوائم المموّهة بالهامش: '
        'التحويلات والعملات تبنى بلا فيض ولا استثناء', (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: TransfersScreen(db: db)));
      await _settle(tester);
      await tester.pumpWidget(MaterialApp(home: CurrenciesScreen(db: db)));
      await _settle(tester);
      expect(tester.takeException(), isNull,
          reason: 'القانون على العريض بنية موثوقة — لا فيض RenderFlex');
    });
  });

  group('س210 — القاعدة الزمنية الموحدة على أرشيف الفواتير', () {
    testWidgets('الاختيار الجاهز بالمنسدلة يعيد التحميل لحظياً بنمط '
        'الطلبات — المسودات فارغة بلا ضغطة عرض والمرحّلة تعود',
        (tester) async {
      // س250 (D-273): عرض كبير — رقائق الحالة (القسم الثالث) ظاهرة.
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // س484: بذرة الدورة مؤرخة ماضية (2026) فلا تغيب عن القائمة التي
      // لا ترى ما بعد اليوم (درس رأس السنة).
      await freezeFiscalYear(db);
      await seedKnownCycle(db);

      await tester.pumpWidget(
          MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
      await _settle(tester);
      // دورة البذرة: فاتورتان مرحّلتان حصراً (الشراء والبيع).
      expect(
          find.textContaining('26000001'),
          findsNWidgets(2),
          reason: 'س245/D-260: بطاقتا الدورة برقميهما المتطابقين '
              '(تسلسلان مستقلان D-080) — الرقم وحده بادئ السطر');

      // س250 (D-273): فلتر الحالة انتقل رقاقة إلى ورقة القُمع — القُمع
      // يفتحها والرقاقة تطبق لحظتها (لا زر عرض ولا حركة قائمة منسدلة).
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey('filter_chip_state_draft')));
      await _settle(tester);
      expect(
          find.text('لا فواتير بعد — أضف أول فاتورة بزر «فاتورة جديدة»'),
          findsOneWidget,
          reason: 'الرقاقة الجاهزة لحظية — المسودات لا دورة بذرة فيها');

      // والعودة للمرحّلة لحظياً كذلك — فاتورتا الدورة تعودان، ثم تُغلق
      // الورقة قبل عدّ أيقونات البطاقات (رقاقة النوع للشراء داخل الورقة
      // تحمل أيقونتها فتُعدّ لو كانت باقية — س250/D-273).
      await tester.tap(find.byKey(const ValueKey('filter_chip_state_posted')));
      await _settle(tester);
      await tester.tapAt(const Offset(5, 5));
      await _settle(tester);
      expect(
          find.byIcon(Icons.shopping_cart_outlined),
          findsOneWidget,
          reason: 'الشراء المرحّل يعود لحظياً بلا ضغطة عرض (س210) — '
              'وس245/D-260: تمييز البطاقة بأيقونة نوعها');
      expect(find.byIcon(Icons.receipt_outlined), findsNothing,
          reason: 'البيع بعد قبض نصفه حالته المشتقة «جزئية» لا «مرحّلة» '
              '(لسان س-86 الموثق) فلا يمر بفلتر المرحّلة أصلاً');
    });

    testWidgets('بحث م11: المكتوب ينتظر زر «عرض» (D-077) والرشّح '
        'بتطبيع المجال D-064 — «امل» تلتقي «الأمل»', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(
          MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
      await _settle(tester);

      // س250 (D-273): حقل البحث خلف عدسة الشريط العلوي — الفتح يقيمه
      // مكان العنوان (والإغلاق يمسح كلمته فلا شرط خفي).
      await tester.tap(find.byKey(const ValueKey('archive_search_open')));
      await _settle(tester);
      expect(find.byKey(const ValueKey('archive_search_field')),
          findsOneWidget,
          reason: 'العدسة أقامت حقل البحث مكان العنوان');
      expect(find.byIcon(Icons.search), findsWidgets,
          reason: 'الأيقونة المسبقة بحقل البحث');

      // الكتابة وحدها لا تعيد التحميل — القاعدة الزمنية الموحدة.
      await tester.enterText(
          find.byKey(const ValueKey('archive_search_field')), 'امل');
      await _settle(tester);
      expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget,
          reason: 'الكتابة لا تُطبَّق — الجاهز لحظي والمكتوب بزر عرض '
              'وس245/D-260: تمييز البطاقة بأيقونة نوعها');

      // س234 (D-234 — المرحلة ب/3): زر عرض رُفع — التطبيق الفوري
      // بتأخير قصير: مرور نصف الثانية بعد الكتابة يطبق البحث بتطبيع
      // المجال (الأمل بلا همزة تلتقي) بلا أي ضغطة.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(Icons.receipt_outlined), findsOneWidget,
          reason: 'بيع «عميل الأمل» يطابق «امل» بعد التطبيع (D-064)');
      expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing,
          reason: 'شراء «مورد الشرق» خارج المطابقة — والعرض صورة '
              'القائمة فالمطبوع والمصدّر معها (F-166)');

      // والفراغ المُرشَّح بلسانه الموثق — لا نتائج مطابقة.
      await tester.enterText(
          find.byKey(const ValueKey('archive_search_field')),
          'لا شيء بهذا الاسم');
      // س234: التطبيق الفوري — مرور التأخير القصير يطبق البحث بلا ضغطة.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('لا نتائج مطابقة للبحث ضمن العرض الحالي'),
          findsOneWidget);
    });
  });

  group('س210 — الإصدار', () {
    test('حارس المطابقة: pubspec↔كتالوج الإصدار بتساوي (س210 — '
        'والتثبيت الصلب انتقل من s210 إلى s211 بنمط انتقاله الموثق)',
        () {
      // التثبيت الصلب انتقل من s210 إلى s211 بنمط انتقاله من
      // s208 إلى s209 إلى s210 — فs210 صار حارس مطابقة
      // pubspec↔الكتالوج بلا تثبيت صلب.
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final line = pubspec
          .split('\n')
          .firstWhere((l) => l.startsWith('version:'));
      final pinned = line.split('+').last.trim();
      expect(catalog.kAppVersion.split('+').last, pinned,
          reason: 'versionCode واحد بpubspec والكتالوج');
    });
  });
}
