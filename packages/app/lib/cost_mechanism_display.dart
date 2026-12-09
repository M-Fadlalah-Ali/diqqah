// س303 (الموجة 6 الدفعة 3 — D-310/D-312): لسان آلية الكلفة المشتقة
// المشترك — عين لسان الأسس القائم (س276/D-300) فالخيارات الأربعة
// بلسانها المعروض المحفوظ تقرؤه الإعدادات (منتجها) وبطاقة الصنف
// (لاحقة كلفيتها) وكشوف الربح (سطر الآلية السارية) بلسان واحد.
import 'package:diqqah_domain/diqqah_domain.dart';

import 'l10n/app_strings.dart';

/// لسان الآلية — الأربعة بلسان الأسس القائم حرفاً.
String costMechanismLabel(CostMechanism mechanism) => switch (mechanism) {
      CostMechanism.average => S.profitBasisAverageLabel,
      CostMechanism.lastPurchase => S.profitBasisLastPurchaseLabel,
      CostMechanism.highestPurchase => S.profitBasisHighestPurchaseLabel,
      CostMechanism.lowestPurchase => S.profitBasisLowestPurchaseLabel,
    };
