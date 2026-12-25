import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/vouchers_screen.dart';
// س400 (ب-1): الشاشتان المستقلتان بعد سحب التبويبين من الجامع.
import 'package:diqqah_app/box_transfers_screen.dart';
import 'package:diqqah_app/cash_adjustments_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س338 — إصلاح خلل المالك على 0.314 ويندوز: «عند النقر على
/// أحد السندات يعرض في المساحة المخصصة، أما عند الانتقال بعدها إلى
/// التحويلات أو التسويات فيبقى السند معروضاً».
///
/// **س400 (ب-1 بسند قرار الجولة الرابعة س393 — تحديث مجمد بعرف س387):**
/// سُحب تبويبا التحويلات والتسويات من السندات الجامع فصارت كل عائلة
/// شاشة مستقلة بلوحة شل الخاصة — فالعقد «لكل عائلة اختيارها» صار
/// «لكل شاشة عائلتها» بعينه: لا محتوى عائلة بشاشة أختها، ولسان فراغ
/// كل شاشة بلسان عائلتها — والأرشيف وحده بلا TabBar أصلاً.
///
/// **العقد بعد الإصلاح (بصيغته بس327/س338 القائمة)**: لوحة الشل بعائلتها حصراً — لكل عائلة
/// من العائلة الثلاثية (السند والتحويل والتسوية) اختيارها، واللوحة
/// تعرض مختار التبويب النشط: فلا يبقى سندٌ معروضاً بالتحويلات ولا
/// تحويلٌ بالسندات، ولا يضيع اختيار العائلة بالتنقل (كلٌّ بانتظار
/// عودته) — وبديل الفراغ صار بلسان عائلته لا بلسان السندات وحده.
///
/// كان العقد القديم (س327) خانة اختيار واحدة مشتركة تسقط اختيار
/// العائلات الأخرى فور الاختيار — فورث هذا الخلل: اختيار سند يبقى
/// معروضاً بعد الانتقال إلى تبويب آخر لأن الخانة المشتركة ما زالت
/// شاغرة بسنده واللوحة لا تعرف التبويب النشط.
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا
/// pumpAndSettle (درس س22..س26) — وعرف س209 لقياس العرض الواسع
/// (1600×1000 بدقة 1.0 فوق الحد).

/// العرض الواسع — عرف س209 (دقة 1.0 وقياس فيزيائي 1600×1000 فوق الحد).
void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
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

/// تحويل مرحّل بين صندوقين (نمط اختبار س327 القائم حرفاً).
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

/// تسوية مرحّلة على صندوق الدورة الأول بعجز موصوف (نمط س327 حرفاً).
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

  testWidgets('س338-1: خلل المالك حرفاً — السند المختار لا يبقى معروضاً '
      'بلوحة أخت عائلته بعد س400 (ب-1: كل عائلة شاشة مستقلة بلوحتها)',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final rows = await db.vouchersListReport();
    expect(rows, isNotEmpty, reason: 'دورة البذر بسند مرحّل واحد على الأقل');
    final voucher = rows.first;

    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await _pumpAndSettleList(tester);

    // أول اختيار: السند يُعرض باللوحة (سلوك س327 القائم).
    await tester.tap(find.byKey(ValueKey('voucher_row_${voucher.id}')));
    await _pumpAndSettleList(tester);
    expect(find.byType(VoucherDetailScreen), findsOneWidget);

    // س400 (ب-1): شاشة التحويلات المستقلة — لوحتها بعائلتها حصراً فلا
    // سند فيها ولا لسان سندات (كان الخلل: السند يبقى معروضاً بعد
    // الانتقال — واليوم لا انتقال أصلاً بل شاشة أخت مستقلة).
    await tester.pumpWidget(
        MaterialApp(home: BoxTransfersScreen(db: db)));
    await _pumpAndSettleList(tester);
    expect(find.byType(VoucherDetailScreen), findsNothing,
        reason: 'س400: لا سند بشاشة التحويلات — كل شاشة عائلتها');
    expect(find.byType(TransferDetailScreen), findsNothing,
        reason: 'لا تحويل مختاراً بعد — الفراغ لا يخترع اختياراً');
    expect(find.text(S.desktopShellPickTransfer), findsOneWidget,
        reason: 'بديل الفراغ بلسان عائلة الشاشة');
    expect(find.text(S.desktopShellPickVoucher), findsNothing,
        reason: 'لسان السندات لا يُعرض بشاشة التحويلات');

    // وشاشة التسويات كذلك — لسان التسوية بلسانه.
    await tester.pumpWidget(
        MaterialApp(home: CashAdjustmentsScreen(db: db)));
    await _pumpAndSettleList(tester);
    expect(find.byType(VoucherDetailScreen), findsNothing);
    expect(find.byType(AdjustmentDetailScreen), findsNothing);
    expect(find.text(S.desktopShellPickAdjustment), findsOneWidget,
        reason: 'بديل الفراغ بلسان عائلة الشاشة');

    // والعودة إلى الأرشيف: شاشة جديدة ساذجة — لوحته بلسان عائلتها لا
    // بمحتوى أختها (كل شاشة مستقلة بسلها وحدها — عقد س338 روحاً).
    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await _pumpAndSettleList(tester);
    expect(find.byType(VoucherDetailScreen), findsNothing);
    expect(find.text(S.desktopShellPickVoucher), findsOneWidget,
        reason: 'الأرشيف المستقل يعود ساذجاً بلسان عائلته');
  });

  testWidgets('س338-2: اختيار التحويل كذلك لا يبقى معروضاً بتبويب '
      'غير تبويبه — والعقد يسري على العائلة الثلاثية كلها',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final date = await _cycleDate(db);
    final transferId = await _seedTransfer(db, date);

    // س400 (ب-1): شاشة التحويلات المستقلة — اختيار التحويل بلوحتها.
    await tester.pumpWidget(
        MaterialApp(home: BoxTransfersScreen(db: db)));
    await _pumpAndSettleList(tester);
    await tester.tap(find.byKey(ValueKey('cash_transfer_row_$transferId')));
    await _pumpAndSettleList(tester);
    expect(find.byType(TransferDetailScreen), findsOneWidget);

    // والأرشيف: لا تحويل فيه — لسان السندات هو المعرض (العقد يسري على
    // التحويل كما السند — لا محتوى عائلة بشاشة أختها).
    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await _pumpAndSettleList(tester);
    expect(find.byType(TransferDetailScreen), findsNothing,
        reason: 'العقد يسري على التحويل كما السند — لا محتوى عابس');
    expect(find.byType(VoucherDetailScreen), findsNothing,
        reason: 'لا سند مختاراً بعد');
    expect(find.text(S.desktopShellPickVoucher), findsOneWidget);
  });

  testWidgets('س338-3: العائلات الثلاث المستقلة — لكل تبويب اختياره '
      'واللوحة تتبع النشط منهم حصراً', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final date = await _cycleDate(db);
    final transferId = await _seedTransfer(db, date);
    final adjustmentId = await _seedAdjustment(db, date);
    final voucher = (await db.vouchersListReport()).first;

    // س400 (ب-1): العائلات الثلاث المستقلة — كل شاشة عائلتها حصراً.
    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await _pumpAndSettleList(tester);
    await tester.tap(find.byKey(ValueKey('voucher_row_${voucher.id}')));
    await _pumpAndSettleList(tester);
    expect(find.byType(VoucherDetailScreen), findsOneWidget);
    expect(find.byType(TransferDetailScreen), findsNothing);
    expect(find.byType(AdjustmentDetailScreen), findsNothing);

    await tester.pumpWidget(
        MaterialApp(home: BoxTransfersScreen(db: db)));
    await _pumpAndSettleList(tester);
    await tester.tap(find.byKey(ValueKey('cash_transfer_row_$transferId')));
    await _pumpAndSettleList(tester);
    expect(find.byType(TransferDetailScreen), findsOneWidget);
    expect(find.byType(VoucherDetailScreen), findsNothing);
    expect(find.byType(AdjustmentDetailScreen), findsNothing);

    await tester.pumpWidget(
        MaterialApp(home: CashAdjustmentsScreen(db: db)));
    await _pumpAndSettleList(tester);
    await tester
        .tap(find.byKey(ValueKey('cash_adjustment_row_$adjustmentId')));
    await _pumpAndSettleList(tester);
    expect(find.byType(AdjustmentDetailScreen), findsOneWidget);
    expect(find.byType(VoucherDetailScreen), findsNothing);
    expect(find.byType(TransferDetailScreen), findsNothing);
  });
}
