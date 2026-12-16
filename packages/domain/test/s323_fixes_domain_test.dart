// اختبارات س323 المجالية (موجة «ثالثاً» — الذمم من تصحيحات المراجعة
// المستقلة الموحدة v2.00 — عرف بوابات المستشار: اختبار فاشل أولاً ثم
// إصلاح):
//   - ن-38 (تلف صامت مؤكد): تحديث أسعار الأصناف بالاستيراد كان يكتب
//     الرقم بدقة عملة صف الملف ويترك عملة الصنف (كلود 20/IC-1) — صف
//     بالدولار لصنف مسعّر بالليرة يكتب السنتات ليرةً. البوابة: رفض
//     صريح عند مخالفة عملة الصف عملة سعر الصنف القائم.
//   - ن-33 (س-أ1 بكلمة المالك: فتح الفوترة لكل عملات الجدول): المدقق
//     البنيوي كان يحصر الفاتورة بالعملتين 1 و2 حرفياً (قرار D-070
//     القديم) بينما جدول العملات مفتوح بلا حد (F-120/D-194).
//   - ن-29: عكس القيد كان يفقد الطرف والعملة — LedgerLine لا يحمل
//     أصلاً حقول الطرف/العملة فيسقطها مستدعي التخزين بيده.
//   - ن-48 (س-أ2 بترجيحه المعروض عليه: لا إقفال مباشراً في رأس
//     المال): المسحوبات 321 تُقفل سنوياً إلى الأرباح المحتجزة 331 لا
//     رصيداً دائراً في الافتتاحية.
//   - ن-30: افتتاحية السنة الجديدة كانت تُبنى على أرصدة الحسابات
//     المجملة فتصل السنة الجديدة وأرصدة الأطراف الفرعية كلها صفر —
//     البوابة: تفصيل 112/211 على الأطراف بعملاتهم.
import 'dart:convert' show utf8;

import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('ن-38: تحديث سعر صنف قائم بعملة صف مخالفة يُرفض لا يُكتب صامتاً',
      () {
    const itemsLabels =
        'كود الصنف,الاسم,الوحدة,عملة السعر,سعر الشراء,سعر البيع,الباركود,الحد الأدنى';
    List<int> bytesOf(List<String> lines) =>
        utf8encode(['dq-import:items,3', itemsLabels, ...lines]);

    ItemsFileParse parseItems(List<String> rows) =>
        parseItemsFile(bytesOf(rows));

    const syp = ImportCurrencyRef(id: 1, code: 'SYP', minorUnits: 2);
    const usd = ImportCurrencyRef(id: 2, code: 'USD', minorUnits: 2);

    ItemUniquenessIndex existingItems() => ItemUniquenessIndex.build(
        const [ExistingItem(id: 20, sku: 'K101', name: 'زيت', isActive: true)]);

    UnitUniquenessIndex unitsIndex() => UnitUniquenessIndex.build(
        const [ExistingUnit(id: 5, name: 'كيس', isActive: true)]);

    Map<int, ExistingItemImportRef> sypPricedDetails() => const {
          20: ExistingItemImportRef(
            id: 20,
            sku: 'K101',
            name: 'زيت',
            unitName: 'كيس',
            purchasePriceMinor: 5000,
            salePriceMinor: 6000,
            priceCurrencyId: 1,
          ),
        };

    test('البوابة — صف USD «10.50» لصنف مسعّر بالليرة: رفض DQ-1020 بلا '
        'أي تحديث سعري', () {
      final plan = planItemsImport(
        parseItems(['K101,زيت محلي,كيس,USD,10.50,,,']),
        currencies: const {'SYP': syp, 'USD': usd},
        existing: existingItems(),
        units: unitsIndex(),
        existingDetails: sypPricedDetails(),
        policy: ImportExistingPolicy.updateExisting,
      );
      // الأصل (العلّة): الخطة «مقبولة» وتحمل newPurchasePriceMinor=1050
      // (سنتات الدولار مكتوبة ليرةً) والفرق يُعرض «5000 ← 10.5»
      // كأنهما بمقياس واحد.
      expect(plan.isApprovable, isFalse,
          reason: 'كتابة سعر بعملة تخالف عملة الصنف تلفٌ صامت لا قبول');
      expect(
          plan.errors.where((e) =>
              e.dqCode == dqImportRowInvalid &&
              e.description.contains('عملة الصف') &&
              e.description.contains('عملة السعر القائم')),
          hasLength(1),
          reason: 'رسالة صريحة تسمّي العلّة وتقترح التصحيح');
      expect(plan.updates, isEmpty,
          reason: 'لا تحديث سعري يكتب الرقم بمقياس عملة أخرى');
      expect(plan.differences.where((d) => d.columnKey.contains('price')),
          isEmpty,
          reason: 'ولا فرق سعري يُعرض بمقياسين مختلفين كأنهما واحد');
    });

    test('العملة المطابقة تمر كما كانت — بلا توسع بالرفض', () {
      final plan = planItemsImport(
        parseItems(['K101,زيت محلي,كيس,SYP,12.50,15.00,,']),
        currencies: const {'SYP': syp, 'USD': usd},
        existing: existingItems(),
        units: unitsIndex(),
        existingDetails: sypPricedDetails(),
        policy: ImportExistingPolicy.updateExisting,
      );
      expect(plan.isApprovable, isTrue, reason: '${plan.errors}');
      expect(plan.updates.single.newPurchasePriceMinor, 1250);
      expect(plan.updates.single.newSalePriceMinor, 1500);
    });

    test('صنف جديد بعملة أجنبية يُنشأ بها كما كان — الحارس للتحديث حصراً',
        () {
      final plan = planItemsImport(
        parseItems(['K200,صنف دولاري,كيس,USD,10.50,12.00,,']),
        currencies: const {'SYP': syp, 'USD': usd},
        existing: ItemUniquenessIndex.build(const []),
        units: unitsIndex(),
        existingDetails: const {},
        policy: ImportExistingPolicy.addNew,
      );
      expect(plan.isApprovable, isTrue, reason: '${plan.errors}');
      expect(plan.creates.single.priceCurrencyId, 2,
          reason: 'الإنشاء يحمل عملته من الصف — لا مساس');
      expect(plan.creates.single.purchasePriceMinor, 1050);
    });
  });

  group('ن-33: الفوترة مفتوحة لكل عملات الجدول (س-أ1 — قرار المالك)', () {
    InvoiceDraft saleDraftWith({required int currencyId, int? fxRate}) =>
        InvoiceDraft(
          kind: InvoiceKind.sale,
          dateText: '2026-06-10',
          partyId: 7,
          currencyId: currencyId,
          fxRate: fxRate ?? 15000000,
          lines: const [
            InvoiceLineDraft(
                itemId: 1, unitId: 1, qtyBase: 2, unitPriceMinor: 100),
          ],
        );

    test('البوابة — عملة ثالثة من الجدول لا تُرفض بنائياً', () {
      // الأصل (العلّة): currencyId != 1 && != 2 → InvoiceCurrencyInvalid
      // برسالة «المعروفة الأساسية والدولار» — تعارض قرارين موثقين.
      final errors =
          validateInvoiceDraftStructure(saleDraftWith(currencyId: 3));
      expect(errors.whereType<InvoiceCurrencyInvalid>(), isEmpty,
          reason: 'س-أ1: أي عملة بجدول العملات قابلة للفوترة — فحص '
              'الوجود شأن المحرك بالقاعدة لا البنية');
    });

    test('المعرف غير الموجب يبقى مرفوضاً بنائياً', () {
      final errors =
          validateInvoiceDraftStructure(saleDraftWith(currencyId: 0));
      expect(errors.whereType<InvoiceCurrencyInvalid>(), isNotEmpty,
          reason: 'صفر عملةً خطأ بنيوي خالد');
    });

    test('رسالة الخطأ لم تعد تحصر الأساسية والدولار', () {
      final described = describeInvoiceValidationError(
          const InvoiceCurrencyInvalid(99));
      expect(described, contains('جدول العملات'));
      expect(described, isNot(contains('والدولار')));
    });
  });

  group('ن-29: عكس القيد يحمل الطرف والعملة بلقطة سعره', () {
    test('البوابة — سطر العكس يقلب الجانب ويحفظ الطرف والعملة والمبلغ '
        'ولقطة السعر', () {
      final draft = buildReversalMoveDraft(
        journalId: 7,
        originalLines: const [
          LedgerLine(
            moveId: 11,
            accountId: 4,
            debitMinor: 60000,
            creditMinor: 0,
            partyId: 9,
            currencyId: 2,
            amountMinor: 4000,
            fxRate: 15000000,
          ),
        ],
        originalLabel: '26000011',
        reversalDateText: '2026-07-01',
        originalMoveId: 11,
      );
      final line = draft.lines.single;
      expect(line.accountId, 4);
      expect(line.debitMinor, 0);
      expect(line.creditMinor, 60000, reason: 'العكس يقلب الجانب');
      // الأصل (العلّة): partyId: null حرفياً وبلا عملة ولا مبلغ ولا
      // لقطة — فذمة الطرف تفقد أثر العكس.
      expect(line.partyId, 9,
          reason: 'ن-29: طرف الذمة ينتقل إلى العكس لا يسقط');
      expect(line.currencyId, 2);
      expect(line.amountMinor, 4000);
      expect(line.fxRate, 15000000);
    });

    test('السطر اليدوي القديم بلا طرف ولا عملة يعكَس كما كان', () {
      final draft = buildReversalMoveDraft(
        journalId: 7,
        originalLines: const [
          LedgerLine(moveId: 12, accountId: 5, debitMinor: 500, creditMinor: 0),
        ],
        originalLabel: '26000012',
        reversalDateText: '2026-07-02',
        originalMoveId: 12,
      );
      final line = draft.lines.single;
      expect(line.partyId, isNull);
      expect(line.creditMinor, 500);
    });
  });

  group('ن-48: المسحوبات تُقفل سنوياً إلى الأرباح المحتجزة (س-أ2)', () {
    const drawingsCode = '321';
    const retainedCode = '331';
    const resultCode = '332';

    List<YearCloseAccountBalance> balancedBooks() => const [
          YearCloseAccountBalance(
              accountId: 1,
              code: '1111',
              name: 'الصندوق الرئيسي',
              type: AccountType.asset,
              normalSide: NormalSide.debit,
              isLeaf: true,
              debitMinor: 60000,
              creditMinor: 0),
          YearCloseAccountBalance(
              accountId: 2,
              code: '411',
              name: 'مبيعات البضائع',
              type: AccountType.income,
              normalSide: NormalSide.credit,
              isLeaf: true,
              debitMinor: 0,
              creditMinor: 100000),
          YearCloseAccountBalance(
              accountId: 3,
              code: drawingsCode,
              name: 'المسحوبات الشخصية',
              type: AccountType.equity,
              normalSide: NormalSide.debit,
              isLeaf: true,
              debitMinor: 40000,
              creditMinor: 0),
          YearCloseAccountBalance(
              accountId: 12,
              code: retainedCode,
              name: 'الأرباح المحتجزة',
              type: AccountType.equity,
              normalSide: NormalSide.credit,
              isLeaf: true,
              debitMinor: 0,
              creditMinor: 0),
          YearCloseAccountBalance(
              accountId: 13,
              code: resultCode,
              name: 'جاري النتيجة',
              type: AccountType.equity,
              normalSide: NormalSide.credit,
              isLeaf: true,
              debitMinor: 0,
              creditMinor: 0),
        ];

    int accountIdOf(List<YearCloseAccountBalance> b, String code) =>
        b.firstWhere((a) => a.code == code).accountId;

    test('البوابة — خطة الإقفال تقفل 321 إلى 331 وتُسقطه من الافتتاحية',
        () {
      final balances = balancedBooks();
      final plan = buildYearClosePlan(
        balances: balances,
        resultAccountId: accountIdOf(balances, resultCode),
        retainedAccountId: accountIdOf(balances, retainedCode),
        drawingsAccountId: accountIdOf(balances, drawingsCode),
      );
      expect(plan.netResultMinor, 100000);
      // قيد إقفال المسحوبات: 321 دائن برصيده / 331 مدين مقابله.
      expect(plan.drawingsTotalMinor, 40000,
          reason: 'س-أ2: المسحوبات تُقفل سنوياً في حقوق الملكية 331');
      final drawingsLine = plan.drawingsLines.single;
      expect(drawingsLine.accountId, accountIdOf(balances, drawingsCode));
      expect(drawingsLine.creditMinor, 40000);
      expect(drawingsLine.debitMinor, 0);
      // والافتتاحية: لا 321 فيها أصلاً (صُفر)، و331 حملت
      // «النتيجة − المسحوبات» = 60,000 دائناً.
      final openingByCode = <String, YearCloseLine>{
        for (final l in plan.openingLines)
          balances
              .firstWhere((a) => a.accountId == l.accountId,
                  orElse: () => throw StateError('حساب الافتتاحية خارج الكتب'))
              .code: l,
      };
      expect(openingByCode.containsKey(drawingsCode), isFalse,
          reason: 'الأصل (العلّة): 321 كان يدخل الافتتاحية رصيداً دائراً');
      expect(openingByCode[retainedCode]!.creditMinor, 60000);
      expect(openingByCode[retainedCode]!.debitMinor, 0);
      expect(openingByCode['1111']!.debitMinor, 60000);
      expect(plan.openingBalanced, isTrue);
    });

    test('بلا حساب مسحوبات معروف تبقى الخطة القائمة كما هي (حارس التراث)',
        () {
      final balances = balancedBooks();
      final plan = buildYearClosePlan(
        balances: balances,
        resultAccountId: accountIdOf(balances, resultCode),
        retainedAccountId: accountIdOf(balances, retainedCode),
      );
      expect(plan.drawingsLines, isEmpty);
      expect(plan.drawingsTotalMinor, 0);
      final has321 = plan.openingLines.any(
          (l) => l.accountId == accountIdOf(balances, drawingsCode));
      expect(has321, isTrue,
          reason: 'بلا قرار الإقفال يظل الرصيد الدائر — عقد الحارس');
    });
  });

  group('ن-30: الافتتاحية تفصّل حسابات السيطرة على الأطراف بعملاتهم', () {
    const c112 = '112';
    const c211 = '211';
    const c331 = '331';

    List<YearCloseAccountBalance> balancedBooks() => const [
          YearCloseAccountBalance(
              accountId: 10,
              code: c112,
              name: 'العملاء',
              type: AccountType.asset,
              normalSide: NormalSide.debit,
              isLeaf: true,
              debitMinor: 70000,
              creditMinor: 10000),
          YearCloseAccountBalance(
              accountId: 11,
              code: c211,
              name: 'الموردون',
              type: AccountType.liability,
              normalSide: NormalSide.credit,
              isLeaf: true,
              debitMinor: 0,
              creditMinor: 30000),
          YearCloseAccountBalance(
              accountId: 13,
              code: c331,
              name: 'الأرباح المحتجزة',
              type: AccountType.equity,
              normalSide: NormalSide.credit,
              isLeaf: true,
              debitMinor: 0,
              creditMinor: 20000),
          YearCloseAccountBalance(
              accountId: 14,
              code: '332',
              name: 'جاري النتيجة',
              type: AccountType.equity,
              normalSide: NormalSide.credit,
              isLeaf: true,
              debitMinor: 0,
              creditMinor: 0),
          YearCloseAccountBalance(
              accountId: 15,
              code: '411',
              name: 'مبيعات البضائع',
              type: AccountType.income,
              normalSide: NormalSide.credit,
              isLeaf: true,
              debitMinor: 0,
              creditMinor: 10000),
        ];

    test('البوابة — أسطر الأطراف تحل محل السطر المجمل وتحمل عملتها '
        'ولقطة سعرها الفعّالة', () {
      final balances = balancedBooks();
      final plan = buildYearClosePlan(
        balances: balances,
        resultAccountId: 14,
        retainedAccountId: 13,
        partyBalances: const [
          // عميل دولاري صافيه 60,000 أساسي (4,000 دولار بسعر 15).
          YearClosePartyBalance(
              accountId: 10,
              partyId: 71,
              currencyId: 2,
              baseDebitMinor: 60000,
              baseCreditMinor: 0,
              docNetMinor: 4000),
          // عميل دفع مقدماً 10,000 بالأساسية.
          YearClosePartyBalance(
              accountId: 10,
              partyId: 72,
              currencyId: 1,
              baseDebitMinor: 0,
              baseCreditMinor: 10000,
              docNetMinor: -10000),
          // وبقايا 10,000 مدينة بلا طرف على الحساب ذاته.
          YearClosePartyBalance(
              accountId: 10,
              partyId: null,
              currencyId: 1,
              baseDebitMinor: 10000,
              baseCreditMinor: 0,
              docNetMinor: 10000),
        ],
      );
      // الأصل (العلّة): 112 يدخل الافتتاحية سطراً واحداً مجمالاً بلا
      // طرف ولا عملة — فتبدأ السنة الجديدة بأرصدة أطراف كلها صفر.
      final detail = plan.openingLines
          .where((l) => l.accountId == 10 && l.partyId != null)
          .toList();
      expect(detail, hasLength(2),
          reason: 'سطر لكل طرف — لا سطر مجمل بديلاً عنهما');
      expect(
          plan.openingLines
              .where((l) => l.accountId == 10 && l.partyId == null),
          hasLength(1),
          reason: 'البقايا بلا طرف سطرها المجمل باقٍ فلا يضيع متبقٍ');
      final usdLine =
          detail.singleWhere((l) => l.partyId == 71);
      expect(usdLine.debitMinor, 60000);
      expect(usdLine.creditMinor, 0);
      expect(usdLine.currencyId, 2);
      expect(usdLine.amountMinor, 4000);
      // لقطة السعر الفعّالة: 60,000 × 10⁶ / 4,000 = 15,000,000.
      expect(usdLine.fxRate, 15000000);
      final advanceLine = detail.singleWhere((l) => l.partyId == 72);
      expect(advanceLine.creditMinor, 10000,
          reason: 'المقدم يدخل الافتتاحية بجانبه الدائن على 112');
      expect(advanceLine.currencyId, 1);
      expect(advanceLine.fxRate, 1000000);
      // و211 بلا تفصيل أطراف يبقى سطره المجمل كما كان.
      final supplierLine = plan.openingLines
          .singleWhere((l) => l.accountId == 11);
      expect(supplierLine.partyId, isNull);
      expect(supplierLine.creditMinor, 30000);
      // وتوازن الافتتاحية قائم: المفصلة أسطرها جهة واحدة كأصلها
      // ومجموع صوافيها يساوي مجمل الحساب.
      expect(plan.openingBalanced, isTrue,
          reason: 'تفصيل الأطراف لا يمس توازن الافتتاحية');
    });

    test('بقايا بلا طرف على حساب سيطرة تفتح سطراً مجملاً مستقلاً', () {
      final balances = balancedBooks();
      final plan = buildYearClosePlan(
        balances: balances,
        resultAccountId: 14,
        retainedAccountId: 13,
        partyBalances: const [
          YearClosePartyBalance(
              accountId: 10,
              partyId: null,
              currencyId: 1,
              baseDebitMinor: 70000,
              baseCreditMinor: 10000,
              docNetMinor: 60000),
        ],
      );
      // تفصيل بلا طرف واحد = لا تفصيل: السطر المجمل للحساب كما كان.
      expect(
          plan.openingLines
              .where((l) => l.accountId == 10 && l.partyId == null),
          hasLength(1),
          reason: 'البقايا بلا طرف لا تضيع — سطرها المجمل باقٍ');
      expect(plan.openingBalanced, isTrue);
    });
  });
}

/// ترميز UTF-8 — مكان مساعد الترميز المشترك بين ملفات الاختبار.
List<int> utf8encode(List<String> lines) => utf8.encode(lines.join('\n'));

