/// D-288 (س272): لغة النماذج الموحدة — النجمة للإلزامي والإشعار القريب
/// والكشف التلقائي.
///
/// ما هو هنا:
/// 1. **requiredLabel** — النجمة للحقول الإلزامية (بكلمة المالك: «ما رأيك
///    بالاستعاضة عن الاختياري والإلزامي بالنجمة التي انتشر الاعتراف بها»
///    وبموافقته على لون النص نفسه مع عريض): نجمة بلون التسمية ذاتها
///    وعريضة على نهايتها (اليمين بالعربية) — لا الأحمر (بكلمته «تجنب
///    الأحمر»)، والدلالة لا تُحمَّل على اللون وحده (النجمة رمز + رسائل
///    التحقق تسمّي الحقل باسمه).
/// 2. **showSaveErrorsBar** — إشعار أسفل الشاشة قرب موضع الضغط بنمط
///    «التغييرات غير المحفوظة» (بكلمة المالك: «أضغط مثلاً حفظ وترحيل
///    ... فتظهر رسالة الخطأ في أعلى الشاشة وهي غير مرئية، أكرر الضغط
///    دون استجابة») — الرسالة تسمّي السبب بأول خطأ وتلحق عدد البقية،
///    والزر لا يفشل صامتاً أبداً.
/// 3. **revealFirstInvalid** — التمرير التلقائي إلى أول حقل ناقص
///    (البوابة تنقل المستخدم بنفسه إلى مكان الخطأ).
///
/// ما ليس هنا: منطق التحقق (المجال) وعلامات الحقول (الشاشات تضع
/// errorText بحقولها بمصفوفات أخطائها الموثقة).
library;

import 'package:flutter/material.dart';

import 'l10n/app_strings.dart';

/// التسمية الإلزامية — النجمة بلون النص نفسه وعريضة بجانب التسمية.
///
/// تُمرر لِـ `InputDecoration.label` (لا `labelText`). النص مرن يُقص
/// بـ«…» إن طال فلا يلتف على سطرين، والنجمة بنيةً مستقلة خارجه فلا
/// تضيع مع الالتفاف أبداً (D-291/س273 — كانت ذيلاً بنص غني فتضيع).
Widget requiredLabel(String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const Text(' *', style: TextStyle(fontWeight: FontWeight.bold)),
      ],
    );

/// إشعار فشل الحفظ الموحد — أسفل الشاشة قرب موضع الضغط: أول خطأ
/// باسمه وعدد البقية — سطر واحد موجز (الأثر التفصيلي بعلامات
/// الحقول أنفسها فيمتطي المستخدم إليها).
void showSaveErrorsBar(BuildContext context, List<String> errors) {
  if (errors.isEmpty) return;
  final first = errors.first;
  final more = errors.length > 1
      ? S.moreErrorsCount(errors.length - 1)
      : '';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(S.saveFailedWith(first) + more),
        duration: const Duration(seconds: 4),
      ),
    );
}

/// الكشف التلقائي — أول مفتاح حي يُمرَّر إليه (موضع الخطأ الأول يصل
/// عين المستخدم بلا بحث، والحقول تطلب تركيزها بأنفسها حيث يلزم).
void revealFirstInvalid(Iterable<GlobalKey<State<StatefulWidget>>> keys) {
  for (final k in keys) {
    final ctx = k.currentContext;
    if (ctx == null) continue;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      alignment: 0.2,
    );
    return;
  }
}

/// س482 (DC-2 من مراجعة 0.311): تأكيد قبل الترحيل الفوري — الشاشات التي
/// كان زرها الواحد ينشئ المسودة ويرحّلها في النقرة ذاتها (التحويل بين
/// الصناديق وتسويتها والقيد اليدوي والتجميع): الترحيل يمس الدفتر
/// والمخزون فوراً ولا رجوع بعده، فنقرة واحدة بلا تأكيد كانت تقع سهواً
/// على عملٍ لا يُسترجع. «رجوع للتعديل» يترك النموذج كما هو بلا أثر.
Future<bool> confirmImmediatePost(BuildContext context, String label) async {
  final proceed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(S.postImmediateTitle),
      content: Text(S.postImmediateBody(label)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(S.backToEdit),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(S.postNowAction),
        ),
      ],
    ),
  );
  return proceed == true;
}
