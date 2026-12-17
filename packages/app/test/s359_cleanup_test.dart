import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// اختبارات س359 الواجهية (دفعة التنظيف المنخفضة): ن-59 — الحرس
/// البنيوي بنمط س219: شاشة الصنف لا تستدعي محرك الصور متزامناً على
/// خيط الواجهة أبداً (صورة الكاميرا العملاقة فكُّها ثوانٍ على أضعف
/// جهاز — فالاستدعاء المتزامن تجميد) — الاستدعاء كله بنافذتَي العزل
/// الخلفيّتين بالمجال (بنمط hashInBackground حرفاً).
void main() {
  test('ن-59 (س359): الحرس البنيوي — شاشة الصنف بعزل محرك الصور حصراً',
      () {
    // جذر المستودع بالنمط الموثق بس219 (صعود حتى worklog.md).
    var dir = Directory.current;
    for (var i = 0; i < 4; i++) {
      if (File('${dir.path}/worklog.md').existsSync()) break;
      dir = dir.parent;
    }
    final src = File(
            '${dir.path}/packages/app/lib/items_screen.dart')
        .readAsStringSync();
    // الاستدعاءات كلها بنافذتَي العزل الخلفيّتين (المساعدتان بالمجال).
    expect(src.contains('inspectItemImageInBackground('), isTrue,
        reason: 'الفحص بنافذة العزل — عقد ن-59');
    expect(src.contains('ingestItemImageInBackground('), isTrue,
        reason: 'الترحيل بنافذة العزل — عقد ن-59');
    // ولا نداء متزامناً للمحرك على خيط الواجهة إطلاقاً (درس س219:
    // 600,000 تكراراً بالتجزئة كانت تجمّد — وفك 50 ميغابكسل أثقل).
    expect(RegExp(r'inspectItemImage\(').hasMatch(src), isFalse,
        reason: 'لا فحص متزامناً على خيط الواجهة — ن-59');
    expect(RegExp(r'ingestItemImage\(').hasMatch(src), isFalse,
        reason: 'لا ترحيل متزامناً على خيط الواجهة — ن-59');
  });
}
