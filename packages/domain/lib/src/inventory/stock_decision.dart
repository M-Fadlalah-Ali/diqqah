/// قرار كفاية المخزون النقي — سادساً (س325): استخراج «القرارات» النقية
/// من محرك التخزين إلى النواة، كفاية المخزون أولاً.
///
/// كان هذا القرار محسوباً بيدٍ في ستة مواضع بالمحرك وواحد بالمجال —
/// فصار عقداً واحداً هنا تُفوَّض إليه المواضع كلها:
/// - F-042 (بلسان الواقع): الفحص بالمتاح بعد الحجز لا بالرصيد الخام.
/// - س165 (المعتمد): المتاح المعلن لا يكون سالباً — الإفراط حجزٌ لا
///   بيع، فيصفَّر الإعلان ويقول الخطأ صادقاً بصفر المتاح بعد الحجز لا
///   برقم سالب، والرفض بذاته باقٍ حرفاً فالحاكم لحظة الترحيل
///   «من رحّل أولاً غلب».
library;

/// المتاح المعلن بعد الحجز — لا يكون سالباً أبداً (س165).
///
/// الحجز الفوقي (محجوز أكثر من الرصيد) يعني أن مسودة بيع سبقت وأخذت
/// الرصيد كله — فالمتاح لغيرها صفر، لا رصيداً دائناً سلبياً يلوّن
/// رسالة الخطأ برقم لا معنى له.
int declaredAvailableQty({
  required int onHandQty,
  required int reservedQty,
}) {
  final available = onHandQty - reservedQty;
  return available < 0 ? 0 : available;
}

/// قرار كفاية المخزون الكامل (F-042) — النتيجة تحمل وجوهها الثلاثة:
/// الكفاية، والمتاح المعلن، والعجز بالمقدار.
class StockSufficiency {
  /// هل المتاح المعلن يغطي المطلوب؟
  final bool sufficient;

  /// المتاح المعلن (بعد الحجز وبتصفية س165 إن حُسب بالطرفين).
  final int availableQty;

  /// العجز بالمقدار عند عدم الكفاية، وصفر عندها.
  final int shortageQty;

  const StockSufficiency({
    required this.sufficient,
    required this.availableQty,
    required this.shortageQty,
  });
}

/// كفاية المخزون بالمتاح بعد الحجز لا بالرصيد الخام (F-042).
StockSufficiency decideStockSufficiency({
  required int requestedQty,
  required int availableQty,
}) {
  final sufficient = requestedQty <= availableQty;
  return StockSufficiency(
    sufficient: sufficient,
    availableQty: availableQty,
    shortageQty: sufficient ? 0 : requestedQty - availableQty,
  );
}
