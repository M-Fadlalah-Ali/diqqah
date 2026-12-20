import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/drilldown.dart';
import 'package:diqqah_app/invoices_screen.dart' show InvoiceDetailScreen;
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/reports_screen.dart' show InventoryView;

import 'seed_cycle.dart';
import 'test_guard.dart';

/// س375 — الموجة المجمّعة دفعة الصقل نقطة 8: التقارير لا تتجدد بعد
/// التحرير من التفرّع — تجديد القراءة عند العودة (إظهار الواقع F-016).
///
/// العلة المُوثّقة من مراجعة المالك: عدّل بطاقة صنف من التقرير وارجع
/// تجد الأرقام القديمة ثابتة حتى تعيد فتح الشاشة — فالقراءة مرة واحدة
/// لعمر الحالة لا تسمع بالعودة.
///
/// العلاج المعتمد: الورقة تُبلّغ حاضنها عند العودة من أي بلاطة فتحت
/// شاشة فوقها (onEdited) فتجدد الحاضنة قراءتها — والحاضنات الخمس
/// موصولة: تقرير المخزون والحركة والذمم (شاشة التقارير) وجسم حركة
/// المادة وخطوط تفاصيل الفاتورة — وتجديد القراءة عند العودة يشمل
/// كل عودة من التفرّع لا عودة التعديل وحدها (فقد يتغير البيان من
/// درب آخر: ترحيل فاتورة من قائمة طرفه) — عرف الفريق: الأصل الأعمم
/// أصدق، والقراءة فوق التقارير رخيصة لا تكتب.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<int> idOf(DiqqahDatabase db, String table, String where) async =>
      (await db.customSelect('SELECT id FROM $table WHERE $where').getSingle())
          .data['id'] as int;

  /// فاتورة البيع المزروعة — أول فاتورة بيع بالبذرة.
  Future<int> saleInvoiceId(DiqqahDatabase db) async {
    final rows =
        await db.customSelect('SELECT id FROM invoices ORDER BY id').get();
    for (final r in rows) {
      final doc = await db.invoiceById(r.data['id'] as int);
      if (doc != null && InvoiceKind.fromStorage(doc.kind) == InvoiceKind.sale) {
        return doc.id;
      }
    }
    throw StateError('بذرة الدورة بلا فاتورة بيع');
  }

  testWidgets('س375-1: تقرير المخزون يتجدد بعد تعديل بطاقة الصنف من '
      'التفرّع — مثال المراجعة بعينه', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");

    await tester.pumpWidget(MaterialApp(home: InventoryView(db: db)));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('Z-100 زيت محلي'), findsOneWidget,
        reason: 'الصف بلسانه القديم قبل التعديل');

    await tester.tap(find.text('Z-100 زيت محلي'));
    await settle(tester);
    expect(find.text(S.drillItemCardEdit), findsOneWidget);

    await tester.tap(find.text(S.drillItemCardEdit));
    await settle(tester);
    await tester.pumpAndSettle();

    // تعديل اسم الصنف من بطاقة التعديل المفتوحة عبر الورقة.
    await tester.enterText(
        find.byType(TextFormField).at(1), 'زيت محلي معدّل');
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.text('Z-100 زيت محلي معدّل'), findsOneWidget,
        reason: 'التقرير تجدّد عند العودة فأظهر الاسم الجديد (F-016)');
    expect(find.text('Z-100 زيت محلي'), findsNothing,
        reason: 'الاسم القديم لم يبق ثابتاً');
  });

  testWidgets('س375-2: كشف حركة المادة يتجدد بعد تعديل بطاقة الطرف من '
      'سطره', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ItemStockMovesScreen(
            key: UniqueKey(),
            db: db,
            itemId: itemId,
            itemLabel: 'زيت محلي'),
      ),
    ));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('عميل الأمل'), findsWidgets,
        reason: 'الطرف بلسانه القديم في سطر البيع');

    // سطر البيع طرفه عميل الأمل — النقر يفتح ورقة الطرف (س-143).
    await tester.tap(find.textContaining('عميل الأمل').first);
    await settle(tester);
    expect(find.text(S.drillPartyCardEdit), findsOneWidget);

    await tester.tap(find.text(S.drillPartyCardEdit));
    await settle(tester);
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextFormField).at(1), 'عميل الأمل الجديد');
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('عميل الأمل الجديد'), findsOneWidget,
        reason: 'الكشف تجدّد عند العودة فأظهر اسم الطرف الجديد (F-016)');
  });

  testWidgets('س375-3: خطوط تفاصيل الفاتورة تتحدث بعد تعديل بطاقة الصنف '
      'من سطرها', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final saleId = await saleInvoiceId(db);

    await tester.pumpWidget(MaterialApp(
      home: InvoiceDetailScreen(db: db, invoiceId: saleId),
    ));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('زيت محلي'), findsWidgets,
        reason: 'اسم الصنف بلسانه القديم بسطر الفاتورة');

    // سطر الفاتورة من مواضع ورقة الصنف الخمسة (س-144/D-136).
    await tester.tap(find.textContaining('زيت محلي').first);
    await settle(tester);
    expect(find.text(S.drillItemCardEdit), findsOneWidget);

    await tester.tap(find.text(S.drillItemCardEdit));
    await settle(tester);
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byType(TextFormField).at(1), 'زيت محلي معدّل');
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining('زيت محلي معدّل'), findsOneWidget,
        reason: 'الخطوط تجدّدت عند العودة فأظهرت الاسم الجديد (F-016)');
  });
}
