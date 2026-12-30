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
    await settle(tester);

    expect(find.text('لا أحداث مسجلة بعد — السجل يبنى بالعمل.'),
        findsOneWidget,
        reason: 'س456: الفراغ بلسانه الصادق');

    // عمل واحد: استحقاق رواتب — يسجل حدثه.
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle()).data['name'] as String;
    await db.createRecurringAccrual(RecurringAccrualDraft(
      name: 'رواتب فحص الواجهة',
      expenseAccountCode: '541',
      monthText: '$year-12-01',
      amountMinor: 50000000,
    ));

    // إعادة التحميل بإنشاء حالة جديدة (درس الجولات: السحب للتحديث
    // فوق قائمة قصيرة قد لا يبلغ عتبةRefreshIndicator) — فحالة جديدة
    // تعيد التحميل من القاعدة بلا اعتماد على إيماءة.
    await tester.pumpWidget(MaterialApp(home: AuditScreen(db: db)));
    await settle(tester);
    await settle(tester);

    expect(find.text('recurring_accrual — created'), findsOneWidget,
        reason: 'س456: الحدث الأحدث أولاً بكيانه وفعله');
    // مسّه فتفتح حمولته المفتوحة للعرض.
    await tester.tap(find.text('recurring_accrual — created'));
    await settle(tester);
    expect(find.textContaining('رواتب فحص الواجهة'), findsOneWidget,
        reason: 'س456: الحمولة المختومة تُفتح للعرض');
  });
}
