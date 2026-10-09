import 'dart:math';
import 'package:flutter/material.dart';
import 'ludo_game_logic.dart';

class LudoBoardScreen extends StatefulWidget {
  final int playerCount;
  final bool againstComputer;

  const LudoBoardScreen({
    super.key,
    this.playerCount = 4,
    this.againstComputer = false,
  });

  @override
  State<LudoBoardScreen> createState() => _LudoBoardScreenState();
}

class _LudoBoardScreenState extends State<LudoBoardScreen> with TickerProviderStateMixin {
  late final LudoGameLogic _game;
  bool _busy = false;
  late final AnimationController _diceController;
  late final AnimationController _turnPulse;
  int _diceFace = 1;
  // Player order: RED (top-left), GREEN (top-right), YELLOW (bottom-right), BLUE (bottom-left).
  static const _colors = [
    Color(0xFFE91E2B),
    Color(0xFF00A651),
    Color(0xFFFFD600),
    Color(0xFF159DE8),
  ];
  static const _names = ['RED', 'GREEN', 'YELLOW', 'BLUE'];

  @override
  void initState() {
    super.initState();
    _game = LudoGameLogic(playerCount: widget.playerCount);
    _diceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 720));
    _turnPulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 650))..repeat(reverse: true);
  }

  Color _color(int p) => _colors[p % _colors.length];

  Future<void> _roll() async {
    if (_busy || _game.gameOver || _game.diceValue != null) return;
    setState(() => _busy = true);
    _diceController.repeat();
    for (var i = 0; i < 10; i++) {
      await Future.delayed(Duration(milliseconds: 55 + i * 7));
      if (!mounted) return;
      setState(() => _diceFace = Random().nextInt(6) + 1);
    }
    _diceController.stop();
    if (!mounted) return;
    setState(() {
      _game.rollDice();
      _diceFace = _game.diceValue ?? _diceFace;
      _busy = false;
    });
    if (widget.againstComputer && _game.currentPlayer == 1 && !_game.gameOver) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      _playComputerTurn();
    }
  }

  void _playComputerTurn() {
    if (_game.diceValue == null) {
      _game.rollDice();
      _diceFace = _game.diceValue ?? _diceFace;
    }
    final moves = _game.legalMoves();
    if (moves.isNotEmpty) {
      // Basic AI preference: leave yard first, then capture, then advance furthest.
      moves.sort((a, b) {
        final ta = _game.tokens[1][a];
        final tb = _game.tokens[1][b];
        if (ta.inYard != tb.inYard) return ta.inYard ? -1 : 1;
        return tb.progress.compareTo(ta.progress);
      });
      _game.moveToken(moves.first);
    }
    setState(() {});
    if (widget.againstComputer && _game.currentPlayer == 1 && !_game.gameOver) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) _playComputerTurn();
      });
    }
  }

  void _tapToken(int tokenIndex) {
    if (_busy || _game.gameOver || _game.diceValue == null) return;
    final result = _game.moveToken(tokenIndex);
    setState(() {});
    if (!result.moved) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result.message), duration: const Duration(milliseconds: 800),
      ));
      return;
    }
    if (widget.againstComputer && _game.currentPlayer == 1 && !_game.gameOver) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) _playComputerTurn();
      });
    }
  }

  @override
  void dispose() {
    _diceController.dispose();
    _turnPulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final legal = _game.legalMoves();
    return Scaffold(
      backgroundColor: const Color(0xFF10152D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF181E3A),
        foregroundColor: Colors.white,
        title: const Text('LUDO KING', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.4)),
        actions: [
          IconButton(
            tooltip: 'Restart game',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: _confirmRestart,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            _turnPanel(),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: AnimatedBuilder(
                      animation: _turnPulse,
                      builder: (context, child) => _buildBoard(),
                    ),
                  ),
                ),
              ),
            ),
            _statusPanel(),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
              child: Row(
                children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFC857), width: 2),
                      boxShadow: const [BoxShadow(color: Color(0x336C42D8), blurRadius: 14)],
                    ),
                    child: _MetalDiceFace(
                      value: _busy ? _diceFace : (_game.diceValue ?? _diceFace),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _busy || _game.gameOver || _game.diceValue != null ? null : _roll,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFC857),
                        foregroundColor: const Color(0xFF10152D),
                        disabledBackgroundColor: Colors.white24,
                        minimumSize: const Size(0, 60),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(_busy ? 'ROLLING...' : _game.gameOver ? 'GAME OVER' : _game.diceValue == null ? 'ROLL DICE' : 'CHOOSE A TOKEN',
                          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .7)),
                    ),
                  ),
                ],
              ),
            ),
            if (legal.isNotEmpty && !_game.gameOver)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: legal.map((index) => ElevatedButton(
                    onPressed: () => _tapToken(index),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _color(_game.currentPlayer),
                      foregroundColor: _game.currentPlayer == 2 ? Colors.black : Colors.white,
                    ),
                    child: Text('Move ${_names[_game.currentPlayer]} ${index + 1}'),
                  )).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _turnPanel() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: List.generate(widget.playerCount, (p) {
          final active = p == _game.currentPlayer && !_game.gameOver;
          final completed = _game.tokens[p].where((t) => t.finished).length;
          return Expanded(
            child: AnimatedBuilder(
              animation: _turnPulse,
              builder: (context, child) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                decoration: BoxDecoration(
                  color: active ? _color(p).withValues(alpha: .25) : const Color(0xFF1B2038),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: active ? Color.lerp(_color(p), Colors.white, _turnPulse.value * .48)! : Colors.white12, width: active ? 2 + _turnPulse.value * 1.8 : 1),
                  boxShadow: active ? [BoxShadow(color: _color(p).withValues(alpha: .20 + _turnPulse.value * .30), blurRadius: 8 + _turnPulse.value * 12, spreadRadius: _turnPulse.value * 1.5)] : const [],
                ),
                child: Column(children: [
                  CircleAvatar(radius: 10, backgroundColor: _color(p),
                      child: Text('${p + 1}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900,
                          color: p == 2 ? Colors.black : Colors.white))),
                  const SizedBox(height: 4),
                  Text(widget.againstComputer && p == 1 ? 'CPU' : _names[p],
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                  Text('$completed/4 home', style: const TextStyle(color: Color(0xFFB7BCD2), fontSize: 9)),
                ]),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _statusPanel() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2038),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        _game.gameOver ? '🏆 Player ${(_game.winner ?? 0) + 1} wins!' : _game.status,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildBoard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = min(constraints.maxWidth, constraints.maxHeight);
        return Center(
          child: SizedBox(
            width: side,
            height: side,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF1A8), Color(0xFFB87C18), Color(0xFFFFE48A), Color(0xFF70430C)],
                ),
                borderRadius: BorderRadius.circular(5),
                boxShadow: const [
                  BoxShadow(color: Color(0xAA000000), blurRadius: 18, offset: Offset(0, 7)),
                  BoxShadow(color: Color(0x55FFFFFF), blurRadius: 5, spreadRadius: 1),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: CustomPaint(
                  painter: _LudoBoardPainter(_colors, _game.currentPlayer, _turnPulse.value),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cell = constraints.maxWidth / 15;
                      final tokens = <Widget>[];
                      for (var p = 0; p < widget.playerCount; p++) {
                        for (final token in _game.tokens[p]) {
                          final point = _tokenGrid(token);
                          if (point == null) continue;
                          tokens.add(Positioned(
                            left: point.dx * cell + cell * .12,
                            top: point.dy * cell + cell * .12,
                            width: cell * .76,
                            height: cell * .76,
                            child: _MetalPawn(color: _color(p), number: token.index + 1, size: cell * .76),
                          ));
                        }
                      }
                      return Stack(clipBehavior: Clip.none, children: tokens);
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Offset? _tokenGrid(LudoToken token) {
    if (token.inYard) {
      const yards = [
        [1.5, 1.5], [10.5, 1.5], [10.5, 10.5], [1.5, 10.5],
      ];
      const offsets = [[0,0], [2,0], [0,2], [2,2]];
      final yard = yards[token.player];
      final off = offsets[token.index];
      return Offset(yard[0] + off[0], yard[1] + off[1]);
    }
    if (token.progress == 58) {
      const homes = [Offset(7,7), Offset(7,7), Offset(7,7), Offset(7,7)];
      return homes[token.player];
    }
    if (token.progress >= 52) {
      final lane = _homeLane(token.player, token.progress - 52);
      return Offset(lane.$1.toDouble(), lane.$2.toDouble());
    }
    final track = _trackCell((_startOffset(token.player) + token.progress) % 52);
    return Offset(track.$1.toDouble(), track.$2.toDouble());
  }

  int _startOffset(int p) => [0, 13, 26, 39][p];

  (int, int) _homeLane(int p, int i) {
    switch (p) {
      case 0: return (1 + i, 7);
      case 1: return (7, 1 + i);
      case 2: return (13 - i, 7);
      default: return (7, 13 - i);
    }
  }

  (int, int) _trackCell(int index) {
    // 52 cells around the outside of a 15x15 board.
    const path = <(int, int)>[
      (1,6),(2,6),(3,6),(4,6),(5,6),(6,5),(6,4),(6,3),(6,2),(6,1),(6,0),
      (7,0),(8,0),(8,1),(8,2),(8,3),(8,4),(8,5),(9,6),(10,6),(11,6),(12,6),(13,6),(14,7),
      (13,8),(12,8),(11,8),(10,8),(9,8),(8,9),(8,10),(8,11),(8,12),(8,13),(8,14),
      (7,14),(6,14),(6,13),(6,12),(6,11),(6,10),(6,9),(5,8),(4,8),(3,8),(2,8),(1,8),(0,7),
      (0,6),(0,5),(0,4),(0,3),
    ];
    return path[index % path.length];
  }

  Future<void> _confirmRestart() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restart game?'),
        content: const Text('Current progress will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('RESTART')),
        ],
      ),
    );
    if (yes == true && mounted) setState(() => _game.reset());
  }
}

class _MetalPawn extends StatelessWidget {
  final Color color;
  final int number;
  final double size;
  const _MetalPawn({required this.color, required this.number, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: size, height: size, child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: <Widget>[
      Positioned(bottom: 0, child: Container(width: size * .78, height: size * .25, decoration: BoxDecoration(
        shape: BoxShape.circle, color: color.withValues(alpha: .8), border: Border.all(color: Colors.white70, width: 1),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(0, 2))],))),
      Positioned(top: size * .03, child: Container(width: size * .70, height: size * .88, decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, color.withValues(alpha: .95), color, Color.lerp(color, Colors.black, .42)!]),
        borderRadius: BorderRadius.only(topLeft: Radius.circular(size * .42), topRight: Radius.circular(size * .42), bottomLeft: Radius.circular(size * .22), bottomRight: Radius.circular(size * .22)),
        border: Border.all(color: const Color(0xFFE9F2FF), width: size * .055),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4, offset: Offset(1, 2))],),
          child: Center(child: Container(width: size * .43, height: size * .43, decoration: BoxDecoration(
              shape: BoxShape.circle, gradient: RadialGradient(colors: [Color.lerp(color, Colors.white, .65)!, color, Color.lerp(color, Colors.black, .3)!]),
              border: Border.all(color: Colors.white, width: size * .045)), child: Center(child: Text('$number', style: TextStyle(color: Colors.white, fontSize: size * .22, fontWeight: FontWeight.w900, shadows: const [Shadow(color: Colors.black54, blurRadius: 2)]))),))),
      )]));
  }
}

class _LudoBoardPainter extends CustomPainter {
  final List<Color> colors;
  final int activePlayer;
  final double pulse;
  _LudoBoardPainter(this.colors, this.activePlayer, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 15;
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), Color(0xFFF0F2F6), Color(0xFFD9DEE7)],
    ).createShader(bounds));

    // White grid tiles in the cross-shaped track.
    for (var r = 0; r < 15; r++) {
      for (var c = 0; c < 15; c++) {
        if (!((r >= 6 && r <= 8) || (c >= 6 && c <= 8))) continue;
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        canvas.drawRect(rect, Paint()..color = Colors.white);
        canvas.drawRect(rect, Paint()
          ..color = const Color(0xFF9AA3AF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(.7, cell * .025));
      }
    }

    // Quadrants match the supplied reference image.
    _yard(canvas, cell, 0, 0, colors[0], activePlayer == 0);
    _yard(canvas, cell, 9, 0, colors[1], activePlayer == 1);
    _yard(canvas, cell, 9, 9, colors[2], activePlayer == 2);
    _yard(canvas, cell, 0, 9, colors[3], activePlayer == 3);

    _homeLane(canvas, cell, 0, colors[0]);
    _homeLane(canvas, cell, 1, colors[1]);
    _homeLane(canvas, cell, 2, colors[2]);
    _homeLane(canvas, cell, 3, colors[3]);

    // Safe tiles with star markings.
    const safeCells = [(2, 6), (6, 2), (8, 12), (12, 8)];
    for (final spot in safeCells) {
      final center = Offset((spot.$1 + .5) * cell, (spot.$2 + .5) * cell);
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final angle = -pi / 2 + i * pi / 5;
        final radius = i.isEven ? cell * .34 : cell * .15;
        final point = Offset(center.dx + cos(angle) * radius, center.dy + sin(angle) * radius);
        if (i == 0) { star.moveTo(point.dx, point.dy); } else { star.lineTo(point.dx, point.dy); }
      }
      star.close();
      canvas.drawPath(star, Paint()..color = const Color(0xFF68717F)..style = PaintingStyle.stroke..strokeWidth = max(1, cell * .045));
    }

    // Entry arrows, one in each player's colour.
    _arrow(canvas, cell, const Offset(1.5, 7.5), -pi / 2, colors[0]);
    _arrow(canvas, cell, const Offset(7.5, 1.5), 0, colors[1]);
    _arrow(canvas, cell, const Offset(13.5, 7.5), pi / 2, colors[2]);
    _arrow(canvas, cell, const Offset(7.5, 13.5), pi, colors[3]);

    // Metallic centre triangles: top green, right yellow, bottom blue, left red.
    final center = Offset(7.5 * cell, 7.5 * cell);
    final corners = [Offset(6 * cell, 6 * cell), Offset(9 * cell, 6 * cell), Offset(9 * cell, 9 * cell), Offset(6 * cell, 9 * cell)];
    final centerColors = [colors[1], colors[2], colors[3], colors[0]];
    for (var i = 0; i < 4; i++) {
      final path = Path()..moveTo(center.dx, center.dy)..lineTo(corners[i].dx, corners[i].dy)..lineTo(corners[(i + 1) % 4].dx, corners[(i + 1) % 4].dy)..close();
      final rect = Rect.fromPoints(corners[i], corners[(i + 1) % 4]);
      canvas.drawPath(path, Paint()..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(centerColors[i], Colors.white, .38)!, centerColors[i], Color.lerp(centerColors[i], Colors.black, .24)!],
      ).createShader(rect));
      canvas.drawPath(path, Paint()..color = const Color(0xFF7D8795)..style = PaintingStyle.stroke..strokeWidth = max(.7, cell * .025));
    }

    // Fine metallic outline.
    canvas.drawRect(bounds, Paint()
      ..shader = const LinearGradient(colors: [Color(0xFFE5E9F0), Color(0xFF555D69), Color(0xFFFFF5CF)]).createShader(bounds)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1, cell * .055));
  }

  void _yard(Canvas canvas, double cell, int x, int y, Color color, bool active) {
    final rect = Rect.fromLTWH(x * cell, y * cell, 6 * cell, 6 * cell);
    final shine = active ? (.22 + pulse * .40) : .22;
    canvas.drawRect(rect, Paint()..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color.lerp(color, Colors.white, active ? shine : .30)!, color, Color.lerp(color, Colors.black, .26)!],
    ).createShader(rect));
    if (active) {
      canvas.drawRect(rect, Paint()
        ..color = Color.lerp(color, Colors.white, .42 + pulse * .35)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(2, cell * (.12 + pulse * .08)));
    }
    final inner = Rect.fromLTWH((x + 1) * cell, (y + 1) * cell, 4 * cell, 4 * cell);
    canvas.drawRect(inner, Paint()..color = Colors.white);
    canvas.drawRect(inner, Paint()..color = const Color(0xFFB5BDC8)..style = PaintingStyle.stroke..strokeWidth = max(1, cell * .035));
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 2; c++) {
        final center = Offset((x + 2 + c * 2) * cell, (y + 2 + r * 2) * cell);
        canvas.drawCircle(center, cell * .36, Paint()..color = color.withValues(alpha: .13));
        canvas.drawCircle(center, cell * .33, Paint()..shader = RadialGradient(colors: [Color.lerp(color, Colors.white, .55)!, color, Color.lerp(color, Colors.black, .22)!]).createShader(Rect.fromCircle(center: center, radius: cell * .33)));
      }
    }
  }

  void _homeLane(Canvas canvas, double cell, int player, Color color) {
    for (var i = 0; i < 6; i++) {
      late int r, c;
      switch (player) {
        case 0: r = 7; c = i; break;
        case 1: r = i; c = 7; break;
        case 2: r = 7; c = 14 - i; break;
        default: r = 14 - i; c = 7;
      }
      final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
      canvas.drawRect(rect, Paint()..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(color, Colors.white, .28)!, color, Color.lerp(color, Colors.black, .20)!],
      ).createShader(rect));
      canvas.drawRect(rect, Paint()..color = const Color(0xFF89919C)..style = PaintingStyle.stroke..strokeWidth = max(.7, cell * .025));
    }
  }

  void _arrow(Canvas canvas, double cell, Offset gridCenter, double angle, Color color) {
    final center = Offset(gridCenter.dx * cell, gridCenter.dy * cell);
    final path = Path()..moveTo(0, -cell * .30)..lineTo(cell * .25, cell * .02)..lineTo(cell * .10, cell * .02)..lineTo(cell * .10, cell * .27)..lineTo(-cell * .10, cell * .27)..lineTo(-cell * .10, cell * .02)..lineTo(-cell * .25, cell * .02)..close();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawShadow(path, Colors.black38, 2, true);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(path, Paint()..color = Colors.white70..style = PaintingStyle.stroke..strokeWidth = max(.6, cell * .025));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LudoBoardPainter oldDelegate) => oldDelegate.activePlayer != activePlayer || oldDelegate.pulse != pulse || oldDelegate.colors != colors;
}

class _MetalDiceFace extends StatelessWidget {
  final int value;
  const _MetalDiceFace({required this.value});

  @override
  Widget build(BuildContext context) {
    const pipPositions = <int, List<Alignment>>{
      1: [Alignment.center],
      2: [Alignment(-.48, -.48), Alignment(.48, .48)],
      3: [Alignment(-.48, -.48), Alignment.center, Alignment(.48, .48)],
      4: [Alignment(-.48, -.48), Alignment(.48, -.48), Alignment(-.48, .48), Alignment(.48, .48)],
      5: [Alignment(-.48, -.48), Alignment(.48, -.48), Alignment.center, Alignment(-.48, .48), Alignment(.48, .48)],
      6: [Alignment(-.48, -.52), Alignment(.48, -.52), Alignment(-.48, 0), Alignment(.48, 0), Alignment(-.48, .52), Alignment(.48, .52)],
    };
    final safeValue = value.clamp(1, 6);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFE8ECF2), Color(0xFFB9C1CC), Color(0xFFFFFFFF)]),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFF777F8B), width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 5, offset: Offset(2, 3)), BoxShadow(color: Color(0xAAFFFFFF), blurRadius: 3, offset: Offset(-1, -1))],
      ),
      child: Stack(children: [
        for (final alignment in pipPositions[safeValue]!)
          Align(alignment: alignment, child: Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFF454B54), Color(0xFF050608)]), boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 1, offset: Offset(1, 1))]))),
      ]),
    );
  }
}
