/// اختبارات س491 (الأداء والتجربة بقانون أولوية البيانات وأجوبة المالك
/// الأربعة): تعليق حارس الجلسة حول المسارات الخارجية (SG-1 — المسار
/// القصير يعود سالماً والغياب الطويل يُقفل عند العودة)، وغلاف الخصوصية
/// بمغادرة التركيز (SG-6 — يغطي معاينة المبدّل ولا يمس اللقطة اليدوية
/// D-248)، وتوسيع مرشحي مجلد التنزيلات (DS-1).
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:path/path.dart' as p;

import 'package:diqqah_app/device_status.dart' show defaultImportDirectory;
import 'package:diqqah_app/privacy_cover.dart';
import 'package:diqqah_app/session_guard.dart';

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  // ═══════════ SG-1: المسار الخارجي معلَّق لا مضروب ═══════════

  group('س491/SG-1: تعليق الحارس حول المسارات الخارجية', () {
    testWidgets('المسار المعلَّق: paused خلاله لا يقفل — والعودة '
        'القصيرة سالمة', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      var locks = 0;
      SessionIdleGuard.instance.start(db, onLocked: () => locks++);
      // الإيقاف داخل الجسم لا بaddTearDown: فاحص المؤقتات المحلقّة
      // يجري قبل فكّ الجلسات فلا يبقى مؤقت الحارس حياً عنده.
      try {
        await SessionIdleGuard.instance.suspendWhile(() async {
          // المنتقي مفتوح: التطبيق بالخلفية (paused) والقانون قائم —
          // لكن المسار معلَّق فلا قفلاً يضرب مسودة صاحبه.
          tester.binding
              .handleAppLifecycleStateChanged(AppLifecycleState.paused);
          await tester.pump(const Duration(milliseconds: 50));
          expect(locks, 0,
              reason: 'SG-1: المسار القصير لا يهدم الجلسة ولا مسودتها');
        });
        expect(locks, 0, reason: 'SG-1: العودة القصيرة بلا قفل');
      } finally {
        SessionIdleGuard.instance.stop();
      }
      // سلسلة العودة القانونية للدورة (paused → hidden → inactive →
      // resumed) — آلة الحالة بFlutter ترفض القفز المباشر.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    });

    testWidgets('الغياب الطويل خلال المسار يُقفل عند العودة — الباب '
        'لا يبقى مفتوحاً لمن نسي نفسه', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose(
          passwordUpgradeIterations: 60);
      addTearDown(db.close);
      var locks = 0;
      SessionIdleGuard.instance.start(db, onLocked: () => locks++);

      // ساعة الحائط المحقونة (عرف saveOverride — ما يُختبر هو ما يشغّل).
      final base = DateTime(2027, 1, 1, 10);
      var clockNow = base;
      SessionIdleGuard.debugNowOverride = () => clockNow;
      addTearDown(() => SessionIdleGuard.debugNowOverride = null);
      // الإيقاف داخل الجسم (درس فاحص المؤقتات — انظر الاختبار الأول).
      try {
        await SessionIdleGuard.instance.suspendWhile(() async {
          tester.binding
              .handleAppLifecycleStateChanged(AppLifecycleState.paused);
          await tester.pump();
          // غياب 11 دقيقة (الخمول الافتراضي 10).
          clockNow = base.add(const Duration(minutes: 11));
        });
        await tester.pump();
        expect(locks, 1,
            reason: 'SG-1: تجاوز الغياب مدة الخمول — القفل عند العودة');
      } finally {
        SessionIdleGuard.instance.stop();
      }
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    });
  });

  // ═══════════ SG-6: غلاف الخصوصية بمغادرة التركيز ═══════════

  group('س491/SG-6: غلاف الخصوصية', () {
    testWidgets('يظهر بمغادرة التركيز ويرتفع بالعودة — واللقطة '
        'اليدوية (resumed) لا تراه', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: AppPrivacyCover(
          child: Scaffold(body: Text('secret content')),
        ),
      ));
      // الحي بتركيزه: لا غلاف — اللقطة اليدوية (D-248) تعمل.
      expect(find.byKey(const ValueKey('privacy_cover')), findsNothing);
      // مغادرة التركيز: الغلاف فوق كل شيء (معاينة المبدّل).
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byKey(const ValueKey('privacy_cover')), findsOneWidget,
          reason: 'SG-6: المصغرة تُلتقط بعد inactive — فترى الغلاف');
      // العودة الحية: الغلاف يرتفع.
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byKey(const ValueKey('privacy_cover')), findsNothing);
    });
  });

  // ═══════════ DS-1: توسيع مرشحي مجلد التنزيلات ═══════════

  group('س491/DS-1: مرشحو مجلد التنزيلات', () {
    late Directory tmp;
    setUp(() {
      tmp = Directory.systemTemp.createTempSync('s491_ds1');
    });
    tearDown(() async {
      await deleteTempDirWithRetry(tmp);
    });

    test('القياسي أولاً — وإن غاب فOneDrive المعاد توجيهه يُلتقط',
        () async {
      final home = Directory('${tmp.path}/home')..createSync();
      Directory('${home.path}/OneDrive/Downloads')
          .createSync(recursive: true);
      expect(
        defaultImportDirectory(
            userProfile: '${tmp.path}/nope', home: home.path),
        p.join(home.path, 'OneDrive', 'Downloads'),
        reason: 'DS-1: ويندوز المعاد توجيهه (OneDrive) يُلتقط',
      );
    });

    test('مسار لينكس الصريح (XDG) يُلتقط عند غياب القياسي', () {
      final home = Directory('${tmp.path}/linuxhome')..createSync();
      Directory('${tmp.path}/xdg-downloads').createSync();
      expect(
        defaultImportDirectory(
            home: home.path,
            xdgDownloadDir: '${tmp.path}/xdg-downloads'),
        '${tmp.path}/xdg-downloads',
        reason: 'DS-1: XDG_DOWNLOAD_DIR معلن — يفوز عند غياب غيره',
      );
    });

    test('لا شيء موجود — null بلا تعطيل المنتقي أبداً', () {
      expect(
        defaultImportDirectory(
            userProfile: '${tmp.path}/a', home: '${tmp.path}/b'),
        isNull,
        reason: 'DS-1: تعذر الجميع لا يرمي',
      );
    });
  });
}
