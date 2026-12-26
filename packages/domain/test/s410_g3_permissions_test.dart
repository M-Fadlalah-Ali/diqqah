import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س410 (ج-3 — بأمر المالك «انتقل إلى تنفيذ ج-3»): الموجة ج
/// المرحلة الثالثة من كتالوق الصلاحيات بالمجال النقي:
///
/// - حدود الاعتماد المالية (§11-2): استثناء فوق السقف DQ-1133 — والسقف
///   صفة دور (صفر = صانع-مدقق صرف: كل ترحيله بيد ثانٍ).
/// - نطاق البيانات (§11-7 بقراره س2): استثناء المستودع خارج النطاق
///   DQ-1134 والطرف خارج النطاق DQ-1135 — والنجمة فوق النطاق كله.
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  test('ج-3/الاستثناءات الثلاثة المهيكلة برموزها (س369: مسودات لا ألسن)',
      () {
    final limit = ApprovalLimitException(500000, 300000);
    expect(limit.amountDocMinor, 500000);
    expect(limit.limitDocMinor, 300000);
    expect(dqCodeForDomainError(limit), 'DQ-1133');
    final wh = WarehouseScopeException(7);
    expect(wh.warehouseId, 7);
    expect(dqCodeForDomainError(wh), 'DQ-1134');
    final party = PartyScopeException(12);
    expect(party.partyId, 12);
    expect(dqCodeForDomainError(party), 'DQ-1135');
    // والرموز الثلاثة قائمة بفهرس المجال الحاكم.
    for (final code in const ['DQ-1133', 'DQ-1134', 'DQ-1135']) {
      expect(diqqahErrorCodes.map((e) => e.code), contains(code));
    }
  });

  test('ج-3/السقف صفة دور فعّالة: null بلا سقف وصفر صانع-مدقق ورقم '
      'فوقه يعلق للاعتماد', () {
    const role = RolePermissions('invoices,vouchers');
    final plain = EffectivePermissions(role);
    expect(plain.approvalLimitMinor, isNull,
        reason: 'بلا سقف — العرف القائم');
    final capped = EffectivePermissions(role, approvalLimitMinor: 0);
    expect(capped.approvalLimitMinor, 0,
        reason: 'الصفر سقفٌ صادق: كل مبلغ فوقه فيعلق — صانع-مدقق صرف');
    final lim = EffectivePermissions(role, approvalLimitMinor: 250000);
    expect(lim.approvalLimitMinor, 250000);
  });
}
