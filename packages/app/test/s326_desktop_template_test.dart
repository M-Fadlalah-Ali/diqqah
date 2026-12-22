import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/desktop_shell.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/orders_screen.dart';
import 'package:diqqah_app/quotations_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/doc_labels.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س326 — الدفعة الأولى من مسار التجربة الموحد (بكلمة المالك
/// «اعتمد الترتيب وابدأ بالدفعة الأولى» 2026-12-15): عيبا القالب المزدوج
/// اللذان بلّغهما على سجل الفواتير بويندوز، وترحيل سجل العروض إلى القالب
/// ذاته — فتصير السجلات المستندية الثلاثة الكبرى (الفواتير والطلبات
/// والعروض) تجربةً واحدة:
///
/// **العيب الأول — اللوحة لا تتبع الاختيار**: شاشة التفاصيل المضمّنة
/// تُقرأ مستندها عند الإنشاء حصراً (initState بلا didUpdateWidget) فتختار
/// فاتورة ثانية من القائمة وتتجمد اللوحة على الأولى (س299-2 أثبتت لوحة
/// واحدة لا تبديل المحتوى — فالثغرة عبرت من تحتها).
///
/// **العيب الثاني — زر رجوع داخل اللوحة**: الشريط العلوي الموحد د3
/// يترك رجوعه تلقائيّ الشريط — صحيح للشاشة الكاملة على الضيّق، أما داخل
/// لوحة الشل فيجد المستكشفَ الأعلى فيرسم سهم رجوع يخرج من السجل كله
/// مكرراً رجوع السجل القائم قرب «المبيعات» — فاللوحة المضمّنة بلا رجوع
/// (الشل يملك التنقل: القائمة بجوار اللوحة أبداً لا تختفي).
///
/// **ترحيل العروض**: سجل العروض آخر السجلات الثلاثة الكبرى التحاقاً
/// بعقد الشل (D-255 — «الشل يهجر الشاشةَ الشاشة»): فوق الحد قائمة
/// ولوحة تفاصيل، وعنده وأدنه الدفع بشاشة كاملة كما كان حرفاً — وعيبا
/// القالب أعلاه يُبنى سليماً من أول يوم لا يُهاجر ثم يُرقَّع.
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26) — والحكم بنصوص فريدة ومفاتيح البطاقات القائمة،
/// وعرف س209 لقياس العرض الواسع (`tester.view` بدقة 1.0).

/// العرض الواسع — عرف س209 (دقة 1.0 وقياس فيزيائي 1600×1000 فوق الحد).
void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// عدّاد الدفعات — دليل «اللوحة لا الشاشة المنبثقة».
class _PushRecorder extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushes++;
}

Future<void> _pumpAndSettleList(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// معرّفا فاتورتي الدورة (شراؤها وبيعها) — بترتيب الإدخال.
Future<List<int>> _invoiceIds(DiqqahDatabase db) async {
  final rows =
      await db.customSelect('SELECT id FROM invoices ORDER BY id').get();
  return [for (final r in rows) r.data['id'] as int];
}

/// أمر مسودة باتجاهه — بيع لزبون وشراء لمورد (تسميتان مختلفتان
/// فتفيان بديل المحتوى بين الاختيارين).
Future<int> _seedOrderDraft(DiqqahDatabase db, OrderDirection direction,
    {required String orderDate, required String expectedDate}) async {
  final partyKind = direction == OrderDirection.sale
      ? 'customer'
      : 'supplier';
  final party = await db.customSelect(
      "SELECT id FROM parties WHERE kind = '$partyKind' "
      'ORDER BY id LIMIT 1').getSingle();
  final unit = await db.customSelect(
      'SELECT id FROM units ORDER BY id LIMIT 1').getSingle();
  final item = await db.customSelect(
      'SELECT id FROM items ORDER BY id LIMIT 1').getSingle();
  final warehouse = await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1').getSingle();
  return db.createOrderDraft(OrderDraft(
    direction: direction,
    partyId: party.data['id'] as int,
    warehouseId: warehouse.data['id'] as int,
    orderDate: orderDate,
    expectedDate: expectedDate,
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

/// عرض مسودة باتجاهه — بيع لزبون وشراء لمورد (سند تسميتين مختلفتين).
Future<int> _seedQuotationDraft(
    DiqqahDatabase db, QuotationDirection direction) async {
  final partyKind =
      direction == QuotationDirection.sale ? 'customer' : 'supplier';
  final party = await db.customSelect(
      "SELECT id FROM parties WHERE kind = '$partyKind' "
      'ORDER BY id LIMIT 1').getSingle();
  final unit = await db.customSelect(
      'SELECT id FROM units ORDER BY id LIMIT 1').getSingle();
  final item = await db.customSelect(
      'SELECT id FROM items ORDER BY id LIMIT 1').getSingle();
  return db.createQuotationDraft(QuotationDraft(
    direction: direction,
    quoteDate: '2026-12-01',
    validUntil: '2026-12-31',
    partyId: party.data['id'] as int,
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

/// سجل مدفوع على المستكشف — الوضع الحقيقي للتطبيق (السجل يُفتح من
/// «المبيعات» فوق جذر) فالرجوع صحيح لشريط السجل نفسه، والاختبار يحكم
/// على رجوع اللوحة المضمّنة وحده حصراً.
Future<void> _pumpPushedArchive(WidgetTester tester, Widget archive) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          key: const ValueKey('s326_open_archive'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => archive),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('s326_open_archive')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار (test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  group('س326 أ: الفواتير — عيبا القالب المزدوج', () {
    testWidgets('س326-1: اللوحة تتبع الاختيار — الاختيار الثاني '
        'يستبدل محتوى اللوحة لا شكلها فقط', (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final ids = await _invoiceIds(db);
      expect(ids.length, greaterThanOrEqualTo(2),
          reason: 'دورة البذر بفاتورتين على الأقل');

      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(db: db, initialDatePreset: null)));
      await _pumpAndSettleList(tester);

      // الاختيار الأول: تسمية الأولى بشريط اللوحة.
      final first = await db.invoiceById(ids.first);
      final second = await db.invoiceById(ids.last);
      expect(first, isNotNull);
      expect(second, isNotNull);
      final label1 = invoiceDisplayLabelOf(first!);
      final label2 = invoiceDisplayLabelOf(second!);
      expect(label1, isNot(label2),
          reason: 'تسميتا فاتورتي الدورة مختلفتان — أساس الحكم');

      await tester.tap(find.byKey(ValueKey('invoice_row_${ids.first}')));
      await _pumpAndSettleList(tester);
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label1)),
          findsOneWidget,
          reason: 'الاختيار الأول: تسمية الأولى بشريط اللوحة');

      // العيب الأول: الاختيار الثاني يجمّد اللوحة على الأولى —
      // الحكم بشريط اللوحة حصراً (سطر «المستند» بجسم التفاصيل يحمل
      // التسمية ذاتها فلا يصلح حكّاً للتبديل).
      await tester.tap(find.byKey(ValueKey('invoice_row_${ids.last}')));
      await _pumpAndSettleList(tester);
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label2)),
          findsOneWidget,
          reason: 'الاختيار الثاني: شريط اللوحة يحمل تسمية الثانية');
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label1)),
          findsNothing,
          reason: 'الأولى زالت من شريط اللوحة — المحتوى تبادل');
    });

    testWidgets('س326-2: لا زر رجوع داخل لوحة الشل — رجوع واحد '
        'للسجل وحده (لا مزدوج يخرج من السجل كله)', (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final ids = await _invoiceIds(db);

      await _pumpPushedArchive(
          tester, InvoicesScreen(db: db, initialDatePreset: null));

      await tester.tap(find.byKey(ValueKey('invoice_row_${ids.first}')));
      await _pumpAndSettleList(tester);

      // رجوع السجل القائم باقٍ (السجل مُدفع فوق الجذر) — واحد لا غير.
      expect(find.byType(BackButton), findsOneWidget,
          reason: 'رجوع السجل نفسه باقٍ — خارج نطاق العيب');
      // العيب الثاني: رجوع ثانٍ داخل اللوحة المضمّنة يخرج من السجل
      // كله مكرراً رجوع السجل — اللوحة بلا رجوع (القائمة بجوارها أبداً).
      expect(
          find.descendant(
              of: find.byType(InvoiceDetailScreen),
              matching: find.byType(BackButton)),
          findsNothing,
          reason: 'لا رجوع داخل لوحة الشل — الشل يملك التنقل');
    });

    testWidgets('س326-3: على الضيّق شاشة التفاصيل الكاملة برجوعها '
        'كما كان (الجوال لا يُمس)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final ids = await _invoiceIds(db);

      await _pumpPushedArchive(
          tester, InvoicesScreen(db: db, initialDatePreset: null));

      await tester.tap(find.byKey(ValueKey('invoice_row_${ids.first}')));
      await _pumpAndSettleList(tester);

      expect(find.byType(InvoiceDetailScreen), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(InvoiceDetailScreen),
              matching: find.byType(BackButton)),
          findsOneWidget,
          reason: 'الشاشة الكاملة على الضيّق برجوعها القائم حرفاً');
    });
  });

  group('س326 ب: الطلبات — العيبان التوأمان', () {
    testWidgets('س326-4: اللوحة تتبع الاختيار — أمر البيع ثم أمر '
        'الشراء يستبدلان المحتوى', (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final yearRows =
          await db.customSelect('SELECT name FROM fiscal_years').get();
      final year = int.parse(yearRows.single.data['name'] as String);
      final saleId = await _seedOrderDraft(db, OrderDirection.sale,
          orderDate: '$year-03-15', expectedDate: '$year-03-20');
      final purchaseId = await _seedOrderDraft(db, OrderDirection.purchase,
          orderDate: '$year-03-16', expectedDate: '$year-03-21');

      await tester.pumpWidget(MaterialApp(
          home: OrdersScreen(db: db, initialDatePreset: null)));
      await _pumpAndSettleList(tester);

      final label1 = S.ordersDraft(OrderDirection.sale.label);
      final label2 = S.ordersDraft(OrderDirection.purchase.label);
      expect(label1, isNot(label2));

      await tester.tap(find.byKey(ValueKey('order_row_$saleId')));
      await _pumpAndSettleList(tester);
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label1)),
          findsOneWidget,
          reason: 'الاختيار الأول: مسودة أمر البيع بشريط اللوحة');

      await tester.tap(find.byKey(ValueKey('order_row_$purchaseId')));
      await _pumpAndSettleList(tester);
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label2)),
          findsOneWidget,
          reason: 'الاختيار الثاني: شريط اللوحة يحمل أمر الشراء');
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label1)),
          findsNothing,
          reason: 'مسودة البيع زالت من شريط اللوحة — المحتوى تبادل');
    });

    testWidgets('س326-5: لا زر رجوع داخل لوحة أوامر الشل', (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final yearRows =
          await db.customSelect('SELECT name FROM fiscal_years').get();
      final year = int.parse(yearRows.single.data['name'] as String);
      final orderId = await _seedOrderDraft(db, OrderDirection.sale,
          orderDate: '$year-03-15', expectedDate: '$year-03-20');

      await _pumpPushedArchive(
          tester, OrdersScreen(db: db, initialDatePreset: null));

      await tester.tap(find.byKey(ValueKey('order_row_$orderId')));
      await _pumpAndSettleList(tester);

      expect(
          find.descendant(
              of: find.byType(OrderDetailScreen),
              matching: find.byType(BackButton)),
          findsNothing,
          reason: 'لا رجوع داخل لوحة أوامر الشل — توأم الفواتير');
    });
  });

  group('س326 ج: العروض — الالتحاق بالقالب الموحد', () {
    testWidgets('س326-6: فوق الحد يسكن سجل العروض شلَّ العمودين — '
        'والاختيار يفتح التفاصيل باللوحة لا بشاشة منبثقة', (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final saleId = await _seedQuotationDraft(db, OrderDirection.sale);
      final recorder = _PushRecorder();

      await tester.pumpWidget(MaterialApp(
        home: QuotationsScreen(db: db, initialDatePreset: null),
        navigatorObservers: [recorder],
      ));
      await _pumpAndSettleList(tester);

      expect(find.byType(DiqqahDesktopShell), findsOneWidget,
          reason: 'العرض آخر السجلات الكبرى التحاقاً بشل العمودين');
      expect(find.text(S.desktopShellPickQuotation), findsOneWidget,
          reason: 'بديل الفراغ بلسانه قبل أول اختيار — لا نص مضمن');
      expect(find.byType(QuotationDetailScreen), findsNothing);
      recorder.pushes = 0;

      await tester.tap(find.byKey(ValueKey('quotation_row_$saleId')));
      await _pumpAndSettleList(tester);

      expect(find.byType(QuotationDetailScreen), findsOneWidget,
          reason: 'تفاصيل العرض بلوحة الشل المضمّنة');
      expect(find.text(S.desktopShellPickQuotation), findsNothing,
          reason: 'بديل الفراغ انقضى بالاختيار');
      expect(recorder.pushes, 0,
          reason: 'لا شاشة منبثقة — عقد الشل للسجلات الثلاثة');
      final row = (await db.listQuotations())
          .firstWhere((q) => q.id == saleId);
      expect(
          find.descendant(
              of: find.byType(AppBar),
              matching: find.text(quotationDisplayLabel(row))),
          findsOneWidget,
          reason: 'د3: عنوان لوحة العروض بالنوع والرقم');
    });

    testWidgets('س326-7: اختيار العرض الثاني يستبدل محتوى اللوحة — '
        'ولا رجوع داخلها (سليمان من أول يوم)', (tester) async {
      _bigView(tester);
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final saleId = await _seedQuotationDraft(db, OrderDirection.sale);
      final purchaseId =
          await _seedQuotationDraft(db, OrderDirection.purchase);

      await _pumpPushedArchive(
          tester, QuotationsScreen(db: db, initialDatePreset: null));

      // م-0-3 (س382 — صياغة العروض المقررة 7-5): لسان العروض لا
      // الأوامر — «مسودة عرض بيع» لا «مسودة أمر بيع».
      final label1 =
          S.quotationsDraft(S.quotationsSaleDirectionLabel);
      final label2 =
          S.quotationsDraft(S.quotationsPurchaseDirectionLabel);

      await tester.tap(find.byKey(ValueKey('quotation_row_$saleId')));
      await _pumpAndSettleList(tester);
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label1)),
          findsOneWidget,
          reason: 'الاختيار الأول: مسودة عرض البيع بشريط اللوحة');

      await tester.tap(find.byKey(ValueKey('quotation_row_$purchaseId')));
      await _pumpAndSettleList(tester);
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label2)),
          findsOneWidget,
          reason: 'الاختيار الثاني: شريط اللوحة يحمل عرض الشراء');
      expect(
          find.descendant(
              of: find.byType(AppBar), matching: find.text(label1)),
          findsNothing,
          reason: 'عرض البيع زال — المحتوى تبادل');
      expect(
          find.descendant(
              of: find.byType(QuotationDetailScreen),
              matching: find.byType(BackButton)),
          findsNothing,
          reason: 'لا رجوع داخل لوحة عروض الشل — من أول يوم');
    });

    testWidgets('س326-8: عند الحد وأدنه سجل العروض بنيته القائمة — '
        'والاختيار يدفع شاشة التفاصيل كما كان', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final saleId = await _seedQuotationDraft(db, OrderDirection.sale);
      final recorder = _PushRecorder();

      await tester.pumpWidget(MaterialApp(
        home: QuotationsScreen(db: db, initialDatePreset: null),
        navigatorObservers: [recorder],
      ));
      await _pumpAndSettleList(tester);

      expect(find.byType(DiqqahDesktopShell), findsNothing,
          reason: 'ساحة الاختبار الافتراضية عند الحد — لا شل');
      expect(find.text(S.desktopShellPickQuotation), findsNothing);
      recorder.pushes = 0;

      await tester.tap(find.byKey(ValueKey('quotation_row_$saleId')));
      await _pumpAndSettleList(tester);

      expect(find.byType(QuotationDetailScreen), findsOneWidget);
      expect(recorder.pushes, 1,
          reason: 'الدفع بشاشة كاملة على الضيّق — السلوك القائم');
    });
  });
}
