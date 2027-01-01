import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س409 (ج-2 — بأمر المالك «انتقل إلى تنفيذ ج-2»): الموجة ج
/// المرحلة الثانية من كتالوق الصلاحيات بالمجال النقي:
///
/// - مفاتيح الأفعال داخل الوحدات (تدرج الإجراء بقرار س1 الشامل —
///   الامتداد لبقية الوحدات بجولة واحدة لا الأربع الساخنة وحدها).
/// - دلالة التدرج بالصيغة المخزنة: الوحدة وحدها = أفعالها كلها
///   (توافق قائم — «من كان يعتمد يبقى يعتمد»)؛ والوحدة مع بعض
///   مفاتيح أفعالها = تلك حصراً؛ والنجمة كل شيء.
/// - الصلاحية الفعّالة فوق الدور (كتالوق §9): دور + منح − منع —
///   والمنع أقوى من المنح عند التعارض (قراره س6 الثالثة).
/// - الاستثناءات المهيكلة الثلاثة (مسودات لا ألسن — س369): فعل
///   ناقص DQ-1130 وتعديل الذات DQ-1131 وتقييد صاحب النجمة DQ-1132.
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  // س486 (IT-5/CR-3): ثلاثة مفاتيح جديدة — أسعار الأصناف وإدارة
  // العملات وتسجيل سعرها فصارت ستة وثلاثين.
  test('ج-2/مفاتيح الأفعال: ستة وثلاثون مفتاحاً بمعرّفها وتوزيعها '
      'على الوحدات (س1: الشامل بجولة واحدة)', () {
    expect(
        actionKeysFor('invoices'),
        equals([
          kInvoicesCreateKey,
          kInvoicesEditKey,
          kInvoicesDeleteKey,
          kInvoicesPostKey,
        ]),
        reason: 'الفواتير: إنشاء/تعديل/حذف/ترحيل (§10 جدول 1)');
    expect(
        actionKeysFor('vouchers'),
        equals([
          kVouchersCreateKey,
          kVouchersEditKey,
          kVouchersDeleteKey,
          kVouchersPostKey,
        ]),
        reason: 'السندات: إنشاء/تعديل/حذف/ترحيل (§10 جدول 2)');
    expect(actionKeysFor('orders'), hasLength(4), reason: 'الطلبات الأربعة');
    expect(actionKeysFor('quotations'), hasLength(4), reason: 'العروض الأربعة');
    expect(actionKeysFor('parties'), hasLength(2), reason: 'الأطراف: إنشاء/تعديل');
    expect(actionKeysFor('items'), hasLength(3),
        reason: 'الأصناف: إنشاء/تعديل/أسعار (س486/IT-5)');
    expect(actionKeysFor('units'), hasLength(2), reason: 'وحدات القياس: إنشاء/تعديل');
    expect(actionKeysFor('warehouses'), hasLength(2), reason: 'المستودعات: إنشاء/تعديل');
    expect(actionKeysFor('boxes'), hasLength(2), reason: 'الصناديق: إنشاء/تعطيل');
    expect(actionKeysFor('currencies'), hasLength(2),
        reason: 'العملات: إدارة/سجل السعر (س486/CR-3)');
    expect(actionKeysFor('ledger'), hasLength(3), reason: 'القيد: إنشاء/حذف/ترحيل');
    expect(actionKeysFor('followups'), hasLength(1), reason: 'المتابعات: التعليم مقروءة');
    expect(actionKeysFor('roles'), hasLength(3), reason: 'الأدوار: إنشاء/تعديل/تعيين');
    expect(allActionKeys, hasLength(36),
        reason: 'الجملة الشاملة للمفاتيح — 33 بس409 + 3 بس486');
    // كل مفتاح فعل يتبع وحدة قائمة بمعرّفه (لا يتيم).
    for (final key in allActionKeys) {
      expect(actionModuleOf(key), isNotNull,
          reason: 'مفتاح الفعل $key لوحدة قائمة');
      expect(isActionKey(key), isTrue);
    }
    expect(isActionKey(kDataExportKey), isFalse,
        reason: 'البوابة المستقلة ليست فعلاً');
    expect(actionKeysFor('reports'), isEmpty,
        reason: 'التقارير قراءة صرفة — لا أفعال كتابة');
    expect(actionKeysFor('backup'), isEmpty,
        reason: 'الاستعادة بيد النجمة (ث-12) — لا تدرج فيها');
  });

  test('ج-2/دلالة التدرج: الوحدة وحدها كاملة الأفعال — ومع بعضها '
      'فذلك حدها — والنجمة كل شيء (توافق قائم لا يُكسر)', () {
    // الوحدة بلا مفاتيح أفعال = الأفعال كلها (الأدوار القائمة كما هي).
    const legacy = RolePermissions('invoices');
    for (final k in actionKeysFor('invoices')) {
      expect(legacy.allowsSub(k), isFalse,
          reason: 'الصيغة القديمة لا تحمل المفاتيح');
    }
    expect(
        EffectivePermissions(legacy).allowsAction('invoices', kInvoicesCreateKey),
        isTrue,
        reason: 'حامل الوحدة يفعل كل أفعالها بلا تدرج (العرف القائم)');
    expect(
        EffectivePermissions(legacy).allowsAction('invoices', kInvoicesDeleteKey),
        isTrue,
        reason: 'الحذف كذلك — بلا تدرج');
    // الوحدة مع فعلين = الفعلان حصراً.
    const refined = RolePermissions(
        'parties,invoices,invoices.create,invoices.edit');
    final eff = EffectivePermissions(refined);
    expect(eff.allowsAction('invoices', kInvoicesCreateKey), isTrue);
    expect(eff.allowsAction('invoices', kInvoicesEditKey), isTrue);
    expect(eff.allowsAction('invoices', kInvoicesDeleteKey), isFalse,
        reason: 'الحذف خارج مفاتيحه المدرجة');
    expect(eff.allowsAction('invoices', kInvoicesPostKey), isFalse,
        reason: 'الترحيل كذلك');
    // النجمة كل شيء (ومفاتيح الأفعال كلها معها).
    const star = RolePermissions.all();
    for (final k in allActionKeys) {
      expect(EffectivePermissions(star).allowsAction('invoices', k), isTrue,
          reason: 'النجمة تفعل كل شيء');
      break;
    }
    // وحدة لا يملكها الدور: فعله ساقط حتّى لو ذكر مفتاحه (لا يتيمة).
    const plainItems = RolePermissions('items');
    expect(EffectivePermissions(plainItems).allowsAction('items', kItemsCreateKey),
        isTrue,
        reason: 'حامل الأصناف بلا تدرج — الإنشاء له (العرف القائم)');
    const refinedItems = RolePermissions('items,items.edit');
    expect(
        EffectivePermissions(refinedItems)
            .allowsAction('items', kItemsCreateKey),
        isFalse,
        reason: 'المدرج حصراً — الإنشاء خارج مدرجته');
    const orphanVoucher = RolePermissions('items,vouchers.post');
    expect(
        EffectivePermissions(orphanVoucher)
            .allowsAction('vouchers', kVouchersPostKey),
        isFalse,
        reason: 'مفتاح فعل بلا وحدته خامل — لا يمنح شيئاً');
  });

  test('ج-2/الصياغة: مفاتيح الأفعال تلحق بوحدتها — واليتيم يسقط — '
      'والنجمة تسقطها معها', () {
    expect(
        RolePermissions.format(['invoices'],
            subs: {kInvoicesCreateKey, kInvoicesEditKey}),
        equals('invoices,invoices.create,invoices.edit'),
        reason: 'المفتاحان يلحقان وحدتهما');
    expect(
        RolePermissions.format(['items'],
            subs: {kInvoicesCreateKey, kVouchersPostKey}),
        equals('items'),
        reason: 'مفاتيح أفعال وحدات غير مختارة تسقط (لا يتيمة)');
    expect(
        RolePermissions.format(
            ['items', 'vouchers'],
            subs: {kItemsCreateKey, kVouchersPostKey, kDataExportKey}),
        equals('items,vouchers,$kDataExportKey,items.create,vouchers.post'),
        reason: 'وحدات فبوابات فأفعال — الترتيب الحاكم');
    expect(
        RolePermissions.format(moduleKeys, subs: {kInvoicesCreateKey}),
        equals(allModulesToken),
        reason: 'كل الوحدات = النجمة تسقط ما دونها');
  });

  test('ج-2/الصلاحية الفعّالة (§9): دور + منح − منع — والمنع أقوى '
      'عند التعارض (قراره س6)', () {
    const role = RolePermissions('parties,invoices,vouchers');
    // مثل دوره: الحالة الافتراضية يتبع الدور أياً كان.
    final inherit = EffectivePermissions(role);
    expect(inherit.allows('reports'), isFalse);
    expect(inherit.allows('parties'), isTrue);
    expect(inherit.allowsSub(kPartyStatementKey), isFalse);
    // منح: تظهر وحدات وبوابات لم تكن لدوره.
    final granted = EffectivePermissions(role,
        granted: {'reports', kFinancialReportsKey});
    expect(granted.allows('reports'), isTrue,
        reason: 'بائع منح تقرير المخزون فوق دوره (مثال الكتالوق)');
    expect(granted.allowsSub(kFinancialReportsKey), isTrue);
    // منع: تختفي وحدة موجودة بدوره.
    final denied = EffectivePermissions(role, denied: {'vouchers'});
    expect(denied.allows('vouchers'), isFalse,
        reason: 'محاسب موسمي منع سنداته فوق دوره (مثال الكتالوق)');
    expect(denied.allows('invoices'), isTrue);
    // المنع أقوى من المنح عند التعارض (الجمع ثم الطرح).
    final both = EffectivePermissions(role,
        granted: {'vouchers', 'reports'}, denied: {'vouchers'});
    expect(both.allows('vouchers'), isFalse,
        reason: 'منع + منح للبند ذاته = المنع');
    expect(both.allows('reports'), isTrue);
    // بوابة كذلك: منحها مع منع وحدتها خامل (حارسان معاً).
    final gateBoth = EffectivePermissions(role,
        granted: {kApproveHeldReceiptsKey}, denied: {'vouchers'});
    expect(gateBoth.allowsSub(kApproveHeldReceiptsKey), isTrue);
    expect(gateBoth.allows('vouchers'), isFalse,
        reason: 'البوابة ممنوحة والوحدة ممنوعة — الوحدة أصلها');
  });

  test('ج-2/أفعال الاستثناءات: المنح يضيف والمنع ينزع — ومنح الوحدة '
      'أفعالها كلها — ومنع الفعل ينزعه من الكامل', () {
    const role = RolePermissions('invoices,vouchers');
    // منع فعل واحد من كامل الأفعال.
    final noPost = EffectivePermissions(role, denied: {kInvoicesPostKey});
    expect(noPost.allowsAction('invoices', kInvoicesPostKey), isFalse,
        reason: 'منع الترحيل وحده');
    expect(noPost.allowsAction('invoices', kInvoicesCreateKey), isTrue,
        reason: 'والبقية كما كانت');
    expect(noPost.allowsAction('vouchers', kVouchersPostKey), isTrue);
    // منح فعل لدور مفصّل.
    const refined = RolePermissions(
        'invoices,invoices.create,invoices.edit');
    final widened = EffectivePermissions(refined,
        granted: {kInvoicesDeleteKey});
    expect(widened.allowsAction('invoices', kInvoicesDeleteKey), isTrue,
        reason: 'المنح يضيف فوق المدرج');
    expect(widened.allowsAction('invoices', kInvoicesPostKey), isFalse,
        reason: 'وما لم يُمنح أو يدرج يبقى خارجاً');
    // منح فعل لدور كامل لا يغير شيئاً (الكامل فوق الجمع).
    final stillAll = EffectivePermissions(role,
        granted: {kInvoicesDeleteKey});
    expect(stillAll.allowsAction('invoices', kInvoicesPostKey), isTrue);
    // منع وحدة كاملة مع منح فعل منها: المنع أقوى.
    final deniedUnit = EffectivePermissions(role,
        granted: {kInvoicesCreateKey}, denied: {'invoices'});
    expect(deniedUnit.allows('invoices'), isFalse);
    expect(deniedUnit.allowsAction('invoices', kInvoicesCreateKey), isFalse,
        reason: 'لا فعل بلا وحدة — والمنع أقوى من المنح');
    // منح وحدة لدور لا يملكها: تظهر بأفعالها كلها.
    const bare = RolePermissions('items');
    final lifted = EffectivePermissions(bare, granted: {'vouchers'});
    expect(lifted.allows('vouchers'), isTrue);
    expect(lifted.allowsAction('vouchers', kVouchersCreateKey), isTrue,
        reason: 'منح الوحدة = أفعالها كلها');
    // منع فعل مع منح الوحدة: المنع ينزع من الكامل.
    final carve = EffectivePermissions(bare,
        granted: {'vouchers'}, denied: {kVouchersDeleteKey});
    expect(carve.allowsAction('vouchers', kVouchersDeleteKey), isFalse,
        reason: 'المنع ينزع من كامل الممنوح');
    expect(carve.allowsAction('vouchers', kVouchersCreateKey), isTrue);
  });

  test('ج-2/الاستثناءات المهيكلة الثلاثة: فعل ناقص DQ-1130 وتعديل '
      'الذات DQ-1131 وتقييد النجمة DQ-1132 (س369: مسودات لا ألسن)',
      () {
    final missing = MissingActionException('invoices', kInvoicesDeleteKey);
    expect(missing.actionKey, kInvoicesDeleteKey);
    expect(missing.moduleKey, 'invoices');
    expect(dqCodeForDomainError(missing), 'DQ-1130');
    final self = SelfEditException('self-login');
    expect(self.targetLogin, 'self-login');
    expect(dqCodeForDomainError(self), 'DQ-1131');
    final star = StarDenyException('owner-login');
    expect(star.targetLogin, 'owner-login');
    expect(dqCodeForDomainError(star), 'DQ-1132');
    // والرموز الثلاثة قائمة بفهرس المجال الحاكم.
    for (final code in const ['DQ-1130', 'DQ-1131', 'DQ-1132']) {
      expect(diqqahErrorCodes.map((e) => e.code), contains(code));
    }
  });
}
