// س239 (د-2 — D-242/2): اختبار التقويم بلغة العرض — أسماء الأشهر
// وأول الأسبوع يُحسمان بلغة العرض الفعالة: بالعربية خيارا المستخدم
// كما هما (اختبارات س233 القائمة)، وبالإنجليزية الأسماء القياسية
// وعرف الأسبوع الإنجليزي (الأحد) مهما كان الخيار — ثم يُعاد الجذر
// عربياً فلا يتأثر ما بعده.
import 'package:flutter_test/flutter_test.dart';
import 'package:diqqah_app/l10n/app_strings.dart' show S;
import 'package:diqqah_app/calendar_prefs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('س239: بالإنجليزية أسماء الأشهر القياسية مهما كان الخيار', () {
    S.setLanguage('en');
    addTearDown(() => S.setLanguage('ar'));
    expect(diqqahMonthName(1, names: DiqqahMonthNames.shami), 'January');
    expect(diqqahMonthName(11, names: DiqqahMonthNames.international),
        'November');
    expect(diqqahMonthName(1), 'January');
  });

  test('س239: بالإنجليزية أول الأسبوع الأحد مهما كان الخيار', () {
    S.setLanguage('en');
    addTearDown(() => S.setLanguage('ar'));
    expect(diqqahWeekStartIndex(DiqqahWeekStart.saturday), 0);
    expect(diqqahWeekStartIndex(DiqqahWeekStart.monday), 0);
    expect(diqqahWeekStartIndex(null), 0);
  });

  test('س239: بالعربية خيارا المستخدم كما هما — لم يتغير شيء', () {
    S.setLanguage('ar');
    expect(diqqahMonthName(1, names: DiqqahMonthNames.shami), 'كانون الثاني');
    expect(diqqahWeekStartIndex(DiqqahWeekStart.saturday), 6);
  });

  test('س239: التاريخ الطويل يتبع اللغة بأسمائها', () {
    S.setLanguage('en');
    addTearDown(() => S.setLanguage('ar'));
    expect(formatDiqqahLongDate(DateTime(2026, 11, 28), names: DiqqahMonthNames.shami),
        '28 November 2026');
    S.setLanguage('ar');
    expect(formatDiqqahLongDate(DateTime(2026, 11, 28), names: DiqqahMonthNames.shami),
        '28 تشرين الثاني 2026');
  });
}
