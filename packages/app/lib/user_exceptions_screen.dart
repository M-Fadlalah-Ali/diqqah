import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'l10n/app_strings.dart';
import 'dq_log.dart' show dqTag;
import 'roles_screen.dart' show moduleLabelOf, subGateLabelOf, actionLabelOf;
import 'user_rows.dart' show UserListRow;

/// س409 (ج-2 — كتالوق §9 «الاستثناءات فوق الدور»): شاشة استثناءات
/// المستخدم — من شاشة المستخدمين بيد حامل وحدة الأدوار («بلاطة
/// صلاحيات فلان») — كل بند (وحدة أو بوابة أو فعل) بثلاث حالات:
/// «مثل دوره» الافتراضية تتبع الدور أياً كان، و«منح» تظهر ما ليس
/// بدوره، و«منع» تخفي ما هو فيه — والمنع أقوى من المنح (الجمع ثم
/// الطرح — قرار المالك س6 الثالثة).
///
/// القواعد الصلدة الظاهرة هنا: صاحب النجمة لا يُقيَّد بمنع (البند
/// ممنوع من الاختيار بسطر إفصاح — والمحرك يرفضه DQ-1132)، واستثناءات
/// الجلسة الذاتية لا تُفتح أصلاً (DQ-1131 — الصف بلا زر الباب)،
/// وتعطيل المستخدم لا يمس استثناءاته (تُجمّد معه وتعود بتفعيله).
///
/// الحساب الفعّال لحظي بالتخزين (الدور + المنح − المنع) فلا تخزَّن
/// صيغة جديدة هنا — الشاشة تكتب صفوف الجدول الصغير وتقرؤها حرفاً.
class UserExceptionsScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final UserListRow user;

  const UserExceptionsScreen({super.key, required this.db, required this.user});

  @override
  State<UserExceptionsScreen> createState() => _UserExceptionsScreenState();
}

class _UserExceptionsScreenState extends State<UserExceptionsScreen> {
  /// حالات البنود — الغائب «مثل دوره» (لا صف قيداً).
  Map<String, String> _states = <String, String>{};
  bool? _starTarget;
  List<String>? _errors;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final rows = await widget.db.userPermissionExceptions(widget.user.id);
      final target = await widget.db.roleById(widget.user.roleId);
      if (!mounted) return;
      setState(() {
        _states = {
          for (final (key, state) in rows) key: state,
        };
        _starTarget = RolePermissions(target?.permissions ?? '').isAll;
        _errors = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _errors = <String>[S.userExceptionsLoadFailed]);
    }
  }

  /// حالة البند — «مثل دوره» لغياب الصف.
  String _stateOf(String key) => _states[key] ?? 'inherit';

  Future<void> _save() async {
    try {
      await widget.db.setUserPermissionExceptions(
          widget.user.id, Map.of(_states));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.userExceptionsSaved)));
      await _reload();
    } catch (e) {
      // القواعد الصلدة تظهر برسائلها الودية من فهرس الأخطاء — لا سكوت.
      if (!mounted) return;
      setState(() => _errors = <String>[S.userExceptionsLoadFailed]);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${S.userExceptionsLoadFailed}'
              '${dqTag(e)}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_errors != null) {
      return Scaffold(
        appBar: AppBar(title: Text(S.userExceptionsOf(widget.user.name))),
        body: Center(child: Text(_errors!.first)),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(S.userExceptionsOf(widget.user.name))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(S.userExceptionsIntro,
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
          ),
          // صاحب النجمة: المنع ممنوع بنيوياً (قاعدة س6 الثانية) — سطر
          // إفصاح دائم فوق رؤوسه (إظهار الواقع F-016).
          if (_starTarget == true)
            Text(S.userExceptionsStarNote,
                style: Theme.of(context).textTheme.bodySmall),
          Text(S.userExceptionsUnitsSection,
              style: Theme.of(context).textTheme.titleMedium),
          // الوحدات العشرون — وأفعال وحدتها تحتها منسوقة (تدرج الإجراء
          // س1: الاستثناء بفعل بعينه كالوحدة بعينها — محاسب موسمي منع
          // الكتابة بالسندات دون حجب الوحدة كلها).
          for (final moduleKey in moduleKeys)
            _itemTile(moduleKey, moduleLabelOf(moduleKey),
                isModule: true),
          for (final moduleKey in moduleKeys)
            if (actionKeysFor(moduleKey).isNotEmpty)
              for (final actionKey in actionKeysFor(moduleKey))
                _itemTile(actionKey, actionLabelOf(actionKey),
                    indent: true),
          const Divider(height: 24),
          Text(S.userExceptionsGatesSection,
              style: Theme.of(context).textTheme.titleMedium),
          for (final gateKey in subGateKeys)
            _itemTile(gateKey, subGateLabelOf(gateKey)),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('user_exceptions_save'),
            onPressed: _save,
            child: Text(S.userExceptionsSaveAction),
          ),
          const SizedBox(height: 8),
          Text(S.userExceptionsActionsHint,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  /// صف البند الواحد بثلاث حالاته — النجمة بلا «منع» (قاعدة س6 الثانية
  /// — المعطل بنيوياً لا مخفياً عرف F2) والباقي كله بيد المستعرض.
  Widget _itemTile(String key, String label, {bool isModule = false, bool indent = false}) {
    final state = _stateOf(key);
    final denyDisabled = _starTarget == true;
    return Padding(
      padding: EdgeInsets.only(right: indent ? 24 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isModule) ...[
            const SizedBox(height: 4),
          ],
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            key: ValueKey('user_exception_$key'),
            leading: isModule
                ? const Icon(Icons.widgets_outlined)
                : (indent
                    ? const Icon(Icons.play_arrow_outlined)
                    : const Icon(Icons.add_link_outlined)),
            title: Text(label,
                style: indent
                    ? Theme.of(context).textTheme.bodyMedium
                    : null),
            trailing: SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'inherit',
                  label: Text(S.userExceptionsStateInherit),
                ),
                ButtonSegment(
                  value: 'grant',
                  label: Text(S.userExceptionsStateGrant),
                ),
                ButtonSegment(
                  value: 'deny',
                  label: Text(S.userExceptionsStateDeny),
                ),
              ],
              selected: {state},
              onSelectionChanged: (selection) {
                final next = selection.first;
                if (next == 'deny' && denyDisabled) return;
                setState(() {
                  if (next == 'inherit') {
                    _states.remove(key);
                  } else {
                    _states[key] = next;
                  }
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}
