import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/vouchers_screen.dart';
import 'package:diqqah_app/box_transfers_screen.dart';

import 'boot_gate.dart';
import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س404 (ب-3 — بأمر المالك «انتقل إلى تنفيذ ب-3»): وسم التعقب
/// وإتاحة السلسلة بالتحويلات [قرر: نعم] وتسويات الصناديق فردية:
///
/// - زر «إدخال متعدد» بشاشة التحويلات (الكلفة زر لا غير — س393) يفتح
///   شاشة سلسلة التحويلات: الصندوق المصدر أعلى النموذج بسقوط مغلق
///   وأسطره صناديق الاستقبال وفحص الرصيد على المجموع.
/// - التسويات فردية — لا إدخال متعدد ببابها (لا طرف ثاني لها أصلاً).
/// - مسودة العمل المحفوظة تلقائياً [قرر: نعم بعرف ب-2] وعند العودة
///   «استكمال الجلسة المحفوظة أو حذفها».
/// - كشف السلسلة للطباعة: من تفصيل سند بوسمه ومن تفصيل تحويل بوسمه.
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً) —
/// بلا استيراد لشاشة السلسلة (تفتح من زرها فتختبر بسلوكها الظاهر).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<String> _cycleDate(DiqqahDatabase db) async {
    final yearRows =
        await db.customSelect('SELECT name FROM fiscal_years').get();
    return '${yearRows.single.data['name'] as String}-03-16';
  }

  Future<int> _capitalAccount(DiqqahDatabase db) async => (await db
          .customSelect("SELECT id FROM accounts WHERE code = '311'")
          .getSingle())
      .data['id'] as int;

  Future<void> _managerHome(WidgetTester tester, DiqqahDatabase db) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final id = await createManagerWithPassword(db);
    await db.setCurrentUserId(id);
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
    ));
    await settle(tester);
  }

  /// فتح بلاطة من الرئيسية (نمط س400 القائم — بلا إدخال مباشر).
  Future<void> _openTile(WidgetTester tester, DiqqahDatabase db,
      String tile) async {
    await _managerHome(tester, db);
    await tester.scrollUntilVisible(
      find.text(tile),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(tile));
    await settle(tester);
  }

  /// تمرير إلى عنصر داخل شاشة السلسلة الطويلة (درس س396).
  Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200,
        scrollable: find.byType(Scrollable).first);
    await settle(tester);
  }

  group('س404 ب-3: زر الإدخال المتعدد بالتحويلات — والتسويات فردية', () {
    testWidgets('ب-3/1: شاشة التحويلات بزريها: «تحويل جديد» و«إدخال '
        'متعدد» يفتح سلسلة التحويلات بعنوانها', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'التحويلات');
      expect(find.text('تحويل جديد'), findsOneWidget,
          reason: 'زر الإنشاء المفرد القائم بابه');
      expect(find.text('إدخال متعدد'), findsOneWidget,
          reason: 'الكلفة زر لا غير (س393 — قرر: نعم)');
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);
      expect(find.text('سلسلة التحويلات'), findsOneWidget,
          reason: 'الشاشة بعنوان الاسم المعتمد');
    });

    testWidgets('ب-3/2: التسويات فردية — لا إدخال متعدد ببابها (لا طرف '
        'ثاني لها أصلاً)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'التسويات');
      expect(find.text('تسوية جديدة'), findsOneWidget,
          reason: 'بابها بإنشائه المفرد القائم');
      expect(find.text('إدخال متعدد'), findsNothing,
          reason: 'تسويات الصناديق فردية (س393)');
    });
  });

  group('س404 ب-3: نموذج سلسلة التحويلات والمجموع الحي والمسودة', () {
    testWidgets('ب-3/3: المصدر أعلى النموذج بسقوط مغلق والتاريخ الواحد '
        '— والمجموع الحي يتجدد لحظة الكتابة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'التحويلات');
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      expect(find.byKey(const ValueKey('tchain_box')), findsOneWidget,
          reason: 'الصندوق المصدر أعلى النموذج بسقوط مغلق (س393)');
      expect(find.byKey(const ValueKey('tchain_date')), findsOneWidget,
          reason: 'التاريخ الواحد لكل أسطر السلسلة');
      expect(find.byKey(const ValueKey('tchain_line_0_amount')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('tchain_line_1_amount')),
          findsOneWidget);
      expect(find.text('المجموع الحي: 0.00'), findsOneWidget);

      await tester.enterText(
          find.byKey(const ValueKey('tchain_line_0_amount')), '200.00');
      await settle(tester);
      expect(find.text('المجموع الحي: 200.00'), findsOneWidget,
          reason: 'المجموع الحي للمطابقة النقدية أثناء الإدخال');
    });

    testWidgets('ب-3/4: الخروج الخاطئ لا يضيع الإدخال — وعند العودة '
        '«استكمال الجلسة المحفوظة أو حذفها»', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'التحويلات');
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      await tester.enterText(
          find.byKey(const ValueKey('tchain_line_0_amount')), '120.00');
      await settle(tester);
      await tester.pageBack();
      await settle(tester);

      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);
      expect(find.text('استكمال الجلسة المحفوظة أو حذفها'), findsOneWidget,
          reason: 'مسودة العمل المحفوظة تلقائياً [قرر: نعم]');
      await tester.tap(find.text('استكمال الجلسة المحفوظة'));
      await settle(tester);
      expect(find.text('المجموع الحي: 120.00'), findsOneWidget,
          reason: 'استكمال الجلسة استعاد الإدخال المحفوظ');
    });
  });

  group('س404 ب-3: المراجعة والترحيل الذرّ', () {
    testWidgets('ب-3/5: المراجعة تعرض العدد والمجموع والمصدر برصيده — '
        'فالترحيل تحويلات متتالية ورسالة النجاح بنطاق الأرقام', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      await db.createCashBox(name: 'صندوق الفرع الأول', currencyId: 1);
      await db.createCashBox(name: 'صندوق الفرع الثاني', currencyId: 1);
      final date = await _cycleDate(db);

      await _openTile(tester, db, 'التحويلات');
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      await tester.enterText(
          find.byKey(const ValueKey('tchain_date')), date);
      await settle(tester);

      await tester.tap(find.byKey(const ValueKey('tchain_line_0_box')));
      await settle(tester);
      await tester.tap(find.textContaining('صندوق الفرع الأول').last);
      await settle(tester);
      await tester.enterText(
          find.byKey(const ValueKey('tchain_line_0_amount')), '300.00');
      await settle(tester);

      await _scrollTo(
          tester, find.byKey(const ValueKey('tchain_line_1_box')));
      await tester.tap(find.byKey(const ValueKey('tchain_line_1_box')));
      await settle(tester);
      await tester.tap(find.textContaining('صندوق الفرع الثاني').last);
      await settle(tester);
      await _scrollTo(
          tester, find.byKey(const ValueKey('tchain_line_1_amount')));
      await tester.enterText(
          find.byKey(const ValueKey('tchain_line_1_amount')), '200.00');
      await settle(tester);

      await _scrollTo(tester, find.byKey(const ValueKey('tchain_save')));
      await tester.tap(find.byKey(const ValueKey('tchain_save')));
      await settle(tester);
      expect(find.text('مراجعة السلسلة'), findsOneWidget);
      expect(find.text('العدد: 2'), findsOneWidget);
      expect(find.text('المجموع: 500.00'), findsOneWidget);
      expect(find.textContaining('الصندوق:'), findsOneWidget);
      expect(find.textContaining('رصيد الصندوق الآن: 5,450.00'),
          findsOneWidget,
          reason: 'رصيد المصدر للمطابقة النقدية قبل الترحيل');

      await tester.tap(find.text('ترحيل السلسلة'));
      await settle(tester);
      await settle(tester);
      expect(find.textContaining('تم ترحيل السلسلة'), findsOneWidget,
          reason: 'رسالة النجاح بنطاق الأرقام');

      final rows = await db.customSelect(
        "SELECT state, chain_uuid AS tag FROM box_transfers "
        'WHERE is_deleted = 0 ORDER BY id',
      ).get();
      expect(rows, hasLength(2), reason: 'سطرا السلسلة تحويلان تامان');
      expect(rows.every((r) => r.data['state'] == 'posted'), isTrue);
      expect(rows.map((r) => r.data['tag']).toSet(), hasLength(1),
          reason: 'وسم تعقب واحد لأسطر السلسلة كلها');
    });

    testWidgets('ب-3/6: السطر المعطوب يُسمّى بموضعه — ولا كتابة قبله '
        '(الحفظ الذرّ)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      await db.createCashBox(name: 'صندوق الفرع الأول', currencyId: 1);
      final date = await _cycleDate(db);

      await _openTile(tester, db, 'التحويلات');
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      await tester.enterText(
          find.byKey(const ValueKey('tchain_date')), date);
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('tchain_line_0_box')));
      await settle(tester);
      await tester.tap(find.textContaining('صندوق الفرع الأول').last);
      await settle(tester);
      await tester.enterText(
          find.byKey(const ValueKey('tchain_line_0_amount')), '300.00');
      await settle(tester);
      // السطر الثاني مبلغ بلا صندوق استقبال.
      await _scrollTo(
          tester, find.byKey(const ValueKey('tchain_line_1_amount')));
      await tester.enterText(
          find.byKey(const ValueKey('tchain_line_1_amount')), '50.00');
      await settle(tester);

      await _scrollTo(tester, find.byKey(const ValueKey('tchain_save')));
      await tester.tap(find.byKey(const ValueKey('tchain_save')));
      await settle(tester);
      expect(find.textContaining('السطر 2'), findsOneWidget,
          reason: 'الإشارة إلى السطر المعطوب بموضعه');
      expect(find.text('مراجعة السلسلة'), findsNothing,
          reason: 'لا مراجعة قبل صلاح الأسطر كلها');

      final n = (await db.customSelect(
        'SELECT COUNT(*) AS n FROM box_transfers WHERE is_deleted = 0',
      ).getSingle()).data['n'] as int;
      expect(n, 0, reason: 'لا كتابة لسلسلة معطوبة السطر');
    });
  });

  group('س404 ب-3: كشف السلسلة للطباعة', () {
    testWidgets('ب-3/7: سند بوسم السلسلة — تفصيله يفتح كشف سلسلته '
        'للطباعة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);
      final capitalId = await _capitalAccount(db);
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

      final out = await db.postVoucherChain([
        VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: date,
            directAccountId: capitalId,
            cashBoxId: boxId,
            amountDocMinor: 20000),
        VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: date,
            directAccountId: capitalId,
            cashBoxId: boxId,
            amountDocMinor: 30000),
      ]);

      // الأرشيف الجامع — فسندا السلسلة أعلاه (الأحدث أولاً).
      await _managerHome(tester, db);
      await tester.pumpWidget(MaterialApp(
          home: VouchersScreen(db: db, scope: VouchersScope.archive)));
      await settle(tester);
      await tester.tap(find.textContaining(out.firstNumber).first);
      await settle(tester);
      expect(find.byKey(const ValueKey('voucher_chain_statement')),
          findsOneWidget,
          reason: 'سند السلسلة بوسمه — تفصيله يفتح كشف سلسلته');
      await tester.tap(
          find.byKey(const ValueKey('voucher_chain_statement')));
      await settle(tester);
      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget,
          reason: 'كشف السلسلة بالمسار الموحد للطباعة والمشاركة');
    });

    testWidgets('ب-3/8: تحويل بوسم السلسلة — تفصيله يفتح كشف سلسلته '
        'للطباعة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final b2 = await db.createCashBox(name: 'صندوق الفرع الأول', currencyId: 1);

      final out = await db.postTransferChain([
        CashTransferDraft(
            dateText: date,
            fromBoxId: boxId,
            toBoxId: b2,
            amountDocMinor: 30000),
        CashTransferDraft(
            dateText: date,
            fromBoxId: boxId,
            toBoxId: b2,
            amountDocMinor: 20000),
      ]);

      await _managerHome(tester, db);
      await tester.pumpWidget(
          MaterialApp(home: BoxTransfersScreen(db: db)));
      await settle(tester);
      await tester.tap(find.textContaining(out.firstNumber).first);
      await settle(tester);
      expect(find.byKey(const ValueKey('transfer_chain_statement')),
          findsOneWidget,
          reason: 'تحويل السلسلة بوسمه — تفصيله يفتح كشف سلسلته');
      await tester.tap(
          find.byKey(const ValueKey('transfer_chain_statement')));
      await settle(tester);
      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget,
          reason: 'كشف سلسلة التحويلات بالمسار الموحد للطباعة');
    });
  });
}
