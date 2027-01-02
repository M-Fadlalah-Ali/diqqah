// اختبارات س318 (د8 — طابور ما بعد الهوية: الشريط العلوي وورقة
// الفلاتر للأرشيفات الثانوية — D-321):
//   - السندات بتبويباتها الثلاثة: العدسة بالشريط العلوي (رقم السند أو
//     الجهة أو الصندوق — طبقة عرض فوق القراءة) وورقة القُمع للتبويب
//     النشط: المدى بشريطه وفلتر الحالة وقسم «القائم بالتحصيل» بس318
//     (القصر «تحصيلاتي» انتقل من رقاقة الجسم) — والتحويلات والتسويات
//     مداها حصرها بلا أقسام كاذبة.
//   - الذمم (تبويب الأرصدة): عدسة باسم الطرف وقُمع بلا شريط مدى
//     (أرصدة لا تاريخ فيها — الغائب لا يُحشى شريطاً كاذباً) وقسم
//     الاتجاه رقائق — وتبويب الأعمار بلا عدسة ولا قُمع (لا خيارات
//     كاذبة — عرف س301).
//   - التسليم: البحث وفلتر المورد رحلا من الجسم إلى الشريط العلوي
//     (عدسة + ورقة قُمع بلا مدى) والمشاركة رحلت إلى الشريط — والفراغ
//     بلسانين صادقين (كل مسلَّم / لا نتائج للبحث).
//   - المفتاح الحاكم: زر مشاركة الأرشيف بالشريط يتأثر بالبحث (تمكينه
//     بمتانة الصفوف المبحوثة — درس س301).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/delivery_screen.dart';
import 'package:diqqah_app/delivery_summary.dart' show DeliveryBasis;
import 'package:diqqah_app/receivables_screen.dart';
import 'package:diqqah_app/vouchers_screen.dart';
import 'package:diqqah_app/box_transfers_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  group('س318/د8: السندات — العدسة وورقة القمع', () {
    testWidgets('ورقة قمع السندات: المدى بشريطه والحالة والقائم بالتحصيل '
        '— والقصر «تحصيلاتي» يقشر ثم «مسح الفلاتر» يعيد الكل',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
      await settle(tester);

      // السذاجة الأولى: سندان مرحّلان على الصندوق الرئيسي.
      expect(find.byType(Card), findsNWidgets(2),
          reason: 'سند رأس المال وسند القبض بلا بطاقة عهدة (بلا جلسة)');

      // فتح ورقة القمع للتبويب النشط (السندات).
      await tester
          .tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await settle(tester);

      // بنية الورقة: المدى بأزرار التاريخ الخمسة + فلتر الحالة + قسم
      // القصر «القائم بالتحصيل» بمفتاح س318 الجديد + مسح الفلاتر بالقاع.
      expect(find.text('اليوم'), findsOneWidget);
      expect(find.text('الحالة'), findsOneWidget);
      expect(find.text('كل الحالات'), findsOneWidget);
      expect(find.text('القائم بالتحصيل'), findsOneWidget);
      expect(find.text('تحصيلاتي'), findsOneWidget);
      expect(find.byKey(const ValueKey('filter_sheet_clear')), findsOneWidget);

      // القصر «تحصيلاتي»: الجلسة بلا صاحب فالقائمة تخلو (عرض فوق القراءة).
      await tester.tap(find.text('تحصيلاتي'));
      await settle(tester);
      expect(find.textContaining('لا سندات'), findsOneWidget,
          reason: 'بلا تقديمات للجلسة الحالية فالقصر يخلو القائمة');

      // «مسح الفلاتر» يمسح ويغلق فتعود القائمة كاملة.
      await tester
          .tap(find.byKey(const ValueKey('filter_sheet_clear')));
      await settle(tester);
      expect(find.byType(Card), findsNWidgets(2));
      expect(find.text('القائم بالتحصيل'), findsNothing,
          reason: 'الورقة أُغلقت بالمسح الشامل');
    });

    testWidgets('عدسة السندات: البحث فوق القراءة برقم السند أو الجهة أو '
        'الصندوق — والإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
      await settle(tester);
      expect(find.byType(Card), findsNWidgets(2));

      // فتح العدسة — الحقل مكان العنوان بلسانه الخاص (مفتاح س318).
      await tester
          .tap(find.byKey(const ValueKey('vouchers_search_open')));
      await tester.pump();
      final field =
          find.byKey(const ValueKey('vouchers_search_field'));
      expect(find.descendant(of: field, matching: find.text('ابحث برقم السند أو الجهة أو الصندوق')),
          findsOneWidget);

      // البحث بالجهة: سند القبض الطرفي وحده يطابق «عميل الأمل».
      await tester.enterText(field, 'الأمل');
      await settle(tester);
      expect(find.byType(Card), findsOneWidget,
          reason: 'سند رأس المال بغير طرف فلا يطابق');
      expect(find.textContaining('عميل الأمل'), findsOneWidget);

      // البحث بالصندوق: كلا السندين على الصندوق الرئيسي.
      await tester.enterText(field, 'الصندوق الرئيسي');
      await settle(tester);
      expect(find.byType(Card), findsNWidgets(2));

      // البحث بلا نتائج — فراغ البحث بلسان سجلات المستندات القائم.
      await tester.enterText(field, 'zzz');
      await settle(tester);
      expect(find.byType(Card), findsNothing);
      expect(find.text('لا نتائج مطابقة للبحث ضمن العرض الحالي'),
          findsOneWidget);

      // إغلاق العدسة يمسح الكلمة فتعود القائمة كاملة (عرف D-273).
      await tester
          .tap(find.byKey(const ValueKey('vouchers_search_close')));
      await settle(tester);
      expect(find.byType(Card), findsNWidgets(2));
    });

    testWidgets('زر مشاركة الشريط يتمكن بمتانة الصفوف المبحوثة — يتعطل '
        'بفراغ البحث ويعود بالنتيجة الحية (درس س301)',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
      await settle(tester);

      final appBarShare = find.descendant(
          of: find.byType(AppBar), matching: find.byTooltip('مشاركة'));
      // Tooltip داخل IconButton فيبنى الزر جداً منه (الجد لا الابن).
      final appBarShareButton = find
          .ancestor(of: appBarShare, matching: find.byType(IconButton));

      // تمكين ابتداء بمتانة صفوف التبويب النشط (س315 القائم).
      expect(
          tester
              .widget<IconButton>(appBarShareButton)
              .onPressed,
          isNotNull);

      // البحث بلا نتائج — الصفوف المبحوثة تخلو فيتعطل الزر فلا زر ميت.
      await tester
          .tap(find.byKey(const ValueKey('vouchers_search_open')));
      await tester.pump();
      await tester.enterText(
          find.byKey(const ValueKey('vouchers_search_field')), 'zzz');
      await settle(tester);
      expect(tester.widget<IconButton>(appBarShareButton).onPressed, isNull,
          reason: 'بلا صفوف مبحوثة فلا مشاركة أرشيف فارغة');

      // والبحث الحي بنتيجة — الزر حي عليها.
      await tester.enterText(
          find.byKey(const ValueKey('vouchers_search_field')), 'الأمل');
      await settle(tester);
      expect(tester.widget<IconButton>(appBarShareButton).onPressed, isNotNull);
    });

    testWidgets('ورقة قمع التحويلات (التبويب الثاني): المدى حصره — بلا '
        'أقسام كاذبة لمن لا فلاتر له (عرف المستند الواحد بس301)',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      // س400/ب-1: شاشة التحويلات المستقلة (كانت تبويباً بالجامع).
      await tester.pumpWidget(
          MaterialApp(home: BoxTransfersScreen(db: db)));
      await settle(tester);

      // فتح ورقة قمعها.
      await tester
          .tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await settle(tester);

      // المدى بشريطه حاضر — ولا قسم حالة ولا قائم بالتحصيل كاذبان.
      expect(find.text('اليوم'), findsOneWidget);
      expect(find.text('الحالة'), findsNothing,
          reason: 'التحويلات بلا فلتر حالة — لا خيارات كاذبة');
      expect(find.text('القائم بالتحصيل'), findsNothing,
          reason: 'القصر حكر على سندات القبض الطرفية');
      expect(find.byKey(const ValueKey('filter_sheet_clear')),
          findsOneWidget);

      // المسح يغلق الورقة — والقائمة (الفارغة بلا تحويلات) كما هي.
      await tester
          .tap(find.byKey(const ValueKey('filter_sheet_clear')));
      await settle(tester);
      expect(find.text('اليوم'), findsNothing);
    });
  });

  group('س318/د8: الذمم — عدسة تبويب الأرصدة وقمعه بلا مدى', () {
    testWidgets('قمع الأرصدة: قسم الاتجاه بلا شريط مدى (أرصدة لا تاريخ '
        'فيها) — والتصفية الفورية ثم المسح الشامل',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester
          .pumpWidget(MaterialApp(home: ReceivablesScreen(db: db)));
      await settle(tester);

      // الطرفان بالميزان: عميل الأمل مدينة ومورد الشرق دائنة.
      expect(find.text('عميل الأمل'), findsOneWidget);
      expect(find.text('مورد الشرق'), findsOneWidget);

      await tester
          .tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await settle(tester);

      // الورقة بلا شريط مدى (D-321: أرصدة بلا تاريخ) — وقسم الاتجاه
      // برقائقه الثلاث القائمة أنفسها.
      expect(find.text('اليوم'), findsNothing,
          reason: 'بلا مدى تاريخي — الغائب لا يُحشى شريطاً كاذباً');
      expect(find.text('الاتجاه'), findsOneWidget);
      expect(find.text('الكل'), findsOneWidget);
      expect(find.text('مدينة'), findsOneWidget);
      expect(find.text('دائنة'), findsOneWidget);

      // الفلتر بالمدينة — التطبيق فوري خلف الورقة (عقد D-234/D-273).
      await tester.tap(find.text('مدينة'));
      await settle(tester);
      expect(find.text('عميل الأمل'), findsOneWidget);
      expect(find.text('مورد الشرق'), findsNothing);

      // عدّاد الفلتر النشط على كتف القمع — واحد.
      expect(find.widgetWithText(Badge, '1'), findsOneWidget);

      // المسح الشامل يغلق ويعيد الطرفين معاً.
      await tester
          .tap(find.byKey(const ValueKey('filter_sheet_clear')));
      await settle(tester);
      expect(find.text('عميل الأمل'), findsOneWidget);
      expect(find.text('مورد الشرق'), findsOneWidget);
    });

    testWidgets('عدسة الأرصدة: البحث باسم الطرف فوق القراءة — والإغلاق '
        'يمسح فلا يبقى شرط خفي',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester
          .pumpWidget(MaterialApp(home: ReceivablesScreen(db: db)));
      await settle(tester);

      await tester
          .tap(find.byKey(const ValueKey('receivables_search_open')));
      await tester.pump();
      final field =
          find.byKey(const ValueKey('receivables_search_field'));
      expect(find.descendant(of: field, matching: find.text('ابحث باسم الطرف')),
          findsOneWidget);

      await tester.enterText(field, 'مورد');
      await settle(tester);
      expect(find.text('مورد الشرق'), findsOneWidget);
      expect(find.text('عميل الأمل'), findsNothing);

      await tester
          .tap(find.byKey(const ValueKey('receivables_search_close')));
      await settle(tester);
      expect(find.text('عميل الأمل'), findsOneWidget);
      expect(find.text('مورد الشرق'), findsOneWidget);
    });

    testWidgets('تبويب الأعمار بلا عدسة ولا قمع — عدسة فوهجه بجسمه (لا '
        'خيارات كاذبة) والعودة للأرصدة تعيدهما',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester
          .pumpWidget(MaterialApp(home: ReceivablesScreen(db: db)));
      await settle(tester);

      // بالأرصدة: العدسة والقمع حاضران.
      expect(find.byKey(const ValueKey('archive_filter_funnel')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('receivables_search_open')),
          findsOneWidget);

      // بالأعمار: عدسة الفوهج القائمة بجسمها — وبلا قمع ولا عدسة شريط.
      await tester.tap(find.text('أعمار الذمم'));
      await settle(tester);
      expect(find.byKey(const ValueKey('archive_filter_funnel')),
          findsNothing,
          reason: 'الأعمار تقرير بفوهجه — لا فلاتر قُمع له');
      expect(find.byKey(const ValueKey('receivables_search_open')),
          findsNothing);
      expect(find.byType(DropdownButton<int>), findsOneWidget,
          reason: 'عدسة فوهج الأعمار القائمة بجسمها حرفاً');

      // والعودة للأرصدة تعيد عدسته وقمعه.
      await tester.tap(find.text('أرصدة الأطراف'));
      await settle(tester);
      expect(find.byKey(const ValueKey('archive_filter_funnel')),
          findsOneWidget);
    });
  });

  group('س318/د8: التسليم — الشريط العلوي للمتابعة', () {
    testWidgets('قمع التسليم: قسم المورد بلا مدى — والمورد يصفّي فوراً '
        'ثم المسح يعيد الكل',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      // سطر بيع ثانٍ من مورد آخر — كي يفيز الفلتر حقاً بين موردين.
      final customerId = (await db
              .customSelect("SELECT id FROM parties WHERE number = '0001'")
              .getSingle())
          .data['id'] as int;
      final oilId = (await db
              .customSelect("SELECT id FROM items WHERE sku = 'Z-100'")
              .getSingle())
          .data['id'] as int;
      final unitId = (await db
              .customSelect("SELECT id FROM units LIMIT 1")
              .getSingle())
          .data['id'] as int;
      final warehouseId = (await db
              .customSelect("SELECT id FROM warehouses LIMIT 1")
              .getSingle())
          .data['id'] as int;
      final eastId = (await db
              .customSelect("SELECT id FROM parties WHERE number = '0002'")
              .getSingle())
          .data['id'] as int;
      final westId = await db.insertParty(
          number: '0009', name: 'مورد الغرب', kind: 'supplier',
          defaultCurrencyId: 1);
      final yearName = (await db
              .customSelect('SELECT name FROM fiscal_years')
              .getSingle())
          .data['name'] as String;
      final sale2 = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$yearName-05-01',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId, qtyBase: 1, unitPriceMinor: 15000),
        ],
      ));
      await db.postInvoice(sale2);

      // المورد المسؤول لكل سطر — الشرقي للأول والغربي للثاني.
      final lineIds = (await db.customSelect(
        'SELECT id FROM invoice_lines WHERE invoice_id = $sale2 ORDER BY id',
      ).getSingle()).data['id'] as int;
      final sale1Id = (await db.customSelect(
              "SELECT id FROM invoices WHERE kind = 'sale' AND id != $sale2")
          .getSingle()).data['id'] as int;
      final line1Id = (await db.customSelect(
        'SELECT id FROM invoice_lines WHERE invoice_id = $sale1Id',
      ).getSingle()).data['id'] as int;
      await db.setInvoiceLineSupplier(line1Id, supplierPartyId: eastId);
      await db.setInvoiceLineSupplier(lineIds, supplierPartyId: westId);

      await tester.pumpWidget(MaterialApp(home: DeliveryScreen(db: db)));
      await settle(tester);

      // سطران غير مستلمين: 6 قطع للشرقي وقطعة للغربي.
      expect(find.text('غير مستلم: 7 قطعة'), findsOneWidget);

      await tester
          .tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await settle(tester);

      // الورقة: قسم المورد برقائقه — وبلا شريط مدى (قائمة تشغيلية).
      expect(find.text('اليوم'), findsNothing,
          reason: 'بلا مدى تاريخي — الغائب لا يُحشى شريطاً كاذباً');
      expect(find.text('حسب المورد'), findsOneWidget);
      expect(find.text('كل الموردين'), findsOneWidget);
      expect(find.text('مورد الشرق'), findsOneWidget);
      expect(find.text('مورد الغرب'), findsOneWidget);

      // فلتر المورد الشرقي — سطره حصره (6 قطع) والتطبيق فوري.
      await tester.tap(find.text('مورد الشرق'));
      await settle(tester);
      expect(find.text('غير مستلم: 6 قطعة'), findsOneWidget);

      // عدّاد الفلتر على كتف القمع — واحد.
      expect(find.widgetWithText(Badge, '1'), findsOneWidget);

      // المسح الشامل يعيد السطرين معاً.
      await tester
          .tap(find.byKey(const ValueKey('filter_sheet_clear')));
      await settle(tester);
      expect(find.text('غير مستلم: 7 قطعة'), findsOneWidget);
    });

    testWidgets('عدسة التسليم بالشريط: البحث بالصنف أو الطرف — والمشاركة '
        'رحلت للشريط وفراغ البحث بلسانه الصادق',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: DeliveryScreen(db: db)));
      await settle(tester);

      // الجسم بلا حقل بحث — رحل للشريط (عقد D-273).
      expect(find.widgetWithText(TextField, 'بحث بالصنف أو الطرف'),
          findsNothing,
          reason: 'حقل البحث القديم بالجسم زال — عدسة الشريط عوضته');
      // العدّاد القائم بجسمه (س-148) باقٍ حرفاً.
      expect(find.text('غير مستلم: 6 قطعة'), findsOneWidget);
      expect(find.byType(DropdownButton<DeliveryBasis>), findsOneWidget);

      // فتح العدسة — الحقل مكان العنوان بلسانه القائم حرفاً.
      await tester
          .tap(find.byKey(const ValueKey('delivery_search_open')));
      await tester.pump();
      final field =
          find.byKey(const ValueKey('delivery_search_field'));
      expect(find.descendant(of: field, matching: find.text('بحث بالصنف أو الطرف')),
          findsOneWidget);

      // البحث بالصنف — السطر باقٍ.
      await tester.enterText(field, 'زيت');
      await settle(tester);
      expect(find.textContaining('زيت محلي'), findsOneWidget);

      // زر المشاركة رحل للشريط العلوي — حياً بالصفوف المفلترة.
      final appBarShare = find.descendant(
          of: find.byType(AppBar), matching: find.byTooltip('مشاركة'));
      expect(
          tester
              .widget<IconButton>(
                  find.ancestor(of: appBarShare, matching: find.byType(IconButton)))
              .onPressed,
          isNotNull);

      // البحث بلا نتائج — الفراغ بلسان سجلات المستندات لا بلسان
      // «كل مسلَّم» الكاذب.
      await tester.enterText(field, 'zzz');
      await settle(tester);
      expect(find.text('لا نتائج مطابقة للبحث ضمن العرض الحالي'),
          findsOneWidget);
      expect(find.text('تم تسليم كل شيء'), findsNothing,
          reason: 'فراغ البحث ليس فراغ اكتمال — لسانان صادقان');

      // الإغلاق يمسح الكلمة فتعود القائمة كاملة.
      await tester
          .tap(find.byKey(const ValueKey('delivery_search_close')));
      await settle(tester);
      expect(find.textContaining('زيت محلي'), findsOneWidget);
    });
  });
}
