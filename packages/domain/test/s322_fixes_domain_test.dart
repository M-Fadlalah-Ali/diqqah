// اختبارات س322 المجالية (موجة «ثانياً» — المكاسب السريعة من تصحيحات
// المراجعة المستقلة الموحدة v2.00 — عرف بوابات المستشار: اختبار فاشل
// أولاً ثم إصلاح):
//   - ن-52: لصق 25 خانة في حقل عامل الوحدة أو نسبة الترقية كان يرمي
//     FormatException خاماً من داخل build (شاشة حمراء) — المحللان
//     يعودان null بلا رمي مهما طال الرقم (سقف خانات + tryParse).
//   - ن-42: تنقية الأسماء لا تحذف معزولات الاتجاه U+2066-2069، وحقلا
//     الهاتف والعنوان لا يمران بالتنقية أصلاً (كلود 27/P-1/P-3).
//   - ن-56: مقارنة أرقام الفرز غير متعدية («9» و«10» و«1a» دورة
//     كاملة) — البديل الصحيح موجود: comparePartyNumbers (كلود 57/SO-2).
//   - ن-45: تصدير CSV بلا تعطيل لحقول المعادلات في الأعمدة النصية —
//     اسم صنف «=1+1» يفتح معادلة في Excel (كلود 11/CE-1). المعالجة
//     على الأعمدة النصية وحدها (تحذير النص السالب لا يُمس).
//   - B-2: كاتب الجيل القديم v1 بكلمة مرور شيفرة ميتة بالإنتاج (لا
//     مستدعياً إنتاجياً — قارئ v1 وحده إنتاج) — يُحذف من الصنف
//     وتُبنى عينات v1 بالاختبارات ببنية التنسيق الموثقة.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder, Uint8List;

import 'package:cryptography/cryptography.dart'
    show AesGcm, SecretKeyData;
import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('ن-52: محللا العامل والنسبة لا يرميان أبداً', () {
    test('البوابة — 25 خانة في عامل الوحدة: null بلا FormatException',
        () {
      const paste25 = '9999999999999999999999999';
      expect(() => parseUnitGroupFactor(paste25), returnsNormally,
          reason: 'المحلل النقي لا يرمي — مدخلات اللصق اليومية');
      expect(parseUnitGroupFactor(paste25), isNull,
          reason: 'خارج نطاق العامل الصالح (وسقف الخانات حارس الفائض)');
      // والقيم السليمة كما كانت.
      expect(parseUnitGroupFactor('12'), 12);
      expect(parseUnitGroupFactor('1'), isNull);
      expect(parseUnitGroupFactor('2.5'), isNull);
    });

    test('البوابة — 25 خانة في نسبة الترقية: null بلا FormatException',
        () {
      const paste25 = '9999999999999999999999999';
      expect(() => parsePercentToBps(paste25), returnsNormally);
      expect(parsePercentToBps(paste25), isNull,
          reason: 'خارج نطاق النسبة (−100, +10000] أصلاً');
      // والقيم السليمة كما كانت.
      expect(parsePercentToBps('2.5'), 250);
      expect(parsePercentToBps('-3'), -300);
      expect(parsePercentToBps('2.555'), isNull);
    });
  });

  group('ن-42: التنقية تشمل معزولات U+2066-2069 والهاتف والعنوان', () {
    test('البوابة — sanitizeFreeName يجرد معزولات الاتجاه الأربعة', () {
      // U+2067 (RLI) + U+2066 (LRI) + U+2069 (PDI): تلتصق بالنسخ
      // الخارجي وتخفي تكرار الأسماء وتكسر البحث (عين علة D-170).
      expect(sanitizeFreeName('أحمد\u2067مد'), 'أحمدمد');
      expect(sanitizeFreeName('\u2066\u2069'), '');
      // والموجود سابقاً (U+2060-2064) يظل مجرداً.
      expect(sanitizeFreeName('اب\u2060راهيم'), 'ابراهيم');
    });
  });

  group('ن-56: ترتيب أرقام البحث متعدٍ وحتمي', () {
    test('البوابة — «9» و«10» و«1a» بدورة كاملة: الترتيب الآن حتمي '
        'متعدٍ بالبديل الموثود comparePartyNumbers', () {
      // العلة (كلود SO-2): compareNumeric المحلي يقارن الرقمين عددياً
      // والرقمي/النصي معجمياً — فتدور الدورة: 9<10 و10<1a و1a<9.
      const numbers = ['9', '10', '1a'];
      // بالبديل الصحيح (الطول ثم المعجمية للرقم الصرف، وغير الرقمي
      // بعد الرقمي): 9 ثم 10 ثم 1a — حتمي مهما كان ترتيب الإدخال.
      final sortedAsc = [...numbers]..sort(comparePartyNumbers);
      expect(sortedAsc, ['9', '10', '1a']);
      final shuffled = ['1a', '10', '9']..sort(comparePartyNumbers);
      expect(shuffled, ['9', '10', '1a'],
          reason: 'الترتيب لا يعتمد ترتيب الورود (حتمية كاملة)');
    });

    test('بوابة التكامل — orderSearchResults بخيار الرقم يرتب '
        'بالمقارنة المتعدية', () {
      final rows = <(String, String)>[
        ('بيتا', '10'),
        ('جيما', '1a'),
        ('ألفا', '9'),
      ];
      final ordered = orderSearchResults<(String, String)>(
        results: rows,
        order: SearchResultOrder.number,
        query: '',
        fieldsOf: (r) => [r.$1, r.$2],
        nameOf: (r) => r.$1,
        numberOf: (r) => r.$2,
      );
      expect(ordered.map((r) => r.$2).toList(), ['9', '10', '1a'],
          reason: 'ن-56: خيار الرقم بالبحث الموحد يرتب حتمياً متعدِّياً');
    });
  });

  group('ن-45: تعطيل بادئات المعادلات في الأعمدة النصية CSV', () {
    test('البوابة — قيمة نصية تبدأ بمعادلة تُبطل بلا مساس بأرقام '
        'الأعمدة الرقمية', () {
      // العمودان النصيان (الاسم والبيان) والأعمدة الرقمية كما هي:
      // البادئة الشاملة كانت ستفسد السالب الرقمي (تحذير التقرير).
      final csv = buildCsvSnapshot(
        title: 'كشف تجربة',
        columns: ['الاسم', 'المبلغ', 'البيان'],
        rows: const [
          ['=1+1', '-5000', '=HYPERLINK("http://evil","اضغط")'],
          ['مجموعة +شراء', '15000', 'تسوية @دفع'],
        ],
        textColumns: const [true, false, true],
      );
      // الحقن معطل: قيمة الخلية النصية تبدأ ببادئة محايدة لا معادلة.
      expect(csv, contains("'=1+1"));
      expect(csv, contains("'=HYPERLINK"));
      // والسالب الرقمي سليم بلا أي بادئة (العمدة على تحذير التقرير).
      expect(csv, contains('-5000'));
      expect(csv, isNot(contains("'-5000")));
      // والمجاز من النص لا يبطل (المجموعة +شراء تبقى بلا مساس؟ لا —
      // تبدأ ب«مجموعة» فلا بادئة خطر).
      expect(csv, contains('مجموعة +شراء'));
      // والـ@ داخل النص (لا في أوله) ليس حقناً — يبقى كما هو.
      expect(csv, contains('تسوية @دفع'));
      // والباقي بنيته المعتادة (BOM + ترويسة + صفوف).
      expect(csv.startsWith(csvUtf8Bom), isTrue);
      expect(csv, contains('الاسم,المبلغ,البيان'));
    });

    test('البوابة — الأعمدة كلها نصية حيث الطلب: بادئات الخطر الأربعة '
        'والتبويب والعودة تُحايد', () {
      final csv = buildCsvSnapshot(
        title: 'أرشيف',
        columns: ['الاسم'],
        rows: const [
          ['+SUM(1,2)'],
          ['-2+3+cmd'],
          ['\t=cmd'],
          ['\rDDE'],
        ],
        textColumns: const [true],
      );
      expect(csv, contains("'+SUM(1,2)"));
      expect(csv, contains("'-2+3+cmd"));
      expect(csv, contains("'\t=cmd"),
          reason: 'التبويب القائد محايد: البادئة قبل التبويب نفسه');
      expect(csv, contains("'\rDDE"));
    });
  });

  group('B-2: كاتب v1 الميت يُحذف من صنف الإنتاج', () {
    test('حرس المصدر — كاتب v1 لم يعد موجوداً بالإنتاج (القارئ وحده '
        'باقٍ)', () {
      // س325: الملف انتقل بموجة التنظيم إلى backup/ (مقترح كلود — ملحق أ §م).
      final src = File('lib/src/backup/backup.dart').readAsStringSync();
      expect(
          src.contains('Future<List<int>> encryptWithPassword'), isFalse,
          reason: 'B-2: كاتب v1 محذوف من الصنف — الإنتاج يكتب '
              'v2/v3/v4 حصراً (D-060)');
      expect(src.contains('decryptWithPassword'), isTrue,
          reason: 'قارئ v1 باقٍ: نسخ المالك القديمة تُستعاد بكلمتها');
    });

    test('البوابة — BackupCipher لم يعد يكتب الجيل القديم v1 (القارئ '
        'وحده إنتاج) — والعينات تُبنى ببنية التنسيق بالاختبارات', () async {
      // كاتب v1 محذوف من الواجهة العامة: الإنتاج لا يكتب v1 بعد
      // D-060، والقارئ decryptWithPassword/decryptAny يبقى (نسخ
      // المالك القديمة تُستعاد). عينات v1 تُبنى هنا ببنية الجيل
      // الموثقة (بطاقة + إصدار 1 + ملح + نونس + نص + وسم — عرف
      // PasswordHasher.pbkdf2Bytes ذاته).
      // تكرارات مخففة لسرعة الاختبار (نمط backup_cipher_test نفسه).
      final cipher = BackupCipher(iterations: 500);
      final plain = utf8.encode('نسخة الجيل الأول');
      final blob =
          await buildV1BackupFixture(plain, 'كلمة-القديمة', iterations: 500);
      expect(BackupCipher.encryptedVersion(blob), 1,
          reason: 'العينة ببنية v1 الحرفية');
      final back = await cipher.decryptWithPassword(blob, 'كلمة-القديمة');
      expect(back, equals(plain));
      // وبكلمة خاطئة: رفض وسم GCM.
      await expectLater(
        cipher.decryptWithPassword(blob, 'الخاطئة'),
        throwsA(isA<BackupCipherException>()),
      );
    });
  });
}

/// بناء عينة نسخة الجيل الأول v1 ببنية التنسيق الموثقة (أيام D-050):
/// بطاقة DIQQENC (7) + بايتة إصدار 1 + ملح 16 + نونس 12 + نص مشفر
/// + وسم GCM 16 — والمفتاح PBKDF2-HMAC-SHA256 بمعيار النسخ القائم.
///
/// نُقلت هنا من الصنف بالإنتاج (B-2 — س322): الكاتب كان شيفرة ميتة
/// بلا مستدعٍ إنتاجي (قراءة كلود B-2 — والإنتاج يكتب v2/v3/v4 حصراً)،
/// فحُذف وحمل الاختبارُ بناءَ العينة بمعرفة القارئ ذاته.
Future<List<int>> buildV1BackupFixture(
    List<int> plain, String password, {int iterations = 100000}) async {
  final salt = List<int>.generate(16, (i) => (i * 7 + 3) & 0xFF);
  final nonce = List<int>.generate(12, (i) => (i * 5 + 1) & 0xFF);
  final keyBytes = PasswordHasher.pbkdf2Bytes(
      utf8.encode(password), salt, iterations, 32);
  final aes = AesGcm.with256bits();
  final box = await aes.encrypt(
    plain,
    secretKey: SecretKeyData(Uint8List.fromList(keyBytes)),
    nonce: Uint8List.fromList(nonce),
  );
  final out = BytesBuilder()
    ..add(BackupCipher.magic)
    ..addByte(1)
    ..add(salt)
    ..add(box.nonce)
    ..add(box.cipherText)
    ..add(box.mac.bytes);
  return out.toBytes();
}
