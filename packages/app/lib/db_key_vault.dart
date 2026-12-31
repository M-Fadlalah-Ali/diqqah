import 'dart:typed_data' show Uint8List;

import 'package:diqqah_domain/diqqah_domain.dart'
    show BackupCipher, BackupLock, BackupVaultKeys;
import 'package:diqqah_storage/diqqah_storage.dart'
    show DatabaseKeyVault, dbKeyFromHex, dbKeyHexOf, generateDbKey;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'l10n/app_strings.dart';

/// س478 (KV-1): مفتاح القاعدة ضاع من خزنة الجهاز وقاعدة مشفرة قائمة
/// على القرص — لا توليد صامت لمفتاح جديد فوق بيانات مقفلة إلى الأبد.
/// يرمي بصوت عالٍ إلى شاشة خطأ الافتتاح برسالة تقول ماذا يفعل صاحبها
/// (استعادة آخر نسخة — يفكها رمز الاسترداد المطبوع — أو الدعم) بدل
/// «قاعدة جديدة» تبتلع المشهد.
class VaultKeyLostException implements Exception {
  @override
  String toString() => S.vaultKeyLost;
}

/// خزنة مفتاح القاعدة على الجهاز — F-150/D-210 P0-ب (س148).
///
/// المفتاح العشوائي 256-bit يولَّد مرة واحدة عند أول فتح ويُحفظ في خزنة
/// الجهاز لا في الكود (F-150 نص الـSRS): أندرويد EncryptedSharedPreferences
/// فوق Keystore، وويندوز DPAPI — افتراضات حزمة flutter_secure_storage
/// المستقرة 10.x على المنصتين بلا إعدادات يدوية. قرار المالك د-٣ (س147):
/// «مفتاح الخزنة وحده بالجيل الأول» — لا كلمة مستخدم في هذا الجيل (P1-أ
/// لاحقاً بتغليف المفتاح ورمز استرداد بجيل v7 — ن-15/ن-43).
class SecureStorageKeyVault implements DatabaseKeyVault {
  /// مفتاح التخزين داخل الخزنة — لاحقة .v1 تُهيئ جيلاً للمفتاح.
  final String _storageKey;

  /// س478: القناة الموحدة فوق flutter_secure_storage (نمط
  /// SecureSecretsBox القائم) — حقن الاختبارات صندوق ذاكرة.
  final SecureSecretsBox _box;

  /// س478 (KV-1): هل قاعدة قائمة مشفرة على القرص؟ — يقرر الافتتاح
  /// (main) ويمرره هنا: قراءة فارغة مع «صحيح» = مفتاح ضائع لا أول
  /// تشغيل. الغائب (سلوك الإرث والاختبارات الضيقة) = التوليد كما كان.
  final bool Function()? databaseExists;

  /// خزنة مفتاح القاعدة — المفتاح `diqqah.db.key.v1` (P0-ب س148).
  SecureStorageKeyVault([SecureSecretsBox? box, this.databaseExists])
      : _storageKey = 'diqqah.db.key.v1',
        _box = box ?? SecureSecretsBoxImpl();

  /// خزنة مفتاح الملفات المصاحبة (صور الأصناف) — P1-ب (س149/D-210):
  /// KEK مستقل بمفتاح تخزين خاص `diqqah.images.key.v1` — مفاتيح
  /// منفصلة للقاعدة والصور فاستقلال أثر كل طبقة وتدوير مستقبلي
  /// منفصل، وبذات افتراضات الخزنة المنصوية.
  ///
  /// س478 (KV-1 — الحد الموثق): ضياع مفتاح الصور لا يوقف الافتتاح
  /// (عقد س-123: صورة فاسدة لا تفسد البطاقة) فالتوليد هنا يبقى —
  /// الصور المشفرة القديمة تعرض نائبها ولا جديد يُقفل. الحارس
  /// [databaseExists] للقاعدة حصراً.
  SecureStorageKeyVault.forImages([SecureSecretsBox? box])
      : _storageKey = 'diqqah.images.key.v1',
        _box = box ?? SecureSecretsBoxImpl(),
        databaseExists = null;

  @override
  Future<Uint8List> loadOrCreateKey() async {
    final existing = await _box.read(_storageKey);
    if (existing != null) {
      // مفتاح قائم بالخزنة — يُعاد كما هو في كل فتح (ثبات القاعدة)،
      // وبأي صيغة شاذة رفض صوت عالٍ (dbKeyFromHex) فلا مفتاح مشوه.
      return dbKeyFromHex(existing);
    }
    // س478 (KV-1): القراءة الفارغة مع قاعدة مشفرة قائمة = المفتاح
    // ضاع — لا يولَّد جديد فوقها أبداً (كان يبتلعها صمتاً).
    if (databaseExists?.call() == true) {
      throw VaultKeyLostException();
    }
    // أول تشغيل: توليد عشوائي آمن وحفظ فوري في الخزنة قبل أي مساس
    // بالقاعدة — فشل الحفظ يفشل الافتتاح بدل تشفير بمفتاح لا يعاد.
    final key = generateDbKey();
    await _box.write(_storageKey, dbKeyHexOf(key));
    return key;
  }
}

/// صندوق أسرار مجرد — فاصل اختباري فوق flutter_secure_storage:
/// الاختبارات تحقن صندوقاً بذاكرة، والإنتاج يأخذ الخزنة المنصوية.
abstract class SecureSecretsBox {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// التنفيذ المنصوي — flutter_secure_storage (Keystore أندرويد / DPAPI
/// ويندوز) بذات افتراضات P0-ب.
class SecureSecretsBoxImpl implements SecureSecretsBox {
  final FlutterSecureStorage _storage;
  SecureSecretsBoxImpl([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// أسرار قفل النسخ الاحتياطية — P1-أ (س149/D-210): كلمة المستخدم
/// الاختيارية ورمز الاسترداد يخزنان هنا كي تُكتب النسخ الجديدة بجيل
/// v3 المقفل آلياً، ويُفك نفس الجهاز نسخته صامتاً عند الاستعادة
/// (والحقل اليدوي يقبل الكلمة أو الرمز لنسخة أخرى جهازاً).
///
/// الصدق الموثق: الرمز يخزن بالخزنة كي يُعاد عرضه وينسخ نصياً —
/// فحمايته للمقفلة تظهر عند فكها على جهاز ثانٍ أو بعد نسيان الكلمة،
/// وفقد الخزنة كلها = فقد الاثنين معاً (حد د-٣ الموثق س147).
class BackupSecretsStore {
  /// مفاتيح التخزين — لاحقة .v1 تهيئ جيلاً للإدارة المستقبلية.
  static const String _passKey = 'diqqah.backup.pass.v1';
  static const String _recoveryKey = 'diqqah.backup.recovery.v1';

  final SecureSecretsBox _box;
  BackupSecretsStore({SecureSecretsBox? box})
      : _box = box ?? SecureSecretsBoxImpl();

  /// القفل المخزن — null إن لم يُعيّن أو نقص أحد السرّين (قفل نصفي
  /// لا يقبل: إما سرّان معاً أو لا قفل — فلا نسخة v3 بمادة واحدة).
  Future<BackupLock?> loadLock() async {
    final pass = await _box.read(_passKey);
    final recovery = await _box.read(_recoveryKey);
    if (pass == null || pass.isEmpty) return null;
    if (recovery == null || recovery.isEmpty) return null;
    return BackupLock(password: pass, recoveryCode: recovery);
  }

  /// حفظ القفل — فشل الكتابة يرمي (صوت عالٍ) فلا قفل ناقص يُكتب به.
  Future<void> saveLock(BackupLock lock) async {
    await _box.write(_passKey, lock.password);
    await _box.write(_recoveryKey, lock.recoveryCode);
  }

  /// إزالة القفل — النسخ الجديدة تعود لجيل v2، والمقفلة القائمة
  /// تبقى بكلمتها ورمزها (تُفك بهما لا بشيء من هذه الخزنة).
  Future<void> clearLock() async {
    await _box.delete(_passKey);
    await _box.delete(_recoveryKey);
  }
}

/// مفاتيح نسخ الخزنة — د11 (س229/D-225 الجزء الأول بكلمة المالك
/// «ابدأ د11»): جذر عشوائي 256-bit لكل جهاز يولَّد في خزنة الجهاز عند
/// أول تشغيل (Keystore أندرويد / DPAPI ويندوز — بذات افتراضات P0-ب
/// س148)، ومعه رمز استرداد بنمط v3 القائم يُطبع مرة واحدة عند أول
/// تشغيل (ويبقى قابلاً للعرض من الخزنة بعرف الصدق ذاته). النسخ غير
/// المقفلة تُكتب بجيل v4: تُفك هنا صامتاً بمفتاح هذا الجهاز، وعلى أي
/// جهاز آخر برمز الاسترداد — فسيناريو «فتح النسخة على أي جهاز» (N-005)
/// يلتئم بالرمز بلا كسر (خلاف المحضر الاستشاري المحسوم بد11).
class VaultBackupKeys {
  /// مفاتيح التخزين — لاحقة .v1 تهيئ جيلاً للإدارة المستقبلية (نمط
  /// BackupSecretsStore عينه).
  static const String _rootKey = 'diqqah.backup.root.v1';
  static const String _recoveryKey = 'diqqah.backup.recovery.v1';
  static const String _revealedKey = 'diqqah.backup.recovery.shown.v1';

  /// س478 (KV-2): النسخة المشتركة بلا حقن — كل نداء الإنتاج (الافتتاح
  /// ومركز النسخ والإعدادات) يمر بها فلا يتنافس اثنان على التوليد.
  static VaultBackupKeys? _shared;

  final SecureSecretsBox _box;

  /// س478 (KV-2): الرحلة الجارية — النداءات المتزامنة تنتظر المستقبل
  /// ذاته فتولَّد المواد مرة واحدة لا مرة لكل مستدعٍ (كان يمكن أن يولي
  /// كلٌّ جذراً ورمزاً مختلفين فيكتب آخرهما فوق أولهما فلا يفتح ما عُرض
  /// على صاحب الجهاز). **وتُنسى الرحلة بانتهائها نجاحاً أو فشلاً:**
  /// الناجحة تخلف نتيجتها [ _cachedKeys] والفاشلة لا تخلف شيئاً —
  /// فلا يُنتظر مستقبلٌ من منطقة زمنية ماتت (درس س478: الاختبارات
  /// الزائفة تسمم مذكرة المستقبلات فيعلق من بعدها إلى الأبد).
  Future<BackupVaultKeys>? _inFlight;

  /// س478 (KV-2): النتيجة بعد النجاح — قيمٌ لا مستقبلات، فالعبور بين
  /// الأزمنة آمن.
  BackupVaultKeys? _cachedKeys;

  VaultBackupKeys._(this._box);

  /// س478 (KV-2): المصنع — بلا حقن نسخة العمل الواحدة للعملية كلها،
  /// وبالحقن (الاختبارات) نسخة مستقلة بعزلها القائم.
  factory VaultBackupKeys({SecureSecretsBox? box}) {
    if (box != null) return VaultBackupKeys._(box);
    return _shared ??= VaultBackupKeys._(SecureSecretsBoxImpl());
  }

  /// المواد القائمة — null إن غاب أحد السرّين أو نقص (مواد نصفية لا
  /// تُعاد: النسخ تُكتب v4 بالجذر والرمز معاً أو تنخفض v2 موثقة).
  Future<BackupVaultKeys?> load() async {
    final root = await _box.read(_rootKey);
    final recovery = await _box.read(_recoveryKey);
    if (root == null || root.isEmpty) return null;
    if (recovery == null || recovery.isEmpty) return null;
    return BackupVaultKeys(
        rootKey: dbKeyFromHex(root), recoveryCode: recovery);
  }

  /// المواد حاضرة أو مولَّدة — أول تشغيل: توليد الجذر العشوائي
  /// (256-bit بنمط مفتاح القاعدة ذاته) والرمز (بنمط v3 حرفاً) وحفظهما
  /// فوراً قبل أي نسخة تُكتب بهما؛ والقائمان يُعادان كما هما (آمن
  /// التكرار — الجذر ثابت فالنسخ تُقرأ عبر الإقلاعات).
  Future<BackupVaultKeys> loadOrCreate() {
    final cached = _cachedKeys;
    if (cached != null) return Future.value(cached);
    return _inFlight ??= _doCreateAndMemo();
  }

  Future<BackupVaultKeys> _doCreateAndMemo() async {
    try {
      final existing = await load();
      if (existing != null) {
        _cachedKeys = existing;
        return existing;
      }
      final root = generateDbKey();
      final recovery = BackupCipher.generateRecoveryCode();
      await _box.write(_rootKey, dbKeyHexOf(root));
      await _box.write(_recoveryKey, recovery);
      final keys = BackupVaultKeys(rootKey: root, recoveryCode: recovery);
      _cachedKeys = keys;
      return keys;
    } finally {
      _inFlight = null;
    }
  }

  /// هل طُبع الرمز مرة واحدة عند أول تشغيل؟ — الراية بالخزنة ذاتها
  /// (لا بshared_preferences: سرٌّ فلا يخرج من الخزنة).
  Future<bool> recoveryRevealed() async {
    final flag = await _box.read(_revealedKey);
    return flag != null && flag == '1';
  }

  /// وسم الطباعة الواحدة — بعد حوار «سجّلته» حصراً فلا يعود تلقائياً.
  Future<void> markRecoveryRevealed() async {
    await _box.write(_revealedKey, '1');
  }
}

/// خزنة جذر السجلات — د11 الجزء الثاني (س230/D-225): جذر عشوائي
/// 256-bit لكل جهاز يولَّد بخزنة الجهاز عند أول تشغيل (Keystore
/// أندرويد / DPAPI ويندوز — بذات افتراضات مفتاح القاعدة P0-ب س148)
/// ويُعطى لمشفر السجلات (DiqqahDatabase.logRootKey) فيُختم به سجلان
/// الأحداث والأخطاء، ويسافر مغلَّفاً بالنسخة (سجل نوع 4 تحت DEK)
/// مع إعادة ختم السجلات بجذر الجهاز المستقر عليه عند الاستعادة —
/// مستقل عن جذر النسخ بقرار الفصل الموثق (فصل النطاقات من الجذر لا
/// من الاشتقاق حصراً — عقد LogCipher القائم).
class LogRootVault {
  /// مفتاح التخزين — لاحقة .v1 تهيئ جيلاً للإدارة المستقبلية (نمط
  /// BackupSecretsStore/VaultBackupKeys عينه).
  static const String _rootKey = 'diqqah.log.root.v1';

  /// س478 (KV-2): النسخة المشتركة بلا حقن — عين VaultBackupKeys
  /// (الافتتاح ومركز النسخ على العملية كلها).
  static LogRootVault? _shared;

  final SecureSecretsBox _box;

  /// س478 (KV-2): الرحلة الجارية — عين VaultBackupKeys (تُنسى
  /// بانتهائها فلا يُنتظر مستقبل من منطقة ميتة — درس س478).
  Future<List<int>>? _inFlight;

  /// س478 (KV-2): النتيجة بعد النجاح — قيم لا مستقبلات.
  List<int>? _cachedRoot;

  LogRootVault._(this._box);

  /// س478 (KV-2): المصنع — بلا حقن نسخة العمل الواحدة، وبالحقن نسخة
  /// مستقلة للاختبارات.
  factory LogRootVault({SecureSecretsBox? box}) {
    if (box != null) return LogRootVault._(box);
    return _shared ??= LogRootVault._(SecureSecretsBoxImpl());
  }

  /// الجذر الحاضر أو المولَّد — أول تشغيل يولد ويكتب فوراً قبل أي
  /// ختم (فشل الكتابة يرمي بصوت عالٍ فلا جذر بلا خزنة — نمط س148)،
  /// والقائم يُعاد كما هو (آمن التكرار).
  Future<List<int>> loadOrCreate() {
    final cached = _cachedRoot;
    if (cached != null) return Future.value(cached);
    return _inFlight ??= _doCreateAndMemo();
  }

  Future<List<int>> _doCreateAndMemo() async {
    try {
      final existing = await _box.read(_rootKey);
      if (existing != null && existing.isNotEmpty) {
        final root = dbKeyFromHex(existing);
        _cachedRoot = root;
        return root;
      }
      final root = generateDbKey();
      await _box.write(_rootKey, dbKeyHexOf(root));
      _cachedRoot = root;
      return root;
    } finally {
      _inFlight = null;
    }
  }
}

/// الجذر الحي لمشفر السجلات — تحميل أو توليد من خزنة الجهاز، وفشلها
/// يعيد null فيبقى الجذر الإرثي المضمّن (انخفاض موثق بنمط مواد النسخ
/// عينه: أحداث مختومة إرثياً تُقرأ على أي جهاز، والنسخ بجيلها القائم).
/// مستدعى الافتتاح (main.dart) والكتابة (مركز النسخ/الإعدادات) —
/// لا خزنة بلا صوت ولا قناة غائبة تفسر استثناءها هنا.
Future<List<int>?> loadLiveLogRootOrNull() async {
  try {
    return await LogRootVault().loadOrCreate();
  } catch (_) {
    return null;
  }
}
