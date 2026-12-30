import 'package:flutter/material.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'dq_log.dart';
import 'l10n/app_strings.dart';

/// شاشة سجل التدقيق (س456 — الوحدة السابعة من موجة الوحدات بأمر
/// المالك): عارض سجل الأحداث الإلحاقي — القراءة الصرفة لما جرى
/// (الفاعل وزمنه وكيانه وفعله وحمولته المفتوحة للعرض) بلا أي زر
/// كتابة: السجل الأثر لا الأداة (عين شاشة سجل الرقابة س408) —
/// موضعه بلاطة بالإدارة والنظام (عرف القسم — لا خلط بالمالية).
class AuditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const AuditScreen({super.key, required this.db});

  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  List<AuditEventRow>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.db.auditEventsOf();
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _error = null;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'audit.load');
      if (!mounted) return;
      setState(() => _error = '$e${dqTag(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.auditTitle)),
      body: _error != null
          ? Center(child: Text(_error!))
          : _rows == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _rows!.isEmpty
                      ? ListView(children: [
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Center(child: Text(S.auditEmpty)),
                          ),
                        ])
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                          itemCount: _rows!.length,
                          itemBuilder: (context, i) {
                            final e = _rows![i];
                            final when = DateTime.fromMillisecondsSinceEpoch(
                                e.eventAt);
                            final yyyy = when.year.toString();
                            final mm =
                                when.month.toString().padLeft(2, '0');
                            final dd = when.day.toString().padLeft(2, '0');
                            final hh = when.hour.toString().padLeft(2, '0');
                            final mi =
                                when.minute.toString().padLeft(2, '0');
                            return Card(
                              child: ListTile(
                                leading: const Icon(
                                    Icons.fact_check_outlined),
                                title: Text(S.auditEventOf(
                                    e.entityType, e.action)),
                                subtitle: Text(
                                    '$yyyy-$mm-$dd $hh:$mi — '
                                    '${S.auditEntityOf(e.entityId ?? 0)}'
                                    '${e.userId == null ? '' : ' — ${S.auditUserOf(e.userId!)}'}'),
                                trailing: Icon(
                                  Icons.chevron_right_outlined,
                                  color:
                                      Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                                onTap: () => showDialog<void>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: Text(S.auditEventOf(
                                        e.entityType, e.action)),
                                    content: SingleChildScrollView(
                                      child: Text(e.payloadExcerpt),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(dialogContext).pop(),
                                        child: Text(S.storageBackOut),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
