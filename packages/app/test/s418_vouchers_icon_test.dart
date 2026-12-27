import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/vouchers_screen.dart';
import 'package:diqqah_app/voucher_templates_screen.dart';

import 'boot_gate.dart';
import 'test_guard.dart';

/// استقرار الضخّات — نمط s414 ذاته (pump + 300ms + 100ms).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س418 (جولة العلاج الثانية — بأمر المالك «أختار رقعة اللوحة
/// لأيقونة القوالب، وموضعها الأيقونة الأولى على اليمين... عندي ينبغي
/// أن تكون على يمين أيقونة البحث»): أيقونة قوالب السندات شكلًا وموضعًا
/// — كانت Icons.file_copy_outlined شكلًا كأمر النسخ وموضعها رابعًا
/// كسر عرف الثلاثة القائمة (عدسة فقمع فمشاركة — س417 بند 2).
void main() {
  installTestTimeoutGuard();

  testWidgets('س418: شكل رقعة اللوحة أول أيقونة على اليمين — عن يمين '
      'البحث فالقمع فالمشاركة', (tester) async {
    final db =
        DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
    addTearDown(db.close);
    await createManagerWithPassword(db);

    await tester
        .pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await tester.pumpAndSettle();
    await settle(tester);

    // الشكل: رقعة اللوحة (grid_view) لا أمر النسخ.
    final templatesIcon =
        tester.widget<IconButton>(find.byKey(const ValueKey('vouchers_templates_manage')));
    final icon = templatesIcon.icon as Icon;
    expect(icon.icon, Icons.grid_view_outlined,
        reason: 'س418: رقعة اللوحة شكل أيقونة القوالب بأمر المالك '
            '(كان file_copy_outlined كأمر النسخ)');

    // الموضع: أول أيقونة على اليمين (RTL: أقصى اليمين أصغر dx) —
    // القوالب ثم البحث ثم القمع ثم المشاركة.
    final dx = (String k) =>
        tester.getTopLeft(find.byKey(ValueKey(k))).dx;
    final templatesDx = dx('vouchers_templates_manage');
    final searchDx = dx('vouchers_search_open');
    final shareDx = dxShare(tester);
    expect(templatesDx < searchDx, isTrue,
        reason: 'القوالب عن يمين البحث بأمر المالك حرفاً');
    expect(searchDx < shareDx, isTrue,
        reason: 'البحث يلي القوالب يساراً فالمشاركة أقصى اليسار — '
            'عرف الثلاثة القائم مستعاد والقوالب في مقدمته');
  });

  testWidgets('س418: زرها يفتح إدارة القوالب كما كان — الباب بابه',
      (tester) async {
    final db =
        DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);
    addTearDown(db.close);
    await createManagerWithPassword(db);

    await tester
        .pumpWidget(MaterialApp(home: VouchersScreen(db: db)));
    await tester.pumpAndSettle();
    await settle(tester);

    await tester.tap(find.byKey(const ValueKey('vouchers_templates_manage')));
    await tester.pumpAndSettle();

    expect(find.byType(VoucherTemplatesScreen), findsOneWidget,
        reason: 'الباب يفتح شاشة إدارة القوالب القائمة');
    expect(find.text(S.templatesManageTitle), findsOneWidget,
        reason: 'بالعنوان القائم حرفاً');
  });
}

/// dx زر المشاركة (بلا مفتاح بنيوي — أيقونته ios_share شاهد الشكل).
double dxShare(WidgetTester tester) {
  final shareIcon = find
      .descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.ios_share),
      )
      .first;
  return tester.getTopLeft(shareIcon).dx;
}
