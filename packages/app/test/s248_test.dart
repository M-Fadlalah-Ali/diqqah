import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/invoices_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س248 — قاعدة حواف 12 (D-271): توحيد شكل أزرار الإجراءات
/// من البيضوي (Stadium — الافتراضي لM3) إلى شكل البطاقة (زوايا 12 =
/// س203) بتوجيه المالك التنفيذي وأحكامه الستة — والتنفيذ مركزي
/// بالثيم (app_theme) فلا موضع شاشة يمس، وهنا شاهد الشاشة: راية
/// النوع المخططة (المردود) كانت حادة الزوايا (صفر) خرقاً لقاعدة
/// التوحيد فصُححت بأمر المالك «هذا خرق مباشر لقاعدة التوحيد، لا
/// ملاحظة جانبية».
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخات محدودة (درس س22..س26).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  group('س248 (D-271): راية النوع المخططة بزوايا البطاقات', () {
    testWidgets('راية المردود (مخططة الإطار) بزوايا 12 — لا حادة صفراً',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);

      await tester.pumpWidget(MaterialApp(
          home: InvoiceEditScreen(
              db: db, initialKind: InvoiceKind.saleReturn)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // الراية المخططة هي البطاقة ذات القوس الصريح بإطار — وكل
      // بطاقة قوسها صريح فزواياها 12 كالبطاقات سواء (س248/D-271:
      // كانت حادة صفراً فلا قامتان بصريتان في التطبيق الواحد).
      final outlined = tester
          .widgetList<Card>(find.byType(Card))
          .map((c) => c.shape)
          .whereType<RoundedRectangleBorder>()
          .where((s) => s.side != BorderSide.none)
          .toList();
      expect(outlined, isNotEmpty,
          reason: 'راية النوع المخططة (مردود البيع) ظاهرة بمحررها');
      for (final s in outlined) {
        expect(s.borderRadius, BorderRadius.circular(12),
            reason: 'زوايا الراية 12 كالبطاقات سواء — كانت حادة صفراً');
      }
    });
  });
}
