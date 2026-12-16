import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/items_screen.dart';

import 'test_guard.dart';

/// اختبارات س351 الواجهية (بقايا موجة م8 — خاتمة IC-11 بكلمة المالك
/// الحرفية: «الحد الأدنى يختلف من صنف لآخر وهو حقل يدخل فيه المستخدم
/// الكمية وبعده قائمة منسدلة لتحديد الوحدة»):
///
/// - بطاقة الصنف: الكمية وبعدها قائمة وحدة (الأساسية ومستويات مجموعة
///   تعبئة الصنف) والمعاينة تعادل الأساس لحظة الكتابة (D-102).
/// - التحويل عند الحفظ ضربٌ صحيح بعامل الوحدة فالمخزون والمتابعات
///   (د6) بمقياس واحد — والحفظ يخزّن 2 كرتونة ×12 = 24 قطعة.
/// - تبديل الوحدة لا يغيّر الرقم المكتوب (كلمته: الكمية ثم الوحدة
///   بعدها) — والمعاينة الحية تعيد بيانه بوحدته الجديدة فوراً
///   (24 بكرتونة تظهر «تعادل 288 قطعة» فلا رقم يوهم وحدته).
///
/// درس التمرير (درس س175/D-098 عينه بثوب جديد): جسم البطاقة ListView
/// كسول البناء فالعنصر خارج المدى لا وجود له — والسحب على قلب
/// القائمة يقع فوق حقول النص فتستأثر بالمؤشر ولا تتحرك القائمة،
/// فيُمسك Scrollable النموذج ذاته (جدّ حقل الكود) ويُسحب به.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Finder _formScrollable() => find
      .ancestor(
          of: find.widgetWithText(TextFormField, 'كود الصنف (الأساس)'),
          matching: find.byType(Scrollable))
      .first;

  Future<void> _scrollTo(WidgetTester tester, Finder target,
      {int steps = 14}) async {
    final scrollable = _formScrollable();
    for (var i = 0; i < steps && target.evaluate().isEmpty; i++) {
      await tester.drag(scrollable, const Offset(0, -240),
          warnIfMissed: false);
      await tester.pump();
    }
    if (target.evaluate().isEmpty) {
      // ربما فوق الموضع الحالي — سحب بالعكس حتى يظهر.
      for (var i = 0; i < steps && target.evaluate().isEmpty; i++) {
        await tester.drag(scrollable, const Offset(0, 240),
            warnIfMissed: false);
        await tester.pump();
      }
    }
    if (target.evaluate().isNotEmpty) {
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> _seedPackGroup(DiqqahDatabase db) async {
    // بذر المجموعة وحدها — الوحدة الأساسية تنشأ من حوار البطاقة نفسه
    // (نمط س-36: إضافتها تختارها فوراً) فلا اصطدام اسم مع وحدة مبذورة.
    await db.insertUnitGroup(
      name: 'تعبئة الزيوت',
      levels: const [(name: 'كرتونة', factor: 12)],
    );
  }

  Future<void> _openNewCard(WidgetTester tester, DiqqahDatabase db) async {
    await tester.pumpWidget(MaterialApp(home: ItemsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('إضافة صنف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// الاسم والكود — ثم الوحدة بإضافتها من البطاقة فتختار فوراً
  /// (نمط س-36 الموثق — لا فتح قائمة على مؤشر خفي).
  Future<void> _fillIdentity(
      WidgetTester tester, String name, String code) async {
    await tester.enterText(
        find.widgetWithText(TextFormField, 'الاسم *'), name);
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'كود الصنف (الأساس)'), code);
    await tester.pump();
    await tester.tap(find.byTooltip('إضافة وحدة قياس'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'قطعة',
    );
    await tester.tap(find.text('إضافة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> _pickPackGroup(WidgetTester tester) async {
    await _scrollTo(tester, find.byKey(const ValueKey('item_pack_group')));
    await tester.tap(find.byKey(const ValueKey('item_pack_group')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('تعبئة الزيوت').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('س351: الحد الأدنى كمّيةً + وحدة — المعاينة بالأساس '
      'والحفظ يحوّل بعاملها (2 كرتونة = 24 قطعة)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await _seedPackGroup(db);
    await _openNewCard(tester, db);
    await _fillIdentity(tester, 'زيت محلي', 'Z-200');
    await _pickPackGroup(tester);

    // الحد الأدنى: كمية 2 ثم وحدة كرتونة.
    final minField = find.widgetWithText(TextFormField, 'الحد الأدنى');
    await _scrollTo(tester, minField);
    await tester.enterText(minField, '2');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('item_min_level_unit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('كرتونة').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // المعاينة اللحظية: «تعادل 24 قطعة» (D-102).
    expect(find.text('تعادل 24 قطعة'), findsOneWidget);

    await tester.tap(find.text('حفظ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    // المخزون بوحدة الأساسية — 2 كرتونة ×12 = 24 (مقياس المتابعات د6).
    final rows = await db.select(db.items).get();
    expect(rows, hasLength(1));
    expect(rows.single.minQty, 24,
        reason: 'الكمية بوحدتها المختارة تُحوّل للأساسية بعاملها');
  });

  testWidgets('س351: تبديل وحدة الحد لا يمسّ الرقم — المعاينة تعيد '
      'بيانه بوحدته فوراً (لا رقم يوهم وحدته)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await _seedPackGroup(db);
    await _openNewCard(tester, db);
    await _fillIdentity(tester, 'سكر', 'S-1');
    await _pickPackGroup(tester);

    final minField = find.widgetWithText(TextFormField, 'الحد الأدنى');
    final minUnit = find.byKey(const ValueKey('item_min_level_unit'));
    await _scrollTo(tester, minField);

    // 24 بالأساسية → بكرتونة: الرقم باقٍ والمعاينة تقول 288 قطعة.
    await tester.enterText(minField, '24');
    await tester.pump();
    expect(find.text('تعادل 24 قطعة'), findsNothing,
        reason: 'بالأساسية لا معاينة — قيمته ظاهرة بنفسها');
    await tester.tap(minUnit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('كرتونة').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    var field = await tester.widget<TextFormField>(minField);
    expect((field.controller as TextEditingController?)?.text, '24',
        reason: 'الرقم المكتوب لا يُبدَّل — معناه من وحدته المختارة '
            '(كمية ثم وحدة بكلمة المالك)');
    expect(find.text('تعادل 288 قطعة'), findsOneWidget,
        reason: 'المعاينة الحية بيان الوحدة الجديدة فوراً (D-102) — '
            'فلا يبقى «24» يوهم قطعاً وهي كرتونات');

    // وبالعودة للأساسية تعود المعاينة لصمتها — القيمة بالأساس ظاهرة.
    await tester.tap(minUnit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('قطعة').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    field = await tester.widget<TextFormField>(minField);
    expect((field.controller as TextEditingController?)?.text, '24');
    expect(find.text('تعادل 288 قطعة'), findsNothing);
  });
}
