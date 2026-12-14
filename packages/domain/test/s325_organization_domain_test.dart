// س325 — الموجة السادسة «التنظيم» شطرها الأول: ن-66 ببوابات المستشار
// (اختبار يفشل أولاً ثم يُصلَح فأخضر — عرف بوابات المستشار القائم).
//
// ن-66 (كلود 14/15 + v1.00 9-1/10-1): مدققو التواريخ كانوا سبعة
// متناثرين يقبلون «2026-02-31» — isValidIsoDate العامة بأربع نسخ
// خاصة متطابقة (stock_doc/stock_count/stock_transfer/assembly) ومدقق
// العروض DateTime.parse المطبِّع (يقبل 31 فبراير ويحسبه 3 آذار) و
// currencyDateValid بمدى سعري — وisRealGregorianDate موجودة ومعطلة
// بحجري.dart. البوابة هنا: تقويم حقيقي واحد يستدعيها.
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('ن-66: مدقق التاريخ الواحد — تقويم حقيقي لا فحص بنيوي', () {
    test('البوابة — التواريخ المستحيلة تقويماً مرفوضة (31 فبراير و29 غير الكبيسة)', () {
      expect(isValidIsoDate('2026-02-31'), isFalse,
          reason: '31 فبراير لا وجود له — الفحص البنيوي كان يمرره');
      expect(isValidIsoDate('2026-04-31'), isFalse,
          reason: 'أبريل ثلاثون يوماً');
      expect(isValidIsoDate('2027-02-29'), isFalse,
          reason: '2027 ليست كبيسة');
      expect(isValidIsoDate('2026-02-30'), isFalse);
    });

    test('الكبيسة الحقيقية والصيغة الصارمة والحدود القائمة كما هي', () {
      expect(isValidIsoDate('2028-02-29'), isTrue,
          reason: '2028 كبيسة بالقاعدة الرباعية');
      expect(isValidIsoDate('2026-02-28'), isTrue);
      expect(isValidIsoDate('2026-01-31'), isTrue);
      expect(isValidIsoDate('2026-10-30'), isTrue);
      expect(isValidIsoDate('2026-10-3'), isFalse, reason: 'الصيغة صارمة');
      expect(isValidIsoDate('30/10/2026'), isFalse);
      expect(isValidIsoDate(''), isFalse);
    });

    test('مدقق تاريخ السعر بنفس التقويم الواحد — currencyDateValid', () {
      expect(currencyDateValid('2026-02-31'), isFalse,
          reason: 'سعر بتاريخ لا وجود له');
      expect(currencyDateValid('2027-02-29'), isFalse);
      expect(currencyDateValid('2028-02-29'), isTrue,
          reason: 'الكبيسة داخل مدى السعر');
      expect(currencyDateValid(' 2026-01-31 '), isTrue,
          reason: 'تشذيب التاريخ القائم يبقى');
      expect(currencyDateValid('1999-01-01'), isFalse,
          reason: 'مدى السعر 2000..2100 قائم');
    });

    test('البوابة — النسخ الخاصة الأربع صارت إلى الواحد: مسودات المخزون بالتاريخ المستحيل مرفوضة', () {
      // التحويل
      final t = validateStockTransferStructure(StockTransferDraft(
        dateText: '2026-02-31',
        fromWarehouseId: 1,
        toWarehouseId: 2,
        lines: const [],
      ));
      expect(t.any((e) => e is StockTransferDateInvalid), isTrue,
          reason: 'التحويل كان يقبل 31 فبراير بنسخته الخاصة');

      // إذن الإدخال المخزني
      final r = validateStockReceiptStructure(StockReceiptDraft(
        dateText: '2026-02-31',
        warehouseId: 1,
        reason: 'هدية مورد',
        counterAccountId: 43,
        lines: const [],
      ));
      expect(r.any((e) => e is StockDocDateInvalid), isTrue,
          reason: 'إذن الإدخال كان يقبل 31 فبراير');

      // الجرد
      final c = validateStockCountStartStructure(StockCountStartDraft(
        dateText: '2026-02-31',
        warehouseId: 1,
        scope: StockCountScope.all,
      ));
      expect(c.any((e) => e is StockCountDateInvalid), isTrue,
          reason: 'الجرد كان يقبل 31 فبراير');

      // التجميع
      final a = validateAssemblyStructure(AssemblyDraft(
        dateText: '2026-02-31',
        warehouseId: 1,
        bundleItemId: 9,
        qtyBundles: 1,
      ));
      expect(a.any((e) => e is AssemblyDateInvalid), isTrue,
          reason: 'التجميع كان يقبل 31 فبراير');

      // والكبيسة الحقيقية تمر بالأربعة
      final tOk = validateStockTransferStructure(StockTransferDraft(
        dateText: '2028-02-29',
        fromWarehouseId: 1,
        toWarehouseId: 2,
        lines: const [],
      ));
      expect(tOk.any((e) => e is StockTransferDateInvalid), isFalse,
          reason: '2028-02-29 تاريخ حقيقي');
    });

    test('البوابة — العروض لا تخترع تاريخاً (المدقق الثامن: DateTime.parse كان يطبِّع)', () {
      expect(() => computeValidUntil('2026-02-31', 10), throwsArgumentError,
          reason: 'كان يُحسب 2026-03-13 بتطبيع صامت — لا اختراع لتاريخ لم يُفهم');
      expect(() => computeValidUntil('', 10), throwsArgumentError);
      expect(() => validityDaysBetween('2026-02-31', '2026-03-05'),
          throwsArgumentError,
          reason: 'عدد الأيام من تاريخ لا وجود له اختراع لا فحص');
      expect(() => validityDaysBetween('2026-12-02', '2026-02-30'),
          throwsArgumentError);

      // والصحيح القائم يبقى حرفاً
      expect(computeValidUntil('2026-12-02', 10), '2026-12-12');
      expect(validityDaysBetween('2026-12-02', '2026-12-12'), 10);
      expect(validityDaysBetween('2026-12-12', '2026-12-02'), -10,
          reason: 'العكس سالب كما اعتاد');
      expect(computeValidUntil('2028-02-28', 1), '2028-02-29',
          reason: 'الكبيسة عبر الحساب قائمة');
    });

    test('ن-66: مقياس السعر المكبَّر بمصدر واحد — الثابتان اسمان لعقد واحد', () {
      expect(fxRateScale, 1000000);
      expect(fxRateScaleConst, 1000000,
          reason: 'التكرار الموثق بلا استيراد دائري يصير مصدراً واحداً');
    });
  });

  group('سادساً: قرار كفاية المخزون النقي (س165 + F-042)', () {
    test('البوابة — المتاح المعلن لا يكون سالباً (س165: الإفراط حجز لا بيع)', () {
      expect(declaredAvailableQty(onHandQty: 10, reservedQty: 4), 6);
      expect(declaredAvailableQty(onHandQty: 10, reservedQty: 10), 0);
      expect(declaredAvailableQty(onHandQty: 0, reservedQty: 5), 0);
      expect(
        declaredAvailableQty(onHandQty: 10, reservedQty: 14),
        0,
        reason: 'الحجز الفوقي (الإفراط حجزٌ لا بيع) يصفّر الإعلان — '
            'الخطأ يقول بصفر المتاح بعد الحجز لا برقم سالب',
      );
    });

    test('البوابة — الكفاية بالمتاح بعد الحجز لا بالرصيد الخام (F-042)', () {
      final ok = decideStockSufficiency(requestedQty: 6, availableQty: 6);
      expect(ok.sufficient, isTrue, reason: 'المتاح يساوي المطلوب: كفاية');
      expect(ok.shortageQty, 0);

      final short = decideStockSufficiency(requestedQty: 8, availableQty: 6);
      expect(short.sufficient, isFalse);
      expect(short.availableQty, 6);
      expect(short.shortageQty, 2, reason: 'العجز بالمقدار لا بمطلق الفرق');

      final zero = decideStockSufficiency(requestedQty: 1, availableQty: 0);
      expect(zero.sufficient, isFalse);
      expect(zero.shortageQty, 1);
    });
  });
}
