import 'package:flutter/widgets.dart';

import '../primitives/vl_icon_button.dart';
import '../theme/valance_theme.dart';

/// Standard Valance window-caption controls.
///
/// The host platform owns the actual window frame; these buttons only provide
/// the visual language and hit targets. Use [VlIconButton] underneath so the
/// controls share focus, hover and disabled behavior with the rest of the
/// library.
///
/// When [fillHeight] or edge insets ([edgeInsetLeft], [edgeInsetRight]) are
/// set, the visual button circles and [spacing] remain unchanged while the
/// actual hover/click hit boxes expand flush to the title bar top/bottom/right
/// edges with zero dead gaps between adjacent controls (Fitts's Law).
class VlWindowControls extends StatelessWidget {
  const VlWindowControls({
    super.key,
    required this.onMinimize,
    required this.onToggleMaximize,
    required this.onClose,
    this.maximized = false,
    this.size = VlIconButtonSize.sm,
    this.spacing = 6,
    this.fillHeight = false,
    this.edgeInsetLeft = 0,
    this.edgeInsetRight = 0,
    this.minimizeTooltip = 'Minimize',
    this.maximizeTooltip = 'Maximize',
    this.restoreTooltip = 'Restore',
    this.closeTooltip = 'Close',
  });

  final VoidCallback onMinimize;
  final VoidCallback onToggleMaximize;
  final VoidCallback onClose;
  final bool maximized;
  final VlIconButtonSize size;
  final double spacing;

  /// Expands each button's vertical hit-test region to fill the bounded height
  /// of its enclosing title bar while keeping the visual icon button centered.
  final bool fillHeight;

  /// Transparent hit-target padding added to the leading side of Minimize
  /// without changing its visual size.
  final double edgeInsetLeft;

  /// Transparent hit-target padding added to the trailing side of Close so
  /// pointing to the extreme window edge/corner hits Close without altering its
  /// visual inset from the window edge.
  final double edgeInsetRight;

  final String minimizeTooltip;
  final String maximizeTooltip;
  final String restoreTooltip;
  final String closeTooltip;

  double _visualBoxSize(BuildContext context) => switch (size) {
    VlIconButtonSize.xs => 20.0,
    VlIconButtonSize.sm => 28.0,
    VlIconButtonSize.md => context.vlScale.rowHeight,
    VlIconButtonSize.lg => 36.0,
  };

  @override
  Widget build(BuildContext context) {
    final expandHits = fillHeight || edgeInsetLeft > 0 || edgeInsetRight > 0;
    if (!expandHits) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          VlIconButton(
            icon: 'window-minimize',
            size: size,
            tone: VlIconButtonTone.primary,
            morphOnHover: true,
            surface: VlIconButtonSurface.transparent,
            tooltip: minimizeTooltip,
            onPressed: onMinimize,
          ),
          SizedBox(width: spacing),
          VlIconButton(
            icon: maximized ? 'window-restore' : 'window-maximize',
            size: size,
            tone: VlIconButtonTone.primary,
            morphOnHover: true,
            surface: VlIconButtonSurface.transparent,
            tooltip: maximized ? restoreTooltip : maximizeTooltip,
            onPressed: onToggleMaximize,
          ),
          SizedBox(width: spacing),
          VlIconButton(
            icon: 'close',
            size: size,
            tone: VlIconButtonTone.danger,
            morphOnHover: true,
            surface: VlIconButtonSurface.transparent,
            tooltip: closeTooltip,
            onPressed: onClose,
          ),
        ],
      );
    }

    final boxSize = _visualBoxSize(context);
    final halfGap = spacing / 2.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final vPad = fillHeight && constraints.hasBoundedHeight
            ? ((constraints.maxHeight - boxSize) / 2.0).clamp(
                0.0,
                double.infinity,
              )
            : 0.0;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            VlIconButton(
              icon: 'window-minimize',
              size: size,
              tone: VlIconButtonTone.primary,
              morphOnHover: true,
              surface: VlIconButtonSurface.transparent,
              hitPadding: EdgeInsets.fromLTRB(
                edgeInsetLeft,
                vPad,
                halfGap,
                vPad,
              ),
              tooltip: minimizeTooltip,
              onPressed: onMinimize,
            ),
            VlIconButton(
              icon: maximized ? 'window-restore' : 'window-maximize',
              size: size,
              tone: VlIconButtonTone.primary,
              morphOnHover: true,
              surface: VlIconButtonSurface.transparent,
              hitPadding: EdgeInsets.fromLTRB(halfGap, vPad, halfGap, vPad),
              tooltip: maximized ? restoreTooltip : maximizeTooltip,
              onPressed: onToggleMaximize,
            ),
            VlIconButton(
              icon: 'close',
              size: size,
              tone: VlIconButtonTone.danger,
              morphOnHover: true,
              surface: VlIconButtonSurface.transparent,
              hitPadding: EdgeInsets.fromLTRB(
                halfGap,
                vPad,
                edgeInsetRight,
                vPad,
              ),
              tooltip: closeTooltip,
              onPressed: onClose,
            ),
          ],
        );
      },
    );
  }
}
