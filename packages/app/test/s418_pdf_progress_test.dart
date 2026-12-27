import 'dart:async' show Completer;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/pdf_progress.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

/// اختبارات س418 (جولة العلاج الثانية — بأمر المالك «عرضك مقبول
/// لمعالجة زمن إعداد الملف للطباعة، من المهم وجود زر للإلغاء ومؤشر
/// تقدم، ورسالة النتيجة» و«أوافق على عرضك لعلاج ضخامة حجم الملف
/// المعد للطباعة» و«انت أقدر على تقدير عتبة التحذير من خلال حساباتك
/// وتقديراتك»): حوار التقدم القابل للإلغاء برسالة النتيجة، وعتبة
/// تحذير الكشف الكبير (1500 سطرًا — تقدير المستشار بقياس س414
/// ~20 سطرًا بالصفحة وتجربة 44 صفحة المثبتة على جهاز المالك) وتقسيمه
/// أجزاءً (800 سطرًا للجزء — ضمن المقياس المثبت).
void main() {
  test('س418/العتبة: القيم المعلنة بتقدير المستشار الموثق', () {
    expect(kStatementWarnRows, 1500,
        reason: 'عتبة التحذير: 1500 سطرًا (~75+ صفحة) — ضعف المقياس '
            'المثبت بتجربة 44 صفحة');
    expect(kStatementPartRows, 800,
        reason: 'حجم الجزء: 800 سطرًا (~40-50 صفحة) ضمن مقياس التجربة');
    expect(estimatedStatementPages(1500), 75,
        reason: 'تقدير الصفحات بقياس س414: ~20 سطرًا بالصفحة');
    expect(estimatedStatementPages(1), 1, reason: 'الصغير صفحته واحدة');
  });

  test('س418/التقسيم: أجزاء بالحجم المقرر والأخير بما بقي — دالة خالصة',
      () {
    final rows = List.generate(2001, (i) => <String>['$i']);
    final parts = partitionStatementRows(rows, 800);
    expect(parts.length, 3, reason: '2001 سطرًا ثلاثة أجزاء');
    expect(parts[0].length, 800, reason: 'الجزء الأول بحجمه المقرر');
    expect(parts[1].length, 800, reason: 'الجزء الثاني بحجمه المقرر');
    expect(parts[2].length, 401, reason: 'الأخير بما بقي حصراً');
    expect(partitionStatementRows(const [], 800).single, isEmpty,
        reason: 'الفراغ جزء واحد فارغ');
    expect(partitionStatementRows(const [], 0).single, isEmpty,
        reason: 'الحجم غير الموجب جزءًا واحداً حرفاً');
    final one = partitionStatementRows(const [
      ['أ']
    ], 800);
    expect(one.length, 1, reason: 'الأصغر من العتبة جزء واحد');
    expect(one.single.single.single, 'أ', reason: 'المحتوى بلا مساس');
  });

  testWidgets('س418/الحوار: مؤشر التقدم ظاهر وزره الإلغاء يقطع ويرسل '
      'رسالة النتيجة، والبناء الجاري يُترك ويُتجاهل نتاجه', (tester) async {
    final buildGate = Completer<Uint8List>();
    Uint8List? delivered;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () async {
              delivered = await runPdfBuildWithProgress(
                context,
                rowCount: 120,
                build: () => buildGate.future,
              );
            },
            child: const Icon(Icons.play_arrow),
          ),
        ),
      ),
    ));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();

    // الحوار ظاهر بمؤشره وعدد أسطره وزر إلغائه.
    expect(find.byKey(const ValueKey('print_progress_dialog')), findsOneWidget,
        reason: 'حوار التقدم ظهر فور بدء الإعداد');
    expect(find.byKey(const ValueKey('print_progress_bar')), findsOneWidget,
        reason: 'مؤشر التقدم حاضر');
    expect(find.text(S.printProgressBody(120)), findsOneWidget,
        reason: 'عدد الأسطر معروض برسالة الجاري');
    expect(find.byKey(const ValueKey('print_progress_cancel')), findsOneWidget,
        reason: 'زر الإلغاء حاضر');

    // الإلغاء: يقطع فوراً — لا انتظار اكتمال البناء.
    await tester.tap(find.byKey(const ValueKey('print_progress_cancel')));
    await tester.pump();
    expect(find.byKey(const ValueKey('print_progress_dialog')), findsNothing,
        reason: 'الحوار أغلق بالإلغاء فوراً');
    expect(delivered, isNull, reason: 'لا ملف سُلّم بعد الإلغاء');
    expect(find.text(S.printProgressCancelled), findsOneWidget,
        reason: 'رسالة النتيجة للإلغاء ظهرت');

    // البناء الجاري يتم لاحقاً ونتاجه يُهدر — لا تسليم بعد إلغاء.
    buildGate.complete(Uint8List.fromList([1, 2, 3]));
    await tester.pumpAndSettle();
    expect(delivered, isNull,
        reason: 'النتيجة اللاحقة هُدرت لا سُلّمت — دلالة صادقة');
  });

  testWidgets('س418/الحوار: التمام يغلق الحوار ويسلم البايتات بلا رسالة '
      '(الرسالة بلسان التسليم بعده)', (tester) async {
    final payload = Uint8List.fromList([9, 8, 7]);
    final buildGate = Completer<Uint8List>();
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () async {
              final bytes = await runPdfBuildWithProgress(
                context,
                rowCount: 5,
                build: () => buildGate.future,
              );
              // إظهار النتيجة شاهدًا: null لا يكون عند التمام.
              bytesSink = bytes;
            },
            child: const Icon(Icons.play_arrow),
          ),
        ),
      ),
    ));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    // الحوار ظاهر ببناء معلّق — ثم التمام يغلقه ويسلّم.
    expect(find.byKey(const ValueKey('print_progress_dialog')), findsOneWidget,
        reason: 'الحوار ظاهر خلال البناء المعلق');
    buildGate.complete(payload);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('print_progress_dialog')), findsNothing,
        reason: 'الحوار أغلق عند تمام البناء');
    expect(bytesSink, same(payload),
        reason: 'البايتات سلّمت كما هي — لا رسالة هنا فالتسليم رسالته');
    expect(find.text(S.printProgressCancelled), findsNothing,
        reason: 'لا رسالة إلغاء عند التمام');
  });

  testWidgets('س418/الحوار: فشل البناء يغلق الحوار ويرمي لمستدعيه',
      (tester) async {
    var caught = false;
    final failGate = Completer<Uint8List>();
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () async {
              try {
                await runPdfBuildWithProgress(
                  context,
                  rowCount: 3,
                  build: () => failGate.future,
                );
              } catch (_) {
                caught = true;
              }
            },
            child: const Icon(Icons.play_arrow),
          ),
        ),
      ),
    ));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    expect(find.byKey(const ValueKey('print_progress_dialog')), findsOneWidget,
        reason: 'الحوار ظاهر خلال البناء الفاشل');
    failGate.completeError(StateError('boom'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('print_progress_dialog')), findsNothing,
        reason: 'الحوار أغلق عند الفشل');
    expect(caught, isTrue,
        reason: 'الخطأ ارتقى لمستدعيه بلسانه القائم (printGenFailed)');
  });
}

/// حوض نتيجة الاختبار الثاني — بلا قيمة أولية.
Uint8List? bytesSink;
