// نُقل حرفاً من database.dart بدفعة ب3 من خطة التقسيم D-223
// (وثيقة 17 §3 — تنفيذ 2026-12-07): نقل وتنظيم حصراً، لا سلوك
// جديد ولا تغيير مخطط ولا تغيير بالواجهة العامة. هذا الملف جزء
// (part) من مكتبة database.dart ذاتها فلا يُستورد منفرداً.
// العائق البنيوي الأول (مكتشف بدفعة ب2): جسد الصنف الواحد لا يُفكّ
// عبر ملفات part وهذه الأعضاء أجساد نسخة تستدعي واجهة الأساس المولَّد
// — فنُقلت ضمن خلطة خاصة بنفس المكتبة (mixin) يطبقها الصنف بـwith
// فتظل أعضاءه كما كانت حرفاً واستدعاءاتها بلا أي تغيير.
// العائق البنيوي الثاني (حُسم بهذه الدفعة): الأعضاء المنقولة تستدعي
// محرك القيد الموحد ومساعدات جسد الصنف الباقية فيه (المسار الواحد
// للقيد D-079: السندات والتجارة كلاهما يمر بـ_postMoveWithinTx ذاته)
// — والخلطة لا ترى جسد الصنف قانوناً — فالمواضع المستدعاة أُعلنت
// بالخلطة متطلباتٍ مجردة بلا أجسام يشبعها جسد الصنف بأجساده
// القائمة كما هي: فلا جسم ينتقل ولا نداء يتغير — اعتمادٌ معلن
// صراحةً لا اعتمادٌ ضمني صامت — والوسم @override على المشبعين
// فرضته قاعدة annotate_overrides المفعلة فلا جديد بالقائمة.
// المحتوى:
//   محرك النقدية: الصناديق (إنشاء وتعطيل وقراءاتها) والسندات
//   بمسوداتها وترحيلها وحجزها واستلامها وعهد تسليمها، والتحويلات
//   بين الصناديق، والتسويات النقدية، والتسوية البنكية — بفحوصها
//   وقراءاتها وأحداثها وكل مساعداتها الخاصة.
part of '../database.dart';

/// خلطة خاصة بنفس المكتبة — محرك النقدية (الصناديق والسندات
/// والتحويلات والتسويات)، منقولة حرفاً من جسد DiqqahDatabase بدفعة
/// ب3 (وثيقة 17 §3). أعضاؤها تبقى أعضاء الصنف بالتطبيق مع الفرق أن
/// جسدها هنا يُفكّ ملفياً — ومتطلباتها المجردة يشبعها جسد الصنف.
mixin _VouchersEngine on _$DiqqahDatabase {
  // ── متطلبات مجردة من جسد الصنف — أجسادها القائمة تشبعها ──
  Future<String> deviceId();
  Future<int> heldReceiptCustodyCap();
  Future<List<PeriodInfo>> ledgerPeriods();
  Future<String> sealLogText(String text);
  Future<String> openLogText(String text);
  Future<int> _counterWidth();
  Future<int> _accountIdByCodeTx(String code);
  Future<int> _journalIdByCodeTx(String code);
  Future<InvoiceDocument?> _invoiceRowTx(int id);
  Future<int> _postMoveWithinTx(int moveId, {required String sequenceKind});
  Future<int> _insertMoveDraftWithinTx(MoveDraft draft);
  Future<int> _advanceSequenceWithinTx(String kind, int year);

  // ── الأعضاء المنقولة حرفاً بترتيبها الأصلي ──

Future<CashBoxRow?> _cashBoxByIdTx(int id) async {
  final rows = await customSelect(
    'SELECT id, name, currency_id, account_id, opening_balance_base_minor '
    'FROM cash_boxes WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  if (rows.isEmpty) return null;
  final d = rows.first.data;
  return CashBoxRow(
    id: d['id'] as int,
    name: d['name'] as String,
    currencyId: d['currency_id'] as int,
    accountId: d['account_id'] as int,
    openingBalanceBaseMinor: d['opening_balance_base_minor'] as int,
  );
}

/// رصيد صندوق بالأساسية: الافتتاحي + الداخل − الخارج (05 §5).
Future<int> _cashBoxBalanceTx(int boxId) async {
  final rows = await customSelect(
    "SELECT (SELECT COALESCE(opening_balance_base_minor, 0) FROM cash_boxes "
    "WHERE id = ?1) + "
    "(SELECT COALESCE(SUM(CASE WHEN kind IN ('in', 'transfer_in') THEN amount_base_minor "
    "ELSE -amount_base_minor END), 0) FROM cash_movements "
    "WHERE cash_box_id = ?1) AS balance",
    variables: [Variable.withInt(boxId)],
  ).get();
  return rows.first.data['balance'] as int;
}

/// رصيد صندوق بالأساسية (الافتتاحي + الداخل − الخارج).
Future<int> cashBoxBalanceOf(int boxId) => _cashBoxBalanceTx(boxId);

Future<CashBoxRow?> cashBoxById(int id) => _cashBoxByIdTx(id);

  // ═══ دفعة السندات والصندوق (5) — س-61..س-70 / D-083..D-087 معروضة ═══
  // المحرك على نمط دفعة الفواتير: المدقق البنيوي في المجال والفحوص
  // المحركية هنا على ما خُزّن لا على ما قيل، والحاجز الثاني مُشغِّلات
  // القاعدة، وكل ترحيل معاملة واحدة أي رفض يتراجع كله بما فيه العدّاد.

  /// س-62: إنشاء صندوق جديد بحسابه الورقي 111x التالي (03 §3: «يُنشأ معه
  /// حساب ورقي لكل صندوق جديد (1112, 1113...)» — D-086 معروض): حساب ورقي
  /// مفعّل تحت 111 بعمته اسم الصندوق، وصندوق برصيد افتتاحي صفر وعملة
  /// واحدة لا تتغير (سند كل صندوق بعملته).
  Future<int> createCashBox({
    required String name,
    required int currencyId,

    /// س236 (د10 — النوع الجارٍ): 'cash' نقدي افتراضاً و'bank' جارٍ
    /// بنكي (ومعه اسم البنك ورقم الحساب — بيتان بيانيان للصندوق
    /// البنكي لا حقول إلزام فالاسم يكفي، والرقم لاحقاً).
    String kind = 'cash',
    String? bankName,
    String? accountNumber,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw StateError('اسم الصندوق إلزامي');
    }
    final cur = await customSelect(
      'SELECT id FROM currencies WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(currencyId)],
    ).get();
    if (cur.isEmpty) {
      throw StateError('عملة الصندوق غير معروفة (س-03: «صندوق غير معرف»)');
    }
    final dup = await customSelect(
      'SELECT id FROM cash_boxes WHERE name = ? AND is_deleted = 0',
      variables: [Variable.withString(trimmed)],
    ).get();
    if (dup.isNotEmpty) {
      throw StateError('اسم الصندوق «$trimmed» مستخدم سلفاً');
    }
    if (kind != 'cash' && kind != 'bank') {
      throw StateError('نوع صندوق غير معروف: $kind');
    }
    return transaction(() => _createCashBoxWithinTx(
        name: trimmed,
        currencyId: currencyId,
        kind: kind,
        bankName: bankName?.trim(),
        accountNumber: accountNumber?.trim()));
  }

  /// س141 (الوحدة 5 — 05 §3.3): الشطر الداخلي لإنشاء الصندوق — حساب
  /// ورقي آلي تحت 111 (F-199) وصندوقه بعملته الواحدة؛ يستدعى داخل
  /// معاملة قائمة حصراً: استيراد الأرصدة الكاملة يفتح صناديق عملاته
  /// النقد بمعاملته الواحدة فلا مسار ثاني ولا صندوق بلا قيده.
  Future<int> _createCashBoxWithinTx({
    required String name,
    required int currencyId,
    String kind = 'cash',
    String? bankName,
    String? accountNumber,
  }) async {
    final trimmed = name.trim();
    final now = DateTime.now().millisecondsSinceEpoch;
    final maxRow = await customSelect(
      "SELECT MAX(CAST(code AS INTEGER)) AS m FROM accounts "
      "WHERE is_leaf = 1 AND code LIKE '111_'",
    ).getSingle();
    final nextCode = (maxRow.data['m'] as int? ?? 1110) + 1;
    final parentId = await _accountIdByCodeTx('111');
    final accountId = await into(accounts).insert(
      AccountsCompanion.insert(
        code: '$nextCode',
        name: trimmed,
        type: 'asset',
        normalSide: 'debit',
        parentId: Value(parentId),
        isLeaf: true,
        isActive: true,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await customStatement(
      'INSERT INTO cash_boxes (name, currency_id, account_id, kind, '
      'bank_name, account_number, opening_balance_base_minor, uuid, '
      'created_at, updated_at, is_deleted) '
      "VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, ?, 0)",
      [
        trimmed,
        currencyId,
        accountId,
        kind,
        kind == 'bank' ? (bankName == null || bankName.isEmpty ? null : bankName) : null,
        kind == 'bank' ? (accountNumber == null || accountNumber.isEmpty ? null : accountNumber) : null,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    return (await customSelect('SELECT last_insert_rowid() AS id')
            .getSingle())
        .data['id'] as int;
  }

  /// س-62: تعطيل صندوق آمن — بلا رصيد (03 §6-3: التعطيل آمن بلا أرصدة
  /// قائمة) فيعطَّل حسابه الورقي فيختفي من الاختيار ولا يقيد عليه
  /// (D-086 معروض).
  Future<void> disableCashBox(int boxId) async {
    final box = await _cashBoxByIdTx(boxId);
    if (box == null) {
      throw StateError('لا صندوق بالمعرف $boxId');
    }
    final balance = await _cashBoxBalanceTx(boxId);
    if (balance != 0) {
      throw StateError(
          'الصندوق «${box.name}» برصيد قائم — تعطيله غير آمن (03 §6-3): '
          'يُصفَّر أولاً بمستند قبض أو صرف أو تحويل أو تسوية');
    }
    await customStatement(
      'UPDATE accounts SET is_active = 0, updated_at = ? WHERE id = ?',
      [DateTime.now().millisecondsSinceEpoch, box.accountId],
    );
  }

  /// س-63..س-67: إنشاء مسودة سند — المدقق البنيوي ثم الفحوص المحركية،
  /// وصفوف المطابقة صفوف مسودة تُثبت مكافئاتها عند الترحيل (عرف المسودات
  /// والترقيم لحظة الترحيل حصراً — 07 §1.9).
  Future<int> createVoucherDraft(VoucherDraft draft) async {
    return transaction(() async {
      final errors =
          await _collectVoucherErrors(draft, forPosting: false);
      if (errors.isNotEmpty) {
        throw VoucherValidationException(errors);
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        "INSERT INTO vouchers (kind, number, party_id, direct_account_id, "
        "cash_box_id, voucher_date, currency_id, fx_rate, amount_doc_minor, "
        "amount_base_minor, state, move_id, narration, uuid, created_at, "
        "updated_at, is_deleted) "
        "VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, ?, 0)",
        [
          draft.kind.storageValue,
          draft.partyId,
          draft.directAccountId,
          draft.cashBoxId,
          draft.dateText,
          draft.currencyId,
          draft.fxRate,
          draft.amountDocMinor,
          convertToBaseMinor(draft.amountDocMinor, draft.fxRate),
          draft.narration,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      final voucherId = (await customSelect('SELECT last_insert_rowid() AS id')
              .getSingle())
          .data['id'] as int;
      await _replaceVoucherAllocationsTx(voucherId, draft.allocations, now);
      await _recordVoucherEventTx(voucherId: voucherId, action: 'created');
      return voucherId;
    });
  }

  /// كتابة صفوف مطابقة السند — الإدراج والمسح معاً كي يوافق المدقق دائماً
  /// ما خُزّن (المطابقات صفوف المسودة المعدَّلة قبل الترحيل).
  Future<void> _replaceVoucherAllocationsTx(
    int voucherId,
    List<VoucherAllocationDraft> allocations,
    int now,
  ) async {
    await customStatement(
      'DELETE FROM voucher_allocations WHERE voucher_id = ?',
      [voucherId],
    );
    for (final a in allocations) {
      await customStatement(
        'INSERT INTO voucher_allocations (voucher_id, invoice_id, '
        'applied_doc_minor, applied_base_minor, uuid, created_at, updated_at, '
        "is_deleted) VALUES (?, ?, ?, 0, ?, ?, ?, 0)",
        [
          voucherId,
          a.invoiceId,
          a.appliedDocMinor,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
  }

  /// س-63..س-68: ترحيل السند — معاملة واحدة: الرقم من تسلسل نوعه ثم القيد
  /// من دفتر النقدية (move_cash) بأرجل اللقطات ثم مكافئات المطابقة بلقطة
  /// الفاتورة وآخر ما يغطيها يمتص الفارق (D-067 نمط) ثم الفائض «رصيداً
  /// مقدّماً» وفرق اللقطات صرفاً محققاً على 44/55 (F-123/D-085 معروضان)
  /// ثم حركة الصندوق ثم الحالة والرقم والقيد ثم اشتقاق حالات الفواتير
  /// المُطابَقة آلياً (F-063/D-084 معروضان) ثم حدث «posted» بلقطة السند.
  Future<int> postVoucher(int voucherId) async {
    return transaction(() async {
      final v = await _voucherRowTx(voucherId);
      if (v == null) {
        throw StateError('لا سند بالمعرف $voucherId');
      }
      if (v['state'] != 'draft') {
        throw VoucherValidationException(
            [VoucherStateNotDraft(v['state'] as String)]);
      }
      final allocRows = await _voucherAllocationsTx(voucherId);
      final draft = _voucherDraftFromRows(v, allocRows);
      final errors =
          await _collectVoucherErrors(draft, forPosting: true);
      if (errors.isNotEmpty) {
        throw VoucherValidationException(errors);
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final year = yearOfIsoDate(draft.dateText);
      final voucherNumber = formatDocumentNumber(year,
          await _advanceSequenceWithinTx(voucherSequenceKind(draft.kind), year),
          counterWidth: await _counterWidth());
      final journalId = await _journalIdByCodeTx('cash');
      final acc112 = await _accountIdByCodeTx('112');
      final acc211 = await _accountIdByCodeTx('211');
      final acc44 = await _accountIdByCodeTx('44');
      final acc55 = await _accountIdByCodeTx('55');
      final box = (await _cashBoxByIdTx(draft.cashBoxId))!;
      final totalDoc = draft.amountDocMinor;
      final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);

      // مكافئ كل مطابقة بلقطة فاتورتها — وآخر ما يغطي الفاتورة يمتص فارق
      // التقريب فمجموع مطابقاتها الأساسي يساوي قيمتها المسجلة حرفاً
      // (D-084: لا غبار تقريب — نمط D-067).
      final invCache = <int, InvoiceDocument>{};
      // صفوف المطابقة خاماً من القاعدة — تُعرَّب سجلاً مكتوباً مرة واحدة
      // كي تكون حواملها نمطاً لا خرائط (درس جولة س32 الثانية).
      final allocations = [
        for (final r in allocRows)
          (
            id: r['id'] as int,
            invoiceId: r['invoice_id'] as int,
            appliedDocMinor: r['applied_doc_minor'] as int,
          ),
      ];
      final coverage =
          await _coverageByInvoiceTx([for (final a in allocations) a.invoiceId]);
      var allocatedDocTotal = 0;
      var allocatedBaseTotal = 0;
      final baseByAllocationRow = <int, int>{};
      for (final a in allocations) {
        final inv =
            invCache[a.invoiceId] ??= (await _invoiceRowTx(a.invoiceId))!;
        final remainingDoc = inv.totalDocMinor - (coverage[a.invoiceId]?.$1 ?? 0);
        final int base;
        if (a.appliedDocMinor >= remainingDoc) {
          base = inv.totalBaseMinor - (coverage[a.invoiceId]?.$2 ?? 0);
        } else {
          base = convertToBaseMinor(a.appliedDocMinor, inv.fxRate);
        }
        baseByAllocationRow[a.id] = base;
        allocatedDocTotal += a.appliedDocMinor;
        allocatedBaseTotal += base;
      }
      final advanceDoc = totalDoc - allocatedDocTotal;
      final advanceBase = convertToBaseMinor(advanceDoc, draft.fxRate);
      // فرق اللقطات على المطبَّق: ربح 44 دائناً أو خسارة 55 مديناً —
      // ولعملة الأساسية محايد صفراً حرفاً (D-085 معروض).
      final fxDiff = totalBase - allocatedBaseTotal - advanceBase;

      final docCur = draft.currencyId;
      final lines = <MoveLineDraft>[];
      if (draft.partyId != null) {
        if (draft.kind.isReceipt) {
          lines.add(MoveLineDraft(
            accountId: box.accountId,
            debitMinor: totalBase,
            currencyId: docCur,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ));
          for (final a in allocations) {
            final inv = invCache[a.invoiceId]!;
            lines.add(MoveLineDraft(
              accountId: acc112,
              creditMinor: baseByAllocationRow[a.id]!,
              partyId: draft.partyId,
              currencyId: inv.currencyId,
              amountMinor: a.appliedDocMinor,
              fxRate: inv.fxRate,
            ));
          }
          if (advanceDoc > 0) {
            lines.add(MoveLineDraft(
              accountId: acc112,
              creditMinor: advanceBase,
              partyId: draft.partyId,
              currencyId: docCur,
              amountMinor: advanceDoc,
              fxRate: draft.fxRate,
            ));
          }
          if (fxDiff > 0) {
            lines.add(MoveLineDraft(
                accountId: acc44,
                creditMinor: fxDiff,
                currencyId: 1,
                amountMinor: fxDiff));
          } else if (fxDiff < 0) {
            lines.add(MoveLineDraft(
                accountId: acc55,
                debitMinor: -fxDiff,
                currencyId: 1,
                amountMinor: -fxDiff));
          }
        } else {
          for (final a in allocations) {
            final inv = invCache[a.invoiceId]!;
            lines.add(MoveLineDraft(
              accountId: acc211,
              debitMinor: baseByAllocationRow[a.id]!,
              partyId: draft.partyId,
              currencyId: inv.currencyId,
              amountMinor: a.appliedDocMinor,
              fxRate: inv.fxRate,
            ));
          }
          if (advanceDoc > 0) {
            lines.add(MoveLineDraft(
              accountId: acc211,
              debitMinor: advanceBase,
              partyId: draft.partyId,
              currencyId: docCur,
              amountMinor: advanceDoc,
              fxRate: draft.fxRate,
            ));
          }
          if (fxDiff > 0) {
            lines.add(MoveLineDraft(
                accountId: acc55,
                debitMinor: fxDiff,
                currencyId: 1,
                amountMinor: fxDiff));
          } else if (fxDiff < 0) {
            lines.add(MoveLineDraft(
                accountId: acc44,
                creditMinor: -fxDiff,
                currencyId: 1,
                amountMinor: -fxDiff));
          }
          lines.add(MoveLineDraft(
            accountId: box.accountId,
            creditMinor: totalBase,
            currencyId: docCur,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ));
        }
      } else {
        // السند بغير طرف على حسابه المباشر (س-13/س-15): ضخ رأس مال
        // 311 ومسحوبات 321 ومصروفات 54x — بلا مطابقات ولا فروق صرفية.
        final direct = draft.directAccountId!;
        if (draft.kind.isReceipt) {
          lines.add(MoveLineDraft(
            accountId: box.accountId,
            debitMinor: totalBase,
            currencyId: docCur,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ));
          lines.add(MoveLineDraft(
            accountId: direct,
            creditMinor: totalBase,
            currencyId: docCur,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ));
        } else {
          lines.add(MoveLineDraft(
            accountId: direct,
            debitMinor: totalBase,
            currencyId: docCur,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ));
          lines.add(MoveLineDraft(
            accountId: box.accountId,
            creditMinor: totalBase,
            currencyId: docCur,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ));
        }
      }

      final moveId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: journalId,
        dateText: draft.dateText,
        narration: draft.narration ?? draft.kind.label,
        refDocType: 'voucher',
        refDocId: voucherId,
        lines: lines,
      ));
      await _postMoveWithinTx(moveId, sequenceKind: 'move_cash');

      // مكافئات صفوف المطابقة تُكتب قبل تجميد السند كي لا يجمد المُشغِّل
      // تحديثها (نمط الحواجز: الترتيب جزء من الصحة).
      for (final a in allocations) {
        await customStatement(
          'UPDATE voucher_allocations SET applied_base_minor = ?, '
          'updated_at = ? WHERE id = ?',
          [baseByAllocationRow[a.id]!, now, a.id],
        );
      }

      // حركة الصندوق بمصدرها المعلن (05 §4.2): القبض «داخل» والدفع «خارج» (D-105)
      await customStatement(
        "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
        "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
        "uuid, created_at, updated_at, is_deleted) "
        "VALUES (?, ?, ?, ?, ?, 'voucher', ?, NULL, ?, ?, ?, 0)",
        [
          box.id,
          draft.kind.isReceipt ? 'in' : 'out',
          totalDoc,
          totalBase,
          draft.fxRate,
          voucherId,
          const Uuid().v4(),
          now,
          now,
        ],
      );

      await customStatement(
        "UPDATE vouchers SET state = 'posted', number = ?, move_id = ?, "
        'amount_base_minor = ?, updated_at = ? WHERE id = ?',
        [voucherNumber, moveId, totalBase, now, voucherId],
      );

      // اشتقاق حالات الفواتير المُطابَقة آلياً بالمطابقات حصراً (F-063/
      // D-084 معروضان): غطت صافيها «مدفوعة» وجزءاً منه «جزئية» — والسند
      // صار مرحّلاً فتُحسب مطابقاته في التغطية.
      for (final iid in invCache.keys) {
        final inv = invCache[iid]!;
        final covered = await _coveredDocSingleTx(iid);
        final newState =
            covered >= inv.totalDocMinor ? 'paid' : 'partially_paid';
        await customStatement(
          'UPDATE invoices SET state = ?, updated_at = ? WHERE id = ?',
          [newState, now, iid],
        );
      }

      await _recordVoucherEventTx(voucherId: voucherId, action: 'posted');
      return voucherId;
    });
  }

  /// حذف مسودة سند — المسودة حصراً وباللقطة الكاملة في سجل الأحداث
  /// (نمط س-59)، والترقيم لحظة الترحيل فلا رقم يهدر (07 §1.9).
  Future<void> deleteVoucherDraft(int voucherId) async {
    return transaction(() async {
      final v = await _voucherRowTx(voucherId);
      if (v == null) return;
      if (v['state'] != 'draft') {
        throw VoucherValidationException(
            [VoucherStateNotDraft(v['state'] as String)]);
      }
      final snapshot = await _voucherSnapshotTx(voucherId);
      await customStatement(
        'DELETE FROM voucher_allocations WHERE voucher_id = ?',
        [voucherId],
      );
      await customStatement('DELETE FROM vouchers WHERE id = ?', [voucherId]);
      await into(events).insert(
        EventsCompanion.insert(
          eventAt: DateTime.now().millisecondsSinceEpoch,
          deviceId: await deviceId(),
          entityType: 'voucher',
          entityId: Value(voucherId),
          action: 'draft_deleted',
          payload: await sealLogText(snapshot),
          uuid: const Uuid().v4(),
        ),
      );
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // س104: القبض المعلق بحساب الطريق — كلمة المالك: «ابدأ بدفعة المندوب
  // 3» (التحصيلات المعلقة بالحساب الوسيط «تحصيلات في الطريق» وبعهدة
  // المندوب). آلة الحالات: draft (مسودة عادية بمسارها) ← held (معلّق:
  // قيدُ الطريق مقيد وتصفو ذمة الطرف ولا صندوق ولا رقم) ← posted
  // (باعتماد صاحب الصلاحية: قيدُ الصندوق وحركة النقد والرقم) أو
  // rejected (بالرفض: قيدُ عكسٍ حرف لقيد الطريق فتعود ذمة الطرف).
  // ═══════════════════════════════════════════════════════════════

  /// حفظ تحصيل معلق بهوية المانِح — معاملة واحدة: القبض الطرفي حصراً،
  /// وفحوص الترحيل كاملة (فترة مفتوحة وصندوق نشط بعملته ومطابقات فواتير
  /// مرحّلة مفتوحة)، وقيدُ الطريق (مدين 116 / دائن 112 بالمطابقات
  /// بلقطاتها والفائض رصيداً مقدّماً وفرق اللقطات 44/55 بعرف الترحيل)
  /// يُقيد لحظة الحفظ فتصفو ذمة الطرف بوقوع القبض لا بوقوع التسليم.
  /// وترتيب المعاملة حاكم (درس المشغلات): السند يُبذر مسودةً ثم مطابقاته
  /// ثم قيد الطريق ومكافئات المطابقة كلها بحالة draft (حاجز «مطابقات
  /// المرحّل لا تضاف» حارسٌ حقيقي) ثم يُقلب إلى held آخراً — والتغطية
  /// أثناء الحساب تستثني المسودة ذاتها فلا يحجز تحصيلُه حجزَه (نمط
  /// postVoucher بعينه)، واشتقاق حالات الفواتير بعد القلب فيشمل التغطية
  /// المعلق. والرقم لا يُمنح إلا بالاعتماد (07 §1.9)، وحدثا created
  /// وsubmitted_for_approval بهوية المانِح (عرف س101).
  Future<int> createHeldVoucher(
    VoucherDraft draft, {
    required int userId,
    required String userName,
    required String roleName,
  }) async {
    if (!draft.kind.isReceipt) {
      throw VoucherValidationException(
          [VoucherHoldKindInvalid(draft.kind.label)]);
    }
    if (draft.partyId == null) {
      throw const VoucherValidationException([VoucherHoldRequiresParty()]);
    }
    return transaction(() async {
      final errors = await _collectVoucherErrors(draft, forPosting: true);
      if (errors.isNotEmpty) {
        throw VoucherValidationException(errors);
      }
      // س105: سقف العهدة — عهدة المانِح الحالية زائد القبض الجديد
      // (بالوحدات الصغرى من العملة الأساسية) لا تجاوز السقف إن كان
      // مفروضاً، فرُفضٌ بلسانه قبل أي كتابة (بوابة المحرك ذاتها لا
      // الواجهة — نمط كل بوابات التخزين)، والقراءة بهوية المانِح من
      // حدث تقديمه (عرف العهدة المحسوبة س104).
      final cap = await heldReceiptCustodyCap();
      if (cap > 0) {
        final custody = await heldCustodyTotalOf(userId);
        final incoming =
            convertToBaseMinor(draft.amountDocMinor, draft.fxRate);
        if (custody + incoming > cap) {
          throw VoucherValidationException([
            VoucherCustodyCapExceeded(
              custodyBaseMinor: custody,
              capBaseMinor: cap,
              incomingBaseMinor: incoming,
            ),
          ]);
        }
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        "INSERT INTO vouchers (kind, number, party_id, direct_account_id, "
        "cash_box_id, voucher_date, currency_id, fx_rate, amount_doc_minor, "
        "amount_base_minor, state, move_id, narration, uuid, created_at, "
        "updated_at, is_deleted) "
        "VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, ?, 0)",
        [
          draft.kind.storageValue,
          draft.partyId,
          draft.directAccountId,
          draft.cashBoxId,
          draft.dateText,
          draft.currencyId,
          draft.fxRate,
          draft.amountDocMinor,
          convertToBaseMinor(draft.amountDocMinor, draft.fxRate),
          draft.narration,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      final voucherId = (await customSelect('SELECT last_insert_rowid() AS id')
              .getSingle())
          .data['id'] as int;
      await _replaceVoucherAllocationsTx(voucherId, draft.allocations, now);

      // قيد الطريق — مرآة أرجل الترحيل الطرفي (postVoucher) والحساب
      // الوسيط 116 محل حساب الصندوق: ما بيدي المندوب الآن لا ما بالصندوق.
      final allocRows = await _voucherAllocationsTx(voucherId);
      final journalId = await _journalIdByCodeTx('cash');
      final acc112 = await _accountIdByCodeTx('112');
      final accTransit = await _accountIdByCodeTx(transitAccountCode);
      final acc44 = await _accountIdByCodeTx('44');
      final acc55 = await _accountIdByCodeTx('55');
      final totalDoc = draft.amountDocMinor;
      final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);
      final invCache = <int, InvoiceDocument>{};
      final allocations = [
        for (final r in allocRows)
          (
            invoiceId: r['invoice_id'] as int,
            appliedDocMinor: r['applied_doc_minor'] as int,
          ),
      ];
      final coverage =
          await _coverageByInvoiceTx([for (final a in allocations) a.invoiceId]);
      var allocatedDocTotal = 0;
      var allocatedBaseTotal = 0;
      final baseByAllocationRow = <int, int>{};
      for (final a in allocations) {
        final inv =
            invCache[a.invoiceId] ??= (await _invoiceRowTx(a.invoiceId))!;
        final remainingDoc = inv.totalDocMinor - (coverage[a.invoiceId]?.$1 ?? 0);
        final int base;
        if (a.appliedDocMinor >= remainingDoc) {
          base = inv.totalBaseMinor - (coverage[a.invoiceId]?.$2 ?? 0);
        } else {
          base = convertToBaseMinor(a.appliedDocMinor, inv.fxRate);
        }
        baseByAllocationRow[a.invoiceId] = base;
        allocatedDocTotal += a.appliedDocMinor;
        allocatedBaseTotal += base;
      }
      final advanceDoc = totalDoc - allocatedDocTotal;
      final advanceBase = convertToBaseMinor(advanceDoc, draft.fxRate);
      final fxDiff = totalBase - allocatedBaseTotal - advanceBase;
      final docCur = draft.currencyId;
      final lines = <MoveLineDraft>[
        MoveLineDraft(
          accountId: accTransit,
          debitMinor: totalBase,
          currencyId: docCur,
          amountMinor: totalDoc,
          fxRate: draft.fxRate,
        ),
        for (final a in allocations)
          MoveLineDraft(
            accountId: acc112,
            creditMinor: baseByAllocationRow[a.invoiceId]!,
            partyId: draft.partyId,
            currencyId: invCache[a.invoiceId]!.currencyId,
            amountMinor: a.appliedDocMinor,
            fxRate: invCache[a.invoiceId]!.fxRate,
          ),
        if (advanceDoc > 0)
          MoveLineDraft(
            accountId: acc112,
            creditMinor: advanceBase,
            partyId: draft.partyId,
            currencyId: docCur,
            amountMinor: advanceDoc,
            fxRate: draft.fxRate,
          ),
        if (fxDiff > 0)
          MoveLineDraft(
              accountId: acc44,
              creditMinor: fxDiff,
              currencyId: 1,
              amountMinor: fxDiff)
        else if (fxDiff < 0)
          MoveLineDraft(
              accountId: acc55,
              debitMinor: -fxDiff,
              currencyId: 1,
              amountMinor: -fxDiff),
      ];
      final transitMoveId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: journalId,
        dateText: draft.dateText,
        narration: draft.narration == null || draft.narration!.isEmpty
            ? 'تحصيل معلق — بانتظار الاعتماد والتسليم'
            : 'تحصيل معلق — ${draft.narration}',
        refDocType: 'voucher',
        refDocId: voucherId,
        lines: lines,
      ));
      await _postMoveWithinTx(transitMoveId, sequenceKind: 'move_cash');

      // مكافئات صفوف المطابقة تُكتب قبل قلب الحالة (نمط الترحيل — والترتيب
      // جزء من الصحة) فتكتمل تغطية المعلق لمن يأتي بعده.
      for (final a in allocations) {
        await customStatement(
          'UPDATE voucher_allocations SET applied_base_minor = ?, '
          'updated_at = ? WHERE voucher_id = ? AND invoice_id = ?',
          [baseByAllocationRow[a.invoiceId]!, now, voucherId, a.invoiceId],
        );
      }

      // قلب الحالة آخر الخطوات الكتابية — بعد المطابقات والقيد والمكافئات
      // (حاجز «مطابقات المرحّل» حارس حقيقي فالبذر بحالة draft حصراً).
      await customStatement(
        "UPDATE vouchers SET state = 'held', move_id = ?, updated_at = ? "
        'WHERE id = ?',
        [transitMoveId, now, voucherId],
      );

      // اشتقاق حالات الفواتير المُطابَقة — التغطية تشمل المعلق الآن فتصفو
      // الذمة بوقوع القبض (عرف الترحيل ذاته — F-063/D-084).
      for (final iid in invCache.keys) {
        final inv = invCache[iid]!;
        final covered = await _coveredDocSingleTx(iid);
        final newState =
            covered >= inv.totalDocMinor ? 'paid' : 'partially_paid';
        await customStatement(
          'UPDATE invoices SET state = ?, updated_at = ? WHERE id = ?',
          [newState, now, iid],
        );
      }

      await _recordVoucherEventTx(voucherId: voucherId, action: 'created');
      // حدث التقديم بهوية المانِح — عرف س101 حرفاً: الحدث تدقيقٌ لا شرط
      // اعتماد (المحرك يتحقق بحالة السند)، وموضعه داخل المعاملة فلا
      // معلَّق بلا تقديمه.
      await into(events).insert(
        EventsCompanion.insert(
          eventAt: now,
          deviceId: await deviceId(),
          entityType: 'voucher',
          entityId: Value(voucherId),
          userId: Value(userId),
          action: 'submitted_for_approval',
          payload: await sealLogText(jsonEncode(<String, Object?>{
            'by_user_id': userId,
            'by_user_name': userName,
            'by_role_name': roleName,
          })),
          uuid: const Uuid().v4(),
        ),
      );
      return voucherId;
    });
  }

  /// اعتماد التحصيل المعلق وتسليمه للصندوق — معاملة واحدة على المعلق
  /// حصراً (VoucherStateNotHeld برسالة المدقق): فحوص الصندوق والفترة
  /// مركزة (المطابقات لا تُعاد فحصاً — حجزها بالتغطية باقٍ والفواتير
  /// صارت مدفوعة/جزئية بالتعليق ففحصُها الكامل يكذب)، ثم قيدُ الصندوق
  /// (مدين حساب الصندوق / دائن 116) وحركة النقد «داخل» والرقم من تسلسل
  /// نوعه لحظة الاعتماد (07 §1.9) وتحديث move_id بقيد الصندوق — وقيدُ
  /// الطريق السابق باقٍ بمرجعيته (moves.ref_doc_type/ref_doc_id) جزء
  /// القصة المحاسبية، وحدث posted بلقطة السند.
  Future<int> approveHeldVoucher(int voucherId) async {
    return transaction(() async {
      final v = await _voucherRowTx(voucherId);
      if (v == null) {
        throw StateError('لا سند بالمعرف $voucherId');
      }
      if (v['state'] != 'held') {
        throw VoucherValidationException(
            [VoucherStateNotHeld(v['state'] as String)]);
      }
      final kind = VoucherKind.fromStorage(v['kind'] as String);
      final dateText = v['voucher_date'] as String;
      final currencyId = v['currency_id'] as int;
      final fxRate = v['fx_rate'] as int;
      final totalDoc = v['amount_doc_minor'] as int;
      final totalBase = v['amount_base_minor'] as int;
      final boxId = v['cash_box_id'] as int;
      // فحوص التسليم المركزة — بنفس رسائل المدقق (نمط _collectVoucherErrors
      // بعينها بلا مطابقات).
      final errors = <VoucherValidationError>[];
      final period = findPeriodForDate(await ledgerPeriods(), dateText);
      if (period == null) {
        errors.add(VoucherNoPeriod(dateText));
      } else if (!period.isOpen) {
        errors.add(VoucherClosedPeriod(dateText));
      }
      final box = await _cashBoxByIdTx(boxId);
      if (box == null) {
        errors.add(const VoucherBoxMissing());
      } else {
        if (!await _accountActiveTx(box.accountId)) {
          errors.add(VoucherBoxInactive('${box.name} (حساب الصندوق)'));
        }
        if (box.currencyId != currencyId) {
          errors.add(const VoucherBoxCurrencyMismatch());
        }
      }
      if (errors.isNotEmpty) {
        throw VoucherValidationException(errors);
      }
      // الصندوق مقرَّر بعد سقوط الأخطاء — والتحليل النقي يطلب التصريح
      // (نمط postVoucher: (!) بعد الفحص).
      final resolvedBox = box!;
      final now = DateTime.now().millisecondsSinceEpoch;
      final year = yearOfIsoDate(dateText);
      final voucherNumber = formatDocumentNumber(
          year,
          await _advanceSequenceWithinTx(voucherSequenceKind(kind), year),
          counterWidth: await _counterWidth());
      final journalId = await _journalIdByCodeTx('cash');
      final accTransit = await _accountIdByCodeTx(transitAccountCode);
      final approvalMoveId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: journalId,
        dateText: dateText,
        narration: 'اعتماد تحصيل معلق وتسليمه للصندوق',
        refDocType: 'voucher',
        refDocId: voucherId,
        lines: [
          MoveLineDraft(
            accountId: resolvedBox.accountId,
            debitMinor: totalBase,
            currencyId: currencyId,
            amountMinor: totalDoc,
            fxRate: fxRate,
          ),
          MoveLineDraft(
            accountId: accTransit,
            creditMinor: totalBase,
            currencyId: currencyId,
            amountMinor: totalDoc,
            fxRate: fxRate,
          ),
        ],
      ));
      await _postMoveWithinTx(approvalMoveId, sequenceKind: 'move_cash');
      // حركة الصندوق بمصدرها المعلن — النقد دخل فعلاً الآن (05 §4.2/D-105).
      await customStatement(
        "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
        "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
        "uuid, created_at, updated_at, is_deleted) "
        "VALUES (?, 'in', ?, ?, ?, 'voucher', ?, NULL, ?, ?, ?, 0)",
        [
          resolvedBox.id,
          totalDoc,
          totalBase,
          fxRate,
          voucherId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      await customStatement(
        "UPDATE vouchers SET state = 'posted', number = ?, move_id = ?, "
        'updated_at = ? WHERE id = ?',
        [voucherNumber, approvalMoveId, now, voucherId],
      );
      await _recordVoucherEventTx(voucherId: voucherId, action: 'posted');
      return voucherId;
    });
  }

  /// رفض التحصيل المعلق — عكسٌ حرف لقيد الطريق (كل سطر يُقلب مديناً
  /// دائناً بعينه فتعود ذمة الطرف بما قُيّد عليها ويعود ميزان 116
  /// صفراً لهذا التحصيل) وحالة rejected واضحةً بالتدقيق لا محذوفة
  /// (حاجز «المرحّل لا يحذف» يمنع حذف كل غير مسودة والمرفض منها)،
  /// وحالات الفواتير تُشتق من جديد بالتغطية (المرفض خارجها فتبقى
  /// الذمة كما كانت قبل التعليق)، وحدث rejected بهوية الرافع والسبب.
  Future<void> rejectHeldVoucher(
    int voucherId, {
    required int userId,
    required String userName,
    required String roleName,
    String? reason,
  }) async {
    return transaction(() async {
      final v = await _voucherRowTx(voucherId);
      if (v == null) {
        throw StateError('لا سند بالمعرف $voucherId');
      }
      if (v['state'] != 'held') {
        throw VoucherValidationException(
            [VoucherStateNotHeld(v['state'] as String)]);
      }
      final transitMoveId = v['move_id'] as int?;
      if (transitMoveId == null) {
        throw StateError(
            'التحصيل المعلق بلا قيد طريق — حالة فاسدة تُرفض صادقاً');
      }
      final moveRows = await customSelect(
        'SELECT account_id, party_id, debit_minor, credit_minor, '
        'currency_id, amount_minor, fx_rate, ref_stock_move_id '
        'FROM move_lines WHERE move_id = ? ORDER BY id',
        variables: [Variable.withInt(transitMoveId)],
      ).get();
      final dateText = v['voucher_date'] as String;
      final journalId = await _journalIdByCodeTx('cash');
      final lines = <MoveLineDraft>[
        for (final r in moveRows)
          MoveLineDraft(
            accountId: r.data['account_id'] as int,
            partyId: r.data['party_id'] as int?,
            debitMinor: r.data['credit_minor'] as int,
            creditMinor: r.data['debit_minor'] as int,
            currencyId: r.data['currency_id'] as int?,
            amountMinor: r.data['amount_minor'] as int?,
            fxRate: r.data['fx_rate'] as int?,
            refStockMoveId: r.data['ref_stock_move_id'] as int?,
          ),
      ];
      final reversalId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: journalId,
        dateText: dateText,
        narration: reason == null || reason.trim().isEmpty
            ? 'عكس تحصيل معلق — رفض الاعتماد'
            : 'عكس تحصيل معلق — رفض الاعتماد: ${reason.trim()}',
        refDocType: 'voucher',
        refDocId: voucherId,
        lines: lines,
      ));
      await _postMoveWithinTx(reversalId, sequenceKind: 'move_cash');
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        "UPDATE vouchers SET state = 'rejected', updated_at = ? WHERE id = ?",
        [now, voucherId],
      );
      // اشتقاق حالات الفواتير من جديد — المرفض خارج التغطية فتعود الذمة
      // بما كانت عليه قبل التعليق (posted إن خلت تماماً وجزئية إن بقي
      // منها ومدفوعة إن غير هذا التحصيل غطاها).
      final allocRows = await _voucherAllocationsTx(voucherId);
      final invIds = [
        for (final r in allocRows) r['invoice_id'] as int,
      ];
      for (final iid in invIds.toSet()) {
        final inv = await _invoiceRowTx(iid);
        if (inv == null) continue;
        final covered = await _coveredDocSingleTx(iid);
        final String newState;
        if (covered <= 0) {
          newState = 'posted';
        } else if (covered >= inv.totalDocMinor) {
          newState = 'paid';
        } else {
          newState = 'partially_paid';
        }
        await customStatement(
          'UPDATE invoices SET state = ?, updated_at = ? WHERE id = ?',
          [newState, now, iid],
        );
      }
      await into(events).insert(
        EventsCompanion.insert(
          eventAt: now,
          deviceId: await deviceId(),
          entityType: 'voucher',
          entityId: Value(voucherId),
          userId: Value(userId),
          action: 'rejected',
          payload: await sealLogText(jsonEncode(<String, Object?>{
            'by_user_id': userId,
            'by_user_name': userName,
            'by_role_name': roleName,
            if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
          })),
          uuid: const Uuid().v4(),
        ),
      );
    });
  }

  /// آخر تقديم معلق لسند — من أحداثه بالأحدث فوزاً (عرف invoiceSubmissionOf
  /// س101)، والغائب null (معلَّق بحالة فاسدة بلا تقديم لا يحدث بالمسار
  /// المعتمد — والقراءة الصادقة لا تخترع هوية).
  Future<VoucherSubmissionInfo?> voucherSubmissionOf(int voucherId) async {
    final rows = await customSelect(
      "SELECT user_id, payload, event_at FROM events "
      "WHERE entity_type = 'voucher' AND entity_id = ? "
      "AND action = 'submitted_for_approval' "
      'ORDER BY event_at DESC, id DESC LIMIT 1',
      variables: [Variable.withInt(voucherId)],
    ).get();
    if (rows.isEmpty) return null;
    final r = rows.single;
    final payload =
        jsonDecode(await openLogText(r.data['payload'] as String))
            as Map<String, dynamic>;
    return VoucherSubmissionInfo(
      voucherId: voucherId,
      userId: (payload['by_user_id'] as num).toInt(),
      userName: (payload['by_user_name'] as String?) ?? '',
      roleName: (payload['by_role_name'] as String?) ?? '',
      submittedAtMs: r.data['event_at'] as int,
    );
  }

  /// عهدة المندوبين — تحصيلات القبض المعلقة مجمّعة بهوية مقدمها من حدث
  /// التقديم (قراءة خالصة لا حالة مخزنة — عرف الحجز المحسوب س102): كل
  /// معلّق بلا حدث تقديم (مستحيل بالمسار المعتمد) يجتمع تحت «غير معروف»
  /// صادقاً لا صامتاً، والمجموع العام يساوي ميزان 116 فعلياً. وس105
  /// يلحق كل صف طابعَي أقدم تقديم وأحدثه — لسان أعمار العهدة يصوغه
  /// التطبيق من الطابعين لا من نص مخزن (نمط القلب).
  Future<List<HeldCollectionCustodyRow>> heldReceiptCustody() async {
    final rows = await customSelect(
      "SELECT id, amount_base_minor FROM vouchers "
      "WHERE kind = 'receipt' AND state = 'held' AND is_deleted = 0 "
      'ORDER BY id',
    ).get();
    final byUser = <int, HeldCollectionCustodyRow>{};
    for (final r in rows) {
      final voucherId = r.data['id'] as int;
      final amountBase = r.data['amount_base_minor'] as int;
      final sub = await voucherSubmissionOf(voucherId);
      final key = sub?.userId ?? -1;
      final prev = byUser[key];
      final stamp = sub?.submittedAtMs;
      final prevOldest = prev?.oldestSubmittedAtMs;
      final prevNewest = prev?.newestSubmittedAtMs;
      byUser[key] = HeldCollectionCustodyRow(
        userId: key,
        userName: sub?.userName ?? prev?.userName ?? 'غير معروف',
        roleName: sub?.roleName ?? prev?.roleName ?? '—',
        count: (prev?.count ?? 0) + 1,
        totalBaseMinor: (prev?.totalBaseMinor ?? 0) + amountBase,
        oldestSubmittedAtMs: stamp == null
            ? prevOldest
            : (prevOldest == null || stamp < prevOldest ? stamp : prevOldest),
        newestSubmittedAtMs: stamp == null
            ? prevNewest
            : (prevNewest == null || stamp > prevNewest ? stamp : prevNewest),
      );
    }
    return byUser.values.toList();
  }

  /// مدخلات العهدة صفّاً صفّاً (س162 — بقية فكرة المندوب: شرائح الأعمار
  /// بكلمة المالك — التوثيق نص س105 «توزيع الأعمار بشرائح (0-7/8-15/…)»):
  /// كل تحصيل معلق بهوية آخر تقديم له وطابعه، والتوزيع النقي بالتطبيق
  /// (custodyAgeSliceDistribution بالمجال) فلا شرائح مخزنة ولا إعداد —
  /// والغائب (لا حدث تقديم) «غير معروف» صادقاً بنمط heldReceiptCustody
  /// وعمره null فلا شريحة له.
  Future<List<HeldCustodyEntry>> heldReceiptCustodyEntries() async {
    final rows = await customSelect(
      "SELECT id, amount_base_minor FROM vouchers "
      "WHERE kind = 'receipt' AND state = 'held' AND is_deleted = 0 "
      'ORDER BY id',
    ).get();
    final out = <HeldCustodyEntry>[];
    for (final r in rows) {
      final sub = await voucherSubmissionOf(r.data['id'] as int);
      out.add(HeldCustodyEntry(
        voucherId: r.data['id'] as int,
        amountBaseMinor: r.data['amount_base_minor'] as int,
        userId: sub?.userId ?? -1,
        userName: sub?.userName ?? 'غير معروف',
        submittedAtMs: sub?.submittedAtMs,
      ));
    }
    return out;
  }

  /// معرفات السندات التي آخر تقديم لها بهوية المستخدم (س162 — القصر
  /// التفصيلي «تحصيلاتي» بنص س104 «عرض فوق القراءة مؤجل بترتيب المالك»):
  /// لا شرط SQL جديد ولا حالة مخزنة — أحداث التقديم تُقرأ كلها بالأحدث
  /// فوزاً والفكّ بالدارت (الحمولة مختومة بlog_cipher فلا LIKE بالSQL)
  /// وآخر تقديم لكل سند هو هويته عرف voucherSubmissionOf.
  Future<Set<int>> voucherIdsSubmittedBy(int userId) async {
    final rows = await customSelect(
      "SELECT entity_id, payload, event_at, id FROM events "
      "WHERE entity_type = 'voucher' AND action = 'submitted_for_approval' "
      'ORDER BY event_at DESC, id DESC',
    ).get();
    final judged = <int>{};
    final ids = <int>{};
    for (final r in rows) {
      final voucherId = r.data['entity_id'] as int;
      if (judged.contains(voucherId)) continue;
      judged.add(voucherId);
      final payload =
          jsonDecode(await openLogText(r.data['payload'] as String))
              as Map<String, dynamic>;
      if ((payload['by_user_id'] as num).toInt() == userId) {
        ids.add(voucherId);
      }
    }
    return ids;
  }

  /// عهدة مانِح بعينه — مجموع تحصيلاته المعلقة (بالوحدات الصغرى من
  /// العملة الأساسية) بهوية آخر تقديم له: عليها يُفرض سقف العهدة
  /// (س105) عند كل تعليق جديد. ومن لا حدث تقديم له فليس بعهدته شيء
  /// (قراءة صادقة لا صامتة — نمط heldReceiptCustody بعينه).
  Future<int> heldCustodyTotalOf(int userId) async {
    final rows = await customSelect(
      "SELECT id, amount_base_minor FROM vouchers "
      "WHERE kind = 'receipt' AND state = 'held' AND is_deleted = 0 "
      'ORDER BY id',
    ).get();
    var total = 0;
    for (final r in rows) {
      final sub = await voucherSubmissionOf(r.data['id'] as int);
      if (sub?.userId == userId) {
        total += r.data['amount_base_minor'] as int;
      }
    }
    return total;
  }

  /// فحوص السند المحركية — المشتركة بين الإنشاء والترحيل: الفترة المفتوحة
  /// عند الترحيل حصراً (المسودات على أي تاريخ — نمط الفواتير)، والصندوق
  /// ونشاط حسابه وعملته، والحساب المباشر ورقياً نشطاً غير صندوق، وصفوف
  /// المطابقة لفواتير الطرف المرحّلة المفتوحة بعملة السند (D-084 معروض).
  Future<List<VoucherValidationError>> _collectVoucherErrors(
    VoucherDraft draft, {
    required bool forPosting,
  }) async {
    final errors = validateVoucherDraftStructure(draft);
    if (errors.isNotEmpty) return errors;

    if (forPosting) {
      final period = findPeriodForDate(await ledgerPeriods(), draft.dateText);
      if (period == null) {
        errors.add(VoucherNoPeriod(draft.dateText));
      } else if (!period.isOpen) {
        errors.add(VoucherClosedPeriod(draft.dateText));
      }
    }

    final box = await _cashBoxByIdTx(draft.cashBoxId);
    if (box == null) {
      errors.add(const VoucherBoxMissing());
    } else {
      if (!await _accountActiveTx(box.accountId)) {
        errors.add(VoucherBoxInactive('${box.name} (حساب الصندوق)'));
      }
      if (box.currencyId != draft.currencyId) {
        errors.add(const VoucherBoxCurrencyMismatch());
      }
    }

    if (draft.directAccountId != null) {
      final acc = await _accountByIdTx(draft.directAccountId!);
      final label = acc == null
          ? 'معرّف ${draft.directAccountId}'
          : '${acc.$2} (${acc.$1})';
      if (acc == null || !acc.$3 || !acc.$4) {
        errors.add(VoucherDirectAccountNotLedgerable(label));
      } else if (await _isBoxAccountTx(draft.directAccountId!)) {
        errors.add(VoucherDirectAccountIsBox(label));
      }
    }

    if (draft.partyId != null && errors.isEmpty) {
      final expectedKind = draft.kind.isReceipt ? 'sale' : 'purchase';
      final coverage = await _coverageByInvoiceTx(
          [for (final a in draft.allocations) a.invoiceId]);
      for (final a in draft.allocations) {
        final inv = await _invoiceRowTx(a.invoiceId);
        if (inv == null) {
          errors.add(VoucherAllocationInvoiceUnknown(a.invoiceId));
          continue;
        }
        if (inv.state == 'draft') {
          errors.add(
              VoucherAllocationInvoiceNotCommitted(a.invoiceId, inv.state));
          continue;
        }
        if (inv.state == 'paid') {
          errors.add(VoucherAllocationInvoicePaid(a.invoiceId));
          continue;
        }
        if (inv.partyId != draft.partyId) {
          errors.add(VoucherAllocationWrongParty(a.invoiceId));
          continue;
        }
        if (inv.kind != expectedKind) {
          errors.add(VoucherAllocationWrongKind(a.invoiceId));
          continue;
        }
        if (inv.currencyId != draft.currencyId) {
          errors.add(VoucherAllocationCurrencyMismatch(a.invoiceId));
          continue;
        }
        final remaining = inv.totalDocMinor - (coverage[a.invoiceId]?.$1 ?? 0);
        if (a.appliedDocMinor > remaining) {
          errors.add(VoucherAllocationExceedsRemaining(
              a.invoiceId, invoiceDisplayLabel(inv), remaining));
        }
      }
    }
    return errors;
  }

  /// س-63: التوزيع الآلي بالأقدمية على فواتير الطرف المفتوحة بعملة السند
  /// (02 §8/س-12) — اقتراح معدَّل قبل الترحيل لا قرار نهائي.
  Future<List<VoucherAllocationDraft>> proposeVoucherAllocations({
    required VoucherKind kind,
    required int partyId,
    required int currencyId,
    required int amountDocMinor,
  }) async {
    final open = await openInvoicesForParty(
        kind: kind, partyId: partyId, currencyId: currencyId);
    return proposeOldestAllocations(
        amountDocMinor: amountDocMinor, openInvoices: open);
  }

  /// فواتير الطرف المفتوحة (المرحّلة غير المغطاة كلياً بمطابقات السندات
  /// المرحّلة) بعملة السند — مرشحات التوزيع الآلي (المسودات مقترحات
  /// لا تُحسب).
  Future<List<OpenInvoiceCandidate>> openInvoicesForParty({
    required VoucherKind kind,
    required int partyId,
    required int currencyId,
  }) async {
    final docKind = kind.isReceipt ? 'sale' : 'purchase';
    final rows = await customSelect(
      "SELECT id, number, invoice_date, due_date, total_doc_minor "
      "FROM invoices WHERE party_id = ?1 AND kind = ?2 AND currency_id = ?3 "
      "AND state IN ('posted', 'partially_paid') AND is_deleted = 0 "
      // أقدمية المطابقات (02 §8: الاستحقاق ثم التاريخ ثم الرقم) — والرقم
      // يُرتب بسنته وعدّاده المستخلصين لا بالنص الخام (D-169): الفترة
      // الانتقالية تعيش صيغتين («2026/000001» القديمة و«26000001» الجديدة)
      // والفرز النصي الخام يقلب الترتيب بينهما لأطوال وفواصل مختلفة.
      // القديمة: السنة قبل المائل والعدّاد بعده؛ الجديدة: رقما السنة
      // ثم العدّاد.
      "ORDER BY COALESCE(due_date, '9999-12-31'), invoice_date, "
      "CASE WHEN number LIKE '%/%' "
      "THEN CAST(substr(number, 1, instr(number, '/') - 1) AS INTEGER) "
      "ELSE 2000 + CAST(substr(number, 1, 2) AS INTEGER) END, "
      "CASE WHEN number LIKE '%/%' "
      "THEN CAST(substr(number, instr(number, '/') + 1) AS INTEGER) "
      "ELSE CAST(substr(number, 3) AS INTEGER) END",
      variables: [
        Variable.withInt(partyId),
        Variable.withString(docKind),
        Variable.withInt(currencyId),
      ],
    ).get();
    final out = <OpenInvoiceCandidate>[];
    for (final r in rows) {
      final covered = await _coveredDocSingleTx(r.data['id'] as int);
      final remaining = (r.data['total_doc_minor'] as int) - covered;
      if (remaining <= 0) continue;
      out.add(OpenInvoiceCandidate(
        invoiceId: r.data['id'] as int,
        remainingDocMinor: remaining,
        dateText: r.data['invoice_date'] as String,
        dueDateText: r.data['due_date'] as String?,
        number: r.data['number'] as String,
      ));
    }
    return out;
  }

  /// س-69: إنشاء مسودة تحويل بين صندوقين (س-16/F-068) — والفحوص المحركية
  /// كاملة: صندوقان مختلفان بنفس العملة وحساباهما نشطان ورصيد المرسل
  /// يكفي (منع السالب الموحد — 05 §7-2).
  Future<int> createCashTransferDraft(CashTransferDraft draft) async {
    return transaction(() async {
      final errors = await _collectTransferErrors(draft, forPosting: false);
      if (errors.isNotEmpty) {
        throw CashTransferValidationException(errors);
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        "INSERT INTO box_transfers (number, from_box_id, to_box_id, "
        "transfer_date, currency_id, fx_rate, amount_doc_minor, "
        "amount_base_minor, state, move_id, narration, uuid, created_at, "
        "updated_at, is_deleted) "
        "VALUES ('', ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, ?, 0)",
        [
          draft.fromBoxId,
          draft.toBoxId,
          draft.dateText,
          draft.currencyId,
          draft.fxRate,
          draft.amountDocMinor,
          convertToBaseMinor(draft.amountDocMinor, draft.fxRate),
          draft.narration,
          const Uuid().v4(),
          now,
          now,
        ],
      );
      final transferId = (await customSelect('SELECT last_insert_rowid() AS id')
              .getSingle())
          .data['id'] as int;
      await _recordDocEventTx(
        entityType: 'box_transfer',
        table: 'box_transfers',
        entityId: transferId,
        action: 'created',
      );
      return transferId;
    });
  }

  /// س-69: ترحيل التحويل — قيد متوازن بسطرين «صندوق المستلم مدين / صندوق
  /// المرسل دائن» يجسد القيدين المتكاملين (خروج/دخول) بلا حساب وسيط ولا
  /// رصيد معلق (D-087 معروض — توازن الطرفين لحظياً معيار F-068)، وحركتا
  /// صندوق بمرجعية المستند المتبادلة، والرقم من تسلسل «box_transfer».
  Future<int> postCashTransfer(int transferId) async {
    return transaction(() async {
      final t = await _transferRowTx(transferId);
      if (t == null) {
        throw StateError('لا تحويل بالمعرف $transferId');
      }
      if (t['state'] != 'draft') {
        throw CashTransferValidationException(
            [TransferStateNotDraft(t['state'] as String)]);
      }
      final draft = CashTransferDraft(
        dateText: t['transfer_date'] as String,
        fromBoxId: t['from_box_id'] as int,
        toBoxId: t['to_box_id'] as int,
        amountDocMinor: t['amount_doc_minor'] as int,
        currencyId: t['currency_id'] as int,
        fxRate: t['fx_rate'] as int,
        narration: t['narration'] as String?,
      );
      final errors = await _collectTransferErrors(draft, forPosting: true);
      if (errors.isNotEmpty) {
        throw CashTransferValidationException(errors);
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final year = yearOfIsoDate(draft.dateText);
      final number = formatDocumentNumber(year,
          await _advanceSequenceWithinTx('box_transfer', year),
          counterWidth: await _counterWidth());
      final journalId = await _journalIdByCodeTx('cash');
      final fromBox = (await _cashBoxByIdTx(draft.fromBoxId))!;
      final toBox = (await _cashBoxByIdTx(draft.toBoxId))!;
      final totalDoc = draft.amountDocMinor;
      final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);

      final moveId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: journalId,
        dateText: draft.dateText,
        narration: draft.narration ?? 'تحويل بين صناديق',
        refDocType: 'box_transfer',
        refDocId: transferId,
        lines: [
          MoveLineDraft(
            accountId: toBox.accountId,
            debitMinor: totalBase,
            currencyId: draft.currencyId,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ),
          MoveLineDraft(
            accountId: fromBox.accountId,
            creditMinor: totalBase,
            currencyId: draft.currencyId,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ),
        ],
      ));
      await _postMoveWithinTx(moveId, sequenceKind: 'move_cash');

      // حركتا الصندوق بمرجعية متبادلة عبر مرجع المستند المشترك (03 §4)
      for (final entry in [
        (fromBox.id, 'transfer_out'),
        (toBox.id, 'transfer_in'),
      ]) {
        await customStatement(
          "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
          "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
          "uuid, created_at, updated_at, is_deleted) "
          "VALUES (?, ?, ?, ?, ?, 'box_transfer', ?, NULL, ?, ?, ?, 0)",
          [
            entry.$1,
            entry.$2,
            totalDoc,
            totalBase,
            draft.fxRate,
            transferId,
            const Uuid().v4(),
            now,
            now,
          ],
        );
      }

      await customStatement(
        "UPDATE box_transfers SET state = 'posted', number = ?, move_id = ?, "
        'updated_at = ? WHERE id = ?',
        [number, moveId, now, transferId],
      );
      await _recordDocEventTx(
        entityType: 'box_transfer',
        table: 'box_transfers',
        entityId: transferId,
        action: 'posted',
      );
      return transferId;
    });
  }

  /// فحوص التحويل المحركية — الصندوقان موجودان نشطا الحساب وبنفس العملة
  /// ورصيد المرسل يكفي (س-16/§10.1).
  Future<List<CashTransferValidationError>> _collectTransferErrors(
    CashTransferDraft draft, {
    required bool forPosting,
  }) async {
    final errors = validateCashTransferStructure(draft);
    if (errors.isNotEmpty) return errors;

    if (forPosting) {
      final period = findPeriodForDate(await ledgerPeriods(), draft.dateText);
      if (period == null) {
        errors.add(TransferNoPeriod(draft.dateText));
      } else if (!period.isOpen) {
        errors.add(TransferClosedPeriod(draft.dateText));
      }
    }

    final fromBox = await _cashBoxByIdTx(draft.fromBoxId);
    final toBox = await _cashBoxByIdTx(draft.toBoxId);
    if (fromBox == null || toBox == null) {
      errors.add(const TransferBoxMissing());
      return errors;
    }
    if (!await _accountActiveTx(fromBox.accountId)) {
      errors.add(TransferBoxInactive('${fromBox.name} (المرسل)'));
    }
    if (!await _accountActiveTx(toBox.accountId)) {
      errors.add(TransferBoxInactive('${toBox.name} (المستلم)'));
    }
    if (fromBox.currencyId != toBox.currencyId) {
      errors.add(const TransferCurrencyMismatch());
    }
    final amountBase = convertToBaseMinor(draft.amountDocMinor, draft.fxRate);
    final balance = await _cashBoxBalanceTx(draft.fromBoxId);
    if (balance < amountBase) {
      errors.add(TransferSenderInsufficient(balance, amountBase));
    }
    return errors;
  }

  /// س-70: إنشاء مسودة تسوية صندوق (س-17/F-067) — والفرق صفر لا يولّد
  /// تسوية أصلاً فالمبلغ موجب ببنية المسودة، والسبب نصي إلزامي.
  Future<int> createCashAdjustmentDraft(CashAdjustmentDraft draft) async {
    return transaction(() async {
      final errors = await _collectAdjustmentErrors(draft, forPosting: false);
      if (errors.isNotEmpty) {
        throw CashAdjustmentValidationException(errors);
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        "INSERT INTO cash_adjustments (number, cash_box_id, adjustment_date, "
        "direction, currency_id, fx_rate, amount_doc_minor, "
        "amount_base_minor, reason, state, move_id, uuid, created_at, "
        "updated_at, is_deleted) "
        "VALUES ('', ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, 0)",
        [
          draft.cashBoxId,
          draft.dateText,
          draft.direction.storageValue,
          draft.currencyId,
          draft.fxRate,
          draft.amountDocMinor,
          convertToBaseMinor(draft.amountDocMinor, draft.fxRate),
          draft.reason.trim(),
          const Uuid().v4(),
          now,
          now,
        ],
      );
      final adjustmentId =
          (await customSelect('SELECT last_insert_rowid() AS id').getSingle())
              .data['id'] as int;
      await _recordDocEventTx(
        entityType: 'cash_adjustment',
        table: 'cash_adjustments',
        entityId: adjustmentId,
        action: 'created',
      );
      return adjustmentId;
    });
  }

  /// س-70: ترحيل التسوية — العجز: 57 مدين / الصندوق دائن والزيادة:
  /// الصندوق مدين / 57 دائن (الحساب الواحد للعجز والزيادة — س8/F-067)،
  /// وحركة الصندوق بمصدرها والرقم من تسلسل «cash_adjustment».
  Future<int> postCashAdjustment(int adjustmentId) async {
    return transaction(() async {
      final a = await _adjustmentRowTx(adjustmentId);
      if (a == null) {
        throw StateError('لا تسوية بالمعرف $adjustmentId');
      }
      if (a['state'] != 'draft') {
        throw CashAdjustmentValidationException(
            [AdjustmentStateNotDraft(a['state'] as String)]);
      }
      final draft = CashAdjustmentDraft(
        dateText: a['adjustment_date'] as String,
        cashBoxId: a['cash_box_id'] as int,
        currencyId: a['currency_id'] as int,
        fxRate: a['fx_rate'] as int,
        direction:
            CashAdjustmentDirection.fromStorage(a['direction'] as String),
        amountDocMinor: a['amount_doc_minor'] as int,
        reason: a['reason'] as String? ?? '',
      );
      final errors = await _collectAdjustmentErrors(draft, forPosting: true);
      if (errors.isNotEmpty) {
        throw CashAdjustmentValidationException(errors);
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final year = yearOfIsoDate(draft.dateText);
      final number = formatDocumentNumber(year,
          await _advanceSequenceWithinTx('cash_adjustment', year),
          counterWidth: await _counterWidth());
      final journalId = await _journalIdByCodeTx('cash');
      final acc57 = await _accountIdByCodeTx('57');
      final box = (await _cashBoxByIdTx(draft.cashBoxId))!;
      final totalDoc = draft.amountDocMinor;
      final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);
      final isShortage = draft.direction == CashAdjustmentDirection.shortage;

      final moveId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: journalId,
        dateText: draft.dateText,
        narration: 'تسوية صندوق — ${draft.direction.label}: ${draft.reason.trim()}',
        refDocType: 'cash_adjustment',
        refDocId: adjustmentId,
        lines: [
          if (isShortage)
            MoveLineDraft(
              accountId: acc57,
              debitMinor: totalBase,
              currencyId: 1,
              amountMinor: totalBase,
            )
          else
            MoveLineDraft(
              accountId: box.accountId,
              debitMinor: totalBase,
              currencyId: draft.currencyId,
              amountMinor: totalDoc,
              fxRate: draft.fxRate,
            ),
          if (isShortage)
            MoveLineDraft(
              accountId: box.accountId,
              creditMinor: totalBase,
              currencyId: draft.currencyId,
              amountMinor: totalDoc,
              fxRate: draft.fxRate,
            )
          else
            MoveLineDraft(
              accountId: acc57,
              creditMinor: totalBase,
              currencyId: 1,
              amountMinor: totalBase,
            ),
        ],
      ));
      await _postMoveWithinTx(moveId, sequenceKind: 'move_cash');

      await customStatement(
        "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
        "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
        "uuid, created_at, updated_at, is_deleted) "
        "VALUES (?, ?, ?, ?, ?, 'cash_adjustment', ?, NULL, ?, ?, ?, 0)",
        [
          box.id,
          isShortage ? 'out' : 'in',
          totalDoc,
          totalBase,
          draft.fxRate,
          adjustmentId,
          const Uuid().v4(),
          now,
          now,
        ],
      );

      await customStatement(
        "UPDATE cash_adjustments SET state = 'posted', number = ?, "
        'move_id = ?, updated_at = ? WHERE id = ?',
        [number, moveId, now, adjustmentId],
      );
      await _recordDocEventTx(
        entityType: 'cash_adjustment',
        table: 'cash_adjustments',
        entityId: adjustmentId,
        action: 'posted',
      );
      return adjustmentId;
    });
  }

  /// فحوص التسوية المحركية — الصندوق موجود وحسابه نشط وعملته عملة التسوية.
  Future<List<CashAdjustmentValidationError>> _collectAdjustmentErrors(
    CashAdjustmentDraft draft, {
    required bool forPosting,
  }) async {
    final errors = validateCashAdjustmentStructure(draft);
    if (errors.isNotEmpty) return errors;

    if (forPosting) {
      final period = findPeriodForDate(await ledgerPeriods(), draft.dateText);
      if (period == null) {
        errors.add(AdjustmentNoPeriod(draft.dateText));
      } else if (!period.isOpen) {
        errors.add(AdjustmentClosedPeriod(draft.dateText));
      }
    }

    final box = await _cashBoxByIdTx(draft.cashBoxId);
    if (box == null) {
      errors.add(const AdjustmentBoxMissing());
    } else {
      if (!await _accountActiveTx(box.accountId)) {
        errors.add(AdjustmentBoxInactive('${box.name} (حساب الصندوق)'));
      }
      if (box.currencyId != draft.currencyId) {
        errors.add(const AdjustmentBoxCurrencyMismatch());
      }
    }
    return errors;
  }

  // ─── قراءات السندات وأدواتها الداخلية ───

  Future<Map<String, Object?>?> _voucherRowTx(int id) async {
    final rows = await customSelect(
      'SELECT * FROM vouchers WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(id)],
    ).get();
    return rows.isEmpty ? null : rows.first.data;
  }

  Future<List<Map<String, Object?>>> _voucherAllocationsTx(int voucherId) async {
    final rows = await customSelect(
      'SELECT * FROM voucher_allocations WHERE voucher_id = ? '
      'AND is_deleted = 0 ORDER BY id',
      variables: [Variable.withInt(voucherId)],
    ).get();
    return [for (final r in rows) r.data];
  }

  Future<Map<String, Object?>?> _transferRowTx(int id) async {
    final rows = await customSelect(
      'SELECT * FROM box_transfers WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(id)],
    ).get();
    return rows.isEmpty ? null : rows.first.data;
  }

  Future<Map<String, Object?>?> _adjustmentRowTx(int id) async {
    final rows = await customSelect(
      'SELECT * FROM cash_adjustments WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(id)],
    ).get();
    return rows.isEmpty ? null : rows.first.data;
  }

  /// إعادة بناء مسودة السند من صفوفها — التحقق على ما خُزّن لا على ما قيل
  /// (نمط الفواتير: لا ثقة بالمدخلات بعد كتابتها).
  VoucherDraft _voucherDraftFromRows(
    Map<String, Object?> v,
    List<Map<String, Object?>> allocs,
  ) {
    return VoucherDraft(
      kind: VoucherKind.fromStorage(v['kind'] as String),
      dateText: v['voucher_date'] as String,
      partyId: v['party_id'] as int?,
      directAccountId: v['direct_account_id'] as int?,
      cashBoxId: v['cash_box_id'] as int,
      currencyId: v['currency_id'] as int,
      fxRate: v['fx_rate'] as int,
      amountDocMinor: v['amount_doc_minor'] as int,
      narration: v['narration'] as String?,
      allocations: [
        for (final a in allocs)
          VoucherAllocationDraft(
            invoiceId: a['invoice_id'] as int,
            appliedDocMinor: a['applied_doc_minor'] as int,
          ),
      ],
    );
  }

  /// تغطية الفواتير بمطابقات السندات المرحّلة والمعلقة معاً (س104) —
  /// (مطبَّق بعملة الفاتورة، مكافؤه الأساسي) لكل فاتورة من المطلوبة.
  Future<Map<int, (int, int)>> _coverageByInvoiceTx(
      List<int> invoiceIds) async {
    if (invoiceIds.isEmpty) return {};
    final rows = await customSelect(
      'SELECT va.invoice_id AS iid, '
      'COALESCE(SUM(va.applied_doc_minor), 0) AS doc, '
      'COALESCE(SUM(va.applied_base_minor), 0) AS base '
      'FROM voucher_allocations va JOIN vouchers v ON v.id = va.voucher_id '
      // س104: المعلق يحجز ذمة الفاتورة كمثل المرحّل — التحصيل وقع بيد
      // المندوب فلا تُطالَب به ثانية، والرفض يعيدها (حالته rejected خارج
      // القائمتين فلا يُحتسب) — والاعتماد يمرّه مرحّلاً بلا قفزة.
      "WHERE v.state IN ('posted', 'held') AND v.is_deleted = 0 "
      'AND va.is_deleted = 0 '
      'AND va.invoice_id IN (${invoiceIds.join(',')}) '
      'GROUP BY va.invoice_id',
    ).get();
    return {
      for (final r in rows)
        r.data['iid'] as int: (
          (r.data['doc'] as int?) ?? 0,
          (r.data['base'] as int?) ?? 0,
        )
    };
  }

  Future<int> _coveredDocSingleTx(int invoiceId) async {
    final rows = await customSelect(
      'SELECT COALESCE(SUM(va.applied_doc_minor), 0) AS c '
      'FROM voucher_allocations va JOIN vouchers v ON v.id = va.voucher_id '
      "WHERE va.invoice_id = ?1 AND v.state IN ('posted', 'held') "
      'AND v.is_deleted = 0 AND va.is_deleted = 0',
      variables: [Variable.withInt(invoiceId)],
    ).get();
    return rows.first.data['c'] as int;
  }

  Future<(String, String, bool, bool)?> _accountByIdTx(int id) async {
    final rows = await customSelect(
      'SELECT code, name, is_leaf, is_active FROM accounts WHERE id = ?',
      variables: [Variable.withInt(id)],
    ).get();
    if (rows.isEmpty) return null;
    final d = rows.first.data;
    return (
      d['code'] as String,
      d['name'] as String,
      (d['is_leaf'] as int) == 1,
      (d['is_active'] as int) == 1,
    );
  }

  Future<bool> _accountActiveTx(int accountId) async {
    final rows = await customSelect(
      'SELECT is_active FROM accounts WHERE id = ?',
      variables: [Variable.withInt(accountId)],
    ).get();
    return rows.isNotEmpty && (rows.first.data['is_active'] as int) == 1;
  }

  Future<bool> _isBoxAccountTx(int accountId) async {
    final rows = await customSelect(
      'SELECT id FROM cash_boxes WHERE account_id = ? AND is_deleted = 0',
      variables: [Variable.withInt(accountId)],
    ).get();
    return rows.isNotEmpty;
  }

  Future<String> _voucherSnapshotTx(int voucherId) async {
    final v = (await _voucherRowTx(voucherId))!;
    final allocs = await _voucherAllocationsTx(voucherId);
    return jsonEncode(<String, Object?>{
      'id': v['id'],
      'kind': v['kind'],
      'number': v['number'],
      'party_id': v['party_id'],
      'direct_account_id': v['direct_account_id'],
      'cash_box_id': v['cash_box_id'],
      'date': v['voucher_date'],
      'currency_id': v['currency_id'],
      'fx_rate': v['fx_rate'],
      'amount_doc_minor': v['amount_doc_minor'],
      'amount_base_minor': v['amount_base_minor'],
      'state': v['state'],
      'move_id': v['move_id'],
      'narration': v['narration'],
      'allocations': [
        for (final a in allocs)
          <String, Object?>{
            'invoice_id': a['invoice_id'],
            'applied_doc_minor': a['applied_doc_minor'],
            'applied_base_minor': a['applied_base_minor'],
          },
      ],
    });
  }

  Future<void> _recordVoucherEventTx({
    required int voucherId,
    required String action,
  }) async {
    await into(events).insert(
      EventsCompanion.insert(
        eventAt: DateTime.now().millisecondsSinceEpoch,
        deviceId: await deviceId(),
        entityType: 'voucher',
        entityId: Value(voucherId),
        action: action,
        payload: await sealLogText(await _voucherSnapshotTx(voucherId)),
        uuid: const Uuid().v4(),
      ),
    );
  }

  /// حدث عام لمستندَي التحويل والتسوية — لقطة الصف الكامل (F-173 نمط).
  Future<void> _recordDocEventTx({
    required String entityType,
    required String table,
    required int entityId,
    required String action,
  }) async {
    final rows = await customSelect(
      'SELECT * FROM $table WHERE id = ?',
      variables: [Variable.withInt(entityId)],
    ).get();
    final payload = jsonEncode(rows.isEmpty ? <String, Object?>{} : rows.first.data);
    await into(events).insert(
      EventsCompanion.insert(
        eventAt: DateTime.now().millisecondsSinceEpoch,
        deviceId: await deviceId(),
        entityType: entityType,
        entityId: Value(entityId),
        action: action,
        payload: await sealLogText(payload),
        uuid: const Uuid().v4(),
      ),
    );
  }

  /// قراءة سند قائم — التخزين يقرأ ولا يحسب (نمط القلب).
  Future<VoucherDocument?> voucherById(int id) async {
    final v = await _voucherRowTx(id);
    if (v == null) return null;
    return VoucherDocument(
      id: v['id'] as int,
      kind: v['kind'] as String,
      number: v['number'] as String,
      partyId: v['party_id'] as int?,
      directAccountId: v['direct_account_id'] as int?,
      cashBoxId: v['cash_box_id'] as int,
      voucherDate: v['voucher_date'] as String,
      currencyId: v['currency_id'] as int,
      fxRate: v['fx_rate'] as int,
      amountDocMinor: v['amount_doc_minor'] as int,
      amountBaseMinor: v['amount_base_minor'] as int,
      state: v['state'] as String,
      moveId: v['move_id'] as int?,
      narration: v['narration'] as String?,
    );
  }

  Future<List<VoucherAllocationDocument>> voucherAllocationsOf(
      int voucherId) async {
    final rows = await _voucherAllocationsTx(voucherId);
    return [
      for (final a in rows)
        VoucherAllocationDocument(
          id: a['id'] as int,
          voucherId: a['voucher_id'] as int,
          invoiceId: a['invoice_id'] as int,
          appliedDocMinor: a['applied_doc_minor'] as int,
          appliedBaseMinor: a['applied_base_minor'] as int,
        ),
    ];
  }

  /// المغطى لفاتورة واحدة بوحدات المستند — بذرة الاشتقاق والقراءة
  /// (F-063/D-084 معروضان) ممتدة بلفظ المالك (س50/4 «في الخاتمة
  /// تكتب الدفعة والباقي» — س-156/D-154): النقدي المرحّل مسدّد بمجرد
  /// ترحيله (س-03/س-06 «مدفوعة فوراً») ولا مطابقة سند عليه فالمغطى
  /// محصلته إجماليه والباقي صفر بلسان التصنيف نفسه، والمسودة النقدية
  /// لم تتحرك بعد فبالمطابقات، والآجل بالمطابقات حصراً، والغائب صفر
  /// بلا استثناء فلا تُكسر قسيمة عرضية.
  Future<int> invoiceCoveredDocMinor(int invoiceId) async {
    final rows = await customSelect(
      'SELECT cash_box_id, total_doc_minor, state FROM invoices '
      'WHERE id = ?1 AND is_deleted = 0',
      variables: [Variable.withInt(invoiceId)],
    ).get();
    if (rows.isEmpty) return 0;
    final d = rows.first.data;
    final isCash = (d['cash_box_id'] as int?) != null;
    final isDraft = d['state'] == 'draft';
    if (isCash && !isDraft) {
      return d['total_doc_minor'] as int;
    }
    return _coveredDocSingleTx(invoiceId);
  }

  // ═══ س236 (د10 البنوك D-224): مستند التسوية البنكية بنمط تسوية
  // الصندوق (س-17) حرفاً — للصناديق الجارية البنكية حصراً، ورصيد كشف
  // البنك المدخل يقارن بالدفتري فالفرق يقيد على 57 (س8). ═══

  /// س236: فحوص التسوية البنكية المحركية — الصندوق موجود **وجارٍ
  /// بنكي** (نوعه من v38) وحسابه نشط وعملته عملة التسوية.
  Future<List<BankReconciliationValidationError>> _collectBankReconErrors(
    BankReconciliationDraft draft, {
    required bool forPosting,
  }) async {
    final errors = validateBankReconciliationStructure(draft);
    if (errors.isNotEmpty) return errors;
    if (forPosting) {
      final period = findPeriodForDate(await ledgerPeriods(), draft.dateText);
      if (period == null) {
        return [BankReconNoPeriod(draft.dateText)];
      }
      if (!period.isOpen) {
        return [BankReconClosedPeriod(draft.dateText)];
      }
    }
    final box = await _cashBoxByIdTx(draft.cashBoxId);
    if (box == null) {
      return [const BankReconBoxMissing()];
    }
    final row = (await customSelect(
            "SELECT kind, name FROM cash_boxes WHERE id = ? AND is_deleted = 0",
            variables: [Variable.withInt(draft.cashBoxId)])
        .get());
    if (row.isEmpty) {
      return [const BankReconBoxMissing()];
    }
    final kind = (row.first.data['kind'] as String?) ?? 'cash';
    if (kind != 'bank') {
      return [BankReconBoxNotBank(row.first.data['name'] as String)];
    }
    final account = await _accountByIdTx(box.accountId);
    if (account == null || !account.$4) {
      return [BankReconBoxInactive(box.name)];
    }
    final boxCurrencyId = (await customSelect(
            'SELECT currency_id FROM cash_boxes WHERE id = ?',
            variables: [Variable.withInt(draft.cashBoxId)])
        .getSingle())
        .data['currency_id'] as int;
    if (boxCurrencyId != draft.currencyId) {
      return [const BankReconBoxCurrencyMismatch()];
    }
    return const [];
  }

  /// س236: إنشاء مسودة تسوية بنكية — الرصيد الدفتري يُلتقط لحظتها
  /// (لقطة المسودة F-122/D-082) والفرق محسوب لا مُدخل.
  Future<int> createBankReconciliationDraft(
      BankReconciliationDraft draft) async {
    return transaction(() async {
      final bookBalance =
          await _cashBoxBalanceDocTx(draft.cashBoxId, draft.fxRate);
      final effective = BankReconciliationDraft(
        dateText: draft.dateText,
        cashBoxId: draft.cashBoxId,
        currencyId: draft.currencyId,
        fxRate: draft.fxRate,
        statementBalanceDocMinor: draft.statementBalanceDocMinor,
        bookBalanceDocMinor: bookBalance,
        reason: draft.reason,
      );
      final errors = await _collectBankReconErrors(effective, forPosting: false);
      if (errors.isNotEmpty) {
        throw BankReconciliationValidationException(errors);
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      await customStatement(
        "INSERT INTO bank_reconciliations (number, cash_box_id, "
        "reconciliation_date, currency_id, fx_rate, "
        "statement_balance_doc_minor, book_balance_doc_minor, direction, "
        "amount_doc_minor, amount_base_minor, reason, state, move_id, "
        "uuid, created_at, updated_at, is_deleted) "
        "VALUES ('', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, 0)",
        [
          effective.cashBoxId,
          effective.dateText,
          effective.currencyId,
          effective.fxRate,
          effective.statementBalanceDocMinor,
          effective.bookBalanceDocMinor,
          effective.direction.storageValue,
          effective.amountDocMinor,
          convertToBaseMinor(effective.amountDocMinor, effective.fxRate),
          effective.reason.trim(),
          const Uuid().v4(),
          now,
          now,
        ],
      );
      final id =
          (await customSelect('SELECT last_insert_rowid() AS id').getSingle())
              .data['id'] as int;
      await _recordDocEventTx(
        entityType: 'bank_reconciliation',
        table: 'bank_reconciliations',
        entityId: id,
        action: 'created',
      );
      return id;
    });
  }

  /// س236: ترحيل التسوية البنكية بنمط ترحيل تسوية الصندوق حرفاً —
  /// العجز: 57 مدين / الصندوق دائن والزيادة: الصندوق مدين / 57 دائن
  /// (س8)، وحركة الصندوق بمصدرها والرقم من تسلسل bank_reconciliation.
  Future<int> postBankReconciliation(int bankReconId) async {
    return transaction(() async {
      final a = await _bankReconRowTx(bankReconId);
      if (a == null) {
        throw StateError('لا تسوية بنكية بالمعرف $bankReconId');
      }
      if (a['state'] != 'draft') {
        throw BankReconciliationValidationException(
            [BankReconStateNotDraft(a['state'] as String)]);
      }
      final draft = BankReconciliationDraft(
        dateText: a['reconciliation_date'] as String,
        cashBoxId: a['cash_box_id'] as int,
        currencyId: a['currency_id'] as int,
        fxRate: a['fx_rate'] as int,
        statementBalanceDocMinor: a['statement_balance_doc_minor'] as int,
        bookBalanceDocMinor: a['book_balance_doc_minor'] as int,
        reason: a['reason'] as String? ?? '',
      );
      final errors = await _collectBankReconErrors(draft, forPosting: true);
      if (errors.isNotEmpty) {
        throw BankReconciliationValidationException(errors);
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      final year = yearOfIsoDate(draft.dateText);
      final number = formatDocumentNumber(
          year, await _advanceSequenceWithinTx('bank_reconciliation', year),
          counterWidth: await _counterWidth());
      final journalId = await _journalIdByCodeTx('cash');
      final acc57 = await _accountIdByCodeTx('57');
      final box = (await _cashBoxByIdTx(draft.cashBoxId))!;
      final totalDoc = draft.amountDocMinor;
      final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);
      final isShortage = draft.direction == CashAdjustmentDirection.shortage;

      final moveId = await _insertMoveDraftWithinTx(MoveDraft(
        journalId: journalId,
        dateText: draft.dateText,
        narration:
            'تسوية بنكية — ${draft.direction.label}: ${draft.reason.trim()}',
        refDocType: 'bank_reconciliation',
        refDocId: bankReconId,
        lines: [
          if (isShortage)
            MoveLineDraft(
              accountId: acc57,
              debitMinor: totalBase,
              currencyId: 1,
              amountMinor: totalBase,
            )
          else
            MoveLineDraft(
              accountId: box.accountId,
              debitMinor: totalBase,
              currencyId: draft.currencyId,
              amountMinor: totalDoc,
              fxRate: draft.fxRate,
            ),
          if (isShortage)
            MoveLineDraft(
              accountId: box.accountId,
              creditMinor: totalBase,
              currencyId: draft.currencyId,
              amountMinor: totalDoc,
              fxRate: draft.fxRate,
            )
          else
            MoveLineDraft(
              accountId: acc57,
              creditMinor: totalBase,
              currencyId: 1,
              amountMinor: totalBase,
            ),
        ],
      ));
      await _postMoveWithinTx(moveId, sequenceKind: 'move_cash');

      await customStatement(
        "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
        "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
        "uuid, created_at, updated_at, is_deleted) "
        "VALUES (?, ?, ?, ?, ?, 'bank_reconciliation', ?, NULL, ?, ?, ?, 0)",
        [
          box.id,
          isShortage ? 'out' : 'in',
          totalDoc,
          totalBase,
          draft.fxRate,
          bankReconId,
          const Uuid().v4(),
          now,
          now,
        ],
      );

      await customStatement(
        "UPDATE bank_reconciliations SET state = 'posted', number = ?, "
        'move_id = ?, updated_at = ? WHERE id = ?',
        [number, moveId, now, bankReconId],
      );
      await _recordDocEventTx(
        entityType: 'bank_reconciliation',
        table: 'bank_reconciliations',
        entityId: bankReconId,
        action: 'posted',
      );
      return bankReconId;
    });
  }

  /// س236: صف التسوية البنكية داخل معاملة.
  Future<Map<String, Object?>?> _bankReconRowTx(int id) async {
    final rows = await customSelect(
      'SELECT * FROM bank_reconciliations WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(id)],
    ).get();
    return rows.isEmpty ? null : rows.first.data;
  }

  /// س236: رصيد الصندوق الدفتري بعملة كشفه — من رصيد الأساس الموحد
  /// (معادلة الصندوق ذاتها: الافتتاحي + الداخل − الخارج) بقسمة لقطة
  /// السعر بدالة التقريب ذاتها (F-122) — فالأساس مصدر الحقيقة الوحيد
  /// وعملة الأساس (fxRate = 10^6) تعيد الرصيد ذاته بالضبط.
  Future<int> _cashBoxBalanceDocTx(int boxId, int fxRate) async {
    final balanceBase = await _cashBoxBalanceTx(boxId);
    return roundHalfAwayFromZeroRatio(balanceBase * fxRateScale, fxRate);
  }

  /// س236: الرصيد الدفتري بعملة الكشف — علني لواجهة التسوية البنكية
  /// (لقطة السعر بقيمة المستند أو لقطة الأساس لعملته — حرس D-082).
  Future<int> bankBoxBookBalanceDocMinor(int boxId, {int? fxRate}) async {
    return _cashBoxBalanceDocTx(boxId, fxRate ?? baseCurrencyFxRate);
  }

  /// س236: قائمة تسويات صندوق بنكي بترتيب أحدثها أولاً.
  Future<List<BankReconciliationListRow>> bankReconciliationsOf(
      {int? cashBoxId}) async {
    final where = cashBoxId == null
        ? 'WHERE r.is_deleted = 0'
        : 'WHERE r.is_deleted = 0 AND r.cash_box_id = ?';
    final args = <Variable<Object>>[
      if (cashBoxId != null) Variable.withInt(cashBoxId),
    ];
    final rows = await customSelect(
      'SELECT r.id AS id, r.number AS number, r.reconciliation_date AS date, '
      'r.direction AS direction, r.statement_balance_doc_minor AS stmt, '
      'r.book_balance_doc_minor AS book, r.amount_doc_minor AS amount, '
      'r.reason AS reason, r.state AS state, b.name AS box_name, '
      'c.code AS currency_code '
      'FROM bank_reconciliations r '
      'JOIN cash_boxes b ON b.id = r.cash_box_id '
      'JOIN currencies c ON c.id = r.currency_id '
      '$where ORDER BY r.id DESC LIMIT 200',
      variables: args,
    ).get();
    return [
      for (final r in rows)
        BankReconciliationListRow(
          id: r.data['id'] as int,
          number: r.data['number'] as String? ?? '',
          dateText: r.data['date'] as String,
          boxName: r.data['box_name'] as String,
          direction: CashAdjustmentDirection.fromStorage(
              r.data['direction'] as String),
          statementBalanceDocMinor: r.data['stmt'] as int,
          bookBalanceDocMinor: r.data['book'] as int,
          amountDocMinor: r.data['amount'] as int,
          reason: r.data['reason'] as String? ?? '',
          state: r.data['state'] as String,
          currencyCode: r.data['currency_code'] as String,
        ),
    ];
  }
}
