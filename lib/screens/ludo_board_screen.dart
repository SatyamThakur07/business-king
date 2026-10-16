import 'dart:math';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

enum LudoColor { red, blue, yellow, green }

class LudoToken {
  final int player;
  final int index;

  /// -1 = in yard
  /// 0..51 = common track (52 steps)
  /// 52..56 = home lane (5 steps)
  /// 57 = finished inside home triangle
  int progress;

  LudoToken({required this.player, required this.index, this.progress = -1});

  bool get inYard => progress == -1;
  bool get finished => progress == 57;
}

class LudoMoveResult {
  final bool moved;
  final bool captured;
  final bool finishedToken;
  final bool playerWon;
  final String message;

  const LudoMoveResult({
    required this.moved,
    required this.captured,
    required this.finishedToken,
    required this.playerWon,
    required this.message,
  });
}

class LudoGameEngine {
  final int playerCount;
  final Random _random = Random();
  late final List<List<LudoToken>> tokens;

  int currentPlayer = 0; // 0: Red, 1: Blue, 2: Yellow, 3: Green
  int? diceValue;
  bool gameOver = false;
  int? winner;
  int consecutiveSixes = 0;
  String status = 'Player 1 turn! Roll the dice.';

  // Standard starting track offsets for Red(0), Blue(13), Yellow(26), Green(39)
  static const List<int> startOffsets = [0, 13, 26, 39];

  // All 8 star squares on the 52-tile track are safe spots (4 colored start tiles + 4 gray stars)
  static const Set<int> safeTrackSquares = {0, 8, 13, 21, 26, 34, 39, 47};

  LudoGameEngine({this.playerCount = 4}) {
    tokens = List.generate(
      playerCount,
          (p) => List.generate(4, (i) => LudoToken(player: p, index: i)),
    );
  }

  int rollDice() {
    if (gameOver || diceValue != null) return diceValue ?? 1;

    final rolled = _random.nextInt(6) + 1;

    if (rolled == 6) {
      consecutiveSixes++;
      if (consecutiveSixes >= 3) {
        diceValue = null;
        consecutiveSixes = 0;
        _advanceTurn();
        status = '3 consecutive sixes! Turn passed to next player.';
        return rolled;
      }
    } else {
      consecutiveSixes = 0;
    }

    diceValue = rolled;
    status = 'Player ${currentPlayer + 1} rolled a $rolled!';

    if (legalMoves().isEmpty) {
      diceValue = null;
      _advanceTurn();
      status = 'No legal moves available. Next player\'s turn!';
    }

    return rolled;
  }

  List<int> legalMoves() {
    final roll = diceValue;
    if (roll == null || gameOver) return [];

    final result = <int>[];
    for (final token in tokens[currentPlayer]) {
      if (token.finished) continue;
      if (token.inYard) {
        if (roll == 6) result.add(token.index);
      } else if (token.progress + roll <= 57) {
        result.add(token.index);
      }
    }
    return result;
  }

  int? trackIndex(LudoToken token) {
    if (token.progress < 0 || token.progress > 51) return null;
    return (startOffsets[token.player] + token.progress) % 52;
  }

  LudoMoveResult moveToken(int tokenIndex) {
    if (gameOver ||
        diceValue == null ||
        tokenIndex < 0 ||
        tokenIndex >= 4 ||
        !legalMoves().contains(tokenIndex)) {
      return const LudoMoveResult(
        moved: false,
        captured: false,
        finishedToken: false,
        playerWon: false,
        message: 'Invalid move. Tap one of your highlighted pawns.',
      );
    }

    final roll = diceValue!;
    final movingPlayer = currentPlayer;
    final token = tokens[movingPlayer][tokenIndex];

    if (token.inYard) {
      token.progress = 0; // Exit yard onto start square
    } else {
      token.progress += roll;
    }

    var captured = false;
    final landing = trackIndex(token);

    // Capture logic on common track tiles (cannot capture on safe star tiles)
    if (landing != null && !safeTrackSquares.contains(landing)) {
      for (var p = 0; p < playerCount; p++) {
        if (p == movingPlayer) continue;
        for (final enemy in tokens[p]) {
          if (trackIndex(enemy) == landing) {
            enemy.progress = -1; // Send back to yard
            captured = true;
          }
        }
      }
    }

    final finished = token.finished;
    final won = tokens[movingPlayer].every((t) => t.finished);

    if (won) {
      gameOver = true;
      winner = movingPlayer;
      diceValue = null;
      status = '🎉 PLAYER ${movingPlayer + 1} WON THE GAME!';
    } else {
      final extraTurn = roll == 6 || captured || finished;
      diceValue = null;
      if (extraTurn) {
        status = captured
            ? 'Opponent pawn captured! Extra turn granted.'
            : finished
            ? 'Pawn reached home triangle! Roll again.'
            : 'Rolled a 6! Extra turn granted.';
      } else {
        _advanceTurn();
        status = 'Player ${currentPlayer + 1}\'s turn. Roll the dice!';
      }
    }

    return LudoMoveResult(
      moved: true,
      captured: captured,
      finishedToken: finished,
      playerWon: won,
      message: status,
    );
  }

  void _advanceTurn() {
    currentPlayer = (currentPlayer + 1) % playerCount;
    diceValue = null;
    consecutiveSixes = 0;
  }

  void reset() {
    for (final group in tokens) {
      for (final token in group) {
        token.progress = -1;
      }
    }
    currentPlayer = 0;
    diceValue = null;
    gameOver = false;
    winner = null;
    consecutiveSixes = 0;
    status = 'Player 1 turn to roll!';
  }
}

class LudoBoardScreen extends StatefulWidget {
  final int playerCount;
  final bool againstComputer;

  const LudoBoardScreen({
    super.key,
    this.playerCount = 4,
    this.againstComputer = true,
  });

  @override
  State<LudoBoardScreen> createState() => _LudoBoardScreenState();
}

class _LudoBoardScreenState extends State<LudoBoardScreen>
    with TickerProviderStateMixin {
  late final LudoGameEngine _game;
  bool _busy = false;

  // A fresh player per step avoids cutting off the previous click.
  Future<void> _playPawnStepSound() async {
    final player = AudioPlayer();
    try {
      player.onPlayerComplete.listen((_) {
        player.dispose();
      });
      await player.play(
        AssetSource('sounds/button_click.wav'),
        volume: 0.65,
      );
    } catch (e) {
      debugPrint('Pawn movement sound error: $e');
      await player.dispose();
    }
  }

  // Temporary visual positions used to animate pawns one tile at a time.
  final Map<String, Offset> _animatedPositions = {};

  late final AnimationController _diceController;
  late final AnimationController _pulseController;
  late final AnimationController _blinkController;

  int _diceFace = 5;
  final List<String> _chatMessages = ['Game started! Good luck all! 👋'];

  // Double Shade Metallic Color Palettes [Base Color, Highlight, Shadow]
  static const List<List<Color>> _metallicColors = [
    [Color(0xFFFF2A3A), Color(0xFFFF7582), Color(0xFF99000D)], // Red (TL)
    [Color(0xFF007BFF), Color(0xFF66B2FF), Color(0xFF004080)], // Blue (TR)
    [Color(0xFFFFC107), Color(0xFFFFE082), Color(0xFFB28700)], // Yellow (BR)
    [Color(0xFF00E676), Color(0xFF80FFC2), Color(0xFF008040)], // Green (BL)
  ];

  static const List<String> _playerNames = [
    'You',
    'Rival Bot 1',
    'Rival Bot 2',
    'Rival Bot 3',
  ];

  static const List<IconData> _playerAvatars = [
    Icons.cruelty_free,
    Icons.smart_toy,
    Icons.psychology,
    Icons.sports_esports,
  ];

  @override
  void initState() {
    super.initState();
    _game = LudoGameEngine(playerCount: widget.playerCount);

    // Background music: loops continuously while this Ludo screen is open.

    _diceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..repeat(reverse: true);
  }


  @override
  void dispose() {
    _diceController.dispose();
    _pulseController.dispose();
    _blinkController.dispose();
    super.dispose();
  }

  Future<void> _rollDice() async {
    if (_busy || _game.gameOver || _game.diceValue != null) return;

    setState(() => _busy = true);
    _diceController.repeat();

    for (var i = 0; i < 8; i++) {
      await Future.delayed(Duration(milliseconds: 50 + i * 8));
      if (!mounted) return;
      setState(() => _diceFace = Random().nextInt(6) + 1);
    }

    _diceController.stop();
    if (!mounted) return;

    setState(() {
      _diceFace = _game.rollDice();
      _busy = false;
    });

    if (widget.againstComputer &&
        _game.currentPlayer != 0 &&
        !_game.gameOver) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) _playBotTurn();
    }
  }

  Future<void> _playBotTurn() async {
    if (!mounted ||
        _busy ||
        _game.gameOver ||
        !widget.againstComputer ||
        _game.currentPlayer == 0) return;

    if (_game.diceValue == null) {
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted || _game.gameOver || _game.currentPlayer == 0) return;
      final rolled = _game.rollDice();
      setState(() => _diceFace = rolled);
    }

    final moves = _game.legalMoves();
    if (moves.isNotEmpty) {
      moves.sort((a, b) {
        final ta = _game.tokens[_game.currentPlayer][a];
        final tb = _game.tokens[_game.currentPlayer][b];
        if (ta.inYard != tb.inYard) return ta.inYard ? -1 : 1;
        return tb.progress.compareTo(ta.progress);
      });
      await _moveTokenAnimated(moves.first);
    }

    if (mounted) setState(() {});

    if (_game.currentPlayer != 0 && !_game.gameOver) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) _playBotTurn();
    }
  }

  Future<void> _tapToken(int tokenIndex) async {
    if (_busy || _game.gameOver || _game.diceValue == null) return;

    final result = await _moveTokenAnimated(tokenIndex);
    if (!result.moved || !mounted) return;

    if (widget.againstComputer &&
        _game.currentPlayer != 0 &&
        !_game.gameOver) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (mounted) _playBotTurn();
    }
  }

  String _tokenAnimationKey(int player, int tokenIndex) =>
      '${player}_$tokenIndex';

  Future<LudoMoveResult> _moveTokenAnimated(int tokenIndex) async {
    if (_busy || _game.gameOver || _game.diceValue == null) {
      return const LudoMoveResult(
        moved: false,
        captured: false,
        finishedToken: false,
        playerWon: false,
        message: 'Move unavailable.',
      );
    }

    final movingPlayer = _game.currentPlayer;
    final token = _game.tokens[movingPlayer][tokenIndex];
    final oldProgress = token.progress;

    setState(() => _busy = true);
    final result = _game.moveToken(tokenIndex);

    if (!result.moved) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            duration: const Duration(milliseconds: 800),
          ),
        );
      }
      return result;
    }

    final newProgress = token.progress;
    final key = _tokenAnimationKey(movingPlayer, tokenIndex);
    final steps = <int>[];

    // Leaving the yard places the pawn on its start tile.
    if (oldProgress < 0) {
      steps.add(0);
    } else {
      for (var progress = oldProgress + 1;
      progress <= newProgress;
      progress++) {
        steps.add(progress);
      }
    }

    // Keep the pawn at its original position before stepping through each tile.
    if (oldProgress >= 0) {
      _animatedPositions[key] = _getTokenGridOffset(
        LudoToken(
          player: movingPlayer,
          index: tokenIndex,
          progress: oldProgress,
        ),
      ) ??
          const Offset(7, 7);
    }

    if (mounted) setState(() {});

    for (final progress in steps) {
      if (!mounted) break;
      final visualToken = LudoToken(
        player: movingPlayer,
        index: tokenIndex,
        progress: progress,
      );
      _animatedPositions[key] =
          _getTokenGridOffset(visualToken) ?? const Offset(7, 7);
      setState(() {});
      // Fire sound immediately without waiting for audio startup. Exactly one
      // sound is triggered for each animated tile step.
      _playPawnStepSound();
      await Future.delayed(const Duration(milliseconds: 145));
    }

    _animatedPositions.remove(key);
    if (mounted) {
      setState(() => _busy = false);
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: [
              Color(0xFF0D286C),
              Color(0xFF040D26),
              Color(0xFF01040E),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildTopHeader(),
              const SizedBox(height: 4),
              _buildDynamicPlayerPanel(),
              const SizedBox(height: 4),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) => _buildBoardStack(),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _buildStatusBox(),
              const SizedBox(height: 6),
              _buildCenteredDiceRollControl(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        children: [
          _buildIconButton(Icons.arrow_back_ios_new_rounded, () {
            Navigator.maybePop(context);
          }),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0E3280), Color(0xFF05153B)],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF00E5FF), width: 1.5),
              boxShadow: const [
                BoxShadow(color: Color(0x6600E5FF), blurRadius: 8)
              ],
            ),
            child: const Row(
              children: [
                Icon(Icons.emoji_events_rounded,
                    color: Color(0xFFFFD700), size: 16),
                SizedBox(width: 4),
                Text(
                  'LUDO KING',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _buildCurrencyBadge(
            icon: Icons.monetization_on,
            iconColor: const Color(0xFFFFD700),
            value: '701',
          ),
          const SizedBox(width: 4),
          _buildCurrencyBadge(
            icon: Icons.diamond,
            iconColor: const Color(0xFF00E5FF),
            value: '0',
          ),
          const SizedBox(width: 4),
          _buildIconButton(Icons.chat_bubble_rounded, _openChatModal),
          const SizedBox(width: 4),
          _buildIconButton(Icons.refresh_rounded, () {
            setState(() => _game.reset());
          }),
        ],
      ),
    );
  }

  Widget _buildCurrencyBadge({
    required IconData icon,
    required Color iconColor,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF07122A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF1B3163)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 14),
          const SizedBox(width: 3),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: const Color(0xFF0B1F4A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF1E3A75)),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 4),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _buildDynamicPlayerPanel() {
    final active = _game.currentPlayer;
    final total = widget.playerCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Row(
        children: List.generate(total, (p) {
          final isTurn = active == p && !_game.gameOver;
          final color = _metallicColors[p][0];

          return Expanded(
            child: AnimatedBuilder(
              animation: _blinkController,
              builder: (context, child) {
                final blinkAlpha = isTurn
                    ? (0.4 + _blinkController.value * 0.6)
                    : 1.0;
                final borderGlow = isTurn
                    ? const Color(0xFFFFD700)
                    : Colors.white12;

                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: isTurn
                        ? color.withValues(alpha: 0.25 * blinkAlpha)
                        : const Color(0xFF071536),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: borderGlow.withValues(alpha: isTurn ? blinkAlpha : 0.3),
                      width: isTurn ? 2.5 : 1,
                    ),
                    boxShadow: isTurn
                        ? [
                      BoxShadow(
                        color: const Color(0xFFFFD700)
                            .withValues(alpha: 0.6 * blinkAlpha),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ]
                        : [],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: Icon(
                          _playerAvatars[p],
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isTurn ? 'TURN' : 'P${p + 1}',
                              style: TextStyle(
                                color: isTurn
                                    ? const Color(0xFFFFD700)
                                    : Colors.white38,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _playerNames[p],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isTurn)
                        Icon(
                          Icons.play_arrow_rounded,
                          color: const Color(0xFFFFD700)
                              .withValues(alpha: blinkAlpha),
                          size: 18,
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBoardStack() {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFEA9F),
            Color(0xFFD4AF37),
            Color(0xFF8B6508),
            Color(0xFFFFEA9F),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0xDD000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x6600E5FF),
            blurRadius: 8,
            spreadRadius: -2,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CustomPaint(
            painter: _LudoBoardPainter(
              colors: _metallicColors,
              activePlayer: _game.currentPlayer,
              pulse: _pulseController.value,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cell = constraints.maxWidth / 15;
                final pawnWidgets = <Widget>[];

                // Map to group pawns landing on the same tile
                final Map<String, List<_TokenRef>> tileGroups = {};

                for (var p = 0; p < _game.playerCount; p++) {
                  for (final token in _game.tokens[p]) {
                    final gridPos =
                        _animatedPositions[_tokenAnimationKey(p, token.index)] ??
                            _getTokenGridOffset(token);
                    if (gridPos == null) continue;

                    final key = '${gridPos.dx.toStringAsFixed(1)}_${gridPos.dy.toStringAsFixed(1)}';
                    tileGroups.putIfAbsent(key, () => []).add(_TokenRef(player: p, token: token, pos: gridPos));
                  }
                }

                // Render pawns arranged in a mini grid when multiple exist on the same tile
                tileGroups.forEach((key, group) {
                  final count = group.length;

                  for (var i = 0; i < count; i++) {
                    final ref = group[i];
                    final isLegal =
                        _game.legalMoves().contains(ref.token.index) &&
                            _game.currentPlayer == ref.player &&
                            !_game.gameOver;

                    double subScale = 0.82;
                    double offsetX = 0.09;
                    double offsetY = 0.09;

                    if (count > 1) {
                      final columns = count <= 4 ? 2 : (count <= 9 ? 3 : 4);
                      final rows = (count / columns).ceil();
                      subScale = (0.88 / columns).clamp(0.20, 0.52).toDouble();
                      final col = i % columns;
                      final row = i ~/ columns;
                      final gridWidth = columns * subScale;
                      final gridHeight = rows * subScale;
                      offsetX = (1.0 - gridWidth) / 2 + col * subScale;
                      offsetY = (1.0 - gridHeight) / 2 + row * subScale;
                    }

                    pawnWidgets.add(
                      Positioned(
                        left: (ref.pos.dx + offsetX) * cell,
                        top: (ref.pos.dy + offsetY) * cell,
                        width: cell * subScale,
                        height: cell * subScale,
                        child: GestureDetector(
                          onTap: () => _tapToken(ref.token.index),
                          child: _PawnWidget(
                            colors: _metallicColors[ref.player],
                            isHighlighted: isLegal,
                            pulse: _pulseController.value,
                          ),
                        ),
                      ),
                    );
                  }
                });

                return Stack(children: pawnWidgets);
              },
            ),
          ),
        ),
      ),
    );
  }

  Offset? _getTokenGridOffset(LudoToken token) {
    if (token.inYard) {
      const yardCenters = [
        Offset(1, 1),
        Offset(10, 1),
        Offset(10, 10),
        Offset(1, 10),
      ];
      const offsets = [
        Offset(0.5, 0.5),
        Offset(2.5, 0.5),
        Offset(0.5, 2.5),
        Offset(2.5, 2.5),
      ];
      final base = yardCenters[token.player];
      final off = offsets[token.index];
      return Offset(base.dx + off.dx, base.dy + off.dy);
    }

    if (token.progress == 57) {
      return const Offset(7, 7); // Center Home Triangle
    }

    if (token.progress >= 52) {
      final step = token.progress - 52; // 0..4 steps inside home lane
      switch (token.player) {
        case 0:
          return Offset(1.0 + step, 7.0); // Red home lane
        case 1:
          return Offset(7.0, 1.0 + step); // Blue home lane
        case 2:
          return Offset(13.0 - step, 7.0); // Yellow home lane
        default:
          return Offset(7.0, 13.0 - step); // Green home lane
      }
    }

    final globalTrack =
        (LudoGameEngine.startOffsets[token.player] + token.progress) % 52;
    return _getOuterTrackCell(globalTrack);
  }

  Offset _getOuterTrackCell(int index) {
    const path = <Offset>[
      Offset(1, 6), Offset(2, 6), Offset(3, 6), Offset(4, 6), Offset(5, 6),
      Offset(6, 5), Offset(6, 4), Offset(6, 3), Offset(6, 2), Offset(6, 1), Offset(6, 0),
      Offset(7, 0),
      Offset(8, 0), Offset(8, 1), Offset(8, 2), Offset(8, 3), Offset(8, 4), Offset(8, 5),
      Offset(9, 6), Offset(10, 6), Offset(11, 6), Offset(12, 6), Offset(13, 6), Offset(14, 6),
      Offset(14, 7),
      Offset(14, 8), Offset(13, 8), Offset(12, 8), Offset(11, 8), Offset(10, 8), Offset(9, 8),
      Offset(8, 9), Offset(8, 10), Offset(8, 11), Offset(8, 12), Offset(8, 13), Offset(8, 14),
      Offset(7, 14),
      Offset(6, 14), Offset(6, 13), Offset(6, 12), Offset(6, 11), Offset(6, 10), Offset(6, 9),
      Offset(5, 8), Offset(4, 8), Offset(3, 8), Offset(2, 8), Offset(1, 8), Offset(0, 8),
      Offset(0, 7), Offset(0, 6),
    ];
    return path[index % path.length];
  }

  Widget _buildStatusBox() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF091638),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF1E3A70)),
      ),
      child: Text(
        _game.status,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildCenteredDiceRollControl() {
    final canRoll = !_busy && !_game.gameOver && _game.diceValue == null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF061330),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFF1E3870), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 3D Metal Dice
              _Metal3DDice(
                value: _busy ? _diceFace : (_game.diceValue ?? _diceFace),
              ),
              const SizedBox(width: 14),
              // Premium dark metallic roll button matching the reference
              Expanded(
                child: GestureDetector(
                  onTap: canRoll ? _rollDice : null,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: canRoll
                            ? [
                          const Color(0xFF777777),
                          const Color(0xFF414141),
                          const Color(0xFF242424),
                        ]
                            : [
                          Colors.grey.shade700,
                          Colors.grey.shade800,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: canRoll
                            ? const Color(0xFFD6D6D6)
                            : Colors.grey.shade600,
                        width: 2,
                      ),
                      boxShadow: canRoll
                          ? [
                        BoxShadow(
                          color: const Color(0xFFFFD45A)
                              .withValues(alpha: 0.32),
                          blurRadius: 12,
                          spreadRadius: 1,
                        )
                      ]
                          : [],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.casino, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          _busy
                              ? 'ROLLING...'
                              : _game.diceValue != null
                              ? 'TAP PAWN'
                              : 'ROLL DICE',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            shadows: [
                              Shadow(
                                color: Colors.black45,
                                blurRadius: 4,
                                offset: Offset(1, 2),
                              )
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.casino, color: Colors.white, size: 22),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openChatModal() {
    final TextEditingController textController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF091636),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: SizedBox(
                height: 380,
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.chat_bubble_rounded,
                            color: Color(0xFF00E5FF)),
                        const SizedBox(width: 8),
                        const Text(
                          'IN-GAME CHAT',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon:
                          const Icon(Icons.close, color: Colors.white54),
                          onPressed: () => Navigator.pop(sheetContext),
                        )
                      ],
                    ),
                    const Divider(color: Colors.white12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          '👍 Good luck!',
                          '😂 Oops!',
                          '🔥 Well played!',
                          '🚀 Hurry up!',
                          '🎉 Winner!'
                        ].map((phrase) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              backgroundColor: const Color(0xFF142B5C),
                              label: Text(
                                phrase,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 11),
                              ),
                              onPressed: () {
                                setState(() => _chatMessages.add('You: $phrase'));
                                setSheetState(() {});
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _chatMessages.length,
                        itemBuilder: (context, i) {
                          final msg = _chatMessages[i];
                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF11254A),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              msg,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13),
                            ),
                          );
                        },
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: textController,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Type your message...',
                              hintStyle:
                              const TextStyle(color: Colors.white38),
                              filled: true,
                              fillColor: const Color(0xFF050E24),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.send_rounded,
                              color: Color(0xFF00E5FF)),
                          onPressed: () {
                            if (textController.text.trim().isNotEmpty) {
                              setState(() {
                                _chatMessages.add(
                                    'You: ${textController.text.trim()}');
                              });
                              textController.clear();
                              setSheetState(() {});
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TokenRef {
  final int player;
  final LudoToken token;
  final Offset pos;

  _TokenRef({required this.player, required this.token, required this.pos});
}

class _PawnWidget extends StatelessWidget {
  final List<Color> colors;
  final bool isHighlighted;
  final double pulse;

  const _PawnWidget({
    required this.colors,
    this.isHighlighted = false,
    this.pulse = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: isHighlighted
          ? BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.yellow.withValues(alpha: 0.5 + pulse * 0.4),
            blurRadius: 10,
            spreadRadius: 3,
          ),
        ],
      )
          : null,
      child: CustomPaint(
        painter: _PawnPainter(colors: colors),
      ),
    );
  }
}

class _PawnPainter extends CustomPainter {
  final List<Color> colors;
  _PawnPainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final baseColor = colors[0];

    // Shadow
    canvas.drawOval(
      Rect.fromLTWH(w * 0.15, h * 0.75, w * 0.7, h * 0.22),
      Paint()..color = Colors.black54,
    );

    // Skirt base
    final baseRect = Rect.fromLTWH(w * 0.1, h * 0.6, w * 0.8, h * 0.35);
    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [colors[1], baseColor, colors[2]],
      ).createShader(baseRect);
    canvas.drawOval(baseRect, basePaint);

    // Neck cone
    final neckPath = Path()
      ..moveTo(w * 0.25, h * 0.65)
      ..lineTo(w * 0.35, h * 0.35)
      ..lineTo(w * 0.65, h * 0.35)
      ..lineTo(w * 0.75, h * 0.65)
      ..close();
    canvas.drawPath(neckPath, basePaint);

    // Sphere Head
    final headCenter = Offset(w * 0.5, h * 0.3);
    final headRadius = w * 0.32;
    final headRect = Rect.fromCircle(center: headCenter, radius: headRadius);
    final headPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.4),
        radius: 0.8,
        colors: [Colors.white, colors[1], baseColor, colors[2]],
      ).createShader(headRect);
    canvas.drawCircle(headCenter, headRadius, headPaint);

    // Highlight dot
    canvas.drawCircle(
      Offset(w * 0.42, h * 0.22),
      headRadius * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant _PawnPainter oldDelegate) => true;
}

class _LudoBoardPainter extends CustomPainter {
  final List<List<Color>> colors;
  final int activePlayer;
  final double pulse;

  _LudoBoardPainter({
    required this.colors,
    required this.activePlayer,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 15;

    // Premium silver metallic track tiles with bevels and reflections
    for (var r = 0; r < 15; r++) {
      for (var c = 0; c < 15; c++) {
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        final tile = RRect.fromRectAndRadius(
          rect.deflate(cell * 0.025),
          Radius.circular(cell * 0.045),
        );
        canvas.drawRRect(
          tile.shift(Offset(cell * 0.025, cell * 0.04)),
          Paint()..color = const Color(0x55000000),
        );
        canvas.drawRRect(
          tile,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF3F5F8),
                Color(0xFFCDD4DE),
                Color(0xFFFDFEFF),
              ],
              stops: [0.0, 0.34, 0.72, 1.0],
            ).createShader(rect),
        );
        canvas.drawRRect(
          tile,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = cell * 0.035
            ..color = const Color(0xFF8C9AAA),
        );
        canvas.drawLine(
          Offset(rect.left + cell * 0.10, rect.top + cell * 0.08),
          Offset(rect.right - cell * 0.10, rect.top + cell * 0.08),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.92)
            ..strokeWidth = cell * 0.035,
        );
      }
    }

    // Double Shade Metallic Yards
    _drawMetallicYard(canvas, cell, 0, 0, colors[0]); // Red TL
    _drawMetallicYard(canvas, cell, 9, 0, colors[1]); // Blue TR
    _drawMetallicYard(canvas, cell, 9, 9, colors[2]); // Yellow BR
    _drawMetallicYard(canvas, cell, 0, 9, colors[3]); // Green BL

    // Home Paths
    _drawHomePath(canvas, cell, 0, colors[0]);
    _drawHomePath(canvas, cell, 1, colors[1]);
    _drawHomePath(canvas, cell, 2, colors[2]);
    _drawHomePath(canvas, cell, 3, colors[3]);

    // Colored Start Star Tiles (Safe Points)
    _drawStarTile(canvas, cell, 1, 6, colors[0][0]);
    _drawStarTile(canvas, cell, 8, 1, colors[1][0]);
    _drawStarTile(canvas, cell, 13, 8, colors[2][0]);
    _drawStarTile(canvas, cell, 6, 13, colors[3][0]);

    // Gray Star Tiles (Safe Points)
    _drawGreyStarTile(canvas, cell, 2, 8);
    _drawGreyStarTile(canvas, cell, 6, 2);
    _drawGreyStarTile(canvas, cell, 12, 6);
    _drawGreyStarTile(canvas, cell, 8, 12);

    // Center Home Triangles
    _drawCenterTriangles(canvas, cell);
  }

  void _drawMetallicYard(
      Canvas canvas, double cell, int x, int y, List<Color> colorShades) {
    final outer = Rect.fromLTWH(x * cell, y * cell, 6 * cell, 6 * cell);
    final outerRRect = RRect.fromRectAndRadius(
        outer.deflate(cell * 0.025), Radius.circular(cell * 0.20));

    // Deep cast shadow and polished gold perimeter
    canvas.drawRRect(
      outerRRect.shift(Offset(0, cell * 0.09)),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.12),
    );
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3BC), Color(0xFFD6A437),
            Color(0xFFFFE99C), Color(0xFF8A6117), Color(0xFFFFD96A)],
        ).createShader(outer),
    );

    final body = outer.deflate(cell * 0.13);
    final bodyRRect = RRect.fromRectAndRadius(
        body, Radius.circular(cell * 0.17));
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorShades[1], colorShades[0], colorShades[2], colorShades[0]],
          stops: const [0.0, 0.30, 0.76, 1.0],
        ).createShader(body),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(body.left + cell * 0.08, body.top + cell * 0.05,
              body.width - cell * 0.16, body.height * 0.19),
          Radius.circular(cell * 0.12)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.36),
            Colors.white.withValues(alpha: 0.01)],
        ).createShader(body),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body.deflate(cell * 0.07),
          Radius.circular(cell * 0.14)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.055
        ..color = Colors.white.withValues(alpha: 0.72),
    );

    // Recessed ivory platform for four pawns
    final inner = Rect.fromLTWH((x + 1.0) * cell, (y + 1.0) * cell,
        4 * cell, 4 * cell);
    final innerRRect = RRect.fromRectAndRadius(inner, Radius.circular(cell * 0.28));
    canvas.drawRRect(innerRRect.shift(Offset(0, cell * 0.055)),
        Paint()..color = const Color(0x66000000));
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF6F1E8),
            Color(0xFFD9DEE5), Color(0xFFFFFFFF)],
        ).createShader(inner),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(inner.deflate(cell * 0.06),
          Radius.circular(cell * 0.23)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.045
        ..color = colorShades[2].withValues(alpha: 0.85),
    );
  }

  void _drawHomePath(
      Canvas canvas, double cell, int player, List<Color> colorShades) {
    for (var i = 0; i < 5; i++) {
      late int r, c;
      switch (player) {
        case 0: r = 7; c = 1 + i; break;
        case 1: r = 1 + i; c = 7; break;
        case 2: r = 7; c = 13 - i; break;
        default: r = 13 - i; c = 7;
      }
      final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
      final tile = RRect.fromRectAndRadius(rect.deflate(cell * 0.025),
          Radius.circular(cell * 0.045));
      canvas.drawRRect(tile, Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [colorShades[1], colorShades[0], colorShades[2]],
        ).createShader(rect));
      canvas.drawRRect(tile, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.04
        ..color = Colors.white.withValues(alpha: 0.82));
      canvas.drawLine(Offset(rect.left + cell * 0.12, rect.top + cell * 0.08),
          Offset(rect.right - cell * 0.12, rect.top + cell * 0.08),
          Paint()..color = Colors.white.withValues(alpha: 0.8)
            ..strokeWidth = cell * 0.035);
    }
  }

  void _drawStarTile(Canvas canvas, double cell, int c, int r, Color color) {
    final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
    canvas.drawRect(rect, Paint()..color = color);

    final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
    _drawStar(canvas, center, cell * 0.35, Colors.white);
  }

  void _drawGreyStarTile(Canvas canvas, double cell, int c, int r) {
    final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
    canvas.drawCircle(
      center,
      cell * 0.38,
      Paint()..color = const Color(0xFFCFD8DC),
    );
    _drawStar(canvas, center, cell * 0.32, const Color(0xFF455A64));
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -pi / 2 + i * pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
      final p =
      Offset(center.dx + cos(angle) * r, center.dy + sin(angle) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawCenterTriangles(Canvas canvas, double cell) {
    final center = Offset(7.5 * cell, 7.5 * cell);
    final topL = Offset(6 * cell, 6 * cell);
    final topR = Offset(9 * cell, 6 * cell);
    final botR = Offset(9 * cell, 9 * cell);
    final botL = Offset(6 * cell, 9 * cell);

    void triangle(Offset a, Offset b, Offset c, List<Color> shade) {
      final path = Path()..moveTo(center.dx, center.dy)
        ..lineTo(a.dx, a.dy)..lineTo(b.dx, b.dy)..close();
      final bounds = Rect.fromLTRB(
        min(a.dx, min(b.dx, c.dx)) - cell * 0.4,
        min(a.dy, min(b.dy, c.dy)) - cell * 0.4,
        max(a.dx, max(b.dx, c.dx)) + cell * 0.4,
        max(a.dy, max(b.dy, c.dy)) + cell * 0.4,
      );
      canvas.drawPath(path, Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [shade[1], shade[0], shade[2]],
        ).createShader(bounds));
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.045
        ..color = Colors.white.withValues(alpha: 0.55));
    }

    triangle(topL, topR, center, colors[1]); // Blue
    triangle(topR, botR, center, colors[2]); // Yellow
    triangle(botR, botL, center, colors[3]); // Green
    triangle(botL, topL, center, colors[0]); // Red
    canvas.drawCircle(center, cell * 0.045,
        Paint()..color = const Color(0xFFFFE9A0));
  }

  @override
  bool shouldRepaint(covariant _LudoBoardPainter oldDelegate) => true;
}

class _Metal3DDice extends StatelessWidget {
  final int value;
  const _Metal3DDice({required this.value});

  @override
  Widget build(BuildContext context) {
    const pips = <int, List<Alignment>>{
      1: [Alignment.center],
      2: [Alignment(-0.5, -0.5), Alignment(0.5, 0.5)],
      3: [Alignment(-0.5, -0.5), Alignment.center, Alignment(0.5, 0.5)],
      4: [
        Alignment(-0.5, -0.5),
        Alignment(0.5, -0.5),
        Alignment(-0.5, 0.5),
        Alignment(0.5, 0.5)
      ],
      5: [
        Alignment(-0.5, -0.5),
        Alignment(0.5, -0.5),
        Alignment.center,
        Alignment(-0.5, 0.5),
        Alignment(0.5, 0.5)
      ],
      6: [
        Alignment(-0.5, -0.55),
        Alignment(0.5, -0.55),
        Alignment(-0.5, 0),
        Alignment(0.5, 0),
        Alignment(-0.5, 0.55),
        Alignment(0.5, 0.55)
      ],
    };

    return Container(
      width: 52,
      height: 52,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            Color(0xFFECEFF4),
            Color(0xFFB0B8C5),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFD700), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 6,
            offset: Offset(2, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          for (final align in pips[value.clamp(1, 6)]!)
            Align(
              alignment: align,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF11151C),
                ),
              ),
            ),
        ],
      ),
    );
  }
}