import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/home_screen.dart';

import 'boot_gate.dart';
import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س405 (ب-4 — بأمر المالك «انتقل إلى تنفيذ ب-4 و ب5 معاً»):
/// قوالب السندات — الثلاثية بكل نوع بزره السفلي «سند جديد/إدخال متعدد/
/// من قالب» [قرر: الزر أسفل السجل] والتسويات وقيد اليومية «جديد» فقط
/// حالياً [قرر] وخيار حفظ المبلغ الصريح:
///
/// - زر «من قالب» أسفل سجل كل باب (المقبوضات والمدفوعات والمصاريف
///   والتحويلات) — يفتح ورقة قوالب بابه.
/// - ورقة القوالب فيها «إدارة القوالب» — وشاشة الإدارة تنشئ القالب
///   وتعدله وتحذفه، والمبلغ بلا تخزين افتراضاً بخيار صريح.
/// - استخدام القالب يفتح نموذج الإدخال معبأً (نصف جاهز).
/// - الأرشيف الجامع يصل القوالب بعرف س202 (كل شيء له بابه وفي الجامع).
/// - التسويات وقيد اليومية «جديد» فقط حالياً [قرر].
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً) —
/// بلا استيراد لشاشة القوالب (تفتح من أزرارها فتختبر بسلوكها الظاهر).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<int> _customer(DiqqahDatabase db) async => (await db
          .customSelect(
              "SELECT id FROM parties WHERE kind = 'customer' ORDER BY id LIMIT 1")
          .getSingle())
      .data['id'] as int;

  Future<String> _customerName(DiqqahDatabase db) async =>
      (await db.customSelect(
              "SELECT name FROM parties WHERE kind = 'customer' ORDER BY id LIMIT 1")
          .getSingle())
      .data['name'] as String;

  Future<int> _mainBox(DiqqahDatabase db) async => (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

  /// الجولات المهيأة سلفاً — فتح بلاطتين بجولة واحدة يهيئ المدير مرة
  /// واحدة (لا ازدواج createManagerWithPassword بقيد الوصول الفريد).
  final _setup = <DiqqahDatabase>{};

  Future<void> _managerHome(WidgetTester tester, DiqqahDatabase db) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    if (!_setup.contains(db)) {
      final id = await createManagerWithPassword(db);
      await db.setCurrentUserId(id);
      _setup.add(db);
    }
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
    ));
    await settle(tester);
  }

  /// فتح بلاطة من الرئيسية (نمط س400 القائم — بلا إدخال مباشر).
  Future<void> _openTile(WidgetTester tester, DiqqahDatabase db,
      String tile) async {
    await _managerHome(tester, db);
    await tester.scrollUntilVisible(
      find.text(tile),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(tile));
    await settle(tester);
  }

  /// التمرير إلى عنصر داخل الشاشة الطويلة (درس س396).
  Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200,
        scrollable: find.byType(Scrollable).first);
    await settle(tester);
  }

  group('س405 ب-4: الثلاثية بكل نوع — «من قالب» أسفل السجل', () {
    testWidgets('ب-4/و1: المقبوضات — الثلاثية كاملة: «سند قبض جديد» '
        'و«إدخال متعدد» و«من قالب»', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'المقبوضات');
      expect(find.text('سند قبض جديد'), findsOneWidget,
          reason: 'الزر الرئيس القائم بعينه');
      expect(find.text('إدخال متعدد'), findsOneWidget,
          reason: 'الثانوي الأول من الثلاثية (ب-2)');
      expect(find.text('من قالب'), findsOneWidget,
          reason: 'الثانوي الثاني من الثلاثية (ب-4) أسفل السجل');
    });

    testWidgets('ب-4/و2: المدفوعات والمصاريف — زر «من قالب» بأبوابهما',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'المدفوعات');
      expect(find.text('من قالب'), findsOneWidget,
          reason: 'المدفوعات من الثلاثية (سند دفع جديد/إدخال متعدد/من قالب)');
      await tester.pageBack();
      await settle(tester);

      await _openTile(tester, db, 'المصاريف');
      expect(find.text('من قالب'), findsOneWidget,
          reason: 'المصاريف من الثلاثية (سند صرف جديد/إدخال متعدد/من قالب)');
    });

    testWidgets('ب-4/و3: التحويلات — الثلاثية (تحويل جديد/إدخال متعدد/'
        'من قالب)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'التحويلات');
      expect(find.text('تحويل جديد'), findsOneWidget);
      expect(find.text('إدخال متعدد'), findsOneWidget,
          reason: 'الكلفة زر لا غير (ب-3)');
      expect(find.text('من قالب'), findsOneWidget,
          reason: 'التحويلات من الثلاثية المعتمدة');
    });

    testWidgets('ب-4/و4: التسويات وقيد اليومية «جديد» فقط حالياً [قرر] '
        '— لا «من قالب» ولا «إدخال متعدد»', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'التسويات');
      expect(find.text('تسوية جديدة'), findsOneWidget,
          reason: 'بابها بإنشائه المفرد القائم');
      expect(find.text('من قالب'), findsNothing,
          reason: 'التسويات «جديد» فقط حالياً [قرر]');
      await tester.pageBack();
      await settle(tester);

      await _openTile(tester, db, 'قيد اليومية');
      expect(find.text('من قالب'), findsNothing,
          reason: 'قيد اليومية «جديد» فقط حالياً [قرر]');
    });

    testWidgets('ب-4/و5: الأرشيف الجامع — لا «من قالب» بزره وبابه '
        'القوالب بعرف س202', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'السندات');
      expect(find.text('من قالب'), findsNothing,
          reason: 'السندات الجامع «سند جديد» فقط (س393)');
      // عرف س202: القوالب مجتمعة بالجامع — إدارتها مفتوحة منه.
      await tester.tap(find.byKey(const Key('vouchers_templates_manage')));
      await settle(tester);
      expect(find.text('إدارة القوالب'), findsOneWidget,
          reason: 'الجامع يصل القوالب بعرف س202');
    });
  });

  group('س405 ب-4: ورقة القوالب وشاشة الإدارة', () {
    testWidgets('ب-4/و6: «من قالب» يفتح ورقة قوالب بابه — وبها '
        '«إدارة القوالب»', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);

      await _openTile(tester, db, 'المقبوضات');
      await tester.tap(find.text('من قالب'));
      await settle(tester);
      // الورقة فارغة أولاً — رسالة إرشاد وزر الإدارة.
      expect(find.text('إدارة القوالب'), findsOneWidget,
          reason: 'زر الإدارة بورقة القوالب (س392)');

      await tester.tap(find.text('إدارة القوالب'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('قالب جديد'), findsOneWidget,
          reason: 'زر إنشاء القالب بشاشة الإدارة');
    });

    testWidgets('ب-4/و7: إنشاء قالب — الاسم والباب والصندوق والجهة '
        'والمبلغ بلا تخزين افتراضاً (خيار صريح)', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final partyName = await _customerName(db);
      // فتح شاشة الإدارة من باب المقبوضات.
      await _openTile(tester, db, 'المقبوضات');
      await tester.tap(find.text('من قالب'));
      await settle(tester);
      await tester.tap(find.text('إدارة القوالب'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.text('قالب جديد'));
      await settle(tester);
      await _scrollTo(tester, find.byKey(const Key('template_name_field')));
      await tester.enterText(
          find.byKey(const Key('template_name_field')), 'قبض الزبون الدائم');
      // الصندوق أول الصناديق والجهة المختارة من المنسدلين.
      await _scrollTo(tester, find.byKey(const Key('template_party_field')));
      await tester.tap(find.byKey(const Key('template_party_field')));
      await settle(tester);
      await tester.tap(find.text(partyName).last);
      await settle(tester);
      // خيار حفظ المبلغ الصريح غير معلَّم افتراضاً.
      final saveAmount = find.byKey(const Key('template_save_amount'));
      await _scrollTo(tester, saveAmount);
      expect(
          tester.widget<Checkbox>(find.descendant(
                  of: saveAmount, matching: find.byType(Checkbox))).value,
          false,
          reason: 'بلا تخزين افتراضاً [قرر]');
      await tester.tap(find.text('حفظ القالب'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 600));
      expect(
          find.descendant(
              of: find.byKey(const Key('template_row_1')),
              matching: find.text('قبض الزبون الدائم')),
          findsOneWidget,
          reason: 'القالب ظهر بقائمة الإدارة');
      // والمبلغ خاوٍ في التخزين (بلا تخزين افتراضاً).
      final stored = (await db.customSelect(
        'SELECT amount_doc_minor AS a FROM voucher_templates '
        'WHERE is_deleted = 0',
      ).getSingle());
      expect(stored.data['a'], isNull,
          reason: 'خيار حفظ المبلغ الصريح خاوٍ افتراضاً');
    });

    testWidgets('ب-4/و8: استخدام القالب يفتح النموذج معبأً (نصف جاهز) '
        '— والمحفوظ الصريح يعبأ معه', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final party = await _customer(db);
      final box = await _mainBox(db);
      final partyName = await _customerName(db);
      await db.createVoucherTemplate(VoucherTemplateDraft(
          door: VoucherTemplateDoor.receipts,
          name: 'قبض الزبون الدائم',
          cashBoxId: box,
          partyId: party,
          narration: 'تحصيل دوري',
          amountDocMinor: 3000));

      await _openTile(tester, db, 'المقبوضات');
      await tester.tap(find.text('من قالب'));
      await settle(tester);
      expect(find.text('قبض الزبون الدائم'), findsOneWidget,
          reason: 'قالب الباب بورقته');
      await tester.tap(find.text('قبض الزبون الدائم'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 600));
      // النموذج المفرد معبأً: الجهة والمبلغ والوصف (خيار صريح خُزن).
      expect(find.textContaining(partyName), findsWidgets,
          reason: 'الطرف الثاني معبأ — بصيغة عرضه المركبة رقمه ورصيده');
      expect(find.text('3,000'), findsOneWidget,
          reason: 'تعبئة النموذج خام بقالبه — بعالم وحدات السند الخام '
              '(مدخلات السند لم تهاجر — دين س464)');
      // حقل الوصف عميق بالنموذج — يُبنى بتمريره (قائمة كسولة) فيقاس
      // بعده بعرف النماذج الطويلة (س316: widgetWithText).
      await _scrollTo(
          tester, find.widgetWithText(TextField, 'الوصف (اختياري)'));
      expect(find.text('تحصيل دوري'), findsOneWidget,
          reason: 'الملاحظة معبأة');
    });

    testWidgets('ب-4/و9: تعديل القالب يغيّر اسمه — والحذف يزيله',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      await seedKnownCycle(db);
      final party = await _customer(db);
      final box = await _mainBox(db);
      await db.createVoucherTemplate(VoucherTemplateDraft(
          door: VoucherTemplateDoor.receipts,
          name: 'للتعديل',
          cashBoxId: box,
          partyId: party));

      await _openTile(tester, db, 'المقبوضات');
      await tester.tap(find.text('من قالب'));
      await settle(tester);
      await tester.tap(find.text('إدارة القوالب'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('للتعديل'));
      await settle(tester);
      await _scrollTo(tester, find.byKey(const Key('template_name_field')));
      await tester.enterText(
          find.byKey(const Key('template_name_field')), 'بعد التعديل');
      await tester.tap(find.text('حفظ القالب'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 600));
      expect(
          find.descendant(
              of: find.byKey(const Key('template_row_1')),
              matching: find.text('بعد التعديل')),
          findsOneWidget,
          reason: 'الاسم الجديد بالقائمة');

      // الحذف بتأكيد.
      await tester.tap(find.byKey(const Key('template_delete_1')));
      await settle(tester);
      await tester.tap(find.text('حذف'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('template_row_1')), findsNothing,
          reason: 'القالب حذف من القائمة');
    });
  });
}
