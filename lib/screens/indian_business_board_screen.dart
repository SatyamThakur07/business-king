import 'dart:math';
import 'package:flutter/material.dart';

class IndianBusinessBoardScreen extends StatefulWidget {
  final int playerCount;
  final List<String> playerNames;
  final bool againstComputer;

  const IndianBusinessBoardScreen({
    super.key,
    required this.playerCount,
    required this.playerNames,
    this.againstComputer = false,
  });

  @override
  State<IndianBusinessBoardScreen> createState() =>
      _IndianBusinessBoardScreenState();
}

class _IndianBusinessBoardScreenState extends State<IndianBusinessBoardScreen> {
  static const saffron = Color(0xFFFF9933);
  static const green = Color(0xFF138808);
  static const navy = Color(0xFF102442);
  final Random _random = Random();

  // 34 positions: state tiles use independent Indian prices.
  final List<_IndianTile> _tiles = const [
    _IndianTile('START', 0, Icons.flag_rounded, special: 'start'),
    _IndianTile('HIMACHAL', 700, Icons.terrain_rounded, group: 0),
    _IndianTile('PUNJAB', 850, Icons.agriculture_rounded, group: 0),
    _IndianTile('UNO', 0, Icons.style_rounded, special: 'uno'),
    _IndianTile('HARYANA', 900, Icons.agriculture_rounded, group: 0),
    _IndianTile('CHANCE', 0, Icons.casino_rounded, special: 'chance'),
    _IndianTile('RAJASTHAN', 1100, Icons.fort_rounded, group: 1),
    _IndianTile('GUJARAT', 1250, Icons.factory_rounded, group: 1),
    _IndianTile('MAHARASHTRA', 1450, Icons.location_city_rounded, group: 1),
    _IndianTile('CHANCE', 0, Icons.casino_rounded, special: 'chance'),
    _IndianTile('GOA', 1300, Icons.beach_access_rounded, group: 2),
    _IndianTile('PARTY HOUSE', 1700, Icons.celebration_rounded, special: 'party'),
    _IndianTile('GO BONUS', 0, Icons.currency_rupee_rounded, special: 'bonus'),
    _IndianTile('ROADWAYS', 1600, Icons.directions_bus_rounded, special: 'road'),
    _IndianTile('KARNATAKA', 1550, Icons.computer_rounded, group: 2),
    _IndianTile('UNO', 0, Icons.style_rounded, special: 'uno'),
    _IndianTile('KERALA', 1500, Icons.forest_rounded, group: 2),
    _IndianTile('TAMIL NADU', 1750, Icons.temple_hindu_rounded, group: 3),
    _IndianTile('TRAVELLING', 0, Icons.train_rounded, special: 'travel'),
    _IndianTile('JAIL', 0, Icons.lock_rounded, special: 'jail'),
    _IndianTile('TELANGANA', 1850, Icons.apartment_rounded, group: 3),
    _IndianTile('AIRWAYS', 1900, Icons.flight_rounded, special: 'air'),
    _IndianTile('ANDHRA', 1650, Icons.waves_rounded, group: 3),
    _IndianTile('ODISHA', 1200, Icons.temple_buddhist_rounded, group: 4),
    _IndianTile('WEST BENGAL', 1800, Icons.tram_rounded, group: 4),
    _IndianTile('BIHAR', 1050, Icons.account_balance_rounded, group: 4),
    _IndianTile('JHARKHAND', 1150, Icons.forest_rounded, group: 4),
    _IndianTile('WATERWAYS', 1400, Icons.directions_boat_rounded, special: 'water'),
    _IndianTile('ASSAM', 1350, Icons.local_florist_rounded, group: 5),
    _IndianTile('SIKKIM', 1000, Icons.landscape_rounded, group: 5),
    _IndianTile('UTTAR PRADESH', 2000, Icons.account_balance_rounded, group: 5),
    _IndianTile('SATELLITE', 0, Icons.satellite_alt_rounded, special: 'satellite'),
    _IndianTile('MADHYA PRADESH', 1500, Icons.park_rounded, group: 5),
    _IndianTile('RAILWAYS', 1750, Icons.train_rounded, special: 'rail'),
  ];

  late List<int> _positions;
  late List<int> _money;
  late List<int> _owners;
  late List<int> _jailTurns;
  int _current = 0;
  int _dice = 1;
  bool _rolling = false;
  String _message = 'Roll the dice to begin your journey across India.';

  @override
  void initState() {
    super.initState();
    _positions = List<int>.filled(widget.playerCount, 0);
    _money = List<int>.filled(widget.playerCount, 10000);
    _owners = List<int>.filled(_tiles.length, -1);
    _jailTurns = List<int>.filled(widget.playerCount, 0);
  }

  bool get _isBotTurn =>
      widget.againstComputer && _current == widget.playerCount - 1;

  Future<void> _rollDice() async {
    if (_rolling || _jailTurns[_current] > 0) {
      if (_jailTurns[_current] > 0) {
        setState(() {
          _jailTurns[_current]--;
          _message = '${_name(_current)} is in jail. Turns left: ${_jailTurns[_current]}';
          if (_jailTurns[_current] == 0) _nextTurn();
        });
      }
      return;
    }
    setState(() {
      _rolling = true;
      _dice = _random.nextInt(6) + 1;
    });
    await Future.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    final old = _positions[_current];
    final next = (old + _dice) % _tiles.length;
    setState(() {
      _positions[_current] = next;
      if (old + _dice >= _tiles.length) {
        _money[_current] += 1500;
      }
      _message = '${_name(_current)} moved to ${_tiles[next].name}.';
    });
    await _landOnTile(next);
    if (!mounted) return;
    setState(() => _rolling = false);
    if (_isBotTurn) {
      await Future.delayed(const Duration(milliseconds: 650));
      if (mounted) _rollDice();
    }
  }

  Future<void> _landOnTile(int position) async {
    final tile = _tiles[position];
    if (tile.special == 'start') {
      setState(() => _message = '${_name(_current)} landed on START.');
    } else if (tile.special == 'jail') {
      setState(() {
        _jailTurns[_current] = 2;
        _message = '${_name(_current)} landed in JAIL for 2 turns.';
      });
    } else if (tile.special == 'chance') {
      final outcomes = [
        ('Festival bonus +₹500', 500),
        ('Road tax −₹350', -350),
        ('Tourism reward +₹700', 700),
        ('Repair cost −₹500', -500),
      ];
      final outcome = outcomes[_random.nextInt(outcomes.length)];
      setState(() {
        _money[_current] = max(0, _money[_current] + outcome.$2);
        _message = 'CHANCE: ${outcome.$1}';
      });
    } else if (tile.special == 'uno') {
      final amount = _random.nextBool() ? 300 : -250;
      setState(() {
        _money[_current] = max(0, _money[_current] + amount);
        _message = amount > 0 ? 'UNO reward +₹$amount' : 'UNO fee −₹${amount.abs()}';
      });
    } else if (tile.special == 'bonus') {
      setState(() {
        _money[_current] += 750;
        _message = 'GO BONUS: +₹750';
      });
    } else if (tile.special == 'travel') {
      setState(() {
        _money[_current] = max(0, _money[_current] - 300);
        _message = 'TRAVELLING: paid ₹300 duty.';
      });
    } else if (tile.price > 0) {
      final owner = _owners[position];
      if (owner == -1 && !_isBotTurn && _money[_current] >= tile.price) {
        final buy = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Buy ${tile.name}?'),
            content: Text('Price: ₹${tile.price}\nRent: ₹${_rent(tile)}'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('SKIP')),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('BUY')),
            ],
          ),
        );
        if (buy == true && mounted && _money[_current] >= tile.price) {
          setState(() {
            _money[_current] -= tile.price;
            _owners[position] = _current;
            _message = '${_name(_current)} bought ${tile.name} for ₹${tile.price}.';
          });
        }
      } else if (owner == -1 && _isBotTurn && _money[_current] >= tile.price) {
        setState(() {
          _money[_current] -= tile.price;
          _owners[position] = _current;
          _message = 'Computer bought ${tile.name}.';
        });
      } else if (owner >= 0 && owner != _current) {
        final rent = _rent(tile);
        setState(() {
          _money[_current] = max(0, _money[_current] - rent);
          _money[owner] += rent;
          _message = '${_name(_current)} paid ₹$rent rent to ${_name(owner)}.';
        });
      }
    }
    if (tile.special != 'jail') _nextTurn();
  }

  int _rent(_IndianTile tile) => max(50, (tile.price * .12).round());
  String _name(int i) => i < widget.playerNames.length && widget.playerNames[i].trim().isNotEmpty
      ? widget.playerNames[i]
      : 'Player ${i + 1}';

  void _nextTurn() {
    if (_money.every((m) => m <= 0)) return;
    _current = (_current + 1) % widget.playerCount;
    while (_money[_current] <= 0) {
      _current = (_current + 1) % widget.playerCount;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F1E4),
      appBar: AppBar(
        title: const Text('INDIAN BUSINESS KING',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [saffron, Color(0xFFFFD98B), Colors.white, Color(0xFFA7D99B), green]),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFB78636), width: 2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.currency_rupee_rounded, size: 30, color: navy),
                  Expanded(
                    child: Text('TURN: ${_name(_current)}',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: navy)),
                  ),
                  Text('₹${_money[_current]}',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: navy)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: LayoutBuilder(builder: (context, constraints) {
                  final tileW = constraints.maxWidth / 9;
                  final tileH = constraints.maxHeight / 9;
                  return Stack(children: [
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF9EC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFB78636), width: 4),
                      ),
                    ),
                    Positioned(
                      left: tileW * 1.1,
                      right: tileW * 1.1,
                      top: tileH * 1.1,
                      bottom: tileH * 1.1,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFE8F6E3), Color(0xFFFFF0D5), Color(0xFFE1F1FF)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('भारत', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: green)),
                            const Text('INDIA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: navy, letterSpacing: 3)),
                            const SizedBox(height: 10),
                            const Text('BUSINESS KING', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFFB78636))),
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 7,
                              runSpacing: 7,
                              children: List.generate(widget.playerCount, (i) => Chip(
                                avatar: CircleAvatar(backgroundColor: _playerColor(i), child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 11))),
                                label: Text('${_name(i)} · ₹${_money[i]}'),
                                backgroundColor: Colors.white,
                              )),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ...List.generate(_tiles.length, (i) {
                      final grid = _gridForPosition(i);
                      final tile = _tiles[i];
                      final owner = _owners[i];
                      final playersHere = List.generate(widget.playerCount, (p) => p)
                          .where((p) => _positions[p] == i).toList();
                      return Positioned(
                        left: grid.$1 * tileW,
                        top: grid.$2 * tileH,
                        width: tileW,
                        height: tileH,
                        child: Container(
                          margin: const EdgeInsets.all(1),
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: _tileColor(i, tile),
                            border: Border.all(color: owner >= 0 ? _playerColor(owner) : const Color(0xFF806B4D), width: owner >= 0 ? 2.2 : 1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(tile.icon, size: min(19, tileW * .25), color: navy),
                              const SizedBox(height: 1),
                              Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(tile.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: navy)))),
                              if (tile.price > 0) FittedBox(fit: BoxFit.scaleDown, child: Text('₹${tile.price}', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: green))),
                              if (playersHere.isNotEmpty)
                                Wrap(
                                  spacing: 1,
                                  children: playersHere.map((p) {
                                    return CircleAvatar(
                                      radius: 5,
                                      backgroundColor: _playerColor(p),
                                      child: Text(
                                        '${p + 1}',
                                        style: const TextStyle(
                                          fontSize: 6,
                                          color: Colors.white,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ]);
                }),
              ),
            ),
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(10, 2, 10, 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(12)),
              child: Text(_message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 62, height: 62,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: navy, width: 2)),
                    child: Center(child: Text('$_dice', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: navy))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _rolling ? null : _rollDice,
                      icon: const Icon(Icons.casino_rounded),
                      label: Text(_rolling ? 'ROLLING...' : (_jailTurns[_current] > 0 ? 'JAIL TURN' : 'ROLL DICE')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 58),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  (int, int) _gridForPosition(int p) {
    // 9 tiles along each side, clockwise around a 9x9 board.
    if (p <= 8) return (8 - p, 8);
    if (p <= 16) return (0, 16 - p);
    if (p <= 24) return (p - 16, 0);
    return (8, p - 24);
  }

  Color _tileColor(int i, _IndianTile tile) {
    if (tile.special != null) {
      switch (tile.special) {
        case 'start': return const Color(0xFFFFD166);
        case 'jail': return const Color(0xFFFFC6C6);
        case 'chance': return const Color(0xFFD8C8FF);
        case 'uno': return const Color(0xFFFFB7C5);
        default: return const Color(0xFFD5E8FF);
      }
    }
    const groupColors = [
      Color(0xFFFFD9A8), Color(0xFFFFF0A8), Color(0xFFD2EBCB),
      Color(0xFFCDE9FF), Color(0xFFE4D3FF), Color(0xFFFFD5DF),
    ];
    return groupColors[tile.group ?? (i % groupColors.length)];
  }

  Color _playerColor(int i) {
    const colors = [Color(0xFFE53935), Color(0xFF1565C0), Color(0xFF138808),
      Color(0xFF8E24AA), Color(0xFFFF8F00), Color(0xFF00838F), Color(0xFF5D4037)];
    return colors[i % colors.length];
  }
}

class _IndianTile {
  final String name;
  final int price;
  final IconData icon;
  final int? group;
  final String? special;
  const _IndianTile(this.name, this.price, this.icon, {this.group, this.special});
}
