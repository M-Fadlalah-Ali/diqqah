/// مركز النسخ الاحتياطي (تكليف 2026-11-13) — منسّق الواجهة الوحيد
/// لمحرك GFS: مجدول الدورات ولحاق أول التشغيل (ق-ن6)، تخطي الساعية
/// ببطارية أندرويد <20% (ق-ن2)، سقف الحصة بالبايتات مع تقليم أقدم
/// الدورات التلقائية (ق-ن3)، الإشعارات داخل التطبيق حصراً (ق-ن8)
/// بشارات الواجهة لا إشعارات نظام ولا خدمة خلفية.
///
/// وضعه المعماري (ث-10): يبدأ من بوابة الافتتاح بعد فتح القاعدة
/// ويحيا فوق أي بوابة دخول لاحقة — فالنسخ التلقائي «نظامي يعمل بغض
/// النظر عن المستخدم المسجل» (§7) لا يهبط تحت بوابة أبداً.
library;

import 'dart:async';
import 'dart:io';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:flutter/foundation.dart';

import 'db_key_vault.dart';
import 'auto_backup_prefs.dart';
import 'device_status.dart';
import 'item_images.dart';
import 'l10n/app_strings.dart';

/// شارة سلامة النسخ المعروضة — قابلة للرصد من الرئيسية والإعدادات.
class BackupHealth {
  final DateTime? lastAnyUtc;
  final bool noBackupFor30Days;
  final bool attachmentsStale;

  /// ن-44 (س-أ3 — كلمة المالك «التحذير الدائم» 2026-12-18): خزنة الجهاز
  /// غير مقروءة فنسخ الجاري تُكتب بانخفاض موثق إلى مفتاح البرنامج
  /// (جيل v2 — «ستارة خصوصية لا صندوق أمان» بعرف D-060) — الراية
  /// قائمة ما دام الانخفاض قائماً فتحذير الرئيسية دائم لا وميض.
  final bool vaultDowngrade;

  /// أحدث نسخة تضم المرفقات — لسان رسالة تذكير المرفقات بالواجهة
  /// الأغنى (دفعة 2): تاريخ آخر احتواء لا عبارات عامة.
  final DateTime? latestWithImagesUtc;
  final double quotaUsedFraction;
  final bool hourlySkippedQuota;
  final bool hourlySkippedBattery;
  final String? failureMessage;
  final DateTime computedAtUtc;

  const BackupHealth({
    this.lastAnyUtc,
    this.noBackupFor30Days = false,
    this.attachmentsStale = false,
    this.vaultDowngrade = false,
    this.latestWithImagesUtc,
    this.quotaUsedFraction = 0,
    this.hourlySkippedQuota = false,
    this.hourlySkippedBattery = false,
    this.failureMessage,
    required this.computedAtUtc,
  });

  bool get hasFailure => failureMessage != null;
}

/// عتبة البطارية لتخطي الساعية (تكليف §8-3) — أندرويد.
      int kHourlyBatteryFloorPercent = 20;

/// إصدار التطبيق الموحد — يُسجل بصفوف الكتالوج (appVersion) ويُعرض
/// بقسم إدارة التخزين. مصدر واحد لا نصوص متناثرة (س136) — وس205
/// صعد بالإصدار 0.262.0+62 (إصدار م06 التكيفي وبقية الرابعة من M3:
/// م07 جداول التقارير و م10 نموذج الفاتورة و م04 منتقي المردود
/// و م09 تنظيم التقارير) بنفس صيغة D-213: الترميز «0.N.0+run»
/// ببوابة patch=0 الصارمة وversionCode 62 للتثبيت المتصاعد فوق b61
/// بلا حذف — وسطر كتالوج الإصدار مرشّح التحقق البايتي ⑤ فلا انزلاق
/// علة س163. وسطر الواجهة المعروض ببادئة «v.» (كلمة المالك «أضف
/// قبل رقم الإصدار ما يوحي بأنه رقم الإصدار») بينما هذا الثابت
/// والحقن بالصيغة التقنية كما هي فحارس ⑤ سليم. والحزمة محجوزة
/// لبناء b62 بأمر المالك حصراً.
/// س207: الترميز الموحد 0.263.0+63 — دفعة تنظيف ويندوز (بنود نقاش
/// المالك المعتمد 2026-11-22: حفظ القوالب باسم بنافذة سطح المكتب،
/// وقائمة السياق الموحدة يمين/طويل بمصدر واحد، وقواعد التلميح
/// المركزية، والتنظيف النصي المعتمد) — محجوز لبناء b63 بأمر المالك
/// حصراً بنمط الدفعات (لا بناء بلا كلمته).
/// س208: الترميز الموحد 0.264.0+64 — الدفعة 2 «الاتساق» (نمط شاشة
/// القائمة الموحد على السندات والأدوار والصناديق والمستودعات بقائمة
/// تحققه الثمانية، وم06 التكيفي على الطلبات، وملف اختبار المستودعات
/// الأول بنص ملاحظة المالك المعتمدة، وقائمة سياق س207 على شاشات النمط
/// الجديدة) — محجوز لبناء b64 بأمر المالك حصراً بنمط الدفعات.
/// س209: الترميز الموحد 0.265.0+65 — الدفعة 3 (قانون عرض سطح المكتب
/// والرئيسية الست طبقات — بند 6 قواعد الصناعة بتفاصيل قرار المجلس
/// س207: سلم المسافات 4/8 وشبكة أعمدة وبطاقة لا أيقونة بحد التوسيط
/// ذاته وتباين AA حسابياً وطبقة نبض العمل من اللقطة القائمة والتذييل)
/// — محجوز لبناء b65 بأمر المالك حصراً بنمط الدفعات (لا بناء بلا
/// كلمته).
/// س211: دفعة 1 من خطة الجلسة والمستخدمين (D-216: إنشاء المستخدمين
/// بأقل امتياز وإلزام التغيير وشاشة المستخدمين) — محجوز بناء b67
/// بأمر المالك حصراً بنمط الدفعات.
/// س212: الترميز الموحد 0.268.0+68 — دفعة 2 من خطة الجلسة والمستخدمين
/// (D-215/U-005: آلة الحالتين وبوابة الجهاز ببلاطات المستخدمين
/// والراية المحفوظة بapp_meta فلا ثقب عودة بعد موت العملية) —
/// محجوز لبناء b68 بأمر المالك حصراً بنمط الدفعات.
/// س213: الترميز الموحد 0.269.0+69 حجزت لتشغيل 69 ففشل بعلّة بناء
/// ويندوز الموثقة (local_auth_windows وSTL1011) فاحتل الرقم وسالخ
/// بنمط الفجوات الموثق b45 — والترميز المنتِج بD-213:
/// الترميز الموحد 0.270.0+70 — دفعة 3 من خطة الجلسة والمستخدمين
/// (D-217 الخمول إعداد جهاز في «البيانات والأمان» بالمستويات المغلقة
/// 1/5/10/15/30 والقفل الفوري عند مغادرة التطبيق، والبيومتري للفتح
/// السريع للمعلق فقط، وFLAG_SECURE قانوناً بلا مفتاح، وتنظيم
/// الإعدادات D-218 بالخيار أ ترويسات الأقسام الخمسة) — محجوز
/// لبناء b70 بأمر المالك حصراً بنمط الدفعات.
/// س215: الترميز الموحد 0.271.0+71 — البند 7 المعماري المعتمد
/// «نواة واحدة قشرة لكل منصة» بأمر بدئه الملفظي (وثيقة العمارة
/// وحارسه البنيوي الآلي)، ومعالجة الثقل الجذري للبيانات الضخمة
/// (ترحيلة v35: ستة عشر فهرساً لطرق الوصول الحارة التي كشفها
/// اختبار القاعدة التجريبية الكبيرة س214) — محجوز لبناء b71
/// بأمر المالك حصراً بنمط الدفعات.
/// س216: الترميز الموحد 0.272.0+72 — جذر ثقل الدقائق الأولى بعزل
/// الخلفية (createInBackground للحلقة الإنتاجية، والنسخ لحاقاً بعد
/// أول إطار وحساب البايتات Isolate.run وقراءة ترويسة اللقطة 64
/// بايتة وPRAGMA synchronous=NORMAL ولسان الصدق بالانتظار)، وبند
/// الدخول اليدوي بنقض بلاطات U-005 ورسالة فشل عامة واحدة
/// (resumeSessionByLogin) — محجوز لبناء b72 بأمر المالك حصراً.
/// س218: الترميز الموحد 0.273.0+73 — إصلاح علة إرسال العزل الخلفي
/// المالِفية «object is unsendable - _AsyncCompleter» بأول فتح قاعدة
/// مشفرة: البناء كله ببنّاءتين علوية وإغلاق التشفير بنطاق علوي يلتقط
/// المفتاح حصراً (عقد قابلية الإرسال وحرسه البنيوي باختبار s218) —
/// محجوز لبناء b73 بأمر المالك حصراً.
/// س219: الترميز الموحد 0.274.0+74 — النواة الحسابية للتجزئة والتحقق
/// بعزل الخلفية وموازنة التوقيت بالرفض الثلاثة (عقد س219 بمدار
/// قابلية الإرسال س218) ومؤشر الجريان بالبوابة — محجوز لبناء b74
/// بأمر المالك حصراً.
/// س221: الترميز الموحد 0.275.0+75 — التنفيذ الأصلي للتجزئة (قناة
/// المنصة بالتحقق الذاتي والبديل الخالص بعزل الخلفية — المؤجل س219
/// منفَّذ) واتساق نبض العمل وعزل النوع بجهة الأرشيف وحد العرض
/// المتدرج — محجوز لبناء b75 بأمر المالك حصراً.
/// س223: الترميز الموحد 0.276.0+76 — المتبقي من د5 منفَّذاً: الحد
/// المتدرج الموحد على تبويبات السندات الثلاثة وأرشيف الطلبات
/// ومعاينات مستندات المخزون وأسطر كشف الحساب (نمط list_display.dart
/// بعقد س221 — الحد بناء واجهة حصراً) — محجوز لبناء b76 بأمر المالك
/// حصراً.
/// س225: الترميز الموحد 0.277.0+77 — الدفعة الأولى للحيوية بأمر
/// المالك (خ1 نبض العمل بألوان الأزقة وخ2 هوية الوحدات الثلاث وخ7
/// طبقات الليل وخ6 الحالات الفارغة الحية) والزيبرا المحايد على
/// جداول الشاشة بإجمالياتها المزدوجة والتحديد المتعدد الجماعي
/// بمسار البحث السريع — محجوز لبناء b77 بأمر المالك حصراً.
/// س227: الترميز الموحد 0.278.0+78 — المرحلة صفر من خارطة طريق
/// التقرير الاستشاري: الأمن والحضور (تدوير الخاتم وبوابة الأسرار
/// وقفل الدخول المتدرج وبوابة القوائم المالية ولقطة v2 وallowBackup
/// واللينت والأيقونة والثلاثي الجذري وقرارات الوحدات) — محجوز لبناء
/// b78 بأمر المالك حصراً.
/// س229: الترميز الموحد 0.279.0+79 — المرحلة الأولى دفعتها الثانية:
/// د11 الجزء الأول (مفاتيح النسخ إلى الخزنة بجيل v4 ورمز استرداد
/// مطبوع مرة واحدة) وتوحيد الانطلاقة بالعمل الفني الجديد — محجوز
/// لبناء b79 بأمر المالك حصراً.
/// س230: الترميم الموحد 0.280.0+80 — د11 الجزء الثاني (مفاتيح
/// السجلات إلى الخزنة: جذر لكل جهاز يسافر بالنسخة وإعادة ختم عند
/// الاستعادة والقارئ الموحد للأجيال الستة) — محجوز لبناء b80 بأمر
/// المالك حصراً.
/// س232: الترميم الموحد 0.284.0+84 — د12 استخراج النصوص (فهرس l10n
/// للشاشات الثلاث الكبرى وحارس CI) — والأرقام 0.281–0.283 تجاوزت
/// عمداً لإعادة اصطفاح minor مع عداد التشغيل (b84 = 0.284 =
/// versionCode 2084 — درس س231) — محجوز لبناء b84 بأمر المالك حصراً.
/// س233: الترميم الموحد 0.285.0+85 — المرحلة أ من خارطة الطريق
/// الخماسية بجولات المالك الثلاث (D-229): الأقسام الستة للإعدادات
/// بشطر الملف (D-230)، وخيارا أسماء الأشهر وأول الأسبوع بوفد ترجمة
/// حاكم على منتقي التاريخ وسطر تاريخ المطبوعات الطويل (D-231)، وبطاقة
/// النسخ الآلي بمفتاحها الرئيسي وخاناتها السبع ومرشحة المركز (D-232)،
/// وشاشة البدء المتحركة بحدّها الأدنى نصف ثانية ومؤشرا الحالة الصغيران
/// بالرئيسية (D-233) — محجوز لبناء b85 بأمر الخطة (versionCode 2085).
/// س238: الترميم الموحد 0.290.0+90 — المرحلة د-1 (D-241) «اللغتان:
/// البنية والمبدّل»: وكيل S زمن التشغيل بين فهرسَي بيانات (عربي
/// وإنجليزي متطابقَي الأعضاء) والإنكليزية الكاملة ولغة لكل مستخدم
/// مع احتياط الجهاز ومبدّلان بالإعدادات وبوابة الدخول واتجاه تلقائي
/// بالمحلية (والمطبوعات تبعُع) وحارس تكافؤ بCI وبوابة الجهاز رابعة
/// قائمة الصفر — محجوز لبناء b90 بأمر المالك (versionCode 2090).
/// س239: الترميم الموحد 0.291.0+91 — المرحلة د-2 (D-242) «المسح
/// الشامل حتى صفر نص مضمن والتقويم باللغة»: التقويم بلغة العرض (أسماء
/// الأشهر وأول الأسبوع يُحسمان باللغة الفعالة قبل خيارَي المستخدم
/// العربيين) والمسح الشامل لما تبقى من النصوص المضمنة ببقية الشاشات
/// — محجوز لبناء b91 بأمر المالك (versionCode 2091).
/// س240: الترميم الموحد 0.292.0+92 — البوابة الموحدة والقفل المطلق
/// (D-243/D-244/D-245) بعد نقاش العرض الأول ونواته docs/18 وقراراته
/// D-243..D-247 — محجوز لبناء b92 فصار فعلياً b94 (versionCode 2094)
/// بتجاوزين خارجيين موثقين (92 علّق على تنزيلات Gradle و93 ردّه
/// Maven Central بـ429 — عرف س231).
/// س241: الترميم الموحد 0.295.0+95 — السماح بلقطة الشاشة (D-248)
/// وحسم د10 البنوك منفّذةً منذ س236 (D-249) وورقة النقاش الأولى
/// (D-250) — بتجاوز موثق لـ0.293/0.294 (استُهلكا بجولات بناء 0.292
/// الخارجية بعرف س231) — محجوز لبناء b95 بأمر المالك (versionCode 2095).
/// س245 (ملاحظات المالك على b97 — 2026-12-02): دفعة تجربة المالك —
/// إخفاء اسم النوع عن سطر البطاقة الأول ليظهر التاريخ (D-260)
/// و«اليوم» الافتراض بسجلّي الفواتير والطلبات بشريط مدى للطلبات
/// (D-261) وعملة الحركة بجوار أسعار الطلبات وإجمالي سطر الفاتورة
/// (D-262) — محجوز لبناء b98 بأمر المالك (versionCode 2098).
/// س306: الترميم الموحد 0.311.0+111 — الموجة السادسة كاملةً بدفعاتها
/// الست (مفاتيح البحث والتصدير بثلاثته وأسطح التقارير والكلفة المشتقة
/// والضريبة بحسابها الرئيسي الواحد والشرائح السعرية) — محجوز لبناء
/// b111 بأمر المالك المسبق بكلمته (versionCode 2111).
/// س314: الترميم الموحد 0.312.0+112 — طابور ما بعد الهوية بأمره
/// «وابن 0.312 بعدها مباشرة»: الميثاق والخطان مع المحرك والشروح
/// زالت والشريط الموحد والبذور والتقريب والأكورديون (د1..د5 —
/// س307..س313) — محجوز لبناء b112 بأمره الصريح (versionCode 2112
/// بعرف س231).
/// س319: الترميم الموحد 0.313.0+113 — ذيل طابور ما بعد الهوية بأمره
/// «تابع التنفيذ إلى دفعة الإصدار»: المشاركة الثنائية والتقسيم
/// المتدرج والفراغ الحي (س315/د6) وحماية الفقدان لكل نماذج التحرير
/// الباقية (س316/د7) والشريط العلوي وورقة الفلاتر للأرشيفات الثانوية
/// (س318/د8) — محجوز لبناء b113 بأمره ذاته (versionCode 2113
/// بعرف س231).
/// س335: الترميم الموحد 0.314.0+114 — حصاد ما بعد 0.313 كاملاً
/// بأمره «بعد الانتهاء ابن النسخة 0.314»: تصحيحات المراجعة الموحدة
/// v2.00 بموجاتها الست (س321..س325) وشل العمودين لكل السجلات الكبرى
/// بمسار التجربة الموحد (س326..س330) وكشفا الصندوق والمستودع
/// بلوحتي الشل (س331) وموجة م7 قبل المزامنة كاملة: الإنفاذ المحركي
/// وبوابتا التحصيل المعلق (س332) وحزمة المزامنة الثمانية (س333)
/// وحلقة الانضمام الموصولة بسجل أجهزة مقفل الفشل (س334) — محجوز
/// لبناء b115 بأمره ذاته (versionCode 2115 بعرف س231 وس336: أول
/// إطلاق b114 استُهلك بحارس التحقق البايتي المسار القديم —
/// اصطفاح اللاحقة مع العداد بتجاوز موثق كسبقه س240/س241).
/// س338: خلل المالك الأول على .314 — لوحة تفاصيل السندات بتبويبها
/// النشط (لكل عائلة اختيارها وبديل الفراغ بلسان عائلته).
/// س339: الذمم وأعمارها بلوحتي الشل — تتمة مسار التجربة الموحد
/// (الأرصدة كشف مختارها مضمّناً والأعمار أعمار ذمته بفواتيرها
/// المفتوحة من صف التقرير حصراً) — س340: الترميم الموحد 0.315.0+116
/// بأمره «لننه خطوة الذمم وأعمارها وبناء النسخة والتوثيق والرفع
/// والمزامنة ثم ننتقل للتقريرين» — محجوز لبناء b116 بأمره ذاته
/// (versionCode 2116 بعرف س231 — يتحقق رقمُه من التشغيل الفعلي).
/// س347: م8 كاملة بدمج دفعتَيها الأخيرتين بأمره «ادمج معها م8-4 إن
/// أمكن» — بنود الاستيراد العشرة (ن-87) ومصدر الأساسية (ن-40)
/// والفاصلة العربية والمنقوطة اللاتينية (ن-68) وقيمة الإدخال
/// السالبة (ن-51) وفحص الاستحقاق بكل الطبقات (ن-54) وسقوف أسطر
/// المستند (ن-70) وتبنّي آخر سعر مطفأ مصلحاً (ن-69/D-287) — س349:
/// الترميم الموحد 0.316.0+117 لأمره «لا تنس المزامنة والدفع
/// والتوثيق والبناء» — محجوز لبناء b117 بأمره ذاته (versionCode
/// 2117 بعرف س231 — يتحقق رقمُه من التشغيل الفعلي).
/// س351: بقايا م8 — «الحد الأدنى» كمّيةً + قائمة وحدة ببطاقة
/// الصنف وقالب الأصناف v3 بعموده الثامن — س352/س353: م9
/// «المستندات والأوامر والقيود» بستتها (ن-73 ون-74 ون-76 ون-77
/// ون-79 ون-63) — س354/س355: م10 «الرسائل والعملات والتصدير»
/// بخمستها (ن-78 ون-58 ون-91 وCU-3 وR-3) — س356: الترميم الموحد
/// 0.317.0+118 لأمره «تابع إلى تنفيذ النقطتين» — محجوز لبناء
/// b118 بأمره ذاته (versionCode 2118 بعرف س231 — يتحقق رقمُه من
/// التشغيل الفعلي).
/// س358: ن-75 «عكس تحويل/تجميع مرحَّل + إغلاق جزئي لأمر نُفِّظ
/// بعضه» (عكس التحويل بمستند معاكس بحراس المحرك وحدث «reversed»
/// بسجل الأحداث — وعكس التجميع بالمرآة النسبية روح D-199 —
/// والإغلاق الجزئي بحدث موثق closed_partial) — س359: دفعة
/// التنظيف المنخفضة بأربعتها (ن-59 فك الصور بمعزل خلفي وIM-2 سقف
/// المصغّر محروساً ون-61 أرضية النسخ بعين السلامة ون-62 رجوع
/// الساعة استحقاقٌ) — س360: الترميم الموحد 0.318.0+119 بعهده
/// الدائم «لا تنس التوثيق والمزامنة والدفع والبناء» (بناه b119 —
/// versionCode 2119 بعرف س231) — س362: الجولة الموحدة (سقف الصور
/// 10 ميغا وعلاج الأسعار الجماعية بشطرَيه ون-44 التحذير الدائم
/// ون-57 رموز العروض DQ-0901..0904) — س363: ن-15/ن-43 جيل القفل
/// v7 (600,000 تكرار اشتقاق بالترويسة — OWASP) بجولته المستقلة
/// وتصويبها — س364: الترميم الموحد 0.319.0+120 بأمره «قم بالدفع
/// والتوثيق والبناء» — محجوز لبناء b120 (versionCode 2120 بعرف
/// س231 — يتحقق رقمُه من التشغيل الفعلي).
/// س366..س368: الموجة المجمّعة دفعة الأمن الثلاث نقاط (ربط بطاقات
/// التفصيل بالصلاحيات وتوسيع باب التقارير المالية وحرسب الشبكة عند
/// الكتابة) — س369: نقطة اللغة «المحرك مسودات مهيكلة والشل مفاتيح
/// ثنائية» (ألسنة العرض من المحرك إلى فهرس الشل بثلاثة مواضع
/// استهلاك: شاشة الصلاحيات وتسميات المستندات وكتالوج الأخطاء ثنائي
/// اللغة — وحارس عربية المحرك بخط أساس مجمّد 1,870 نصاً فلا نمو) —
/// س370: الترقيم الموحد 0.320.0+121 بأمره «لا تنس الدفع والتوثيق
/// والمزامنة والبناء بعد انتهاء جولة اللغة» — محجوز لبناء b121
/// (versionCode 2121 بعرف س231 — يتحقق رقمُه من التشغيل الفعلي).
/// س372..س375: الموجة المجمّعة دفعة الصقل الأربع نقاط (سباق إغلاق
/// الورقة واستعلام الثِّقال والرسائل الودية بالرمز والسجل وتجديد
/// القراءة عند العودة) — س376: الترقيم الموحد 0.321.0+122 بأمره
/// «ابن النسخة الجديدة» — محجوز لبناء b122 (versionCode 2122
/// بعرف س231 — يتحقق رقمُه من التشغيل الفعلي).
/// س384..س387: الدفعة الآلية للصلاحيات كاملة ببنودها الستة عشر —
/// الأبواب الخلفية (حرس فتح الوحدات والمتابعات ببواباتها
/// والاستيراد بيد المدير) والأدوار والنسخ (كامل الصلاحيات بيد
/// كاملة وأفعال النسخ وتصديرها خلف بوابة المدير ومسار الاستعادة
/// الموحد) والإعدادات والسندات والفواتير (سياسات المنشأة بيد
/// المدير وقراءة الجلسة بالمخزن واعتماد التحصيل بهوية صاحبه
/// وشاشتا المستخدمين والأدوار وكشف التكلفة خلف البوابة) وبوابة
/// التقارير المالية (قسم الدفاتر والمطابقة كله خلفها وكشف الحساب
/// يحرس نفسه والفترات ببوابة وحدتها) واختبارات المنصة (الخمول
/// بساعة الحائط والعجلة والحومة وشاهد الخلفية) — س388: الترقيم
/// الموحد 0.322.0+123 بأمره «بعد اكتمال الستة عشر ببرهانها:
/// الترقيم 0.322.0+123 ثم بناء b123 والتحقق البايتي والتسليم» —
/// محجوز لبناء b123 (versionCode 2123 بعرف س231 — يتحقق رقمُه
/// من التشغيل الفعلي).
/// س396..س399: الموجة أ كاملة بأربعها — الشاشة الرئيسية بأقسامها
/// الخمسة بتوزيع بلا فقدان وسقوط صندوق الوصول السريع بهجرة لاصقاته
/// إلى المفضلة (أ-1) والمفضلة بست بلاطات منسوخة بالحد الستة
/// والإزالة المطوّلة والدمج شاشة واحدة بقسمين (أ-2 ودفعة الدمج)
/// وسحب الوحدات والمزامنة ودمج بلاطتي المستخدمين والصلاحيات
/// (أ-3 المعدَّلة والدمج) وتوحيد اللون بعائلاته الثلاث أساساً
/// والثاني للتثبيت حصراً (أ-4) — س400: ب-1 أول الموجة ب — البلاطات
/// السبع من قاعدة «الطرف أو الحساب المباشر» القائمة لا مرشحات
/// محركية: المقبوضات والمدفوعات والمصاريف نوافذ إدخال على شاشة
/// السندات بنطاقاتها بأزرارها المعتمدة والتحويلات والتسويات
/// شاشتان مستقلتان بعد سحب تبويبيهما من الجامع وقيد اليومية شاشة
/// إدخال جديدة على محركه الكامل خلف صلاحية الدفتر وحفظها إنشاءٌ
/// وترحيل بضغطة واحدة و«الدفتر المحاسبي» صارت «دليل الحسابات»
/// بمواضعه الثلاثة (فالشبكة ثلاث وعشرون بلاطة والمصفوفة 2,835)
/// — الترقيم الموحد 0.323.0+124 بأمره «ابن b124» — محجوز لبناء
/// b124 (versionCode 2124 بعرف س231 — يتحقق رقمُه من التشغيل
/// الفعلي).
      String kAppVersion = '0.323.0+124';

class BackupCenter {
  /// النسخة الوحيدة بالعملية — تبدأ من بوابة الافتتاح بالإنتاج فقط
  /// (المسار المحقون للاختبارات لا يبدأ مركزاً كي تبقى الاختبارات
  /// نقية التحكم).
  static BackupCenter? instance;

  final DiqqahDatabase db;
  final String dbPath;
  GfsBackupStore? store;

  Timer? _timer;
  bool _paused = false;
  bool _running = false;

  /// سقف الحصة بالبايتات (ق-ن3) — قابل للضبط من الإعدادات (مدير).
  int quotaBytes = kDefaultBackupQuotaBytes;

  /// مزودات قابلة للحقن بالاختبار: الساعة والبطارية والقرار.
  DateTime Function() nowUtc = () => DateTime.now().toUtc();
  DateTime Function() nowLocal = () => DateTime.now();
  Future<int?> Function() battery = batteryLevel;

  /// ن-44 (س362): مخزن أسرار الخزنة المحقون (أو الافتراضي) — يُحتفظ
  /// به لفحص حي بالصحة فالتحذير الدائم يقرأ الحال لا لقطة افتتاح.
  BackupSecretsStore? _secretsStore;

  /// ن-44 (س362): مواد مفاتيح الخزنة — تُقرأ قراءةً (load لا
  /// loadOrCreate) في فحص الصحة فلا توليد بفحص.
  VaultBackupKeys? _vaultKeys;

  final ValueNotifier<BackupHealth?> health = ValueNotifier(null);

  BackupCenter._({required this.db, required this.dbPath});

  /// الفتح: يهيئ المخزن، يجري لحاق أول التشغيل (نسخة واحدة لكل دورة
  /// مستحقة — §8-1)، ثم يوقت المضرب الدوري. مزودات الساعة والبطارية
  /// حقن الاختبار (scheduleTimer كاذبة) — الإنتاج يأخذ الافتراضات.
  static Future<BackupCenter> start({
    required DiqqahDatabase db,
    required String dbPath,
    int quotaBytes = kDefaultBackupQuotaBytes,
    DateTime Function()? nowUtcProvider,
    DateTime Function()? nowLocalProvider,
    Future<int?> Function()? batteryProvider,
    bool scheduleTimer = true,
    BackupSecretsStore? secretsStore,
    ImageFileCipher? imagesCipher,
  }) async {
    final center = BackupCenter._(db: db, dbPath: dbPath);
    center.quotaBytes = quotaBytes;
    if (nowUtcProvider != null) center.nowUtc = nowUtcProvider;
    if (nowLocalProvider != null) center.nowLocal = nowLocalProvider;
    if (batteryProvider != null) center.battery = batteryProvider;
    await center._initStore(
      secretsStore: secretsStore,
      imagesCipher: imagesCipher,
    );
    await center.runCatchUp();
    await center.refreshHealth();
    if (scheduleTimer) {
      center._timer = Timer.periodic(
          const Duration(minutes: 5), (_) => center._tick());
    }
    instance = center;
    return center;
  }

  /// P1-أ/P1-ب (س149): أسرار القفل تُحل من الخزنة عند كل إنشاء وتحقق
  /// (استدعاء حي لا لقطة)، ومفتاح الصور من ضبط الافتتاح. قراءة الخزنة
  /// الفاشلة (خزنة غائبة/اختبارات بلا قناة) = بلا قفل فالجدولة تعود
  /// لجيل v2 المشفر بمفتاح البرنامج — انخفاض موثق لا صمت ببيانات،
  /// واليدوي من الإعدادات يبقى يكشف حالة الخزنة بصوتها.
  ///
  /// د11 (س229/D-225 الجزء الأول): ومواد مفاتيح الخزنة (جذر الجهاز
  /// ورمز الاسترداد) بالعرف ذاته — حاضرة تُكتب النسخ غير المقفلة
  /// بجيل v4، وفاشلة القراءة تنخفض v2 موثقة (نفس الانخفاض لا صمت
  /// جديد) — والرمز المطبوع مرة واحدة من جذر الإقلاع (main.dart).
  Future<void> _initStore({
    BackupSecretsStore? secretsStore,
    ImageFileCipher? imagesCipher,
  }) async {
    final secrets = secretsStore ?? BackupSecretsStore();
    // ن-44 (س362): الاحتفاظ بالمعرّضين لفحص الصحة الحي أدناه — فحص
    // التحذير الدائم يمر بالحقن نفسه لا بخزنة جديدة تُبعد الاختبار.
    _secretsStore = secrets;
    _vaultKeys = VaultBackupKeys();
    store = await GfsBackupStore.open(
      backupsDir: Directory('${Directory(dbPath).parent.path}'
          '${Platform.pathSeparator}backups'),
      dbDir: Directory(Directory(dbPath).parent.path),
      deviceIdFull: await db.deviceId(),
      schemaVersion: DiqqahDatabase.schemaVersionValue,
      appVersion: kAppVersion,
      loadLock: () async {
        try {
          return await secrets.loadLock();
        } catch (_) {
          return null;
        }
      },
      loadVaultKeys: () async {
        try {
          return await _vaultKeys!.loadOrCreate();
        } catch (_) {
          return null;
        }
      },
      // د11 الجزء الثاني (س230): الجذر الحي لمشفر السجلات — النسخ
      // المجدولة تُرفع إلى جيل السجل الرابع (v7 بعلمه مع قفل — ن-15/ن-43 — / v5 بلا)
      // فتسافر سجلات القاعدة معها. الفاشلة null = انخفاض موثق.
      loadLogRoot: loadLiveLogRootOrNull,
      imagesCipher: imagesCipher ?? ItemImagesStore.cipher,
    );
  }

  /// لحاق أول التشغيل: كل دورة مستحقة تُنفَّذ مرة واحدة الآن ثم تهدأ —
  /// لا نعيد كل الفائت (§8-1) مهما طال الغياب.
  /// س233 (D-232 — المرحلة أ/3): والمرشحة تحكم كل استحقاق — المفتاح
  /// الرئيسي مطفأ أو الخانة مفرغة فدورتها لا تجري (لا مفتاح لا دورة)،
  /// فالإيقاف يسري من أقرب لحاق، والتفعيل يجعل أول نسخة يومية عند
  /// الدخول إلزامية ما دامت خانتها مفعلة (عقد الخطة حرفاً).
  Future<void> runCatchUp() async {
    final due = dueAutoKinds(
      nowUtc: nowUtc(),
      nowLocal: nowLocal(),
      lastSuccess: store?.catalog.lastSuccess ?? {},
    );
    for (final kind in BackupScheduleKind.values) {
      if (due.contains(kind) && autoBackupKindAllowed(kind)) {
        await _runKind(kind);
      }
    }
  }

  Future<void> _tick() async {
    if (_paused || _running) return;
    // الساعية وحدها على المضرب — اليومية فما فوق حدودها التقويمية
    // يلتقطها لحاق الإقلاع، والمضرب يفحصها أيضاً للجلسة الطويلة العابرة
    // للمنتصف (جلسة عمل 24 ساعة بلا إقلاع جديد). س233 (D-232): والمرشحة
    // هنا كذلك — رأي الخيارات يسري من أقرب نبضة.
    final due = dueAutoKinds(
      nowUtc: nowUtc(),
      nowLocal: nowLocal(),
      lastSuccess: store?.catalog.lastSuccess ?? {},
    );
    for (final kind in BackupScheduleKind.values) {
      if (due.contains(kind) && autoBackupKindAllowed(kind)) {
        await _runKind(kind);
      }
    }
  }

  /// إيقاف المجدول أثناء العمليات الحرجية (§8-5): الاستعادة والترقية
  /// والإقفال والاستيراد الكبير — الحدثية نفسها تعمل، الدورية تنتظر.
  void pause() => _paused = true;
  void resume() {
    _paused = false;
    unawaited(refreshHealth());
  }

  Future<void> _runKind(BackupScheduleKind kind) async {
    if (_running || _paused || store == null) return;
    if (kind != BackupScheduleKind.hourly) {
      // الدورية التقويمية ببيانات فقط بلا استثناء (§1).
      await _create(kind, includeImages: false);
      return;
    }
    // الساعية: تخطي البطارية ثم تخطي 95% من الحصة (§8-3/§8-4).
    final battery = await this.battery();
    if (battery != null && battery < kHourlyBatteryFloorPercent) {
      final h = health.value;
      health.value = BackupHealth(
        lastAnyUtc: h?.lastAnyUtc,
        noBackupFor30Days: h?.noBackupFor30Days ?? false,
        attachmentsStale: h?.attachmentsStale ?? false,
        latestWithImagesUtc: h?.latestWithImagesUtc,
        quotaUsedFraction: h?.quotaUsedFraction ?? 0,
        hourlySkippedBattery: true,
        computedAtUtc: nowUtc(),
      );
      return;
    }
    final usage = await store!.usageBytes();
    if (quotaBytes > 0 &&
        usage / quotaBytes >= kBackupQuotaHourlySkipFraction) {
      await store!.trimToQuota(
          capBytes: quotaBytes, incomingBytes: 0);
      final after = await store!.usageBytes();
      if (quotaBytes > 0 && after / quotaBytes >= 0.95) {
        final h = health.value;
        health.value = BackupHealth(
          lastAnyUtc: h?.lastAnyUtc,
          noBackupFor30Days: h?.noBackupFor30Days ?? false,
          attachmentsStale: h?.attachmentsStale ?? false,
          latestWithImagesUtc: h?.latestWithImagesUtc,
          quotaUsedFraction: after / quotaBytes,
          hourlySkippedQuota: true,
          computedAtUtc: nowUtc(),
        );
        return;
      }
    }
    await _create(kind, includeImages: false);
  }

  Future<void> _create(BackupScheduleKind kind,
      {required bool includeImages}) async {
    _running = true;
    try {
      await store!.createScheduled(
        db,
        kind,
        includeImages: includeImages,
        imagesDir:
            includeImages ? Directory(imagesDirFor(dbPath)) : null,
      );
      await refreshHealth();
    } catch (e) {
      // الفشل إشعار واضح لا صمت (§8-8): شارة حمراء وسجل خطأ بالقاعدة.
      await db.logError(
          code: 'DQ-1123',
          message: S.backupCenterSnapshotFailedOf(kind, e),
          context: 'backup_center');
      final h = health.value;
      health.value = BackupHealth(
        lastAnyUtc: h?.lastAnyUtc,
        noBackupFor30Days: h?.noBackupFor30Days ?? false,
        attachmentsStale: h?.attachmentsStale ?? false,
        latestWithImagesUtc: h?.latestWithImagesUtc,
        quotaUsedFraction: h?.quotaUsedFraction ?? 0,
        failureMessage: S.backupCenterSnapshotFailedOf(kind.label, e),
        computedAtUtc: nowUtc(),
      );
    } finally {
      _running = false;
    }
  }

  /// السنوية عند الإقفال (§2): بيانات + مرفقات، دائمة لا تدور أبداً.
  Future<BackupCatalogEntry?> createAnnualBackup() =>
      _guardedCreate(BackupScheduleKind.annual, includeImages: true);

  /// الحدثية قبل إقفال السنة (§2): بيانات + مرفقات، آخر 5.
  Future<BackupCatalogEntry?> createYearCloseEventBackup() =>
      _guardedCreate(BackupScheduleKind.event, includeImages: true);

  Future<BackupCatalogEntry?> _guardedCreate(BackupScheduleKind kind,
      {required bool includeImages}) async {
    if (store == null) return null;
    final wasPaused = _paused;
    _paused = true; // أثناء الحدثية لا يزاحمها دوري (§8-5).
    try {
      final entry = await store!.createScheduled(
        db,
        kind,
        includeImages: includeImages,
        imagesDir:
            includeImages ? Directory(imagesDirFor(dbPath)) : null,
        atUtc: nowUtc(), // ساعة المركز المحقونة — أحداث متمايزة بالثانية.
      );
      await refreshHealth();
      return entry;
    } catch (_) {
      return null;
    } finally {
      _paused = wasPaused;
    }
  }

  /// تبني نسخة يدوية بالكتالوج بعد نجاحها — لإعادة ضبط تذكير المرفقات.
  Future<void> registerManualBackup(
      String path, bool includesImages) async {
    if (store == null) return;
    await store!.registerManual(path, includesImages: includesImages);
    await refreshHealth();
  }

  /// بعد استعادة ناجحة: تدوير لقطات ما قبل الاستعادة على آخر 5 —
  /// و[protectFileName] لقطةٌ مثبتة نافذةَ تراجعٍ مفتوحة (د-3-2، س136)
  /// فمستثناة من التدوير كلياً.
  Future<void> afterRestore({String? protectFileName}) async {
    if (store == null) return;
    await store!.rotateBeforeRestoreSnapshots(
        protectFileName: protectFileName);
    await refreshHealth();
  }

  /// إعادة حساب الشارات — ثلاثية القسم 6 بالتقرير: 30 يوماً، مرفقات
  /// متقادمة، حصة/فشل. تُستدعى عند الإقلاع وبعد كل نسخة وبعد الضبط.
  Future<void> refreshHealth() async {
    if (store == null) return;
    final now = nowUtc();
    final catalog = store!.catalog;
    final latestAny = catalog.latestAnyUtc();
    final imagesDir = Directory(imagesDirFor(dbPath));
    DateTime? latestImage;
    if (await imagesDir.exists()) {
      await for (final f in imagesDir.list()) {
        if (f is File) {
          final m = (await f.stat()).modified.toUtc();
          if (latestImage == null || m.isAfter(latestImage)) latestImage = m;
        }
      }
    }
    final usage = await store!.usageBytes();
    final prev = health.value;
    // ن-44 (س362 — س-أ3 «التحذير الدائم»): فحص حي لخزنة الجهاز —
    // قراءتها الفاشلة هي عين الانخفاض الصامت لمفتاح البرنامج (v2)
    // فترفع الراية ويظهر تحذير الرئيسية ما دامت قائمة، وتشفى فتشفيه
    // (قراءة عينها لا توليد — load لا loadOrCreate).
    var vaultDowngrade = prev?.vaultDowngrade ?? false;
    if (_secretsStore != null && _vaultKeys != null) {
      try {
        await _secretsStore!.loadLock();
        await _vaultKeys!.load();
        vaultDowngrade = false;
      } catch (_) {
        vaultDowngrade = true;
      }
    }
    health.value = BackupHealth(
      lastAnyUtc: latestAny,
      noBackupFor30Days: noBackupFor30Days(
          nowUtc: now, latestAnyUtc: latestAny),
      attachmentsStale: attachmentsReminderDue(
        latestAttachmentChangeUtc: latestImage,
        latestWithImagesUtc: catalog.latestWithImagesUtc(),
      ),
      vaultDowngrade: vaultDowngrade,
      latestWithImagesUtc: catalog.latestWithImagesUtc(),
      quotaUsedFraction:
          quotaBytes > 0 ? usage / quotaBytes : 0,
      hourlySkippedQuota: prev?.hourlySkippedQuota ?? false,
      hourlySkippedBattery: prev?.hourlySkippedBattery ?? false,
      failureMessage: prev?.failureMessage,
      computedAtUtc: now,
    );
  }

  /// إيقاف نهائي عند طيّ الشاشة (الاستعادة تستدعيه قبل إغلاق القاعدة).
  Future<void> shutdown() async {
    _timer?.cancel();
    _timer = null;
    if (identical(instance, this)) instance = null;
  }
}
