import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س405 (ب-4 — بأمر المالك «انتقل إلى تنفيذ ب-4 و ب5 معاً»):
/// قوالب السندات — سند نصف جاهز محفوظ باسمه (النوع والصندوق والطرف
/// الثاني والملاحظة — والمبلغ بلا تخزين افتراضاً مع خيار صريح لحفظه).
///
/// - المدقق البنيوي لمسودة القالب ببابه الأربعة (القبض والدفع والصرف
///   والتحويل) — كل باب بمتطلباته: القبض والدفع صندوق وجهة، والصرف
///   صندوق وحساب مباشر، والتحويل صندوقين مختلفين.
/// - المبلغ اختياري (بلا تخزين افتراضاً [قرر]) — والصفر والسالب
///   مرفوضان لأن الصفر لا قيمة له بمستند نقدي.
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  VoucherTemplateDraft draft({
    VoucherTemplateDoor door = VoucherTemplateDoor.receipts,
    String name = 'قالب سليم',
    int? cashBoxId = 1,
    int? partyId = 7,
    int? directAccountId,
    int? destBoxId,
    String? narration = 'وصف القالب',
    int? amountDocMinor,
  }) =>
      VoucherTemplateDraft(
        door: door,
        name: name,
        cashBoxId: cashBoxId,
        partyId: partyId,
        directAccountId: directAccountId,
        destBoxId: destBoxId,
        narration: narration,
        amountDocMinor: amountDocMinor,
      );

  group('س405 ب-4: مدقق مسودة القالب — الاسم والباب', () {
    test('ب-4/د1: الاسم إلزامي — الفارغ والملء الأبيض مرفوضان', () {
      for (final name in const ['', '   ']) {
        final errors = validateVoucherTemplateStructure(
            draft(name: name));
        expect(errors, contains(isA<VoucherTemplateNameEmpty>()),
            reason: 'الاسم «$name» مرفوض');
      }
    });

    test('ب-4/د2: القبض — الصندوق والجهة معاً صالح، وبغياب أحدهما '
        'الخطأ الصائب باسمه', () {
      expect(validateVoucherTemplateStructure(draft(
          door: VoucherTemplateDoor.receipts)), isEmpty,
          reason: 'قبض بصندوق وجهة سليم');
      expect(
          validateVoucherTemplateStructure(
              draft(door: VoucherTemplateDoor.receipts, cashBoxId: null)),
          contains(isA<VoucherTemplateBoxMissing>()),
          reason: 'القبض بلا صندوق مرفوض');
      expect(
          validateVoucherTemplateStructure(
              draft(door: VoucherTemplateDoor.receipts, partyId: null)),
          contains(isA<VoucherTemplatePartyMissing>()),
          reason: 'القبض بلا جهة مرفوض — القبض طرفي');
    });

    test('ب-4/د3: الدفع — الصندوق والجهة معاً (دفع بطرف جهة)', () {
      expect(
          validateVoucherTemplateStructure(
              draft(door: VoucherTemplateDoor.payments)),
          isEmpty,
          reason: 'دفع بصندوق وجهة سليم');
      expect(
          validateVoucherTemplateStructure(draft(
              door: VoucherTemplateDoor.payments, partyId: null)),
          contains(isA<VoucherTemplatePartyMissing>()),
          reason: 'الدفع بلا جهة مرفوض');
    });

    test('ب-4/د4: الصرف — الحساب المباشر إلزامي (دفع بحساب مباشر)',
        () {
      expect(
          validateVoucherTemplateStructure(draft(
              door: VoucherTemplateDoor.expenses,
              partyId: null,
              directAccountId: 15)),
          isEmpty,
          reason: 'صرف بصندوق وحساب مباشر سليم');
      expect(
          validateVoucherTemplateStructure(draft(
              door: VoucherTemplateDoor.expenses,
              partyId: null,
              directAccountId: null)),
          contains(isA<VoucherTemplateAccountMissing>()),
          reason: 'الصرف بلا حساب مباشر مرفوض');
    });

    test('ب-4/د5: التحويل — الصندوقان إلزاميان ولا يكونان واحداً', () {
      expect(
          validateVoucherTemplateStructure(draft(
              door: VoucherTemplateDoor.transfers,
              partyId: null,
              cashBoxId: 1,
              destBoxId: 2)),
          isEmpty,
          reason: 'تحويل بصندوقين مختلفين سليم');
      expect(
          validateVoucherTemplateStructure(draft(
              door: VoucherTemplateDoor.transfers,
              partyId: null,
              cashBoxId: 1,
              destBoxId: 1)),
          contains(isA<VoucherTemplateSameBox>()),
          reason: 'المصدر والاستقبال واحد — مرفوض');
      expect(
          validateVoucherTemplateStructure(draft(
              door: VoucherTemplateDoor.transfers,
              partyId: null,
              cashBoxId: 1,
              destBoxId: null)),
          contains(isA<VoucherTemplateDestBoxMissing>()),
          reason: 'التحويل بلا صندوق استقبال مرفوض');
      expect(
          validateVoucherTemplateStructure(draft(
              door: VoucherTemplateDoor.transfers,
              partyId: null,
              cashBoxId: null,
              destBoxId: 2)),
          contains(isA<VoucherTemplateBoxMissing>()),
          reason: 'التحويل بلا صندوق مصدر مرفوض');
    });
  });

  group('س405 ب-4: المبلغ الصريح والبيانات الاختيارية', () {
    test('ب-4/د6: خلو المبلغ سليم (بلا تخزين افتراضاً) — والصفر '
        'والسالب مرفوضان معاً', () {
      expect(
          validateVoucherTemplateStructure(
              draft(amountDocMinor: null)),
          isEmpty,
          reason: 'بلا تخزين افتراضاً [قرر]');
      for (final amount in const [0, -1]) {
        expect(
            validateVoucherTemplateStructure(
                draft(amountDocMinor: amount)),
            contains(isA<VoucherTemplateAmountInvalid>()),
            reason: 'المبلغ $amount مرفوض');
      }
    });

    test('ب-4/د7: الوصف اختياري — والبيانات الظلّية لا تفسد مسودة '
        'صحيحة (تُقرأ حسب الباب)', () {
      expect(
          validateVoucherTemplateStructure(draft(narration: null)),
          isEmpty,
          reason: 'الوصف غائب سليم');
      expect(
          validateVoucherTemplateStructure(draft(
              door: VoucherTemplateDoor.expenses,
              partyId: null,
              directAccountId: 15,
              destBoxId: 3)),
          isEmpty,
          reason: 'حقل استقبال ظلّي بباب الصرف لا يُفحص');
    });

    test('ب-4/د8: الأخطاء تجتمع معاً — فلا سكوت عن خطأ بحضور آخر',
        () {
      final errors = validateVoucherTemplateStructure(VoucherTemplateDraft(
        door: VoucherTemplateDoor.receipts,
        name: '',
        cashBoxId: null,
        partyId: null,
        amountDocMinor: 0,
      ));
      expect(errors.length, 4,
          reason: 'الاسم والصندوق والجهة والمبلغ كلها خطأة معاً');
      expect(errors, contains(isA<VoucherTemplateNameEmpty>()));
      expect(errors, contains(isA<VoucherTemplateBoxMissing>()));
      expect(errors, contains(isA<VoucherTemplatePartyMissing>()));
      expect(errors, contains(isA<VoucherTemplateAmountInvalid>()));
    });
  });

  group('س405 ب-4: باب القالب ورمزه التخزيني', () {
    test('ب-4/د9: الباب برموزه الأربعة — ذهاباً وإياباً مع الرفض '
        'الصريح لغيرها', () {
      const pairs = {
        VoucherTemplateDoor.receipts: 'receipts',
        VoucherTemplateDoor.payments: 'payments',
        VoucherTemplateDoor.expenses: 'expenses',
        VoucherTemplateDoor.transfers: 'transfers',
      };
      for (final e in pairs.entries) {
        expect(e.key.storageValue, e.value);
        expect(VoucherTemplateDoor.fromStorage(e.value), e.key);
      }
      expect(() => VoucherTemplateDoor.fromStorage('unknown'),
          throwsArgumentError,
          reason: 'باب غير معروف مرفوض صراحة');
    });
  });
}
