// س240 (D-244): كل إقلاع بارد يمر عبر شاشة الدخول بأمر المالك —
// مساعد اختبارات الجذر: ما كان «قاعدة فيها مدير: الرئيسية مباشرة»
// صار «...: البوابة أولاً» فتُنشأ البذور فوق قاعدة بمديرٍ بكلمة
// حقيقية قابلة للتحقق (تجزئة 50 تكراراً وعتبة ترقية 60 على قاعدة
// الاختبار — عرف s212 الموثق passwordUpgradeIterations)، ثم يُضخ
// الجذر وتُجتاز البوابة كما يفعل صاحبها كل افتتاح: إدخال الاسم
// والكلمة وفتح — فتستيقظ الرئيسية بجلسة حقيقية.
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'test_guard.dart' show pumpIsolateHops;

/// إنشاء المدير بكلمة حقيقية قابلة للتحقق — «s:h» التاريخية لم تكن
/// تُختبر أصلاً (لم يمر اختبار بباب البوابة قط)؛ وبإلزام البوابة
/// كلَّ إقلاعٍ صار الدخول واقعاً فلا بد من كلمة تُحقَّق. يعيد معرّف
/// المدير لمن يريده (تعيين مستأنفٍ أو أحداث).
Future<int> createManagerWithPassword(
  DiqqahDatabase db, {
  String name = 'المالك',
  String login = 'owner',
  String password = 'secret123',
  int iterations = 50,
}) async {
  final salt = PasswordHasher.newSalt();
  final hash = PasswordHasher(iterations: iterations).hash(password, salt);
  return db.createManager(
    name: name,
    login: login,
    passwordHash: PasswordHasher.formatStored(salt, hash, iterations),
  );
}

/// اجتياز بوابة الدخول الموحدة (D-243/D-244): تُدخل بيانات الدخول
/// بحقلي البوابة (مفتاحا الحقل الدائمان) ويُفتح فتستيقظ الرئيسية —
/// يُنادى بعد ضخ الجذر واستقراره على وجه الدخول.
Future<void> unlockGate(
  WidgetTester tester, {
  String login = 'owner',
  String password = 'secret123',
}) async {
  await tester.enterText(
      find.byKey(const ValueKey('gate_login_field')), login);
  await tester.enterText(
      find.byKey(const ValueKey('gate_password_field')), password);
  await tester.tap(find.byKey(const ValueKey('gate_unlock_button')));
  // س219: قفزتا التحقق والترقية الآلية بنوافذ واقعية — pumpAndSettle
  // وحده لا يسلّم رسائل عزل التجزئة بالبيئة الوهمية فالمؤشر يظل يقرع
  // الأطر إلى الأبد (درس الجولة الحاكمة #443 الموثق بنمط س217).
  await tester.pump();
  await pumpIsolateHops(tester, hops: 2);
}
