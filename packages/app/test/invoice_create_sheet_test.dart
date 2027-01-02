import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'test_guard.dart';

/// اختبارات س249 (D-272): ورقة إنشاء الفواتير سطور قائمة بنمط الطلبات
/// وعروض الأسعار — بأمر المالك «أريد اعتماد طريقة خيارات الإنشاء
/// الموجودة في الطلبات وعروض الأسعار لتطبق على المبيعات والمشتريات»
/// ثم كلمته «التنفيذ» فاعتُمدت الترشيحات الثلاثة المعروضة عليه:
/// أيقونة السطر بلون عائلة النوع (س186) إشارة دلالية هادئة، وبلا
/// عنوان فرعي (الفارق بين الفاتورة ومردودها بديهي لمحاسب — قوس
/// تقليم النصوص D-270)، والترويسة عادية كترقيمة الطلبات وعروض
/// الأسعار بلا عريض.
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle
/// بعد فتح النموذج (درس س22..س26 الموثق) — وبعد فتح الورقة pumpAndSettle
/// عرف س202 القائم.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  group('س249 (D-272): ورقة إنشاء الفواتير سطور قائمة لا أزرار', () {
    testWidgets('جهة المبيعات سطران بورقة السطور — لا أزرار بالورقة إطلاقاً',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(
              db: db,
              initialSide: InvoiceArchiveSide.sales,
              initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text(S.newInvoice));
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget, reason: 'ورقة الإنشاء مفتوحة');

      // سطور قائمة بنمط الطلبات وعروض الأسعار (D-272).
      final rows =
          find.descendant(of: sheet, matching: find.byType(ListTile));
      expect(rows, findsNWidgets(2),
          reason: 'ورقة الجهة نوعاها حصراً (س202) — سطران الآن لا زران');
      expect(
          find.descendant(
              of: sheet, matching: find.text(InvoiceKind.sale.label)),
          findsOneWidget);
      expect(
          find.descendant(
              of: sheet, matching: find.text(InvoiceKind.saleReturn.label)),
          findsOneWidget);
      expect(
          find.descendant(
              of: sheet, matching: find.text(InvoiceKind.purchase.label)),
          findsNothing,
          reason: 'عزل الجهة باقٍ حرفاً — المبيعات ببيعها ومردودها (س202)');
      expect(
          find.descendant(
              of: sheet, matching: find.text(InvoiceKind.purchaseReturn.label)),
          findsNothing);

      // لا زر بالورقة — لا OutlinedButton (شكلها السابق قبل س249) ولا
      // أخواتها: الورقة قائمة اختيار لا لوحة إجراءات موضعية.
      for (final t in [
        OutlinedButton,
        FilledButton,
        ElevatedButton,
        TextButton
      ]) {
        expect(find.descendant(of: sheet, matching: find.byType(t)),
            findsNothing,
            reason: 'D-272: ورقة الإنشاء سطور لا أزرار — $t');
      }
    });

    testWidgets('أيقونة كل سطر بلون عائلة نوعه (س186) — البيع معبأ '
        'والمردود بلون المخطط ولونان مفترقان', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(
              db: db,
              initialSide: InvoiceArchiveSide.sales,
              initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text(S.newInvoice));
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      final ctx = tester.element(sheet);

      Icon iconOf(InvoiceKind kind) => tester.widget<Icon>(find.descendant(
          of: sheet, matching: find.byIcon(invoiceKindIcon(kind))));
      expect(iconOf(InvoiceKind.sale).color,
          invoiceKindLane(ctx, InvoiceKind.sale).fg,
          reason: 'أيقونة السطر بلون عائلة النوع (س186) — إشارة هادئة');
      expect(iconOf(InvoiceKind.saleReturn).color,
          invoiceKindLane(ctx, InvoiceKind.saleReturn).fg,
          reason: 'ومردود البيع بلون عائلته ذاتها — الزوق المخطط يفترق بالتعبئة '
              'والإطار لا بلون النص والأيقونة (س186)');
    });

    testWidgets('الأرشيف المحايد أربعة أسطر بترتيب القراءة: البيع ثم '
        'الشراء ثم المردودان', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text(S.newInvoice));
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      final titles = tester
          .widgetList<ListTile>(
              find.descendant(of: sheet, matching: find.byType(ListTile)))
          .map((l) => (l.title as Text).data)
          .toList();
      expect(titles, [
        InvoiceKind.sale.label,
        InvoiceKind.purchase.label,
        InvoiceKind.saleReturn.label,
        InvoiceKind.purchaseReturn.label,
      ], reason: 'شبكة 2×2 السابقة بترتيب قراءتها سطراً واحداً — عرف س-163 باقٍ');

      // عائلتان مختلفتان لونان — دلالة س186 باقية بالأيقونة وإن سكن السطر
      final saleIcon = tester.widget<Icon>(find.descendant(
          of: sheet, matching: find.byIcon(invoiceKindIcon(InvoiceKind.sale))));
      final purchaseIcon = tester.widget<Icon>(find.descendant(
          of: sheet,
          matching: find.byIcon(invoiceKindIcon(InvoiceKind.purchase))));
      expect(saleIcon.color, isNot(equals(purchaseIcon.color)),
          reason: 'عائلتا البيع والشراء لونان — الدلالة باقية بالأيقونة (س186)');
    });

    testWidgets('الضغط على السطر يفتح النموذج بنوعه المثبت — عزل الإدخال '
        '(س-163) باقٍ بالسطور', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(
              db: db,
              initialSide: InvoiceArchiveSide.sales,
              initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text(S.newInvoice));
      await tester.pumpAndSettle();
      await tester.tap(find.text(InvoiceKind.sale.label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(InvoiceEditScreen), findsOneWidget,
          reason: 'السطر يؤدي وظيفة الزر ذاته — نموذج بالنوع المثبت');
    });

    testWidgets('ترويسة الورقة عادية بلا عريض — كترقيمة الطلبات وعروض '
        'الأسعار', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(
              db: db,
              initialSide: InvoiceArchiveSide.sales,
              initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text(S.newInvoice));
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      final header = tester.widget<Text>(find.descendant(
          of: sheet,
          matching:
              find.text(S.newInvoiceOfType(InvoiceArchiveSide.sales.laneLabel))));
      expect(header.style?.fontWeight, isNull,
          reason: 'س249/D-272: الترويسة عادية — الورقة سطور هادئة');
    });
  });
}
