import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/share_flow.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س244 — أوامر المالك الثلاثة فوق حصاد العرض الأول:
/// D-257 (الأيقونات لا النصوص وتوحيد مكان العائلات الأربع بالرئيسية)
/// وD-258 (مسار المشاركة الثنائي: الصيغة PDF/CSV فالوجهة تنزيل/حفظ)
/// وD-253 (الأصل الاختياري بالمردود والبحث بالاسم/المادة بالمنتقي).
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخات محدودة (درس س22..س26)
/// والنصوص الفريدة لا الاشتراكات العائمة (درس س35).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  group('D-258: مسار المشاركة الثنائي', () {
    testWidgets('الخطوة الأولى الصيغة (PDF/CSV/أكسل — D-313) فالثانية '
        'الوجهة (تنزيل/حفظ على الجهاز) — وبلا خطوة نطاق للمستند الواحد',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: IconButton(
                key: const ValueKey('open_share'),
                icon: const Icon(Icons.ios_share),
                onPressed: () => showDiqqahShareFlow(
                  context,
                  db: db,
                  pdfName: 'مستند.pdf',
                  csvName: 'مستند.csv',
                  excelName: 'مستند.xlsx',
                  buildPdf: (scope) async =>
                      Uint8List.fromList(const [1, 2, 3, 4]),
                  buildCsv: (scope, csvSeparator) async => '',
                  buildExcel: (scope) async =>
                      Uint8List.fromList(const [1, 2, 3, 4]),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.byKey(const ValueKey('open_share')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // الخطوة الأولى — صيغة الملف بثلاثتها (أيقونة أولاً D-257 —
      // وD-313: الثلاثة دائماً بكل سطح — والـPDF القائم لا يُحذف).
      expect(find.text('صيغة الملف'), findsOneWidget,
          reason: 'D-258: الخطوة الأولى عنوان صيغة الملف');
      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget,
          reason: 'خيار PDF بالخطوة الأولى');
      expect(find.byKey(const ValueKey('share_format_csv')), findsOneWidget,
          reason: 'خيار CSV بالخطوة الأولى — التصدير صار خطوة المشاركة');
      expect(find.byKey(const ValueKey('share_format_excel')),
          findsOneWidget,
          reason: 'D-313: خيار أكسل بالخطوة الأولى — الثلاثة دائماً');
      expect(find.text('Excel'), findsOneWidget,
          reason: 'D-313: لسان أكسل بذات اسمه العالمي');

      await tester.tap(find.byKey(const ValueKey('share_format_pdf')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // الخطوة الثانية — وجهة المشاركة بخيارَيها (المستند الواحد لا
      // خطوة نطاق له — نطاقه ذاته فلا خيارات كاذبة D-313).
      expect(find.text('نطاق التصدير'), findsNothing,
          reason: 'D-313: بلا scopes لا خطوة نطاق للمستند الواحد');
      expect(find.text('وجهة المشاركة'), findsOneWidget,
          reason: 'D-258: الخطوة الثانية عنوان وجهة المشاركة');
      expect(find.byKey(const ValueKey('share_destination_download')),
          findsOneWidget,
          reason: 'خيار التنزيل بالخطوة الثانية');
      expect(find.byKey(const ValueKey('share_destination_save')),
          findsOneWidget,
          reason: 'خيار الحفظ على الجهاز بالخطوة الثانية');
    });
  });

  group('D-253: الأصل الاختياري بالمردود والبحث بالاسم/المادة', () {
    testWidgets('حقل الأصل بلسانه الاختياري والمنتقي يبحث بالمادة',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(
          home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.saleReturn)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // الأصل اختياري بعد اليوم (نسخ س-05/س-11/F-056).
      expect(find.text('الفاتورة الأصلية (للمردود)'),
          findsOneWidget,
          reason: 'D-253: لسان حقل الأصل اختياري لا إلزامي');

      // المنتقي — البحث يشم الاسم/المادة لا الطرف والرقم حصراً.
      await tester.tap(find.byIcon(Icons.fact_check_outlined));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('بحث بالرقم أو الطرف أو المادة'), findsOneWidget,
          reason: 'D-253: لسان بحث المنتقي يذكر المادة');

      // حقل بحث الورقة حصراً — لا أول حقل بالنموذج تحتها (Overlay
      // بعد الشاشة بترتيب الشجرة فـfirst يقع على غيره).
      final sheetField = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      );
      expect(sheetField, findsOneWidget);

      // بحث بالمادة يظهر أصلها — بطاقة مرشح فاتورة البيع المزروعة بذرتها
      // «زيت محلي» (لسان البطاقة: الفاتورة وتاريخها وطرفها).
      await tester.enterText(sheetField, 'زيت محلي');
      await tester.pump();
      expect(find.textContaining('عميل الأمل'), findsOneWidget,
          reason: 'البحث بالمادة يجد أصل صاحبها');

      // واسم مادة ليست بالأصل يستفرغ القائمة.
      await tester.enterText(sheetField, 'سكر حبوب');
      await tester.pump();
      expect(find.textContaining('لا أصل مطابق'), findsOneWidget,
          reason: 'مادة غائبة لا مرشح لها');
    });
  });

  group('D-257: توحيد مكان العائلات بالرئيسية', () {
    testWidgets('المبيعات فالمشتريات فالطلبات صدر الشبكة بترتيب واحد',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 'test-hash');
      await db.setCurrentUserId(managerId);

      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // ترتيب الظهور بترتيب الشجرة (الأقسام بأبنائها بترتيب س395) —
      // **محدَّث بسند قرار س395 (أ-1 المعدَّلة — نقاط المالك السبع
      // المعتمدة)**: التجميع الخمسي غيّر قرار D-257 القديم «عائلات
      // المستندات الأربع صدر الشبكة معاً» — فالمبيعات والمشتريات
      // (عائلة الفواتير) أول «المالية والمحاسبة»، والطلبات والعروض
      // بقسم «العلاقات والمتابعات» بترتيب كلمته، والمخزون قسم مستقل
      // ثالث — فروح D-257 (المبيعات تليها المشتريات) باقية بعائلة
      // الفواتير، وموضع الطلبات الجديد مقرر بس395.
      final labels = <String>[];
      for (final t in tester.widgetList<Text>(find.byType(Text))) {
        labels.add(t.data ?? '');
      }
      int indexOf(String label) => labels.indexWhere((l) => l == label);
      final sales = indexOf('المبيعات');
      final purchases = indexOf('المشتريات');
      final orders = indexOf('الطلبات');
      final parties = indexOf('الأطراف');
      final items = indexOf('الأصناف');
      expect(sales, greaterThanOrEqualTo(0));
      expect(purchases, greaterThan(sales),
          reason: 'D-257 (روحها بس395): المشتريات تلي المبيعات بعائلة '
              'الفواتير أول المالية والمحاسبة');
      expect(items, greaterThan(purchases),
          reason: 'س395: المخزون والمستودعات بعد المالية والمحاسبة');
      expect(parties, greaterThan(items),
          reason: 'س395: العلاقات والمتابعات بعد المخزون والمستودعات');
      expect(orders, greaterThan(parties),
          reason: 'س395: الطلبات بعد الأطراف بقسم العلاقات والمتابعات '
              'بقرار المالك المعتمد');
    });
  });
}
