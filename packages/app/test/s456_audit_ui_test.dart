import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/audit_screen.dart';

import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س456 (سجل التدقيق — الوحدة السابعة من موجة الوحدات):
/// الشاشة — الفراغ الصادق بقاعدة بلا عمل، ثم عملٌ واحد يظهر بحدثه
/// الأحدث أولاً وحمولته تُفتح بمسه — والفحص الآلي حكمها.
void main() {
  installTestTimeoutGuard();

  testWidgets('س456: الفراغ الصادق ثم الحدث بالعمل يظهر وحمولته تُفتح',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: AuditScreen(db: db)));
    await pumpIsolateHops(tester, hops: 1);

    expect(find.text('لا أحداث مسجلة بعد — السجل يبنى بالعمل.'),
        findsOneWidget,
        reason: 'س456: الفراغ بلسانه الصادق');

    // عمل واحد: استحقاق رواتب — يسجل حدثه.
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle()).data['name'] as String;
    await tester.runAsync(() => db.createRecurringAccrual(
        RecurringAccrualDraft(
          name: 'رواتب فحص الواجهة',
          expenseAccountCode: '541',
          // س484: شهر الاستحقاق لا يقع مستقبلاً بعد اليوم — أول سنة
          // القاعدة حاضر بأي شهر من شهور السنة (درس رأس السنة).
          monthText: '$year-01-01',
          amountMinor: 50000000,
        )));

    // الجذر المكتشف: pumpWidget بنوع الشاشة ذاته يعيد استخدام الحالة
    // ذاتها فلا يُعاد initState ولا تُقرأ القاعدة — فمفتاح جديد يجبر
    // حالة جديدة تعيد القراءة (عرف الفحص — لا اعتماد على إيماءة).
    await tester.pumpWidget(MaterialApp(
        home: AuditScreen(db: db, key: const ValueKey('audit-2'))));
    await pumpIsolateHops(tester, hops: 2);

    // البرهان بالمصدر أولاً: القاعدة تحمل حدث الاستحقاق (شاشة
    // التدقيق تعرض ما بالقاعدة — فبرهان المصدر سابق لبرهان العرض).
    final events =
        await tester.runAsync(() => db.auditEventsOf()) ?? const [];
    expect(events.where((e) => e.entityType == 'recurring_accrual'),
        isNotEmpty,
        reason: 'س456: حدث الاستحقاق مسجل بالسجل الإلحاقي');
    // برهان العرض: بطاقة الحدث حاضرة بالشاشة بأيقونتها.
    expect(find.byIcon(Icons.fact_check_outlined), findsWidgets,
        reason: 'س456: بطاقات الأحداث معروضة');
    // ومسّ أول بطاقة يفتح حمولتها — الفتح زمن حقيقي بهروب
    // runAsync (عرف س219) ثم ضخّات استقرار.
    await tester.tap(find.byIcon(Icons.fact_check_outlined).first);
    await tester.pump();
    await tester.runAsync(() =>
        Future<void>.delayed(const Duration(milliseconds: 300)));
    await settle(tester);
    expect(find.textContaining('رواتب فحص الواجهة'), findsOneWidget,
        reason: 'س456: الحمولة المختومة تُفتح عند المسّ للعرض');
  });
}
