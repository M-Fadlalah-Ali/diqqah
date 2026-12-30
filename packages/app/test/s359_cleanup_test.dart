import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// اختبارات س359 الواجهية (دفعة التنظيف المنخفضة): ن-59 — الحرس
/// البنيوي بنمط س219: شاشة الصنف لا تستدعي محرك الصور متزامناً على
/// خيط الواجهة أبداً (صورة الكاميرا العملاقة فكُّها ثوانٍ على أضعف
/// جهاز — فالاستدعاء المتزامن تجميد) — الاستدعاء كله بنافذتَي العزل
/// الخلفيّتين بالمجال (بنمط hashInBackground حرفاً).
/// س430 (الخطوة 8-ب/4): مكتبات الواجهة الكبيرة قُسِّمت أجزاءً (part)
/// فالحارس يقرأ الملف الرئيسي مع كل أجزائه — يكتشف التوجيهات من نصه
/// نفسه (قراءة تلقائية: لا قائمة يدوية يفلت منها جزء جديد).
String _libWithParts(String repoRoot, String f) {
  final main = File('$repoRoot/packages/app/lib/$f').readAsStringSync();
  final parts = RegExp(r"^part '([^']+)';$", multiLine: true)
      .allMatches(main)
      .map((m) => File('$repoRoot/packages/app/lib/${m.group(1)}')
          .readAsStringSync())
      .join('\n');
  return parts.isEmpty ? main : '$main\n$parts';
}

void main() {
  test('ن-59 (س359): الحرس البنيوي — شاشة الصنف بعزل محرك الصور حصراً',
      () {
    // جذر المستودع بالنمط الموثق بس219 (صعود حتى worklog.md).
    var dir = Directory.current;
    for (var i = 0; i < 4; i++) {
      if (File('${dir.path}/worklog.md').existsSync()) break;
      dir = dir.parent;
    }
    final src = _libWithParts(dir.path, 'items_screen.dart');
    // الاستدعاءات كلها بنافذتَي العزل الخلفيّتين (المساعدتان بالمجال).
    expect(src.contains('inspectItemImageInBackground('), isTrue,
        reason: 'الفحص بنافذة العزل — عقد ن-59');
    expect(src.contains('ingestItemImageInBackground('), isTrue,
        reason: 'الترحيل بنافذة العزل — عقد ن-59');
    // ولا نداء متزامناً للمحرك على خيط الواجهة إطلاقاً (درس س219:
    // 6,000.00 تكراراً بالتجزئة كانت تجمّد — وفك 50 ميغابكسل أثقل).
    expect(RegExp(r'inspectItemImage\(').hasMatch(src), isFalse,
        reason: 'لا فحص متزامناً على خيط الواجهة — ن-59');
    expect(RegExp(r'ingestItemImage\(').hasMatch(src), isFalse,
        reason: 'لا ترحيل متزامناً على خيط الواجهة — ن-59');
  });
}
