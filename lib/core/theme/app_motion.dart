import 'package:flutter/material.dart';

abstract final class AppMotion {
  // Duration
  static const instant = Duration.zero;
  static const micro = Duration(milliseconds: 100);
  static const fast = Duration(milliseconds: 150);
  static const imageFade = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 220);
  static const moderate = Duration(milliseconds: 300);
  static const reveal = Duration(milliseconds: 350);
  static const editorial = Duration(milliseconds: 450);
  static const cinematic = Duration(milliseconds: 900);

  // Easing Curve
  static const standardCurve = Curves.easeOutCubic;
  static const editorialCurve = Curves.easeOutQuart;
  static const entranceCurve = Cubic(0.0, 0.0, 0.2, 1.0);
  static const exitCurve = Cubic(0.4, 0.0, 1.0, 1.0);
  static const emphasizedCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  // 접근성: 모션 감소 설정 확인
  static bool reduceMotion(BuildContext context) {
    return MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  static Duration resolve(
      BuildContext context,
      Duration duration,
      ) {
    return reduceMotion(context) ? instant : duration;
  }

  // 순차 등장 애니메이션 최대 지연 제한
  static Duration staggerDelay(Duration requested) {
    const maximum = Duration(milliseconds: 180);

    return requested > maximum ? maximum : requested;
  }

  static AnimationStyle dialogStyle(BuildContext context) {
    if (reduceMotion(context)) {
      return AnimationStyle.noAnimation;
    }

    return const AnimationStyle(
      duration: standard,
      reverseDuration: imageFade,
      curve: standardCurve,
      reverseCurve: standardCurve,
    );
  }

  static AnimationStyle sheetStyle(BuildContext context) {
    if (reduceMotion(context)) {
      return AnimationStyle.noAnimation;
    }

    return const AnimationStyle(
      duration: moderate,
      reverseDuration: imageFade,
    );
  }
}