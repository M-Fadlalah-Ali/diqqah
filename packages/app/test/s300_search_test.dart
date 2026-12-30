// اختبارات س300 (الموجة 6 — الدفعة الأولى): مفاتيح البحث أ و ب
// (D-303) بأرشيف الفواتير — مفتاح أ (الملاحظة) يصيب بيان الفاتورة
// وملاحظات أسطرها، ومفتاح ب (المبلغ) يصيب رقم مجموعها المعروض بلا
// فواصل — وكلتاهما بذات التطبيع العربي القائم (الهمزات والتشكيل
// والأرقام الهندية — D-064/D-297). البحث المطبق لحظة إعادة التحميل
// حصراً بقاعدة س210 القائمة، فالبذرة فاتورة واحدة والقياس بعدّ
// أزرار (⋯) القائمة القائمة (نمط س234 حرفاً).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  group('س300/D-303: مفاتيح البحث أ و ب بأرشيف الفواتير', () {
    /// بذرة شراء واحدة مرحّلة ببيان وملاحظة سطر ومبلغ معلوم:
    /// 10 × 100.00 = 1,000.00 بوحدة صغرى (بطاقة الأرشيف تعرضها).
    /// بتاريخ اليوم حصراً — «اليوم» افتراض سجل الفواتير (D-261/س245)
    /// فبذرة خارج مداه تختفي من القائمة (درس الجولة 618 الموثق).
    Future<int> seedNoteAndAmount(DiqqahDatabase db) async {
      final year = int.parse((await db
              .customSelect('SELECT name FROM fiscal_years')
              .get())
          .single
          .data['name'] as String);
      // اليوم الحرفي بسنة اليوم — السنة المالية المزروعة عند أول فتح هي
      // سنة اليوم نفسها (بذر الدليل) فالتاريخ داخل مدى «اليوم» الافتراضي.
      final now = DateTime.now();
      final date = '$year-${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      final unitId = await db.insertUnit(name: 'قطعة س300');
      final itemId = await db.insertItem(
        sku: 'S-300-NOTE',
        name: 'صنف س300',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 10000,
        salePriceMinor: 20000,
        priceCurrencyId: 1,
      );
      final partyId = await db.insertParty(
        number: '300-1',
        name: 'طرف س300',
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
        narration: 'دفعة الشهر الأولى',
        lines: [
          InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 10,
            unitPriceMinor: 10000,
            note: 'تسليم بباب المخزن',
          ),
        ],
      ));
      await db.postInvoice(id);
      return id;
    }

    /// الكتابة بالبحث ثم عبور الديبونس (س234: نصف ثانية) وتحميل
    /// القائمة — فالقياس على المطبق لا المكتوب.
    Future<void> typeAndWait(WidgetTester tester, String text) async {
      await tester.enterText(
          find.byKey(const ValueKey('archive_search_field')), text);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
    }

    testWidgets('س300-1: مفتاح أ — البحث بكلمة من بيان الفاتورة يصيبها',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedNoteAndAmount(db);

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await settle(tester);
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
          reason: 'قبل البحث: الفاتورة الوحيدة ظاهرة');

      await tester.tap(find.byKey(const ValueKey('archive_search_open')));
      await settle(tester);
      await typeAndWait(tester, 'الشهر الأولى');
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
          reason: 'بيان الفاتورة يحمل الكلمة فتبقى ظاهرة');

      await typeAndWait(tester, 'كلمة ليست بالفاتورة');
      expect(find.byIcon(Icons.more_vert_outlined), findsNothing,
          reason: 'بلا مصاب: حالة الفراغ بلسانها لا بطاقة');
    });

    testWidgets('س300-2: مفتاح أ — البحث بملاحظة السطر يصيب فاتورتها',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedNoteAndAmount(db);

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('archive_search_open')));
      await settle(tester);
      await typeAndWait(tester, 'باب المخزن');
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
          reason: 'ملاحظة السطر جزء من مفاتيح الفاتورة');
    });

    testWidgets('س300-3: مفتاح ب — البحث بالمبلغ أرقاماً يصيب فاتورته',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedNoteAndAmount(db);

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('archive_search_open')));
      await settle(tester);

      // المبلغ المعروض 1,000.00 — فأرقامه بلا فواصل «1000.00» تصيبه.
      await typeAndWait(tester, '1000.00');
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
          reason: 'مفتاح المبلغ: أرقام المجموع تصيب بطاقته');

      // وبالفواصل كما يُعرض حرفاً — كلاهما طريق واحد بعد التنظيف.
      await typeAndWait(tester, '1,000.00');
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
          reason: 'الكتابة بفواصل العرض تُنظَّف قبل المطابقة');

      // ورقم لا يملكه أحد: لا بطاقة.
      await typeAndWait(tester, '999999');
      expect(find.byIcon(Icons.more_vert_outlined), findsNothing,
          reason: 'مبلغ لا تملكه فاتورة: حالة الفراغ بلسانها');
    });

    testWidgets('س300-4: مفتاح ب — الأرقام الهندية توحَّد قبل المطابقة',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedNoteAndAmount(db);

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('archive_search_open')));
      await settle(tester);

      // ١٠٠٠٫٠٠ بالهندية = 1000.00 — توحيد لوحات المفاتيح (D-297).
      await typeAndWait(tester, '١٠٠٠٫٠٠');
      expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
          reason: 'الأرقام الهندية توحَّد لأرقامها قبل المطابقة');
    });
  });
}
