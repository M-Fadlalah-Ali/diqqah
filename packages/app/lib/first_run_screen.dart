import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'adaptive.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';

/// شاشة أول تشغيل — إنشاء المستخدم الأول (مدير) إلزامياً (F-014، س-01).
///
/// لا يمكن تخطيها ولا الوصول لأي بيانات قبلها: البوابة (AppGate) لا تعرض
/// غيرها ما دام لا مستخدمين في القاعدة.
///
/// س116 (المرحلة أ — التحصين التشغيلي): بعد إنشاء المدير تظهر بطاقة
/// «سير أول استخدام» الموجَّه — أربع خطوات قبل أول بيع بالنظام الأول
/// فيها النسخة الاحتياطية الأولى (طقس §0/4: النسخة بيد المالك تلزم
/// قبل أول استخدام فعلي) — ثم «ابدأ الاستخدام» يفتح الهيكلية.
class FirstRunScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final int hasherIterations;
  final VoidCallback onSetupDone;

  const FirstRunScreen({
    super.key,
    required this.db,
    required this.onSetupDone,
    this.hasherIterations = PasswordHasher.secureIterations,
  });

  @override
  State<FirstRunScreen> createState() => _FirstRunScreenState();
}

class _FirstRunScreenState extends State<FirstRunScreen> {
  final _name = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();

  String? _error;
  bool _busy = false;

  /// س116: هل أُنشئ المدير؟ — صادقةً تُعرض بطاقة السير الموجَّه
  /// قبل فتح الهيكلية، ولا طريق للهيكلية إلا بزرها.
  bool _created = false;

  @override
  void dispose() {
    _name.dispose();
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    final login = _login.text.trim();
    final password = _password.text;

    // س-01: الإدخال الاسم وكلمة المرور بدور «مدير» — لا حقول فارغة
    // (حد أدنى بلا قياس مبتكرَع غيره في التوثيق).
    if (name.isEmpty || login.isEmpty || password.isEmpty) {
      setState(() => _error = S.firstRunFieldsRequired);
      return;
    }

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
                decoration:       InputDecoration(
                  labelText: S.firstRunNameField,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _login,
                decoration:       InputDecoration(
                  labelText: S.usersLoginName,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                decoration:       InputDecoration(
                  labelText: S.firstRunPasswordField,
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
            ],
          ),
        ),
      ),
    );
  }
}
