/// س239 (د-2 — D-242/3): التفقيط الإنجليزي — محرك كتابة المبالغ
/// بالكلمات للغة الإنجليزية: صيغ العملات بالجدول الموازي لجدول
/// العربية بtafqit.dart، وسطر المبلغ بالنمط القانوني الإنجليزي
/// «one hundred pounds and fifty piastres only» — يُستعمل من
/// tafqitAmountWords حين تكون الإنجليزية لغة العرض الفعالة (الوكيل
/// «S»)، فسطر التفقيط بالمطبوعات يتبع لغة العرض كما الروح القائمة.
library;

import 'tafqit.dart' show TafqitCurrency, TafqitNoun;

/// صيغ العملة الإنجليزية: مفرد وجمع للكبير والفرعي.
class _CurrencyEn {
  final String majorSg;
  final String majorPl;
  final String? minorSg;
  final String? minorPl;
  const _CurrencyEn(this.majorSg, this.majorPl, this.minorSg, this.minorPl);
}

/// جدول العملات الإنجليزية — من أسمائها العربية الكاملة بجدول
/// العربية (المفتاح = major.nominative العربي).
const Map<String, _CurrencyEn> _currencyEn = {
  'ليرة سورية': _CurrencyEn(
      'Syrian pound', 'Syrian pounds', 'piastre', 'piastres'),
  'دولار أمريكي': _CurrencyEn(
      'US dollar', 'US dollars', 'cent', 'cents'),
  'ريال سعودي': _CurrencyEn(
      'Saudi riyal', 'Saudi riyals', 'halala', 'halalas'),
  'يورو': _CurrencyEn('euro', 'euros', 'cent', 'cents'),
  'جنيه إسترليني': _CurrencyEn(
      'pound sterling', 'pounds sterling', 'penny', 'pence'),
  'جنيه مصري': _CurrencyEn(
      'Egyptian pound', 'Egyptian pounds', 'piastre', 'piastres'),
  'دينار كويتي': _CurrencyEn(
      'Kuwaiti dinar', 'Kuwaiti dinars', 'fils', 'fils'),
  'درهم إماراتي': _CurrencyEn(
      'UAE dirham', 'UAE dirhams', 'fils', 'fils'),
  'ريال قطري': _CurrencyEn(
      'Qatari riyal', 'Qatari riyals', 'dirham', 'dirhams'),
  'ليرة تركية': _CurrencyEn(
      'Turkish lira', 'Turkish lira', 'kurus', 'kurus'),
  'ين ياباني': _CurrencyEn('Japanese yen', 'Japanese yen', null, null),
  'درهم مغربي': _CurrencyEn(
      'Moroccan dirham', 'Moroccan dirhams', 'centime', 'centimes'),
  'دينار تونسي': _CurrencyEn(
      'Tunisian dinar', 'Tunisian dinars', 'millime', 'millimes'),
  'دينار أردني': _CurrencyEn(
      'Jordanian dinar', 'Jordanian dinars', 'fils', 'fils'),
  'دينار بحريني': _CurrencyEn(
      'Bahraini dinar', 'Bahraini dinars', 'fils', 'fils'),
  'ريال عماني': _CurrencyEn(
      'Omani rial', 'Omani rials', 'baisa', 'baisas'),
  'دينار عراقي': _CurrencyEn(
      'Iraqi dinar', 'Iraqi dinars', 'fils', 'fils'),
  'ليرة لبنانية': _CurrencyEn(
      'Lebanese pound', 'Lebanese pounds', 'piastre', 'piastres'),
  'روبية هندية': _CurrencyEn(
      'Indian rupee', 'Indian rupees', 'paise', 'paise'),
};

const List<String> _ones = [
  '', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight',
  'nine',
];
const List<String> _teens = [
  'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen',
  'sixteen', 'seventeen', 'eighteen', 'nineteen',
];
const List<String> _tens = [
  '', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy',
  'eighty', 'ninety',
];

/// كتابة مجموعة الثلاث أرقام (1..999) بالإنجليزية — «and» قبل
/// العشرات والأحاد بعد المئات بعرف الإنجليزية القياسي.
String _threeDigits(int n) {
  final out = <String>[];
  if (n >= 100) {
    out.add('${_ones[n ~/ 100]} hundred');
    n %= 100;
    if (n > 0) out.add('and');
  }
  if (n >= 20) {
    final t = _tens[n ~/ 10];
    final u = n % 10;
    out.add(u > 0 ? '$t-${_ones[u]}' : t);
  } else if (n >= 10) {
    out.add(_teens[n - 10]);
  } else if (n > 0) {
    out.add(_ones[n]);
  }
  return out.join(' ');
}

/// كتابة العدد بالكلمات (0..999,999,999) — الصفر «zero».
String intWordsEn(int n) {
  if (n == 0) return 'zero';
  if (n < 0 || n > 999999999) {
    throw ArgumentError('خارج نطاق التفقيط الإنجليزي: $n');
  }
  final parts = <String>[];
  final million = n ~/ 1000000;
  var rest = n % 1000000;
  final thousand = rest ~/ 1000;
  rest %= 1000;
  if (million > 0) parts.add('${_threeDigits(million)} million');
  if (thousand > 0) parts.add('${_threeDigits(thousand)} thousand');
  if (rest > 0) parts.add(_threeDigits(rest));
  return parts.join(' ');
}

String _withNoun(int n, String sg, String pl) =>
    '$n ${n == 1 ? sg : pl}';

/// صيغة العدد مع معدوده الإنجليزي — «one pound» و«two pounds»،
/// والمعدود لا يكسر قاعدة الإنجليزية (الواحد مفرد والبقية جمع).
String _amountWithNoun(int n, String sg, String pl) =>
    '${intWordsEn(n)} ${n == 1 ? sg : pl}';

/// سطر تفقيط المبلغ الإنجليزي بالنمط القانوني «X pounds and Y
/// piastres only» — وبلا معدود فرعي: «... and fifty of one hundred
/// only» (سلوك مواز للعربية بلا صيغ فرعية).
String tafqitAmountWordsEn({
  required int totalMinor,
  required TafqitCurrency currency,
}) {
  final en = _currencyEn[currency.major.nominative];
  final major = totalMinor ~/ currency.divisor;
  final minor = totalMinor % currency.divisor;
  final parts = <String>[];
  if (en != null) {
    if (major > 0 || minor == 0) {
      parts.add(_amountWithNoun(major, en.majorSg, en.majorPl));
    }
    if (minor > 0) {
      if (en.minorSg != null && en.minorPl != null) {
        parts.add(_amountWithNoun(minor, en.minorSg!, en.minorPl!));
      } else {
        parts.add('${intWordsEn(minor)} of '
            '${intWordsEn(currency.divisor)}');
      }
    }
  } else {
    // عملة خارج الجدول الإنجليزي: الرقم مع الاسم كما هو (أمين لا
    // اختراع أسماء) — اسم العملة العربية الكامل بجمعها العربي.
    parts.add(_unknownCurrencyAmount(major, minor, currency));
  }
  return '${parts.join(' and ')} only';
}

String _unknownCurrencyAmount(
    int major, int minor, TafqitCurrency currency) {
  final noun = currency.major;
  final name = major == 1 ? noun.one : noun.plural;
  final buf = StringBuffer('${intWordsEn(major)} $name');
  if (minor > 0) {
    buf.write(' and ${intWordsEn(minor)} of '
        '${intWordsEn(currency.divisor)}');
  }
  return buf.toString();
}

/// س239 (D-242/3): هل للعملة معدود إنجليزي؟ — للاختبارات.
bool hasEnglishMorphology(TafqitNoun major) =>
    _currencyEn.containsKey(major.nominative);
