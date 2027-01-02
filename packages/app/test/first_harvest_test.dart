import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/orders_screen.dart';
import 'package:diqqah_app/date_picker.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س242 — قرار المالك الخماسي (D-251..D-255)، حصاد العرض الأول:
/// شرائح التاريخ الست (D-247) وبطاقة الفواتير المزدوجة (D-246) وسطر
/// ملخص الطلبات تجربةً (D-252).
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخات محدودة (درس س22..س26)
/// والنصوص الفريدة لا الاشتراكات العائمة (درس س35).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  group('D-247: نطاقات التاريخ — أمس وآخر ٧ أيام', () {
    test('التواريخ نقيةً: أمس يوماً كاملاً وآخر ٧ أيام شاملة اليوم', () {
      final today = DateTime(2026, 12, 2);
      final yesterday =
          diqqahRangeShortcutDates(DiqqahRangePreset.yesterday, today: today);
      expect(yesterday, ('2026-12-01', '2026-12-01'),
          reason: 'أمس يوماً كاملاً — من أوله إلى آخره');
      final last7 =
          diqqahRangeShortcutDates(DiqqahRangePreset.last7Days, today: today);
      expect(last7, ('2026-11-26', '2026-12-02'),
          reason: 'آخر ٧ أيام شاملة اليوم: ستة إلى الوراء ثم اليوم');
    });

    testWidgets('سجل الفواتير: قائمة القانون الخمسة — لا هذا العام ولا '
        'السنة السابقة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: InvoicesScreen(db: db)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // س250 (D-273): شريط المدى انتقل إلى ورقة القُمع — القُمع يفتحها
      // ثم تُقرأ قائمة القانون الخمسة داخلها.
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      for (final label in ['اليوم', 'أمس', 'آخر ٧ أيام', 'هذا الشهر', 'الشهر الماضي']) {
        expect(find.text(label), findsOneWidget,
            reason: 'اختصار «$label» ظاهر بسجل الفواتير');
      }
      expect(find.text('هذا العام'), findsNothing,
          reason: 'D-247: قائمة السجل لا تحمل «هذا العام»');
      expect(find.text('السنة السابقة'), findsNothing,
          reason: 'D-247: «العام السابق» انحراف نُسخ');
    });
  });

  group('D-246: البطاقة المزدوجة بسجل الفواتير', () {
    testWidgets('سطران: الرقم والتاريخ والمبلغ — وشارة الحالة وزر (⋯) — '
        'والأفعال الثلاثة خلفه', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // س484: رقم البذرة المتوقع (26000001) بسنة 2026 فتجمَّد أولاً.
      await freezeFiscalYear(db);
      await seedKnownCycle(db);

      // س245 (D-261): القائمة الكاملة — بذرة الدورة مؤرخة خارج اليوم
      // فالعقد الصريح null (وس245/D-260 غيّر سطر البطاقة الأول: الرقم
      // وحده بادئه فالتاريخ يظهر معه — لا اسم النوع).
      await tester.pumpWidget(MaterialApp(
          home: InvoicesScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // السطر الأول: الرقم والتاريخ بادئين (عنوان البطاقة) والمبلغ
      // بالطرف المقابل — وshارة الحالة بالسطر الثاني.
      expect(
          find.textContaining('26000001'),
          findsNWidgets(2),
          reason: 'س245/D-260: الرقم وحده بادئ السطر بلا اسم نوع يزاحم التاريخ');
      expect(find.textContaining('فاتورة شراء 26000001'), findsNothing,
          reason: 'س245/D-260: الاسم المركب القديم زال عن السطر الأول');
      expect(find.textContaining('فاتورة بيع 26000001'), findsNothing,
          reason: 'س245/D-260: القاعدة للأنواع كلها توحيداً');
      expect(find.text('مرحّلة'), findsOneWidget,
          reason: 'شارة الحالة للشراء المرحّلة الآجلة');
      // زر (⋯) لكل سجل — والأفعال خلفه لا أعمدة دائمة.
      expect(find.byIcon(Icons.more_vert_outlined), findsNWidgets(2),
          reason: 'زر (⋯) لكل بطاقة من بطاقتي الدورة');
      await tester.tap(find.byIcon(Icons.more_vert_outlined).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget,
          reason: '«التفاصيل» خلف (⋯)');
      expect(find.byIcon(Icons.print_outlined), findsOneWidget,
          reason: '«الطباعة السريعة» خلف (⋯)');
    });
  });

  group('D-252: سطر ملخص الطلبات (التجربة)', () {
    testWidgets('عدد الأصناف والكميات بوحدة كل صنف — لا عدد مفبرك',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final unitRow = await db.customSelect(
          'SELECT id FROM units ORDER BY id LIMIT 1').getSingle();
      final itemRow = await db.customSelect(
          'SELECT id FROM items ORDER BY id LIMIT 1').getSingle();
      final customerRow = await db.customSelect(
          "SELECT id FROM parties WHERE kind = 'customer' "
          'ORDER BY id LIMIT 1').getSingle();
      final warehouseRow = await db.customSelect(
          'SELECT id FROM warehouses ORDER BY id LIMIT 1').getSingle();
      // سطران بصنف واحد ووحدة واحدة (10 + 5) — فالتجميع بقاعدة الوحدة
      // يجمعهما 15 قطعة لا عددين — وس245 (D-261): الأمر بتاريخ اليوم
      // فالافتراض الجديد «اليوم» يلتقطه من أول قائمة بلا تعديل يدوي.
      final now = DateTime.now();
      final todayIso = DateTime(now.year, now.month, now.day)
          .toIso8601String()
          .substring(0, 10);
      await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale,
        partyId: customerRow.data['id'] as int,
        warehouseId: warehouseRow.data['id'] as int,
        orderDate: todayIso,
        lines: [
          OrderLineDraft(
              itemId: itemRow.data['id'] as int,
              unitId: unitRow.data['id'] as int,
              qty: 10,
              qtyBase: 10,
              unitPriceMinor: 1000),
          OrderLineDraft(
              itemId: itemRow.data['id'] as int,
              unitId: unitRow.data['id'] as int,
              qty: 5,
              qtyBase: 5,
              unitPriceMinor: 1000),
        ],
      ));

      await tester.pumpWidget(MaterialApp(home: OrdersScreen(db: db)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.textContaining('2 أصناف · 15 قطعة'), findsOneWidget,
          reason: 'سطر الملخص تجربةً: عدد الأصناف والكميات بالوحدة');
    });
  });
}
