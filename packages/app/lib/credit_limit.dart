/// س482 (IS-5 من مراجعة 0.311): تنبيه حد الائتمان عند الترحيل — جسر
/// مشترك بين محرر الفاتورة وقائمتها وتفاصيلها. كان التنبيه يعمل في
/// «حفظ وترحيل» من المحرر حصراً، فكان الترحيل من القائمة أو التفاصيل
/// يتجاوزه صامتاً — فالبائع الذي رأى التحذير في طريقٍ ورآه يسقط في
/// الآخر كان يظن الحماية قائمة في الطريقين.
///
/// العقد نفسه حرفاً (F-164): التنبيه عند الترحيل حصراً وعلى فاتورة
/// البيع الآجلة بصاحب سقفٍ معين — والرسالة إرشاد لا منع: «البائع يرى
/// ويقرر» (الوجه اللين، س2).
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'l10n/app_strings.dart';

/// معلومات تجاوز حد الائتمان لفاتورة قائمة أو مسودة — الأرقام الأربعة
/// التي تعرضها الرسالة (بالمحرك النقي creditLimitExcessBaseMinor ذاته).
class CreditLimitExcessInfo {
  final String partyName;
  final int limitMinor;
  final int netAfterMinor;
  final int excessMinor;

  const CreditLimitExcessInfo({
    required this.partyName,
    required this.limitMinor,
    required this.netAfterMinor,
    required this.excessMinor,
  });
}

/// هل تتجاوز الفاتورة حد ائتمان طرفها؟ — بالبيانات الحية من القاعدة
/// (سقف الطرف ورصيد ذمته الجاري وإجمالي الفاتورة بالأساس). null = لا
/// تجاوز أو لا سقف أصلاً فلا رسالة.
Future<CreditLimitExcessInfo?> creditLimitExcessOfInvoice(
  DiqqahDatabase db, {
  required int? partyId,
  required int invoiceTotalBaseMinor,
}) async {
  if (partyId == null) return null;
  Party? party;
  for (final p in await (db.select(db.parties)
        ..where((t) => t.id.equals(partyId)))
      .get()) {
    party = p;
  }
  final limit = party?.creditLimitBaseMinor;
  if (party == null || limit == null) return null;
  // الرصيد الجاري من تقرير الذمم — المسودات لا أثر لها فيه أصلاً فحساب
  // الترحيل القادم كحساب المحرر حرفاً.
  final rows = await db.receivablesPayablesReport();
  var net = 0;
  for (final r in rows) {
    if (r.partyId == party.id) {
      net = r.direction == PartyBalanceDirection.theyOweUs
          ? r.amountMinor
          : -r.amountMinor;
    }
  }
  final excess = creditLimitExcessBaseMinor(
    creditLimitBaseMinor: limit,
    netDebitBaseMinor: net,
    invoiceTotalBaseMinor: invoiceTotalBaseMinor,
  );
  if (excess == null) return null;
  return CreditLimitExcessInfo(
    partyName: party.name,
    limitMinor: limit,
    netAfterMinor: net + invoiceTotalBaseMinor,
    excessMinor: excess,
  );
}

/// نافذة الرسالة المشتركة (عين محرر الفاتورة حرفاً): الأرقام كلها
/// معروضة (الحصيلة والسقف والفائض) — و«الحفظ على أي حال» مفتاحٌ صريح
/// بالقرار، والرجوع يترك الحال كما هو.
Future<bool> confirmCreditLimitExcess(
  BuildContext context, {
  required CreditLimitExcessInfo info,
  required int baseMinorUnits,

  /// س485 (IS-13): كود عملة الأساس — المبالغ الثلاثة بعملتها الصادقة
  /// (الغائب: بلا كود — أرقام بلسان مجهول).
  String? baseCurrencyCode,
}) async {
  final proceed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(S.creditLimitExceededTitle),
      content: Text(
        S.creditLimitExceededBody(
            info.partyName,
            formatMoneyMinor(info.netAfterMinor, baseMinorUnits,
                code: baseCurrencyCode),
            formatMoneyMinor(info.limitMinor, baseMinorUnits,
                code: baseCurrencyCode),
            formatMoneyMinor(info.excessMinor, baseMinorUnits,
                code: baseCurrencyCode)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(S.backToEdit),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(S.saveAnyway),
        ),
      ],
    ),
  );
  return proceed == true;
}
