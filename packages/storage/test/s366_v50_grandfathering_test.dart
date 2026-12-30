import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

/// س366 — الموجة المجمّعة، دفعة الأمان نقطة 1: ترحيلة الجد v50 —
/// «من كان يرى يبقى يرى»: قواعد المالك القائمة (قبل البوابتين) لا
/// تفقد أحداً رؤية كان يملكها، فتلحق الترحيلة بوابة حركة المادة بكل
/// دور يحمل وحدة الأصناف، وبوابة كشف حساب الطرف بكل دور يحمل وحدة
/// الأطراف — بلا مساس بالنجمة (المدير) ولا بدور الولادة الأعرى،
/// وبلا تكرار لمن كان يحمل البوابة سلفاً (نمط الترحيلات v30/v37/v49
/// القائم: بيانات لا بنية، والشرط «لا يحملها» حارساً من التكرار).
void main() {
  /// يفتح قاعدة pkg على إصدارها الخام 49 ثم يعيدها بعد فتحها — نمط
  /// س332-و (VACUUM INTO ثم تخفيض user_version فالفتح يمر بالترحيلة).
  Future<DiqqahDatabase> reopenAt49(DiqqahDatabase seed) async {
    final dir = Directory.systemTemp.createTempSync('s366');
    final path = '${dir.path}/v49.db';
    await seed.customStatement("VACUUM INTO '$path'");
    await seed.close();
    final raw = sqlite3.sqlite3.open(path);
    try {
      raw.execute('PRAGMA user_version = 49');
    } finally {
      raw.close();
    }
    final upgraded = DiqqahDatabase(filePath: path);
    addTearDown(upgraded.close);
    return upgraded;
  }

  Future<String> permsOf(DiqqahDatabase db, String name) async =>
      (await db
              .customSelect('SELECT permissions FROM roles WHERE name = ?',
                  variables: <Variable<Object>>[Variable.withString(name)])
              .getSingle())
          .data['permissions'] as String;

  test('س366-و: الترحيلة v50 تلحق بوابتَي العرض بمن كان يرى — والنجمة '
      'والأعرى بلا مساس', () async {
    expect(DiqqahDatabase.schemaVersionValue, 59); // س453: v59 (قبله س441: v58) بعرف س387
    // س408 (ج-1 — بسند س408 بعرف س387): v53 — عمود القراءة فقط
    // وجدول سجل الرقابة permission_audit_log بحارسيه.
    // (كانت v52 بسند س405: جدول القوالب voucher_templates.)
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // قاعدة قائمة قبل v50: الأدوار بالصيغة القديمة بلا البوابتين —
    // ودور مخصص بالأصناف وحدها كحالة مالك واقعية.
    await db.customStatement(
        "UPDATE roles SET permissions = 'items,reports' "
        "WHERE name = 'أمين مستودع'");
    await db.customStatement(
        "UPDATE roles SET permissions = 'parties,invoices,vouchers' "
        "WHERE name = 'بائع'");
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('مخزن مخصص', 'items', 'r-custom', 0, 0, 0)");

    final upgraded = await reopenAt49(db);
    expect(upgraded.schemaVersion, 59); // س453: v59 — بسند س453 بعرف س387 س441 بعرف س387
    // أمين المستودع: الأصناف → حركة المادة؛ لا أطراف → لا كشف.
    expect(await permsOf(upgraded, 'أمين مستودع'),
        'items,reports,items.moves');
    // البائع: الأطراف → الكشف؛ لا أصناف → لا حركة.
    expect(await permsOf(upgraded, 'بائع'),
        'parties,invoices,vouchers,parties.statement');
    // الدور المخصص بالأصناف: الحركة وحدها.
    expect(await permsOf(upgraded, 'مخزن مخصص'), 'items,items.moves');
    // المدير: النجمة كما هي بلا إلحاق.
    expect(await permsOf(upgraded, 'مدير'), '*');
    // دور الولادة الأعرى: فارغ كما هو.
    expect(await permsOf(upgraded, 'مستخدم'), '');
  });

  test('س366-ز: من يحمل البوابة سلفاً لا تُلحق له مرة ثانية — ولا مساس '
      'بصيغة من لا يملك الوحدة أصلاً', () async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // دور يحمل البوابة سلفاً (قاعدة جرى فيها إلحاق يدوي سابق).
    await db.customStatement(
        "UPDATE roles SET permissions = 'items,items.moves' "
        "WHERE name = 'أمين مستودع'");
    // دور بلا وحدة الأصناف أصلًا: لا يُلحق بشيء.
    await db.customStatement(
        "UPDATE roles SET permissions = 'parties' WHERE name = 'بائع'");

    final upgraded = await reopenAt49(db);
    expect(await permsOf(upgraded, 'أمين مستودع'), 'items,items.moves');
    expect('items.moves'.allMatches(await permsOf(upgraded, 'أمين مستودع')).length, 1,
        reason: 'لا تكرار للبوابة');
    expect(await permsOf(upgraded, 'بائع'), 'parties,parties.statement',
        reason: 'الأطراف وحدها تلحق الكشف دون الحركة');
  });
}
