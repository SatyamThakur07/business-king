import 'dart:math';

enum LudoColor { red, green, yellow, blue }

class LudoToken {
  final int player;
  final int index;
  /// -1 = yard, 0..51 = common track progress, 52..57 = home lane, 58 = finished.
  int progress;
  LudoToken({required this.player, required this.index, this.progress = -1});

  bool get inYard => progress == -1;
  bool get finished => progress == 58;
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

/// Offline Ludo rules engine. UI is kept separate from game rules.
/// Player order and home paths are red, green, yellow, blue.
class LudoGameLogic {
  LudoGameLogic({int playerCount = 4, int? seed})
      : assert(playerCount >= 2 && playerCount <= 4),
        playerCount = playerCount,
        _random = Random(seed) {
    tokens = List.generate(
      playerCount,
          (p) => List.generate(4, (i) => LudoToken(player: p, index: i)),
    );
  }

  final int playerCount;
  final Random _random;
  late final List<List<LudoToken>> tokens;
  int currentPlayer = 0;
  int? diceValue;
  bool gameOver = false;
  int? winner;
  int consecutiveSixes = 0;
  String status = 'Roll the dice to begin!';
  final List<int> _startOffsets = const [0, 13, 26, 39];

  // Standard shared track safe squares (start squares included).
  static const Set<int> safeTrackSquares = {0, 8, 13, 21, 26, 34, 39, 47};

  int rollDice() {
    if (gameOver || diceValue != null) return diceValue ?? 1;
    diceValue = _random.nextInt(6) + 1;
    if (diceValue == 6) {
      consecutiveSixes++;
      if (consecutiveSixes >= 3) {
        diceValue = null;
        consecutiveSixes = 0;
        status = 'Three sixes! Turn skipped.';
        _advanceTurn();
        return 6;
      }
    } else {
      consecutiveSixes = 0;
    }
    status = 'Player ${currentPlayer + 1} rolled $diceValue.';
    if (legalMoves().isEmpty) {
      final rolled = diceValue!;
      diceValue = null;
      status = 'No legal move. Player ${currentPlayer + 1} skips.';
      if (rolled != 6) _advanceTurn();
      else status = 'No legal move. Roll a six again or skip.';
    }
    return diceValue ?? 1;
  }

  List<int> legalMoves() {
    final roll = diceValue;
    if (roll == null || gameOver) return [];
    final result = <int>[];
    for (final token in tokens[currentPlayer]) {
      if (token.finished) continue;
      if (token.inYard) {
        if (roll == 6) result.add(token.index);
      } else if (token.progress + roll <= 58) {
        result.add(token.index);
      }
    }
    return result;
  }

  int? trackIndex(LudoToken token) {
    if (token.progress < 0 || token.progress >= 52) return null;
    return (_startOffsets[token.player] + token.progress) % 52;
  }

  LudoMoveResult moveToken(int tokenIndex) {
    if (gameOver || diceValue == null || !legalMoves().contains(tokenIndex)) {
      return const LudoMoveResult(
        moved: false, captured: false, finishedToken: false,
        playerWon: false, message: 'That is not a legal move.',
      );
    }

    final roll = diceValue!;
    final token = tokens[currentPlayer][tokenIndex];
    if (token.inYard) {
      token.progress = 0;
    } else {
      token.progress += roll;
    }

    var captured = false;
    final landing = trackIndex(token);
    if (landing != null && !safeTrackSquares.contains(landing)) {
      for (var p = 0; p < playerCount; p++) {
        if (p == currentPlayer) continue;
        for (final enemy in tokens[p]) {
          if (trackIndex(enemy) == landing) {
            enemy.progress = -1;
            captured = true;
          }
        }
      }
    }

    final finished = token.progress == 58;
    final won = tokens[currentPlayer].every((t) => t.finished);
    if (won) {
      gameOver = true;
      winner = currentPlayer;
      status = 'Player ${currentPlayer + 1} wins!';
    } else {
      final extraTurn = roll == 6 || captured || finished;
      diceValue = null;
      if (extraTurn) {
        status = captured
            ? 'Capture! Player ${currentPlayer + 1} gets another turn.'
            : finished
            ? 'Token reached home! Roll again.'
            : 'Rolled a six! Roll again.';
      } else {
        _advanceTurn();
        status = 'Player ${currentPlayer + 1} turn. Roll the dice.';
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

  /// Returns the index in the player's six-cell home lane, or null.
  int? homeLaneIndex(LudoToken token) {
    if (token.progress < 52 || token.progress > 57) return null;
    return token.progress - 52;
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
    status = 'Roll the dice to begin!';
  }
}
