import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/desktop_shell.dart';
import 'package:diqqah_app/vouchers_screen.dart';
// س400 (ب-1): الشاشتان المستقلتان بعد سحب التبويبين من الجامع.
import 'package:diqqah_app/box_transfers_screen.dart';
import 'package:diqqah_app/cash_adjustments_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/doc_labels.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س327 — الدفعة الثانية من مسار التجربة الموحد (بكلمة المالك
/// «تابع إلى الدفعة 2» 2026-12-15): سجل السندات بتبويباته الثلاثة
/// (السندات والتحويلات والتسويات) يلتحق بشل سطح المكتب المزدوج عقد
/// السجلات الكبرى الثلاثة (D-255):
///
/// **النقرة تعرض التفاصيل** (عقد D-246 بسجلات المستندات: الافتراضي نقر
/// البطاقة عرض التفاصيل): بطاقات العائلة الثلاثية كانت بقائمة سياق
/// وأزرار أفعال بلا نقرة تفاصيل أصلاً — فشاشات التفاصيل الثلاث الجديدة
/// قراءةٌ خالصة ببيانات صف القائمة ذاته (لقطة عرض كالقسيمة: ما تراه
/// الورقة تراه الشاشة — لا حساب جديد ولا مساس قيد).
///
/// **فوق الحد لوحة مضمّنة** (لا شاشة منبثقة) و**عنده وأدنه شاشة كاملة**
/// — واللوحة المضمّنة بلا زر رجوع (س326: الشل يملك التنقل) والتبديل
/// بين الاختيارات يتبدل به المحتوى (البيانات بالباني فالبناء يتبعها —
/// عيب اللوحة الجامدة لا سبيل إليه هنا أصلاً).
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26) — وعرف س209 لقياس العرض الواسع (1600×1000 بدقة 1.0).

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

/// تاريخ الدورة المعروف للبذر المباشر.
Future<String> _cycleDate(DiqqahDatabase db) async {
  final yearRows =
      await db.customSelect('SELECT name FROM fiscal_years').get();
  return '${yearRows.single.data['name'] as String}-03-16';
}

/// تحويل مرحّل بين صندوقين — صندوق ثانٍ بالعملة الأساسية إن لم يوجد
/// (نمط اختبار س-91 القائم حرفاً: التحويل بين عملتين مؤجل D-087).
Future<int> _seedTransfer(DiqqahDatabase db, String date) async {
  final boxes = await db
      .customSelect('SELECT id FROM cash_boxes ORDER BY id').get();
  final from = boxes.first.data['id'] as int;
  var to = boxes.length > 1 ? boxes[1].data['id'] as int : null;
  to ??= await db.createCashBox(name: 'صندوق الفرع', currencyId: 1);
  final id = await db.createCashTransferDraft(CashTransferDraft(
    dateText: date,
    fromBoxId: from,
    toBoxId: to,
    amountDocMinor: 10000,
  ));
  await db.postCashTransfer(id);
  return id;
}

/// تسوية مرحّلة على صندوق الدورة الأول بعجز موصوف.
Future<int> _seedAdjustment(DiqqahDatabase db, String date) async {
  final box = await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1').getSingle();
  final id = await db.createCashAdjustmentDraft(CashAdjustmentDraft(
    dateText: date,
    cashBoxId: box.data['id'] as int,
    direction: CashAdjustmentDirection.shortage,
    amountDocMinor: 1000,
    reason: 'فرق عدّ',
  ));
  await db.postCashAdjustment(id);
  return id;
}

void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار (test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  testWidgets('س327-1: فوق الحد يسكن سجل السندات شلَّ العمودين — '
      'وللوحة الفارغة لسانها قبل أول اختيار', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await _pumpAndSettleList(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'سجل السندات رابع السجلات التحاقاً بشل العمودين');
    expect(find.text(S.desktopShellPickVoucher), findsOneWidget,
        reason: 'بديل الفراغ بلسانه قبل أول اختيار — لا نص مضمن');
    expect(find.byType(VoucherDetailScreen), findsNothing);
    // وس400 (ب-1 بسند قرار س393): سُحب تبويبا التحويلات والتسويات
    // فبقي الأرشيف وحده — لا TabBar أصلاً وعائلتاه بشاشتين مستقلتين.
    expect(find.byType(TabBar), findsNothing,
        reason: 'س400: الأرشيف الجامع وحده — التحويلات والتسويات '
            'بشاشتين مستقلتين');
  });

  testWidgets('س327-2: نقرة بطاقة السند تفتح تفاصيله باللوحة — '
      'والاختيار الثاني يتبدل به المحتوى ولا رجوع داخلها',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final rows = await db.vouchersListReport();
    expect(rows.length, greaterThanOrEqualTo(2),
        reason: 'دورة البذر بسندي قبض مرحّلين على الأقل');
    final first = rows.first;
    final second = rows.last;
    expect(voucherRowDisplayLabel(first), isNot(voucherRowDisplayLabel(second)),
        reason: 'تسميتا سندّي الدورة مختلفتان — أساس الحكم');
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: VouchersScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpAndSettleList(tester);
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('voucher_row_${first.id}')));
    await _pumpAndSettleList(tester);

    expect(find.byType(VoucherDetailScreen), findsOneWidget,
        reason: 'تفاصيل السند بلوحة الشل المضمّنة');
    expect(find.text(S.desktopShellPickVoucher), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(
        find.descendant(
            of: find.byType(AppBar),
            matching: find.text(voucherRowDisplayLabel(first))),
        findsOneWidget,
        reason: 'د3: عنوان اللوحة بالنوع والرقم');
    expect(recorder.pushes, 0,
        reason: 'لا شاشة منبثقة — عقد الشل للسجلات الكبرى');

    // التبديل: الاختيار الثاني يستبدل محتوى اللوحة (البيانات بالباني
    // فالبناء يتبعها — عيب اللوحة الجامدة مستحيل هنا أصلاً).
    await tester.tap(find.byKey(ValueKey('voucher_row_${second.id}')));
    await _pumpAndSettleList(tester);
    expect(
        find.descendant(
            of: find.byType(AppBar),
            matching: find.text(voucherRowDisplayLabel(second))),
        findsOneWidget,
        reason: 'الاختيار الثاني: شريط اللوحة يحمل تسميته');
    expect(
        find.descendant(
            of: find.byType(AppBar),
            matching: find.text(voucherRowDisplayLabel(first))),
        findsNothing,
        reason: 'الأولى زالت من شريط اللوحة — المحتوى تبادل');
    // س326: اللوحة المضمّنة بلا رجوع — الشل يملك التنقل.
    expect(
        find.descendant(
            of: find.byType(VoucherDetailScreen),
            matching: find.byType(BackButton)),
        findsNothing,
        reason: 'لا رجوع داخل لوحة الشل');
  });

  testWidgets('س327-3: نقرة بطاقة التحويل تفتح تفاصيله باللوحة — '
      'بلا دفع مسار', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final date = await _cycleDate(db);
    final transferId = await _seedTransfer(db, date);
    final recorder = _PushRecorder();

    // س400 (ب-1 بسند س393): التحويل شاشة مستقلة — لا تبويب بالجامع.
    await tester.pumpWidget(MaterialApp(
      home: BoxTransfersScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpAndSettleList(tester);
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('cash_transfer_row_$transferId')));
    await _pumpAndSettleList(tester);

    expect(find.byType(TransferDetailScreen), findsOneWidget,
        reason: 'تفاصيل التحويل بلوحة الشل المضمّنة');
    expect(recorder.pushes, 0,
        reason: 'لا شاشة منبثقة للتحويل كالسند بعقد الشل ذاته');
    final rows = await db.boxTransfersListReport();
    final row = rows.firstWhere((r) => r.id == transferId);
    expect(
        find.descendant(
            of: find.byType(AppBar),
            matching: find.text(boxTransferRowDisplayLabel(row))),
        findsOneWidget,
        reason: 'د3: عنوان لوحة التحويل بالنوع والرقم');
  });

  testWidgets('س327-4: نقرة بطاقة التسوية تفتح تفاصيلها باللوحة — '
      'بلا دفع مسار', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final date = await _cycleDate(db);
    final adjustmentId = await _seedAdjustment(db, date);
    final recorder = _PushRecorder();

    // س400 (ب-1 بسند س393): التسوية شاشة مستقلة — لا تبويب بالجامع.
    await tester.pumpWidget(MaterialApp(
      home: CashAdjustmentsScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpAndSettleList(tester);
    recorder.pushes = 0;

    await tester
        .tap(find.byKey(ValueKey('cash_adjustment_row_$adjustmentId')));
    await _pumpAndSettleList(tester);

    expect(find.byType(AdjustmentDetailScreen), findsOneWidget,
        reason: 'تفاصيل التسوية بلوحة الشل المضمّنة');
    expect(recorder.pushes, 0,
        reason: 'لا شاشة منبثقة للتسوية كأختيها بعقد الشل ذاته');
  });

  testWidgets('س327-5: عند الحد وأدنه نقرة البطاقة تدفع شاشة التفاصيل '
      'كاملةً برجوعها (عقد سجلات المستندات القائم)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final rows = await db.vouchersListReport();
    final first = rows.first;
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: VouchersScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpAndSettleList(tester);
    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'ساحة الاختبار الافتراضية عند الحد — لا شل');
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('voucher_row_${first.id}')));
    await _pumpAndSettleList(tester);

    expect(find.byType(VoucherDetailScreen), findsOneWidget);
    expect(recorder.pushes, 1,
        reason: 'الدفع بشاشة كاملة على الضيّق — عقد سجلات المستندات');
    expect(
        find.descendant(
            of: find.byType(VoucherDetailScreen),
            matching: find.byType(BackButton)),
        findsOneWidget,
        reason: 'الشاشة الكاملة على الضيّق برجوعها القائم');
  });
}
