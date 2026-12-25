import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/progress_store.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/game_3d_button.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/sunburst_painter.dart';
import 'level_map_screen.dart';

class HomeScreen extends StatefulWidget {
  final ProgressStore progressStore;

  const HomeScreen({super.key, required this.progressStore});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _playPulseController;

  @override
  void initState() {
    super.initState();
    _playPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    widget.progressStore.addListener(_onProgressChanged);
  }

  void _onProgressChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.progressStore.removeListener(_onProgressChanged);
    _playPulseController.dispose();
    super.dispose();
  }

  void _openLevelMap() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) =>
            LevelMapScreen(progressStore: widget.progressStore),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _showLobbyPopup(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFF111B33), width: 2.5),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            color: Color(0xFF111B33),
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'OK',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndExit() async {
    final exit = await ConfirmGuardDialog.show(
      context,
      title: 'EXIT GAME?',
      message: 'Are you sure you want to exit Arrow Out?',
      confirmLabel: 'EXIT',
    );
    if (exit) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final stars = widget.progressStore.totalStars;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmAndExit();
        }
      },
      child: Scaffold(
        body: Stack(
        children: [
          // Radial blue gradient background (#7CE8FF center -> #1D8FE1 edges)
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final h = constraints.maxHeight;
                final isCompact = h < 690;
                final bannerSpace = isCompact ? 38.0 : 52.0;
                // final sideBtnH = isCompact ? 74.0 : 86.0;
                final playBtnH = isCompact ? 64.0 : 74.0;
                final bottomBtnH = isCompact ? 74.0 : 84.0;
                final titleSize = isCompact ? 44.0 : 54.0;

                return Column(
                  children: [
                    // Reserved space at the very top for AdMob banner
                    SizedBox(height: bannerSpace),

                // Top Bar: Red Exit button on left, Coin/Star pill + Settings on right
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      Game3DButton(
                        width: 52,
                        height: 50,
                        borderRadius: 15,
                        depth: 4,
                        padding: EdgeInsets.zero,
                        gradientColors: const [
                          Color(0xFFFF5959),
                          Color(0xFFD91E1E),
                        ],
                        shadowColor: const Color(0xFF7E0D0D),
                        onPressed: _confirmAndExit,
                        child: const Icon(
                          Icons.exit_to_app_rounded,
                          color: Colors.white,
                          size: 28,
                          shadows: [
                            Shadow(
                              color: Color(0xFF7E0D0D),
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      _buildCoinStarPill(stars),
                      const SizedBox(width: 10),
                      Game3DButton(
                        width: 52,
                        height: 52,
                        borderRadius: 26,
                        depth: 4,
                        padding: const EdgeInsets.all(6),
                        gradientColors: const [
                          Color(0xFF4263EB),
                          Color(0xFF1D2F8F),
                        ],
                        shadowColor: const Color(0xFF0E174D),
                        onPressed: () => SettingsDialog.show(
                          context,
                          progressStore: widget.progressStore,
                        ),
                        child: Image.asset(
                          'assets/ui/s1_04_103x111.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 2),

                // Center Cartoon 3D Game Title
                _CartoonTitle(fontSize: titleSize),

                const Spacer(flex: 2),

                /*
                // Side Floating Buttons (Left: Daily Reward + Spin; Right: Shop)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SideFeatureButton(
                            height: sideBtnH,
                            label: 'DAILY\nREWARD',
                            gradientColors: const [
                              Color(0xFFFF54B0),
                              Color(0xFFBD1B85),
                            ],
                            shadowColor: const Color(0xFF6B0949),
                            icon: Image.asset(
                              'assets/ui/s1_03_113x120.png',
                              width: isCompact ? 34 : 40,
                              height: isCompact ? 34 : 40,
                              fit: BoxFit.contain,
                            ),
                            onPressed: () => _showLobbyPopup(
                              'Daily Reward',
                              'Come back each day to claim bonus rewards!',
                            ),
                          ),
                          SizedBox(height: isCompact ? 8 : 12),
                          _SideFeatureButton(
                            height: sideBtnH,
                            label: 'SPIN',
                            gradientColors: const [
                              Color(0xFFA84BFF),
                              Color(0xFF6717CB),
                            ],
                            shadowColor: const Color(0xFF39087A),
                            icon: Image.asset(
                              'assets/ui/s1_69_124x130.png',
                              width: isCompact ? 34 : 40,
                              height: isCompact ? 34 : 40,
                              fit: BoxFit.contain,
                            ),
                            onPressed: () => _showLobbyPopup(
                              'Lucky Spin',
                              'Spin the wheel for daily bonus stars!',
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      _SideFeatureButton(
                        height: sideBtnH,
                        label: 'SHOP',
                        gradientColors: const [
                          Color(0xFFFFDF38),
                          Color(0xFFFF930F),
                        ],
                        shadowColor: const Color(0xFF9C4E00),
                        icon: Image.asset(
                          'assets/ui/s1_00_134x112.png',
                          width: isCompact ? 36 : 44,
                          height: isCompact ? 36 : 44,
                          fit: BoxFit.contain,
                        ),
                        onPressed: () => _showLobbyPopup(
                          'Shop',
                          'Power-ups and themes will be available here.',
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 2),
                */

                // Main Green 3D Glossy PLAY CTA
                AnimatedBuilder(
                  animation: _playPulseController,
                  builder: (context, child) {
                    final s = 1.0 + 0.025 * _playPulseController.value;
                    return Transform.scale(scale: s, child: child);
                  },
                  child: Game3DButton(
                    width: isCompact ? 215 : 240,
                    height: playBtnH,
                    borderRadius: 28,
                    depth: 7,
                    padding: EdgeInsets.zero,
                    gradientColors: const [
                      Color(0xFF8EF022),
                      Color(0xFF2CB500),
                    ],
                    shadowColor: const Color(0xFF176600),
                    onPressed: _openLevelMap,
                    child: Text(
                      'PLAY',
                      style: GoogleFonts.luckiestGuy(
                        fontSize: isCompact ? 33 : 38,
                        color: Colors.white,
                        letterSpacing: 2.0,
                        shadows: const [
                          Shadow(
                            color: Color(0xFF145200),
                            offset: Offset(0, 3),
                            blurRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SizedBox(height: isCompact ? 14 : 22),

                // Bottom Row: 4 glossy 3D square buttons
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 0, 14, isCompact ? 10 : 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: _BottomSquareButton(
                          height: bottomBtnH,
                          label: 'MORE\nGAMES',
                          gradientColors: const [
                            Color(0xFF33A3FF),
                            Color(0xFF1154D6),
                          ],
                          shadowColor: const Color(0xFF0A2E80),
                          icon: const Icon(
                            Icons.sports_esports_rounded,
                            color: Colors.white,
                            size: 32,
                            shadows: [
                              Shadow(
                                color: Color(0xFF0A2E80),
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          onPressed: () => _showLobbyPopup(
                            'More Games',
                            'More games coming soon!',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BottomSquareButton(
                          height: bottomBtnH,
                          label: 'RATE US',
                          gradientColors: const [
                            Color(0xFFFF5CA8),
                            Color(0xFFD11B73),
                          ],
                          shadowColor: const Color(0xFF7A0940),
                          icon: const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFE135),
                            size: 36,
                            shadows: [
                              Shadow(
                                color: Color(0xFF7A0940),
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          onPressed: () => _showLobbyPopup(
                            'Rate Us',
                            'Enjoying Arrow Out? Leave us a 5-star rating!',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BottomSquareButton(
                          height: bottomBtnH,
                          label: 'PRIVACY',
                          gradientColors: const [
                            Color(0xFF8358FF),
                            Color(0xFF4D24C9),
                          ],
                          shadowColor: const Color(0xFF2B107D),
                          icon: Image.asset(
                            'assets/ui/s2_10_119x133.png',
                            width: 32,
                            height: 32,
                            fit: BoxFit.contain,
                          ),
                          onPressed: () => _showLobbyPopup(
                            'Privacy Policy',
                            'All game progress is stored locally on your device.',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BottomSquareButton(
                          height: bottomBtnH,
                          label: 'SHARE',
                          gradientColors: const [
                            Color(0xFFC147FF),
                            Color(0xFF7812C9),
                          ],
                          shadowColor: const Color(0xFF420675),
                          icon: Image.asset(
                            'assets/ui/s1_67_57x59.png',
                            width: 30,
                            height: 30,
                            fit: BoxFit.contain,
                          ),
                          onPressed: () => _showLobbyPopup(
                            'Share',
                            'Invite your friends to play Arrow Out Puzzle!',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildCoinStarPill(int stars) {
    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 4, right: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF141E3C),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFFC933), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            offset: const Offset(0, 3),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/ui/s1_20_88x94.png',
            width: 30,
            height: 30,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          Text(
            '$stars',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}

/*
class _SideFeatureButton extends StatelessWidget {
  final double height;
  final String label;
  final List<Color> gradientColors;
  final Color shadowColor;
  final Widget icon;
  final VoidCallback onPressed;

  const _SideFeatureButton({
    required this.height,
    required this.label,
    required this.gradientColors,
    required this.shadowColor,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Game3DButton(
      width: 84,
      height: height,
      borderRadius: 18,
      depth: 5,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      gradientColors: gradientColors,
      shadowColor: shadowColor,
      onPressed: onPressed,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: Center(child: icon)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              height: 1.05,
              fontWeight: FontWeight.w900,
              shadows: [
                Shadow(
                  color: Color(0xFF111B33),
                  offset: Offset(0, 1.5),
                  blurRadius: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
*/

class _BottomSquareButton extends StatelessWidget {
  final double height;
  final String label;
  final List<Color> gradientColors;
  final Color shadowColor;
  final Widget icon;
  final VoidCallback onPressed;

  const _BottomSquareButton({
    required this.height,
    required this.label,
    required this.gradientColors,
    required this.shadowColor,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Game3DButton(
      height: height,
      borderRadius: 18,
      depth: 5,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      gradientColors: gradientColors,
      shadowColor: shadowColor,
      onPressed: onPressed,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: Center(child: icon)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              height: 1.05,
              fontWeight: FontWeight.w900,
              shadows: [
                Shadow(
                  color: Color(0xFF111B33),
                  offset: Offset(0, 1.5),
                  blurRadius: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartoonTitle extends StatelessWidget {
  final double fontSize;

  const _CartoonTitle({required this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Left decorative red-orange arrow
        Positioned(
          left: -34,
          top: 32,
          child: Transform.rotate(
            angle: -0.32,
            child: const _OutlineBadgeArrow(
              color: Color(0xFFFF4B2B),
            ),
          ),
        ),
        // Right decorative purple arrow
        Positioned(
          right: -34,
          top: 46,
          child: Transform.rotate(
            angle: 0.35,
            child: const _OutlineBadgeArrow(
              color: Color(0xFFA732FF),
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _OutlinedGradientText(
              text: 'ARROW',
              fontSize: fontSize,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFEC3D), Color(0xFFFF9800)],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _OutlinedGradientText(
                    text: 'O',
                    fontSize: fontSize,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFEC3D), Color(0xFFFF9800)],
                    ),
                  ),
                  _OutlinedGradientText(
                    text: 'U',
                    fontSize: fontSize,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF7BE8FF), Color(0xFF1A96FF)],
                    ),
                  ),
                  _OutlinedGradientText(
                    text: 'T',
                    fontSize: fontSize,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFEC3D), Color(0xFFFF9800)],
                    ),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -18),
              child: _OutlinedGradientText(
                text: 'PUZZLE',
                fontSize: fontSize * 0.6,
                strokeWidth: 7,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFEC3D), Color(0xFFFF9800)],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OutlinedGradientText extends StatelessWidget {
  final String text;
  final double fontSize;
  final double strokeWidth;
  final Gradient gradient;

  const _OutlinedGradientText({
    required this.text,
    required this.fontSize,
    required this.gradient,
    this.strokeWidth = 9.5,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = GoogleFonts.luckiestGuy(
      fontSize: fontSize,
      height: 1.0,
      letterSpacing: 1.5,
    );

    return Stack(
      children: [
        // 3D drop shadow
        Transform.translate(
          offset: const Offset(0, 4),
          child: Text(
            text,
            style: baseStyle.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = strokeWidth
                ..strokeJoin = StrokeJoin.round
                ..color = const Color(0xFF0A1436),
            ),
          ),
        ),
        // Dark outline
        Text(
          text,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF10204A),
          ),
        ),
        // Gradient fill
        ShaderMask(
          shaderCallback: (bounds) => gradient.createShader(
            Rect.fromLTWH(0, 0, bounds.width, bounds.height),
          ),
          child: Text(
            text,
            style: baseStyle.copyWith(color: Colors.white),
          ),
        ),
      ],
    );
  }
}

class _OutlineBadgeArrow extends StatelessWidget {
  final Color color;

  const _OutlineBadgeArrow({required this.color});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        const Icon(
          Icons.swap_horiz_rounded,
          size: 46,
          color: Color(0xFF10204A),
        ),
        Icon(
          Icons.swap_horiz_rounded,
          size: 36,
          color: color,
        ),
      ],
    );
  }
}
