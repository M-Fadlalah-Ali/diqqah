import 'package:flutter/material.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';

/// س408 (ج-1 — كتالوق §5/§11-4 بقرار س4): شاشة سجل الرقابة لتغييرات
/// الصلاحيات — «يغلق فوراً»: كل إنشاء دور أو تعديل أذونه (مع علمه) أو
/// تعيين دور لمستخدم يسجل هنا (من/متى/ماذا/لمن) والسجل إلحاقي بحت لا
/// يُعدَّل ولا يُحذف (حارسا القاعدة يرفضانها — DQ-1127/1128).
///
/// تفتح من الشاشة الموحدة (زر شريطها العلوي خلف وحدة الأدوار) — قراءة
/// صرفة بلا أي زر كتابة: السجل الأثر لا الأداة. والتسميات بلسان الشل
/// الثنائي — الأفعال الثلاثة المعروفة حصراً وما عداها يظهر رمزه الخام
/// (صدق بيان لا سكوت عن مجهول)، والتفاصيل بيان خام كما كُتبت.
class PermissionAuditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const PermissionAuditScreen({super.key, required this.db});

  @override
  State<PermissionAuditScreen> createState() => _PermissionAuditScreenState();
}

class _PermissionAuditScreenState extends State<PermissionAuditScreen> {
  List<Map<String, Object?>>? _rows;
  List<String>? _errors;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.db.permissionAuditLog();
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _errors = null;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'audit.load');
      if (!mounted) return;
      setState(() => _errors = <String>[S.usersListLoadFailed]);
    }
  }

  /// تسمية الفعل بلسان الشل — الثلاثة المعروفة حصراً وما عاداها
  /// يظهر رمزه الخام (بيان صادق لا افتراض).
  String _actionLabel(String action) => switch (action) {
        'role_created' => S.auditActionRoleCreated,
        'role_permissions_updated' => S.auditActionRolePermissionsUpdated,
        'user_role_assigned' => S.auditActionUserRoleAssigned,
        _ => action,
      };

  /// الزمن بلسان قصير صادق — تاريخ اليوم ميلادياً (بيان الحدث الرقابي
  /// مقيد بالدقة لا بالتقويم — بيان خام قابل للتدقيق).
  String _dateOf(Object? at) {
    final dt = DateTime.fromMillisecondsSinceEpoch((at as int? ?? 0));
    final two = (int v) => v.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.rolesAuditLogTitle),
      ),
      body: ListView(
        // س208: الهامش الأفقي التكيفي م06 — العريض يتوسّط والضيّق هامشه
        // الأساسي حرفاً.
        padding: EdgeInsets.fromLTRB(
            diqqahAdaptiveHorizontalMargin(context), 12,
            diqqahAdaptiveHorizontalMargin(context), 12),
        children: [
          if (_errors != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_errors!.join('\n')),
            ),
          if (rows == null)
            const Center(child: CircularProgressIndicator())
          else if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                S.rolesAuditLogEmpty,
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final row in rows)
              Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  key: ValueKey('audit_row_${row['id']}'),
                  leading: const Icon(Icons.gavel_outlined),
                  title: Text(_actionLabel('${row['action']}')),
                  subtitle: Text(
                    '${row['target']} · ${row['actor_login'] ?? '-'} · '
                    '${_dateOf(row['at'])}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // التفاصيل بيان خام كما كُتبت — قبل/بعد الأذون والعلم.
                  trailing: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      '${row['details']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
