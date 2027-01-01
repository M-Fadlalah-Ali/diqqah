/// اختبارات س491 (أولوية البيانات — أمر المالك «النسخ الاحتياطي للبيانات
/// يجب أن يكون مستقلاً عن الصور، وكذلك الاسترجاع والمزامنة، فالأولوية
/// للبيانات»): تعذر جمع الصور لا يهدم نسخة البيانات (backupTo)،
/// والصور الفاسدة تُفصح ولا تحجب الاستعادة (prepareRestore)، وتعذر
/// استبدال الصور لا يقلب استعادةً اكتملت بياناتُها فشلاً كاذباً
/// (applyRestore) — وبلا التزام صوت (onImagesIssue).
library;

import 'dart:io';
import 'dart:typed_data' show Uint8List;

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  late Directory tempDir;
  late DiqqahDatabase db;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('s491_data_first');
    db = DiqqahDatabase(filePath: p.join(tempDir.path, 'src.db'));
    await db.customSelect('SELECT 1').get();
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Directory seededImages(String name, {required bool encrypted}) {
    final dir = Directory(p.join(tempDir.path, name, 'images'));
    dir.createSync(recursive: true);
    if (encrypted) {
      // بطاقة صورة مشفرة (المجرد سحرها يكفي — لا مفتاح فك يُمرَّر).
      final bytes = <int>[
        ...Uint8List.fromList('DQIMGENC'.codeUnits),
        ...List<int>.generate(64, (i) => i),
      ];
      File(p.join(dir.path, 'item-1.jpg')).writeAsBytesSync(bytes);
    } else {
      File(p.join(dir.path, 'item-1.jpg'))
          .writeAsBytesSync(List<int>.generate(512, (i) => i % 256));
    }
    return dir;
  }

  test(
      'س491/النسخ: تعذر جمع الصور لا يهدم نسخة البيانات — والصوت واجب',
      () async {
    final imagesRoot = seededImages('enc', encrypted: true);
    final target = p.join(tempDir.path, 'backup-data-only.diqqah');
    final issues = <Object>[];
    final hash = await backupTo(
      db,
      target,
      includeImages: true,
      imagesDir: imagesRoot,
      onImagesIssue: issues.add,
    );
    expect(hash, isNotEmpty, reason: 'س491: بصمة نسخة البيانات قائمة');
    expect(await File(target).exists(), isTrue,
        reason: 'س491: ملف القاعدة كُتب — البيانات محفوظة');
    expect(await File(imagesSiblingPath(target)).exists(), isFalse,
        reason: 'س491: لا ملف صور لاصق — النسخة بيانات حصراً صادقة');
    expect(issues, hasLength(1),
        reason: 'س491: لا التزام صامت — المسألة سُلّمت للصوت');
  });

  test('س491/النسخ: الغائب عن الاختيار يحتفظ بالسلوك القديم (الرمي)',
      () async {
    final imagesRoot = seededImages('enc2', encrypted: true);
    final target = p.join(tempDir.path, 'backup-old-behavior.diqqah');
    await expectLater(
      backupTo(db, target, includeImages: true, imagesDir: imagesRoot),
      throwsA(isA<StateError>()),
      reason: 'من لم يختر الأولوية الجديدة لا يتغير عليه شيء',
    );
  });

  test(
      'س491/الاسترجاع: تعذر استبدال الصور لا يقلب استعادةً اكتملت '
      'بياناتُها فشلاً كاذباً', () async {
    final imagesRoot = seededImages('plain', encrypted: false);
    final target = p.join(tempDir.path, 'backup-restore.diqqah');
    await backupTo(db, target, includeImages: true, imagesDir: imagesRoot);
    final candidate =
        await prepareRestore(target, appSchemaVersion: db.schemaVersion);
    addTearDown(candidate.dispose);
    expect(candidate.hasImages, isTrue);

    // الهبوط: مسار الصور يشغله ملف عادي — الاستبدال سيفشل حتماً.
    final restoreDir = Directory(p.join(tempDir.path, 'landing'));
    await restoreDir.create(recursive: true);
    final livePath = p.join(restoreDir.path, 'diqqah.db');
    final restoreDb = DiqqahDatabase(filePath: livePath);
    await restoreDb.customSelect('SELECT 1').get();
    final imagesPath = p.join(restoreDir.path, 'images');
    await File(imagesPath).writeAsString('ملف يشغل مسار المجلد');

    final issues = <String>[];
    final snapshotPath = await applyRestore(
      db: restoreDb,
      candidate: candidate,
      currentDbPath: livePath,
      imagesDir: Directory(imagesPath),
      onImagesIssue: (m) async => issues.add(m),
    );
    await restoreDb.close();

    expect(issues, hasLength(1),
        reason: 'س491: إفصاح لا صمت — واستبدال الصور هو المسألة الوحيدة');
    expect(issues.single, contains('استُرجعت البيانات'));
    // البيانات استُبدلت فعلاً فوق القرص — لا فشلاً كاذباً.
    expect(fileIsPlaintextSqlite(livePath), isTrue,
        reason: 'س491: ملف القاعدة المستعاد قائم وقابل للفتح');
    // لقطة رجوع القاعدة قائمة (قبل الصور كتبت أم لا — لقطة القاعدة
    // أساس لا يُمس).
    expect(await File(snapshotPath).exists(), isTrue);
  });
}
