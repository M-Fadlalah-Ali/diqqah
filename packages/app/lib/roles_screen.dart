import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'adaptive.dart';
import 'context_menu.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'session.dart';
import 'user_rows.dart' show UserListRow, fetchUserListRows, roleNameOf;

/// س369 — الموجة المجمّعة نقطة اللغة 3: لسان شاشة الصلاحيات الثنائي
/// بيد الشل — المحرك خرائطُ مفاتيح لا ألسنة، وهنا تُعرّب المفاتيح
/// وتُؤوّل من فهرس l10n (بقيت خرائطُ التسميات بالمجال مجمّدة خطّ أساس
/// لسان مسودات رسائل الحراس التخزينية فقط — واختبار s369 يثبت
/// التطابق بين اللسانين فلا افتراق).
String moduleLabelOf(String key) => switch (key) {
      'parties' => S.moduleLabelParties,
      'items' => S.moduleLabelItems,
      'units' => S.moduleLabelUnits,
      'warehouses' => S.moduleLabelWarehouses,
      'invoices' => S.moduleLabelInvoices,
      'vouchers' => S.moduleLabelVouchers,
      'orders' => S.moduleLabelOrders,
      'receivables' => S.moduleLabelReceivables,
      'delivery' => S.moduleLabelDelivery,
      'boxes' => S.moduleLabelBoxes,
      'ledger' => S.moduleLabelLedger,
      'currencies' => S.moduleLabelCurrencies,
      'roles' => S.moduleLabelRoles,
      'reports' => S.moduleLabelReports,
      'sync' => S.moduleLabelSync,
      'settings' => S.moduleLabelSettings,
      'backup' => S.moduleLabelBackup,
      'followups' => S.moduleLabelFollowups,
      'users' => S.moduleLabelUsers,
      'quotations' => S.moduleLabelQuotations,
      _ => key,
    };

/// تسمية البوابة الفرعية بمفتاحها.
String subGateLabelOf(String key) => switch (key) {
      kPostOthersInvoicesKey => S.subGateLabelPostOthersInvoices,
      kCreateUsersKey => S.subGateLabelCreateUsers,
      kDeactivateUsersKey => S.subGateLabelDeactivateUsers,
      kFinancialReportsKey => S.subGateLabelFinancialReports,
      kHoldReceiptsKey => S.subGateLabelHoldReceipts,
      kApproveHeldReceiptsKey => S.subGateLabelApproveHeldReceipts,
      kItemMovesKey => S.subGateLabelItemMoves,
      kPartyStatementKey => S.subGateLabelPartyStatement,
      _ => key,
    };

/// سطر الإفصاح تحت البوابة الفرعية (إظهار الواقع F-016).
String subGateHintOf(String key) => switch (key) {
      kPostOthersInvoicesKey => S.subGateHintPostOthersInvoices,
      kCreateUsersKey => S.subGateHintCreateUsers,
      kDeactivateUsersKey => S.subGateHintDeactivateUsers,
      kFinancialReportsKey => S.subGateHintFinancialReports,
      kHoldReceiptsKey => S.subGateHintHoldReceipts,
      kApproveHeldReceiptsKey => S.subGateHintApproveHeldReceipts,
      kItemMovesKey => S.subGateHintItemMoves,
      kPartyStatementKey => S.subGateHintPartyStatement,
      _ => '',
    };

/// ملخص أذونات الدور بلسان العرض — «كل الوحدات» أو أسماء وحداته
/// مفصولة بفاصل الفهرس وبواباته الملحقة بعد «+» (س164) — خلافة
/// RolePermissions.summary بالمجال (سابقة س369: التركيب بيد الشل).
String roleSummaryOf(RolePermissions p) {
  if (p.isAll) return S.rolesSummaryAll;
  if (p.keys.isEmpty) return S.rolesSummaryNone;
  final base =
      p.keys.map(moduleLabelOf).join(S.rolesSummarySeparator);
  if (p.subKeys.isNotEmpty) {
    return S.rolesSummaryWithGates(
        base, p.subKeys.map(subGateLabelOf).join(S.rolesSummarySeparator));
  }
  return base;
}

/// شاشة الصلاحيات — الكتابة الكاملة (F-080، دفعة إغلاق النواة س37).
///
/// كانت بالعرض القراءة حصراً (س-94، D-097) بوصف التنفيذ دفعة تالية —
/// وهذه هي الدفعة: الأدوار النمطية الأربعة مزروعة بأذوناتها الافتراضية
/// (D-100 معروض)، وإنشاء أدوار مخصصة وتعديل أذونات أي دور وتعيين الدور
/// للمستخدمين من هنا — والفرض على الشاشة الهيكلية فوري لصاحب الجلسة
/// (بإعادة بنائها) ولبقية المستخدمين عند تبديل الجلسة بكلمة المرور
/// من الإعدادات.
class RolesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const RolesScreen({super.key, required this.db});

  @override
  State<RolesScreen> createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  List<Role>? _roles;
  List<UserListRow>? _users;
  List<String>? _errors;

  @override
  void initState() {
    super.initState();
    // قراءة لحظية واحدة عند الفتح — شاشة إدارية لا تدفق حي ولا مؤقتات
    // (درس CI: أي اشتراك بلا إلغاء محكم يعلق ضخّات الاختبار).
    _reload();
  }

  /// س386/UR-6: القراءة بلا تجزئات كلمات المرور (fetchUserListRows —
  /// بند DG-5) ومحمية try/catch ففشلها رسالة معلنة لا شاشة بلا
  /// حالة (كان النداء العاري يسقط الاستثناء بلا لافتة).
  Future<void> _reload() async {
    try {
      final roles = await widget.db.select(widget.db.roles).get();
      final users = await fetchUserListRows(widget.db);
      if (!mounted) return;
      setState(() {
        _roles = roles;
        _users = users;
        _errors = null;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'roles.reload');
      if (!mounted) return;
      setState(() => _errors = <String>[S.usersListLoadFailed]);
    }
  }

  /// حوار أذونات دور — للإنشاء (اسم فارغ) وللتعديل (الدور القائم).
  /// المربعات على مفاتيح الوحدات بترتيبها، وبواباتها الفرعية (س164)
  /// بقسمها الظاهر، والنجمة «كل الوحدات» تُعرض بهذه الصيغة عند الحفظ
  /// إذا كُلّها مختارة — والنجمة تشمل البوابات فلا مربعٌ يُبدّل لها.
  Future<void> _permissionsDialog({Role? role}) async {
    final nameController = TextEditingController(text: role?.name ?? '');
    final perms =
        role == null ? null : RolePermissions(role.permissions);
    final selected = <String>{...?perms?.keys};
    final selectedSubs = <String>{...?perms?.subKeys};
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(role == null ? S.rolesNewTitle : S.rolesPermissionsOf(role.name)),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                if (role == null)
                  TextField(
                    controller: nameController,
                    decoration:       InputDecoration(
                      labelText: S.rolesNameField,
                      border: OutlineInputBorder(),
                    ),
                  ),
                if (role == null) const SizedBox(height: 8),
                for (final key in moduleKeys)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: selected.contains(key),
                    title: Text(moduleLabelOf(key)),
                    onChanged: (v) => setDialogState(() => v == true
                        ? selected.add(key)
                        : selected.remove(key)),
                  ),
                // س164: البوابات الفرعية — بوابات دقيقة فوق الوحدات
                // تُمنح بيد المالك (D-049) بنص إفصاحها، والنجمة تشملها
                // فمربعاتها معطلة عندها (لا فعل على النجمة).
                if (subGateKeys.isNotEmpty) ...[
                  const Divider(height: 24),
                  Text(S.rolesSpecialGates,
                      style: Theme.of(dialogContext).textTheme.titleSmall),
                  for (final key in subGateKeys)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: perms?.isAll == true ||
                          selectedSubs.contains(key),
                      title: Text(subGateLabelOf(key)),
                      subtitle: Text(subGateHintOf(key)),
                      onChanged: perms?.isAll == true
                          ? null
                          : (v) => setDialogState(() => v == true
                              ? selectedSubs.add(key)
                              : selectedSubs.remove(key)),
                    ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child:       Text(S.stockCountCancelShort),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(role == null ? S.rolesCreateAction : S.rolesSavePermissions),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    // س385 (UR-2 — الدفعة الآلية للصلاحيات 2/4): «لا يُمَس كامل
    // الصلاحيات بيد ناقصة» — فحص بجلسة حية قبل أي كتابة: تعديل دورك
    // أنت، أو منح النجمة/المساس بدور قائم عليها — بيد كامل الوحدات
    // حصراً، برسالة تسمّي الواقع (إظهار الواقع F-016) لا استثناء خام.
    // والمحرك يحرس نفسه بنفسه فما هنا إلا الصدق الظاهر أولاً (نمط ث-12).
    final permissions =
        RolePermissions.format(selected, subs: selectedSubs);
    final session = await loadSession(widget.db);
    final actorFull = session == null || session.permissions.isAll;
    final touchesFull = !actorFull &&
        (RolePermissions(permissions).isAll ||
            (role != null && RolePermissions(role.permissions).isAll));
    final touchesOwn =
        !actorFull && role != null && role.id == session.user.roleId;
    if (!mounted) return;
    if (touchesOwn) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.rolesSelfGuardDenied)));
      return;
    }
    if (touchesFull) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.rolesStarGuardDenied)));
      return;
    }
    try {
      // س164: البوابات الفرعية تُصاغ مع الوحدات (format بsubs) فلا
      // مربعٌ يُحفظ بلا صيغة ولا صيغةٌ تُفقد بوابتها.
      if (role == null) {
        await widget.db.createRole(
          name: nameController.text.trim(),
          permissions: permissions,
        );
      } else {
        await widget.db.updateRolePermissions(role.id, permissions);
      }
      await _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'roles.dialog');
      if (!mounted) return;
      setState(() => _errors = <String>[S.usersCreateRejected(e, dqTag(e))]);
    }
  }

  /// تعيين دور لمستخدم — قائمة الأدوار القائمة حصراً (لا إنشاء من هنا).
  Future<void> _assignRoleDialog(
      UserListRow user, List<Role> roles) async {
    int? chosen = user.roleId;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(S.rolesUserRoleOf(user.name)),
          content: DropdownButton<int>(
            isExpanded: true,
            value: chosen,
            items: [
              for (final role in roles)
                DropdownMenuItem(value: role.id, child: Text(role.name)),
            ],
            onChanged: (id) => setDialogState(() => chosen = id),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child:       Text(S.stockCountCancelShort),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child:       Text(S.rolesAssignAction),
            ),
          ],
        ),
      ),
    );
    if (saved != true || chosen == null || chosen == user.roleId) return;
    // س385 (UR-2): إسناد دور قائم على النجمة، أو تغيير المستخدم دوره
    // هو — بيد كامل الوحدات حصراً (جلسة حية قبل الكتابة، والمحرك
    // يحرس نفسه — رسالة صادقة لا استثناء خام).
    final session = await loadSession(widget.db);
    final actorFull = session == null || session.permissions.isAll;
    final targetFull = !actorFull &&
        RolePermissions(
                roles.firstWhere((r) => r.id == chosen).permissions)
            .isAll;
    final selfAssign = !actorFull && user.id == session.user.id;
    if (!mounted) return;
    if (selfAssign) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.rolesSelfGuardDenied)));
      return;
    }
    if (targetFull) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.rolesStarGuardDenied)));
      return;
    }
    await widget.db.updateUserRole(user.id, chosen!);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final roles = _roles;
    final users = _users;
    return Scaffold(
      appBar: AppBar(
        title:       Text(S.rolesTitle),
        actions: [
          IconButton(
            tooltip: S.rolesNewTitle,
            icon: const Icon(Icons.add),
            onPressed: () => _permissionsDialog(),
          ),
        ],
      ),
      body: ListView(
        // س208 (الدفعة 2 — الاتساق): الهامش الأفقي التكيفي م06 —
        // العريض يتوسّط والضيّق هامشه الأساسي حرفاً.
        padding: EdgeInsets.fromLTRB(
            diqqahAdaptiveHorizontalMargin(context), 12,
            diqqahAdaptiveHorizontalMargin(context), 12),
        children: [
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                  S.rolesSeededNote,
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
          ),
          if (_errors != null) Text(_errors!.join('\n')),
          Text(S.rolesTab, style: Theme.of(context).textTheme.titleMedium),
          if (roles == null)
            const Center(child: CircularProgressIndicator())
          else if (roles.isEmpty)
            // س208: الحالة الفارغة بلسان فعل — الزر موجود بالشريط العلوي.
                  Padding(
              padding: EdgeInsets.all(12),
              child: Text(S.rolesEmptyHint),
            )
          else
            for (final role in roles)
              // س208: النمط الموحد — بطاقة بقائمة سياق س207 بفعاليات
              // المضيف القائمة حصراً (أذونات الدور).
              // س386/UR-6: نسخ المعرّف الداخلي أُزيل — أداة مطوّر
              // لا شأن لها بوجه المالك.
              Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: RecordContextMenu(
                  actions: [
                    RecordContextAction(
                      label: S.rolesPermissionsTitle,
                      icon: Icons.edit_outlined,
                      onSelected: () => _permissionsDialog(role: role),
                    ),
                  ],
                  child: ListTile(
                    leading: const Icon(Icons.shield_outlined),
                    title: Text(role.name),
                    subtitle: Text(
                        S.rolesRowSummary(_users?.where((u) => u.roleId == role.id).length ?? 0, roleSummaryOf(RolePermissions(role.permissions))),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      tooltip: S.rolesEditPermissions,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _permissionsDialog(role: role),
                    ),
                  ),
                ),
              ),
          const Divider(),
          Text(S.rolesUsersTab,
              style: Theme.of(context).textTheme.titleMedium),
          if (users == null)
            const Center(child: CircularProgressIndicator())
          else if (users.isEmpty)
                  ListTile(title: Text(S.rolesNoUsers))
          else
            for (final user in users)
              // س208: النمط الموحد — بطاقة بقائمة سياق س207 بفعاليات
              // المضيف القائمة حصراً (تغيير الدور وإن وُجدت أدوار)،
              // والقائمة الفارغة غلاف شفاف لا تُفتح.
              // س386/UR-6: نسخ المعرّف أُزيل كأخيه بالأدوار، وصف
              // المعطّل معتّم بنيوياً لا لاحقة نصية وحدها.
              Opacity(
                opacity: user.isActive ? 1 : 0.45,
                child: Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: RecordContextMenu(
                    actions: [
                      if (roles != null && roles.isNotEmpty)
                        RecordContextAction(
                          label: S.rolesChangeRole,
                          icon: Icons.manage_accounts_outlined,
                          onSelected: () => _assignRoleDialog(user, roles),
                        ),
                    ],
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(user.name),
                      subtitle: Text(
                          S.rolesUserLine(user.login, roleNameOf(roles, user.roleId), user.isActive ? '' : S.rolesDisabledSuffix),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                        tooltip: S.rolesChangeRole,
                        icon: const Icon(Icons.manage_accounts_outlined),
                        onPressed: roles == null || roles.isEmpty
                            ? null
                            : () => _assignRoleDialog(user, roles),
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
