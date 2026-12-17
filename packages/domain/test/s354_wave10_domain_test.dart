// اختبارات موجة م10 المجالية (س354): ن-78 لسان عملة رسائل المدقق
// وأرقام الفواتير الظاهرة، وCU-3 سقف سعر الصرف اليدوي وحارس خطأ
// الخانة، ون-91 فاصل التصدير المختار بالمجال النقي — والرقم الخام
// بلا لسان عقدٌ مسلَّم تحرسه الاختبارات القائمة فلا يمس بحرف.
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  const usd = MessageCurrency(code: 'USD', minorUnits: 2);
  const syp = MessageCurrency(code: 'SYP', minorUnits: 2);
  const jpy = MessageCurrency(code: 'JPY', minorUnits: 0);

  // ═════════════════════════════════════════════════════════════════
  // ن-78 (م10): مبلغ الرسالة بلسان عملته.
  // ═════════════════════════════════════════════════════════════════
  group('ن-78 — messageMinorAmount: مبلغ الرسالة بلسان عملته', () {
    test('خانتان: فواصل آلاف وكسر العملة وكودها', () {
      expect(messageMinorAmount(450000, usd), '4,500.00 USD');
      expect(messageMinorAmount(0, usd), '0.00 USD');
      expect(messageMinorAmount(5, usd), '0.05 USD');
      expect(messageMinorAmount(123456789, usd), '1,234,567.89 USD');
    });

    test('صفرية الخانات: بلا فاصلة عشرية', () {
      expect(messageMinorAmount(4500, jpy), '4,500 JPY');
      expect(messageMinorAmount(0, jpy), '0 JPY');
    });

    test('السالب بإشارته — والغائب خاماً كعقد الجولات القائمة', () {
      expect(messageMinorAmount(-450000, usd), '-4,500.00 USD');
      expect(messageMinorAmount(450000, null), '450000');
      expect(messageMinorAmount(null, usd), 'null');
    });
  });

  // ═════════════════════════════════════════════════════════════════
  // ن-78 (م10): وصف أخطاء الفواتير بلسان العملتين.
  // ═════════════════════════════════════════════════════════════════
  group('ن-78 — وصف أخطاء الفواتير بلسان عملتي المستند والأساس', () {
    test('سقف سعر السطر: خام بلا لسان ومنسّق به', () {
      const err = InvoiceLinePriceAboveCeiling(0, 1000000000000);
      expect(describeInvoiceValidationError(err), contains('1000000000000'),
          reason: 'عقد الخام القائم حرفاً');
      expect(describeInvoiceValidationError(err, doc: usd),
          contains('10,000,000,000.00 USD'));
    });

    test('خصم الفاتورة مبلغاً: سالبه وتجاوزه بلسان المستند', () {
      expect(
          describeInvoiceValidationError(
              const InvoiceDiscountFixedInvalid(-450000, 0),
              doc: usd),
          contains('-4,500.00 USD'));
      expect(
          describeInvoiceValidationError(
              const InvoiceDiscountFixedInvalid(999999, 0),
              doc: usd),
          contains('9,999.99 USD'));
    });

    test('رصيد الصندوق بلسان عملة الأساس', () {
      expect(
          describeInvoiceValidationError(
              const InvoiceBoxInsufficient('الصندوق الرئيسي', 600000),
              base: syp),
          contains('6,000.00 SYP'));
    });

    test('لقطة السعر: خام بلا لسان ومقروءة به', () {
      const err = InvoiceFxRateInvalid(15000000);
      expect(describeInvoiceValidationError(err), contains('15000000'));
      expect(describeInvoiceValidationError(err, doc: usd),
          contains('«15»'),
          reason: 'اللقطة بلسانها المقروء لا المكبَّر الخام');
    });

    test('بلا سياق: الرسائل القائمة حرفاً — لا انحراف عن العقد', () {
      expect(
          describeInvoiceValidationError(
              const InvoiceBoxInsufficient('الصندوق الرئيسي', 600000)),
          contains('600000'));
      expect(describeInvoiceValidationError(const InvoiceNoLines()),
          'الفاتورة بلا أسطر — سطر واحد فأكثر');
    });
  });

  // ═════════════════════════════════════════════════════════════════
  // ن-78 (م10): أرقام الفواتير الظاهرة برسائل مطابقات السند.
  // ═════════════════════════════════════════════════════════════════
  group('ن-78 — مطابقات السند تذكر رقم الفاتورة الظاهر', () {
    test('البنية: الخطأ يحمل رقم مسودته لا معرفها الداخلي', () {
      final draft = VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '2026-03-10',
        partyId: 7,
        cashBoxId: 1,
        amountDocMinor: 500000,
        allocations: const [
          VoucherAllocationDraft(
              invoiceId: 12, appliedDocMinor: 0, invoiceNumber: 'ب 2026/12'),
          VoucherAllocationDraft(
              invoiceId: 12, appliedDocMinor: 32500, invoiceNumber: 'ب 2026/12'),
        ],
      );
      final errors = validateVoucherDraftStructure(draft);
      final zero = errors.whereType<VoucherAllocationAmountInvalid>().single;
      expect(zero.invoiceNumber, 'ب 2026/12');
      final duplicated = errors.whereType<VoucherAllocationDuplicated>().single;
      expect(duplicated.invoiceNumber, 'ب 2026/12');
      // والوصف يذكر الرقم الظاهر لا المعرف.
      expect(describeVoucherValidationError(zero),
          contains('رقم ب 2026/12'));
    });

    test('الوصف: الغائب يعود للمعرف الخام — عقد البذور القائمة', () {
      expect(describeVoucherValidationError(const VoucherAllocationAmountInvalid(12)),
          contains('رقم 12'));
      expect(describeVoucherValidationError(const VoucherAllocationInvoicePaid(12)),
          contains('رقم 12'));
    });

    test('أخطاء المحرك الخمسة: تحمل الرقم حين تعرفه', () {
      expect(
          describeVoucherValidationError(
              const VoucherAllocationInvoicePaid(12, invoiceNumber: '26000001')),
          contains('رقم 26000001'));
      expect(
          describeVoucherValidationError(const VoucherAllocationInvoiceNotCommitted(
              12, 'draft',
              invoiceNumber: '26000001')),
          contains('رقم 26000001'));
      expect(
          describeVoucherValidationError(
              const VoucherAllocationWrongParty(12, invoiceNumber: '26000001')),
          contains('رقم 26000001'));
      expect(
          describeVoucherValidationError(
              const VoucherAllocationWrongKind(12, invoiceNumber: '26000001')),
          contains('رقم 26000001'));
      expect(
          describeVoucherValidationError(const VoucherAllocationCurrencyMismatch(
              12,
              invoiceNumber: '26000001')),
          contains('رقم 26000001'));
    });

    test('التوزيع الآلي يحمل أرقام مرشحيه', () {
      final proposed = proposeOldestAllocations(
        amountDocMinor: 100000,
        openInvoices: const [
          OpenInvoiceCandidate(
            invoiceId: 12,
            remainingDocMinor: 60000,
            dateText: '2026-03-01',
            dueDateText: '2026-03-20',
            number: '26000001',
          ),
          OpenInvoiceCandidate(
            invoiceId: 14,
            remainingDocMinor: 40000,
            dateText: '2026-03-02',
            dueDateText: null,
            number: '26000002',
          ),
        ],
      );
      expect(proposed, hasLength(2));
      expect(proposed[0].invoiceNumber, '26000001');
      expect(proposed[1].invoiceNumber, '26000002');
    });

    test('مجاميع المطابقات والمتبقي وسقف العهدة بلسان عملتها', () {
      expect(
          describeVoucherValidationError(
              const VoucherAllocationsExceedAmount(32500, 25000),
              doc: usd),
          allOf(contains('325.00 USD'), contains('250.00 USD')));
      expect(
          describeVoucherValidationError(
              const VoucherAllocationExceedsRemaining(
                  12, 'فاتورة بيع 26000001', 750),
              doc: usd),
          contains('7.50 USD'));
      expect(
          describeVoucherValidationError(
              const VoucherCustodyCapExceeded(
                  custodyBaseMinor: 60000,
                  capBaseMinor: 80000,
                  incomingBaseMinor: 30000),
              base: syp),
          allOf(contains('800.00 SYP'), contains('600.00 SYP'),
              contains('300.00 SYP')));
      // وبلا لسان: خام كعقد الجولات القائمة (voucher_test يثبته بحرفه).
      expect(
          describeVoucherValidationError(
              const VoucherAllocationsExceedAmount(32500, 25000)),
          contains('32500'));
    });

    test('سند الأساسية: اللقطة بلسانها المقروء حين حضر اللسان', () {
      const err = VoucherBaseCurrencyFxRateInvalid(15000000);
      expect(describeVoucherValidationError(err), contains('15000000'),
          reason: 'عقد الخام — س352 يثبته');
      expect(describeVoucherValidationError(err, base: syp), contains('15'),
          reason: 'بعد إصلاح ما بعد الخام: بلسانه المقروء');
    });

    test('مدقق التحويل: رصيد المرسل والمبلغ بلسان عملة الأساس', () {
      expect(
          describeCashTransferValidationError(
              const TransferSenderInsufficient(450000, 500000),
              base: syp),
          allOf(contains('4,500.00 SYP'), contains('5,000.00 SYP')));
      // وبلا لسان: خام (عقد القائم).
      expect(
          describeCashTransferValidationError(
              const TransferSenderInsufficient(450000, 500000)),
          allOf(contains('450000'), contains('500000')));
    });
  });

  // ═════════════════════════════════════════════════════════════════
  // CU-3 (م10): سقف سعر الصرف اليدوي وحارس خطأ الخانة.
  // ═════════════════════════════════════════════════════════════════
  group('CU-3 — سقف سعر الصرف اليدوي يحمي من خطأ الخانة', () {
    List<CurrencyValidationError> check(
      int rate, {
      int? previous,
    }) =>
        validateExchangeRateRecord(
          rateToBase: rate,
          date: '2026-03-10',
          todayIso: '2026-03-10',
          isBase: false,
          previousRateToBase: previous,
        );

    test('السقف المطلق: الحد يمر وما فوقه يُرفض', () {
      expect(check(manualFxRateCeiling), isEmpty,
          reason: 'عند الحد بالضبط يمر — السقف للخانة الزائدة');
      final over = check(manualFxRateCeiling + 1);
      final implausible = over.whereType<CurrencyRateImplausible>().single;
      expect(over.whereType<CurrencyRateImplausible>(), hasLength(1));
      expect(implausible.rateToBase, manualFxRateCeiling + 1);
      expect(implausible.previousRateToBase, isNull);
    });

    test('حارس الخانة مع آخر سعر: 15000 بدل 1500 يُرفض (×10)', () {
      // 1500 وحدة أساس لكل وحدة → مكبَّراً 1,500,000,000.
      const previous = 1500000000;
      final up = check(previous * 10, previous: previous);
      expect(up.whereType<CurrencyRateImplausible>(), hasLength(1),
          reason: 'خانة زائدة بعينها: العشرة أضعاف');
      expect(
          up.whereType<CurrencyRateImplausible>().single.previousRateToBase,
          previous);
      final down = check(previous ~/ 10, previous: previous);
      expect(down.whereType<CurrencyRateImplausible>(), hasLength(1),
          reason: 'خانة زائلة كذلك: العُشر');
    });

    test('التغير الحقيقي دون العشرة أضعاف يمر', () {
      const previous = 1500000000;
      expect(check(previous * 9, previous: previous), isEmpty,
          reason: 'تسعة أضعاف — تدهور حقيقي محتمل فليس خطأ خانة');
      expect(check((previous * 1.2).round(), previous: previous), isEmpty);
      expect(check((previous ~/ 1.2), previous: previous), isEmpty);
      expect(check(previous, previous: previous), isEmpty,
          reason: 'السعر نفسه يمر');
    });

    test('بلا سجل سابق: السقف المطلق وحده — والقواعد القائمة بلا مساس',
        () {
      expect(check(1500000000), isEmpty, reason: '1500 للوحدة: سليم بلا سابق');
      expect(check(0).whereType<CurrencyRateInvalid>(), hasLength(1));
      expect(check(-5).whereType<CurrencyRateInvalid>(), hasLength(1));
      final future = validateExchangeRateRecord(
        rateToBase: 1500000000,
        date: '2026-03-11',
        todayIso: '2026-03-10',
        isBase: false,
      );
      expect(future.whereType<CurrencyRateDateFuture>(), hasLength(1));
    });
  });

  // ═════════════════════════════════════════════════════════════════
  // ن-91 (م10): فاصل التصدير المختار — المجال النقي.
  // ═════════════════════════════════════════════════════════════════
  group('ن-91 — فاصل التصدير المختار (csv_export)', () {
    test('القائمة المسموحة حصراً واللسانان واحد: كتابةً وقراءةً', () {
      expect(kCsvExportSeparators,
          [csvExportSeparatorComma, csvExportSeparatorSemicolon]);
      expect(csvExportSeparatorComma, ',');
      expect(csvExportSeparatorSemicolon, '؛');
      // لسان الكتابة والقراءة واحد: المنقوطة العربية عين فاصل
      // الاستيراد المقبول (كشف الدفتر د-5) فما كتبه التطبيق يقرأه.
      expect(csvExportSeparatorSemicolon, importSeparatorSemicolon);
      expect(csvExportSeparatorComma, importSeparatorComma);
    });

    test('الافتراضي الفاصلة — عقد الملفات القائمة حرفاً', () {
      final csv = buildCsvSnapshot(
        title: 'تقرير',
        columns: const ['الحساب', 'المبلغ'],
        rows: const [
          ['صندوق, الفرع', '450'],
        ],
      );
      expect(csv, contains('الحساب,المبلغ'));
      expect(csv, contains('"صندوق, الفرع",450'),
          reason: 'ما يحمل الفاصلة اللاتينية يُقتبس — RFC 4180');
    });

    test('المنقوطة العربية: حقول بفاصلها والتهريب بفاعله', () {
      final csv = buildCsvSnapshot(
        title: 'تقرير',
        columns: const ['الحساب', 'المبلغ'],
        rows: const [
          ['صندوق؛ مع منقوطة', '450'],
          ['بلا فاصل', '1,200'],
        ],
        separator: csvExportSeparatorSemicolon,
      );
      expect(csv, contains('الحساب؛المبلغ'));
      expect(csv, contains('"صندوق؛ مع منقوطة"؛450'),
          reason: 'ما يحمل الفاصل المختار يُقتبس');
      expect(csv, contains('بلا فاصل؛1,200'),
          reason: 'الفاصلة حرف عادي حين الفاصل منقوطة — رقم الشاشة حرفاً');
    });

    test('الفاصل الحر مرفوض رفضاً صريحاً', () {
      expect(
          () => buildCsvSnapshot(
                title: 'ت',
                columns: const ['أ'],
                rows: const [
                  ['ب']
                ],
                separator: '|',
              ),
          throwsA(isA<ArgumentError>()));
    });
  });
}
