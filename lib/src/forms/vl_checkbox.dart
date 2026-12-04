import 'package:flutter/widgets.dart';

import '../icons/vl_icon.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';

class VlCheckbox extends StatelessWidget {
  const VlCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.description,
    this.disabled = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? label;
  final String? description;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Opacity(
      opacity: disabled ? 0.45 : 1.0,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : () => onChanged(!value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: VlMotion.fast,
              curve: VlMotion.decel,
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: value ? t.primary.base : t.bgElevated,
                border: Border.all(
                  color: value ? t.primary.base : t.dividerStrong,
                  width: 1.5,
                ),
              ),
              child: value
                  ? Center(
                      child: VlIcon('check', size: 12, color: t.primary.ink),
                    )
                  : null,
            ),
            if (label != null || description != null) ...[
              const SizedBox(width: 9),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label != null)
                      Text(
                        label!,
                        style: TextStyle(
                          color: t.textPrimary,
                          fontSize: scale.fontMd,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (description != null)
                      Text(
                        description!,
                        style: TextStyle(
                          color: t.textMuted,
                          fontSize: scale.fontXs,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

