import 'package:test/test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

/// س386 — الدفعة الآلية للصلاحيات 3/4، بند SS-1: قراءة الجلسة كانت
/// تعتمد ارتداد currentUser() إلى «أول مستخدم نشط» فتُحمّل جلسة
/// المدير بترتيب الصفوف لا بحسب الدخول — على بوابة الاستعادة
/// والنسخ والإعدادات كلها.
///
/// المنجز: مستخدم الجلسة المخزنة حصراً (db.sessionUser) — من لم يسجّل
/// الدخول لا جلسة له (null بعرف س332: الجهاز الواحد بلا أبواب)،
/// والمعطّل لا جلسة له وإن بقي معرّفه مخزناً، والمعرّف الغائب لا
/// يخترع صاحبه — وصارت sessionPermissions تقرأ به فلا مساران.
///
/// الاختبارات أمام التنفيذ أحمرُ عمداً (تعطل ترجمة — لا sessionUser
/// أصلاً) ثم خضرتها بالإصلاح — عرف بوابات المستشار القائم.
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  /// المدير أولاً (يبذر الأدوار) — ثم بائع بدوره القائم.
  Future<int> seedSeller() async {
    await db.createManager(
        name: 'المدير', login: 'boss', passwordHash: 'salt:hash');
    final sellerId = await db.createUser(
      name: 'بائع السوق',
      login: 'seller',
      passwordHash: 'salt:hash',
    );
    final sellerRoleId = (await db.customSelect(
      "SELECT id FROM roles WHERE name = 'بائع'",
    ).getSingle()).data['id'] as int;
    await db.updateUserRole(sellerId, sellerRoleId);
    return sellerId;
  }

  test('س386 SS-1-أ: مستخدمون نشطون بلا جلسة مخزنة — لا جلسة أصلاً '
      '(لا ارتداد إلى أول نشط)', () async {
    final ids = await seedSeller();
    expect(ids, greaterThan(0));
    // الجهاز فيه مستخدمان نشطان — وبلا معرّف مخزن لا جلسة:
    // هذا عين علّة SS-1 (كانت ترجع جلسة المدير بترتيب الصفوف).
    expect(await db.sessionUser(), isNull,
        reason: 'SS-1: من لم يسجّل الدخول لا جلسة له');
    expect(await db.sessionPermissions(), isNull,
        reason: 'SS-1: الصلاحيات تتبع الجلسة المخزنة لا ترتيب الصفوف');
  });

  test('س386 SS-1-ب: الجلسة المخزنة تتبع صاحبها وحده — البائع لا '
      'المدير', () async {
    await seedSeller();
    final sellerId = (await db.customSelect(
      "SELECT id FROM app_users WHERE login = 'seller'",
    ).getSingle()).data['id'] as int;
    await db.setCurrentUserId(sellerId);
    final user = await db.sessionUser();
    expect(user, isNotNull, reason: 'الجلسة المخزنة تُقرأ بصاحبها');
    expect(user!.login, 'seller',
        reason: 'SS-1: الجلسة للداخل فعلاً لا لأول صف');
    final perms = await db.sessionPermissions();
    expect(perms, isNotNull);
    expect(perms!.isAll, isFalse, reason: 'بائع لا مدير');
    expect(perms.allows('invoices'), isTrue);
    expect(perms.allows('roles'), isFalse);
  });

  test('س386 SS-1-ج: المعطّل لا جلسة له وإن بقي معرّفه مخزناً',
      () async {
    await seedSeller();
    final sellerId = (await db.customSelect(
      "SELECT id FROM app_users WHERE login = 'seller'",
    ).getSingle()).data['id'] as int;
    await db.setCurrentUserId(sellerId);
    // تعطيله من درب آخر (مسار التزامن/جهاز آخر) وجلسته المخزنة باقية
    // — فالقراءة الصادقة لا تبتعث معطّلاً صاحبَ جلسة.
    await db.customStatement(
        'UPDATE app_users SET is_active = 0 WHERE id = ?',
        [sellerId]);
    expect(await db.sessionUser(), isNull,
        reason: 'SS-1: المعطّل خارج الجلسة وإن بقي معرّفه');
    expect(await db.sessionPermissions(), isNull);
  });

  test('س386 SS-1-د: المعرّف المخزن الغائب لا يخترع صاحبه', () async {
    await seedSeller();
    await db.setCurrentUserId(999999);
    expect(await db.sessionUser(), isNull,
        reason: 'SS-1: قراءة صادقة لا اختراع هوية');
  });
}
