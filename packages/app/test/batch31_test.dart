import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/reports_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات الدفعة 31 (ثامنة م2) — ربط المخزون بالدفتر: بند «مطابقة
/// دفتر المخزون» بشاشته وشارة الثابت (07 §3.1/D-067/F-178).
///
/// الدورة المعروفة (seedKnownCycle): ضخ 5,000.00 فشراء 1,000.00 فبيع
/// 900.00 فقبض 500.00 فعجز 50.00 — المخزون 400.00 قيوداً وحركات معاً.
/// نمط القاعدة `inMemorySyncClose` وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26 الموثق).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  testWidgets('الدفعة 31: قائمة التقارير تحمل بند المطابقة ويفتح شاشته '
      'بشارة الثابت المتطابق وأرقام الدورة المعروفة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // س205 م09: البند بقسم الدفاتر والمطابقة بمنتصف القائمة المعاد
    // تنظيمها — ظاهر دون سحبة (والسحبتان القديمتان لإظهاره بنهاية
    // القائمة قبل التنظيم).
    expect(find.text('مطابقة دفتر المخزون'), findsOneWidget);

    await tester.tap(find.text('مطابقة دفتر المخزون'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // شارة الثابت (F-178) بالأرقام: القيود 400.00 والمخزون 400.00 —
    // والسلسلة الفريدة للبطاقة لا تشترك مع نص الصف («بالقيود»).
    expect(find.textContaining('المطابقة صحيحة'), findsOneWidget);
    expect(find.textContaining('المخزون: 400.00'), findsOneWidget);
    // الصف المطابق بعِلمه — خليته «مطابق ✓» بلسان الثابت لا ميل رقمي،
    // وترويسة عمود «الميل» من الجدول الموحد م07 (س205) باقية بعرفها الجديد.
    expect(find.textContaining('مطابق'), findsWidgets);
    expect(find.text('مطابق ✓'), findsWidgets,
        reason: 'خلايا الصفوف المطابقة بلسان الثابت الكامل لا رقماً');
    expect(find.text('الميل'), findsOneWidget,
        reason: 'م07: ترويسة العمود الرابع بالجدول الموحد');
  });

  testWidgets('الدفعة 31: شاشة المطابقة تقرأ مباشرة من القاعدة وتعرض '
      'الإجماليين أسفل الأفعال بصفوف العرض ذاتها (F-166)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);

    await tester.pumpWidget(MaterialApp(
      home: LedgerReconView(db: db),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // بطاقة الثابت والصفان: زر المشاركة الواحد ظاهر (لا تقرير بلا
    // مشاركة — والمطابقة بلا مدى فلا خطوة نطاق) والإجماليان ببطاقة
    // الشارة لا صفٍّ ثانٍ (الموجة 6 الدفعة 2/ب س302: الزران القديمان
    // دخلا مسار المشاركة بالصيغ الثلاث).
    expect(find.byTooltip('مشاركة'), findsOneWidget,
        reason: 'زر مشاركة واحد لتقرير المطابقة');
    expect(find.text('تصدير CSV'), findsNothing,
        reason: 'CSV خيار صيغة المسار لا زراً مستقلاً (س302)');
    expect(find.text('طباعة / PDF'), findsNothing,
        reason: 'PDF خيار صيغة المسار لا زراً مستقلاً (س302)');
    expect(find.textContaining('إجمالي بالقيود'), findsNothing,
        reason: 'الإجماليان بالشارة نصاً مقحماً لا footer مستقل بالقائمة');
    expect(find.textContaining('المطابقة صحيحة'), findsOneWidget);
  });
}
