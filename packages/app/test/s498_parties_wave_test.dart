/// اختبارات س498 (موجة الأطراف الأولى من الجرد التنفيذية — بأمر المالك
/// «تابع التنفيذ إلى البنود المتبقية الـ135»): عملة الطرف القائمة تُحفظ
/// عند التعديل (PR-1 — كان الثابت الأساسية يمسحها بصمت)، والحقول المخفية
/// لا تُحفظ (PR-3 — المورد بلا حد ولا مدة بعد إخفاء صفحتيهما)، وتغيير
/// الحالة بتأكيد وبصوت عند الفشل (PR-4)، والنوع المجهول لا يهدم القائمة
/// ولا يُعاد تسميته كاذباً (PR-7)، وفشل الحفظ صوت مسمّى لا شاشة حمراء
/// (PR-5 — بنيوي).
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/parties_screen.dart';

import 'test_guard.dart';

/// جذر المستودع — عرف س385 ذاته (الاختبارات تعمل من packages/app).
Directory repoRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (File('${dir.path}/worklog.md').existsSync()) return dir;
    dir = dir.parent;
  }
  throw StateError('جذر المستودع غير موجود من ${Directory.current.path}');
}

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// ضخّات محدودة لا pumpAndSettle — عرف الشاشة الموثق (المؤشر الوامض).
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  // ═══════════ PR-1: عملة الطرف تُحفظ عند التعديل ═══════════

  testWidgets('س498/PR-1: تعديل هاتف طرف مستورد بالدولار يحفظ عملته '
      '— لا مسحاً بصمتاً للأساسية', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // عملة الدولار موجودة بسليمة القاعدة (بذر العملات القائم) —
    // نقرأ معرفها لا نضيفها (الإضافة ترمي CurrencyCodeTaken).
    final usdId = (await db.customSelect(
            "SELECT id FROM currencies WHERE code = 'USD'")
        .getSingle())
        .data['id'] as int;
    final partyId = await db.insertParty(
        number: '0001',
        name: 'مستورد الخارج',
        kind: 'customer',
        defaultCurrencyId: usdId,
        creditLimitBaseMinor: 9000000);
    final party = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();

    await tester.pumpWidget(MaterialApp(
        home: PartyEditScreen(db: db, existing: party)));
    await settle(tester);

    // تصحيح الهاتف فقط — أيسر استخدامٍ يومي (علة المراجعة نصاً).
    await tester.enterText(find.widgetWithText(TextFormField, 'الهاتف (اختياري)'),
        '0999888777');
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await settle(tester);

    final after = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();
    expect(after.defaultCurrencyId, usdId,
        reason: 'PR-1: تصحيح هاتفٍ لا يمسح عملة الذمة — الدولار باقٍ '
            'دولاراً');
    expect(after.phone, '0999888777');
    expect(after.creditLimitBaseMinor, 9000000);
  });

  // ═══════════ PR-3: الحقول المخفية لا تُحفظ ═══════════

  testWidgets('س498/PR-3: التحويل إلى مورد يُصفّر الحد والمدة المخفيين '
      '— الحفظ يطابق المرئي', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final partyId = await db.insertParty(
        number: '0002',
        name: 'عميل يتحول',
        kind: 'customer',
        defaultCurrencyId: 1,
        creditLimitBaseMinor: 5000000,
        paymentTermDays: 30);
    final party = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();

    await tester.pumpWidget(MaterialApp(
        home: PartyEditScreen(db: db, existing: party)));
    await settle(tester);

    // تحويل النوع إلى مورد — صفحتا الحد والمدة تخفيان (س315).
    await tester.tap(find.text('مورد'));
    await settle(tester);
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await settle(tester);

    final after = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();
    expect(after.kind, 'supplier');
    expect(after.creditLimitBaseMinor, isNull,
        reason: 'PR-3: الحقل المخفي لا يُحفظ بقيمته القديمة');
    expect(after.paymentTermDays, isNull);
  });

  // ═══════════ PR-4: التأكيد قبل التفعيل والتعطيل ═══════════

  testWidgets('س498/PR-4: التعطيل بتأكيد — الإلغاء لا يمس والتنفيذ '
      'يقلب الحالة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final partyId = await db.insertParty(
        number: '0003',
        name: 'طرف للتأكيد',
        kind: 'customer',
        defaultCurrencyId: 1);
    final party = await (db.select(db.parties)
          ..where((p) => p.id.equals(partyId)))
        .getSingle();

    await tester.pumpWidget(MaterialApp(
        home: PartyEditScreen(db: db, existing: party)));
    await settle(tester);

    // زر التعطيل أسفل النموذج — تمرير إليه أولاً (القائمة الكسولة).
    await tester.scrollUntilVisible(find.text('تعطيل الطرف'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تعطيل الطرف'));
    await settle(tester);
    // الحوار المسمّى — والإلغاء لا يمس الحالة.
    expect(find.text(S.partiesDeactivateConfirm('طرف للتأكيد')),
        findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('party_toggle_cancel')));
    await settle(tester);
    var row = await (db.select(db.parties)..where((p) => p.id.equals(partyId)))
        .getSingle();
    expect(row.isActive, isTrue, reason: 'PR-4: الإلغاء لا يعطّل');

    // والتنفيذ بعد التأكيد يقلبها.
    await tester.tap(find.text('تعطيل الطرف'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('party_toggle_confirm')));
    await settle(tester);
    await settle(tester);
    row = await (db.select(db.parties)..where((p) => p.id.equals(partyId)))
        .getSingle();
    expect(row.isActive, isFalse, reason: 'PR-4: التأكيد ينفّذ');
  });

  // ═══════════ PR-7: النوع المجهول لا يهدم القائمة ═══════════

  testWidgets('س498/PR-7: صفٌّ بنوع مجهول (بيانات شاذة) — القائمة تعمل '
      'واللسان يعرض الخام بلا تسمية كاذبة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.insertParty(
        number: '0004',
        name: 'طرف سليم',
        kind: 'customer',
        defaultCurrencyId: 1);
    // نوع شاذ مباشرة بالجدول — لا طريق قانوني له (حرس المحرك) فهذا
    // عين سيناريو V-5: بيانات قاعدة تالفة.
    await db.customStatement(
        "INSERT INTO parties (number, name, kind, is_active, uuid, "
        'default_currency_id, quick_created) '
        "VALUES ('0009', 'طرف شاذ النوع', 'weird', 1, 'u-0009', 1, 0)");

    await tester.pumpWidget(MaterialApp(home: PartiesScreen(db: db)));
    await settle(tester);
    await settle(tester);

    // الصف الشاذ ظاهر بلا انهيار — ولسانه الخام بلا اختراع تسمية.
    expect(find.text('طرف شاذ النوع (0009)'), findsOneWidget);
    expect(find.textContaining('weird'), findsOneWidget,
        reason: 'PR-7: الخام كما وُجد — لا تسمية كاذبة');
    expect(tester.takeException(), isNull,
        reason: 'PR-7: ArgumentError لم يهدم القائمة');
  });

  testWidgets('س498/PR-7: بطاقة التعديل بالنوع المجهول تعمل وتعيد الخام '
      'كما وُجد عند الحفظ', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.customStatement(
        "INSERT INTO parties (number, name, kind, is_active, uuid, "
        'default_currency_id, quick_created) '
        "VALUES ('0007', 'طرف خام النوع', 'weird2', 1, 'u-0007', 1, 0)");
    final party = (await db.select(db.parties).get()).first;

    await tester.pumpWidget(MaterialApp(
        home: PartyEditScreen(db: db, existing: party)));
    await settle(tester);
    expect(tester.takeException(), isNull,
        reason: 'PR-7: فتح البطاقة لا يرمي بنوع مجهول');

    await tester.enterText(
        find.widgetWithText(TextFormField, 'الهاتف (اختياري)'), '0555');
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await settle(tester);

    final after = (await db.select(db.parties).get()).first;
    expect(after.kind, 'weird2',
        reason: 'PR-7: الحفظ يعيد الخام كما وُجد — لا إعادة تسمية');
    expect(after.phone, '0555');
  });

  // ═══════════ PR-5: فشل الحفظ صوت (بنيوي) ═══════════

  test('س498/PR-5-بنيوي: حفظ الطرف يلتقط الفشل برسالة مسمّاة وتسجيل — '
      'لا رمياً خاماً على الشاشة', () {
    final src = File(
            '${repoRoot().path}/packages/app/lib/parties_screen.dart')
        .readAsStringSync();
    final at = src.indexOf('Future<void> _save() async {');
    expect(at, isNonNegative);
    final next = src.indexOf('Future<void> _', at + 10);
    final body = src.substring(at, next == -1 ? src.length : next);
    expect(body.indexOf('} catch (e) {'), isNonNegative,
        reason: 'PR-5: الالتقاط داخل الحفظ — الاستثناء لا يهوي بالخام');
    expect(body.indexOf('party.save'), greaterThan(0),
        reason: 'PR-5: الفشل مسجَّل بسياقه');
    expect(body.indexOf('partiesActionFailedOf'), greaterThan(0),
        reason: 'PR-5: برسالة مسمّاة لا صمتاً');
  });
}

