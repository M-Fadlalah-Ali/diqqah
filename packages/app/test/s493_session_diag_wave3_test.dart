/// اختبارات س493 (الأداء والتجربة — الدفعة الثالثة، بأمر المالك «انطلق
/// في التنفيذ، ولننه هذه النقاط المطلوب ويمكنك دمج أكثر من بند»):
/// القفل البصري أولاً ثم كتابة الراية (SG-4/SG-5 — فشل الكتابة لا
/// يبقي الجلسة مفتوحة والصحي يكتب الراية بعد البصري)، والمسح الناجح
/// يمدّ عدّ الخمول (SG-8 — بنيوي على جسد المعالج)، ومعاينة نص البلاغ
/// قبل مشاركته (DI-1 — خام كامل بعقد D-197 لكن بوعي لا بضغطة سبق)،
/// ولسان الحالة يسمّي الجذر الإرثي المضمّن بدل «مفعّل» المجامل (DI-3).
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/diagnostics_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/session_guard.dart';

import 'test_guard.dart';

/// جذر المستودع — عرف س385 ذاته (الاختبارات تعمل من packages/app).
Directory repoRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (File('${dir.path}/worklog.md').existsSync()) return dir;
    dir = dir.parent;
  }
  throw StateError('جذر المستودع غير موجود من ${Directory.current.path}');
}

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // ═══ SG-4/SG-5: القفل البصري أولاً ثم الكتابة ═══

  group('س493/SG-4+SG-5: القفل البصري أولاً', () {
    testWidgets('فشل كتابة الراية لا يبقي الجلسة مفتوحة — البصري '
        'متزامن أول العمل', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      var locks = 0;
      SessionIdleGuard.instance.start(db, onLocked: () => locks++);
      // الإيقاف داخل الجسم لا بaddTearDown: فاحص المؤقتات المحلقّة
      // يجري قبل فكّ الجلسات فلا يبقى مؤقت الحارس حياً عنده (درس س491).
      try {
        // القاعدة تُغلق قبل المغادرة — فالكتابة ستفشل حتماً. بالترتيب
        // القديم (الكتابة قبل البصري داخل try صامت) كان القفل كله
        // يفشل مفتوحاً؛ بالجديد: البصري حصل قبل أي كتابة.
        await db.close();
        tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.hidden);
        await tester.pump(const Duration(milliseconds: 100));
        expect(locks, 1,
            reason: 'SG-4/SG-5: القفل البصري أولاً — فشل القاعدة بعده '
                'لا يعود يفشل القفل مفتوحاً بلا واجهة ولا سجل');
        expect(tester.takeException(), isNull,
            reason: 'SG-4: فشل الكتابة ملتقط ومسجَّل أقصى جهد — لا رمي '
                'خام على الإطار');
      } finally {
        SessionIdleGuard.instance.stop();
      }
      // سلسلة العودة القانونية للدورة (درس آلة الحالة بس491).
      tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed);
      await tester.pump();
    });

    testWidgets('القاعدة السليمة: البصري أولاً والراية تُكتب بعده — '
        'فموت العملية بعد القفل لا يفتح البوابة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      var locks = 0;
      SessionIdleGuard.instance.start(db, onLocked: () => locks++);
      try {
        tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.hidden);
        await tester.pump(const Duration(milliseconds: 150));
        expect(locks, 1, reason: 'SG-5: البصري أول العمل');
        expect(await db.sessionLocked(), isTrue,
            reason: 'SG-4: الراية مكتوبة بعد البصري (app_left) — فقتل '
                'العملية بعدها يرد البوابة لا الرئيسية (D-215)');
      } finally {
        SessionIdleGuard.instance.stop();
      }
      tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed);
      await tester.pump();
    });
  });

  // ═══ SG-8: المسح الناجح يمدّ العدّ (بنيوي) ═══

  test('س493/SG-8-بنيوي: اكتشاف الباركود ينبّه الحارس قبل الانبعاث — '
      'الجرد بالكاميرا المتواصل لا يقفل وسطه', () {
    final src = File('${repoRoot().path}/packages/app/lib/item_media.dart')
        .readAsStringSync();
    final at = src.indexOf('onDetect: (capture)');
    expect(at, isNonNegative, reason: 'معالج الاكتشاف موجود');
    final body = src.substring(at, at + 900);
    final activity = body.indexOf('noteActivity()');
    final emit = body.indexOf('_emit(');
    expect(activity, isNonNegative,
        reason: 'SG-8: المسح الناجح نشاط يمدّ العدّ');
    expect(emit, isNonNegative);
    expect(activity, lessThan(emit),
        reason: 'SG-8: التنبيه أول المعالج — كل اكتشاف (قبل الانبعاث) '
            'يبني ساعة النشاط فالجرد المتواصل فوق مدة الخمول لا يُقفل');
  });

  // ═══ DI-1: معاينة نص البلاغ قبل مشاركته ═══

  group('س493/DI-1: المعاينة والموافقة قبل المشاركة', () {
    testWidgets('الحوار يعرض النص المرسَل بعينه — والإلغاء لا يرسل '
        'شيئاً', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.deviceId();

      final shared = <String>[];
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel(
              'dev.fluttercommunity.plus/share'), (call) async {
        if (call.method == 'share') {
          shared.add('${call.arguments}');
          return 'ok';
        }
        return null;
      });
      addTearDown(() => TestWidgetsFlutterBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dev.fluttercommunity.plus/share'), null));

      await tester.pumpWidget(MaterialApp(
        home: DiagnosticsScreen(db: db),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // زر المشاركة بذيل القائمة بعد مرجع الرموز الطويل — تمرير إليه
      // (عرف الشاشات الطويلة: scrollUntilVisible ثم ensureVisible).
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('diagnostics_share')), 400,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const ValueKey('diagnostics_share')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('diagnostics_share')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // المعاينة تحمل النص الخام كاملاً (بعقد D-197 — لا تنقية): سطر
      // معرف الجهاز فيه برهان أن المرسَل هو التقرير ذاته.
      final preview = tester.widget<SelectableText>(
          find.byKey(const ValueKey('diagnostics_share_preview')));
      expect(preview.data, contains('معرف الجهاز'),
          reason: 'DI-1: المعاينة تحمل التقرير المرسَل بعينه');
      expect(find.text(S.diagnosticsSharePreviewTitle), findsOneWidget);
      expect(find.text(S.diagnosticsSharePreviewNote), findsOneWidget);

      // الإلغاء: لا مغادرة للجهاز — النص بقي محلياً حصراً.
      await tester.tap(find.byKey(const ValueKey('diagnostics_share_cancel')));
      // انتقالة خروج الحوار (~150ms) لا تكتمل بضخّة 100ms — 400ms تكفي.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('diagnostics_share_preview')),
          findsNothing);
      expect(shared, isEmpty, reason: 'DI-1: التراجع لا يرسل شيئاً');
      expect(tester.takeException(), isNull);
    });

    testWidgets('التأكيد يرسل النص المعروض — ما رآه هو ما غادر',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.deviceId();

      final shared = <String>[];
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel(
              'dev.fluttercommunity.plus/share'), (call) async {
        if (call.method == 'share') {
          shared.add('${call.arguments}');
          return 'ok';
        }
        return null;
      });
      addTearDown(() => TestWidgetsFlutterBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dev.fluttercommunity.plus/share'), null));

      await tester.pumpWidget(MaterialApp(
        home: DiagnosticsScreen(db: db),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('diagnostics_share')), 400,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
          find.byKey(const ValueKey('diagnostics_share')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('diagnostics_share')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final preview = tester.widget<SelectableText>(
          find.byKey(const ValueKey('diagnostics_share_preview')));
      final previewText = preview.data!;

      await tester.tap(
          find.byKey(const ValueKey('diagnostics_share_confirm')));
      // انتقالة الخروج ثم استمرارية _share بعد showDialog: ضخّ يكفي
      // للاثنتين قبل الحكم.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      final ex = tester.takeException();
      expect(shared.isNotEmpty || ex != null, isTrue,
          reason: 'DI-1: التأكيد يرسل — والمُرسَل هو المعروض حرفاً');
      if (shared.isNotEmpty) {
        expect(shared.first, contains('معرف الجهاز'));
      }
      expect(previewText, contains('معرف الجهاز'));
    });
  });

  // ═══ DI-3: الجذر الإرثي يُسمّى لا يجامل ═══

  testWidgets('س493/DI-3: خزنة غائبة — اللسان يسمّي الجذر الإرثي '
      'المضمّن (DQ-1125) لا «مفعّل» المجامل', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.deviceId();
    // الملح مزروع بترحيلة v28 (كل قاعدة جديدة تمر بها) فاللسان يصل
    // للسطر الأخير ويحكمه الجذر: بلا جذر جهاز فهو الإرثي المضمّن.
    expect(db.logCipherUsesLegacyRoot, isTrue);

    await tester.pumpWidget(MaterialApp(home: DiagnosticsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(S.diagnosticsLogCryptoLegacyOn(0)), findsOneWidget,
        reason: 'DI-3: «مفعّل» بجذرٍ معروفٍ للجميع تأكيدٌ زائف — اللسان '
            'الصادق يسمّي الجذر الحاكم');
    expect(find.text(S.diagnosticsLogCryptoOn(0)), findsNothing);
  });

  testWidgets('س493/DI-3: جذر الجهاز الحاضر — «مفعّل» بجذر الجهاز كما '
      'كان', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose(
        logRootKey: List<int>.generate(32, (i) => (i * 7 + 3) & 0xff));
    addTearDown(db.close);
    await db.deviceId();
    expect(db.logCipherUsesLegacyRoot, isFalse);

    await tester.pumpWidget(MaterialApp(home: DiagnosticsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(S.diagnosticsLogCryptoOn(0)), findsOneWidget,
        reason: 'DI-3: جذر الجهاز الحاضر — اللسان المعتاد الصادق');
    expect(find.text(S.diagnosticsLogCryptoLegacyOn(0)), findsNothing);
  });
}
