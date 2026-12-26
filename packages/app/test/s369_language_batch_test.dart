// س369 — الموجة المجمّعة نقطة اللغة 3 (بأمر المالك «تابع التنفيذ في
// نقطة اللغة 3»): المحرك مسودات مهيكلة والشل مفاتيح ثنائية.
//
// عقود الثلاثة مواضع استهلاك محكومة هنا حرفاً:
//  1) شاشة الصلاحيات — تسميات الوحدات والبوابات وإفصاحاتها وملخصات
//     الأدوار (المرجع المجمد القائم بنصه الحرفي — كان بالمجال).
//  2) تسميات المستندات — الأنواع التسعة عشر وحالاتها وألسنة
//     الاستلام والجهة المعروضة (كانت بالخريطة والصفوف بالمحرك).
//  3) كتالوج الأخطاء ثنائي اللغة — كل رمز بعنوانه وإرشاده بمفتاحيه
//     معاً (العنوان والإرشاد كانا بالمجال).
//
// وتثبيت التطابق: خرائط التسميات المجمدة بالمجال (لسان مسودات حراس
// التخزين) والأنماط المجمدة (enum labels) تطابق مفاتيح الشل حرفاً فلا
// يفترق اللسانان أبداً.
//
// عرف البوابة: هذا الملف كُتب قبل ترحيل المفاتيح فكان أحمره الموثق
// تعطّل الترجمة بغياب أعضائه عن الفهرسَين والدوال عن الشل ثم خضر بعد
// الترحيل — فلا ترجمة بلا اختبار.

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart'
    show
        BankReconciliationListRow,
        BoxTransferListRow,
        CashAdjustmentListRow,
        InvoiceDocument,
        InvoiceListRow,
        VoucherListRow;
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/doc_labels.dart';
import 'package:diqqah_app/dq_catalog.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/l10n/strings_ar.dart' show SAr;
import 'package:diqqah_app/l10n/strings_en.dart' show SEn;
import 'package:diqqah_app/roles_screen.dart'
    show moduleLabelOf, roleSummaryOf, subGateHintOf, subGateLabelOf;

InvoiceListRow _invoiceRow({required String kind, required String number,
    String state = 'draft', int linesTotal = 0, int linesUndelivered = 0}) =>
    InvoiceListRow(
      id: 1,
      kind: kind,
      number: number,
      invoiceDate: '2026-01-01',
      state: state,
      totalDocMinor: 0,
      totalBaseMinor: 0,
      currencyCode: 'SAR',
      partyName: null,
      boxName: null,
      linesTotal: linesTotal,
      linesUndelivered: linesUndelivered,
      narration: null,
      lineNotes: '',
    );

VoucherListRow _voucherRow({required String kind, required String number,
    String state = 'draft', String? directAccountCode}) =>
    VoucherListRow(
      id: 1,
      kind: kind,
      number: number,
      voucherDate: '2026-01-01',
      state: state,
      amountDocMinor: 0,
      narration: null,
      currencyCode: 'SAR',
      partyName: null,
      directAccountCode: directAccountCode,
      boxName: 'الصندوق الرئيسي',
    );

void main() {
  group('س369-1: بوابات الصلاحيات بمفاتيح الشل', () {
    test('كل وحدة بعشرين مفتاحاً — لا fallback لمعرّف خام', () {
      for (final key in moduleKeys) {
        expect(moduleLabelOf(key), isNot(key),
            reason: 'الوحدة $key بلا مفتاح لسان');
      }
      expect(moduleLabelOf('invoices'), 'الفواتير');
      expect(moduleLabelOf('quotations'), 'عروض الأسعار');
    });

    test('تطابق الخريطة المجمدة بالمجال حرفاً (لسان مسودات الحراس)',
        () {
      // خرائط المجال بقيت مجمّدة لسانَ رسائل حراس التخزين — فلا
      // يفترق لسان الشل عنها أبداً.
      for (final key in moduleKeys) {
        expect(moduleLabelOf(key), moduleLabels[key],
            reason: 'الوحدة $key افترق لساناها');
      }
      // س408 (ج-1 — بسند س408 بعرف س387): البوابات الجديدة بعد س369
      // (تصدير البيانات والفترات والإقفال) بلا تسمية محركية — لسانها
      // بلسان الشل حصراً فتُفحص بذيل الحلقة لا بتفاعلها مع خريطة المجال
      // (الحارس س369: لا نمو لعربية المحرك بعد تجميد الخط).
      for (final gate in subGateKeys.where(
          (g) => subGateLabels.containsKey(g))) {
        expect(subGateLabelOf(gate), subGateLabels[gate],
            reason: 'البوابة $gate افترق لساناها');
      }
      for (final gate in subGateKeys) {
        expect(subGateLabelOf(gate), isNot(equals(gate)),
            reason: 'البوابة $gate بلا لسان شل — كل بوابة معروضة بلسانها');
      }
    });

    test('بوابات س367 ولسانها الموسوع وسطر إفصاحها', () {
      expect(subGateLabelOf(kFinancialReportsKey),
          'التقارير المالية (ميزان ودفتر يومية ومطابقة وضريبة وقوائم '
          'وصناديق وذمم وأعمار وعملات)');
      expect(subGateHintOf(kFinancialReportsKey), contains('بلا نقود باتاً'));
      expect(subGateHintOf(kItemMovesKey), contains('واردُها وصادرُها'));
      expect(subGateHintOf(kPartyStatementKey), contains('بقيوده وأرصدته'));
      for (final gate in subGateKeys) {
        expect(subGateHintOf(gate).trim(), isNotEmpty,
            reason: 'البوابة $gate بلا إفصاح');
      }
    });

    test('ملخصات الأدوار الستة بالمرجع المجمد القائم حرفاً', () {
      expect(roleSummaryOf(const RolePermissions('*')), 'كل الوحدات');
      expect(roleSummaryOf(const RolePermissions('')), 'لا وحدات');
      expect(roleSummaryOf(RolePermissions(defaultRolesPermissions['مدير']!)),
          'كل الوحدات');
      expect(
          roleSummaryOf(RolePermissions(defaultRolesPermissions['محاسب']!)),
          'الأطراف، الأصناف، الفواتير، السندات، الصناديق والبنوك، '
          'التقارير، دليل الحسابات، الإعدادات '
          '+ ترحيل مسودات الآخرين (الفواتير)، التقارير المالية (ميزان '
          'ودفتر يومية ومطابقة وضريبة وقوائم وصناديق وذمم وأعمار '
          'وعملات)، اعتماد التحصيلات المعلقة، '
          'حركة المادة (تفصيل حركات الصنف)، كشف حساب الطرف');
      expect(
          roleSummaryOf(
              RolePermissions(defaultRolesPermissions['أمين مستودع']!)),
          'الأصناف، التقارير + حركة المادة (تفصيل حركات الصنف)');
      expect(
          roleSummaryOf(RolePermissions(defaultRolesPermissions['بائع']!)),
          'الأطراف، الفواتير، السندات + كشف حساب الطرف');
      expect(
          roleSummaryOf(RolePermissions(defaultRolesPermissions['مندوب']!)),
          'الأطراف، الفواتير، السندات '
          '+ تعليق التحصيلات للاعتماد (القبض المعلق)، كشف حساب الطرف');
      expect(
          roleSummaryOf(
              RolePermissions(defaultRolesPermissions[kBareUserRoleName]!)),
          'لا وحدات');
    });

    test('الإنكليزية بلغة العرض — لا مفتاح بلا ترجمة', () {
      expect(SEn.moduleLabelInvoices, 'Invoices');
      expect(SEn.moduleLabelQuotations, 'Quotations');
      expect(SEn.subGateLabelPartyStatement, 'Party account statement');
      expect(SEn.subGateHintItemMoves.trim(), isNotEmpty);
      expect(SEn.rolesSummaryAll, 'All modules');
    });
  });

  group('س369-2: تسميات المستندات بمفاتيح الشل', () {
    test('الأنواع التسعة عشر بلا fallback لمعرّف خام', () {
      const kinds = [
        'move_general', 'move_sales', 'move_purchase', 'move_cash',
        'move_stock', 'invoice_sale', 'invoice_purchase',
        'invoice_sale_return', 'invoice_purchase_return', 'voucher_receipt',
        'voucher_payment', 'box_transfer', 'stock_transfer', 'stock_count',
        'cash_adjustment', 'bank_reconciliation', 'order_sale',
        'order_purchase', 'quotation',
      ];
      for (final k in kinds) {
        expect(docKindLabelOf(k), isNot(k), reason: 'النوع $k بلا مفتاح');
      }
      expect(docKindLabelOf('invoice_sale'), 'فاتورة بيع');
      expect(docKindLabelOf('voucher_payment'), 'سند دفع');
      expect(docKindLabelOf('quotation'), 'عرض سعر');
    });

    test('تطابق الأنماط المجمدة بالمجال حرفاً (لسان مسودات الفحص)',
        () {
      for (final k in InvoiceKind.values) {
        expect(docKindLabelOf(invoiceSequenceKind(k)), k.label,
            reason: 'فاتورة ${k.storageValue} افترق لساناها');
      }
      for (final k in VoucherKind.values) {
        expect(docKindLabelOf(voucherSequenceKind(k)), k.label,
            reason: 'سند ${k.storageValue} افترق لساناها');
      }
      for (final d in CashAdjustmentDirection.values) {
        expect(cashAdjustmentDirectionLabelOf(d.storageValue), d.label,
            reason: 'اتجاه ${d.storageValue} افترق لسانه');
      }
    });

    test('المرقّم بنوعه ورقمه والمسودة بنادِها — والرقم المخزن كما هو',
        () {
      expect(
          invoiceRowDisplayLabel(_invoiceRow(kind: 'sale', number: '26000001')),
          'فاتورة بيع 26000001');
      expect(
          invoiceRowDisplayLabel(
              _invoiceRow(kind: 'purchase', number: '2026/000009')),
          'فاتورة شراء 2026/000009');
      expect(
          invoiceRowDisplayLabel(_invoiceRow(kind: 'sale', number: '')),
          'فاتورة بيع — مسودة');
      expect(
          invoiceDisplayLabelOf(InvoiceDocument(
              id: 1,
              kind: 'sale',
              number: '26000001',
              partyId: null,
              cashBoxId: null,
              warehouseId: null,
              invoiceDate: '2026-01-01',
              dueDate: null,
              currencyId: 1,
              fxRate: 1,
              discountRate: 0,
              discountFixedDocMinor: null,
              subtotalDocMinor: 0,
              discountDocMinor: 0,
              taxDocMinor: 0,
              taxBaseMinor: 0,
              totalDocMinor: 0,
              totalBaseMinor: 0,
              state: 'draft',
              moveId: null,
              originalInvoiceId: null,
              narration: null)),
          'فاتورة بيع 26000001');
    });

    test('حالات الفاتورة الأربع بلسانها القائم', () {
      expect(invoiceRowStateLabel(_invoiceRow(kind: 'sale', number: '1', state: 'draft')),
          'مسودة');
      expect(invoiceRowStateLabel(_invoiceRow(kind: 'sale', number: '1', state: 'posted')),
          'مرحّلة');
      expect(invoiceRowStateLabel(_invoiceRow(kind: 'sale', number: '1', state: 'paid')),
          'مدفوعة');
      expect(invoiceRowStateLabel(_invoiceRow(kind: 'sale', number: '1', state: 'partially_paid')),
          'جزئية');
    });

    test('لسان الاستلام الثلاثي (الدفعة 21/F-168) بنصه القائم', () {
      expect(
          invoiceRowReceiptLabel(_invoiceRow(
              kind: 'sale', number: '1', linesTotal: 2, linesUndelivered: 0)),
          'مكتمل الاستلام');
      expect(
          invoiceRowReceiptLabel(_invoiceRow(
              kind: 'sale', number: '1', linesTotal: 2, linesUndelivered: 1)),
          'جزئي: مستلم 1 من 2');
      expect(
          invoiceRowReceiptLabel(_invoiceRow(
              kind: 'sale', number: '1', linesTotal: 2, linesUndelivered: 2)),
          'غير مستلم');
    });

    test('السند المعلّق بلسان عقد س104 والجهة بحسابها الصريح', () {
      expect(
          voucherRowDisplayLabel(_voucherRow(
              kind: 'receipt', number: '', state: 'held')),
          'سند قبض — معلّق في الطريق');
      expect(
          voucherRowDisplayLabel(_voucherRow(
              kind: 'payment', number: '', state: 'draft')),
          'سند دفع — مسودة');
      expect(
          voucherRowDisplayLabel(_voucherRow(kind: 'receipt', number: '26000002')),
          'سند قبض 26000002');
      expect(voucherRowStateLabel(_voucherRow(kind: 'receipt', number: '1', state: 'held')),
          'معلّق — في الطريق');
      expect(voucherRowStateLabel(_voucherRow(kind: 'receipt', number: '1', state: 'rejected')),
          'مرفوض');
      final counterpart =
          _voucherRow(kind: 'receipt', number: '1', directAccountCode: '215');
      expect(voucherRowCounterpartLabel(counterpart), 'حساب 215');
    });

    test('التحويل والتسوية والتسوية البنكية بلسانها القائم', () {
      const transfer = BoxTransferListRow(
          id: 1,
          number: '26000003',
          transferDate: '2026-01-01',
          state: 'posted',
          amountDocMinor: 0,
          narration: null,
          currencyCode: 'SAR',
          fromBoxName: 'أ',
          toBoxName: 'ب');
      expect(boxTransferRowDisplayLabel(transfer), 'تحويل بين صناديق 26000003');
      expect(boxTransferRowStateLabel(transfer), 'مرحّل');
      const draftTransfer = BoxTransferListRow(
          id: 2,
          number: '',
          transferDate: '2026-01-01',
          state: 'draft',
          amountDocMinor: 0,
          narration: null,
          currencyCode: 'SAR',
          fromBoxName: 'أ',
          toBoxName: 'ب');
      expect(boxTransferRowDisplayLabel(draftTransfer), 'تحويل بين صناديق — مسودة');

      const adjustment = CashAdjustmentListRow(
          id: 1,
          number: '26000004',
          adjustmentDate: '2026-01-01',
          direction: 'shortage',
          state: 'posted',
          reason: '',
          amountDocMinor: 0,
          currencyCode: 'SAR',
          boxName: 'الصندوق');
      expect(cashAdjustmentRowDisplayLabel(adjustment), 'تسوية صندوق 26000004');
      expect(cashAdjustmentRowStateLabel(adjustment), 'مرحّل');
      expect(cashAdjustmentRowDirectionLabel(adjustment), 'عجز');

      const recon = BankReconciliationListRow(
          id: 1,
          number: '26000005',
          dateText: '2026-01-01',
          boxName: 'البنك',
          direction: CashAdjustmentDirection.overage,
          statementBalanceDocMinor: 0,
          bookBalanceDocMinor: 0,
          amountDocMinor: 0,
          reason: '',
          state: 'posted',
          currencyCode: 'SAR');
      expect(bankReconRowDisplayLabel(recon), 'تسوية بنكية 26000005');
      expect(bankReconRowStateLabel(recon), 'مرحّلة');
      expect(cashAdjustmentDirectionLabelOf('overage'), 'زيادة');
    });

    test('مستند حركة الصنف مهيكل (docKind/docNumber) وبلا مستند «—»', () {
      expect(stockMoveDocLabel('purchase', '26000001'), 'فاتورة شراء 26000001');
      expect(stockMoveDocLabel(null, null), '—');
      expect(stockMoveDocLabel('sale', ''), '—');
    });

    test('الإنكليزية بلغة العرض — مبدّل زمن التشغيل بلسان ثنائي', () {
      S.setLanguage('en');
      addTearDown(() => S.setLanguage('ar'));
      expect(docKindLabelOf('invoice_sale'), 'Sales invoice');
      expect(invoiceRowStateLabel(
          _invoiceRow(kind: 'sale', number: '1', state: 'posted')), 'Posted');
      expect(
          invoiceRowReceiptLabel(_invoiceRow(
              kind: 'sale', number: '1', linesTotal: 2, linesUndelivered: 1)),
          'Partial: received 1 of 2');
      expect(moduleLabelOf('invoices'), 'Invoices');
      expect(roleSummaryOf(const RolePermissions('*')), 'All modules');
    });
  });

  group('س369-3: كتالوج الأخطاء ثنائي اللغة بمفاتيح الشل', () {
    final all = [...diqqahErrorCodes, diqqahUnclassifiedError];

    test('التغطية الكاملة: كل رمز بعنوانه وإرشاده بلا يتيم', () {
      for (final e in all) {
        expect(dqTitleOf(e.code).trim(), isNotEmpty,
            reason: '${e.code} بلا عنوان');
        expect(dqGuidanceOf(e.code).trim(), isNotEmpty,
            reason: '${e.code} بلا إرشاد');
      }
    });

    test('الإنكليزية تغطي كل رمز كذلك (ثنائية كاملة)', () {
      S.setLanguage('en');
      addTearDown(() => S.setLanguage('ar'));
      for (final e in all) {
        expect(dqTitleOf(e.code), isNot(e.code),
            reason: '${e.code} بلا عنوان إنكليزي — سقط للمفتاح الافتراضي');
        expect(dqGuidanceOf(e.code).trim(), isNotEmpty,
            reason: '${e.code} بلا إرشاد إنكليزي');
      }
    });

    test('تثبيت النص العربي القائم حرفاً (لا تحريف بالتوليد)', () {
      expect(dqTitleOf('DQ-0101'), 'قيد غير متوازن');
      expect(dqGuidanceOf('DQ-0103'),
          'القيد المرحّل لقطة تاريخية. صحّح بقيد عكس لا بتعديل الأصل.');
      expect(dqTitleOf('DQ-0301'), 'رصيد الصندوق لا يكفي');
      expect(dqTitleOf('DQ-1117'), 'جهاز مُبطَل يحاول المزامنة');
      expect(dqTitleOf('DQ-0999'), 'خطأ غير مصنف');
      expect(SAr.dq0999Guidance, contains('ليُرقَّم بدفعة قادمة'));
    });

    test('تثبيت الترجمة الإنجليزية (عينات حاكمة)', () {
      expect(SEn.dq0101Title, 'Unbalanced journal entry');
      expect(SEn.dq0101Guidance,
          'Total debit does not equal total credit. Review the entry '
          'lines and their values, then post again.');
      expect(SEn.dq1027Title, 'Sign-in temporarily locked');
      expect(SEn.dq0999Title, 'Unclassified error');
    });

    test('المجهول يعرض رمزه فلا سكوت (F-016)', () {
      expect(dqTitleOf('DQ-0000'), 'DQ-0000');
      expect(dqGuidanceOf('DQ-0000'), '');
    });
  });
}
