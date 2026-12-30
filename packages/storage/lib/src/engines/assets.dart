/// محرك الأصول الثابتة والإهلاك (س453 — تنفيذ D-220 بأمر المالك
/// «سننقل موجة الوحدات الجديدة كاملة إلى التنفيذ»): بطاقة الأصل
/// وسجل أقساطه الشهرية — نمط المحركات القائم (دوال علوية بمعامل db
/// بريادة fa_).
///
/// العقد المحاسبي:
/// - **الشراء سند دفع على 121 من صندوق** (محرك السند القائم حرفاً —
///   لا محرك موازٍ): مدين 121 / دائن الصندوق، وحسابات 121/122/599
///   تُفعَّل عند أول أصل (D-220: «يُفعّل عند أول شراء أصل»).
/// - **القسط الشهري قيد عام** (دفتر القيد العام): مدين 599 إهلاك /
///   دائن 122 مجمع الإهلاك — قسط كامل أول الشهر التالي للشراء،
///   والتسلسل صارم (لا قفز شهر — رسالة صادقة)، والقسط الأخير يحمل
///   الباقي فمجموع الأقساط = الكلفة − الإنقاذ حرفاً.
/// - الشهر بفترة مفتوحة حارساً (عرف الفواتير والسندات) — ورفض
///   المستقبلي بذاته.
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:uuid/uuid.dart';

import '../database.dart';
import 'vouchers.dart'
    show vCreateVoucherDraft, vPostVoucher, v_journalIdByCodeTx,
    v_insertMoveDraftWithinTx, v_postMoveWithinTx;

/// تفعيل حسابات الأصل الثلاثة (121 و122 و599) عند أول أصل — بذر فاحص
/// الحالة آمن التكرار (عين ensureTransitAccount س104).
Future<void> faEnsureFixedAssetAccounts(DiqqahDatabase db) async {
  await db.customStatement(
      "UPDATE accounts SET is_active = 1, updated_at = ? "
      "WHERE code IN ('121', '122', '599') AND is_active = 0 AND is_deleted = 0",
      [DateTime.now().millisecondsSinceEpoch]);
}

/// معرف حساب بالكود — الحي حصراً (رفض صادق إن غاب).
Future<int> faAccountIdByCode(DiqqahDatabase db, String code) async {
  final rows = await db.customSelect(
    'SELECT id FROM accounts WHERE code = ? AND is_deleted = 0',
    variables: [Variable.withString(code)],
  ).get();
  if (rows.isEmpty) {
    throw StateError('حساب $code غائب عن الدليل');
  }
  return rows.first.data['id'] as int;
}

/// إنشاء أصل ثابت: تفعيل الحسابات فسند الشراء (دفع من الصندوق على
/// 121) فصف الأصل يشير لسنده — والمدقق النقي قبل أي كتابة (عرف
/// currenciesAdd: رسالة واحدة أول خطأ).
Future<int> faCreateAsset(DiqqahDatabase db, FixedAssetDraft draft) async {
  await db.requireSessionModule('assets', moduleLabels['assets']!);
  final errors = validateFixedAssetDraft(
    name: draft.name,
    costMinor: draft.costMinor,
    salvageValueMinor: draft.salvageValueMinor,
    usefulLifeMonths: draft.usefulLifeMonths,
    purchaseDateText: draft.purchaseDateText,
    todayIso: todayIsoDate(),
  );
  if (errors.isNotEmpty) {
    throw StateError('أصل غير سليم — ${errors.first.runtimeType}');
  }
  await faEnsureFixedAssetAccounts(db);
  final acc121 = await faAccountIdByCode(db, '121');
  // الشراء سند دفع على 121 — محرك السند القائم (لا محرك موازٍ).
  final voucherId = await vCreateVoucherDraft(db, VoucherDraft(
    kind: VoucherKind.payment,
    dateText: draft.purchaseDateText,
    directAccountId: acc121,
    cashBoxId: draft.cashBoxId,
    amountDocMinor: draft.costMinor,
    narration:
        draft.narration ?? 'شراء أصل: ${draft.name.trim()}',
  ));
  await vPostVoucher(db, voucherId);
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.customStatement(
    "INSERT INTO fixed_assets (name, purchase_date_text, cost_minor, "
    "salvage_value_minor, useful_life_months, purchase_voucher_id, uuid, "
    "created_at, updated_at, is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0)",
    [
      draft.name.trim(),
      draft.purchaseDateText,
      draft.costMinor,
      draft.salvageValueMinor,
      draft.usefulLifeMonths,
      voucherId,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  final assetId = (await db.customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: 'fixed_asset',
      entityId: Value(assetId),
      action: 'created',
      payload: await db.sealLogText(
          '{"name": "${draft.name.trim()}", '
          '"cost_minor": ${draft.costMinor}, '
          '"life": ${draft.usefulLifeMonths}}'),
      uuid: const Uuid().v4(),
    ),
  );
  return assetId;
}

/// ترحيل قسط إهلاك شهر لأصل — عقد الصرامة الكامل:
/// - الشهر «YYYY-MM-01» صالح، وبفترة مفتوحة (عرف الفواتير).
/// - التسلسل لا يقفز: الشهر المطلوب هو القسط التالي حرفاً (رفض صادق
///   يسمي القسط المتوقع) — والقسط التالي لا يتجاوز الشهر الحالي
///   (لا إهلاك مستقبلي).
/// - القسط الأخير يحمل الباقي — وبعد اكتمال العمر رفض صادق.
Future<int> faPostDepreciationMonth(
  DiqqahDatabase db, {
  required int fixedAssetId,
  required String monthText,
}) async {
  await db.requireSessionModule('assets', moduleLabels['assets']!);
  return db.transaction(() async {
    final assetRows = await db.customSelect(
      'SELECT name, purchase_date_text, cost_minor, salvage_value_minor, '
      'useful_life_months FROM fixed_assets '
      'WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(fixedAssetId)],
    ).get();
    if (assetRows.isEmpty) {
      throw StateError('الأصل غير موجود أو محذوف');
    }
    final a = assetRows.first.data;
    final name = a['name'] as String;
    final plan = straightLinePlan(
      costMinor: a['cost_minor'] as int,
      salvageValueMinor: a['salvage_value_minor'] as int,
      usefulLifeMonths: a['useful_life_months'] as int,
    );
    // القسط التالي المتوقع من تاريخ الشراء وعدد المسدد.
    final posted = await db.customSelect(
      'SELECT COUNT(*) AS n, COALESCE(SUM(amount_minor), 0) AS total '
      'FROM fixed_asset_depreciations '
      'WHERE fixed_asset_id = ? AND is_deleted = 0',
      variables: [Variable.withInt(fixedAssetId)],
    ).getSingle();
    final postedCount = posted.data['n'] as int;
    if (postedCount >= plan.installments) {
      throw StateError('إهلاك الأصل «$name» مكتمل — لا قسط بعد العمر');
    }
    var expected = firstDepreciationMonth(a['purchase_date_text'] as String);
    for (var i = 0; i < postedCount; i++) {
      expected = nextDepreciationMonth(expected);
    }
    if (monthText != expected) {
      throw StateError('القسط التالي للأصل «$name» هو شهر $expected — '
          'الإهلاك بتسلسل صارم بلا قفز');
    }
    final currentMonthStart = '${todayIsoDate().substring(0, 8)}01';
    if (monthText.compareTo(currentMonthStart) > 0) {
      throw StateError('قسط إهلاك مستقبلي — $monthText بعد اليوم');
    }
    final period =
        findPeriodForDate(await db.ledgerPeriods(), monthText);
    if (period == null) {
      throw StateError('لا فترة حاضنة لشهر الإهلاك $monthText');
    }
    if (!period.isOpen) {
      throw StateError('فترة شهر الإهلاك $monthText مقفلة');
    }
    final amount =
        plan.installmentMinor(postedCount + 1);
    final journalId = await v_journalIdByCodeTx(db, 'general');
    final acc599 = await faAccountIdByCode(db, '599');
    final acc122 = await faAccountIdByCode(db, '122');
    final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: monthText,
      narration: 'إهلاك الأصل: $name — ${monthText.substring(0, 7)}',
      refDocType: 'fixed_asset',
      refDocId: fixedAssetId,
      lines: [
        MoveLineDraft(
            accountId: acc599, debitMinor: amount, creditMinor: 0),
        MoveLineDraft(
            accountId: acc122, debitMinor: 0, creditMinor: amount),
      ],
    ));
    await v_postMoveWithinTx(db, moveId, sequenceKind: ledgerMoveSequenceKind);
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      'INSERT INTO fixed_asset_depreciations (fixed_asset_id, dep_month_text, '
      'amount_minor, move_id, uuid, created_at, updated_at, is_deleted) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, 0)',
      [fixedAssetId, monthText, amount, moveId, const Uuid().v4(), now, now],
    );
    return moveId;
  });
}

/// لحاق إهلاك الأصول: يرحّل القسط التالي لكل أصل غير مكتمل إهلاكه —
/// أياً كان شهره المتأخر (اللحاق بالتسلسل بلا قفز، قسطاً قسطاً) — ويرفض
/// القسط المستقبلي صادقاً. يعيد عدد الأقساط المرحّلة هذه الجولة.
Future<int> faPostNextDepreciations(DiqqahDatabase db) async {
  await db.requireSessionModule('assets', moduleLabels['assets']!);
  var posted = 0;
  final assets = await db.customSelect(
    'SELECT id, purchase_date_text, useful_life_months FROM fixed_assets '
    'WHERE is_deleted = 0 ORDER BY id',
  ).get();
  for (final a in assets) {
    final id = a.data['id'] as int;
    final done = await db.customSelect(
      'SELECT COUNT(*) AS n FROM fixed_asset_depreciations '
      'WHERE fixed_asset_id = ? AND is_deleted = 0',
      variables: [Variable.withInt(id)],
    ).getSingle();
    if ((done.data['n'] as int) >= (a.data['useful_life_months'] as int)) {
      continue;
    }
    var expected =
        firstDepreciationMonth(a.data['purchase_date_text'] as String);
    for (var i = 0; i < (done.data['n'] as int); i++) {
      expected = nextDepreciationMonth(expected);
    }
    // القسط المستقبلي يُتجاوز لذلك الأصل وحده (الاستدعي التالي
    // يرفضه لو نُصّب عليه) — والبقية تُلحق قسطاً قسطاً.
    if (expected.compareTo('${todayIsoDate().substring(0, 8)}01') > 0) {
      continue;
    }
    await faPostDepreciationMonth(
        db, fixedAssetId: id, monthText: expected);
    posted++;
  }
  return posted;
}

/// أصول المنشأة للعرض — مع عدادات أقساطها المسددة (قراءة خالصة).
Future<List<FixedAssetRow>> faFixedAssetsOf(DiqqahDatabase db) async {
  final rows = await db.customSelect(
    'SELECT fa.id AS id, fa.name AS name, fa.purchase_date_text AS pdate, '
    'fa.cost_minor AS cost, fa.salvage_value_minor AS salvage, '
    'fa.useful_life_months AS life, fa.purchase_voucher_id AS vid, '
    'COALESCE((SELECT COUNT(*) FROM fixed_asset_depreciations d '
    'WHERE d.fixed_asset_id = fa.id AND d.is_deleted = 0), 0) AS posted_n, '
    'COALESCE((SELECT SUM(d.amount_minor) FROM fixed_asset_depreciations d '
    'WHERE d.fixed_asset_id = fa.id AND d.is_deleted = 0), 0) AS posted_total '
    'FROM fixed_assets fa WHERE fa.is_deleted = 0 ORDER BY fa.id',
  ).get();
  return [
    for (final r in rows)
      FixedAssetRow(
        id: r.data['id'] as int,
        name: r.data['name'] as String,
        purchaseDateText: r.data['pdate'] as String,
        costMinor: r.data['cost'] as int,
        salvageValueMinor: r.data['salvage'] as int,
        usefulLifeMonths: r.data['life'] as int,
        purchaseVoucherId: r.data['vid'] as int?,
        postedInstallments: r.data['posted_n'] as int,
        postedTotalMinor: r.data['posted_total'] as int,
      ),
  ];
}

/// سجل أقساط أصل — الأحدث أولاً (قراءة خالصة).
Future<List<FixedAssetDepreciationRow>> faFixedAssetDepreciationsOf(
    DiqqahDatabase db, int fixedAssetId) async {
  final rows = await db.customSelect(
    'SELECT id, fixed_asset_id, dep_month_text, amount_minor, move_id '
    'FROM fixed_asset_depreciations '
    'WHERE fixed_asset_id = ? AND is_deleted = 0 '
    'ORDER BY dep_month_text DESC, id DESC',
    variables: [Variable.withInt(fixedAssetId)],
  ).get();
  return [
    for (final r in rows)
      FixedAssetDepreciationRow(
        id: r.data['id'] as int,
        fixedAssetId: r.data['fixed_asset_id'] as int,
        depMonthText: r.data['dep_month_text'] as String,
        amountMinor: r.data['amount_minor'] as int,
        moveId: r.data['move_id'] as int?,
      ),
  ];
}
