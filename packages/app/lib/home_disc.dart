import 'package:flutter/material.dart';

import 'app_theme.dart'
    show kLightIdentityBrown,
        kLightPinnedDiscIconCoffee,
        kLightPinnedIconBrown,
        kLightUnpinnedDiscIconWhite;
import 'l10n/app_strings.dart';

/// قرص الوحدة الأيقوني — المصدر الواحد لبلاطة المجموعة وبطاقتها ونسخة
/// المفضلة: مفتاحه البنيوي `$discKeyPrefix$moduleKey` فصورة واحدة لكل
/// موضع، واللون قابل للفحص بالاختبار مباشرة.
///
/// **القاعدة الحالية بكلمة المالك:**
/// - نهاراً: كل قرص غير مثبت — بمجموعته أو بنسخة المفضلة — بقرص بنيّ
///   الهوية 8B5A3C بأيقونة بيضاء. والمثبتة وحدها على بلاطة مجموعتها
///   بقرص كريمي D4A57E بأيقونة قهوة 5A3E28 **مع دبوس** (إشارتان معاً فلا
///   اعتماد على اللون وحده — لمن ضعيف اللون). والمعطلة محايدة لا تدعو.
/// - ليلاً: حاويتا الثيمة كما هي (بكلمته «الليلي مقبول فلا تغيير»).
/// - الدبوس على بلاطة المجموعة حصراً؛ ونسخة المفضلة بلا دبوس لأنها
///   ذاتها علامة التثبيت هناك.
/// - شارة عدد المتابعات فوق زاوية القرص العليا المنتهية، فلا تصطدم
///   بالدبوس في الركن الأسفل البادئ.
///
/// تاريخ القرارات وتجارب المالك بسجل العمل (س203، س397، س399، س414،
/// س417، س418، س424).
class HomeModuleDisc extends StatelessWidget {
  const HomeModuleDisc({
    super.key,
    required this.moduleKey,
    required this.icon,
    required this.scheme,
    required this.size,
    required this.enabled,
    required this.pinned,
    required this.followUpsCount,
    this.discKeyPrefix = 'module_disc_',
  });

  /// مفتاح الوحدة (مثل `sales`) — يدخل في مفاتيح القرص والدبوس والشارة.
  final String moduleKey;

  final IconData icon;
  final ColorScheme scheme;

  /// قطر القرص: 56 للبلاطة ونسخة المفضلة، 48 للبطاقة العريضة.
  final double size;

  /// false = الوحدة معطلة لدور المستخدم: قرص محايد.
  final bool enabled;

  /// هل الوحدة مثبتة بالمفضلة؟ به يتغير قرص بلاطة مجموعتها ويظهر دبوسها.
  final bool pinned;

  /// عدد المتابعات — شارة على قرص «المتابعات» وحده إن كان أكبر من صفر.
  final int followUpsCount;

  /// `module_disc_` لبلاطة المجموعة والبطاقة، و`favorite_disc_` لنسخة
  /// المفضلة: به يتميز الموضع، ولون التثبيت والدبوس للأولى حصراً.
  final String discKeyPrefix;

  @override
  Widget build(BuildContext context) {
    final pinnedDisc = pinned && discKeyPrefix == 'module_disc_';
    final Color discFg = !enabled
        ? scheme.onSurfaceVariant
        : scheme.brightness == Brightness.light
            ? (pinnedDisc
                ? kLightPinnedDiscIconCoffee
                : kLightUnpinnedDiscIconWhite)
            : pinnedDisc
                ? scheme.onSecondaryContainer
                : scheme.onPrimaryContainer;
    final Color discColor = !enabled
        ? scheme.surfaceContainerHighest
        : scheme.brightness == Brightness.light
            ? (pinnedDisc
                ? kLightPinnedIconBrown
                : kLightIdentityBrown)
            : pinnedDisc
                ? scheme.secondaryContainer
                : scheme.primaryContainer;
    return Stack(
      clipBehavior: Clip.none,
      alignment: AlignmentDirectional.center,
      children: [
        Container(
          key: ValueKey('$discKeyPrefix$moduleKey'),
          width: size,
          height: size,
          alignment: AlignmentDirectional.center,
          decoration: BoxDecoration(
            color: discColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: discFg),
        ),
        if (pinned && enabled && discKeyPrefix == 'module_disc_')
          PositionedDirectional(
            bottom: -2,
            start: -2,
            child: Tooltip(
              message: S.homeFavoritesPinnedBadge,
              child: Container(
                key: ValueKey('pinned_badge_$moduleKey'),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: scheme.secondary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.push_pin,
                  size: 10,
                  color: scheme.onSecondary,
                ),
              ),
            ),
          ),
        if (moduleKey == 'followups' && followUpsCount > 0)
          PositionedDirectional(
            top: -2,
            end: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: scheme.error,
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(minWidth: 16),
              child: Text(
                '$followUpsCount',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: scheme.onError,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
