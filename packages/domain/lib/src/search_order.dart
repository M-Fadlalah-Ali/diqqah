/// D-283 (س272): ترتيب نتائج البحث الموحّد — خيار عالمي واحد بالإعدادات
/// يسري على الأطراف والأصناف معاً (بكلمة المالك: «أفضل وجود خيار في
/// الإعدادات لترتيب نتائج البحث هذه حسب الرقم أو حسب اسم المادة،
/// وغير ذلك أراه تجارياً وليس احترافياً»، وبموافقته الكاملة على
/// الثلاثة: الأقرب مطابقة افتراضاً، والاسم أبجدياً، والرقم —
/// وإسقاط «الأكثر تداولاً» نهائياً: عرف تطبيقات البيع السريع لا
/// برامج الأعمال).
///
/// الدوال نقية حصراً: لا كتابة ولا قرار — التصفية والتطبيع من
/// ItemSearchFields/PartySearchFields القائمة (لا مطابقة جديدة هنا)،
/// وهذا الملف يرتب النتائج المصفاة وحده.
library;

import 'party.dart' show normalizeArabicForSearch;

/// خيارات الترتيب الثلاثة — المخزن مفتاحه النصي (app_meta) والقيمة
/// الافتراضية «الأقرب مطابقة» (ترشيح س272 المعتمد بكلمة المالك
/// «أوافق على ترشيحك»).
enum SearchResultOrder {
  /// الأقرب مطابقة (الافتراضي): التطابق التام أولاً ثم بداية الحقل
  /// ثم بداية كلمة داخله ثم الاحتواء — والتعادل يبقي ترتيب الورود
  /// (حتمية كاملة لا ذوق عرضي).
  closest('closest'),

  /// الاسم أبجدياً: بالتطبيع العربي (لا تتقدم همزة على ألف
  /// مقصورة بمظهرٍ وتتساوى جوهراً) — والتعادل بالرقم.
  name('name'),

  /// الرقم: طبيعياً على مفتاح الرقم (الرمز للصنف والرقم للطرف)
  /// — والتعادل بالاسم المطبَّع.
  number('number');

  final String storageKey;
  const SearchResultOrder(this.storageKey);

  /// المفتاح المخزن → الخيار — الغريب والغائب «الأقرب مطابقة»
  /// (افتراض صادق لا صمت خفي).
  static SearchResultOrder fromStorage(String? key) {
    if (key != null) {
      for (final o in values) {
        if (o.storageKey == key) return o;
      }
    }
    return SearchResultOrder.closest;
  }
}

/// درجة قرب المطابقة لمرشح واحد (ترتيب «الأقرب مطابقة»):
/// ٣ = تطابق تام للنص بعد التطبيع على حقلٍ كامل، ٢ = بداية حقل،
/// ١ = بداية كلمة داخل حقل، ٠ = احتواء فحسب. أعلى درجة عبر الحقول
/// هي درجة المرشح — ودرجة الاستعلام الفارغ صفر (لا تفضيل خفي).
int searchRelevanceScore(String query, Iterable<String> fields) {
  final q = normalizeArabicForSearch(query.trim());
  if (q.isEmpty) return 0;
  var best = 0;
  for (final f in fields) {
    final n = normalizeArabicForSearch(f);
    if (n == q) {
      if (best < 3) best = 3;
      continue;
    }
    if (n.startsWith(q)) {
      if (best < 2) best = 2;
      continue;
    }
    if (n.contains(' $q')) {
      if (best < 1) best = 1;
    }
  }
  return best;
}

/// ترتيب النتائج بالخيار العالمي — قائمة جديدة لا مساس بترتيب
/// المصدر: «الأقرب مطابقة» بالدرجة ثم بالرقم (حتمية)، و«الاسم»
/// بالمقارنة المطبعة ثم بالرقم، و«الرقم» بمفتاح الرقم ثم بالاسم.
/// المقارنة أرقامٌ تنزع الألوف لا نصوص خام (رقم 9 لا يتقدم على 10).
List<T> orderSearchResults<T>({
  required Iterable<T> results,
  required SearchResultOrder order,
  required String query,
  required Iterable<String> Function(T) fieldsOf,
  required String Function(T) nameOf,
  required String Function(T) numberOf,
}) {
  final list = results.toList(growable: false);
  int compareNumeric(String a, String b) {
    final an = int.tryParse(a.trim());
    final bn = int.tryParse(b.trim());
    if (an != null && bn != null) return an.compareTo(bn);
    return a.trim().compareTo(b.trim());
  }

  int compareNames(T a, T b) {
    final c = normalizeArabicForSearch(nameOf(a))
        .compareTo(normalizeArabicForSearch(nameOf(b)));
    if (c != 0) return c;
    return compareNumeric(numberOf(a), numberOf(b));
  }

  switch (order) {
    case SearchResultOrder.name:
      list.sort(compareNames);
      return list;
    case SearchResultOrder.number:
      list.sort((a, b) {
        final c = compareNumeric(numberOf(a), numberOf(b));
        if (c != 0) return c;
        return normalizeArabicForSearch(nameOf(a))
            .compareTo(normalizeArabicForSearch(nameOf(b)));
      });
      return list;
    case SearchResultOrder.closest:
      final scores = <T, int>{};
      for (final r in list) {
        scores[r] = searchRelevanceScore(query, fieldsOf(r));
      }
      // ترتيب مستقر صادق: التعادل بالدرجة يبقي ترتيب الورود
      // (List.sort ليس مستقراً بضمانة فالمعامل بالفهرس يفك التعادل).
      final indexed = [
        for (var i = 0; i < list.length; i++) (i, list[i]),
      ];
      indexed.sort((a, b) {
        final c = (scores[b.$2] ?? 0).compareTo(scores[a.$2] ?? 0);
        if (c != 0) return c;
        return a.$1.compareTo(b.$1);
      });
      return [for (final e in indexed) e.$2];
  }
}
