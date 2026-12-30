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

/// صف سجل التدقيق للعرض — الحمولة مفتوحة لسانها.
class AuditEventRow {
  final int id;
  final int eventAt;
  final int? userId;
  final String entityType;
  final int? entityId;
  final String action;
  final String payloadExcerpt;

  const AuditEventRow({
    required this.id,
    required this.eventAt,
    this.userId,
    required this.entityType,
    this.entityId,
    required this.action,
    required this.payloadExcerpt,
  });
}

/// آخر أحداث التدقيق — الأحدث أولاً (قراءة خالصة فوق الجدول
/// الإلحاقي) — والحمولات المختومة تُفتح للعرض بقصّها لحدود آمنة.
Future<List<AuditEventRow>> auAuditEventsOf(DiqqahDatabase db,
    {int limit = 100}) async {
  final rows = await db.customSelect(
    'SELECT id, event_at, user_id, entity_type, entity_id, action, payload '
    'FROM events ORDER BY id DESC LIMIT ?',
    variables: [Variable.withInt(limit)],
  ).get();
  final out = <AuditEventRow>[];
  for (final r in rows) {
    var excerpt = '';
    try {
      final opened = await db.openLogText(r.data['payload'] as String);
      excerpt = opened.length > 200 ? '${opened.substring(0, 200)}…' : opened;
    } catch (_) {
      // حمولة غير قابلة للفتح (قبل p3 خامّة أو تالفة) — يعرض بيانها
      // الصادق: مقطعها الخام لا سكوت ولا انهيار (قراءة العرض حصراً).
      final raw = r.data['payload'] as String;
      excerpt = raw.length > 200 ? '${raw.substring(0, 200)}…' : raw;
    }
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
