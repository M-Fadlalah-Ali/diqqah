import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/orders_screen.dart';
import 'package:diqqah_app/quotations_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/doc_labels.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات د3 (توحيد الشريط العلوي لشاشات التحرير والتفصيل — طابور ما
/// بعد الهوية بوصف المالك 2026-12-10): الشريط «رجوع + النوع + الرقم
/// حين يوجد» عنواناً وأيقونات الطرف الآخر حيث فعل حقيقي حصراً (الطباعة
/// والمشاركة) — فالطباعة والمشاركة انتقلا من جسم تفاصيل الفاتورة إلى
/// أيقونتَي الشريط، ومشاركة أرشيفَي الطلبات والعروض الناقصتان تلتحقان
/// بعقد أرشيف الفواتير القائم (D-258/D-257/D-313).
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخات محدودة لا pumpAndSettle
/// (درس س22..س26) — والحكم بتسميات محسوبة من الواجهة البرمجية لا
/// أرقام مكتوبة بخط اليد (روح درس س245).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  group('د3: توحيد الشريط — الفواتير', () {
    testWidgets('نموذج الفاتورة بعنوان نوعه — «فاتورة بيع — جديد»',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(
          home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(S.invoiceNewBadge(InvoiceKind.sale.label)),
          findsOneWidget,
          reason: 'د3: النوع بلسان الشريط بنادِ العائلات الموحد — '
              'نمط نادِ الطلبات والعروض القائم');
    });

    testWidgets('تفاصيل الفاتورة: التسمية بالنوع والرقم — والطباعة '
        'والمشاركة أيقونتا الشريط لا زرَّي الجسم', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final rows =
          await db.customSelect('SELECT id FROM invoices ORDER BY id').get();
      final invoiceId = rows.first.data['id'] as int;
      final invoice = await db.invoiceById(invoiceId);
      expect(invoice, isNotNull, reason: 'فاتورة الدورة المزروعة');

      await tester.pumpWidget(MaterialApp(
          home: InvoiceDetailScreen(db: db, invoiceId: invoiceId)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // التسمية الموحدة: النوع والرقم بصيغة العائلة القائمة — بالشريط
      // حصراً (سطر «المستند» بجسم التفاصيل يحمل التسمية ذاتها ببياناته).
      expect(
          find.descendant(
              of: find.byType(AppBar),
              matching: find.text(invoiceDisplayLabelOf(invoice!))),
          findsOneWidget,
          reason: 'د3: عنوان التفاصيل بالنوع والرقم لا بالجملة العامة');
      expect(find.text(S.invoiceDetailsTitle), findsNothing,
          reason: 'د3: الجملة العامة زالت عن الشريط بعد اكتمال التحميل');
      // الأيقونتان بالشريط — عقد الأرشيف القائم (D-257: الأيقونة لا النص).
      expect(find.byTooltip(S.printOrPdf), findsOneWidget,
          reason: 'د3: الطباعة أيقونة بالشريط');
      expect(find.byTooltip(S.shareAction), findsOneWidget,
          reason: 'د3: المشاركة أيقونة بالشريط');
      // وزرّا الجسم القديمان زالا — لا نص مزاحم فوق التفاصيل.
      expect(find.widgetWithText(FilledButton, S.printOrPdf), findsNothing,
          reason: 'د3: زر الطباعة النصي زال من جسم التفاصيل');
      expect(find.widgetWithText(OutlinedButton, S.shareAction), findsNothing,
          reason: 'د3: زر المشاركة النصي زال من جسم التفاصيل');
    });
  });

  group('د3: توحيد الشريط — الطلبات', () {
    testWidgets('تفصيل الأمر: الطباعة والمشاركة أيقونتا الشريط '
        'لا زرَّي الجسم', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final orderId = await _seedOrderDraft(db);

      await tester.pumpWidget(MaterialApp(
          home: OrderDetailScreen(db: db, orderId: orderId)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      final row = (await db.listOrders()).first;
      expect(find.text(orderDisplayLabel(row)), findsOneWidget,
          reason: 'د3: تسمية التفصيل القائمة بالنوع والرقم — بلا تغيير');
      expect(find.byTooltip(S.printOrPdf), findsOneWidget,
          reason: 'د3: طباعة الأمر أيقونة بالشريط');
      expect(find.byTooltip(S.shareAction), findsOneWidget,
          reason: 'د3: مشاركة الأمر أيقونة بالشريط');
      // وزرّا الجسم القديمان زالا.
      expect(find.text(S.ordersPrintAction), findsNothing,
          reason: 'د3: زر طباعة الأمر النصي زال من الجسم');
      expect(find.text(S.ordersShareAction), findsNothing,
          reason: 'د3: زر مشاركة الأمر النصي زال من الجسم');
    });

    testWidgets('أرشيف الطلبات: أيقونة المشاركة الناقصة حاضرة — معطلة '
        'بلا صفوف (عرف زر تسليم الكل)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: OrdersScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byTooltip(S.shareAction), findsOneWidget,
          reason: 'د3: مشاركة أرشيف الطلبات حاضرة بالشريط');
      // بلا صفوف فالضغط لا يفتح مساراً — الزر الميت لا يُرسم فعلًا.
      await tester.tap(find.byTooltip(S.shareAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('صيغة الملف'), findsNothing,
          reason: 'بلا صفوف لا يفتح مسار المشاركة');
    });

    testWidgets('أرشيف الطلبات بالبيانات: أيقونة المشاركة حية تفتح '
        'الصيغة فالنطاق (عقد أرشيف الفواتير)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      await _seedOrderDraft(db);

      await tester.pumpWidget(MaterialApp(
          home: OrdersScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byTooltip(S.shareAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('صيغة الملف'), findsOneWidget,
          reason: 'د3: مسار المشاركة يفتح بخطوة الصيغة الثلاثية');
      await tester.tap(find.byKey(const ValueKey('share_format_csv')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('نطاق التصدير'), findsOneWidget,
          reason: 'D-313: السجل ذو مجموعة — خطوة النطاق حاضرة');
    });
  });

  group('د3: توحيد الشريط — العروض', () {
    testWidgets('تفصيل العرض: الطباعة والمشاركة أيقونتا الشريط '
        'لا زرَّي الجسم', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final quotationId = await _seedQuotationDraft(db);

      await tester.pumpWidget(MaterialApp(
          home: QuotationDetailScreen(db: db, quotationId: quotationId)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      final row = (await db.listQuotations()).first;
      expect(find.text(quotationDisplayLabel(row)), findsOneWidget,
          reason: 'د3: تسمية التفصيل القائمة بالنوع والرقم — بلا تغيير');
      expect(find.byTooltip(S.printOrPdf), findsOneWidget,
          reason: 'د3: طباعة العرض أيقونة بالشريط');
      expect(find.byTooltip(S.shareAction), findsOneWidget,
          reason: 'د3: مشاركة العرض أيقونة بالشريط');
      // وزرّا الجسم القديمان زالا.
      expect(find.text(S.quotationsPrintAction), findsNothing,
          reason: 'د3: زر طباعة العرض النصي زال من الجسم');
      expect(find.text(S.ordersShareAction), findsNothing,
          reason: 'د3: زر مشاركة العرض النصي زال من الجسم');
    });

    testWidgets('أرشيف العروض: أيقونة المشاركة الناقصة حاضرة — معطلة '
        'بلا صفوف (عرف زر تسليم الكل)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: QuotationsScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byTooltip(S.shareAction), findsOneWidget,
          reason: 'د3: مشاركة أرشيف العروض حاضرة بالشريط');
      await tester.tap(find.byTooltip(S.shareAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('صيغة الملف'), findsNothing,
          reason: 'بلا صفوف لا يفتح مسار المشاركة');
    });

    testWidgets('أرشيف العروض بالبيانات: أيقونة المشاركة حية تفتح '
        'الصيغة فالنطاق (عقد أرشيف الفواتير)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      await _seedQuotationDraft(db);

      await tester.pumpWidget(MaterialApp(
          home: QuotationsScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byTooltip(S.shareAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('صيغة الملف'), findsOneWidget,
          reason: 'د3: مسار المشاركة يفتح بخطوة الصيغة الثلاثية');
      await tester.tap(find.byKey(const ValueKey('share_format_csv')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('نطاق التصدير'), findsOneWidget,
          reason: 'D-313: السجل ذو مجموعة — خطوة النطاق حاضرة');
    });
  });
}

/// أمر بيع مسودة بأرقام الدورة — زيت محلي 10 × 40,000 (نمط بذر
/// اختبارات سجل الطلبات القائمة حرفاً).
Future<int> _seedOrderDraft(DiqqahDatabase db) async {
  final yearRows =
      await db.customSelect('SELECT name FROM fiscal_years').get();
  final year = int.parse(yearRows.single.data['name'] as String);
  final unit = await db.customSelect(
      'SELECT id FROM units ORDER BY id LIMIT 1').getSingle();
  final item = await db.customSelect(
      'SELECT id FROM items ORDER BY id LIMIT 1').getSingle();
  final customer = await db.customSelect(
      "SELECT id FROM parties WHERE kind = 'customer' "
      'ORDER BY id LIMIT 1').getSingle();
  final warehouse = await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1').getSingle();
  return db.createOrderDraft(OrderDraft(
    direction: OrderDirection.sale,
    partyId: customer.data['id'] as int,
    warehouseId: warehouse.data['id'] as int,
    orderDate: '$year-03-15',
    lines: [
      OrderLineDraft(
          itemId: item.data['id'] as int,
          unitId: unit.data['id'] as int,
          qty: 10,
          qtyBase: 10,
          unitPriceMinor: 40000),
    ],
  ));
}

/// عرض بيع مسودة بأرقام الدورة — بلسان التاريخين القريبين فلا تعتمد
/// التسمية على ساعة الجهاز.
Future<int> _seedQuotationDraft(DiqqahDatabase db) async {
  final unit = await db.customSelect(
      'SELECT id FROM units ORDER BY id LIMIT 1').getSingle();
  final item = await db.customSelect(
      'SELECT id FROM items ORDER BY id LIMIT 1').getSingle();
  final customer = await db.customSelect(
      "SELECT id FROM parties WHERE kind = 'customer' "
      'ORDER BY id LIMIT 1').getSingle();
  return db.createQuotationDraft(QuotationDraft(
    direction: QuotationDirection.sale,
    quoteDate: '2026-12-01',
    validUntil: '2026-12-31',
    partyId: customer.data['id'] as int,
    currencyId: 1,
    lines: [
      QuotationLineDraft(
          itemId: item.data['id'] as int,
          unitId: unit.data['id'] as int,
          qty: 10,
          qtyBase: 10,
          unitPriceMinor: 1000),
    ],
  ));
}
