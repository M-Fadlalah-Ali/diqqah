import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/ledger_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/roles_screen.dart' show moduleLabelOf;
import 'package:diqqah_app/vouchers_screen.dart';

import 'boot_gate.dart';
import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س400 (ب-1 — بأمر المالك «انتقل إلى تنفيذ ب-1»): البلاطات
/// السبع من قاعدة «الطرف أو الحساب المباشر» القائمة لا مرشحات محركية
/// (قرار الجولة الرابعة س393 وتصحيحات خريطة الأزرار):
///
/// - المقبوضات (كل القبض — زرها «سند قبض جديد») والمدفوعات (دفع بطرف
///   جهة — زرها «سند دفع جديد») والمصاريف (دفع بحساب مباشر — زرها
///   «سند صرف جديد») — نوافذ على أرشيف السندات نفسه بفلتر عرض فوق
///   القراءة (سابقة س202: كل سند يوجد بابه وفي الجامع).
/// - التحويلات والتسويات: بابان على شاشتين مستقلتين — وسُحب تبويباهما
///   من السندات الجامع فبقي أرشيف السندات وحده بزره «سند جديد» فقط.
/// - السندات: الأرشيف الجامع القائم.
/// - قيد اليومية: شاشة إدخال جديدة على محركه الكامل (createMoveDraft
///   فpostMove بمدققه وفترته وترقيمه) خلف صلاحية الدفتر، وحفظها إنشاءٌ
///   وترحيل بضغطة واحدة بلسان رسائل القائمة (DQ-0101 قيد غير متوازن).
/// - وتغيير «الدفتر المحاسبي» إلى «دليل الحسابات» بمواضعه الثلاثة
///   (البلاطة والعنوان ولسان وحدة الصلاحيات) بقراره س393 إجابته (4).
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً)
/// — تُفتح الشاشات الجديدة من بلاطاتها فلا مرجع لرمز غير قائم بعد.
///
/// نمط القاعدة inMemorySyncClose حصراً وضخّات محدودة (درس س22..س26)
/// — والتنقل الحتمي س191 (scrollUntilVisible).
void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار (test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// الضخّات الموحدة بعد كل فعل (لا pumpAndSettle بعد فتح الشاشات).
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// تاريخ الدورة المعروف للبذر المباشر (نمط س338 القائم).
  Future<String> _cycleDate(DiqqahDatabase db) async {
    final yearRows =
        await db.customSelect('SELECT name FROM fiscal_years').get();
    return '${yearRows.single.data['name'] as String}-03-16';
  }

  /// سند دفع مرحّل بطرف جهة (المورد) — للفرد بين المدفوعات والمصاريف.
  Future<int> _seedPartyPayment(
      DiqqahDatabase db, String date, int supplierId) async {
    final box = (await db.customSelect(
            'SELECT id FROM cash_boxes ORDER BY id LIMIT 1')
        .getSingle())
        .data['id'] as int;
    final id = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.payment,
      dateText: date,
      partyId: supplierId,
      cashBoxId: box,
      amountDocMinor: 30000,
    ));
    await db.postVoucher(id);
    return id;
  }

  /// سند صرف مرحّل بحساب مباشر (541 الرواتب) — دفع تخزيناً نوعاً واحداً.
  Future<int> _seedExpensePayment(
      DiqqahDatabase db, String date, int accountId) async {
    final box = (await db.customSelect(
            'SELECT id FROM cash_boxes ORDER BY id LIMIT 1')
        .getSingle())
        .data['id'] as int;
    final id = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.payment,
      dateText: date,
      directAccountId: accountId,
      cashBoxId: box,
      amountDocMinor: 20000,
    ));
    await db.postVoucher(id);
    return id;
  }

  /// تحويل مرحّل بين صندوقين (نمط س338 القائم حرفاً).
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

  /// معرّف حساب بالكود من الدليل المبذور (بلا متغيرات — عرف الاختبارات).
  Future<int> _accountId(DiqqahDatabase db, String code) async =>
      (await db.customSelect(
              "SELECT id FROM accounts WHERE code = '$code'")
          .getSingle())
          .data['id'] as int;

  /// الرئيسية بجلسة المدير (النجمة) — نمط س395 القائم.
  Future<void> _managerHome(WidgetTester tester, DiqqahDatabase db) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final id = await createManagerWithPassword(db);
    await db.setCurrentUserId(id);
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
    ));
    await settle(tester);
  }

  group('س400 ب-1: البلاطات السبع والبوابات والتسمية', () {
    testWidgets('ب-1/1: الست الجديدة بقسم المالية والمحاسبة — والشبكة '
        'ثلاث وعشرون بلاطة (سبع عشرة بس399 + الست بب-1)',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await _managerHome(tester, db);

      final tiles = tester.widgetList<InkWell>(find.descendant(
          of: find.byKey(const Key('home_modules_grid')),
          matching: find.byType(InkWell)));
      expect(tiles.length, 28,
          reason: 'سبع عشرة بس399 + المقبوضات والمدفوعات والمصاريف '
              'والتحويلات والتسويات وقيد اليومية بب-1 — وبلاطات الأصول '
              'والرواتب والموازنات والتدقيق بس453..س456 وسجل الشيكات '
              'بس458 (الوحدات الخمس الأخيرة)');

      // البلاطات السبع كلها بقسم المال (إجابته (2): البلاطات السبع قسم
      // «المال» ضمن الرئيسية المجمعة لا الشاشة كلها).
      expect(find.text('المقبوضات'), findsOneWidget);
      expect(find.text('المدفوعات'), findsOneWidget);
      expect(find.text('المصاريف'), findsOneWidget);
      expect(find.text('التحويلات'), findsOneWidget);
      expect(find.text('التسويات'), findsOneWidget);
      expect(find.text('السندات'), findsOneWidget);
      expect(find.text('قيد اليومية'), findsOneWidget);

      // والتسمية الموحدة (إجابته (4)): «دليل الحسابات» بالبلاطة والعنوان
      // ولسان وحدة الصلاحيات — والعبارة القديمة سقطت.
      expect(find.text('دليل الحسابات'), findsOneWidget,
          reason: 'بلاطة الدفتر المحاسبي صارت «دليل الحسابات»');
      expect(find.text('الدفتر المحاسبي'), findsNothing,
          reason: 'العبارة القديمة سقطت بمواضعها الثلاثة');
    });

    testWidgets('ب-1/2: قيد اليومية خلف صلاحية الدفتر — تختفي لمن لا '
        'يحملها وتظهر لحاملها، وعائلة السندات بمفتاحها', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);

      // دور قائم لا اختراع: «بائع» (الأطراف والفواتير والسندات) — عرف
      // s384 بالإسناد المباشر للجلسة.
      final sellerId = await db.createUser(
          name: 'بائع المختبر', login: 'seller', passwordHash: 'h');
      await db.updateUserRole(
          sellerId,
          (await db.customSelect(
                  "SELECT id FROM roles WHERE name = 'بائع'")
              .getSingle())
              .data['id'] as int);
      await db.setCurrentUserId(sellerId);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
      ));
      await settle(tester);

      expect(find.text('قيد اليومية'), findsNothing,
          reason: 'إجابته (5): بوابة البلاطة صلاحية الدفتر القائمة');
      expect(find.text('المقبوضات'), findsOneWidget,
          reason: 'حامل السندات يرى عائلتها بمفتاحها ذاته (س202)');

      // محاسب يحمل الدفتر — البلاطة تظهر له.
      // (درس س397: تصفير الجلسة قبل كل زرع جديد.)
      await db.setCurrentUserId(null);
      final accountantId = await db.createUser(
          name: 'محاسب المختبر', login: 'accountant', passwordHash: 'h');
      await db.updateUserRole(
          accountantId,
          (await db.customSelect(
                  "SELECT id FROM roles WHERE name = 'محاسب'")
              .getSingle())
              .data['id'] as int);
      await db.setCurrentUserId(accountantId);
      // إحلال شاشة فارغة أولاً — الرئيسية القائمة تحمل جلسة البائع بحالتها
      // فلا تقرأ الجلسة الجديدة (نمط إعادة الضخ بس386 ذاته).
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pump();
      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
      ));
      await settle(tester);
      expect(find.text('قيد اليومية'), findsOneWidget,
          reason: 'حامل صلاحية الدفتر يرى بلاطة القيد');
    });
  });

  group('س400 ب-1: الأرشيف وحده والشاشات المستقلة', () {
    testWidgets('ب-1/3: أرشيف السندات وحده — لا تبويبات وزره «سند '
        'جديد» فحسب (سحب التبويبين بقرار الجولة الرابعة)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);
      final transferId = await _seedTransfer(db, date);

      await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
      await settle(tester);

      expect(find.byType(TabBar), findsNothing,
          reason: 'التحويلات والتسويات سُحب تبويباهما فبقي الأرشيف وحده');
      expect(find.text(S.vouchersNewTransfer), findsNothing,
          reason: 'لا زر تحويل بالأرشيف — بابه شاشته المستقلة');
      expect(find.text(S.vouchersNewAdjustment), findsNothing,
          reason: 'لا زر تسوية بالأرشيف — بابه شاشته المستقلة');
      expect(find.text(S.receivablesNewVoucher), findsOneWidget,
          reason: 'أرشيف السندات وحده بزره «سند جديد» فقط');
      expect(find.byKey(ValueKey('cash_transfer_row_$transferId')),
          findsNothing,
          reason: 'التحويل لا يسكن الأرشيف — شاشته المستقلة تسكنه');
    });

    testWidgets('ب-1/4: المقبوضات كل القبض — الطرفي وغير الطرفي معاً '
        'وزرها «سند قبض جديد» والنموذج معبأ القبض', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);
      final supplierId = (await db.customSelect(
              "SELECT id FROM parties WHERE kind = 'supplier'")
          .get())
      .first
          .data['id'] as int;
      final salariesAccountId =
          await _accountId(db, '541');
      final paymentId = await _seedPartyPayment(db, date, supplierId);
      final expenseId =
          await _seedExpensePayment(db, date, salariesAccountId);
      final rows = await db.vouchersListReport();
      final capitalId = rows
          .firstWhere((r) => r.directAccountCode != null &&
              r.kind == 'receipt')
          .id;
      final partyReceiptId =
          rows.firstWhere((r) => r.partyName != null && r.kind == 'receipt').id;

      await _managerHome(tester, db);
      await tester.scrollUntilVisible(
        find.text('المقبوضات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('المقبوضات'));
      await settle(tester);

      // كل القبض: الطرفي (500.00) وغير الطرفي (رأس المال 5,000.00) معاً.
      expect(find.byKey(ValueKey('voucher_row_$capitalId')), findsOneWidget,
          reason: 'قبض غير طرفي (حساب مباشر) — كل القبض بلا استثناء');
      expect(
          find.byKey(ValueKey('voucher_row_$partyReceiptId')), findsOneWidget,
          reason: 'قبض طرفي — كل القبض');
      // والدفع لا يدخلها.
      expect(find.byKey(ValueKey('voucher_row_$paymentId')), findsNothing,
          reason: 'الدفع ليس قبضاً');
      expect(find.byKey(ValueKey('voucher_row_$expenseId')), findsNothing,
          reason: 'الصرف ليس قبضاً');
      // زرها «سند قبض جديد».
      expect(find.text('سند قبض جديد'), findsOneWidget);
      await tester.tap(find.text('سند قبض جديد'));
      await settle(tester);
      expect(find.text('سند قبض'), findsOneWidget,
          reason: 'النموذج معبأ القبض مقدماً من باب المقبوضات');
      expect(find.text('سند دفع'), findsNothing,
          reason: 'القبض لا يفتح الدفع');
    });

    testWidgets('ب-1/5: المدفوعات دفع بطرف جهة حصراً — وزرها «سند دفع '
        'جديد» والنموذج معبأ الدفع بجهة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);
      final supplierId = (await db.customSelect(
              "SELECT id FROM parties WHERE kind = 'supplier'")
          .get())
      .first
          .data['id'] as int;
      final salariesAccountId = await _accountId(db, '541');
      final paymentId = await _seedPartyPayment(db, date, supplierId);
      final expenseId =
          await _seedExpensePayment(db, date, salariesAccountId);
      final capitalId = (await db.vouchersListReport())
          .firstWhere((r) => r.directAccountCode != null && r.kind == 'receipt')
          .id;

      await _managerHome(tester, db);
      await tester.scrollUntilVisible(
        find.text('المدفوعات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('المدفوعات'));
      await settle(tester);

      expect(find.byKey(ValueKey('voucher_row_$paymentId')), findsOneWidget,
          reason: 'دفع بطرف جهة — باب المدفوعات');
      expect(find.byKey(ValueKey('voucher_row_$expenseId')), findsNothing,
          reason: 'الصرف بحساب مباشر ليس مدفوعات — بابه المصاريف');
      expect(find.byKey(ValueKey('voucher_row_$capitalId')), findsNothing,
          reason: 'القبض ليس مدفوعات');
      expect(find.text('سند دفع جديد'), findsOneWidget);
      await tester.tap(find.text('سند دفع جديد'));
      await settle(tester);
      expect(find.text('سند دفع'), findsOneWidget,
          reason: 'النموذج معبأ الدفع مقدماً');
      expect(find.text(S.vouchersPartyKindParty), findsOneWidget,
          reason: 'الدفع لطرفه جهة (تصحيح المالك: الدفع لطرفه جهة)');
    });

    testWidgets('ب-1/6: المصاريف دفع بحساب مباشر حصراً — وزرها «سند '
        'صرف جديد» والنموذج معبأ الدفع بحساب مباشر', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);
      final supplierId = (await db.customSelect(
              "SELECT id FROM parties WHERE kind = 'supplier'")
          .get())
      .first
          .data['id'] as int;
      final salariesAccountId = await _accountId(db, '541');
      final paymentId = await _seedPartyPayment(db, date, supplierId);
      final expenseId =
          await _seedExpensePayment(db, date, salariesAccountId);

      await _managerHome(tester, db);
      await tester.scrollUntilVisible(
        find.text('المصاريف'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('المصاريف'));
      await settle(tester);

      expect(find.byKey(ValueKey('voucher_row_$expenseId')), findsOneWidget,
          reason: 'دفع بحساب مباشر — باب المصاريف');
      expect(find.byKey(ValueKey('voucher_row_$paymentId')), findsNothing,
          reason: 'دفع بطرف جهة ليس مصاريف — بابه المدفوعات');
      expect(find.text('سند صرف جديد'), findsOneWidget);
      await tester.tap(find.text('سند صرف جديد'));
      await settle(tester);
      expect(find.text('سند دفع'), findsOneWidget,
          reason: 'الصرف دفع تخزيناً نوعاً واحداً (تصحيح المالك)');
      expect(find.text(S.vouchersPartyKindDirect), findsOneWidget,
          reason: 'الصرف لطرفه حساب مباشر');
    });

    testWidgets('ب-1/7: شاشة التحويلات المستقلة بلاطتها وزرها «تحويل '
        'جديد» — وزرها يفتح نموذج التحويل', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);
      final transferId = await _seedTransfer(db, date);

      await _managerHome(tester, db);
      await tester.scrollUntilVisible(
        find.text('التحويلات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('التحويلات'));
      await settle(tester);

      expect(find.byKey(ValueKey('cash_transfer_row_$transferId')),
          findsOneWidget,
          reason: 'الشاشة المستقلة تعرض تحويل الدورة');
      expect(find.text(S.vouchersNewTransfer), findsOneWidget,
          reason: 'زرها «تحويل جديد»');
      await tester.tap(find.text(S.vouchersNewTransfer));
      await settle(tester);
      expect(find.byType(TransferEditScreen), findsOneWidget,
          reason: 'الزر يفتح نموذج التحويل القائم');
    });

    testWidgets('ب-1/8: شاشة التسويات المستقلة بلاطتها وزرها «تسوية '
        'جديدة» — وزرها يفتح نموذج التسوية', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final adjustmentId = (await db
              .customSelect('SELECT id FROM cash_adjustments ORDER BY id')
              .get())
          .first
          .data['id'] as int;

      await _managerHome(tester, db);
      await tester.scrollUntilVisible(
        find.text('التسويات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('التسويات'));
      await settle(tester);

      expect(find.byKey(ValueKey('cash_adjustment_row_$adjustmentId')),
          findsOneWidget,
          reason: 'الشاشة المستقلة تعرض تسوية الدورة (عجز 50.00)');
      expect(find.text(S.vouchersNewAdjustment), findsOneWidget,
          reason: 'زرها «تسوية جديدة» فقط حالياً — لا إدخال متعدد ولا '
              'قالب (قرار الجولة الرابعة (3))');
      await tester.tap(find.text(S.vouchersNewAdjustment));
      await settle(tester);
      expect(find.byType(AdjustmentEditScreen), findsOneWidget,
          reason: 'الزر يفتح نموذج التسوية القائم');
    });
  });

  group('س400 ب-1: قيد اليومية — شاشة الإدخال الجديدة', () {
    /// عناصر النموذج المشتركة: تعبئة سطر بحساب ومبلغ بأحد جانبيه —
    /// وقائمة الحسابات طويلة فبندها تُمرَّر قائمة المنسدل إليه أولاً.
    Future<void> _fillLine(WidgetTester tester, int index, String accountItem,
        {String? debit, String? credit}) async {
      await tester.tap(
          find.byKey(ValueKey('journal_line_${index}_account')));
      await settle(tester);
      // قائمة الحسابات طويلة فقائمة المنسدل (آخر Scrollable فوقها)
      // تُدرَّج إلى البند المطلوب ثم يُختار.
      await tester.scrollUntilVisible(
        find.text(accountItem),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text(accountItem).last);
      await settle(tester);
      if (debit != null) {
        await tester.enterText(
            find.byKey(ValueKey('journal_line_${index}_debit')), debit);
      }
      if (credit != null) {
        await tester.enterText(
            find.byKey(ValueKey('journal_line_${index}_credit')), credit);
      }
    }

    testWidgets('ب-1/9: حفظها إنشاءٌ وترحيل بضغطة واحدة — قيد مرحّل '
        'بأسطره ورقمه (مثال المالك: الراتب بخصم السلفة)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);

      await _managerHome(tester, db);
      await tester.scrollUntilVisible(
        find.text('قيد اليومية'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('قيد اليومية'));
      await settle(tester);

      // التسمية الموحدة بين البلاطة والشاشة (ترجيح س392 الملازم) —
      // البلاطة تحت الشاشة بعنوانها فالاثنتان باللفظ الواحد.
      expect(find.text('قيد اليومية'), findsNWidgets(2),
          reason: 'تسمية موحدة «قيد اليومية» بين البلاطة والشاشة');

      // التاريخ بتاريخ الدورة (عرف س-111: قابلاً للتعديل).
      await tester.enterText(
          find.byKey(const ValueKey('journal_date')), date);

      // مثال المالك الحرفي: راتب 40.00 عليه سلفة 500 تُستقطع فالمدفوع
      // 35.00 — قيد واحد مدين «الرواتب» ودائن «الصندوق» و«ذمم أخرى».
      await _fillLine(tester, 0, '541 الرواتب والأجور', debit: '4,000');
      await _fillLine(tester, 1, '1111 الصندوق الرئيسي', credit: '3,500');
      await tester
          .tap(find.byKey(const ValueKey('journal_add_line')));
      await settle(tester);
      await _fillLine(tester, 2, '114 ذمم مدينة أخرى', credit: '500');

      // لا قيد يدوي بالدفتر العام قبل الحفظ.
      final before = (await db.customSelect(
              "SELECT COUNT(*) AS c FROM moves m JOIN journals j "
              "ON m.journal_id = j.id WHERE j.code = 'general'")
          .getSingle())
          .data['c'] as int;
      expect(before, 0, reason: 'الدورة لا تزرع قيداً يدوياً بالدفتر العام');

      // زر الحفظ أسفل النموذج — يُمرَّر إليه أولاً (التنقل الحتمي س191).
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('journal_save')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const ValueKey('journal_save')));
      await settle(tester);
      // س482 (DC-2): تأكيد الترحيل الفوري — «ترحيل المستند؟» ثم
      // «ترحيل الآن» (كانت الضغطة الواحدة ترحّل القيد بلا سؤال).
      await tester.tap(find.text('ترحيل الآن'));
      await settle(tester);
      await settle(tester);

      // رسالة النجاح بلسان عربي صادق.
      expect(find.text(S.journalPostedDone), findsOneWidget,
          reason: 'رسالة نجاح الحفظ الواحد (إنشاء وترحيل بضغطة واحدة)');

      // والقاعدة: قيد واحد مرحّل بالدفتر العام بأسطره الثلاثة ورقمه.
      final moves = await db.customSelect(
          "SELECT m.id AS id, m.state AS state, m.number AS number "
          "FROM moves m JOIN journals j ON m.journal_id = j.id "
          "WHERE j.code = 'general'").get();
      expect(moves, hasLength(1), reason: 'قيد واحد لا أكثر');
      final move = moves.single.data;
      expect(move['state'], 'posted', reason: 'إنشاءٌ وترحيل بضغطة واحدة');
      expect(move['number'], isNotNull,
          reason: 'الترقيم المركزي للقيود اليدوية (D-071/D-169)');
      final moveId = moves.single.data['id'] as int;
      final lines = await db.customSelect(
          "SELECT debit_minor, credit_minor FROM move_lines "
          "WHERE move_id = $moveId ORDER BY id").get();
      expect(lines, hasLength(3), reason: 'أسطر المثال الثلاثة');
      expect(lines[0].data['debit_minor'], 400000);
      expect(lines[1].data['credit_minor'], 350000);
      expect(lines[2].data['credit_minor'], 50000);
    });

    testWidgets('ب-1/10: قيد غير متوازن — رسالة المدقق بلسان رسائل '
        'القائمة (DQ-0101) ولا كتابة أصلاً', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final date = await _cycleDate(db);

      await _managerHome(tester, db);
      await tester.scrollUntilVisible(
        find.text('قيد اليومية'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('قيد اليومية'));
      await settle(tester);

      await tester.enterText(
          find.byKey(const ValueKey('journal_date')), date);
      await _fillLine(tester, 0, '541 الرواتب والأجور', debit: '1,000');
      await _fillLine(tester, 1, '1111 الصندوق الرئيسي', credit: '900');

      await tester.tap(find.byKey(const ValueKey('journal_save')));
      await settle(tester);
      await settle(tester);

      expect(find.textContaining('قيد غير متوازن'), findsOneWidget,
          reason: 'DQ-0101 بلسان رسائل القائمة: مجموع المدين 100000 لا '
              'يساوي مجموع الدائن 90000');

      // ولا كتابة: لا قيد بالدفتر العام.
      final after = (await db.customSelect(
              "SELECT COUNT(*) AS c FROM moves m JOIN journals j "
              "ON m.journal_id = j.id WHERE j.code = 'general'")
          .getSingle())
          .data['c'] as int;
      expect(after, 0, reason: 'الرفض قبل الكتابة حصراً (س-43)');
    });
  });

  group('س400 ب-1: التسمية الموحدة «دليل الحسابات»', () {
    testWidgets('ب-1/11: لسان وحدة الصلاحيات وعنوان الشاشة — والبلاطة '
        'بس400/1', (tester) async {
      expect(moduleLabelOf('ledger'), 'دليل الحسابات',
          reason: 'لسان وحدة الصلاحيات (إجابته (4): نعم في المواضع '
              'الثلاثة)');

      final db =
          DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      await tester.pumpWidget(MaterialApp(home: LedgerScreen(db: db)));
      await settle(tester);
      expect(find.text('دليل الحسابات'), findsOneWidget,
          reason: 'عنوان الشاشة صار «دليل الحسابات»');
      expect(find.text('الدفتر المحاسبي'), findsNothing,
          reason: 'العبارة القديمة سقطت من العنوان');
    });
  });
}
