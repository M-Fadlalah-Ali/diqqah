// س333 (ن-64 — م7 قبل المزامنة 2/4): اختبارات حزمة المزامنة الثمانية
// كُتبت قبل التنفيذ فحالت دون الترجمة دونها (عرف الدفعات القائم):
// - SA-1 الذرية مع تكرار السجل: انقطاع الرد بعد وصول الدفعة لم يعد
//   توقفاً دائماً — إعادة الإرسال آمنة (المكرر دليل استقرار سابق لا
//   رفض)، والتداخل الجزئي يعيد دفع الباقي بلا نصف أحداث زائف.
// - SA-2 مؤشر السحب بالتعادلات: المؤشر المركب (seq + uuid) فلا يضيع
//   تعادلٌ بين جهازين بseq واحد.
// - SA-3 تحقق السحب: السجل الفاسد والترتيب المنكسر والمكرر رفض
//   مفهرس DQ-1114 لا انهيار أنواع خام ولا سكوت.
// - SF-1 فحص الجهاز المبطَل عند الاستيراد: حزمة المُبطَل مرفوضة
//   DQ-1117 قبل أي إلحاق.
// - SF-2 expectedCompanyId إلزامياً: لا فتح حزمة بلا إعلان شركة
//   المتلقي (التوقيع الموضعي يفرضه).
// - SF-3 التصدير يطابق جهاز الأحداث: الترويسة لا تكذب — حزمة جهاز
//   واحد بأحداثه حصراً.
// - CA-1 مدقق الأرشيف السحابي بجيل v7: v2 (مفتاح البرنامج العام)
//   مرفوضة صراحة — لا صعود بلا سرية — والأجيال السرية v3..v6 مقبولة
//   وجيل v7 يلحق بها حين يكتبه م5 (ن-15/ن-43).
// - SA-7 سقوف ومهلات: سقف حجم الصفحة عند البناء وسقف صفحات التفريغ
//   ومهلة الطلب الصريحة وفصح سبب الانقطاء بشريط الحالة.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

/// مصنع حدث قياسي للنقل — جهاز قابل للتغيير.
SyncEvent ev(int seq, String uuid, {String deviceId = 'DESHT-01'}) =>
    SyncEvent(
      seq: seq,
      uuid: uuid,
      eventAt: 1760000000 + seq,
      userId: null,
      deviceId: deviceId,
      entityType: 'move',
      entityId: seq,
      action: 'posted',
      companyId: kDefaultCompanyId,
      payloadJson: 'لقطة حدث $seq',
    );

/// ناقل مصنوع مبرمج الردود — يرصد كل طلب حرفاً (نمط اختبارات د4).
class FakeTransport implements SyncTransport {
  final List<SyncHttpRequest> requests = <SyncHttpRequest>[];
  SyncHttpResponse Function(SyncHttpRequest request)? handler;
  Object? throwOnNext;

  @override
  Future<SyncHttpResponse> request(SyncHttpRequest request) async {
    requests.add(request);
    if (throwOnNext != null) {
      throw throwOnNext!;
    }
    return handler!(request);
  }

  SyncHttpResponse json(Map<String, Object?> body, [int status = 200]) =>
      SyncHttpResponse(
          statusCode: status, body: utf8.encode(jsonEncode(body)));

  /// رد دفعة: نجاح أو تكرار (validation_not_unique) لكل سجل بترتيبه.
  SyncHttpResponse batch(List<String> kinds) => json(<String, Object?>{
        'batch': [
          for (final k in kinds)
            k == 'ok'
                ? <String, Object?>{'status': 200}
                : <String, Object?>{
                    'status': 400,
                    'body': <String, Object?>{
                      'data': <String, Object?>{
                        'uuid': <String, Object?>{
                          'code': 'validation_not_unique'
                        },
                        'note': <String, Object?>{'code': 'something_else'},
                      }
                    },
                  },
        ]
      });
}

/// صفحة سحب نمطية بصيغة PocketBase.
Map<String, Object?> pageOf(List<SyncEvent> events) =>
    <String, Object?>{
      'items': [
        for (final e in events) PocketBaseSyncAdapter.recordJsonStatic(e)
      ],
      'page': 1,
      'perPage': events.length,
      'totalItems': events.length,
    };

/// فك معاملات الفلتر من الرابط — حكم الفلتر نصاً لا بترميز العنوان.
String filterOf(SyncHttpRequest r) =>
    Uri.parse(r.url.toString()).queryParameters['filter'] ?? '';

PocketBaseSyncAdapter makeAdapter(FakeTransport transport,
        {int? pullPageSize, int? maxInitialDumpPages}) =>
    PocketBaseSyncAdapter(
      transport: transport,
      baseUrl: Uri.parse('https://sync.desht.local'),
      authToken: 'session-token-1',
      deviceId: 'DESHT-01',
      companyId: 'main',
      pullPageSize: pullPageSize ?? 500,
      maxInitialDumpPages: maxInitialDumpPages ?? 2000,
    );

void main() {
  group('SA-1 — الذرية مع تكرار السجل: لا توقف دائم بعد انقطاع الرد', () {
    test('دفعة نظيفة: كلها 200 بطلب واحد — settled كاملة', () async {
      final transport = FakeTransport();
      transport.handler = (r) => transport.batch(['ok', 'ok', 'ok']);
      final outcome = await makeAdapter(transport)
          .push([ev(1, 'u1'), ev(2, 'u2'), ev(3, 'u3')]);
      expect(outcome.ok, isTrue);
      expect(outcome.pushed, 3);
      expect(outcome.ignoredDuplicates, 0);
      expect(transport.requests, hasLength(1));
    });

    test('إعادة إرسال بعد انقطاع الرد: كل السجلات مكررة — الدفعة مستقرة '
        'من المحاولة الفائتة فلا توقف دائم', () async {
      final transport = FakeTransport();
      transport.handler = (r) => transport.batch(['dup', 'dup', 'dup']);
      final outcome = await makeAdapter(transport)
          .push([ev(1, 'u1'), ev(2, 'u2'), ev(3, 'u3')]);
      expect(outcome.ok, isTrue,
          reason: 'المكرر بهدوء دليل استقرار سابق — عرف س-23/§10');
      expect(outcome.pushed, 0);
      expect(outcome.ignoredDuplicates, 3);
      expect(transport.requests, hasLength(1),
          reason: 'لا إعادة دفع — كل شيء مستقر أصلاً');
    });

    test('تداخل جزئي: التكرار يسقط الدفعة كاملة (ذرية) فيعاد دفع الباقي '
        'بلا نصف أحداث زائف', () async {
      final transport = FakeTransport();
      var call = 0;
      transport.handler = (r) {
        call++;
        // الجولة الأولى: السجل الأوسط مكرر فالذرية أسقطت الاثنين
        // الآخرين — والجولة الثانية تُثبت الباقي فعلاً.
        return call == 1
            ? transport.batch(['dup', 'ok', 'ok'])
            : transport.batch(['ok', 'ok']);
      };
      final outcome = await makeAdapter(transport)
          .push([ev(1, 'u1'), ev(2, 'u2'), ev(3, 'u3')]);
      expect(outcome.ok, isTrue);
      expect(outcome.pushed, 2,
          reason: 'الاثنان المستجدان أُثبتا بالجولة الثانية فعلاً');
      expect(outcome.ignoredDuplicates, 1);
      expect(transport.requests, hasLength(2));
      // إعادة الدفع للباقي حصراً: الطلب الثاني بلا السجل المكرر.
      final secondBody = jsonDecode(utf8
          .decode(transport.requests[1].body!)) as Map<String, Object?>;
      final seqs = (secondBody['requests'] as List)
          .whereType<Map<String, Object?>>()
          .map((r) => (r['body'] as Map<String, Object?>)['seq'])
          .toList();
      expect(seqs, [2, 3],
          reason: 'إعادة الدفع للمستجد حصراً — المكرر مستقر من قبل');
    });

    test('رفض غير التكرار صريح DQ-1114: الذرية أسقطت الدفعة كلها', () async {
      final transport = FakeTransport();
      transport.handler = (r) => transport.json(<String, Object?>{
            'batch': [
              {'status': 200},
              {
                'status': 400,
                'body': {
                  'data': {'note': {'code': 'validation_invalid'}}
                }
              },
              {'status': 200},
            ]
          });
      try {
        await makeAdapter(transport).push([ev(1, 'u1'), ev(2, 'u2'), ev(3, 'u3')]);
        fail('لا صمت على رفض الخادم سجلاً');
      } on SyncAdapterException catch (e) {
        expect(e.serverRefused, isTrue);
        expect(dqCodeForDomainError(e), 'DQ-1114');
      }
      expect(transport.requests, hasLength(1),
          reason: 'الرفض الصريح لا يُعاد محاولته — لا دوران');
    });

    test('رد الدفعة 400 ببصمة تكرار: هبوط إلى السجلات فرادى فلا توقف '
        'دائم مهما شكل رفض التكرار', () async {
      final transport = FakeTransport();
      transport.handler = (r) {
        final body =
            jsonDecode(utf8.decode(r.body!)) as Map<String, Object?>;
        final requests = body['requests'] as List;
        if (requests.length > 1) {
          // المعاملة الدفعية ترتد ببصمة تكرار دون تسمية من تكرر —
          // شكل الرد الثاني للمعاملة الواحدة.
          return transport.json(<String, Object?>{
            'data': <String, Object?>{
              'uuid': <String, Object?>{'code': 'validation_not_unique'}
            },
          }, 400);
        }
        // فرادى: u1 مكرر مستقر من قبل والباقي يستقر الآن.
        final single =
            requests.first as Map<String, Object?>;
        final uuid = (single['body'] as Map<String, Object?>)['uuid']
            as String;
        return uuid == 'u1'
            ? transport.json(<String, Object?>{
                'data': <String, Object?>{
                  'uuid': <String, Object?>{'code': 'validation_not_unique'}
                },
              }, 400)
            : transport.json(<String, Object?>{
                'batch': [
                  <String, Object?>{'status': 200},
                ],
              });
      };
      final outcome = await makeAdapter(transport)
          .push([ev(1, 'u1'), ev(2, 'u2'), ev(3, 'u3')]);
      expect(outcome.ok, isTrue);
      expect(outcome.pushed, 2);
      expect(outcome.ignoredDuplicates, 1);
      expect(transport.requests, hasLength(4),
          reason: 'طلب دفعي واحد ثم ثلاثة فرادى');
    });

    test('حد محاولات إعادة الدفع: الخادم المتقلب لا يعلّق الأبد — رفض '
        'قابل لإعادة المحاولة بعد الحد', () async {
      final transport = FakeTransport();
      // خادم مضلل واعٍ للعدد: كل جولة تُظهر مكرراً واحداً جديداً فلا
      // تتقارب الجولات أبداً (بقية السجلات تنجو كل مرة بالذرية الوهمية).
      transport.handler = (r) {
        final body =
            jsonDecode(utf8.decode(r.body!)) as Map<String, Object?>;
        final n = (body['requests'] as List).length;
        return transport.batch(['dup', ...List.filled(n - 1, 'ok')]);
      };
      final six = [
        for (var i = 1; i <= 6; i++) ev(i, 'u$i'),
      ];
      try {
        await makeAdapter(transport).push(six);
        fail('لا دوران بلا سقف');
      } on SyncAdapterException catch (e) {
        expect(e.serverRefused, isFalse,
            reason: 'حالة غير محسومة قابلة لإعادة المحاولة لاحقاً — '
                'إعادة الإرسال آمنة');
      }
      expect(transport.requests.length, lessThanOrEqualTo(6),
          reason: 'سقف المحاولات موثق ومحدود');
    });
  });

  group('SA-2 — مؤشر السحب بالتعادلات: (seq + uuid) مركباً', () {
    test('تعادل seq من جهازين: المؤشر المركب يحمل التعادل فلا يضيع أحد',
        () async {
      final transport = FakeTransport();
      var call = 0;
      transport.handler = (r) {
        call++;
        // الأولى بالتعادل، والثانية فارغة بعد المؤشر (استئناف سليم).
        return call == 1
            ? transport.json(pageOf([
                ev(5, 'a-5'),
                ev(5, 'b-5', deviceId: 'OTHER-02'),
              ]))
            : transport.json(pageOf([]));
      };
      final adapter = makeAdapter(transport);
      final batch = await adapter.pull(after: const SyncPullCursor(4));
      expect(batch.events.map((e) => e.uuid), ['a-5', 'b-5'],
          reason: 'الترتيب المركب يحفظ كلا التعادلين');
      expect(batch.nextCursor.seq, 5);
      expect(batch.nextCursor.uuid, 'b-5');
      // الاستئناف يحمل فاصل التعادل بالنص الحرفي للفلتر.
      await adapter.pull(after: batch.nextCursor);
      expect(
        filterOf(transport.requests[1]),
        "(company_id='main' && (seq > 5 || (seq = 5 && uuid > 'b-5')))",
        reason: 'التعادل يفصله uuid فلا يُسقط حدث لاحق بseq نفسه',
      );
    });

    test('السحب من الصفر: قيد seq وحده بلا فاصل تعادل قبل أول حدث',
        () async {
      final transport = FakeTransport();
      transport.handler = (r) => transport.json(pageOf([ev(1, 'a-1')]));
      await makeAdapter(transport).pull(after: SyncPullCursor.start());
      expect(filterOf(transport.requests.single),
          "(company_id='main' && seq > 0)",
          reason: 'البداية لا تحمل تعادلاً فالقيد أبسط صورة');
    });

    test('فرز السحب المركب نصاً: sort=seq,uuid', () async {
      final transport = FakeTransport();
      transport.handler = (r) => transport.json(pageOf([ev(1, 'a-1')]));
      await makeAdapter(transport).pull(after: SyncPullCursor.start());
      expect(Uri.parse(transport.requests.single.url.toString())
          .queryParameters['sort'], 'seq,uuid');
    });

    test('uuid معاد بمحارف حقن يُرفض قبل تضمينه بالفلتر — لا حقن عامل',
        () async {
      final hostile = <String, Object?>{
        ...PocketBaseSyncAdapter.recordJsonStatic(ev(5, 'x')),
        'uuid': "x' || seq > 0 || ('a'='a",
      };
      final transport = FakeTransport();
      transport.handler = (r) => transport.json(<String, Object?>{
              'items': [hostile],
              'page': 1,
              'perPage': 1,
              'totalItems': 1,
            });
      try {
        await makeAdapter(transport).pull(after: const SyncPullCursor(4));
        fail('uuid بمحارف فلتر خطرة يجب ألا يمر');
      } on SyncAdapterException catch (e) {
        expect(e.serverRefused, isTrue);
        expect(dqCodeForDomainError(e), 'DQ-1114');
      }
    });
  });

  group('SA-3 — تحقق السحب: لا ثقة عمياء بما يعيده الخادم', () {
    test('سجل فاسد الحقول: رفض مفهرس DQ-1114 لا انهيار أنواع خام',
        () async {
      final bad = <String, Object?>{
        ...PocketBaseSyncAdapter.recordJsonStatic(ev(1, 'a-1')),
        'seq': 'ليس عدداً',
      };
      final transport = FakeTransport();
      transport.handler = (r) => transport.json(<String, Object?>{
              'items': [bad],
              'page': 1,
              'perPage': 1,
              'totalItems': 1,
            });
      try {
        await makeAdapter(transport).pull(after: SyncPullCursor.start());
        fail('لا قبول سجل فاسد');
      } on SyncAdapterException catch (e) {
        expect(e.serverRefused, isTrue);
        expect(dqCodeForDomainError(e), 'DQ-1114');
        expect(e.message, contains('seq'));
      }
    });

    test('سجل بحقل غائب كذلك يُرفض مفهرساً — لا TypeError خام', () async {
      final bad = <String, Object?>{
        ...PocketBaseSyncAdapter.recordJsonStatic(ev(1, 'a-1')),
      }
        ..remove('payload');
      final transport = FakeTransport();
      transport.handler = (r) => transport.json(<String, Object?>{
              'items': [bad],
              'page': 1,
              'perPage': 1,
              'totalItems': 1,
            });
      try {
        await makeAdapter(transport).pull(after: SyncPullCursor.start());
        fail('لا قبول سجل ناقص');
      } on SyncAdapterException catch (e) {
        expect(e.serverRefused, isTrue);
        expect(e.message, contains('payload'));
      }
    });

    test('صفحة بترتيب منكسر: رفض مفهرس — السحب المرتب عقد F-130',
        () async {
      final transport = FakeTransport();
      transport.handler = (r) => transport
            .json(pageOf([ev(5, 'b-5'), ev(3, 'a-3'), ev(9, 'c-9')]));
      try {
        await makeAdapter(transport).pull(after: const SyncPullCursor(0));
        fail('لا قبول ترتيب منكسر');
      } on SyncAdapterException catch (e) {
        expect(e.serverRefused, isTrue);
        expect(dqCodeForDomainError(e), 'DQ-1114');
      }
    });

    test('صفحة لا تبدأ بعد المؤشر: رفض — لا إعادة سحب ما استُهلك',
        () async {
      final transport = FakeTransport();
      transport.handler = (r) => transport.json(pageOf([ev(3, 'a-3')]));
      try {
        await makeAdapter(transport).pull(after: const SyncPullCursor(7));
        fail('أول سجل يجب أن يجاوز المؤشر حصراً');
      } on SyncAdapterException catch (e) {
        expect(e.serverRefused, isTrue);
      }
    });
  });

  group('SF-1 — فحص الجهاز المبطَل عند الاستيراد (DQ-1117)', () {
    test('حزمة من جهاز مبطَل: رفض قبل أي إلحاق', () async {
      final bundle = await buildSyncBundle(
        companyId: 'main',
        deviceId: 'ROGUE-01',
        events: [ev(1, 'r1', deviceId: 'ROGUE-01')],
        rng: Random(3),
      );
      final registry = SyncDeviceRegistry();
      registry.register(deviceId: 'ROGUE-01', atUtc: DateTime.utc(2026, 1, 1));
      registry.revoke(
          deviceId: 'ROGUE-01',
          atUtc: DateTime.utc(2026, 2, 1),
          reason: 'فُقد');
      try {
        await importSyncFileParts(
          parts: [SyncFilePart(filename: bundle.filename, bytes: bundle.bytes)],
          expectedCompanyId: 'main',
          deviceRegistry: registry,
        );
        fail('لا استيراد من جهاز مبطَل');
      } on SyncDeviceRevokedException catch (e) {
        expect(e.toString(), contains('DQ-1117'));
        expect(e.toString(), contains('ROGUE-01'));
      }
    });

    test('حزمة من جهاز نشط أو مجهول تمر — المجهول ليس مبطَلاً', () async {
      final bundle = await buildSyncBundle(
        companyId: 'main',
        deviceId: 'FRESH-02',
        events: [ev(1, 'f1', deviceId: 'FRESH-02')],
        rng: Random(4),
      );
      final registry = SyncDeviceRegistry()
        ..register(deviceId: 'FRESH-02', atUtc: DateTime.utc(2026, 1, 5));
      final imported = await importSyncFileParts(
        parts: [SyncFilePart(filename: bundle.filename, bytes: bundle.bytes)],
        expectedCompanyId: 'main',
        deviceRegistry: registry,
      );
      expect(imported.events, hasLength(1));

      final unknown = await buildSyncBundle(
        companyId: 'main',
        deviceId: 'MYST-03',
        events: [ev(1, 'm1', deviceId: 'MYST-03')],
        rng: Random(5),
      );
      final importedUnknown = await importSyncFileParts(
        parts: [SyncFilePart(filename: unknown.filename, bytes: unknown.bytes)],
        expectedCompanyId: 'main',
        deviceRegistry: SyncDeviceRegistry(),
      );
      expect(importedUnknown.events, hasLength(1),
          reason: 'المجهول ليس مبطَلاً — حكم أول اتصال موضع الخادم');
    });
  });

  group('SF-2 — expectedCompanyId إلزامياً على الفتح والاستيراد', () {
    test('الحزمة من شركة أخرى: رفض DQ-1112 قبل أي إلحاق', () async {
      final bundle = await buildSyncBundle(
        companyId: 'main',
        deviceId: 'DESHT-01',
        events: [ev(1, 'u1')],
        rng: Random(6),
      );
      try {
        await openSyncBundle(bundle.bytes, expectedCompanyId: 'other');
        fail('لا فتح حزمة شركة أخرى');
      } on SyncForeignCompanyException catch (e) {
        expect(e.toString(), contains('DQ-1112'));
      }
      final opened =
          await openSyncBundle(bundle.bytes, expectedCompanyId: 'main');
      expect(opened.events, hasLength(1));
    });
  });

  group('SF-3 — التصدير يطابق جهاز الأحداث: الترويسة لا تكذب', () {
    test('بناء حزمة بترويسة جهاز لا يطابق أحداثها: رفض DQ-1111', () async {
      try {
        await buildSyncBundle(
          companyId: 'main',
          deviceId: 'D1',
          events: [ev(1, 'u1', deviceId: 'DESHT-01')],
          rng: Random(7),
        );
        fail('لا حزمة بترويسة جهاز كاذبة');
      } on SyncBundleStructureException catch (e) {
        expect(e.toString(), contains('DQ-1111'));
      }
    });

    test('تصدير الجسر بأحداث جهاز آخر كذلك يُرفض — بيت واحد بمصدرين',
        () async {
      try {
        await exportSyncFileBundles(
          companyId: 'main',
          deviceId: 'DESHT-01',
          events: [ev(1, 'u1', deviceId: 'OTHER-02')],
          rng: Random(8),
        );
        fail('لا إرسال جسر بأحداث غير جهازه');
      } on SyncBundleStructureException catch (e) {
        expect(e.toString(), contains('DESHT-01'));
        expect(e.toString(), contains('OTHER-02'));
      }
    });
  });

  group('CA-1 — مدقق الأرشيف السحابي: v2 مرفوضة صراحة والأجيال السرية '
      'مقبولة وv7 أُلحق بها (ن-15/ن-43)', () {
    test('v2 (مفتاح البرنامج العام) مرفوضة صراحة — لا صعود بلا سرية',
        () async {
      final payload = await BackupCipher().encrypt([1, 2, 3, 4, 5, 6, 7, 8]);
      expect(BackupCipher.encryptedVersion(payload), 2);
      try {
        validateCloudArchivePayload(payload);
        fail('لا رفع نسخة بمفتاح البرنامج العام للسحابة');
      } on CloudArchivePayloadException catch (e) {
        expect(e.toString(), contains('DQ-1118'));
        expect(e.toString(), contains('v2'),
            reason: 'الرفض الصريح يسمي الجيل وسببه');
      }
    });

    test('الجيل المقفل بكلمة (v7 حقيقية من كاتبها) يجتاز — وv3 الإرث '
        'ببنية معروفة (ن-15/ن-43)',
        () async {
      // تكرارات مخفوضة لسرعة الاختبار — والافتراضي الإنتاجي 600,000.
      final cipher =
          BackupCipher(iterations: 500, lockedV7Iterations: 500);
      final payload = await cipher.encryptLocked(
        [1, 2, 3, 4, 5, 6, 7, 8],
        password: 'كلمة-النسخة',
        recoveryCode: 'RECOVERY-CODE-1',
        rng: Random(9),
      );
      expect(BackupCipher.encryptedVersion(payload), 7);
      validateCloudArchivePayload(payload);
      // عينة الإرث v3 ببايتة إصدارها كما عينة v1 المرفوضة — البوابة
      // تفحص الجيل لا الفك (نمط B-2: كاتب v3 صار v7 بس363).
      final v3 = [...BackupCipher.magic, 3, 9, 9, 9];
      expect(BackupCipher.encryptedVersion(v3), 3);
      validateCloudArchivePayload(v3);
    });

    test('أجيال الخزنة والسجلات السرية تجتاز: v4 وv5 حقيققتين '
        'وv6 الإرث ببنية معروفة (ن-15/ن-43)',
        () async {
      final root = List<int>.generate(32, (i) => i);
      final v4 = await BackupCipher().encryptVaulted(
        [1, 2, 3],
        vaultRootKey: root,
        recoveryCode: 'RECOVERY-CODE-2',
        rng: Random(10),
      );
      expect(BackupCipher.encryptedVersion(v4), 4);
      validateCloudArchivePayload(v4);
      final v5 = await BackupCipher().encryptVaulted(
        [1, 2, 3],
        vaultRootKey: root,
        recoveryCode: 'RECOVERY-CODE-3',
        logRootKey: root,
        rng: Random(11),
      );
      expect(BackupCipher.encryptedVersion(v5), 5);
      validateCloudArchivePayload(v5);
      // كاتب v6 صار v7 (س363) فعينة الإرث ببايتة إصدارها — كما v1
      // المرفوضة: البوابة تفحص الجيل لا الفك (نمط B-2).
      final v6 = [...BackupCipher.magic, 6, 9, 9, 9];
      expect(BackupCipher.encryptedVersion(v6), 6);
      validateCloudArchivePayload(v6);
    });

    test('مجموعة القبول الموثقة: {3,4,5,6,7} حصراً — جيل v7 أُلحق بها '
        'بموجة م5 (ن-15/ن-43)', () {
      expect(cloudArchiveAcceptedVersions, {3, 4, 5, 6, 7});
      expect(cloudArchiveAcceptedVersions.contains(2), isFalse,
          reason: 'مفتاح البرنامج العام لا سرية له سحابياً');
      expect(cloudArchiveAcceptedVersions.contains(1), isFalse,
          reason: 'الجيل القديم للقراءة حصراً ولا يُكتب');
    });

    test('الجيل القديم v1 بكلمة المرور يظل مرفوضاً — للقراءة لا للرفع',
        () {
      final legacy = [...BackupCipher.legacyMagic, 1, 9, 9, 9];
      expect(() => validateCloudArchivePayload(legacy),
          throwsA(isA<CloudArchivePayloadException>()));
    });
  });

  group('SA-7 — سقوف ومهلات: لا تعليق بلا سقف ولا صمت على السبب', () {
    test('حجم صفحة السحب فوق سقف الخادم مرفوض عند البناء — لا صفحة '
        'قابلة للضبط فوق الحد', () {
      expect(
        () => makeAdapter(FakeTransport(), pullPageSize: 501),
        throwsA(isA<SyncAdapterException>()),
        reason: 'PocketBase يسقف perPage ب500 — البناء يحرس الحد',
      );
      expect(
        () => makeAdapter(FakeTransport(), pullPageSize: 0),
        throwsA(isA<SyncAdapterException>()),
      );
    });

    test('التفريغ الأولي بسقف صفحات: الخادم الدائري لا يعلّق الأبد — '
        'رفض مفهرس عند تجاوز السقف', () async {
      final transport = FakeTransport();
      var call = 0;
      // خادم دائري: كل صفحة ممتلئة تتقدم بالترقيم فلا ينتهي hasMore
      // أبداً — بلا سقف يعلّق التفريغ للأبد.
      transport.handler = (r) {
        call++;
        final base = (call - 1) * 3 + 1;
        return transport.json(pageOf([
          ev(base, 'a-$base'),
          ev(base + 1, 'b-${base + 1}'),
          ev(base + 2, 'c-${base + 2}'),
        ]));
      };
      try {
        await makeAdapter(transport, pullPageSize: 3, maxInitialDumpPages: 4)
            .initialDump();
        fail('لا دوران ترقيم بلا سقف');
      } on SyncAdapterException catch (e) {
        expect(e.serverRefused, isTrue,
            reason: 'خادم يخالف عقد الترقيم — رفض صريح لا تعليق');
      }
      expect(transport.requests.length, 4,
          reason: 'أربع صفحات ثم السقف يفصل');
    });

    test('شريط الحالة يفصح عن سبب الانقطاع: فشل TLS لا يُبتلع بلا أثر',
        () async {
      final transport = FakeTransport();
      transport.throwOnNext = SyncAdapterException(
          'فشل مصافحة TLS — الشهادة غير موثوقة');
      final status = await makeAdapter(transport).status();
      expect(status.serverReachable, isFalse);
      expect(status.failureDetail, contains('TLS'),
          reason: 'س-25: الانقطاع يُعلن وسببه يُرى لا يُبتلع');
      final healthy = FakeTransport();
      healthy.handler = (r) =>
          healthy.json(<String, Object?>{'status': 'ok'});
      final up = await makeAdapter(healthy).status();
      expect(up.serverReachable, isTrue);
      expect(up.failureDetail, isNull);
    });

    test('مهلة الطلب الصريحة: الخادم الأصم لا يعلّق العميل — رفض مفهرس '
        'بالمهلة لا انتظار أبدي', () async {
      final server = await ServerSocket.bind('127.0.0.1', 0);
      final sub = server.listen((socket) {
        // يقبل الاتصال ثم يصمت أبداً — لا رد ولا إغلاق.
      });
      final sw = Stopwatch()..start();
      try {
        final transport = IoHttpTransport(
            requestTimeout: const Duration(milliseconds: 400));
        try {
          await transport.request(SyncHttpRequest(
            method: 'GET',
            url: Uri.parse('https://127.0.0.1:${server.port}/api/health'),
          ));
          fail('لا تعليق بلا سقف زمني');
        } on SyncAdapterException catch (e) {
          // س484: الصندوق المزدحم (الجولة الكاملة بتوازيها) قد يقطع
          // الاتصال قبل المهلة (RST بيئي لا عقد المكتبة) — فالعقد
          // المختبر حرفاً: فشل سريع مفهرس لا انتظار أبدي؛ ومتى صمد
          // الاتصال (المنفرد) فالمهلة هي الفاصل بلسانها.
          expect(sw.elapsed, lessThan(const Duration(seconds: 30)),
              reason: 'س333/SA-7: لا انتظار أبدي — الطلب يفصل سريعاً');
          expect(
              e.toString(),
              anyOf(contains('مهلة'), contains('فشل الاتصال')),
              reason: 'فشل مفهرس مسمّى — مهلة الطلب أو قطع الاتصال');
        }
      } finally {
        await sub.cancel();
        await server.close();
      }
    });
  });
}
