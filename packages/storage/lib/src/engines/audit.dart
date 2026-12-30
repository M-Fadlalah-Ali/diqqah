/// محرك سجل التدقيق (س456 — الوحدة السابعة من موجة الوحدات بأمر
/// المالك «سننقل موجة الوحدات الجديدة كاملة إلى التنفيذ»): عارضُ
/// سجل الأحداث الإلحاقي للمدير — القراءة الصرفة لما جرى (من/متى/
/// ماذا/لمن) بلا أي زر كتابة: السجل الأثر لا الأداة (عين شاشة سجل
/// الرقابة س408) — والحمولات المختومة تُفتح بلسانها للعرض.
///
/// العقد:
/// - المصدر جدول `events` الإلحاقي (07 §2.3 — حارساه يرفضان تعديله
///   وحذفه DQ-1119/1120) — كل حدث بفاعله وزمنه وكيانه وفعله
///   وحمولته المختومة.
/// - الحمولة المختومة تُفتح للعرض فقط (لسان التدقيق يقرأ ما جرى —
///   لا يُعاد تخزينه) — وحدود العرض آمنة (آخر 200 حرفاً).
/// - القراءة صرفة فوق وحدة الصلاحيات `audit` الحادية والعشرين —
///   المدير حصراً (النجمة) قابل للتفويض بنمط D-049.
library;

import 'package:drift/drift.dart' show Variable;

import '../database.dart';
import '../model_rows.dart' show AuditEventRow;

/// آخر أحداث التدقيق — الأحدث أولاً (قراءة خالصة فوق الجدول
/// الإلحاقي). **بلا فك تشفير بمسار القائمة** (درس جولة س456: فتح
/// AES-GCM زمنٌ حقيقي لا يستقر داخل بيئة الاختبار الوهمية — والقائمة
/// تعرض النوع والفعل والزمن فقط أصلاً) — والفتح بدالة منفصلة
/// [auOpenEventPayload] عند المسّ حصراً.
Future<List<AuditEventRow>> auAuditEventsOf(DiqqahDatabase db,
    {int limit = 100}) async {
  final rows = await db.customSelect(
    'SELECT id, event_at, user_id, entity_type, entity_id, action, payload '
    'FROM events ORDER BY id DESC LIMIT ?',
    variables: [Variable.withInt(limit)],
  ).get();
  final out = <AuditEventRow>[];
  for (final r in rows) {
    final raw = r.data['payload'] as String;
    // المقطع الخام لمعاينة القائمة (مختوم كما خُزّن) — مقصوصاً لحدود
    // آمنة؛ والفتح عند المسّ.
    final excerpt = raw.length > 200 ? '${raw.substring(0, 200)}…' : raw;
    out.add(AuditEventRow(
      id: r.data['id'] as int,
      eventAt: r.data['event_at'] as int,
      userId: r.data['user_id'] as int?,
      entityType: r.data['entity_type'] as String,
      entityId: r.data['entity_id'] as int?,
      action: r.data['action'] as String,
      payloadExcerpt: excerpt,
    ));
  }
  return out;
}

/// فتح حمولة حدث لسانها للعرض — عند المسّ حصراً (زمن حقيقي مقبول
/// لضغطة مستخدم) — والفتح من الجدول بمعرّفه لا من مقطع القائمة
/// المقصوص (درس س458: الحمولة الأطول من 200 حرف تُقص بالمقطع
/// فيفشل فكّها) — والخام غير القابل للفتح يُعرض كما هو (صدق بيان
/// لا سكوت ولا انهيار).
Future<String> auOpenEventPayload(
    DiqqahDatabase db, AuditEventRow row) async {
  try {
    final full = await db.customSelect(
      'SELECT payload FROM events WHERE id = ?',
      variables: [Variable.withInt(row.id)],
    ).getSingle();
    return await db.openLogText(full.data['payload'] as String);
  } catch (_) {
    // حمولة غير قابلة للفتح (قبل p3 خامّة) — بيانها الصادق يُعرض
    // كما هو.
    return row.payloadExcerpt;
  }
}
