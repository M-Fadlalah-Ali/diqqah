// اختبارات س246 — عروض الأسعار بيعاً وشراءً (docs/21 v1.10 — تنفيذ
// الوحدة بقرار المالك D-254 وكلمته «بالنسبة للمعلق اقترح علي في
// التنفيذ وأنا أراجعك»): آلة الحالات الست بأربع قواعدها، والصلاحية
// بمدخلها العكسي المتفق دائماً (D-264)، والتحويل المحسوب لا المخزن
// (D-265)، والتسلسل الواحد للجهتين (docs/21 §4/2).
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:test/test.dart';

void main() {
  group('آلة الحالات الست (docs/21 §2)', () {
    test('قاعدة 1: لا انتقال إلا أماماً — والطرف النهائي لا يتحرك', () {
      expect(isQuotationTransitionAllowed(
          QuotationState.draft, QuotationState.sent), isTrue);
      expect(isQuotationTransitionAllowed(
          QuotationState.sent, QuotationState.accepted), isTrue);
      expect(isQuotationTransitionAllowed(
          QuotationState.sent, QuotationState.rejected), isTrue);
      expect(isQuotationTransitionAllowed(
          QuotationState.sent, QuotationState.expired), isTrue);
      expect(isQuotationTransitionAllowed(
          QuotationState.accepted, QuotationState.converted), isTrue);
      // لا قفزة ولا رجوع.
      expect(isQuotationTransitionAllowed(
          QuotationState.draft, QuotationState.accepted), isFalse,
          reason: 'لا قبول قبل الإرسال');
      expect(isQuotationTransitionAllowed(
          QuotationState.sent, QuotationState.converted), isFalse,
          reason: 'لا تحويل قبل القبول — جواب سؤال المالك س245');
      expect(isQuotationTransitionAllowed(
          QuotationState.draft, QuotationState.draft), isFalse,
          reason: 'الخريطة القانون — ما ليس فيها مرفوض');
      for (final terminal in [
        QuotationState.rejected,
        QuotationState.expired,
        QuotationState.converted,
      ]) {
        for (final to in QuotationState.values) {
          expect(isQuotationTransitionAllowed(terminal, to), isFalse,
              reason: '$terminal طرف نهائي لا يتحرك');
        }
      }
    });

    test('قاعدة 1 (ذيلها): التحويل للمقبول حصراً', () {
      expect(validateQuotationConvertible(QuotationState.accepted),
          isEmpty);
      for (final s in [
        QuotationState.draft,
        QuotationState.sent,
        QuotationState.rejected,
        QuotationState.expired,
        QuotationState.converted,
      ]) {
        expect(validateQuotationConvertible(s),
            isA<List<QuotationValidationError>>().having(
                (e) => e.first, 'الخطأ', isA<QuotationNotConvertible>()),
            reason: '$s لا يُحوَّل');
      }
    });

    test('قاعدة 4: الفحص الخامل — المُرسَل يجتاز صلاحيته فينتهي',
        () {
      expect(
          shouldLazyExpireSent(
              QuotationState.sent, '2026-06-01', '2026-06-02'),
          isTrue,
          reason: 'اليوم بعد الانتهاء — وعدٌ مضى بلا جواب');
      expect(
          shouldLazyExpireSent(
              QuotationState.sent, '2026-06-01', '2026-06-01'),
          isFalse,
          reason: 'يوم الانتهاء ذاته صالح — المقارنة نصية باليوم');
      expect(
          shouldLazyExpireSent(
              QuotationState.sent, '2026-06-02', '2026-06-01'),
          isFalse,
          reason: 'قبل الانتهاء — الوعد حي');
      expect(
          shouldLazyExpireSent(
              QuotationState.accepted, '2026-06-01', '2026-06-02'),
          isFalse,
          reason: 'الفحص للمُرسَل حصراً — المقبول قال الطرف نعم');
    });
  });

  group('الصلاحية (D-264 — المدخل أيام والانتهاء محسوب والباب العكسي)',
      () {
    test('الانتهاء المحسوب: اليوم صفر فاليوم العاشر بعد 10 أيام', () {
      expect(computeValidUntil('2026-12-02', 10), '2026-12-12',
          reason: 'مثال الوثيقة حرفاً: «10 أيام ← ينتهي 2026-12-12»');
      expect(computeValidUntil('2026-12-31', 1), '2027-01-01',
          reason: 'عبور السنة صحيح');
      expect(computeValidUntil('2028-02-28', 1), '2028-02-29',
          reason: 'السنة الكبيسة');
    });

    test('الباب العكسي: عدد الأيام من التاريخين — فالبابان متفقان',
        () {
      expect(validityDaysBetween('2026-12-02', '2026-12-12'), 10);
      expect(validityDaysBetween('2026-12-02', computeValidUntil(
          '2026-12-02', 7)), 7,
          reason: 'الدوران الكامل: أيام ← تاريخ ← أيام هو ذاته');
      expect(validityDaysBetween('2026-12-12', '2026-12-02'), -10,
          reason: 'المقلوب سالب — فيرفضه المدقق');
    });

    test('الافتراض المعتمد 10 أيام (كلمة المالك «أسبوعاً أو 10 أيام»)',
        () {
      expect(kQuotationDefaultValidityDays, 10);
      expect(kQuotationMinValidityDays, 1);
      expect(kQuotationMaxValidityDays, 365);
    });
  });

  group('مدقق المسودة النقي', () {
    QuotationLineSpec line({int qty = 2}) => QuotationLineSpec(
        itemId: 1, unitId: 1, qty: qty, qtyBase: qty, unitPriceMinor: 100);

    test('الصحيحة تعود فارغة والفارغة تجمع أخطاءها', () {
      final ok = QuotationSpec(
          direction: QuotationDirection.sale,
          partyId: 7,
          quoteDate: '2026-12-02',
          validUntil: computeValidUntil('2026-12-02', 10),
          lines: [line()]);
      expect(validateQuotationSpec(ok), isEmpty);

      final bad = QuotationSpec(
          direction: QuotationDirection.purchase,
          partyId: null,
          quoteDate: '2026-12-02',
          validUntil: '2026-12-01',
          lines: []);
      final errors = validateQuotationSpec(bad);
      expect(errors, hasLength(3));
      expect(errors.whereType<QuotationPartyRequired>(), isNotEmpty);
      expect(errors.whereType<QuotationLinesRequired>(), isNotEmpty);
      expect(errors.whereType<QuotationValidityInvalid>(), isNotEmpty,
          reason: 'انتهاء قبل تاريخ العرض — أيام سالبة');
    });

    test('كمية غير متسقة المكافئ تُرفع برقم سطرها', () {
      final spec = QuotationSpec(
          direction: QuotationDirection.sale,
          partyId: 7,
          quoteDate: '2026-12-02',
          validUntil: '2026-12-12',
          lines: [
            line(qty: 3),
            QuotationLineSpec(
                itemId: 2,
                unitId: 1,
                unitLevelId: 5,
                factorAtEntry: 12,
                qty: 2,
                qtyBase: 5,
                unitPriceMinor: 0),
          ]);
      final errors = validateQuotationSpec(spec);
      expect(errors, hasLength(1));
      expect((errors.first as QuotationQtyInvalid).lineIndex, 2,
          reason: 'السطر الثاني: 2 × 12 ≠ 5');
    });

    test('حدا الأيام حارسان: الصفر مرفوض والسنة الكاملة أقصى', () {
      final base = (String until) => QuotationSpec(
          direction: QuotationDirection.sale,
          partyId: 7,
          quoteDate: '2026-01-01',
          validUntil: until,
          lines: [line()]);
      expect(validateQuotationSpec(base('2026-01-01')), isNotEmpty,
          reason: 'اليوم ذاته صفر يوم — لا صلاحية');
      expect(validateQuotationSpec(base('2026-12-31')), isEmpty,
          reason: '364 يوماً — ضمن الحد');
      expect(validateQuotationSpec(base('2027-01-05')), isNotEmpty,
          reason: '369 يوماً — فوق السنة');
    });
  });

  group('المجموع والتحويل المحسوب (D-265)', () {
    test('المجموع بعملته: مجموع الكمية × السعر بلا خصم ولا ضريبة',
        () {
      expect(computeQuotationTotalMinor([
        QuotationLineSpec(
            itemId: 1,
            unitId: 1,
            qty: 2,
            qtyBase: 2,
            unitPriceMinor: 1500),
        QuotationLineSpec(
            itemId: 2,
            unitId: 1,
            qty: 3,
            qtyBase: 3,
            unitPriceMinor: 500),
      ]), 4500);
    });

    test('التحويل يجمع بالصنف (سطران لصنف واحد فالمجموع هو الموعود)',
        () {
      final lines = [
        QuotationLineSpec(
            itemId: 1, unitId: 1, qty: 10, qtyBase: 10, unitPriceMinor: 0),
        QuotationLineSpec(
            itemId: 1, unitId: 1, qty: 5, qtyBase: 5, unitPriceMinor: 0),
        QuotationLineSpec(
            itemId: 2, unitId: 1, qty: 4, qtyBase: 4, unitPriceMinor: 0),
      ];
      final conversion = computeQuotationConversion(lines, {1: 12});
      expect(conversion, hasLength(2));
      final first = conversion.first;
      expect(first.itemId, 1);
      expect(first.offeredQtyBase, 15);
      expect(first.convertedQtyBase, 12);
      expect(first.remainingQtyBase, 3);
      expect(conversion.last.remainingQtyBase, 4,
          reason: 'الصنف الغائب من المحوَّل يبقى كله متبقياً');
    });

    test('اكتمال التحويل: كل صنفٍ متبقّيه ≤ صفر — والفراغ لا يكتمل',
        () {
      expect(
          isQuotationFullyConverted([
            const QuotationItemConversion(
                itemId: 1, offeredQtyBase: 5, convertedQtyBase: 5),
          ]),
          isTrue);
      expect(
          isQuotationFullyConverted([
            const QuotationItemConversion(
                itemId: 1, offeredQtyBase: 5, convertedQtyBase: 6),
          ]),
          isTrue,
          reason: 'تسليم زائد عن التزام لا يمنع الإقفال — عرف الطلبات');
      expect(
          isQuotationFullyConverted([
            const QuotationItemConversion(
                itemId: 1, offeredQtyBase: 5, convertedQtyBase: 4),
          ]),
          isFalse,
          reason: 'الجزئي لا يغلق العرض — يبقى «مقبولاً» (docs/21 §3/1)');
      expect(isQuotationFullyConverted(const []), isFalse);
    });
  });

  test('التسلسل الواحد للجهتين (docs/21 §4/2) واسمه الكامل بالفهرس',
      () {
    expect(kQuotationSequenceKind, 'quotation');
    // س369: لسان النوع بمفاتيح الشل (اختبار الواجهة s369) والمجال
    // مفتاح تسلسل حصراً.
    expect(kQuotationSequenceKind, 'quotation');
  });
}
