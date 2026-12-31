import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'frozen_year.dart';

/// اختبارات س453 (تنفيذ D-220 — موجة الوحدات بأمر المالك): محرك
/// الأصول الثابتة — ترحيلة v59 بجدوليها وحسابيها، والشراء سند دفع
/// على 121 يفعّل الحسابات الثلاثة، والقسط الشهري قيد عام 599/122
/// بتسلسل صارم وقسط أخير حامل الباقي.
void main() {
  late DiqqahDatabase db;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    // س484: شراء الأصل بتاريخ ثابت (منتصف يناير) لا يقع مستقبلاً في
    // أوائل السنة فتُضاف سنة 2026 بفتراتها بجوار سنة الساعة.
    await ensureFrozenYear(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<String> inYear(String md) async {
    // س484: سنة الأرضية الثابتة (2026) — بفتراتها المضافة بالعُدة أعلاه
    // (درس رأس السنة: لا شراء مستقبلياً بعد اليوم).
    return '2026-$md';
  }

  Future<int> baseBoxId() async => (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

  /// تمويل الصندوق من رأس المال (311) — عين عُدة س441 القائمة.
  Future<void> fundBox(int boxId, int amountDocMinor) async {
    final capitalId = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '311'",
    ).getSingle()).data['id'] as int;
    final v = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: await inYear('01-10'),
      directAccountId: capitalId,
      cashBoxId: boxId,
      amountDocMinor: amountDocMinor,
    ));
    await db.postVoucher(v);
  }

  Future<int> accountIdByCode(String code) async => (await db.customSelect(
        'SELECT id FROM accounts WHERE code = ?',
        variables: [Variable.withString(code)],
      ).getSingle()).data['id'] as int;

  Future<int> accountBalanceByCode(String code) async => (await db.customSelect(
        'SELECT COALESCE(SUM(debit_minor - credit_minor), 0) AS bal '
        'FROM move_lines WHERE account_id = '
        '(SELECT id FROM accounts WHERE code = ?)',
        variables: [Variable.withString(code)],
      ).getSingle()).data['bal'] as int;

  Future<int> accountActiveByCode(String code) async => (await db.customSelect(
        'SELECT is_active AS a FROM accounts WHERE code = ?',
        variables: [Variable.withString(code)],
      ).getSingle()).data['a'] as int;

  test('ترحيلة v59: الجدولان خلقان والحسابان 122/599 مبذوران معطلَين',
      () async {
    expect(DiqqahDatabase.schemaVersionValue, 63); // س463: v63 (عقب ترحيلة س454: v60) بعرف س387
    final tables = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name IN "
      "('fixed_assets', 'fixed_asset_depreciations')",
    ).get();
    expect(tables, hasLength(2), reason: 'س453: جدولا الترحيلة v59');
    expect(await accountActiveByCode('121'), 0,
        reason: 'D-220: 121 معطل حتى أول شراء');
    expect(await accountActiveByCode('122'), 0);
    expect(await accountActiveByCode('599'), 0);
    expect(await accountIdByCode('122'), isPositive);
    expect(await accountIdByCode('599'), isPositive);
  });

  test('الشراء: سند دفع على 121 يفعّل الثلاثة ويرفع الأصل بسلّمه',
      () async {
    final box = await baseBoxId();
    await fundBox(box, 5000000000); // خمسة ملايين ليرة
    final id = await db.createFixedAsset(FixedAssetDraft(
      name: 'سيارة نقل',
      purchaseDateText: await inYear('01-15'),
      costMinor: 100000000, // مليون ليرة (خانتان صغريتان)
      salvageValueMinor: 0,
      usefulLifeMonths: 3,
      cashBoxId: box,
    ));
    expect(id, isPositive);
    // الحسابات الثلاثة فعّلت (D-220: عند أول أصل).
    expect(await accountActiveByCode('121'), 1);
    expect(await accountActiveByCode('122'), 1);
    expect(await accountActiveByCode('599'), 1);
    // القيد: 121 مدين بالمليون — والصندوق نُقص (حركة خروج بالسند).
    expect(await accountBalanceByCode('121'), 100000000,
        reason: 'س453: شراء الأصل مدين 121 بكلفته');
    final boxBal = (await db.customSelect(
      "SELECT COALESCE(opening_balance_base_minor, 0) + "
      "(SELECT COALESCE(SUM(CASE WHEN kind IN ('in', 'transfer_in', "
      "'reval_in') THEN amount_base_minor ELSE -amount_base_minor END), 0) "
      'FROM cash_movements WHERE cash_box_id = ? AND is_deleted = 0) '
      'AS bal FROM cash_boxes WHERE id = ?',
      variables: [Variable.withInt(box), Variable.withInt(box)],
    ).getSingle()).data['bal'] as int;
    expect(boxBal, 4900000000,
        reason: 'س453: التمويل ناقص شراء الأصل بمحرك السند القائم');
    // صف الأصل يشير لسند شرائه.
    final row = (await db.customSelect(
      'SELECT purchase_voucher_id FROM fixed_assets WHERE id = ?',
      variables: [Variable.withInt(id)],
    ).getSingle()).data['purchase_voucher_id'] as int;
    expect(row, isPositive);
  });

  test('القسط الشهري: قيد 599/122 بتسلسل صارم وقسط أخير بالباقي',
      () async {
    final box = await baseBoxId();
    await fundBox(box, 5000000);
    final id = await db.createFixedAsset(FixedAssetDraft(
      name: 'مكيف',
      purchaseDateText: await inYear('01-15'),
      costMinor: 1000000,
      salvageValueMinor: 0,
      usefulLifeMonths: 3,
      cashBoxId: box,
    ));
    final first = await inYear('02-01');
    // قفز شهر يرفض صادقاً مسمياً المتوقع.
    try {
      await db.postFixedAssetDepreciationMonth(
          fixedAssetId: id, monthText: await inYear('03-01'));
      fail('القفز كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('هو شهر $first'));
    }
    // الأقساط الثلاثة: 333,333 و333,333 و333,334 (الباقي بالأخير).
    final m1 = await db.postFixedAssetDepreciationMonth(
        fixedAssetId: id, monthText: first);
    expect(m1, isPositive);
    final m2 = await db.postFixedAssetDepreciationMonth(
        fixedAssetId: id, monthText: await inYear('03-01'));
    expect(m2, isPositive, reason: 'س453: كل قسط قيدُه ناجح');
    final m3 = await db.postFixedAssetDepreciationMonth(
        fixedAssetId: id, monthText: await inYear('04-01'));
    expect(m3, isPositive, reason: 'س453: القسط الأخير حامل الباقي');
    // 599 مدين بالمليون كله — و122 دائن بالمليون (مجمع الإهلاك).
    expect(await accountBalanceByCode('599'), 1000000);
    expect(await accountBalanceByCode('122'), -1000000);
    // بعد الاكتمال: رفض صادق.
    try {
      await db.postFixedAssetDepreciationMonth(
          fixedAssetId: id, monthText: await inYear('05-01'));
      fail('القسط بعد الاكتمال كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('مكتمل'));
    }
    // التكرار ممنوع بنية الفهرس الفريد.
    final dep = await db.fixedAssetDepreciationsOf(id);
    expect(dep, hasLength(3));
    expect(dep.first.amountMinor, 333334,
        reason: 'الأحدث أولاً — الأخير حامل الباقي');
  });

  test('لحاق الأصول: القسط التالي لكل أصل — والقادم بعد اكتمال العمر '
      'صفر', () async {
    final box = await baseBoxId();
    await fundBox(box, 1000000);
    final id = await db.createFixedAsset(FixedAssetDraft(
      name: 'طباعة',
      purchaseDateText: await inYear('01-15'),
      costMinor: 300000,
      salvageValueMinor: 0,
      usefulLifeMonths: 2,
      cashBoxId: box,
    ));
    expect(id, isPositive, reason: 'س453: الأصل قائم');
    // الجولة الأولى: قسط واحد (الشهر التالي للشراء).
    final n1 = await db.postFixedAssetNextDepreciations();
    expect(n1, 1);
    final rows = await db.fixedAssetsOf();
    expect(rows.single.postedInstallments, 1);
    expect(rows.single.fullyDepreciated, isFalse);
    // الجولة الثانية تكمل العمر — والثالثة صفر (لا قسط بعد الاكتمال).
    expect(await db.postFixedAssetNextDepreciations(), 1);
    expect(await db.postFixedAssetNextDepreciations(), 0);
    expect((await db.fixedAssetsOf()).single.fullyDepreciated, isTrue);
    expect(await accountBalanceByCode('599'), 300000);
  });
}
