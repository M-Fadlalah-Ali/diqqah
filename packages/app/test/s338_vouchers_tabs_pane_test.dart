import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/vouchers_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س338 — إصلاح خلل المالك على 0.314 ويندوز: «عند النقر على
/// أحد السندات يعرض في المساحة المخصصة، أما عند الانتقال بعدها إلى
/// التحويلات أو التسويات فيبقى السند معروضاً».
///
/// **العقد بعد الإصلاح**: لوحة الشل بتبويبها النشط حصراً — لكل عائلة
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

/// الانتقال إلى تبويب السندات الأول — عنوان الشاشة وتبويبها بلفظ واحد
/// («السندات») فالنقر يستهدف تبويب شريط التبويب حصراً لا العنوان.
Future<void> _openVouchersTab(WidgetTester tester) async {
  await tester.tap(find.descendant(
    of: find.byType(TabBar),
    matching: find.text(S.homeVouchersNav),
  ));
  await _pumpAndSettleList(tester);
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
      'باللوحة بعد الانتقال إلى التحويلات أو التسويات، ويعود بانتظاره '
      'برجوع تبويبه', (tester) async {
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

    // الانتقال إلى التحويلات: السند يزول ولا يبقى معروضاً — ولسان
    // فراغ التحويل بلسانه هو المعرض (لا لسان السندات).
    await tester.tap(find.text(S.vouchersTransfersTab));
    await _pumpAndSettleList(tester);
    expect(find.byType(VoucherDetailScreen), findsNothing,
        reason: 'خلل المالك: السند كان يبقى معروضاً بعد الانتقال');
    expect(find.byType(TransferDetailScreen), findsNothing,
        reason: 'لا تحويل مختاراً بعد — الفراغ لا يخترع اختياراً');
    expect(find.text(S.desktopShellPickTransfer), findsOneWidget,
        reason: 'بديل الفراغ بلسان عائلة التبويب النشط');
    expect(find.text(S.desktopShellPickVoucher), findsNothing,
        reason: 'لسان السندات لا يُعرض بتبويب التحويلات');

    // الانتقال إلى التسويات كذلك — لسان التسوية بلسانه.
    await tester.tap(find.text(S.vouchersAdjustmentsTab));
    await _pumpAndSettleList(tester);
    expect(find.byType(VoucherDetailScreen), findsNothing);
    expect(find.byType(AdjustmentDetailScreen), findsNothing);
    expect(find.text(S.desktopShellPickAdjustment), findsOneWidget,
        reason: 'بديل الفراغ بلسان عائلة التبويب النشط');

    // الرجوع إلى السندات: اختيار العائلة بانتظار عودته — لم يضع.
    await _openVouchersTab(tester);
    expect(find.byType(VoucherDetailScreen), findsOneWidget,
        reason: 'اختيار السند لم يضع بالتنقل — عاد مع تبويبه');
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

    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await _pumpAndSettleList(tester);

    // اختيار تحويل بتبويبه.
    await tester.tap(find.text(S.vouchersTransfersTab));
    await _pumpAndSettleList(tester);
    await tester.tap(find.byKey(ValueKey('cash_transfer_row_$transferId')));
    await _pumpAndSettleList(tester);
    expect(find.byType(TransferDetailScreen), findsOneWidget);

    // الانتقال إلى السندات: التحويل يزول ولسان السندات هو المعرض.
    await _openVouchersTab(tester);
    expect(find.byType(TransferDetailScreen), findsNothing,
        reason: 'العقد يسري على التحويل كما السند — لا محتوى عابس');
    expect(find.byType(VoucherDetailScreen), findsNothing,
        reason: 'لا سند مختاراً بعد');
    expect(find.text(S.desktopShellPickVoucher), findsOneWidget);

    // العودة إلى التحويلات: اختياره بانتظار عودته.
    await tester.tap(find.text(S.vouchersTransfersTab));
    await _pumpAndSettleList(tester);
    expect(find.byType(TransferDetailScreen), findsOneWidget,
        reason: 'اختيار التحويل لم يضع بالتنقل');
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

    await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await _pumpAndSettleList(tester);

    // اختيار من كل عائلة: سند فتحويل فتسوية.
    await tester.tap(find.byKey(ValueKey('voucher_row_${voucher.id}')));
    await _pumpAndSettleList(tester);
    await tester.tap(find.text(S.vouchersTransfersTab));
    await _pumpAndSettleList(tester);
    await tester.tap(find.byKey(ValueKey('cash_transfer_row_$transferId')));
    await _pumpAndSettleList(tester);
    await tester.tap(find.text(S.vouchersAdjustmentsTab));
    await _pumpAndSettleList(tester);
    await tester
        .tap(find.byKey(ValueKey('cash_adjustment_row_$adjustmentId')));
    await _pumpAndSettleList(tester);
    expect(find.byType(AdjustmentDetailScreen), findsOneWidget);

    // دورة كاملة بالتبويبات الثلاثة: كل تبويب يعرض مختاره وحده.
    await _openVouchersTab(tester);
    expect(find.byType(VoucherDetailScreen), findsOneWidget);
    expect(find.byType(TransferDetailScreen), findsNothing);
    expect(find.byType(AdjustmentDetailScreen), findsNothing);

    await tester.tap(find.text(S.vouchersTransfersTab));
    await _pumpAndSettleList(tester);
    expect(find.byType(TransferDetailScreen), findsOneWidget);
    expect(find.byType(VoucherDetailScreen), findsNothing);
    expect(find.byType(AdjustmentDetailScreen), findsNothing);

    await tester.tap(find.text(S.vouchersAdjustmentsTab));
    await _pumpAndSettleList(tester);
    expect(find.byType(AdjustmentDetailScreen), findsOneWidget);
    expect(find.byType(VoucherDetailScreen), findsNothing);
    expect(find.byType(TransferDetailScreen), findsNothing);
  });
}
