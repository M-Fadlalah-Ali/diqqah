// اختبارات س315 (د6 — طابور ما بعد الهوية: تعميم المشاركة الثنائية
// للسندات والتسليم والتدقيق والتقسيم المتدرج وحالة الفراغ للشاشات
// الناقصة):
//   - مشاركة أرشيف السندات بالصيغ الثلاث ونطاقاتها الثلاثة (ج/ب/أ)
//     بمسار المشاركة الموحد (D-258/D-313) — وتفعيل زر الشريط العلوي
//     بمتانة صفوف التبويب النشط (درس س301: التمكين خارج FutureBuilder).
//   - مشاركة مستند السند الواحد (قائمة السياق) بالصيغ الثلاث بلا
//     خطوة نطاق (نطاقه ذاته — عرف المستند الواحد بس301).
//   - مشاركة متابعة التسليم بالصيغ الثلاث ونطاقاتها الثلاثة (بفلترها
//     المورد/البحث وحدّها المتدرج الجديد).
//   - مشاركة سجل التسويات البنكية للصندوق بالصيغ الثلاث بلا خطوة نطاق
//     (سجل الصندوق مستندٌ واحد).
//   - التقسيم المتدرج (س221/س223) بالشاشات الناقصة: قائمة الأصناف
//     شحنة [kListDisplayPageSize] ثم زر التوسيع بعدّاد الباقي.
//   - حالة الفراغ الحية (س225) بالشاشات الناقصة: القرص الهويّي بدل
//     النص العائم — واللسان القائم حرفاً فلا لسان يُبتدع.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/bank_recon_screen.dart';
import 'package:diqqah_app/delivery_screen.dart';
import 'package:diqqah_app/empty_state.dart';
import 'package:diqqah_app/follow_ups_screen.dart';
import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/parties_screen.dart';
import 'package:diqqah_app/receivables_screen.dart';
import 'package:diqqah_app/vouchers_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  group('س315/د6: مشاركة السندات بمسار المشاركة الموحد', () {
    testWidgets('أرشيف السندات: الصيغ الثلاث فالنطاقات الثلاثة فالوجهة — '
        'وزر الشريط العلوي يتمكن بمتانة صفوف التبويب النشط',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
    await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
      await settle(tester);

      // زر مشاركة الأرشيف بالشريط العلوي — تمكينه بمتانة صفوف التبويب
      // النشط (درس س301: التقييم خارج بناء FutureBuilder فيستيقظ بإطار
      // تالٍ مرة واحدة).
      final appBarShare = find.descendant(
          of: find.byType(AppBar), matching: find.byTooltip('مشاركة'));
      await tester.tap(appBarShare);
      await settle(tester);

      // الخطوة الأولى — الصيغ الثلاثة دائماً (D-313).
      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget,
          reason: 'PDF القائم باقٍ لا يُحذف');
      expect(find.byKey(const ValueKey('share_format_csv')), findsOneWidget);
      expect(find.byKey(const ValueKey('share_format_excel')),
          findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('share_format_csv')));
      await settle(tester);

      // الخطوة الثانية — النطاقات الثلاثة الصادقة لتبويب السندات:
      // (ج) كل السجلات من البداية ف(ب) نتيجة الفلاتر ف(أ) المعروض
      // بتدريجه (س223).
      expect(find.text('نطاق التصدير'), findsOneWidget,
          reason: 'تبويب السندات ذو فلاتر وحد متدرج فله خطوة نطاق');
      expect(
          find.byKey(const ValueKey('share_scope_allRecords')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_scope_filtered')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_scope_displayed')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('share_scope_allRecords')));
      await settle(tester);

      // الخطوة الأخيرة — وجهة المشاركة بخيارَيها.
      expect(find.text('وجهة المشاركة'), findsOneWidget);
      expect(find.byKey(const ValueKey('share_destination_download')),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_destination_save')), findsOneWidget);
    });

    testWidgets('مستند السند الواحد (قائمة السياق): الصيغ الثلاث بلا '
        'خطوة نطاق فالوجهة مباشرة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
    await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
      await settle(tester);

      // س208: قائمة السياق بالضغط المطوّل على الصف.
      await tester.longPress(find.byType(ListTile).first);
      await settle(tester);

      // د6: فعل المشاركة دخل المسار الموحد (زر الطباعة القديم صار
      // خيار صيغته الأولى).
      expect(find.text('مشاركة السند'), findsOneWidget);
      await tester.tap(find.text('مشاركة السند'));
      await settle(tester);

      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget);
      expect(find.byKey(const ValueKey('share_format_csv')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_format_excel')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('share_format_pdf')));
      await settle(tester);

      // المستند الواحد بلا خطوة نطاق (نطاقه ذاته — لا خيارات كاذبة)
      // فالوجهة مباشرة.
      expect(find.text('نطاق التصدير'), findsNothing);
      expect(find.text('وجهة المشاركة'), findsOneWidget);
    });
  });

  group('س315/د6: مشاركة التسليم والتدقيق', () {
    testWidgets('متابعة التسليم: الصيغ الثلاث فالنطاقات الثلاثة — '
        'بفلترها وحدّها المتدرج الجديد', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
    await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: DeliveryScreen(db: db)));
      await settle(tester);

      // زر المشاركة الواحد (زر الطباعة القديم دخل المسار فصار خيار
      // صيغته الأولى — D-257).
      await tester.tap(find.byTooltip('مشاركة'));
      await settle(tester);

      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget,
          reason: 'PDF المطبوع القائم لا يُحذف');
      expect(find.byKey(const ValueKey('share_format_csv')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_format_excel')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('share_format_excel')));
      await settle(tester);

      // النطاقات الثلاثة الصادقة: (ج) كل الأسطر من البداية ف(ب) نتيجة
      // الفلتر والبحث ف(أ) المعروض بتدريجه.
      expect(find.text('نطاق التصدير'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_scope_allRecords')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_scope_filtered')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_scope_displayed')), findsOneWidget,
          reason: 'د6 أدخل الحد المتدرج فصار المعروض أصغر من الفلاتر');
    });

    testWidgets('سجل التسويات البنكية: الصيغ الثلاث بلا خطوة نطاق — '
        'سجل الصندوق مستندٌ واحد نطاقه ذاته', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // س484: تواريخ السند والتسوية الثابتة (2026) فتجمَّد سنتها أولاً.
      await freezeFiscalYear(db);
      final boxId = await db.createCashBox(
          name: 'بنك الاتحاد', currencyId: 1, kind: 'bank',
          bankName: 'الاتحاد');

      // الدفتري: قبض 600.00 — والكشف: 570.00 — عجز 30.00 على 57
      // (بنمط س236).
      final capitalId = (await db.customSelect(
        "SELECT id FROM accounts WHERE code = '311'",
      ).getSingle()).data['id'] as int;
      final v = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '2026-11-20',
        directAccountId: capitalId,
        cashBoxId: boxId,
        amountDocMinor: 60000,
      ));
      await db.postVoucher(v);
      final draft = BankReconciliationDraft(
        dateText: '2026-11-21',
        cashBoxId: boxId,
        currencyId: 1,
        statementBalanceDocMinor: 57000,
        bookBalanceDocMinor: 60000,
        reason: 'رسوم حوالات',
      );
      final reconId = await db.createBankReconciliationDraft(draft);
      await db.postBankReconciliation(reconId);

      final boxes = await db.cashBoxesReport();
      final bank = boxes.firstWhere((b) => b.boxId == boxId);
      await tester
          .pumpWidget(MaterialApp(home: BankReconScreen(db: db, box: bank)));
      await settle(tester);

      // زر المشاركة بالشريط العلوي — يتمكن بوجود سوابق للصندوق.
      final appBarShare = find.descendant(
          of: find.byType(AppBar), matching: find.byTooltip('مشاركة'));
      await tester.tap(appBarShare);
      await settle(tester);

      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget);
      expect(find.byKey(const ValueKey('share_format_csv')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('share_format_excel')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('share_format_csv')));
      await settle(tester);

      // سجل الصندوق مستندٌ واحد فلا خطوة نطاق — فالوجهة مباشرة.
      expect(find.text('نطاق التصدير'), findsNothing,
          reason: 'بلا خيارات كاذبة على ما لا نطاق فيه');
      expect(find.text('وجهة المشاركة'), findsOneWidget);
    });
  });

  group('س315/د6: التقسيم المتدرج وحالة الفراغ للشاشات الناقصة', () {
    testWidgets('قائمة الأصناف: شحنة [kListDisplayPageSize] ثم زر '
        'التوسيع بعدّاد الباقي (س221/س223)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final unitId = await db.insertUnit(name: 'قطعة');
      // 65 صنفاً — أول 60 تُبنى والباقي خلف زر التوسيع.
      for (var i = 1; i <= 65; i++) {
        await db.insertItem(
            sku: 'Z-$i',
            name: 'صنف $i',
            kind: 'good',
            baseUnitId: unitId,
            purchasePriceMinor: 25000,
            salePriceMinor: 40000,
            priceCurrencyId: 1);
      }

      // منفذ عملاق كي تُبنى الصفوف وزر التوسيع — الشريحة البطيئة تبني
      // المرئي حصراً (درس الجولة الحاكمة الموثق س221).
      tester.view.physicalSize = const Size(800, 30000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: ItemsScreen(db: db)));
      await settle(tester);

      expect(find.byType(ListTile), findsNWidgets(60),
          reason: 'الحد المتدرج: أول شحنة 60 صفّاً حصراً');
      expect(find.text('عرض المزيد — الباقي 5'), findsOneWidget);

      await tester.tap(find.text('عرض المزيد — الباقي 5'));
      await settle(tester);

      expect(find.byType(ListTile), findsNWidgets(65),
          reason: 'التوسع بشحنة تلو شحنة فالوجود كله متاح');
      expect(find.text('عرض المزيد — الباقي 5'), findsNothing);
    });

    testWidgets('حالة الفراغ الحية بالشاشات الناقصة — القرص الهويّي '
        '(س225) واللسان القائم حرفاً', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      // الأصناف: فراغ كامل بلسان قائم.
      await tester.pumpWidget(MaterialApp(home: ItemsScreen(db: db)));
      await settle(tester);
      expect(find.byType(DiqqahEmptyState), findsOneWidget,
          reason: 'قائمة الأصناق الفارغة بالقرص الهويّي لا نصاً عائماً');

      // الأطراف: فراغ كامل بلسانها القائم.
      await tester.pumpWidget(MaterialApp(home: PartiesScreen(db: db)));
      await settle(tester);
      expect(find.byType(DiqqahEmptyState), findsOneWidget);

      // الذمم: كل الحسابات سوية — فراغ بلسانه القائم.
      await tester.pumpWidget(MaterialApp(home: ReceivablesScreen(db: db)));
      await settle(tester);
      expect(find.byType(DiqqahEmptyState), findsOneWidget);

      // متابعة التسليم: لا أسطر غير مستلمة — فراغ بلسانه القائم.
      await tester.pumpWidget(MaterialApp(home: DeliveryScreen(db: db)));
      await settle(tester);
      expect(find.byType(DiqqahEmptyState), findsOneWidget);

      // (شاشة الصناديق لا تُفحص هنا: الصندوق الافتراضي يولد بالبذور
      // ففراغ قائمة الصناديق غير واقعي عملياً — والدفاع الحي باقٍ
      // بالشيفرة عرف س225 حصراً.)

      // المتابعات: لا متابعات الآن — فراغ بلسانه القائم (بنمط مختبرها
      // القائم: المحمّل المحقون بوضع الاختبار — ما يُختبر هو ما يُشغّل).
      await tester.pumpWidget(MaterialApp(home: FollowUpsScreen(
        db: db,
        dbPath: ':memory:',
        onRestored: () {},
        loadOverride: () async =>
            const FollowUpsSnapshot(FollowUpsInput(), []),
      )));
      await settle(tester);
      expect(find.byType(DiqqahEmptyState), findsOneWidget);
    });

    testWidgets('شاشة التسوية البنكية بلا سوابق: الفراغ الحي بلسانه '
        'القائم وزر المشاركة معطلاً (لا زر ميت)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final boxId = await db.createCashBox(
          name: 'بنك الفراغ', currencyId: 1, kind: 'bank',
          bankName: 'الفراغ');
      final boxes = await db.cashBoxesReport();
      final bank = boxes.firstWhere((b) => b.boxId == boxId);

      await tester
          .pumpWidget(MaterialApp(home: BankReconScreen(db: db, box: bank)));
      await settle(tester);

      expect(find.byType(DiqqahEmptyState), findsOneWidget,
          reason: 'قائمة السوابق الفارغة بالقرص الهويّي');

      // زر المشاركة معطلاً بلا سوابق — فلا زر ميت (عرف زر تسليم الكل).
      final appBarShare = find.descendant(
          of: find.byType(AppBar), matching: find.byTooltip('مشاركة'));
      final button = tester.widget<IconButton>(
          find.ancestor(of: appBarShare, matching: find.byType(IconButton)));
      expect(button.onPressed, isNull);
    });
  });
}
