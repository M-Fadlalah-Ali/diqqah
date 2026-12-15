/// د4 (س171 — المهايئ الأول بحسم م-٣ بكلمة المالك «و4» على التوصية
/// الموثقة §46): عقد واجهة المزامنة المشترك F-130 (D-010) ومهايئ
/// PocketBase ذاتي الاستضافة (D-014/F-132) — «يعمل بشبكة المنشأة حتى
/// مع انقطاع الإنترنت العام وسيطرة كاملة N-007».
///
/// **العقد المشترك F-130 حرفاً** (08 §5) — أربعة التزامات:
/// 1. دفع مرتب بلا نصف أحداث — الدفعة ذرية على الخادم (المسار الدفعي)
///    فإما كلها أو لا شيء.
/// 2. سحب مرتب قابل للاستئناف — بمؤشر مركب `(seq, uuid)` يعاد مع كل
///    دفعة (س333/SA-2: الترقيم محلي لكل جهاز فتتعادل الأجهزة على seq
///    واحد — والفاصل uuid فلا يُسقط تعادل لاحق).
/// 3. رفض `uuid` المكرر بهدوء — عرف §10/س-23 فلا دمج مزدوج.
/// 4. مؤشرات لكل جهاز مع إمكانية تفريغ أولي كامل — سحب من الصفر
///    بالترتيب المرجعي (س-24) بسقف صفحات موثق (س333/SA-7).
///
/// **الذرية مع تكرار السجل (س333/SA-1)**: مسار PocketBase الدفعي
/// معاملة واحدة — أي سجل يفشل داخلها يسقطها كلها فلا نصف أحداث. وإذا
/// انقطع الرد بعد وصول الدفعة (استقرت على الخادم وبقي العميل بلا جواب)
/// فإن إعادة الإرسال ترتطم بالمكرر — والمكرر هنا **دليل استقرار سابق
/// لا رفض**: الرد الذي يُظهر تكراراً يُقرأ «بعض السجلات مستقرة من
/// محاولة فائتة والباقي ارتدّ بالذرية» فيُعاد دفع الباقي حصراً
/// (المكرر لا يُعاد أبداً) حتى الاستقرار — بلا توقف دائم وبلا عدِّ
/// نجاحٍ وهمي لسجلٍ أسقطته الذرية. وإن رفض الخادم الدفعة ببصمة تكرار
/// على مستوى الرد كله (شكل الرد الثاني للمعاملة) هبط الدفع إلى
/// السجلات فرادى: كل سجل استقر أو كان مكرراً بهدوء أو رُفض صراحة —
/// فلا حالةَ يعلق فيها الدفع للأبد.
///
/// **قاعدة الخيار**: مزوّد نشط واحد في كل وقت وتبديله قرار مالك موثق
/// كحدث لا سلوكاً صامتاً — والمهايئ لا يقرر شيئاً بنفسه.
///
/// **الأمان (08 §6/بند §37 الثاني)**: HTTPS حصراً بلا استثناء — لا
/// `badCertificateCallback` يلغي التحقق أبداً وإن لزمت شهادة خاصة
/// (خادم المنشأة) فتُضاف إلى `SecurityContext` عند بناء العميل حرفاً
/// بنص وثيقة التشفير «ما يجب ألا تفعله» بند 3 — والعميل الحقيقي
/// `IoHttpTransport` (sync_http_transport.dart) يجسد ذلك.
///
/// **الصلاحيات F-136**: الخادم بصفة المرجع يرفض المخالف صراحةً
/// (401/403) والجهاز يفرض بصمت بمصفوفته المحلية (س164) — فلا يثق
/// أحد بطرفٍ آخر، والرفض الصريح استثناء مفهرس لا صمت.
///
/// **حد صادق**: التحقق الحي بالخادم الحقيقي وأجهزة المالك بتصديق
/// مكتوب (س-25 معيار الجاهزية §5 — D-211) — وما هنا العقدُ النقي
/// والمحرك المجرَّب بناقل مصنوع، لا زعم اتصال حي.
library;

import 'dart:convert';

import 'sync_bundle.dart';

/// نتيجة الدفع — تفصيل ما استقر وما تُوجِل بهدوء وما فشل صراحةً.
///
/// **ok يعني استقرار كل سجلات الدفعة على الخادم**: pushed منها جديد
/// وignoredDuplicates كان مستقراً من محاولة سابقة (س333/SA-1 — لا
/// توقف دائم بعد انقطاع الرد).
class PushOutcome {
  final int pushed;
  final int ignoredDuplicates;

  /// فشل صريح — الدفعة لم تستقر (بلا نصف أحداث) والرسالة من الخادم.
  final String? failureMessage;
  final bool serverRefused;

  const PushOutcome({
    required this.pushed,
    required this.ignoredDuplicates,
    this.failureMessage,
    this.serverRefused = false,
  });

  bool get ok => failureMessage == null;
}

/// مؤشر السحب المركب `(seq, uuid)` — س333/SA-2: الترقيم محلي لكل جهاز
/// (F-054) فيتعادل جهازان على seq واحد، والفاصل uuid يمسك التعادل فلا
/// يُسقط حدثٌ لاحقٍ بseq مستهلك. البداية من الصفر بuuid فارغ (لا تعادل
/// قبل أول حدث).
class SyncPullCursor {
  final int seq;

  /// فاصل التعادل — uuid آخر سجل مسحوب، أو فارغ عند البداية.
  final String uuid;

  const SyncPullCursor(this.seq, [this.uuid = '']);

  /// مؤشر البداية — التفريغ الأولي من الصفر (س-24).
  factory SyncPullCursor.start() => const SyncPullCursor(0);

  @override
  String toString() => 'SyncPullCursor($seq, $uuid)';
}

/// دفعة سحب واحدة — مرتبة صاعدة بالمفتاح المركب ومؤشر الاستئناف معها.
class PullBatch {
  final List<SyncEvent> events;

  /// مؤشر الاستئناف: مفتاح آخر سجل مسحوب، أو المارّ إن كانت الدفعة فارغة.
  final SyncPullCursor nextCursor;
  final bool hasMore;

  const PullBatch({
    required this.events,
    required this.nextCursor,
    required this.hasMore,
  });
}

/// مؤشرات المهايئ — شريط الحالة (س-25: «آخر مزامنة + عدد معلق» دائماً).
class SyncAdapterStatus {
  final String adapterId;
  final String deviceId;
  final String companyId;
  final bool serverReachable;

  /// سبب الانقطاء حين انقطع — نص الفشل كما جاء (مصافحة TLS أم شبكة
  /// أم رد غريب) فلا يُبتلع أثر الأمن بالصمت (س333/SA-7)، وnull عند
  /// الوصول.
  final String? failureDetail;

  const SyncAdapterStatus({
    required this.adapterId,
    required this.deviceId,
    required this.companyId,
    required this.serverReachable,
    this.failureDetail,
  });
}

/// عقد المهايئ — أي مزوّد يحققه يصلح والتبديل إعدادات لا إعادة بناء.
abstract class SyncAdapter {
  String get adapterId;

  /// دفع مرتب بلا نصف أحداث — الأحداث تمر بترتيبها والدفعة ذرية،
  /// وإعادة إرسالها آمنة (المكرر بهدوء عرف §10/س-23).
  Future<PushOutcome> push(List<SyncEvent> events);

  /// سحب مرتب قابل للاستئناف — بجوار المؤشر المركب [SyncPullCursor]
  /// حصراً (بعده لا قبله ولا بتعادله).
  Future<PullBatch> pull({required SyncPullCursor after, int? limit});

  /// التفريغ الأولي كامل (س-24) — سحب من الصفر حتى النهاية بالترتيب
  /// بسقف صفحات موثق (س333/SA-7).
  Future<List<SyncEvent>> initialDump();

  /// مؤشرات الجهاز — شريط الحالة.
  Future<SyncAdapterStatus> status();
}

/// طلب نقل — نقية كاملة فوق الشبكة الحية.
class SyncHttpRequest {
  final String method;
  final Uri url;
  final Map<String, String> headers;
  final List<int>? body;

  const SyncHttpRequest({
    required this.method,
    required this.url,
    this.headers = const {},
    this.body,
  });
}

/// رد نقل — الحالة والبايتات، والحكم بيد المهايئ لا النقل.
class SyncHttpResponse {
  final int statusCode;
  final List<int> body;

  const SyncHttpResponse({required this.statusCode, required this.body});

  String get bodyText => utf8.decode(body, allowMalformed: true);
}

/// النقل المجرد — المهايئ نقياً فوقه والعميل الحقيقي ينفذها.
abstract class SyncTransport {
  Future<SyncHttpResponse> request(SyncHttpRequest request);
}

/// استثناء المهايئ المفهرس: رفض خادم صريح (401/403 ورفض العملية) →
/// **DQ-1114**، وفشل نقل/شبكة/مصافحة TLS → **DQ-1113** — ولا صمت
/// في أي منها (لا سكوت عرف الدورة).
class SyncAdapterException implements Exception {
  final String message;

  /// true = الخادم رفض صراحةً (DQ-1114) — false = فشل نقل (DQ-1113).
  final bool serverRefused;

  const SyncAdapterException(this.message, {this.serverRefused = false});

  @override
  String toString() => message;
}

/// سقف الخادم لحجم صفحة السحب (PocketBase يسقف perPage ب500) —
/// س333/SA-7: لا صفحة قابلة للضبط فوق حد الخادم تُطلب أبداً.
const int serverMaxPullPerPage = 500;

/// شكل uuid الآمن بالفلاتر — محارف النقل الخالصة فلا سبيل لحقن
/// عامل تصفية عبر قيمة عادها الخادم (س333/SA-2/SA-3).
final RegExp _safeUuidPattern =
    RegExp(r'^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$');

/// مهايئ PocketBase ذاتي الاستضافة — نقياً فوق [SyncTransport]:
/// - الدفع بالمسار الدفعي `/api/batch` ذريةً فلا نصف أحداث — وتكرار
///   السجل دليل استقرار سابق يُدار بالإعادة الجزئية الآمنة أو الهبوط
///   الفردي فلا توقف دائم (س333/SA-1).
/// - السحب بفلتر مركب `(company_id='…' && (seq > S || (seq = S &&
///   uuid > U)))` مرتباً بـ`seq,uuid` وصفحات قابلة للاستئناف بفاصل
///   التعادل (س333/SA-2) — والعزل بالشركة على الخادم عرف 08 §7
///   (د3/D-188) فلا شركة ترى غير أحداثها، والسجل الفاسد أو الترتيب
///   المنكسر أو الصفحة التي لا تجاوز المؤشر رفض مفهرس لا قبول أعمى
///   (س333/SA-3).
/// - الرمز الحامل على كل طلب (F-136): الرفض 401/403 صريح مفهرس.
class PocketBaseSyncAdapter implements SyncAdapter {
  static const String eventsCollection = 'diqqah_events';

  /// أقصى جولات إعادة دفع الباقي بعد إسقاط التكرار للذرية — الخادم
  /// الذي يُظهر مكرراً جديداً بكل جولة لا يعلّق الأبد (س333/SA-1).
  static const int maxPushRounds = 5;

  @override
  String get adapterId => 'pocketbase';

  final SyncTransport transport;
  final Uri baseUrl;
  final String authToken;
  final String deviceId;
  final String companyId;

  /// حجم صفحة السحب — محروس بسقف الخادم [serverMaxPullPerPage]
  /// (س333/SA-7).
  final int pullPageSize;

  /// سقف صفحات التفريغ الأولي — الخادم الدائري لا يعلّق الأبد
  /// (س333/SA-7).
  final int maxInitialDumpPages;

  PocketBaseSyncAdapter({
    required this.transport,
    required this.baseUrl,
    required this.authToken,
    required this.deviceId,
    required this.companyId,
    this.pullPageSize = 500,
    this.maxInitialDumpPages = 2000,
  }) {
    // TLS إلزامي بلا استثناء — الحارس قبل أي بايت على الشبكة.
    if (baseUrl.scheme != 'https') {
      throw SyncAdapterException(
          'TLS إلزامي بلا استثناء (08 §6/بند §37 الثاني) — العنوان '
          'غير الآمن مرفوض: $baseUrl');
    }
    if (authToken.trim().isEmpty) {
      throw SyncAdapterException('رمز الجلسة فارغ — لا مزامنة بلا هوية');
    }
    if (pullPageSize < 1 || pullPageSize > serverMaxPullPerPage) {
      throw SyncAdapterException(
          'حجم صفحة السحب خارج مداه (1..$serverMaxPullPerPage): '
          '$pullPageSize — سقف الخادم لا يُطلب فوقه (س333/SA-7)');
    }
    if (maxInitialDumpPages < 1) {
      throw SyncAdapterException(
          'سقف صفحات التفريغ الأولي لا يكون أصغر من صفحة: '
          '$maxInitialDumpPages (س333/SA-7)');
    }
  }

  Map<String, String> get _headers => <String, String>{
        'Authorization': authToken,
        'Content-Type': 'application/json',
      };

  /// جسم الدفعة الذرية — كل حدث طلب إدراج بترتيبه داخل الطلبات.
  String batchBody(List<SyncEvent> events) {
    final requests = events
        .map((e) => <String, Object?>{
              'method': 'POST',
              'url': '/api/collections/$eventsCollection/records',
              'body': recordJsonStatic(e),
            })
        .toList();
    return jsonEncode(<String, Object?>{'requests': requests});
  }

  /// جسم سجل PocketBase — الحقول بعقد المهايئ وشركة كل حدث تحملها.
  /// ثابتٌ لا يتعلق بالهيئ لأن السجل عقد نقل لا حالة مهيئ.
  static Map<String, Object?> recordJsonStatic(SyncEvent e) =>
      <String, Object?>{
        'uuid': e.uuid,
        'seq': e.seq,
        'company_id': e.companyId,
        'device_id': e.deviceId,
        'entity_type': e.entityType,
        'entity_id': e.entityId,
        'action': e.action,
        'event_at': e.eventAt,
        'user_id': e.userId,
        'payload': e.payloadJson,
      };

  /// فك سجل سحب — دفاعي مفهرس (س333/SA-3): أي حقل فاسد أو مغيب رفض
  /// صريح باسمه لا انهيار أنواع خام، وuuid بمحارف فلتر خطرة يُرفض قبل
  /// أي تضمين بالفلتر (لا حقن عامل تصفية بقيمة عادها الخادم).
  static SyncEvent recordFromJsonStatic(Map<String, Object?> json) {
    int requireInt(String field) {
      final v = json[field];
      if (v is! int) {
        throw SyncAdapterException(
            'سجل سحب فاسد من الخادم: الحقل $field ليس عدداً صحيحاً '
            '($v) — رفض مفهرس لا انهيار خام (DQ-1114)',
            serverRefused: true);
      }
      return v;
    }

    String requireText(String field) {
      final v = json[field];
      if (v is! String || v.isEmpty) {
        throw SyncAdapterException(
            'سجل سحب فاسد من الخادم: الحقل $field ليس نصاً سليماً '
            '($v) — رفض مفهرس لا انهيار خام (DQ-1114)',
            serverRefused: true);
      }
      return v;
    }

    final uuid = requireText('uuid');
    if (!_safeUuidPattern.hasMatch(uuid)) {
      throw SyncAdapterException(
          'سجل سحب من الخادم بuuid بمحارف فلتر خطرة — يُرفض قبل أي '
          'تضمين بالفلتر فلا حقن عامل تصفية (DQ-1114)',
          serverRefused: true);
    }
    final userId = json['user_id'];
    if (userId != null && userId is! int) {
      throw SyncAdapterException(
          'سجل سحب فاسد من الخادم: الحقل user_id ليس عدداً ($userId) '
          '(DQ-1114)',
          serverRefused: true);
    }
    final entityId = json['entity_id'];
    if (entityId != null && entityId is! int) {
      throw SyncAdapterException(
          'سجل سحب فاسد من الخادم: الحقل entity_id ليس عدداً '
          '($entityId) (DQ-1114)',
          serverRefused: true);
    }
    return SyncEvent(
      seq: requireInt('seq'),
      uuid: uuid,
      eventAt: requireInt('event_at'),
      userId: userId as int?,
      deviceId: requireText('device_id'),
      entityType: requireText('entity_type'),
      entityId: entityId as int?,
      action: requireText('action'),
      companyId: requireText('company_id'),
      payloadJson: requireText('payload'),
    );
  }

  bool _isDuplicateMarker(String body) =>
      body.contains('not_unique') ||
      body.contains('validation_not_unique') ||
      body.contains('unique');

  @override
  Future<PushOutcome> push(List<SyncEvent> events) async {
    if (events.isEmpty) {
      return const PushOutcome(pushed: 0, ignoredDuplicates: 0);
    }
    var pushed = 0;
    var ignored = 0;
    // الباقي للدفع — المكرر يُرفع منه كل جولة فلا يُعاد أبداً (س333/SA-1).
    var remaining = List<SyncEvent>.from(events);
    for (var round = 0; round < maxPushRounds; round++) {
      final response = await _postBatch(remaining);
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw SyncAdapterException(
            'الخادم رفض الدفع صراحةً (${response.statusCode}) — '
            'الصلاحيات بصفة المرجع (F-136)',
            serverRefused: true);
      }
      if (response.statusCode == 400 &&
          _isDuplicateMarker(response.bodyText)) {
        // شكل الرد الثاني للمعاملة الدفعية: رفض الخادم الدفعة ببصمة
        // تكرار على مستوى الرد — فبعض السجلات مستقرة من محاولة فائتة
        // والباقي ارتدّ بالذرية، والرد لا يسمي من تكرر — فالهبوط إلى
        // السجلات فرادى يحسم كل سجل بعينه بلا توقف دائم (س333/SA-1).
        final perRecord = await _pushRecordsIndividually(remaining);
        return PushOutcome(
            pushed: pushed + perRecord.pushed,
            ignoredDuplicates: ignored + perRecord.ignoredDuplicates);
      }
      if (response.statusCode != 200) {
        throw SyncAdapterException(
            'الدفعة الذرية لم تستقر (HTTP ${response.statusCode}) — '
            'بلا نصف أحداث: ${response.bodyText.substring(0, response.bodyText.length.clamp(0, 300))}',
            serverRefused: true);
      }
      // فك ردود الطلبات الداخلية تحت عقد الذرية: أي تكرار بالمعاملة
      // أسقطها كلها فنجاح من معها وهمي — فيُعاد دفع غير المكرر حصراً،
      // والتكرار كله دليل استقرار سابق، وغير ذلك فشل صريح.
      late final Object decoded;
      try {
        decoded = jsonDecode(response.bodyText);
      } on FormatException {
        throw SyncAdapterException('رد الدفعة ليس JSON سليماً',
            serverRefused: true);
      }
      if (decoded is! Map<String, Object?> ||
          decoded['batch'] is! List) {
        throw SyncAdapterException('بنية رد الدفعة غير معروفة',
            serverRefused: true);
      }
      final items = decoded['batch'] as List;
      if (items.length != remaining.length) {
        throw SyncAdapterException(
            'رد الدفعة لا يطابق طلباتها عدداً (${items.length} بدل '
            '${remaining.length}) — رفض مفهرس لا عد وهمي (DQ-1114)',
            serverRefused: true);
      }
      var sawDuplicate = false;
      final survivors = <SyncEvent>[];
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        if (item is Map<String, Object?> &&
            (item['status'] == 200 || item['status'] == 204)) {
          survivors.add(remaining[i]);
        } else if (item is Map<String, Object?> &&
            item['status'] == 400 &&
            _isDuplicateMarker(jsonEncode(item['body'] ?? item))) {
          sawDuplicate = true;
          ignored++;
        } else {
          throw SyncAdapterException(
              'رفض الخادم سجلاً بالدفعة صراحةً — الذرية أسقطت الكل '
              'فلا شيء استقر: ${jsonEncode(item)}',
              serverRefused: true);
        }
      }
      if (!sawDuplicate) {
        // دفعة نظيفة استقرت كاملة — الناجحون حقيقيون لا وهميون.
        pushed += survivors.length;
        return PushOutcome(pushed: pushed, ignoredDuplicates: ignored);
      }
      if (survivors.isEmpty) {
        // كل السجلات مكررة — الدفعة كلها مستقرة من المحاولة الفائتة
        // (الرد المقطوع) فلا توقف دائم ولا إعادة دفع عبثاً.
        return PushOutcome(pushed: pushed, ignoredDuplicates: ignored);
      }
      remaining = survivors;
    }
    // سقف الجولات: خادم يُظهر مكرراً جديداً بكل جولة بلا استقرار —
    // حالة غير محسومة قابلة لإعادة المحاولة لاحقاً (إعادة الإرسال
    // آمنة) لا رفضاً نهائياً ولا دوراناً بلا سقف.
    throw SyncAdapterException(
        'لم تستقر الدفعة بعد $maxPushRounds جولات إعادة — الخادم '
        'يُظهر تكراراً جديداً بكل جولة فلا تتقارب؛ أعد المحاولة لاحقاً '
        '(إعادة الإرسال آمنة — المكرر بهدوء)',
        serverRefused: false);
  }

  Future<SyncHttpResponse> _postBatch(List<SyncEvent> events) async {
    try {
      return await transport.request(SyncHttpRequest(
        method: 'POST',
        url: baseUrl.resolve('/api/batch'),
        headers: _headers,
        body: utf8.encode(batchBody(events)),
      ));
    } on SyncAdapterException {
      rethrow;
    } catch (e) {
      throw SyncAdapterException('فشل النقل أثناء الدفع: $e');
    }
  }

  /// الهبوط الفردي (س333/SA-1): كل سجل طلبه الخاص — استقر أو كان
  /// مكرراً بهدوء أو رُفض صراحة — فلا حالة يعلق فيها الدفع أبداً
  /// مهما شكل رفض الخادم للتكرار على مستوى الدفعة.
  Future<PushOutcome> _pushRecordsIndividually(
      List<SyncEvent> events) async {
    var pushed = 0;
    var ignored = 0;
    for (final e in events) {
      final response = await _postBatch([e]);
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw SyncAdapterException(
            'الخادم رفض الدفع صراحةً (${response.statusCode}) — '
            'الصلاحيات بصفة المرجع (F-136)',
            serverRefused: true);
      }
      if (response.statusCode == 200 || response.statusCode == 204) {
        final decoded = jsonDecode(response.bodyText);
        final items = decoded is Map<String, Object?>
            ? decoded['batch']
            : null;
        if (items is List &&
            items.whereType<Map<String, Object?>>().any(
                (it) => it['status'] == 200 || it['status'] == 204)) {
          pushed++;
        } else {
          throw SyncAdapterException(
              'رد فردي غير معروف لسجل (${e.uuid}): '
              '${response.bodyText.substring(0, response.bodyText.length.clamp(0, 200))}',
              serverRefused: true);
        }
        continue;
      }
      if (response.statusCode == 400 &&
          _isDuplicateMarker(response.bodyText)) {
        ignored++;
        continue;
      }
      throw SyncAdapterException(
          'رفض الخادم السجل ${e.uuid} صراحةً — لا نصف أحداث: '
          '${response.bodyText.substring(0, response.bodyText.length.clamp(0, 200))}',
          serverRefused: true);
    }
    return PushOutcome(pushed: pushed, ignoredDuplicates: ignored);
  }

  /// فلتر السحب بالمفتاح المركب — قيد seq وحده عند البداية (لا تعادل
  /// قبل أول حدث) وقيد التعادل كاملاً بعدها (س333/SA-2).
  String _pullFilter(SyncPullCursor after) {
    final company = companyId.replaceAll("'", '');
    if (after.uuid.isEmpty) {
      return "(company_id='$company' && seq > ${after.seq})";
    }
    final uuid = after.uuid;
    if (!_safeUuidPattern.hasMatch(uuid)) {
      throw SyncAdapterException(
          'مؤشر سحب بuuid غير آمن للفلتر — يُرفض قبل أي طلب فلا حقن '
          'عامل تصفية (DQ-1114)',
          serverRefused: true);
    }
    return "(company_id='$company' && (seq > ${after.seq} "
        "|| (seq = ${after.seq} && uuid > '$uuid')))";
  }

  Uri _pullUri(SyncPullCursor after, int limit) => baseUrl
      .resolve('/api/collections/$eventsCollection/records')
      .replace(queryParameters: <String, String>{
    'filter': _pullFilter(after),
    'sort': 'seq,uuid',
    'perPage': '$limit',
  });

  /// مفتاح الترتيب المركب للمقارنة العددية والمعجمية معاً.
  int _compareKeys(SyncPullCursor a, SyncEvent b) {
    if (a.seq != b.seq) return a.seq.compareTo(b.seq);
    return a.uuid.compareTo(b.uuid);
  }

  @override
  Future<PullBatch> pull(
      {required SyncPullCursor after, int? limit}) async {
    final size = (limit ?? pullPageSize).clamp(1, pullPageSize);
    final SyncHttpResponse response;
    try {
      response = await transport.request(SyncHttpRequest(
          method: 'GET', url: _pullUri(after, size), headers: _headers));
    } on SyncAdapterException {
      rethrow;
    } catch (e) {
      throw SyncAdapterException('فشل النقل أثناء السحب: $e');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw SyncAdapterException(
          'الخادم رفض السحب صراحةً (${response.statusCode}) — '
          'الصلاحيات بصفة المرجع (F-136)',
          serverRefused: true);
    }
    if (response.statusCode != 200) {
      throw SyncAdapterException('السحب فشل (HTTP ${response.statusCode})',
          serverRefused: true);
    }
    late final Map<String, Object?> page;
    try {
      page = jsonDecode(response.bodyText) as Map<String, Object?>;
    } on FormatException {
      throw SyncAdapterException('رد السحب ليس JSON سليماً',
          serverRefused: true);
    }
    final items = (page['items'] as List? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(recordFromJsonStatic)
        .toList();
    // تحقق السحب (س333/SA-3): العزل بالشركة، والترتيب المركب الصاعد،
    // والصفحة تبدأ بعد المؤشر حصراً — لا ثقة عمياء بما يعيده الخادم.
    var previous = after;
    for (var i = 0; i < items.length; i++) {
      final e = items[i];
      if (e.companyId != companyId) {
        throw SyncAdapterException(
            'الخادم سحب حدثاً من شركة أخرى (${e.companyId}) — '
            'انتهاك العزل D-188',
            serverRefused: true);
      }
      if (_compareKeys(previous, e) >= 0) {
        if (i == 0) {
          throw SyncAdapterException(
              'صفحة السحب لا تجاوز المؤشر (${e.seq}, ${e.uuid}) بعد '
              '(${after.seq}, ${after.uuid}) — لا إعادة سحب ما استُهلك '
              '(DQ-1114)',
              serverRefused: true);
        }
        throw SyncAdapterException(
            'صفحة السحب بترتيب منكسر أو مكرر عند (${e.seq}, ${e.uuid}) '
            '— السحب مرتب بالمفتاح المركب عقد F-130 (DQ-1114)',
            serverRefused: true);
      }
      previous = SyncPullCursor(e.seq, e.uuid);
    }
    final next = items.isEmpty
        ? after
        : SyncPullCursor(items.last.seq, items.last.uuid);
    return PullBatch(
      events: items,
      nextCursor: next,
      hasMore: items.length == size,
    );
  }

  @override
  Future<List<SyncEvent>> initialDump() async {
    final all = <SyncEvent>[];
    var cursor = SyncPullCursor.start();
    var pages = 0;
    while (true) {
      final batch = await pull(after: cursor);
      all.addAll(batch.events);
      pages++;
      if (!batch.hasMore) break;
      if (pages >= maxInitialDumpPages) {
        throw SyncAdapterException(
            'تجاوز التفريغ الأولي سقف الصفحات ($maxInitialDumpPages) — '
            'الخادم يرسل صفحات لا تنتهي فلا تعليق بلا سقف (س333/SA-7)',
            serverRefused: true);
      }
      cursor = batch.nextCursor;
    }
    return all;
  }

  @override
  Future<SyncAdapterStatus> status() async {
    var reachable = false;
    String? failure;
    try {
      final response = await transport.request(SyncHttpRequest(
          method: 'GET',
          url: baseUrl.resolve('/api/health'),
          headers: _headers));
      reachable = response.statusCode == 200;
      if (!reachable) {
        failure = 'رد الخادم ${response.statusCode}';
      }
    } catch (e) {
      reachable = false;
      failure = '$e';
    }
    return SyncAdapterStatus(
      adapterId: adapterId,
      deviceId: deviceId,
      companyId: companyId,
      serverReachable: reachable,
      failureDetail: failure,
    );
  }
}
