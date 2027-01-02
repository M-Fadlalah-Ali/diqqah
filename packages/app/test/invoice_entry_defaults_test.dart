import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/vouchers_screen.dart';
import 'package:diqqah_app/reports_screen.dart';
import 'package:diqqah_app/input_formatters.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات دفعة (9) «تكميلات التجربة الأولى» — س-117..س-122 وقراراتها
/// D-112..D-117 بلفظ المالك واعتماده «ابدأ التنفيذ» (س40) — بنمط
/// القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle إلا
/// للقوائم المنسدلة (درس س22..س26)، والحكم بنصوص فريدة (درس س35).
///
/// نقاط المالك الحرفية التي أنجبت هذه الدفعة: «ألا أستطيع إدخال خصم
/// 3.5٪؟» و«التاريخ في التقارير غير محدد» و«لم يحدث التطبيق الكمية
/// المتاحة» و«افتقدت في الفواتير إجمالي السطر» و«رصيد الصندوق في
/// السندات غير موجود».
void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار — dart_test.yaml لا يسري
  // على testWidgets (درس الجولات 124..128 الموثق في test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// درس السرد الكسول: ListView يبني الظاهر حصراً — التمرير حتى يظهر
  /// النص المطلوب قبل لمسه، وتحصين ensureVisible قبل الضغط (درس ج4).
  Future<void> _scrollToText(WidgetTester tester, String text) async {
    for (var i = 0; i < 10 && find.text(text).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pump();
    }
    final f = find.text(text);
    if (f.evaluate().isNotEmpty) {
      await tester.ensureVisible(f.last);
      await tester.pump();
    }
  }

  test('D-112: قارئ النسبة ×100 ومنسّق الفاصلة العشرية نقياً', () {
    expect(parsePercentRate100('3.5'), 350);
    expect(parsePercentRate100('2.75'), 275);
    expect(parsePercentRate100('10'), 1000);
    expect(parsePercentRate100('100'), 10000);
    expect(parsePercentRate100(''), 0, reason: 'الفراغ بلا خصم');
    expect(parsePercentRate100('3,5'), 350, reason: 'الفاصلة العربية توحَّد');
    expect(parsePercentRate100('3٫5'), 350, reason: 'الأرابيزك ديسيمال توحَّد');
    const f = PercentDecimalInputFormatter();
    final typed = f.formatEditUpdate(
      const TextEditingValue(text: ''),
      const TextEditingValue(
          text: '3,5', selection: TextSelection.collapsed(offset: 3)),
    );
    expect(typed.text, '3.5', reason: 'الفاصلة توحَّد إلى نقطة');
    final secondDot = f.formatEditUpdate(
      const TextEditingValue(text: '3.5'),
      const TextEditingValue(
          text: '3.5.', selection: TextSelection.collapsed(offset: 4)),
    );
    expect(secondDot.text, '3.5', reason: 'فاصلة ثانية تُسقط');
    final garbage = f.formatEditUpdate(
      const TextEditingValue(text: ''),
      const TextEditingValue(
          text: 'abc12', selection: TextSelection.collapsed(offset: 5)),
    );
    expect(garbage.text, '12', reason: 'لصق شاذ يُسقط غير الرقم');
  });

  testWidgets('س-117 (D-112): خصم 3.5% يُدخل بالمثال الحرفي ويُخزن ×100 '
      'والمجاميع صحيحة لحظياً', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);

    await tester.pumpWidget(
        MaterialApp(home: InvoiceEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // س484 (درس انقلاب السنة): التاريخ داخل سنة الدورة المجمدة (2026)
    // — النموذج يبني تاريخ اليوم بالساعة ولا فترة مفتوحة له بعد التجميد.
    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'), '2026-03-15');
    await tester.pump();

    // اختيار الصنف
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')).first, 'زيت');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('زيت محلي').last);
    await tester.pump();
    await tester.tap(find.textContaining('زيت محلي').last);
    await tester.pump(const Duration(milliseconds: 100));

    // الكمية والسعر — وبطاقة السطر تعرض إجماليه لحظياً (س-120)
    await tester.enterText(
        find.widgetWithText(TextField, 'الكمية').first, '2');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'سعر الوحدة').first,
        '150');
    await tester.pump();
    expect(find.textContaining('إجمالي السطر: 300.00'), findsOneWidget);

    // الخصم العشري 3.5 — مثال المالك الذي فتح هذه الدفعة
    await _scrollToText(tester, 'خصم الفاتورة بالنسبة');
    await tester.enterText(
        find.widgetWithText(TextField, 'خصم الفاتورة بالنسبة'),
        '3.5');
    await tester.pump();

    // بطاقة المجاميع المعنونة (س204 — م01): كل مبلغ بعنوانه وقيمته
    // بعملة المستند برمزها — والوصول بالتمرير (درس D-098) لا الافتراض.
    await tester.scrollUntilVisible(
      find.text('الإجمالي'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('المجموع'), findsOneWidget);
    expect(find.text('الخصم'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.textContaining('10.50'), findsOneWidget);
    expect(find.textContaining('289.50'), findsOneWidget);

    await tester.ensureVisible(find.text('حفظ وترحيل'));
    await tester.pump();
    await tester.tap(find.text('حفظ وترحيل'));
    await tester.pumpAndSettle();

    // المخزن ×100: 3.5% مخزنة 350 — والقراءة من القاعدة لا الشاشة،
    // وآخر فاتورة لأن البذر يترك فاتورتين مرحّلتين (درس الجولة الأولى)
    final row = (await db.customSelect(
      "SELECT discount_rate FROM invoices WHERE state <> 'draft' "
      'ORDER BY id DESC LIMIT 1',
    ).getSingle()).data;
    expect(row['discount_rate'], 350);
  });

  testWidgets('س-118 (D-113): افتراضيات مدى التقارير — «من» أول مستند '
      'مرحّل إن كان أحدث من أول السنة و«إلى» اليوم', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484: سيناريو «أول مستند أحدث من رأس السنة» يحتاج سنة الساعة (منطق
    // الافتراض بالشاشة يقارن برأس سنة الساعة) — فالبذر بسنة الساعة.
    await seedKnownCycle(db, year: DateTime.now().year);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    // س206: تنظيم م09 أطال القائمة فالبند أسفل الطيّة — الوصول بالتمرير
    // لا الافتراض (درس D-098) بنمط مساعد الدفعة الموثق.
    await _scrollToText(tester, 'مبيعات وحركة الأصناف');
    await tester.tap(find.text('مبيعات وحركة الأصناف'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));

    final year = DateTime.now().year;
    expect(find.text('$year-03-15'), findsOneWidget,
        reason: '«من» تاريخ أول المدة لأنه ليس بداية العام — بلفظ المالك');
    expect(find.text(todayIsoDate()), findsOneWidget,
        reason: '«إلى» تاريخ اليوم الحالي');
  });

  testWidgets('س-118 (D-113) فرع: بلا مستندات «من» أول السنة الحالية',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    // س206: تنظيم م09 أطال القائمة فالبند أسفل الطيّة — الوصول بالتمرير
    // لا الافتراض (درس D-098) بنمط مساعد الدفعة الموثق.
    await _scrollToText(tester, 'مبيعات وحركة الأصناف');
    await tester.tap(find.text('مبيعات وحركة الأصناف'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));

    // س484 (طرافة رأس السنة): أول العام = اليوم نفسه في 1/1 من كل سنة
    // فيتطابق الحقلان نصاً — الواحد أو أكثر لا الواحد حصراً.
    expect(find.text('${DateTime.now().year}-01-01'),
        findsAtLeastNWidgets(1),
        reason: 'لا مستندات فيقع الافتراض على أول العام');
  });

  testWidgets('س-119 (D-114): المتاح ظاهر منذ أول فتح بعد ترحيل الشراء '
      '— إصلاح علة المالك بلا تبديل مستودع يدوي', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db); // شراء 10 رحّل فبيع 6 — المتاح 4

    await tester.pumpWidget(
        MaterialApp(home: InvoiceEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // س272 (D-284): الكتابة تفتح لوحة النتائج بلسان المتاح — كانت
    // العلة تُظهر خريطة فارغة أول فتح فالمكشوف أول نظرة الآن بالكتابة.
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')).first, 'زيت');
    await tester.pumpAndSettle();
    expect(find.textContaining('المتاح: 4'), findsWidgets,
        reason: 'المخزون المترحل مرئي من أول فتح (كان صفراً بالعلة)');
  });

  testWidgets('س-120 (D-115): إجمالي السطر يتجدد لحظياً مع كل ضغطة',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);

    await tester.pumpWidget(
        MaterialApp(home: InvoiceEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')).first, 'زيت');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('زيت محلي').last);
    await tester.pump();
    await tester.tap(find.textContaining('زيت محلي').last);
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(
        find.widgetWithText(TextField, 'الكمية').first, '2');
    await tester.pump();
    expect(find.textContaining('إجمالي السطر: 500.00'), findsOneWidget,
        reason: 'السعر الافتراضي عُبّئ بسعر الجهة (س-108/D-107) — '
            'فـ2 × 250.00 تُرى لحظياً بلسان الإنسان (س459)');

    await tester.enterText(
        find.widgetWithText(TextField, 'سعر الوحدة').first,
        '150');
    await tester.pump();
    expect(find.textContaining('إجمالي السطر: 300.00'), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextField, 'خصم السطر').first,
        '10');
    await tester.pump();
    expect(find.textContaining('إجمالي السطر: 290.00'), findsOneWidget,
        reason: 'خصم السطر ينقصه لحظياً (ببيت المال س459)');
  });

  testWidgets('س-121 (D-116): «الرصيد الآن» تحت الصندوق بنموذج السند',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db); // الصندوق 5,450.00 بعد الدورة

    await tester.pumpWidget(MaterialApp(home: VoucherEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('الرصيد الآن: 5,450.00'), findsOneWidget,
        reason: 'رصيد الصندوق قبل الحفظ — بلفظ المالك «غير موجود» أصلاً');
  });

  testWidgets('س-122 (D-117): رصيدا الصندوقين بنموذج التحويل', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);
    await db.createCashBox(name: 'صندوق ثانٍ', currencyId: 1);

    await tester.pumpWidget(MaterialApp(home: TransferEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('الرصيد الآن:'), findsNWidgets(2),
        reason: 'المرسل والمستلم كلاهما برصيده — إضافة المستشار المعتمدة');
    expect(find.textContaining('الرصيد الآن: 5,450.00'), findsOneWidget);
    expect(find.textContaining('الرصيد الآن: 0'), findsOneWidget);
  });
}
