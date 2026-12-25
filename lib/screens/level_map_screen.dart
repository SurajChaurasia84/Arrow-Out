import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/progress_store.dart';
import '../core/theme.dart';
import '../widgets/game_3d_button.dart';
import '../widgets/sunburst_painter.dart';
import 'game_screen.dart';

class LevelMapScreen extends StatefulWidget {
  final ProgressStore progressStore;

  const LevelMapScreen({super.key, required this.progressStore});

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen>
    with SingleTickerProviderStateMixin {
  static const double _itemExtent = 132.0;
  static const int _totalDisplayLevels = 1000;

  late final ScrollController _scrollController;
  late final AnimationController _pulseController;
  int? _lastScrolledLevel;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    widget.progressStore.addListener(_onProgressChanged);
    if (widget.progressStore.isLoaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
    }
  }

  void _onProgressChanged() {
    if (!mounted) return;
    setState(() {});
    final level = widget.progressStore.currentLevel;
    if (widget.progressStore.isLoaded && _lastScrolledLevel != level) {
      final shouldAnimate = _lastScrolledLevel != null;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToCurrent(animate: shouldAnimate),
      );
    }
  }

  void _scrollToCurrent({bool animate = false}) {
    if (!mounted || !_scrollController.hasClients) return;
    final level = widget.progressStore.currentLevel;
    _lastScrolledLevel = level;
    final currentIdx = (level - 1).clamp(0, _totalDisplayLevels - 1);
    final viewportH = _scrollController.position.viewportDimension;
    final targetOffset = (currentIdx * _itemExtent - viewportH * 0.42)
        .clamp(0.0, _scrollController.position.maxScrollExtent);

    if (animate) {
      _scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  @override
  void dispose() {
    widget.progressStore.removeListener(_onProgressChanged);
    _scrollController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _openLevel(int level) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) => GameScreen(
          initialLevel: level,
          progressStore: widget.progressStore,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  double _xOffsetFactor(int index) => math.sin(index * 0.72) * 0.62;

  @override
  Widget build(BuildContext context) {
    final currentLevel = widget.progressStore.currentLevel;

    return Scaffold(
      body: Stack(
        children: [
          // Matching HomeScreen radial blue gradient + sunburst rays
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.05),
                  radius: 0.95,
                  colors: [
                    Color(0xFF7CE8FF),
                    Color(0xFF39B5F5),
                    Color(0xFF1D8FE1),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
              child: const RepaintBoundary(
                child: CustomPaint(
                  painter: SunburstPainter(rayCount: 18),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Stack(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final maxAmp = math.min(constraints.maxWidth * 0.28, 105.0);

                    return ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      padding: const EdgeInsets.only(top: 56, bottom: 118),
                      itemExtent: _itemExtent,
                      itemCount: _totalDisplayLevels,
                      itemBuilder: (context, index) {
                        final level = index + 1;
                        final xCenter = constraints.maxWidth / 2;
                        final xThis = xCenter + _xOffsetFactor(index) * maxAmp;
                        final xNext =
                            xCenter + _xOffsetFactor(index + 1) * maxAmp;

                        return _LevelPathRow(
                          level: level,
                          isLast: index == _totalDisplayLevels - 1,
                          xThis: xThis,
                          xNext: xNext,
                          rowHeight: _itemExtent,
                          currentLevel: currentLevel,
                          stars: widget.progressStore.starsFor(level),
                          pulseAnimation: _pulseController,
                          onTap: () => _openLevel(level),
                        );
                      },
                    );
                  },
                ),

                // Top-right current level jump pill
                Positioned(
                  right: 14,
                  top: 10,
                  child: Game3DButton(
                    height: 42,
                    borderRadius: 16,
                    depth: 3,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    gradientColors: const [
                      Color(0xFFFFDF38),
                      Color(0xFFFF930F),
                    ],
                    shadowColor: const Color(0xFF9C4E00),
                    onPressed: () => _scrollToCurrent(animate: true),
                    child: Text(
                      'LVL $currentLevel',
                      style: GoogleFonts.fredoka(
                        color: const Color(0xFF111B33),
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),

                // Bottom Green 3D PLAY LEVEL button using assets/ui sprite
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: 18,
                  child: _PlayLevelSpriteButton(
                    level: currentLevel,
                    onPressed: () => _openLevel(currentLevel),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelPathRow extends StatelessWidget {
  final int level;
  final bool isLast;
  final double xThis;
  final double xNext;
  final double rowHeight;
  final int currentLevel;
  final int stars;
  final Animation<double> pulseAnimation;
  final VoidCallback onTap;

  const _LevelPathRow({
    required this.level,
    required this.isLast,
    required this.xThis,
    required this.xNext,
    required this.rowHeight,
    required this.currentLevel,
    required this.stars,
    required this.pulseAnimation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = level < currentLevel;
    final isCurrent = level == currentLevel;
    final isLocked = level > currentLevel;

    final double nodeSize = isCurrent ? 80.0 : 64.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (!isLast)
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PathSegmentPainter(
                  xThis: xThis,
                  xNext: xNext,
                  rowHeight: rowHeight,
                  unlocked: level < currentLevel,
                ),
              ),
            ),
          ),
        Positioned(
          left: xThis - nodeSize / 2,
          top: (rowHeight - nodeSize) / 2 - (isCompleted ? 15 : 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isCompleted) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final filled = i < stars;
                    final isCenter = i == 1;
                    final yOffset = isCenter ? -4.0 : 3.0;
                    final angle = i == 0 ? -0.24 : (i == 2 ? 0.24 : 0.0);

                    return Transform.translate(
                      offset: Offset(0, yOffset),
                      child: Transform.rotate(
                        angle: angle,
                        child: Icon(
                          Icons.star_rounded,
                          size: isCenter ? 26 : 21,
                          color: filled
                              ? AppColors.starGold
                              : Colors.white.withValues(alpha: 0.45),
                          shadows: filled
                              ? const [
                                  Shadow(
                                    color: Color(0xFF8A4B00),
                                    offset: Offset(0, 1.5),
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 2),
              ],
              _buildNode(
                nodeSize: nodeSize,
                isCompleted: isCompleted,
                isCurrent: isCurrent,
                isLocked: isLocked,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNode({
    required double nodeSize,
    required bool isCompleted,
    required bool isCurrent,
    required bool isLocked,
  }) {
    final List<Color> gradientColors;
    final Color shadowColor;
    final Color textColor;

    if (isCurrent) {
      gradientColors = const [Color(0xFFFFDF38), Color(0xFFFF7A00)];
      shadowColor = const Color(0xFF9C3E00);
      textColor = Colors.white;
    } else if (isCompleted) {
      gradientColors = const [Color(0xFF42A5FF), Color(0xFF1554D6)];
      shadowColor = const Color(0xFF0A2E80);
      textColor = Colors.white;
    } else {
      gradientColors = const [Color(0xFF5D89BA), Color(0xFF3A608E)];
      shadowColor = const Color(0xFF1F3859);
      textColor = const Color(0xFFDCE8FA);
    }

    final nodeBody = GestureDetector(
      onTap: isLocked ? null : onTap,
      child: Container(
        width: nodeSize,
        height: nodeSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradientColors,
          ),
          border: Border.all(
            color: isCurrent ? Colors.white : const Color(0xFF111B33),
            width: isCurrent ? 3.5 : 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: const Offset(0, 5),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isLocked ? 0.18 : 0.30),
              offset: const Offset(0, 8),
              blurRadius: 8,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Glossy top highlight
            Positioned(
              top: 4,
              left: nodeSize * 0.18,
              right: nodeSize * 0.18,
              height: nodeSize * 0.22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.55),
                      Colors.white.withValues(alpha: 0.05),
                    ],
                  ),
                ),
              ),
            ),
            if (isLocked)
              Icon(
                Icons.lock_rounded,
                color: textColor,
                size: 24,
              )
            else
              Text(
                '$level',
                style: GoogleFonts.luckiestGuy(
                  color: textColor,
                  fontSize: isCurrent ? 27 : 21,
                  shadows: [
                    Shadow(
                      color: shadowColor,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    if (!isCurrent) return nodeBody;

    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, child) {
        final scale = 1.0 + 0.065 * pulseAnimation.value;
        return Transform.scale(scale: scale, child: child);
      },
      child: nodeBody,
    );
  }
}

class _PathSegmentPainter extends CustomPainter {
  final double xThis;
  final double xNext;
  final double rowHeight;
  final bool unlocked;

  _PathSegmentPainter({
    required this.xThis,
    required this.xNext,
    required this.rowHeight,
    required this.unlocked,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p0 = Offset(xThis, rowHeight / 2);
    final p1 = Offset(xNext, -rowHeight / 2);
    const midY = 0.0;

    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(p0.dx, midY, p1.dx, midY, p1.dx, p1.dy);

    final borderPaint = Paint()
      ..color = const Color(0xFF111B33).withValues(alpha: unlocked ? 0.45 : 0.22)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14;
    canvas.drawPath(path, borderPaint);

    final innerPaint = Paint()
      ..color = unlocked
          ? const Color(0xFFFFE566)
          : Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8;
    canvas.drawPath(path, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _PathSegmentPainter oldDelegate) {
    return oldDelegate.xThis != xThis ||
        oldDelegate.xNext != xNext ||
        oldDelegate.rowHeight != rowHeight ||
        oldDelegate.unlocked != unlocked;
  }
}

class _PlayLevelSpriteButton extends StatefulWidget {
  final int level;
  final VoidCallback onPressed;

  const _PlayLevelSpriteButton({
    required this.level,
    required this.onPressed,
  });

  @override
  State<_PlayLevelSpriteButton> createState() => _PlayLevelSpriteButtonState();
}

class _PlayLevelSpriteButtonState extends State<_PlayLevelSpriteButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        setState(() => _pressed = true);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOutBack,
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            image: const DecorationImage(
              image: AssetImage('assets/ui/s2_01_805x195.png'),
              fit: BoxFit.fill,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Image.asset(
              //   'assets/ui/s1_64_75x47.png',
              //   width: 28,
              //   height: 28,
              //   fit: BoxFit.contain,
              // ),
              const SizedBox(width: 10),
              Text(
                'PLAY  LEVEL ${widget.level}',
                style: GoogleFonts.luckiestGuy(
                  color: Colors.white,
                  fontSize: 23,
                  letterSpacing: 1.2,
                  shadows: const [
                    Shadow(
                      color: Color(0xFF0E4D00),
                      offset: Offset(0, 2.5),
                      blurRadius: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
