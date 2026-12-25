import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/progress_store.dart';
import '../core/theme.dart';
import '../widgets/chunky_button.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  final ProgressStore progressStore;

  const HomeScreen({super.key, required this.progressStore});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const double _itemExtent = 122.0;
  static const int _totalDisplayLevels = 1000;

  late final ScrollController _scrollController;
  late final AnimationController _pulseController;
  bool _initialScrolled = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    widget.progressStore.addListener(_onProgressChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
  }

  void _onProgressChanged() {
    if (!_initialScrolled) {
      _scrollToCurrent(animate: false);
    }
    if (mounted) setState(() {});
  }

  void _scrollToCurrent({bool animate = false}) {
    if (!_scrollController.hasClients) return;
    _initialScrolled = true;
    final currentIdx = (widget.progressStore.currentLevel - 1)
        .clamp(0, _totalDisplayLevels - 1);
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
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _buildHeader(currentLevel),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final maxAmp =
                            math.min(constraints.maxWidth * 0.28, 105.0);

                        return ListView.builder(
                          controller: _scrollController,
                          reverse: true,
                          padding: const EdgeInsets.only(top: 24, bottom: 118),
                          itemExtent: _itemExtent,
                          itemCount: _totalDisplayLevels,
                          itemBuilder: (context, index) {
                            final level = index + 1;
                            final xCenter = constraints.maxWidth / 2;
                            final xThis = xCenter + _xOffsetFactor(index) * maxAmp;
                            final xNext = xCenter +
                                _xOffsetFactor(index + 1) * maxAmp;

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
                  ),
                ],
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom: 20,
                child: ChunkyButton(
                  height: 66,
                  borderRadius: 24,
                  depth: 7,
                  color: AppColors.orange,
                  bottomColor: AppColors.orangeDark,
                  onPressed: () => _openLevel(currentLevel),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'PLAY  LEVEL $currentLevel',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(int currentLevel) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardEdge, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/play_store_light_512.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Arrow Out',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => _scrollToCurrent(animate: true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardEdge, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.flag_rounded,
                    color: AppColors.orange,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Lvl $currentLevel',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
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

    final double nodeSize = isCurrent ? 78.0 : 62.0;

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
          top: (rowHeight - nodeSize) / 2 - (isCompleted ? 6 : 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildNode(
                nodeSize: nodeSize,
                isCompleted: isCompleted,
                isCurrent: isCurrent,
                isLocked: isLocked,
              ),
              if (isCompleted) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final filled = i < stars;
                    return Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: filled ? AppColors.starGold : AppColors.starEmpty,
                    );
                  }),
                ),
              ],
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
    final Color topColor;
    final Color bottomColor;
    final Color textColor;

    if (isCurrent) {
      topColor = AppColors.orange;
      bottomColor = AppColors.orangeDark;
      textColor = Colors.white;
    } else if (isCompleted) {
      topColor = AppColors.navy;
      bottomColor = AppColors.navyDark;
      textColor = Colors.white;
    } else {
      topColor = AppColors.lockedBg;
      bottomColor = AppColors.lockedEdge;
      textColor = AppColors.lockedText;
    }

    final nodeBody = GestureDetector(
      onTap: isLocked ? null : onTap,
      child: SizedBox(
        width: nodeSize,
        height: nodeSize + 6,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // 3D bottom lip
            Positioned(
              top: 6,
              child: Container(
                width: nodeSize,
                height: nodeSize,
                decoration: BoxDecoration(
                  color: bottomColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: bottomColor.withValues(
                        alpha: isLocked ? 0.16 : 0.30,
                      ),
                      blurRadius: isCurrent ? 16 : 10,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
              ),
            ),
            // Top circle face
            Container(
              width: nodeSize,
              height: nodeSize,
              decoration: BoxDecoration(
                color: topColor,
                shape: BoxShape.circle,
                border: isCurrent
                    ? Border.all(color: Colors.white, width: 3.5)
                    : null,
              ),
              alignment: Alignment.center,
              child: isLocked
                  ? Icon(
                      Icons.lock_rounded,
                      color: textColor,
                      size: 22,
                    )
                  : Text(
                      '$level',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w900,
                        fontSize: isCurrent ? 24 : 19,
                      ),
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
    // Because ListView has reverse: true, index+1 is visually ABOVE index.
    // Center of current row is y = rowHeight / 2; center of next row above is y = -rowHeight / 2.
    final p0 = Offset(xThis, rowHeight / 2);
    final p1 = Offset(xNext, -rowHeight / 2);
    final midY = 0.0;

    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(p0.dx, midY, p1.dx, midY, p1.dx, p1.dy);

    final paint = Paint()
      ..color = unlocked
          ? AppColors.navy.withValues(alpha: 0.28)
          : AppColors.cardEdge
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PathSegmentPainter oldDelegate) {
    return oldDelegate.xThis != xThis ||
        oldDelegate.xNext != xNext ||
        oldDelegate.rowHeight != rowHeight ||
        oldDelegate.unlocked != unlocked;
  }
}
