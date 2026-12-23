/// س384 (الدفعة الآلية للصلاحيات 1/4 — HM-2): حرس فتح الوحدات من
/// المسارات الجانبية. المبدأ: الصلاحية تُفرض عند الوصول لا عند بلاطة
/// الرئيسية وحدها — فكل فتح شاشة وحدة من مسار غير شبكتها (المتابعات،
/// التقارير، الإعدادات...) يمر من هنا.
///
/// عرف الجلسة الخالية (س332/س366): بلا جلسة صريحة تمر الشاشات كما
/// كانت — الجهاز الواحد بلا مستخدمين لا أبواب له. ومن يملك الوحدة
/// يمر بلا جديد، ومن لا يملكها يُمنع برسالة تسمّي وحدته (إظهار
/// الواقع F-016 — رسالة لا صمت) ولا يُفتح شيء أصلاً.
library;

import 'package:flutter/material.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'l10n/app_strings.dart';
import 'roles_screen.dart' show moduleLabelOf;

/// فتح شاشة وحدة ببوابة وحدتها — يُستعمل بكل فتح جانبي (HM-2):
/// يقرأ صلاحية الجلسة الحية لحظة الفتح فلا اعتماد على لقطة قديمة،
/// والقراءة الفاشلة تُعامل بلا جلسة (تمر) بعرف السقوط الآمن القائم
/// — لا اختراع صلاحية ولا حجب جهاز بلا مستخدمين.
Future<void> pushGatedModuleScreen(
  BuildContext context, {
  required DiqqahDatabase db,
  required String moduleKey,
  required WidgetBuilder builder,
}) async {
  final perms = await db.sessionPermissions();
  if (!context.mounted) return;
  if (perms != null && !perms.allows(moduleKey)) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(S.moduleGateDenied(moduleLabelOf(moduleKey))),
    ));
    return;
  }
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: builder));
}

/// فتح شاشة المدير حصراً (D-208/س140: استيراد البيانات للمدير في v1)
/// — من لا يملك النجمة (كامل الوحدات) يُمنع برسالة المدير حصراً
/// (IP-5) ولا يُفتح شيء، والجلسة الخالية تمر بعرفها القائم.
Future<void> pushManagerOnlyScreen(
  BuildContext context, {
  required DiqqahDatabase db,
  required WidgetBuilder builder,
}) async {
  final perms = await db.sessionPermissions();
  if (!context.mounted) return;
  if (perms != null && !perms.isAll) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(S.importManagerOnly)),
    );
    return;
  }
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: builder));
}
