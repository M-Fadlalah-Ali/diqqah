import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/vouchers_screen.dart';

import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 ذاته.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س440 (التحويل بين عملتين — جولة الواجهة): نموذج التحويل
/// حين تختلف عملتا الصندوقين — رِجل الاستقبال تظهر بلسانها (المبلغ
/// المستلَم بعملة صندوق الاستقبال ولقطة صرفه) مع معاينة فرق الصرف
/// (الخسارة 55) — وبعملة واحدة النموذج كما كان بلا رِجل.
void main() {
  installTestTimeoutGuard();

  /// فتح النموذج فوق جذر بسيط — نمط س316.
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
    await tester.pumpAndSettle();
  }

  testWidgets('س440: بالعملتين المختلفتين — رِجل الاستقبال بلسانها '
      'ومعاينة الخسارة على 55', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final usdId = (await (db.customSelect(
      "SELECT id FROM currencies WHERE code = 'USD'",
    ).getSingle())).data['id'] as int;
    await db.createCashBox(name: 'صندوق الدولار', currencyId: usdId);

    await openForm(tester, TransferEditScreen(db: db));
    await settle(tester);

    // المرسل الافتراضي الرئيسي (بالأساس) والمستقبِل الافتراضي صندوق
    // الدولار (الصندوق الثاني) — فالخلط قائم من الفتح دون لمس القوائم.
    // رِجل الاستقبال ظهرت بلسانها: المبلغ المستلَم بلسان الدولار
    // ولقطة صرفه — ولسان الإرسال بلسان عملة المرسل.
    expect(find.text(S.vouchersTransferSentAmountLabel('SYP')),
        findsOneWidget,
        reason: 'س440: لسان الإرسال بعملة صندوق المرسل');
    expect(
        find.text(S.vouchersTransferReceivedAmountLabel('USD')), findsOneWidget,
        reason: 'س440: رِجل الاستقبال بلسان عملة صندوق الاستقبال');
    expect(find.text(S.vouchersTransferToRateHint('USD')), findsOneWidget);

    // الحقول بالترتيب: التاريخ (0) فالمبلغ (1) فرِجل الاستقبال (2)
    // فلقطة الاستقبال (3) فالبيان (4) — المرسل بالأساس فلا لقطة له.
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(5));
    // س469: المبلغان بلسان الإنسان (المُرسَل 15,000 والمستقبَل 0.95)
    // واللقطة كما كانت بلسانها.
    await tester.enterText(fields.at(1), '15,000');
    await tester.enterText(fields.at(2), '0.95');
    await tester.enterText(fields.at(3), '15000');
    await settle(tester);

    // المعاينة: المكافئ المستقبِل 14,250.00 دون المرسَل 15,000.00 —
    // خسارة 750.00 تُقيد آلياً على 55.
    expect(
        find.textContaining(S.vouchersTransferFxDiffLoss('750.00')),
        findsOneWidget,
        reason: 'س440: معاينة الخسارة تُرى قبل الحفظ');
  });

  testWidgets('س440: بالعملة الواحدة على الطرفين — لا رِجل استقبال '
      '(النموذج كما كان)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.createCashBox(name: 'صندوق فرعي', currencyId: 1);

    await openForm(tester, TransferEditScreen(db: db));
    await settle(tester);

    // المرسل الرئيسي والمستقبِل الصندوق الفرعي — كلاهما بالأساس فلا خلط.
    // بلسان واحد لا رِجل استقبال: ثلاثة حقول نصية حصراً (التاريخ
    // والمبلغ والبيان) — ولسان المبلغ القائم حرفاً وبلا معاينة فرق.
    expect(find.byType(TextField), findsNWidgets(3),
        reason: 'س440: بعملة واحدة لا حقلي الاستقبال');
    expect(find.text(S.vouchersAmountLabel), findsOneWidget);
    expect(find.textContaining('فرق الصرف'), findsNothing);
  });
}
