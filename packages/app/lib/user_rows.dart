/// س386 (الدفعة الآلية للصلاحيات 3/4 — UR-6): قراءة المستخدمين
/// للشاشتين الإداريتين (المستخدمون والأدوار) بلا تجزئات كلمات
/// المرور أصلاً — كانت الشاشتان تحمّلان كل صفوف الجدول كاملة
/// بتجزئاتها بذاكرة الشاشة بلا حاجة (بند DG-5 بالمراجعة) — فصار
/// الاستعلام يحمل الأعمدة الستّ المقروءة وحدها، ومعها مساعد اسم
/// الدور المشترك الذي كان مكرراً بالشاشتين (وحدة المنبع بتقاسمه
/// لا بمضاعفته — عرف القائمة البيضاء D-171).
library;

import 'package:diqqah_storage/diqqah_storage.dart';

import 'l10n/app_strings.dart';

/// صف مستخدم للقراءة الإدارية — بلا عمود التجزئة أصلاً فلا سرّ
/// بذاكرة شاشة لا يحتاجه.
class UserListRow {
  final int id;
  final String name;
  final String login;
  final int roleId;
  final bool isActive;
  final bool mustChangePassword;

  const UserListRow({
    required this.id,
    required this.name,
    required this.login,
    required this.roleId,
    required this.isActive,
    required this.mustChangePassword,
  });
}

/// قراءة قائمة المستخدمين بلا تجزئاتهم (س386/UR-6 — DG-5) —
/// الصفوف ذاتها التي كانت تُقرأ بالترتيب نفسه، والأعمدة المقروءة
/// وحدها.
Future<List<UserListRow>> fetchUserListRows(DiqqahDatabase db) async {
  final rows = await db.customSelect(
    'SELECT id, name, login, role_id, is_active, must_change_password '
    'FROM app_users ORDER BY id',
  ).get();
  return [
    for (final r in rows)
      UserListRow(
        id: r.data['id'] as int,
        name: r.data['name'] as String,
        login: r.data['login'] as String,
        roleId: r.data['role_id'] as int,
        isActive: (r.data['is_active'] as int) != 0,
        mustChangePassword: (r.data['must_change_password'] as int) != 0,
      ),
  ];
}

/// اسم الدور بمعرّفه من قائمة الأدوار المقروءة — المساعد المشترك
/// بين الشاشتين (كان مكرراً بكل منهما — UR-6)، والغائب يُسمّى
/// برقمه الصادق لا بصمت.
String roleNameOf(List<Role>? roles, int roleId) {
  for (final role in roles ?? const <Role>[]) {
    if (role.id == roleId) return role.name;
  }
  return S.rolesRoleNumber(roleId);
}
