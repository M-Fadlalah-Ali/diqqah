// اختبارات س234 — المرحلة ب (0.286) من خارطة الطريق الخماسية: سجل
// الفواتير بأزراره الثلاثة لكل سجل (D-234/1) وأزرار تاريخه الخمسة
// بسطرها الصغير الفعلي (D-234/2) وفلاتره الثلاثة بسطر واحد بالتطبيق
// الفوري ومسح الفلاتر (D-234/3).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/calendar_prefs.dart';
import 'package:diqqah_app/date_picker.dart';
import 'package:diqqah_app/invoices_screen.dart';

import 'test_guard.dart';

import 'seed_cycle.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  group('س234/D-234: النقي — السنة السابقة والسطر الصغير', () {
    test('السنة السابقة كاملة: أولها إلى آخرها', () {
      final (f, t) = diqqahRangeShortcutDates(
        DiqqahRangePreset.previousYear,
        today: DateTime(2026, 11, 28),
      );
      expect(f, '2025-01-01');
      expect(t, '2025-12-31');
    });

    test('الشهر السابق مفعّل دائماً — قوس السنة بيناير', () {
      // يناير الجديد: الشهر الماضي كانون الأول السابق كاملاً.
      final (f, t) = diqqahRangeShortcutDates(
        DiqqahRangePreset.lastMonth,
        today: DateTime(2027, 1, 15),
      );
      expect(f, '2026-12-01');
      expect(t, '2026-12-31');
    });

    test('السطر الصغير: بلا سنة قرب الشهرين وسنوات الزوج الأخير وحدها',
        () {
      final today = DateTime(2026, 11, 28);
      expect(
          diqqahPresetSmallLine(DiqqahRangePreset.today, today: today),
          '28 نوفمبر');
      expect(
          diqqahPresetSmallLine(DiqqahRangePreset.thisMonth, today: today),
          'نوفمبر');
      expect(
          diqqahPresetSmallLine(DiqqahRangePreset.lastMonth, today: today),
          'أكتوبر');
      expect(
          diqqahPresetSmallLine(DiqqahRangePreset.thisYear, today: today),
          '2026');
      expect(
          diqqahPresetSmallLine(DiqqahRangePreset.previousYear,
              today: today),
          '2025');
    });

    test('السطر الصغير بالشامية المختارة — ويناير بلغة كانون الأول', () {
      expect(
          diqqahPresetSmallLine(DiqqahRangePreset.thisMonth,
              today: DateTime(2026, 11, 28),
              names: DiqqahMonthNames.shami),
          'تشرين الثاني');
      expect(
          diqqahPresetSmallLine(DiqqahRangePreset.lastMonth,
              today: DateTime(2027, 1, 15),
              names: DiqqahMonthNames.shami),
          'كانون الأول');
    });
  });

  group('س234/D-234: الواجهة — الخمسة والتطبيق الفوري والمسح والأزرار', () {
    /// بذرة فاتورة شراء مرحّلة بتاريخ معطى — نمط seed_cycle محلياً
    /// (دفعة 6-ب) بقائمة الواجهة: الشراء لا يحتاج رصيداً فحارس
    /// «منع السالب» يمر (والبيع في الأرضية المعروفة يسبقه شراء).
    Future<int> seedPurchase(DiqqahDatabase db, String dateText) async {
      // اسم فريد بتاريخ الفاتورة — اختبار الفاتورتين يبذر مرتين.
      final unitId = await db.insertUnit(name: 'قطعة $dateText');
      final itemId = await db.insertItem(
        sku: 'S-234-$dateText',
        name: 'صنف س234',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 2000,
        priceCurrencyId: 1,
      );
      final partyId = await db.insertParty(
        number: '234-$dateText',
        name: 'طرف س234',
        kind: 'both',
        defaultCurrencyId: 1,
      );
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: dateText,
        partyId: partyId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 1, unitPriceMinor: 2000),
        ],
      ));
      await db.postInvoice(id);
      return id;
    }

    String iso(DateTime x) =>
        DateTime(x.year, x.month, x.day).toIso8601String().substring(0, 10);

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    testWidgets('أزرار التاريخ الخمسة بسطر واحد بسطورها الصغيرة — وزر عرض '
        'رُفع ومسح الفلاتر حاضر', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedPurchase(db, iso(DateTime.now()));

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await settle(tester);

      // س250 (D-273): شريط المدى انتقل إلى ورقة القُمع — فالقُمع يفتحها
      // أولاً ثم تُقرأ أزرار التاريخ بقانونها.
      // س242 (D-247 — قانون النطاقات الست بسجلات المستندات): قائمة
      // القانون الخمسة — اليوم/أمس/آخر ٧ أيام/هذا الشهر/الشهر السابق
      // (و«مخصص» هما حقلا من/إلى) — و«هذا العام» و«السنة السابقة»
      // زالا من سجل الفواتير (العام السابق انحراف نُسخ).
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await settle(tester);
      for (final label in [
        'اليوم',
        'أمس',
        'آخر ٧ أيام',
        'هذا الشهر',
        'الشهر الماضي',
      ]) {
        expect(find.text(label), findsOneWidget,
            reason: 'زر $label حاضر بأزرار التاريخ الخمسة');
      }
      expect(find.text('هذا العام'), findsNothing,
          reason: 'D-247: لا «هذا العام» بسجل الفواتير');
      expect(find.text('السنة السابقة'), findsNothing,
          reason: 'D-247: «العام السابق» انحراف نُسخ');
      // السطور الصغيرة الفعلية فوق الأزرار — بأسماء الأشهر الدولية
      // الافتراضية (خيار D-231) وبلا سنة قرب الشهرين.
      final now = DateTime.now();
      expect(find.text('${now.day} ${diqqahMonthName(now.month)}'),
          findsOneWidget);
      expect(find.text(diqqahMonthName(now.month)), findsWidgets);
      expect(find.text(diqqahMonthName(now.month == 1 ? 12 : now.month - 1)),
          findsOneWidget);
      final yesterday = now.subtract(const Duration(days: 1));
      expect(find.text('${yesterday.day} ${diqqahMonthName(yesterday.month)}'),
          findsOneWidget,
          reason: 'سطر «أمس» الصغير — يوم أمس واسم شهره');
      // زر عرض رُفع — لا نص «عرض» بالشاشة أصلاً.
      expect(find.text('عرض'), findsNothing,
          reason: 'التطبيق الفوري بلا زر عرض (D-234/3)');
      expect(find.byKey(const ValueKey('filter_sheet_clear')),
          findsOneWidget,
          reason: 'س250/D-273: مسح الفلاتر انتقل إلى قاع ورقة القُمع');
    });

    testWidgets('التطبيق الفوري للاختصار: الحقلان يمتلئان والقائمة تصفّي '
        'والمختار يتلون — والتحرير اليدوي يفرغ التلوين', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // س484 (درس انقلاب السنة + درس تخوم الشهر): «الشهر الماضي» نافذة
      // نسبية بالساعة — فبذرة «الخارج» بشهرين سابقيْن لا تلتقيها أبداً
      // بأي يوم تشغيل (وصك رأس الشهر من الجانبين)، وبذرة «الداخل» بأول
      // الشهر الماضي نفسه — وسنة قبل سنة الساعة تُضاف بجوارها فتغطيهما
      // معاً مهما عبرت حدود السنة.
      final now = DateTime.now();
      await extendFiscalYear(db, year: now.year - 1);
      await seedPurchase(db, iso(DateTime(now.year, now.month - 2, 15)));
      final lastMonthRange =
          diqqahRangeShortcutDates(DiqqahRangePreset.lastMonth);
      await seedPurchase(db, lastMonthRange.$1);

      await tester.pumpWidget(
          MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
      await settle(tester);
      expect(find.byIcon(Icons.more_vert_outlined), findsNWidgets(2),
          reason: 'س245/D-260: بطاقتا الشراء بلا اسم نوع بادئ السطر — '
              'عدّهما بأيقونة (⋯) لكل بطاقة');

      // س250 (D-273): المدى خلف القُمع — فتح الورقة قبل الضغط.
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await settle(tester);
      // الضغط على «الشهر الماضي» يطبق فوراً: يملا الحقلين ويحمل.
      await tester.tap(find.text('الشهر الماضي'));
      await settle(tester);
      // القيمة تُقرأ بالمتحكم — القيمة ليست Textاً والوسم هو النص.
      final fromField = tester.widget<TextField>(
          find.widgetWithText(TextField, 'من (YYYY-MM-DD)'));
      final toField = tester.widget<TextField>(
          find.widgetWithText(TextField, 'إلى (YYYY-MM-DD)'));
      expect(fromField.controller!.text, lastMonthRange.$1,
          reason: 'الحقل «من» امتلأ بحد الشهر الماضي');
      expect(toField.controller!.text, lastMonthRange.$2);
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
          reason: 'فاتورة الشهر الماضي وحدها في المدى (وس245/D-260: '
              'البطاقة بلا اسم النوع)');
      // المختار يتلون: الفاتورة الممتلئة تحمل نصه.
      expect(
          find.descendant(
              of: find.byType(FilledButton),
              matching: find.text('الشهر الماضي')),
          findsOneWidget,
          reason: 'تلوين المحدد (D-234/2)');

      // س250 (D-273): التحرير اليدوي داخل ورقة القُمع — الورقة باقية
      // مفتوحة بعد اختيار الاختصار فالحقلاان أمامهما.
      // التحرير اليدوي يفرغ التلوين بتأخير قصير — والزوج يُفرَّغ معاً
      // (كلاهما أو لا: الناقص انتظار كتابة لا تطبيق).
      expect(find.byKey(const ValueKey('archive_filter_sheet')),
          findsOneWidget,
          reason: 'الورقة باقية بعد اختيار الاختصار (الرقاقة لحظية لا تُغلقها)');
      await tester.enterText(
          find.widgetWithText(TextField, 'من (YYYY-MM-DD)'), '');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.enterText(
          find.widgetWithText(TextField, 'إلى (YYYY-MM-DD)'), '');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(
          find.descendant(
              of: find.byType(FilledButton),
              matching: find.text('الشهر الماضي')),
          findsNothing,
          reason: 'التحرير اليدوي يفرغ التلوين');
      expect(find.byIcon(Icons.more_vert_outlined), findsNWidgets(2),
          reason: 'بلا مدى: القائمة كلها (وس245/D-260: العدّ بأيقونة '
              '(⋯) — البطاقة بلا اسم النوع)');
    });

    testWidgets('البحث بتأخير قصير بلا ضغطة — ثم مسح الفلاتر يرجع '
        'البداية النظيفة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedPurchase(db, iso(DateTime.now()));

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await settle(tester);

      // س250 (D-273): البحث خلف عدسة الشريط العلوي — الفتح يقيّم الحقل.
      await tester.tap(find.byKey(const ValueKey('archive_search_open')));
      await settle(tester);
      // قبل التأخير القصير لا يطبق شيء (القاعدة الزمنية بثوبها الجديد).
      await tester.enterText(
          find.byKey(const ValueKey('archive_search_field')), 'طرف');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget);

      // مسح الفلاتر من البداية النظيفة — بضغطة واحدة بقاع ورقة القُمع
      // (يمسح البحث أيضاً ويغلقها فعقد المسح الموحد يسري على الكل).
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('filter_sheet_clear')));
      await settle(tester);
      final search = tester.widget<TextField>(
          find.byKey(const ValueKey('archive_search_field')));
      expect(search.controller!.text, '',
          reason: 'المسح يفرغ البحث (والديبونس ملغى فلا عودة متأخرة)');
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget);
      // والإغلاق يعيد العنوان — لا شرط تصفية خفي بعده.
      await tester.tap(find.byKey(const ValueKey('archive_search_close')));
      await settle(tester);
      expect(find.byKey(const ValueKey('archive_search_field')), findsNothing);
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget);
    });

    testWidgets('أفعال السجل خلف زر (⋯) بمفاتيحها المستقلة — والافتراضي '
        'نقر البطاقة (D-246 — كان الأزرار الثلاثة ظاهرة فس242)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final id = await seedPurchase(db, iso(DateTime.now()));

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await settle(tester);

      // D-246: الأفعال الثلاثة خلف زر (⋯) لا أعمدة دائمة — بمفاتيحها
      // المستقلة (س234) داخل القائمة.
      expect(find.byKey(ValueKey('invoice_more_$id')), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('invoice_more_$id')));
      await settle(tester);
      expect(find.byKey(ValueKey('invoice_view_$id')), findsOneWidget);
      expect(find.byKey(ValueKey('invoice_print_$id')), findsOneWidget);
      expect(find.byKey(ValueKey('invoice_copy_$id')), findsOneWidget);

      // الافتراضي نقر البطاقة: يفتح التفاصيل — وبند القائمة كذلك.
      await tester.tap(find.byKey(ValueKey('invoice_view_$id')));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(InvoiceDetailScreen), findsOneWidget,
          reason: 'بند «التفاصيل» من (⋯) يفتح التفاصيل');
    });
  });
}
