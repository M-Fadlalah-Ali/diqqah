// اختبارات س302 (الموجة 6 — الدفعة الثانية/ب: أسطح التقارير بصيغها
// الثلاث ونطاقاتها — D-311/D-313): طباعة التقارير (D-016) وتصديرها
// CSV (F-166) دخلا مسار المشاركة الموحد بأيقونة واحدة (D-257) —
// الصيغ الثلاث دائماً (PDF القائم لا يُحذف وCSV وأكسل) فوجهة
// التنزيل/الحفظ — وخطوة النطاق بصدقها لكل تقرير:
//   - التقرير بلا مدى ولا فلتر (الميزان والمطابقة والصناديق ومراكز
//     العملات والمخزون): مستندٌ واحد نطاقُه ذاته فلا خطوة نطاق
//     (لا خيارات كاذبة — عرف المستند الواحد بس301).
//   - التقرير ذو المدى/الفلتر (اليومية والدخل والميزانية والحركة
//     والذمم والأعمار): خطوة باثنتيهما الصادقتين — (ج) كل السجلات
//     من البداية الأوسع أولاً ف(ب) نتيجة الفلاتر والمدى الحالية —
//     وأما (أ) «المعروض حالياً» فجداول التقارير (م07) تعرض نتيجتها
//     كاملة بلا تدريج (كقائمة الأرشيف بس301) فهي عين (ب) — فسقطت
//     عن التقارير بصدق لا صمتاً (الخيارات الكاذبة محظورة).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/reports_screen.dart';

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

  // س206: الوصول بالتمرير لا الافتراض (درس D-098) — تنظيم م09 أطال
  // قائمة التقارير فما بعد الطيّة غائب عن شجرة العناصر.
  Future<void> _scrollToText(WidgetTester tester, String text) async {
    for (var i = 0; i < 14 && find.text(text).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pump();
    }
    final f = find.text(text);
    if (f.evaluate().isNotEmpty) {
      await tester.ensureVisible(f.last);
      await tester.pump();
    }
  }

  group('س302/D-313: أسطح التقارير بمسار المشاركة — الصيغ الثلاث', () {
    testWidgets('التقرير بلا مدى (ميزان المراجعة): الصيغ الثلاث فوجهة '
        'المشاركة مباشرة — بلا خطوة نطاق (نطاقه ذاته)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('ميزان المراجعة'));
      await settle(tester);

      // زر المشاركة الواحد (الزران القديمان دخلا المسار).
      await tester.tap(find.byTooltip('مشاركة'));
      await settle(tester);

      // الخطوة الأولى — الصيغ الثلاثة دائماً (D-313).
      expect(find.byKey(const ValueKey('share_format_pdf')), findsOneWidget,
          reason: 'PDF القائم باقٍ لا يُحذف');
      expect(find.byKey(const ValueKey('share_format_csv')), findsOneWidget,
          reason: 'CSV القائم باقٍ');
      expect(find.byKey(const ValueKey('share_format_excel')),
          findsOneWidget,
          reason: 'D-313: أكسل خيار ثالث دائم بأسطح التقارير');

      await tester.tap(find.byKey(const ValueKey('share_format_csv')));
      await settle(tester);

      // الميزان بلا مدى ولا فلتر — مستندٌ واحد فلا خطوة نطاق (لا
      // خيارات كاذبة على ما لا نطاق فيه) فالوجهة مباشرة.
      expect(find.text('نطاق التصدير'), findsNothing,
          reason: 'التقرير بلا مدى فلا خطوة نطاق');
      expect(find.text('وجهة المشاركة'), findsOneWidget,
          reason: 'الوجهة آخر الخطوات مباشرة');
    });

    testWidgets('التقرير ذو المدى (دفتر اليومية): الصيغ الثلاث فالنطاق '
        'باثنتيهما الصادقتين — الأوسع أولاً وبلا «المعروض حالياً»',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await _scrollToText(tester, 'دفتر اليومية');
      await tester.tap(find.text('دفتر اليومية'));
      await settle(tester);

      // زر المشاركة الواحد داخل بطاقة المجاميع.
      await tester.tap(find.byTooltip('مشاركة'));
      await settle(tester);
      expect(find.byKey(const ValueKey('share_format_excel')),
          findsOneWidget,
          reason: 'أكسل متاح بدفتر اليومية — الثلاثة دائماً');

      await tester.tap(find.byKey(const ValueKey('share_format_excel')));
      await settle(tester);

      // الخطوة الثانية — النطاق باثنتيهما الصادقتين (ج ثم ب) — وأما
      // (أ) «المعروض حالياً» فجداول التقارير تعرض نتيجتها كاملة فهي
      // عين (ب) — فسقطت بصدق (الخيارات الكاذبة محظورة).
      expect(find.text('نطاق التصدير'), findsOneWidget,
          reason: 'التقرير ذو المدى له خطوة نطاق');
      expect(find.byKey(const ValueKey('share_scope_allRecords')),
          findsOneWidget,
          reason: 'ج: كل السجلات من البداية — الأوسع');
      expect(find.byKey(const ValueKey('share_scope_filtered')),
          findsOneWidget,
          reason: 'ب: نتيجة الفلاتر والمدى كاملة');
      expect(find.byKey(const ValueKey('share_scope_displayed')),
          findsNothing,
          reason: 'جداول التقارير بلا تدريج فالمعروض عين الفلاتر — '
              'خيار كاذب محظور');
      // الأوسع أولاً — بلاطة ج قبل بلاطة ب.
      final allY = tester
          .getTopLeft(find.byKey(const ValueKey('share_scope_allRecords')))
          .dy;
      final filteredY = tester
          .getTopLeft(find.byKey(const ValueKey('share_scope_filtered')))
          .dy;
      expect(allY < filteredY, isTrue, reason: 'الأوسع أول البلاطات');

      await tester
          .tap(find.byKey(const ValueKey('share_scope_allRecords')));
      await settle(tester);

      // الخطوة الأخيرة — وجهة المشاركة بخيارَيها.
      expect(find.text('وجهة المشاركة'), findsOneWidget);
      expect(find.byKey(const ValueKey('share_destination_download')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('share_destination_save')),
          findsOneWidget);
    });

    testWidgets('التقرير ذي الفلتر (الذمم المدينة والدائنة): خطوة النطاق '
        'باثنتيهما — (ج) الكل بلا فلتر النوع ف(ب) الفلتر الجاري',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await _scrollToText(tester, 'الذمم المدينة والدائنة');
      await tester.tap(find.text('الذمم المدينة والدائنة'));
      await settle(tester);

      await tester.tap(find.byTooltip('مشاركة'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('share_format_pdf')));
      await settle(tester);

      expect(find.byKey(const ValueKey('share_scope_allRecords')),
          findsOneWidget,
          reason: 'ج: كل السجلات — الكل بلا فلتر النوع');
      expect(find.byKey(const ValueKey('share_scope_filtered')),
          findsOneWidget,
          reason: 'ب: نتيجة فلتر النوع الجاري');
      expect(find.byKey(const ValueKey('share_scope_displayed')),
          findsNothing,
          reason: 'المعروض عين الفلاتر بالجداول الكاملة — محظور الكذب');
    });
  });
}
