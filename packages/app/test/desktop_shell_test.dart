import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/desktop_shell.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/orders_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/doc_labels.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات شل سطح المكتب المزدوج (D-255 — الموجة 5 س299 بإذن المالك
/// «تمام تابع التنفيذ» الممدد لإذن «ابدأ التنفيذ» بس282 — الوثيقة
/// التصميمية docs/20 §5): أول شاشتين مهاجرتين — الفواتير ثم الطلبات —
/// فوق حد م06 (800) يسكن السجلَ شلُّ العمودين: قائمة البطاقات
/// المزدوجة عموداً أول ولوحة التفاصيل للسجل المختار ثانياً، والاختيار
/// يفتح التفاصيل في اللوحة لا بشاشة منبثقة — وعند الحد وأدنه (ساحة
/// الاختبار الافتراضية 800×600) البنية القائمة كما هي حرفاً فلا موضع
/// مختبر قائم يتحرك (docs/20 §5 بند 5).
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26) — والحكم بنصوص فريدة ومفاتيح البطاقات القائمة،
/// وعرف س209 لقياس العرض الواسع: `tester.view` بدقة 1.0 بنمط _bigView
/// الموثق batch27/28/30.

/// العرض الواسع — عرف س209 (دقة 1.0 وقياس فيزيائي 1600×1000 فوق الحد).
void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// عدّاد الدفعات — دليل «اللوحة لا الشاشة المنبثقة»: صفر دفعات مع
/// تفاصيل ظاهرة يعني التفاصيل في اللوحة المضمّنة لا بمسار جديد.
class _PushRecorder extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushes++;
}

/// معرّفا فاتورتي الدورة (شراؤها وبيعها) — بترتيب الإدخال.
Future<List<int>> _invoiceIds(DiqqahDatabase db) async {
  final rows =
      await db.customSelect('SELECT id FROM invoices ORDER BY id').get();
  return [for (final r in rows) r.data['id'] as int];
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
    expectedDate: '$year-03-20',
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

Future<void> _pumpAndSettleList(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار (test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  testWidgets('س299-1: فوق الحد يسكن سجل الفواتير شلَّ العمودين — '
      'ولوحة التفاصيل الفارغة بلسانها قبل أول اختيار', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final ids = await _invoiceIds(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoicesScreen(db: db, initialDatePreset: null)));
    await _pumpAndSettleList(tester);

    // D-255: الشل المزدوج قائم فوق الحد — والقائمة الرئيسية ببطاقتيها.
    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'D-255: الشل المزدوج قائم فوق حد م06');
    expect(
        find.byKey(ValueKey('invoice_row_${ids.first}')), findsOneWidget,
        reason: 'بطاقة الدورة الأولى بعمود القائمة الرئيسية');
    expect(find.byKey(ValueKey('invoice_row_${ids.last}')), findsOneWidget,
        reason: 'بطاقة الدورة الثانية بعمود القائمة الرئيسية');
    // ولوحة التفاصيل قبل أول اختيار بديل الفراغ بلسانه لا شاشة.
    expect(find.byType(InvoiceDetailScreen), findsNothing);
    expect(find.text(S.desktopShellPickInvoice), findsOneWidget,
        reason: 'بديل الفراغ بلسانه — لا نص مضمن');
  });

  testWidgets('س299-2: اختيار الفاتورة يفتح تفاصيلها في لوحة الشل — '
      'لا بشاشة منبثقة (صفر دفعات مسار) والاختيار الثاني يستبدل',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final ids = await _invoiceIds(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: InvoicesScreen(db: db, initialDatePreset: null),
      navigatorObservers: [recorder],
    ));
    await _pumpAndSettleList(tester);
    // صفر الدفعات بعد الإقلاع — العدّ لحظة الاختيار لا لحظة home.
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('invoice_row_${ids.first}')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // نص القرار حرفاً: «الاختيار من القائمة يفتح التفاصيل في اللوحة
    // لا بشاشة منبثقة» — التفاصيل حاضرة وصفر دفعات مسار.
    expect(find.byType(InvoiceDetailScreen), findsOneWidget,
        reason: 'التفاصيل بلوحة الشل المضمّنة');
    expect(find.text(S.desktopShellPickInvoice), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    // د3 (توحيد الشريط العلوي): عنوان اللوحة بالنوع والرقم — صيغة
    // العائلة القائمة لا الجملة العامة (بالشريط حصراً — سطر «المستند»
    // بجسم التفاصيل يحمل التسمية ذاتها ببياناته).
    final invoice = await db.invoiceById(ids.first);
    expect(invoice, isNotNull, reason: 'فاتورة الدورة المزروعة');
    expect(
        find.descendant(
            of: find.byType(AppBar),
            matching: find.text(invoiceDisplayLabelOf(invoice!))),
        findsOneWidget,
        reason: 'د3: عنوان لوحة التفاصيل بالنوع والرقم');
    expect(recorder.pushes, 0,
        reason: 'لا شاشة منبثقة — الدليل العددي لنص القرار');
    // والقائمة الرئيسية باقية بجوار اللوحة ببطاقاتها.
    expect(find.byKey(ValueKey('invoice_row_${ids.last}')), findsOneWidget);

    // والاختيار الثاني يستبدل محتوى اللوحة — لا يكدّس شاشات.
    await tester.tap(find.byKey(ValueKey('invoice_row_${ids.last}')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(InvoiceDetailScreen), findsOneWidget,
        reason: 'الاستبدال لا التكديس — لوحة واحدة دائماً');
    expect(recorder.pushes, 0);
  });

  testWidgets('س299-3: عند الحد وأدنه الشل غائب — البنية القائمة حرفاً '
      '(ساحة الاختبار الافتراضية تحت الحد)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final ids = await _invoiceIds(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoicesScreen(db: db, initialDatePreset: null)));
    await _pumpAndSettleList(tester);

    // docs/20 §5 بند 5: الحد 800 = عرض ساحة الاختبار الافتراضي —
    // فالشل لا يقوم عنده ولا تحته ولا يظهر بديل فراغ لوحته.
    expect(find.byType(DiqqahDesktopShell), findsNothing);
    expect(find.text(S.desktopShellPickInvoice), findsNothing);
    expect(find.byKey(ValueKey('invoice_row_${ids.first}')), findsOneWidget);
  });

  testWidgets('س299-4: على الضيّق اختيار الفاتورة يدفع شاشة التفاصيل '
      'كاملةً كما كان', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final ids = await _invoiceIds(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: InvoicesScreen(db: db, initialDatePreset: null),
      navigatorObservers: [recorder],
    ));
    await _pumpAndSettleList(tester);
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('invoice_row_${ids.first}')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // المسار القائم: شاشة تفاصيل مدفوعة بمسار جديد — كما كان حرفاً.
    expect(find.byType(InvoiceDetailScreen), findsOneWidget);
    expect(recorder.pushes, 1,
        reason: 'الدفع بشاشة كاملة على الضيّق — السلوك القائم');
  });

  testWidgets('س299-5: فوق الحد يسكن سجل الطلبات شلَّ العمودين — '
      'واختيار الأمر يفتح تفاصيله في اللوحة بلا دفع مسار',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final orderId = await _seedOrderDraft(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: OrdersScreen(db: db, initialDatePreset: null),
      navigatorObservers: [recorder],
    ));
    await _pumpAndSettleList(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'D-255: الشل المزدوج قائم فوق حد م06 — الطلبات');
    expect(find.byKey(ValueKey('order_row_$orderId')), findsOneWidget,
        reason: 'بطاقة الأمر بعمود القائمة الرئيسية');
    expect(find.text(S.desktopShellPickOrder), findsOneWidget,
        reason: 'بديل الفراغ بلسانه قبل أول اختيار');
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('order_row_$orderId')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(OrderDetailScreen), findsOneWidget,
        reason: 'تفاصيل الأمر بلوحة الشل المضمّنة');
    expect(find.text(S.desktopShellPickOrder), findsNothing);
    expect(recorder.pushes, 0,
        reason: 'لا شاشة منبثقة — نص القرار للطلبات كالفواتير');
  });

  testWidgets('س299-6: عند الحد وأدنه سجل الطلبات بنيته القائمة — '
      'والاختيار يدفع شاشة التفاصيل كما كان', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final orderId = await _seedOrderDraft(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: OrdersScreen(db: db, initialDatePreset: null),
      navigatorObservers: [recorder],
    ));
    await _pumpAndSettleList(tester);

    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'ساحة الاختبار الافتراضية عند الحد — لا شل');
    expect(find.text(S.desktopShellPickOrder), findsNothing);
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('order_row_$orderId')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // المسار القائم: شاشة تفاصيل مدفوعة — ثم إنعاش القائمة بعدها.
    expect(find.byType(OrderDetailScreen), findsOneWidget);
    expect(recorder.pushes, 1,
        reason: 'الدفع بشاشة كاملة على الضيّق — السلوك القائم');
  });
}
