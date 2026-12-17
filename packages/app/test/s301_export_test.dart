// اختبارات س301 (الموجة 6 — الدفعة الثانية أ: التصدير بصيغه الثلاث
// ونطاقاته الثلاثة — D-311/D-313 بكلمتي المالك «التصدير كلاهما»
// و«الخيارات الثلاثة pdf و csv واكسل»): مسار المشاركة بخطواته —
// الصيغة بثلاثتها دائماً (PDF القائم لا يُحذف) فالنطاق بثلاثته
// للأرشيف (الأوسع أولاً بطلب المالك «أريد النطاق الأوسع من البداية»)
// فالوجهة بخيارَيها — والأسطح ذات المستند الواحد بلا خطوة نطاق
// (نطاقها ذاتها — لا خيارات كاذبة).
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/share_flow.dart';

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  group('س301/D-313: مرشحا الصيغ والنطاقات بمسار المشاركة', () {
    testWidgets('خطوة الصيغة بثلاثتها فخطوة النطاق بثلاثتها (الأوسع '
        'أولاً) فالوجهة', (tester) async {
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
                  pdfName: 'سجل.pdf',
                  csvName: 'سجل.csv',
                  excelName: 'سجل.xlsx',
                  scopes: DiqqahShareScope.values,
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
      await settle(tester);

      // الخطوة الأولى — الصيغ الثلاثة (D-313: الثلاثة دائماً بكل سطح).
      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget,
          reason: 'PDF القائم باقٍ لا يُحذف');
      expect(find.byKey(const ValueKey('share_format_csv')), findsOneWidget,
          reason: 'CSV القائم باقٍ');
      expect(find.byKey(const ValueKey('share_format_excel')),
          findsOneWidget,
          reason: 'D-313: أكسل خيار ثالث دائم');

      // أكسل يفتح خطوة النطاق (الأسطح ذات المجموعة).
      await tester.tap(find.byKey(const ValueKey('share_format_excel')));
      await settle(tester);

      // الخطوة الثانية — النطاقات الثلاثة بترتيب الأوسع أولاً (بطلب
      // المالك «أريد النطاق الأوسع من البداية» الأوسط الافتراضي).
      expect(find.text('نطاق التصدير'), findsOneWidget,
          reason: 'D-313: خطوة النطاق بعنوانها');
      expect(find.byKey(const ValueKey('share_scope_allRecords')),
          findsOneWidget,
          reason: 'ج: كل السجلات من البداية — الأوسع');
      expect(find.byKey(const ValueKey('share_scope_filtered')),
          findsOneWidget,
          reason: 'ب: نتيجة الفلاتر والمدى كاملة');
      expect(find.byKey(const ValueKey('share_scope_displayed')),
          findsOneWidget,
          reason: 'أ: المعروض حالياً القائم حرفاً');
      // الأوسع أولاً — بلاطة ج قبل بلاطة ب وبلاطة أ بترتيب الشجرة.
      final allY = tester
          .getTopLeft(find.byKey(const ValueKey('share_scope_allRecords')))
          .dy;
      final filteredY = tester
          .getTopLeft(find.byKey(const ValueKey('share_scope_filtered')))
          .dy;
      final displayedY = tester
          .getTopLeft(find.byKey(const ValueKey('share_scope_displayed')))
          .dy;
      expect(allY < filteredY, isTrue, reason: 'الأوسع أول البلاطات');
      expect(filteredY < displayedY, isTrue,
          reason: 'ثم نتيجة الفلاتر ثم المعروض — ترتيب القرار حرفاً');

      await tester
          .tap(find.byKey(const ValueKey('share_scope_allRecords')));
      await settle(tester);

      // الخطوة الثالثة — وجهة المشاركة بخيارَيها.
      expect(find.text('وجهة المشاركة'), findsOneWidget,
          reason: 'D-258: وجهة المشاركة آخر الخطوات');
      expect(find.byKey(const ValueKey('share_destination_download')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('share_destination_save')),
          findsOneWidget);
    });

    testWidgets('أرشيف الفواتير: أيقونة المشاركة تفتح الخطوات الثلاث '
        'ونطاقاتها الثلاثة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // بذر فاتورة شراء مرحّلة بتاريخ اليوم (مدى «اليوم» الافتراضي —
      // درس الجولة 618 الموثق: بذرة خارج المدى تختفي من القائمة).
      final year = int.parse((await db
              .customSelect('SELECT name FROM fiscal_years')
              .get())
          .single
          .data['name'] as String);
      final now = DateTime.now();
      final date = '$year-${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      final unitId = await db.insertUnit(name: 'قطعة س301');
      final itemId = await db.insertItem(
        sku: 'S-301-EXPORT',
        name: 'صنف س301',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 10000,
        salePriceMinor: 20000,
        priceCurrencyId: 1,
      );
      final partyId = await db.insertParty(
        number: '301-1',
        name: 'طرف س301',
        kind: 'supplier',
        defaultCurrencyId: 1,
      );
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: date,
        partyId: partyId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 5, unitPriceMinor: 10000),
        ],
      ));
      await db.postInvoice(id);

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await settle(tester);

      // أيقونة مشاركة الأرشيف بالشريط العلوي — الصيغ الثلاثة فالنطاقات.
      await tester.tap(find.byIcon(Icons.ios_share));
      await settle(tester);
      expect(find.byKey(const ValueKey('share_format_excel')),
          findsOneWidget,
          reason: 'أكسل متاح بأرشيف الفواتير — الثلاثة دائماً');
      await tester.tap(find.byKey(const ValueKey('share_format_csv')));
      await settle(tester);
      expect(find.byKey(const ValueKey('share_scope_allRecords')),
          findsOneWidget,
          reason: 'مرشح النطاقات بأرشيف الفواتير — الأوسع أولاً');
      expect(find.byKey(const ValueKey('share_scope_displayed')),
          findsOneWidget,
          reason: 'والمعروض حالياً القائم خياراً');
    });
  });
}
