// أسطر الميزان الخام من حركة العينة الثقيلة ودليلها المصغر (الفئة 1)
// — هاتان الدالتان وحدهما من الحافظة تحملان أنواع المجال (الميزان
// الخام والدليل المصغر) فبقيتا بجوار اختبار المجال (س325/ن-82:
// الحافظة المشتركة نقية بلا تبعية، وهذه محلية بمنطقها).

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_shock/diqqah_shock.dart';

/// أسطر الميزان الخام من حركة العينة — سطران لكل قيد (المدين ثم
/// الدائن) بنفس المبلغ فالتوازن قيداً وقيداً بالبناء.
List<TrialBalanceRawLine> heavyMovesToTrialLines(List<HeavyMoveSeed> moves) =>
    [
      for (final m in moves) ...[
        TrialBalanceRawLine(
          accountId: m.debitAccountId,
          debitMinor: m.amountMinor,
          creditMinor: 0,
        ),
        TrialBalanceRawLine(
          accountId: m.creditAccountId,
          debitMinor: 0,
          creditMinor: m.amountMinor,
        ),
      ],
    ];

/// دليل مصغّر ورقي متسق لفحص الميزان النقي — حسابان بطبيعتين
/// متقابلتين (أصول مدينة وحقوق دائنة).
List<AccountInfo> heavySampleAccounts() => [
      const AccountInfo(
        id: 4,
        code: '1111',
        name: 'الصندوق',
        type: AccountType.asset,
        normalSide: NormalSide.debit,
        parentId: 3,
        isLeaf: true,
        isActive: true,
      ),
      const AccountInfo(
        id: 5,
        code: '3111',
        name: 'رأس المال',
        type: AccountType.equity,
        normalSide: NormalSide.credit,
        parentId: 3,
        isLeaf: true,
        isActive: true,
      ),
    ];
