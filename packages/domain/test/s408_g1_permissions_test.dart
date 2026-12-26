import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س408 (ج-1 — بأمر المالك «انتقل إلى تنفيذ ج-1»): الموجة ج
/// المرحلة الأولى من كتالوق الصلاحيات (23-كتالوج بقراراته الثمانية):
/// البوابتان الجديدتان ودور «مراجع» النمطي وعلم القراءة فقط — بالمجال
/// النقي حصراً (F-010: بلا Flutter ولا Drift):
///
/// - بوابة «تصدير البيانات» (data.export — س5 الشطر الثنائي: تحرس
///   CSV/أكسل للبيانات الخارجة للملفات، والطباعة للعميل لحامل وحدته)
///   وبوابة «الفترات والإقفال» (reports.periods — PE-1 بقرار المالك
///   «باب مستقل») بذيل قائمة البوابات عرف D-098.
/// - حارس الفترة: وحدة التقارير وبوابة PE-1 معاً (عقد البوابات §2).
/// - بذرة «مراجع»: خمس عشرة وحدة قراءة (مصفوفة §7 بقرار س7) وبوابتها
///   التقارير المالية وحدها (بيان §6: «التقارير ومنها المالية»)
///   وحجب الخمس التشغيلية (الصلاحيات والمستخدمون والمزامنة والنسخ
///   والإعدادات).
/// - استثناء القراءة فقط: مسودة مهيكلة بلا لسان عربي بالمحرك (س369 —
///   الترجمة بلسان الشل).
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  test('ج-1: بوابتا التصدير والفترات بذيل قائمة البوابات عرف D-098', () {
    expect(subGateKeys, contains(kDataExportKey),
        reason: 'بوابة تصدير البيانات (س5 الشطر الثنائي)');
    expect(subGateKeys, contains(kPeriodsGateKey),
        reason: 'بوابة الفترات والإقفال (PE-1 باب مستقل)');
    expect(subGateKeys.length, 10,
        reason: 'ثمانٍ قائمة وبوابتان جديدتان — 20 وحدة و10 بوابات');
    expect(subGateKeys[subGateKeys.length - 2], kDataExportKey,
        reason: 'الجديدة نهاية القائمة عرف D-098');
    expect(subGateKeys.last, kPeriodsGateKey,
        reason: 'الأحدث آخر القائمة عرف D-098');
  });

  test('ج-1: حارس الفترة والإقفال حارسان معاً — التقارير وبوابة PE-1', () {
    final reportsOnly = RolePermissions.format(['reports']);
    expect(roleCanManagePeriods(RolePermissions(reportsOnly)), isFalse,
        reason: 'من يملك التقارير وحدها لا يقفل فترة (المحاسب يرى بلا إقفال)');
    final withGate =
        RolePermissions.format(['reports'], subs: {kPeriodsGateKey});
    expect(roleCanManagePeriods(RolePermissions(withGate)), isTrue,
        reason: 'الوحدة والبوابة معاً — عقد البوابات §2');
    expect(
        roleCanManagePeriods(const RolePermissions.all()), isTrue,
        reason: 'النجمة تشمل البوابات كلها — المدير الافتراضي');
    final gateOnly = RolePermissions.format([], subs: {kPeriodsGateKey});
    expect(roleCanManagePeriods(RolePermissions(gateOnly)), isFalse,
        reason: 'البوابة بلا الوحدة الأصل لا تفتح شيئاً');
  });

  test('ج-1: بذرة «مراجع» — 15 وحدة قراءة وبوابة التقارير المالية '
      'وحجب الخمس التشغيلية (مصفوفة §7 بقرار س7)', () {
    final perms = RolePermissions(kReviewerPermissionsSeed);
    expect(perms.keys, hasLength(15), reason: 'مصفوفة §7: 15 قراءة و5 حجب');
    expect(
        perms.keys,
        containsAll(const [
          'parties', 'items', 'units', 'warehouses', 'invoices', 'vouchers',
          'orders', 'receivables', 'delivery', 'boxes', 'ledger',
          'currencies', 'reports', 'followups', 'quotations',
        ]));
    for (final blocked in const [
      'roles', 'sync', 'settings', 'backup', 'users'
    ]) {
      expect(perms.keys.contains(blocked), isFalse,
          reason: 'التشغيلية الخمس محجوبة عن المراجع — $blocked');
    }
    expect(perms.subKeys, [kFinancialReportsKey],
        reason: 'بيان §6: «التقارير (ومنها المالية)» — بوابة المالية وحدها');
    expect(perms.isAll, isFalse, reason: 'دور محدود لا نجمة');
  });

  test('ج-1: استثناء القراءة فقط مسودة مهيكلة بلا لسان عربي (س369)', () {
    const e = ReadOnlySessionException('label-x');
    expect(e.actionLabel, 'label-x');
    expect(e.toString(), contains('ReadOnlySessionException'));
    expect(e.toString(), contains('label-x'),
        reason: 'التسمية بيان تمر — واللسان العربي بلسان الشل وحده');
    // أثر محرق: لا حروف عربية بطبقة الاستثناء نفسها (المحرك مسودات).
    final arabic = RegExp(r'[\u0600-\u06FF]');
    expect(arabic.hasMatch(e.toString()), isFalse,
        reason: 'س369: المحرك مسودات مهيكلة لا ألسنة');
  });

  test('ج-1: الصياغة بالبوابتين الجديدتين تدور كاملة (format/subKeys)', () {
    final stored = RolePermissions.format(['reports', 'vouchers'],
        subs: {kDataExportKey, kPeriodsGateKey});
    final back = RolePermissions(stored);
    expect(back.subKeys, containsAll([kDataExportKey, kPeriodsGateKey]));
    expect(back.allowsSub(kDataExportKey), isTrue);
    expect(back.allowsSub(kPeriodsGateKey), isTrue);
    expect(back.allows('vouchers'), isTrue);
    expect(back.allows('parties'), isFalse);
  });
}
