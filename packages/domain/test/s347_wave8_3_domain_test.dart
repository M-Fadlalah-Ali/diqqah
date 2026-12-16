// اختبارات س347 المجالية (موجة م8 — دفعتها الثالثة والرابعة مدمجتين
// بأمر المالك): ن-87 بنود الاستيراد العشرة (IC-6..IC-15 ما عدا
// المشترك الإنشائي IC-15 بجولته الخاصة) وn-40 وn-68 — ون-51 وn-54
// وn-70 من م8-4.
import 'dart:convert';

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  List<int> bytesOf(List<String> lines) => utf8.encode(lines.join('\n'));

  // ═══ ن-40: مصدر واحد لرمز الأساسية ═══════════════════════════
  group('ن-40 — مصدر واحد لرمز العملة الأساسية', () {
    test('الثابت الموحد هو «SYP» (كان تسعة مواضع حرفية بوحدة الاستيراد)',
        () {
      expect(baseCurrencyCode, 'SYP');
    });
  });

  // ═══ ن-68/IC-13: الفاصلة العربية والمنقوطة اللاتينية ═══════════
  group('ن-68/IC-13 — الفاصلة العربية «٫» تُقبل بتحويل صريح', () {
    test('«150٫5» تُقرأ كما تُقرأ «150.5» — تحويل محدد المعنى', () {
      final parts = parseHumanDecimal('150٫5')!;
      expect(parts.intPart, '150');
      expect(parts.fracDigits, 1);
      expect(parts.fracPart, '5');
    });

    test('الأرقام الهندية مع الفاصلة العربية: «١٢٫٥٠» = 12.50', () {
      final parts = parseHumanDecimal('١٢٫٥٠')!;
      expect(parts.intPart, '12');
      expect(parts.fracPart, '50');
      expect(decimalPartsToMinor(parts, 2), 1250);
    });

    test('فاصلتان عشريتان فساد — ولو كانتا بالنوعين', () {
      expect(parseHumanDecimal('1٫5.2'), isNull);
      expect(parseHumanDecimal('1٫٥٫2'), isNull);
    });

    test('الكسي الصرف «٫5» يعمل: صحيح صفر وكسر 5', () {
      final parts = parseHumanDecimal('٫5')!;
      expect(parts.intPart, '0');
      expect(decimalPartsToMinor(parts, 2), 50);
    });

    test('سعر بملف أصناف مكتوب «150٫5» يمر كأنه «150.5»', () {
      final parse = parseItemsFile(bytesOf([
        'dq-import:items,3',
        'كود الصنف,الاسم,الوحدة,عملة السعر,سعر الشراء,سعر البيع,الباركود,الحد الأدنى',
        'K1,صنف أ,قطعة,,150٫5,,,',
      ]));
      expect(parse.errors, isEmpty, reason: '${parse.errors}');
      expect(parse.rows.single.purchasePriceRaw, '150٫5');
    });
  });

  group('ن-68 — المنقوطة اللاتينية «;» تُرفض برسالة تسمّيها', () {
    test('ملف مفصول بـ«;» يُرفض برسالة تعلّم الإحلال بالفاصلة', () {
      final parse = parsePartiesFile(bytesOf([
        'dq-import:parties,1',
        'الكود,الاسم,النوع,العملة,حد الائتمان',
        'C001;علي أحمد;عميل;;',
        'C002;سامي;عميل;;',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.errors.single.dqCode, dqImportSeparatorAmbiguous);
      expect(parse.errors.single.description, contains('منقوطة لاتينية'));
      expect(parse.errors.single.suggestedAction, contains('استبدلها'));
    });

    test('ملف سليم بلا منقوطة لاتينية تحتفظ رسالته بقوته القائمة', () {
      // عمود ناقص بلا أي «;» بالملف: رفض د-5 العام بلا لسان المنقوطة
      // — الفحص يسمّي «;» حصراً حين تكون فاصلاً كاملاً بكل الصفوف.
      final parse = parsePartiesFile(bytesOf([
        'dq-import:parties,1',
        'الكود,الاسم,النوع,العملة,حد الائتمان',
        'C001,علي أحمد,عميل',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.errors.single.dqCode, dqImportSeparatorAmbiguous);
      expect(parse.errors.single.description,
          isNot(contains('منقوطة لاتينية')),
          reason: 'لا «;» بالملك فلا تُذكر — الرسالة تخصّ من يهمه أمرها');
    });
  });

  // ═══ IC-12: «-1» رمز تصدير لا اسم وحدة ═══════════════════════
  group('IC-12 — «-1» بعمود الوحدة تُرفض فلا تُنشأ وحدة به', () {
    test('بقالب الأصناف: صف الوحدة «-1» مرفوض بلا صف ناجم', () {
      final parse = parseItemsFile(bytesOf([
        'dq-import:items,3',
        'كود الصنف,الاسم,الوحدة,عملة السعر,سعر الشراء,سعر البيع,الباركود,الحد الأدنى',
        'K1,صنف أ,-1,,100,,,',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty);
      expect(parse.errors.single.description, contains('رمز تصدير'));
    });

    test('بكميات المخزون الافتتاحية: الوحدة «-1» مرفوضة كذلك', () {
      final parse = parseOpeningQtyFile(bytesOf([
        'dq-import:opening_qty,1',
        'كود الصنف,الاسم,الكمية,القيمة,الوحدة,العملة,سعر الصرف',
        'K1,زيت,10,5000,-1,,',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty);
      expect(parse.errors.single.description, contains('رمز تصدير'));
    });

    test('بالأرصدة الكاملة بقسم المخزون: الوحدة «-1» مرفوضة', () {
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        'القسم,الكود,الاسم,النوع,الكمية,القيمة,الوحدة,العملة,سعر الصرف',
        'مخزون,K1,زيت,,10,5000,-1,,',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty);
      expect(parse.errors.any((e) => e.description.contains('رمز تصدير')),
          isTrue);
    });
  });

  // ═══ IC-14: الصفر بكل صوره لا يُستورد ═════════════════════════
  group('IC-14 — الرصيد الصفري «0.00» كان يتسرب بقيد الافتتاحي', () {
    test('أرصدة الذمم: «0.00» و«-0.00» صفان صفريان مرفوضان', () {
      final parse = parsePartyBalancesFile(bytesOf([
        'dq-import:party_balances,1',
        'الكود,الاسم,النوع,الرصيد,العملة,سعر الصرف',
        'C1,عميل أول,عميل,0.00,,',
        'C2,عميل ثان,عميل,-0.00,,',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty,
          reason: 'الفحص القديم نظر إلى فراغ خانات الكسر فمرّ الصفر');
      expect(parse.errors, hasLength(2));
      expect(parse.errors.every((e) => e.description.contains('صفر')),
          isTrue);
    });

    test('«0.50» نصف وحدة صغرى رصيد حقيقي يمر — الفحص لا يبالغ', () {
      final parse = parsePartyBalancesFile(bytesOf([
        'dq-import:party_balances,1',
        'الكود,الاسم,النوع,الرصيد,العملة,سعر الصرف',
        'C1,عميل أول,عميل,0.50,,',
      ]));
      expect(parse.errors, isEmpty, reason: '${parse.errors}');
      expect(parse.rows.single.balanceRaw, '0.50');
    });

    test('الأرصدة الكاملة بقسم الذمم: «-0.00» مرفوض', () {
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        'القسم,الكود,الاسم,النوع,الكمية,القيمة,الوحدة,العملة,سعر الصرف',
        'ذمم,C1,عميل,عميل,,-0.00,,,',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty);
    });

    test('IC-14 — نقد افتتاحي سالب مرفوض (لا نقد سالب بالقيد)', () {
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        'القسم,الكود,الاسم,النوع,الكمية,القيمة,الوحدة,العملة,سعر الصرف',
        'نقد,SYP,,,, -5000,,,',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty,
          reason: 'المبلغ السالب لا يمر بقالب النقد (IC-14)');
      expect(parse.errors.single.description, contains('موجب غير صفري'));
    });
  });

  // ═══ IC-6: فخ عملة النقد ═════════════════════════════════════
  group('IC-6 — فخ عملة النقد: الفحص بعملة الصندوق لا بعمود فارغ', () {
    final labels = 'القسم,الكود,الاسم,النوع,الكمية,القيمة,الوحدة,العملة,سعر الصرف';

    test('صندوق أجنبي بلا سعر: كان يسقط صمتاً — اليوم رفض صريح برقم صف',
        () {
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        labels,
        'نقد,USD,,,,5000,,,',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty,
          reason: 'الصف الفادح يسقط كله فلا يخفت الصندوق بصمت');
      expect(parse.errors.single.description,
          contains('سعر الصرف إلزامي لصندوق عملة أجنبية'));
      expect(parse.errors.single.row, 3);
    });

    test('صندوق أجنبي بسعره وعمود عملة فارغ: يمر الآن صحيحاً (كان يُتهم)',
        () {
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        labels,
        'نقد,USD,,,,5000,,,15000',
      ]));
      expect(parse.errors, isEmpty, reason: '${parse.errors}');
      expect(parse.rows.single.currencyCode, 'USD');
      expect(parse.rows.single.fxRateRaw, '15000');
    });

    test('صندوق الليرة بسعر مكتوب: رفض برسالة تخص الصندوق', () {
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        labels,
        'نقد,SYP,,,,5000,,,15000',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.errors.single.description,
          contains('صندوق الأساسية'));
    });

    test('الخطة: صندوق أجنبي سليم يُحوَّل بلقطته — لا سقوط صامت', () {
      final currencies = <String, ImportCurrencyRef>{
        'SYP': const ImportCurrencyRef(id: 1, code: 'SYP', minorUnits: 2),
        'USD': const ImportCurrencyRef(id: 2, code: 'USD', minorUnits: 2),
      };
      final openPeriods = <PeriodInfo>[
        const PeriodInfo(
            id: 1, fiscalYearId: 1, startDateText: '2026-01-01',
            endDateText: '2026-12-31', isOpen: true),
      ];
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        labels,
        'نقد,USD,,,,5000,,,15000',
      ]));
      final plan = planOpeningFullImport(
        parse,
        currencies: currencies,
        existingParties: PartyUniquenessIndex.build(const []),
        existingPartyKindByNumberKey: const {},
        existingItems: ItemUniquenessIndex.build(const []),
        existingItemDetails: const {},
        units: UnitUniquenessIndex.build(const []),
        dateContext: OpeningImportDateContext(
            openingDateText: '2026-01-01', periods: openPeriods),
      );
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.cashLines, hasLength(1));
      expect(plan.cashLines.single.docMinor, 500000);
      expect(plan.cashLines.single.baseMinor, 500000 * 15000);
    });
  });

  // ═══ IC-8: الصف بلا عملة صريحة ═══════════════════════════════
  group('IC-8 — الأرصدة الكاملة بلا عملة: تحذير معاينة لا صمت', () {
    final labels = 'القسم,الكود,الاسم,النوع,الكمية,القيمة,الوحدة,العملة,سعر الصرف';
    final currencies = <String, ImportCurrencyRef>{
      'SYP': const ImportCurrencyRef(id: 1, code: 'SYP', minorUnits: 2),
    };
    final openPeriods = <PeriodInfo>[
      const PeriodInfo(
          id: 1, fiscalYearId: 1, startDateText: '2026-01-01',
          endDateText: '2026-12-31', isOpen: true),
    ];

    OpeningFullImportPlan planOf(List<String> rows) =>
        planOpeningFullImport(
          parseOpeningFullFile(bytesOf([
            'dq-import:opening_full,1',
            labels,
            ...rows,
          ])),
          currencies: currencies,
          existingParties: PartyUniquenessIndex.build(const []),
          existingPartyKindByNumberKey: const {},
          existingItems: ItemUniquenessIndex.build(const []),
          existingItemDetails: const {},
          units: UnitUniquenessIndex.build(const []),
          dateContext: OpeningImportDateContext(
              openingDateText: '2026-01-01', periods: openPeriods),
        );

    test('صف ذمم بعمود عملة فارغ: يُقرأ أساسياً وتحذّر المعاينة', () {
      final plan = planOf(['ذمم,C1,عميل,عميل,,150000,,,']);
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.partyLines, hasLength(1));
      expect(plan.warnings.single, contains('عمود العملة فارغ'));
    });

    test('صف بعملة صريحة: لا تحذير فراغ', () {
      final plan = planOf(['ذمم,C1,عميل,عميل,,150000,,SYP,']);
      expect(plan.warnings, isEmpty);
      expect(plan.partyLines, hasLength(1));
    });

    test('عملة فارغة مع سعر مكتوب: رسالة تسمّي العلّة (نُسيَت العملة)',
        () {
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        labels,
        'ذمم,C1,عميل,عميل,,150000,,,15000',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.errors.single.description, contains('عمود العملة فارغ'));
      expect(parse.errors.single.suggestedAction,
          contains('اكتب كود عملة الصف'));
    });
  });

  // ═══ IC-7: كمية بوحدة غير أساس الصنف ═════════════════════════
  group('IC-7 — كمية بوحدة غير أساس الصنف تُرفض لا تُقيَّد صامتاً', () {
    final currencies = <String, ImportCurrencyRef>{
      'SYP': const ImportCurrencyRef(id: 1, code: 'SYP', minorUnits: 2),
    };
    final openPeriods = <PeriodInfo>[
      const PeriodInfo(
          id: 1, fiscalYearId: 1, startDateText: '2026-01-01',
          endDateText: '2026-12-31', isOpen: true),
    ];
    final existingItems = ItemUniquenessIndex.build(const [
      ExistingItem(id: 9, sku: 'K101', name: 'زيت', isActive: true),
    ]);
    final details = const <int, ExistingItemImportRef>{
      9: ExistingItemImportRef(
          id: 9, sku: 'K101', name: 'زيت', unitName: 'قطعة',
          purchasePriceMinor: 0, salePriceMinor: 0, priceCurrencyId: 1),
    };
    final units = UnitUniquenessIndex.build(const [
      ExistingUnit(id: 5, name: 'قطعة', isActive: true),
    ]);

    OpeningQtyImportPlan qtyPlanOf(List<String> rows) => planOpeningQtyImport(
          parseOpeningQtyFile(bytesOf([
            'dq-import:opening_qty,1',
            'كود الصنف,الاسم,الكمية,القيمة,الوحدة,العملة,سعر الصرف',
            ...rows,
          ])),
          currencies: currencies,
          existingItems: existingItems,
          existingItemDetails: details,
          units: units,
          dateContext: OpeningImportDateContext(
              openingDateText: '2026-01-01', periods: openPeriods),
        );

    test('كميات الافتتاحية: «كرتونة» لصنف أساسه «قطعة» رفضٌ صريح', () {
      final plan = qtyPlanOf(['K101,زيت,10,5000,كرتون,,']);
      expect(plan.isApprovable, isFalse);
      expect(plan.inventoryLines, isEmpty,
          reason: 'الكمية بوحدة أخرى فساد مخزون صامت — تُرفض');
      expect(plan.errors.single.description, contains('لا يحوّل الوحدات'));
      expect(plan.errors.single.description, contains('قطعة'));
    });

    test('IC-12 مع IC-7: «قطعه» هي «قطعة» القائمة — لا رفض ولا فرق',
        () {
      final plan = qtyPlanOf(['K101,زيت,10,5000,قطعه,,']);
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.inventoryLines, hasLength(1));
      expect(plan.inventoryLines.single.qtyBase, 10);
    });

    test('الأرصدة الكاملة بقسم المخزون: الوحدة المخالفة رفضٌ كذلك', () {
      final parse = parseOpeningFullFile(bytesOf([
        'dq-import:opening_full,1',
        'القسم,الكود,الاسم,النوع,الكمية,القيمة,الوحدة,العملة,سعر الصرف',
        'مخزون,K101,زيت,,10,5000,كرتون,,',
      ]));
      final plan = planOpeningFullImport(
        parse,
        currencies: currencies,
        existingParties: PartyUniquenessIndex.build(const []),
        existingPartyKindByNumberKey: const {},
        existingItems: existingItems,
        existingItemDetails: details,
        units: units,
        dateContext: OpeningImportDateContext(
            openingDateText: '2026-01-01', periods: openPeriods),
      );
      expect(plan.isApprovable, isFalse);
      expect(plan.inventoryLines, isEmpty);
      expect(plan.errors.single.description, contains('لا يحوّل الوحدات'));
    });
  });

  // ═══ IC-9/IC-10/IC-11: قالب الأصناف — التحديث والباركود ═══════
  group('IC-9/IC-10/IC-11 — قالب الأصناف v2: التحديد والفرادة', () {
    final currencies = <String, ImportCurrencyRef>{
      'SYP': const ImportCurrencyRef(id: 1, code: 'SYP', minorUnits: 2),
    };
    final units = UnitUniquenessIndex.build(const [
      ExistingUnit(id: 5, name: 'قطعة', isActive: true),
    ]);
    final existingItems = ItemUniquenessIndex.build(const [
      ExistingItem(id: 20, sku: 'K101', name: 'أحمد', isActive: true),
    ]);
    final details = const <int, ExistingItemImportRef>{
      20: ExistingItemImportRef(
          id: 20, sku: 'K101', name: 'أحمد', unitName: 'قطعة',
          purchasePriceMinor: 100000, salePriceMinor: 125000,
          priceCurrencyId: 1),
    };

    ItemsFileParse parseItemsOf(List<String> rows) => parseItemsFile(bytesOf([
          'dq-import:items,3',
          'كود الصنف,الاسم,الوحدة,عملة السعر,سعر الشراء,سعر البيع,الباركود,الحد الأدنى',
          ...rows,
        ]));

    ItemsImportPlan planOf(List<String> rows,
            {ImportExistingPolicy policy = ImportExistingPolicy.updateExisting,
            Map<String, int> barcodes = const {}}) =>
        planItemsImport(
          parseItemsOf(rows),
          currencies: currencies,
          existing: existingItems,
          units: units,
          existingDetails: details,
          policy: policy,
          existingBarcodes: barcodes,
        );

    test('IC-10 — الصف المتطابق حرفياً بقيمه: تخطٍّ لا «تغيير»', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,,']);
      expect(plan.updates, isEmpty,
          reason: 'الأسعار المساوية للقائمة ليست تغييراً يعاد كتابته');
      expect(plan.skipped, hasLength(1));
      expect(plan.errors, isEmpty);
    });

    test('IC-10 — سعر كتب بقيمته القائمة نفسها: لا يُعد تحديثاً', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1400,,']);
      // شراء 1000 بشري = 100000 minor = القائمة → ليس تغييراً؛
      // بيع 1400 بشري = 140000 ≠ 125000 → تغيير وحده يُكتب.
      expect(plan.updates, hasLength(1));
      final update = plan.updates.single;
      expect(update.newPurchasePriceMinor, isNull,
          reason: 'المساوي لا يُكتب (IC-10)');
      expect(update.newSalePriceMinor, 140000);
      expect(update.newName, isNull);
    });

    test('IC-10 — الاسم بكتابة موحدة أخرى («احمد» لقائم «أحمد») ليس '
        'تغييراً فيُتخطى لا يُعاد كتابته', () {
      final plan = planOf(['K101,احمد,قطعة,,1000,1250,,']);
      expect(plan.updates, isEmpty,
          reason: 'بعد توحيد الكتابة (س2) الاسم واحد فلا إعادة كتابة');
      expect(plan.skipped, hasLength(1));
    });

    test('IC-9 — الاسم القائم بكودٍ جديد: رفض ورسالة التحديد بالكود '
        'حصراً (لا تحديث بالاسم وحده أبداً)', () {
      final plan = planOf(['K999,أحمد,قطعة,,1000,1250,,']);
      expect(plan.creates, isEmpty,
          reason: '«تحديث الموجود» لا يمسك صنفاً بجمعة الاسم وحدها');
      expect(plan.errors, hasLength(1));
      expect(plan.errors.single.dqCode, dqImportConflictExisting);
      expect(plan.errors.single.suggestedAction, contains('بكوده حصراً'));
    });

    test('IC-9 — رسالة الاسم القائم بسياسة «إضافة جديد» تبقى بلسانها',
        () {
      final plan = planOf(['K999,أحمد,قطعة,,1000,1250,,'],
          policy: ImportExistingPolicy.addNew);
      expect(plan.errors.single.suggestedAction,
          contains('استخدم سياسة التحديث'));
    });

    test('IC-11 - عمود الباركود يحلل: رمز نظيف يمر والفراغ لا رمز',
        () {
      final parse = parseItemsOf([
        'K1,صنف أ,قطعة,,100,,5280,',
        'K2,صنف ب,قطعة,,100,,,',
      ]);
      expect(parse.errors, isEmpty, reason: '${parse.errors}');
      expect(parse.rows.first.barcode, '5280');
      expect(parse.rows.last.barcode, isNull);
    });

    test('IC-11 - رمز بلا محتوى مرئي (علامات خفية لصقتها) يرفض صفه',
        () {
      final parse = parseItemsOf([
        'K2,صنف ب,قطعة,,100,,\u200F,',
      ]);
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty);
      expect(
          parse.errors.single.description, contains('خانة الباركود'));
    });

    test('IC-11 — تكرار الباركود داخل الملف: الصف المتأخر يُرفض كله',
        () {
      final plan = planOf([
        'K900,صنف أ,قطعة,,100,,5280,',
        'K901,صنف ب,قطعة,,100,,5280,',
      ], policy: ImportExistingPolicy.addNew);
      expect(plan.creates, hasLength(1),
          reason: 'الأول يُنشأ والثاني مرفوض — الصف كله أو لا شيء');
      expect(plan.errors.single.dqCode, dqImportInternalDuplicate);
      expect(plan.errors.single.description, contains('الباركود مكرر'));
    });

    test('IC-11 — رمز قائم لصنف آخر: رفض بتسمية صاحبه', () {
      final plan = planOf(['K900,صنف جديد,قطعة,,100,,5280,'],
          policy: ImportExistingPolicy.addNew,
          barcodes: {'5280': 20});
      expect(plan.creates, isEmpty);
      expect(plan.errors.single.dqCode, dqImportConflictExisting);
      expect(plan.errors.single.description, contains('أحمد'),
          reason: 'التقرير يسمي صاحب الرمز باسمه لا بمعرّفه الداخلي');
    });

    test('IC-11 — صنف جديد يحمل رمزه: الرمز يُنشأ معه', () {
      final plan = planOf(['K900,صنف جديد,قطعة,,100,,5280,'],
          policy: ImportExistingPolicy.addNew);
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.creates.single.barcode, '5280');
    });

    test('IC-11 — رمز جديد على صنف قائم: إلحاق مخطط يعتمد وحده '
        '(hasOutcome) وفرقٌ يعرضه', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,5280,'],
          barcodes: {});
      expect(plan.updates, isEmpty,
          reason: 'قيم الصف كقيمه القائمة — لا تحديث سعري (IC-10)');
      expect(plan.barcodeAttaches, hasLength(1));
      expect(plan.barcodeAttaches.single.itemId, 20);
      expect(plan.barcodeAttaches.single.barcode, '5280');
      expect(plan.isApprovable, isTrue,
          reason: 'الإلحاق عمل صالح في ذاته — سياسة الصف (س2)');
      final diff = plan.differences
          .firstWhere((d) => d.columnKey == 'barcode');
      expect(diff.updated, isTrue);
      expect(diff.newValue, '5280');
    });

    test('IC-11 — رمز الصنف الذاتي القائم: لا إلحاق ولا رفض', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,5280,'],
          barcodes: {'5280': 20});
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.barcodeAttaches, isEmpty,
          reason: 'رمزه من قبل فلا عمل');
      expect(plan.isApprovable, isTrue);
    });
  });

  // ═══ ن-54: فحص تاريخ الاستحقاق بالمجال ═════════════════════════
  group('ن-54 — تاريخ الاستحقاق بتقويم حقيقي لا أي نص', () {
    InvoiceDraft draftWith(String? due) => InvoiceDraft(
          kind: InvoiceKind.sale,
          dateText: '2026-03-15',
          dueDateText: due,
          partyId: 1,
          lines: const [
            InvoiceLineDraft(
                itemId: 1, unitId: 1, qtyBase: 2, unitPriceMinor: 500),
          ],
        );

    test('نص حر («الجمعة القادمة») مرفوض — كان يمر بأي نص', () {
      final errors = validateInvoiceDraftStructure(draftWith('الجمعة القادمة'));
      expect(errors.whereType<InvoiceDueDateInvalid>(), hasLength(1));
      expect(describeInvoiceValidationError(
              errors.whereType<InvoiceDueDateInvalid>().single),
          contains('تاريخ الاستحقاق'));
    });

    test('«2026-02-31» تاريخ وهمي مرفوض بتقويم حقيقي (ن-66)', () {
      expect(validateInvoiceDraftStructure(draftWith('2026-02-31'))
          .whereType<InvoiceDueDateInvalid>(), hasLength(1));
    });

    test('تاريخ صحيح يمر — والفراغ «بلا استحقاق» كما كان', () {
      expect(validateInvoiceDraftStructure(draftWith('2026-04-15')),
          isEmpty);
      expect(validateInvoiceDraftStructure(draftWith(null)), isEmpty);
      expect(validateInvoiceDraftStructure(draftWith('  ')), isEmpty);
    });
  });

  // ═══ ن-70: سقوف أسطر المستند ═════════════════════════════════
  group('ن-70 — سقوف عليا لسعر وكمية السطر تضيّق نافذة ن-32', () {
    InvoiceDraft draftWith(
            {int qtyBase = 2, int priceMinor = 500, int? qty}) =>
        InvoiceDraft(
          kind: InvoiceKind.sale,
          dateText: '2026-03-15',
          partyId: 1,
          lines: [
            InvoiceLineDraft(
                itemId: 1,
                unitId: 1,
                qtyBase: qtyBase,
                unitPriceMinor: priceMinor,
                qty: qty),
          ],
        );

    test('سعر فوق 10^12 وحدة صغرى: رفض صريح (خانة زائدة لا معنى)', () {
      final errors = validateInvoiceDraftStructure(
          draftWith(priceMinor: kMaxInvoiceLinePriceMinor + 1));
      expect(errors.whereType<InvoiceLinePriceAboveCeiling>(), hasLength(1));
    });

    test('السعر عند السقف نفسه يمر — الحدود مغلقة لا قافزة', () {
      expect(
          validateInvoiceDraftStructure(
              draftWith(priceMinor: kMaxInvoiceLinePriceMinor)),
          isEmpty);
    });

    test('كمية فوق مليون وحدة أساسية: رفض صريح', () {
      final errors = validateInvoiceDraftStructure(
          draftWith(qtyBase: kMaxInvoiceLineQtyBase + 1, priceMinor: 1));
      expect(errors.whereType<InvoiceLineQtyAboveCeiling>(), hasLength(1));
    });

    test('الكمية عند السقف تمر — ومحصّل السقفين دون مدار ن-32', () {
      expect(
          validateInvoiceDraftStructure(draftWith(
              qtyBase: kMaxInvoiceLineQtyBase, priceMinor: 1)),
          isEmpty);
      // 10^6 × 10^12 = 10^18 دون سقف int64 (~9.2×10^18) — فبسط السطر
      // السليم لا يبلغ مدار BigInt أبداً (غاية ن-70).
      expect(
          kMaxInvoiceLineQtyBase * kMaxInvoiceLinePriceMinor < 9223372036854775807,
          isTrue);
    });
  });

  // ═══ ن-51: رفض القيمة السالبة بإذن الإدخال ═════════════════════
  group('ن-51 — القيمة السالبة بسطر إذن الإدخال تفسد التكلفة فتُرفض', () {
    StockReceiptDraft receiptWith(int? valueBaseMinor) => StockReceiptDraft(
          dateText: '2026-03-15',
          warehouseId: 1,
          reason: 'بضاعة وجدت',
          counterAccountId: 43,
          lines: [
            StockDocLineDraft(
                itemId: 1, qtyBase: 5, valueBaseMinor: valueBaseMinor),
          ],
        );

    test('القيمة السالبة مرفوضة بمدقق البنية — قبل أي كتابة', () {
      final errors = validateStockReceiptStructure(receiptWith(-5000));
      expect(errors.whereType<StockDocReceiptValueInvalid>(), hasLength(1));
      final described = describeStockDocValidationError(
          errors.whereType<StockDocReceiptValueInvalid>().single);
      expect(described, contains('يفسد التكلفة'));
    });

    test('القيمة الصفرية كذلك — قيمة تاريخية موجبة غير صفرية حصراً', () {
      expect(validateStockReceiptStructure(receiptWith(0))
          .whereType<StockDocReceiptValueInvalid>(), hasLength(1));
    });

    test('القيمة الموجبة تمر — والفراغ تقييم D-186 كما كان', () {
      expect(
          validateStockReceiptStructure(receiptWith(50000))
              .whereType<StockDocReceiptValueInvalid>(),
          isEmpty);
      expect(
          validateStockReceiptStructure(receiptWith(null))
              .whereType<StockDocReceiptValueInvalid>(),
          isEmpty);
    });

    test('بإذن الإخراج لا فحص قيمة صريحة — ليست عهده (تقييمه محركي)',
        () {
      final errors = validateStockIssueStructure(StockIssueDraft(
        dateText: '2026-03-15',
        warehouseId: 1,
        reason: 'تالف',
        counterAccountId: 596,
        lines: const [
          StockDocLineDraft(
              itemId: 1, qtyBase: 5, valueBaseMinor: -1),
        ],
      ));
      expect(errors.whereType<StockDocReceiptValueInvalid>(), isEmpty);
      expect(errors.whereType<StockDocQtyInvalid>(), isEmpty);
    });
  });
}
