import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme.dart';
import 'confetti_overlay.dart';
import 'game_3d_button.dart';

class WinDialog extends StatefulWidget {
  final int levelNumber;
  final int stars;
  final VoidCallback onNextLevel;
  final VoidCallback onMap;
  final VoidCallback onHome;

  const WinDialog({
    super.key,
    required this.levelNumber,
    required this.stars,
    required this.onNextLevel,
    required this.onMap,
    required this.onHome,
  });

  @override
  State<WinDialog> createState() => _WinDialogState();
}

class _WinDialogState extends State<WinDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ConfettiOverlay()),
        Center(
          child: ScaleTransition(
            scale: CurvedAnimation(
              parent: _controller,
              curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return _ResultDialogCard(
                  title: 'LEVEL CLEARED!',
                  subtitle: 'Level ${widget.levelNumber}',
                  starsEarned: widget.stars,
                  starAnimProgress: _controller.value,
                  primaryLabel: 'NEXT LEVEL',
                  primaryGradient: const [Color(0xFF8EF022), Color(0xFF2CB500)],
                  primaryShadow: const Color(0xFF176600),
                  onPrimary: widget.onNextLevel,
                  onHome: widget.onHome,
                  onMap: widget.onMap,
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class RetryDialog extends StatelessWidget {
  final int levelNumber;
  final VoidCallback onRetry;
  final VoidCallback onMap;
  final VoidCallback onHome;

  const RetryDialog({
    super.key,
    required this.levelNumber,
    required this.onRetry,
    required this.onMap,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _ResultDialogCard(
        title: 'OUT OF HEARTS!',
        subtitle: 'Level $levelNumber',
        starsEarned: 0,
        starAnimProgress: 1.0,
        primaryLabel: 'TRY AGAIN',
        primaryGradient: const [Color(0xFFFF6D3B), Color(0xFFD63D1C)],
        primaryShadow: const Color(0xFF8C2109),
        onPrimary: onRetry,
        onHome: onHome,
        onMap: onMap,
      ),
    );
  }
}

class _ResultDialogCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final int starsEarned;
  final double starAnimProgress;
  final String primaryLabel;
  final List<Color> primaryGradient;
  final Color primaryShadow;
  final VoidCallback onPrimary;
  final VoidCallback onHome;
  final VoidCallback onMap;

  const _ResultDialogCard({
    required this.title,
    required this.subtitle,
    required this.starsEarned,
    required this.starAnimProgress,
    required this.primaryLabel,
    required this.primaryGradient,
    required this.primaryShadow,
    required this.onPrimary,
    required this.onHome,
    required this.onMap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 316,
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        decoration: BoxDecoration(
          image: const DecorationImage(
            image: AssetImage('assets/ui/s1_56_242x301.png'),
            fit: BoxFit.fill,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.30),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.luckiestGuy(
                color: Colors.white,
                fontSize: 26,
                letterSpacing: 0.8,
                shadows: const [
                  Shadow(
                    color: Color(0xFF1E3A6D),
                    offset: Offset(0, 2),
                    blurRadius: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              subtitle,
              style: GoogleFonts.fredoka(
                color: AppColors.navyMuted,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            _CurvedStarsRow(
              starsEarned: starsEarned,
              animProgress: starAnimProgress,
            ),
            const SizedBox(height: 22),
            Game3DButton(
              width: 205,
              height: 48,
              borderRadius: 18,
              depth: 4,
              padding: EdgeInsets.zero,
              gradientColors: primaryGradient,
              shadowColor: primaryShadow,
              onPressed: onPrimary,
              child: Text(
                primaryLabel,
                style: GoogleFonts.luckiestGuy(
                  color: Colors.white,
                  fontSize: 18,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _HomeAndMapRow(onHome: onHome, onMap: onMap),
          ],
        ),
      ),
    );
  }
}

class _CurvedStarsRow extends StatelessWidget {
  final int starsEarned;
  final double animProgress;

  const _CurvedStarsRow({
    required this.starsEarned,
    required this.animProgress,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(3, (i) {
          final isCenter = i == 1;
          final earned = i < starsEarned;
          final start = 0.25 + i * 0.18;
          final end = (start + 0.32).clamp(0.0, 1.0);
          final t = ((animProgress - start) / (end - start)).clamp(0.0, 1.0);
          final pop = earned ? Curves.easeOutBack.transform(t) : 1.0;

          final yOffset = isCenter ? -6.0 : 8.0;
          final angle = i == 0 ? -0.22 : (i == 2 ? 0.22 : 0.0);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Transform.translate(
              offset: Offset(0, yOffset),
              child: Transform.rotate(
                angle: angle,
                child: Transform.scale(
                  scale: pop,
                  child: Icon(
                    Icons.star_rounded,
                    size: isCenter ? 64 : 46,
                    color: earned
                        ? AppColors.starGold
                        : const Color(0xFFA2BCE3),
                    shadows: earned
                        ? const [
                            Shadow(
                              color: Color(0xFF9E5A00),
                              offset: Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _HomeAndMapRow extends StatelessWidget {
  final VoidCallback onHome;
  final VoidCallback onMap;

  const _HomeAndMapRow({required this.onHome, required this.onMap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Game3DButton(
            height: 48,
            borderRadius: 16,
            depth: 4,
            padding: EdgeInsets.zero,
            gradientColors: const [Color(0xFFFFFFFF), Color(0xFFE4ECFF)],
            shadowColor: const Color(0xFFB5C7EE),
            onPressed: onHome,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/ui/s1_02_136x126.png',
                  width: 22,
                  height: 22,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 6),
                Text(
                  'HOME',
                  style: GoogleFonts.fredoka(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Game3DButton(
            height: 48,
            borderRadius: 16,
            depth: 4,
            padding: EdgeInsets.zero,
            gradientColors: const [Color(0xFFFFDF38), Color(0xFFFF930F)],
            shadowColor: const Color(0xFF9C4E00),
            onPressed: onMap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/ui/s2_15_130x92.png',
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 6),
                Text(
                  'MAP',
                  style: GoogleFonts.fredoka(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
