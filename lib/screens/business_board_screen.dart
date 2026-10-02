import 'package:audioplayers/audioplayers.dart';
import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/property.dart';
import '../game/game_data.dart';

class BusinessBoardScreen extends StatefulWidget {
  final int playerCount;
  final List<String> playerNames;
  final String roomCode;

  const BusinessBoardScreen({
    super.key,
    required this.playerCount,
    required this.playerNames,
    required this.roomCode,
  });

  @override
  State<BusinessBoardScreen> createState() =>
      _BusinessBoardScreenState();
}

class _BusinessBoardScreenState
    extends State<BusinessBoardScreen> {

  // =======================================================
  // BOARD SIZE
  // =======================================================

  static const int boardSize = 34;
  final List<String> boardSpaces = [
    'START',          // 00
    'JAPAN',          // 01
    'USA',            // 02
    'UNO',            // 03
    'MEXICO',         // 04
    'CHANCE',         // 05
    'CANADA',         // 06
    'AUSTRALIA',      // 07
    'INDIA',          // 08
    'CHANCE',         // 09
    'GERMANY',        // 10
    'PARTY HOUSE',    // 11
    'GO',             // 12
    'ROADWAYS',       // 13
    'MALAYSIA',       // 14
    'UNO',             // 15
    'UK',              // 16
    'HONG KONG',      // 17
    'TRAVELLING',     // 18
    'JAIL',           // 19
    'SWITZERLAND',    // 20
    'AIRWAYS',        // 21
    'ITALY',          // 22
    'BRAZIL',         // 23
    'FRANCE',         // 24
    'CHINA',          // 25
    'SOUTH KOREA',    // 26
    'WATERWAYS',      // 27
    'UAE',             // 28
    'SINGAPORE',      // 29
    'SOUTH AFRICA',   // 30
    'SATELLITE',      // 31
    'NETHERLANDS',    // 32
    'RAILWAYS',       // 33
  ];

  // =======================================================
  // PROPERTY OWNERS
  // -1 = nobody owns it
  // 0 = Player 1
  // 1 = Player 2
  // =======================================================

  late List<int> propertyOwners;
  late List<int> propertyLevels;

  // =======================================================
  // PLAYER COLORS
  // =======================================================

  final List<Color> playerColors = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
  ];

  // =======================================================
  // PLAYER POSITIONS
  // =======================================================

  late List<int> playerPositions;

  // =======================================================
  // PLAYER MONEY
  // =======================================================

  late List<int> playerMoney;
  late List<bool> playerBankrupt;
  late List<int> jailTurns;
  // =======================================================
  // CURRENT PLAYER
  // =======================================================

  int currentPlayer = 0;

  // =======================================================
  // DICE
  // =======================================================

  int dice1 = 1;
  bool rolling = false;

  final AudioPlayer _dicePlayer = AudioPlayer();
  final AudioPlayer _movePlayer = AudioPlayer();
  final AudioPlayer _bgPlayer = AudioPlayer();
  final TextEditingController _chatController =
  TextEditingController();

  bool _isSendingMessage = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _gameSubscription;
  final String currentUserId =
      FirebaseAuth.instance.currentUser?.uid ?? '';
  String currentTurnUid = '';
  Future<void> _syncGameState() async {
    if (widget.roomCode.isEmpty) return;

    await FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomCode)
        .update({
      'game.currentPlayerIndex': currentPlayer,
      'game.playerPositions': playerPositions,
      'game.playerMoney': playerMoney,
      'game.playerBankrupt': playerBankrupt,
      'game.jailTurns': jailTurns,
      'game.propertyOwners': propertyOwners,
      'game.propertyLevels': propertyLevels,
      'game.dice1': dice1,
      'game.rolling': rolling,
    });
  }
  // =======================================================
  // INIT
  // =======================================================
  @override
  void initState() {
    super.initState();

    _startBackgroundMusic();

    // =====================================================
    // INITIAL LOCAL GAME STATE
    // =====================================================

    playerPositions =
        List.generate(widget.playerCount, (index) => 0);

    playerMoney =
        List.generate(widget.playerCount, (index) => 10000);

    playerBankrupt =
        List.generate(widget.playerCount, (index) => false);

    jailTurns =
        List.generate(widget.playerCount, (index) => 0);

    propertyOwners =
        List.generate(boardSize, (index) => -1);

    propertyLevels =
        List.generate(boardSize, (index) => 1);

    // =====================================================
    // START FIRESTORE GAME LISTENER
    // =====================================================

    _listenToGame();
  }
  void _listenToGame() {

    // OFFLINE GAME
    if (widget.roomCode.isEmpty) {
      return;
    }

    _gameSubscription = FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomCode)
        .snapshots()
        .listen((snapshot) {
      if (!snapshot.exists) return;

      final data = snapshot.data();

      if (data == null) return;
      final players =
      List<dynamic>.from(data['players'] ?? []);
      final game = data['game'];

      if (game == null) return;

      final positions =
      List<int>.from(game['playerPositions'] ?? []);

      final money =
      List<int>.from(game['playerMoney'] ?? []);

      final bankrupt =
      List<bool>.from(game['playerBankrupt'] ?? []);

      final jail =
      List<int>.from(game['jailTurns'] ?? []);

      final owners =
      List<int>.from(game['propertyOwners'] ?? []);

      final levels =
      List<int>.from(game['propertyLevels'] ?? []);

      final firestoreCurrentPlayer =
          game['currentPlayerIndex'] ?? 0;

      final firestoreDice =
          game['dice1'] ?? 1;

      if (!mounted) return;
      if (firestoreCurrentPlayer < players.length) {
        final currentPlayerData =
        Map<String, dynamic>.from(
          players[firestoreCurrentPlayer],
        );

        currentTurnUid =
            currentPlayerData['uid']?.toString() ?? '';
      }
      setState(() {
        if (positions.length == widget.playerCount) {
          playerPositions = positions;
        }

        if (money.length == widget.playerCount) {
          playerMoney = money;
        }

        if (bankrupt.length == widget.playerCount) {
          playerBankrupt = bankrupt;
        }

        if (jail.length == widget.playerCount) {
          jailTurns = jail;
        }

        if (owners.length == boardSize) {
          propertyOwners = owners;
        }

        if (levels.length == boardSize) {
          propertyLevels = levels;
        }

        currentPlayer = firestoreCurrentPlayer;
        dice1 = firestoreDice;
      });
    });
  }
  @override
  void dispose() {
    _gameSubscription?.cancel();

    _bgPlayer.stop();
    _chatController.dispose();
    _dicePlayer.dispose();
    _movePlayer.dispose();
    _bgPlayer.dispose();

    super.dispose();
  }
  Future<void> _startBackgroundMusic() async {
    await _bgPlayer.setReleaseMode(ReleaseMode.loop);
    await _bgPlayer.play(
      AssetSource('sounds/background.mp3'),
    );
  }
  Future<void> _sendGameMessage() async {
    final message = _chatController.text.trim();

    if (message.isEmpty || _isSendingMessage) return;

    if (widget.roomCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat is available in online games only.'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    setState(() => _isSendingMessage = true);

    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(widget.roomCode)
          .collection('messages')
          .add({
        'uid': user.uid,
        'senderName':
        user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : 'Business King Player',
        'text': message,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _chatController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSendingMessage = false);
      }
    }
  }

  void _openGameChat() {
    if (widget.roomCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Start an online room to use chat.'),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B1D2B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              child: Column(
                children: [
                  const SizedBox(height: 15),

                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white30,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    '💬 GAME CHAT',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    'ROOM ${widget.roomCode}',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),

                  const Divider(color: Colors.white12),

                  Expanded(
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('rooms')
                          .doc(widget.roomCode)
                          .collection('messages')
                          .orderBy('createdAt', descending: false)
                          .limit(100)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                            child: Text(
                              'Unable to load messages.',
                              style: TextStyle(color: Colors.white70),
                            ),
                          );
                        }

                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final messages = snapshot.data!.docs;

                        if (messages.isEmpty) {
                          return const Center(
                            child: Text(
                              'No messages yet. Say hello! 👋',
                              style: TextStyle(color: Colors.white54),
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final data = messages[index].data();

                            final isMe =
                                data['uid'] == FirebaseAuth
                                    .instance.currentUser?.uid;

                            final sender =
                                data['senderName'] ?? 'Player';

                            final text =
                                data['text'] ?? '';

                            return Align(
                              alignment: isMe
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth:
                                  MediaQuery.of(context).size.width * 0.75,
                                ),
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isMe
                                      ? const Color(0xFF087F65)
                                      : const Color(0xFF203746),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isMe ? 'You' : sender,
                                      style: const TextStyle(
                                        color: Color(0xFF5FFFC6),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      text,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),

                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _chatController,
                              maxLength: 500,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: 'Type a message...',
                                hintStyle: const TextStyle(
                                  color: Colors.white54,
                                ),
                                filled: true,
                                fillColor: const Color(0xFF203746),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(25),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding:
                                const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              onSubmitted: (_) => _sendGameMessage(),
                            ),
                          ),

                          const SizedBox(width: 8),

                          IconButton(
                            onPressed: _isSendingMessage
                                ? null
                                : () async {
                              await _sendGameMessage();
                              setSheetState(() {});
                            },
                            style: IconButton.styleFrom(
                              backgroundColor:
                              const Color(0xFF39F5B5),
                            ),
                            icon: const Icon(
                              Icons.send_rounded,
                              color: Color(0xFF04121B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
  // =======================================================
  // MAIN UI
  // =======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8EEF5),


      appBar: AppBar(
        title: const Text(
          'BUSINESS KING',
          style: TextStyle(
            fontWeight: FontWeight.w900,
          ),
        ),
        backgroundColor: const Color(0xFF061A35),
        foregroundColor: Colors.white,
        elevation: 0,

        actions: [
          IconButton(
            onPressed: _openGameChat,
            tooltip: 'Game Chat',
            icon: const Icon(
              Icons.chat_bubble_rounded,
              color: Color(0xFF5FFFC6),
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: Column(
          children: [

            // CURRENT PLAYER
            _currentPlayerBar(),

            // BOARD
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),

                child: AspectRatio(
                  aspectRatio: 1,

                  child: _buildBoard(),
                ),
              ),
            ),

            // DICE
            _diceArea(),
          ],
        ),
      ),
    );
  }

  // =======================================================
  // CURRENT PLAYER BAR
  // =======================================================
  void _showPlayerDetails() {
    final properties = gameProperties.where(
          (property) =>
      propertyOwners[property.position] == currentPlayer,
    ).toList();

    int totalPropertyValue = 0;

    for (final property in properties) {
      totalPropertyValue += property.price;
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            widget.playerNames[currentPlayer],
            style: const TextStyle(
              fontWeight: FontWeight.w900,
            ),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MONEY',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                '\$${playerMoney[currentPlayer]}',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'MY PROPERTIES',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              if (properties.isEmpty)
                const Text(
                  'No properties owned yet.',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                )
              else
                ...properties.map(
                      (property) => Padding(
                    padding: const EdgeInsets.only(
                      bottom: 6,
                    ),
                    child: Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Text(property.name),
                        Text(
                          '\$${property.price}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 15),

              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'PROPERTY VALUE',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '\$$totalPropertyValue',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );
  }
  Widget _currentPlayerBar() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 9,
      ),

      color: Colors.white,

      child: Row(
        children: [

          // TOKEN
          Container(
            width: 38,
            height: 38,

            decoration: BoxDecoration(
              color: playerColors[
              currentPlayer % playerColors.length],
              shape: BoxShape.circle,
            ),

            child: Center(
              child: Text(
                '${currentPlayer + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          // NAME
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [

                const Text(
                  'CURRENT TURN',
                  style: TextStyle(
                    fontSize: 9,
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  widget.playerNames[currentPlayer],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),

          // MONEY
          Text(
            '\$${playerMoney[currentPlayer]}',
            style: const TextStyle(
              color: Colors.green,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  // =======================================================
  // BOARD
  // =======================================================

  Widget _buildBoard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4E7C1),

        border: Border.all(
          color: const Color(0xFF1B1B1B),
          width: 5,
        ),

        borderRadius: BorderRadius.circular(12),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.30),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Column(
        children: [

          // =================================================
// TOP ROW
// =================================================

          Expanded(
            child: Row(
              children: [

                _boardTile(
                  0,
                  'START',
                  Icons.flag,
                  const Color(0xFFFFD54F),
                ),

                _boardTile(
                  1,
                  'JAPAN',
                  Icons.location_city,
                  Colors.red.shade100,
                ),

                _boardTile(
                  2,
                  'USA',
                  Icons.location_city,
                  Colors.blue.shade100,
                ),

                _boardTile(
                  3,
                  'UNO',
                  Icons.casino,
                  Colors.orange.shade100,
                ),

                _boardTile(
                  4,
                  'MEXICO',
                  Icons.location_city,
                  Colors.green.shade100,
                ),

                _boardTile(
                  5,
                  'CHANCE',
                  Icons.help,
                  Colors.purple.shade100,
                ),

                _boardTile(
                  6,
                  'CANADA',
                  Icons.location_city,
                  Colors.teal.shade100,
                ),

                _boardTile(
                  7,
                  'AUSTRALIA',
                  Icons.location_city,
                  Colors.orange.shade100,
                ),

                _boardTile(
                  8,
                  'INDIA',
                  Icons.location_city,
                  Colors.amber.shade100,
                ),

                _boardTile(
                  9,
                  'CHANCE',
                  Icons.help,
                  Colors.purple.shade100,
                ),
              ],
            ),
          ),

          // =================================================
          // MIDDLE
          // =================================================

          Expanded(
            flex: 5,

            child: Row(
              children: [

                // =================================================
// LEFT SIDE
// =================================================

                Expanded(
                  child: Column(
                    children: [

                      _sideTile(
                        33,
                        'RAILWAYS',
                        Colors.green.shade100,
                      ),

                      _sideTile(
                        32,
                        'NETHERLANDS',
                        Colors.deepOrange.shade100,
                      ),

                      _sideTile(
                        31,
                        'SATELLITE',
                        Colors.orange.shade100,
                      ),

                      _sideTile(
                        30,
                        'SOUTH AFRICA',
                        Colors.orange.shade100,
                      ),

                      _sideTile(
                        29,
                        'SINGAPORE',
                        Colors.teal.shade100,
                      ),

                      _sideTile(
                        28,
                        'UAE',
                        Colors.amber.shade100,
                      ),

                      _sideTile(
                        27,
                        'WATERWAYS',
                        Colors.purple.shade100,
                      ),

                      _sideTile(
                        26,
                        'SOUTH KOREA',
                        Colors.blue.shade100,
                      ),
                    ],
                  ),
                ),

                // =================================================
                // CENTER
                // =================================================

                Expanded(
                  flex: 5,

                  child: Container(
                    margin: const EdgeInsets.all(4),

                    decoration: BoxDecoration(
                      color: const Color(0xFF0D47A1),

                      borderRadius:
                      BorderRadius.circular(8),
                    ),

                    child: Column(
                      mainAxisAlignment:
                      MainAxisAlignment.center,

                      children: [

                        const Icon(
                          Icons.public,
                          size: 65,
                          color: Colors.white,
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'BUSINESS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),

                        const Text(
                          'KING',
                          style: TextStyle(
                            color: Colors.amber,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          '${widget.playerCount} PLAYERS',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // =================================================
// RIGHT SIDE
// =================================================

                Expanded(
                  child: Column(
                    children: [

                      _sideTile(
                        10,
                        'GERMANY',
                        Colors.grey.shade300,
                      ),

                      _sideTile(
                        11,
                        'PARTY HOUSE',
                        Colors.pink.shade100,
                      ),

                      _sideTile(
                        12,
                        'GO',
                        const Color(0xFFFFFF69),
                      ),

                      _sideTile(
                        13,
                        'ROADWAYS',
                        Colors.grey.shade300,
                      ),

                      _sideTile(
                        14,
                        'MALAYSIA',
                        Colors.amber.shade100,
                      ),

                      _sideTile(
                        15,
                        'UNO',
                        Colors.orange.shade100,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),


          // =================================================
// BOTTOM ROW
// =================================================

          Expanded(
            child: Row(
              children: [

                _boardTile(
                  25,
                  'CHINA',
                  Icons.location_city,
                  Colors.red.shade100,
                ),

                _boardTile(
                  24,
                  'FRANCE',
                  Icons.location_city,
                  Colors.indigo.shade100,
                ),

                _boardTile(
                  23,
                  'BRAZIL',
                  Icons.location_city,
                  Colors.green.shade100,
                ),

                _boardTile(
                  22,
                  'ITALY',
                  Icons.location_city,
                  Colors.red.shade100,
                ),

                _boardTile(
                  21,
                  'AIRWAYS',
                  Icons.directions_car,
                  Colors.grey.shade300,
                ),

                _boardTile(
                  20,
                  'SWITZERLAND',
                  Icons.location_city,
                  Colors.blue.shade100,
                ),

                _boardTile(
                  19,
                  'JAIL',
                  Icons.local_police,
                  Colors.orange.shade100,
                ),

                _boardTile(
                  18,
                  'TRAVELLING',
                  Icons.flight,
                  Colors.grey.shade300,
                ),

                _boardTile(
                  17,
                  'HONG KONG',
                  Icons.location_city,
                  Colors.red.shade100,
                ),

                _boardTile(
                  16,
                  'UK',
                  Icons.location_city,
                  Colors.blue.shade100,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =======================================================
  // TOP / BOTTOM TILE
  // =======================================================

  Widget _boardTile(
      int position,
      String title,
      IconData icon,
      Color color,
      ) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(1),

        decoration: BoxDecoration(
          color: color,
          border: Border.all(
            color: Colors.black87,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),

        child: Stack(
          children: [

            Center(
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: _tileInformation(position, title),
              ),
            ),

            // PLAYER TOKENS//
            _tokensOnTile(position),

// PROPERTY OWNER
            _propertyOwnerBadge(position),
          ],
        ),
      ),
    );
  }
  Widget _tileInformation(int position, String title) {
    final property = gameProperties.cast<PropertyData?>().firstWhere(
          (p) => p!.position == position,
      orElse: () => null,
    );

    if (property == null) {

      String imagePath = '';

      if (position == 0) {
        imagePath = 'assets/board/start.jpg';
      } else if (position == 3 || position == 15) {
        imagePath = 'assets/board/uno.jpg';
      } else if (position == 5 || position == 9) {
        imagePath = 'assets/board/chance.jpg';
      } else if (position == 19) {
        imagePath = 'assets/board/jail.jpg';
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 6,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 2),

          if (imagePath.isNotEmpty)
            Image.asset(
              imagePath,
              width: 42,
              height: 22,
              fit: BoxFit.cover,
            ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [

        // COUNTRY NAME
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 5.5,
            fontWeight: FontWeight.w900,
            height: 0.95,
          ),
        ),

        const SizedBox(height: 1),

        // COUNTRY IMAGE
        if (property.image.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: Image.asset(
              property.image,
              width: 42,
              height: 20,
              fit: BoxFit.cover,
            ),
          ),

        const SizedBox(height: 1),

        // PRICE
        Text(
          '\$${property.price}',
          style: const TextStyle(
            fontSize: 5,
            fontWeight: FontWeight.bold,
            height: 0.9,
          ),
        ),

        // RENT
        Text(
          'R \$${_getPropertyRent(position)}',
          style: const TextStyle(
            fontSize: 4.5,
            color: Colors.black54,
            fontWeight: FontWeight.bold,
            height: 0.9,
          ),
        ),
      ],
    );
  }
  // =======================================================
  // SIDE TILE
  // =======================================================

  Widget _sideTile(
      int position,
      String title,
      Color color,
      ) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(1),

        width: double.infinity,

        decoration: BoxDecoration(
          color: color,

          border: Border.all(
            color: Colors.black54,
            width: 0.7,
          ),
        ),

        child: Stack(
          children: [

            Center(
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: _tileInformation(position, title),
              ),
            ),

            _tokensOnTile(position),

            _propertyOwnerBadge(position),
          ],
        ),
      ),
    );
  }
  Widget _propertyOwnerBadge(int position) {
    final owner = propertyOwners[position];

    // Property kisi ki nahi hai
    if (owner == -1) {
      return const SizedBox();
    }

    return Positioned(
      top: 2,
      right: 2,
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: playerColors[
          owner % playerColors.length],
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            'P${owner + 1}\nL${propertyLevels[position]}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 6,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }

  int _getPropertyRent(int position) {
    final property = gameProperties.firstWhere(
          (p) => p.position == position,
    );

    final level = propertyLevels[position];

    if (level == 1) {
      return property.rent;
    } else if (level == 2) {
      return property.rent * 2;
    } else {
      return property.rent * 3;
    }
  }
  void _checkBankruptcy(int player) {
    if (playerMoney[player] <= -800 &&
        !playerBankrupt[player]) {

      playerBankrupt[player] = true;

      for (int i = 0; i < propertyOwners.length; i++) {
        if (propertyOwners[i] == player) {
          propertyOwners[i] = -1;
          propertyLevels[i] = 1;
        }
      }
    }
  }
  void _moveToNextPlayer() {
    int nextPlayer =
        (currentPlayer + 1) % widget.playerCount;

    while (playerBankrupt[nextPlayer]) {
      nextPlayer =
          (nextPlayer + 1) % widget.playerCount;
    }

    currentPlayer = nextPlayer;
  }
  Future<void> _sellProperty(int position, int player) async {
    final property = gameProperties.firstWhere(
          (p) => p.position == position,
    );

    final sellPrice = property.price ~/ 2;

    setState(() {
      playerMoney[player] += sellPrice;
      propertyOwners[position] = -1;
      propertyLevels[position] = 1;
    });

    await _syncGameState();

    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${property.name} sold for \$$sellPrice',
        ),
      ),
    );
  }

  // =======================================================
  // PLAYER TOKENS
  // =======================================================

  Widget _tokensOnTile(int position) {

    final playersHere = <int>[];

    for (int i = 0;
    i < playerPositions.length;
    i++) {

      if (playerPositions[i] == position) {
        playersHere.add(i);
      }
    }

    if (playersHere.isEmpty) {
      return const SizedBox();
    }

    return Positioned(
      left: 2,
      bottom: 2,

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: playersHere.map((playerIndex) {

          return Container(
            width: 16,
            height: 16,

            margin: const EdgeInsets.only(
              right: 2,
            ),

            decoration: BoxDecoration(
              color: playerColors[
              playerIndex % playerColors.length],

              shape: BoxShape.circle,

              border: Border.all(
                color: Colors.white,
                width: 1.5,
              ),

              boxShadow: [
                BoxShadow(
                  color:
                  Colors.black.withOpacity(0.3),
                  blurRadius: 2,
                ),
              ],
            ),

            child: Center(
              child: Text(
                '${playerIndex + 1}',

                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          );

        }).toList(),
      ),
    );
  }

  // =======================================================
  // DICE AREA
  // =======================================================

  Widget _diceArea() {
    final isMyTurn =
        widget.roomCode.isEmpty ||
            currentUserId == currentTurnUid;
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.fromLTRB(
        12,
        8,
        12,
        12,
      ),

      color: Colors.white,

      child: Row(
        children: [

          _diceWidget(dice1),

          const SizedBox(width: 10),

          Expanded(
            child: ElevatedButton(
              onPressed:
              rolling ||
                  playerBankrupt[currentPlayer] ||
                  !isMyTurn
                  ? null
                  : _rollDice,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                const Color(0xFF0D47A1),

                foregroundColor: Colors.white,

                minimumSize:
                const Size(0, 52),

                shape:
                RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(14),
                ),
              ),

              child: Text(
                rolling
                    ? 'ROLLING...'
                    : 'ROLL DICE',

                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =======================================================
  // DICE
  // =======================================================

  Widget _diceWidget(int value) {

    return GestureDetector(
        onTap: _showPlayerDetails,
        child: Container(
      width: 48,
      height: 48,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius:
        BorderRadius.circular(10),

        border: Border.all(
          color: Colors.black26,
        ),

        boxShadow: [
          BoxShadow(
            color:
            Colors.black.withOpacity(0.08),
            blurRadius: 5,
          ),
        ],
      ),

      child: Center(
        child: Text(
          '$value',

          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
        ),
    );
    }

  // =======================================================
  // ROLL DICE
  // =======================================================

  Future<void> _rollDice() async {

    if (rolling) return;

    // ONLINE TURN CHECK
    if (widget.roomCode.isNotEmpty &&
        currentUserId != currentTurnUid) {
      return;
    }
    if (widget.roomCode.isEmpty) {
      // Offline game
    }
    if (jailTurns[currentPlayer] > 0) {
      setState(() {
        jailTurns[currentPlayer]--;
      });

      final remaining = jailTurns[currentPlayer];

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.playerNames[currentPlayer]} is in JAIL! '
                'Turn skipped. $remaining turns remaining.',
          ),
        ),
      );

      await Future.delayed(
        const Duration(milliseconds: 700),
      );

      if (!mounted) return;

      setState(() {
        _moveToNextPlayer();
      });
      await _syncGameState();
      return;
    }
    setState(() {
      rolling = true;
    });
    await _syncGameState();

    // Dice animation
    for (int i = 0; i < 8; i++) {

      await Future.delayed(
        const Duration(milliseconds: 80),
      );

      if (!mounted) return;

      setState(() {

        dice1 = Random().nextInt(6) + 1;
      });
    }

    final movingPlayer = currentPlayer;

    final total = dice1;

    await _syncGameState();
    // =====================================================
    // MOVE PLAYER
    // =====================================================

    await Future.delayed(
      const Duration(milliseconds: 300),
    );

    if (!mounted) return;


      final oldPosition =
      playerPositions[currentPlayer];

      final newPosition =
          (oldPosition + total) % boardSize;

      final passedStart =
          oldPosition + total >= boardSize;

// STEP-BY-STEP MOVEMENT
      for (int step = 1; step <= total; step++) {
        await Future.delayed(
          const Duration(milliseconds: 300),
        );

        if (!mounted) return;

        setState(() {
          playerPositions[currentPlayer] =
              (oldPosition + step) % boardSize;
        });
        await _syncGameState();
      }

// PASS START
      if (passedStart) {
        playerMoney[currentPlayer] += 2000;
      }

      // FIND PROPERTY
      final property =
      gameProperties.cast<PropertyData?>().firstWhere(
            (p) => p!.position == newPosition,
        orElse: () => null,
      );

      // ===================================================
      // PROPERTY / RENT
      // ===================================================

      if (property != null) {

        final owner =
        propertyOwners[newPosition];

        if (owner != -1 &&
            owner != movingPlayer) {
          final rent = _getPropertyRent(newPosition);

          playerMoney[movingPlayer] -= rent;
          playerMoney[owner] += rent;

          _checkBankruptcy(movingPlayer);

          if (playerBankrupt[movingPlayer]) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${widget.playerNames[movingPlayer]} is BANKRUPT!',
                ),
              ),
            );
          }
        }
        // PROPERTY POPUP
        await _showPropertyPopup(
          newPosition,
          movingPlayer,
        );
      }
      // ===================================================
      // CHANCE
      // ===================================================

      if (newPosition == 5 ||
          newPosition == 9) {

        await _showChanceCard(movingPlayer);
      }

      // ===================================================
      // UNO
      // ===================================================

      if (newPosition == 3 ||
          newPosition == 15) {

        await _showUnoCard(movingPlayer);
      }

      // ===================================================
// GO BONUS
// ===================================================

      if (newPosition == 12) {
        playerMoney[movingPlayer] += 1000;
      }
    // =====================================================
// JAIL
// =====================================================

    if (newPosition == 19) {
      jailTurns[movingPlayer] = 3;

      await _showJailDialog(movingPlayer);
    }
      // =====================================================
// TRAVELLING - CUSTOM DUTY
// =====================================================

        if (newPosition == 18) {
          playerMoney[movingPlayer] -= 1500;

          _checkBankruptcy(movingPlayer);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                playerBankrupt[movingPlayer]
                    ? '${widget.playerNames[movingPlayer]} is BANKRUPT!'
                    : '🛂 TRAVELLING: ₹1,500 Custom Duty paid!',
              ),
            ),
          );
        }

      rolling = false;
    await _syncGameState();

    // =====================================================
    // NEXT TURN
    // =====================================================

    await Future.delayed(
      const Duration(milliseconds: 700),
    );

    if (!mounted) return;

    int activePlayers =
        playerBankrupt.where((bankrupt) => !bankrupt).length;

    if (activePlayers <= 1) {
      int winner = playerBankrupt.indexWhere((bankrupt) => !bankrupt);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title: const Text('🏆 WINNER!'),
            content: Text(
              '${widget.playerNames[winner]} is the Business King!',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('OK'),
              ),
            ],
          );
        },
      );

      return;
    }

    setState(() {
      _moveToNextPlayer();

    });
    await _syncGameState();
    // =====================================================
    // SHOW RESULT
    // =====================================================

    if (!mounted) return;

    final previousPlayer =
    currentPlayer == 0
        ? widget.playerCount - 1
        : currentPlayer - 1;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration:
        const Duration(milliseconds: 900),

        content: Text(
          '${widget.playerNames[previousPlayer]} moved $total spaces',
        ),
      ),
    );
  }
  void _showTradeDialog(int propertyPosition, int owner) {
    final property = gameProperties.firstWhere(
          (p) => p.position == propertyPosition,
    );

    final otherPlayers = <int>[];

    for (int i = 0; i < widget.playerCount; i++) {
      if (i != owner && !playerBankrupt[i]) {
        otherPlayers.add(i);
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('TRADE ${property.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Trade with which player?'),

              const SizedBox(height: 15),

              ...otherPlayers.map(
                    (player) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                    playerColors[player % playerColors.length],
                    child: Text(
                      '${player + 1}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(widget.playerNames[player]),
                  onTap: () {
                    Navigator.pop(context);

                    _confirmTrade(
                      propertyPosition,
                      owner,
                      player,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  void _confirmTrade(
      int propertyPosition,
      int owner,
      int buyer,
      ) {
    final property = gameProperties.firstWhere(
          (p) => p.position == propertyPosition,
    );

    final priceController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            'TRADE ${property.name}',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
            ),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${widget.playerNames[owner]} is selling '
                    '${property.name} to '
                    '${widget.playerNames[buyer]}.',
              ),

              const SizedBox(height: 18),

              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Trade Price',
                  prefixText: '\$',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () async {
                priceController.dispose();
                Navigator.pop(context);
              },
              child: const Text('CANCEL'),
            ),

            ElevatedButton(
              onPressed: () async {
                final price =
                int.tryParse(priceController.text.trim());

                if (price == null || price <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Please enter a valid trade price.',
                      ),
                    ),
                  );
                  return;
                }

                if (playerMoney[buyer] < price) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Buyer does not have enough money.',
                      ),
                    ),
                  );
                  return;
                }

                setState(() {
                  playerMoney[buyer] -= price;
                  playerMoney[owner] += price;

                  propertyOwners[propertyPosition] = buyer;
                  propertyLevels[propertyPosition] = 1;
                });

                await _syncGameState();

                priceController.dispose();
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${property.name} traded to '
                          '${widget.playerNames[buyer]} for \$$price',
                    ),
                  ),
                );
              },
              child: const Text('CONFIRM TRADE'),
            ),
          ],
        );
      },
    );
  }
  // =====================================================
  // PROPERTY POPUP
  // =====================================================

  Future<void> _showPropertyPopup(
      int position,
      int player,
      ) async {

    final property =
    gameProperties.firstWhere(
          (p) => p.position == position,
    );

    showDialog(
      context: context,

      builder: (context) {

        return AlertDialog(

          title: Text(
            property.name,

            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,

            children: [

              // ===========================================
              // PROPERTY AVAILABLE
              // ===========================================

              if (propertyOwners[position] == -1) ...[

                const Text(
                  'PROPERTY AVAILABLE',

                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,

                  children: [

                    const Text('PRICE'),

                    Text(
                      '\$${property.price}',

                      style: const TextStyle(
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,

                  children: [

                    const Text('RENT'),

                    Text(
                      '\$${_getPropertyRent(position)}',

                      style: const TextStyle(
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ]

              // ===========================================
              // PROPERTY OWNED
              // ===========================================

              else ...[

                Text(
                  'OWNED BY PLAYER '
                      '${propertyOwners[position] + 1}',

                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,

                  children: [

                    const Text('RENT'),

                    Text(
                      '\$${_getPropertyRent(position)}',

                      style: const TextStyle(
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),

          // =============================================
          // BUTTONS
          // =============================================
          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text(
                'CLOSE',
              ),
            ),

            // ===========================================
            // BUY PROPERTY
            // ===========================================

            if (propertyOwners[position] == -1 &&
                playerMoney[player] >= property.price)

              ElevatedButton(
                onPressed: () async {
                  if (playerMoney[player] >=
                      property.price) {

                    setState(() {
                      playerMoney[player] -=
                          property.price;

                      propertyOwners[position] =
                          player;

                      propertyLevels[position] = 1;
                    });

                    await _syncGameState();

                    Navigator.pop(context);
                  }
                },

                child: const Text(
                  'BUY PROPERTY',
                ),
              ),

            // ===========================================
            // UPGRADE PROPERTY
            // ===========================================

            if (propertyOwners[position] == player &&
                propertyLevels[position] < 3)

              ElevatedButton(
                onPressed: () async {

                  final currentLevel =
                  propertyLevels[position];

                  int upgradeCost;

                  if (currentLevel == 1) {
                    upgradeCost = 500;
                  } else {
                    upgradeCost = 800;
                  }

                  if (playerMoney[player] >=
                      upgradeCost) {

                    setState(() {
                      playerMoney[player] -=
                          upgradeCost;

                      propertyLevels[position] =
                          currentLevel + 1;
                    });

                    await _syncGameState();

                    Navigator.pop(context);
                  }
                },

                child: Text(
                  'UPGRADE \$${propertyLevels[position] == 1 ? 500 : 800}',
                ),
              ),
            // ===========================================
// SELL PROPERTY
// ===========================================

            if (propertyOwners[position] == player)

              ElevatedButton(
                onPressed: () {
                  _sellProperty(position, player);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  'SELL PROPERTY',
                ),
              ),
            // ===========================================
// TRADE PROPERTY
// ===========================================

            if (propertyOwners[position] == player)

              ElevatedButton(
                onPressed: () {
                  _showTradeDialog(position, player);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  'TRADE PROPERTY',
                ),
              ),
          ],
        );
      },
    );
  }

  // =====================================================
  // CHANCE CARD SYSTEM
  // =====================================================

  Future<void> _showChanceCard(int player) async {

    final random = Random();

    final chanceCards = [

      {
        'title': 'BUSINESS BONUS',
        'message':
        'Your business made an unexpected profit. Collect \$1000.',
        'money': 1000,
      },

      {
        'title': 'TAX NOTICE',
        'message':
        'Government tax payment is due. Pay \$500.',
        'money': -500,
      },

      {
        'title': 'LUCKY INVESTMENT',
        'message':
        'Your investment performed well. Collect \$750.',
        'money': 750,
      },

      {
        'title': 'MARKET CRASH',
        'message':
        'The market crashed. You lost \$800.',
        'money': -800,
      },

      {
        'title': 'TRADE DEAL',
        'message':
        'You completed a profitable international trade. Collect \$1200.',
        'money': 1200,
      },

      {
        'title': 'TRAVEL EXPENSE',
        'message':
        'International business travel costs you \$400.',
        'money': -400,
      },

      {
        'title': 'BANK REWARD',
        'message':
        'The bank rewards your successful business activity. Collect \$600.',
        'money': 600,
      },

      {
        'title': 'BUSINESS FINE',
        'message':
        'Your company received a regulatory fine of \$700.',
        'money': -700,
      },

      {
        'title': 'NEW INVESTOR',
        'message':
        'A new investor has joined your business. Collect \$1500.',
        'money': 1500,
      },

      {
        'title': 'EMERGENCY EXPENSE',
        'message':
        'An unexpected business emergency costs you \$1000.',
        'money': -1000,
      },
    ];

    final card =
    chanceCards[
    random.nextInt(chanceCards.length)];

    final moneyChange =
    card['money'] as int;

    setState(() {
      playerMoney[player] += moneyChange;

      _checkBankruptcy(player);
    });

    await _syncGameState();

    showDialog(
      context: context,

      builder: (context) {

        final isPositive =
            moneyChange >= 0;

        return AlertDialog(

          title: Text(
            card['title'] as String,

            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [

              Text(
                card['message'] as String,

                style: const TextStyle(
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                isPositive
                    ? '+\$${moneyChange}'
                    : '-\$${moneyChange.abs()}',

                style: TextStyle(
                  fontSize: 24,
                  fontWeight:
                  FontWeight.w900,

                  color: isPositive
                      ? Colors.green
                      : Colors.red,
                ),
              ),
            ],
          ),

          actions: [

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child: const Text(
                'CONTINUE',
              ),
            ),
          ],
        );
      },
    );
  }

  // =====================================================
  // UNO CARD SYSTEM
  // =====================================================

  Future<void> _showUnoCard(int player) async {

    final random = Random();

    final unoCards = [

      {
        'title': 'UNO BONUS',
        'message':
        'UNO bonus! Collect \$1000.',
        'money': 1000,
      },

      {
        'title': 'UNO TAX',
        'message':
        'UNO tax! Pay \$500.',
        'money': -500,
      },

      {
        'title': 'UNO REWARD',
        'message':
        'You completed a special UNO deal. Collect \$800.',
        'money': 800,
      },

      {
        'title': 'UNO LOSS',
        'message':
        'A business deal went wrong. Lose \$700.',
        'money': -700,
      },

      {
        'title': 'LUCKY UNO',
        'message':
        'Lucky UNO! Collect \$1500.',
        'money': 1500,
      },

      {
        'title': 'UNO FINE',
        'message':
        'Pay a business penalty of \$600.',
        'money': -600,
      },

      {
        'title': 'INVESTOR BONUS',
        'message':
        'An investor backed your company. Collect \$1200.',
        'money': 1200,
      },

      {
        'title': 'MARKET LOSS',
        'message':
        'The market moved against you. Lose \$900.',
        'money': -900,
      },

      {
        'title': 'BANK BONUS',
        'message':
        'The bank gives you a special reward. Collect \$700.',
        'money': 700,
      },

      {
        'title': 'UNO JACKPOT',
        'message':
        'Amazing! You hit the UNO jackpot. Collect \$2000.',
        'money': 2000,
      },
    ];

    final card =
    unoCards[
    random.nextInt(unoCards.length)];

    final moneyChange =
    card['money'] as int;

    setState(() {
      playerMoney[player] += moneyChange;

      _checkBankruptcy(player);
    });

    await _syncGameState();

    showDialog(
      context: context,

      builder: (context) {

        final isPositive =
            moneyChange >= 0;

        return AlertDialog(

          title: Text(
            'UNO • ${card['title'] as String}',

            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [

              Text(
                card['message'] as String,

                style: const TextStyle(
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                isPositive
                    ? '+\$${moneyChange}'
                    : '-\$${moneyChange.abs()}',

                style: TextStyle(
                  fontSize: 24,
                  fontWeight:
                  FontWeight.w900,

                  color: isPositive
                      ? Colors.green
                      : Colors.red,
                ),
              ),
            ],
          ),

          actions: [

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child: const Text(
                'CONTINUE',
              ),
            ),
          ],
        );
      },
    );
  }
  Future<void> _showJailDialog(int player) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            '🚔 JAIL',
            style: TextStyle(
              fontWeight: FontWeight.w900,
            ),
          ),

          content: Text(
            '${widget.playerNames[player]} is in JAIL!\n\n'
                'Choose one option:\n\n'
                '💰 Pay \$2500\n'
                'OR\n'
                '⏳ Miss 3 turns',
          ),

          actions: [
            // PAY FINE
            if (playerMoney[player] >= 2500)
              ElevatedButton(
                onPressed: () async {
                  setState(() {
                    playerMoney[player] -= 2500;
                    jailTurns[player] = 0;
                  });

                  await _syncGameState();

                  Navigator.pop(context);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '🚔 Jail fine of \$2500 paid.',
                      ),
                    ),
                  );
                },
                child: const Text('PAY \$2500'),
              ),

            // MISS 3 TURNS
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      '⏳ You must miss 3 turns.',
                    ),
                  ),
                );
              },
              child: const Text('MISS 3 TURNS'),
            ),
          ],
        );
      },
    );
  }
}