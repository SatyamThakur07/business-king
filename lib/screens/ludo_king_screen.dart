
import 'package:flutter/material.dart';
import 'ludo_board_screen.dart';

class LudoKingScreen extends StatefulWidget {
  const LudoKingScreen({super.key});

  @override
  State<LudoKingScreen> createState() => _LudoKingScreenState();
}

class _LudoKingScreenState extends State<LudoKingScreen> {
  int _players = 4;
  bool _computer = false;

  static const Color _navy = Color(0xFF10152D);
  static const Color _purple = Color(0xFF6C42D8);
  static const Color _gold = Color(0xFFFFC857);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),

                  // Ludo King Header
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF8E5CFF),
                          Color(0xFF38206F),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: _gold,
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x556C42D8),
                          blurRadius: 28,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.casino_rounded,
                          color: _gold,
                          size: 54,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'LUDO KING',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            letterSpacing: 3,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'ROLL • PLAY • WIN',
                          style: TextStyle(
                            color: Color(0xFFFFE6A4),
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  const Text(
                    'CHOOSE YOUR GAME',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),

                  const SizedBox(height: 14),

                  _modeTile(
                    icon: Icons.people_alt_rounded,
                    title: 'Pass & Play',
                    subtitle: 'Play locally on one device',
                    selected: !_computer,
                    onTap: () {
                      setState(() => _computer = false);
                    },
                  ),

                  const SizedBox(height: 10),

                  _modeTile(
                    icon: Icons.smart_toy_rounded,
                    title: 'Play vs Computer',
                    subtitle: 'Local game with computer turns',
                    selected: _computer,
                    onTap: () {
                      setState(() => _computer = true);
                    },
                  ),

                  const SizedBox(height: 22),

                  const Text(
                    'NUMBER OF PLAYERS',
                    style: TextStyle(
                      color: Color(0xFFB9B9D0),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [2, 3, 4].map((count) {
                      final selected = _players == count;

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              setState(() => _players = count);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _purple
                                    : const Color(0xFF202642),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? _gold
                                      : Colors.white12,
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                '$count Players',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 25),

                  // Start Game
                  SizedBox(
                    height: 58,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final count = _computer ? 2 : _players;

                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => LudoBoardScreen(
                              playerCount: count,
                              againstComputer: _computer,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.play_arrow_rounded,
                        size: 30,
                      ),
                      label: const Text(
                        'START GAME',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: _navy,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  const Text(
                    'Offline classic gameplay • No account required',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF9298B4),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF302451)
              : const Color(0xFF1B2038),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? _gold : Colors.white12,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: _purple.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: _gold,
                size: 26,
              ),
            ),

            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFFB5B8CB),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected ? _gold : Colors.white38,
            ),
          ],
        ),
      ),
    );
  }
}
