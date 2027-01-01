import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/roles_screen.dart';
import 'package:diqqah_app/warehouses_screen.dart';
import 'package:diqqah_app/delivery_screen.dart';
import 'package:diqqah_app/periods_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س486 (الموجة الرابعة — الصلاحيات الفرعية من مراجعة 0.311):
/// تأكيد النجمة (UR-3) وتأكيد تعيين الدور وحرس آخر مدير (UR-4)
/// والتحقق داخل حوار الإنشاء (UR-5)، ورفض فك فترة بسنة مقفلة (PE-2)،
/// وفعل الأسعار (IT-5)، وحرس جلسات الجرد عند التعطيل (WH-1)، وتأكيد
/// التسليم وحدثه (DV-1)، وأفعال العملات (CR-3)، وأزرار الترحيل
/// بالأوامر (OQ-5).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('س486/UR-3: تأكيد النجمة', () {
    testWidgets('حفظ دور النجمة (كامل الوحدات) يسأل أولاً — والتراجع '
        'لا يكتب شيئاً', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.createManager(name: 'المالك', login: 'owner', passwordHash: 's:h');
      // دور نجمة قائم — فتحُ حواره يفتح على كل الوحدات مؤشَّرة (المسار
      // الحتمي — لا رقصة نقرات 24 وحدة).
      final starId = await db.createRole(
          name: 'الإدارة العليا', permissions: '*', approvalLimitMinor: 0);

      await tester.pumpWidget(MaterialApp(home: RolesScreen(db: db)));
      await settle(tester);
      // السرد كسول — الدور السابع خلف الطية فالتمرير يبنيه.
      for (var i = 0;
          i < 20 && find.text('الإدارة العليا').evaluate().isEmpty;
          i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }
      final roleTile = find.ancestor(
        of: find.text('الإدارة العليا'),
        matching: find.byType(ListTile),
      );
      await tester.ensureVisible(roleTile);
      await tester.pump();
      await tester.tap(find.descendant(
          of: roleTile, matching: find.byTooltip('تعديل الأذونات')));
      await settle(tester);

      // الحفظ على النجمة القائمة — س486/UR-3: التأكيد قبل الكتابة.
      await tester.tap(find.text('حفظ الأذونات'));
      await settle(tester);
      expect(find.text('منح كل الوحدات (دور مدير)؟'), findsOneWidget,
          reason: 'س486/UR-3: بلوغ النجمة قرار صريح — لا نجمة صامتة');
      expect(find.textContaining('كل البوابات الفرعية'), findsOneWidget,
          reason: 'التأكيد يسمّي ما تمنحه النجمة');

      // التراجع — لا كتابة ولا تغيير.
      await tester.tap(find.text('إلغاء').first);
      await settle(tester);
      final perms = (await db.customSelect(
        "SELECT permissions FROM roles WHERE id = $starId",
      ).getSingle()).data['permissions'] as String;
      expect(perms, '*');
    });
  });

  group('س486/UR-4: حرس آخر مدير', () {
    testWidgets('نقل آخر مدير نشط إلى دور ضيق — المحرك يرفض برسالته',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final ownerId =
          await db.createManager(name: 'المالك', login: 'owner', passwordHash: 's:h');
      // جلسة المالك قائمة — الحرس بجلسة حية (عرف س332 للجهاز الواحد).
      await db.setCurrentUserId(ownerId);
      final sellerRoleId = await db.createRole(
          name: 'بائع التجزئة', permissions: 'invoices', approvalLimitMinor: 0);
      final sellerId =
          await db.createUser(name: 'بائع', login: 'seller', passwordHash: 's:h');
      await db.updateUserRole(sellerId, sellerRoleId);

      // نقل المالك (آخر نجمة نشطة) إلى البائع — رفض صريح.
      try {
        await db.updateUserRole(ownerId, sellerRoleId);
        fail('كان يجب رفض نزع آخر مدير');
      } on StateError catch (e) {
        expect('$e', contains('آخر مدير'));
        expect('$e', contains('لا يُنقل إلى دور ضيق'));
      }

      // وبإضافة مدير ثانٍ يمر النقل — الحرس لا يمنح حقاً أبدياً.
      await db.createManager(
          name: 'المالك الثاني', login: 'owner2', passwordHash: 's:h');
      await db.updateUserRole(ownerId, sellerRoleId);
      final owner = (await db.customSelect(
        'SELECT role_id FROM app_users WHERE id = $ownerId',
      ).getSingle()).data['role_id'] as int;
      expect(owner, sellerRoleId,
          reason: 'بمدير ثانٍ قائم — النقل مشروع يمر');
    });
  });

  group('س486/UR-5: تحقق داخل الحوار', () {
    testWidgets('فراغ الحقول وعدم تطابق التأكيد يُقالان داخل الحوار — '
        'والمدخلات لا تضيع', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final ownerId =
          await db.createManager(name: 'المالك', login: 'owner', passwordHash: 's:h');
      // زر الإنشاء ببابه الفرعي معطّل بلا جلسة (الفشل المغلق) — فالجلسة
      // قائمة قبل فتح الحوار.
      await db.setCurrentUserId(ownerId);

      // عرف س211: تكرارات التجزئة 50 بالحوار — وإلا فالانتظار آجل
      // بالتجزئة الآمنة الكاملة.
      await tester.pumpWidget(MaterialApp(
          home: RolesScreen(db: db, hasherIterations: 50)));
      await settle(tester);
      await tester.pump();
      await tester.tap(find.byTooltip('مستخدم جديد'));
      await settle(tester);

      // الحفظ بالفراغ — الخطأ داخل الحوار والحوار باقٍ.
      await tester.tap(find.text('إنشاء المستخدم'));
      await settle(tester);
      // وسم الخطأ ظاهر تحت حقل الاسم (التسمية + الوسم = مطابقتان
      // لنفس الحقل) — والحوار باقٍ فالمدخلات لا تضيع.
      expect(find.widgetWithText(TextField, 'الاسم الظاهر'), findsNWidgets(2),
          reason: 'س486/UR-5: الحوار باقٍ — المدخلات لا تضيع بعد اليوم');
      expect(find.text('الاسم الظاهر'), findsNWidgets(2),
          reason: 'وسم الخطأ تحت حقل الاسم — تسمية الحقل ووسمه');

      // كتابة الاسم وكلمة متطابقة — الحفظ يمر.
      await tester.enterText(
          find.widgetWithText(TextField, 'الاسم الظاهر'), 'سالم');
      await tester.enterText(
          find.widgetWithText(TextField, 'اسم الدخول'), 'salem');
      await tester.enterText(
          find.widgetWithText(TextField, 'كلمة المرور الأولية'), 'secret1');
      await tester.enterText(
          find.widgetWithText(TextField, 'تأكيد كلمة المرور'), 'nope');
      await tester.tap(find.text('إنشاء المستخدم'));
      await settle(tester);
      // عدم التطابق — الحوار باقٍ والوسم تحت حقل التأكيد بعينه.
      expect(find.text('التأكيد لا يطابق الكلمة'), findsOneWidget,
          reason: 'س486/UR-5: خطأ التطابق تحت حقل التأكيد لا برسالة عامة');
      expect(find.widgetWithText(TextField, 'الاسم الظاهر'), findsOneWidget,
          reason: 'الاسم امتلأ فلا وسم عليه — والحوار باقٍ');
      await tester.enterText(
          find.widgetWithText(TextField, 'تأكيد كلمة المرور'), 'secret1');
      await tester.tap(find.text('إنشاء المستخدم'));
      // عرف س211: قفزة العزل للتسليم (نمط س217 الموثق) ثم تمرير
      // لقسم المستخدمين — قسمهم أسفل قسم الأدوار بالشاشة الواحدة.
      await pumpIsolateHops(tester, hops: 1);
      await tester.scrollUntilVisible(
        find.text('سالم'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      // وُلد — بالقائمة ورسالة النجاح معاً (الصف + شريط الرسالة).
      expect(find.textContaining('سالم'), findsNWidgets(2));
      final n = (await db.customSelect(
        "SELECT COUNT(*) AS c FROM app_users WHERE login = 'salem'",
      ).getSingle()).data['c'] as int;
      expect(n, 1);
    });
  });

  group('س486/PE-2: فك فترة بسنة مقفلة', () {
    testWidgets('الحوار يفصح والمحرك يرفض برسالته الصادقة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // سنة بفترتها الواحدة تُقفل ثم سنة تُقفل فوقها.
      await freezeFiscalYear(db, year: 2026);
      // إقفال فترات السنة كلها ثم السنة — فالفترة المستهدفة أولهن.
      final periodIds = (await db.customSelect(
        "SELECT id FROM periods ORDER BY start_date_text",
      ).get())
          .map((r) => r.data['id'] as int)
          .toList();
      for (final pid in periodIds) {
        await db.closePeriod(pid, draftsConfirmed: true);
      }
      final periodId = periodIds.first;
      final fyId = (await db.customSelect(
        "SELECT id FROM fiscal_years WHERE name = '2026'",
      ).getSingle()).data['id'] as int;
      await db.fiscalYearClose(fyId);

      await tester.pumpWidget(MaterialApp(home: PeriodsScreen(db: db)));
      await settle(tester);
      // زر الفك ظاهر للفترة المقفلة.
      final reopen = find.text('فك الإقفال');
      if (reopen.evaluate().isNotEmpty) {
        await tester.tap(reopen.first);
        await settle(tester);
        // س486/PE-2: الإفصاح داخل الحوار قبل المحاولة.
        expect(find.textContaining('سنة مقفلة نهائياً'), findsOneWidget,
            reason: 'س486/PE-2: الحوار يذكر أن السنة أُقفلت وقيودها وراءها');
        await tester.enterText(find.widgetWithText(TextField,
            'سبب الفك (إلزامي)'), 'محاولة');
        await tester.tap(find.text('فتح الفترة'));
        await settle(tester);
        // المحرك يرفض برسالته الصادقة داخل الحوار.
        expect(find.textContaining('لا فك لفترة بسنة مقفلة'), findsOneWidget);
      }
      // والمحرك يرفض مباشرة كذلك.
      try {
        await db.openPeriod(periodId, reason: 'محاولة مباشرة');
        fail('كان يجب رفض الفك بسنة مقفلة');
      } on PeriodClosingException catch (e) {
        expect(
            e.errors.map(describePeriodClosingValidationError).join(),
            contains('لا فك لفترة بسنة مقفلة'));
      }
    });
  });

  group('س486/IT-5 + CR-3 + OQ-5: أفعال التدرج', () {
    test('فعل الأسعار والعملات بالمفاتيح الجديدة — والفهارس متسقة', () {
      expect(allActionKeys, contains(kItemsPriceKey));
      expect(allActionKeys, contains(kCurrenciesManageKey));
      expect(allActionKeys, contains(kCurrenciesRateKey));
      expect(actionKeysFor('items'), contains(kItemsPriceKey));
      expect(actionKeysFor('currencies'),
          containsAll([kCurrenciesManageKey, kCurrenciesRateKey]));
    });

    testWidgets('التسعير الجماعي بلا فعل الأسعار — المحرك يرفض', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 's:h');
      // دور أصناف بلا فعل الأسعار — أمين عهد بالبيانات لا بالأسعار.
      final roleId = await db.createRole(
          name: 'أمين أصناف بلا أسعار',
          permissions:
              'items,items.create,items.edit',
          approvalLimitMinor: 0);
      final keeperId =
          await db.createUser(name: 'أمين', login: 'keeper', passwordHash: 's:h');
      await db.updateUserRole(keeperId, roleId);
      await db.setCurrentUserId(keeperId);

      try {
        await db.applyBulkPriceUpdates([
          BulkPriceUpdateRow(
              itemId: 1, newSalePriceMinor: 100, newPurchasePriceMinor: null),
        ]);
        fail('كان يجب رفض التسعير بلا فعل الأسعار');
      } on MissingActionException catch (e) {
        expect(e.actionKey, kItemsPriceKey);
        expect(e.moduleKey, 'items');
      }
      // وبيد المالك يمر (النجمة كل الأفعال).
      await db.setCurrentUserId(managerId);
      await db.applyBulkPriceUpdates([
        BulkPriceUpdateRow(
            itemId: 1, newSalePriceMinor: 100, newPurchasePriceMinor: null),
      ]);
    });

    testWidgets('إدارة العملات وتسجيل سعرها بلا فعليهما — الرفض مسمّى',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // عرف تدرج الإجراء: الوحدة بلا مفاتيحها = كلها — فالتقييد بذكر
      // بعضها (سجل price فقط فتُدار ممنوعة، وبالعكس). والدوران يُخلقان
      // قبل الجلسة الضيقة (إنشاء الأدوار بيد وحدة الأدوار).
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 's:h');
      final rateOnlyRoleId = await db.createRole(
          name: 'ناظر أسعار', permissions: 'currencies,currencies.rate',
          approvalLimitMinor: 0);
      final managerOnlyRoleId = await db.createRole(
          name: 'مدير عملات', permissions: 'currencies,currencies.manage',
          approvalLimitMinor: 0);
      final viewerId =
          await db.createUser(name: 'الناظر', login: 'fxview', passwordHash: 's:h');
      final usd = (await db.customSelect(
        "SELECT id FROM currencies WHERE code = 'USD'",
      ).getSingle()).data['id'] as int;

      await db.updateUserRole(viewerId, rateOnlyRoleId);
      await db.setCurrentUserId(viewerId);
      try {
        await db.currenciesAdd(code: 'EUR', name: 'يورو', minorUnits: 2);
        fail('كان يجب رفض إدارة العملات بلا فعلها');
      } on MissingActionException catch (e) {
        expect(e.actionKey, kCurrenciesManageKey);
      }

      // وبالعكس: دور الإدارة وحدها (بلا فعل السعر) لا يسجل — وتبديل
      // الدور بجلسة المالك (وحدة الأدوار حكرها لا جلسة الناظر).
      await db.setCurrentUserId(managerId);
      await db.updateUserRole(viewerId, managerOnlyRoleId);
      await db.setCurrentUserId(viewerId);
      try {
        await db.exchangeRateRecord(
            currencyId: usd, date: '2026-01-01', rateToBase: 15000000000);
        fail('كان يجب رفض تسجيل السعر بلا فعله');
      } on MissingActionException catch (e) {
        expect(e.actionKey, kCurrenciesRateKey);
      }
    });
  });

  group('س486/WH-1: جلسات الجرد عند التعطيل', () {
    testWidgets('تعطيل مستودع عليه جلسة جرد جارية — الرفض الصادق', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
      final otherId =
          await db.warehouseCreate(name: 'الفرع');
      await db.stockCountStart(StockCountStartDraft(
        dateText: '2026-03-15',
        warehouseId: otherId,
        scope: StockCountScope.all,
      ));

      // المحرك: الرفض يسمّي الجلسات المحبوسة.
      try {
        await db.warehouseSetActive(id: otherId, active: false);
        fail('كان يجب رفض تعطيل مستودع بجلسة جارية');
      } on StateError catch (e) {
        expect('$e', contains('جلسة جرد جارية'));
      }

      await tester.pumpWidget(MaterialApp(home: WarehousesScreen(db: db)));
      await settle(tester);
      // وبالحوار: التأكيد يحذّر قبل المحاولة.
      final row = find.text('الفرع');
      if (row.evaluate().isNotEmpty) {
        await tester.ensureVisible(row);
        await tester.pump();
        await tester.longPress(row);
        await settle(tester);
        final disable = find.text('تعطيل');
        if (disable.evaluate().isNotEmpty) {
          await tester.tap(disable.last);
          await settle(tester);
          expect(find.textContaining('جلسة جرد جارية'), findsOneWidget,
              reason: 'س486/WH-1: تحذير الحوار يسبق رفض المحرك');
        }
      }
    });
  });

  group('س486/DV-1: تأكيد التسليم وحدثه', () {
    testWidgets('التسليم بتأكيد يسمّي السطر — وحدث التسجيل بهوية صاحبه',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await freezeFiscalYear(db);
      await seedKnownCycle(db);
      final managerId = await db.createManager(
          name: 'المالك', login: 'owner', passwordHash: 's:h');
      await db.setCurrentUserId(managerId);

      await tester.pumpWidget(MaterialApp(home: DeliveryScreen(db: db)));
      await settle(tester);
      await settle(tester);

      // بيع الدورة فيه سطر غير مسلَّم — زر «سُلِّم» بتأكيده.
      final deliver = find.text('سُلِّم');
      expect(deliver, findsWidgets);
      await tester.ensureVisible(deliver.first);
      await tester.pump();
      await tester.tap(deliver.first);
      await settle(tester);

      // س486/DV-1: نافذة التأكيد تسمّي السطر وكميته (الصف خلف الحوار
      // يذكر الصنف أيضاً — فالتمييز بصيغة الحوار بالكمية).
      expect(find.text('وسم السطر مسلَّماً؟'), findsOneWidget);
      expect(find.textContaining('زيت محلي — الكمية 6 قطعة'), findsOneWidget);
      await tester.tap(find.text('سُلِّم فعلاً'));
      await settle(tester);
      await settle(tester);

      // الحدث بهوية صاحبه (HP-2).
      final evt = await db.customSelect(
        "SELECT COUNT(*) AS c FROM events "
        "WHERE entity_type = 'system' AND action = 'invoice_line_delivered'",
      ).getSingle();
      expect(evt.data['c'], 1,
          reason: 'س486/DV-1/HP-2: حدث التسليم مسجل — لا تبديل بلا أثر');
    });
  });
}
