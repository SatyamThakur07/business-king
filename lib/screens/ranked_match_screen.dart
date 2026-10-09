import 'package:flutter/material.dart';
import 'ranked_matchmaking_screen.dart';

class RankedMatchScreen extends StatefulWidget {
  const RankedMatchScreen({super.key});

  @override
  State<RankedMatchScreen> createState() => _RankedMatchScreenState();
}

class _RankedMatchScreenState extends State<RankedMatchScreen> {
  int selectedPlayers = 2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F9),
      appBar: AppBar(
        title: const Text(
          'RANKED MATCH',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Colors.black,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 15),

            const Text(
              'Choose Match Size',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Colors.black,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Select how many players will be in the match.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 30),

            Expanded(
              child: GridView.builder(
                itemCount: 5,
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: 1.2,
                ),
                itemBuilder: (context, index) {
                  final number = index + 2;
                  final selected = selectedPlayers == number;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedPlayers = number;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF1565C0)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF0D47A1)
                              : Colors.black12,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_rounded,
                            size: 38,
                            color: selected
                                ? Colors.white
                                : const Color(0xFF1565C0),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            '$number Players',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: selected
                                  ? Colors.white
                                  : Colors.black,
                            ),
                          ),

                          if (number > 1) ...[
                            const SizedBox(height: 5),
                            Text(
                              'You + ${number - 1} opponents',
                              style: TextStyle(
                                fontSize: 12,
                                color: selected
                                    ? Colors.white70
                                    : Colors.black54,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RankedMatchmakingScreen(
                        playerCount: selectedPlayers,
                      ),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.search_rounded,
                  size: 25,
                ),
                label: Text(
                  'FIND MATCH — $selectedPlayers PLAYERS',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}