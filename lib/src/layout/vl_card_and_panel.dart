import 'package:material_ui/material_ui.dart';

import '../icons/vl_icon.dart';
import '../primitives/vl_shape.dart';
import '../theme/motion.dart';
import '../theme/valance_theme.dart';
enum VlCardSurface { surface, elevated, base, activity }

enum VlCardAccentSide { none, left, top }

enum VlCardPadding { none, sm, md, lg }

class VlCard extends StatefulWidget {
  const VlCard({
    super.key,
    this.title,
    this.subtitle,
    this.header,
    this.extra,
    this.footer,
    this.surface = VlCardSurface.surface,
    this.accentSide = VlCardAccentSide.none,
    this.accentTone = VlTone.primary,
    this.bordered = true,
    this.interactive = false,
    this.padding = VlCardPadding.md,
    this.onTap,
    required this.child,
  });

  final String? title;
  final String? subtitle;
  final Widget? header;
  final Widget? extra;
  final Widget? footer;
  final VlCardSurface surface;
  final VlCardAccentSide accentSide;
  final VlTone accentTone;
  final bool bordered;
  final bool interactive;
  final VlCardPadding padding;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<VlCard> createState() => _VlCardState();
}

class _VlCardState extends State<VlCard> {
  bool _hovering = false;

  EdgeInsets get _bodyPad => switch (widget.padding) {
    VlCardPadding.none => EdgeInsets.zero,
    VlCardPadding.sm => const EdgeInsets.all(12),
    VlCardPadding.md => const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 14,
    ),
    VlCardPadding.lg => const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 18,
    ),
  };

  EdgeInsets get _headPad => switch (widget.padding) {
    VlCardPadding.none => EdgeInsets.zero,
    VlCardPadding.sm => const EdgeInsets.fromLTRB(12, 10, 12, 0),
    VlCardPadding.md => const EdgeInsets.fromLTRB(16, 14, 16, 0),
    VlCardPadding.lg => const EdgeInsets.fromLTRB(20, 18, 20, 0),
  };

  EdgeInsets get _footPad => switch (widget.padding) {
    VlCardPadding.none => EdgeInsets.zero,
    VlCardPadding.sm => const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    VlCardPadding.md => const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 10,
    ),
    VlCardPadding.lg => const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 12,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    final baseBg = switch (widget.surface) {
      VlCardSurface.surface => t.bgSurface,
      VlCardSurface.elevated => t.bgElevated,
      VlCardSurface.base => t.bgBase,
      VlCardSurface.activity => t.bgActivity,
    };
    final bg = (widget.interactive && _hovering) ? t.bgHover : baseBg;
    final accentColor = switch (widget.accentTone) {
      VlTone.primary => t.primary.base,
      VlTone.secondary => t.secondary.base,
      VlTone.danger => t.danger.base,
      VlTone.success => t.success.base,
      VlTone.warning => t.warning.base,
      VlTone.info => t.info.base,
      VlTone.neutral => t.dividerStrong,
    };

    Widget card = AnimatedContainer(
      duration: VlMotion.fast,
      decoration: BoxDecoration(
        color: bg,
        border: widget.bordered
            ? Border.all(color: t.dividerHairline, width: 1)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.accentSide == VlCardAccentSide.top)
            Container(height: 3, color: accentColor),
          if (widget.header != null || widget.title != null)
            Padding(
              padding: _headPad,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child:
                        widget.header ??
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.title != null)
                              Text(
                                widget.title!,
                                style: TextStyle(
                                  color: t.textPrimary,
                                  fontSize: scale.fontBase,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            if (widget.subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.subtitle!,
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: scale.fontSm,
                                ),
                              ),
                            ],
                          ],
                        ),
                  ),
                  if (widget.extra != null) ...[
                    const SizedBox(width: 10),
                    widget.extra!,
                  ],
                ],
              ),
            ),
          Padding(padding: _bodyPad, child: widget.child),
          if (widget.footer != null)
            Container(
              padding: _footPad,
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: t.dividerHairline)),
              ),
              child: widget.footer,
            ),
        ],
      ),
    );

    if (widget.accentSide == VlCardAccentSide.left) {
      card = DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: accentColor, width: 4)),
        ),
        child: Padding(padding: const EdgeInsets.only(left: 4), child: card),
      );
    }

    if (widget.interactive || widget.onTap != null) {
      card = MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(onTap: widget.onTap, child: card),
      );
    }

    return card;
  }
}

class VlPanel extends StatelessWidget {
  const VlPanel({
    super.key,
    required this.title,
    this.headerActions,
    this.surface = VlCardSurface.surface,
    required this.child,
  });

  final String title;
  final Widget? headerActions;
  final VlCardSurface surface;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;
    final bg = switch (surface) {
      VlCardSurface.surface => t.bgSurface,
      VlCardSurface.elevated => t.bgElevated,
      VlCardSurface.base => t.bgBase,
      VlCardSurface.activity => t.bgActivity,
    };

    return Container(
      color: bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.dividerHairline)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: t.textSecondary,
                      fontSize: scale.fontSm,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                ?headerActions,
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class VlAccordion extends StatefulWidget {
  const VlAccordion({
    super.key,
    required this.title,
    this.open,
    this.defaultOpen = false,
    this.onToggle,
    this.count,
    this.icon,
    this.headerRight,
    this.headerPadding,
    this.bordered = false,
    this.transparent = false,
    required this.child,
  });

  final String title;
  final bool? open;
  final bool defaultOpen;
  final ValueChanged<bool>? onToggle;
  final String? count;
  final String? icon;
  final Widget? headerRight;
  final EdgeInsetsGeometry? headerPadding;
  final bool bordered;
  final bool transparent;
  final Widget child;

  @override
  State<VlAccordion> createState() => _VlAccordionState();
}

class _VlAccordionState extends State<VlAccordion> {
  late bool _open;

  @override
  void initState() {
    super.initState();
    _open = widget.open ?? widget.defaultOpen;
  }

  @override
  void didUpdateWidget(covariant VlAccordion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open != null) _open = widget.open!;
  }

  void _toggle() {
    final next = !_open;
    setState(() => _open = next);
    widget.onToggle?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final scale = context.vlScale;

    return Container(
      decoration: BoxDecoration(
        color: widget.transparent ? Colors.transparent : t.bgSurface,
        border: widget.bordered ? Border.all(color: t.dividerHairline) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Container(
              height: scale.rowHeight,
              padding:
                  widget.headerPadding ??
                  EdgeInsets.symmetric(horizontal: scale.panePad),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _open ? 0.25 : 0,
                    duration: VlMotion.normal,
                    curve: VlMotion.decel,
                    child: VlIcon(
                      'chevron-right',
                      size: 13,
                      color: _open ? t.primary.text : t.textSecondary,
                    ),
                  ),
                  if (widget.icon != null) ...[
                    const SizedBox(width: 6),
                    VlIcon(widget.icon!, size: 14, color: t.primary.text),
                  ],
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.textSecondary,
                        fontSize: scale.fontSm,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  if (widget.headerRight != null)
                    widget.headerRight!
                  else if (widget.count != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 1,
                      ),
                      decoration: ShapeDecoration(
                        color: t.primary.soft,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        widget.count!,
                        style: TextStyle(
                          color: t.primary.text,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          VlCollapse(open: _open, child: widget.child),
        ],
      ),
    );
  }
}

/// Smooth Valance UI height + opacity collapse matching Vue's `.tree-collapse`
/// (`320ms` nonlinear height + `220ms` opacity), keeping content alive while
/// collapsing and offstaging only after fully closed.
class VlCollapse extends StatefulWidget {
  const VlCollapse({
    super.key,
    required this.open,
    required this.child,
    this.duration = const Duration(milliseconds: 320),
    this.curve = VlMotion.decel,
    this.maintainState = false,
  });

  final bool open;
  final Widget child;
  final Duration duration;
  final Curve curve;
  final bool maintainState;

  @override
  State<VlCollapse> createState() => _VlCollapseState();
}

class _VlCollapseState extends State<VlCollapse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late CurvedAnimation _sizeAnim;
  late CurvedAnimation _fadeAnim;

  static const Curve _defaultCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  Curve get _resolvedCurve =>
      widget.curve == VlMotion.decel ? _defaultCurve : widget.curve;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.open ? 1.0 : 0.0,
    )..addStatusListener(_onStatus);
    final curve = _resolvedCurve;
    _sizeAnim = CurvedAnimation(
      parent: _ctrl,
      curve: curve,
      reverseCurve: curve.flipped,
    );
    _fadeAnim = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.69, curve: Curves.easeOut),
      reverseCurve: const Interval(0.31, 1.0, curve: Curves.easeOut),
    );
  }

  void _onStatus(AnimationStatus status) {
    if (mounted &&
        (status == AnimationStatus.dismissed ||
            status == AnimationStatus.completed)) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant VlCollapse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _ctrl.duration = widget.duration;
    }
    if (oldWidget.curve != widget.curve) {
      _sizeAnim.dispose();
      final curve = _resolvedCurve;
      _sizeAnim = CurvedAnimation(
        parent: _ctrl,
        curve: curve,
        reverseCurve: curve.flipped,
      );
    }
    if (oldWidget.open != widget.open) {
      final reduced = mounted && VlMotion.reducedOf(context);
      _ctrl.duration = reduced ? VlMotion.reducedFade : widget.duration;
      if (widget.open) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _sizeAnim.dispose();
    _fadeAnim.dispose();
    _ctrl
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = VlMotion.reducedOf(context);
    final dismissed = !widget.open && _ctrl.isDismissed;
    if (dismissed && !widget.maintainState) {
      return const SizedBox(width: double.infinity, height: 0);
    }
    return Offstage(
      offstage: dismissed,
      child: TickerMode(
        enabled: !dismissed,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) {
            final openSettled = widget.open && (reduced || _ctrl.isCompleted);
            return ClipRect(
              clipBehavior: openSettled ? Clip.none : Clip.hardEdge,
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: reduced
                    ? (widget.open ? 1.0 : 0.0)
                    : _sizeAnim.value.clamp(0.0, 1.0),
                child: Opacity(
                  opacity: reduced
                      ? _ctrl.value.clamp(0.0, 1.0)
                      : _fadeAnim.value.clamp(0.0, 1.0),
                  child: child,
                ),
              ),
            );
          },
          child: RepaintBoundary(child: widget.child),
        ),
      ),
    );
  }
}

