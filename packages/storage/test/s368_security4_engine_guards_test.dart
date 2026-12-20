import 'package:test/test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

/// س368 — الموجة المجمّعة، دفعة الأمان نقطة 4 (بأمر المالك «تابع
/// التنفيذ في نقطة الأمان 2 و4»): الحراس المحركية عند مواضع الإنشاء
/// والتعديل — كان حفظ الصنف والطرف واجهياً حصراً (الواجهة تعطّل القلم
/// ومن يبلغ المحرك من درب آخر يكتب بلا سند)، فصار إنشاء الصنف وتعديله
/// وإنشاء الطرف وتعديله تشترط وحدتها بدور الجلسة بالقاعدة ذاتها.
///
/// العرف القائم (س332): الجلسة الخالية تمر — الإقلاع الأول والاستعادة
/// التأسيسية والاختبارات بلا جلسة.
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemorySyncClose();
  });

  tearDown(() async {
    await db.close();
  });

  /// مستخدم بدور صيغته كما تُخزَّن ثم صاحبه جلسته.
  /// عدّاد جلسات الاختبار — نطاقه main حصراً: كل نداء يولّد دخولاً
  /// فريداً (كان المدير 'owner' يُنشأ مع كل نداء فيسقط قيد تفرد
  /// دخوله من النداء الثاني — علة حمراء #732 — والحرسان يمرّان بلا
  /// جلسة أصلاً فلا حاجة إليه: عرف س332).
  var seq = 0;

  Future<void> sessionWithRole(String permissions) async {
    // حرسا الإنشاء والتسمية يمرّان بالجلسة الخالية فيُخلّى عن الجلسة
    // السابقة قبل تأسيس الدور والدخول الجديد.
    await db.setCurrentUserId(null);
    // العدّاد يسبق التأسيس فيُفرد الدور والدخول معاً (اسما الدور ومعرّفه
    // ودخول المستخدم كلها بقيود تفرد — النداء الثاني داخل الاختبار
    // الواحد كان يكررها فيسقط).
    seq += 1;
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('دور الحرس $seq', '$permissions', 'r-guard-$seq', 0, 0, 0)");
    final roleId = (await db
            .customSelect("SELECT id FROM roles WHERE name = 'دور الحرس $seq'")
            .getSingle())
        .data['id'] as int;
    final userId = await db.createUser(
        name: 'مختبر $seq',
        login: 'tester-$seq',
        passwordHash: 'h');
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
  }

  test('س368-أ: إنشاء الصنف وتعديله يرفضان محركياً بلا وحدة الأصناف — '
      'وبها يمرّان', () async {
    final unitId = await db.insertUnit(name: 'قطعة');
    await sessionWithRole('parties'); // بلا أصناف

    await expectLater(
      db.insertItem(
          sku: 'X-1',
          name: 'صنف ممنوع',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 100,
          salePriceMinor: 150,
          priceCurrencyId: 1),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('وحدة «الأصناف»'))),
    );

    // وبوحدة الأصناف يمرّ الإنشاء والتعديل.
    await sessionWithRole('items');
    final itemId = await db.insertItem(
        sku: 'X-2',
        name: 'صنف مسموح',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 100,
        salePriceMinor: 150,
        priceCurrencyId: 1);
    final item = await (db.select(db.items)
          ..where((t) => t.id.equals(itemId)))
        .getSingle();
    await db.updateItemDetails(item,
        sku: 'X-2',
        name: 'صنف معدَّل',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 100,
        salePriceMinor: 160,
        priceCurrencyId: 1);
    final after = await (db.select(db.items)
          ..where((t) => t.id.equals(itemId)))
        .getSingle();
    expect(after.name, 'صنف معدَّل');
  });

  test('س368-ب: إنشاء الطرف وتعديله يرفضان محركياً بلا وحدة الأطراف — '
      'وبها يمرّان', () async {
    await sessionWithRole('items'); // بلا أطراف

    await expectLater(
      db.insertParty(
          number: '0009',
          name: 'طرف ممنوع',
          kind: 'customer',
          defaultCurrencyId: 1),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('وحدة «الأطراف»'))),
    );

    await sessionWithRole('parties');
    final partyId = await db.insertParty(
        number: '0010', name: 'طرف مسموح', kind: 'customer', defaultCurrencyId: 1);
    final party = await (db.select(db.parties)
          ..where((t) => t.id.equals(partyId)))
        .getSingle();
    await db.updatePartyDetails(party,
        number: '0010',
        name: 'طرف معدَّل',
        kind: 'customer',
        defaultCurrencyId: 1);
    final after = await (db.select(db.parties)
          ..where((t) => t.id.equals(partyId)))
        .getSingle();
    expect(after.name, 'طرف معدَّل');
  });

  test('س368-ج: الجلسة الخالية تمر (الجهاز الواحد — عرف س332)', () async {
    await db.setCurrentUserId(null);
    final unitId = await db.insertUnit(name: 'قطعة');
    await db.insertItem(
        sku: 'X-3',
        name: 'صنف بلا جلسة',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 100,
        salePriceMinor: 150,
        priceCurrencyId: 1);
    await db.insertParty(
        number: '0011', name: 'طرف بلا جلسة', kind: 'customer', defaultCurrencyId: 1);
    expect(await db.select(db.items).get(), hasLength(1));
    expect(await db.select(db.parties).get(), hasLength(1));
  });
}
