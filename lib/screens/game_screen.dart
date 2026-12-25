import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/progress_store.dart';
import '../core/sound_fx.dart';
import '../core/theme.dart';
import '../game/board_logic.dart';
import '../game/board_painter.dart';
import '../game/generator.dart';
import '../game/models.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/game_3d_button.dart';
import '../widgets/game_dialogs.dart';

class GameScreen extends StatefulWidget {
  final int initialLevel;
  final ProgressStore progressStore;

  const GameScreen({
    super.key,
    required this.initialLevel,
    required this.progressStore,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late int _levelNumber;
  int _variant = DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF;
  late LevelData _levelData;
  late List<ArrowPiece> _activeArrows;
  int _hearts = 3;
  int? _hintArrowId;
  bool _finished = false;

  // Animations
  late final AnimationController _entryController;
  late final AnimationController _hintController;
  late final Ticker _ticker;

  final List<_ActiveExitAnim> _exiting = [];
  _ActiveBlockedAnim? _blocked;
  Duration _lastTick = Duration.zero;

  final TransformationController _transformController =
      TransformationController();

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _ticker = createTicker(_onTick)..start();
    _loadLevel(widget.initialLevel);
  }

  void _loadLevel(int level, {bool newVariant = false}) {
    if (newVariant) {
      _variant = (_variant + 1) & 0x7FFFFFFF;
      if (_variant == 0) _variant = 1;
    }
    _levelNumber = level;
    _levelData = LevelGenerator.generate(level, variant: _variant);
    _activeArrows = List<ArrowPiece>.from(_levelData.arrows);
    _hearts = 3;
    _hintArrowId = null;
    _finished = false;
    _exiting.clear();
    _blocked = null;
    _transformController.value = Matrix4.identity();
    _hintController.stop();
    _entryController.forward(from: 0);
    setState(() {});
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;

    if (_exiting.isEmpty && _blocked == null) return;

    var changed = false;
    for (var i = _exiting.length - 1; i >= 0; i--) {
      _exiting[i].progress += dt / 0.34;
      changed = true;
      if (_exiting[i].progress >= 1.0) {
        _exiting.removeAt(i);
      }
    }

    if (_blocked != null) {
      _blocked!.progress += dt / 0.38;
      changed = true;
      if (_blocked!.progress >= 1.0) {
        _blocked = null;
      }
    }

    if (changed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _entryController.dispose();
    _hintController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _handleBoardTap(TapUpDetails details, double cellSize) {
    if (_finished) return;
    final hit = BoardLogic.hitTestArrow(
      details.localPosition,
      cellSize,
      _activeArrows,
      _levelData.rows,
      _levelData.cols,
    );
    if (hit == null) return;

    final occupied = <GridPoint>{
      for (final a in _activeArrows) ...a.cells,
    };

    if (BoardLogic.canArrowEscape(
      hit,
      occupied,
      _levelData.rows,
      _levelData.cols,
    )) {
      HapticFeedback.lightImpact();
      SoundFx.instance.playEscape();
      setState(() {
        _activeArrows.removeWhere((a) => a.id == hit.id);
        if (_hintArrowId == hit.id) {
          _hintArrowId = null;
          _hintController.stop();
        }
        _exiting.add(_ActiveExitAnim(arrow: hit));
      });

      if (_activeArrows.isEmpty) {
        _onWin();
      }
    } else {
      HapticFeedback.heavyImpact();
      SoundFx.instance.playBlocked();
      setState(() {
        _hearts = math.max(0, _hearts - 1);
        _blocked = _ActiveBlockedAnim(arrowId: hit.id);
      });

      if (_hearts == 0) {
        _onOutOfHearts();
      }
    }
  }

  Future<void> _onWin() async {
    _finished = true;
    final stars = _hearts.clamp(1, 3);
    await widget.progressStore.recordWin(_levelNumber, stars);
    HapticFeedback.mediumImpact();
    SoundFx.instance.playWin();

    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogCtx, _, _) => WinDialog(
        levelNumber: _levelNumber,
        stars: stars,
        onNextLevel: () {
          Navigator.of(dialogCtx).pop();
          _loadLevel(_levelNumber + 1, newVariant: true);
        },
        onMap: () {
          Navigator.of(dialogCtx).pop();
          Navigator.of(context).pop();
        },
        onHome: () {
          Navigator.of(dialogCtx).pop();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }

  Future<void> _onOutOfHearts() async {
    _finished = true;
    SoundFx.instance.playGameOver();
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogCtx, _, _) => RetryDialog(
        levelNumber: _levelNumber,
        onRetry: () {
          Navigator.of(dialogCtx).pop();
          _loadLevel(_levelNumber, newVariant: true);
        },
        onMap: () {
          Navigator.of(dialogCtx).pop();
          Navigator.of(context).pop();
        },
        onHome: () {
          Navigator.of(dialogCtx).pop();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }

  void _triggerHint() {
    if (_finished || _activeArrows.isEmpty) return;
    final id = BoardLogic.findHintArrowId(
      _activeArrows,
      _levelData.rows,
      _levelData.cols,
    );
    if (id == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _hintArrowId = id;
    });
    _hintController.repeat();
  }

  Future<void> _confirmAndLeave() async {
    if (_finished) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final leave = await ConfirmGuardDialog.show(
      context,
      title: 'GO BACK?',
      message: 'Your current level progress will be lost.',
      confirmLabel: 'LEAVE',
    );
    if (leave && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final allowZoom = _levelData.rows >= 9 || _levelData.cols >= 9;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmAndLeave();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildHeartsRow(),
            const SizedBox(height: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cellSize = math
                          .min(
                            constraints.maxWidth / _levelData.cols,
                            constraints.maxHeight / _levelData.rows,
                          )
                          .clamp(12.0, 68.0);
                      final boardW = cellSize * _levelData.cols;
                      final boardH = cellSize * _levelData.rows;

                      final boardCanvas = RepaintBoundary(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) => _handleBoardTap(d, cellSize),
                          child: AnimatedBuilder(
                            animation: Listenable.merge([
                              _entryController,
                              _hintController,
                            ]),
                            builder: (context, _) {
                              return CustomPaint(
                                size: Size(boardW, boardH),
                                painter: BoardPainter(
                                  rows: _levelData.rows,
                                  cols: _levelData.cols,
                                  validCells: _levelData.validCells,
                                  cellSize: cellSize,
                                  activeArrows: _activeArrows,
                                  exitingArrows: _exiting
                                      .map((e) => ExitingArrowState(
                                            arrow: e.arrow,
                                            progress: e.progress,
                                          ))
                                      .toList(growable: false),
                                  blockedArrow: _blocked == null
                                      ? null
                                      : BlockedArrowState(
                                          arrowId: _blocked!.arrowId,
                                          progress: _blocked!.progress,
                                        ),
                                  hintArrowId: _hintArrowId,
                                  hintPulse: _hintController.value,
                                  entryProgress: _entryController.value,
                                ),
                              );
                            },
                          ),
                        ),
                      );

                      if (!allowZoom) {
                        return boardCanvas;
                      }

                      return InteractiveViewer(
                        transformationController: _transformController,
                        minScale: 1.0,
                        maxScale: 3.0,
                        boundaryMargin: const EdgeInsets.all(60),
                        child: Center(child: boardCanvas),
                      );
                    },
                  ),
                ),
              ),
            ),
            _buildBottomControls(),
            const SizedBox(height: 14),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Game3DButton(
            key: const Key('game_back_button'),
            width: 48,
            height: 48,
            borderRadius: 15,
            depth: 4,
            padding: const EdgeInsets.all(10),
            gradientColors: const [Color(0xFFFFFFFF), Color(0xFFE4ECFF)],
            shadowColor: const Color(0xFFB5C7EE),
            onPressed: _confirmAndLeave,
            child: Image.asset(
              'assets/ui/s1_76_67x77.png',
              fit: BoxFit.contain,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF111B33), width: 2.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFFD6E2FF),
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              'LEVEL $_levelNumber',
              style: GoogleFonts.fredoka(
                color: AppColors.navy,
                fontWeight: FontWeight.w700,
                fontSize: 18,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const Spacer(),
          Game3DButton(
            width: 48,
            height: 48,
            borderRadius: 15,
            depth: 4,
            padding: const EdgeInsets.all(8),
            gradientColors: const [Color(0xFFFFFFFF), Color(0xFFE4ECFF)],
            shadowColor: const Color(0xFFB5C7EE),
            onPressed: () => _loadLevel(_levelNumber, newVariant: true),
            child: Image.asset(
              'assets/ui/s2_08_130x116.png',
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeartsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final alive = i < _hearts;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: AnimatedScale(
            scale: alive ? 1.0 : 0.82,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: Icon(
              alive ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: alive ? AppColors.orange : AppColors.lockedEdge,
              size: 30,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildBottomControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Game3DButton(
            borderRadius: 20,
            depth: 5,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            gradientColors: const [Color(0xFF4263EB), Color(0xFF1D2F8F)],
            shadowColor: const Color(0xFF0E174D),
            onPressed: _triggerHint,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lightbulb_rounded,
                  color: AppColors.starGold,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'HINT',
                  style: GoogleFonts.luckiestGuy(
                    color: Colors.white,
                    fontSize: 18,
                    letterSpacing: 1.0,
                    shadows: const [
                      Shadow(
                        color: Color(0xFF0E174D),
                        offset: Offset(0, 1.5),
                      ),
                    ],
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

class _ActiveExitAnim {
  final ArrowPiece arrow;
  double progress = 0.0;

  _ActiveExitAnim({required this.arrow});
}

class _ActiveBlockedAnim {
  final int arrowId;
  double progress = 0.0;

  _ActiveBlockedAnim({required this.arrowId});
}
