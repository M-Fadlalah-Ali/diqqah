part of 'voucher.dart';

// س405 (ب-4 — قوالب السندات، بأمر المالك «انتقل إلى تنفيذ ب-4 و ب5
// معاً»): سند نصف جاهز محفوظ باسمه يتكرر عبر الزمن — قالب «إيجار المحل»
// يفتح سند الصرف معبأً فيكتب اسم الشهر ويحفظ سنداً واحداً (نقاش
// السندات الجولة الثانية س392) — والفرق عن السلسلة: السلسلة عدة حركات
// مختلفة بجلسة واحدة يتولد عدة سندات الآن (ب-2/ب-3)، والقالب حركة
// واحدة تتكرر عبر الزمن فيتولد سند واحد كل مرة — وهما متكاملان
// ويلتقيان لاحقاً بقالب متعدد الأسطر بكلمته حصراً (خارج ب-4).
//
// عقد المحرك (س369): مسودات مهيكلة لا ألسن — فالقالب يحمل بابه
// وصندوقه وجهته (أو حسابه المباشر أو صندوق استقباله) وملاحظته
// ومبلغه بخيار صريح لا افتراضاً [قرر]، والشل وحده يسمي كل ذلك بلغة
// العرض بمفاتيحه الثنائية (س238) — لا نص عربي هنا إطلاقاً.
//
// خريطة الأبواب (س393 المعتمدة): المقبوضات (قبض طرفي) والمدفوعات
// (دفع بطرف جهة) والمصاريف (دفع بحساب مباشر) والتحويلات (صندوقان) —
// والتسويات وقيد اليومية بابهما «جديد» فقط حالياً [قرر] فلا قوالب لهما.

/// باب القالب — أحد أبواب الإدخال الأربعة (خريطة الأزرار س393):
/// المقبوضات قبض طرفي، والمدفوعات دفع بطرف جهة، والمصاريف دفع بحساب
/// مباشر، والتحويلات صندوقان مختلفان — والرمز التخزيني إنجليزي صغير
/// بعرف المستودع (أنواع محمولة بيانات لا ألسن).
enum VoucherTemplateDoor {
  receipts('receipts'),
  payments('payments'),
  expenses('expenses'),
  transfers('transfers');

  final String storageValue;

  const VoucherTemplateDoor(this.storageValue);

  /// من رمز التخزين — والرمز الغريب رفض صريح لا صمت.
  static VoucherTemplateDoor fromStorage(String value) {
    for (final d in VoucherTemplateDoor.values) {
      if (d.storageValue == value) return d;
    }
    throw ArgumentError('unknown voucher template door: $value');
  }
}

/// مسودة القالب — سند نصف جاهز يفتح نموذج إدخاله معبأً:
/// الاسم إلزامي، والصندوق لأبوابه كلها (مصدر التحويل عنده)، والجهة
/// للقبض والدفع، والحساب المباشر للصرف، وصندوق الاستقبال للتحويل —
/// والملاحظة اختيارية — والمبلغ بلا تخزين افتراضاً (خيار صريح عند
/// الإنشاء أو التحرير [قرر]: خلوّه NULL لا صفراً).
class VoucherTemplateDraft {
  final VoucherTemplateDoor door;
  final String name;
  final int? cashBoxId;
  final int? partyId;
  final int? directAccountId;
  final int? destBoxId;
  final String? narration;
  final int? amountDocMinor;

  const VoucherTemplateDraft({
    required this.door,
    required this.name,
    this.cashBoxId,
    this.partyId,
    this.directAccountId,
    this.destBoxId,
    this.narration,
    this.amountDocMinor,
  });
}

/// صف قراءة القالب — كما خُزن (المعرف مع الأعمدة العشرة).
class VoucherTemplateRow {
  final int id;
  final VoucherTemplateDoor door;
  final String name;
  final int? cashBoxId;
  final int? partyId;
  final int? directAccountId;
  final int? destBoxId;
  final String? narration;
  final int? amountDocMinor;

  const VoucherTemplateRow({
    required this.id,
    required this.door,
    required this.name,
    this.cashBoxId,
    this.partyId,
    this.directAccountId,
    this.destBoxId,
    this.narration,
    this.amountDocMinor,
  });
}

/// ─── أخطاء التحقق — أنواع محمولة بيانات لا رسائل جاهزة (نمط السند
/// والسلسلتين بعرف ب-2/ب-3) ───

sealed class VoucherTemplateValidationError {
  const VoucherTemplateValidationError();
}

/// اسم القالب فارغ أو ملء أبيض — الاسم عنوان القالب بورقة استخدامه.
class VoucherTemplateNameEmpty extends VoucherTemplateValidationError {
  const VoucherTemplateNameEmpty();
}

/// الصندوق غائب — لكل الأبواب صندوق (المصدر عند التحويل).
class VoucherTemplateBoxMissing extends VoucherTemplateValidationError {
  const VoucherTemplateBoxMissing();
}

/// الجهة غائبة بالقبض أو الدفع — كلاهما طرفي (خريطة س393).
class VoucherTemplatePartyMissing extends VoucherTemplateValidationError {
  const VoucherTemplatePartyMissing();
}

/// الحساب المباشر غائب بالصرف — الصرف دفع بحساب مباشر.
class VoucherTemplateAccountMissing extends VoucherTemplateValidationError {
  const VoucherTemplateAccountMissing();
}

/// صندوق الاستقبال غائب بالتحويل.
class VoucherTemplateDestBoxMissing extends VoucherTemplateValidationError {
  const VoucherTemplateDestBoxMissing();
}

/// صندوقا التحويل واحد — لا تحويل من الصندوق إلى نفسه.
class VoucherTemplateSameBox extends VoucherTemplateValidationError {
  const VoucherTemplateSameBox();
}

/// المبلغ المخزون صفر أو سالب — الصفر لا قيمة له بمستند نقدي (عرف
/// س-12) — والخلو سليم (بلا تخزين افتراضاً [قرر]).
class VoucherTemplateAmountInvalid extends VoucherTemplateValidationError {
  const VoucherTemplateAmountInvalid();
}

/// رفض مدقق القالب — يحمل أخطاءه كلها فلا سكوت عن خطأ بحضور آخر
/// (نمط VoucherValidationException نفسه).
class VoucherTemplateException implements Exception {
  final List<VoucherTemplateValidationError> errors;

  const VoucherTemplateException(this.errors);
}

/// قالب غير موجود عند التحديث أو الحذف — رفض صريح لا صمت (القالب
/// ربما حُذف بجهاز آخر والشاشة القديمة لا تعلم).
class VoucherTemplateNotFoundException implements Exception {
  final int id;

  const VoucherTemplateNotFoundException(this.id);
}

/// المدقق البنيوي لمسودة القالب (نمط validateVoucherDraftStructure):
/// البنية هنا (الاسم والباب ومتطلباته والمبلغ)، ووجود الصندوق
/// والجهة والحساب بذاتها قراءات المحرك لحظة الاستخدام — فالمحذوف
/// من العدّ يُسقط من القائمة النصف جاهزة لا يكسرها (سقوط آمن).
List<VoucherTemplateValidationError> validateVoucherTemplateStructure(
    VoucherTemplateDraft draft) {
  final errors = <VoucherTemplateValidationError>[];
  if (draft.name.trim().isEmpty) {
    errors.add(const VoucherTemplateNameEmpty());
  }
  if (draft.cashBoxId == null) {
    errors.add(const VoucherTemplateBoxMissing());
  }
  switch (draft.door) {
    case VoucherTemplateDoor.receipts:
    case VoucherTemplateDoor.payments:
      if (draft.partyId == null) {
        errors.add(const VoucherTemplatePartyMissing());
      }
    case VoucherTemplateDoor.expenses:
      if (draft.directAccountId == null) {
        errors.add(const VoucherTemplateAccountMissing());
      }
    case VoucherTemplateDoor.transfers:
      if (draft.destBoxId == null) {
        errors.add(const VoucherTemplateDestBoxMissing());
      } else if (draft.destBoxId == draft.cashBoxId) {
        errors.add(const VoucherTemplateSameBox());
      }
  }
  final amount = draft.amountDocMinor;
  if (amount != null && amount <= 0) {
    errors.add(const VoucherTemplateAmountInvalid());
  }
  return errors;
}

/// وصف المدقق بالإنجليزية لصفوف فشل الاختبارات والسجلات حصراً
/// (نمط describeVoucherValidationError — واللسان العربي عند الواجهة
/// بمفاتيحها حصراً فلا عربية محركية).
String describeVoucherTemplateValidationError(
    VoucherTemplateValidationError error) {
  return switch (error) {
    VoucherTemplateNameEmpty() => 'template name is required',
    VoucherTemplateBoxMissing() => 'cash box is required',
    VoucherTemplatePartyMissing() =>
      'a second party is required for receipt and payment templates',
    VoucherTemplateAccountMissing() =>
      'a direct ledger account is required for expense templates',
    VoucherTemplateDestBoxMissing() =>
      'a receiving cash box is required for transfer templates',
    VoucherTemplateSameBox() =>
      'transfer source and receiving cash boxes must differ',
    VoucherTemplateAmountInvalid() =>
      'stored template amount must be positive when saved explicitly',
  };
}
