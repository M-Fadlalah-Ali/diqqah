// اختبارات س343 المجالية (موجة م8-1 — قرار المالك س2): فحص سلامة
// البيانات القائم عند الطلب — المكرر بعد التوحيد (أصناف/وحدات/
// باركود) والبيانات غير المنقّاة (علامات لا تُرى ومحارف تحكم وفراغات
// طرفية)، بمصدر وصفٍ واحد [deepCleanStoredName] يحكم الفحص والإصلاح
// معاً، والمكرر قرار المالك بطاقةً بطاقة لا إصلاحاً آلياً.
import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('س343/س2 — التنقية العميقة للقيم القائمة', () {
    test('deepCleanStoredName: العلامات غير المرئية والتحكم والفراغات '
        'تُجرَّد والنص المرئي باقٍ حرفاً', () {
      expect(deepCleanStoredName('شاي \u200B'), 'شاي');
      expect(deepCleanStoredName('  قطعة  '), 'قطعة');
      expect(deepCleanStoredName('a\u0000b'), 'ab',
          reason: 'محارف التحكم بلصقٍ خفي تُجرَّد من القائم لا تُرفض '
              'كالإدخال الجديد');
      expect(deepCleanStoredName('سليم'), 'سليم',
          reason: 'النقي لا يُمس');
    });

    test('النقية لا تُفتَّش: deepClean لا يغير النص السليم فلا مخالفة',
        () {
      const clean = 'زيت محلي';
      expect(deepCleanStoredName(clean), clean);
    });
  });

  group('س343/س2 — الفحص النقي: المكرر بعد التوحيد والبيانات غير '
      'المنقّاة', () {
    test('قاعدة نظيفة: تقرير سليم بلا مخالفات', () {
      final report = auditDataIntegrity(
        items: const [
          IntegrityItemRow(id: 1, sku: 'A1', name: 'زيت'),
          IntegrityItemRow(id: 2, sku: 'A2', name: 'شاي'),
        ],
        units: const [IntegrityUnitRow(id: 5, name: 'قطعة')],
        barcodes: const [IntegrityBarcodeRow(id: 9, barcode: '0123')],
      );
      expect(report.isClean, isTrue);
      expect(report.duplicateCount, 0);
      expect(report.uncleanCount, 0);
    });

    test('أصناف مفتاحها واحد بعد التوحيد: مجموعة واحدة تسم أعضاءها '
        '«اسمنت» و«إسمنت»', () {
      final report = auditDataIntegrity(
        items: const [
          IntegrityItemRow(id: 1, sku: 'C1', name: 'اسمنت'),
          IntegrityItemRow(id: 2, sku: 'C2', name: 'إسمنت'),
          IntegrityItemRow(id: 3, sku: 'C3', name: 'شاي'),
        ],
        units: const [],
        barcodes: const [],
      );
      expect(report.duplicateCount, 1);
      expect(report.uncleanCount, 0);
      final issue = report.issues.single;
      expect(issue.kind, DataIntegrityIssueKind.duplicateItemName);
      expect(issue.description, contains('«اسمنت» (كود C1)'));
      expect(issue.description, contains('«إسمنت» (كود C2)'));
      expect(report.autoFixable, isEmpty,
          reason: 'المكرر لا يُصلَح آلياً — دمج الأصناف مساس بتاريخها '
              'المالي وقراره بيد المالك');
    });

    test('وحدتان بمفتاح واحد («قطعة»/«قطعه») ورمزا باركود بمفتاح واحد '
        '(أرقام لوحتين)', () {
      final report = auditDataIntegrity(
        items: const [],
        units: const [
          IntegrityUnitRow(id: 1, name: 'قطعة'),
          IntegrityUnitRow(id: 2, name: 'قطعه'),
        ],
        barcodes: const [
          IntegrityBarcodeRow(id: 7, barcode: '0123'),
          IntegrityBarcodeRow(id: 8, barcode: '٠١٢٣'),
        ],
      );
      expect(report.duplicateCount, 2);
      expect(report.issues.where(
              (i) => i.kind == DataIntegrityIssueKind.duplicateUnitName),
          hasLength(1));
      expect(
          report.issues.where(
              (i) => i.kind == DataIntegrityIssueKind.duplicateBarcode),
          hasLength(1),
          reason: 'D-297: الأرقام الهندية واللاتينية مفتاح واحد '
              'للباركود');
    });

    test('غير المنقّى: حقل لكل مخالفة بمعرّف صاحبها — قابلة للإصلاح '
        'الآلي', () {
      final report = auditDataIntegrity(
        items: const [
          IntegrityItemRow(id: 1, sku: 'A1 ', name: 'زيت\u200B'),
          IntegrityItemRow(id: 2, sku: 'A2', name: 'سليم', category: ' خمس'),
        ],
        units: const [IntegrityUnitRow(id: 5, name: ' قطعة')],
        barcodes: const [IntegrityBarcodeRow(id: 9, barcode: ' 0123')],
      );
      // الحقول: كود الصنف الأول (فراغ طرفي) واسمه (علامة خفية)
      // وفئة الثاني (فراغ) واسم الوحدة (فراغ) والرمز (فراغ) = 5.
      expect(report.uncleanCount, 5);
      expect(report.autoFixable, hasLength(5));
      expect(report.duplicateCount, 0);
      for (final i in report.issues) {
        expect(i.affectedId, isNotNull,
            reason: 'الإصلاح الآلي يجد صاحبها بمعرّفها');
      }
    });
  });
}
