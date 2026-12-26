/// جلسة صاحب الشاشة (س101) — قراءة موحدة لمن في الدخول ودوره وصلاحياته،
/// كانت الرئيسية وحدها تقرؤها (home_screen) وبوابات «المندوب يعلق»
/// أحتاجها في نموذج الفاتورة والأرشيف والتفاصيل معاً فصار المنبع واحداً
/// (وحدة المنبع بتقاسمه لا بمضاعفته — عرف القائمة البيضاء D-171).
///
/// قرارات البوابات من المجال النقي حصراً (permissions.dart):
/// - `canPostOthersInvoices`: بوابة «ترحيل مسودات الآخرين» (س164) —
///   صاحب وحدة الفواتير المُنَح المفتاح الفرعي (النجمة تشمله) —
///   ومسودة صاحب اليد تُرحَّل بيده من التفاصيل بلا بوابة (فصل الأيدي).
///
/// السقوط الآمن بعرف الرئيسية (F-080): غياب المستخدم أو فشل القراءة
/// يعود null فلا بوابة تنطبق — والشاشات تعامله بلا دور (الوصول إلى
/// الشاشات أصلاً خلف بوابة F-014 والتهيئة فلا null عادي).
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// من في الدخول الآن — مستخدم ودور وصلاحيات وبوابة ترحيل الآخرين.
class SessionInfo {
  final AppUser user;
  final Role role;
  final RolePermissions permissions;

  const SessionInfo({
    required this.user,
    required this.role,
    required this.permissions,
  });

  /// بوابة «ترحيل مسودات الآخرين» على الفواتير (س164) — صاحب وحدة
  /// الفواتير المُنَح المفتاح الفرعي، والنجمة تشمله، والبائعُ (وباقي
  /// الأدوار) يُمنحها من شاشة الصلاحيات بلا حجبٍ بالاسم بعد إلغاء
  /// التعليق. (كانت canApproveHeldInvoices بوابة اعتماد المعلق
  /// س101 حتى إلغاء التعليق — بلا مساس بالسندات س104).
  bool get canPostOthersInvoices =>
      roleCanPostOthersInvoices(permissions);

  /// أدوار تعلق تحصيلاتها للاعتماد — حامل بوابة التعليق (س104:
  /// القبض المعلق بحساب الطريق — ون-28 بوابة مفتاح لا اسم).
  bool get holdsReceiptsForApproval =>
      roleHoldsReceiptsForApproval(permissions);

  /// أدوار تعتمد التحصيلات المعلقة وتسلمها للصندوق — صاحب وحدة
  /// السندات المُنَح بوابة الاعتماد (س104 — ون-28 بالمفتاح لا الاسم).
  bool get canApproveHeldReceipts =>
      roleCanApproveHeldReceipts(permissions);

  /// س386 (الدفعة الآلية للصلاحيات 3/4 — IS-7): هل يرى هذا الدور
  /// أسرار التكلفة والربح (كشف السحب بمحرر فاتورة البيع)؟ حارسان
  /// معاً بنمط القوائم المالية: وحدة التقارير والبوابة المُنَحة
  /// (النجمة تشملهما معاً) — فالبائع والمندوب لا يريان تكلفة
  /// المشتريات وهامشها، والمدير والمحاسب يريانها كما كانا.
  bool get canSeeFinancialReports =>
      roleCanSeeFinancialReports(permissions);

  /// س408 (ج-1 — كتالوق §6/س3): هل دور الجلسة للقراءة فقط؟ —
  /// للواجهة تخفي أزرار الإنشاء لأصحابه (المحرك يرفض الكتابة من
  /// تلقاء نفسه — الآلية المزدوجة).
  bool get isReadOnly => role.isReadOnly;

  /// س409 (ج-2 — تدرج الإجراء س1): هل يمتلك فعل الوحدة فعلاً؟ —
  /// الصيغة الفعّالة (ابن الدور الشرعي) تحسبه بمدرجه واستثناءاته،
  /// ودور بلا استثناءات وحدته = أفعالها كلها (العرف القائم).
  bool allowsAction(String moduleKey, String actionKey) {
    final p = permissions;
    return p is EffectivePermissions
        ? p.allowsAction(moduleKey, actionKey)
        : p.allows(moduleKey);
  }
}

/// قراءة الجلسة من القاعدة — null عند غياب المستخدم أو فشل القراءة
/// (سقوط آمن بعرف home_screen: الفشل لا يُسقط الشاشة ولا يخترع دوراً).
Future<SessionInfo?> loadSession(DiqqahDatabase db) async {
  try {
    // س386/SS-1: الجلسة المخزنة حصراً — لا ارتداد أول مستخدم نشط
    // (ارتداد العرض F-080 باقٍ للرئيسية وحدها — عرف س332 هنا).
    final user = await db.sessionUser();
    if (user == null) return null;
    final role = await db.roleOf(user);
    if (role == null) return null;
    // س409 (ج-2): الصلاحية الفعّالة فوق الدور — الدور + المنح − المنع
    // (قراءة جدول الاستثناءات لحظة الجلسة — الكتالوق §9).
    final effective = await db.sessionEffectivePermissions();
    return SessionInfo(
      user: user,
      role: role,
      permissions: effective ?? RolePermissions(role.permissions),
    );
  } catch (_) {
    return null;
  }
}
