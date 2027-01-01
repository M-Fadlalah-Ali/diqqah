/// شاشة العمل الجماعي والمزامنة — د6 (س175 — الاستيعاب الواجهي
/// والأحمال الختامية بنص خارطة م4 §46): النافذة الواجهية للانضمام
/// والأرشفة والإبطال المُحالة من د5 (س174) بحدّها الصادق الموثق.
///
/// **ما تديره هذه النافذة فعلاً**: السجلان المحليان بعقدهما النقية —
/// كتاب رموز الانضمام م-32 (sync_membership.dart: المدير من جهاز
/// موثوق واستهلاك واحد وصلاحية 24 ساعة) وسجل الأجهزة م-33 (إبطال
/// فوري قلبَ حالة لا حذف وتاريخ باقٍ وخيار «مسح عند أول اتصال» على
/// المُبطَل حصراً وإعادة الثقة الصريحة) — وهما الحكم المحلي الموازي
/// للخادم عقد F-136 «لا يثق أحد بطرفٍ آخر»، وحالة الأرشفة السحابية
/// الدورية F-137/م-31 (الإيقاع اليومي بنمط اللحاق والاحتفاظ بآخر 30).
///
/// **الحد الصادق الموثق (لا يزعَم هنا)**: الفرض الخادمي — رفض
/// المُبطَل عند النقل واستهلاك الرمز عند أول اتصال وتنفيذ أمر المسح
/// — موضع المهايئ والخادم (د4) بتصديق مكتوب عرف D-211 عند س-25؛
/// والرفع السحابي الفعلي يتطلب مزوّد مزامنة مضبوطاً. فلا زر يزعم
/// رفعاً ولا استهلاكاً لا يحدثان.
///
/// **الفساد يفشل مقفلاً لا يُصمت**: كتاب الرموز وسجل الأجهزة فاسدٌ
/// برسالة مفهرسة (DQ-1116/DQ-1117) — سجل الإبطال حماية فلا إعادة
/// بناء بالمسح (نقيض الكتالوج — والفرق مقصود موثق).
library;

import 'dart:async' show unawaited;
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'session.dart';
import 'clipboard_guard.dart';
import 'l10n/app_strings.dart';

/// حالة الأرشفة السحابية المحفوظة — قراءة دفاعية: الفاسد يعود فارغاً
/// قابل لإعادة البناء (حالة عرض لا سجل حماية).
class CloudArchiveUiState {
  final DateTime? lastAttemptUtc;
  final DateTime? lastSuccessUtc;
  final String? lastError;

  const CloudArchiveUiState({
    this.lastAttemptUtc,
    this.lastSuccessUtc,
    this.lastError,
  });

  static CloudArchiveUiState parse(String? text) {
    if (text == null || text.trim().isEmpty) {
      return const CloudArchiveUiState();
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, Object?>) {
        return const CloudArchiveUiState();
      }
      DateTime? dt(Object? v) {
        final d = DateTime.tryParse('$v');
        return (d != null && d.isUtc) ? d : null;
      }

      return CloudArchiveUiState(
        lastAttemptUtc: dt(decoded['lastAttemptUtc']),
        lastSuccessUtc: dt(decoded['lastSuccessUtc']),
        lastError: decoded['lastError'] is String &&
                '${decoded['lastError']}'.isNotEmpty
            ? '${decoded['lastError']}'
            : null,
      );
    } catch (_) {
      return const CloudArchiveUiState();
    }
  }
}

/// بطاقة الإعدادات — نهاية القائمة (درس D-098/س107: الجديد بنهاية
/// القائمة فلا تُزيح بنداً ولا ميزانية سحب).
class SyncWorkCard extends StatelessWidget {
  final DiqqahDatabase db;

  const SyncWorkCard({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        key: const ValueKey('settings_sync_work'),
        leading: const Icon(Icons.devices_other_outlined),
        title:       Text(S.syncTitle),
        subtitle:       Text(
            S.syncIntro),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SyncWorkScreen(db: db),
            ),
          );
        },
      ),
    );
  }
}

/// صياغة لحظة UTC باللسان الموثق — المحلي عرضاً لا حاكماً.
String fmtUtc(DateTime utc) {
  final local = utc.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}

/// شاشة العضوية — الإصدار والإبطال والأرشفة بأفعالها المحقونة.
class SyncWorkScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// محمّل محقون للاختبار — الافتراضي القراءة من القاعدة.
  final Future<SyncWorkSnapshot> Function()? loadOverride;

  const SyncWorkScreen({super.key, required this.db, this.loadOverride});

  @override
  State<SyncWorkScreen> createState() => _SyncWorkScreenState();
}

/// لقطة النافذة المحمّلة — كل سجل مستقل الحضور.
/// س492 (SW-3): المعرف الطويل (UUID الإنتاجي) يُعرض قصيراً — بطوله
/// يزحم القائمة ولا يعين التمييز، والحدث والسجل يحفظانه كاملاً حرفاً.
/// القصيرُ المسمّى بيد إنسان (مثل «SELLER-01») يُعرض كما هو — العتبة
/// تفصل الإنتاجي الطويل عن المسمّى المقروء.
String shortDeviceIdOf(String id) =>
    id.length <= 16 ? id : '${id.substring(0, 8)}…';

class SyncWorkSnapshot {
  final String deviceId;
  final bool isManager;
  final int? userId;
  final JoinCodeBook? book;
  final SyncDeviceRegistry? registry;
  final CloudArchiveUiState archive;
  final String? bookError;
  final String? registryError;

  const SyncWorkSnapshot({
    required this.deviceId,
    required this.isManager,
    required this.userId,
    this.book,
    this.registry,
    required this.archive,
    this.bookError,
    this.registryError,
  });
}

Future<SyncWorkSnapshot> loadSyncWork(DiqqahDatabase db) async {
  final deviceId = await db.deviceId();
  final session = await loadSession(db);
  final isManager = session?.permissions.isAll ?? false;
  JoinCodeBook? book;
  String? bookError;
  final bookText = await db.joinCodeBookText();
  if (bookText != null) {
    try {
      book = JoinCodeBook.fromJson(bookText);
    } catch (e) {
      bookError = '$e';
    }
  }
  SyncDeviceRegistry? registry;
  String? registryError;
  final registryText = await db.deviceRegistryText();
  if (registryText != null) {
    try {
      registry = SyncDeviceRegistry.fromJson(registryText);
    } catch (e) {
      registryError = '$e';
    }
  }
  final archive =
      CloudArchiveUiState.parse(await db.cloudArchiveStateText());
  return SyncWorkSnapshot(
    deviceId: deviceId,
    isManager: isManager,
    userId: session?.user.id,
    book: book,
    registry: registry,
    archive: archive,
    bookError: bookError,
    registryError: registryError,
  );
}

class _SyncWorkScreenState extends State<SyncWorkScreen> {
  SyncWorkSnapshot? _snapshot;
  bool _busy = false;

  /// س334/ن-65: حقلا حلقة الانضمام — الرمز ومعرف الجهاز المنضم.
  final _joinCodeCtrl = TextEditingController();
  final _joinDeviceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _joinCodeCtrl.dispose();
    _joinDeviceCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final snap = widget.loadOverride != null
        ? await widget.loadOverride!()
        : await loadSyncWork(widget.db);
    if (!mounted) return;
    setState(() => _snapshot = snap);
  }

  Future<void> _mutate(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _reload();
    } catch (e) {
      // س492 (SW-3): فشل الإجراء صوت لا صمت — رفض المحرك المصنف (إبطال
      // جهاز غير مسجل مثلاً) يصل المستخدم برسالة مسمّاة لا استثناء
      // خام بلا أثر.
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(S.syncActionFailedOf(e)),
          ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// إصدار رمز انضمام نص م-32 — المدير من جهاز موثوق حصراً.
  Future<void> _issueCode() async {
    final snap = _snapshot;
    if (snap == null || !snap.isManager) return;
    JoinCodeRecord? issued;
    await _mutate(() async {
      final text = await widget.db.joinCodeBookText();
      final book =
          text == null ? JoinCodeBook() : JoinCodeBook.fromJson(text);
      final record = book.issue(
        issuedByDeviceId: snap.deviceId,
        nowUtc: DateTime.now().toUtc(),
        issuedByManager: true,
      );
      await widget.db.saveJoinCodeBookText(book.toJson());
      // القرار موثق كحدث — ذيل الرمز حصراً فلا سرّ بكامل نصه بالسجل
      // (الرمز نفسه بحوزة المدير للعرض اللحظي واستهلاكه واحد).
      await widget.db.recordSystemEvent('join_code_issued',
          userId: snap.userId,
          payload: {
            'code_tail': record.code.substring(record.code.length - 4),
            'expires_utc': record.expiresAtUtc.toIso8601String(),
          });
      issued = record;
    });
    final record = issued;
    if (!mounted || record == null) return;
    // س492 (SW-1): الرمز يُعرض مرة واحدة بحوارٍ وزر نسخ — لا سنابارك
    // خمس ثوانٍ يفوته منشغله (والنسخ حساس بمسح تلقائي عين MN-3). الحوار
    // بعد اكتمال المسار عمداً: انتظاره داخله كان يعوق تحديث اللقحة
    // // خلفه فلا يظهر الصف الجديد إلا بإقفاله.
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.syncNewCodeTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.syncJoinCodeSecretNote),
            const SizedBox(height: 12),
            SelectableText(formatJoinCode(record.code),
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5)),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              unawaited(
                  copySensitiveWithAutoClear(formatJoinCode(record.code)));
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(S.clipboardSensitiveCopied)),
              );
            },
            icon: const Icon(Icons.copy),
            label: Text(S.mainCopyAction),
          ),
          FilledButton(
            key: const ValueKey('sync_new_code_done'),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(S.storageProceed),
          ),
        ],
      ),
    );
  }

  /// حلقة الانضمام س334/ن-65 (SM-3/SM-4) — الاستهلاك الموصول: الرمز
  /// يُستهلك والجهاز ينضم بحركة واحدة ذرية بالمحرك النقي [joinWithCode]
  /// — وكل رفض مفهرس يصل المستخدم برسالة رفضه الحرفية لا صمتاً.
  Future<void> _joinDevice() async {
    final snap = _snapshot;
    if (snap == null || !snap.isManager) return;
    await _mutate(() async {
      try {
        final bookText = await widget.db.joinCodeBookText();
        final registryText = await widget.db.deviceRegistryText();
        final book = bookText == null
            ? JoinCodeBook()
            : JoinCodeBook.fromJson(bookText);
        final registry = registryText == null
            ? SyncDeviceRegistry()
            : SyncDeviceRegistry.fromJson(registryText);
        // س-24: أول بادئة حرة متصلة — حتمية قابلة للاختبار.
        final taken = <String>{
          for (final d in registry.devices)
            if (d.prefix != null) d.prefix!,
        };
        final result = joinWithCode(
          book: book,
          registry: registry,
          code: _joinCodeCtrl.text,
          joiningDeviceId: _joinDeviceCtrl.text,
          nowUtc: DateTime.now().toUtc(),
          prefix: nextDevicePrefix(taken),
        );
        await widget.db.saveJoinCodeBookText(book.toJson());
        await widget.db.saveDeviceRegistryText(registry.toJson());
        // القرار موثق كحدث — ذيل الرمز حصراً فلا سرّ كامل بالنص
        // (نمط حدث الإصدار ذاته).
        await widget.db.recordSystemEvent('join_code_consumed',
            userId: snap.userId,
            payload: {
              'device': result.device.deviceId,
              'code_tail':
                  result.code.code.substring(result.code.code.length - 4),
              if (result.device.prefix != null)
                'prefix': result.device.prefix,
            });
        if (mounted) {
          _joinCodeCtrl.clear();
          _joinDeviceCtrl.clear();
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(result.device.prefix == null
                  ? S.syncJoinDone(result.device.deviceId)
                  : S.syncJoinDoneWithPrefix(
                      result.device.deviceId, result.device.prefix!)),
              duration: const Duration(seconds: 5),
            ));
        }
      } catch (e) {
        // رفض الحلقة المفهرس يصل حرفياً — لا صمت ولا شاشة حمراء.
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text('$e'),
              duration: const Duration(seconds: 5),
            ));
        }
      }
    });
  }

  /// إبطال جهاز نص م-33 — قلب حالة لا حذف وبلحظة واحدة رابتة.
  Future<void> _revokeDevice(SyncDeviceRecord record) async {
    final snap = _snapshot;
    if (snap == null || !snap.isManager) return;
    // س492 (SW-3 + درس DG-4 الموثق): الحوار يملك متحكمه ويلفه مع خروجه
    // من الشجرة — تلفه قبل انتهاء انتقالة الخروج كان يرمي «استخدام بعد
    // التلف». ويعيد سببه نصاً (أو null بالإلغاء) فلا متحكم خارج الحوار.
    final reasonOrNull = await showDialog<String>(
      context: context,
      builder: (context) => _RevokeReasonDialog(
          title: S.syncRevokeTitle(record.deviceId)),
    );
    final reason = reasonOrNull?.trim() ?? '';
    if (reasonOrNull == null) return;
    await _mutate(() async {
      final text = await widget.db.deviceRegistryText();
      final registry = text == null
          ? SyncDeviceRegistry()
          : SyncDeviceRegistry.fromJson(text);
      registry.revoke(
        deviceId: record.deviceId,
        atUtc: DateTime.now().toUtc(),
        reason: reason.isEmpty ? null : reason,
      );
      await widget.db.saveDeviceRegistryText(registry.toJson());
      await widget.db.recordSystemEvent('sync_device_revoked',
          userId: snap.userId,
          payload: {
            'device': record.deviceId,
            if (reason.isNotEmpty) 'reason': reason,
          });
    });
  }

  /// «مسح عند أول اتصال» نص م-33 — على المُبطَل حصراً.
  Future<void> _markWipe(SyncDeviceRecord record) async {
    final snap = _snapshot;
    if (snap == null || !snap.isManager) return;
    await _mutate(() async {
      final text = await widget.db.deviceRegistryText();
      final registry = text == null
          ? SyncDeviceRegistry()
          : SyncDeviceRegistry.fromJson(text);
      registry.markWipeOnFirstContact(record.deviceId);
      await widget.db.saveDeviceRegistryText(registry.toJson());
      await widget.db.recordSystemEvent('sync_device_wipe_marked',
          userId: snap.userId, payload: {'device': record.deviceId});
    });
  }

  /// إعادة الثقة الصريحة — قرار مدير موثق كحدث والعلم القديم ينطفئ.
  Future<void> _retrust(SyncDeviceRecord record) async {
    final snap = _snapshot;
    if (snap == null || !snap.isManager) return;
    await _mutate(() async {
      final text = await widget.db.deviceRegistryText();
      final registry = text == null
          ? SyncDeviceRegistry()
          : SyncDeviceRegistry.fromJson(text);
      registry.retrust(
        deviceId: record.deviceId,
        atUtc: DateTime.now().toUtc(),
      );
      await widget.db.saveDeviceRegistryText(registry.toJson());
      await widget.db.recordSystemEvent('sync_device_retrusted',
          userId: snap.userId, payload: {'device': record.deviceId});
    });
  }

  @override
  Widget build(BuildContext context) {
    final snap = _snapshot;
    return Scaffold(
      appBar: AppBar(title:       Text(S.syncTitle)),
      body: snap == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                  diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
                  16,
                  diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
                  16),
              key: const ValueKey('sync_work_list'),
              children: [
                // س493 (SW-2 — دفعة الرابعة): لسان صادق بارز أول الشاشة —
                // نُصوص «لا مزوّد» المتناثرة الصغيرة كانت لا تمنع ظناً
                // بأن المزامنة جاهزة. (وطلب المراجعة إخفاء الشاشة خلف
                // علم تعارض مع القائم الموصول: حلقة الانضمام س334 تعمل
                // والسجلات تُدار محلياً — فالأمانة بالتسمية لا بالحجب،
                // والحجب بقرار المالك وحده إن رآه.)
                Card(
                  color: Theme.of(context).colorScheme.tertiaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      S.syncHonestLimitBanner,
                      key: const ValueKey('sync_honest_limit_banner'),
                      style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onTertiaryContainer),
                    ),
                  ),
                ),
                _statusCard(snap),
                _joinCodeCard(snap),
                _devicesCard(snap),
                _archiveCard(snap),
              ],
            ),
    );
  }

  Widget _statusCard(SyncWorkSnapshot snap) {
    final prefix = snap.registry?.byId(snap.deviceId)?.prefix;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.syncThisDevice,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(S.syncDeviceId(shortDeviceIdOf(snap.deviceId))),
            if (prefix != null) Text(S.syncNumberingPrefix(prefix)),
            Text(
                S.syncRoleOf(snap.isManager ? S.syncRoleManager : S.syncNoCodeIssuance)),
            const SizedBox(height: 8),
            Text(S.syncNoProvider),
          ],
        ),
      ),
    );
  }

  Widget _joinCodeCard(SyncWorkSnapshot snap) {
    final records = [...snap.book?.records ?? const <JoinCodeRecord>[]]
      ..sort((a, b) => b.issuedAtUtc.compareTo(a.issuedAtUtc));
    final visible = records.take(5).toList();
    final now = DateTime.now().toUtc();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(S.syncJoinCodeSection,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                if (snap.isManager)
                  FilledButton.icon(
                    key: const ValueKey('sync_issue_code'),
                    onPressed: _busy ? null : _issueCode,
                    icon: const Icon(Icons.qr_code_2_outlined),
                    label:       Text(S.syncIssueCode),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(S.syncIssueCodeNote),
            if (snap.bookError != null) ...[
              const SizedBox(height: 8),
              Text(
                S.syncCodesStoreBroken(snap.bookError),
                key: const ValueKey('sync_book_error'),
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (visible.isEmpty)
                    Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(S.syncNoCodesYet),
              )
            else
              for (final r in visible)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.pin_outlined),
                  // س492 (SW-1): الرمز سر انضمام لمرة واحدة — غير المدير
                  // يرى وجوده وأجله لا نصه.
                  title: Text(snap.isManager
                      ? formatJoinCode(r.code)
                      : S.syncCodeMasked),
                  subtitle: Text(
                      S.syncIssuedExpires(fmtUtc(r.issuedAtUtc), fmtUtc(r.expiresAtUtc))),
                  trailing: Text(
                    r.isConsumed
                        ? S.syncConsumedBy(r.consumedByDeviceId == null ? '' : S.syncByOf(r.consumedByDeviceId))
                        : (now.isAfter(r.expiresAtUtc)
                            ? S.syncExpired
                            : S.syncAwaitingUse),
                  ),
                ),
            // س334/ن-65: حلقة الانضمام موصولة — الرمز يُصدر فيُستهلك:
            // نموذج التسجيل بذيل بطاقة الرموز (المدير حصراً عرف م-32).
            if (snap.isManager) ...[
              const Divider(height: 24),
              TextField(
                key: const ValueKey('sync_join_code_field'),
                controller: _joinCodeCtrl,
                decoration: InputDecoration(
                    labelText: S.syncJoinCodeField),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('sync_join_device_field'),
                controller: _joinDeviceCtrl,
                decoration: InputDecoration(
                    labelText: S.syncJoinDeviceField),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton(
                  key: const ValueKey('sync_join_button'),
                  onPressed: _busy ? null : _joinDevice,
                  child: Text(S.syncJoinAction),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _devicesCard(SyncWorkSnapshot snap) {
    final devices = [...snap.registry?.devices ?? const <SyncDeviceRecord>[]];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.syncDeviceLog,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
                  Text(S.syncRevokeNote),
            if (snap.registryError != null) ...[
              const SizedBox(height: 8),
              Text(
                S.syncDevicesStoreBroken(snap.registryError),
                key: const ValueKey('sync_registry_error'),
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (devices.isEmpty)
                    Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(S.syncNoDevicesYet),
              )
            else
              for (final d in devices)
                ListTile(
                  key: ValueKey('sync_device_${d.deviceId}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    d.status == SyncDeviceStatus.active
                        ? Icons.phone_android_outlined
                        : Icons.phone_disabled_outlined,
                    color: d.status == SyncDeviceStatus.active
                        ? null
                        : Theme.of(context).colorScheme.error,
                  ),
                  // س492 (SW-3): معرف قصير بالعرض — الكامل بالحدث والسجل.
                  title: Text(shortDeviceIdOf(d.deviceId)),
                  subtitle: Text([
                    if (d.joinedAtUtc != null)
                      S.syncJoinedAt(fmtUtc(d.joinedAtUtc!)),
                    if (d.prefix != null) S.syncPrefixOf(d.prefix),
                    if (d.revokedAtUtc != null)
                      S.syncRevokedAt(fmtUtc(d.revokedAtUtc!), d.revokeReason == null ? '' : ' — ${d.revokeReason}'),
                    if (d.wipeOnFirstContact)
                      S.syncWipeOnConnectOn,
                  ].join(' · ')),
                  trailing: snap.isManager
                      ? _deviceActions(d)
                      : Text(d.status == SyncDeviceStatus.active
                          ? S.syncDeviceActive
                          : S.syncDeviceRevoked),
                ),
          ],
        ),
      ),
    );
  }

  Widget _deviceActions(SyncDeviceRecord d) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (d.status == SyncDeviceStatus.active)
          TextButton(
            key: ValueKey('sync_revoke_${d.deviceId}'),
            onPressed: _busy ? null : () => _revokeDevice(d),
            child:       Text(S.syncRevokeAction),
          ),
        if (d.status == SyncDeviceStatus.revoked) ...[
          TextButton(
            key: ValueKey('sync_retrust_${d.deviceId}'),
            onPressed: _busy ? null : () => _retrust(d),
            child:       Text(S.syncReTrust),
          ),
          if (!d.wipeOnFirstContact)
            TextButton(
              key: ValueKey('sync_wipe_${d.deviceId}'),
              onPressed: _busy ? null : () => _markWipe(d),
              child:       Text(S.syncWipeOnConnect),
            ),
        ],
      ],
    );
  }

  Widget _archiveCard(SyncWorkSnapshot snap) {
    final a = snap.archive;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.syncCloudArchiving,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
                  Text(S.syncArchivingNote),
            const SizedBox(height: 8),
            Text(a.lastSuccessUtc == null
                ? S.syncLastSuccessNone
                : S.syncLastSuccessOf(fmtUtc(a.lastSuccessUtc!))),
            if (a.lastAttemptUtc != null)
              Text(S.syncLastAttemptOf(fmtUtc(a.lastAttemptUtc!))),
            if (a.lastError != null)
              Text(S.syncLastErrorOf(a.lastError),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            // بلا مزوّد مضبوط فلا اتصال أصلاً — الاستحقاق «بانتظار
            // الاتصال» تأجيل موثق نص F-137 لا رفض ولا صمت ولا «مغطى»
            // زائفاً (الدالة تعيد false بلا اتصال فالفرقان يُفصلان
            // هنا بلسان الحقيقة).
                  Text(S.syncDueWaiting),
            const SizedBox(height: 8),
            Text(S.syncUploadNeedsProvider,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// س492 (SW-3 — درس DG-4 الموثق بس481): حوار سبب الإبطال يملك متحكمه
/// ويتلفه بخروجه من الشجرة — ويعيد النص أو null بالإلغاء.
class _RevokeReasonDialog extends StatefulWidget {
  final String title;
  const _RevokeReasonDialog({required this.title});

  @override
  State<_RevokeReasonDialog> createState() => _RevokeReasonDialogState();
}

class _RevokeReasonDialogState extends State<_RevokeReasonDialog> {
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _reasonCtrl,
        autofocus: true,
        decoration: InputDecoration(labelText: S.syncRevokeReason),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.stockCountCancelShort),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_reasonCtrl.text),
          child: Text(S.syncRevokeAction),
        ),
      ],
    );
  }
}
