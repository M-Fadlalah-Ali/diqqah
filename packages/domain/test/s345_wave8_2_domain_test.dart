// اختبارات س345 المجالية (موجة م8-2): ن-55 ترتيب البحث بالباركود
// (درجته كانت صفراً فلا يظهر الصنف بأول النتائج) — وIT-1/IT-4 فهرس
// البحث المطبَّع المبني مرة عند التحميل — وIT-3 تنقية الكود والفئة
// كالاسم وحدود الأطوال المقترحة وسقف السعر.
import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('س345/ن-55 — الترتيب بالباركود: الرمز المكتوب صنفه أول', () {
    test('درجة الرمز التام 3 والاسم الذي يبدأ به 2 — فالرمز أول', () {
      final barcodeItem = ItemSearchFields(
        name: 'زيت محلي',
        sku: '1001',
        barcodes: const ['5280'],
      ).normalized();
      final nameItem = ItemSearchFields(name: '5280 شاي لذيذ', sku: '2002')
          .normalized();
      expect(
        searchRelevanceScore('5280', barcodeItem.rankingFields(),
            fieldsPreNormalized: true),
        3,
        reason: 'الرمز تطابق تام بعد التطبيع',
      );
      expect(
        searchRelevanceScore('5280', nameItem.rankingFields(),
            fieldsPreNormalized: true),
        2,
        reason: 'الاسم يبدأ به فدرجته بداية الحقل',
      );
    });

    test('orderSearchResults يقدم صاحب الرمز على صاحب الاسم (أول خمسة '
        'صادقة بلا فهرس وبفهرس سواء)', () {
      final holder = ItemSearchFields(
              name: 'زيت', sku: '1001', barcodes: const ['5280'])
          .normalized();
      final distractor =
          ItemSearchFields(name: '5280 شاي', sku: '2002').normalized();
      for (final pre in [false, true]) {
        final ranked = orderSearchResults<ItemSearchFields>(
          results: [distractor, holder],
          order: SearchResultOrder.closest,
          query: '5280',
          fieldsOf: (f) => f.rankingFields(),
          fieldsPreNormalized: pre,
          nameOf: (f) => f.name,
          numberOf: (f) => f.sku,
        );
        expect(ranked.first.sku, '1001',
            reason: pre ? 'بالفهرس المطبَّع' : 'بالمسار القائم');
      }
    });

    test('الأرقام الهندية تجد الرمز وترتبه أولاً (D-297 بن-55)', () {
      final holder = ItemSearchFields(
              name: 'سمنة', sku: '77', barcodes: const ['5280'])
          .normalized();
      expect(holder.matchesQuery('٥٢٨٠'), isTrue,
          reason: 'اللوحة الهندية تجد الرمز اللاتيني');
      expect(
        searchRelevanceScore('٥٢٨٠', holder.rankingFields(),
            fieldsPreNormalized: true),
        3,
        reason: 'تطبيع الاستعلام يجعل التطابق تاماً بالدرجة ذاتها',
      );
    });
  });

  group('س345/IT-4 — الفهرس المطبَّع: تطابق كامل مع المسار القائم', () {
    test('normalized() يطابق matchesQuery الخام على كل العينات '
        'والاستعلامات', () {
      final samples = <(String, String, String, List<String>)>[
        ('زيت محلي', '100', 'غذائيه', const ['0123']),
        ('إسمنت', 'C1', '', const []),
        ('احمد', 'أحمد', 'مواد غذائيه', const []),
        ('قطعة س275', '2002', '5280 شاي', const ['٥٢٨٠', '99']),
      ];
      const queries = [
        'زيت 100',
        'اسمنت',
        'احمد',
        'غذائيه',
        '5280',
        '٥٢٨٠',
        'قطعة',
        '99',
      ];
      for (final (name, sku, category, barcodes) in samples) {
        final raw = ItemSearchFields(
            name: name, sku: sku, category: category, barcodes: barcodes);
        final indexed = raw.normalized();
        // والفهرس فهرس: نسخته ثابتة التطبيع (idempotent).
        expect(indexed.normalized(), same(indexed),
            reason: 'الفهرس لا يعاد بناؤه من نفسه');
        for (final q in queries) {
          expect(indexed.matchesQuery(q), raw.matchesQuery(q),
              reason: '«$q» على «$name» — الفهرس والمسار الخام بعين واحدة');
        }
      }
    });
  });

  group('س345/IT-3 — تنقية الكود والفئة وحدود الأطوال والسقف', () {
    final empty = ItemUniquenessIndex.build(const []);

    ItemDraft draft({
      String sku = 'K1',
      String name = 'صنف',
      String category = '',
      int purchase = 0,
      int sale = 0,
    }) =>
        ItemDraft(
          sku: sku,
          name: name,
          category: category,
          kind: ItemKind.good,
          baseUnitId: 1,
          purchasePriceMinor: purchase,
          salePriceMinor: sale,
        );

    test('علامة غير مرئية بالكود تُجرَّد فيمر بقائمة بيضاء D-171', () {
      final errors =
          validateItemDraft(draft(sku: 'A\u200B12'), existing: empty);
      expect(errors.whereType<ItemSkuInvalidFormat>(), isEmpty,
          reason: 'IT-3: الكود ينقّى كالاسم فلا يرفض غبار لصقه الخفي');
      expect(errors, isEmpty);
    });

    test('محارف التحكم بالفئة مرفوضة كالاسم (D-170 نفسه)', () {
      final errors = validateItemDraft(
        draft(category: 'مقولة\x01'),
        existing: empty,
      );
      expect(errors.whereType<ItemNameControlChars>(), isNotEmpty);
    });

    test('حدود الأطوال المقترحة: الاسم 160 والكود 60 والفئة 80', () {
      expect(kItemNameMaxLength, 160);
      expect(kItemSkuMaxLength, 60);
      expect(kItemCategoryMaxLength, 80);
      expect(
        validateItemDraft(draft(name: 'ا' * (kItemNameMaxLength + 1)),
                existing: empty)
            .whereType<ItemNameTooLong>(),
        isNotEmpty,
      );
      expect(
        validateItemDraft(
                draft(category: 'ف' * (kItemCategoryMaxLength + 1)),
                existing: empty)
            .whereType<ItemCategoryTooLong>(),
        isNotEmpty,
      );
      final longSku = validateItemDraft(
        draft(sku: 'K' * (kItemSkuMaxLength + 1)),
        existing: empty,
      );
      expect(longSku.whereType<ItemSkuTooLong>(), isNotEmpty);
      expect(longSku.whereType<ItemSkuInvalidFormat>(), isEmpty,
          reason: 'الكود الطويل داخل القائمة البيضاء — علّته الطول وحده');
    });

    test('الكود القائم الطويل غير المتغير يمر عند تعديل غيره '
        '(استثناء D-171 ذاته)', () {
      final longSku = 'K' * 65;
      final withOld = ItemUniquenessIndex.build(const [
        ExistingItem(id: 7, sku: longSku, name: 'صنف قديم', isActive: true),
      ]);
      final errors = validateItemDraft(
        draft(sku: longSku, name: 'صنف قديم معدل'),
        existing: withOld,
        excludeItemId: 7,
      );
      expect(errors, isEmpty,
          reason: 'لا يُحبس تعديل اسم صنف قديم بكودِ ما قبل الحدود');
    });

    test('سقف السعر: 10^12 يمر و10^12+1 مرفوض', () {
      expect(
        validateItemDraft(draft(purchase: kMaxItemPriceMinor),
                existing: empty)
            .whereType<ItemPriceAboveCeiling>(),
        isEmpty,
      );
      final errs = validateItemDraft(
        draft(purchase: kMaxItemPriceMinor + 1),
        existing: empty,
      );
      expect(errs.whereType<ItemPriceAboveCeiling>(), isNotEmpty);
    });

    test('فحص السلامة يصف الأطوال الزائدة بلا إصلاح آلي (وفاء وعد م8-1)',
        () {
      final report = auditDataIntegrity(
        items: [
          IntegrityItemRow(
              id: 1, sku: 'K' * (kItemSkuMaxLength + 5), name: 'ا' * 200),
          IntegrityItemRow(id: 2, sku: 'سليم', name: 'سليم'),
        ],
        units: const [IntegrityUnitRow(id: 5, name: 'قطعة')],
        barcodes: const [],
      );
      final lengths = report.issues
          .where((i) => i.kind == DataIntegrityIssueKind.excessiveLengthItemField)
          .toList();
      expect(lengths, isNotEmpty);
      expect(lengths.first.description, contains('الكود (65 محرفاً)'));
      expect(report.autoFixable.where((i) =>
              i.kind == DataIntegrityIssueKind.excessiveLengthItemField),
          isEmpty,
          reason: 'القص مساس بالمعنى — قرار المالك ببطاقتها');
    });
  });

}
