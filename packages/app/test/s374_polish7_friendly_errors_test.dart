import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/drilldown.dart';
import 'package:diqqah_app/dq_log.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// س374 — الموجة المجمّعة دفعة الصقل نقطة 7: نص الخطأ الخام للمستخدم
/// لا يبقى — رسالة ودية برمزها وتسجيل بالسجل.
///
/// العلة المُوثّقة من مراجعة المالك: فشل تحميل الكشف كان يعرض نص
/// الاستثناء خاماً — بلا رمز DQ ولا لسان ودّي (نقض عرف س107 «كل
/// رسالة رفض برمزها») — والخطأ لا يُسجَّل بسجل التشخيص فلا أثر له.
///
/// العلاج المعتمد: (1) الرسالة الودية بمفتاح ثنائي (loadFailedOf —
/// «تعذّر تحميل كذا») يليها رمز الخطأ بلسانه المرئي (dqTag — عرف
/// س107 القائم) — (2) ونص الخطأ الخام يذهب للسجل لا للسان المستخدم
/// (dqLogged يغلّف القراءة فيسجّل برمزه وسياقه ثم يعيد الخطأ للعرض)
/// — والمسارات الخمسة الموثّقة بالمراجعة تُحكم هنا واحداً واحداً.
///
/// القاعدة هنا ترمي قراءتها عامدةً (صنف اختبار يرمي StateError عند
/// التسليح) فالفشل حتمي لا انتظار — والسجل يُقرأ بقارئه القائم
/// (recentErrors يفكّ الختم) فتُفحص الرسالة والسياق حرفاً.
class _ThrowingReadsDb extends DiqqahDatabase {
  _ThrowingReadsDb() : super.inMemory();

  /// اسم القراءة المسلَّحة: 'partyStatement' أو 'accountStatement'
  /// أو 'itemMoves' أو 'invoices' أو 'vouchers'.
  String throwOn = '';

  @override
  Future<PartyStatementReport> partyStatementReport(int partyId) async {
    if (throwOn == 'partyStatement') {
      throw StateError('boom-party-statement');
    }
    return super.partyStatementReport(partyId);
  }

  @override
  Future<AccountStatementReport> accountStatementReport(int accountId) async {
    if (throwOn == 'accountStatement') {
      throw StateError('boom-account-statement');
    }
    return super.accountStatementReport(accountId);
  }

  @override
  Future<List<ItemStockMoveRow>> itemStockMovesReport(int itemId) async {
    if (throwOn == 'itemMoves') {
      throw StateError('boom-item-moves');
    }
    return super.itemStockMovesReport(itemId);
  }

  @override
  Future<List<InvoiceListRow>> invoicesListReport(
      {String? fromText,
      String? toText,
      String? kindStorageValue,
      int? partyId,
      String? receiptFilter,
      String? stateFilter,
      String? sideFilter}) async {
    if (throwOn == 'invoices') {
      throw StateError('boom-invoices');
    }
    return super.invoicesListReport(
        fromText: fromText,
        toText: toText,
        kindStorageValue: kindStorageValue,
        partyId: partyId,
        receiptFilter: receiptFilter,
        stateFilter: stateFilter,
        sideFilter: sideFilter);
  }

  @override
  Future<List<VoucherListRow>> vouchersListReport(
      {String? fromText, String? toText, int? partyId, String? stateFilter}) async {
    if (throwOn == 'vouchers') {
      throw StateError('boom-vouchers');
    }
    return super.vouchersListReport(
        fromText: fromText, toText: toText, partyId: partyId, stateFilter: stateFilter);
  }
}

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

  /// آخر سجل تشخيص — يُقرأ بقارئه القائم (يفكّ الختم).
  Future<Map<String, Object?>> lastError(DiqqahDatabase db) async {
    final rows = await db.recentErrors(limit: 1);
    return rows.first;
  }

  testWidgets('س374-1: كشف حساب الطرف — رسالة ودية برمزها والخام للسجل '
      'لا للسان المستخدم', (tester) async {
    final db = _ThrowingReadsDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    db.throwOn = 'partyStatement';

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PartyStatementBody(
          db: db,
          partyId: partyId,
          partyName: 'عميل الأمل',
        ),
      ),
    ));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining(S.loadFailedOf(S.drillPartyStatementTitle)),
        findsOneWidget,
        reason: 'الرسالة الودية بلسان المستخدم');
    expect(find.textContaining('DQ-0999'), findsOneWidget,
        reason: 'الرمز بلسانه المرئي (عرف س107)');
    expect(find.textContaining('boom'), findsNothing,
        reason: 'الخام للسجل لا للسان المستخدم');
    final logged = await lastError(db);
    expect(logged['code'], 'DQ-0999', reason: 'السجل حمل الرمز');
    expect(logged['context'], 'statement.party', reason: 'والسياق اسم كشفه');
    expect(logged['message'] as String, contains('boom'),
        reason: 'ونص الخطأ الخام بالسجل');
  });

  testWidgets('س374-2: كشف الحساب (دفتر الأستاذ) — رسالة ودية برمزها '
      'وخامٌ للسجل', (tester) async {
    final db = _ThrowingReadsDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final accountId =
        await idOf(db, 'accounts', "code = '311'");
    db.throwOn = 'accountStatement';

    await tester.pumpWidget(MaterialApp(
      home: AccountStatementScreen(db: db, accountId: accountId),
    ));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining(S.loadFailedOf(S.drillStatementTitle)),
        findsOneWidget);
    expect(find.textContaining('DQ-0999'), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
    final logged = await lastError(db);
    expect(logged['code'], 'DQ-0999');
    expect(logged['context'], 'statement.account');
  });

  testWidgets('س374-3: كشف حركة المادة — رسالة ودية برمزها وخامٌ للسجل',
      (tester) async {
    final db = _ThrowingReadsDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final itemId = await idOf(db, 'items', "sku = 'Z-100'");
    db.throwOn = 'itemMoves';

    await tester.pumpWidget(MaterialApp(
      home: ItemStockMovesScreen(
          db: db, itemId: itemId, itemLabel: 'زيت محلي'),
    ));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.textContaining(S.loadFailedOf(S.drillItemMovement)),
        findsOneWidget);
    expect(find.textContaining('DQ-0999'), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
    final logged = await lastError(db);
    expect(logged['context'], 'statement.item_moves');
  });

  testWidgets('س374-4: قائمة فواتير الطرف — رسالة ودية برمزها وخامٌ للسجل',
      (tester) async {
    final db = _ThrowingReadsDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    db.throwOn = 'invoices';

    await tester.pumpWidget(MaterialApp(
      home: PartyInvoicesScreen(
          db: db, partyId: partyId, partyName: 'عميل الأمل'),
    ));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(
        find.textContaining(S.loadFailedOf(S.drillInvoicesOf('عميل الأمل'))),
        findsOneWidget);
    expect(find.textContaining('DQ-0999'), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
    final logged = await lastError(db);
    expect(logged['context'], 'party.invoices');
  });

  testWidgets('س374-5: قائمة سندات الطرف — رسالة ودية برمزها وخامٌ للسجل',
      (tester) async {
    final db = _ThrowingReadsDb();
    addTearDown(db.close);
    await seedKnownCycle(db);
    final partyId = await idOf(db, 'parties', "name = 'عميل الأمل'");
    db.throwOn = 'vouchers';

    await tester.pumpWidget(MaterialApp(
      home: PartyVouchersScreen(
          db: db, partyId: partyId, partyName: 'عميل الأمل'),
    ));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(
        find.textContaining(S.loadFailedOf(S.drillVouchersOf('عميل الأمل'))),
        findsOneWidget);
    expect(find.textContaining('DQ-0999'), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
    final logged = await lastError(db);
    expect(logged['context'], 'party.vouchers');
  });

  test('س374-6: dqLogged يغلّف القراءة — الخير يعود والشر يُسجَّل ثم '
      'يُعاد', () async {
    final db = DiqqahDatabase.inMemory();
    addTearDown(db.close);

    final ok = await dqLogged<int>(db, 'unit.dqLogged', () async => 41);
    expect(ok, 41, reason: 'المسار السليم يمر بلا مساس');
    var errors = await db.recentErrors(limit: 5);
    expect(errors, isEmpty, reason: 'النجاح لا يكتب سجلاً');

    Object? caught;
    try {
      await dqLogged<int>(db, 'unit.dqLogged', () async {
        throw StateError('boom-unit');
      });
    } catch (e) {
      caught = e;
    }
    expect(caught, isStateError, reason: 'الخطأ يُعاد للعرض بعد التسجيل');
    final logged = await lastError(db);
    expect(logged['code'], 'DQ-0999');
    expect(logged['context'], 'unit.dqLogged');
    expect(logged['message'] as String, contains('boom-unit'));
  });
}
