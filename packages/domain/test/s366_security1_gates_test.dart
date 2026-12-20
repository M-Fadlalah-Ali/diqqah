import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// س366 — الموجة المجمّعة، دفعة الأمان نقطة 1: بوابتا العرض الدقيق
/// الجديدتان «حركة المادة» (items.moves) و«كشف حساب الطرف»
/// (parties.statement) — نمط البوابتين القائمتين (ترحيل مسودات الآخرين
/// والقوائم المالية): حارسان معاً (الوحدة + البوابة)، والنجمة تشملهما.
///
/// عرف البوابة (نمط بوابات المستشار): الاختبار كُتب قبل التنفيذ فحال
/// دون الترجمة دونها — فالبناء بعده يُظهرها خضراء.
void main() {
  test('س366-أ: البوابتان الجديدتان في نهاية subGateKeys حصراً (عرف '
      'D-098) وبتسميتهما وإفصاحهما', () {
    expect(subGateKeys.sublist(subGateKeys.length - 2),
        <String>[kItemMovesKey, kPartyStatementKey],
        reason: 'الجديدتان آخر القائمة بترتيبهما — لا إزياح لقائم');
    // س369: خريطة التسميات مجمّدة بالمجال لسانَ مسودات الحراس،
    // والإفصاح انتقل بمفاتيحه إلى الشل (اختبار الواجهة s369).
    expect(subGateLabels[kItemMovesKey], isNotEmpty);
    expect(subGateLabels[kPartyStatementKey], isNotEmpty);
  });

  test('س366-ب: حارسا حركة المادة — وحدة الأصناف والبوابة معاً ولا '
      'واحدة وحدها تفتح', () {
    expect(
        roleCanViewItemMoves(
            const RolePermissions('items,$kItemMovesKey')),
        isTrue,
        reason: 'الحارسان معاً يفتحان');
    expect(roleCanViewItemMoves(const RolePermissions('items')), isFalse,
        reason: 'الوحدة وحدها لا تفتح الحركة');
    expect(roleCanViewItemMoves(RolePermissions(kItemMovesKey)), isFalse,
        reason: 'البوابة وحدها بلا وحدة لا تفتح');
    expect(roleCanViewItemMoves(const RolePermissions.all()), isTrue,
        reason: 'النجمة تشمل البوابة مع الوحدة');
  });

  test('س366-ج: حارسا كشف حساب الطرف — وحدة الأطراف والبوابة معاً ولا '
      'واحدة وحدها تفتح', () {
    expect(
        roleCanViewPartyStatement(
            const RolePermissions('parties,$kPartyStatementKey')),
        isTrue,
        reason: 'الحارسان معاً يفتحان');
    expect(roleCanViewPartyStatement(const RolePermissions('parties')),
        isFalse,
        reason: 'الوحدة وحدها لا تفتح الكشف');
    expect(roleCanViewPartyStatement(RolePermissions(kPartyStatementKey)),
        isFalse,
        reason: 'البوابة وحدها بلا وحدة لا تفتح');
    expect(roleCanViewPartyStatement(const RolePermissions.all()), isTrue,
        reason: 'النجمة تشمل البوابة مع الوحدة');
  });

  test('س366-د: الأدوار النمطية تحمل البوابات بجد أبيها — «من كان يرى '
      'يبقى يرى» (الجد لا السلب)', () {
    // المحاسب: الأصناف والأطراف معاً → البوابتان.
    final accountant =
        RolePermissions(defaultRolesPermissions['محاسب']!);
    expect(roleCanViewItemMoves(accountant), isTrue,
        reason: 'المحاسب يرى الأصناف فتبقى حركتها بيده');
    expect(roleCanViewPartyStatement(accountant), isTrue,
        reason: 'المحاسب يرى الأطراف فتبقى كشوفها بيده');
    // أمين المستودع: الأصناف بلا أطراف → حركة المادة وحدها.
    final keeper =
        RolePermissions(defaultRolesPermissions['أمين مستودع']!);
    expect(roleCanViewItemMoves(keeper), isTrue,
        reason: 'أمين المستودع يرى الأصناف فتبقى حركتها بيده');
    expect(roleCanViewPartyStatement(keeper), isFalse,
        reason: 'أمين المستودع بلا وحدة الأطراف أصلاً');
    // البائع والمندوب: الأطراف بلا أصناف → كشف الحساب وحده.
    for (final name in <String>['بائع', 'مندوب']) {
      final sales = RolePermissions(defaultRolesPermissions[name]!);
      expect(roleCanViewPartyStatement(sales), isTrue, reason: name);
      expect(roleCanViewItemMoves(sales), isFalse, reason: name);
    }
    // دور الولادة الأعرى: لا شيء.
    final bare =
        RolePermissions(defaultRolesPermissions[kBareUserRoleName]!);
    expect(roleCanViewItemMoves(bare), isFalse);
    expect(roleCanViewPartyStatement(bare), isFalse);
  });

  test('س366-هـ: الصياغة format تلحق البوابتين بترتيبهما المعروف بعد '
      'الوحدات — وترتيب القائمة الحاكم كما هو', () {
    expect(
        RolePermissions.format(<String>['items'], subs: <String>{kItemMovesKey}),
        'items,$kItemMovesKey');
    expect(
        RolePermissions.format(<String>['parties'],
            subs: <String>{kPartyStatementKey}),
        'parties,$kPartyStatementKey');
    // وترتيب البوابات في subGateKeys: الجديدتان بعد القديمات كلها.
    expect(subGateKeys.indexOf(kItemMovesKey),
        subGateKeys.length - 2);
    expect(subGateKeys.indexOf(kPartyStatementKey),
        subGateKeys.length - 1);
  });
}
