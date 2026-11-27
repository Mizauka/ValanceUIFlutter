import 'package:flutter/widgets.dart';
import '../theme/m3_shapes.dart';
import '../theme/valance_theme.dart';
import 'vl_shape.dart';

enum VlAvatarSize { sm, md, lg, xl }

enum VlAvatarShape { circle, rect }

enum VlAvatarStatus { online, busy, offline }

class VlAvatar extends StatelessWidget {
  const VlAvatar({
    super.key,
    this.imageProvider,
    this.name = 'V',
    this.size = VlAvatarSize.md,
    this.shape = VlAvatarShape.circle,
    this.m3Shape,
    this.tone = VlTone.primary,
    this.status,
  });

  final ImageProvider? imageProvider;
  final String name;
  final VlAvatarSize size;
  final VlAvatarShape shape;
  final M3ShapeName? m3Shape;
  final VlTone tone;
  final VlAvatarStatus? status;

  double get _px => switch (size) {
        VlAvatarSize.sm => 24,
        VlAvatarSize.md => 32,
        VlAvatarSize.lg => 42,
        VlAvatarSize.xl => 56,
      };

  double get _fontPx => switch (size) {
        VlAvatarSize.sm => 10,
        VlAvatarSize.md => 12,
        VlAvatarSize.lg => 15,
        VlAvatarSize.xl => 20,
      };

  String get _initials {
    final clean = name.trim();
    if (clean.isEmpty) return 'V';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.vl;
    final bg = switch (tone) {
      VlTone.primary => t.primary.base,
      VlTone.secondary => t.secondary.base,
      _ => t.bgChip,
    };
    final fg = switch (tone) {
      VlTone.primary => t.primary.ink,
      VlTone.secondary => t.secondary.ink,
      _ => t.textPrimary,
    };

    Widget body;
    if (m3Shape != null) {
      body = VlShape(
        shape: m3Shape!,
        size: _px,
        tone: tone,
        variant: VlShapeVariant.solid,
        child: Text(
          _initials,
          style: TextStyle(
            color: fg,
            fontSize: _fontPx,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    } else {
      body = Container(
        width: _px,
        height: _px,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(
            shape == VlAvatarShape.circle ? _px / 2 : 0,
          ),
          image: imageProvider != null
              ? DecorationImage(image: imageProvider!, fit: BoxFit.cover)
              : null,
        ),
        alignment: Alignment.center,
        child: imageProvider == null
            ? Text(
                _initials,
                style: TextStyle(
                  color: fg,
                  fontSize: _fontPx,
                  fontWeight: FontWeight.w800,
                ),
              )
            : null,
      );
    }

    if (status == null) return body;

    final statusColor = switch (status!) {
      VlAvatarStatus.online => t.success.base,
      VlAvatarStatus.busy => t.danger.base,
      VlAvatarStatus.offline => t.textMuted,
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        body,
        Positioned(
          right: -1,
          bottom: -1,
          child: Container(
            width: _px * 0.28,
            height: _px * 0.28,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
              border: Border.all(color: t.bgBase, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
