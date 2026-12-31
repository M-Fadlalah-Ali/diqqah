// اختبارات س245 — ملاحظات المالك الثلاث على تجربة b97:
// D-260 (إلغاء عبارة اسم النوع عن السطر الأول والاكتفاء بالرقم —
// كلمة المالك «الهدف أن يظهر تاريخ الفاتورة»)، D-261 («اليوم» الافتراض
// بسجلّي الفواتير والطلبات)، D-262 (عملة الحركة بجوار أسعار الطلب
// فلا رقم يتيم).
//
// نمط القاعدة `inMemorySyncClose` حصراً وضخات محدودة (درس س22..س26)
// والنصوص الفريدة لا الاشتراكات العائمة (درس س35).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/orders_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// موعد اليوم بصيغة الاستعلام YYYY-MM-DD — الافتراض نفسه الذي يملأ
  /// الشاشة فيفتح عليها الحكم والعرض متفقين من أول بناء.
  String todayIso() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .toIso8601String()
        .substring(0, 10);
  }

  group('D-260: الرقم وحده بادئ السطر — لا اسم نوع يزاحم التاريخ', () {
    testWidgets('بطاقتا الدورة: الاسم المركّب زال والرقم والتاريخ حاضران',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
    await seedKnownCycle(db);

      // القائمة الكاملة — بذرة الدورة مؤرخة خارج اليوم فالافتراض
      // الصريح null (عقد الاختبارات القائمة).
      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // الاسم المركّب القديم زال عن السطر الأول — النوع تحمله
      // أيقونته وشريط عائلته والمخطط للمردودين (D-251) لا اللفظ.
      expect(find.textContaining('فاتورة شراء 26000001'), findsNothing,
          reason: 'كلمة المالك: «إلغاء عبارة مردود بيع والاكتفاء بالرمز»');
      expect(
          find.textContaining('فاتورة بيع 26000001'), findsNothing,
          reason: 'التوحيد: القاعدة للأنواع كلها لا مردود البيع وحده');
      // والرقم حاضر ببطاقتيه — مع التاريخ في السطر ذاته.
      expect(find.textContaining('26000001'), findsNWidgets(2),
          reason: 'الرقم بادئ السطر والتاريخ معه — الهدف المطلوب');
    });
  });

  group('D-261: «اليوم» الافتراض', () {
    testWidgets(
        'سجل الفواتير يفتح على اليوم — وnull الصريح يعني القائمة الكاملة',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // س250 (D-273): شريط المدى انتقل إلى ورقة القُمع — القُمع يفتحها.
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('date_range_from_field')))
              .controller!
              .text,
          todayIso(),
          reason: 'حقل «من» يفتح مملوءاً بموعد «اليوم»');
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('date_range_to_field')))
              .controller!
              .text,
          todayIso(),
          reason: 'حقل «إلى» يفتح مملوءاً بموعد «اليوم»');

      // فكّ التركيب قبل الضخ الثاني — pumpWidget بنوع واحد يعيد استخدام
      // الحالة فلا يعاد initState (والافتراض ملء الحقلين فيه).
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
          MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // س250 (D-273): فتح الورقة لقراءة الحقلين بالعقد ذاته.
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('date_range_from_field')))
              .controller!
              .text,
          '',
          reason: 'null الصريح يعني المدى الفارغ — القائمة الكاملة');
    });

    testWidgets('سجل الطلبات يفتح على اليوم وشريط القانون الخمسة حاضر',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(home: OrdersScreen(db: db)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // س250 (D-273): القائمة الخمسة وحقلا المدى انتقلتا إلى ورقة القُمع.
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      for (final label
          in ['اليوم', 'أمس', 'آخر ٧ أيام', 'هذا الشهر', 'الشهر الماضي']) {
        expect(find.text(label), findsOneWidget,
            reason: 'اختصار «$label» بسجل الطلبات (توحيد D-247/D-257)');
      }
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('date_range_from_field')))
              .controller!
              .text,
          todayIso(),
          reason: 'الطلبات توأم الفواتير: تفتح على «اليوم»');
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('date_range_to_field')))
              .controller!
              .text,
          todayIso(),
          reason: 'الطلبات توأم الفواتير: تفتح على «اليوم»');
    });
  });

  group('D-262: عملة الحركة بجوار أسعار الطلب', () {
    testWidgets('تفصيل الأمر يعرض السعر المرجعي بعملته — لا رقم يتيم',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
    await seedKnownCycle(db);
      final unitRow = await db.customSelect(
          'SELECT id FROM units ORDER BY id LIMIT 1').getSingle();
      final itemRow = await db.customSelect(
          'SELECT id FROM items ORDER BY id LIMIT 1').getSingle();
      final customerRow = await db.customSelect(
          "SELECT id FROM parties WHERE kind = 'customer' "
          'ORDER BY id LIMIT 1').getSingle();
      final warehouseRow = await db.customSelect(
          'SELECT id FROM warehouses ORDER BY id LIMIT 1').getSingle();
      // أمر بتاريخ اليوم وسعر مرجعي — فالافتراض الجديد «اليوم» يلتقطه
      // من أول قائمة (لا فلتر يدوي بالاختبار).
      final orderId = await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale,
        partyId: customerRow.data['id'] as int,
        warehouseId: warehouseRow.data['id'] as int,
        orderDate: todayIso(),
        lines: [
          OrderLineDraft(
              itemId: itemRow.data['id'] as int,
              unitId: unitRow.data['id'] as int,
              qty: 3,
              qtyBase: 3,
              unitPriceMinor: 1000),
        ],
      ));

      await tester.pumpWidget(MaterialApp(home: OrdersScreen(db: db)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(ValueKey('order_row_$orderId')), findsOneWidget,
          reason: 'أمر اليوم ظاهر بالافتراض الجديد «اليوم»');
      await tester.tap(find.byKey(ValueKey('order_row_$orderId')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // بذرة الدورة: العملة الأساسية SYP (D-070) — فالسعر المرجعي
      // يظهر بعملة الأمر لا رقماً يتيماً (كلمة المالك: «عملة الحركة
      // ضروري وجودها في كل مكان»).
      expect(find.textContaining('SYP'), findsWidgets,
          reason: 'D-262: كود العملة بجوار السعر المرجعي بالتفصيل');
    });
  });
}
