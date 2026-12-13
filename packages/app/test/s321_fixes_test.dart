// اختبارات س321 الواجهية (موجة «أولاً» من تصحيحات المراجعة المستقلة
// الموحدة v2.00 — عرف بوابات المستشار: اختبار فشل أولاً ثم إصلاح):
//   - ن-03 (عالية): فشل مفتوح لصلاحيات الشاشة الرئيسية — استثناء عابر
//     في قراءة الجلسة أو مستخدم بلا دور كان يسقط إلى
//     RolePermissions.all() فتُعرض بلاطات المدير كاملة لمن لا يملكها
//     (home_screen.dart _loadSession). البوابة هنا: السقوط المغلق —
//     لا بلاطة قبل زوج سليم (مستخدم ودوره) مع لافتة وإعادة محاولة.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

void main() {
  testWidgets('ن-03 البوابة — مستخدم بلا دور: لا بلاطة واحدة تُعرض '
      'ولافتة الفشل حاضرة (الأصل: كل بلاطات المدير)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'test-hash');
    await db.setCurrentUserId(managerId);
    // كسر الزوج: صف الدور مفقود ومستخدم قائم يشير إليه (دور تالف —
    // إيقاف المفتاح الأجنبي لحظة المحاكاة كأثر تلف قاعدة واقعي).
    await db.customStatement('PRAGMA foreign_keys = OFF');
    await db.customStatement(
        'DELETE FROM roles WHERE id = (SELECT role_id FROM app_users '
        'WHERE id = ?)',
        [managerId]);
    await db.customStatement('PRAGMA foreign_keys = ON');

    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // السقوط المغلق: لا بلاطة وحدة تُعرض أصلاً (الأصل كان يعرض كلها).
    for (final label in [
      'المبيعات',
      'المشتريات',
      'الأصناف',
      'الأطراف',
      'الدفتر',
      'التقارير',
    ]) {
      expect(find.text(label), findsNothing,
          reason: 'ن-03: بلاطة «$label» ظهرت لمستخدم بلا دور — فشل مفتوح');
    }
    // ولافتة الفشل مع زر إعادة المحاولة حاضرة.
    expect(find.text(S.homeSessionLoadFailed), findsOneWidget);
    expect(find.text(S.gateErrorRetry), findsOneWidget);
  });

  testWidgets('ن-03 — الزوج السليم يفتح وحداته كاملة (لا كسر للمسار '
      'الصحيح)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'test-hash');
    await db.setCurrentUserId(managerId);

    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(db: db, dbPath: ':memory:', onRestored: () {}),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // المدير (دور النجمة) يرى شبكته كاملة — ولا لافتة.
    expect(find.text('المبيعات'), findsOneWidget);
    expect(find.text('الأصناف'), findsOneWidget);
    expect(find.text(S.homeSessionLoadFailed), findsNothing);
  });
}
