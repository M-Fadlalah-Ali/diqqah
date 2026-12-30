import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Variable;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/box_warehouse_statements.dart';
import 'package:diqqah_app/boxes_screen.dart';
import 'package:diqqah_app/desktop_shell.dart';
import 'package:diqqah_app/warehouses_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'test_guard.dart';

/// اختبارات س331 — كشفا الصندوق والمستودع بلوحتي الشل (بقرار المالك
/// بس330 «يمكن إفراد كشف الصندوق والمستودع بدفعة لاحقة» وأمره «إن كان
/// بإمكانك تنفيذ كشف الصندوق والمستودع وم7 قبل المزامنة دون تعارضات
/// مع بناء النسخة 0.314 فافعل»):
///
/// **الكشفان يولدان بلوحتيهما معاً**: نقرة الصندوق بشاشته تفتح كشفه —
/// فوق الحد لوحةً بالشل بلا رجوع (الشل يملك التنقل) وعنده وأدنه شاشة
/// كاملة برجوعها القائم — ونقرة المستودع بشاشته كذلك.
///
/// **الرصيد الجاري بجانب كل سطر** (س7) والخاتمة رصيد السجل بعينه —
/// قراءة خالصة فوق ما رُحّل حصراً.
///
/// كُتبت قبل التنفيذ فحالت دون الترجمة دونها (الشاشتان والمفاتيح لم
/// تكن موجودة) — نمط بوابات المستشار القائم.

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

/// الصندوق المزروع الأول من البذر.
Future<int> _defaultBoxId(DiqqahDatabase db) async => (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1')
      .getSingle())
    .data['id'] as int;

/// المستودع المزروع الأول من البذر.
Future<int> _defaultWarehouseId(DiqqahDatabase db) async =>
    (await db.customSelect(
            'SELECT id FROM warehouses ORDER BY id LIMIT 1')
            .getSingle())
        .data['id'] as int;

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // ═════════════ كشف الصندوق ═════════════

  testWidgets('س331-1: فوق الحد شل الصناديق بلوحة كشفه — النقرة تركيب '
      'باللوحة لا دفع مسار وبلا رجوع', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final boxId = await _defaultBoxId(db);
    final boxName = (await db.cashBoxesReport()).first.name;
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: BoxesScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'شاشة الصناديق تسكن شل العمودين فوق الحد');
    expect(find.text(S.desktopShellPickBox), findsOneWidget,
        reason: 'بديل الفراغ بلسانه قبل أول اختيار');
    expect(find.byType(BoxStatementPage), findsNothing);
    recorder.pushes = 0;

    await tester.ensureVisible(find.byKey(ValueKey('box_row_$boxId')));
    await tester.tap(find.byKey(ValueKey('box_row_$boxId')));
    await _pumpSteady(tester);

    expect(find.byType(BoxStatementPage), findsOneWidget,
        reason: 'كشف الصندوق مضمّن بلوحة الشل');
    expect(find.text(S.desktopShellPickBox), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(recorder.pushes, 0, reason: 'لا شاشة منبثقة — عقد الشل');
    expect(find.text(S.boxStatementOf(boxName)), findsOneWidget,
        reason: 'لوحة الكشف بعنوان الصندوق المختار نفسه');
    expect(find.byType(BackButton), findsNothing,
        reason: 'اللوحة المضمّنة بلا رجوع — الشل يملك التنقل (س326)');
  });

  testWidgets('س331-2: الضيّق بقائمته — نقرة الصندوق تدفع كشفه شاشةً '
      'كاملة برجوعها', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final boxId = await _defaultBoxId(db);
    final boxName = (await db.cashBoxesReport()).first.name;

    await tester.pumpWidget(MaterialApp(home: BoxesScreen(db: db)));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'عند الحد وأدنه البنية القائمة حرفاً');

    await tester.tap(find.byKey(ValueKey('box_row_$boxId')));
    await _pumpSteady(tester);

    expect(find.byType(BoxStatementPage), findsOneWidget,
        reason: 'الشاشة الكاملة بديل اللوحة على الضيّق');
    expect(find.byType(BackButton), findsOneWidget,
        reason: 'الشاشة الكاملة برجوعها القائم حرفاً');
    expect(find.text(S.boxStatementOf(boxName)), findsOneWidget);
  });

  testWidgets('س331-3: كشف الصندوق بصفوفه — الرصيد الجاري بجانب كل '
      'سطر وخاتمته رصيد الصندوق', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final boxId = await _defaultBoxId(db);
    final boxName = (await db.cashBoxesReport()).first.name;

    // ضخ رأس مال 500,000 — سند قبض مباشر (س-66).
    final year = int.parse((await db.customSelect(
            'SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String);
    final acc311 = (await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString('311')],
    ).getSingle()).data['id'] as int;
    final capitalId = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '$year-03-15',
      directAccountId: acc311,
      cashBoxId: boxId,
      amountDocMinor: 500000,
    ));
    await db.postVoucher(capitalId);

    await tester.pumpWidget(
        MaterialApp(home: BoxStatementPage(db: db, boxId: boxId, boxName: boxName)));
    await _pumpSteady(tester);

    expect(find.text(S.boxStatementNoEntries), findsNothing,
        reason: 'حركة الضخ حاضرة بالكشف');
    expect(find.text(S.drillBalanceOf('5,000.00')), findsOneWidget,
        reason: 'الرصيد الجاري بعد حركة الضخ (س7) — بفواصل الآلاف القائمة');
    expect(find.text('${S.boxStatementClosingLabel}: 5,000.00'), findsOneWidget,
        reason: 'الخاتمة رصيد الصندوق بعينه');
    expect(find.text('${S.boxStatementOpeningBalanceLabel}: 0.00'), findsOneWidget,
        reason: 'الافتتاحي بصفره الصادق');
  });

  // ═════════════ كشف المستودع ═════════════

  testWidgets('س331-4: فوق الحد شل المستودعات بلوحة كشفه — النقرة '
      'تركيب باللوحة لا دفع مسار', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final warehouseId = await _defaultWarehouseId(db);
    final warehouseName =
        (await db.warehousesOf()).first.name;
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: WarehousesScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'شاشة المستودعات تسكن شل العمودين فوق الحد');
    expect(find.text(S.desktopShellPickWarehouse), findsOneWidget,
        reason: 'بديل الفراغ بلسانه قبل أول اختيار');
    recorder.pushes = 0;

    await tester
        .ensureVisible(find.byKey(ValueKey('warehouse_row_$warehouseId')));
    await tester.tap(find.byKey(ValueKey('warehouse_row_$warehouseId')));
    await _pumpSteady(tester);

    expect(find.byType(WarehouseStatementPage), findsOneWidget,
        reason: 'كشف المستودع مضمّن بلوحة الشل');
    expect(find.text(S.desktopShellPickWarehouse), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(recorder.pushes, 0, reason: 'لا شاشة منبثقة — عقد الشل');
    expect(find.text(S.warehouseStatementOf(warehouseName)), findsOneWidget,
        reason: 'لوحة الكشف بعنوان المستودع المختار نفسه');
    expect(find.byType(BackButton), findsNothing,
        reason: 'اللوحة المضمّنة بلا رجوع — الشل يملك التنقل');
  });

  testWidgets('س331-5: الضيّق بقائمته — نقرة المستودع تدفع كشفه شاشةً '
      'كاملة برجوعها', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final warehouseId = await _defaultWarehouseId(db);
    final warehouseName =
        (await db.warehousesOf()).first.name;

    await tester.pumpWidget(MaterialApp(home: WarehousesScreen(db: db)));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'عند الحد وأدنه البنية القائمة حرفاً');

    await tester.tap(find.byKey(ValueKey('warehouse_row_$warehouseId')));
    await _pumpSteady(tester);

    expect(find.byType(WarehouseStatementPage), findsOneWidget,
        reason: 'الشاشة الكاملة بديل اللوحة على الضيّق');
    expect(find.byType(BackButton), findsOneWidget,
        reason: 'الشاشة الكاملة برجوعها القائم حرفاً');
    expect(find.text(S.warehouseStatementOf(warehouseName)), findsOneWidget);
  });

  testWidgets('س331-6: كشف المستودع الفارغ بصدقه — لا حركات وقيمة '
      'مخزونه صفر وأصنافه ذات الرصيد صفر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final warehouseId = await _defaultWarehouseId(db);
    final warehouseName =
        (await db.warehousesOf()).first.name;

    await tester.pumpWidget(MaterialApp(
        home: WarehouseStatementPage(
            db: db, warehouseId: warehouseId, warehouseName: warehouseName)));
    await _pumpSteady(tester);

    expect(find.text(S.warehouseStatementNoEntries), findsOneWidget,
        reason: 'الفراغ رسالة لا صمت');
    expect(
        find.text('${S.warehouseStatementStockValue}: 0.00'), findsOneWidget);
    expect(find.text(S.warehouseStatementItemsWithStock(0)), findsOneWidget);
  });
}
