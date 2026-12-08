import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show TargetPlatform, immutable, visibleForTesting;

import 'vl_ios_version_stub.dart'
    if (dart.library.io) 'vl_ios_version_io.dart' as ios_ver;

/// Resting heights for [VlDockSheet].
enum VlDockDetent { docked, half, full }

/// Visual layout mode for [VlBottomDock] and [VlDockSheet].
///
/// - [floating]: Detached pill capsule floating above the bottom edge with
///   concentric rounded corners (ideal for rounded-corner mobile displays).
/// - [flush]: Full-width edge-to-edge flat-geometric bar anchored directly to
///   the bottom edge with sharp `0px` corners and a top active-tab accent line
///   (default for square / zero-corner devices and user-selectable in Settings).
enum VlDockStyle { floating, flush }

/// Pure-Dart geometric layout model for [VlDockSheet].
///
/// Captures all platform-specific safe-area, detent, and keyboard inset math
/// outside the widget tree so cross-platform invariants (iOS notch / home bar,
/// Android gesture / 3-button nav, Windows, landscape short viewports, IME
/// + accessory toolbar) can be exhaustively verified without a physical device.
@immutable
class VlDockSheetMetrics {
  const VlDockSheetMetrics({
    this.style = VlDockStyle.floating,
    required this.platform,
    required this.hostWidth,
    required this.hostHeight,
    required this.safeTop,
    required this.safeBottom,
    required this.navSafeBottom,
    required this.hasGestureBar,
    required this.hasNav,
    required this.navHeight,
    required this.imeBottom,
    required this.dockedInsetX,
    required this.dockedBottomOffset,
    required this.dockedHeight,
    required this.maxAllowedHeight,
    required this.halfHeight,
    required this.fullHeight,
    required this.dockRadius,
    required this.expandedTopRadius,
    required this.expandedBottomRadius,
    required this.dockedButtonSize,
    required this.expandedButtonSize,
    required this.dockedHeaderPad,
    this.dockedHeaderPadTop,
    required this.dockedHeaderPadBottom,
    required this.expandedHeaderPad,
    required this.expandedHeaderPadBottom,
  });

  static const double dockedHeaderHeight = 50.0;
  static const double expandedHeaderHeight = 56.0;
  static const double defaultDockedButtonSize = 28.0;
  static const double defaultExpandedButtonSize = 40.0;
  static const double flushButtonSize = 32.0;
  static const double navFramePad = 6.0;
  static const double navFallbackPad = 12.0;
  static const double outerBorderWidth = 1.0;

  /// Computes concentric header geometry for the docked capsule so that the
  /// left/right circular header buttons (`dockedButtonSize`) share the exact
  /// center of the capsule's top corners (`pad + btnSize / 2 == dockRadius - border`).
  static ({
    double dockRadius,
    double buttonSize,
    double pad,
    double padTop,
    double padBottom,
    double headerHeight,
  })
  _computeDockedHeaderGeometry({
    required bool hasNav,
    required double navHeight,
    VlDockStyle style = VlDockStyle.floating,
  }) {
    if (style == VlDockStyle.flush) {
      const buttonSize = flushButtonSize;
      const pad = 16.0;
      const padTop = 14.0;
      const padBottom = 10.0;
      return (
        dockRadius: 0.0,
        buttonSize: buttonSize,
        pad: pad,
        padTop: padTop,
        padBottom: padBottom,
        headerHeight: padTop + buttonSize + padBottom,
      );
    }
    final dockRadius = hasNav
        ? navHeight / 2 + navFramePad + outerBorderWidth
        : 28.0;
    const buttonSize = defaultDockedButtonSize;
    final innerRadius = math.max(0.0, dockRadius - outerBorderWidth);
    final pad = (innerRadius - buttonSize / 2).clamp(12.0, 22.0).toDouble();
    final padBottom = hasNav ? 0.0 : pad;
    final headerHeight = pad + buttonSize + padBottom;
    return (
      dockRadius: dockRadius,
      buttonSize: buttonSize,
      pad: pad,
      padTop: pad,
      padBottom: padBottom,
      headerHeight: headerHeight,
    );
  }

  /// Computes expanded header geometry so that the left & right circular header
  /// buttons align cleanly with the standard `16.0px` sheet body content margin
  /// and, in floating mode, define the exact concentric top corner radius
  /// (`topRadius == pad + buttonSize / 2`) independently of device corner radius.
  static ({
    double buttonSize,
    double pad,
    double padBottom,
    double concentricTopRadius,
    double headerHeight,
  })
  _computeExpandedHeaderGeometry({VlDockStyle style = VlDockStyle.floating}) {
    final isFlush = style == VlDockStyle.flush;
    final buttonSize = isFlush ? flushButtonSize : defaultExpandedButtonSize;
    const double pad = 16.0;
    const double padBottom = 8.0;
    final concentricTopRadius = isFlush ? 0.0 : pad + buttonSize / 2.0;
    return (
      buttonSize: buttonSize,
      pad: pad,
      padBottom: padBottom,
      concentricTopRadius: concentricTopRadius,
      headerHeight: pad + buttonSize + padBottom,
    );
  }

  /// Minimum horizontal and bottom screen-edge clearance for the floating dock
  /// on iOS so the capsule keeps breathing room away from rounded iPhone bezels.
  static const double iosMinDockedInset = 20.0;

  /// Upper bound for the docked bottom offset when matching the horizontal
  /// inset on iOS / Android so wider displays never float the dock excessively
  /// high.
  static const double maxHorizontalMatchedBottomOffset = 22.0;

  /// First iOS major version whose auto-hiding home indicator allows matching
  /// the docked bottom offset purely to the horizontal edge inset.
  static const int iosLiquidGlassMajorVersion = 26;

  /// Optional test override for the detected iOS major version.
  @visibleForTesting
  static int? debugIosMajorVersionOverride;

  /// Parses the major iOS version from `Platform.operatingSystemVersion`
  /// strings such as `"Version 18.2 (Build 22C150)"` or `"26.0"`.
  static int? parseIosMajorVersion(String osVersion) {
    final m = RegExp(r'(?:Version\s+)?(\d+)(?:\.\d+)?').firstMatch(osVersion);
    if (m == null) return null;
    return int.tryParse(m.group(1)!);
  }

  /// Resolves the active iOS major version (or `null` on non-iOS hosts).
  static int? get currentIosMajorVersion =>
      debugIosMajorVersionOverride ??
      ios_ver.detectIosMajorVersion(parseIosMajorVersion);

  /// Whether the running (or overridden) iOS version is 26 or newer.
  static bool isIos26OrLater([int? majorVersion]) {
    final v = majorVersion ?? currentIosMajorVersion;
    return v != null && v >= iosLiquidGlassMajorVersion;
  }

  final VlDockStyle style;
  final TargetPlatform platform;
  final double hostWidth;
  final double hostHeight;
  final double safeTop;
  final double safeBottom;
  final double navSafeBottom;
  final bool hasGestureBar;
  final bool hasNav;
  final double navHeight;
  final double imeBottom;
  final double dockedInsetX;
  final double dockedBottomOffset;
  final double dockedHeight;
  final double maxAllowedHeight;
  final double halfHeight;
  final double fullHeight;
  final double dockRadius;
  final double expandedTopRadius;
  final double expandedBottomRadius;
  final double dockedButtonSize;
  final double expandedButtonSize;
  final double dockedHeaderPad;
  final double? dockedHeaderPadTop;
  final double dockedHeaderPadBottom;
  final double expandedHeaderPad;
  final double expandedHeaderPadBottom;

  /// Stable bottom safe-area inset that survives IME opening (when Flutter
  /// zeroes `MediaQuery.padding.bottom` while preserving `viewPadding.bottom`).
  static double resolveSafeBottom({
    required double paddingBottom,
    required double viewPaddingBottom,
    required double imeBottom,
  }) => math.max(
    paddingBottom,
    math.min(viewPaddingBottom, paddingBottom + imeBottom),
  );

  /// Top safe-area inset applied to the expanded dock sheet.
  /// On iOS, the expanded sheet must stay below the status bar / Dynamic Island.
  static double resolveSafeTop({
    required TargetPlatform platform,
    required double paddingTop,
    required double viewPaddingTop,
  }) => platform == TargetPlatform.iOS
      ? math.max(0.0, math.max(paddingTop, viewPaddingTop))
      : 0.0;

  static double dockedInsetXForWidth(
    double hostW, {
    TargetPlatform? platform,
  }) {
    final minInset = platform == TargetPlatform.iOS
        ? iosMinDockedInset
        : 12.0;
    final targetW = math.min(
      380.0,
      math.max(220.0, hostW - minInset * 2.0),
    );
    return math.max(minInset, (hostW - targetW) / 2);
  }

  /// Extra bottom offset added to the floating (docked) capsule on desktop /
  /// generic platforms to clear bottom navigation bars.
  static double floatingSafeLift(double safeBottom) {
    if (safeBottom <= 0.0) return 0.0;
    if (safeBottom > 36.0) return safeBottom;
    return math.max(0.0, safeBottom - 12.0);
  }

  /// Docked floating bottom offset:
  /// - On iOS 26+, matches the horizontal [dockedInsetX] so the embedded bottom
  ///   nav bar has equal clearance to the bottom, left, and right screen edges,
  ///   capped at [maxHorizontalMatchedBottomOffset] on wider screens.
  /// - On iOS < 26 and Android, tall opaque 3-button nav bars (`safeBottom > 36`)
  ///   preserve full `dockFloatingInset + safeBottom` clearance; for gesture-bar
  ///   / home-indicator / fullscreen layouts (`safeBottom <= 36`), compares
  ///   [safeBottom] with [dockedInsetX] (capped at [maxHorizontalMatchedBottomOffset]).
  /// - On desktop / other platforms, uses [floatingSafeLift].
  static double computeDockedBottomOffset({
    required TargetPlatform platform,
    required double dockedInsetX,
    required double dockFloatingInset,
    required double safeBottom,
    int? iosMajorVersion,
  }) {
    final minBottom = platform == TargetPlatform.iOS
        ? math.max(dockFloatingInset, iosMinDockedInset)
        : dockFloatingInset;
    final maxBottom = math.max(minBottom, maxHorizontalMatchedBottomOffset);
    if (platform == TargetPlatform.iOS && isIos26OrLater(iosMajorVersion)) {
      return dockedInsetX.clamp(minBottom, maxBottom);
    }
    if (platform == TargetPlatform.android || platform == TargetPlatform.iOS) {
      if (safeBottom > 36.0) {
        return dockFloatingInset + safeBottom;
      }
      if (safeBottom < dockedInsetX) {
        final cappedInset = dockedInsetX.clamp(minBottom, maxBottom);
        return math.max(safeBottom, cappedInset);
      }
      return platform == TargetPlatform.iOS
          ? math.max(safeBottom, minBottom)
          : safeBottom;
    }
    return dockFloatingInset + floatingSafeLift(safeBottom);
  }

  /// Total vertical clearance from the viewport bottom required so scrollable
  /// lists behind a docked [VlDockSheet] are never obscured.
  static double computeDockedClearance({
    VlDockStyle style = VlDockStyle.floating,
    required TargetPlatform platform,
    required double viewportWidth,
    required double dockCapsuleHeight,
    required double dockFloatingInset,
    required double paddingBottom,
    required double viewPaddingBottom,
    required double imeBottom,
    bool hasNav = true,
    double extraGap = 16.0,
    int? iosMajorVersion,
  }) {
    final safeBottom = resolveSafeBottom(
      paddingBottom: paddingBottom,
      viewPaddingBottom: viewPaddingBottom,
      imeBottom: imeBottom,
    );
    final navH = hasNav ? dockCapsuleHeight : 0.0;
    final dockedHeader = _computeDockedHeaderGeometry(
      hasNav: hasNav,
      navHeight: navH,
      style: style,
    );
    if (style == VlDockStyle.flush) {
      final dockedH = dockedHeader.headerHeight + navH + outerBorderWidth;
      return dockedH + safeBottom + extraGap;
    }
    final dockedH =
        dockedHeader.headerHeight +
        (hasNav ? navH + navFramePad * 2 : 0.0) +
        outerBorderWidth * 2;
    final dockedInsetX = dockedInsetXForWidth(
      viewportWidth,
      platform: platform,
    );
    final bottomOffset = computeDockedBottomOffset(
      platform: platform,
      dockedInsetX: dockedInsetX,
      dockFloatingInset: dockFloatingInset,
      safeBottom: safeBottom,
      iosMajorVersion: iosMajorVersion,
    );
    return dockedH + bottomOffset + extraGap;
  }

  /// Computes complete detent & inset geometry for a layout pass.
  factory VlDockSheetMetrics.compute({
    VlDockStyle style = VlDockStyle.floating,
    required TargetPlatform platform,
    required double hostWidth,
    required double hostHeight,
    required double paddingTop,
    required double viewPaddingTop,
    required double paddingBottom,
    required double viewPaddingBottom,
    required double imeBottom,
    required bool hasNav,
    required double dockCapsuleHeight,
    required double dockFloatingInset,
    double halfRatio = 0.58,
    double fullRatio = 0.88,
    double? expandedTopRadius,
    double expandedBottomRadius = 0.0,
    int? iosMajorVersion,
  }) {
    final isFlush = style == VlDockStyle.flush;
    final isIOS = platform == TargetPlatform.iOS;
    final safeBottom = resolveSafeBottom(
      paddingBottom: paddingBottom,
      viewPaddingBottom: viewPaddingBottom,
      imeBottom: imeBottom,
    );
    final safeTop = resolveSafeTop(
      platform: platform,
      paddingTop: paddingTop,
      viewPaddingTop: viewPaddingTop,
    );
    // iOS has a taller home-indicator inset than Android gesture navigation;
    // bring the floating dock twelve logical pixels closer to the bottom edge.
    final navSafeBottom = isFlush
        ? safeBottom
        : (isIOS ? math.max(0.0, safeBottom - 12.0) : safeBottom);
    // Gesture navigation is the ~24–36dp translucent indicator. Windows and
    // Android three-button navigation either have no bottom inset or a tall
    // opaque nav bar; those use symmetric fallback padding.
    final hasGestureBar = safeBottom > 0 && safeBottom <= 36;
    final navH = hasNav ? dockCapsuleHeight : 0.0;
    final dockedInsetX = isFlush
        ? 0.0
        : dockedInsetXForWidth(hostWidth, platform: platform);
    final dockedBottomOffset = isFlush
        ? 0.0
        : computeDockedBottomOffset(
            platform: platform,
            dockedInsetX: dockedInsetX,
            dockFloatingInset: dockFloatingInset,
            safeBottom: safeBottom,
            iosMajorVersion: iosMajorVersion,
          );

    final dockedHeader = _computeDockedHeaderGeometry(
      hasNav: hasNav,
      navHeight: navH,
      style: style,
    );
    final expandedHeader = _computeExpandedHeaderGeometry(style: style);
    final resolvedExpandedBottomR = isFlush
        ? 0.0
        : expandedBottomRadius.clamp(0.0, 200.0).toDouble();
    final resolvedExpandedTopR = isFlush
        ? 0.0
        : (expandedTopRadius ?? expandedHeader.concentricTopRadius)
              .clamp(0.0, 200.0)
              .toDouble();

    final dockedH = isFlush
        ? dockedHeader.headerHeight + navH + outerBorderWidth
        : dockedHeader.headerHeight +
              (hasNav ? navH + navFramePad * 2 : 0.0) +
              outerBorderWidth * 2;
    final maxAllowedH = math.max(dockedH, hostHeight - safeBottom - safeTop);
    final baseHalfH = math
        .max(dockedH + 120.0, (hostHeight * halfRatio).roundToDouble())
        .clamp(dockedH, maxAllowedH)
        .toDouble();
    final baseFullH = math
        .max(
          dockedH + 180.0,
          math.max(baseHalfH + 80.0, (hostHeight * fullRatio).roundToDouble()),
        )
        .clamp(baseHalfH, maxAllowedH)
        .toDouble();
    final fullH = imeBottom > 0
        ? math.max(baseFullH, maxAllowedH)
        : baseFullH;
    final halfTopGap = hostHeight < 500.0 ? 0.0 : 20.0;
    final halfCap = math.min(
      fullH,
      math.max(baseHalfH, maxAllowedH - halfTopGap),
    );
    final halfH = imeBottom > 0
        ? (baseHalfH + imeBottom).clamp(baseHalfH, halfCap).toDouble()
        : baseHalfH;
    final dockRadius = dockedHeader.dockRadius;

    return VlDockSheetMetrics(
      style: style,
      platform: platform,
      hostWidth: hostWidth,
      hostHeight: hostHeight,
      safeTop: safeTop,
      safeBottom: safeBottom,
      navSafeBottom: navSafeBottom,
      hasGestureBar: hasGestureBar,
      hasNav: hasNav,
      navHeight: navH,
      imeBottom: imeBottom,
      dockedInsetX: dockedInsetX,
      dockedBottomOffset: dockedBottomOffset,
      dockedHeight: dockedH,
      maxAllowedHeight: maxAllowedH,
      halfHeight: halfH,
      fullHeight: fullH,
      dockRadius: dockRadius,
      expandedTopRadius: resolvedExpandedTopR,
      expandedBottomRadius: resolvedExpandedBottomR,
      dockedButtonSize: dockedHeader.buttonSize,
      expandedButtonSize: expandedHeader.buttonSize,
      dockedHeaderPad: dockedHeader.pad,
      dockedHeaderPadTop: dockedHeader.padTop,
      dockedHeaderPadBottom: dockedHeader.padBottom,
      expandedHeaderPad: expandedHeader.pad,
      expandedHeaderPadBottom: expandedHeader.padBottom,
    );
  }

  double targetHeightFor(VlDockDetent detent) => switch (detent) {
    VlDockDetent.docked => dockedHeight,
    VlDockDetent.half => halfHeight,
    VlDockDetent.full => fullHeight,
  };

  /// Computes per-frame interpolated geometry for a live sheet height
  /// [rawActiveHeight] (including downward rubber-band values `< dockedHeight`).
  VlDockSheetFrame frameForHeight(double rawActiveHeight) {
    final isFlush = style == VlDockStyle.flush;
    final rubberDownOffset = (!isFlush && rawActiveHeight < dockedHeight)
        ? (dockedHeight - rawActiveHeight)
        : 0.0;
    final boxH = math.max(dockedHeight, rawActiveHeight);

    final span = math.max(1.0, fullHeight - dockedHeight);
    final expandRatio = ((boxH - dockedHeight) / span).clamp(0.0, 1.0);
    final morphFactor = (expandRatio / 0.35).clamp(0.0, 1.0);

    final navFade = (1.0 - morphFactor * 1.15).clamp(0.0, 1.0);
    final bodyFade = ((morphFactor - 0.45) / 0.55).clamp(0.0, 1.0);
    final navShrinkScale = isFlush ? 1.0 : (1.0 - 0.08 * morphFactor);

    final insetX = isFlush ? 0.0 : (1.0 - morphFactor) * dockedInsetX;
    final bottomOffset = isFlush
        ? 0.0
        : (1.0 - morphFactor) * dockedBottomOffset;
    final topRadius = isFlush
        ? 0.0
        : dockRadius + (expandedTopRadius - dockRadius) * morphFactor;
    final bottomRadius = isFlush
        ? 0.0
        : dockRadius + (expandedBottomRadius - dockRadius) * morphFactor;
    // In flush mode, keep the bottom safe inset reserved beneath the bar at all
    // times so the nav bar clears home indicators/3-button bars flush to edge.
    final safePadBottom = isFlush
        ? safeBottom
        : math.max(
            0.0,
            morphFactor * navSafeBottom - outerBorderWidth * morphFactor,
          );
    final navPadX = isFlush
        ? 0.0
        : (hasNav ? navFramePad + morphFactor * dockedInsetX : 0.0);
    final fallbackPad =
        navFramePad + morphFactor * (navFallbackPad - navFramePad);
    final navPadTop = isFlush
        ? 0.0
        : (hasNav
              ? (hasGestureBar
                    ? navFramePad + morphFactor * (safeBottom / 2 - navFramePad)
                    : fallbackPad)
              : 0.0);
    final navPadBottom = isFlush
        ? 0.0
        : (hasNav
              ? (hasGestureBar ? navFramePad * (1.0 - morphFactor) : fallbackPad)
              : 0.0);

    // The expanded body extends down to `bottomOffset` (the nav bar is an
    // overlaid Stack sibling that fades out when expanded), so the body must
    // clear the full keyboard height above `bottomOffset`.
    final bodyKeyboardInset = math.max(0.0, imeBottom - bottomOffset);

    final headerButtonSize =
        dockedButtonSize + (expandedButtonSize - dockedButtonSize) * morphFactor;
    final headerPadX =
        dockedHeaderPad + (expandedHeaderPad - dockedHeaderPad) * morphFactor;
    final baseDockedPadTop = dockedHeaderPadTop ?? dockedHeaderPad;
    final headerPadTop =
        baseDockedPadTop + (expandedHeaderPad - baseDockedPadTop) * morphFactor;
    final headerPadBottom =
        dockedHeaderPadBottom +
        (expandedHeaderPadBottom - dockedHeaderPadBottom) * morphFactor;
    final headerH = headerPadTop + headerButtonSize + headerPadBottom;
    final positionedHeight = boxH + safePadBottom;
    final bodyAvailH = math.max(0.0, positionedHeight - headerH);
    final bodyLayout = resolveBodyLayout(
      availHeight: bodyAvailH,
      bodyKeyboardInset: bodyKeyboardInset,
    );

    return VlDockSheetFrame(
      rubberDownOffset: rubberDownOffset,
      boxHeight: boxH,
      expandRatio: expandRatio,
      morphFactor: morphFactor,
      navFade: navFade,
      bodyFade: bodyFade,
      navShrinkScale: navShrinkScale,
      insetX: insetX,
      bottomOffset: bottomOffset,
      topRadius: topRadius,
      bottomRadius: bottomRadius,
      safePadBottom: safePadBottom,
      navPadX: navPadX,
      navPadTop: navPadTop,
      navPadBottom: navPadBottom,
      bodyKeyboardInset: bodyKeyboardInset,
      headerHeight: headerH,
      headerButtonSize: headerButtonSize,
      headerPadX: headerPadX,
      headerPadTop: headerPadTop,
      headerPadBottom: headerPadBottom,
      positionedHeight: positionedHeight,
      sheetTop: hostHeight - bottomOffset - positionedHeight,
      bodyBottomPadding: bodyLayout.padBottom,
      bodyTargetHeight: bodyLayout.targetHeight,
      bodyBottomY: hostHeight - bottomOffset - bodyLayout.padBottom,
    );
  }

  static const double minBodyViewportHeight = 80.0;

  /// Resolves the scroll-body bottom keyboard padding and OverflowBox height
  /// for a given [availHeight] inside the sheet body container.
  static ({double padBottom, double targetHeight}) resolveBodyLayout({
    required double availHeight,
    required double bodyKeyboardInset,
  }) {
    if (bodyKeyboardInset <= 0.0 || availHeight < 120.0) {
      return (padBottom: 0.0, targetHeight: math.max(120.0, availHeight));
    }
    final padB = math.min(
      bodyKeyboardInset,
      math.max(0.0, availHeight - minBodyViewportHeight),
    );
    final targetH = math.max(minBodyViewportHeight, availHeight - padB);
    return (padBottom: padB, targetHeight: targetH);
  }
}

/// Interpolated per-frame geometry snapshot produced by
/// [VlDockSheetMetrics.frameForHeight].
@immutable
class VlDockSheetFrame {
  const VlDockSheetFrame({
    required this.rubberDownOffset,
    required this.boxHeight,
    required this.expandRatio,
    required this.morphFactor,
    required this.navFade,
    this.bodyFade = 1.0,
    required this.navShrinkScale,
    required this.insetX,
    required this.bottomOffset,
    required this.topRadius,
    required this.bottomRadius,
    required this.safePadBottom,
    required this.navPadX,
    required this.navPadTop,
    required this.navPadBottom,
    required this.bodyKeyboardInset,
    required this.headerHeight,
    this.headerButtonSize = VlDockSheetMetrics.defaultDockedButtonSize,
    required this.headerPadX,
    required this.headerPadTop,
    required this.headerPadBottom,
    required this.positionedHeight,
    required this.sheetTop,
    required this.bodyBottomPadding,
    required this.bodyTargetHeight,
    required this.bodyBottomY,
  });

  final double rubberDownOffset;
  final double boxHeight;
  final double expandRatio;
  final double morphFactor;
  final double navFade;
  final double bodyFade;
  final double navShrinkScale;
  final double insetX;
  final double bottomOffset;
  final double topRadius;
  final double bottomRadius;
  final double safePadBottom;
  final double navPadX;
  final double navPadTop;
  final double navPadBottom;
  final double bodyKeyboardInset;
  final double headerHeight;
  final double headerButtonSize;
  final double headerPadX;
  final double headerPadTop;
  final double headerPadBottom;
  final double positionedHeight;
  final double sheetTop;
  final double bodyBottomPadding;
  final double bodyTargetHeight;
  final double bodyBottomY;
}
