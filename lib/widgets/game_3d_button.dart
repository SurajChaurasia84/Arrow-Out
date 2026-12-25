import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A vibrant 2D casual-game 3D glossy button with gradient fill, thick dark
/// outline, solid bottom shadow for 3D depth, top glossy highlight, and
/// press/bounce [AnimatedScale] feedback.
class Game3DButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final List<Color> gradientColors;
  final Color shadowColor;
  final Color borderColor;
  final double borderWidth;
  final double borderRadius;
  final double depth;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;

  const Game3DButton({
    super.key,
    required this.child,
    required this.onPressed,
    required this.gradientColors,
    required this.shadowColor,
    this.borderColor = const Color(0xFF111B33),
    this.borderWidth = 2.5,
    this.borderRadius = 18,
    this.depth = 5,
    this.width,
    this.height,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  });

  @override
  State<Game3DButton> createState() => _Game3DButtonState();
}

class _Game3DButtonState extends State<Game3DButton> {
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

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        if (enabled) {
          HapticFeedback.lightImpact();
          _setPressed(true);
        }
      },
      onTap: enabled
          ? () {
              _setPressed(false);
              widget.onPressed?.call();
            }
          : null,
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: widget.width,
          height: widget.height,
          transform: Matrix4.translationValues(0, _pressed ? 2.5 : 0.0, 0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: widget.gradientColors,
            ),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: widget.borderColor,
              width: widget.borderWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.shadowColor,
                offset: Offset(0, _pressed ? 2 : widget.depth),
                blurRadius: 0,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                offset: Offset(0, (_pressed ? 2 : widget.depth) + 3),
                blurRadius: 8,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(
              (widget.borderRadius - widget.borderWidth).clamp(0, 100),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Top glossy highlight strip
                Positioned(
                  top: 3,
                  left: 6,
                  right: 6,
                  height: 11,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.52),
                          Colors.white.withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: widget.padding,
                  child: widget.child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
