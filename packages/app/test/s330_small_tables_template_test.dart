import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Variable;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/assembly_screen.dart';
import 'package:diqqah_app/desktop_shell.dart';
import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/ledger_screen.dart';
import 'package:diqqah_app/parties_screen.dart';
import 'package:diqqah_app/statement_views.dart';
import 'package:diqqah_app/unit_groups_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'test_guard.dart';

/// اختبارات س330 — الدفعة الرابعة من مسار التجربة الموحد (بكلمة المالك
/// «تابع إلى الدفعة 4» 2026-12-15 وقوله بكشف الصندوق والمستودع
/// «يمكن إفراده بدفعة لاحقة» وبالخيارين أعلى البطاقة «لا داعي لإعداد
/// خاص بالافتراضية — الكلفة نقرة» و«نعم أبقه كما هو»):
///
/// **الجداول الصغيرة تلتحق بالشل بما لها قائم — بلا اختراع**: دليل
/// الحسابات (نقر الحساب الورقي يفتح كشفه باللوحة — الكشف القائم بعينه)
/// ومجموعات التعبئة (بطاقة التعديل القائمة بلوحة الشل بنمط س329:
/// الاختيار والإنشاء والحفظ باللوحة وكل تركيب بمفتاح جديد) — أما
/// الصناديق والمستودعات فكشفا بدفعة لاحقة بكلمته (لا بطاقة قائمة
/// اليوم فلا لوحة إلا باختراع) والعملات والأدوار والمستخدمون والفترات
/// فإدارتها حوارات لا بطاقات فيها أصلاً فتبقى بحواراتها.
///
/// **الخياران أعلى البطاقة** (تصوره المعتمد): بطاقة الطرف تفتح
/// بوضعها ثم «كشف الحساب» نقرة تُبدّل وجه اللوحة للكشف القائم —
/// وبطاقة الصنف كذلك ب«حركة الصنف» — والافتراضي البطاقة بلا إعداد
/// (بكلمته)، وتبديل الوجه لا يفقد مسودة التحرير شيئاً.
///
/// **«آخر التجميعات» ناقرة** (موافقته السابقة): نافذة تفاصيل بنمط
/// أخواتها (عنوان بالرقم فسطر تعريف فأسطر وزر إغلاق) بقارئ الأسطر
/// القائم — بلا جلب جديد ولا حساب.
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26) — وعرف س209 لقياس العرض الواسع (1600×1000 بدقة 1).

/// العرض الواسع — عرف س209 (دقة 1.0 وقياس فيزيائي 1600×1000 فوق الحد).
void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// عدّاد الدفعات — دليل «اللوحة لا الشاشة المنبثقة».
class _PushRecorder extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushes++;
}

/// ضخّات محدودة لا pumpAndSettle (درس س22..س26).
Future<void> _pumpSteady(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

/// طرفان مختلفا الاسم — بذرة س329 القائمة حرفاً.
Future<List<int>> _seedTwoParties(DiqqahDatabase db) async {
  final a = await db.insertParty(
    number: '0001',
    name: 'أحمد الحلبي',
    kind: 'customer',
    defaultCurrencyId: 1,
  );
  final b = await db.insertParty(
    number: '0002',
    name: 'برد علاء الدين',
    kind: 'supplier',
    defaultCurrencyId: 1,
  );
  return [a, b];
}

/// صنفان مختلفا الاسم — بذرة س329 القائمة حرفاً.
Future<List<int>> _seedTwoItems(DiqqahDatabase db) async {
  final unitId = await db.insertUnit(name: 'قطعة');
  final a = await db.insertItem(
    sku: '100',
    name: 'زيت محلي',
    kind: 'good',
    baseUnitId: unitId,
    purchasePriceMinor: 0,
    salePriceMinor: 0,
    priceCurrencyId: 1,
  );
  final b = await db.insertItem(
    sku: '200',
    name: 'سكر ناعم',
    kind: 'good',
    baseUnitId: unitId,
    purchasePriceMinor: 0,
    salePriceMinor: 0,
    priceCurrencyId: 1,
  );
  return [a, b];
}

/// قيمة خانة بالبطاقة — قراءة متحكم لا نص ظاهر فيفيقي التوقع.
String _fieldValue(WidgetTester tester, int index) {
  final field =
      tester.widget<TextFormField>(find.byType(TextFormField).at(index));
  return field.controller!.text;
}

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // ═════════════ دليل الحسابات ═════════════

  testWidgets('س330-1: فوق الحد يسكن دليل الحسابات شلَّ العمودين — نقر '
      'الحساب الورقي يفتح كشفه باللوحة لا بشاشة منبثقة وبلا رجوع',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final accounts = await db.allLedgerAccounts();
    final leaf = accounts.firstWhere((a) => a.isLeaf && a.isActive);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: LedgerScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'الدليل أول جدولَي الدفعة الرابعة التحاقاً بالشل');
    expect(find.text(S.desktopShellPickAccount), findsOneWidget,
        reason: 'بديل الفراغ بلسانه قبل أول اختيار — لا نص مضمن');
    expect(find.byType(AccountStatementPage), findsNothing);
    recorder.pushes = 0;

    await tester.ensureVisible(find.byKey(ValueKey('ledger_row_${leaf.id}')));
    await tester.tap(find.byKey(ValueKey('ledger_row_${leaf.id}')));
    await _pumpSteady(tester);

    expect(find.byType(AccountStatementPage), findsOneWidget,
        reason: 'كشف الحساب القائم مضمّن بلوحة الشل');
    expect(find.text(S.desktopShellPickAccount), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(recorder.pushes, 0, reason: 'لا شاشة منبثقة — عقد الشل');
    expect(find.text(S.ledgerStatementOf(leaf.code)), findsOneWidget,
        reason: 'لوحة الكشف بعنوان الحساب المختار نفسه');
    expect(find.byType(BackButton), findsNothing,
        reason: 'اللوحة المضمّنة بلا رجوع — الشل يملك التنقل (س326)');
  });

  testWidgets('س330-2: اختيار الحساب الثاني يبدّل كشف اللوحة — والحساب '
      'المجمّع بلا ورقة لا يفتح لوحة أصلاً', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final accounts = await db.allLedgerAccounts();
    final leaves =
        accounts.where((a) => a.isLeaf && a.isActive).toList();
    final group = accounts.firstWhere((a) => !a.isLeaf);

    await tester.pumpWidget(MaterialApp(home: LedgerScreen(db: db)));
    await _pumpSteady(tester);

    // المجمّع أولاً — القائمة بعد إزاحة صفر (ensureVisible بمحاذاة
    // البداية يمرّر هدفه لأعلى القائمة فتُفكّك صفوفها الأولى — درس
    // السرد الكسول — فالمجمّع بأعلى القائمة يُفحص قبل أي تمرير).
    expect(find.byKey(ValueKey('ledger_row_${group.id}')), findsOneWidget,
        reason: 'صف المجمّع بأعلى الدليل قبل أي تمرير');
    await tester.tap(find.byKey(ValueKey('ledger_row_${group.id}')));
    await _pumpSteady(tester);
    expect(find.byType(AccountStatementPage), findsNothing,
        reason: 'المجمّع بلا ورقة فلا كشف له أصلاً');
    expect(find.text(S.desktopShellPickAccount), findsOneWidget,
        reason: 'بديل الفراغ باقٍ — نقرة المجمّع لا تفتح لوحة');

    await tester.ensureVisible(find.byKey(ValueKey('ledger_row_${leaves[0].id}')));
    await tester.tap(find.byKey(ValueKey('ledger_row_${leaves[0].id}')));
    await _pumpSteady(tester);
    expect(find.text(S.ledgerStatementOf(leaves[0].code)), findsOneWidget,
        reason: 'الاختيار الأول: كشف الحساب الأول');

    await tester
        .ensureVisible(find.byKey(ValueKey('ledger_row_${leaves[1].id}')));
    await tester.tap(find.byKey(ValueKey('ledger_row_${leaves[1].id}')));
    await _pumpSteady(tester);
    expect(find.text(S.ledgerStatementOf(leaves[1].code)), findsOneWidget,
        reason: 'الاختيار الثاني: كشف الحساب الثاني يحل محل الأول');
    expect(find.text(S.ledgerStatementOf(leaves[0].code)), findsNothing,
        reason: 'لا كشفان باللوحة معاً');
  });

  testWidgets('س330-3: عند الحد وأدنه الدليل بنيته القائمة — النقر يدفع '
      'الكشف شاشة كاملة برجوعها (لا مساس بأي موضع مختبر)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final accounts = await db.allLedgerAccounts();
    final leaf = accounts.firstWhere((a) => a.isLeaf && a.isActive);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: LedgerScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);
    recorder.pushes = 0;

    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'ساحة الاختبار الافتراضية 800×600 عند الحد فلا شل');
    await tester.ensureVisible(find.byKey(ValueKey('ledger_row_${leaf.id}')));
    await tester.tap(find.byKey(ValueKey('ledger_row_${leaf.id}')));
    await _pumpSteady(tester);

    expect(recorder.pushes, 1, reason: 'الدفع بشاشة كاملة كما كان حرفاً');
    expect(find.byType(AccountStatementPage), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget,
        reason: 'الكشف الكامل برجوعه القائم حرفاً');
  });

  // ═════════════ مجموعات التعبئة ═════════════

  testWidgets('س330-4: فوق الحد يسكن سجل مجموعات التعبئة شلَّ العمودين — '
      'الاختيار يفتح بطاقة التعديل باللوحة لا بشاشة منبثقة',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final firstId = await db.insertUnitGroup(
        name: 'كراتين المشروبات',
        levels: [(name: 'علبة', factor: 12), (name: 'كرتونة', factor: 144)]);
    final secondId =
        await db.insertUnitGroup(name: 'أكياس الطحين', levels: [(name: 'كيس', factor: 25)]);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: UnitGroupsScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'مجموعات التعبئة ثاني جدولَي الدفعة التحاقاً بالشل');
    expect(find.text(S.desktopShellPickUnitGroup), findsOneWidget,
        reason: 'بديل الفراغ بلسانه قبل أول اختيار');
    expect(find.byType(UnitGroupEditScreen), findsNothing);
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('unit_group_row_$firstId')));
    await _pumpSteady(tester);

    expect(find.byType(UnitGroupEditScreen), findsOneWidget,
        reason: 'بطاقة المجموعة القائمة مضمّنة بلوحة الشل');
    expect(find.text(S.desktopShellPickUnitGroup), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(recorder.pushes, 0, reason: 'لا شاشة منبثقة — عقد الشل');
    expect(_fieldValue(tester, 0), 'كراتين المشروبات',
        reason: 'بطاقة المختار نفسه');
    expect(find.byType(BackButton), findsNothing,
        reason: 'اللوحة المضمّنة بلا رجوع (س326)');

    await tester.tap(find.byKey(ValueKey('unit_group_row_$secondId')));
    await _pumpSteady(tester);
    expect(_fieldValue(tester, 0), 'أكياس الطحين',
        reason: 'الاختيار الثاني: بطاقة الأكياس تحل محل الكراتين');
    expect(find.text(S.unitGroupsCardTitle), findsOneWidget,
        reason: 'بطاقة تعديل قائمة بلوحة الشل');
  });

  testWidgets('س330-5: زر «إضافة مجموعة» فوق الحد يفتح البطاقة الجديدة '
      'باللوحة وحفظها المضمّن يبقى باللوحة ويثبتها بالقائمة',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.insertUnitGroup(
        name: 'كراتين المشروبات', levels: [(name: 'علبة', factor: 12)]);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: UnitGroupsScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);
    recorder.pushes = 0;

    await tester.tap(find.text(S.unitGroupsAddGroup));
    await _pumpSteady(tester);

    expect(find.text(S.unitGroupsNewTitle), findsOneWidget,
        reason: 'البطاقة الجديدة باللوحة لا بشاشة منبثقة');
    expect(recorder.pushes, 0, reason: 'الإنشاء باللوحة — الشل يملك التنقل');
    // قالب المستويات المقترح حي بالبطاقة المضمّنة (D-026).
    expect(find.text(S.unitGroupsBoxLevel), findsOneWidget,
        reason: 'قالب «علبة ×12» القائم بالبطاقة المضمّنة');

    await tester.enterText(find.byType(TextFormField).at(0), 'عبوات زجاجية');
    await tester.tap(find.text(S.itemsSaveAction));
    await _pumpSteady(tester);

    final savedGroupId = (await db.allUnitGroups())
        .firstWhere((g) => g.name == 'عبوات زجاجية')
        .id;
    expect(find.byKey(ValueKey('unit_group_row_$savedGroupId')),
        findsOneWidget,
        reason: 'الحفظ المضمّن أثبت المجموعة بالقائمة (التدفق يتجدد ذاتياً)');
    expect(find.text(S.unitGroupsCardTitle), findsOneWidget,
        reason: 'بعد الحفظ صارت لوحةً لبطاقة المحفوظ القائمة');
    expect(recorder.pushes, 0, reason: 'الحفظ المضمّن لا يدفع شاشة');
  });

  testWidgets('س330-6: مغادرة بطاقة مجموعة متسخة لاختيار آخر تُوقف على '
      'نافذة القرار — «متابعة التحرير» تبقى و«تجاهل» تُركّب المختار',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final firstId = await db.insertUnitGroup(
        name: 'كراتين المشروبات', levels: [(name: 'علبة', factor: 12)]);
    final secondId =
        await db.insertUnitGroup(name: 'أكياس الطحين', levels: [(name: 'كيس', factor: 25)]);

    await tester.pumpWidget(MaterialApp(home: UnitGroupsScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('unit_group_row_$firstId')));
    await _pumpSteady(tester);
    await tester.enterText(
        find.byType(TextFormField).at(0), 'اسم لم يُحفظ');
    await tester.pump();

    await tester.tap(find.byKey(ValueKey('unit_group_row_$secondId')));
    await _pumpSteady(tester);
    expect(find.text(S.discardEditsTitle), findsOneWidget,
        reason: 'محتوى غير محفوظ فنافذة القرار — لا ضياع بصمت');

    await tester.tap(find.text(S.keepEditingAction));
    await _pumpSteady(tester);
    expect(_fieldValue(tester, 0), 'اسم لم يُحفظ',
        reason: '«متابعة التحرير» أبقت البطاقة ومحتواها');

    await tester.tap(find.byKey(ValueKey('unit_group_row_$secondId')));
    await _pumpSteady(tester);
    await tester.tap(find.text(S.discardAndLeaveAction));
    await _pumpSteady(tester);
    expect(_fieldValue(tester, 0), 'أكياس الطحين',
        reason: '«تجاهل والمغادرة» ركّبت بطاقة المختار بالقرار الصريح');
  });

  testWidgets('س330-7: عند الحد وأدنه سجل المجموعات بنيته القائمة — '
      'الاختيار يدفع البطاقة شاشة كاملة برجوعها (لا مساس بموضع مختبر)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final groupId = await db.insertUnitGroup(
        name: 'كراتين المشروبات', levels: [(name: 'علبة', factor: 12)]);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: UnitGroupsScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);
    recorder.pushes = 0;

    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'ساحة الاختبار الافتراضية عند الحد فلا شل');
    await tester.tap(find.byKey(ValueKey('unit_group_row_$groupId')));
    await _pumpSteady(tester);

    expect(recorder.pushes, 1, reason: 'الدفع بشاشة كاملة كما كان حرفاً');
    expect(find.byType(UnitGroupEditScreen), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget,
        reason: 'البطاقة الكاملة برجوعها القائم حرفاً');
  });

  // ═════════════ الخياران أعلى بطاقة الطرف ═════════════

  testWidgets('س330-8: بطاقة الطرف المختار تفتح بوضع البطاقة افتراضاً '
      'بلا إعداد — و«كشف الحساب» نقرة تُبدّل وجه اللوحة للكشف القائم',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoParties(db);

    await tester.pumpWidget(MaterialApp(home: PartiesScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('party_row_${ids[0]}')));
    await _pumpSteady(tester);

    expect(find.text(S.partyCardViewTab), findsOneWidget,
        reason: 'الخيار الأول أعلى البطاقة — بلفظ المالك');
    expect(find.text(S.partyStatementViewTab), findsOneWidget,
        reason: 'الخيار الثاني أعلى البطاقة');
    expect(find.byType(PartyStatementBody), findsNothing,
        reason: 'الافتراضي البطاقة بلا إعداد — بكلمته «أبقه كما هو»');
    expect(find.text(S.partiesCardTitle), findsOneWidget,
        reason: 'وجه البطاقة هو الظاهر');

    await tester.tap(find.text(S.partyStatementViewTab));
    await _pumpSteady(tester);

    expect(find.byType(PartyStatementBody), findsOneWidget,
        reason: '«كشف الحساب» يعرض الكشف القائم بوجه اللوحة');
    expect(find.text('أحمد الحلبي'), findsWidgets,
        reason: 'رأس الكشف باسم الطرف المختار');

    await tester.tap(find.text(S.partyCardViewTab));
    await _pumpSteady(tester);
    expect(find.byType(PartyStatementBody), findsNothing,
        reason: 'العودة لوضع البطاقة تُخفي الكشف');
    expect(_fieldValue(tester, 1), 'أحمد الحلبي',
        reason: 'حقول البطاقة سليمة بعد التبديل ذهاباً وإياباً');
  });

  testWidgets('س330-9: تبديل وجه بطاقة الطرف لا يفقد مسودة التحرير — '
      'والبطاقة الجديدة بلا خيارين أصلاً (لا كشف لما لم يُحفظ)',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoParties(db);

    await tester.pumpWidget(MaterialApp(home: PartiesScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('party_row_${ids[0]}')));
    await _pumpSteady(tester);
    await tester.enterText(find.byType(TextFormField).at(1), 'تعديل عابر');
    await tester.pump();

    await tester.tap(find.text(S.partyStatementViewTab));
    await _pumpSteady(tester);
    await tester.tap(find.text(S.partyCardViewTab));
    await _pumpSteady(tester);

    expect(_fieldValue(tester, 1), 'تعديل عابر',
        reason: 'التبديل لا يفقد المسودة — الكلفة نقرة بلا ضياع');

    await tester.tap(find.text(S.partiesAddParty));
    await _pumpSteady(tester);
    // المسودة عابرة فالإنشاء يمر بنافذة القرار (د7/س316) — التجاهل
    // الصريح يفتح البطاقة الجديدة.
    expect(find.text(S.discardEditsTitle), findsOneWidget,
        reason: 'مسودة غير محفوظة والإنشاء سجل آخر — نافذة القرار');
    await tester.tap(find.text(S.discardAndLeaveAction));
    await _pumpSteady(tester);
    expect(find.text(S.partyCardViewTab), findsNothing,
        reason: 'البطاقة الجديدة بلا خيارين — لا كشف قبل أن يُحفظ سجل');
  });

  testWidgets('س330-10: الخياران فوق الضيّق أيضاً — بطاقة الطرف الكاملة '
      'بشاشة الجوال تفتح بالبطاقة و«كشف الحساب» يعرض الكشف بذاته',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoParties(db);

    await tester.pumpWidget(MaterialApp(home: PartiesScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('party_row_${ids[0]}')));
    await _pumpSteady(tester);

    expect(find.byType(BackButton), findsOneWidget,
        reason: 'البطاقة الكاملة برجوعها القائم حرفاً');
    expect(find.text(S.partyCardViewTab), findsOneWidget,
        reason: 'الخياران أعلى البطاقة بشاشة الجوال كذلك — بلفظ المالك');
    expect(find.byType(PartyStatementBody), findsNothing,
        reason: 'الافتراضي البطاقة على الضيّق كذلك');

    await tester.tap(find.text(S.partyStatementViewTab));
    await _pumpSteady(tester);
    expect(find.byType(PartyStatementBody), findsOneWidget,
        reason: '«كشف الحساب» يعمل بشاشة الجوال بذاته');
  });

  // ═════════════ الخياران أعلى بطاقة الصنف ═════════════

  testWidgets('س330-11: بطاقة الصنف المختار تفتح بوضع البطاقة افتراضاً '
      '— و«حركة الصنف» نقرة تعرض حركة المادة القائمة بوجه اللوحة',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoItems(db);

    await tester.pumpWidget(MaterialApp(home: ItemsScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('item_row_${ids[0]}')));
    await _pumpSteady(tester);

    expect(find.text(S.itemViewCardTab), findsOneWidget,
        reason: 'الخيار الأول أعلى بطاقة الصنف');
    expect(find.text(S.itemViewMovesTab), findsOneWidget,
        reason: 'الخيار الثاني أعلى بطاقة الصنف');
    expect(find.byType(ItemStockMovesBody), findsNothing,
        reason: 'الافتراضي البطاقة بلا إعداد');
    expect(find.text(S.itemsCardTitle), findsOneWidget,
        reason: 'وجه البطاقة هو الظاهر');

    await tester.tap(find.text(S.itemViewMovesTab));
    await _pumpSteady(tester);

    expect(find.byType(ItemStockMovesBody), findsOneWidget,
        reason: '«حركة الصنف» يعرض الحركة القائمة بوجه اللوحة');
    expect(find.text(S.drillNoMovementItem), findsOneWidget,
        reason: 'جسم الحركة بلا حركات — رأسه المعروض بوجه اللوحة');

    await tester.tap(find.text(S.itemViewCardTab));
    await _pumpSteady(tester);
    expect(find.byType(ItemStockMovesBody), findsNothing,
        reason: 'العودة لوضع البطاقة تُخفي الحركة');
    expect(_fieldValue(tester, 1), 'زيت محلي',
        reason: 'حقول البطاقة سليمة بعد التبديل ذهاباً وإياباً');
  });

  testWidgets('س330-12: بطاقة الصنف الجديدة بلا خيارين — ولا كشف قبل أن '
      'يُحفظ السجل', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await _seedTwoItems(db);

    await tester.pumpWidget(MaterialApp(home: ItemsScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.text(S.itemsAddItem));
    await _pumpSteady(tester);

    expect(find.text(S.itemsNewCardTitle), findsOneWidget,
        reason: 'البطاقة الجديدة باللوحة كما كانت (س329)');
    expect(find.text(S.itemViewCardTab), findsNothing,
        reason: 'البطاقة الجديدة بلا خيارين');
    expect(find.text(S.itemViewMovesTab), findsNothing);
  });

  // ═════════════ «آخر التجميعات» ناقرة ═════════════

  /// بذرة التجميع — شراء يؤسس رصيد الخشب ثم صنف تجميعي بوصفته فترحيل
  /// تجميع حقيقي بالمسار الواحد (نمط بذرة س328 حرفاً).
  Future<int> _seedOneAssembly(DiqqahDatabase db, int qty) async {
    final yearRows =
        await db.customSelect('SELECT name FROM fiscal_years').get();
    final year = int.parse(yearRows.single.data['name'] as String);
    final date = '$year-03-15';
    final unitId = await db.insertUnit(name: 'قطعة');
    final woodId = await db.insertItem(
        sku: 'B-200',
        name: 'خشب أبيض',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 5000,
        salePriceMinor: 8000,
        priceCurrencyId: 1);
    final supplierId = await db.insertParty(
        number: '0001', name: 'مورد الشرق', kind: 'supplier', defaultCurrencyId: 1);
    final mainId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: mainId,
      lines: [
        InvoiceLineDraft(
            itemId: woodId, unitId: unitId, qtyBase: 10, unitPriceMinor: 5000),
      ],
    ));
    await db.postInvoice(purchase);
    final basketId = await db.insertItem(
        sku: 'B-900',
        name: 'سلّة خشبية',
        kind: 'bundle',
        baseUnitId: unitId,
        purchasePriceMinor: 0,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    await db.saveBundleRecipe(basketId, [
      BundleComponentDraft(componentItemId: woodId, qtyBase: 3),
    ]);
    return db.assemblyPost(AssemblyDraft(
      dateText: date,
      warehouseId: mainId,
      bundleItemId: basketId,
      qtyBundles: qty,
    ));
  }

  testWidgets('س330-13: نقرة صف «آخر التجميعات» تفتح تفاصيل التجميع '
      'بأسطره — عنوان بالرقم وسطر تعريف وزر إغلاق بنمط أخواتها',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final docId = await _seedOneAssembly(db, 2);
    final doc = (await db.assembliesOf()).firstWhere((d) => d.id == docId);
    expect(doc.lineCount, 1, reason: 'بذرة التجميع بسطرها');

    await tester.pumpWidget(MaterialApp(home: AssemblyScreen(db: db)));
    await _pumpSteady(tester);

    await tester.ensureVisible(find.byKey(ValueKey('assembly_row_$docId')));
    await tester.tap(find.byKey(ValueKey('assembly_row_$docId')));
    await _pumpSteady(tester);

    expect(find.text(S.assemblyDetailsOf(doc.number)), findsOneWidget,
        reason: 'عنوان النافذة بالرقم — بنمط أخواتها (س328)');
    expect(
        find.text(
            '${doc.warehouseName ?? S.stockCountQuestionAlone} — ${doc.assemblyDate}'),
        findsOneWidget,
        reason: 'سطر التعريف بالمستودع والتاريخ');
    expect(find.text(itemDisplayLabel('خشب أبيض', 'B-200')), findsOneWidget,
        reason: 'سطر المكوّن المسحوب بصنفه');
    expect(find.text(S.homeCloseAction), findsOneWidget,
        reason: 'زر الإغلاق القائم بنمط أخواتها');

    await tester.tap(find.text(S.homeCloseAction));
    await _pumpSteady(tester);
    expect(find.text(S.assemblyDetailsOf(doc.number)), findsNothing,
        reason: 'الإغلاق يغلق النافذة');
  });

  testWidgets('س330-14: كل صف تجميع يفتح تفاصيله هو — الصف الثاني '
      'بنافذة رقمه لا رقم أخيه', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final firstId = await _seedOneAssembly(db, 2);
    // الرصيد الباقي 4 خشب — سلّة واحدة تستهلك 3 فتجتاز.
    final year = (await db.customSelect('SELECT name FROM fiscal_years').get())
        .single
        .data['name'] as String;
    final secondId = await db.assemblyPost(AssemblyDraft(
      dateText: '$year-03-16',
      warehouseId: (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int,
      bundleItemId: (await db.customSelect(
        'SELECT bundle_item_id FROM assemblies WHERE id = ?',
        variables: [Variable.withInt(firstId)],
      ).getSingle()).data['bundle_item_id'] as int,
      qtyBundles: 1,
    ));
    final docs = await db.assembliesOf();
    final second = docs.firstWhere((d) => d.id == secondId);
    expect(second.number, isNot(docs.firstWhere((d) => d.id == firstId).number),
        reason: 'بذرة سجلين برقمين مختلفين');

    await tester.pumpWidget(MaterialApp(home: AssemblyScreen(db: db)));
    await _pumpSteady(tester);

    await tester.ensureVisible(find.byKey(ValueKey('assembly_row_$secondId')));
    await tester.tap(find.byKey(ValueKey('assembly_row_$secondId')));
    await _pumpSteady(tester);

    expect(find.text(S.assemblyDetailsOf(second.number)), findsOneWidget,
        reason: 'نافذة الصف الثاني برقمه هو');
    expect(
        find.text(S.assemblyDetailsOf(
            docs.firstWhere((d) => d.id == firstId).number)),
        findsNothing,
        reason: 'لا يفتح نافذة أخيه الأقدم');
  });
}
