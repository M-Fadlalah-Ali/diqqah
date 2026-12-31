import 'package:diqqah_storage/diqqah_storage.dart';

/// س484 (درس انقلاب السنة 2026→2027): سنة ثابتة بفتراتها المفتوحة
/// تُضاف بجوار سنة الساعة — لاختبارات التواريخ والأرقام الثابتة
/// (2026-xx-xx و26000001) التي كانت تكتب على سنة البذر الافتراضية
/// ظانةً إياها أبدية فانقلبت مع الساعة.
///
/// لا تحذف شيئاً: سنة الساعة (بذر التأسيس) تبقى سليمة لمن يعمل
/// «باليوم» — هذه إضافة حصراً، فتصلح لمن يحتاج السنتين معاً.
///
/// عرف س232 (بلا استيراد drift هنا): القيم بcustomSelect/Statement.
Future<void> ensureFrozenYear(DiqqahDatabase db, {int year = 2026}) async {
  final n = (await db.customSelect(
          "SELECT COUNT(*) AS n FROM fiscal_years WHERE name = '$year'")
      .getSingle()).data['n'] as int;
  if (n > 0) return;
  await db.customStatement(
      "INSERT INTO fiscal_years (name, start_date_text, end_date_text, "
      "state, uuid, created_at, updated_at) VALUES "
      "('$year', '$year-01-01', '$year-12-31', 'open', 'fy-t-$year', 0, 0)");
  final id = (await db.customSelect(
          "SELECT id FROM fiscal_years WHERE name = '$year'")
      .getSingle()).data['id'] as int;
  const monthEnds = [
    '01-31', '02-28', '03-31', '04-30', '05-31', '06-30',
    '07-31', '08-31', '09-30', '10-31', '11-30', '12-31',
  ];
  for (var m = 0; m < 12; m++) {
    final mm = (m + 1).toString().padLeft(2, '0');
    await db.customStatement(
        "INSERT INTO periods (fiscal_year_id, start_date_text, end_date_text, "
        "state, uuid, created_at, updated_at) VALUES "
        "($id, '$year-$mm-01', '$year-${monthEnds[m]}', 'open', 'p-t-$year-$mm', 0, 0)");
  }
}
