import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س444 (استيراد أسعار العملات من CSV — التخزين): الصف كله
/// أو لا شيء — اليوم المسجل سلفاً مرفوض صادقاً (لا تعديل لسعر محفوظ
/// F-121) ويرجع بلا كتابة، والسليم يدخل كله — وبحراسة التسجيل اليدوي
/// ذاتها (المستقبلي وحارس الخانة CU-3) فلا مسار موازٍ أضعف من اليد.
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> usdId() async => (await db.customSelect(
        "SELECT id FROM currencies WHERE code = 'USD'",
      ).getSingle()).data['id'] as int;

  Future<int> countRates() async => (await db.customSelect(
        'SELECT COUNT(*) AS n FROM exchange_rate',
      ).getSingle()).data['n'] as int;

  test('السليم يدخل كله — بالتواريخ والأسعار المكبَّرة حرفاً', () async {
    final cid = await usdId();
    final n = await db.importExchangeRates(
      currencyId: cid,
      rows: const [
        ExchangeRateCsvRow(date: '2026-03-01', rateToBase: 15000000000),
        ExchangeRateCsvRow(date: '2026-03-02', rateToBase: 15005000000),
      ],
    );
    expect(n, 2);
    expect(await countRates(), 2);
    final first = (await db.customSelect(
      'SELECT rate_to_base FROM exchange_rate WHERE date = ?',
      variables: [Variable.withString('2026-03-01')],
    ).getSingle()).data['rate_to_base'] as int;
    expect(first, 15000000000);
  });

  test('اليوم المسجل سلفاً مرفوض صادقاً — والصف كله أو لا شيء', () async {
    final cid = await usdId();
    await db.importExchangeRates(
      currencyId: cid,
      rows: const [ExchangeRateCsvRow(date: '2026-03-01', rateToBase: 15000000000)],
    );
    try {
      await db.importExchangeRates(
        currencyId: cid,
        rows: const [
          ExchangeRateCsvRow(date: '2026-03-02', rateToBase: 16000000000),
          ExchangeRateCsvRow(date: '2026-03-01', rateToBase: 17000000000),
        ],
      );
      fail('اليوم المكرر كان سيقبل');
    } on ExchangeRatesImportException catch (e) {
      expect(e.rejects, hasLength(1));
      expect(e.rejects.single.rowNumber, 2);
      expect(e.rejects.single.reason, contains('لا تعديل لسعر محفوظ'));
    }
    // ذرّية: لا شيء دخل — العداد ما زال واحداً واليوم الجديد لم يدخل.
    expect(await countRates(), 1);
    final hasNewDay = (await db.customSelect(
      'SELECT COUNT(*) AS n FROM exchange_rate WHERE date = ?',
      variables: [Variable.withString('2026-03-02')],
    ).getSingle()).data['n'] as int;
    expect(hasNewDay, 0);
  });

  test('حراسة التسجيل اليدوي ذاتها: المستقبلي مرفوض مسمّى', () async {
    final cid = await usdId();
    final today = DateTime.now();
    final future = today.add(const Duration(days: 3));
    final futureIso =
        '${future.year}-${future.month.toString().padLeft(2, '0')}-'
        '${future.day.toString().padLeft(2, '0')}';
    try {
      await db.importExchangeRates(
        currencyId: cid,
        rows: [ExchangeRateCsvRow(date: futureIso, rateToBase: 15000000000)],
      );
      fail('المستقبلي كان سيقبل');
    } on ExchangeRatesImportException catch (e) {
      expect(e.rejects.single.reason, contains('مستقبلي'));
    }
    expect(await countRates(), 0, reason: 'المستقبلي لا يدخل الدفتر');
  });

  test('حارس الخانة CU-3: الانزياح بعشرة أضعاف مرفوض — والمعقول يدخل',
      () async {
    final cid = await usdId();
    await db.importExchangeRates(
      currencyId: cid,
      rows: const [ExchangeRateCsvRow(date: '2026-03-01', rateToBase: 15000000000)],
    );
    try {
      await db.importExchangeRates(
        currencyId: cid,
        rows: const [
          ExchangeRateCsvRow(date: '2026-03-02', rateToBase: 16000000000),
          // 150000 بدل 15000 — خطأ خانة عين CU-3.
          ExchangeRateCsvRow(date: '2026-03-03', rateToBase: 150000000000),
        ],
      );
      fail('الانزياح بعشرة أضعاف كان سيقبل');
    } on ExchangeRatesImportException catch (e) {
      expect(e.rejects, hasLength(1));
      expect(e.rejects.single.rowNumber, 2);
      expect(e.rejects.single.reason, contains('بعشرة أضعاف'));
      expect(e.rejects.single.reason, contains('15000'),
          reason: 'اللسان بالمقروء لا المكبَّر');
    }
    // ذرّية: اليوم المعقول لم يدخل مع رفض شريكه.
    expect(await countRates(), 1);
  });
}
