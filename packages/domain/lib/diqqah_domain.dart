library diqqah_domain;

// س325 (موجة التنظيم — مقترح كلود ملحق أ §م): المجلدات الاثنا عشر،
// والتصدير بالأسماء نفسها التي كانت قبل النقل حرفاً حرفاً.

// common — المشترك: التواريخ الموحدة والهجري والأسرار والبحث والاقتراح
export 'src/common/dates.dart';
export 'src/common/hijri.dart';
export 'src/common/error_codes.dart';
export 'src/common/search_order.dart';
export 'src/common/suggest.dart';

// money — العملات وأسعارها ومقياسها المكبَّر
export 'src/money/money.dart';
export 'src/money/money_text.dart';
export 'src/money/currencies.dart';
export 'src/money/fx_reval.dart'; // س441: إعادة تقييم العملات عند الإقفال
export 'src/money/rates_csv.dart'; // س444: استيراد أسعار العملات من CSV
export 'src/assets/fixed_assets.dart'; // س453: الأصول الثابتة والإهلاك
export 'src/payroll/recurring_accruals.dart'; // س454: الرواتب والاستحقاقات المتكررة (D-221)
export 'src/budgets/budgets.dart'; // س455: الموازنات التقديرية (D-222)
export 'src/banking/cheques.dart'; // س458: سجل الشيكات (D-219)
export 'src/money/iso4217_catalog.dart';
export 'src/money/iso4217_lookup.dart';

// accounting — الدفتر والدليل والفترات والإقفال والتقارير المالية
export 'src/accounting/journal.dart';
export 'src/accounting/chart.dart';
export 'src/accounting/periods.dart';
export 'src/accounting/year_close.dart';
export 'src/accounting/financials.dart';
export 'src/accounting/bank_reconciliation.dart';
export 'src/accounting/tax.dart';
export 'src/accounting/integrity.dart';
export 'src/accounting/setup.dart';

// documents — الفواتير والسندات والأوامر والعروض
export 'src/documents/invoice/invoice.dart';
export 'src/documents/voucher/voucher.dart';
export 'src/documents/orders.dart';
export 'src/documents/quotations.dart';

// inventory — الأصناف والمستندات المخزنية والتسعير
export 'src/inventory/item.dart';
// س2 (موجة م8-1): فحص سلامة البيانات القائم عند الطلب.
export 'src/inventory/data_integrity.dart';
export 'src/inventory/stock_doc.dart';
export 'src/inventory/stock_count.dart';
export 'src/inventory/stock_transfer.dart';
export 'src/inventory/assembly.dart';
export 'src/inventory/bundle.dart';
export 'src/inventory/unit_group.dart';
export 'src/inventory/warehouses.dart';
// سادساً (س325): قرار كفاية المخزون النقي — س165 + F-042.
export 'src/inventory/stock_decision.dart';
export 'src/inventory/pricing.dart';
export 'src/inventory/bulk_price.dart';

// parties — الأطراف ومتابعاتهم
export 'src/parties/party.dart';
export 'src/parties/follow_ups.dart';

// reports — التقارير النقية
export 'src/reports/reports.dart';

// import — محرك الاستيراد
export 'src/import/import_core.dart';

// security — الصلاحيات وتشفير السجل
export 'src/security/permissions.dart';
export 'src/security/log_cipher.dart';

// backup — النسخ وجدولتها ونافذة الرجوع
export 'src/backup/backup.dart';
export 'src/backup/backup_schedule.dart';
export 'src/backup/rollback_window.dart';

// sync — أعضاء المزامنة وأجهزتها وجسورها
export 'src/sync/sync_bundle.dart';
export 'src/sync/sync_devices.dart';
export 'src/sync/sync_membership.dart';
export 'src/sync/sync_adapter.dart';
export 'src/sync/sync_file_bridge.dart';
export 'src/sync/sync_cloud_archive.dart';

// infra — خارج منطقة النقاء: ملفات وسائط وتصدير ونقل تعتمد dart:io
export 'src/infra/item_image.dart';
export 'src/infra/csv_export.dart';
export 'src/infra/xlsx_export.dart';
export 'src/infra/sync_http_transport.dart';

