// اختبارات س322 الواجهية (موجة «ثانياً» — المكاسب السريعة من تصحيحات
// المراجعة المستقلة الموحدة v2.00 — عرف بوابات المستشار):
//   - ن-17 (D-280/س316): نموذج تحرير الصناديق كان خارج حرس فقدان
//     البيانات — كتابة اسم صندوق ثم زر الرجوع كانت تفقده صمتاً (عين
//     صنف علة س251/D-280 المعالجة بعقد PopScope الموحد). البوابة هنا:
//     المغادرة بمحتوى غير محفوظ تفتح نافذة القرار (والفراغ يخرج ساكناً).
//   - ن-20: النصوص المأسورة بلغة الإقلاق — أربعة مواضع رصدها التقرير
//     وأحد عشر من جنسها رصدناها معها (قوائم الأعمدة المسماة) صارت
//     كلها getters تُبنى عند القراءة فتتبدل حيةً بتبديل اللغة (س238).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/boxes_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';


/// فتح نموذج الصندوق كمسار ملاحي فوقه زر رجوع (عرف بوابة المغادرة).
Future<void> _openBoxForm(WidgetTester tester, DiqqahDatabase db) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => BoxEditScreen(db: db))),
            child: const Text('افتح النموذج'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('افتح النموذج'));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('ن-17 البوابة — مغادرة نموذج الصندوق بمحتوى غير محفوظ '
      'تفتح نافذة القرار لا الفقدان الصامت', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await _openBoxForm(tester, db);

    // كتابة اسم صندوق (محتوى غير محفوظ — عين علة ن-17).
    await tester.enterText(
        find.widgetWithText(TextField, S.boxesNameField), 'صندوق الليل');
    await tester.pump();

    // المغادرة (زر الرجوع): بوابة الحرس تفتح نافذة القرار — لا خروج.
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(S.discardEditsTitle), findsOneWidget,
        reason: 'ن-17: نموذج الصناديق محروس — القرار للمالك لا الفقد');
    // والاسم ما زال في الحقل (لم يُفقد).
    expect(find.text('صندوق الليل'), findsOneWidget);

    // قرار الإبقاء: البقاء في النموذج بالمحتوى سليماً.
    await tester.tap(find.text(S.keepEditingAction));
    await tester.pump();
    expect(find.text('صندوق الليل'), findsOneWidget);

    // ثم القرار بالخروج: التأكيد يغلق فعلاً (البوابة لا تحبس).
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text(S.discardAndLeaveAction));
    await tester.pumpAndSettle();
    expect(find.text('صندوق الليل'), findsNothing,
        reason: 'قرار التخلص ينفذ — البوابة سؤال لا سجن');
  });

  testWidgets('ن-17 — النموذج الفارغ يخرج ساكناً بلا نافذة (البوابة '
      'على المحتوى لا على الخروج)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await _openBoxForm(tester, db);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(S.discardEditsTitle), findsNothing,
        reason: 'لا محتوى غير محفوظ فلا نافذة قرار — الخروج ساكت');
  });

  test('ن-20 حرس المصدر — النصوص المأسورة صارت getters حية: المواضع '
      'الأربعة المرصودة وأشباهها الأحد عشر (س238: تبديل اللغة حياً)', () {
    final root = _repoRoot();
    // المواضع الأربعة من التقرير (ن-20):
    final invoices =
        File('$root/packages/app/lib/invoices_screen.dart').readAsStringSync();
    expect(invoices.contains('static List<String> get _archiveColumns'), isTrue,
        reason: 'ن-20: أعمدة أرشيف الفواتير getter حي');
    // س429 (الخطوة 8-ب/3): مكتبة التقارير قُسِّمت أجزاءً (part) فأعمدة
    // حركة المستند صارت بجزء المخزون — فالحارس يقرأ الأجزاء مع ملفها
    // الرئيسي فتبقى العلة واحدة.
    final reports = [
      File('$root/packages/app/lib/reports_screen.dart').readAsStringSync(),
      for (final part in const [
        'reports_trial.part.dart',
        'reports_receivables.part.dart',
        'reports_journal.part.dart',
        'reports_income.part.dart',
        'reports_inventory.part.dart',
        'reports_tax.part.dart',
      ])
        File('$root/packages/app/lib/$part').readAsStringSync(),
    ].join('\n');
    expect(reports.contains('static List<String> get _movementColumns'), isTrue,
        reason: 'ن-20: أعمدة حركة المستند getter حي');
    final contextMenu =
        File('$root/packages/app/lib/context_menu.dart').readAsStringSync();
    expect(contextMenu.contains('String get kCopyIdLabel'), isTrue,
        reason: 'ن-20: لسان نسخ المعرف getter حي');
    expect(contextMenu.contains('String get kCopiedSnack'), isTrue,
        reason: 'ن-20: بشارة النسخ getter حي');
    final currencyDisplay = File('$root/packages/app/lib/currency_display.dart')
        .readAsStringSync();
    expect(
        currencyDisplay
            .contains('Map<String, String> get _kCurrencySymbols'),
        isTrue,
        reason: 'ن-20: خريطة رموز العملات getter حي (اختصار الليرة يتبدل)');

    // وبقية جنسها: لا static final بمحتوى نصي مترجم يبقى بالقشرة.
    for (final f in [
      'vouchers_screen.dart',
      'quotations_screen.dart',
      'orders_screen.dart',
      'delivery_screen.dart',
      'bank_recon_screen.dart',
      'reports_screen.dart',
      'invoices_screen.dart',
    ]) {
      // س428 (الخطوة 8-ب/2) وس429 (الخطوة 8-ب/3): مكتبتا السندات
      // والتقارير قُسِّمتا أجزاءً (part) فالنفي يشمل أجزاءهما مع ملفيهما
      // الرئيسيين كي لا يختبئ أسير خلف الجزء.
      final src = [
        File('$root/packages/app/lib/$f').readAsStringSync(),
        if (f == 'vouchers_screen.dart')
          for (final part in const [
            'vouchers_share.part.dart',
            'vouchers_tab.part.dart',
            'vouchers_detail.part.dart',
            'voucher_edit.part.dart',
            'transfer_edit.part.dart',
            'adjustment_edit.part.dart',
          ])
            File('$root/packages/app/lib/$part').readAsStringSync(),
        if (f == 'reports_screen.dart')
          for (final part in const [
            'reports_trial.part.dart',
            'reports_receivables.part.dart',
            'reports_journal.part.dart',
            'reports_income.part.dart',
            'reports_inventory.part.dart',
            'reports_tax.part.dart',
          ])
            File('$root/packages/app/lib/$part').readAsStringSync(),
      ].join('\n');
      expect(RegExp(r'static\s+final\s+(List<String>\s+)?_\w+\s*=\s*\[').hasMatch(src),
          isFalse,
          reason: '$f: بقيت قائمة مأسورة بلغة الإقلاق (ن-20)');
    }
  });
}

String _repoRoot() {
  var dir = Directory.current.path;
  while (true) {
    if (File('$dir/README.md').existsSync() &&
        Directory('$dir/packages').existsSync()) {
      return dir;
    }
    final parent = Directory(dir).parent.path;
    if (parent == dir) break;
    dir = parent;
  }
  return Directory.current.path;
}
