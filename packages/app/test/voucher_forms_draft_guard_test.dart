// اختبارات س316 — د7 من طابور ما بعد الهوية (بأمره «تمام تابع
// التنفيذ إلى د7»): حماية الفقدان لبقية النماذج (D-280 بس251 بسلسلها
// عرف الصناعة القياسي) — السند والتحويل والتسوية ومستندات المخزون
// (إذنا الإدخال/الإخراج والتحويل بين المستودعين) والجرد والطرف والصنف
// والسعر والتجميع:
//
// 1. نموذج السند (VoucherEditScreen): النقي يغادر حراً — وبمحتوى غير
//    محفوظ تُوقف مغادرته على نافذة القرار («متابعة التحرير» تبقي
//    و«تجاهل والمغادرة» تغادر بقرار صريح).
// 2. نموذج تحويل الصناديق (TransferEditScreen) وتسوية الصندوق
//    (AdjustmentEditScreen) وتحويل المستودعين (TransfersScreen) وإذن
//    المخزون (StockDocScreen) وبطاقة الطرف (PartyEditScreen) وبطاقة
//    الصنف (ItemEditScreen) ورفع الأسعار الجماعي (PriceUpdateScreen)
//    ومحرر مجموعة التعبئة (من أرشيف المجموعات بزر الإضافة) — كلها
//    توأم السند: المحتوى يُحرس والقرار يغادر.
// 3. شاشة الجرد بلا جلسة جارية تغادر حرة (بلا نوافذ تُزعج من لم
//    يكتب شيئاً) — وسلوك حراسة أعداد الجلسة مغطى بحرس المصدر
//    (بدء جلسة فعلية يتطلب بذرة أصناف كاملة — حد صدق موثق).
// 4. حرس المصدر: الملفات الثمانية الحاملة للنماذج العشر كلها
//    تحرس مغادرتها بعقد واحد (PopScope + لقطة النقاوة + نافذة
//    القرار الموحدة form_guard.dart بس251).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/vouchers_screen.dart';
import 'package:diqqah_app/transfers_screen.dart';
import 'package:diqqah_app/stock_docs_screen.dart';
import 'package:diqqah_app/stock_counts_screen.dart';
import 'package:diqqah_app/parties_screen.dart';
import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/price_update_screen.dart';
import 'package:diqqah_app/unit_groups_screen.dart';

import 'test_guard.dart';

Directory _repoRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (File('${dir.path}/worklog.md').existsSync()) return dir;
    dir = dir.parent;
  }
  fail('جذر المستودع غير موجود من ${Directory.current.path}');
}

/// س430 (الخطوة 8-ب/4): مكتبات الواجهة الكبيرة قُسِّمت أجزاءً (part)
/// فالحارس يقرأ الملف الرئيسي مع كل أجزائه — يكتشف التوجيهات من نصه
/// نفسه (قراءة تلقائية: لا قائمة يدوية يفلت منها جزء جديد).
String _libWithParts(String root, String f) {
  final main = File('$root/packages/app/lib/$f').readAsStringSync();
  final parts = RegExp(r"^part '([^']+)';$", multiLine: true)
      .allMatches(main)
      .map((m) => File('$root/packages/app/lib/${m.group(1)}')
          .readAsStringSync())
      .join('\n');
  return parts.isEmpty ? main : '$main\n$parts';
}

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  /// دفعة النموذج فوق جذر بسيط — العودة من النموذج تكشف الجذر فتُقاس
  /// المغادرة نفسها (نمط س251 الموثق بلا اختبار شاشة يتيمة).
  Future<void> openForm(WidgetTester tester, Widget form) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => form),
              ),
              child: const Text('جذر الاختبار'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('جذر الاختبار'));
    await settle(tester);
  }

  /// الجملة المشتركة للمحرسة: كتابة محتوى → المغادرة تُوقف على نافذة
  /// القرار → «متابعة التحرير» تبقي → «تجاهل والمغادرة» تغادر بقرار.
  /// «الأرض» الوجهة بعد المغادرة — الجذر أو الأرشيف الذي فتح النموذج
  /// (مسار محرر المجموعات من أرشيفها).
  Future<void> expectGuarded(
    WidgetTester tester, {
    required Finder field,
    required String content,
    Finder? landing,
  }) async {
    final where = landing ?? find.text('جذر الاختبار');
    await tester.enterText(field, content);
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsOneWidget,
        reason: 'حماية الفقدان: المحتوى غير المحفوظ لا يُضيع بصمت');
    await tester.tap(find.text('متابعة التحرير'));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsNothing,
        reason: 'نافذة القرار انغلقت والنموذج باقٍ');
    expect(field, findsOneWidget,
        reason: 'النموذج باقٍ فالتحرير مستمر والمحتوى محفوظ');
    expect(where, findsNothing,
        reason: 'لم يغادر — قرار «متابعة التحرير» أبقاه');
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('تجاهل والمغادرة'));
    await settle(tester);
    expect(where, findsOneWidget,
        reason: 'القرار الصريح وحده يُضيع المحتوى');
  }

  testWidgets('د7/D-280: نموذج السند النقي يغادر حراً — بلا نافذة قرار',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, VoucherEditScreen(db: db));
    await settle(tester);
    // النموذج النقي (لقطة النقاوة عقب التحميل) — المغادرة حرة.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsNothing,
        reason: 'النقي لا يُحرس — العرف لا يزعج من لم يكتب شيئاً');
    expect(find.text('جذر الاختبار'), findsOneWidget,
        reason: 'عاد إلى الجذر بلا اعتراض');
  });

  testWidgets('د7/D-280: نموذج السند بمحتوى غير محفوظ — نافذة القرار '
      'تحرس الفقدان («متابعة التحرير» ثم «تجاهل والمغادرة»)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, VoucherEditScreen(db: db));
    await settle(tester);
    await expectGuarded(tester,
        field: find.widgetWithText(TextField, 'الوصف (اختياري)'),
        content: 'بيان السند للحراسة');
  });

  testWidgets('د7/D-280: نموذج تحويل الصناديق — المحتوى يُحرس والقرار '
      'يغادر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, TransferEditScreen(db: db));
    await settle(tester);
    await expectGuarded(tester,
        field: find.widgetWithText(TextField, 'الوصف (اختياري)'),
        content: 'بيان التحويل للحراسة');
  });

  testWidgets('د7/D-280: نموذج تسوية الصندوق — المحتوى يُحرس والقرار '
      'يغادر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, AdjustmentEditScreen(db: db));
    await settle(tester);
    await expectGuarded(tester,
        field: find.widgetWithText(TextField, 'سبب الفرق (إلزامي — يوثق بالمستند)'),
        content: 'سبب التسوية للحراسة');
  });

  testWidgets('د7/D-280: تحويل المستودعين — الكمية المجموعة تُحرس '
      'والقرار يغادر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, TransfersScreen(db: db));
    await settle(tester);
    await expectGuarded(tester,
        field: find.widgetWithText(TextField, 'الكمية'),
        content: '5');
  });

  testWidgets('د7/D-280: إذن إدخال المخزون — السبب يُحرس والقرار يغادر',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester,
        StockDocScreen(db: db, direction: StockDocDirection.receipt));
    await settle(tester);
    await expectGuarded(tester,
        field: find.widgetWithText(TextField, 'السبب (إلزامي)'),
        content: 'سبب الإذن للحراسة');
  });

  testWidgets('د7/D-280: شاشة الجرد بلا جلسة جارية تغادر حرة',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, StockCountsScreen(db: db));
    await settle(tester);
    // بلا جلسة ولا أعداد مكتوبة — لا شيء يُحرس (النقي يغادر حراً).
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsNothing,
        reason: 'بلا محتوى لا نافذة — حراسة الجرد لأعداد كُتبت لا للفراغ');
    expect(find.text('جذر الاختبار'), findsOneWidget,
        reason: 'عاد إلى الجذر بلا اعتراض');
  });

  testWidgets('د7/D-280: بطاقة الطرف — المحتوى يُحرس والقرار يغادر '
      '(رقم المقترح الآلي جزء التحميل فلا يحرس النقي زوراً)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, PartyEditScreen(db: db));
    await settle(tester);
    await expectGuarded(tester,
        field: find.widgetWithText(TextFormField, 'الاسم *'),
        content: 'طرف للحراسة');
  });

  testWidgets('د7/D-280: بطاقة الصنف — المحتوى يُحرس والقرار يغادر '
      '(اللقطة عقب اكتمال حمولات البطاقة كلها)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, ItemEditScreen(db: db));
    await settle(tester);
    await expectGuarded(tester,
        field: find.widgetWithText(TextFormField, 'الاسم *'),
        content: 'صنف للحراسة');
  });

  testWidgets('د7/D-280: رفع الأسعار الجماعي — النسبة المكتوبة تُحرس '
      'والقرار يغادر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // بذرة صنف بتصنيفه — خانة النسبة تعرض لأصناف ذات تصنيف فحسب (نمط
    // batch27 الموثق: الشاشة بلا تصنيفات تعرض بطاقة لا الحقول).
    final unitId = await db.insertUnit(name: 'قطعة س316');
    await db.insertItem(
        sku: 'P-316',
        name: 'صنف س316 للأسعار',
        category: 'فئة س316',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 2000,
        priceCurrencyId: 1);
    await openForm(tester, PriceUpdateScreen(db: db));
    await settle(tester);
    await expectGuarded(tester,
        field: find.widgetWithText(TextField, 'النسبة بالمئة (مثال: 2.5 أو -3)'),
        content: '2.5');
  });

  testWidgets('د7/D-280: محرر مجموعة التعبئة — من أرشيف المجموعات: '
      'المحتوى يُحرس والقرار يغادر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, UnitGroupsScreen(db: db));
    await settle(tester);
    // فتح المحرر من زر «إضافة مجموعة» بالأرشيف (بابه القائم).
    await tester.tap(find.text('إضافة مجموعة'));
    await settle(tester);
    expect(find.text('مجموعة تعبئة جديدة'), findsOneWidget,
        reason: 'المحرر مفتوح من بابه القائم');
    await expectGuarded(tester,
        field: find.widgetWithText(TextFormField, 'اسم المجموعة *'),
        content: 'مجموعة للحراسة',
        landing: find.text('إضافة مجموعة'));
  });

  test('د7: حرس المصدر — النماذج العشرة بملفاتها التسعة تحرس مغادرتها '
      'بعقد واحد (D-280 — والحفظ الناجح والترحيل الناجح مسارها pop '
      'المباشر فلا يمر بالبوابة — ن-17/س322: نموذج الصناديق تاسعها '
      'كان خارج الحرس فمغادرته تفقده صمتاً)', () {
    final root = _repoRoot().path;
    for (final f in [
      'vouchers_screen.dart',
      'transfers_screen.dart',
      'stock_docs_screen.dart',
      'stock_counts_screen.dart',
      'parties_screen.dart',
      'items_screen.dart',
      'price_update_screen.dart',
      'unit_groups_screen.dart',
      'boxes_screen.dart',
    ]) {
      // س430: القراءة التلقائية تشمل الأجزاء مع الملف الرئيسي.
      final src = _libWithParts(root, f);
      expect(src.contains('PopScope<Object?>('), isTrue,
          reason: '$f: بوابة المغادرة PopScope قائمة');
      expect(src.contains('_hasUnsavedEdits'), isTrue,
          reason: '$f: حراسة المحتوى غير المحفوظ قائمة');
      expect(src.contains('confirmDiscardDraftForm'), isTrue,
          reason: '$f: نافذة القرار الموحدة تُستدعى');
      expect(src.contains('_capturePristineFormState'), isTrue,
          reason: '$f: لقطة النقاوة تُلتقط عقب التحميل');
    }
    final guard =
        File('$root/packages/app/lib/form_guard.dart').readAsStringSync();
    expect(guard.contains('S.discardEditsTitle'), isTrue,
        reason: 'نافذة القرار بلسانها العربي الموحد بس251');
  });
}
