// س334 (ن-46/ن-65 — م7 قبل المزامنة 3/4): سجل الأجهزة وحلقة الانضمام
// — كُتبت قبل التنفيذ فحالت دون الترجمة دونها (عرف الدفعات):
// - ن-46/SM-1: حالة الجهاز المجهولة (حرف كبير/null/مستقبلية) تفشل
//   مقفلةً DQ-1117 — لم تعد تُقرأ «نشطة» أبداً.
// - ن-46/SM-2: تكرار معرف الجهاز بالسجل يُرفض مقفلاً — لا يُرى الأول
//   (النشط قبل المبطَل) فيظل المبطل مختفياً خلفه.
// - ن-65/SM-3: حلقة الانضمام موصولة — consume/register/firstContact
//   verdict بمستدعٍ واحد ذري: الرمز يُستهلك والجهاز ينضم معاً أو لا
//   شيء (رموز تُصدر فتُستهلك — لا رموز يتيمة بعد اليوم).
// - ن-65/SM-4: ذرية الرمز/التسجيل — كل الفحوص القرائية قبل أي تحور
//   فلا يُستهلك رمز لجهاز لا ينضم (المبطل ولا غيره).
// - ن-65/SM-5: فرادة بادئة الترقيم — بادئة جهاز لا تُمنح لجهاز آخر.
// - ن-65/SM-6: إعادة الثقة لا تمحو أثر الإبطال — اللحظة والسبب
//   باقيان ولحظة إعادة الثقة موثقة معهما.
import 'dart:math';

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 15, 8, 0);

  /// داخل نافذة الصلاحية (12 ساعة بعد الإصدار) — الانضمام المشروع.
  final withinWindow = DateTime.utc(2026, 12, 15, 20, 0);

  /// كتاب ورمز جاهز للاستهلاك — المدير من جهاز موثوق عرف م-32.
  (JoinCodeBook, JoinCodeRecord) freshBook() {
    final book = JoinCodeBook();
    final record = book.issue(
      issuedByDeviceId: 'MANAGER-01',
      nowUtc: t0,
      issuedByManager: true,
      random: _DeterministicRandom(),
    );
    return (book, record);
  }

  group('ن-46/SM-1 — الحالة المجهولة تفشل مقفلةً لا تُقرأ نشطة', () {
    test('fromWire: النشط والمبطل بمعناهما وحدهما — وما عداهما null', () {
      expect(SyncDeviceStatusWire.fromWire('active'),
          SyncDeviceStatus.active);
      expect(SyncDeviceStatusWire.fromWire('revoked'),
          SyncDeviceStatus.revoked);
      expect(SyncDeviceStatusWire.fromWire('ACTIVE'), isNull,
          reason: 'الحرف الكبير حالة مجهولة لا نشطة');
      expect(SyncDeviceStatusWire.fromWire('Revoked'), isNull);
      expect(SyncDeviceStatusWire.fromWire('suspended'), isNull,
          reason: 'الحالة المستقبلية مجهولة — الإبطال حماية فالفشل مقفل');
      expect(SyncDeviceStatusWire.fromWire(''), isNull);
    });

    test('صف بحالة مجهولة يُرفض كله — والسجل يفشل مقفلاً DQ-1117', () {
      final registryJson = '{"version":1,"devices":['
          '{"device":"D1","status":"ACTIVE","joinedAt":"2026-01-01T00:00:00Z","wipe":false}'
          ']}';
      try {
        SyncDeviceRegistry.fromJson(registryJson);
        fail('لا قراءة لحالة مجهولة');
      } catch (e) {
        expect(e.toString(), contains('DQ-1117'));
        expect(e.toString(), contains('سليم'),
            reason: 'لا تشغيل بسجل غير سليم — فشل مقفل');
      }
    });

    test('صف بحالة غائبة (null) يُرفض كذلك — لا التفات إلى النشطة', () {
      final registryJson = '{"version":1,"devices":['
          '{"device":"D1","joinedAt":"2026-01-01T00:00:00Z","wipe":false}'
          ']}';
      expect(() => SyncDeviceRegistry.fromJson(registryJson),
          throwsA(isA<SyncDeviceRevokedException>()),
          reason: 'الغائب كان يُقرأ نشطاً بتحويل null إلى نص');
    });
  });

  group('ن-46/SM-2 — تكرار معرف الجهاز بالسجل يُرفض مقفلاً', () {
    test('صفان بمعرف واحد: السجل فاسد يفشل مقفلاً — لا يُرى الأول', () {
      final registryJson = '{"version":1,"devices":['
          '{"device":"D1","status":"active","joinedAt":"2026-01-01T00:00:00Z","wipe":false},'
          '{"device":"D1","status":"revoked","revokedAt":"2026-02-01T00:00:00Z","wipe":false}'
          ']}';
      try {
        SyncDeviceRegistry.fromJson(registryJson);
        fail('لا سجل بصفين لجهاز واحد');
      } catch (e) {
        expect(e.toString(), contains('DQ-1117'));
        expect(e.toString(), contains('D1'));
      }
    });
  });

  group('ن-65/SM-3+SM-4 — حلقة الانضمام موصولة وذرية', () {
    test('الاستهلاك الصحيح: الرمز يُستهلك والجهاز ينضم معاً ببادئته',
        () {
      final (book, code) = freshBook();
      final registry = SyncDeviceRegistry();
      final joined = joinWithCode(
        book: book,
        registry: registry,
        code: formatJoinCode(code.code),
        joiningDeviceId: 'NEW-DEVICE-07',
        nowUtc: withinWindow,
        prefix: 'ج7',
      );
      expect(joined.device.deviceId, 'NEW-DEVICE-07');
      expect(joined.device.status, SyncDeviceStatus.active);
      expect(joined.device.prefix, 'ج7');
      expect(joined.code.isConsumed, isTrue,
          reason: 'الرمز استُهلك فعلاً — استهلاك موصول لا رموز يتيمة');
      expect(joined.code.consumedByDeviceId, 'NEW-DEVICE-07');
      // والكتاب والسجل معاً يتحوران — الكتلتان تعكسان الحلقة.
      expect(book.records.single.isConsumed, isTrue);
      expect(registry.byId('NEW-DEVICE-07')!.prefix, 'ج7');
      // وحكم أول اتصال للجهاز المنضم: مسموح.
      expect(registry.firstContactVerdict('NEW-DEVICE-07'),
          FirstContactVerdict.allow);
    });

    test('الرمز المدخل بفواصل بشرية يمر بالتطبيع — «XXXX-XXXX» تُقرأ',
        () {
      final (book, code) = freshBook();
      final registry = SyncDeviceRegistry();
      final joined = joinWithCode(
        book: book,
        registry: registry,
        code: formatJoinCode(code.code),
        joiningDeviceId: 'D-HUMAN',
        nowUtc: withinWindow,
        prefix: 'ج1',
      );
      expect(joined.device.deviceId, 'D-HUMAN');
      expect(joined.code.code, code.code);
    });

    test('الذرية: الجهاز المبطل يُرفض والرمز لا يُستهلك — DQ-1117', () {
      final (book, code) = freshBook();
      final registry = SyncDeviceRegistry();
      registry.register(deviceId: 'ROGUE-02', atUtc: t0);
      registry.revoke(deviceId: 'ROGUE-02', atUtc: t0, reason: 'سُرق');
      try {
        joinWithCode(
          book: book,
          registry: registry,
          code: code.code,
          joiningDeviceId: 'ROGUE-02',
          nowUtc: withinWindow,
          prefix: 'ج2',
        );
        fail('لا انضمام لجهاز مبطل');
      } on SyncDeviceRevokedException catch (e) {
        expect(e.toString(), contains('DQ-1117'));
      }
      // الذرية: الكتاب لم يتحور — الرمز بانتظار جهاز أهل.
      expect(book.records.single.isConsumed, isFalse,
          reason: 'لا استهلاك بلا انضمام — عقد الذرية');
      expect(registry.byId('ROGUE-02')!.status, SyncDeviceStatus.revoked);
    });

    test('الرمز المجهول: رفض DQ-1116 ولا تحور بشيء', () {
      final (book, _) = freshBook();
      final registry = SyncDeviceRegistry();
      try {
        joinWithCode(
          book: book,
          registry: registry,
          code: 'ZZZZ9999',
          joiningDeviceId: 'D-X',
          nowUtc: withinWindow,
          prefix: 'ج1',
        );
        fail('لا انضمام برمز مجهول');
      } on JoinCodeException catch (e) {
        expect(e.toString(), contains('DQ-1116'));
      }
      expect(book.records.single.isConsumed, isFalse);
      expect(registry.devices, isEmpty);
    });

    test('الرمز المنتهي: رفض — والانضمام لا يمر من باب الصلاحية المنقضية',
        () {
      final (book, _) = freshBook();
      final registry = SyncDeviceRegistry();
      try {
        joinWithCode(
          book: book,
          registry: registry,
          code: book.records.single.code,
          joiningDeviceId: 'D-LATE',
          nowUtc: t0.add(const Duration(hours: 24, seconds: 1)),
          prefix: 'ج1',
        );
        fail('لا انضمام برمز منتهي');
      } on JoinCodeException catch (e) {
        expect(e.toString(), contains('انتهت صلاحيته'));
        expect(book.records.single.isConsumed, isFalse);
      }
    });

    test('استهلاك واحد حرفاً: الحلقة الثانية بالرمز ذاته مرفوضة — ولا '
        'يُسجل الجهاز الثاني', () {
      final (book, code) = freshBook();
      final registry = SyncDeviceRegistry();
      final first = joinWithCode(
        book: book,
        registry: registry,
        code: code.code,
        joiningDeviceId: 'FIRST-01',
        nowUtc: withinWindow,
        prefix: 'ج1',
      );
      expect(first.device.deviceId, 'FIRST-01');
      try {
        joinWithCode(
          book: book,
          registry: registry,
          code: code.code,
          joiningDeviceId: 'SECOND-02',
          nowUtc: withinWindow,
          prefix: 'ج2',
        );
        fail('لا استهلاك ثانٍ');
      } on JoinCodeException catch (e) {
        expect(e.toString(), contains('استهلاك واحد'));
      }
      expect(registry.byId('SECOND-02'), isNull,
          reason: 'لا تسجيل بلا استهلاك — الذرية بوجهها الثاني');
    });

    test('الجهاز الفارغ المعرف: رفض قبل أي تحور', () {
      final (book, _) = freshBook();
      final registry = SyncDeviceRegistry();
      expect(
        () => joinWithCode(
          book: book,
          registry: registry,
          code: book.records.single.code,
          joiningDeviceId: '   ',
          nowUtc: withinWindow,
          prefix: 'ج1',
        ),
        throwsA(isA<JoinCodeException>()),
      );
      expect(book.records.single.isConsumed, isFalse);
      expect(registry.devices, isEmpty);
    });

    test('الذرية بالبادئة المكررة: رفض قبل التحور فلا يُستهلك الرمز', () {
      final (book, _) = freshBook();
      final registry = SyncDeviceRegistry();
      registry.register(deviceId: 'FIRST-01', atUtc: t0, prefix: 'ج1');
      try {
        joinWithCode(
          book: book,
          registry: registry,
          code: book.records.single.code,
          joiningDeviceId: 'SECOND-02',
          nowUtc: withinWindow,
          prefix: 'ج1',
        );
        fail('لا بادئة مكررة');
      } on FormatException catch (e) {
        expect(e.toString(), contains('ج1'));
      }
      expect(book.records.single.isConsumed, isFalse,
          reason: 'فشل التسجيل لا يستهلك الرمز — الذرية بالوجهين');
      expect(registry.byId('SECOND-02'), isNull);
    });
  });

  group('ن-65/SM-5 — فرادة بادئة الترقيم', () {
    test('بادئة جهاز لا تُمنح لجهاز آخر — رفض صوتي', () {
      final registry = SyncDeviceRegistry();
      registry.register(
          deviceId: 'A-01', atUtc: t0, prefix: 'ج1');
      try {
        registry.register(
            deviceId: 'B-02', atUtc: t0, prefix: 'ج1');
        fail('لا بادئة لجهازين');
      } on FormatException catch (e) {
        expect(e.toString(), contains('ج1'));
        expect(e.toString(), contains('A-01'),
            reason: 'الرفض يسمي صاحب البادئة القائمة');
      }
    });

    test('بادئة فاسدة الشكل تُرفض بحرس الشكل القائم', () {
      final registry = SyncDeviceRegistry();
      expect(
        () => registry.register(
            deviceId: 'C-03', atUtc: t0, prefix: 'خاطئ'),
        throwsA(isA<FormatException>()),
      );
    });

    test('الجهاز ذاته بإعادة التسجيل لا يصطدم ببادئته', () {
      final registry = SyncDeviceRegistry();
      registry.register(
          deviceId: 'A-01', atUtc: t0, prefix: 'ج1');
      final again = registry.register(
          deviceId: 'A-01', atUtc: t0, prefix: 'ج1');
      expect(again.deviceId, 'A-01');
      expect(again.prefix, 'ج1');
      expect(registry.devices, hasLength(1));
    });
  });

  group('ن-65/SM-6 — إعادة الثقة لا تمحو أثر الإبطال', () {
    test('بعد إعادة الثقة: النشاط عاد ولحظة الإبطال وسببه باقيان '
        'ولحظة إعادة الثقة موثقة والعلم القديم مطفأ', () {
      final registry = SyncDeviceRegistry();
      registry.register(deviceId: 'D-9', atUtc: t0, prefix: 'ج9');
      registry.revoke(
          deviceId: 'D-9',
          atUtc: DateTime.utc(2026, 12, 1),
          reason: 'فُقد الجهاز');
      registry.markWipeOnFirstContact('D-9');
      final trusted = registry.retrust(
          deviceId: 'D-9', atUtc: withinWindow);
      expect(trusted.status, SyncDeviceStatus.active);
      expect(trusted.wipeOnFirstContact, isFalse,
          reason: 'العلم القديم ينطفئ — لا أمر مسح ناصب على موثوق');
      expect(trusted.revokedAtUtc, DateTime.utc(2026, 12, 1),
          reason: 'أثر الإبطال باقٍ — لا حذف تاريخ نص م-33');
      expect(trusted.revokeReason, 'فُقد الجهاز');
      expect(trusted.retrustedAtUtc, withinWindow,
          reason: 'لحظة إعادة الثقة قرار مدير موثق بالسجل');
      expect(registry.firstContactVerdict('D-9'),
          FirstContactVerdict.allow);
    });

    test('الجولة تحفظ الأثر كاملاً — الإبطال وإعادة الثقة معاً', () {
      final registry = SyncDeviceRegistry();
      registry.register(deviceId: 'D-5', atUtc: t0);
      registry.revoke(
          deviceId: 'D-5',
          atUtc: DateTime.utc(2026, 11, 1),
          reason: 'صيانة');
      registry.retrust(
          deviceId: 'D-5', atUtc: DateTime.utc(2026, 11, 15));
      final back = SyncDeviceRegistry.fromJson(registry.toJson());
      final row = back.byId('D-5')!;
      expect(row.status, SyncDeviceStatus.active);
      expect(row.revokedAtUtc, DateTime.utc(2026, 11, 1));
      expect(row.retrustedAtUtc, DateTime.utc(2026, 11, 15));
      expect(row.revokeReason, 'صيانة');
    });

    test('الصف القديم بلا retrustedAt يُقرأ كما كان — توافق القراءة', () {
      final old = '{"version":1,"devices":['
          '{"device":"OLD-1","status":"active","joinedAt":"2026-01-01T00:00:00Z","wipe":false}'
          ']}';
      final registry = SyncDeviceRegistry.fromJson(old);
      expect(registry.byId('OLD-1')!.retrustedAtUtc, isNull);
    });
  });
}

/// مولد حتمي للاختبار — أول رمز دائماً النمط ذاته (نمط الكتاب القائم).
class _DeterministicRandom implements Random {
  var _v = 0;
  @override
  int nextInt(int max) {
    _v = (_v + 7) % max;
    return _v;
  }

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}
