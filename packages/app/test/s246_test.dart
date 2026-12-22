// اختبارات س246 — واجهة عروض الأسعار بيعاً وشراءً (docs/21 — التنفيذ
// بكلمة المالك «بالنسبة للمعلق اقترح علي في التنفيذ وأنا أراجعك»):
// «اليوم» افتراض السجل (D-261 توحيداً مع سجلّي الفواتير والطلبات)،
// والسطر الأول بالرقم/الحالة والتاريخ والمجموع بعملته (D-260/D-262)،
// والصلاحية بمدخل الأيام والانتهاء المحسوب المعروض لحظياً (D-264).
//
// نمط القاعدة `inMemorySyncClose` حصراً وضخات محدودة و«فكّ التركيب قبل
// الضخ الثاني» (درس س245 الموثق) والنصوص الفريدة لا الاشتراكات.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/quotations_screen.dart';
import 'package:diqqah_app/date_picker.dart' show DiqqahRangePreset;

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// موعد اليوم بصيغة YYYY-MM-DD — الافتراض نفسه الذي يملأ الحقول.
  String todayIso() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .toIso8601String()
        .substring(0, 10);
  }

  String isoPlusDays(String base, int days) => DateTime.parse(base)
      .add(Duration(days: days))
      .toIso8601String()
      .substring(0, 10);

  /// بذرة اليوم: وحدة وصنف وزبون وعرض مسودة بأسعار معروضة (10 ×
  /// 1,000 = 10,000 بعملة الأساس SYP).
  Future<(DiqqahDatabase, int)> seedToday() async {
    final db = DiqqahDatabase.inMemorySyncClose();
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final customerId = await db.insertParty(
        number: '0001',
        name: 'عميل الأمل',
        kind: 'customer',
        defaultCurrencyId: 1);
    final today = todayIso();
    final qId = await db.createQuotationDraft(QuotationDraft(
      direction: QuotationDirection.sale,
      quoteDate: today,
      validUntil: computeValidUntil(today, kQuotationDefaultValidityDays),
      partyId: customerId,
      currencyId: 1,
      lines: [
        QuotationLineDraft(
            itemId: oilId,
            unitId: unitId,
            qty: 10,
            qtyBase: 10,
            unitPriceMinor: 1000),
      ],
    ));
    return (db, qId);
  }

  group('D-261: «اليوم» الافتراض — السجل توأم سجلّي الفواتير والطلبات',
      () {
    testWidgets('السجل يفتح على اليوم — وnull الصريح يعني القائمة الكاملة',
        (tester) async {
      final (db, _) = await seedToday();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: QuotationsScreen(
              db: db, initialDatePreset: DiqqahRangePreset.today)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // س250 (D-273): شريط المدى انتقل إلى ورقة القُمع — القُمع يفتحها
      // ثم يقرأ حقليها (والافتراض «اليوم» يملأ الحقلين قبله كما كان).
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('date_range_from_field')))
              .controller!
              .text,
          todayIso(),
          reason: 'حقل «من» يفتح مملوءاً بموعد «اليوم»');
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('date_range_to_field')))
              .controller!
              .text,
          todayIso(),
          reason: 'حقل «إلى» يفتح مملوءاً بموعد «اليوم»');

      // فكّ التركيب قبل الضخ الثاني (درس س245) — pumpWidget بنوع واحد
      // يعيد استخدام الحالة فلا يعاد initState.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(MaterialApp(
          home: QuotationsScreen(db: db, initialDatePreset: null)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // س250 (D-273): فتح ورقة القُمع لقراءة حقلي المدى بالعقد ذاته.
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('date_range_from_field')))
              .controller!
              .text,
          '',
          reason: 'null الصريح يعني القائمة الكاملة — عقد الفواتير '
              'والطلبات ذاته فالسجلات الثلاثة توائم');
    });
  });

  group('D-260/D-262: بطاقة السجل — السطر الأول والتاريخ والمجموع بعملته',
      () {
    testWidgets('المسودة بلسان حالتها مع تاريخها ومجموعها بعملة الأساس',
        (tester) async {
      final (db, _) = await seedToday();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: QuotationsScreen(
              db: db, initialDatePreset: DiqqahRangePreset.today)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // السطر الأول: لسان المسودة والتاريخ حاضران — والنوع تحمله
      // أيقونته وشريط عائلته (D-260 توحيداً).
      expect(find.textContaining('مسودة · ${todayIso()}'), findsOneWidget,
          reason: 'الرقم/الحالة والتاريخ بادئَي السطر الأول');
      // D-262: المجموع بعملته فلا رقم يتيم.
      // م-0-1 (CR-2): الحقل الموحد يعرض المجموع بخانات عملته —
      // مئة ليرة بخانتين «100.00» لا الرقم الخام «10,000».
      expect(find.textContaining('100.00'), findsOneWidget,
          reason: 'المجموع المعروض بعملة العرض');
      expect(find.textContaining('SYP'), findsWidgets,
          reason: 'كود عملة الأساس بجوار المجموع وبأسطر التفاصيل');
    });
  });

  group('D-264: الصلاحية — مدخل الأيام والانتهاء المحسوب المعروض لحظياً',
      () {
    testWidgets('الافتراض 10 أيام والانتهاء محسوب معروض يتبع المدخل',
        (tester) async {
      final (db, _) = await seedToday();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: QuotationEditScreen(
              db: db, direction: QuotationDirection.sale)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // الافتراض المعتمد 10 أيام (كلمة المالك «أسبوعاً أو 10 أيام»).
      expect(
          tester
              .widget<TextField>(
                  find.byKey(const ValueKey('quotation_validity_days')))
              .controller!
              .text,
          '10',
          reason: 'المدخل أيام والافتراض 10');
      // والانتهاء محسوب معروض لحظياً بجوار المدخل — «10 أيام ← ينتهي …».
      expect(
          find.textContaining(
              '10 أيام ← ينتهي ${isoPlusDays(todayIso(), 10)}'),
          findsOneWidget,
          reason: 'مثال الوثيقة حرفاً: «10 أيام ← ينتهي 2026-12-12»');

      // والمتبع الحي: تغيير المدخل يحدّث الانتهاء المعروض فوراً.
      await tester.enterText(
          find.byKey(const ValueKey('quotation_validity_days')), '7');
      await tester.pump();
      expect(
          find.textContaining(
              '7 أيام ← ينتهي ${isoPlusDays(todayIso(), 7)}'),
          findsOneWidget,
          reason: 'البابان متفقان دائماً — الانتهاء يتبع الأيام آنياً');
    });
  });

  group('أفعال التفصيل محروسة بآلة الحالات (docs/21 §2)', () {
    testWidgets('المسودة: زر الإرسال حاضر — والمحوَّل لا فعل عليه',
        (tester) async {
      final (db, qId) = await seedToday();
      addTearDown(db.close);

      await tester.pumpWidget(MaterialApp(
          home: QuotationDetailScreen(db: db, quotationId: qId)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('إرسال العرض'), findsOneWidget,
          reason: 'المسودة تُرسل فتُرقّم (قاعدة 3)');
      expect(find.text('تحويل إلى أمر'), findsNothing,
          reason: 'لا تحويل قبل القبول (قاعدة 1)');

      // وبعد الإرسال والقبول: زر التحويل حاضر.
      await db.sendQuotation(qId);
      await db.acceptQuotation(qId);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(MaterialApp(
          home: QuotationDetailScreen(db: db, quotationId: qId)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('تحويل إلى أمر'), findsOneWidget,
          reason: 'المقبول يُحوَّل — لا تحويل إلا بعد قبول');
      expect(find.text('إرسال العرض'), findsNothing,
          reason: 'المُرسَل لا يُعاد إرساله');
    });
  });
}
