import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/reports_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات شاشة التقارير — دفعة م1 (6-ب) على السيناريوهات المعروضة
/// س-79..س-84 (06 §1-ح) بقرارات D-091..D-093، وبأرقام الدورة المعروفة
/// نفسها من reports_flow_test (ضخ 5,000.00 فشراء 1,000.00 فبيع 900.00
/// فقبض 500.00 فعجز 50.00).
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle —
/// درس س22..س26 الموثق: المؤشر الوامض وتدفقات drift يمنعان الاستقرار
/// أبداً، والإغلاق عادي في الteardown بلا رقصة ضخّات.
void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار — dart_test.yaml لا يسري
  // على testWidgets (درس الجولات 124..128 الموثق في test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // س206: الوصول بالتمرير لا الافتراض (درس D-098) — تنظيم م09 أطال
  // قائمة التقارير بأقسامها فما بعد الطيّة غائب عن شجرة العناصر.
  Future<void> _scrollToText(WidgetTester tester, String text) async {
    for (var i = 0; i < 14 && find.text(text).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pump();
    }
    final f = find.text(text);
    if (f.evaluate().isNotEmpty) {
      await tester.ensureVisible(f.last);
      await tester.pump();
    }
  }

  testWidgets('س-79/س-80: قائمة التقارير تفتح ميزان المراجعة بمجموعيه '
      '8,050.00/8,050.00 وبشارة التوازن وبأرصدة الدورة المعروفة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // س206: القائمة أطالت بأقسام م09 — آخر البنود بالوصول بالتمرير
    // ثم العودة للميزان قبل لمسه (الكسل يبني نطاق السحبة لا ما بعدها).
    await _scrollToText(tester, 'تقرير المشتريات');
    expect(find.text('تقرير المشتريات'), findsOneWidget);
    await _scrollToText(tester, 'الفترات والإقفال');
    expect(find.text('الفترات والإقفال'), findsOneWidget);
    // العودة إلى القمة بسحبة كبيرة — القائمة تبقى القائمة ذاتها والكسل
    // يعيد بناء رأسها بعد السحبة (لا pumpWidget ثانية).
    await tester.drag(find.byType(ListView).first, const Offset(0, 4000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('ميزان المراجعة'), findsOneWidget);

    await tester.tap(find.text('ميزان المراجعة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // المجمعان كما هما (F-068) — نص واحد يحمل الرقمين معاً
    expect(find.textContaining('8,050.00'), findsOneWidget);
    expect(find.textContaining('الميزان متوازن'), findsOneWidget);
    // أرصدة الصفوف المعروفة: الصندوق 5,450.00 والعملاء 400.00 والمخزون
    // 400.00 وموردون 1,000.00 ورأس المال 5,000.00
    expect(find.textContaining('1111'), findsOneWidget);
    expect(find.textContaining('5,450.00'), findsOneWidget);
    expect(find.textContaining('400.00'), findsNWidgets(2));
    expect(find.textContaining('1,000.00'), findsNWidgets(3),
        reason: 'مدين المخزون ودائن الموردين ورصيدهما');
    expect(find.textContaining('5,000.00'), findsNWidgets(2),
        reason: 'دائن رأس المال ورصيده');
    // والحساب الغائب لا صف له (لا 42 ولا 58 في هذه الدورة)
    expect(find.textContaining('58 '), findsNothing);
  });

  testWidgets('س-81: تقرير الصناديق برصيد 5,450.00 وعمله وحسابه الورقي',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // س367: توسيع باب التقارير المالية أطال القائمة (تظهر القائمتان بلا
    // جلسة بعرف س332) فهبط البند تحت الطية — تمرير قبل اللمس بعرف س206
    // (كما يفعل اختبار الذمم أدناه).
    await _scrollToText(tester, 'تقرير الصناديق');
    await tester.tap(find.text('تقرير الصناديق'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('5,450.00'), findsOneWidget,
        reason: '5,000.00 ضخ + 500.00 قبض − 50.00 عجز');
    // س205 م07: صفوف الصناديق أعمدةً — الحساب والعملة والحالة كلٌ
    // بعموده، والنشط بلسانه الصريح لا بالسكتة (حد موثق بالدفعة).
    expect(find.text('1111'), findsOneWidget);
    expect(find.text('SYP'), findsOneWidget);
    expect(find.text('نشط'), findsOneWidget,
        reason: 'عمود الحالة ظاهر — والصندوق نشط');
  });

  testWidgets('س-81: الذمم بالاتجاهين — «هم يدينون لنا» 400.00 و«نحن '
      'مدينون لهم» 1,000.00', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // س206: البند أسفل الطيّة بعد تنظيم م09 — تمرير قبل اللمس.
    await _scrollToText(tester, 'الذمم المدينة والدائنة');
    await tester.tap(find.text('الذمم المدينة والدائنة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('عميل الأمل'), findsOneWidget);
    expect(find.text('هم يدينون لنا'), findsOneWidget);
    expect(find.textContaining('400.00'), findsOneWidget);
    expect(find.text('مورد الشرق'), findsOneWidget);
    expect(find.text('نحن مدينون لهم'), findsOneWidget);
    expect(find.textContaining('1,000.00'), findsOneWidget);
  });

  testWidgets('س-82: المخزون 4×400.00 ومتوسط العرض 100.00', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // س206: البند أسفل الطيّة بعد تنظيم م09 — تمرير قبل اللمس.
    await _scrollToText(tester, 'تقرير المخزون');
    await tester.tap(find.text('تقرير المخزون'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Z-100'), findsOneWidget);
    expect(find.textContaining('4 × 400.00'), findsOneWidget);
    expect(find.textContaining('100.00'), findsOneWidget,
        reason: 'المتوسط عرضاً بالرسة المعتمدة');
  });

  testWidgets('س-83: الحركة البيعية بمدى صحيح تعطي 6×900.00، والمدى '
      'المقلوب رفضه قبل القاعدة، والمدى الغائب رسالة لا صمت', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final year = await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // س206: البند أسفل الطيّة بعد تنظيم م09 — تمرير قبل اللمس.
    await _scrollToText(tester, 'مبيعات وحركة الأصناف');
    await tester.tap(find.text('مبيعات وحركة الأصناف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // مدى صحيح يشمل مارس
    await tester.enterText(
        find.byType(TextField).at(0), '$year-01-01');
    await tester.enterText(
        find.byType(TextField).at(1), '$year-12-31');
    // س235: زر عرض رُفع — التطبيق الفوري بديبونس قصير بعد آخر حرف.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Z-100'), findsOneWidget);
    expect(find.textContaining('بيع 6 × 900.00'), findsOneWidget);
    expect(find.textContaining('الصافي 6 × 900.00'), findsOneWidget);

    // المدى المقلوب يُرفض قبل لمس القاعدة برسالة مدقق المجال
    await tester.enterText(
        find.byType(TextField).at(0), '$year-05-10');
    await tester.enterText(
        find.byType(TextField).at(1), '$year-05-01');
    // س235: زر عرض رُفع — التطبيق الفوري بديبونس قصير بعد آخر حرف.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('مقلوب'), findsOneWidget);

    // مدى غائب: صفر صفوف برسالة لا خطأ (س-75)
    await tester.enterText(
        find.byType(TextField).at(0), '$year-01-01');
    await tester.enterText(
        find.byType(TextField).at(1), '$year-01-02');
    // س235: زر عرض رُفع — التطبيق الفوري بديبونس قصير بعد آخر حرف.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('لا حركة في هذا المدى'), findsOneWidget);
  });

  testWidgets('س-84: تقرير المشتريات المستقل — شراء 10×1,000.00 بصافيه',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final year = await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // س206: البند أسفل الطيّة بعد تنظيم م09 — تمرير قبل اللمس.
    await _scrollToText(tester, 'تقرير المشتريات');
    await tester.tap(find.text('تقرير المشتريات'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(
        find.byType(TextField).at(0), '$year-01-01');
    await tester.enterText(
        find.byType(TextField).at(1), '$year-12-31');
    // س235: زر عرض رُفع — التطبيق الفوري بديبونس قصير بعد آخر حرف.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Z-100'), findsOneWidget);
    expect(find.textContaining('شراء 10 × 1,000.00'), findsOneWidget);
    expect(find.textContaining('الصافي 10 × 1,000.00'), findsOneWidget);
    expect(find.textContaining('مردود 0'), findsOneWidget,
        reason: 'لا مردود شراء في هذه الدورة — العمود ظاهر بصفره');
  });
}
