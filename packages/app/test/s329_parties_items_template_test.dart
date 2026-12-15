import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/desktop_shell.dart';
import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/parties_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'test_guard.dart';

/// اختبارات س329 — الدفعة الثالثة من مسار التجربة الموحد (بكلمة المالك
/// «تابع إلى الدفعة 3» 2026-12-15): سجلا الأطراف والأصناف يلتحقان بشل
/// العمودين — والفرق الجوهري عن السجلات المستندية الثلاثة السابقة أن
/// بطاقة السجل هنا **نموذج تعديل** لا شاشة تفاصيل عرض، فاللوحة تضمّن
/// البطاقة القائمة بعينها (لا شاشات مخترعة — عقد الدفعة السابقة حرفاً:
/// «ولم أخترع لها شاشات لم تطلب»):
///
/// **القائمة واللوحة**: فوق حد م06 القائمة عموداً أول ولوحة تحمل بطاقة
/// السجل المختار ثانياً — والاختيار يفتح البطاقة باللوحة لا بشاشة
/// منبثقة، وزر الإنشاء جهة البداية فوق عمود القائمة (عقد الفواتير
/// والطلبات القائم D-255).
///
/// **البطاقة المضمّنة سليمة من أول يوم**: كل تبديل اختيار يركّب بطاقة
/// جديدة نقية من سجل قاعدة البيانات (لا بطاقة تُركب فوق أخرى فتختلط
/// حقولهما) — فحفظها المضمّن يبقى باللوحة (لا رجوع) وتُعاد قراءة
/// المحفوظ من الجدول فيسقط حرس الفقدان الزور بعد الحفظ، ومغادرة بطاقة
/// متسخة لاختيار آخر تُوقف على نافذة القرار (د7/س316 بروحها المضمّنة).
///
/// **الضيّق لا يُمس**: عند الحد وأدنه الدفع بشاشة كاملة كما كان حرفاً
/// فلا موضع مختبر قائم يتحرك.
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26) — والحكم بنصوص فريدة ومفاتيح الصفوف الموحدة
/// (party_row_/item_row_) وعرف س209 لقياس العرض الواسع (1600×1000 بدقة 1).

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

/// ضخّات محدودة لا pumpAndSettle (درس س22..س26): التدفقات والمؤشرات
/// لا تستقر قبل اكتمال قراءاتها فتُستبدل بأعداد ضخّات معلومة.
Future<void> _pumpSteady(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

/// طرفان مختلفا الاسم — لديل بديل المحتوى بين الاختيارين.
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

/// صنفان مختلفا الاسم — لديل بديل المحتوى بين الاختيارين.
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

/// قيمة خانة الاسم ببطاقة اللوحة — الثانية بترتيب حقول البطاقتين كليهما
/// (الرقم أولها والاسم يليه) — قراءة متحكم لا نص ظاهر فيفيقي التوقع.
String _panelNameFieldValue(WidgetTester tester) {
  final field =
      tester.widget<TextFormField>(find.byType(TextFormField).at(1));
  return field.controller!.text;
}

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // ═════════════ سجل الأطراف ═════════════

  testWidgets('س329-1: فوق الحد يسكن سجل الأطراف شلَّ العمودين — الاختيار '
      'يفتح البطاقة باللوحة لا بشاشة منبثقة وبلا رجوع داخلها', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoParties(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: PartiesScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'الأطراف أول سجلَي الدفعة الثالثة التحاقاً بشل العمودين');
    expect(find.text(S.desktopShellPickParty), findsOneWidget,
        reason: 'بديل الفراغ بلسانه قبل أول اختيار — لا نص مضمن');
    expect(find.byType(PartyEditScreen), findsNothing);
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('party_row_${ids[0]}')));
    await _pumpSteady(tester);

    expect(find.byType(PartyEditScreen), findsOneWidget,
        reason: 'بطاقة الطرف مضمّنة بلوحة الشل');
    expect(find.text(S.desktopShellPickParty), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(recorder.pushes, 0, reason: 'لا شاشة منبثقة — عقد الشل');
    expect(_panelNameFieldValue(tester), 'أحمد الحلبي',
        reason: 'بطاقة الاختيار الأول نفسه');
    expect(find.byType(BackButton), findsNothing,
        reason: 'اللوحة المضمّنة بلا رجوع — الشل يملك التنقل (س326)');
  });

  testWidgets('س329-2: اختيار الطرف الثاني يركّب بطاقته باللوحة — البطاقة '
      'تتبع الاختيار بلا بطاقة تُورَّث من سابقتها', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoParties(db);

    await tester.pumpWidget(
        MaterialApp(home: PartiesScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('party_row_${ids[0]}')));
    await _pumpSteady(tester);
    expect(_panelNameFieldValue(tester), 'أحمد الحلبي',
        reason: 'الاختيار الأول: بطاقة أحمد');

    await tester.tap(find.byKey(ValueKey('party_row_${ids[1]}')));
    await _pumpSteady(tester);
    expect(_panelNameFieldValue(tester), 'برد علاء الدين',
        reason: 'الاختيار الثاني: بطاقة برد تحل محل أحمد لا فوقها');
    expect(find.text(S.partiesCardTitle), findsOneWidget,
        reason: 'بطاقة تعديل قائمة بلوحة الشل');
  });

  testWidgets('س329-3: زر «إضافة طرف» فوق الحد يفتح بطاقة جديدة باللوحة '
      'وحفظها المضمّن يثبتها بالقائمة واللوحة بلا شاشة منبثقة',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await _seedTwoParties(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: PartiesScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);
    // طريق الإقلاع دفعة عند الملاحظ — يُصفّر قبل الفعل المدروس.
    recorder.pushes = 0;

    await tester.tap(find.text(S.partiesAddParty));
    await _pumpSteady(tester);

    expect(find.text(S.partiesNewCardTitle), findsOneWidget,
        reason: 'البطاقة الجديدة باللوحة لا بشاشة منبثقة');
    expect(recorder.pushes, 0, reason: 'الإنشاء باللوحة — الشل يملك التنقل');
    final numberField =
        tester.widget<TextFormField>(find.byType(TextFormField).at(0));
    expect(numberField.controller!.text, '0003',
        reason: 'التوليد الآلي للمقترح (D-063) قائم بالبطاقة المضمّنة');

    await tester.enterText(
        find.byType(TextFormField).at(1), 'محمود الشامي');
    await tester.tap(find.text(S.itemsSaveAction));
    await _pumpSteady(tester);

    expect(find.text(partyDisplayLabel('محمود الشامي', '0003')),
        findsOneWidget,
        reason: 'الحفظ المضمّن أثبت الطرف بالقائمة (التدفق يتجدد ذاتياً)');
    expect(find.text(S.partiesCardTitle), findsOneWidget,
        reason: 'بعد الحفظ صارت لوحةً لبطاقة المحفوظ القائمة');
    expect(recorder.pushes, 0, reason: 'الحفظ المضمّن لا يدفع شاشة');
  });

  testWidgets('س329-4: حفظ بطاقة الطرف المضمّنة يبقى باللوحة ويحدّث القائمة '
      '— وسقوط الحرس الزور: بعد الحفظ يُختار سجل آخر بلا نافذة قرار',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoParties(db);

    await tester.pumpWidget(
        MaterialApp(home: PartiesScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('party_row_${ids[0]}')));
    await _pumpSteady(tester);
    await tester.enterText(
        find.byType(TextFormField).at(1), 'أحمد المعدّل');
    await tester.tap(find.text(S.itemsSaveAction));
    await _pumpSteady(tester);

    expect(find.text(partyDisplayLabel('أحمد المعدّل', '0001')),
        findsOneWidget,
        reason: 'القائمة تتحدث بالتدفق بعد الحفظ المضمّن');
    expect(find.text(S.partiesCardTitle), findsOneWidget,
        reason: 'البطاقة باقية باللوحة بعد الحفظ — لا رجوع (لا pop)');

    // لا حرس زور بعد الحفظ: البطاقة رُكّبت من المحفوظ نقية
    await tester.tap(find.byKey(ValueKey('party_row_${ids[1]}')));
    await _pumpSteady(tester);
    expect(find.text(S.discardEditsTitle), findsNothing,
        reason: 'بعد الحفظ الناجح لا محتوى غير محفوظ فلا نافذة قرار');
    expect(_panelNameFieldValue(tester), 'برد علاء الدين',
        reason: 'الاختيار انتقل لسجل آخر مباشرة');
  });

  testWidgets('س329-5: مغادرة بطاقة متسخة لاختيار آخر تُوقف على نافذة '
      'القرار — «متابعة التحرير» تبقى و«تجاهل» تُركّب المختار (د7/س316 '
      'بمحتواها المضمّن)', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoParties(db);

    await tester.pumpWidget(
        MaterialApp(home: PartiesScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('party_row_${ids[0]}')));
    await _pumpSteady(tester);
    await tester.enterText(
        find.byType(TextFormField).at(1), 'اسم لم يُحفظ');
    await tester.pump();

    await tester.tap(find.byKey(ValueKey('party_row_${ids[1]}')));
    await _pumpSteady(tester);
    expect(find.text(S.discardEditsTitle), findsOneWidget,
        reason: 'محتوى غير محفوظ فنافذة القرار — لا ضياع بصمت');

    await tester.tap(find.text(S.keepEditingAction));
    await _pumpSteady(tester);
    expect(_panelNameFieldValue(tester), 'اسم لم يُحفظ',
        reason: '«متابعة التحرير» أبقت البطاقة ومحتواها');

    await tester.tap(find.byKey(ValueKey('party_row_${ids[1]}')));
    await _pumpSteady(tester);
    await tester.tap(find.text(S.discardAndLeaveAction));
    await _pumpSteady(tester);
    expect(_panelNameFieldValue(tester), 'برد علاء الدين',
        reason: '«تجاهل والمغادرة» ركّبت بطاقة المختار بالقرار الصريح');
  });

  testWidgets('س329-6: عند الحد وأدنه سجل الأطراف بنيته القائمة — الاختيار '
      'يدفع البطاقة شاشة كاملة برجوعها (لا مساس بأي موضع مختبر)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoParties(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: PartiesScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);
    recorder.pushes = 0;

    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'ساحة الاختبار الافتراضية 800×600 عند الحد فلا شل');
    await tester.tap(find.byKey(ValueKey('party_row_${ids[0]}')));
    await _pumpSteady(tester);

    expect(recorder.pushes, 1, reason: 'الدفع بشاشة كاملة كما كان حرفاً');
    expect(find.byType(PartyEditScreen), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget,
        reason: 'البطاقة الكاملة برجوعها القائم حرفاً');
  });

  // ═════════════ سجل الأصناف ═════════════

  testWidgets('س329-7: فوق الحد يسكن سجل الأصناف شلَّ العمودين — الاختيار '
      'يفتح البطاقة باللوحة لا بشاشة منبثقة وبلا رجوع داخلها',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoItems(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: ItemsScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);

    expect(find.byType(DiqqahDesktopShell), findsOneWidget,
        reason: 'الأصناف ثاني سجلَي الدفعة الثالثة التحاقاً بالشل');
    expect(find.text(S.desktopShellPickItem), findsOneWidget,
        reason: 'بديل الفراغ بلسانه قبل أول اختيار');
    expect(find.byType(ItemEditScreen), findsNothing);
    recorder.pushes = 0;

    await tester.tap(find.byKey(ValueKey('item_row_${ids[0]}')));
    await _pumpSteady(tester);

    expect(find.byType(ItemEditScreen), findsOneWidget,
        reason: 'بطاقة الصنف مضمّنة بلوحة الشل');
    expect(find.text(S.desktopShellPickItem), findsNothing,
        reason: 'بديل الفراغ انقضى بالاختيار');
    expect(recorder.pushes, 0, reason: 'لا شاشة منبثقة — عقد الشل');
    expect(_panelNameFieldValue(tester), 'زيت محلي',
        reason: 'بطاقة الاختيار الأول نفسه');
    expect(find.byType(BackButton), findsNothing,
        reason: 'اللوحة المضمّنة بلا رجوع (س326)');
  });

  testWidgets('س329-8: اختيار الصنف الثاني يركّب بطاقته باللوحة — البطاقة '
      'تتبع الاختيار بلا بطاقة تُورَّث من سابقتها', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoItems(db);

    await tester.pumpWidget(MaterialApp(home: ItemsScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('item_row_${ids[0]}')));
    await _pumpSteady(tester);
    expect(_panelNameFieldValue(tester), 'زيت محلي',
        reason: 'الاختيار الأول: بطاقة الزيت');

    await tester.tap(find.byKey(ValueKey('item_row_${ids[1]}')));
    await _pumpSteady(tester);
    expect(_panelNameFieldValue(tester), 'سكر ناعم',
        reason: 'الاختيار الثاني: بطاقة السكر تحل محل الزيت لا فوقه');
  });

  testWidgets('س329-9: زر «إضافة صنف» فوق الحد يفتح بطاقة جديدة باللوحة '
      'بلا شاشة منبثقة', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await _seedTwoItems(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: ItemsScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);
    // طريق الإقلاع دفعة عند الملاحظ — يُصفّر قبل الفعل المدروس.
    recorder.pushes = 0;

    await tester.tap(find.text(S.itemsAddItem));
    await _pumpSteady(tester);

    expect(find.text(S.itemsNewCardTitle), findsOneWidget,
        reason: 'البطاقة الجديدة باللوحة لا بشاشة منبثقة');
    expect(recorder.pushes, 0, reason: 'الإنشاء باللوحة — الشل يملك التنقل');
  });

  testWidgets('س329-10: حفظ بطاقة الصنف المضمّنة يبقى باللوحة ويحدّث '
      'القائمة — وسقوط الحرس الزور: بعد الحفظ يُختار سجل آخر بلا نافذة '
      'قرار', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoItems(db);

    await tester.pumpWidget(MaterialApp(home: ItemsScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('item_row_${ids[0]}')));
    await _pumpSteady(tester);
    await tester.enterText(
        find.byType(TextFormField).at(1), 'زيت معدّل');
    await tester.tap(find.text(S.itemsSaveAction));
    await _pumpSteady(tester);

    expect(find.text(itemDisplayLabel('زيت معدّل', '100')), findsOneWidget,
        reason: 'القائمة تتحدث بالتدفق بعد الحفظ المضمّن');
    expect(find.text(S.itemsCardTitle), findsOneWidget,
        reason: 'البطاقة باقية باللوحة بعد الحفظ — لا رجوع (لا pop)');

    await tester.tap(find.byKey(ValueKey('item_row_${ids[1]}')));
    await _pumpSteady(tester);
    expect(find.text(S.discardEditsTitle), findsNothing,
        reason: 'بعد الحفظ الناجح لا محتوى غير محفوظ فلا نافذة قرار');
    expect(_panelNameFieldValue(tester), 'سكر ناعم',
        reason: 'الاختيار انتقل لسجل آخر مباشرة');
  });

  testWidgets('س329-11: مغادرة بطاقة صنف متسخة لاختيار آخر تُوقف على '
      'نافذة القرار — «متابعة التحرير» تبقى و«تجاهل» تُركّب المختار',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoItems(db);

    await tester.pumpWidget(MaterialApp(home: ItemsScreen(db: db)));
    await _pumpSteady(tester);

    await tester.tap(find.byKey(ValueKey('item_row_${ids[0]}')));
    await _pumpSteady(tester);
    await tester.enterText(
        find.byType(TextFormField).at(1), 'اسم لم يُحفظ');
    await tester.pump();

    await tester.tap(find.byKey(ValueKey('item_row_${ids[1]}')));
    await _pumpSteady(tester);
    expect(find.text(S.discardEditsTitle), findsOneWidget,
        reason: 'محتوى غير محفوظ فنافذة القرار — لا ضياع بصمت');

    await tester.tap(find.text(S.keepEditingAction));
    await _pumpSteady(tester);
    expect(_panelNameFieldValue(tester), 'اسم لم يُحفظ',
        reason: '«متابعة التحرير» أبقت البطاقة ومحتواها');

    await tester.tap(find.byKey(ValueKey('item_row_${ids[1]}')));
    await _pumpSteady(tester);
    await tester.tap(find.text(S.discardAndLeaveAction));
    await _pumpSteady(tester);
    expect(_panelNameFieldValue(tester), 'سكر ناعم',
        reason: '«تجاهل والمغادرة» ركّبت بطاقة المختار بالقرار الصريح');
  });

  testWidgets('س329-12: عند الحد وأدنه سجل الأصناف بنيته القائمة — '
      'الاختيار يدفع البطاقة شاشة كاملة برجوعها (لا مساس بأي موضع مختبر)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final ids = await _seedTwoItems(db);
    final recorder = _PushRecorder();

    await tester.pumpWidget(MaterialApp(
      home: ItemsScreen(db: db),
      navigatorObservers: [recorder],
    ));
    await _pumpSteady(tester);
    recorder.pushes = 0;

    expect(find.byType(DiqqahDesktopShell), findsNothing,
        reason: 'ساحة الاختبار الافتراضية عند الحد فلا شل');
    await tester.tap(find.byKey(ValueKey('item_row_${ids[0]}')));
    await _pumpSteady(tester);

    expect(recorder.pushes, 1, reason: 'الدفع بشاشة كاملة كما كان حرفاً');
    expect(find.byType(ItemEditScreen), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget,
        reason: 'البطاقة الكاملة برجوعها القائم حرفاً');
  });
}
