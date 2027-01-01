import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'adaptive.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'restore_gate_screen.dart' show runRestoreFlow;
import 'session_guard.dart';

/// شاشة أول تشغيل — إنشاء المستخدم الأول (مدير) إلزامياً (F-014، س-01).
///
/// لا يمكن تخطيها ولا الوصول لأي بيانات قبلها: البوابة (AppGate) لا تعرض
/// غيرها ما دام لا مستخدمين في القاعدة.
///
/// س116 (المرحلة أ — التحصين التشغيلي): بعد إنشاء المدير تظهر بطاقة
/// «سير أول استخدام» الموجَّه — أربع خطوات قبل أول بيع بالنظام الأول
/// فيها النسخة الاحتياطية الأولى (طقس §0/4: النسخة بيد المالك تلزم
/// قبل أول استخدام فعلي) — ثم «ابدأ الاستخدام» يفتح الهيكلية.
///
/// س480 (FR-1..3 من مراجعة 0.311): كلمة المدير الأول صارت بتأكيدٍ وحقل
/// خطأ لكل فراغ (FR-2)، والاسم يمر بالتنقية واسم الدخول بتطبيع الحالة
/// وEnter يرسل (FR-3)، ومعها مخرج «استعادة نسخة احتياطية» لمن قاعدته
/// بنسخته لا بالتأسيس (FR-1) — كان الطريق مقحوراً خلف إنشاء مدير مؤقت
/// ثم الإعدادات.
class FirstRunScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final int hasherIterations;
  final VoidCallback onSetupDone;

  /// س480 (FR-1): مسار القاعدة — وجهة الاستعادة من أول تشغيل.
  final String? dbPath;

  /// س480 (FR-1): بعد استعادة ناجحة — إعادة بناء الجذر على القاعدة
  /// المستعادة (بوابة مديرها).
  final VoidCallback? onRestored;

  const FirstRunScreen({
    super.key,
    required this.db,
    required this.onSetupDone,
    this.hasherIterations = PasswordHasher.secureIterations,
    this.dbPath,
    this.onRestored,
  });

  @override
  State<FirstRunScreen> createState() => _FirstRunScreenState();
}

class _FirstRunScreenState extends State<FirstRunScreen> {
  final _name = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();

  String? _error;

  /// س480 (FR-3): خطأ كل حقل بموضعه — لا جملة واحدة للجميع.
  String? _nameError;
  String? _loginError;
  String? _passwordError;
  String? _confirmError;
  bool _busy = false;

  /// س116: هل أُنشئ المدير؟ — صادقةً تُعرض بطاقة السير الموجَّه
  /// قبل فتح الهيكلية، ولا طريق للهيكلية إلا بزرها.
  bool _created = false;

  @override
  void dispose() {
    _name.dispose();
    _login.dispose();
    _password.dispose();
    _passwordConfirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    // س480 (FR-3): الاسم بالتنقية واسم الدخول بتطبيع الحالة (الصغير
    // حالياً — عرف أسماء الدخول بمفتاحه الموحد فلا «Ahmed» و«ahmed»
    // مستخدمان) — وكل فراغ يوسم حقلَه لا جملة واحدة للجميع.
    final name = sanitizeFreeName(_name.text.trim());
    final login = _login.text.trim().toLowerCase();
    final password = _password.text;
    final confirm = _passwordConfirm.text;

    var valid = true;
    setState(() {
      _nameError = name.isEmpty ? S.firstRunNameField : null;
      _loginError = login.isEmpty ? S.usersLoginName : null;
      // س-01: الحد الأدنى الوجود — بلا قياس مبتكرَع غيره في التوثيق.
      _passwordError = password.isEmpty ? S.firstRunPasswordField : null;
      _confirmError = confirm.isEmpty ? S.firstRunConfirmField : null;
      _error = null;
      valid = !(name.isEmpty || login.isEmpty || password.isEmpty);
    });
    // س480 (FR-2): التأكيد — خطأ طباعة واحد في أول تشغيل كان ينتج مديراً
    // بكلمة لا يعرفها أحد.
    if (password.isNotEmpty && confirm != password) {
      setState(() => _confirmError = S.passwordConfirmMismatch);
      return;
    }
    if (!valid) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final salt = PasswordHasher.newSalt();
      // س219: التجزئة بعزل الخلفية — أول إنشاء مدير لا يجمّد الواجهة
      // (عقد قابلية الإرسال س218 بالمدار ذاته: الإغلاق قيم بسيطة حصراً).
      final hash = await PasswordHasher.hashInBackground(
          password, salt,
          iterations: widget.hasherIterations);
      await widget.db.createManager(
        name: name,
        login: login,
        // P2: الصيغة الذاتية الوصف — التكرارات مسجلة بالسجل فلا قراءة
        // تتفرض تكرارات لم يسجلها الكاتب (عقد PasswordHasher).
        passwordHash: PasswordHasher.formatStored(
            salt, hash, widget.hasherIterations),
      );
      if (!mounted) return;
      // س116: المدير وُلد — سير أول استخدام الموجَّه قبل الهيكلية.
      setState(() {
        _busy = false;
        _created = true;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'first_run.manager');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            S.firstRunManagerFailed(dqTag(e));
      });
    }
  }

  /// س480 (FR-1): استعادة نسخة احتياطية من أول تشغيل — من قاعدته بنسخته
  /// لا بالتأسيس: منتقي الملف ثم المسار المشترك ذاته (تأكيده المزدوج
  /// وتصريح صوره وزرع بوابته) — فإعادة البناء بيد الجذر على القاعدة
  /// المستعادة (onRestored).
  Future<void> _restoreFromBackup() async {
    if (_busy) return;
    final dbPath = widget.dbPath;
    if (dbPath == null || widget.onRestored == null) return;
    String? path;
    try {
      final result = await SessionIdleGuard.instance.suspendWhile(() => FilePicker.platform.pickFiles());
      path = result?.paths.single;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(S.restorePickerFailed(e, dqTag(e)))));
      }
      return;
    }
    if (path == null || path.isEmpty || !mounted) return;
    setState(() => _busy = true);
    await runRestoreFlow(
      context,
      db: widget.db,
      dbPath: dbPath,
      backupPath: path,
      onRestored: () => widget.onRestored!.call(),
    );
    if (!mounted) return;
    // الفشل أو الإلغاء يعيد النموذج كما كان (المسار المشترك أعلن سببه)
    // — والنجاح أعاد بناء الجذر فوقنا فلا حالة تُضبط على ميت.
    setState(() => _busy = false);
  }

  /// س116: بطاقة خطوة من سير أول استخدام — العنوان والشرح بلسان واحد.
  Widget _guideStep(IconData icon, String title, String body) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(title,
                        style: const TextStyle(fontWeight: FontWeight.bold))),
              ],
            ),
            const SizedBox(height: 6),
            Text(body),
          ],
        ),
      ),
    );
  }

  /// س116: بطاقة السير الموجَّه — أربع خطوات بالنظام الأول أولاً.
  Widget _buildGuide() {
    return Scaffold(
      appBar: AppBar(title:       Text(S.firstRunWizardTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            diqqahAdaptiveHorizontalMargin(context, baseMargin: 24),
            24,
            diqqahAdaptiveHorizontalMargin(context, baseMargin: 24),
            24),
        children: [
                Text(
            S.firstRunWelcome,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          _guideStep(
            Icons.backup_outlined,
            S.firstRunStep1Title,
            S.firstRunStep1Body,
          ),
          _guideStep(
            Icons.warehouse_outlined,
            S.firstRunStep2Title,
            S.firstRunStep2Body,
          ),
          _guideStep(
            Icons.inventory_2_outlined,
            S.firstRunStep3Title,
            S.firstRunStep3Body,
          ),
          _guideStep(
            Icons.event_available_outlined,
            S.firstRunStep4Title,
            S.firstRunStep4Body,
          ),
          const SizedBox(height: 8),
                Text(
            S.firstRunManualsNote,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: widget.onSetupDone,
            child:       Text(S.firstRunStartAction),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // س116: بعد ولادة المدير بطاقة السير الموجَّه — لا هيكلية قبل زرها.
    if (_created) {
      return _buildGuide();
    }
    final canRestore = widget.dbPath != null && widget.onRestored != null;
    return Scaffold(
      appBar: AppBar(title:       Text(S.firstRunFirstRun)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                    Text(
                S.firstRunAppTitle,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
                    Text(
                S.firstRunManagerNote,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _name,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration:       InputDecoration(
                  labelText: S.firstRunNameField,
                  errorText: _nameError,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _login,
                textInputAction: TextInputAction.next,
                decoration:       InputDecoration(
                  labelText: S.usersLoginName,
                  errorText: _loginError,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                textInputAction: TextInputAction.next,
                decoration:       InputDecoration(
                  labelText: S.firstRunPasswordField,
                  errorText: _passwordError,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              // س480 (FR-2): تأكيد كلمة المدير الأول — خطأ طباعة واحد
              // كان ينتج مديراً بكلمة لا يعرفها أحد.
              TextField(
                controller: _passwordConfirm,
                obscureText: true,
                onSubmitted: (_) => _create(),
                decoration:       InputDecoration(
                  labelText: S.firstRunConfirmField,
                  errorText: _confirmError,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 16),
              _busy
                  ? const Center(child: CircularProgressIndicator())
                  : FilledButton(
                      onPressed: _create,
                      child:       Text(S.firstRunCreateManager),
                    ),
              if (canRestore) ...[
                const SizedBox(height: 8),
                // س480 (FR-1): مخرج أصحاب النسخ من أول تشغيل — كان
                // مقحوراً خلف مدير مؤقت ثم الإعدادات.
                OutlinedButton.icon(
                  onPressed: _busy ? null : _restoreFromBackup,
                  icon: const Icon(Icons.restore),
                  label:       Text(S.firstRunRestoreAction),
                ),
                const SizedBox(height: 4),
                Text(
                  S.firstRunRestoreHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
