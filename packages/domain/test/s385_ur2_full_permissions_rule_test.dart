import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

/// س385 (الدفعة الآلية للصلاحيات 2/4 — UR-2): قاعدة المجال «لا يُمَس
/// كامل الصلاحيات بيد ناقصة» — الحارس النقي الذي تستدعيه الواجهة
/// ويستقيم به المحرك معاً (نمط ث-12): منح النجمة (إنشاء دور بها أو
/// تعديل دور إليها) والمساس بدور قائم عليها وإسنادها لمستخدم وتغيير
/// المستخدم دوره هو — كلها بيد كامل الوحدات حصراً. النجمة وحدها
/// تفتح هذا الباب، والجلسة الخالية تمر بمن فوقها (عرف س332 — الحرس
/// في المحرك والواجهة يسمحان بلا جلسة).
void main() {
  test('س385 UR-2: القاعدة النقية — النجمة وحدها تدير النجمة', () {
    expect(roleCanManageFullPermissions(const RolePermissions.all()), isTrue,
        reason: 'المدير الافتراضي (نجمة) يدير كامل الصلاحيات');
    expect(roleCanManageFullPermissions(const RolePermissions('*')), isTrue,
        reason: 'كل دور كامل الوحدات بمثابه');
    expect(
        roleCanManageFullPermissions(const RolePermissions('roles,users')),
        isFalse,
        reason: 'صاحب وحدتين — ولو كانتا الأدوار والمستخدمين — يده ناقصة');
    expect(roleCanManageFullPermissions(const RolePermissions('roles')),
        isFalse,
        reason: 'وحدة الأدوار وحدها لا تجعل صاحبها مديراً');
    expect(roleCanManageFullPermissions(const RolePermissions('')), isFalse,
        reason: 'الدور الفارغ ليس كامل الوحدات');
  });
}
