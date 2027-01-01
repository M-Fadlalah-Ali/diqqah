/// أساس الأخطاء — طبقة رموز DQ-xxxx (قرار المالك الخامس، س107).
///
/// العقد: كل رسالة رفضٍ يراها المستخدم تحمل رمزاً ثابتاً `(DQ-xxxx)`
/// يُفسره «مرجع الأخطاء» حرفاً — بالشاشة (التشخيص بالإعدادات) وبالوثيقة
/// (manuals/08-مرجع-الأخطاء.md). هذا الملف هو **سلطة الترقيم الوحيدة**:
/// الرمز يُولد هنا لا يتولد أثناء التشغيل، والرسائل القائمة في المحرك
/// (حواجز SQL بالتخزين واستثناءات الفحص بالمجال) تُرقَّم من هذا السجل.
///
/// البنية الوظيفية للنطاقات:
/// - DQ-01xx الدفتر والقيود (moves/move_lines)
/// - DQ-02xx المخزون والفواتير (stock_balances/stock_moves/invoices)
/// - DQ-03xx الصندوق والسندات (cash/vouchers/allocations)
/// - DQ-04xx التحويل والجرد (stock_transfers/stock_counts)
/// - DQ-05xx الإذنان والتجميع وأسعار الصرف (receipts/issues/assemblies)
/// - DQ-06xx الإقفال السنوي (حواجز الفترات المقفلة)
/// - DQ-07xx طلبات البيع والشراء (orders/order_lines — س121/D-026)
/// - DQ-09xx عروض الأسعار (quotations — ن-57/س362: وعد لا قيد)
/// - DQ-10xx فحوص المجال النقي (استثناءات validation المحاسبية)
/// - DQ-11xx البنية والتخزين (المخطط والنسخ الاحتياطي)
/// - DQ-0999 خطأ غير مصنف — الفاصلة الآمنة لكل ما ليس بالسجل
///
/// قاعدة ثابتة: الرمز لا يعاد استعماله ولا يُعاد ترقيمه أبداً — الرمز
/// الجديد يأتي أول رقم حر بنطاقه الوظيفي (عرف الاصطلاح D-055 في الثبات).
library;

import '../inventory/assembly.dart';
import '../backup/backup.dart';
import '../inventory/bundle.dart';
import '../documents/invoice/invoice.dart';
import '../infra/item_image.dart';
import '../money/money.dart';
import '../sync/sync_cloud_archive.dart';
import '../sync/sync_membership.dart';
import '../documents/orders.dart';
import '../documents/quotations.dart';
import '../accounting/periods.dart';
import '../reports/reports.dart';
import '../inventory/stock_count.dart';
import '../inventory/stock_doc.dart';
import '../inventory/stock_transfer.dart';
import '../sync/sync_adapter.dart';
import '../sync/sync_bundle.dart';
import '../sync/sync_file_bridge.dart';
import '../documents/voucher/voucher.dart';
import '../accounting/year_close.dart';
import '../security/permissions.dart'
    show
        ReadOnlySessionException,
        MissingActionException,
        SelfEditException,
        StarDenyException,
        ApprovalLimitException,
        WarehouseScopeException,
        PartyScopeException;

/// مدخل واحد بالسجل — س369 (نقطة اللغة 3): المحرك سلطةُ ترقيمٍ
/// لا سلطةُ لسان — الرمز وحده هنا والعنوان والإرشاد بلسانهما
/// الثنائي عند الشل (مفاتيح l10n: dqXXXXTitle/dqXXXXGuidance
/// وشاشة التشخيص تعرضها منه، ومرجع الأخطاء 08 يولَّد من الفهرس).
class DiqqahErrorCode {
  /// الرمز الثابت بصيغة `DQ-xxxx` — هو العقد الظاهر والتعريف.
  final String code;

  const DiqqahErrorCode(this.code);

  @override
  String toString() => code;
}

/// السجل الكامل — مرجع الأخطاء الحي الذي تقرؤه شاشة التشخيص والوثيقة.
const List<DiqqahErrorCode> diqqahErrorCodes = <DiqqahErrorCode>[
  // ── DQ-01xx: الدفتر والقيود ──
  DiqqahErrorCode('DQ-0101'),
  DiqqahErrorCode('DQ-0102'),
  DiqqahErrorCode('DQ-0103'),
  DiqqahErrorCode('DQ-0104'),
  DiqqahErrorCode('DQ-0105'),
  DiqqahErrorCode('DQ-0106'),
  DiqqahErrorCode('DQ-0107'),
  // ن-10 (س322 — حاجزا الإدراج): الإدراج المباشر بحالة مرحّلة باب
  // الطعن الخارجي وحده (المحرك يرحّل عبر تحديث الحالة حصراً).
  DiqqahErrorCode('DQ-0108'),

  // ── DQ-02xx: المخزون والفواتير ──
  DiqqahErrorCode('DQ-0201'),
  DiqqahErrorCode('DQ-0202'),
  DiqqahErrorCode('DQ-0203'),
  DiqqahErrorCode('DQ-0204'),
  DiqqahErrorCode('DQ-0205'),
  DiqqahErrorCode('DQ-0206'),
  DiqqahErrorCode('DQ-0207'),
  DiqqahErrorCode('DQ-0208'),

  // ── DQ-03xx: الصندوق والسندات ──
  DiqqahErrorCode('DQ-0301'),
  DiqqahErrorCode('DQ-0302'),
  DiqqahErrorCode('DQ-0303'),
  DiqqahErrorCode('DQ-0304'),
  DiqqahErrorCode('DQ-0305'),
  DiqqahErrorCode('DQ-0306'),
  DiqqahErrorCode('DQ-0307'),
  DiqqahErrorCode('DQ-0308'),
  DiqqahErrorCode('DQ-0309'),
  DiqqahErrorCode('DQ-0310'),
  DiqqahErrorCode('DQ-0311'),
  DiqqahErrorCode('DQ-0312'),

  // ── DQ-04xx: التحويل والجرد ──
  DiqqahErrorCode('DQ-0401'),
  DiqqahErrorCode('DQ-0402'),
  DiqqahErrorCode('DQ-0403'),
  DiqqahErrorCode('DQ-0404'),
  DiqqahErrorCode('DQ-0405'),
  DiqqahErrorCode('DQ-0406'),
  DiqqahErrorCode('DQ-0407'),
  DiqqahErrorCode('DQ-0408'),

  // ── DQ-05xx: الإذنان والتجميع وأسعار الصرف ──
  DiqqahErrorCode('DQ-0501'),
  DiqqahErrorCode('DQ-0502'),
  DiqqahErrorCode('DQ-0503'),
  DiqqahErrorCode('DQ-0504'),
  DiqqahErrorCode('DQ-0505'),
  DiqqahErrorCode('DQ-0506'),
  DiqqahErrorCode('DQ-0507'),
  DiqqahErrorCode('DQ-0508'),
  DiqqahErrorCode('DQ-0509'),
  DiqqahErrorCode('DQ-0510'),

  // ── DQ-06xx: الإقفال السنوي ──
  DiqqahErrorCode('DQ-0601'),

  // ── DQ-10xx: فحوص المجال النقي ──
  DiqqahErrorCode('DQ-1001'),
  DiqqahErrorCode('DQ-1002'),
  DiqqahErrorCode('DQ-1003'),
  DiqqahErrorCode('DQ-1004'),
  DiqqahErrorCode('DQ-1005'),
  DiqqahErrorCode('DQ-1006'),
  DiqqahErrorCode('DQ-1007'),
  DiqqahErrorCode('DQ-1008'),
  DiqqahErrorCode('DQ-1009'),
  DiqqahErrorCode('DQ-1010'),
  DiqqahErrorCode('DQ-1011'),
  DiqqahErrorCode('DQ-1012'),
  DiqqahErrorCode('DQ-1013'),
  DiqqahErrorCode('DQ-1014'),
  DiqqahErrorCode('DQ-1015'),

  // ── DQ-11xx: البنية والتخزين ──
  DiqqahErrorCode('DQ-1101'),
  DiqqahErrorCode('DQ-1102'),
  DiqqahErrorCode('DQ-1103'),
  DiqqahErrorCode('DQ-1104'),
  DiqqahErrorCode('DQ-1105'),
  DiqqahErrorCode('DQ-1106'),
  DiqqahErrorCode('DQ-1107'),
  DiqqahErrorCode('DQ-1108'),
  // س181 (إعادة تأسيس تنظيف الرموز — أصله س166): حواجز الإلحاق
  // الرباعية للسجلين (س153/p3) — أول ترقيم لها بنطاقها البنيوي،
  // والترقيم بعد دفعات م4 التي حجزت DQ-1109..1118 لحزم المزامنة
  // والأرشفة والانضمام.
  DiqqahErrorCode('DQ-1119'),
  DiqqahErrorCode('DQ-1120'),
  DiqqahErrorCode('DQ-1121'),
  DiqqahErrorCode('DQ-1122'),
  // س181: فشل النسخة الاحتياطية ومرفقاتها — ترميز ما كان بأكواد
  // خارج السجل (DQ-BACKUP وDQ-IMAGES سابقاً).
  DiqqahErrorCode('DQ-1123'),
  DiqqahErrorCode('DQ-1124'),
  // س230 (د11 الجزء الثاني): فشل حمل جذر السجلات من خزنة الجهاز عند
  // الافتتاح — انخفاض موثق للجذر الإرثي المضمّن (نمط مواد النسخ عينه).
  DiqqahErrorCode('DQ-1125'),
  // الموجة الرابعة (G-10 — مفاتيح v43): صفوف يحيل مرجعها لأب غير
  // موجود كشفها المسح المسبق للترحيلة (تُسجل لا تُرفض — لا حذف في
  // الدفعة إطلاقاً والقائم يبقى؛ الكتابات الجديدة محكومة بالمفاتيح).
  DiqqahErrorCode('DQ-1126'),
  // س408 (ج-1 — كتالوق الصلاحيات المرحلة الأولى): حارسا سجل الرقابة
  // (إلحاقي «يغلق فوراً» — التعديل والحذف مرفوضان) واستثناء رفض
  // الكتابة لجلسة دورها للقراءة فقط (مسودات مهيكلة — لسانها بالشل).
  DiqqahErrorCode('DQ-1127'),
  DiqqahErrorCode('DQ-1128'),
  DiqqahErrorCode('DQ-1129'),
  // س409 (ج-2 — كتالوق الصلاحيات المرحلة الثانية): الفعل الناقص
  // (تدرج الإجراء — حامل الوحدة الناقص فعله DQ-1130) وتعديل الذات
  // (استثناءاته DQ-1131) وتقييد صاحب النجمة بمنع (DQ-1132).
  DiqqahErrorCode('DQ-1130'),
  DiqqahErrorCode('DQ-1131'),
  DiqqahErrorCode('DQ-1132'),
  // س410 (ج-3 — كتالوق المرحلة الثالثة): فوق سقف الاعتماد (يُعلق
  // للاعتماد — DQ-1133) ومستودع خارج النطاق (DQ-1134) وطرف خارج
  // النطاق (DQ-1135).
  DiqqahErrorCode('DQ-1133'),
  DiqqahErrorCode('DQ-1134'),
  DiqqahErrorCode('DQ-1135'),
  // س487 (BC-1 — موجة النسخ من مراجعة 0.311): انخفاض النسخ المجدولة إلى
  // مفتاح البرنامج عند تعذر قراءة خزنة الجهاز — برمزين مخصصين موثقين
  // بسجل الأخطاء لحظة وقوعهما (قفل النسخ ومواد الخزنة) لا صمت.
  DiqqahErrorCode('DQ-1136'),
  DiqqahErrorCode('DQ-1137'),
  // س490 (MN-2/MN-1 — الأداء والتجربة من مراجعة 0.311): فشل تشغيل مركز
  // النسخ عند الإقلاع (DQ-1138 — لا نسخ تلقائية حتى إعادة التشغيل)
  // وتعذر مفتاح تشفير الصور من الخزنة (DQ-1139 — الافتتاح يكمل بلا
  // صور هذه الجلسة).
  DiqqahErrorCode('DQ-1138'),
  DiqqahErrorCode('DQ-1139'),
  // س491 (أولوية البيانات — أمر المالك): تعذر ضم الصور فالنسخة بيانات
  // حصراً (DQ-1140)، واستُرجعت البيانات وتعذر شأن الصور (DQ-1141) —
  // الصوت بصوت والبيانات لا تُعطَّل لأجل الصور.
  DiqqahErrorCode('DQ-1140'),
  DiqqahErrorCode('DQ-1141'),

  // ── حزم المزامنة .dsync (د1 — س169: عقد المزامنة النقي و§10) ──
  DiqqahErrorCode('DQ-1109'),
  DiqqahErrorCode('DQ-1110'),
  DiqqahErrorCode('DQ-1111'),
  DiqqahErrorCode('DQ-1112'),
  DiqqahErrorCode('DQ-1113'),
  DiqqahErrorCode('DQ-1114'),
  DiqqahErrorCode('DQ-1115'),

  // ── د5 (س174): الأرشفة السحابية والانضمام والإبطال (خارطة م4 §46) ──
  DiqqahErrorCode('DQ-1116'),
  DiqqahErrorCode('DQ-1117'),
  DiqqahErrorCode('DQ-1118'),

  // ── DQ-07xx: طلبات البيع والشراء (س121 — 07 §3.2/D-026) ──
  DiqqahErrorCode('DQ-0701'),
  DiqqahErrorCode('DQ-0702'),
  DiqqahErrorCode('DQ-0703'),
  DiqqahErrorCode('DQ-0704'),
  DiqqahErrorCode('DQ-0705'),
  DiqqahErrorCode('DQ-0706'),
  DiqqahErrorCode('DQ-1016'),

  // ── ن-57 (س362): عروض الأسعار (docs/21 — الوعد وعدٌ لا قيد) ──
  DiqqahErrorCode('DQ-0901'),
  DiqqahErrorCode('DQ-0902'),
  DiqqahErrorCode('DQ-0903'),
  DiqqahErrorCode('DQ-0904'),

  // ── استيراد البيانات (D-208/§25 — الدفعة الأولى: النواة) ──
  DiqqahErrorCode('DQ-1017'),
  DiqqahErrorCode('DQ-1018'),
  DiqqahErrorCode('DQ-1019'),
  DiqqahErrorCode('DQ-1020'),
  DiqqahErrorCode('DQ-1021'),
  DiqqahErrorCode('DQ-1022'),
  DiqqahErrorCode('DQ-1023'),
  DiqqahErrorCode('DQ-1024'),
  // س142 (أرصدة أول المدة) — الرمزان بالثابتين باستيراد import_core وسُجّلا هنا س181 (إعادة تأسيس)
  DiqqahErrorCode('DQ-1025'),
  DiqqahErrorCode('DQ-1026'),
  DiqqahErrorCode('DQ-1027'),
];

/// خطأ غير مصنف — الفاصلة الآمنة لكل ما ليس بالسجل أعلاه.
const DiqqahErrorCode diqqahUnclassifiedError =
    DiqqahErrorCode('DQ-0999');

/// البحث بالرمز حرفاً — مدخل السجل أو null إن لم يوجد.
DiqqahErrorCode? diqqahErrorCodeOf(String code) {
  for (final entry in diqqahErrorCodes) {
    if (entry.code == code) return entry;
  }
  return null;
}

/// خريطة استثناءات المجال النقي إلى رموزها — الترقيم عند العرض.
///
/// (خريطة استثناءات التخزين عند التخزين ذاتها — فالمجال لا يعرف شيئاً
/// عن حزم تحت مجاله بعرف F-010).
String? dqCodeForDomainError(Object error) {
  if (error is InvoiceValidationException) return 'DQ-1001';
  if (error is VoucherValidationException) return 'DQ-1002';
  if (error is CashTransferValidationException) return 'DQ-1003';
  if (error is CashAdjustmentValidationException) return 'DQ-1004';
  if (error is NegativeBalanceException) return 'DQ-1005';
  if (error is PeriodClosingException) return 'DQ-1006';
  if (error is YearCloseException) return 'DQ-1007';
  if (error is BundleValidationException) return 'DQ-1008';
  if (error is AssemblyValidationException) return 'DQ-1009';
  if (error is StockCountValidationException) return 'DQ-1010';
  if (error is StockDocValidationException) return 'DQ-1011';
  if (error is StockTransferValidationException) return 'DQ-1012';
  if (error is ReportValidationException) return 'DQ-1013';
  if (error is BackupCipherException) return 'DQ-1014';
  if (error is ItemImageException) return 'DQ-1015';
  if (error is OrderValidationException) return 'DQ-1016';
  // ن-57 (س362): أخطاء العروض — حسم بأولوية أخطاء الحالة (تُرمى
  // مفردة عملياً) ثم محتوى المسودة، فلا التباس في الرمز المعروض.
  if (error is QuotationValidationException) {
    for (final e in error.errors) {
      if (e is QuotationFrozen) return 'DQ-0904';
      if (e is QuotationNotConvertible) return 'DQ-0903';
      if (e is QuotationTransitionInvalid) return 'DQ-0902';
    }
    return 'DQ-0901';
  }
  if (error is SyncBundleEnvelopeException) return 'DQ-1109';
  if (error is SyncBundleTamperException) return 'DQ-1110';
  if (error is SyncBundleStructureException) return 'DQ-1111';
  if (error is SyncForeignCompanyException) return 'DQ-1112';
  if (error is SyncFilePartsException) return 'DQ-1115';
  if (error is JoinCodeException) return 'DQ-1116';
  if (error is SyncDeviceRevokedException) return 'DQ-1117';
  if (error is CloudArchivePayloadException) return 'DQ-1118';
  if (error is SyncAdapterException) {
    return error.serverRefused ? 'DQ-1114' : 'DQ-1113';
  }
  // س408 (ج-1 — كتالوق المرحلة الأولى): استثناء القراءة فقط —
  // المحرك يرفض كتابة جلسة دورها للقراءة فقط (مسودات مهيكلة لا
  // ألسن — التفسير بلسان الشل ومرجع الأخطاء).
  if (error is ReadOnlySessionException) return 'DQ-1129';
  // س409 (ج-2 — كتالوق المرحلة الثانية): الفعل الناقص بحامل
  // وحدته (تدرج الإجراء)، وتعديل استثناءات الذات، وتقييد صاحب
  // النجمة بمنع — مسودات مهيكلة كعرفها.
  if (error is MissingActionException) return 'DQ-1130';
  if (error is SelfEditException) return 'DQ-1131';
  if (error is StarDenyException) return 'DQ-1132';
  // س410 (ج-3): سقف الاعتماد ونطاقا البيانات.
  if (error is ApprovalLimitException) return 'DQ-1133';
  if (error is WarehouseScopeException) return 'DQ-1134';
  if (error is PartyScopeException) return 'DQ-1135';
  return null;
}
