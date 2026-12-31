/// م-0 (OQ-7) — المرحلة الأولى: بيت المبالغ الموحد (الجزء الخالص).
///
/// الجذر: المبالغ أعداد صحيحة بوحدات صغرى (05، س7) وكل عملة بعدد
/// خاناتها (F-120: 0..8)، لكن الإدخال القائم كان يمسح الفاصلة
/// العشرية صامتاً (CR-2) فتعذّر إدخال كسر، والعرض القائم يُظهر
/// الرقم خاماً بلا خانات عملته. هذا الملف يصلح الأصلين بمنطق
/// خالص بلا Flutter (F-010) — والواجهة (المنسّق والحقل) فوقه في
/// حزمة التطبيق.
///
/// قرار التصميم: حشو الكسور بالأصفار عند **العرض** حصراً؛ أثناء
/// الكتابة يُعرض الكسر كما كتبه المستخدم وإلا امتلأت الخانات قبل
/// أن يكتب كسره فتعذّر الإدخال.
///
/// الحد المعلن (لا سكوت عن حد): هذه **خانات عملة** تُحدد بتعريف
/// العملة (0..3 المقرر بكلمة المالك 2026-12-22، والسقف التقني القائم
/// 8) — أما سلوك سعر الصرف ولقطة المستند والسند بالدولار فمحجوز
/// لجلسة الدولرة لا يُمسّ هنا.
library;

/// تجميع الآلاف بفواصل العرض — طبقة عرض حصراً (D-092): المخزون يبقى
/// وحدات صغرى صحيحة خاماً.
String groupMinorDigits(int amount) {
  final sign = amount < 0 ? '-' : '';
  final digits = amount.abs().toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return sign + grouped;
}

/// قوة العشرة لعدد الخانات — بلا double (دقة الأعداد الصحيحة).
int pow10Minor(int n) {
  var r = 1;
  for (var i = 0; i < n; i++) {
    r *= 10;
  }
  return r;
}

/// سقف كتابة حقل المبلغ (س468 — بكلمة المالك): 999 تريليون — خمس عشرة
/// خانة صحيحة (999,999,999,999,999). الحقل إدخالُ رقمٍ أعمى عن عملته،
/// فهذا سقف الكتابة وحده، وحارس التخزين [kMoneyMinorSafeLimit] بعده
/// مستقل عنه: ما يقبلُه الكتابةَ قد يرفضه التخزين بخطأ مسمّى.
const int kMoneyWholeDigitsMax = 15;

/// حارس التخزين الآمن (س468 — بموافقة المالك): 2⁵³−1 =
/// 9,007,199,254,740,991 وحدة صغرى — أكبر عدد صحيح يمر أماناً بأي
/// قناة أعداد مزدوجة الدقة (JSON/ويب/مكتبات الرسوم) بلا انزياح صامت.
/// تجاوزه يُرفض بخطأ مسمّى — لا يُخزن متكتماً ولا يفسد.
const int kMoneyMinorSafeLimit = 9007199254740991;

/// هل الوحدة الصغرى داخل الحد الآمن للتخزين الدقيق؟ (يشمل السالب —
/// فرق الصرف الحسابي كذلك مال).
bool moneyMinorSafe(int minor) =>
    minor >= -kMoneyMinorSafeLimit && minor <= kMoneyMinorSafeLimit;

/// توحيد الأرقام الهندية (٠١٢٣٤٥٦٧٨٩) والفارسية (۰۱۲۳۴۵۶۷۸۹) إلى
/// اللاتينية — لصق وكتابةً بلا صمت (درس IF-2: الأرقام الهندية كانت
/// تُمسح صامتاً).
String normalizeDigits(String s) {
  final b = StringBuffer();
  for (final cu in s.codeUnits) {
    if (cu >= 0x0660 && cu <= 0x0669) {
      b.writeCharCode(0x30 + (cu - 0x0660));
    } else if (cu >= 0x06F0 && cu <= 0x06F9) {
      b.writeCharCode(0x30 + (cu - 0x06F0));
    } else {
      b.writeCharCode(cu);
    }
  }
  return b.toString();
}

/// توحيد الفواصل إلى نموذج واحد: النقطة عشريةً ( وعربية ٫ و، تفعل
/// ذلك دائماً) والفاصلة اللاتينية فاصلاً محتملاً للآلاف (وفاصل
/// الآلاف العربي ٬ يعادلها).
String normalizeMinorSeparators(String s) => s
    .replaceAll('\u066B', '.')
    .replaceAll('\u060C', '.')
    .replaceAll('\u066C', ',');

/// هل الفواصل اللاتينية في [s] تجميع آلاف صحيح (كل فاصلة يليها
/// ثلاثة أرقام، والجزء الأول 1..3 أرقام)؟
bool isThousandsGrouped(String s) {
  final parts = s.split(',');
  if (parts.length < 2) return false;
  final first = parts.first;
  if (first.isEmpty || first.length > 3) return false;
  for (var i = 1; i < parts.length; i++) {
    if (parts[i].length != 3) return false;
  }
  return true;
}

/// عرض مبلغ بوحداته الصغرى بخانات عملته وفواصل الآلاف.
///
/// [minorUnits] = خانات العملة الصغرى (0 تعني عملة بلا كسور فلا
/// فاصلة تُعرض). [code] اختياري: كود العملة يُلحق بمسافة.
///
/// أمثلة: (150000, 2) = «1,500.00» و(5, 2) = «0.05» و(150000, 0) =
/// «150,000» و(1234567, 3) = «1,234.567».
String formatMoneyMinor(int minor, int minorUnits, {String? code}) {
  final sign = minor < 0 ? '-' : '';
  // int.min وحده لا يقبل abs() (يلتف) — يعالج بحدّه الأعلى وصفياً.
  final digits = minor == -9223372036854775808
      ? '9223372036854775808'
      : minor.abs().toString();
  final String body;
  if (minorUnits <= 0) {
    body = groupMinorDigits(int.parse(digits));
  } else {
    final padded = digits.padLeft(minorUnits + 1, '0');
    final cut = padded.length - minorUnits;
    body =
        '${groupMinorDigits(int.parse(padded.substring(0, cut)))}.${padded.substring(cut)}';
  }
  if (code == null || code.isEmpty) return '$sign$body';
  return '$sign$body $code';
}

/// قراءة نص مبلغ إلى وحدات صغرى بدقة أعداد صحيحة.
///
/// يقبل فواصل الآلاف والفاصلة العشرية اللاتينية والعربية والأرقام
/// الهندية. قاعدة الفاصلة اللاتينية: عشريةً إن لم توجد نقطة ولم تكن
/// تجميعاً صحيحاً للآلاف، وفاصلةَ آلاف ما عدا ذلك.
///
/// الكسر الزائد عن [minorUnits] يُقص لا يُقرَّب (الواجهة تمنع الزائد
/// أصلاً — والقص هنا خندق ثانٍ). الفراغ صفر (عقد «بلا سعر بعد»
/// القائم، س6). [fallback] عند النص المشوّه أو تجاوز سقف العدد
/// الكبير (9.22×10¹⁸ — درس IF-1: قبول صامت حتى السقف لا انهيار).
int parseMoneyMinor(String text, int minorUnits, {int fallback = 0}) {
  final s = normalizeMinorSeparators(normalizeDigits(text))
      .replaceAll(RegExp(r'\s'), '');
  // الفراغ صفر (عقد «بلا سعر بعد» القائم) — والنص غير الفراغ الذي
  // لا رقم فيه مشوّه فله الاحتياط المعلن (لا صمت يخفي الخطأ).
  if (s.isEmpty) return 0;
  if (!s.contains(RegExp(r'[0-9]'))) return fallback;
  final negative = s.contains('-');

  final dotIndex = s.indexOf('.');
  String intPart;
  String fracPart;
  if (dotIndex >= 0) {
    intPart = s.substring(0, dotIndex).replaceAll(',', '');
    // أول نقطة فقط: ما بعدها من نقاط لا قيمة له.
    fracPart = s.substring(dotIndex + 1);
    final secondDot = fracPart.indexOf('.');
    if (secondDot >= 0) fracPart = fracPart.substring(0, secondDot);
    fracPart = fracPart.replaceAll(',', '');
  } else if (s.contains(',') && isThousandsGrouped(s)) {
    intPart = s.replaceAll(',', '');
    fracPart = '';
  } else if (s.contains(',')) {
    final lastComma = s.lastIndexOf(',');
    intPart = s.substring(0, lastComma).replaceAll(',', '');
    fracPart = s.substring(lastComma + 1);
  } else {
    intPart = s;
    fracPart = '';
  }

  intPart = intPart.replaceAll(RegExp(r'[^0-9]'), '');
  fracPart = fracPart.replaceAll(RegExp(r'[^0-9]'), '');

  if (minorUnits <= 0 || fracPart.isEmpty) {
    fracPart = '';
  } else if (fracPart.length > minorUnits) {
    fracPart = fracPart.substring(0, minorUnits);
  }

  // المسار الموحد: تركيب الرقم كنص ثم قراءته مرة واحدة — فيتجاوز
  // سقف العدد الكبير يعيد null فيقع على fallback بلا التفاف صامت.
  // الكسر يُحشى **يميناً** إلى خاناته (0.5 بثلاث = 500) لا يساراً.
  final combined =
      '${intPart.isEmpty ? '0' : intPart}${fracPart.padRight(minorUnits > 0 ? minorUnits : 0, '0')}';
  final value = int.tryParse(combined) ?? fallback;
  return negative && value != fallback ? -value : value;
}
