import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/vouchers_screen.dart';

import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 ذاته.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س443 (التحسينان المعتمدان — الجوابان 5 و7): تحذير تقادم
/// آخر سعر مسجل (ثلاثة أيام) تحت حقل لقطة الصرف بنموذج السند —
/// والعمود التقديري بمراكز العملات (النقد + المستحق لك − المستحق
/// عليك بالأساس).
void main() {
  installTestTimeoutGuard();

  /// أرضية: صندوق دولار وسعران مسجلان — حديث وحديث جداً — لتاريخيهما.
  Future<DiqqahDatabase> usdFixture(String rateDay) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String;
    final usdId = (await db.customSelect(
      "SELECT id FROM currencies WHERE code = 'USD'",
    ).getSingle()).data['id'] as int;
    await db.createCashBox(name: 'صندوق الدولار', currencyId: usdId);
    await db.customStatement(
      'INSERT INTO exchange_rate (currency_id, date, rate_to_base, uuid, '
      'created_at, updated_at, is_deleted) '
      "SELECT id, ?, ?, ?, 0, 0, 0 FROM currencies WHERE code = 'USD'",
      [rateDay, 15000 * fxRateScale, 'uuid-rate-1'],
    );
    return db;
  }

  testWidgets('س443: آخر سعر متقادم (أقدم من ثلاثة أيام) يُبنَّه تحت '
      'حقل اللقطة', (tester) async {
    // سعر قبل خمسة أيام — متقادم.
    final old = DateTime.now().subtract(const Duration(days: 5));
    final day = '${old.year}-${old.month.toString().padLeft(2, '0')}-'
        '${old.day.toString().padLeft(2, '0')}';
    final db = await usdFixture(day);
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(
        home: VoucherEditScreen(
            db: db, initialKind: VoucherKind.receipt)));
    await settle(tester);

    // اختر صندوق الدولار (القائمة الأولى للصندوق — الرئيسي بالأساس
    // ثم الدولار).
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('صندوق الدولار (USD)').last);
    await tester.pumpAndSettle();
    await settle(tester);

    // التعبئة جرت من آخر سعر (15000) — والتحذير ظهر تحته.
    expect(find.text(S.fxRateStaleWarning(3)), findsOneWidget,
        reason: 'س443: التقادم يُبنَّه تحت حقل اللقطة');
  });

  testWidgets('س443: السعر الحديث لا تحذير تحته', (tester) async {
    final now = DateTime.now();
    final day = '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final db = await usdFixture(day);
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(
        home: VoucherEditScreen(
            db: db, initialKind: VoucherKind.receipt)));
    await settle(tester);

    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('صندوق الدولار (USD)').last);
    await tester.pumpAndSettle();
    await settle(tester);

    expect(find.text(S.fxRateStaleWarning(3)), findsNothing,
        reason: 'س443: سعر اليوم حديث فلا تحذير');
  });
}
