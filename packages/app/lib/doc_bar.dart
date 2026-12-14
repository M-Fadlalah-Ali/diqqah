import 'package:flutter/material.dart';

import 'l10n/app_strings.dart';

/// د3 (طابور ما بعد الهوية — توصيف المالك 2026-12-10): الشريط العلوي
/// الموحد لشاشات التحرير والتفصيل — «رجوع + النوع + الرقم حين يوجد»
/// عنواناً (الرجوع تلقائيّ الشريط)، وأيقونات الطرف الآخر حيث فعل حقيقي
/// حصراً: الطباعة والمشاركة (وإعدادات الشاشة حيث قام فعلها الحقيقي —
/// لا شاشة تحرير أو تفصيل بها فعل إعدادات اليوم فأيقونتها لا تُرسم —
/// عرف الزر الميت: أيقونة بلا فعل خلفها لا تُرسم أصلاً).
///
/// [label] تسمية المستند مركّبة عند الشاشة بصيغة عائلتها القائمة —
/// invoiceDisplayLabel وorderDisplayLabel وquotationDisplayLabel — فهي
/// النوع والرقم معاً حيث يوجد رقم، والنوع بنادِه للنماذج قبل ترقيمها
/// («فاتورة بيع — جديد» بنمط نادِ العائلات الموحد).
///
/// [busy] يوقف الأيقونتين عنده — فالطباعة والمشاركة تعملان على
/// المستند الحي فلا تُطلقان مرتين.
///
/// س326 (مسار التجربة الموحد): [embedded] للشريط المضمّن بلوحة الشل
/// المزدوج — فالرجوع التلقائيّ الذي يرسمه الشريط للشاشة الكاملة يجد
/// داخل اللوحة المستكشفَ الأعلى فيرسم سهم رجوع يخرج من السجل كله
/// مكرراً رجوع السجل القائم — فاللوحة المضمّنة بلا رجوع حصراً (الشل
/// يملك التنقل: القائمة بجوار اللوحة أبداً لا تختفي)، والشاشة الكاملة
/// على الضيّق برجوعها القائم حرفاً (الجوال لا يُمس).
AppBar diqqahDocTopBar({
  Key? key,
  required String label,
  VoidCallback? onPrint,
  VoidCallback? onShare,
  bool busy = false,
  bool embedded = false,
}) {
  final actions = <Widget>[
    if (onPrint != null)
      IconButton(
        tooltip: S.printOrPdf,
        icon: const Icon(Icons.print_outlined),
        onPressed: busy ? null : onPrint,
      ),
    if (onShare != null)
      IconButton(
        tooltip: S.shareAction,
        icon: const Icon(Icons.ios_share),
        onPressed: busy ? null : onShare,
      ),
  ];
  return AppBar(
    key: key,
    title: Text(label),
    // س326: اللوحة المضمّنة بلا رجوع — والشاشة الكاملة برجوعها القائم.
    automaticallyImplyLeading: !embedded,
    actions: actions.isEmpty ? null : actions,
  );
}
