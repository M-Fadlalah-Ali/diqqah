// اختبارات س251 — جولة المالك الرابعة على مراجعة الوثيقة التصميمية
// بأجوبته الثمانية (بنود 6 و11 و13 و17 و18 و20 و25 و28) وسطريه العامّين
// («نفذ ما هو عليه العرف» و«لكل سطر معدله يدرج في بطاقة الصنف») — تنفذ
// هذه الدفعة منها ما تعليمه مكتمل بذاته:
//
// 1. D-278 (بنده 18 بكلمته «أوافق مع استبدال رقم الفاتورة بالكمية»):
//    لسان مصدر اقتراح آخر سعر صار «الكمية X بتاريخ Y» — الكمية بوحدة
//    الإدخال وقت السطر (وحدة السعر ذاتها) بدل رقم الفاتورة.
// 2. D-280 (بنده 28 بكلمته «نفذ حماية الفقدان» وبعرفه «نفذ ما هو عليه
//    العرف»): مغادرة نموذج مستند بمحتوى غير محفوظ تُوقف على نافذة قرار
//    («متابعة التحرير»/«تجاهل والمغادرة») بنماذج الفواتير والطلبات
//    وعروض الأسعار — والنموذج النقي يغادر حراً بلا حرس.
// 3. D-279 (بنده 25 بكلمته «لا لزوم لزر العرض»): العرض المُرشَّح في
//    القائمة رُفض — فلا شيفرة له (توثيق حصراً).
//
// والبنود الخمسة الباقية (6 و11 و13 و17 و20 — «أوافق») توثقت أجوبتها
// بسجل القرارات وتنتظر عرض القائمة المعاد بناؤها قبل كودها (لا تنفذ
// بافتراض — عقد «المعاينة ثم الحكم»).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/orders_screen.dart';
import 'package:diqqah_app/quotations_screen.dart';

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
  /// المغادرة نفسها (لا اختبار الشاشة يتيمة بلا مسار عودة).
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

  testWidgets('D-280: نموذج الفاتورة النقي يغادر حراً — بلا نافذة قرار',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(
        tester, InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale));
    await settle(tester);
    // النموذج النقي (لقطة النقاوة عقب التحميل) — المغادرة حرة.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsNothing,
        reason: 'النقي لا يُحرس — العرف لا يزعج من لم يكتب شيئاً');
    expect(find.text('جذر الاختبار'), findsOneWidget,
        reason: 'عاد إلى الجذر بلا اعتراض');
  });

  testWidgets('D-280: نموذج الفاتورة بمحتوى غير محفوظ — نافذة القرار '
      'تحرس الفقدان («متابعة التحرير» ثم «تجاهل والمغادرة»)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(
        tester, InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale));
    await settle(tester);
    // محتوى غير محفوظ — كلمة في الوصف (سطر الإدخال الآدمي الأخف).
    await tester.enterText(
        find.widgetWithText(TextField, 'الوصف'), 'مذكورة للحراسة');
    await settle(tester);

    // المغادرة تُوقف على نافذة القرار.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsOneWidget,
        reason: 'حماية الفقدان: المحتوى غير المحفوظ لا يُضيع بصمت');

    // «متابعة التحرير» تبقي النموذج بلا مغادرة.
    await tester.tap(find.text('متابعة التحرير'));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsNothing,
        reason: 'نافذة القرار انغلقت والنموذج باقٍ');
    expect(find.text('جذر الاختبار'), findsNothing,
        reason: 'لم يغادر — التحرير مستمر والمذكورة باقية');
    expect(find.widgetWithText(TextField, 'الوصف'), findsOneWidget);

    // والمحاولة ثانيةً ف«تجاهل والمغادرة» تغادر بقرار صريح.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('تجاهل والمغادرة'));
    await settle(tester);
    expect(find.text('جذر الاختبار'), findsOneWidget,
        reason: 'القرار الصريح وحده يُضيع المحتوى');
  });

  testWidgets('D-280: نموذج الأمر توأم — المحتوى يُحرس والقرار يغادر',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester,
        OrderEditScreen(db: db, direction: OrderDirection.sale));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'الملاحظة (اختياري)'), 'حرس الأمر');
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsOneWidget,
        reason: 'أوامر البيع تُحرس كفواتيرها');
    await tester.tap(find.text('تجاهل والمغادرة'));
    await settle(tester);
    expect(find.text('جذر الاختبار'), findsOneWidget);
  });

  testWidgets('D-280: نموذج عرض السعر توأم — المحتوى يُحرس والقرار يغادر',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await openForm(tester, QuotationEditScreen(
      db: db,
      direction: QuotationDirection.sale,
    ));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'الملاحظة (اختياري)'), 'حرس العرض');
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsOneWidget,
        reason: 'عروض الأسعار تُحرس كتوأميها');
    await tester.tap(find.text('تجاهل والمغادرة'));
    await settle(tester);
    expect(find.text('جذر الاختبار'), findsOneWidget);
  });

  test('س251: حرس المصدر — النماذج الثلاثة تحرس مغادرتها بعقد واحد '
      '(D-280 — والحفظ الناجح مساره pop المباشر فلا يمر بالبوابة)', () {
    final root = _repoRoot().path;
    for (final f in [
      'invoices_screen.dart',
      'orders_screen.dart',
      'quotations_screen.dart',
    ]) {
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
        reason: 'نافذة القرار بلسانها العربي الموحد');
  });

  test('س251/D-278: لسان مصدر السعر بالكمية لا برقم الفاتورة — حرس المصدر',
      () {
    final root = _repoRoot().path;
    final storage =
        File('$root/packages/storage/lib/src/database.dart').readAsStringSync();
    expect(storage.contains('COALESCE(il.factor_at_entry, 1)'), isTrue,
        reason: 'الكمية تجلب بوحدة الإدخال (عامل السطر المجمّد)');
    expect(storage.contains("docLabel: 'الكمية \$qty بتاريخ \$date',"),
        isTrue,
        reason: 'س272/D-287: اللسان كمية وتاريخ بحقول صريحة للعرض '
            'والاختيار — رقم الفاتورة زال');
    final ar =
        File('$root/packages/app/lib/l10n/strings_ar.dart').readAsStringSync();
    expect(ar.contains("=> 'آخر سعر مع \${p1} — \${p2}';"), isTrue,
        reason: 'قالب العرض بلا شطر «من فاتورة» — الكمية تحل محله');
  });
}
