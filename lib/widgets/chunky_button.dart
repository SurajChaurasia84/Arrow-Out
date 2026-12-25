import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ChunkyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color color;
  final Color bottomColor;
  final double borderRadius;
  final double depth;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;

  const ChunkyButton({
    super.key,
    required this.child,
    required this.onPressed,
    required this.color,
    required this.bottomColor,
    this.borderRadius = 20,
    this.depth = 6,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    this.width,
    this.height,
  });

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onPressed == null) return;
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final offset = _pressed ? widget.depth : 0.0;

    return GestureDetector(
      onTapDown: (_) {
        if (enabled) {
          HapticFeedback.lightImpact();
          _setPressed(true);
        }
      },
      onTapUp: (_) {
        _setPressed(false);
        if (enabled) widget.onPressed?.call();
      },
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Solid bottom 3D lip
              Positioned.fill(
                top: widget.depth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: widget.bottomColor,
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    boxShadow: [
                      BoxShadow(
                        color: widget.bottomColor.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                ),
              ),
              // Top face
              AnimatedContainer(
                duration: const Duration(milliseconds: 70),
                curve: Curves.easeOut,
                transform: Matrix4.translationValues(0, offset, 0),
                margin: EdgeInsets.only(bottom: widget.depth),
                width: widget.width,
                height: widget.height != null
                    ? widget.height! - widget.depth
                    : null,
                padding: widget.padding,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                ),
                alignment: Alignment.center,
                child: widget.child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
