import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/drilldown.dart';
import 'package:diqqah_app/invoices_screen.dart' show InvoiceDetailScreen;
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/reports_screen.dart' show ReportsScreen;

import 'seed_cycle.dart';
import 'test_guard.dart';

/// س368 — الموجة المجمّعة، دفعة الأمان نقطة 4 (بأمر المالك «تابع
/// التنفيذ في نقطة الأمان 2 و4»): مصفوفة الأدوار الستة على شبكة
/// التفصيل كاملة — كل دور × كل مدخل (ورقة الصنف، ورقة الطرف، تفاصيل
/// فاتورة) بحكم الجلسة الصريحة، فلا يبقى درب يبلغ محتوى بلا سند.
///
/// أمثلة المراجعة الثلاث محكومة هنا:
/// - البائع من سطر الفاتورة لا يرى بطاقة الصنف (لا وحدة أصناف).
/// - من يبلغ تفاصيل فاتورة بلا وحدة الفواتير لا ينشئ منها مرتجعاً
///   (حارس الجسم — س368).
/// - أمين المستودع لا يرى الميزان (توسيع الباب — س367).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> sessionWithRole(
      DiqqahDatabase db, String roleName, String login) async {
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = '$roleName'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'مختبر $roleName', login: login, passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
  }

  Widget harness(DiqqahDatabase db, int itemId, int partyId) => MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Column(
              children: [
                TextButton(
                  key: const ValueKey('open-item'),
                  onPressed: () =>
                      showItemSheet(ctx, db, itemId, 'زيت محلي'),
                  child: const Text('open-item'),
                ),
                TextButton(
                  key: const ValueKey('open-party'),
                  onPressed: () =>
                      showPartySheet(ctx, db, partyId, 'عميل الأمل'),
                  child: const Text('open-party'),
                ),
              ],
            ),
          ),
        ),
      );

  /// حكم ورقتي الصنف والطرف لكل دور نمطي حسب الجدول المعتمد:
  /// (الصنف مفتوح؟، الطرف مفتوح؟)
  const expected = <String, (bool, bool)>{
    'مدير': (true, true),
    'محاسب': (true, true),
    'أمين مستودع': (true, false),
    'بائع': (false, true),
    'مندوب': (false, true),
    'مستخدم': (false, false),
  };

  for (final entry in expected.entries) {
    testWidgets(
        'س368-مصفوفة: دور «${entry.key}» يفتح ورقة الصنف؟ '
        '${entry.value.$1}', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final itemId = (await db
              .customSelect("SELECT id FROM items WHERE sku = 'Z-100'")
              .getSingle())
          .data['id'] as int;
      await sessionWithRole(db, entry.key, 'it-${entry.key}');

      await tester.pumpWidget(harness(db, itemId, 1));
      await tester.tap(find.byKey(const ValueKey('open-item')));
      await settle(tester);
      if (entry.value.$1) {
        expect(find.text(S.drillItemOf('زيت محلي')), findsOneWidget,
            reason: '${entry.key}: يملك الأصناف فالورقة تفتح');
      } else {
        expect(find.text(S.drillItemCardViewDenied), findsOneWidget,
            reason: '${entry.key}: بلا وحدة الأصناف فمنع برسالة');
      }
    });

    testWidgets(
        'س368-مصفوفة: دور «${entry.key}» يفتح ورقة الطرف؟ '
        '${entry.value.$2}', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      final partyId = (await db
              .customSelect(
                  "SELECT id FROM parties WHERE name = 'عميل الأمل'")
              .getSingle())
          .data['id'] as int;
      await sessionWithRole(db, entry.key, 'pt-${entry.key}');

      await tester.pumpWidget(harness(db, 1, partyId));
      await tester.tap(find.byKey(const ValueKey('open-party')));
      await settle(tester);
      if (entry.value.$2) {
        expect(find.text(S.drillPartyOf('عميل الأمل')), findsOneWidget,
            reason: '${entry.key}: يملك الأطراف فالورقة تفتح');
      } else {
        expect(find.text(S.drillPartyCardViewDenied), findsOneWidget,
            reason: '${entry.key}: بلا وحدة الأطراف فمنع برسالة');
      }
    });
  }

  testWidgets('س368-مصفوفة: أمين المستودع لا يرى الميزان بعد توسيع الباب '
      '(مثال المراجعة الثالث)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await sessionWithRole(db, 'أمين مستودع', 'keeper-mx');

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    expect(find.text(S.trialBalanceTitle), findsNothing,
        reason: 'أمين المستودع بلا بوابة التقارير المالية');
    expect(find.text(S.stockReportTitle), findsOneWidget,
        reason: 'ويبقى على تقارير المخزون');
  });

  testWidgets('س368-مصفوفة: تفاصيل الفاتورة تحرس نفسها — من يبلغها بلا '
      'وحدة الفواتير يرى رسالة المنع لا المحتوى', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final saleId = (await db
            .customSelect(
                "SELECT id FROM invoices WHERE kind = 'sale' LIMIT 1")
            .getSingle())
        .data['id'] as int;
    await sessionWithRole(db, 'أمين مستودع', 'keeper-inv');

    await tester.pumpWidget(MaterialApp(
      home: InvoiceDetailScreen(
          key: UniqueKey(), db: db, invoiceId: saleId),
    ));
    await settle(tester);
    expect(find.text(S.drillTileDenied(S.invoiceDetailsTitle)), findsOneWidget,
        reason: 'المستودع بلا وحدة الفواتير فلا محتوى');
  });
}
