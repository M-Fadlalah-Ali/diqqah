// د5 (س313): مساعدات اختبارات الأكورديون — شاشة الإعدادات الجديدة لا
// تبني تفاصيل القسم إلا بفتح ورقته (وفتح ورقة يغلق غيرها)، فكل اختبار
// قائم يمس متن قسمٍ يفتح ورقته أولاً بعنوانها القائم ذاته. التمرير
// صار بشاشة slivers (CustomScrollView) فمساعد التمرير يعمَّم على
// Scrollable (تشمل القوائم والأشرطة معاً — الأولى بالشجرة هي شاشة
// الإعدادات الخارجية).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// يفتح ورقة الإعدادات بعنوانها (مثل «الأمان والجلسة») إن لم تكن
/// مفتوحة أصلاً — يمرر إلى رأسها ثم يلمسه فيفتحها ويغلق غيرها.
Future<void> openSettingsSheet(WidgetTester tester, String title) async {
  final sheet = find.text(title);
  if (sheet.evaluate().isEmpty) return;
  final arrow = find
      .ancestor(of: sheet, matching: find.byType(AnimatedRotation))
      .evaluate();
  if (arrow.isNotEmpty &&
      (arrow.first.widget as AnimatedRotation).turns == 0.5) {
    return; // مفتوحة أصلاً — لمسها يطويها.
  }
  await tester.ensureVisible(sheet.last);
  await tester.pump();
  await tester.tap(sheet.last);
  await tester.pump();
  await tester.pumpAndSettle();
}

/// يمرر شاشة الإعدادات (CustomScrollView) — مساعد التمرير القائم
/// العام: أول Scrollable بالشجرة هو الشاشة الخارجية.
Future<void> dragSettings(WidgetTester tester, Offset offset) async {
  await tester.drag(find.byType(Scrollable).first, offset);
  await tester.pump();
}
