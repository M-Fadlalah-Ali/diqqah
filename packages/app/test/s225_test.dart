import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/empty_state.dart';
import 'package:diqqah_app/report_table.dart';

/// جذر المستودع: الاختبارات تعمل من packages/app في CI ومحلياً
/// بعرف الدورة (نمط s221/s218).
Directory _repoRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 4; i++) {
    if (File('${dir.path}/worklog.md').existsSync()) return dir;
    dir = dir.parent;
  }
  fail('جذر المستودع غير موجود من ${Directory.current.path}');
}

/// س430 (الخطوة 8-ب/4): مكتبات الواجهة الكبيرة قُسِّمت أجزاءً (part)
/// فالحارس يقرأ الملف الرئيسي مع كل أجزائه — يكتشف التوجيهات من نصه
/// نفسه (قراءة تلقائية: لا قائمة يدوية يفلت منها جزء جديد).
String _libWithParts(String root, String f) {
  final main = File('$root/packages/app/lib/$f').readAsStringSync();
  final parts = RegExp(r"^part '([^']+)';$", multiLine: true)
      .allMatches(main)
      .map((m) => File('$root/packages/app/lib/${m.group(1)}')
          .readAsStringSync())
      .join('\n');
  return parts.isEmpty ? main : '$main\n$parts';
}

/// س225 — الدفعة الأولى للحيوية بأمر المالك «قم بالتنفيذ الكامل /
/// ولا تنس التوثيق والدفع والبناء ل 0.277» بعد اعتماده الشفهي الموثق
/// بالنقاش («أنا موافق على الزيبرا المحايد» و«الدفعة الأولى — خ1 +
/// خ2 + خ7 + خ6» وبديل التحديد المتعدد عن لوح الفئة):
///
/// 1. خ1 نبض العمل بألوان الأزقة الدلالية المعتمدة لا الرمادي —
///    بعقد س186 حرفاً (الأخضر لا يُرى إلا دائناً فلا نبض أخضر أصلاً).
/// 2. خ2 هوية الوحدات بثلاث عائلات من مشتقات الستة (عقد س182) ثم
///    س399 (أ-4 — بأمر المالك «انتقل إلى تنفيذ أ-4»): توحيد اللون
///    فصارت العائلات الثلاث ثلاثة أدوار — الأساس (primaryContainer)
///    لكل المفتوحة غير المثبتة، والثاني (secondaryContainer) للتثبيت
///    حصراً، والمحايد للمعطلة وحدها — والأخضر والأحمر حصراً دلالة
///    (س203) فلا يدخلان الهوية.
/// 3. خ7 طبقات الليل — سلالم الحاويات مشتقة من البذرة على الخلفية
///    المعتمدة لا ألوان خام، والخلفية والسطح والدلالية لا تُمسّ.
/// 4. خ6 الحالات الفارغة الحية بالقرص البني الهويّي — الفراغ ليس
///    دلالة.
/// 5. الزيبرا المحايد بجداول الشاشة وإجمالياتها بخط مزدوج المحاسبي
///    لا تلوين — والمطبوعات زِبرتها القائمة حرفاً.
/// 6. التحديد المتعدد الجماعي بديل لوح الفئة — اللمس الطويل أو Ctrl
///    للدخول وShift للتمديد والصبّ بترتيب الاختيار بعقد س-109/D-110.
void main() {
  test('س225: الحرس البنيوي للدفعة — النبض بالأزقة والوحدات بعائلاتها '
      'والليل بسلالمه والزيبرا المحايد والإجماليات المزدوجة', () {
    final home = File(
            '${_repoRoot().path}/packages/app/lib/home_screen.dart')
        .readAsStringSync();
    // س427 (الخطوة 8-ب/1): قرص الوحدة — لون القرص والدبوس والشارة —
    // انتقل إلى ملفه home_disc.dart، فحارسا الأدوار اللونيان يقرآنه هناك
    // (التوقيع المفوِّض بس في home_screen.dart كما هو).
    final disc = File(
            '${_repoRoot().path}/packages/app/lib/home_disc.dart')
        .readAsStringSync();
    // خ1: النبض بألوان الأزقة لا الرمادي.
    expect(home.contains('lanes.attention'), isTrue,
        reason: 'بطاقة المتابعات والأصناف زوق الانتباه الأزرق');
    expect(home.contains('lanes.negative'), isTrue,
        reason: 'بطاقتا السقف والمدى الزوق السلبي الأحمر');
    expect(home.contains('DiqqahLane lane'), isTrue,
        reason: 'توقيع البطاقة بزوقها المعتمد');
    // خ2 (بسند قرار س399/أ-4 بعرف س387): توحيد اللون — فئتا المال
    // والمحايدة سقطتا من الكود فالأساس واحد، والثاني للتثبيت حصراً
    // والمحايد للمعطلة وحدها (ثلاثة أدوار لا ثلاث فئات).
    expect(home.contains('_moneyModuleKeys'), isFalse,
        reason: 'سقطت فئة المال بالتوحيد — الأساس واحد للكل');
    expect(home.contains('_neutralModuleKeys'), isFalse,
        reason: 'سقطت فئة المحايدة بالتوحيد — الأساس واحد للكل');
    expect(disc.contains('scheme.primaryContainer'), isTrue,
        reason: 'الأساس الموحد عائلة الهوية البنية — بقرص الوحدة '
            '(home_disc.dart منذ س427)');
    expect(disc.contains('scheme.surfaceContainerHighest'), isTrue,
        reason: 'المحايد للمعطلة حرفاً فالقفل لا يدعو');
    // س397 (أ-2 المعدَّلة): القرص المصدر الواحد صار بوسم البلاطة المثبتة
    // — والتوقيع وسِع دونه تغيير (المعطلة محايدة حرفاً فالقفل لا يدعو).
    expect(
        home.contains(
            '{required bool enabled, String discKeyPrefix = ' "'module_disc_'" '}'),
        isTrue,
        reason: 'المعطلة محايدة حرفاً فالقفل لا يدعو — وتوسعة س397 للوسم');
    // خ7: سلالم الليل مشتقة من البذرة على الخلفية المعتمدة.
    final theme = File(
            '${_repoRoot().path}/packages/app/lib/app_theme.dart')
        .readAsStringSync();
    expect(theme.contains('Color.lerp(kDarkBackground, kDarkIdentityBrown'),
        isTrue,
        reason: 'السلالم مزج البذرة على الخلفية لا ألوان خام');
    expect(theme.contains('surfaceContainerLowest'), isTrue,
        reason: 'السلالم الخمس معتمدة');
  });

  test('س225: الحرس البنيوي للزيبرا والإجماليات والتحديد المتعدد '
      'والحالات الفارغة', () {
    final root = _repoRoot().path;
    // الزيبرا المحايد والإجماليات المزدوجة بجدول الشاشة.
    final table = File('$root/packages/app/lib/report_table.dart')
        .readAsStringSync();
    expect(table.contains('withValues(alpha: 0.06)'), isTrue,
        reason: 'الزيبرا تون 6% مشتق لا خام');
    expect(table.contains('footerRows'), isTrue,
        reason: 'إجماليات الجدول بخط مزدوج المحاسبي');
    expect(table.contains('fontWeight: bold ? FontWeight.w700 : null'),
        isTrue, reason: 'سطر الإجماليات عريض');
    // التحديد المتعدد الجماعي — س272 (D-284): انتقل من أسطر النموذج
    // (البحث السريع الملغى بدمجه بالحقل الموحد) إلى منتقي ملء الشاشة
    // بعقده حرفاً: الدخول باللمس الطويل مع التحديد، و«تحديد كل النتائج»،
    // و«إضافة المحدد» بصبه الجماعي بحقول كمية فارغة (D-274).
    final invoices = _libWithParts(root, 'invoices_screen.dart');
    final picker = File(
            '$root/packages/app/lib/item_search_field.dart')
        .readAsStringSync();
    expect(invoices.contains('_addItemsToLines'), isTrue,
        reason: 'الصبّ الجماعي بمحرر الفاتورة ببابه الجديد');
    expect(invoices.contains('_openMultiPick'), isTrue,
        reason: 'بوابة الصبّ الجماعي المستقلة بجانب إضافة السطر');
    expect(picker.contains('_selectMode'), isTrue,
        reason: 'وضع التحديد داخل منتقي ملء الشاشة لا أسطر النموذج');
    expect(picker.contains('onLongPress'), isTrue,
        reason: 'الدخول باللمس الطويل على صف بالمنتقي');
    expect(picker.contains('item_picker_select_all'), isTrue,
        reason: 'تحديد نتائج المرشّح كلها ببابه الجديد');
    expect(picker.contains('item_picker_add'), isTrue,
        reason: 'زر الصبّ الموثق ببابه الجديد');
    expect(invoices.contains("qty.text = ''"), isTrue,
        reason: 'D-274 (س250): الصبّ بحقل كمية فارغ يملؤه المستخدم '
            'والتركيز على أول مضاف — بلا كمية افتراضية بكلمة المالك');
    // خ6: الحالات الفارغة الحية بالأسطر الست.
    final empty = File('$root/packages/app/lib/empty_state.dart')
        .readAsStringSync();
    expect(empty.contains('primaryContainer'), isTrue,
        reason: 'القرص من عائلة الهوية البنية — الفراغ ليس دلالة');
    for (final f in [
      'invoices_screen.dart',
      'vouchers_screen.dart',
      'orders_screen.dart',
      'ledger_screen.dart',
      'stock_docs_screen.dart',
    ]) {
      final src = _libWithParts(root, f);
      expect(src.contains('DiqqahEmptyState'), isTrue,
          reason: '$f بلحتها الفارغة الحية');
    }
  });

  testWidgets('س225: حالة الفراغ الحية — القرص البني بأيقونته '
      'واللسان القائم حرفاً', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: DiqqahEmptyState(
          icon: Icons.inbox_outlined,
          message: 'لا بيانات بعد',
        ),
      ),
    ));
    expect(find.text('لا بيانات بعد'), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    final context = tester.element(find.text('لا بيانات بعد'));
    final cs = Theme.of(context).colorScheme;
    final disc = tester
        .widgetList<Container>(find.byType(Container))
        .firstWhere((c) =>
            (c.decoration as BoxDecoration?)?.shape == BoxShape.circle);
    expect((disc.decoration as BoxDecoration).color, cs.primaryContainer,
        reason: 'القرص من عائلة الهوية لا الدلالة');
  });

  testWidgets('س225: جدول الشاشة بزِبرته المحايدة وإجمالياته المزدوجة '
      '— اللسان عريض والصفوف تتناوب', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DiqqahReportTable(
          columns: const ['الصنف', 'القيمة'],
          rows: const [
            ['زيت', '100'],
            ['سكر', '200'],
          ],
          numericColumns: const {1},
          footerRows: const [
            ['الإجمالي', '300'],
          ],
        ),
      ),
    ));
    expect(find.text('الإجمالي'), findsOneWidget,
        reason: 'سطر الإجماليات داخل الجدول');
    expect(find.text('300'), findsOneWidget);
    // الزيبرا: الأسطر الفردية بلون مشتق (الرأس الملون + صفان أحدهما
    // مضمّد = حاويتان بلون على الأقل).
    final colored = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) =>
            (c.decoration as BoxDecoration?)?.color != null)
        .length;
    expect(colored, greaterThanOrEqualTo(2),
        reason: 'الرأس والسطر الفردي المضمّد');
  });
}
