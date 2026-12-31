// اختبارات س232 — فهرس النصوص العربية (د12: استخراج نصوص الشاشات
// الثلاث الكبرى وفاء وعد التدويل D-037): القيم الحرفية بعينها (بما
// فيها الفروغ الأمامية والخلفية الحرجة)، والقوالب ذات الوسائط بخرجها
// الدقيق، ووحدانية القيم بقراءة المصدر (بنمط س215 الذي يقرأ pubspec)،
// ومدخل اللغة بسطره الواحد القابل للتبديل (نقطة إطلاق الإنكليزية
// بلا إعادة هيكلة — D-037).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/l10n/app_strings.dart';

void main() {
  test('س232: القيم الثابتة حرفاً — بما فيه الفروغ الأمامية والخلفية',
      () {
    expect(S.allLabel, 'الكل');
    expect(S.invoicesTitle, 'الفواتير');
    expect(S.settingsTitle, 'الإعدادات');
    expect(S.semicolonSpace, '؛ ');
    expect(S.draftSuffix, ' · مسودة');
    expect(S.serviceSuffix, ' (خدمة)');
    expect(S.assemblySuffix, ' (تجميعي)');
    expect(S.equivalentTrailing('USD', '150'), 'المكافئ بUSD 150 · ');
    expect(S.exportCsv, 'تصدير CSV');
    expect(S.trialBalanceTitle, 'ميزان المراجعة');
  });

  test('س232: القوالب ذات الوسائط بخرجها الدقيق — الوسائط Object '
      'فالاستيفاء يطابق الأصل حرفاً', () {
    expect(S.itemWithNumber(47), 'صنف #47');
    expect(S.paidAndRemaining('12.00', '10.00', '300'),
        '12.00المدفوع 10.00 · الباقي 300');
    expect(
        S.postDraftBody('بيع — أبو أحمد', '150.00', 'SYP'),
        'بيع — أبو أحمد بمبلغ 150.00 SYP.\n'
        'الترحيل يُرحّل الفاتورة: تمس المخزون والدفتر والذمة وتُمنح رقمها '
        'النهائي — ولا رجوع بعده إلا بمردود.');
    expect(S.creditLimitExceededBody('أبو أحمد', '15.00', '10.00', '500'),
        'رصيد «أبو أحمد» بعد هذه الفاتورة 15.00 — يتجاوز الحد المسموح '
        '10.00 بفائض 500.\nالتنبيه إرشاد لا منع — القرار لك.');
    expect(S.vaultRecoveryCodeBody,
        startsWith('يفك نسخ الجيل الرابع والخامس على جهاز آخر غير هذا'));
    expect(S.draftHoldsStockNote,
        startsWith(' وبالإعداد المعتمد تحجز كمياتها'));
  });

  test('س232: وحدانية القيم وقيمها غير الفارغة بقراءة مصدر الفهرس '
      '(لا قيمة ل مفتاحين — والعدد لا ينزل تحت أرضية الدفعة)', () {
    final src = File('lib/l10n/strings_ar.dart').readAsStringSync();
    final consts = RegExp(r"static const String (\w+) = (.+);")
        .allMatches(src)
        .toList();
    final methods = RegExp(r"static String (\w+)\([^)]*\) => (.+);")
        .allMatches(src)
        .toList();
    expect(consts, isNotEmpty);
    expect(methods, isNotEmpty);
    final values = <String>[];
    for (final m in consts.followedBy(methods)) {
      final v = m.group(2)!.trim();
      expect(v.length, greaterThan(2), reason: 'قيمة فارغة لمفتاح ${m.group(1)}');
      values.add(v);
    }
    // س239 (د-2 — D-242/1): القيم المشتركة بين وحدات شتى شرعية بقرار
    // الدمج الموثق — القالب الواحد قد يعرضه أكثر من عضو (الاستعمالات
    // موحدة إلى العضو المشترك والتعريفات المتعددة تعرض النص نفسه)
    // فالفحص الأصيل: لا قيمة فارغة، والعدد لا ينزل تحت الأرضية، ولا
    // عضو بقيمتين (وحدانية المفاتيح بفحص الوكيل س238).
    expect(values.toSet().length, greaterThanOrEqualTo(1650),
        reason: 'أرضية القيم الفريدة بعد دمج س239: 1650 فأكثر');
    expect(values.length, greaterThanOrEqualTo(506),
        reason: 'أرضية دفعة س232: 506 مفاتيح فأكثر');
  });

  test('س238 (D-241/1): وكيل زمن التشغيل — مدخل واحد بلا قيم حرفية '
      'يفوّض للفهرسين (نقض التبديل الاستيرادي موثق ب§79: المبدّل زمن '
      'تشغيل لا يتحقق بتبديل استيراد)', () {
    final src = File('lib/l10n/app_strings.dart').readAsStringSync();
    // بلا export تبديلي — الوكيل يعرّف S ويفوّض كل عضو.
    expect(RegExp(r"^export ", multiLine: true).hasMatch(src), isFalse,
        reason: 'سطر اللغة صار وكيل زمن تشغيل لا تبديل استيراد');
    // والفهران بيانات خالصة يستوردهما الوكيل فحسب.
    expect(src.contains("import 'strings_ar.dart' show SAr;"), isTrue);
    expect(src.contains("import 'strings_en.dart' show SEn;"), isTrue);
    final delegates =
        RegExp(r"=> _code == 'en' \? SEn\.\w+").allMatches(src).length;
    expect(delegates, greaterThanOrEqualTo(590),
        reason: 'كل عضو (أكثر من 590) وكيل يفوّض للفهرس الفعال');
  });

  test('س232 وس238: الشاشات تستورد المدخل الواحد — لا استيراد بيانات '
      'مباشرة إلا استثناء موثق واحداً', () {
    for (final f in [
      'lib/invoices_screen.dart',
      'lib/settings_screen.dart',
      'lib/reports_screen.dart',
    ]) {
      final src = File(f).readAsStringSync();
      expect(src.contains("import 'l10n/app_strings.dart';"), isTrue,
          reason: f);
      expect(src.contains('l10n/strings_ar.dart'), isFalse,
          reason: '$f: البيانات لا تُستورد مباشرة — المدخل وحده');
    }
    // س481 (DG-2): استثناء بوابة الجهاز سقط — القفل صار مطبوع النوع
    // (GateLoginLockedException من التخزين) فلا مطابقة نص عربي بين
    // الحزمتين — فكل نصوص الشاشة الظاهرة بS الوكيل حصراً اليوم.
    final gate = File('lib/device_gate_screen.dart').readAsStringSync();
    expect(gate.contains("import 'l10n/app_strings.dart' show S;"), isTrue);
    expect(gate.contains('l10n/strings_ar.dart'), isFalse,
        reason: 'س481: سقط استثناء SAr — القفل مطبوع النوع لا نصاً');
  });
}
