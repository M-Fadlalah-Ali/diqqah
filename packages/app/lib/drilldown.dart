import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'doc_labels.dart';
import 'dq_log.dart';
import 'invoices_screen.dart' show InvoiceDetailScreen;
import 'items_screen.dart' show ItemEditScreen;
import 'parties_screen.dart' show PartyEditScreen;
// س330: أجسام الكشوف وشريط الطباعة ببيتها الموحد (statement_views)
// وdrilldown يعيد تصديرها فمستوردوه القائمون لا ينكسرون — مصدر
// واحد للشاشات الكاملة ولوجه «كشف الحساب» أعلى البطاقات.
import 'statement_views.dart';

export 'statement_views.dart';
import 'reports_screen.dart'
    show MovementView, InventoryView, formatMinorAmount;
import 'l10n/app_strings.dart';

// ═══════════════════════════════════════════════════════════════════
// دفعة (13) الروابط التفرعية (س-143..س-147/D-135..D-137)
//
// المبدأ المؤسسي (س-143/D-135) بلفظ المالك «ثالثاً موافق» على «كل اسم
// تقرأه في أي شاشة يصير مدخلاً»: كل اسم صنف أو حساب أو طرف يظهر في أي
// شاشة يصير نقرةً تفتح بطاقته وتفاصيلها — وتلزِم كل شاشة قادمة.
//
// هنا ورقة الصنف من مواضعها الخمسة (س-144/D-136) وورقة الطرف من الذمم
// (س-147) وكشف الحساب وكشف الطرف وحركة المادة وقوائم مستندات الطرف —
// كلها قراءات خالصة من المرحّل حصراً بلا حساب جديد.
// ═══════════════════════════════════════════════════════════════════

/// س-144/D-136: ورقة الصنف — النقر على اسم الصنف في أي موضع من مواضعه
/// الخمسة يفتح ورقة خياراته: بطاقة الصنف (للتعديل) وحركة المادة
/// ومبيعاته ومشترياته ورصيده في المخزون.
///
/// س366 (الموجة المجمّعة — دفعة الأمان نقطة 1): العرض مربوط بالصلاحية
/// — الورقة بيد وحدة الأصناف، ومن لا يملكها يرى رسالة لا صمت (F-016)
/// ولا تُفتح الورقة أصلاً (كانت تُفتح لكل من يصل إليها من سطر فاتورة
/// أو تقرير بلا صلاحية أصناف). والجلسة الصريحة وحدها لا ارتداد العرض
/// (عرف س332) — والجلسة الخالية تمر (الجهاز الواحد). وكل بلاطة داخل
/// الورقة تفتح ببابها: القلم بالأصناف، والحركة ببوابتها الفرعية،
/// والمبيعات والمشتريات بوحدة التقارير (محتواها تقارير)، ورصيد
/// المخزون بيانات الصنف فلا باب فوق الأصناف.
Future<void> showItemSheet(
  BuildContext context,
  DiqqahDatabase db,
  int itemId,
  String itemLabel, {
  // س375 (دفعة الصقل 8): إبلاغ الحاضن عند العودة من التفرّع — فقد
  // تغيّر البيان بيد الورقة أو بدربٍ منها (ترحيل فاتورة من قائمة
  // طرفه) فتجدد الحاضنة قراءتها عند كل عودة (إظهار الواقع F-016).
  Future<void> Function()? onEdited,
}) async {
  final perms = await db.sessionPermissions();
  if (!context.mounted) return;
  if (perms != null && !perms.allows('items')) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(S.drillItemCardViewDenied)),
    );
    return;
  }
  final canEdit = perms?.allows('items') ?? true;
  final canMoves = perms == null || roleCanViewItemMoves(perms);
  final canTrade = perms?.allows('reports') ?? true;
  return showModalBottomSheet<void>(
    context: context,
    // س366: سطور الإفصاح تطيل الورقة — فتمريرها يحمي الشاشة الصغيرة
    // من التجاوز (المحتوى كله يبقى مرئياً بالتمرير).
    builder: (sheetContext) {
      // س375: مساعد الفتح الموحد — إغلاق الورقة ثم الفتح عبر نافذة
      // الشاشة الأم (س372) ثم إبلاغ الحاضن عند العودة — والتجديد أقصى
      // جهد: فشل قراءة الحاضن يظهر بلسانه الودّي (س374) لا استثناء
      // يُعلّق الفتح هنا.
      Future<void> openTile(WidgetBuilder buildScreen) async {
        Navigator.of(sheetContext).pop();
        if (!context.mounted) return;
        await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: buildScreen));
        try {
          await onEdited?.call();
        } catch (_) {}
      }

      return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(S.drillItemOf(itemLabel),
                  style: Theme.of(sheetContext).textTheme.titleMedium),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title:       Text(S.drillItemCardEdit),
              // س366: القلم معطَّل لا مخفي بسطر إفصاح — إظهار الواقع F-016.
              enabled: canEdit,
              subtitle: canEdit ? null : Text(S.drillEditDenied),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                // س366: الحماية المزدوجة — فحص الجلسة فحصاً جديداً قبل فتح
                // شاشة التعديل، فالصلاحية قد تسقط بعد فتح الورقة، والفشل
                // رسالة لا صمت.
                final fresh = await db.sessionPermissions();
                if (fresh != null && !fresh.allows('items')) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(S.drillEditDenied)),
                  );
                  return;
                }
                // س373 (دفعة الصقل 6 — استعلام الثِّقال): قراءة صف
                // الصنف بمفتاحه لا الجدول كاملاً — كانت القائمة كلها
                // تُحمَّل لانتقاء صف واحد فثقلت كل نقرة على بيانات
                // كبيرة (مثال المراجعة).
                final item = await db.itemById(itemId);
                if (item == null) {
                  // س372: الهدف قد يُحذف من جلسة أخرى بين فتح الورقة
                  // والنقر — فشل الفتح رسالة لا صمت (F-016).
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(S.drillEditItemGone)),
                  );
                  return;
                }
                // س372 (دفعة الصقل 5 — سباق إغلاق الورقة): الفتح عبر
                // نافذة الشاشة الأم لا نافذة الورقة — القراءة بعد
                // الإغلاق قد تعقب موت سياق الورقة (قاعدة كبيرة =
                // قراءة أبطأ) فيُبتلع الفتح بلا شاشة ولا رسالة،
                // ونافذة الأم باقية حية فوقها الورقة وكل مساراتها.
                if (!context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ItemEditScreen(db: db, existing: item),
                  ),
                );
                // س375: العودة من التعديل تجدد قراءة الحاضن (أقصى جهد).
                try {
                  await onEdited?.call();
                } catch (_) {}
              },
            ),
            ListTile(
              leading: const Icon(Icons.swap_vert_outlined),
              title:       Text(S.drillItemMovement),
              enabled: canMoves,
              subtitle: canMoves
                  ? null
                  : Text(S.drillTileDenied(S.drillItemMovement)),
              onTap: canMoves
                  ? () => openTile(
                      (_) => ItemStockMovesScreen(
                          db: db, itemId: itemId, itemLabel: itemLabel),
                    )
                  : null,
            ),
            ListTile(
              leading: const Icon(Icons.trending_up),
              title:       Text(S.drillHisSales),
              enabled: canTrade,
              subtitle: canTrade
                  ? null
                  : Text(S.drillTileDenied(S.drillHisSales)),
              onTap: canTrade
                  ? () => openTile(
                      (_) => MovementView(
                        db: db,
                        sales: true,
                        isolatedItemId: itemId,
                        isolatedItemName: itemLabel,
                      ),
                    )
                  : null,
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart_outlined),
              title:       Text(S.drillHisPurchases),
              enabled: canTrade,
              subtitle: canTrade
                  ? null
                  : Text(S.drillTileDenied(S.drillHisPurchases)),
              onTap: canTrade
                  ? () => openTile(
                      (_) => MovementView(
                        db: db,
                        sales: false,
                        isolatedItemId: itemId,
                        isolatedItemName: itemLabel,
                      ),
                    )
                  : null,
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title:       Text(S.drillItsStockBalance),
              onTap: () => openTile(
                (_) => InventoryView(
                  db: db,
                  isolatedItemId: itemId,
                  isolatedItemName: itemLabel,
                ),
              ),
            ),
          ],
        ),
      ),
      );
    },
  );
}

/// س-147/D-135: ورقة الطرف — النقر على الطرف في الذمم يفتح بطاقته
/// للتعديل وقوائم فواتيره وسنداته وكشف حسابه.
///
/// س366 (الموجة المجمّعة — دفعة الأمان نقطة 1): العرض مربوط بالصلاحية
/// — الورقة بيد وحدة الأطراف ومن لا يملكها يرى رسالة لا صمت ولا تُفتح
/// الورقة. وكل بلاطة ببابها: القلم بالأطراف، والفواتير بالفواتير،
/// والسندات بالسندات، وكشف الحساب ببوابته الفرعية الملحقة (جد لا سلب)
/// — والمعطَّل منها معطَّل لا مخفي بسطر إفصاح (F-016).
Future<void> showPartySheet(
  BuildContext context,
  DiqqahDatabase db,
  int partyId,
  String partyName, {
  // س375 (دفعة الصقل 8): إبلاغ الحاضن عند العودة من التفرّع — فقد
  // تغيّر البيان بيد الورقة أو بدربٍ منها (ترحيل فاتورة من قائمة
  // فواتيره) فتجدد الحاضنة قراءتها عند كل عودة (F-016).
  Future<void> Function()? onEdited,
}) async {
  final perms = await db.sessionPermissions();
  if (!context.mounted) return;
  if (perms != null && !perms.allows('parties')) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(S.drillPartyCardViewDenied)),
    );
    return;
  }
  final canEdit = perms?.allows('parties') ?? true;
  final canInvoices = perms?.allows('invoices') ?? true;
  final canVouchers = perms?.allows('vouchers') ?? true;
  final canStatement =
      perms == null || roleCanViewPartyStatement(perms);
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      // س375: مساعد الفتح الموحد — إغلاق الورقة ثم الفتح عبر نافذة
      // الأم (س372) ثم إبلاغ الحاضن عند العودة (أقصى جهد — عرف س374).
      Future<void> openTile(WidgetBuilder buildScreen) async {
        Navigator.of(sheetContext).pop();
        if (!context.mounted) return;
        await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: buildScreen));
        try {
          await onEdited?.call();
        } catch (_) {}
      }

      return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(S.drillPartyOf(partyName),
                  style: Theme.of(sheetContext).textTheme.titleMedium),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title:       Text(S.drillPartyCardEdit),
              // س366: القلم معطَّل لا مخفي بسطر إفصاح — إظهار الواقع F-016.
              enabled: canEdit,
              subtitle: canEdit ? null : Text(S.drillEditDenied),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                // س366: الحماية المزدوجة — فحص الجلسة فحصاً جديداً قبل فتح
                // شاشة التعديل (فالصلاحية قد تسقط بعد فتح الورقة).
                final fresh = await db.sessionPermissions();
                if (fresh != null && !fresh.allows('parties')) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(S.drillEditDenied)),
                  );
                  return;
                }
                // س373 (دفعة الصقل 6 — استعلام الثِّقال): قراءة صف
                // الطرف بمفتاحه لا الجدول كاملاً (كقلم الصنف بعينه).
                final party = await db.partyById(partyId);
                if (party == null) {
                  // س372: الهدف قد يُحذف من جلسة أخرى بين فتح الورقة
                  // والنقر — فشل الفتح رسالة لا صمت (F-016).
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(S.drillEditPartyGone)),
                  );
                  return;
                }
                // س372 (دفعة الصقل 5 — سباق إغلاق الورقة): الفتح عبر
                // نافذة الشاشة الأم لا نافذة الورقة — القراءة بعد
                // الإغلاق قد تعقب موت سياق الورقة فيُبتلع الفتح بلا
                // شاشة ولا رسالة، ونافذة الأم باقية حية.
                if (!context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PartyEditScreen(db: db, existing: party),
                  ),
                );
                // س375: العودة من التعديل تجدد قراءة الحاضن (أقصى جهد).
                try {
                  await onEdited?.call();
                } catch (_) {}
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title:       Text(S.drillHisInvoices),
              enabled: canInvoices,
              subtitle: canInvoices
                  ? null
                  : Text(S.drillTileDenied(S.drillHisInvoices)),
              onTap: canInvoices
                  ? () => openTile(
                      (_) => PartyInvoicesScreen(
                          db: db, partyId: partyId, partyName: partyName),
                    )
                  : null,
            ),
            ListTile(
              leading: const Icon(Icons.request_quote_outlined),
              title:       Text(S.drillHisVouchers),
              enabled: canVouchers,
              subtitle: canVouchers
                  ? null
                  : Text(S.drillTileDenied(S.drillHisVouchers)),
              onTap: canVouchers
                  ? () => openTile(
                      (_) => PartyVouchersScreen(
                          db: db, partyId: partyId, partyName: partyName),
                    )
                  : null,
            ),
            ListTile(
              leading: const Icon(Icons.receipt),
              title:       Text(S.drillHisStatement),
              enabled: canStatement,
              subtitle: canStatement
                  ? null
                  : Text(S.drillTileDenied(S.drillHisStatement)),
              onTap: canStatement
                  ? () => openTile(
                      (_) => PartyStatementScreen(
                          db: db, partyId: partyId, partyName: partyName),
                    )
                  : null,
            ),
          ],
        ),
      ),
      );
    },
  );
}

// (س330: شريط الطباعة الموحد والدالة الموحدة printDrilldownDoc نقلا
// إلى بيت الأجسام الموحد statement_views.dart — يعاد تصديرهما أعلاه
// فمستوردوه القائمون كما كانوا.)

// ─── كشف الحساب (س-146/D-137) ───

/// شاشة كشف الحساب — «دفتر الأستاذ»: كل قيود الحساب بترتيب الزمن
/// والرصيد التراكمي بعد كل قيد، ومجموعه ورصيده النهائي يطابقان صف
/// الحساب في ميزان المراجعة حصراً (ضابط التوازن — روح F-068).
/// تُفتح بالنقر على الحساب في ميزان المراجعة.
class AccountStatementScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final int accountId;

  const AccountStatementScreen({
    super.key,
    required this.db,
    required this.accountId,
  });

  @override
  State<AccountStatementScreen> createState() =>
      _AccountStatementScreenState();
}

class _AccountStatementScreenState extends State<AccountStatementScreen> {
  /// س387 (الدفعة الآلية للصلاحيات 4/4 — RS-1): صلاحية الجلسة لكشف
  /// الحساب — قيود دفتر كاملة (كل ما في ميزان المراجعة حساباً
  /// حساباً) فبابه البوابة المالية، والجلسة الخالية تمر (عرف س332)،
  /// وnull أثناء التحميل فلا حكم (عرف س227 الفشل المغلق).
  RolePermissions? _perms;
  bool _permsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadPerms();
  }

  Future<void> _loadPerms() async {
    final perms = await widget.db.sessionPermissions();
    if (!mounted) return;
    setState(() {
      _perms = perms;
      _permsLoaded = true;
    });
  }

  /// المستقبل مرة واحدة لعمر الحالة — درس السرد الكسول الموثق.
  /// س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل برمزه وسياقه بالسجل
  /// ثم يُعرض ودّياً (الخام للسجل لا لسان المستخدم).
  late final Future<AccountStatementReport> _data = dqLogged(
      widget.db, 'statement.account',
      () => widget.db.accountStatementReport(widget.accountId));

  @override
  Widget build(BuildContext context) {
    // س387 (RS-1): حرس النفس — كشف الحساب وجه مالي خلف البوابة،
    // ومدخله (بلاطة الميزان) خلفها من قبل، فهذا الحرس الثالث بنمط
    // استدراك F6/س367: الحكم عند الوصول لا عند البلاطة وحدها — فلا
    // يُفتح من طريق قادم بلا بوابته.
    if (_permsLoaded &&
        _perms != null &&
        !roleCanSeeFinancialReports(_perms!)) {
      return Scaffold(
        appBar: AppBar(title:       Text(S.drillStatementTitle)),
        body: DiqqahAdaptiveCenter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              S.drillTileDenied(S.drillStatementTitle),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title:       Text(S.drillStatementTitle)),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<AccountStatementReport>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child: Text(dqLoadErrorText(
                    snapshot.error!, S.drillStatementTitle)));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final report = snapshot.data!;
          final account = report.account;
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text('${account.code} ${account.name}',
                          style:
                              Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        S.drillTotalsLine(formatMinorAmount(report.totalDebitMinor), formatMinorAmount(report.totalCreditMinor)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        S.drillClosingBalanceOf(formatMinorAmount(report.closingBalanceMinor)),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ),
              DrilldownActionsBar(
                onPrint: () => printDrilldownDoc(
                  db: widget.db,
                  context,
                  title: S.drillStatementOf(account.code, account.name),
                  columns:       [
                    S.dateLabel,
                    S.drillEntryLabel,
                    S.vouchersDescriptionLabel,
                    S.drillDebitLabel,
                    S.drillCreditLabel,
                    S.drillBalanceLabel
                  ],
                  rows: [
                    for (final e in report.entries)
                      [
                        e.moveDate,
                        e.moveNumber,
                        e.narration ?? '—',
                        formatMinorAmount(e.debitMinor),
                        formatMinorAmount(e.creditMinor),
                        formatMinorAmount(e.runningBalanceMinor),
                      ],
                  ],
                  footer: [
                    (
                      S.drillTotalDebit,
                      formatMinorAmount(report.totalDebitMinor),
                    ),
                    (
                      S.drillTotalCredit,
                      formatMinorAmount(report.totalCreditMinor),
                    ),
                    (
                      S.drillClosingBalance,
                      formatMinorAmount(report.closingBalanceMinor),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: report.entries.isEmpty
                    ?       Center(child: Text(S.drillNoEntriesAccount))
                    : ListView(
                        children: [
                          for (final e in report.entries)
                            ListTile(
                              dense: true,
                              title: Text(
                                  '${e.moveDate} · ${e.moveNumber}'
                                  '${e.narration == null ? '' : ' · ${e.narration}'}'),
                              subtitle: Text(
                                  S.periodsDebitCreditLine(formatMinorAmount(e.debitMinor), formatMinorAmount(e.creditMinor))),
                              trailing: Text(
                                  S.drillBalanceOf(formatMinorAmount(e.runningBalanceMinor))),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      )),
    );
  }
}

// ─── كشف حساب الطرف (س-147) ───

/// شاشة كشف حساب الطرف — كل قيود أرجل طرفه بترتيب الزمن وصافيه
/// التراكمي، وصافيه النهائي يطابق صف الطرف في تقرير الذمم حصراً.
/// س330: جسمها القائم ببيت الأجسام الموحد (statement_views) فالشاشة
/// غلاف Scaffold حوله — ووجه «كشف الحساب» أعلى بطاقة الطرف يعرضه
/// ذاته فلا نسختين (عرف F-166).
class PartyStatementScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyStatementScreen({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.drillPartyStatementTitle)),
      body: DiqqahAdaptiveCenter(
        child: PartyStatementBody(
          db: db,
          partyId: partyId,
          partyName: partyName,
        ),
      ),
    );
  }
}

// ─── حركة المادة (س-145/D-136) ───

/// شاشة حركة الصنف الواحد — لقطات مخزونه من سجل الحركات بفاتورتها
/// وتاريخها ومستودعها، بترتيب الورود (لقطات لا تعدل — F-140).
/// س330: جسمها القائم ببيت الأجسام الموحد (statement_views) فالشاشة
/// غلاف Scaffold حوله — ووجه «حركة الصنف» أعلى بطاقة الصنف يعرضه
/// ذاته فلا نسختين (عرف F-166).
class ItemStockMovesScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final int itemId;
  final String itemLabel;

  const ItemStockMovesScreen({
    super.key,
    required this.db,
    required this.itemId,
    required this.itemLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.drillItemMovement)),
      body: DiqqahAdaptiveCenter(
        child: ItemStockMovesBody(
          db: db,
          itemId: itemId,
          itemLabel: itemLabel,
        ),
      ),
    );
  }
}

// ─── مستندات الطرف (س-147) ───

/// قائمة فواتير الطرف — قراءة القائمة بفلتر طرفها، والنقر يفتح
/// تفاصيل الفاتورة.
class PartyInvoicesScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyInvoicesScreen({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.drillInvoicesOf(partyName))),
      body: DiqqahAdaptiveCenter(
          child: FutureBuilder<(RolePermissions?, List<InvoiceListRow>)>(
        // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
        future: dqLogged(db, 'party.invoices', () async {
          final perms = await db.sessionPermissions();
          final rows = await db.invoicesListReport(partyId: partyId);
          return (perms, rows);
        }),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Text(dqLoadErrorText(
                    snapshot.error!, S.drillInvoicesOf(partyName))));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (perms, rows) = snapshot.data!;
          // س366: حارسان معاً — الأطراف والفواتير. التنفيذ في الشاشة
          // نفسها فكل مدخل إليها (البلاطة وأي مدخل قادم) يتبعه.
          if (perms != null &&
              !(perms.allows('parties') && perms.allows('invoices'))) {
            return Center(
                child: Text(S.drillTileDenied(S.drillHisInvoices)));
          }
          if (rows.isEmpty) {
            return       Center(child: Text(S.drillNoInvoicesParty));
          }
          return ListView(
            children: [
              for (final row in rows)
                ListTile(
                  dense: true,
                  title: Text(invoiceRowDisplayLabel(row)),
                  subtitle: Text(
                      '${row.invoiceDate} · ${invoiceRowStateLabel(row)}'),
                  trailing: Text(
                      '${formatMinorAmount(row.totalDocMinor)}'
                      ' ${row.currencyCode}'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          InvoiceDetailScreen(db: db, invoiceId: row.id),
                    ),
                  ),
                ),
            ],
          );
        },
      )),
    );
  }
}

/// قائمة سندات الطرف — قراءة القائمة بفلتر طرفها.
class PartyVouchersScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyVouchersScreen({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.drillVouchersOf(partyName))),
      body: DiqqahAdaptiveCenter(
          child: FutureBuilder<(RolePermissions?, List<VoucherListRow>)>(
        // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
        future: dqLogged(db, 'party.vouchers', () async {
          final perms = await db.sessionPermissions();
          final rows = await db.vouchersListReport(partyId: partyId);
          return (perms, rows);
        }),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Text(dqLoadErrorText(
                    snapshot.error!, S.drillVouchersOf(partyName))));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (perms, rows) = snapshot.data!;
          // س366: حارسان معاً — الأطراف والسندات (التنفيذ في الشاشة
          // نفسها كالفواتير بعينها).
          if (perms != null &&
              !(perms.allows('parties') && perms.allows('vouchers'))) {
            return Center(
                child: Text(S.drillTileDenied(S.drillHisVouchers)));
          }
          if (rows.isEmpty) {
            return       Center(child: Text(S.drillNoVouchersParty));
          }
          return ListView(
            children: [
              for (final row in rows)
                ListTile(
                  dense: true,
                  title: Text(voucherRowDisplayLabel(row)),
                  subtitle: Text(
                      '${row.voucherDate} · ${voucherRowStateLabel(row)}'),
                  trailing: Text(
                      '${formatMinorAmount(row.amountDocMinor)}'
                      ' ${row.currencyCode}'),
                ),
            ],
          );
        },
      )),
    );
  }
}
