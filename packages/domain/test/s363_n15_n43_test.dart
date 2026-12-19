// اختبارات س363 (ن-15/ن-43 — موجة الأمن م5): جيل v7 للنسخ المقفلة —
// رفع تكرارات الاشتقاق إلى 600,000 (توصية OWASP لـPBKDF2-HMAC-SHA256
// — عرف س150 للدخول) وتخزينها بالترويسة نفسها. بأمر المالك «قم بإنهاء
// ما تبقى من م5 إنهاء كاملاً فقد ذكرت ن-15 /ن-43» وعهده الدائم
// «تذكر الدفع والتوثيق والمزامنة والبناء».
//
// علة النقطة الأصلية: رفع التكرارات بالنص الشيفري يكسر فك كل نسخة
// قائمة — القارئ يشتق بعدادٍ لم تُكتب به الملفات القديمة. والعلاج:
// العدد يسافر بالملف كتاريخ الجواز — كل نسخة تُقرأ بعدّادها الذي
// وُلدت به، ورفعُه غداً بلا جيل جديد ولا كسر لقائمة.
//
// تكرارات مخفضة (500) بكل الجولات لسرعة الاختبار — الرياضيات واحدة
// والافتراضي الإنتاجي 600,000 (نمط backup_cipher_test نفسه).
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data' show Uint8List;

import 'package:cryptography/cryptography.dart'
    show AesGcm, SecretKeyData;
import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// بناء عينة مقفلة من جيلَي الإرث (v3 بلا جذر / v6 به) ببنية التنسيق
/// الموثقة حرفاً — نمط B-2: كاتبهما صار v7 (ن-15/ن-43) فالعينتان
/// تُبنى هنا بمعرفة القارئ ذاته (نمط buildV1BackupFixture بس330).
/// الرمز يُمرر مُطبَّعاً (أحرف كبيرة بلا شرطات) — التطبيع خاص بالصنف.
Future<List<int>> buildLockedLegacyFixture(
  List<int> plain,
  String password,
  String recoveryCode, {
  int iterations = 500,
  List<int>? logRootKey,
}) async {
  final dek = List<int>.generate(32, (i) => (i * 3 + 11) % 256);
  Future<List<int>> rec(int type, String material, int seed) async {
    final salt = List<int>.generate(16, (i) => (i * 7 + seed) & 0xFF);
    final nonce = List<int>.generate(12, (i) => (i * 5 + seed) & 0xFF);
    final key = PasswordHasher.pbkdf2Bytes(
        utf8.encode(material), salt, iterations, 32);
    final box = await AesGcm.with256bits().encrypt(
      dek,
      secretKey: SecretKeyData(Uint8List.fromList(key)),
      nonce: Uint8List.fromList(nonce),
    );
    return [type, ...salt, ...box.nonce, ...box.mac.bytes, ...box.cipherText];
  }

  final recPw = await rec(1, password, 3);
  final recCode = await rec(2, recoveryCode, 5);
  List<int>? logRec;
  if (logRootKey != null) {
    final nonce = List<int>.generate(12, (i) => (i * 9 + 2) & 0xFF);
    final box = await AesGcm.with256bits().encrypt(
      logRootKey,
      secretKey: SecretKeyData(Uint8List.fromList(dek)),
      nonce: Uint8List.fromList(nonce),
    );
    logRec = [4, ...box.nonce, ...box.mac.bytes, ...box.cipherText];
  }
  final dataNonce = List<int>.generate(12, (i) => (i * 11 + 7) & 0xFF);
  final dataBox = await AesGcm.with256bits().encrypt(
    plain,
    secretKey: SecretKeyData(Uint8List.fromList(dek)),
    nonce: Uint8List.fromList(dataNonce),
  );
  return [
    ...BackupCipher.magic,
    logRootKey != null
        ? BackupCipher.lockedLogFormatVersion
        : BackupCipher.lockedFormatVersion,
    2, // سجلا التغليف حصراً: الكلمة والرمز.
    ...recPw,
    ...recCode,
    if (logRec != null) ...logRec,
    ...dataBox.nonce,
    ...dataBox.cipherText,
    ...dataBox.mac.bytes,
  ];
}

void main() {
  final plain = utf8.encode('قاعدة الجيل السابع ' * 40);
  const password = 'كلمة-القفل-8محارف';
  const code = 'ABCD-2345-FGHI-6789'; // يُطبَّع داخلياً بأي هيئة كتابة.

  group('ن-15/ن-43 — ترويسة v7: العداد مسافر بالملف لا محفور بالشيفرة',
      () {
    test('الكتابة تضع الإصدار 7 والعلم والتكرارات والعداد بمواضعها',
        () async {
      final cipher =
          BackupCipher(iterations: 500, lockedV7Iterations: 4242);
      final blob = await cipher.encryptLocked(
        utf8.encode('ب'), // 2 بايتات UTF-8
        password: password,
        recoveryCode: code,
        rng: Random(21),
      );
      expect(BackupCipher.encryptedVersion(blob),
          BackupCipher.lockedHeaderIterationsFormatVersion);
      expect(utf8.decode(blob.sublist(0, 7)), 'DIQQENC');
      expect(blob[8], 0, reason: 'بلا جذر سجلات فالعلم صفر');
      // التكرارات أربع بايتات كبيرة النهاية: 4242 = 0x00001092.
      expect(blob[9], 0x00);
      expect(blob[10], 0x00);
      expect(blob[11], 0x10);
      expect(blob[12], 0x92);
      expect(blob[13], 2, reason: 'سجلا التغليف حصراً: الكلمة والرمز');
      // الطول: ترويسة 7 + إصدار 1 + علم 1 + تكرارات 4 + عداد 1 +
      // سجلان 154 + نونس 12 + نص 2 + وسم 16 = 198.
      expect(blob.length, 198);
    });

    test('حضور جذر السجلات علمٌ بالترويسة لا بايتة إصدار ثامنة',
        () async {
      final logRoot = List<int>.generate(32, (i) => (i * 13 + 29) % 256);
      final cipher = BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final withLog = await cipher.encryptLocked(
        plain,
        password: password,
        recoveryCode: code,
        logRootKey: logRoot,
        rng: Random(22),
      );
      final bare = await cipher.encryptLocked(
        plain,
        password: password,
        recoveryCode: code,
        rng: Random(23),
      );
      expect(BackupCipher.encryptedVersion(withLog), 7);
      expect(BackupCipher.encryptedVersion(bare), 7,
          reason: 'الجذر لا يغيّر الجيل — علمه وحده يفرق');
      expect(withLog[8], 1, reason: 'سجل السجلات حاضر');
      expect(bare[8], 0, reason: 'سجل السجلات غائب');
      // الفارق بالطول سجل السجلات وحده: 61 بايتة.
      expect(withLog.length - bare.length, 61);
      final (backByPw, rootByPw) = await cipher.decryptLockedWithLogRoot(
          withLog, password: password);
      expect(backByPw, equals(plain));
      expect(rootByPw, equals(logRoot));
      final (backByCode, rootByCode) = await cipher.decryptLockedWithLogRoot(
          withLog, recoveryCode: code.toLowerCase());
      expect(backByCode, equals(plain));
      expect(rootByCode, equals(logRoot));
      final (backBare, rootBare) = await cipher.decryptLockedWithLogRoot(
          bare, password: password);
      expect(backBare, equals(plain));
      expect(rootBare, isNull, reason: 'بلا علمٍ لا سجلَ سجلات محمول');
    });

    test('الافتراضي الإنتاجي 600,000 — توصية OWASP بعرف س150 للدخول', () {
      expect(BackupCipher.lockedV7DefaultIterations, 600000);
      expect(BackupCipher().lockedV7Iterations, 600000,
          reason: 'المنشئ الافتراضي يكتب بعداد OWASP');
      // وعداد الإرث لم يُمسّ: أجيال ما قبل v7 تبقى بعرفها 100,000.
      expect(BackupCipher().iterations, 100000);
    });
  });

  group('ن-15/ن-43 — الفك يأخذ العداد من الملف لا من قارئه', () {
    test('ملف v7 يُفك بقارئ عدادُ الإرث وعدادُه مختلفان كلاهما', () async {
      final writer =
          BackupCipher(iterations: 500, lockedV7Iterations: 4242);
      final blob = await writer.encryptLocked(
        plain,
        password: password,
        recoveryCode: code,
        rng: Random(24),
      );
      // قارئ كأنه من جهاز آخر / من عام آخر: كل عدادَيه مخالفان
      // لكاتب الملف — والملف يُفتح بعدّاده المسافر معه حرفاً.
      final reader =
          BackupCipher(iterations: 100000, lockedV7Iterations: 600000);
      expect(await reader.decryptLocked(blob, password: password),
          equals(plain));
      expect(await reader.decryptLocked(blob, recoveryCode: code),
          equals(plain));
      // وبالقارئ الموحد أيضاً — جيل v7 بعائلته المقفلة.
      expect((await reader.decryptAny(blob, password: password)).$1,
          equals(plain));
    });

    test('نسختان بعدادَين مختلفين تتعايشان — لكل ملف تاريخ جوازه', () async {
      final at300 = BackupCipher(iterations: 500, lockedV7Iterations: 300);
      final at4242 = BackupCipher(iterations: 500, lockedV7Iterations: 4242);
      final blobA = await at300.encryptLocked(
        utf8.encode('ملف بعداد 300'), password: password, recoveryCode: code,
        rng: Random(25));
      final blobB = await at4242.encryptLocked(
        utf8.encode('ملف بعداد 4242'), password: password, recoveryCode: code,
        rng: Random(26));
      final reader = BackupCipher(iterations: 500, lockedV7Iterations: 7);
      expect(await reader.decryptLocked(blobA, password: password),
          equals(utf8.encode('ملف بعداد 300')));
      expect(await reader.decryptLocked(blobB, password: password),
          equals(utf8.encode('ملف بعداد 4242')));
    });

    test('علة النقطة الأصلية موثقة: جيل الإرث يعتمد عداد الشيفرة الثابت',
        () async {
      // عينة v3 مبنية بعداد 500: تُقرأ بقارئ عدادُه 500 ولا تُقرأ
      // بقارئ عدادُه 100,000 — عينُ العلة التي وُلد v7 لعلاجها:
      // رفعُ عداد الإرث بالنص يكسر فك كل نسخة قائمة.
      final blob = await buildLockedLegacyFixture(
          utf8.encode('إرث v3'), password, 'ABCD2345FGHI6789',
          iterations: 500);
      expect(BackupCipher.encryptedVersion(blob), 3);
      final same =
          BackupCipher(iterations: 500, lockedV7Iterations: 500);
      expect(await same.decryptLocked(blob, password: password),
          equals(utf8.encode('إرث v3')));
      final raised =
          BackupCipher(iterations: 100000, lockedV7Iterations: 600000);
      expect(() => raised.decryptLocked(blob, password: password),
          throwsA(isA<BackupCipherException>()),
          reason: 'لو رُفع عداد الإرث لَانكسرت هذه النسخة — '
              'وهذا بالضبط ما يعالجه جيل v7');
    });
  });

  group('ن-15/ن-43 — متانة البنية: رفض كامل لا تخمين صامت', () {
    test('علم مجهول بالترويسة يُرفض قبل أي اشتقاق', () async {
      final cipher = BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final blob = await cipher.encryptLocked(
        plain, password: password, recoveryCode: code, rng: Random(27));
      blob[8] |= 0x02; // بت غير معروف — ليس سجل السجلات.
      expect(
        () => cipher.decryptLocked(blob, password: password),
        throwsA(isA<BackupCipherException>().having(
            (e) => e.message, 'message', contains('أعلام مجهولة'))),
      );
    });

    test('تكرارات صفرية بالترويسة تُرفض — خارج المدى', () async {
      final cipher = BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final blob = await cipher.encryptLocked(
        plain, password: password, recoveryCode: code, rng: Random(28));
      for (var i = 0; i < 4; i++) {
        blob[9 + i] = 0;
      }
      expect(
        () => cipher.decryptLocked(blob, password: password),
        throwsA(isA<BackupCipherException>().having(
            (e) => e.message, 'message', contains('خارج المدى'))),
      );
    });

    test('تكرارات فوق سقف السجل الذاتي (10,000,001) تُرفض', () async {
      final cipher = BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final blob = await cipher.encryptLocked(
        plain, password: password, recoveryCode: code, rng: Random(29));
      // 10,000,001 = 0x00989681 كبيرة النهاية — فوق سقف
      // PasswordHasher.maxStoredIterations بعينه.
      blob[9] = 0x00;
      blob[10] = 0x98;
      blob[11] = 0x96;
      blob[12] = 0x81;
      expect(
        () => cipher.decryptLocked(blob, password: password),
        throwsA(isA<BackupCipherException>().having(
            (e) => e.message, 'message', contains('خارج المدى'))),
      );
    });

    test('ملف مبتور أقصر من ترويسة v7 يُرفض — بنية تالفة', () async {
      final cipher = BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final blob = await cipher.encryptLocked(
        plain, password: password, recoveryCode: code, rng: Random(30));
      expect(
        () => cipher.decryptLocked(blob.sublist(0, 11), password: password),
        throwsA(isA<BackupCipherException>().having(
            (e) => e.message, 'message', contains('تالفة'))),
      );
    });

    test('المسارات المعاكسة ترفض v7 بتوجيه صريح — لا فشل صامت', () async {
      final cipher = BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final blob = await cipher.encryptLocked(
        utf8.encode('نسخة v7'), password: password, recoveryCode: code,
        rng: Random(31));
      // مسار v2: إصدار غير معروف عنده — رفض باسمه.
      expect(
        () => cipher.decrypt(blob),
        throwsA(isA<BackupCipherException>().having(
            (e) => e.message, 'message', contains('غير معروف'))),
      );
      // مسار v1: كذلك — لا يفتح مقفلة حديثة بكلمة المسار القديم.
      expect(
        () => cipher.decryptWithPassword(blob, password),
        throwsA(isA<BackupCipherException>()),
      );
      // ومسار الخزنة يسمّي عائلتها المقفلة بتوجيه صريح.
      expect(
        () => cipher.decryptVaulted(blob, vaultRootKey: List.filled(32, 7)),
        throwsA(isA<BackupCipherException>().having(
            (e) => e.message, 'message', contains('مقفلة'))),
      );
    });

    test('needsUnlock وisVaulted يفرقان العائلتين بلا أي فك', () async {
      final cipher = BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final blob = await cipher.encryptLocked(
        utf8.encode('عائلة القفل'), password: password, recoveryCode: code,
        rng: Random(32));
      expect(BackupCipher.needsUnlock(blob), isTrue);
      expect(BackupCipher.isVaulted(blob), isFalse);
      // وقارئ الإرث v6 كذلك مقفل — والخزنة v4 ليست كذلك.
      final v6 = await buildLockedLegacyFixture(
          utf8.encode('إرث 6'), password, 'ABCD2345FGHI6789',
          logRootKey: List<int>.generate(32, (i) => i));
      expect(BackupCipher.needsUnlock(v6), isTrue);
      final v4 = await cipher.encryptVaulted(
        utf8.encode('عائلة الخزنة'),
        vaultRootKey: List<int>.generate(32, (i) => i + 1),
        recoveryCode: code,
      );
      expect(BackupCipher.needsUnlock(v4), isFalse);
      expect(BackupCipher.isVaulted(v4), isTrue);
    });
  });

  group('ن-15/ن-43 — قارئ الإرث: v3 وv6 يُقرآن بعقدهما القائم', () {
    test('عينة v3 (بلا جذر) تُفك بالكلمة والرمز — وجذرها المحمول null',
        () async {
      final blob = await buildLockedLegacyFixture(
          plain, password, 'ABCD2345FGHI6789', iterations: 500);
      expect(BackupCipher.encryptedVersion(blob), 3);
      final reader =
          BackupCipher(iterations: 500, lockedV7Iterations: 500);
      expect(await reader.decryptLocked(blob, password: password),
          equals(plain));
      expect(await reader.decryptLocked(blob, recoveryCode: 'abcd2345fghI6789'),
          equals(plain),
          reason: 'الرمز يُطبَّع فأي هيئة كتابة تعمل');
      final (back, carried) =
          await reader.decryptLockedWithLogRoot(blob, password: password);
      expect(back, equals(plain));
      expect(carried, isNull);
    });

    test('عينة v6 (بالجذر) تُفك بالكلمة والرمز — وجذرها يعاد كما هو',
        () async {
      final logRoot = List<int>.generate(32, (i) => (i * 13 + 29) % 256);
      final blob = await buildLockedLegacyFixture(
          plain, password, 'ABCD2345FGHI6789',
          iterations: 500, logRootKey: logRoot);
      expect(BackupCipher.encryptedVersion(blob), 6);
      final reader =
          BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final (byPw, rootByPw) =
          await reader.decryptLockedWithLogRoot(blob, password: password);
      expect(byPw, equals(plain));
      expect(rootByPw, equals(logRoot));
      final (byCode, rootByCode) = await reader.decryptLockedWithLogRoot(
          blob, recoveryCode: 'ABCD 2345 FGHI 6789');
      expect(byCode, equals(plain));
      expect(rootByCode, equals(logRoot));
    });

    test('الكلمة الخاطئة بالمواد كلها خاطئة تُرفض برسالة صريحة', () async {
      final blob = await buildLockedLegacyFixture(
          plain, password, 'ABCD2345FGHI6789', iterations: 500);
      final reader =
          BackupCipher(iterations: 500, lockedV7Iterations: 500);
      expect(
        () => reader.decryptLocked(blob,
            password: 'خاطئة', recoveryCode: 'ZZZZ-ZZZZ-ZZZZ-ZZZZ'),
        throwsA(isA<BackupCipherException>().having(
            (e) => e.message, 'message', contains('خاطئ'))),
      );
      expect(
        () => reader.decryptLocked(blob),
        throwsA(isA<BackupCipherException>().having(
            (e) => e.message, 'message', contains('مقفلة'))),
      );
    });
  });

  group('ن-15/ن-43 — بوابة السحابة: v7 أُلحق بمجموعة القبول', () {
    test('نسخة v7 حقيقية من كاتبها تجتاز التحصين (DQ-1118)', () async {
      final cipher = BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final payload = await cipher.encryptLocked(
        [1, 2, 3, 4, 5, 6, 7, 8],
        password: 'كلمة-النسخة',
        recoveryCode: 'RECOVERY-CODE-9',
        rng: Random(33),
      );
      expect(BackupCipher.encryptedVersion(payload), 7);
      validateCloudArchivePayload(payload);
    });

    test('مجموعة القبول الموثقة {3,4,5,6,7} — وعدُ س333 وفى به م5',
        () {
      expect(cloudArchiveAcceptedVersions, {3, 4, 5, 6, 7});
      expect(cloudArchiveAcceptedVersions.contains(7), isTrue,
          reason: 'ن-15/ن-43: تكرارات بالترويسة — جيل سري مقبول سحابياً');
      expect(cloudArchiveAcceptedVersions.contains(2), isFalse,
          reason: 'مفتاح البرنامج العام لا سرية له سحابياً');
    });
  });
}
