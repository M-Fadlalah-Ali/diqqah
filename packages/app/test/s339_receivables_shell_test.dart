import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/aging_prefs.dart' show agingPresetIndex;
import 'package:diqqah_app/desktop_shell.dart';
import 'package:diqqah_app/receivables_screen.dart';
import 'package:diqqah_app/statement_views.dart' show AgingPartyDetailBody;
import 'package:diqqah_app/l10n/app_strings.dart';

import 'test_guard.dart';

/// اختبارات س339 — الذمم وأعمارها بلوحتي الشل (بأمر المالك «لننه خطوة
/// الذمم وأعمارها وبناء النسخة والتوثيق والرفع والمزامنة» متممة موجة
/// شل العمودين س326..س331 — فكان سؤاله «لماذا لم تطبق آلية الفواتير
/// والأطراف والأصناف على الذمم وأعمار الذمم؟» وجوابها التطبيق):
///
/// **تبويب الأرصدة**: فوق الحد شل العمودين — قائمة الأرصدة عموداً
/// أولاً وكشف حساب الطرف المختار لوحةً ثانية (الشاشة القائمة بعينها
/// مضمّنة بلا رجوع — عرف F-166) — وعنده وأدنه الدفع بشاشة كاملة
/// برجوعها كما كان حرفاً.
///
/// **تبويب الأعمار**: فوق الحد قائمة الأعمار عموداً أولاً وأعمار ذمة
/// الطرف المختار لوحةً ثانية — فوهجه بلسان التقرير وفواتيره المفتوحة
/// بيوم استحقاقها وتأخرها (قراءة فوق صف التقرير حصراً — لا قارئة
/// جديدة) — وعنده وأدنه لا نقرة أصلاً كما كان (لا موضع مختبر قائم
/// يتحرك).
///
/// **استقلال الاختيارين بتبويبيهما** (درس س338 المسطر): اختيار الأرصدة
/// بانتظاره برجوع تبويبه واختيار الأعمار بانتظاره — ولا يتسرب جسم
/// عائلة إلى لوحة عائلة أخرى.
///
/// **تغيّر فوهج الأعمار يمحو اختيارها**: أرقام الفوهة القديمة لا تبقى
/// بلوحة العرض بعد تبدّل الفوهج — الفوهج عدسةٌ فتغيّرها يبدأ العرض
/// من فراغ صادق.
///
/// كُتبت قبل التنفيذ فحالت دون الترجمة دونها (اللسانان والجسمان
/// واللوحتان لم يكونا موجودين) — نمط بوابات المستشار القائم.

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

/// ضخّات محدودة لا pumpAndSettle (درس س22..س26).
Future<void> _pumpSteady(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

/// تاريخ بنسبي عن اليوم — كنترول الاستحقاق بلا هشاشة تاريخ التشغيل
/// (نمط aging_journal_test حرفاً).
String _isoFromToday(int days) {
  final d = DateTime.now().add(Duration(days: days));
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// أرضية الأرقام المعروفة لاختبارات الشل — نمط seedKnownCycle ذاته
/// باستحقاقين مضبوطين عن اليوم: بيع العميل 6×150.00 آجل مستحق قبل
/// 45 يوماً (فوهة «31 حتى 60 يوماً» بالافتراضي 30/60/90/120) وشراء
/// المورد 10×100.00 آجل غير مستحق (بعد 30 يوماً) — فالعميل مدينة
/// 900.00 بفواتيرها والمورد دائن 1,000.00 غير مستحق.
Future<({int customerId, int supplierId, String saleNumber})> _seedCycle(
    DiqqahDatabase db) async {
  final yearRows = await db.customSelect('SELECT name FROM fiscal_years').get();
  final year = int.parse(yearRows.single.data['name'] as String);
  final date = '$year-03-15';
  final unitId = await db.insertUnit(name: 'قطعة');
  final oilId = await db.insertItem(
      sku: 'Z-100',
      name: 'زيت محلي',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 25000,
      salePriceMinor: 40000,
      priceCurrencyId: 1);
  final customerId = await db.insertParty(
      number: '0001',
      name: 'عميل الأمل',
      kind: 'customer',
      defaultCurrencyId: 1);
  final supplierId = await db.insertParty(
      number: '0002',
      name: 'مورد الشرق',
      kind: 'supplier',
      defaultCurrencyId: 1);
  final boxId = (await db.customSelect(
    'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
  ).getSingle()).data['id'] as int;
  final warehouseId = (await db.customSelect(
    'SELECT id FROM warehouses ORDER BY id LIMIT 1',
  ).getSingle()).data['id'] as int;
  final capitalId = (await db.customSelect(
    "SELECT id FROM accounts WHERE code = '311'",
  ).getSingle()).data['id'] as int;

  // ضخ رأس المال 5,000.00 (سند قبض بغير طرف على 311).
  final capitalVoucher = await db.createVoucherDraft(VoucherDraft(
    kind: VoucherKind.receipt,
    dateText: date,
    directAccountId: capitalId,
    cashBoxId: boxId,
    amountDocMinor: 500000,
  ));
  await db.postVoucher(capitalVoucher);

  // شراء آجل 10×100.00 = 1,000.00 غير مستحق (استحقاقه بعد 30 يوماً).
  final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
    kind: InvoiceKind.purchase,
    dateText: date,
    partyId: supplierId,
    warehouseId: warehouseId,
    lines: [
      InvoiceLineDraft(
          itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 10000),
    ],
  ));
  await db.postInvoice(purchaseId);
  await db.customStatement(
      'UPDATE invoices SET due_date = ? WHERE id = ?', [_isoFromToday(30), purchaseId]);

  // بيع آجل 6×150.00 = 900.00 مستحق قبل 45 يوماً (فوهة 31-60).
  final saleId = await db.createInvoiceDraft(InvoiceDraft(
    kind: InvoiceKind.sale,
    dateText: date,
    partyId: customerId,
    warehouseId: warehouseId,
    lines: [
      InvoiceLineDraft(
          itemId: oilId, unitId: unitId, qtyBase: 6, unitPriceMinor: 15000),
    ],
  ));
  await db.postInvoice(saleId);
  await db.customStatement(
      'UPDATE invoices SET due_date = ? WHERE id = ?', [_isoFromToday(-45), saleId]);

  final saleNumber = (await db.customSelect(
    'SELECT number FROM invoices WHERE id = $saleId',
  ).getSingle()).data['number'] as String;

  return (
    customerId: customerId,
    supplierId: supplierId,
    saleNumber: saleNumber,
  );
}

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // الفوهج الافتراضية ساكنة بين الاختبارات — كل اختبار يبدأ منها.
  setUp(() => agingPresetIndex.value = 0);

  testWidgets('س339-1: فوق الحد شل الذمم بتبويب الأرصدة — نقرة الطرف '
      'تعرض كشفه باللوحة لا شاشة منبثقة وبلا رجوع', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final seed = await _seedCycle(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: ReceivablesScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'شاشة الذمم تسكن شل العمودين فوق الحد');
    expect(find.text(S.desktopShellPickBalance), findsOneWidget,
        reason: 'بديل فراغ تبويب الأرصدة بلسانه قبل أول اختيار');
    expect(find.byType(PartyStatementPage), findsNothing);
    recorder.pushes = 0;

    await tester
        .ensureVisible(find.byKey(ValueKey('receivable_row_${seed.customerId}')));
    await tester.tap(find.byKey(ValueKey('receivable_row_${seed.customerId}')));
    await _pumpSteady(tester);

    expect(find.byType(PartyStatementPage), findsOneWidget,
        reason: 'كشف حساب الطرف المختار مضمّن بلوحة الشل');
    expect(find.text(S.desktopShellPickBalance), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(recorder.pushes, 0, reason: 'لا شاشة منبثقة — عقد الشل');
    expect(find.byType(BackButton), findsNothing,
        reason: 'اللوحة المضمّنة بلا رجوع — الشل يملك التنقل (س326)');
    expect(find.text(S.receivablesStatementOf('عميل الأمل')), findsOneWidget,
        reason: 'لوحة الكشف بعنوان الطرف المختار نفسه');
  });

  testWidgets('س339-2: الضيّق بقائمته — نقرة الطرف تدفع كشفه شاشةً '
      'كاملة برجوعها كما كانت', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final seed = await _seedCycle(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: ReceivablesScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'عند الحد وأدنه البنية القائمة حرفاً');
    // مسار الافتتاح نفسه دفعة عند المراقب — يُصفَّر قبل النقرة كي
    // يقيس العدّاد نقرة الطرف وحدها (نمط س331 ذاته).
    recorder.pushes = 0;

    await tester
        .tap(find.byKey(ValueKey('receivable_row_${seed.customerId}')));
    await _pumpSteady(tester);

    expect(find.byType(PartyStatementPage), findsOneWidget,
        reason: 'الشاشة الكاملة بديل اللوحة على الضيّق');
    expect(find.byType(BackButton), findsOneWidget,
        reason: 'الشاشة الكاملة برجوعها القائم حرفاً');
    expect(recorder.pushes, 1,
        reason: 'نقرة الضيّق تدفع شاشة كاملة كما كان');
    expect(find.text(S.receivablesStatementOf('عميل الأمل')), findsOneWidget);
  });

  testWidgets('س339-3: فوق الحد تبويب الأعمار بلوحته — أعمار ذمة الطرف '
      'بفوهجها وفواتيرها المفتوحة قراءةً فوق صف التقرير', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final seed = await _seedCycle(db);
    final recorder = _PushRecorder();
    final dueSale = _isoFromToday(-45);

    await tester.pumpWidget(MaterialApp(
      home: ReceivablesScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    // الانتقال إلى تبويب الأعمار (نقرة رأس التبويب).
    await tester.tap(find.text(S.receivablesAging));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'الشل قائم بتبويب الأعمار كما بالأرصدة');
    expect(find.text(S.desktopShellPickAging), findsOneWidget,
        reason: 'بديل فراغ تبويب الأعمار بلسانه قبل أول اختيار');
    recorder.pushes = 0;

    await tester
        .ensureVisible(find.byKey(ValueKey('aging_row_${seed.customerId}')));
    await tester.tap(find.byKey(ValueKey('aging_row_${seed.customerId}')));
    await _pumpSteady(tester);

    expect(find.byType(AgingPartyDetailBody), findsOneWidget,
        reason: 'أعمار ذمة الطرف المختار مضمّنة بلوحة الشل');
    expect(find.text(S.desktopShellPickAging), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(recorder.pushes, 0, reason: 'لا شاشة منبثقة — عقد الشل');
    expect(find.text(S.agingDetailTotalOf('900.00')), findsOneWidget,
        reason: 'ذمته المفتوحة من صف التقرير ذاته');
    expect(find.text('31 حتى 60 يوماً'), findsOneWidget,
        reason: 'فوهة التأخر بلسان التقرير حرفاً');
    expect(find.text(S.invoiceNumber(seed.saleNumber)), findsOneWidget,
        reason: 'فاتورته المفتوحة بوجهها القائم (نمط ورقة التقارير)');
    expect(
        find.text(S.dueDateWith(dueSale, S.overdueDays(45))), findsOneWidget,
        reason: 'استحقاقها وتأخرها بالصيغة القائمة نفسها');
  });

  testWidgets('س339-4: استقلال الاختيارين بتبويبيهما — كشف الأرصدة '
      'بانتظاره وأعمارها بانتظارها ولا تسرب بين اللوحتين (درس س338)',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final seed = await _seedCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReceivablesScreen(db: db)));
    await _pumpSteady(tester);

    // اختيار بالأرصدة — الكشف بلوحته.
    await tester
        .ensureVisible(find.byKey(ValueKey('receivable_row_${seed.customerId}')));
    await tester.tap(find.byKey(ValueKey('receivable_row_${seed.customerId}')));
    await _pumpSteady(tester);
    expect(find.byType(PartyStatementPage), findsOneWidget);

    // الانتقال إلى الأعمار: لوحتها بلسانها — كشف الأرصدة لا يبقى.
    await tester.tap(find.text(S.receivablesAging));
    await _pumpSteady(tester);
    expect(find.text(S.desktopShellPickAging), findsOneWidget,
        reason: 'لوحة الأعمار تبدأ بلسان فراغها لا بكشف الأرصدة');
    expect(find.byType(PartyStatementPage), findsNothing,
        reason: 'لا يبقى باللوحة محتوى عائلة غير نشطة');

    // اختيار بالأعمار — أعمار الذمة بلوحتها.
    await tester
        .ensureVisible(find.byKey(ValueKey('aging_row_${seed.customerId}')));
    await tester.tap(find.byKey(ValueKey('aging_row_${seed.customerId}')));
    await _pumpSteady(tester);
    expect(find.byType(AgingPartyDetailBody), findsOneWidget);

    // العودة إلى الأرصدة: كشفها بانتظاره — جسم الأعمار لا يتسرب.
    await tester.tap(find.text(S.receivablesTitle));
    await _pumpSteady(tester);
    expect(find.byType(PartyStatementPage), findsOneWidget,
        reason: 'اختيار الأرصدة بانتظاره برجوع تبويبه');
    expect(find.byType(AgingPartyDetailBody), findsNothing,
        reason: 'لا يبقى باللوحة محتوى عائلة غير نشطة');

    // والعودة إلى الأعمار: اختيارها بانتظاره كذلك.
    await tester.tap(find.text(S.receivablesAging));
    await _pumpSteady(tester);
    expect(find.byType(AgingPartyDetailBody), findsOneWidget,
        reason: 'اختيار الأعمار بانتظاره برجوع تبويبه');
  });

  testWidgets('س339-5: تغيّر فوهج الأعمار يمحو اختيارها — لا تبقى '
      'أرقام فوهة قديمة بلوحة العرض', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final seed = await _seedCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReceivablesScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.text(S.receivablesAging));
    await _pumpSteady(tester);
    await tester
        .ensureVisible(find.byKey(ValueKey('aging_row_${seed.customerId}')));
    await tester.tap(find.byKey(ValueKey('aging_row_${seed.customerId}')));
    await _pumpSteady(tester);
    expect(find.byType(AgingPartyDetailBody), findsOneWidget,
        reason: 'الاختيار قائم قبل تغيّر الفوهج');

    // تغيّر الفوهج (15/30/60/90) — اختيار الأعمار يمحى فلا تبقى
    // أرقام فوهة قديمة بلسان جديد.
    agingPresetIndex.value = 1;
    await _pumpSteady(tester);

    expect(find.text(S.desktopShellPickAging), findsOneWidget,
        reason: 'لوحة الأعمار تعود بلسان فراغها بعد تبدّل الفوهج');
    expect(find.byType(AgingPartyDetailBody), findsNothing,
        reason: 'توزيع الفوهة القديمة لا يبقى بعد تبدّلها');
  });
}
