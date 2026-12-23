import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// س385 (الدفعة الآلية للصلاحيات 2/4 — UR-2 بأمر المالك «تابع إلى تنفيذ
/// الدفعة الثانية»): الحرس المحركي لقاعدة «لا يُمَس كامل الصلاحيات بيد
/// ناقصة» على مسارات الأدوار الثلاثة التي رصدها الاستشاري:
///
/// (أ) صاحب وحدة «الأدوار» يعدّل صلاحيات **دوره هو** فيصير `*`.
/// (ب) يُسند نفسه (أو غيره) دور المدير بـ`updateUserRole`.
/// (ج) يجرّد دور المدير من صلاحياته فيُقفل الجميع خارج الإدارة.
///
/// والقاعدة اليوم في المحرك حرسُ وحدةٍ فقط (`requireSessionModule('roles')`
/// — ن-28/س332) فتمر المسارات الثلاثة. المنجز هنا: منح النجمة والمساس
/// بدور قائم عليها وتغيير المستخدم دوره هو — بيد كامل الوحدات حصراً
/// (`requireSessionAllModules`)، مع حدث تدقيق على كل تعديل وإسناد
/// (`role_permissions_updated` و`user_role_assigned` و`role_created`)
/// فلا يبقى فعل بلا أثر. والجلسة الخالية تمر بعرف س332 (التأسيس)،
/// وعمل الوحدة النظامي (تعديل دور ناقص إلى ناقص، وإسناد دور ناقص)
/// لا يُكسر.
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  /// المدير وجلسته — البذر الأول ثم إحالة الجلسة إليه (عرف س332).
  Future<int> seedManagerAndSession() async {
    final managerId = await db.createManager(
        name: 'المدير', login: 'boss', passwordHash: 'salt:hash');
    await db.setCurrentUserId(managerId);
    return managerId;
  }

  /// فاعل ناقص اليد: وحدة «الأدوار» وحدها — نمط UR-2 من الاستشاري
  /// (دور يحمل مربع الأدوار من قائمة الوحدات نفسها).
  Future<int> seedRolesOnlyActor() async {
    await db.setCurrentUserId(null);
    final roleId =
        await db.createRole(name: 'أدوار فقط', permissions: 'roles');
    final userId =
        await db.createUser(name: 'حارس', login: 'keeper', passwordHash: 's:h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  Future<int> roleIdOf(String name) async => (await db
          .customSelect('SELECT id FROM roles WHERE name = ?',
              variables: [Variable(name)])
          .getSingle())
      .data['id'] as int;

  Future<int> userIdOf(String login) async => (await db
          .customSelect('SELECT id FROM app_users WHERE login = ?',
              variables: [Variable(login)])
          .getSingle())
      .data['id'] as int;

  Future<String> permissionsOf(String name) async => (await db
          .customSelect('SELECT permissions FROM roles WHERE name = ?',
              variables: [Variable(name)])
          .getSingle())
      .data['permissions'] as String;

  Future<int> eventsOfAction(String action) async => (await db
          .customSelect('SELECT COUNT(*) AS c FROM events WHERE action = ?',
              variables: [Variable(action)])
          .getSingle())
      .data['c'] as int;

  test('س385 UR-2-م1: الفاعل يمنح نفسه النجمة بتعديل دوره — محركياً مرفوض',
      () async {
    await seedRolesOnlyActor();
    final own = await roleIdOf('أدوار فقط');

    await expectLater(
        () => db.updateRolePermissions(own, '*'), throwsStateError);
    expect(await permissionsOf('أدوار فقط'), 'roles',
        reason: 'الدور لم يتغير — اليد الناقصة لم تمس');
  });

  test('س385 UR-2-م2: تعديل دوره بأي صيغة — مرفوض (دورك ليس ذراعك)',
      () async {
    await seedRolesOnlyActor();
    final own = await roleIdOf('أدوار فقط');

    await expectLater(() => db.updateRolePermissions(own, 'roles,parties'),
        throwsStateError);
    expect(await permissionsOf('أدوار فقط'), 'roles');
  });

  test('س385 UR-2-م3: تجريد دور المدير من صلاحياته — مرفوض والنجمة باقية',
      () async {
    await seedRolesOnlyActor();
    final manager = await roleIdOf('مدير');

    await expectLater(
        () => db.updateRolePermissions(manager, 'parties'), throwsStateError);
    expect(await permissionsOf('مدير'), '*',
        reason: 'الإدارة لا تُقفل بيد ناقصة');
  });

  test('س385 UR-2-م4: إسناد الفاعل نفسه دور المدير — مرفوض', () async {
    final actorId = await seedRolesOnlyActor();
    final manager = await roleIdOf('مدير');

    await expectLater(() => db.updateUserRole(actorId, manager),
        throwsStateError);
    final stored = (await db
            .customSelect('SELECT role_id FROM app_users WHERE id = ?',
                variables: [Variable(actorId)])
            .getSingle())
        .data['role_id'] as int;
    expect(stored, isNot(manager));
  });

  test('س385 UR-2-م5: إسناد دور المدير لغيره بيد ناقصة — مرفوض', () async {
    await seedRolesOnlyActor();
    await db.setCurrentUserId(null);
    final otherId = await db.createUser(
        name: 'زميل', login: 'peer', passwordHash: 's:h');
    await db.setCurrentUserId(await userIdOf('keeper'));
    final manager = await roleIdOf('مدير');

    await expectLater(() => db.updateUserRole(otherId, manager),
        throwsStateError);
  });

  test('س385 UR-2-م6: إنشاء دور بنجمة بيد ناقصة — مرفوض', () async {
    await seedRolesOnlyActor();

    await expectLater(
        () => db.createRole(name: 'مدير مستعار', permissions: '*'),
        throwsStateError);
    final rows = await db
        .customSelect("SELECT COUNT(*) AS c FROM roles WHERE name = 'مدير مستعار'")
        .getSingle();
    expect(rows.data['c'], 0, reason: 'الدور الكامل لم يُخلق');
  });

  test('س385 UR-2-م7: عمل الوحدة النظامي لا يُكسر — تعديل دور ناقص إلى '
      'ناقص يمر بيد صاحب وحدة الأدوار', () async {
    await seedRolesOnlyActor();
    final seller = await roleIdOf('بائع');

    await db.updateRolePermissions(seller, 'parties,invoices');
    expect(await permissionsOf('بائع'), 'parties,invoices',
        reason: 'الشغل اليومي للوحدة سليم — الحرس على النجمة والدور الذاتي');
  });

  test('س385 UR-2-م8: المدير الكامل يفعلها كلها — تمر وبتدقيق مسجل',
      () async {
    await seedManagerAndSession();
    final manager = await roleIdOf('مدير');
    final seller = await roleIdOf('بائع');

    // منح النجمة لدور ناقص — بيده الكاملة يجوز.
    await db.updateRolePermissions(seller, '*');
    expect(await permissionsOf('بائع'), '*');

    // إنشاء دور كامل جديد — بيده الكاملة يجوز.
    await db.createRole(name: 'مدير ثانٍ', permissions: '*');
    expect(await permissionsOf('مدير ثانٍ'), '*');

    // إسناد دور المدير لمستخدم — بيده الكاملة يجوز.
    await db.setCurrentUserId(null);
    final otherId = await db.createUser(
        name: 'زميل', login: 'peer', passwordHash: 's:h');
    await db.setCurrentUserId(await userIdOf('boss'));
    await db.updateUserRole(otherId, manager);

    // التدقيق: الأفعال الثلاثة بأثرها.
    expect(await eventsOfAction('role_permissions_updated'), greaterThanOrEqualTo(1),
        reason: 'تعديل الأذونات يسجل حدثاً');
    expect(await eventsOfAction('role_created'), greaterThanOrEqualTo(1),
        reason: 'إنشاء الدور يسجل حدثاً');
    expect(await eventsOfAction('user_role_assigned'), greaterThanOrEqualTo(1),
        reason: 'إسناد الدور يسجل حدثاً');
  });

  test('س385 UR-2-م9: الجلسة الخالية تمر — عرف س332 (التأسيس)', () async {
    await db.setCurrentUserId(null);

    final id = await db.createRole(name: 'تأسيس كامل', permissions: '*');
    expect(id, isPositive);
    await db.updateRolePermissions(id, 'parties');
    expect(await permissionsOf('تأسيس كامل'), 'parties');
  });

  test('س385 UR-2-م10: أحداث التدقيق بالاسم الصريح — لا فعل بلا أثر',
      () async {
    final beforeUpdate = await eventsOfAction('role_permissions_updated');
    final beforeAssign = await eventsOfAction('user_role_assigned');

    await seedManagerAndSession();
    final seller = await roleIdOf('بائع');
    await db.updateRolePermissions(seller, 'parties');
    await db.setCurrentUserId(null);
    final otherId = await db.createUser(
        name: 'زميل', login: 'peer2', passwordHash: 's:h');
    await db.setCurrentUserId(await userIdOf('boss'));
    await db.updateUserRole(otherId, seller);

    expect(await eventsOfAction('role_permissions_updated'),
        greaterThan(beforeUpdate));
    expect(await eventsOfAction('user_role_assigned'),
        greaterThan(beforeAssign));
  });
}
