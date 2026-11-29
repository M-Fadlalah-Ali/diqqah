// اختبارات س240 — البوابة الموحدة والقفل المطلق بأوامر المالك الثلاثة
// (نقاش 2026-11-29): D-243 «أوافق على الدمج مع شاشة أولية 1.5 ثانية
// تتحرك إلى الأعلى ثم تظهر حقول الإدخال... مع المحافظة على شريط
// التحضير»، وD-244 «كل إقلاع بارد يمر عبر شاشة الدخول»، وD-245
// «حافظ على البصمة كخيار متابعة»:
//   1) وجه التحضير ووجه الدخول شاشة واحدة — عنصر اللوجو ذاته يعبر
//      الانتقالة (لا نطة شاشة ثانية) وشريط التحضير بذيل الشاشة يقيم
//      بعد الكشف بلسان آخر خطوة اكتملت، حصراً لمن شهد تحضيراً.
//   2) قفل الإقلاع البارد — راية غائبة عند الإقلاع مع مستخدمين تعني
//      موتاً شاذاً بجلسة حية فتُقفل بحدث صدق 'boot' قبل أي كشف وجه،
//      بلا ضجيج بلا جلسة كانت (قاعدة فارغة) ولا مع راية مقفلة سلفاً.
//   3) البصمة متابعة للمعلق — زرها بعد الموت الشاذ قائم، والفتح
//      بها يزيل الراية ويستيقظ بالرئيسية.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/device_gate_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart' show S;
import 'package:diqqah_app/main.dart' show DiqqahApp;

import 'boot_gate.dart';
import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  DiqqahDatabase newDb() =>
      DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);

  Future<List<String>> lockEvents(DiqqahDatabase db) async {
    final rows = await (db.select(db.events)
          ..where((t) => t.action.equals('session_locked')))
        .get();
    return [for (final row in rows) await db.openLogText(row.payload)];
  }

  testWidgets('س240/D-243: البوابة الموحدة — وجه التحضير ثم انزلاق اللوجو '
      'وانكشاف الحقول بشاشة واحدة وشريط التحضير مقيم بعد الكشف',
      (tester) async {
    final db = newDb();
    addTearDown(db.close);
    await createManagerWithPassword(db);
    await db.lockSession(); // وجه الدخول عند اكتمال التحضير (بصمة بلا راية إلزام)

    final stages = ValueNotifier<String>(S.splashStageAppDir);
    addTearDown(stages.dispose);
    await tester.pumpWidget(MaterialApp(home: DeviceGateScreen(
      db: null, // وجه التحضير — التحضير لا يحتاج قاعدة (D-243)
      onUnlocked: () {},
      stageListenable: stages,
    )));
    await tester.pump();

    // وجه التحضير: اللوجو محور الشاشة والحقول غائبة عن الشجرة والشريط
    // بذيل الشاشة بخطوته الأولى الحية.
    final logoBefore = tester.element(find.byKey(const ValueKey('gate_logo')));
    expect(find.byKey(const ValueKey('gate_login_field')), findsNothing,
        reason: 'لا حقول قبل اكتمال التحضير');
    expect(find.text(S.splashStageAppDir), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // التحضير اكتمل: القاعدة بلغت والخطوة الأخيرة بلغتها — الانتقالة
    // الواحدة بلا نطة شاشة ثانية (نفس الخانة ونفس الحالة).
    stages.value = S.splashStageSetupCheck;
    await tester.pumpWidget(MaterialApp(home: DeviceGateScreen(
      db: db,
      onUnlocked: () {},
      stageListenable: stages,
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();

    // اللوجو العنصر ذاته عابر الانتقالة — دليل الدمج لا النطة.
    expect(identical(logoBefore, tester.element(find.byKey(const ValueKey('gate_logo')))),
        isTrue,
        reason: 'عنصر اللوجو ذاته عبر الانتقالة — شاشة واحدة لا اثنتان');
    // الحقول انكشفت تحت اللوجو والشريط مقيم بآخر خطوة اكتملت
    // («مع المحافظة على شريط التحضير» بأمر المالك) والدوران انقشع.
    expect(find.byKey(const ValueKey('gate_login_field')), findsOneWidget);
    expect(find.text(S.splashStageSetupCheck), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('س240/D-243: بوابة إقفال وسط الجلسة — وجه دخول خالص بلا '
      'شريط تحضير (لم تشهد افتتاحاً)', (tester) async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await createManagerWithPassword(db);
    await db.setCurrentUserId(managerId);
    await db.lockSession();

    final stages = ValueNotifier<String>(S.splashStageSetupCheck);
    addTearDown(stages.dispose);
    await tester.pumpWidget(MaterialApp(home: DeviceGateScreen(
      db: db,
      onUnlocked: () {},
      stageListenable: stages,
    )));
    await tester.pump();
    await tester.pumpAndSettle();

    // الحقول حاضرة من أول بناء (لا وجه تحضير) — والشريط غائب حصراً
    // لأن هذه البوابة لم تُبنَ بلا قاعدة فلم تشهد تحضيراً.
    expect(find.byKey(const ValueKey('gate_login_field')), findsOneWidget);
    expect(find.text(S.splashStageSetupCheck), findsNothing,
        reason: 'شريط التحضير لمن شهد تحضيراً حصراً (D-243)');
  });

  testWidgets('س240/D-244: إقلاع بارد بعد موت شاذ بجلسة حية — قفل بحدث '
      'صدق واحد ' '«boot» والبوابة وجه الإقلاع لا الرئيسية', (tester) async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await createManagerWithPassword(db);
    await db.setCurrentUserId(managerId);
    await db.openSession(); // جلسة حية والراية غائبة — ثم ماتت العملية بغتة.

    await tester.pumpWidget(DiqqahApp(db: db, hasherIterations: 50));
    await tester.pumpAndSettle();

    // البوابة لا الرئيسية: لا بيانات قبل شاشة الدخول أياً كان موت
    // العملية السابقة — والحدث الوحيد المصدَّق 'boot' بلا ضجيج سواه.
    expect(find.byKey(const ValueKey('gate_login_field')), findsOneWidget);
    expect(find.text('الأطراف'), findsNothing);
    expect(await db.sessionLocked(), isTrue);
    final events = await lockEvents(db);
    expect(events, hasLength(1),
        reason: 'قفل إقلاع واحد فقط — لا تكرار ولا ضجيج');
    expect(events.single.contains('"via":"boot"'), isTrue);
  });

  testWidgets('س240/D-244: راية مقفلة سلفاً — البوابة بوجهها بلا حدث '
      'إقلاع جديد (لا ضجيج)', (tester) async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await createManagerWithPassword(db);
    await db.setCurrentUserId(managerId);
    await db.lockSession(); // قفل نظيف موثق الحدث سلفاً.

    await tester.pumpWidget(DiqqahApp(db: db, hasherIterations: 50));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('gate_login_field')), findsOneWidget);
    expect(await db.sessionLocked(), isTrue);
    final events = await lockEvents(db);
    expect(events, hasLength(1),
        reason: 'حدث القفل اليدوي وحده — لا حدث إقلاع مع راية قائمة');
    expect(events.single.contains('"via":"manual"'), isTrue);
  });

  testWidgets('س240/D-244: قاعدة فارغة — التهيئة الأولى بلا قفل إقلاع '
      '(لا جلسة كانت ولا بيانات خلفها)', (tester) async {
    final db = newDb();
    addTearDown(db.close);

    await tester.pumpWidget(DiqqahApp(db: db, hasherIterations: 50));
    await tester.pumpAndSettle();

    expect(find.text('إنشاء المدير'), findsOneWidget);
    expect(await db.sessionLocked(), isFalse,
        reason: 'لا راية تُكتب بلا مستخدمين — لا جلسة كانت');
    expect(await lockEvents(db), isEmpty);
  });

  testWidgets('س240/D-245: البصمة متابعةً بعد الموت الشاذ — زرها للمستأنف '
      'والفتح بها يزيل الراية ويوقظ الرئيسية', (tester) async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await createManagerWithPassword(db);
    await db.setCurrentUserId(managerId);
    await db.openSession(); // حية — ثم موت شاذ: القفل عند الإقلاع أبقاها مستأنفة.

    var unlocked = false;
    await tester.pumpWidget(MaterialApp(home: DeviceGateScreen(
      db: db,
      hasherIterations: 50,
      onUnlocked: () => unlocked = true,
      biometricAvailability: () async => true,
      biometricAuthenticate: () async => true,
      stageListenable: ValueNotifier<String>(S.splashStageSetupCheck),
    )));
    await tester.pumpAndSettle();

    // المستأنف باقٍ بعد قفل الإقلاع (القفل لا يمس current_user_id)
    // فزر البصمة قائم للمعلق حصراً.
    expect(find.byKey(const ValueKey('gate_biometric_button')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('gate_biometric_button')));
    // س216/س219 (درس الجولة الحاكمة #443): الضخ المباشر يُبقي مؤشر
    // الجريان — يزول بيد onUnlocked لا الشاشة — فلا pumpAndSettle فوق
    // مؤشر باقٍ: ضخّة واقعية 300مث تُكمل سلسلة الفتح.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(unlocked, isTrue, reason: 'متابعة الجلسة بالبصمة تفتح (D-245)');
    expect(await db.sessionLocked(), isFalse);
    expect(await db.currentUserId(), managerId);
  });
}
