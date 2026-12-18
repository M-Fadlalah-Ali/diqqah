// اختبارات دفعة س362 الواجهية (جولة المالك 2026-12-18):
// 1. ن-44/س-أ3 (كلمته «التحذير الدائم»): راية انخفاض الخزنة بلوحة
//    انتباه الرئيسية — لافتة دائمة بلسان الخطأ وفعلها الإعدادات.
// 2. س-ج2 (العلاج المعتمد — الشطر ب): حارس التنفيذ النقي — أي ميل
//    للمعاينة عن الواقع (سعر أساس أو مستوى أو صنف غادر) يوقف الكتابة.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_app/backup_center.dart';
import 'package:diqqah_app/home_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/price_update_screen.dart';

void main() {
  testWidgets('ن-44: راية انخفاض الخزنة تُظهر لافتة دائمة بالرئيسية',
      (tester) async {
    late List<HomeAlert> alerts;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) {
          alerts = homeAlerts(
            context: context,
            health: BackupHealth(
              vaultDowngrade: true,
              computedAtUtc: DateTime.utc(2026, 12, 18),
            ),
          );
          return const SizedBox();
        },
      ),
    ));
    final vault = alerts.where((a) => a.priority == 2).toList();
    expect(vault, hasLength(1));
    expect(vault.single.message, S.homeVaultDowngradeWarning);
    expect(vault.single.action, HomeAlertAction.settings);
  });

  testWidgets('ن-44: الخزنة السليمة لا لافتة لها', (tester) async {
    late List<HomeAlert> alerts;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) {
          alerts = homeAlerts(
            context: context,
            health: BackupHealth(computedAtUtc: DateTime.utc(2026, 12, 18)),
          );
          return const SizedBox();
        },
      ),
    ));
    expect(alerts.where((a) => a.priority == 2), isEmpty);
  });

  test('س-ج2/الشطر ب: المعاينة المطابقة ليست قديمة — لا انحراف', () {
    expect(
      staleBulkPreviewItemIds(
        previewBasePrices: {1: (1000, 800), 2: (500, 400)},
        currentBasePrices: {1: (1000, 800), 2: (500, 400)},
        previewLevelPrices: {
          1: {10: (12000, 9600)},
        },
        currentLevelPrices: {
          1: {10: (12000, 9600)},
        },
      ),
      isEmpty,
    );
  });

  test('س-ج2/الشطر ب: سعر أساس تغيّر = معاينة قديمة فلا كتابة', () {
    expect(
      staleBulkPreviewItemIds(
        previewBasePrices: {1: (1000, 800), 2: (500, 400)},
        // الصنف 2 عُدّل سعره في بطاقته بعد المعاينة (سيناريو س-ج2).
        currentBasePrices: {1: (1000, 800), 2: (550, 400)},
        previewLevelPrices: const {},
        currentLevelPrices: const {},
      ),
      [2],
    );
  });

  test('س-ج2/الشطر ب: صنف تعطّل أو غاب = معاينة قديمة (النشط حصراً)', () {
    expect(
      staleBulkPreviewItemIds(
        previewBasePrices: {1: (1000, 800), 2: (500, 400)},
        // الصنف 2 تعطّل فغادر خريطة النشط الجارية.
        currentBasePrices: {1: (1000, 800)},
        previewLevelPrices: const {},
        currentLevelPrices: const {},
      ),
      [2],
    );
  });

  test('س-ج2/الشطر ب: سعر مستوى تعبئة تغيّر = معاينة قديمة', () {
    expect(
      staleBulkPreviewItemIds(
        previewBasePrices: {1: (1000, 800)},
        currentBasePrices: {1: (1000, 800)},
        previewLevelPrices: {
          1: {10: (12000, 9600)},
        },
        currentLevelPrices: {
          1: {10: (12000, 10000)},
        },
      ),
      [1],
    );
  });
}
