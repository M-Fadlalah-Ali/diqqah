import 'package:test/test.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س458 (سدّ فجوة D-219 المسمّاة — الوحدة الخامسة من موجة
/// الوحدات): سجل الشيكات — ترحيلة v62 بجدولها، والتسجيل بلقطة اسم
/// الجهة على صندوق جارٍ بنكي حصراً، والحسم باتجاه واحد (قيد
/// الانتظار → محصّل/مسدد أو مرتجع) بأحداثه.
void main() {
  late DiqqahDatabase db;
  late String year;
  late int partyId;
  late int bankBoxId;
  late int cashBoxId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle()).data['name'] as String;
    partyId = await db.insertParty(
        number: 'س458-ع',
        name: 'عميل الشيكات',
        kind: 'customer',
        defaultCurrencyId: 1);
    bankBoxId = await db.createCashBox(
        name: 'جارى المصرف',
        currencyId: 1,
        kind: 'bank',
        bankName: 'مصرف الافتتحان',
        accountNumber: '458-001');
    cashBoxId = (await db.customSelect(
            'SELECT id FROM cash_boxes WHERE kind <> \'bank\' ORDER BY id '
            'LIMIT 1')
        .getSingle()).data['id'] as int;
  });

  tearDown(() async {
    await db.close();
  });

  test('ترحيلة v62: الجدول قائم فارغاً — بلا قيود أصلاً', () async {
    expect(DiqqahDatabase.schemaVersionValue, 62); // س458 بعرف س387
    final tables = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name = "
      "'cheques'",
    ).get();
    expect(tables, hasLength(1), reason: 'س458: جدول الترحيلة v62');
    expect(await db.chequesOf(), isEmpty,
        reason: 'س458: السجل يبنى بالتسجيل');
    // السجل متابعة لا دفتر: بلا شيكات لا قيود جديدة أصلاً.
    final moves = await db
        .customSelect('SELECT COUNT(*) AS n FROM moves')
        .getSingle();
    expect(moves.data['n'], 0,
        reason: 'س458: تسجيل الشيك لا يكتب قيداً (D-219: لا حساب جديد)');
  });

  test('التسجيل: وارد على جارٍ بنكي بلقطة اسم الجهة وحدثه يُكتب', () async {
    final id = await db.createCheque(ChequeDraft(
      number: '458100',
      partyNumber: 'س458-ع',
      direction: kChequeReceived,
      cashBoxId: bankBoxId,
      issueDateText: '$year-01-10',
      dueDateText: '$year-02-10',
      amountMinor: 25000000, // ربع مليون ليرة (250,000 × 100)
    ));
    expect(id, isPositive);
    final rows = await db.chequesOf();
    expect(rows, hasLength(1));
    final c = rows.single;
    expect(c.number, '458100');
    expect(c.direction, kChequeReceived);
    expect(c.partyName, 'عميل الشيكات',
        reason: 'س458: اسم الجهة لقطة يوم التسجيل');
    expect(c.boxName, 'جارى المصرف');
    expect(c.status, kChequeStatusPending);
    expect(c.settledDateText, isNull);
    expect(c.dueDateText, '$year-02-10');
    // الحدث الإلحاقي مكتوب بلقطته الخفيفة (لا عملية بلا حدث).
    final events = await db.auditEventsOf();
    final chequeEvents =
        events.where((e) => e.entityType == 'cheque').toList();
    expect(chequeEvents, hasLength(1));
    expect(chequeEvents.single.action, 'created');
    expect(await db.openAuditEventPayload(chequeEvents.single),
        contains('458100'),
        reason: 'س458: حمولة حدث الشيك تُفتح عند المسّ');
    // والصادر كذلك مقبول.
    await db.createCheque(ChequeDraft(
      number: '458200',
      partyNumber: 'س458-ع',
      direction: kChequeIssued,
      cashBoxId: bankBoxId,
      issueDateText: '$year-01-15',
      dueDateText: '$year-03-15',
      amountMinor: 10000000,
    ));
    expect((await db.chequesOf()), hasLength(2));
  });

  test('الرفض الصادق: صندوق نقدي، وجهة غائبة، ومدقق الشيك النقي',
      () async {
    // الصندوق النقدي ليس جارياً بنكياً — الشيك أداة بنك.
    try {
      await db.createCheque(ChequeDraft(
        number: '458300',
        partyNumber: 'س458-ع',
        direction: kChequeReceived,
        cashBoxId: cashBoxId,
        issueDateText: '$year-01-10',
        dueDateText: '$year-02-10',
        amountMinor: 100000,
      ));
      fail('الشيك على صندوق نقدي كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('الحساب الجاري البنكية حصراً'));
    }
    // الجهة الغائبة ترفض باسمها الصادق.
    try {
      await db.createCheque(ChequeDraft(
        number: '458301',
        partyNumber: 'غير-موجودة',
        direction: kChequeReceived,
        cashBoxId: bankBoxId,
        issueDateText: '$year-01-10',
        dueDateText: '$year-02-10',
        amountMinor: 100000,
      ));
      fail('الشيك لجهة غائبة كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('غير موجودة بالأطراف'));
    }
    // الاستحقاق قبل التحرير — المدقق النقي يرفض.
    try {
      await db.createCheque(ChequeDraft(
        number: '458302',
        partyNumber: 'س458-ع',
        direction: kChequeReceived,
        cashBoxId: bankBoxId,
        issueDateText: '$year-03-10',
        dueDateText: '$year-02-10',
        amountMinor: 100000,
      ));
      fail('الاستحقاق قبل التحرير كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('ChequeDatesInvalid'));
    }
    // والمبلغ الصفري كذلك.
    try {
      await db.createCheque(ChequeDraft(
        number: '458303',
        partyNumber: 'س458-ع',
        direction: kChequeReceived,
        cashBoxId: bankBoxId,
        issueDateText: '$year-01-10',
        dueDateText: '$year-02-10',
        amountMinor: 0,
      ));
      fail('المبلغ الصفري كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('ChequeAmountInvalid'));
    }
  });

  test('الحسم: باتجاه واحد بأحداثه — والقراءة الصرفة لا تكتب', () async {
    final id = await db.createCheque(ChequeDraft(
      number: '458400',
      partyNumber: 'س458-ع',
      direction: kChequeReceived,
      cashBoxId: bankBoxId,
      issueDateText: '$year-01-10',
      dueDateText: '$year-02-10',
      amountMinor: 25000000,
    ));
    await db.settleCheque(
        chequeId: id,
        status: kChequeStatusSettled,
        dateText: '$year-02-10');
    final c = (await db.chequesOf()).single;
    expect(c.status, kChequeStatusSettled);
    expect(c.settledDateText, '$year-02-10');
    // الحالة المحسومة لا تعود — انتقال باتجاه واحد.
    try {
      await db.settleCheque(
          chequeId: id,
          status: kChequeStatusReturned,
          dateText: '$year-02-11');
      fail('حسم شيك محسوم كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('ليس قيد الانتظار'));
    }
    // وحدثا الشيك معاً بالسجل الإلحاقي: التسجيل فالتحصيل.
    final events = await db.auditEventsOf();
    final chequeEvents =
        events.where((e) => e.entityType == 'cheque').toList();
    expect(chequeEvents, hasLength(2));
    expect(chequeEvents.map((e) => e.action),
        containsAll(['created', kChequeStatusSettled]));
    // والمرتجع مساره كذلك.
    final id2 = await db.createCheque(ChequeDraft(
      number: '458500',
      partyNumber: 'س458-ع',
      direction: kChequeIssued,
      cashBoxId: bankBoxId,
      issueDateText: '$year-01-05',
      dueDateText: '$year-02-05',
      amountMinor: 5000000,
    ));
    await db.settleCheque(
        chequeId: id2,
        status: kChequeStatusReturned,
        dateText: '$year-02-06');
    expect((await db.chequesOf(status: kChequeStatusReturned)),
        hasLength(1),
        reason: 'س458: فلتر الحالة يقرأ حالته وحدها');
    // القراءة الصرفة لا تكتب فوق السجل الإلحاقي.
    final before = (await db
            .customSelect('SELECT COUNT(*) AS n FROM events')
            .getSingle())
        .data['n'] as int;
    await db.chequesOf();
    await db.chequesOf(status: kChequeStatusPending);
    final after = (await db
            .customSelect('SELECT COUNT(*) AS n FROM events')
            .getSingle())
        .data['n'] as int;
    expect(after, before, reason: 'س458: القراءة لا تكتب شيئاً');
  });
}
