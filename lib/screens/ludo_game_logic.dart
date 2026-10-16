import 'dart:math';

enum LudoColor { red, blue, yellow, green }

class LudoToken {
  final int player;
  final int index;

  /// -1 = in yard
  /// 0..50 = common track (51 steps)
  /// 51..55 = home lane (5 steps)
  /// 56 = finished inside central home triangle
  int progress;

  LudoToken({required this.player, required this.index, this.progress = -1});

  bool get inYard => progress == -1;
  bool get finished => progress == 56;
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

class LudoGameLogic {
  final int playerCount;
  final Random _random;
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

  LudoGameLogic({this.playerCount = 4, int? seed})
      : assert(playerCount >= 2 && playerCount <= 4),
        _random = Random(seed) {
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
    status = 'Player ${currentPlayer + 1} rolled $rolled!';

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
      } else if (token.progress + roll <= 56) {
        result.add(token.index);
      }
    }
    return result;
  }

  int? trackIndex(LudoToken token) {
    if (token.progress < 0 || token.progress > 50) return null;
    return (startOffsets[token.player] + token.progress) % 52;
  }

  int? homeLaneIndex(LudoToken token) {
    if (token.progress < 51 || token.progress > 55) return null;
    return token.progress - 51; // Returns 0..4 steps inside home lane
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
        message: 'Invalid move. Select a valid token.',
      );
    }

    final roll = diceValue!;
    final movingPlayer = currentPlayer;
    final token = tokens[movingPlayer][tokenIndex];

    if (token.inYard) {
      token.progress = 0; // Exits yard directly onto starting square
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