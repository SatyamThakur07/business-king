import 'dart:async';
import 'package:flutter/material.dart';
import 'business_board_screen.dart';

class RankedMatchmakingScreen extends StatefulWidget {
  final int playerCount;

  const RankedMatchmakingScreen({
    super.key,
    required this.playerCount,
  });

  @override
  State<RankedMatchmakingScreen> createState() =>
      _RankedMatchmakingScreenState();
}

class _RankedMatchmakingScreenState
    extends State<RankedMatchmakingScreen> {
  Timer? _timer;

  int foundPlayers = 1;
  int seconds = 0;

  @override
  void initState() {
    super.initState();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted) return;

        setState(() {
          seconds++;

          if (foundPlayers < widget.playerCount) {
            foundPlayers++;
          }
        });

        if (foundPlayers >= widget.playerCount) {
          _timer?.cancel();
        }
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matchFound =
        foundPlayers >= widget.playerCount;

    return Scaffold(
      backgroundColor: const Color(0xFF050B14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'RANKED MATCH',
          style: TextStyle(
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const SizedBox(height: 25),

            Icon(
              matchFound
                  ? Icons.check_circle_rounded
                  : Icons.search_rounded,
              size: 75,
              color: const Color(0xFF1565C0),
            ),

            const SizedBox(height: 20),

            Text(
              matchFound
                  ? 'MATCH FOUND!'
                  : 'SEARCHING FOR MATCH...',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            Text(
              matchFound
                  ? 'Your ranked opponents are ready'
                  : 'Finding opponents...',
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 35),

            _playerCard(
              name: 'YOU',
              subtitle: 'PLAYER',
              icon: Icons.person_rounded,
              color: const Color(0xFF2196F3),
              isBot: false,
            ),

            const SizedBox(height: 12),

            ...List.generate(
              widget.playerCount - 1,
                  (index) {
                final botNumber = index + 1;
                final isFound =
                    foundPlayers > botNumber;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _playerCard(
                    name: isFound
                        ? 'Rival Bot $botNumber'
                        : 'Searching...',
                    subtitle: isFound
                        ? 'BOT • AI'
                        : 'WAITING',
                    icon: isFound
                        ? Icons.smart_toy_rounded
                        : Icons.hourglass_empty_rounded,
                    color: isFound
                        ? const Color(0xFF64B5F6)
                        : Colors.white24,
                    isBot: isFound,
                  ),
                );
              },
            ),

            if (!matchFound)
              Text(
                'Searching for $seconds sec',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 13,
                ),
              ),

            const SizedBox(height: 15),

            if (matchFound)
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    final names = <String>[
                      'You',
                    ];

                    for (int i = 1;
                    i < widget.playerCount;
                    i++) {
                      names.add('Rival Bot $i');
                    }

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            BusinessBoardScreen(
                              playerCount: widget.playerCount,
                              playerNames: names,
                              roomCode: '',
                              isRanked: true,
                            ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                    const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'ENTER MATCH',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }

  Widget _playerCard({
    required String name,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isBot,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1624),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withOpacity(0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.15),
              border: Border.all(
                color: color,
                width: 2,
              ),
            ),
            child: Icon(
              icon,
              color: color,
              size: 28,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  subtitle,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),

          if (isBot)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius:
                BorderRadius.circular(8),
              ),
              child: Text(
                'BOT',
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            )
          else
            const Icon(
              Icons.verified_rounded,
              color: Colors.white,
              size: 20,
            ),
        ],
      ),
    );
  }
}