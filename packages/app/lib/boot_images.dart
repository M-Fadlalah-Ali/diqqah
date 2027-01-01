/// س490 (MN-1 — الأداء والتجربة من مراجعة 0.311): صور الافتتاح خارج
/// المسار الحرج.
///
/// كان مفتاح الصور ومسح مجلدها كلاهما يُنتظران قبل ظهور أي شاشة، وفشل
/// المفتاح يسقط الافتتاح كله إلى شاشة الخطأ رغم أن الصور ميزة
/// ثانوية. العقد الجديد: المفتاح يُقرأ في مكانه (قراءة خزنة واحدة
/// سريعة) لكنه لا يحبس الباب — فشله يعيد null ويُسجل بصوته
/// (DQ-1139 عند المستدعي) فيكمل الافتتاح بلا صور لهذه الجلسة؛ ومسح
/// الترحيل (مسح المجلد كله — ثقيل مع آلاف الصور) صار خلف أول إطار
/// لا قبله، وكل إقلاع يعيده شبكةَ أمان لمن يلقي صوراً خاماً يدوياً
/// (الملف النص الصريح يبقى مقروءاً بالعرض وجمع النسخ حتى يُرحَّل —
/// عقد الجدار الثاني القائم)، وفشله المسجل بعينه DQ-1124.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:diqqah_storage/diqqah_storage.dart'
    show ImageFileCipher;

/// تهيئة صور الافتتاح — المفتاح بأقصى جهد، والمسح خلف أول إطار.
/// التبعيات كلها محقونة فالمنطق مختبر بالوحدات النقية (الإنتاج يمرر
/// قنواته الحقيقية: خزنة الجهاز وإطار الافتتاح ومسح المجلد).
class BootImages {
  /// قراءة المفتاح بأقصى جهد — الفشل (أو null) يعيد null ولا يرمي
  /// أبداً؛ [onKeyFailure] يُستدعى بصوت الخطأ ليسجله المستدعي
  /// بDQ-1139 (الصور لا تحبس الباب).
  static Future<ImageFileCipher?> loadCipher(
    Future<Uint8List?> Function() loadKey, {
    Future<void> Function(Object error)? onKeyFailure,
  }) async {
    try {
      final key = await loadKey();
      if (key == null) return null;
      return ImageFileCipher(key);
    } catch (e) {
      if (onKeyFailure != null) await onKeyFailure(e);
      return null;
    }
  }

  /// جدولة مسح الترحيل خلف أول إطار — [afterFrame] يُنتظر أولاً (الإنتاج:
  /// endOfFrame) ثم [scan] يُنفذ؛ إخفاقه بلا رمي (المحاولة القادمة عند
  /// الافتتاح التالي) وعدّ الفاشل يمر إلى [onMigrationFailures] ليسجله
  /// المستدعي بDQ-1124 كعرفه القائم.
  static void scheduleMigration({
    required Future<void> Function() afterFrame,
    required Future<(int, int)> Function() scan,
    Future<void> Function(int migrated, int failed)? onMigrationFailures,
  }) {
    unawaited(() async {
      await afterFrame();
      try {
        final (migrated, failed) = await scan();
        if (failed > 0 && onMigrationFailures != null) {
          await onMigrationFailures(migrated, failed);
        }
      } catch (_) {
        // مسحٌ فاشل كلياً — الأصل كما هو حرفاً والمحاولة تعود عند
        // الافتتاح التالي؛ لا صمت إن فشل، فعدّاد الفاشل أعلاه يغطي
        // الشطر الجزئي والكلي يُرى بأثره على المجلد عند الفحص.
      }
    }());
  }
}
