part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// الأخطاء — رقم الصف + العمود + القيمة + رمز DQ + وصف عربي + إجراء
// (§25.5) — رموز الدفعة DQ-1017..DQ-1024 المخصصة بسجل error_codes.
// ═══════════════════════════════════════════════════════════════

/// خطأ استيراد واحد كما يظهر بتقرير الأخطاء — محمول بيانات لا رسالة
/// جاهزة (فصل المجال عن العرض).
class ImportError {
  /// رقم الصف في الملف كما يراه المستخدم (سطر الترويسة أولٌ والقوالب
  /// سطران: الترويسة ثم عناوين الأعمدة) — صفر لخطأ طبقة الملف كله.
  final int row;

  /// رقم العمود بالصف (1-based) — null لخطأ لا يربط بعمود واحد.
  final int? column;

  /// القيمة المرفوضة كما كُتبت — للعرض لا للإصلاح الآلي.
  final String? value;

  final String dqCode;
  final String description;
  final String suggestedAction;

  const ImportError({
    required this.row,
    this.column,
    this.value,
    required this.dqCode,
    required this.description,
    required this.suggestedAction,
  });

  @override
  String toString() =>
      'ImportError(row: $row, column: $column, value: $value, '
      '$dqCode: $description)';
}

/// رموز الدفعة الثابتة — لا تُعاد ولا تُرقَّم من جديد (عرف D-055).
const String dqImportEncoding = 'DQ-1017';
const String dqImportTemplateUnknown = 'DQ-1018';
const String dqImportSeparatorAmbiguous = 'DQ-1019';
const String dqImportRowInvalid = 'DQ-1020';
const String dqImportReferenceMissing = 'DQ-1021';
const String dqImportInternalDuplicate = 'DQ-1022';
const String dqImportConflictExisting = 'DQ-1023';
const String dqImportRowLimit = 'DQ-1024';

/// حد الصفوف الموثق (§25.5): تحذير زمني فوق العتبة اللينة ورفض فوق
/// الحد الصلب.
const int importSoftRowLimit = 5000;
const int importHardRowLimit = 10000;
