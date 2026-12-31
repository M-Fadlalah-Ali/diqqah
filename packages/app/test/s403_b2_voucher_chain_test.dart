import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/vouchers_screen.dart';

import 'boot_gate.dart';
import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س403 (ب-2 — بأمر المالك «انتقل إلى تنفيذ ب-2»): سلسلة
/// السندات — نموذج الإدخال المتعدد بقرارات الجولات الثلاث (س392/س393):
///
/// - زر «إدخال متعدد» بأبواب المقبوضات والمدفوعات والمصاريف حصراً
///   (خريطة الأزرار المعتمدة — والأرشيف «سند جديد» فقط).
/// - الطرف الأساسي أعلى النموذج (الصندوق بسقوط مغلق) وسطر لكل حركة —
///   وكل سطر سند برقم مستقل.
/// - مسودة العمل المحفوظة تلقائياً [قرر: نعم] — وعند العودة
///   «استكمال الجلسة المحفوظة أو حذفها».
/// - شاشة المراجعة قبل الحفظ: العدد والمجموع والصندوق (ورصيده
///   للمطابقة النقدية) — والمجموع الحي أثناء الإدخال.
/// - الحفظ الذرّ: كله أو لا شيء بالترحيل — والإشارة إلى السطر المعطوب.
/// - التاريخ الواحد لكل أسطر السلسلة — وعقد س104 للتوزيع على الفواتير
///   يسري لكل سطر بذاته.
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

  Future<int> _customer(DiqqahDatabase db) async => (await db.customSelect(
        "SELECT id FROM parties WHERE kind = 'customer'",
      ).getSingle()).data['id'] as int;

  Future<void> _managerHome(WidgetTester tester, DiqqahDatabase db) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final id = await createManagerWithPassword(db);
    await db.setCurrentUserId(id);
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
    ));
    await settle(tester);
  }

  /// تمرير إلى عنصر داخل شاشة السلسلة الطويلة (درس س396: العنصر تحت
  /// حد التمرير يُمرَّر إليه قبل لمسه).
  Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200,
        scrollable: find.byType(Scrollable).first);
    await settle(tester);
  }

  /// فتح شاشة نطاق من بلاطتها (نمط س400 القائم — بلا إدخال مباشر).
  Future<void> _openScope(WidgetTester tester, DiqqahDatabase db,
      String tile, VouchersScope scope) async {
    await _managerHome(tester, db);
    await tester.scrollUntilVisible(
      find.text(tile),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(tile));
    await settle(tester);
  }

  group('س403 ب-2: زر الإدخال المتعدد بأبوابه الثلاثة', () {
    testWidgets('ب-2/1: زر «إدخال متعدد» بالأبواب الثلاثة — ويفتح شاشة '
        'سلسلة السندات بعنوانها، والأرشيف بلا زر', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openScope(tester, db, 'المقبوضات', VouchersScope.receipts);
      expect(find.text('سند قبض جديد'), findsOneWidget,
          reason: 'زر الإنشاء الرئيسي قائم بابه (خريطة س393)');
      expect(find.text('إدخال متعدد'), findsOneWidget,
          reason: 'ثانوية المقبوضات: إدخال متعدد (خريطة س393)');
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);
      expect(find.text('سلسلة السندات'), findsOneWidget,
          reason: 'الشاشة بعنوان الاسم المعتمد (س392)');
    });

    testWidgets('ب-2/2: الأرشيف الجامع بلا زر إدخال متعدد — «سند جديد» '
        'فقط (خريطة س393)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openScope(tester, db, 'السندات', VouchersScope.archive);
      expect(find.text('إدخال متعدد'), findsNothing,
          reason: 'الأرشيف بابه العام — لا سلسلة بالجامع');
      expect(find.text(S.receivablesNewVoucher), findsOneWidget);
    });

    testWidgets('ب-2/3: المدفوعات والمصاريف كلاهما بزره «إدخال متعدد»',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      // البابان مباشرة (فتح البلاطة أُثبت بب-2/1 للمقبوضات — عرف س400
      // بالشاشة المباشرة للأبواب الأخرى).
      for (final scope in const [
        VouchersScope.payments,
        VouchersScope.expenses,
      ]) {
        await tester.pumpWidget(
            MaterialApp(home: VouchersScreen(db: db, scope: scope)));
        await settle(tester);
        expect(find.text('إدخال متعدد'), findsOneWidget,
            reason: 'باب $scope من الثلاثية المعتمدة (س393)');
        await tester.pumpWidget(const MaterialApp(home: SizedBox()));
        await tester.pump();
      }
    });
  });

  group('س403 ب-2: النموذج والمجموع الحي', () {
    testWidgets('ب-2/4: الطرف الأساسي أعلى (الصندوق بسقوط مغلق) والتاريخ '
        'الواحد — والمجموع الحي يتجدد لحظة الكتابة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openScope(tester, db, 'المقبوضات', VouchersScope.receipts);
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      // الطرف الأساسي أعلى: الصندوق منسدلاً مغلقاً (سقوط مغلق — س392 (هـ)).
      expect(find.byKey(const ValueKey('chain_box')), findsOneWidget,
          reason: 'الصندوق مشترك السلسلة منسدلاً مغلقاً');
      expect(find.byKey(const ValueKey('chain_date')), findsOneWidget,
          reason: 'التاريخ الواحد لكل الأسطر');

      // سطران ابتداءً (نمط القيد) — والمجموع الحي فارغ قبل الكتابة.
      expect(find.byKey(const ValueKey('chain_line_0_amount')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('chain_line_1_amount')),
          findsOneWidget);
      expect(find.text('المجموع الحي: 0.00'), findsOneWidget);

      await tester.enterText(
          find.byKey(const ValueKey('chain_line_0_amount')), '200.00');
      await settle(tester);
      expect(find.text('المجموع الحي: 200.00'), findsOneWidget,
          reason: 'المجموع الحي للمطابقة النقدية أثناء الإدخال');

      // إضافة سطر ثالث بيد المستخدم (الزر تحت حد التمرير — يُمرَّر إليه).
      await _scrollTo(tester, find.byKey(const ValueKey('chain_add_line')));
      await tester.tap(find.byKey(const ValueKey('chain_add_line')));
      await settle(tester);
      expect(find.byKey(const ValueKey('chain_line_2_amount')),
          findsOneWidget);
      await _scrollTo(
          tester, find.byKey(const ValueKey('chain_line_2_amount')));
      await tester.enterText(
          find.byKey(const ValueKey('chain_line_2_amount')), '50.00');
      await settle(tester);
      // عودة لأعلى النموذج — بطاقة المجموع الحي رأس القائمة فتُلمس
      // بعد العودة (لا يجدها البحث وهي خارج العرض).
      await tester.drag(find.byType(Scrollable).first,
          const Offset(0, 900));
      await settle(tester);
      expect(find.text('المجموع الحي: 250.00'), findsOneWidget);
    });
  });

  group('س403 ب-2: مسودة العمل المحفوظة تلقائياً', () {
    testWidgets('ب-2/5: الخروج الخاطئ لا يضيع الإدخال — وعند العودة '
        '«استكمال الجلسة المحفوظة أو حذفها»', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openScope(tester, db, 'المقبوضات', VouchersScope.receipts);
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      // كتابة سطر دون حفظ ثم خروج خاطئ (رجوع دون ترحيل).
      await tester.enterText(
          find.byKey(const ValueKey('chain_line_0_amount')), '120.00');
      await settle(tester);
      await tester.pageBack();
      await settle(tester);

      // العودة — فالجلسة المحفوظة تُستأنف بكلمة صاحبها.
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);
      expect(find.text('استكمال الجلسة المحفوظة أو حذفها'), findsOneWidget,
          reason: 'قرر: مسودة عمل محفوظة تلقائياً');
      await tester.tap(find.text('استكمال الجلسة المحفوظة'));
      await settle(tester);
      expect(find.text('المجموع الحي: 120.00'), findsOneWidget,
          reason: 'استكمال الجلسة استعاد الإدخال المحفوظ');
      expect(find.text('المطبَّق'), findsNothing,
          reason: 'لا مطابقات س104 قبل اختيار الطرف للسطر');
    });

    testWidgets('ب-2/6: حذف الجلسة يبدأ من جديد — والخيار بيد صاحبه',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openScope(tester, db, 'المقبوضات', VouchersScope.receipts);
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);
      await tester.enterText(
          find.byKey(const ValueKey('chain_line_0_amount')), '90.00');
      await settle(tester);
      await tester.pageBack();
      await settle(tester);

      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);
      await tester.tap(find.text('حذفها والبدء من جديد'));
      await settle(tester);
      expect(find.text('المجموع الحي: 0.00'), findsOneWidget,
          reason: 'الحذف عاد النموذج ساذجاً');
    });
  });

  group('س403 ب-2: شاشة المراجعة والترحيل الذرّ', () {
    testWidgets('ب-2/7: المراجعة تعرض العدد والمجموع والصندوق برصيده — '
        'فالترحيل سندات متتالية ورسالة النجاح بنطاق الأرقام', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final customerId = await _customer(db);

      await _openScope(tester, db, 'المقبوضات', VouchersScope.receipts);
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      // التاريخ الواحد بتاريخ الدورة (عرف الاختبارات القائم).
      final date = await _cycleDate(db);
      await tester.enterText(
          find.byKey(const ValueKey('chain_date')), date);
      await settle(tester);

      // سطران من العميل: 200.00 و30,000.
      await tester.tap(find.byKey(const ValueKey('chain_line_0_party')));
      await settle(tester);
      await tester.tap(find.textContaining('عميل الأمل').last);
      await settle(tester);
      await tester.enterText(
          find.byKey(const ValueKey('chain_line_0_amount')), '200.00');
      await settle(tester);

      await _scrollTo(
          tester, find.byKey(const ValueKey('chain_line_1_party')));
      await tester.tap(find.byKey(const ValueKey('chain_line_1_party')));
      await settle(tester);
      await tester.tap(find.textContaining('عميل الأمل').last);
      await settle(tester);
      await _scrollTo(
          tester, find.byKey(const ValueKey('chain_line_1_amount')));
      await tester.enterText(
          find.byKey(const ValueKey('chain_line_1_amount')), '300.00');
      await settle(tester);

      // الحفظ الصريح يعرض شاشة المراجعة أولاً (قرار (3)).
      await _scrollTo(tester, find.byKey(const ValueKey('chain_save')));
      await tester.tap(find.byKey(const ValueKey('chain_save')));
      await settle(tester);
      expect(find.text('مراجعة السلسلة'), findsOneWidget);
      expect(find.text('العدد: 2'), findsOneWidget);
      expect(find.text('المجموع: 500.00'), findsOneWidget);
      expect(find.textContaining('الصندوق:'), findsOneWidget);
      expect(find.textContaining('رصيد الصندوق الآن: 5,450.00'),
          findsOneWidget,
          reason: 'رصيد الصندوق للمطابقة النقدية قبل الترحيل');

      // الترحيل الذرّ — فسندان متتاليان برقمين مستقلين.
      await tester.tap(find.text('ترحيل السلسلة'));
      await settle(tester);
      await settle(tester);
      expect(find.textContaining('تم ترحيل السلسلة'), findsOneWidget,
          reason: 'رسالة النجاح بنطاق الأرقام');
      // س484: بادئة السنة الظاهرة بسنة الساعة (كانت «26» ثابتة).
      final yy = (DateTime.now().year % 100).toString();
      expect(find.textContaining('من $yy'), findsOneWidget);
      expect(find.textContaining('إلى $yy'), findsOneWidget);

      // الدفاتر: سندان مرحّلان جديدان بتاريخهما الواحد فوق سند البذرة.
      final rows = await db.customSelect(
        "SELECT state, voucher_date FROM vouchers "
        'WHERE is_deleted = 0 AND party_id = $customerId ORDER BY id',
      ).get();
      expect(rows, hasLength(3), reason: 'سند البذرة + سطرا السلسلة');
      expect(rows.every((r) => r.data['state'] == 'posted'), isTrue);
      expect(
          rows.sublist(1)
              .every((r) => r.data['voucher_date'] == date), isTrue,
          reason: 'التاريخ الواحد لكل أسطر السلسلة');
    });

    testWidgets('ب-2/8: السطر المعطوب يُسمّى بموضعه — ولا كتابة قبله '
        '(الحفظ الذرّ)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openScope(tester, db, 'المقبوضات', VouchersScope.receipts);
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      // السطر الأول سليم والثاني بلا طرف.
      await tester.tap(find.byKey(const ValueKey('chain_line_0_party')));
      await settle(tester);
      await tester.tap(find.textContaining('عميل الأمل').last);
      await settle(tester);
      await tester.enterText(
          find.byKey(const ValueKey('chain_line_0_amount')), '200.00');
      await settle(tester);
      await _scrollTo(
          tester, find.byKey(const ValueKey('chain_line_1_amount')));
      await tester.enterText(
          find.byKey(const ValueKey('chain_line_1_amount')), '50.00');
      await settle(tester);

      await _scrollTo(tester, find.byKey(const ValueKey('chain_save')));
      await tester.tap(find.byKey(const ValueKey('chain_save')));
      await settle(tester);
      expect(find.textContaining('السطر 2'), findsOneWidget,
          reason: 'الإشارة إلى السطر المعطوب بموضعه');
      expect(find.text('مراجعة السلسلة'), findsNothing,
          reason: 'لا مراجعة قبل صلاح الأسطر كلها');

      final n = (await db.customSelect(
        'SELECT COUNT(*) AS n FROM vouchers WHERE is_deleted = 0',
      ).getSingle()).data['n'] as int;
      expect(n, 2,
          reason: 'بذرة الدورة وحدها (ضخ رأس مال وقبض 50 ألفاً) — '
              'لا كتابة لسلسلة معطوبة السطر');
    });

    testWidgets('ب-2/9: عقد س104 لكل سطر بذاته — أسطر القبض توزّع '
        'على فواتير الزبون حتى تغطيتها', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      // فاتورة البيع 900.00 قُبض عليها 500.00 — فالمتبقي 400.00.
      final saleId = (await db.customSelect(
        "SELECT id FROM invoices WHERE kind = 'sale'",
      ).getSingle()).data['id'] as int;

      await _openScope(tester, db, 'المقبوضات', VouchersScope.receipts);
      await tester.tap(find.text('إدخال متعدد'));
      await settle(tester);

      // سطران من العميل 200.00 لكل منهما — والاقتراح الآلي لكل سطر بذاته.
      for (final i in const [0, 1]) {
        await _scrollTo(tester,
            find.byKey(ValueKey('chain_line_${i}_party')));
        await tester.tap(find.byKey(ValueKey('chain_line_${i}_party')));
        await settle(tester);
        await tester.tap(find.textContaining('عميل الأمل').last);
        await settle(tester);
        await _scrollTo(tester,
            find.byKey(ValueKey('chain_line_${i}_amount')));
        await tester.enterText(
            find.byKey(ValueKey('chain_line_${i}_amount')), '200.00');
        await settle(tester);
        await _scrollTo(tester,
            find.byKey(ValueKey('chain_line_${i}_auto')));
        await tester.tap(find.byKey(ValueKey('chain_line_${i}_auto')));
        await settle(tester);
        expect(find.byKey(ValueKey('chain_line_${i}_alloc_0_applied')),
            findsOneWidget,
            reason: 'سطر س104 ظهر لسطره (قرر: لكل سطر بذاته)');
        await tester.enterText(
            find.byKey(ValueKey('chain_line_${i}_alloc_0_applied')),
            '200.00');
        await settle(tester);
      }

      await _scrollTo(tester, find.byKey(const ValueKey('chain_save')));
      await tester.tap(find.byKey(const ValueKey('chain_save')));
      await settle(tester);
      expect(find.text('مراجعة السلسلة'), findsOneWidget);
      await tester.tap(find.text('ترحيل السلسلة'));
      await settle(tester);
      await settle(tester);
      expect(find.textContaining('تم ترحيل السلسلة'), findsOneWidget);

      // الفاتورة تغطيت بالكامل: 500.00 بذرة + 200.00 + 200.00.
      final state = (await db.customSelect(
        'SELECT state FROM invoices WHERE id = $saleId',
      ).getSingle()).data['state'] as String;
      expect(state, 'paid', reason: 'عقد س104 سار لكل سطر بذاته');
    });
  });
}
