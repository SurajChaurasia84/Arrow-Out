import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/progress_store.dart';
import '../core/sound_fx.dart';
import '../core/theme.dart';
import '../game/board_logic.dart';
import '../game/board_painter.dart';
import '../game/generator.dart';
import '../game/models.dart';
import '../widgets/chunky_button.dart';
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
        onHome: () {
          Navigator.of(dialogCtx).pop();
          Navigator.of(context).pop();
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
        onHome: () {
          Navigator.of(dialogCtx).pop();
          Navigator.of(context).pop();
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

  @override
  Widget build(BuildContext context) {
    final allowZoom = _levelData.rows >= 9 || _levelData.cols >= 9;

    return Scaffold(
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
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          ChunkyButton(
            color: AppColors.card,
            bottomColor: AppColors.cardEdge,
            borderRadius: 16,
            depth: 4,
            padding: const EdgeInsets.all(10),
            onPressed: () => Navigator.of(context).pop(),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.navy,
              size: 24,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardEdge, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              'LEVEL $_levelNumber',
              style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const Spacer(),
          ChunkyButton(
            color: AppColors.card,
            bottomColor: AppColors.cardEdge,
            borderRadius: 16,
            depth: 4,
            padding: const EdgeInsets.all(10),
            onPressed: () => _loadLevel(_levelNumber, newVariant: true),
            child: const Icon(
              Icons.refresh_rounded,
              color: AppColors.navy,
              size: 24,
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
          ChunkyButton(
            color: AppColors.navy,
            bottomColor: AppColors.navyDark,
            borderRadius: 18,
            depth: 5,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            onPressed: _triggerHint,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lightbulb_rounded, color: AppColors.starGold, size: 22),
                SizedBox(width: 8),
                Text(
                  'HINT',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    letterSpacing: 0.7,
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
