/// اختبارات س493 (SG-7 — علاج مراجعة 0.311): مدة الخمول النافذة ترد
/// الافتراضي 10 لكل قيمة فاسدة أو خارج المستويات المغلقة — فلا قفل
/// فوري بقيمة صفرية ولا تعطيل بقيمة عملاقة، والمستوى المعتمد وحده
/// يمر كما هو. (الشطر الثاني من البند — تسرّب مؤقت الحارس بنسيان
/// stop() — يمسكه فاحص المؤقتات في إطار الاختبار ذاته بِردّه أحمر
/// كما وقع بس491، فلا حاجة لاختبار يكرره.)
library;

import 'package:test/test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  test('س493/SG-7: القيمة الفاسدة وخارج المستويات تعود الافتراضي 10 — '
      'والمعتمدة وحدها تمر', () async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    // البداية بلا قيمة — الافتراضي الموثق (حسم F-147).
    expect(await db.sessionIdleMinutes(),
        DiqqahDatabase.sessionIdleMinutesDefault);

    // القيم الرافضة: صفر (قفل فوري مزعج)، غير المستويات، سالب،
    // عملاق، ونص فاسد — كلها الافتراضي 10 لا قيمة خبيثة تنفذ.
    for (final bad in ['0', '2', '7', '60', '-5', 'abc', '']) {
      await db.upsertMetaValue(
          DiqqahDatabase.sessionIdleMinutesMetaKey, bad);
      expect(await db.sessionIdleMinutes(), 10,
          reason: 'القيمة «$bad» خارج المستويات المغلقة 1/5/10/15/30 — '
              'لا بد أن تعود الافتراضي 10');
    }

    // والمستوى المعتمد يمر كما هو — لا تحفّظ زائد فوق الموثق.
    for (final good in DiqqahDatabase.sessionIdleMinuteChoices) {
      await db.upsertMetaValue(
          DiqqahDatabase.sessionIdleMinutesMetaKey, '$good');
      expect(await db.sessionIdleMinutes(), good,
          reason: 'المستوى المعتمد $good يمر كما هو');
    }
  });
}
