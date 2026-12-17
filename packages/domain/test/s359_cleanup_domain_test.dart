// اختبارات دفعة التنظيف المنخفضة المجالية (س359): ن-61 حارس الأرضية
// بعين السلامة (الفاشلة لا تحرس والسليمة الأقدم أرضية) وترتيب الحذف
// بالفاشلة أولاً — ون-62 رجوع الساعة استحقاقٌ لا توقف (القادمةُ من
// آخر نجاح دليل رجوع فنسخة اللحاق تحمي والخريطة تتبع الساعة هابطاً)
// — وIM-2 سقف المصغّر محروساً بسلّم الأصل نفسه لا افتراضاً صامتاً.
import 'package:test/test.dart';

import 'package:image/image.dart' as img;
import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  BackupCatalogEntry entry(
    String name,
    BackupScheduleKind kind,
    DateTime at, {
    BackupVerifyState verify = BackupVerifyState.full,
    int size = 1000,
  }) =>
      BackupCatalogEntry(
        fileName: name,
        kind: kind,
        atUtc: at,
        sizeBytes: size,
        sha256Hex: 'x',
        schemaVersion: 49,
        appVersion: '0.317.0+118',
        deviceTag: 'test',
        includesImages: false,
        verifyState: verify,
        folderId: 'backups',
      );

  group('ن-61 — الأرضية بعين السلامة (لا يُحذف السليم وتُبقى الفاسدة)', () {
    final d = DateTime.utc(2026, 12, 15);
    final k = BackupScheduleKind.daily;

    test('الأحدث فاشلة والسليمة تحتها: كلتاهما أرضية فلا حذف بحق', () {
      final entries = [
        entry('bad.dqk', k, d.add(const Duration(hours: 2)),
            verify: BackupVerifyState.failed),
        entry('good.dqk', k, d.add(const Duration(hours: 1))),
      ];
      final floor = protectedFloorFileNames(entries);
      expect(floor, containsAll(['bad.dqk', 'good.dqk']));
      expect(planCapTrim(
          usageBytes: 5000, capBytes: 100, incomingBytes: 0, entries: entries),
        isEmpty,
        reason: 'ما دامت السليمة الوحيدة تحت فاشلة أحدث فكلاهما أرضية');
    });

    test('الحذف بالفاشلة أولاً ثم بالأقدم — والسليمة الأخيرة حظاً', () {
      final entries = [
        entry('newest.dqk', k, d.add(const Duration(hours: 3))),
        entry('failed-mid.dqk', k, d.add(const Duration(hours: 2)),
            verify: BackupVerifyState.failed),
        entry('failed-old.dqk', k, d.add(const Duration(hours: 1)),
            verify: BackupVerifyState.failed),
        entry('good-oldest.dqk', k, d),
      ];
      final plan = planCapTrim(
          usageBytes: 9000, capBytes: 100, incomingBytes: 0, entries: entries);
      // الفاشلتان أولاً (الأقدم فاشلة قبل أحدث فاشلة) ثم السليمة
      // الأقدم — فحذف الفاشلة يفرج السقف بلا خسارة أبداً.
      expect(plan.map((e) => e.fileName).toList(),
          ['failed-old.dqk', 'failed-mid.dqk', 'good-oldest.dqk']);
      expect(plan.map((e) => e.fileName).toList(), isNot(contains('newest.dqk')));
    });

    test('التنظيف الذكي بعينه: الفاشلة تقترح أولاً تحت العتبة', () {
      final entries = [
        entry('newest.dqk', k, d.add(const Duration(hours: 2))),
        entry('failed.dqk', k, d.add(const Duration(hours: 1)),
            verify: BackupVerifyState.failed, size: 900),
        entry('good.dqk', k, d, size: 100),
      ];
      // العتبة 1600 (80% من 2000): الفاشلة (900) تُقترح أولاً فتخمد
      // تحتها فلا اقتراح على السليمة الأقدم بعدها.
      final plan = planSmartCleanup(
          entries: entries, usageBytes: 2400, capBytes: 2000);
      expect(plan.map((e) => e.fileName).toList(), ['failed.dqk']);
    });

    test('كل السليمة بلا فاشلة: عين سلوك الأرضية القائم حرفاً', () {
      final entries = [
        entry('newest.dqk', k, d.add(const Duration(hours: 2))),
        entry('older.dqk', k, d.add(const Duration(hours: 1))),
        entry('oldest.dqk', k, d),
      ];
      final plan = planCapTrim(
          usageBytes: 9000, capBytes: 100, incomingBytes: 0, entries: entries);
      expect(plan.map((e) => e.fileName).toList(),
          ['oldest.dqk', 'older.dqk']);
    });
  });

  group('ن-62 — رجوع الساعة استحقاقٌ لا توقف (خطر الانقطاع)', () {
    // الواقع قبل الرجوع: يوم 15 الساعة 10:00 زولي — نجاح اليوم قائم.
    final realNow = DateTime.utc(2026, 12, 15, 10, 0);
    final rolledBack = DateTime.utc(2026, 12, 14, 10, 5);

    test('قبل الرجوع: لا استحقاق — عين الحدود الهادئة القائمة', () {
      final due = dueAutoKinds(
        nowUtc: realNow,
        nowLocal: DateTime(2026, 12, 15, 12, 0),
        lastSuccess: {
          BackupScheduleKind.hourly:
              realNow.subtract(const Duration(minutes: 20)),
          BackupScheduleKind.daily: DateTime.utc(2026, 12, 15, 8),
          BackupScheduleKind.weekly: DateTime.utc(2026, 12, 13, 8),
          BackupScheduleKind.monthly: DateTime.utc(2026, 12, 1, 8),
        },
      );
      expect(due, isEmpty);
    });

    test('بعد الرجوع يوماً: الدورات كلها مستحقة فلا انقطاع حماية', () {
      final due = dueAutoKinds(
        nowUtc: rolledBack,
        nowLocal: DateTime(2026, 12, 14, 12, 5),
        lastSuccess: {
          BackupScheduleKind.hourly: realNow.subtract(
              const Duration(minutes: 20)), // 10 دقائق «قادمة» بعد الرجوع
          BackupScheduleKind.daily: DateTime.utc(2026, 12, 15, 8), // قادمة
          BackupScheduleKind.weekly: DateTime.utc(2026, 12, 13, 8), // ماضية
          BackupScheduleKind.monthly: DateTime.utc(2026, 12, 1, 8), // ماضية
        },
      );
      // الساعية: فرقها سالب بعد الرجوع — فالقادمة استحقاق (كانت تتوقف).
      expect(due, contains(BackupScheduleKind.hourly));
      // اليومية «قادمة»: الحدود المحلية خلف المخزن — استحقاق.
      expect(due, contains(BackupScheduleKind.daily));
      // الأسبوعية والشهرية: نسختا أسبوعه وشهره الحاليين قائمتان قبل
      // الرجوع (13 الشهر الحالي و1 الشهر) فلا استحقاق لهما — عين
      // سياسة «نسخة واحدة لكل دورة» (تكليف §8-1).
      expect(due, isNot(contains(BackupScheduleKind.weekly)));
      expect(due, isNot(contains(BackupScheduleKind.monthly)));
    });

    test('خريطة النجاح تتبع الساعة هابطاً بعد اللحاق فلا نبض كل دقيقة',
        () {
      final catalog = BackupCatalog()
        ..recordSuccess(
            BackupScheduleKind.daily, DateTime.utc(2026, 12, 15, 8));
      // نسخة اللحاق بعد الرجوع — «الآن» أقدم من المخزنة فتتبعها.
      catalog.recordSuccess(BackupScheduleKind.daily,
          DateTime.utc(2026, 12, 14, 10, 10),
          nowUtc: DateTime.utc(2026, 12, 14, 10, 10));
      expect(catalog.lastSuccess[BackupScheduleKind.daily],
          DateTime.utc(2026, 12, 14, 10, 10));
      // فلا استحقاق بعدها — الحدود المحلية ليوم الرجوع قد لبثت حديثاً.
      final due = dueAutoKinds(
        nowUtc: DateTime.utc(2026, 12, 14, 10, 12),
        nowLocal: DateTime(2026, 12, 14, 12, 12),
        lastSuccess: catalog.lastSuccess,
      );
      expect(due, isNot(contains(BackupScheduleKind.daily)),
          reason: 'نسخة اللحاق اليومية تهدئ الحد فلا نبض كل دقيقة');
    });

    test('حارس الرتابة القائم بحرفه بلا رجوع (تكليف §8-2)', () {
      final catalog = BackupCatalog()
        ..recordSuccess(
            BackupScheduleKind.hourly, DateTime.utc(2026, 12, 15, 9))
        // بلا «الآن»: لا تتبع هابطاً أبداً — عين الحارس القائم.
        ..recordSuccess(
            BackupScheduleKind.hourly, DateTime.utc(2026, 12, 15, 8));
      expect(catalog.lastSuccess[BackupScheduleKind.hourly],
          DateTime.utc(2026, 12, 15, 9));
    });
  });

  group('IM-2 — سقف المصغّر محروسٌ بسلّم لا افتراض صامت', () {
    test('الضجيج العنيد: المصغّر لا يتجاوز سقفه المعلن', () {
      // ضجيج عشوائي كثيف 512×512 — الأسوأ واقعياً للضغط.
      final noise = _noiseSquare512();
      final result = ingestItemImage(noise);
      expect(result.thumbBytes, lessThanOrEqualTo(kItemImageMaxBytes),
          reason: 'ادعاء «مضمون البنية» صار محروساً بسلّم (IM-2)');
      expect(result.thumbQuality, kItemImageThumbQuality,
          reason: 'سلّم المصغّر لا ينزل ما دام تحت السقف');
    });

    test('صورة هادئة: المصغّر بعينه صغيراً وجودته عين الابتدائية', () {
      final flat = _flatSquare512();
      final result = ingestItemImage(flat);
      expect(result.thumbBytes,
          lessThan(15 * 1024)); // اللون الواحد يضغط بضعة بايتات
      expect(result.thumbQuality, kItemImageThumbQuality);
    });
  });

  group('ن-59 — محرك الصور بعزل خلفي (بنمط hashInBackground س219)', () {
    test('الفحص المعزول يعيد الأبعاد والترحيل المعزول يعيد الملفين',
        () async {
      final noise = _noiseSquare512();
      final size = await inspectItemImageInBackground(noise);
      expect(size.width, 512);
      expect(size.height, 512);
      final result = await ingestItemImageInBackground(noise);
      expect(result.originalBytes, greaterThan(0));
      expect(result.thumbBytes, greaterThan(0));
      // والنتائج قابلة للإرسال عائدةً بلا استثناء (عقد س219).
      expect(result.thumbQuality, kItemImageThumbQuality);
    });

    test('الصورة الفاسدة المعزولة ترفض بلسان المحرك نفسه', () async {
      try {
        await ingestItemImageInBackground([1, 2, 3]);
        fail('كان يجب أن يُرفض الملف الفاسد من العزل');
      } catch (e) {
        expect(e, isA<ItemImageException>());
      }
    });
  });
}

/// ضجيج عشوائي 512×512 PNG خام — أسوأ حالة ضغط واقعية.
List<int> _noiseSquare512() {
  final image = img.Image(width: 512, height: 512);
  var seed = 987654321;
  int rnd() {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    return seed;
  }
  for (var y = 0; y < 512; y++) {
    for (var x = 0; x < 512; x++) {
      image.setPixelRgba(x, y, rnd() & 0xff, rnd() & 0xff, rnd() & 0xff, 255);
    }
  }
  return img.encodePng(image);
}

/// لوح واحد هادئ 512×512.
List<int> _flatSquare512() {
  final image = img.Image(width: 512, height: 512);
  img.fill(image, color: img.ColorRgb8(200, 210, 220));
  return img.encodePng(image);
}
