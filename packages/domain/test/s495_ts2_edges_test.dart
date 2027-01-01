/// اختبارات س495 (TS-2 — موجة الاختبارات، بأمر المالك «لننه ما تبقى من
/// موجة الجرد والاختبارات»): حواف بلا اختبار تقابل حروسه القائمة —
/// التاريخ المستحيل بكل صوره (6-1: 2026-02-31 وشهر بأكثر من أيامه
/// والكبيسة الصحيحة وغير الكبيسة)، وخصم السطر عند حدّه بالضبط (IV-2:
/// الخصم بقدر قيمة السطر مشروع وما زاد بمئوية واحدة مرفوض — الحرس
/// القائم «يتجاوز» حصراً فالحد الفاصل بلا اختبار قبله). لا يُثبِّت
/// اختبارٌ سلوكاً معيباً: كل حافة هنا تحرسها شيفرة قائمة عُرضت
/// للفحص لا عُدّلت.
library;

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  // ═══════════ 6-1: التواريخ المستحيلة والكبيسة ═══════════

  group('س495/TS-2 (6-1): حواف صلاحية التاريخ', () {
    test('2026-02-31 مرفوض — وشهر بأكثر من أيامه كله', () {
      for (final bad in [
        '2026-02-31', // فبراير بأكثر من 28
        '2026-04-31', // ثلاثون بأكثر من 30
        '2026-06-31',
        '2026-09-31',
        '2026-11-31',
        '2026-01-32', // عموماً فوق الشهر
        '2026-01-00', // صفر يوم
      ]) {
        final errs = validateReportRange(bad, '2026-12-31');
        expect(
            errs.where((e) => e is ReportRangeInvalidDate), isNotEmpty,
            reason: '«$bad» تاريخ غير موجود بالتقويم — الرفض لا القبول '
                '(حارس isRealGregorianDate القائم)');
      }
    });

    test('الكبيسة الصحيحة تمر وغير الكبيسة تُرفض — 29 فبراير', () {
      expect(validateReportRange('2024-02-29', '2024-03-31'), isEmpty,
          reason: '2024 كبيسة (تقسم على 4 لا على 100) — 29 فبراير مشروع');
      expect(
          validateReportRange('2023-02-29', '2023-03-31')
              .whereType<ReportRangeInvalidDate>(),
          isNotEmpty,
          reason: '2023 ليست كبيسة — 29 فبراير مستحيل');
      expect(validateReportRange('2000-02-29', '2000-03-31'), isEmpty,
          reason: '2000 كبيسة استثنائية (تقسم على 400)');
      expect(
          validateReportRange('1900-02-29', '1900-03-31')
              .whereType<ReportRangeInvalidDate>(),
          isNotEmpty,
          reason: '1900 ليست كبيسة (تقسم على 100 لا 400)');
    });
  });

  // ═══════════ IV-2: حواف خصم السطر والفاتورة ═══════════

  group('س495/TS-2 (IV-2): حواف خصم السطر عند حدوده', () {
    InvoiceDraft draftOf(int discountMinor) => InvoiceDraft(
          kind: InvoiceKind.sale,
          dateText: '2026-03-15',
          partyId: 1,
          lines: [
            InvoiceLineDraft(
                itemId: 1,
                unitId: 1,
                qtyBase: 1,
                unitPriceMinor: 20000,
                discountMinor: discountMinor),
          ],
        );

    test('خصم بقدر قيمة السطر بالضبط مشروع — وما زاد وحدةً واحدة مرفوض',
        () {
      // الحد الفاصل بلا اختبار قبله: السطر قيمته 20000 والخصم 20000
      // (=100% من قيمة السطر — بين 50% و100% منطقة مراجعة IV-2)
      // فالحرس القائم يرفض «التجاوز» حصراً — المقدارُ المساوي مشروع.
      expect(
        validateInvoiceDraftStructure(draftOf(20000)),
        isNot(contains(isA<InvoiceLineDiscountInvalid>())),
        reason: 'خصم السطر == قيمته بالضبط: سطر صفر صافٍ (هدية كاملة) — '
            'الحرس يرفض «يتجاوز» حصراً',
      );
      // وبمئوية واحدة فوق: مرفوض.
      expect(
        validateInvoiceDraftStructure(draftOf(20001)),
        contains(isA<InvoiceLineDiscountInvalid>()),
        reason: 'خصم السطر فوق قيمته ولو بوحدة صغرى — مرفوض',
      );
      // ومنطقة IV-2 الوسطى (بين 50% و100%) خضراء كلها.
      for (final d in [10000, 15000, 19999]) {
        expect(
          validateInvoiceDraftStructure(draftOf(d)),
          isNot(contains(isA<InvoiceLineDiscountInvalid>())),
          reason: 'خصم $d من 20000 (بين 50% و100%) — مشروع كله',
        );
      }
    });

    test('نسبة خصم الفاتورة عند حدودها القائمة — 0 و100 مشروعان', () {
      // 100% اختبار قائم عند 10000/10050 — نضيف طرفي الصفر والسقف
      // المطلقين بلا خطوة بينهما (المنطقة مغطاة بالقائم).
      for (final rate in [0, 10000]) {
        expect(
          validateInvoiceDraftStructure(InvoiceDraft(
              kind: InvoiceKind.sale,
              dateText: '2026-03-15',
              partyId: 1,
              discountRate: rate,
              lines: const [
                InvoiceLineDraft(
                    itemId: 1, unitId: 1, qtyBase: 1, unitPriceMinor: 100),
              ])),
          isNot(contains(isA<InvoiceDiscountRateInvalid>())),
          reason: 'النسبة ${rate / 100}% — طرفا المجال القائم مشروعان',
        );
      }
    });
  });
}
