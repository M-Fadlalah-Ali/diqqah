import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/invoices_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات الدفعة 21 — F-168: فلتر الاستلام على سجل الفواتير وتعميم
/// مربع «مستلم» لكل الأنواع وطباعة القائمة وتصديرها CSV.
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26 الموثق — تدفقات drift الحية لا تستقر أبداً)، وعضو
/// pumpWidget واحد لكل اختبار (درس الجولة 183)، ولا ضغط لزر مشاركة
/// حقيقي (درس print_service_test: أي IO حقيقي داخل testWidgets يعلق).
void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار — dart_test.yaml لا يسري
  // على testWidgets (درس الجولات 124..128 الموثق في test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  testWidgets('F-168: فلتر الاستلام بالأرشيف — لسان الحالة بالصف '
      'والفلترة تحسم المكتمل من غير المستلم', (tester) async {
    // س250 (D-273): عرض كبير — رقائق ورقة القُمع كلها ظاهرة بلا تمرير.
    tester.view.physicalSize = const Size(1600, 2800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    // البذرة تعيد رقم السنة لا معرف الفاتورة (نمط batch12 المجرب):
    // معرف فاتورة البيع الوحيدة يُقرأ من القاعدة.
    final saleId = (await db.customSelect(
      "SELECT id FROM invoices WHERE kind = 'sale' ORDER BY id LIMIT 1",
    ).getSingle()).data['id'] as int;
    final saleLines = await db.invoiceLines(saleId);
    await db.setInvoiceLineDelivered(saleLines.first.id, delivered: true);

    await tester.pumpWidget(
        MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // القائمة تعرض لسانَي الحالتين: البيع مكتمل (سطره الوحيد مستلم)
    // والشراء غير مستلم — لسان القائمة هو ذاته لسان المطبوع والCSV.
    expect(find.textContaining('مكتمل الاستلام'), findsWidgets);
    expect(find.textContaining('غير مستلم'), findsWidgets);

    // ═══ الفلتر «مكتمل الاستلام» يبقي البيع ويُسقط الشراء ═══
    // س250 (D-273): فلتر الاستلام انتقل رقاقة إلى ورقة القُمع — القُمع
    // يفتحها والرقاقة تطبق لحظتها (والبطاقة خلفها تتحدث فوراً).
    await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // الرقاقة بمفتاحها — لسان البطاقة خلف الورقة يحمل النص ذاته فالمفتاح
    // هو الفاصل (و«مكتمل الاستلام» قيمة الفلتر 'received').
    await tester.tap(find.byKey(const ValueKey('filter_chip_receipt_received')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // س250 (D-273): إغلاق الورقة قبل العدّ — رقاقة النوع للشراء تحمل
    // أيقونتها داخل الورقة فتُعدّ لو كانت باقية (البطاقة خلفها حكمها).
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // س234 (D-234 — المرحلة ب/3): التطبيق الفوري — زر عرض رُفع فاختيار
    // الفلتر يطبق لحظته بلا ضغطة ثانية.
    expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing,
        reason: 'الشراء غير مستلم فلا يمر بفلتر مكتمل الاستلام '
            'وس245/D-260: تمييز البطاقة بأيقونة نوعها');
    expect(find.byIcon(Icons.receipt_outlined), findsOneWidget);
  });

  testWidgets('F-168: مربع «مستلم» بفواتير الشراء بعد التعميم — '
      'بانتظار الاستلام ثم التحديد يحفظ فوراً على المرحّلة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final purchaseId = (await db.customSelect(
      "SELECT id FROM invoices WHERE kind = 'purchase'",
    ).getSingle()).data['id'] as int;

    await tester.pumpWidget(MaterialApp(
        home: InvoiceDetailScreen(db: db, invoiceId: purchaseId)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(Checkbox), findsOneWidget,
        reason: 'تعميم الدفعة 21: المربع بفواتير الشراء كما البيع');
    expect(find.text('بانتظار الاستلام'), findsOneWidget,
        reason: 'لسان الاستلام للأنواع غير البيعية (المنبع الموحد)');
    expect(find.text('المورد المسؤول'), findsNothing,
        reason: 'خانة المورد باقت للبيع حصراً بعهدها D-132');

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    final line = (await db.invoiceLines(purchaseId)).single;
    expect(line.delivered, isTrue,
        reason: 'التحديد يحفظ فوراً على المرحّلة (D-131)');
  });

  testWidgets('F-168 ثم D-258 (س244): زر مشاركة واحد بالشريط العلوي '
      'للأرشيف — والصيغتان خلف مساره الثنائي', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(
        MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // D-258: الزران القديمان (طباعة القائمة وتصدير CSV) دخلا مسار
    // المشاركة الثنائي فصار خيارَي صيغته (PDF/CSV) بعد الضغط —
    // فأيقونة واحدة بالشريط لا زرين.
    expect(find.byTooltip('مشاركة'), findsOneWidget,
        reason: 'D-258: أيقونة مشاركة واحدة بالشريط العلوي');
    expect(find.byTooltip('طباعة القائمة'), findsNothing,
        reason: 'زرا القانون القديم دخلا المسار (D-258)');
    expect(find.byTooltip('تصدير CSV'), findsNothing,
        reason: 'CSV صار خيار صيغة المسار لا زراً مستقلاً (D-258)');
  });
}
