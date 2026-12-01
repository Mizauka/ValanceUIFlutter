import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Multi-device scroll behavior: smooth mouse/touch/trackpad dragging,
/// native elastic overscroll bounce on iOS, Material stretch on Android,
/// zero desktop overscroll glow/stretch jank, and zero carried momentum
/// multiplication.
class VlScrollBehavior extends MaterialScrollBehavior {
  const VlScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.mouse,
    PointerDeviceKind.unknown,
  };

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final platform = getPlatform(context);
    if (platform == TargetPlatform.android) {
      return StretchingOverscrollIndicator(
        axisDirection: details.direction,
        clipBehavior: details.decorationClipBehavior ?? Clip.hardEdge,
        child: child,
      );
    }
    return child;
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    final platform = getPlatform(context);
    if (platform == TargetPlatform.iOS) {
      return const VlBouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      );
    }
    return const VlClampingScrollPhysics();
  }
}

/// Clean clamping scroll physics modeled after FlClash's [NextClampingScrollPhysics]
/// with zero carried momentum multiplication.
class VlClampingScrollPhysics extends ClampingScrollPhysics {
  const VlClampingScrollPhysics({super.parent});

  @override
  VlClampingScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return VlClampingScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  double carriedMomentum(double existingVelocity) => 0.0;
}

/// Elastic iOS overscroll bouncing physics with zero carried momentum
/// multiplication for crisp, responsive rubber-banding at scroll boundaries.
class VlBouncingScrollPhysics extends BouncingScrollPhysics {
  const VlBouncingScrollPhysics({super.parent});

  @override
  VlBouncingScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return VlBouncingScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  double carriedMomentum(double existingVelocity) => 0.0;
}
