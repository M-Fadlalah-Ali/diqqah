import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/roles_screen.dart' show RolesScreen;
import 'package:diqqah_app/warehouses_screen.dart' show WarehousesScreen;
import 'package:diqqah_app/parties_screen.dart' show PartiesScreen;

import 'test_guard.dart';

/// اختبارات س410 (ج-3 — بأمر المالك «انتقل إلى تنفيذ ج-3»): الموجة ج
/// المرحلة الثالثة من كتالوق الصلاحيات بالواجهة:
///
/// - حقل «سقف الاعتماد» بحوار أذونات الدور — يُخزَّن مع الأذون والعلم.
/// - «نطاق من يراه» من قائمة سياق المستودع والطرف — حوار المستخدمين
///   (جلستك مخفاة) والحفظ يكتب النطاق بحدث رقابي.
/// - فهرس الأخطاء بثلاثته الجديدة (DQ-1133/1134/1135).
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  void tallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> until(WidgetTester tester, Finder target,
      {int rounds = 80}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.pump();
      if (target.evaluate().isNotEmpty) return;
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    fail('لم يظهر المنتظر خلال المهلة');
  }

  testWidgets('حقل سقف الاعتماد بحوار الأذونات — يُخزَّن مع الأذون',
      (tester) async {
    tallViewport(tester);
    final db = DiqqahDatabase.inMemorySyncClose(
        passwordUpgradeIterations: 60);
    addTearDown(db.close);
    await tester.pumpWidget(MaterialApp(home: RolesScreen(db: db)));
    await settle(tester);
    await until(tester, find.byTooltip(S.rolesNewTitle));
    await tester.tap(find.byTooltip(S.rolesNewTitle));
    await settle(tester);
    // اسم الدور + وحدة الفواتير + سقف 100,000 صغرى.
    await tester.enterText(find.byType(TextField).first, 'مسقَّف فحص');
    await tester.tap(find.text(S.moduleLabelInvoices).last);
    await settle(tester);
    final field = find.byKey(const ValueKey('role_approval_limit_field'));
    await tester.enterText(field, '100000');
    await settle(tester);
    await tester.tap(find.text(S.rolesCreateAction));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    final stored = (await db.customSelect(
            "SELECT permissions, approval_limit_minor FROM roles "
            "WHERE name = 'مسقَّف فحص'")
        .getSingle());
    expect(stored.data['approval_limit_minor'], 100000,
        reason: 'السقف خُزِّن على صف الدور');
    expect(stored.data['permissions'] as String, contains('invoices'));
  });

  testWidgets('«نطاق من يراه» من قائمة سياق المستودع — الجلسة مخفاة '
      'والحفظ يكتب النطاق', (tester) async {
    tallViewport(tester);
    final db = DiqqahDatabase.inMemorySyncClose(
        passwordUpgradeIterations: 60);
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(null);
    final samiId = await db.createUser(
        name: 'سامي', login: 'sami', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
    final w1 = (await db.customSelect(
            'SELECT id FROM warehouses ORDER BY id LIMIT 1')
        .getSingle())
        .data['id'] as int;

    await tester.pumpWidget(MaterialApp(home: WarehousesScreen(db: db)));
    await settle(tester);
    final row = find.byKey(ValueKey('warehouse_row_$w1'));
    await until(tester, row);
    // قائمة السياق من ضغط مطوّل على صف المستودع (عرف س207).
    await tester.longPress(row);
    await settle(tester);
    await until(tester, find.text(S.scopeUsersTitle));
    await tester.tap(find.text(S.scopeUsersTitle));
    await settle(tester);
    // سامي ظاهر بلا جلستك — وتحديده والحفظ.
    final samiBox = find.byKey(ValueKey('scope_user_$samiId'));
    await until(tester, samiBox);
    expect(find.byKey(ValueKey('scope_user_$managerId')), findsNothing,
        reason: 'جلسة الفاعل مخفاة من القائمة (قاعدة س6 الأولى)');
    await tester.tap(samiBox);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('scope_save')));
    await settle(tester);
    final scope = await db.userWarehouseScope(w1);
    expect(scope, [samiId], reason: 'النطاق كُتب لسامي وحده');
    final audit = await db.customSelect(
        "SELECT action FROM permission_audit_log "
        "WHERE action = 'user_warehouse_scope_set'").get();
    expect(audit, isNotEmpty, reason: 'الحدث الرقابي كُتب');
  });

  testWidgets('«نطاق من يراه» من قائمة سياق الطرف — بعين عرف المستودعات',
      (tester) async {
    tallViewport(tester);
    final db = DiqqahDatabase.inMemorySyncClose(
        passwordUpgradeIterations: 60);
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(null);
    final samiId = await db.createUser(
        name: 'سامي', login: 'sami', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
    final partyId = await db.insertParty(
        number: '0071', name: 'عميل النطاق', kind: 'customer',
        defaultCurrencyId: 1);

    await tester.pumpWidget(MaterialApp(home: PartiesScreen(db: db)));
    await settle(tester);
    final row = find.byKey(ValueKey('party_row_$partyId'));
    await until(tester, row);
    await tester.longPress(row);
    await settle(tester);
    await until(tester, find.text(S.scopeUsersTitle));
    await tester.tap(find.text(S.scopeUsersTitle));
    await settle(tester);
    final samiBox = find.byKey(ValueKey('party_scope_user_$samiId'));
    await until(tester, samiBox);
    await tester.tap(samiBox);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('party_scope_save')));
    await settle(tester);
    final scope = await db.userPartyScope(partyId);
    expect(scope, [samiId], reason: 'نطاق الطرف كُتب');
    final audit = await db.customSelect(
        "SELECT action FROM permission_audit_log "
        "WHERE action = 'user_party_scope_set'").get();
    expect(audit, isNotEmpty);
  });

  test('فهرس الأخطاء بثلاثته الجديدة بلسانهما', () {
    expect(S.dq1133Title, isNotEmpty);
    expect(S.dq1134Title, isNotEmpty);
    expect(S.dq1135Title, isNotEmpty);
  });
}
