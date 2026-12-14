/// بناة التلف البايتي الموحدة (الفئة 5 — D-211): العبث ببايت واحد هو
/// العلة المختبرة، والقص محاكاة نقص النقل — يمارسها اختبار الصدمة
/// بالتخزين على حواجز الاستعادة بكل تسليم.
///
/// س325 (ن-82/SK-1): بيتها حزمة أثاث الاختبار المشتركة لا الواجهة
/// العامة للنواة.
library;

// ═══════════════════════════════════════════════════════════════════
// الفئة 5 — تلف الملفات: بناة التلف البايتي الموحدة
// ═══════════════════════════════════════════════════════════════════

/// عمليات تلف بايتية حتمية — العبث ببايت واحد هو العلة المختبرة
/// (نص D-211: عبث بايت واحد → رفض وسم GCM بلا مساس بالقاعدة الحية).
class CorruptedArtifacts {
  /// نسخة ببايت واحد مقلوب عند [index] — لا حقول تُفقد ولا طول يتغير.
  static List<int> flipByteAt(List<int> bytes, int index) {
    if (bytes.isEmpty) {
      throw ArgumentError('لا يُقلب بايت في ملف فارغ');
    }
    if (index < 0 || index >= bytes.length) {
      throw RangeError.index(index, bytes, 'index');
    }
    final copy = List<int>.of(bytes);
    copy[index] = (copy[index] ^ 0x5A) & 0xFF;
    return copy;
  }

  /// الملف مقصوصاً إلى [length] بايتة — محاكاة قصور كتابة/نقل.
  static List<int> truncateTo(List<int> bytes, int length) {
    if (length < 0 || length > bytes.length) {
      throw RangeError.range(length, 0, bytes.length, 'length');
    }
    return bytes.sublist(0, length);
  }

  /// نصف الملف الأخير مقطوع — الحالة الأشيع لقصور النقل.
  static List<int> truncateHalf(List<int> bytes) =>
      truncateTo(bytes, bytes.length ~/ 2);

  /// الملف فارغاً تماماً — صفري البايتات.
  static List<int> emptyBytes() => const <int>[];
}
