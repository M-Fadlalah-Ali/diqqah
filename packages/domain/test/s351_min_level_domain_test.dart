// اختبارات س351 المجالية (بقايا موجة م8 — خاتمة IC-11 بكلمة المالك
// الحرفية: «الحد الأدنى يختلف من صنف لآخر وهو حقل يدخل فيه المستخدم
// الكمية وبعده قائمة منسدلة لتحديد الوحدة»):
//
// - قالب الأصناف يرتفع إلى v3 بعموده الثامن «الحد الأدنى» — قيمته
//   كمية صحيحة بوحدة الصنف الأساسية (عمود «الوحدة» بصفه)؛ الفراغ
//   بلا مساس، والصفر إزالة صريحة، والموجب ضبطٌ — والكسور والسالب
//   رفض صفٍّ برسالة تسمّي علّته.
// - الخطة: الإنشاء يحمله (null بلا حد)، والتحديث بلسان IC-10 —
//   المساوي ليس تغييراً، والصفر يزيل الحد القائم، والفراغ لا يمسه.
import 'dart:convert';

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  List<int> bytesOf(List<String> lines) => utf8.encode(lines.join('\n'));

  const itemsLabelsV3 =
      'كود الصنف,الاسم,الوحدة,عملة السعر,سعر الشراء,سعر البيع,الباركود,'
      'الحد الأدنى';

  ItemsFileParse parseItemsV3(List<String> rows) => parseItemsFile(bytesOf([
        'dq-import:items,3',
        itemsLabelsV3,
        ...rows,
      ]));

  // ═══ القالب v3 — العمود الثامن ═════════════════════════════════
  group('س351 — قالب الأصناف v3 بعمود «الحد الأدنى»', () {
    test('القالب بإصداره الثالث وثمانية أعمدة — ثامنها «الحد الأدنى»',
        () {
      final t = importTemplateOf(ImportTemplateId.items)!;
      expect(t.version, 3);
      expect(t.columnCount, 8);
      expect(t.columns.last.key, 'min_qty');
      expect(t.columns.last.label, 'الحد الأدنى');
      expect(t.markerLine, 'dq-import:items,3');
    });

    test('ملف v2 القديم يُرفض برسالة إصدار — فيعيد المالك تنزيل القالب',
        () {
      final parse = parseItemsFile(bytesOf([
        'dq-import:items,2',
        'كود الصنف,الاسم,الوحدة,عملة السعر,سعر الشراء,سعر البيع,الباركود',
        'K1,صنف أ,قطعة,,100,,',
      ]));
      expect(parse.isRejected, isTrue);
      expect(parse.errors.single.dqCode, dqImportTemplateUnknown);
      expect(parse.errors.single.description, contains('إصدار القالب'));
    });
  });

  // ═══ تحليل العمود الثامن ════════════════════════════════════════
  group('س351 — تحليل عمود الحد الأدنى (كمية صحيحة بالأساسية)', () {
    test('الفراغ يمر بلا حد — لا مساس بالقائم', () {
      final parse = parseItemsV3(['K1,صنف أ,قطعة,,100,,,']);
      expect(parse.errors, isEmpty, reason: '${parse.errors}');
      expect(parse.rows.single.minQtyRaw, isNull);
    });

    test('الموجب الصحيح يمر خاماً كما كُتب', () {
      final parse = parseItemsV3(['K1,صنف أ,قطعة,,100,,,12']);
      expect(parse.errors, isEmpty, reason: '${parse.errors}');
      expect(parse.rows.single.minQtyRaw, '12');
    });

    test('الصفر يمر — إزالة صريحة بلغة الملف', () {
      final parse = parseItemsV3(['K1,صنف أ,قطعة,,100,,,0']);
      expect(parse.errors, isEmpty, reason: '${parse.errors}');
      expect(parse.rows.single.minQtyRaw, '0');
    });

    test('الأرقام الهندية تُقرأ بقيمتها «١٢» = 12 (ن-68 عينها)', () {
      final parse = parseItemsV3(['K1,صنف أ,قطعة,,100,,,١٢']);
      expect(parse.errors, isEmpty, reason: '${parse.errors}');
      expect(parse.rows.single.minQtyRaw, '١٢');
    });

    test('الكسر يرفض صفه — كمية الحد صحيحة بلا كسور', () {
      final parse = parseItemsV3(['K1,صنف أ,قطعة,,100,,,12.5']);
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty);
      expect(parse.errors.single.column, 8);
      expect(parse.errors.single.description, contains('بلا كسور'));
    });

    test('الفاصلة العربية بكسر كذلك رفض — «١٢٫٥» ليست كمية صحيحة', () {
      final parse = parseItemsV3(['K1,صنف أ,قطعة,,100,,,١٢٫٥']);
      expect(parse.isRejected, isTrue);
      expect(parse.errors.single.column, 8);
    });

    test('السالب يرفض صفه — لا حد أدنى سالب (روح س6)', () {
      final parse = parseItemsV3(['K1,صنف أ,قطعة,,100,,,-3']);
      expect(parse.isRejected, isTrue);
      expect(parse.rows, isEmpty);
      expect(parse.errors.single.description, contains('سالب'));
    });

    test('الصف الفاسد وحده يُرفض — الناجي يمر (سياسة الصف س2)', () {
      final parse = parseItemsV3([
        'K1,صنف أ,قطعة,,100,,,12',
        'K2,صنف ب,قطعة,,100,,,x9',
        'K3,صنف ج,قطعة,,100,,,7',
      ]);
      expect(parse.rows, hasLength(2),
          reason: 'الصف كله أو لا شيء — الفاسد وحده يسقط');
      expect(parse.errors, hasLength(1));
      expect(parse.errors.single.row, parse.rows.first.row + 1);
    });
  });

  // ═══ الخطة — الإنشاء والتحديث ══════════════════════════════════
  group('س351 — خطة الاستيراد: الحد الأدنى إنشاءً وتحديثاً', () {
    const currencies = <String, ImportCurrencyRef>{
      'SYP': ImportCurrencyRef(
          id: 1, code: 'SYP', minorUnits: 2, isBase: true),
    };
    final existingItems = ItemUniquenessIndex.build(const [
      ExistingItem(id: 20, sku: 'K101', name: 'أحمد', isActive: true),
    ]);
    final units = UnitUniquenessIndex.build(const [
      ExistingUnit(id: 3, name: 'قطعة', isActive: true),
    ]);

    ExistingItemImportRef refOf({int? minQty}) => ExistingItemImportRef(
          id: 20,
          sku: 'K101',
          name: 'أحمد',
          unitName: 'قطعة',
          purchasePriceMinor: 100000,
          salePriceMinor: 125000,
          priceCurrencyId: 1,
          minQty: minQty,
        );

    ItemsImportPlan planOf(List<String> rows,
            {ImportExistingPolicy policy = ImportExistingPolicy.updateExisting,
            int? existingMin}) =>
        planItemsImport(
          parseItemsV3(rows),
          currencies: currencies,
          existing: existingItems,
          units: units,
          existingDetails: {20: refOf(minQty: existingMin)},
          policy: policy,
        );

    test('الإنشاء يحمل الحد موجباً — والفراغ والصفر بلا حد', () {
      final plan = planOf([
        'K900,صنف جديد,قطعة,,100,,,12',
        'K901,صنف ب,قطعة,,100,,,',
        'K902,صنف ج,قطعة,,100,,,0',
      ], policy: ImportExistingPolicy.addNew);
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.creates, hasLength(3));
      expect(plan.creates[0].minQty, 12);
      expect(plan.creates[1].minQty, isNull,
          reason: 'الفراغ بلا حد على الجديد');
      expect(plan.creates[2].minQty, isNull,
          reason: 'الصفر «بلا حد بلا معنى» بحرس التخزين القائم (د6)');
    });

    test('التحديث: قيمة جديدة تُكتب وفرقٌ يعرضها', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,,20'],
          existingMin: 12);
      expect(plan.updates, hasLength(1));
      expect(plan.updates.single.newMinQty, 20);
      final diff = plan.differences
          .firstWhere((d) => d.columnKey == 'min_qty');
      expect(diff.updated, isTrue);
      expect(diff.oldValue, '12');
      expect(diff.newValue, '20');
      expect(diff.columnLabel, 'الحد الأدنى');
    });

    test('IC-10 عينه — المساوي للقائم ليس تغييراً يعاد كتابته', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,,12'],
          existingMin: 12);
      expect(plan.updates, isEmpty);
      expect(plan.skipped, hasLength(1));
      expect(plan.errors, isEmpty);
    });

    test('الصفر يزيل الحد القائم — فرقٌ «12» إلى «—»', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,,0'],
          existingMin: 12);
      expect(plan.updates, hasLength(1));
      expect(plan.updates.single.newMinQty, 0,
          reason: 'الصفر إزالة صريحة لا فراغٌ يتجاوز');
      final diff =
          plan.differences.firstWhere((d) => d.columnKey == 'min_qty');
      expect(diff.updated, isTrue);
      expect(diff.oldValue, '12');
      expect(diff.newValue, '—');
    });

    test('إزالة حدٍّ غير قائم ليست تغييراً — الصف يتخطى', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,,0'],
          existingMin: null);
      expect(plan.updates, isEmpty);
      expect(plan.skipped, hasLength(1));
      expect(plan.errors, isEmpty);
    });

    test('الفراغ لا يمس القائم — ولو تغيرت بقية الصف', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1400,,'],
          existingMin: 12);
      expect(plan.updates, hasLength(1));
      expect(plan.updates.single.newMinQty, isNull,
          reason: 'الفراغ «لا مساس» — الحد القائم باقٍ');
      expect(plan.updates.single.newSalePriceMinor, 140000);
      expect(
          plan.differences
              .where((d) => d.columnKey == 'min_qty'),
          isEmpty);
    });

    test('ضبط حدٍّ على قائم بلا حد: فرق «—» إلى القيمة', () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,,5'],
          existingMin: null);
      expect(plan.updates, hasLength(1));
      expect(plan.updates.single.newMinQty, 5);
      final diff =
          plan.differences.firstWhere((d) => d.columnKey == 'min_qty');
      expect(diff.oldValue, '—');
      expect(diff.newValue, '5');
    });

    test('سياسة «إضافة جديد»: فرق الحد يعرض بلا كتابة (نمط الاسم)',
        () {
      final plan = planOf(['K101,أحمد,قطعة,,1000,1250,,20'],
          policy: ImportExistingPolicy.addNew, existingMin: 12);
      expect(plan.updates, isEmpty);
      expect(plan.skipped, hasLength(1));
      final diff =
          plan.differences.firstWhere((d) => d.columnKey == 'min_qty');
      expect(diff.updated, isFalse);
      expect(diff.note, contains('يُتخطى'));
    });
  });
}
