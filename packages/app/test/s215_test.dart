// اختبارات س215 — الواجهة: الإصدار الموحد وحارسه البايتي ⑤ (والتثبيت
// الصلب انتقل إليه من s213 بنمط انتقاله الموثق)، مع البند 7 المعماري
// المعتمد «نواة واحدة قشرة لكل منصة» من جهة القشرة (اعتماد النواة
// الحزمتين والمدخل الواحد — والنقيّة البنيوية للنواة محكومة بأخيها
// core_shell_boundary_test بحزمة التخزين).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/backup_center.dart' show kAppVersion;
import 'package:diqqah_app/settings_screen.dart' show diqqahVersionLine;

void main() {
  test('س215 (القيمة انتقلت بس232): الترميم الموحد 0.314.0+114 — pubspec '
      'وكتالوج الإصدار معاً حرفاً (حارس ⑤ — والتثبيت الصلب انتقل إليه '
      'من s213 بنمط انتقاله الموثق، و0.296 حصاد نقاش العرض الأول بس242 '
      'ثم 0.297 المحرك الثانية بس244 ثم 0.298 تجربة المالك بس245 '
      'ثم 0.299 وحدة العروض بس246 ثم 0.300 إزالة الاسترشاد بس247 '
      'ثم 0.301 قاعدة حواف 12 بس248 ثم 0.302 ورقة الإنشاء سطور '
      'بس249 ثم 0.303 الأيقونات بالشريط العلوي والصبّ بلا كمية '
      'افتراضية بس250 ثم 0.304 أجوبة المراجعة الرابعة: الكمية بلسان '
      'السعر وحماية الفقدان بس251 ثم 0.305 موجة توحيد البحث والاختيار '
      'بس272 ثم 0.306 إصلاحات الواجهة بس273 ثم 0.307 تنفيذ المتفق '
      'عليه من جلسة النقاش الخماسية بس274 ثم 0.308 أجوبة تجربة 0.307 '
      'بس275 ثم 0.309 أربعة الأرقام وزرا الخصم بس276 ثم 0.310 '
      'الكشف الصلب الصاعد بس277 ثم 0.311 موجة الميزات الست بعد '
      'التقسيم بس306 ثم 0.312 طابور ما بعد الهوية بأمره الصريح '
      '«وابن 0.312 بعدها مباشرة» بس314 ثم 0.313 ذيل الطابور د6..د8 '
      'بس319 ثم 0.314 تصحيحات المراجعة الموحدة وشل العمودين '
      'وموجة م7 قبل المزامنة كاملة بس335 بأمره «بعد الانتهاء ابن '
      'النسخة 0.314» بعرف س231)',
      () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final line = pubspec
        .split('\n')
        .firstWhere((l) => l.startsWith('version:'));
    expect(line, 'version: 0.314.0+114');
    expect(kAppVersion, '0.314.0+114');
  });

  test('س215: سطر العرض بالبادئة المُشعرة — بنمط نسخ الإصدار الموثقة '
      '(بايتات المرجع كما هي والتحول أرقام الإصدار حصراً بس216)',
      () {
    expect(diqqahVersionLine('0.280', ''), 'دِقَّة v.0.280');
    expect(diqqahVersionLine('0.280', '80'), 'دِقَّة v.0.280',
        reason: 'لاحقة البناء لا تُعرض — versionCode لا نصاً');
  });

  test('البند 7: القشرة تعتمد النواة الحزمتين بعقد path — لا نسخ '
      'منبع', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('diqqah_domain:'), isTrue);
    expect(pubspec.contains('diqqah_storage:'), isTrue);
  });

  test('البند 7: المدخل الواحد runApp بلا مداخل منصات متفرعة', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('runApp('), isTrue);
    final stray = Directory('lib')
        .listSync()
        .whereType<File>()
        .where((f) =>
            f.path.endsWith('.dart') &&
            f.uri.pathSegments.last.startsWith('main_'))
        .toList();
    expect(stray, isEmpty);
  });
}
