// اختبارات س324 المجالية (الشطر الثاني من موجة «الذمم» — تصحيحات
// المراجعة المستقلة الموحدة v2.00 — عرف بوابات المستشار):
//   - ن-36: بنود التسوية المعلقة (إيداع في الطريق/شيك لم يُصرف) تفسّر
//     الفرق الزمني فما طابقته البنود لا يُقيد على 57 — والوصف إلزامي
//     والمبلغ موجب، وصندوق العملة الأجنبية بلا سعر مسجل يُرفض صريحاً
//     (الرصيد الأساسي لا يُسمّى بعملة الصندوق).
//   - ن-37: مراكز العملات مفكّكة باتجاه الذمة — ثلاثة أرقام (نقد
//     ومستحق لك ومستحق عليك) لا رقماً واحداً مجموعاً (اختبارها الحاكم
//     بالتخزين — هنا الحساب النقي فقط).
//   - ن-39: حد الائتمان بالمقياس الواحد — الأساسية تمر كما هي
//     والأجنبية بآخر سعر مسجل أو رفض صريح بلا سعر.
//   - ن-41: الكود الواحد بصفَّي عميل ومورد طرفٌ واحد «both» برصيدين —
//     لا رفضاً فادحاً ولا طرفين بكودين.
//   - ن-49: التحويل بالتقريب نصف بعيداً عن الصفر عين الفواتير —
//     100.37 دولاراً بسعر 13,456.78 تمر (كانت تُرفض «غير تامّة»).
import 'dart:convert';

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  const partiesLabels = 'الكود,الاسم,النوع,العملة,حد الائتمان';
  const balancesLabels =
      'الكود,الاسم,النوع,الرصيد,العملة,سعر الصرف';

  List<int> bytesOf(List<String> lines) => utf8.encode(lines.join('\n'));

  PartiesFileParse parseParties(List<String> rows) => parsePartiesFile(
      bytesOf(['dq-import:parties,1', partiesLabels, ...rows]));

  PartyBalancesFileParse parseBalances(List<String> rows) =>
      parsePartyBalancesFile(
          bytesOf(['dq-import:party_balances,1', balancesLabels, ...rows]));

  ImportCurrencyRef sypRef({bool isBase = true}) => ImportCurrencyRef(
      id: 1, code: 'SYP', minorUnits: 2, isBase: isBase);

  const usdRef = ImportCurrencyRef(
      id: 2, code: 'USD', minorUnits: 2, isBase: false);

  PartyUniquenessIndex emptyParties() => PartyUniquenessIndex.build(const []);

  OpeningImportDateContext dateContext() => const OpeningImportDateContext(
        openingDateText: '2026-01-01',
        periods: [
          PeriodInfo(
            id: 1,
            fiscalYearId: 1,
            startDateText: '2026-01-01',
            endDateText: '2026-12-31',
            isOpen: true,
          ),
        ],
      );

  group('ن-36 (ج): بنود التسوية المعلقة بالمسودة النقية', () {
    test('إيداع في الطريق يفسّر الفرق فلا يُقيد شيء على 57', () {
      final draft = BankReconciliationDraft(
        dateText: '2026-11-30',
        cashBoxId: 1,
        currencyId: 1,
        statementBalanceDocMinor: 100000,
        bookBalanceDocMinor: 125000,
        pendingItems: const [
          BankReconPendingItem(
            kind: BankReconPendingKind.depositInTransit,
            label: 'إيداع 25-11 لم يظهر بالكشف بعد',
            amountDocMinor: 25000,
          ),
        ],
        reason: 'إيداع في الطريق',
      );
      // الكشف المعدّل = 1000 + 250 = 1250 = الدفتري — الفرق المتبقي صفر
      // فالتسوية اثبات مطابقة لا قيد على 57.
      expect(draft.rawDifferenceDocMinor, -25000);
      expect(draft.differenceDocMinor, 0);
      expect(draft.amountDocMinor, 0);
    });

    test('شيك معلق يخصم من الكشف والفرق المتبقي وحده يُقيد', () {
      final draft = BankReconciliationDraft(
        dateText: '2026-11-30',
        cashBoxId: 1,
        currencyId: 1,
        statementBalanceDocMinor: 100000,
        bookBalanceDocMinor: 115000,
        pendingItems: const [
          BankReconPendingItem(
            kind: BankReconPendingKind.outstanding,
            label: 'شيك رقم 7 لم يُصرف',
            amountDocMinor: 18000,
          ),
        ],
        reason: 'شيك معلق وفارق عمولة',
      );
      // الكشف المعدّل = 1000 − 180 = 820 مقابل دفتري 1150 — عجز 330
      // (ما طابقته البنود لم يعد عجزاً: كان سيظهر 150 بلا بنود).
      expect(draft.differenceDocMinor, -33000);
      expect(
          draft.direction, CashAdjustmentDirection.shortage);
      expect(draft.amountDocMinor, 33000);
    });

    test('البنود بلا وصف أو بمبلغ غير موجب تُرفض بنيوياً بفهرسها', () {
      final draft = BankReconciliationDraft(
        dateText: '2026-11-30',
        cashBoxId: 1,
        currencyId: 1,
        statementBalanceDocMinor: 100000,
        bookBalanceDocMinor: 90000,
        pendingItems: const [
          BankReconPendingItem(
            kind: BankReconPendingKind.depositInTransit,
            label: '  ',
            amountDocMinor: 5000,
          ),
          BankReconPendingItem(
            kind: BankReconPendingKind.outstanding,
            label: 'شيك صحيح الوصف',
            amountDocMinor: 0,
          ),
        ],
        reason: 'بنود فاسدة',
      );
      final errors = validateBankReconciliationStructure(draft);
      expect(
          errors.whereType<BankReconPendingLabelRequired>(),
          hasLength(1),
          reason: 'وصف البند الأول إلزامي');
      expect(
          errors.whereType<BankReconPendingAmountInvalid>(),
          hasLength(1),
          reason: 'مبلغ البند الثاني موجب حصراً');
    });

    test('فرق متبقٍ صفر مع بنود معلقة لا يولّد «لا فرق» — اثبات مطابقة',
        () {
      final draft = BankReconciliationDraft(
        dateText: '2026-11-30',
        cashBoxId: 1,
        currencyId: 1,
        statementBalanceDocMinor: 100000,
        bookBalanceDocMinor: 100000,
        pendingItems: const [
          BankReconPendingItem(
            kind: BankReconPendingKind.depositInTransit,
            label: 'إيداع في الطريق يوازيه سحب معلق',
            amountDocMinor: 7000,
          ),
          BankReconPendingItem(
            kind: BankReconPendingKind.outstanding,
            label: 'السحب المعلق المقابل',
            amountDocMinor: 7000,
          ),
        ],
        reason: 'اثبات مطابقة',
      );
      final errors = validateBankReconciliationStructure(draft);
      expect(errors.whereType<BankReconNoDifference>(), isEmpty,
          reason: 'مع بنود معلقة يبقى المستند اثباتاً حتى بلا قيد');
    });
  });

  group('ن-49: التحويل بالتقريب الموحد مع الفواتير', () {
    test('100.37 دولاراً بسعر 13,456.78 تمر — كانت تُرفض غير تامة', () {
      const docMinor = 10037; // 100.37 دولاراً بالسنتات
      const rate = 13456780000; // 13,456.78 مكبَّراً 10^6
      // 10037 × 13456.78 = 135,065,700.86 — النصف بعيداً عن الصفر 701.
      expect(convertDocMinorToBaseOpening(docMinor, rate), 135065701);
    });

    test('التحويل التام يبقى بلا تغيير — والطفح مرفوض صريحاً', () {
      // 100 دولار بسعر 15,000: 10000 × 15,000,000,000 ÷ 10^6 = 150,000,000.
      expect(convertDocMinorToBaseOpening(10000, 15000000000), 150000000);
      // سعر غير موجب مرفوض.
      expect(convertDocMinorToBaseOpening(100, 0), isNull);
      // الحاصل فوق سقف الأعداد مرفوض لا ملتوياً.
      expect(
          convertDocMinorToBaseOpening(
              9223372036854775807, 9223372036854775807),
          isNull);
    });
  });

  group('ن-39: حد الائتمان بالمقياس الأساسي الواحد', () {
    test('الأجنبية بآخر سعر مسجل — 5000 دولار بسعر 15,000 = 7.5 مليار',
        () {
      final plan = planPartiesImport(
        parseParties(['C901,عميل تجريبي دولار,عميل,USD,5000']),
        currencies: {'SYP': sypRef(), 'USD': usdRef},
        existing: emptyParties(),
        policy: ImportExistingPolicy.addNew,
        latestRateByCurrency: {'USD': 15000000000},
      );
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.creates, hasLength(1));
      // 5000.00 دولار = 500,000 سنتاً × 15,000 = 7,500,000,000 أساساً.
      expect(plan.creates.single.creditLimitBaseMinor, 7500000000);
    });

    test('الأجنبية بلا سعر مسجل تُرفض برسالة تسمّي علّتها', () {
      final plan = planPartiesImport(
        parseParties(['C901,عميل تجريبي دولار,عميل,USD,5000']),
        currencies: {'SYP': sypRef(), 'USD': usdRef},
        existing: emptyParties(),
        policy: ImportExistingPolicy.addNew,
      );
      expect(plan.errors, hasLength(1));
      expect(plan.errors.single.description, contains('USD'));
      expect(
          plan.errors.single.description, contains('سعر صرف مسجل'));
      expect(plan.creates, isEmpty);
    });

    test('الأساسية تمر كما هي — والفراغ بلا سقف', () {
      final plan = planPartiesImport(
        parseParties([
          'C902,عميل بالأساسية,عميل,,5000',
          'C903,عميل بلا سقف,عميل,,',
        ]),
        currencies: {'SYP': sypRef()},
        existing: emptyParties(),
        policy: ImportExistingPolicy.addNew,
      );
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.creates, hasLength(2));
      // 5000.00 بالأساسية = 500,000 وحدة صغرى أساسية كما هي.
      expect(
          plan.creates.first.creditLimitBaseMinor, 500000);
      expect(plan.creates.last.creditLimitBaseMinor, isNull,
          reason: 'الفراغ «بلا سقف» مشروع (س-34)');
    });
  });

  group('ن-41: طرف واحد بوجهين عميل ومورد', () {
    test('الصفان بالكود نفسه وأنواع مختلفة — طرف واحد both برصيدين', () {
      final plan = planPartyBalancesImport(
        parseBalances([
          'C910,طرف تجريبي,عميل,100,USD,15000',
          'C910,طرف تجريبي,مورد,50,USD,15000',
        ]),
        currencies: {'SYP': sypRef(), 'USD': usdRef},
        existing: emptyParties(),
        dateContext: dateContext(),
      );
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.partyCreates, hasLength(1),
          reason: 'إنشاء واحد للكود الواحد لا اثنان');
      expect(plan.partyCreates.single.kindStorage, 'both');
      expect(plan.lines, hasLength(2), reason: 'رصيدان على جهتيه');
      expect(plan.lines.first.debit, isTrue, reason: 'عميل موجب = مدين');
      expect(
          plan.lines.last.debit, isFalse, reason: 'مورد موجب = دائن');
    });

    test('النوع نفسه مرتين بالكود نفسه يبقى التكرار الفادح', () {
      final plan = planPartyBalancesImport(
        parseBalances([
          'C911,طرف مكرر,عميل,100,USD,15000',
          'C911,طرف مكرر,عميل,20,USD,15000',
        ]),
        currencies: {'SYP': sypRef(), 'USD': usdRef},
        existing: emptyParties(),
        dateContext: dateContext(),
      );
      expect(plan.errors, isNotEmpty);
      expect(
          plan.errors.every((e) => e.dqCode == dqImportInternalDuplicate),
          isTrue);
    });

    test('الاسم نفسه بكودين مختلفين يبقى ممنوعاً (D-065)', () {
      final plan = planPartyBalancesImport(
        parseBalances([
          'C912,الاسم المشترك,عميل,100,USD,15000',
          'C913,الاسم المشترك,مورد,50,USD,15000',
        ]),
        currencies: {'SYP': sypRef(), 'USD': usdRef},
        existing: emptyParties(),
        dateContext: dateContext(),
      );
      expect(plan.errors, isNotEmpty);
      expect(
          plan.errors.where((e) => e.dqCode == dqImportInternalDuplicate),
          isNotEmpty,
          reason: 'الاسم الحرفي لطرفين مختلفين ممنوع');
    });
  });
}
