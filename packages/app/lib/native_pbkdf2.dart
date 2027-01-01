import 'dart:async' show TimeoutException;
import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

import 'l10n/app_strings.dart';

/// س221 (تنفيذ المؤجل س219 «تسريع التجزئة بتنفيذ أصلي — قناة منصة أو
/// حزمة بتسريع أصلي» بأمر المالك «ابدأ بتنفيذ الدفعات الخمسة بالتسلسل
/// الذي عرضته»): محرك التجزئة الأصيل بقناة منصة حصراً على أندرويد
/// (PBKDF2-HMAC-SHA256 بمنفذ متسلسل جانب المنصة فخيط الواجهة لا يحجب
/// أبداً — عقد س219 البقاء حياً باقياً)، وبنفس التكرارات حرفاً — لا
/// خفض أمني بل محرك أسرع حصراً.
///
/// التثبيت بالتحقق الذاتي: متجه صغير (1000 تكراراً) يُحسب أصيلاً عبر
/// القناة وخالصاً بـ[PasswordHasher.pbkdf2Bytes] ويُقارن — المطابقة
/// تثبت [PasswordHasher.nativeCore]، وأي فشل (قناة غائبة على ويندوز
/// والاختبارات، أو مهلة، أو جواب مخالف للمتجه) يبقي الحقل فارغاً
/// فالنظام يبقى بعزل الخلفية الخالص بعقد س219 حرفاً — فلا مسار دخول
/// يتعطل ولا نتيجة أصيلة غير متحققة تُقبل أبداً.
///
/// س492 (NP-1 — الأداء والتجربة من مراجعة 0.311): النواة المثبتة
/// ذاتها صارت بمهلة — القناة العالقة بعد التثبيت كانت تعلّق الدخول
/// بلا سقف (المسبار وحده كان محدوداً ب800ms) فصار الاشتقاق المثبت
/// بمهلة [deriveTimeout]: تجاوزها يفكّ التثبيت فوراً (فلا تعليق
/// ثانٍ) ويهوي بالرمي للبديل الخالص الذي يلتقطه المستهلِك بعقد س219
/// (شبكة أخيرة) — فالدخول يمضي أبطأ لا معلّقاً أبداً. ولسان الحالة
/// [installNote] صار يُحلّ لحظة قراءته فلا تقادم لغة (كان يؤخذ مرة
/// عند تحميل الصنف بلغة الإقلاع).
class NativePbkdf2Engine {
  NativePbkdf2Engine._();

  /// القناة الأصيلة — الاسم والطريقة والمفاتيح عقد الجانب الكوتلن
  /// (MainActivity.kt): derive بوسائط password/salt/iterations/dkLen
  /// بترميز base64 حصراً والجواب base64، والعمل الثقيل بخيط عامل
  /// المنصة والجواب على الخيط الرئيسي بعقد MethodChannel.
  static const MethodChannel channel =
      MethodChannel('diqqah/security/pbkdf2');

  /// حالة التثبيت للتشخيص — true يعني الأصيلة عاملة بتحقق ذاتي ناجح.
  static bool installed = false;

  /// س492 (NP-1): مهلة نواة الاشتقاق المثبتة — الأصيلة بإنتاجها (100
  /// ألف تكرار) تحت الثانية على الجهاز المنخفض بعقد س221، فخمس ثوانٍ
  /// سقف كريم لا يطاله بطء جهاز مشروع: تجاوزه علة قناة عالقة لا بطء
  /// عمل — تُفك النواة ويسقط الاشتقاق للبديل الخالص فوراً.
  static const Duration deriveTimeout = Duration(seconds: 5);

  /// حقن مهلة الاشتقاق اختباراً (عرف saveOverride: ما يُختبر هو ما
  /// يُشغَّل حرفاً) — الإنتاج يعمل بـ[deriveTimeout] وحدها.
  @visibleForTesting
  static Duration? debugDeriveTimeoutOverride;

  /// لسان حالة التثبيت — يُحلّ بلغة العرض الجارية لحظة القراءة (س492:
  /// كانت قيمةً ساكنة تُلتقط بلغة الإقلاع فتعرض التشخيص بلغة قديمة
  /// بعد تبديل اللغة).
  static _Pbkdf2Note _note = _Pbkdf2Note.notAttested;
  static String get installNote => switch (_note) {
        _Pbkdf2Note.notAttested => S.pbkdf2NotAttestedYet,
        _Pbkdf2Note.channelMissing => S.pbkdf2ChannelMissing,
        _Pbkdf2Note.failed => S.pbkdf2NativeChannelFailed,
        _Pbkdf2Note.mismatch => S.pbkdf2NativeMismatch,
        _Pbkdf2Note.attested => S.pbkdf2NativeAttested,
        _Pbkdf2Note.hung => S.pbkdf2NativeHung,
        _Pbkdf2Note.untestedForTests => S.pbkdf2UnattestedForTests,
      };

  /// متجه التثبيت الذاتي — تكرارات صغيرة كي يكون التثبيت لحظياً عند
  /// الإقلاع، والملح نصٌّ سداسي بنمط الإنتاج (مدخل القناة النصي حرفاً).
  /// س492 (NP-1): ثابت لغة-مستقل عمداً — كان يؤخذ من فهرس الترجمة
  /// فيتبع المتجهُ الفحصي لغةَ العرض ولا معنى لذلك لبيانات فحص.
  static const String probePassword = 'diqqah-attest-s221';
  static const String probeSaltHex = '31323334353637383132333435363738';
  static const int probeIterations = 1000;

  /// التثبيت: تحقق ذاتي ثم ربط النواة — يُنادى مرة واحدة عند الإقلاع
  /// (main) قبل أي شاشة، ويعيد true إن ثبتت الأصيلة. المهلة قصيرة
  /// عمداً فالإقلاع أقدس من التجزئة والفشل يعني البديل الخالص لا كسراً.
  static Future<bool> probeAndInstall({
    Duration timeout = const Duration(milliseconds: 800),
  }) async {
    final expected = PasswordHasher.pbkdf2Bytes(
      utf8.encode(probePassword),
      utf8.encode(probeSaltHex),
      probeIterations,
      32,
    );
    final List<int> got;
    try {
      final answer = await channel
          .invokeMethod<String>('derive', <String, Object?>{
        'password': base64.encode(utf8.encode(probePassword)),
        'salt': base64.encode(utf8.encode(probeSaltHex)),
        'iterations': probeIterations,
        'dkLen': 32,
      })
          .timeout(timeout);
      if (answer == null) {
        throw FormatException(S.pbkdf2EmptyChannelReply);
      }
      got = base64.decode(answer);
    } on MissingPluginException {
      installed = false;
      _note = _Pbkdf2Note.channelMissing;
      return false;
    } catch (_) {
      installed = false;
      _note = _Pbkdf2Note.failed;
      return false;
    }
    if (!_bytesEqual(got, expected)) {
      installed = false;
      _note = _Pbkdf2Note.mismatch;
      return false;
    }
    PasswordHasher.nativeCore = _derive;
    installed = true;
    _note = _Pbkdf2Note.attested;
    return true;
  }

  /// النواة المثبتة — نفس الرياضيات حرفاً عبر القناة، وأي فشل يرمي
  /// كي يهوي النادِ للبديل الخالص (شبكة أخيرة فوق التثبيت الذاتي).
  /// س492 (NP-1): والمهلة [deriveTimeout] تحمي الدخول من قناة عالقة
  /// بعد التثبيت — علّقت فالنواة تُفك (فلا انتظار مرة ثانية) ويرمي
  /// الوقتُ المنقضي فيلتقطه المستهلِك بعقد س219 فيسقط للخالص.
  static Future<List<int>> _derive(
    List<int> password, List<int> salt, int iterations, int dkLen) async {
    try {
      final answer = await channel
          .invokeMethod<String>('derive', <String, Object?>{
        'password': base64.encode(password),
        'salt': base64.encode(salt),
        'iterations': iterations,
        'dkLen': dkLen,
      })
          .timeout(debugDeriveTimeoutOverride ?? deriveTimeout);
      if (answer == null) {
        throw StateError(S.pbkdf2NativeEmptyReply);
      }
      return base64.decode(answer);
    } on TimeoutException {
      // القناة علّقت بعد تثبيت سليم — فك التثبيت فوراً فلا يعلّق الدخول
      // مرة ثانية، والرمي يهوي بالبديل الخالص (عقد المستهلِك قائم).
      PasswordHasher.nativeCore = null;
      installed = false;
      _note = _Pbkdf2Note.hung;
      rethrow;
    }
  }

  /// فك التثبيت — للاختبارات وحصراً فلا تلويث حالة ساكنة.
  static void uninstall() {
    PasswordHasher.nativeCore = null;
    installed = false;
    _note = _Pbkdf2Note.untestedForTests;
  }

  static bool _bytesEqual(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}

/// حالات لسان التثبيت الداخلية — تُعرض بلسان العرض الجاري.
enum _Pbkdf2Note {
  notAttested,
  channelMissing,
  failed,
  mismatch,
  attested,
  hung,
  untestedForTests,
}
