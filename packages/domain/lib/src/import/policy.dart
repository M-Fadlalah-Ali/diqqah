part of 'import_core.dart';

// ═══════════════════════════════════════════════════════════════
// السياسة (§25.3.2) ومرجع العملات المحقون
// ═══════════════════════════════════════════════════════════════

/// سياسة الموجود — «إضافة جديد» الافتراضي و«تحديث الموجود» وصفيفات
/// فقط في v1 (د-2).
enum ImportExistingPolicy {
  /// الموجود يُتخطى والجديد يُنشأ (الافتراضي).
  addNew,

  /// الوصفيّات القابلة للتحديث تتحدث والفروق تُعرض بتقريرها (د-2).
  updateExisting,
}

/// شعار السياسة كما يُعرض ويسجل بحدث الاستيراد.
String importPolicyLabel(ImportExistingPolicy policy) =>
    policy == ImportExistingPolicy.addNew
        ? 'إضافة جديد'
        : 'تحديث الموجود';

/// مرجع عملة محقون من التخزين — بالمعرّف ودقة الوحدة الصغرى، كي يتحول
/// البشري إلى minor بدقة العملة نفسها لا بدقة افتراضية — و**بأساسيّتها
/// (ن-39 — س324)**: الأساسية تمر القيمة كما هي والأجنبية تُحوّل
/// بآخر سعر مسجل.
class ImportCurrencyRef {
  final int id;
  final String code;
  final int minorUnits;

  /// هل هي عملة الأساس؟ (ن-39 — س324 — كلود 21/IC-2)
  final bool isBase;

  const ImportCurrencyRef({
    required this.id,
    required this.code,
    required this.minorUnits,
    this.isBase = false,
  });
}

/// فرق عمود واحد بمعاينة التحديث — المحْدَث والمُترك مع سبيه.
class ImportDifference {
  final int row;
  final String columnKey;
  final String columnLabel;
  final String oldValue;
  final String newValue;

  /// هل سيُكتب هذا الفرق؟ ما لا يُحدَّث في v1 (د-2) يُعرض بسبيه
  /// لا سحراً صامتاً.
  final bool updated;
  final String? note;

  const ImportDifference({
    required this.row,
    required this.columnKey,
    required this.columnLabel,
    required this.oldValue,
    required this.newValue,
    required this.updated,
    this.note,
  });
}
