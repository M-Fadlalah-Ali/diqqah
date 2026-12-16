import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/settings_screen.dart';

import 'settings_sheets_helper.dart';
import 'test_guard.dart';

/// ═══ س343 (موجة م8-1 — قرار المالك س2): فحص سلامة البيانات ═══
///
/// (1) بطاقة «فحص سلامة البيانات» بقسم العمليات للمدير حصراً — آخر
///     القائمة قبل التشخيص الثابت (درس D-098: الجديد نهاية القائمة).
/// (2) قاعدة نظيفة: الفحص يُري السلامة بلا كتابة.
/// (3) بيانات قائمة سابقة للقواعد (سابقة لس2): المكرر بعد التوحيد
///     يُوصف بقرار المالك بطاقةً بطاقة، وغير المنقّى يُصلَح ببوابة
///     موافقة صريحة ثم فحص جديد يري النتيجة — فلا يُفتَّش ما لا
///     يُصلَح ولا يُصلَح ما لم يُفتَّش.
///
/// نمط القاعدة `inMemorySyncClose` وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26).
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// تمرير حتى نصٍ أسفل قائمة الإعدادات الطويلة (الدرس الموثق س35/س36)
  /// — د5 (س313): الشاشة slivers فأول Scrollable هو شاشة الإعدادات.
  Future<void> scrollToText(WidgetTester tester, String label) async {
    for (var i = 0; i < 40 && find.text(label).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pump();
    }
  }

  /// إظهار نصٍ غير مُبنى أسفل الطية بالقائمة الكسولة — غير المبني لا
  /// يوجد للباحث أصلاً (الدرس الموثق س35/س36): سحبٌ ثم ضخّات قبل النقر.
  Future<void> ensureInView(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pump();
    }
    if (finder.evaluate().isNotEmpty) {
      await tester.ensureVisible(finder.first);
      await tester.pump();
    }
  }

  Future<DiqqahDatabase> managerDb() async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final userId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(userId);
    return db;
  }

  testWidgets('قاعدة نظيفة: البطاقة للمدير آخر العمليات والفحص يُري '
      'السلامة بلا كتابة', (tester) async {
    final db = await managerDb();

    await tester.pumpWidget(MaterialApp(
      home: SettingsScreen(
        db: db,
        dbPath: '/tmp/diqqah_integrity_test/dummy.db',
        onRestored: () {},
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // د5 (س313): فتح ورقة العمليات أولاً.
    await openSettingsSheet(tester, 'العمليات');
    await scrollToText(tester, 'فحص سلامة البيانات');
    expect(find.text('فحص سلامة البيانات'), findsOneWidget,
        reason: 'س2/م8-1: البطاقة للمدير قبل التشخيص الأخير');

    await ensureInView(tester, find.text('افحص الآن'));
    await tester.tap(find.text('افحص الآن'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('بياناتك سليمة — لا مخالفات قائمة.'), findsOneWidget);
    // ولا زر إصلاح بلا مخالفة قابلة له.
    expect(find.text('إصلاح البيانات غير المنقّاة'), findsNothing);

    await tester.tap(find.text('إغلاق'));
    await tester.pump();
  });

  testWidgets('بيانات قائمة سابقة للقواعد: المكرر يُوصف وغير المنقّى '
      'يُصلَح بموافقة ثم فحص جديد يري النتيجة', (tester) async {
    final db = await managerDb();
    final unitId = await db.insertUnit(name: 'قطعة');
    // سابقة لس2 (دخلت باستيراد قديم قبل القواعد): مكرر بعد التوحيد
    // («اسمنت»/«إسمنت») واسم بعلامة غير مرئية وفراغ طرفي (D-170).
    await db.insertItem(
        sku: 'C1', name: 'اسمنت', kind: 'good', baseUnitId: unitId,
        purchasePriceMinor: 0, salePriceMinor: 0, priceCurrencyId: 1);
    await db.insertItem(
        sku: 'C2', name: 'إسمنت', kind: 'good', baseUnitId: unitId,
        purchasePriceMinor: 0, salePriceMinor: 0, priceCurrencyId: 1);
    await db.insertItem(
        sku: 'C3', name: 'شاي \u200B', kind: 'good', baseUnitId: unitId,
        purchasePriceMinor: 0, salePriceMinor: 0, priceCurrencyId: 1);

    await tester.pumpWidget(MaterialApp(
      home: SettingsScreen(
        db: db,
        dbPath: '/tmp/diqqah_integrity_test/dummy.db',
        onRestored: () {},
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await openSettingsSheet(tester, 'العمليات');
    await scrollToText(tester, 'فحص سلامة البيانات');
    await ensureInView(tester, find.text('افحص الآن'));
    await tester.tap(find.text('افحص الآن'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // الفحص وصفٌ خالص: مكرر بعد التوحيد مجموعة واحدة وغير المنقّى
    // حقل واحد — والمكرر معروض بقرار المالك بطاقةً بطاقة.
    expect(find.textContaining('مكرر بعد التوحيد: 1'), findsOneWidget);
    expect(find.textContaining('بيانات غير منقّاة: 1'), findsOneWidget);
    expect(find.textContaining('أسماء أصناف مفتاحها واحد'), findsOneWidget);
    expect(find.textContaining('علامات لا تُرى'), findsOneWidget);

    // بوابة الموافقة الصريحة (س2: إصلاح بموافقته).
    await tester.tap(find.text('إصلاح البيانات غير المنقّاة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('سيُنقّى 1 حقلاً'), findsOneWidget);
    await tester.tap(find.text('تابع الإصلاح'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // الإصلاح نُفّذ ثم فحص جديد تلقائي: المنقّى زال والمكرر باقٍ
    // بقرار المالك — فالوصف الأول زال من الذاكرة بالحوار الجديد.
    expect(find.textContaining('نُقّي 1 حقلاً'), findsOneWidget,
        reason: 'إشعار الإصلاح يذكر عدد الحقول المنقّاة');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('مكرر بعد التوحيد: 1'), findsOneWidget);
    expect(find.textContaining('بيانات غير منقّاة: 0'), findsOneWidget);

    // والقاعدة كُتبت كما وصفها الفحص: الاسم الثالث نُقّي حرفاً.
    final row = await db.customSelect(
        "SELECT name FROM items WHERE sku = 'C3'").get();
    expect(row.single.data['name'], 'شاي',
        reason: 'deepCleanStoredName: العلامة غير المرئية والفراغ جُرَّدا');

    await tester.tap(find.text('إغلاق'));
    await tester.pump();
  });
}
