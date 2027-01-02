/// اختبارات س500 (موجة الأطراف الثانية — بأمر المالك «تابع التنفيذ إلى
/// البنود المتبقية الـ135»): قلب النوع بعد وجود مستندات قرارٌ مسمّى
/// بحوارٍ لا بصمت الحفظ (PR-2)، وسقفا طول للهاتف والعنوان برسالة تسمّي
/// حدها (PR-6 — المنطق الصافي مختبرٌ بحزمة المجال)، ومن لا يملك فعل
/// التعديل تفتح بطاقته قراءةً لا تحريراً وزرّ الحفظ والتعطيل غائبان
/// (PR-8 — والزر الرئيسي Filled بأمر D-271)، وسطر مقياس حد الائتمان
/// يحمل عملته (PR-9).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/parties_screen.dart';

/// ضخّات محدودة لا pumpAndSettle — عرف الشاشة الموثق (المؤشر الوامض).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  EditableText.debugDeterministicCursor = true;

  /// أرضية المستند: وحدة وصنف ومستودع بذرها الجدول — لفاتورة تعطّل
  /// قلب النوع بمستندها (PR-2).
  Future<int> seedItem(DiqqahDatabase db) async {
    final unitId = await db.insertUnit(name: 'قطعة');
    final warehouseId = (await db.customSelect(
            'SELECT id FROM warehouses ORDER BY id LIMIT 1')
            .getSingle())
        .data['id'] as int;
    final itemId = await db.insertItem(
        sku: 'S500-1',
        name: 'صنف الموجة',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 1500,
        priceCurrencyId: 1);
    return warehouseId + 0 * itemId; // المعرفان يقرآن عند الحاجة
  }

  testWidgets('س500/PR-2: قلب نوع طرفٍ له فواتير بحوار — الإلغاء لا يمس '
      'والتنفيذ يقلب النوع', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    final warehouseId = await seedItem(db);
    final unitId = (await db.customSelect(
            "SELECT id FROM units WHERE name = 'قطعة'")
        .getSingle())
        .data['id'] as int;
    final itemId = (await db.customSelect(
            "SELECT id FROM items WHERE sku = 'S500-1'")
        .getSingle())
        .data['id'] as int;
    final partyId = await db.insertParty(
        number: '0001',
        name: 'مورد ذو مستندات',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final year = (await db.customSelect(
            'SELECT name FROM fiscal_years')
        .getSingle())
        .data['name'] as String;
    await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-15',
      partyId: partyId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId, unitId: unitId, qtyBase: 2, unitPriceMinor: 1000),
      ],
    ));

    final party = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();
    await tester.pumpWidget(
        MaterialApp(home: PartyEditScreen(db: db, existing: party)));
    await settle(tester);

    await tester.tap(find.text('عميل ومورد معاً'));
    await settle(tester);
    await tester.tap(find.text('حفظ'));
    await settle(tester);

    // الحوار المسمّى يشرح قلب الدلالة — والإلغاء لا يمس النوع.
    expect(find.text(S.partiesKindChangeTitle), findsOneWidget);
    expect(
        find.text(S.partiesKindChangeBody('مورد ذو مستندات')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('party_kind_change_cancel')));
    await settle(tester);
    var row = await (db.select(db.parties)..where((p) => p.id.equals(partyId)))
        .getSingle();
    expect(row.kind, 'supplier', reason: 'PR-2: الإلغاء لا يقلب النوع');

    // والتنفيذ بعد التأكيد يقلبه — بلا مسّ آخر للحقول.
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('party_kind_change_confirm')));
    await settle(tester);
    await settle(tester);
    row = await (db.select(db.parties)..where((p) => p.id.equals(partyId)))
        .getSingle();
    expect(row.kind, 'both', reason: 'PR-2: التأكيد ينفّذ القلب');
  });

  testWidgets('س500/PR-2: طرف بلا مستندات يقلب نوعه حراً بلا حوار',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final partyId = await db.insertParty(
        number: '0002',
        name: 'طرف بلا مستندات',
        kind: 'customer',
        defaultCurrencyId: 1);
    final party = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();

    await tester.pumpWidget(
        MaterialApp(home: PartyEditScreen(db: db, existing: party)));
    await settle(tester);
    await tester.tap(find.text('مورد'));
    await settle(tester);
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await settle(tester);

    expect(find.byKey(const ValueKey('party_kind_change_confirm')),
        findsNothing,
        reason: 'PR-2: بلا مستندات فلا قلب دلالة يسأل عنه');
    final row =
        await (db.select(db.parties)..where((p) => p.id.equals(partyId)))
            .getSingle();
    expect(row.kind, 'supplier', reason: 'PR-2: التصحيح الحر يمر مباشرة');
  });

  testWidgets('س500/PR-6: هاتف فوق سقفه يُرفض برسالة تسمّي الحد — والعنوان '
      'كذلك', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: PartyEditScreen(db: db)));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'الاسم *'), 'طرف الهاتف الطويل');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'الهاتف (اختياري)'),
        '9' * 33);
    await tester.tap(find.text('حفظ'));
    await settle(tester);

    expect(find.text(S.partiesPhoneTooLong(kPartyPhoneMaxLength)),
        findsOneWidget,
        reason: 'PR-6: الرسالة تسمّي الحد وتطلب الاختصار');

    // والعنوان فوق سقفه كذلك — والهاتف يصلح فلا يظهر خطؤه.
    await tester.enterText(
        find.widgetWithText(TextFormField, 'الهاتف (اختياري)'), '0999');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'العنوان (اختياري)'),
        'ش' * 241);
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    expect(find.text(S.partiesAddressTooLong(kPartyAddressMaxLength)),
        findsOneWidget,
        reason: 'PR-6: العنوان بسقفه الهادي لا بما لصق به');
  });

  testWidgets('س500/PR-8: من لا يملك فعل التعديل تفتح بطاقته قراءةً — '
      'الحقول معطلة والحفظ والتعطيل غائبان والعرض باقٍ', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);
    final partyId = await db.insertParty(
        number: '0003',
        name: 'طرف القراءة',
        kind: 'customer',
        defaultCurrencyId: 1);

    // دور يملك الأطراف بفعل الإنشاء حصراً — لا فعل التعديل (§10 س409).
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('دور الاختبار', 'parties,parties.create', 'r-s500', 0, 0, 0)");
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = 'دور الاختبار'")
            .getSingle())
        .data['id'] as int;
    final userId =
        await db.createUser(name: 'مختبر', login: 'tester', passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);

    final party = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();
    await tester.pumpWidget(
        MaterialApp(home: PartyEditScreen(db: db, existing: party)));
    await settle(tester);
    await settle(tester);

    // الحفظ غائب والتعطيل غائب — والعرض (الاسم والرقم) باقٍ مع الوحدة.
    expect(find.text(S.itemsSaveAction), findsNothing,
        reason: 'PR-8: من لا يملك التعديل لا يُعرض له زر الحفظ');
    expect(find.text(S.partiesDisableParty), findsNothing,
        reason: 'PR-8: التعطيل فعل تعديل — غائب لمن لا يملكه');
    expect(find.text('طرف القراءة'), findsOneWidget,
        reason: 'PR-8: العرض يبقى مع الوحدة دائماً (جدول §10)');

    // والحقول معطلة — الهاتف مثالها.
    final phoneField = find.widgetWithText(TextFormField, 'الهاتف (اختياري)');
    expect(tester.widget<TextFormField>(phoneField).enabled, isFalse,
        reason: 'PR-8: القراءة لا تحرير فيها');
  });

  testWidgets('س500/PR-8: صاحب الوحدة كاملة يرى الحفظ زراً رئيسياً '
      'FilledButton (D-271)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final partyId = await db.insertParty(
        number: '0004',
        name: 'طرف الحفظ الرئيسي',
        kind: 'customer',
        defaultCurrencyId: 1);
    final party = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();

    await tester.pumpWidget(
        MaterialApp(home: PartyEditScreen(db: db, existing: party)));
    await settle(tester);

    expect(find.widgetWithText(FilledButton, S.itemsSaveAction),
        findsOneWidget,
        reason: 'PR-8: الفعل الرئيسي Filled — الرئيسي من الأفعال '
            'حاشيةً حواراتِه (D-271)');
    // وسطر المقياس (PR-9) يحمل العملة تحت حقل الحد.
    expect(find.text(S.partiesCreditLimitScaleHint), findsOneWidget,
        reason: 'PR-9: من يكتب 5000 يرى 50.00 ويعلم بأي عملة');
  });
}
