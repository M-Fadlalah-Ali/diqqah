/// اختبارات س488 (بقية موجة النسخ من مراجعة 0.311): «حفظ وترحيل» معاملة
/// واحدة محركياً للفواتير والسندات والتحويل والتسويات والمطابقة (IS-3
/// وVC-2 — الصياغة المؤجلة من الموجة الثانية) — فشل الترحيل لا يترك
/// مسودة يتيمة ولا ازدواجاً بإعادة الضغط، وفوق سقف الاعتماد المسودة
/// تعلق بيد أعلى بعهدها؛ وإفصاح السنة المقفلة بقائمة الدخل والميزانية
/// (RS-5)؛ وتفسير تعذر قراءة الصلاحيات (RS-7).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:drift/drift.dart' show Variable;

import 'package:diqqah_app/reports_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// سنة مقفلة نهائياً: تُبذر دورتها المعروفة أولاً (سنة مفتوحة)
  /// ثم تُقفل فتراتها كلها والسنة فوقها — فالإقفال فوق بيانات حية.
  Future<void> seedThenCloseYear(DiqqahDatabase db) async {
    await freezeFiscalYear(db, year: 2026);
    await seedKnownCycle(db);
    final periodIds = (await db.customSelect(
      'SELECT id FROM periods ORDER BY start_date_text',
    ).get())
        .map((r) => r.data['id'] as int)
        .toList();
    for (final pid in periodIds) {
      await db.closePeriod(pid, draftsConfirmed: true);
    }
    final fyId = (await db.customSelect(
      "SELECT id FROM fiscal_years WHERE name = '2026'",
    ).getSingle()).data['id'] as int;
    await db.fiscalYearClose(fyId);
  }

  // ═════════ IS-3: فاتورة بمعاملة واحدة ═════════

  group('س488/IS-3: «حفظ وترحيل» الفاتورة معاملة واحدة', () {
    test('فشل الترحيل (فترة مقفلة) لا يترك مسودة يتيمة', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedThenCloseYear(db);
      final partyId = (await db.customSelect(
        "SELECT id FROM parties WHERE number = '0001'",
      ).getSingle()).data['id'] as int;
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses WHERE is_active = 1 AND is_deleted = 0 '
        'ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final itemId = (await db.customSelect(
        "SELECT id FROM items WHERE sku = 'Z-100'",
      ).getSingle()).data['id'] as int;
      final unitId = (await db.customSelect(
        "SELECT id FROM units WHERE name = 'قطعة'",
      ).getSingle()).data['id'] as int;

      final draft = InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        partyId: partyId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 1, unitPriceMinor: 15000),
        ],
      );
      try {
        await db.createInvoiceDraftAndPost(draft);
        fail('كان يجب رفض الترحيل داخل فترة مقفلة');
      } catch (e) {
        expect('$e', anyOf(contains('مقفلة'), contains('مقفل')),
            reason: 'رفض الترحيل بلسانه الصادق');
      }
      // جوهر IS-3: لا مسودة يتيمة في القاعدة — المعاملة واحدة.
      final drafts = (await db.customSelect(
        "SELECT COUNT(*) AS c FROM invoices WHERE state = 'draft'",
      ).getSingle()).data['c'] as int;
      expect(drafts, 0,
          reason: 'IS-3: فشل الترحيل يمحو المسودة معه — لا تراكم مسودات '
              'بإعادة الضغط');
    });

    test('فوق سقف الاعتماد: المسودة تعلق بيد أعلى (س410 ج-3 باقٍ)', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
      final ownerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 's:h');
      // البذر بجلسة المالك أولاً (دورة كاملة بكل عائلاتها) — ثم يُرفع
      // المندوب ذو السقف فوقها للمحاولة.
      await db.setCurrentUserId(ownerId);
      await seedKnownCycle(db);
      final roleId = await db.createRole(
          name: 'مندوب بسقف',
          permissions: 'invoices',
          approvalLimitMinor: 1000);
      final repId = await db.createUser(
          name: 'مندوب', login: 'rep', passwordHash: 's:h');
      await db.updateUserRole(repId, roleId);
      await db.setCurrentUserId(repId);

      final partyId = (await db.customSelect(
        "SELECT id FROM parties WHERE number = '0001'",
      ).getSingle()).data['id'] as int;
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses WHERE is_active = 1 AND is_deleted = 0 '
        'ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final itemId = (await db.customSelect(
        "SELECT id FROM items WHERE sku = 'Z-100'",
      ).getSingle()).data['id'] as int;
      final unitId = (await db.customSelect(
        "SELECT id FROM units WHERE name = 'قطعة'",
      ).getSingle()).data['id'] as int;

      final draft = InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        partyId: partyId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 1, unitPriceMinor: 15000),
        ],
      );
      try {
        await db.createInvoiceDraftAndPost(draft);
        fail('كان يجب رفض المجموع فوق سقف الاعتماد');
      } on ApprovalLimitException {
        // عقد س410 (ج-3): فوق السقف المسودة تعلق لاعتماد يد أعلى.
      }
      final drafts = (await db.customSelect(
        "SELECT COUNT(*) AS c FROM invoices WHERE state = 'draft'",
      ).getSingle()).data['c'] as int;
      expect(drafts, 1,
          reason: 'عقد الاعتماد باقٍ حرفاً — لا يبتلعه التراجع الشامل');
    });

    test('النجاح: معرف مرحّلة واحد بلا مسودة', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
      final ownerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 's:h');
      await db.setCurrentUserId(ownerId);

      await seedKnownCycle(db);
      final partyId = (await db.customSelect(
        "SELECT id FROM parties WHERE number = '0001'",
      ).getSingle()).data['id'] as int;
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses WHERE is_active = 1 AND is_deleted = 0 '
        'ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final itemId = (await db.customSelect(
        "SELECT id FROM items WHERE sku = 'Z-100'",
      ).getSingle()).data['id'] as int;
      final unitId = (await db.customSelect(
        "SELECT id FROM units WHERE name = 'قطعة'",
      ).getSingle()).data['id'] as int;
      final id = await db.createInvoiceDraftAndPost(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        partyId: partyId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 1, unitPriceMinor: 15000),
        ],
      ));
      final state = (await db.customSelect(
        'SELECT state FROM invoices WHERE id = ?',
        variables: [Variable.withInt(id)],
      ).getSingle()).data['state'] as String;
      expect(state, 'posted');
      final drafts = (await db.customSelect(
        "SELECT COUNT(*) AS c FROM invoices WHERE state = 'draft'",
      ).getSingle()).data['c'] as int;
      expect(drafts, 0);
    });
  });

  // ═════════ VC-2: السند والتحويل بمعاملة واحدة ═════════

  group('س488/VC-2: «حفظ وترحيل» بمعاملة واحدة في السندات وعائلتها', () {
    test('السند: فشل الترحيل (فترة مقفلة) لا يترك مسودة', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedThenCloseYear(db);
      final partyId = (await db.customSelect(
        "SELECT id FROM parties WHERE number = '0001'",
      ).getSingle()).data['id'] as int;
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

      try {
        await db.createVoucherDraftAndPost(VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: '2026-03-15',
          partyId: partyId,
          cashBoxId: boxId,
          amountDocMinor: 5000,
        ));
        fail('كان يجب رفض الترحيل داخل فترة مقفلة');
      } catch (e) {
        expect('$e', anyOf(contains('مقفلة'), contains('مقفل')));
      }
      final drafts = (await db.customSelect(
        "SELECT COUNT(*) AS c FROM vouchers WHERE state = 'draft'",
      ).getSingle()).data['c'] as int;
      expect(drafts, 0, reason: 'VC-2: لا يتيمة للسند كالفاتورة سواء');
    });

    test('التحويل: رصيد مصدر صفر — الرفض لا يترك مسودة', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
      await seedKnownCycle(db);
      final boxes = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 2',
      ).get())
          .map((r) => r.data['id'] as int)
          .toList();
      // صندوق جديد فارغ رصيده صفر — الترحيل يرفض السحب منه.
      final emptyBoxId = await db.createCashBox(
          name: 'صندوق فارغ للفحص', currencyId: 1);
      final filledBox = boxes.first;
      try {
        await db.createCashTransferDraftAndPost(CashTransferDraft(
          dateText: '2026-03-15',
          fromBoxId: emptyBoxId,
          toBoxId: filledBox,
          amountDocMinor: 1000,
        ));
        fail('كان يجب رفض التحويل من صندوق فارغ');
      } catch (e) {
        expect('$e', isNotEmpty);
      }
      final n = (await db.customSelect(
        'SELECT COUNT(*) AS c FROM box_transfers',
      ).getSingle()).data['c'] as int;
      expect(n, 0, reason: 'VC-2: لا مسودة تحويل يتيمة');
    });
  });

  // ═════════ RS-5: إفصاح السنة المقفلة ═════════

  group('س488/RS-5: قوائم مالية بسنة مقفلة — إفصاح لا صمت أصفار', () {
    testWidgets('قائمة الدخل بمدى سنة مقفلة: الإفصاح ظاهر', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedThenCloseYear(db);

      await tester.pumpWidget(
          MaterialApp(home: IncomeStatementView(db: db)));
      // البذرة الموحدة (س488/RS-7) تقرأ أقدم وثيقة ثم تُعيد التحميل —
      // نوافذ الاستطلاع حتى يستقر التقرير.
      for (var i = 0; i < 20; i++) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
      // المدى الافتراضي سنة اليوم (2027) لا يمس السنة المقفلة — فاكتب
      // مدى يضمها (عين سيناريو المراجعة: اختيار مدى يضم آخر يوم سنة
      // مقفلة).
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '2026-01-01');
      await tester.enterText(fields.at(1), '2026-12-31');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('سنة مقفلة في هذا المدى'), findsOneWidget,
          reason: 'RS-5: مدى يضم سنة مقفلة — الإفصاح لا صمت أصفار');
    });

    testWidgets('الميزانية بـ«كما في» داخل سنة مقفلة: الإفصاح', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedThenCloseYear(db);

      await tester.pumpWidget(MaterialApp(home: BalanceSheetView(db: db)));
      await settle(tester);
      // «كما في» اليوم (2027) ليس بسنة مقفلة — فاكتب تاريخاً داخلها.
      final asOf = find.byType(TextField).first;
      await tester.enterText(asOf, '2026-06-30');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('سنة مقفلة في هذا المدى'), findsOneWidget,
          reason: 'RS-5: رصيد سنة مقفلة محسوم — الإفصاح لا صمت');
    });
  });

  // ═════════ RS-7: تفسير تعذر الصلاحيات ═════════

  testWidgets('س488/RS-7: تعذر قراءة الصلاحيات — سطر تفسير لا صمت',
      (tester) async {
    // sessionPermissions بعهده لا يرمي أبداً (يعيد null بلا جلسة — عرف
    // س332) ففشل القراءة الحقيقي لا يصنعه إلا رام — القاعدة المعزولة
    // فوقتها لترمي بموضع القراءة وحده (الفشل المغلق يبقى مغلقاً بلا
    // كشف — لكن بتفسير معلن لا صمت).
    final db = _FailingPermsDb();
    addTearDown(db.close);
    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    // قراءة فاشلة حقيقية تحتاج نوافذ الاستطلاع حتى يكتمل الرفض.
    for (var i = 0; i < 20; i++) {
      await tester.pump();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    await settle(tester);
    expect(find.textContaining('تعذّرت قراءة صلاحيات الجلسة'), findsOneWidget,
        reason: 'RS-7: الفشل المغلق باقٍ لكن بتفسير معلن');
    expect(find.textContaining('قائمة الدخل'), findsNothing,
        reason: 'الفشل المغلق: لا كشف قبل صلاحية');
  });
}

/// قاعدة اختبار: قراءة الصلاحيات ترمي بموضعها حصراً — سائر الشاشة سليم.
class _FailingPermsDb extends DiqqahDatabase {
  _FailingPermsDb()
      : super.inMemory(passwordUpgradeIterations: PasswordHasher.legacyIterations);

  @override
  Future<RolePermissions?> sessionPermissions() async {
    throw StateError('محاكاة فشل قراءة الصلاحيات');
  }
}
