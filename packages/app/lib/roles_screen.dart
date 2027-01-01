import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'adaptive.dart';
import 'context_menu.dart';
import 'dq_log.dart';
import 'money_field.dart' show AmountField, setAmountMinor;
import 'l10n/app_strings.dart';
import 'permission_audit_screen.dart';
import 'session.dart';
import 'user_exceptions_screen.dart';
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
      // س453 (تنفيذ D-220 — عرف س369: لسان الشل لوحدة الموجة الجديدة).
      'assets' => S.moduleLabelAssets,
      // س454 (تنفيذ D-221): الرواتب والاستحقاقات المتكررة.
      'payroll' => S.moduleLabelPayroll,
      // س455 (تنفيذ D-222): الموازنات التقديرية.
      'budgets' => S.moduleLabelBudgets,
      // س456 (سجل التدقيق): عارض سجل الأحداث.
      'audit' => S.moduleLabelAudit,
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
      // س408 (ج-1 — س369: البوابتان الجديدتان لسانهما بلسان الشل حصراً —
      // خرائط المجال مجمّدة خط أساس فلا يفترق النطاقان).
      kDataExportKey => S.subGateLabelDataExport,
      kPeriodsGateKey => S.subGateLabelPeriods,
      _ => key,
    };

/// س409 (ج-2 — تدرج الإجراء بقرار س1 الشامل): تسمية مفتاح الفعل —
/// لسان الشل حصراً (س369: خرائط المجال مجمّدة خط أساس) — عرضها بسهم
/// أفعال الوحدة بحوار الأذونات وبشاشة الاستثناءات.
String actionLabelOf(String key) => switch (key) {
      kPartiesCreateKey => S.actionPartiesCreate,
      kPartiesEditKey => S.actionPartiesEdit,
      kItemsCreateKey => S.actionItemsCreate,
      kItemsEditKey => S.actionItemsEdit,
      kItemsPriceKey => S.actionItemsPrice,
      kCurrenciesManageKey => S.actionCurrenciesManage,
      kCurrenciesRateKey => S.actionCurrenciesRate,
      kUnitsCreateKey => S.actionUnitsCreate,
      kUnitsEditKey => S.actionUnitsEdit,
      kWarehousesCreateKey => S.actionWarehousesCreate,
      kWarehousesEditKey => S.actionWarehousesEdit,
      kInvoicesCreateKey => S.actionInvoicesCreate,
      kInvoicesEditKey => S.actionInvoicesEdit,
      kInvoicesDeleteKey => S.actionInvoicesDelete,
      kInvoicesPostKey => S.actionInvoicesPost,
      kVouchersCreateKey => S.actionVouchersCreate,
      kVouchersEditKey => S.actionVouchersEdit,
      kVouchersDeleteKey => S.actionVouchersDelete,
      kVouchersPostKey => S.actionVouchersPost,
      kOrdersCreateKey => S.actionOrdersCreate,
      kOrdersEditKey => S.actionOrdersEdit,
      kOrdersDeleteKey => S.actionOrdersDelete,
      kOrdersPostKey => S.actionOrdersPost,
      kQuotationsCreateKey => S.actionQuotationsCreate,
      kQuotationsEditKey => S.actionQuotationsEdit,
      kQuotationsDeleteKey => S.actionQuotationsDelete,
      kQuotationsPostKey => S.actionQuotationsPost,
      kBoxesCreateKey => S.actionBoxesCreate,
      kBoxesDisableKey => S.actionBoxesDisable,
      kLedgerCreateKey => S.actionLedgerCreate,
      kLedgerDeleteKey => S.actionLedgerDelete,
      kLedgerPostKey => S.actionLedgerPost,
      kFollowupsEditKey => S.actionFollowupsEdit,
      kRolesCreateKey => S.actionRolesCreate,
      kRolesEditKey => S.actionRolesEdit,
      kRolesAssignKey => S.actionRolesAssign,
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
      // س408 (ج-1): إفصاحا البوابتين الجديدتين بلسان الشل وحده.
      kDataExportKey => S.subGateHintDataExport,
      kPeriodsGateKey => S.subGateHintPeriods,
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
/// وهذه هي الدفعة: الأدوار النمطية مزروعة بأذوناتها الافتراضية
/// (D-100 معروض)، وإنشاء أدوار مخصصة وتعديل أذونات أي دور وتعيين الدور
/// للمستخدمين من هنا — والفرض على الشاشة الهيكلية فوري لصاحب الجلسة
/// (بإعادة بنائها) ولبقية المستخدمين عند تبديل الجلسة بكلمة المرور
/// من الإعدادات.
///
/// س397 (الدمج بس395 — بأمر المالك «أوافق على الدمج المقترح» ضمن
/// أ-2 المعدَّلة): شاشة واحدة بقسمين — الأدوار والمستخدمون — فُترت
/// من بلاطتي المستخدمين والصلاحيات المتجاورتين بالإدارة والنظام
/// (الشاشتان صارتا واحدة فلا ثانية): قسم الأدوار خلف وحدة roles
/// وقسم المستخدمون خلف وحدة users (أو roles بقدر حاملها القائم
/// قبل الدمج — فقد كان يرى قسمهما ويغيّر أدوارهم) — وقدرات شاشة
/// المستخدمين (س211/D-216) كاملة هنا: الإنشاء ببوابة users.create
/// والحالة (تعطيل/تفعيل بتأكيد صريح) ببوابة users.deactivate والوليد
/// أعري بدور «مستخدم» بلا أي وحدة — وبوابتاها الفرعيتان تفصلان
/// اليدَين كما وثق س211 حرفاً (قراءة خالصة لمن لا بوابة له).
class RolesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س211 (D-216 — انتقلت مع الدمج س397): تكرارات الهاش لكلمة المرور
  /// الأولية — الافتراض العتبة الآمنة، والاختبارات تحقن قيماً صغيرة
  /// بنمط first_run الموثق.
  final int hasherIterations;

  const RolesScreen({
    super.key,
    required this.db,
    this.hasherIterations = PasswordHasher.secureIterations,
  });

  @override
  State<RolesScreen> createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  List<Role>? _roles;
  List<UserListRow>? _users;
  List<String>? _errors;

  /// س409 (ج-2): معرّف مستخدم الجلسة — صفّه بلا مدخل الاستثناءات
  /// أصلاً (قاعدة س6 الأولى: لا أحد يعدّل صلاحياته بيده — ولو المدير).
  int? _selfId;

  /// س397 (الدمج بس395): صلاحيات صاحب الجلسة تحكم القسمين وأزرارهما
  /// — وفراغها «قيد التحميل» فالأزرار معطلة حتى يجيب الدور (الفشل
  /// المغلق — نمط س211/ن-03: لا فعل يُظهر قبل صلاحية).
  RolePermissions? _perms;

  @override
  void initState() {
    super.initState();
    // قراءة لحظية واحدة عند الفتح — شاشة إدارية لا تدفق حي ولا مؤقتات
    // (درس CI: أي اشتراك بلا إلغاء محكم يعلق ضخّات الاختبار).
    _reload();
  }

  /// س386/UR-6 وس211: القراءة بلا تجزئات كلمات المرور (fetchUserListRows
  /// — بند DG-5) ومحمية try/catch ففشلها رسالة معلنة لا شاشة بلا
  /// حالة (كان النداء العاري يسقط الاستثناء بلا لافتة) — وبجلسة
  /// صاحبها صلاحياتٌ تحكم القسمين وأزرارهما معاً (الدمج س397).
  Future<void> _reload() async {
    try {
      final roles = await widget.db.select(widget.db.roles).get();
      final users = await fetchUserListRows(widget.db);
      final session = await widget.db.sessionUser();
      RolePermissions? perms;
      if (session != null) {
        final role = await widget.db.roleOf(session);
        if (role != null) perms = RolePermissions(role.permissions);
      }
      if (!mounted) return;
      setState(() {
        _roles = roles;
        _users = users;
        _perms = perms;
        _selfId = session?.id;
        _errors = null;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'roles.reload');
      if (!mounted) return;
      setState(() => _errors = <String>[S.usersListLoadFailed]);
    }
  }

  /// س211 (D-216 — مع الدمج س397): قدرتان منفصلتان لا واحدة (فصل
  /// الأيدي): بوابة users.create للإنشاء وusers.deactivate للتعطيل
  /// والتفعيل — ومن مُنح الوحدة وحدها يرى قراءةً خالصة، والنجمة تشمل
  /// البوابتين.
  bool get _canCreate => _perms?.allowsSub(kCreateUsersKey) ?? false;
  bool get _canToggle => _perms?.allowsSub(kDeactivateUsersKey) ?? false;

  /// س397: قسم الأدوار خلف وحدة roles — والجلسة الغائبة (بلا مستخدم
  /// جلسة كبذر الاختبار الخالي) تبطيء القسمين معاً كعرف شاشة
  /// المستخدمين قبل دمجها: الأقسام ظاهرة والأزرار معطلة بصلاحيات
  /// الفراغ فلا انكسار ولا وهم حكم.
  bool get _showRolesSection => _perms == null || _perms!.allows('roles');

  /// س397: قسم المستخدمين خلف وحدة users — أو roles بقدر حاملها
  /// القائم قبل الدمج (كان يرى قسمهم بشاشة الصلاحيات ويغيّر أدوارهم)
  /// فلا يفقد حامل الصلاحيات قدره بتغيّر الباب الواحد.
  bool get _showUsersSection =>
      _perms == null || _perms!.allows('users') || _perms!.allows('roles');

  /// حوار أذونات دور — للإنشاء (اسم فارغ) وللتعديل (الدور القائم).
  /// المربعات على مفاتيح الوحدات بترتيبها، وبواباتها الفرعية (س164)
  /// بقسمها الظاهر، والنجمة «كل الوحدات» تُعرض بهذه الصيغة عند الحفظ
  /// إذا كُلّها مختارة — والنجمة تشمل البوابات فلا مربعٌ يُبدّل لها.
  /// س409 (ج-2): وسهم بجانب مربع كل وحدة ذات أفعال يفتح أفعالها
  /// (تدرج الإجراء س1) — والصياغة بformat تلحق مفاتيحها بوحدتها.
  Future<void> _permissionsDialog({Role? role}) async {
    final nameController = TextEditingController(text: role?.name ?? '');
    final perms =
        role == null ? null : RolePermissions(role.permissions);
    final selected = <String>{...?perms?.keys};
    final selectedSubs = <String>{...?perms?.subKeys};
    // س409 (ج-2): الوحدات المفتوحة الأفعال بالحوار (سهم §10).
    final expanded = <String>{};
    // س410 (ج-3): سقف الاعتماد — الفارغ بلا سقف والقيمة رقم صغرى صادق
    // س410 (ج-3): سقف الاعتماد — س472: بلسان الإنسان.
    // س472: بلسان الإنسان بالحقل الموحد (الأساس بخانتين).
    final limitController = TextEditingController();
    if (role?.approvalLimitMinor != null) {
      setAmountMinor(limitController, role!.approvalLimitMinor!, 2);
    }
    // س408 (ج-1 — س3: علم «قراءة فقط» من الحوار ذاته — يُضبط للنمطي
    // والجديد والقائم سواء فتصنع «مراجع مخزون» بيدك بضغطة زر).
    var readOnly = role?.isReadOnly ?? false;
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
                // س408 (ج-1): مفتاح الدور للقراءة فقط — العلم قبل مفاتيح
                // الوحدات (أثره عليها كلها) وبنص إفصاحه.
                SwitchListTile(
                  key: const ValueKey('role_read_only_switch'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: readOnly,
                  title: Text(S.rolesReadOnlyLabel),
                  subtitle: Text(S.rolesReadOnlyHint),
                  onChanged: (v) => setDialogState(() => readOnly = v),
                ),
                // س410 (ج-3 — كتالوق §11-2): سقف اعتماد الدور — فارغ بلا
                // سقف والصفر صانع-مدقق صرف (نمط حد الائتمان بالأطراف).
                AmountField(
                  key: const ValueKey('role_approval_limit_field'),
                  controller: limitController,
                  minorUnits: 2,
                  decoration: InputDecoration(
                    labelText: S.rolesApprovalLimitLabel,
                    helperText: S.rolesApprovalLimitHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const Divider(height: 16),
                // س409 (ج-2 — تدرج الإجراء س1): مفاتيح الوحدات وبجانب
                // مربع كل ذات أفعال سهم يفتح أفعالها (بلا شاشة جديدة —
                // نص الكتالوق §10) — بلا تدرج كل الأفعال (العرف القائم).
                for (final key in moduleKeys) ...[
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: selected.contains(key),
                    title: Row(
                      children: [
                        Expanded(child: Text(moduleLabelOf(key))),
                        if (actionKeysFor(key).isNotEmpty)
                          IconButton(
                            key: ValueKey('role_actions_arrow_$key'),
                            visualDensity: VisualDensity.compact,
                            tooltip: S.rolesActionsArrowHint,
                            icon: Icon(expanded.contains(key)
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down),
                            onPressed: () => setDialogState(() =>
                                expanded.contains(key)
                                    ? expanded.remove(key)
                                    : expanded.add(key)),
                          ),
                      ],
                    ),
                    onChanged: (v) => setDialogState(() => v == true
                        ? selected.add(key)
                        : selected.remove(key)),
                  ),
                  if (expanded.contains(key)) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: Text(S.rolesActionsFullNote,
                          style: Theme.of(dialogContext)
                              .textTheme
                              .bodySmall),
                    ),
                    for (final actionKey in actionKeysFor(key))
                      CheckboxListTile(
                        dense: true,
                        contentPadding:
                            const EdgeInsets.only(right: 24),
                        key: ValueKey('role_action_$actionKey'),
                        value: _actionCheckedOf(key, actionKey, selectedSubs),
                        title: Text(actionLabelOf(actionKey)),
                        onChanged: (perms?.isAll == true ||
                                !selected.contains(key))
                            ? null
                            : (v) => setDialogState(
                                () => _toggleActionOf(key, actionKey,
                                    v == true, selectedSubs)),
                      ),
                  ],
                ],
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
    // س486 (UR-3): بلوغ النجمة قرار صريح — اختيار كل الوحدات يمنح كل
    // البوابات الفرعية وما يشترط كامل الوحدات صامتاً فصار بابه تأكيداً
    // يسمّي ما يُمنح (لا يفاجأ المدير بدور مؤشَّر الوحدات كلها يصنع
    // مديراً).
    final permissions =
        RolePermissions.format(selected, subs: selectedSubs);
    if (RolePermissions(permissions).isAll) {
      if (!mounted) return;
      final granted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(S.rolesStarConfirmTitle),
          content: Text(S.rolesStarConfirmBody),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(S.stockCountCancelShort)),
            FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(S.rolesStarConfirmAction)),
          ],
        ),
      );
      if (granted != true) return;
    }
    // س385 (UR-2 — الدفعة الآلية للصلاحيات 2/4): «لا يُمَس كامل
    // الصلاحيات بيد ناقصة» — فحص بجلسة حية قبل أي كتابة: تعديل دورك
    // أنت، أو منح النجمة/المساس بدور قائم عليها — بيد كامل الوحدات
    // حصراً، برسالة تسمّي الواقع (إظهار الواقع F-016) لا استثناء خام.
    // والمحرك يحرس نفسه بنفسه فما هنا إلا الصدق الظاهر أولاً (نمط ث-12).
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
      // س408 (ج-1): والعلم يسافر معها بنداء واحد (س3).
      int? parsedLimit() {
        final text = limitController.text.trim();
        if (text.isEmpty) return null;
        return parseMoneyMinor(text, 2, fallback: -1);
      }
      if (role == null) {
        await widget.db.createRole(
          name: nameController.text.trim(),
          permissions: permissions,
          readOnly: readOnly,
          approvalLimitMinor: parsedLimit(),
        );
      } else {
        await widget.db.updateRolePermissions(
            role.id, permissions,
            readOnly: readOnly,
            approvalLimitMinor: parsedLimit());
      }
      await _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'roles.dialog');
      if (!mounted) return;
      setState(() => _errors = <String>[S.usersCreateRejected(e, dqTag(e))]);
    }
  }

  /// س409 (ج-2): هل فعل الوحدة مختار بالحوار؟ — النجمة كل شيء،
  /// وبلا مفاتيح أفعال مدرجة = كلها (العرف القائم فتُعرض مختارة)،
  /// ومع مدرج بعضها = المدرج حصراً.
  bool _actionCheckedOf(
      String moduleKey, String actionKey, Set<String> selectedSubs) {
    final known = actionKeysFor(moduleKey);
    final listed = known.where(selectedSubs.contains).toList();
    if (listed.isEmpty) return true;
    return selectedSubs.contains(actionKey);
  }

  /// س409 (ج-2): قلب مفتاح الفعل — من الكامل الضمني يتحقق التدرج
  /// بإثبات البقية ونزع المطلوب، وباكتمال المدرج كلها يعود الكامل
  /// الضمني (توحيد الصيغة — بلا تدرج = كل الأفعال).
  void _toggleActionOf(String moduleKey, String actionKey,
      bool check, Set<String> selectedSubs) {
    final known = actionKeysFor(moduleKey);
    final listed = known.where(selectedSubs.contains).toList();
    if (check) {
      if (!selectedSubs.contains(actionKey)) {
        selectedSubs.add(actionKey);
        if (known.every(selectedSubs.contains)) {
          known.forEach(selectedSubs.remove);
        }
      }
    } else {
      if (selectedSubs.contains(actionKey)) {
        selectedSubs.remove(actionKey);
      } else if (listed.isEmpty) {
        selectedSubs.addAll(known);
        selectedSubs.remove(actionKey);
      }
    }
  }

  /// س409 (ج-2 — كتالوق §9): فتح شاشة استثناءات المستخدم — بيد
  /// حامل وحدة الأدوار («بلاطة صلاحيات فلان») — ولا تفتح لصف الجلسة
  /// ذاته أصلاً (المحرك يرفضها DQ-1131 واجهةً لا تعرضها بيدًا أصلاً).
  Future<void> _openUserExceptions(UserListRow user) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => UserExceptionsScreen(db: widget.db, user: user)));
    await _reload();
  }

  /// س409 (ج-2): هل الصف لغير الجلسة؟ — شرط ظهور مدخل الاستثناءات.
  bool _canExcept(UserListRow user) => user.id != _selfId;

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
    // س486 (UR-4): التأكيد يسمّي الدورين — أثر التغيير فوري على صلاحيات
    // صاحبه فلا يقع بنقرة قصدُها التجربة (والمحرك يحرس آخر مدير).
    final targetRole = roles.firstWhere((r) => r.id == chosen);
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.rolesChangeConfirmTitle),
        content: Text(S.rolesChangeConfirmBody(user.name, targetRole.name)),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(S.stockCountCancelShort)),
          FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(S.rolesAssignAction)),
        ],
      ),
    );
    if (confirmed != true) return;
    // س385 (UR-2): إسناد دور قائم على النجمة، أو تغيير المستخدم دوره
    // هو — بيد كامل الوحدات حصراً (جلسة حية قبل الكتابة، والمحرك
    // يحرس نفسه — رسالة صادقة لا استثناء خام).
    final session = await loadSession(widget.db);
    final actorFull = session == null || session.permissions.isAll;
    final targetFull = !actorFull && RolePermissions(targetRole.permissions).isAll;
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
    // س486 (UR-4): الفشل رسالة لا استثناء خام يهدم القائمة (المحرك
    // يرفض آخر مدير ينزع نفسه برسالته الصادقة).
    try {
      await widget.db.updateUserRole(user.id, chosen!);
    } catch (e) {
      await dqLog(widget.db, e, context: 'roles.assign');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.rolesAssignFailed(dqTag(e)))));
      return;
    }
    await _reload();
  }

  /// س211 (D-216 — انتقلت مع الدمج س397): حوار «مستخدم جديد» —
  /// الولادة بأقل امتياز: دور «مستخدم» بلا أي وحدة وإلزام تغيير الكلمة
  /// عند أول جلسة، وتفرد الدخول قيد القاعدة ذاته فالتكرار يُرفض
  /// برسالته.
  /// س486 (UR-5): الحوار يملك متحكماته وتحققه — [_CreateUserDialog]
  /// يتحقق داخل الحوار قبل إغلاقه فالمدخلات لا تضيع بعد اليوم (كانت
  /// تُفحص بعد الفتح فتصحب الأربعة إلى النسيان)، والاسم يُنقَّى واسم
  /// الدخول يُطبَّع صغيراً عند الحفظ، وخطأ كل حقل تحت حقه (نمط أول
  /// تشغيل س480/FR-2). والمتحكمات تُتلف مع خروج الحوار من الشجرة
  /// (بعد اكتمال أنيميون رحيله) لا بيد method الشاشة قبل أوانه — درس
  /// سباق التخلص المبكر بحوارات المستودعات والتسليم بهذه الجولة نفسها.
  Future<void> _createUserDialog() async {
    final saved = await showDialog<_NewUserInput>(
      context: context,
      builder: (dialogContext) => const _CreateUserDialog(),
    );
    if (saved == null) return;
    final trimmedName = sanitizeFreeName(saved.name.trim());
    final trimmedLogin = saved.login.trim().toLowerCase();
    try {
      final salt = PasswordHasher.newSalt();
      // س219: التجزئة بعزل الخلفية — لا تجميد واجهة عند إنشاء مستخدم
      // (عقد قابلية الإرسال س218 بالمدار ذاته: الإغلاق قيم بسيطة حصراً).
      final hash = await PasswordHasher.hashInBackground(
          saved.password, salt, iterations: widget.hasherIterations);
      await widget.db.createUser(
        name: trimmedName,
        login: trimmedLogin,
        passwordHash:
            PasswordHasher.formatStored(salt, hash, widget.hasherIterations),
      );
      await _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.usersCreatedDone(trimmedName))),
      );
    } catch (e) {
      await dqLog(widget.db, e, context: 'users.create');
      if (!mounted) return;
      setState(() => _errors = <String>[S.usersCreateRejected(e, dqTag(e))]);
    }
  }

  /// س211 (D-216 — انتقلت مع الدمج س397): التعطيل والتفعيل بطيّ الحالة
  /// — والرفض بالرسالة العربية للحماية الثلاث (الجلسة الحالية/آخر
  /// نشط/النجمة) كما يصوغها التخزين.
  /// س386/UR-6: التعطيل بتأكيد صريح أولاً — كان بنقرة واحدة فصار
  /// بنافذة تسمّي صاحبها وأثرها (التفعيل بابه مباشر لا يستحق حاجزاً).
  Future<void> _toggleActive(UserListRow user) async {
    if (user.isActive) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title:       Text(S.usersDisableAction),
          content:       Text(S.usersDisableConfirmBody(user.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child:       Text(S.stockCountCancelShort),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child:       Text(S.usersDisableAction),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }
    try {
      await widget.db.setUserActive(user.id, !user.isActive);
      await _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(user.isActive
            ? S.usersDisabledDone(user.name)
            : S.usersEnabledDone(user.name))),
      );
    } catch (e) {
      await dqLog(widget.db, e, context: 'users.toggle');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.usersDisableRejected(e, dqTag(e)))),
      );
    }
  }

  /// س408 (ج-1 — كتالوق §5/§11-8): إعادة تعيين كلمة المرور بيد
  /// المدير — كلمة مؤقتة جديدة يصوغها الهاش بالواجهة (نمط first_run
  /// كالولادة)، وراية «إلزام التغيير عند أول دخول» ترفعها التخزين
  /// فلا تبقى كلمة المدير كلمة العمل. الباب وحدة المستخدمين (المدير
  /// الافتراضي حاملها) والحقلان متطابقان إلزاماً قبل أي كتابة.
  /// س486 (UR-5 عائلتها): الحوار يملك متحكماته — [_ResetPasswordDialog]
  /// يتحقق داخل الحوار (التطابق إلزام قبل أي كتابة — كان يُقال لاحقاً
  /// بشريط خارج الحوار)، ومتحكماته كانت تُتسرَّب بلا تخلص فصارت تُتلف
  /// مع خروجه من الشجرة.
  Future<void> _resetPasswordDialog(UserListRow user) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => const _ResetPasswordDialog(),
    );
    if (saved == null || saved.isEmpty) return;
    try {
      // س219: التجزئة بعزل الخلفية — نمط الولادة ذاته حرفاً.
      final salt = PasswordHasher.newSalt();
      final hash = await PasswordHasher.hashInBackground(
          saved, salt, iterations: widget.hasherIterations);
      await widget.db.resetUserPassword(
        userId: user.id,
        newPasswordHash:
            PasswordHasher.formatStored(salt, hash, widget.hasherIterations),
      );
      await _reload();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.usersResetPasswordDone(user.name))),
      );
    } catch (e) {
      await dqLog(widget.db, e, context: 'users.reset_password');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.usersDisableRejected(e, dqTag(e)))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final roles = _roles;
    final users = _users;
    return Scaffold(
      appBar: AppBar(
        // س397 (الدمج بس395): الشاشة الواحدة بقسميها — الأدوار
        // والمستخدمون — فالعنوان صادق عنها معاً (بلاطتا الدخول كلٌ
        // بابها واسمها القائم بمجموعتها).
        title:       Text(S.rolesUsersMergedTitle),
        actions: [
          // س408 (ج-1): سجل الرقابة — زر قسم الأدوار بلسان فعله
          // (السجل قراءة صرفة لكل تغييرات الصلاحيات).
          if (_showRolesSection)
            IconButton(
              tooltip: S.rolesAuditLogTitle,
              icon: const Icon(Icons.gavel_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      PermissionAuditScreen(db: widget.db),
                ),
              ),
            ),
          if (_showRolesSection)
            IconButton(
              tooltip: S.rolesNewTitle,
              icon: const Icon(Icons.add),
              onPressed: () => _permissionsDialog(),
            ),
          // س211 (D-216 — مع الدمج س397): زر إنشاء المستخدم ببابه
          // الفرعي — والصلاحية الفارغة تعطّله (الفشل المغلق).
          if (_showUsersSection)
            IconButton(
              tooltip: S.usersNewTitle,
              icon: const Icon(Icons.person_add_alt_outlined),
              onPressed: _canCreate ? () => _createUserDialog() : null,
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
          if (_errors != null) Text(_errors!.join('\n')),
          // ═══ س397: القسم الأول — الأدوار (خلف وحدة roles) ═══
          if (_showRolesSection) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                    S.rolesSeededNote,
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            ),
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
          ],
          // ═══ س397 (الدمج بس395): القسم الثاني — المستخدمون (خلف
          // وحدة users أو roles بقدر حاملها) بقدرات شاشة المستخدمين
          // كاملة: الإرشاد والإفصاح والإنشاء والحالة وتغيير الدور ═══
          if (_showUsersSection) ...[
            if (_showRolesSection) const Divider(),
            Text(S.rolesUsersTab,
                style: Theme.of(context).textTheme.titleMedium),
            // س211 (D-216 — مع الدمج س397): بطاقة الإرشاد الثلاثي —
            // الوليد أعري، الجلسة محمية، كامل الوحدات بيد كاملة —
            // بلسان القسم الواحد بعد الدمج.
            Card(
              margin: const EdgeInsets.only(top: 8, bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                    S.usersIntroNote(kBareUserRoleName),
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            ),
            // س386/UR-6: سبب الزرين المعطّلين معلن بباب بوابته — رسالة
            // تسمّي الحقيقة لا صمت (إظهار الواقع F-016)، وقرّاء الشاشة
            // يجدونها نصاً لا رمزاً غامضاً.
            if (!_canCreate)
              Text(S.gateNeededReason(subGateLabelOf(kCreateUsersKey)),
                  style: Theme.of(context).textTheme.bodySmall),
            if (!_canToggle)
              Text(S.gateNeededReason(subGateLabelOf(kDeactivateUsersKey)),
                  style: Theme.of(context).textTheme.bodySmall),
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
                // س211: صفه الكامل (سطر المستخدمين الأربعة) بمفتاحه
                // البنيوي user_row_ الشأن بالاختبار.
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
                        // س408 (ج-1): إعادة تعيين كلمة المرور — فعل
                        // إداري من قائمة السياق كأخواته.
                        RecordContextAction(
                          label: S.usersResetPasswordTitle,
                          icon: Icons.password_outlined,
                          onSelected: () => _resetPasswordDialog(user),
                        ),
                        // س409 (ج-2): استثناءات المستخدم فوق دوره —
                        // بلاطة «صلاحيات فلان» (§9) لغير صف الجلسة فقط.
                        if (_canExcept(user))
                          RecordContextAction(
                            label: S.userExceptionsTitle,
                            icon: Icons.tune_outlined,
                            onSelected: () => _openUserExceptions(user),
                          ),
                      ],
                      child: ListTile(
                        key: ValueKey('user_row_${user.id}'),
                        leading: const Icon(Icons.person_outline),
                        title: Text(user.name),
                        subtitle: Text(
                            S.usersRowLine(user.login, roleNameOf(roles, user.roleId), user.isActive ? '' : S.rolesDisabledSuffix, user.mustChangePassword ? S.usersMustChangeSuffix : ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        // س397: زرا الصف كلاهما — تعيين الدور (عرف س208
                        // بشاشة الصلاحيات) والحالة (س211 بشاشة المستخدمين)
                        // فالدمج يضمّ قدرَيهما بالصف الواحد.
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: S.rolesChangeRole,
                              icon: const Icon(
                                  Icons.manage_accounts_outlined),
                              onPressed: roles == null || roles.isEmpty
                                  ? null
                                  : () => _assignRoleDialog(user, roles),
                            ),
                            IconButton(
                              tooltip: S.usersResetPasswordTitle,
                              icon: const Icon(Icons.password_outlined),
                              key: ValueKey('user_reset_password_${user.id}'),
                              onPressed: () => _resetPasswordDialog(user),
                            ),
                            // س409 (ج-2): زر الاستثناءات بصف غير الجلسة
                            // (مفتاحه البنيوي user_exceptions_ الشأن
                            // بالاختبار — والصف الذاتي بلا زر أصلاً).
                            if (_canExcept(user))
                              IconButton(
                                tooltip: S.userExceptionsTitle,
                                icon: const Icon(Icons.tune_outlined),
                                key: ValueKey(
                                    'user_exceptions_${user.id}'),
                                onPressed: () =>
                                    _openUserExceptions(user),
                              ),
                            IconButton(
                              tooltip: user.isActive
                                  ? S.usersDisableAction
                                  : S.usersEnableAction,
                              icon: Icon(user.isActive
                                  ? Icons.block_outlined
                                  : Icons.check_circle_outline),
                              onPressed: _canToggle
                                  ? () => _toggleActive(user)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

/// س486 (UR-5): مدخلات حوار «مستخدم جديد» — قيم بسيطة تُعبر حدود
/// الحوار فلا يبقى للمتحكمات ذكر خارجه (متحكماته تُتلف مع خروجه من
/// الشجرة بعد اكتمال أنيمييون رحيله — لا بيد method الشاشة قبل أوانه،
/// درس سباق التخلص المبكر بحوارات المستودعات والتسليم بهذه الجولة).
class _NewUserInput {
  const _NewUserInput(this.name, this.login, this.password);
  final String name;
  final String login;
  final String password;
}

/// س486 (UR-5): حوار «مستخدم جديد» — يملك متحكماته وتحققه: التحقق
/// داخل الحوار قبل إغلاقه فالمدخلات لا تضيع (كانت تُفحص بعد الفتح
/// فتصحب الأربعة إلى النسيان)، وخطأ كل حقل تحت حقه (نمط أول تشغيل
/// س480/FR-2).
class _CreateUserDialog extends StatefulWidget {
  const _CreateUserDialog();

  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
  final _name = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _nameError;
  String? _loginError;
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    // الحوار يُتلف متحكماته بانتهاء رحيله — لا تسريب ولا سباق.
    _name.dispose();
    _login.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(S.usersNewTitle),
      content: SizedBox(
        width: 420,
        child: ListView(
          shrinkWrap: true,
          children: [
            TextField(
              controller: _name,
              decoration: InputDecoration(
                labelText: S.usersDisplayName,
                errorText: _nameError,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _login,
              decoration: InputDecoration(
                labelText: S.usersLoginName,
                errorText: _loginError,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: S.usersInitialPassword,
                errorText: _passwordError,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirm,
              obscureText: true,
              decoration: InputDecoration(
                labelText: S.usersConfirmPassword,
                errorText: _confirmError,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              S.usersNewRoleNote(kBareUserRoleName),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.stockCountCancelShort),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(S.usersCreateAction),
        ),
      ],
    );
  }

  void _submit() {
    setState(() {
      _nameError = _name.text.trim().isEmpty ? S.usersDisplayName : null;
      _loginError = _login.text.trim().isEmpty ? S.usersLoginName : null;
      _passwordError = _password.text.isEmpty ? S.usersInitialPassword : null;
      _confirmError = _password.text.isNotEmpty && _confirm.text != _password.text
          ? S.usersConfirmMismatch
          : null;
    });
    if (_nameError != null ||
        _loginError != null ||
        _passwordError != null ||
        _confirmError != null) {
      return;
    }
    Navigator.of(context).pop(_NewUserInput(
        _name.text.trim(), _login.text.trim(), _password.text));
  }
}

/// س486 (UR-5 عائلتها): حوار إعادة تعيين كلمة المرور — يملك
/// متحكماته وتحققه: التطابق إلزام قبل أي كتابة وخطؤه تحت حقه داخل
/// الحوار (كان يُقال لاحقاً بشريط خارج الحوار بعد فقده)، ومتحكماته
/// كانت تُتسرَّب بلا تخلص (س408) فصارت تُتلف مع خروجه من الشجرة.
class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog();

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(S.usersResetPasswordTitle),
      content: SizedBox(
        width: 420,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(S.usersResetPasswordNote),
            const SizedBox(height: 8),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: S.usersResetPasswordField,
                errorText: _passwordError,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirm,
              obscureText: true,
              decoration: InputDecoration(
                labelText: S.usersResetPasswordConfirmField,
                errorText: _confirmError,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.stockCountCancelShort),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(S.usersResetPasswordAction),
        ),
      ],
    );
  }

  void _submit() {
    setState(() {
      _passwordError = _password.text.isEmpty
          ? S.usersResetPasswordField
          : null;
      _confirmError = _password.text.isNotEmpty &&
              _confirm.text != _password.text
          ? S.usersResetPasswordMismatch
          : null;
    });
    if (_passwordError != null || _confirmError != null) return;
    Navigator.of(context).pop(_password.text);
  }
}
