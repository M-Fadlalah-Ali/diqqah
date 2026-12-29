import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س444 (استيراد أسعار العملات من CSV — تحسين معتمد):
/// التحليل بعموديه ولسان الإنسان، والمرفوضات مسماة بالصف وسببه،
/// وتكرار اليوم في الملف مرفوض.
void main() {
  test('صفوف سليمة بلسان الإنسان (15000 و15000.5) — بلا فواصل ألوف',
      () {
    final p = parseExchangeRatesCsv('2026-03-01,15000\n'
        '2026-03-02,15000.5\n');
    expect(p.rejects, isEmpty);
    expect(p.rows, hasLength(2));
    expect(p.rows[0].rateToBase, 15000 * fxRateScale);
    expect(p.rows[1].rateToBase, 15000500000); // 15000.5 ×10⁶
  });

  test('المرفوضات مسماة بالصف والسبب: العنوان والأعمدة والتاريخ والسعر',
      () {
    final p = parseExchangeRatesCsv('التاريخ,السعر\n'
        '2026-03-01\n'
        'ليس-تاريخاً,15000\n'
        '2026-03-01,abc\n'
        '2026-03-01,-5\n'
        '2026-03-01,15,000\n');
    expect(p.rows, isEmpty);
    expect(p.rejects, hasLength(6));
    expect(p.rejects[0].rowNumber, 1);
    expect(p.rejects[0].reason, contains('التاريخ «التاريخ» ليس بصيغة'));
    expect(p.rejects[1].reason, contains('عمودان يتطلبان'));
    expect(p.rejects[2].reason, contains('ليس بصيغة YYYY-MM-DD'));
    expect(p.rejects[3].reason, contains('ليس رقماً موجباً'));
    expect(p.rejects[4].reason, contains('ليس رقماً موجباً'));
    expect(p.rejects[5].reason, contains('عمودان يتطلبان'),
        reason: 'فواصل الألوف تشطر الصف ثلاثة أعمدة فيرفض بعددها');
  });

  test('تكرار اليوم في الملف مرفوج صادقاً', () {
    final p = parseExchangeRatesCsv('2026-03-01,15000\n2026-03-01,15100\n');
    expect(p.rows, hasLength(1));
    expect(p.rejects, hasLength(1));
    expect(p.rejects.single.reason, contains('مكرر في الملف'));
  });

  test('الفراغ يُتجاوز والسطور الناقصة تُعد بترتيبها', () {
    final p = parseExchangeRatesCsv('\n2026-03-01,15000\n\n');
    expect(p.rows, hasLength(1));
    expect(p.rejects, isEmpty);
    expect(p.rows.single.date, '2026-03-01');
  });

  test('BOM أول الملف يُتجاوز لا يفسد أول تاريخ (F-166)', () {
    final p = parseExchangeRatesCsv('\uFEFF2026-03-01,15000\n2026-03-02,15100\n');
    expect(p.rejects, isEmpty);
    expect(p.rows, hasLength(2));
    expect(p.rows.first.date, '2026-03-01');
  });

  test('الفاصل المنقوطة العربية يعمل كخيار', () {
    final p = parseExchangeRatesCsv('2026-03-01؛15000', separator: '؛');
    expect(p.rejects, isEmpty);
    expect(p.rows.single.rateToBase, 15000 * fxRateScale);
  });
}
