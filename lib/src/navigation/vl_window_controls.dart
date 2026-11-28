import 'package:flutter/widgets.dart';

import '../primitives/vl_icon_button.dart';

/// Standard Valance window-caption controls.
///
/// The host platform owns the actual window frame; these buttons only provide
/// the visual language and hit targets. Use [VlIconButton] underneath so the
/// controls share focus, hover and disabled behavior with the rest of the
/// library.
class VlWindowControls extends StatelessWidget {
  const VlWindowControls({
    super.key,
    required this.onMinimize,
    required this.onToggleMaximize,
    required this.onClose,
    this.maximized = false,
    this.size = VlIconButtonSize.sm,
    this.spacing = 6,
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
  final String minimizeTooltip;
  final String maximizeTooltip;
  final String restoreTooltip;
  final String closeTooltip;

  @override
  Widget build(BuildContext context) {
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
}
