import 'package:flutter/material.dart';
import 'business_board_screen.dart';

class GameSetupScreen extends StatefulWidget {
  final int playerCount;

  const GameSetupScreen({
    super.key,
    required this.playerCount,
  });

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  // =========================================================
  // PLAYER COLORS
  // =========================================================

  final List<Color> playerColors = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
  ];

  // =========================================================
  // PLAYER NAME CONTROLLERS
  // =========================================================

  late List<TextEditingController> nameControllers;

  @override
  void initState() {
    super.initState();

    nameControllers = List.generate(
      widget.playerCount,
          (index) => TextEditingController(
        text: 'Player ${index + 1}',
      ),
    );
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    for (final controller in nameControllers) {
      controller.dispose();
    }

    super.dispose();
  }

  // =========================================================
  // MAIN UI
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F9),

      appBar: AppBar(
        title: const Text(
          'PLAYER SETUP',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            // =================================================
            // HEADING
            // =================================================

            const Text(
              'Enter Player Names',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              '${widget.playerCount} players selected',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 25),

            // =================================================
            // PLAYER LIST
            // =================================================

            Expanded(
              child: ListView.builder(
                itemCount: widget.playerCount,

                itemBuilder: (context, index) {
                  return Container(
                    margin: const EdgeInsets.only(
                      bottom: 15,
                    ),

                    padding: const EdgeInsets.all(15),

                    decoration: BoxDecoration(
                      color: Colors.white,

                      borderRadius:
                      BorderRadius.circular(18),

                      border: Border.all(
                        color: Colors.grey.shade200,
                      ),
                    ),

                    child: Row(
                      children: [

                        // =====================================
                        // PLAYER TOKEN
                        // =====================================

                        Container(
                          width: 48,
                          height: 48,

                          decoration: BoxDecoration(
                            color: playerColors[index],
                            shape: BoxShape.circle,
                          ),

                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 15),

                        // =====================================
                        // PLAYER NAME
                        // =====================================

                        Expanded(
                          child: TextField(
                            controller:
                            nameControllers[index],

                            textCapitalization:
                            TextCapitalization.words,

                            decoration: InputDecoration(
                              labelText:
                              'Player ${index + 1} name',

                              hintText:
                              'Enter player name',

                              border: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // =================================================
            // START GAME BUTTON
            // =================================================

            SizedBox(
              width: double.infinity,
              height: 58,

              child: ElevatedButton.icon(
                onPressed: () {

                  // Keyboard hide
                  FocusScope.of(context).unfocus();

                  // ===========================================
                  // GET PLAYER NAMES
                  // ===========================================

                  final names = nameControllers.map(
                        (controller) {

                      final name =
                      controller.text.trim();

                      if (name.isEmpty) {
                        return 'Player';
                      }

                      return name;
                    },
                  ).toList();

                  // ===========================================
                  // OPEN BUSINESS BOARD
                  // ===========================================

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          BusinessBoardScreen(
                            playerCount:
                            widget.playerCount,

                            playerNames:
                            names,

                            roomCode: '',
                            isRanked: false,
                          ),
                    ),
                  );
                },

                icon: const Icon(
                  Icons.play_arrow,
                  size: 28,
                ),

                label: const Text(
                  'START BUSINESS GAME',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  const Color(0xFF0D47A1),

                  foregroundColor: Colors.white,

                  shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(16),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}