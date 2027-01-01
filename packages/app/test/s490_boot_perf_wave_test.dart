/// اختبارات س490 (الأداء والتجربة من مراجعة 0.311 — دفعتها الأولى:
/// عائلة الإقلاع): مفتاح الصور لا يحبس الباب والمسح خلف أول إطار
/// (MN-1)، فشل مركز النسخ صوت لا صمت برايته بالمتلبيات (MN-2)،
/// النسخ الحساس يُمسح من الحافظة بعد دقيقة (MN-3)، حوار رمز
/// الاسترداد لا يُوسم إلا بـ«سجّلته» (MN-4)، وشاشة الخطأ بملخصها
/// المرحلي وتفاصيلها خلف كشف (MN-5).
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/backup_center.dart';
import 'package:diqqah_app/backup_reminders.dart';
import 'package:diqqah_app/boot_images.dart';
import 'package:diqqah_app/clipboard_guard.dart';
import 'package:diqqah_app/gate_error_screen.dart';
import 'package:diqqah_app/l10n/strings_ar.dart' show SAr;
import 'package:diqqah_app/vault_recovery_dialog.dart';

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // ═══════════════ MN-1: الصور لا تحبس الباب ═══════════════

  group('س490/MN-1: مفتاح الصور بأقصى جهد والمسح خلف أول إطار', () {
    test('فشل المفتاح يعيد null ولا يرمي — وخطؤه يُسلَّم للصوت', () async {
      Object? heard;
      final cipher = await BootImages.loadCipher(
        () async => throw StateError('vault gone'),
        onKeyFailure: (e) async => heard = e,
      );
      expect(cipher, isNull,
          reason: 'MN-1: عطل الصور ميزة ثانوية — لا يسقط الافتتاح كله');
      expect(heard, isA<StateError>(),
          reason: 'MN-1: الفشل يُسجل بصوته (DQ-1139 عند المستدعي)');
    });

    test('المفتاح السليم يعيد المشفر', () async {
      final cipher = await BootImages.loadCipher(
        () async => Uint8List.fromList(List.filled(32, 7)),
      );
      expect(cipher, isNotNull);
    });

    testWidgets('المسح لا يبدأ قبل أول إطار ويغطي فشله بلا رمي',
        (tester) async {
      final frameGate = Completer<void>();
      var scanned = 0;
      (int, int)? reported;
      BootImages.scheduleMigration(
        afterFrame: () => frameGate.future,
        scan: () async {
          scanned++;
          throw StateError('scan died');
        },
        onMigrationFailures: (m, f) async => reported = (m, f),
      );
      await tester.pump(const Duration(milliseconds: 5));
      expect(scanned, 0,
          reason: 'MN-1: المسح خلف أول إطار — لا يُنتظر قبل أي شاشة');
      frameGate.complete();
      await tester.pump(const Duration(milliseconds: 10));
      expect(scanned, 1);
      expect(reported, isNull,
          reason: 'MN-1: الفشل الكلي للمسح بلا رمي وبلا تسليم جزئي — '
              'المحاولة القادمة عند الافتتاح التالي');
    });

    testWidgets('الفشل الجزئي بالمسح يُسلَّم عدّه للصوت', (tester) async {
      (int, int)? reported;
      BootImages.scheduleMigration(
        afterFrame: () async {},
        scan: () async => (12, 3),
        onMigrationFailures: (m, f) async => reported = (m, f),
      );
      await tester.pump(const Duration(milliseconds: 10));
      expect(reported, (12, 3),
          reason: 'MN-1: DQ-1124 بعينه القائم — عدّ الفاشل يمر للصوت');
    });
  });

  // ═══════════════ MN-2: فشل المركز صوت لا صمت ═══════════════

  group('س490/MN-2: راية تعذر المركز بالمتلبيات', () {
    setUp(() => BackupCenter.startFailed.value = false);
    tearDown(() => BackupCenter.startFailed.value = false);

    testWidgets('المركز الفاشل: الراية تظهر والصحة الغائبة لا تخفيها',
        (tester) async {
      BackupCenter.startFailed.value = true;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BackupRemindersPanel(
            healthListenable: ValueNotifier<BackupHealth?>(null),
            onCreateNow: () async {},
            onOpenCatalog: () {},
          ),
        ),
      ));
      await tester.pump();
      expect(find.text(SAr.remindersCenterDownTitle), findsOneWidget);
    });

    testWidgets('المركز الحي (بلا راية) والصحة الغائبة: لا صف كاذب',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BackupRemindersPanel(
            healthListenable: ValueNotifier<BackupHealth?>(null),
            onCreateNow: () async {},
            onOpenCatalog: () {},
          ),
        ),
      ));
      await tester.pump();
      expect(
          find.text(SAr.remindersCenterDownTitle), findsNothing,
          reason: 'MN-2: أثناء البدء الطبيعي (بلا فشل) لا راية — الإفصاح '
              'لفشل البدء حصراً');
    });
  });

  // ═══════════════ MN-3: النسخ الحساس يُمسح ═══════════════

  group('س490/MN-3: الحافظة تُمسح بعد المهلة', () {
    test('النسخ فوراً ثم المسح بعد المهلة — وكلٌّ بالمسار المحقون',
        () async {
      final writes = <String>[];
      await copySensitiveWithAutoClear(
        'RECOVERY-SECRET',
        delay: const Duration(seconds: 60),
        debugDelay: (d) async => writes.add('waited:${d.inSeconds}'),
        debugClear: (t) async => writes.add(t),
      );
      expect(writes, ['RECOVERY-SECRET', 'waited:60', ''],
          reason: 'MN-3: النسخ فوراً ثم انتظار المهلة ثم تفريغ الحافظة');
    });

    test('إخفاق المسح لا يرمي على مستدعيه', () async {
      var failed = false;
      await copySensitiveWithAutoClear(
        'RECOVERY-SECRET',
        debugDelay: (d) async {},
        debugClear: (t) async {
          if (t.isEmpty) {
            failed = true;
            throw StateError('clipboard locked');
          }
        },
      );
      expect(failed, isTrue,
          reason: 'المسح جُرب فعلاً');
    });
  });

  // ═══════════════ MN-4: لا يوسم إلا بسجّلته ═══════════════

  group('س490/MN-4: حوار رمز الاسترداد', () {
    testWidgets('النقر خارج الحوار لا يغلقه', (tester) async {
      var recorded = false;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          return Scaffold(
            body: OutlinedButton(
              onPressed: () async {
                recorded = await showVaultRecoveryCodeDialog(
                    context, 'RC-1234');
              },
              child: const Text('open'),
            ),
          );
        }),
      ));
      await tester.tap(find.text('open'));
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget);
      // نقرة خارج الحوار (زاوية الشاشة).
      await tester.tapAt(const Offset(5, 5));
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget,
          reason: 'MN-4: barrierDismissible false — الرمز لا يمر بنقرة '
              'طائشة');
      expect(recorded, isFalse);
    });

    testWidgets('«سجّلته» وحده يوسم الحوار معروضاً', (tester) async {
      var recorded = false;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          return Scaffold(
            body: OutlinedButton(
              onPressed: () async {
                recorded = await showVaultRecoveryCodeDialog(
                    context, 'RC-1234');
              },
              child: const Text('open'),
            ),
          );
        }),
      ));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('vault_recovery_recorded')));
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(recorded, isTrue,
          reason: 'MN-4: markRecoveryRevealed لا يستدعى إلا بهذا الطريق');
    });

    testWidgets('زر النسخ يعمل والحوار باقٍ', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          return Scaffold(
            body: OutlinedButton(
              onPressed: () =>
                  showVaultRecoveryCodeDialog(context, 'RC-1234'),
              child: const Text('open'),
            ),
          );
        }),
      ));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.copy));
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget,
          reason: 'MN-4: النسخ لا يغلق الحوار — «سجّلته» وحده يغلقه');
    });
  });

  // ═══════════════ MN-5: الملخص والتفاصيل خلف كشف ═══════════════

  group('س490/MN-5: شاشة الخطأ بملخصها', () {
    testWidgets('بملخص: الخام خلف الكشف — لا مسارات ظاهرة افتراضاً',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: GateErrorScreen(
          message:
              'فتح قاعدة البيانات: FileSystemException: /home/user/x.db',
          stageSummary: 'فتح قاعدة البيانات',
          onRetry: () {},
        ),
      ));
      expect(find.text('فتح قاعدة البيانات'), findsOneWidget);
      expect(
        find.textContaining('FileSystemException'),
        findsNothing,
        reason: 'MN-5: الاستثناء الخام لا يظهر افتراضاً — خلف الكشف',
      );
      await tester.tap(find.textContaining('التفاصيل التقنية'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('FileSystemException'),
        findsOneWidget,
        reason: 'MN-5: قيمة الدعم قائمة — بيد صاحبه خلف الكشف',
      );
    });

    testWidgets('بلا ملخص: السلوك القديم كاملاً (شاشات الاستدعاء القديمة)',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: GateErrorScreen(
          message: 'raw failure text',
          onRetry: () {},
        ),
      ));
      expect(find.text('raw failure text'), findsOneWidget,
          reason: 'MN-5: الغائب = القديم حرفاً — لا كسر للاستدعاءات');
    });
  });
}
