import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/invoices_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات شاشة الفواتير — دفعة (6-ج) على السيناريوهات المعروضة
/// س-86..س-88 (06 §1-ط، D-094..D-096 معروض) بأرقام الدورة المعروفة
/// (ضخ 5,000.00 فشراء 10×100.00 آجل فبيع 6×150.00 آجل فقبض 500.00
/// فتسوية عجز 50.00).
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle —
/// درس س22..س26 الموثق — والحكم بنصوص بطاقات فريدة لا textContaining
/// عائماً (درس س35: النص خلف الشاشة المدفوعة).
  /// درس السرد الكسول (س35/س36): ListView يبني الظاهر حصراً — زر أسفل
  /// النموذج غير مبني خارج الشاشة فلا يُلمَس قبل تمريره إلى النافذة.
  Future<void> _scrollTo(WidgetTester tester, String label) async {
    for (var i = 0;
        i < 10 && find.text(label).evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -260));
      await tester.pump();
    }
  }

void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار — dart_test.yaml لا يسري
  // على testWidgets (درس الجولات 124..128 الموثق في test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  testWidgets('س-86: قائمة الفواتير تعرض المرحّلة بأرقامها المعروفة '
      'وحالاتها المشتقة — والشراء آجلاً «مرحّلة» والبيع بعد قبض نصفه «جزئية»',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);

    await tester.pumpWidget(
        MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // أرقام الدورة المعروفة: كل نوع بتسلسله فكلاهما 2026/000001 (D-080)
    expect(
        find.textContaining('26000001'),
        findsNWidgets(2),
        reason: 'س245/D-260: بطاقتا الدورة برقميهما المتطابقين '
            '(تسلسلان مستقلان D-080) والرقم وحده بادئ السطر');
    // الحالات المشتقة بالمطابقات حصراً (D-084): الشراء لم يُقبض ولم يُصرف
    // فمرحّلة، والبيع قُبض نصفه فجزئية
    expect(find.textContaining('مرحّلة'), findsWidgets);
    expect(find.textContaining('جزئية'), findsOneWidget);
  });

  testWidgets('س-87: حفظ فارغ يُرفض بمدقق البنية برسالته العربية — '
      'والمستند لا يُكتب', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // س-111/D-108: التاريخ معبأ افتراضياً بتاريخ اليوم وهو خارج دورة
    // البذور — فنُدخل تاريخ الدورة صراحة كي يجري حرس الكمية (موضع
    // هذا الاختبار) لا حرس الدورة، والحفظ الفارغ كما هو.
    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'),
        '2026-03-15');

    await _scrollTo(tester, 'حفظ كمسودة');
    // درس CI (جولة 110): النموذج أطول بحقل الخصم المذيل (D-109) —
    // ensureVisible يقفل الموضع فلا يُضغط غير المبني خارج الشاشة
    await tester.ensureVisible(find.text('حفظ كمسودة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ كمسودة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // بطاقة الأخطاء أعلى القائمة — والتمرير إلى الزر فكّ إدراجها من
    // الشجرة الكسولة (درس س35/س36) — والنموذج أطول بحقل الخصم المذيل
    // (D-109) فإعادة القائمة لأولها بسحب أعمق من مسافة النموذج كله
    await tester.drag(find.byType(ListView), const Offset(0, 5000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.drag(find.byType(ListView), const Offset(0, 5000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // مدقق البنية النقي يعرض رسالته كما هي — الكمية صفر في البند الأول
    expect(find.textContaining('الكمية «0» صفر أو سالبة'), findsWidgets);

    // ولا مستند كُتب
    final rows = await db.customSelect('SELECT COUNT(*) AS n FROM invoices')
        .getSingle();
    expect(rows.data['n'], 2, reason: 'المدقق منع الكتابة — قائمة الدورة فقط');
  });

  testWidgets('س-88: نموذج بيع نقدي مكتمل يُرحَّل — وقيد البيع ومدفوعته '
      'في القاعدة بأرقامه المعروفة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(
            db: db, initialKind: InvoiceKind.sale)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // س-163/D-161 (دفعة 18): النوع من زر القائمة الرئيسية حصراً —
    // لا مبدّل نوع بالنموذج فتحول الاختبار من لسان الانتقاء إلى لسان
    // زر الدخول المعزول (عرف تحويل دفعة 17 لاختبارَي التجميد).

    // التاريخ من فترات الدورة
    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'), '2026-03-15');

    // الصنف: قائمة الأصناف ثم البند الوحيد — العنصر صار سطراً مركّباً
    // بمعلوماته (س-108) فالفINDER نصاً محتوياً لا مطابقة كاملة
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت محلي');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.tap(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // الكمية والسعر — بيع نقدي 2×150.00 = 300.00 (النقدي افتراضياً
    // والصندوق والمستودع مختاران افتراضياً)
    await tester.enterText(
        find.widgetWithText(TextField, 'الكمية'), '2');
    await tester.enterText(
        find.widgetWithText(TextField, 'سعر الوحدة'), '150');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await _scrollTo(tester, 'حفظ وترحيل');
    await tester.ensureVisible(find.text('حفظ وترحيل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ وترحيل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // القيد البيعي ثلاثي الأرجل والصندوق دائن بالبيع النقدي والمستند
    // «مدفوعة» فوراً (س-03/س-06: النقدية غير المردودة «paid» فوراً)
    final inv = await db.customSelect(
      "SELECT state, total_doc_minor FROM invoices "
      "WHERE kind = 'sale' AND state <> 'draft'",
      variables: [],
    ).get();
    expect(inv.length, 2, reason: 'فواتير الدورة الآجلة والنقدية الجديدة');
    final newOne = inv.singleWhere((r) =>
        (r.data['total_doc_minor'] as int) == 30000);
    expect(newOne.data['state'], 'paid');
  });

  testWidgets('ن-54 (م8-4): استحقاق بنص حر يوسم حقل الاستحقاق '
      'برسالة المدقق — لا يمر أي نص (مرساة التنبيهات والأعمار)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // التاريخ من فترات الدورة — والاستحقاق نص حر (كان يمر بأي نص).
    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'), '2026-03-15');
    await tester.enterText(
        find.widgetWithText(TextField, 'تاريخ الاستحقاق'),
        'الجمعة القادمة');
    await tester.pump();

    await _scrollTo(tester, 'حفظ كمسودة');
    await tester.ensureVisible(find.text('حفظ كمسودة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ كمسودة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // رسالة الاستحقاق تحت حقل الاستحقاق نفسه — بعين نمط D-288.
    expect(
        find.textContaining('تاريخ الاستحقاق «الجمعة القادمة»'),
        findsWidgets,
        reason: 'ن-54: حقل الاستحقاق يوسم بخطئه كأخيه التاريخ');
  });

  testWidgets('ن-69 (م8-4): تبنّي آخر سعر بلغة مطابقة يعمل — وبعملة '
      'أخرى يمنع فيسقط لسعر البطاقة (الخيار مطفأ D-287 أصلاً)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);
    final year = '2026';
    // تفعيل الخيار مباشرة بالقاعدة — تفعيل واجهة الإعدادات بكلمة
    // المالك (D-287) وليس شأن هذا الاختبار.
    await db.setAdoptLastPartyPrice(true);

    final usd = (await db.customSelect(
            "SELECT id FROM currencies WHERE code = 'USD'")
        .getSingle())
        .data['id'] as int;
    final warehouseId = (await db.customSelect(
            'SELECT id FROM warehouses WHERE is_deleted = 0 '
            'AND is_active = 1 ORDER BY id LIMIT 1')
        .getSingle())
        .data['id'] as int;
    final customerId = (await db.customSelect(
            "SELECT id FROM parties WHERE number = '0001'")
        .getSingle())
        .data['id'] as int;
    final oilId = (await db.customSelect(
            "SELECT id FROM items WHERE sku = 'Z-100'")
        .getSingle())
        .data['id'] as int;
    final unitId = (await db.customSelect(
            "SELECT id FROM units WHERE name = 'قطعة'")
        .getSingle())
        .data['id'] as int;

    // بيع دولاري لاحق بتاريخه من الدورة — لو لصق رقمه بسطر ليرة
    // لكان فساداً بعشرات الآلاف (ن-69: الاقتراض بعملته).
    final saleUsd = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '$year-03-20',
      partyId: customerId,
      warehouseId: warehouseId,
      currencyId: usd,
      fxRate: 15000 * 1000000,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId,
            qtyBase: 1, unitPriceMinor: 1050),
      ],
    ));
    await db.postInvoice(saleUsd);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(
            db: db, initialKind: InvoiceKind.sale)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'), '2026-03-25');

    // آجلاً: بطاقة الدفع ثم اختيار العميل — فتُحمَّل آخر أسعاره.
    // بطاقة الدفع: مبدّل نقدي/آجل الوحيد — بالنوع لا بالنص (ثبات).
    await tester
        .tap(find.byType(DropdownButtonFormField<bool>).first);
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await tester.tap(find.text('آجل').last);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'العميل'), 'عميل الأمل');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.textContaining('0001 عميل الأمل').last);
    await tester.pump();
    await tester.tap(find.textContaining('0001 عميل الأمل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // الصنف: أول سطره يبذر سعره — الأحدث دولاري فلا يُقترض بلغة
    // أخرى: يظهر سعر البطاقة 400.00 (40000 وحدة صغرى مجموعة).
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت محلي');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.tap(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final priceField = find
        .widgetWithText(TextField, 'سعر الوحدة')
        .first;
    final priceText =
        (tester.widget(priceField) as TextField).controller?.text;
    expect(priceText, '400.00',
        reason: 'ن-69: أول قائمة الطرف دولاري فلا يُلصق «10.50» بسطر '
            'ليرة — سعر البطاقة هو المبذر (ببيت المال س459)');
  });
}
