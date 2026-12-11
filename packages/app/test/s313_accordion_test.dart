// اختبارات س313 الواجهية (د5 — طابور ما بعد الهوية المعتمد 2026-12-10):
// الأكورديون بالإعدادات بوصف المالك الحرفي: أوراق مطوية داكنة بسهم
// أسفل تفتح تفاصيلها بلون أفتح، وفتح ورقة يغلق غيرها، والتمرير يثبت
// عنوان الورقة المفتوحة عند حدود الشاشة، والشريط العلوي «الإعدادات»
// بزر الرجوع — وبطاقات الأقسام بمتنها القائم حرفاً لم تُمس.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/settings_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  String hashOf(String password, {int iterations = 50}) {
    final salt = PasswordHasher.newSalt();
    final hash =
        PasswordHasher(iterations: iterations).hash(password, salt);
    return PasswordHasher.formatStored(salt, hash, iterations);
  }

  DiqqahDatabase newDb() =>
      DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  Future<void> pumpSettings(WidgetTester tester, DiqqahDatabase db,
      {int hasherIterations = 50}) async {
    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: '/tmp/diqqah_s313/dummy.db',
      onRestored: () {},
      hasherIterations: hasherIterations,
    )));
    await settle(tester);
  }

  final sheetTitles = <String>[
    S.identitySectionTitle,
    S.securitySessionTitle,
    S.backupRestoreTitle,
    S.salesPoliciesTitle,
    S.taxSettingsSectionTitle,
    S.priceTiersSettingsSectionTitle,
    S.languageDirectionTitle,
    S.displaySectionTitle,
    S.operationsTitle,
  ];

  testWidgets('د5: الأوراق التسع مطوية ابتداءً — العناوين قائمة '
      'والتفاصيل لا تُبنى حتى الفتح (المطوية حالة الراحة)',
      (tester) async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: hashOf('owner-pass'));
    await db.setCurrentUserId(managerId);
    await pumpSettings(tester, db);

    for (final title in sheetTitles) {
      expect(find.text(title), findsOneWidget, reason: 'ورقة $title');
    }
    // تفاصيل الأقسام غير مبنية أصلاً وهي مطوية.
    expect(find.text(S.currentUser), findsNothing);
    expect(find.text(S.idleLockTitle), findsNothing);
    expect(find.text(S.autoBackupTitle), findsNothing);
    expect(find.text(S.displayOptionsTitle), findsNothing);
  });

  testWidgets('د5: فتح الورقة يكشف تفاصيلها وسهمها يدور لأعلى — '
      'والترويسات الشريطية القديمة زالت',
      (tester) async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: hashOf('owner-pass'));
    await db.setCurrentUserId(managerId);
    await pumpSettings(tester, db);

    await tester.tap(find.text(S.identitySectionTitle));
    await settle(tester);

    expect(find.text(S.currentUser), findsOneWidget);
    // السهم أسفل مطويةً ويدور لأعلى مفتوحةً — ورقة الهوية أول ورقة،
    // وما تحت الطية من رؤوس كسلُ الشريط لا يُبنى (تجربة س313 ذاتها).
    final arrows = find.byType(AnimatedRotation);
    expect(arrows.evaluate().isNotEmpty, isTrue);
    expect(tester.widget<AnimatedRotation>(arrows.at(0)).turns, 0.5);
    for (var i = 1; i < arrows.evaluate().length; i++) {
      expect(tester.widget<AnimatedRotation>(arrows.at(i)).turns, 0.0);
    }
  });

  testWidgets('د5: فتح ورقة يغلق غيرها — واحدة مفتوحة أبداً والنقر '
      'على المفتوحة يطويها',
      (tester) async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: hashOf('owner-pass'));
    await db.setCurrentUserId(managerId);
    await pumpSettings(tester, db);

    // فتح الهوية ثم الأمان — الأولى تنطوي حرفاً.
    await tester.tap(find.text(S.identitySectionTitle));
    await settle(tester);
    expect(find.text(S.currentUser), findsOneWidget);

    await tester.tap(find.text(S.securitySessionTitle));
    await settle(tester);
    expect(find.text(S.currentUser), findsNothing,
        reason: 'فتح ورقة يغلق غيرها');
    expect(find.text(S.idleLockTitle), findsOneWidget);

    // والنقر على المفتوحة يطويها.
    await tester.tap(find.text(S.securitySessionTitle));
    await settle(tester);
    expect(find.text(S.idleLockTitle), findsNothing);
  });

  testWidgets('د5: الورقة داكنة مطوية وتفاصيلها أفتح مفتوحة — '
      'بالوضعين (الداكن غير الأفتح قيداً بصرياً)',
      (tester) async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: hashOf('owner-pass'));
    await db.setCurrentUserId(managerId);
    await pumpSettings(tester, db);

    final scheme = Theme
        .of(tester.element(find.text(S.identitySectionTitle)))
        .colorScheme;

    // المطوية داكنة: الأغمق من درجات الحاوية (surfaceContainerHighest
    // بالإضاءة وsurfaceContainerLowest بالعتمة).
    expect(diqqahSheetFoldedColor(scheme), scheme.surfaceContainerHighest);
    final darkScheme = ThemeData(brightness: Brightness.dark)
        .colorScheme;
    expect(diqqahSheetFoldedColor(darkScheme),
        darkScheme.surfaceContainerLowest);
    expect(diqqahSheetOpenColor(darkScheme),
        darkScheme.surfaceContainerHigh);

    // رأس الورقة المطوية بلون الداكن حرفاً بالشجرة.
    final headerMaterial = find.ancestor(
        of: find.text(S.identitySectionTitle),
        matching: find.byType(Material));
    expect(
      tester.widget<Material>(headerMaterial.first).color,
      diqqahSheetFoldedColor(scheme),
    );

    // وفتحها يكشف تفاصيلها بلون أفتح — والداكن غير الأفتح.
    await tester.tap(find.text(S.identitySectionTitle));
    await settle(tester);
    expect(diqqahSheetOpenColor(scheme), scheme.surfaceContainerLowest);
    expect(
      diqqahSheetOpenColor(scheme) != diqqahSheetFoldedColor(scheme),
      isTrue,
    );
    // متن الورقة المفتوحة باللون الأفتح حرفاً — بطاقة القسم القائمة
    // (لونها surfaceContainerLow) فوقه بارزة لا تذوب فيه.
    final bodyMaterials = find
        .ancestor(
            of: find.text(S.currentUser), matching: find.byType(Material))
        .evaluate();
    expect(
      bodyMaterials
          .map((e) => (e.widget as Material).color)
          .contains(diqqahSheetOpenColor(scheme)),
      isTrue,
    );
  });

  testWidgets('د5: التمرير يثبت عنوان الورقة المفتوحة عند حدود '
      'الشاشة — يبقى بموضعه والتفاصيل تجري تحته',
      (tester) async {
    // منظر قصير (600×400) كي يزأر متن الورقة المفتوحة بالتمرير
    // ويخرج المحتوى من تحت العنوان المثبت فعلاً.
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: hashOf('owner-pass'));
    await db.setCurrentUserId(managerId);
    await pumpSettings(tester, db);

    // فتح ورقة النسخ والاستعادة — متنها الطويل يزأر بالتمرير.
    await tester.tap(find.text(S.backupRestoreTitle));
    await settle(tester);
    final header = find.text(S.backupRestoreTitle);
    final natural = tester.getTopLeft(header).dy;

    // تمريران متتاليان — العنوان يجري مع التمرير حتى يبلغ حدود
    // الشاشة فيثبت عندها (موضعه لا يجري بعدها) والتفاصيل تجري تحته.
    await tester.drag(
        find.byType(CustomScrollView), const Offset(0, -300));
    await settle(tester);
    final pinned = tester.getTopLeft(header).dy;
    await tester.drag(
        find.byType(CustomScrollView), const Offset(0, -300));
    await settle(tester);
    final after2 = tester.getTopLeft(header).dy;

    expect(pinned < natural, isTrue,
        reason: 'العنوان صعد مع التمرير وبلغ حدود الشاشة');
    expect(after2, pinned, reason: 'العنوان ثبت عند الحدود ولم يجد بعدها');
    // والتفاصيل جاءت من تحت العنوان المثبت — أول بطاقة بالمتن تجاوزت
    // حدود الشاشة (الوجود الشجري وحده لا يكفي دليلاً: كسلُ الشريط
    // يبني خارج المنظر ضمن مدى الكاش — فالدليل موضع التخطيط ذاته)
    // والورقة ما زالت مفتوحة.
    final autoRect =
        tester.getRect(find.text(S.autoBackupTitle).first);
    expect(autoRect.bottom < 0, isTrue,
        reason: 'بطاقة النسخ الآلي تجاوزت حدود الشاشة والورقة مفتوحة');
  });
}
