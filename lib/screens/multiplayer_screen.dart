
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'business_board_screen.dart';

class MultiplayerScreen extends StatefulWidget {
  const MultiplayerScreen({super.key});

  @override
  State<MultiplayerScreen> createState() => _MultiplayerScreenState();
}

class _MultiplayerScreenState extends State<MultiplayerScreen> {
  bool _creatingRoom = false;
  bool _joiningRoom = false;

  String? _currentRoomCode;

  // ============================================================
  // GENERATE ROOM CODE
  // ============================================================

  String _generateRoomCode() {
    const characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();

    return List.generate(
      6,
          (_) => characters[random.nextInt(characters.length)],
    ).join();
  }

  // ============================================================
  // CREATE ROOM
  // ============================================================

  Future<void> _createRoom() async {
    if (_creatingRoom || _joiningRoom) return;

    setState(() {
      _creatingRoom = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Player login nahi hua.');
      }

      String roomCode = '';
      DocumentSnapshot<Map<String, dynamic>>? existingRoom;

      do {
        roomCode = _generateRoomCode();

        existingRoom = await FirebaseFirestore.instance
            .collection('rooms')
            .doc(roomCode)
            .get();
      } while (existingRoom.exists);

      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomCode)
          .set({
        'roomCode': roomCode,
        'hostId': user.uid,
        'status': 'waiting',
        'maxPlayers': 6,
        'players': [
          {
            'uid': user.uid,
            'name': 'Player 1',
            'isHost': true,
          }
        ],
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        _creatingRoom = false;
        _currentRoomCode = roomCode;
      });

      // Directly lobby open
      _openLobby(roomCode);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _creatingRoom = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Room create nahi hua: $e'),
        ),
      );
    }
  }

  // ============================================================
  // JOIN ROOM
  // ============================================================

  Future<void> _joinRoom(String roomCode) async {
    if (_joiningRoom || _creatingRoom) return;

    setState(() {
      _joiningRoom = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Player login nahi hua.');
      }

      final roomRef = FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomCode);

      final roomSnapshot = await roomRef.get();

      if (!roomSnapshot.exists) {
        throw Exception('Room nahi mila. Room Code check karo.');
      }

      final roomData = roomSnapshot.data();

      if (roomData == null) {
        throw Exception('Room data nahi mila.');
      }

      final status = roomData['status'];

      if (status != 'waiting') {
        throw Exception('Ye room already start ho chuka hai.');
      }

      final List<dynamic> players = List<dynamic>.from(
        roomData['players'] ?? [],
      );

      final alreadyJoined = players.any(
            (player) => player['uid'] == user.uid,
      );

      if (alreadyJoined) {
        if (!mounted) return;

        setState(() {
          _joiningRoom = false;
          _currentRoomCode = roomCode;
        });

        _openLobby(roomCode);
        return;
      }

      final maxPlayers = roomData['maxPlayers'] ?? 6;

      if (players.length >= maxPlayers) {
        throw Exception(
          'Room full hai. Maximum 6 players allowed hain.',
        );
      }

      final playerNumber = players.length + 1;

      players.add({
        'uid': user.uid,
        'name': 'Player $playerNumber',
        'isHost': false,
      });

      await roomRef.update({
        'players': players,
      });

      if (!mounted) return;

      setState(() {
        _joiningRoom = false;
        _currentRoomCode = roomCode;
      });

      _openLobby(roomCode);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _joiningRoom = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Room join nahi hua: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // JOIN ROOM DIALOG
  // ============================================================

  void _showJoinRoomDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF5F7FA),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Join Room 🎮',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: Colors.black,
            ),
          ),

          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            autofocus: true,

            decoration: InputDecoration(
              labelText: 'Room Code',
              hintText: 'Example: AB12CD',
              labelStyle: const TextStyle(
                color: Color(0xFF1565C0),
                fontWeight: FontWeight.w700,
              ),
              hintStyle: const TextStyle(
                color: Colors.black54,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Color(0xFF1565C0),
                  width: 2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: Color(0xFF607DAB),
                  width: 2,
                ),
              ),
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'CANCEL',
                style: TextStyle(
                  color: Color(0xFF1565C0),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),

            ElevatedButton(
              onPressed: () {
                final roomCode =
                controller.text.trim().toUpperCase();

                if (roomCode.length != 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '6 character Room Code enter karo.',
                      ),
                    ),
                  );

                  return;
                }

                Navigator.pop(dialogContext);

                _joinRoom(roomCode);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'JOIN',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // OPEN LIVE LOBBY
  // ============================================================

  void _openLobby(String roomCode) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LobbyScreen(
          roomCode: roomCode,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD MAIN MULTIPLAYER SCREEN
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      appBar: AppBar(
        title: const Text(
          'Online Multiplayer',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 44,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 30),

                    const Icon(
                      Icons.public,
                      size: 80,
                      color: Color(0xFF1565C0),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'PLAY ONLINE',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Play Business King with friends\nfrom different devices.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 45),

                    // CREATE ROOM
                    SizedBox(
                      width: double.infinity,
                      height: 60,

                      child: ElevatedButton.icon(
                        onPressed:
                        _creatingRoom || _joiningRoom
                            ? null
                            : _createRoom,

                        icon: _creatingRoom
                            ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Icon(
                          Icons.add_circle,
                        ),

                        label: Text(
                          _creatingRoom
                              ? 'CREATING ROOM...'
                              : 'CREATE ROOM',

                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1565C0),
                          foregroundColor: Colors.white,

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // JOIN ROOM
                    SizedBox(
                      width: double.infinity,
                      height: 60,

                      child: OutlinedButton.icon(
                        onPressed:
                        _creatingRoom || _joiningRoom
                            ? null
                            : _showJoinRoomDialog,

                        icon: const Icon(
                          Icons.login,
                        ),

                        label: Text(
                          _joiningRoom
                              ? 'JOINING ROOM...'
                              : 'JOIN ROOM',

                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1565C0),

                          side: const BorderSide(
                            color: Color(0xFF1565C0),
                            width: 2,
                          ),

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 35),

                    const Text(
                      '2–6 players • Online',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 15),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ==================================================================
// LIVE LOBBY SCREEN
// ==================================================================

class LobbyScreen extends StatelessWidget {
  final String roomCode;

  const LobbyScreen({
    super.key,
    required this.roomCode,
  });

  // ================================================================
  // START GAME
  // ================================================================

  Future<void> _startGame(
      BuildContext context,
      String currentUserId,
      Map<String, dynamic> roomData,
      ) async {
    final players = List<dynamic>.from(
      roomData['players'] ?? [],
    );

    if (players.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Game start karne ke liye minimum 2 players chahiye.',
          ),
        ),
      );

      return;
    }

    try {
      // ==========================================================
      // INITIAL GAME STATE
      // ==========================================================

      final playerPositions = List<int>.filled(
        players.length,
        0,
      );

      final playerMoney = List<int>.filled(
        players.length,
        10000,
      );

      final playerBankrupt = List<bool>.filled(
        players.length,
        false,
      );

      final jailTurns = List<int>.filled(
        players.length,
        0,
      );

      // 34 board positions
      final propertyOwners = List<int>.filled(
        34,
        -1,
      );

      // Every property starts at Level 1
      final propertyLevels = List<int>.filled(
        34,
        1,
      );

      // ==========================================================
      // SAVE GAME STATE TO FIRESTORE
      // ==========================================================

      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomCode)
          .update({
        'status': 'started',

        // Current turn
        'currentPlayerIndex': 0,

        'gameStartedAt':
        FieldValue.serverTimestamp(),

        // ========================================================
        // COMPLETE GAME STATE
        // ========================================================

        'game': {
          'currentPlayerIndex': 0,

          'playerPositions':
          playerPositions,

          'playerMoney':
          playerMoney,

          'playerBankrupt':
          playerBankrupt,

          'jailTurns':
          jailTurns,

          'propertyOwners':
          propertyOwners,

          'propertyLevels':
          propertyLevels,

          'dice1': 1,

          'rolling': false,
        },
      });
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Game start nahi hua: $e',
          ),
        ),
      );
    }
  }

  // ================================================================
  // BUILD LOBBY
  // ================================================================

  @override
  Widget build(BuildContext context) {
    final currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Player login nahi hua.',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      appBar: AppBar(
        title: const Text(
          'Game Lobby',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        backgroundColor: Colors.transparent,
        elevation: 0,
      ),

      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('rooms')
            .doc(roomCode)
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Lobby error: ${snapshot.error}',
              ),
            );
          }

          if (!snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'Room nahi mila.',
              ),
            );
          }

          final roomData =
          snapshot.data!.data();

          if (roomData == null) {
            return const Center(
              child: Text(
                'Room data unavailable.',
              ),
            );
          }

          final players =
          List<dynamic>.from(
            roomData['players'] ?? [],
          );

          final hostId =
          roomData['hostId'];

          final status =
          roomData['status'];

          final isHost =
              currentUser.uid == hostId;

          // ========================================================
          // GAME STARTED
          // ========================================================

          if (status == 'started') {
            return _GameStartingView(
              players: players,
              roomCode: roomCode,
            );
          }

          // ========================================================
          // LOBBY UI
          // ========================================================

          return Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                // ROOM CODE
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),

                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                    BorderRadius.circular(18),
                  ),

                  child: Column(
                    children: [
                      const Text(
                        'ROOM CODE',
                        style: TextStyle(
                          color: Colors.grey,
                          fontWeight:
                          FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        roomCode,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight:
                          FontWeight.w900,
                          letterSpacing: 5,
                          color:
                          Color(0xFF00695C),
                        ),
                      ),

                      const SizedBox(height: 5),

                      const Text(
                        'Friends ko ye code bhejo',
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // PLAYER COUNT
                Row(
                  children: [
                    const Text(
                      'Players',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),

                    const Spacer(),

                    Container(
                      padding:
                      const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),

                      decoration: BoxDecoration(
                        color:
                        const Color(0xFFE8F1FF),
                        borderRadius:
                        BorderRadius.circular(20),
                      ),

                      child: Text(
                        '${players.length} / 6',
                        style: const TextStyle(
                          color:
                          Color(0xFF00695C),
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // PLAYER LIST
                Expanded(
                  child: ListView.builder(
                    itemCount: players.length,
                    itemBuilder:
                        (context, index) {
                      final player =
                      Map<String, dynamic>.from(
                        players[index],
                      );

                      final playerName =
                          player['name'] ??
                              'Player ${index + 1}';

                      final playerUid =
                          player['uid'] ?? '';

                      final playerIsHost =
                          player['isHost'] ==
                              true;

                      final isMe =
                          playerUid ==
                              currentUser.uid;

                      return Container(
                        margin:
                        const EdgeInsets.only(
                          bottom: 10,
                        ),

                        decoration:
                        BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                          BorderRadius.circular(
                            16,
                          ),
                        ),

                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                            playerIsHost
                                ? const Color(
                              0xFFFFC107,
                            )
                                : const Color(
                              0xFFE0F2F1,
                            ),

                            child: Icon(
                              playerIsHost
                                  ? Icons
                                  .workspace_premium
                                  : Icons.person,
                              color: playerIsHost
                                  ? Colors.white
                                  : const Color(
                                0xFF00695C,
                              ),
                            ),
                          ),

                          title: Text(
                            isMe
                                ? '$playerName (You)'
                                : playerName,

                            style: const TextStyle(
                              fontWeight:
                              FontWeight.bold,
                            ),
                          ),

                          subtitle: Text(
                            playerIsHost
                                ? 'Host 👑'
                                : 'Player',
                          ),

                          trailing: playerIsHost
                              ? const Icon(
                            Icons.star,
                            color:
                            Color(0xFFFFC107),
                          )
                              : null,
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 15),

                // ==================================================
                // HOST START BUTTON
                // ==================================================

                if (isHost)
                  SizedBox(
                    width: double.infinity,
                    height: 58,

                    child: ElevatedButton.icon(
                      onPressed: players.length < 2
                          ? null
                          : () {
                        _startGame(
                          context,
                          currentUser.uid,
                          roomData,
                        );
                      },

                      icon: const Icon(
                        Icons.play_arrow,
                      ),

                      label: Text(
                        players.length < 2
                            ? 'WAITING FOR PLAYERS'
                            : 'START GAME',

                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),

                      style:
                      ElevatedButton.styleFrom(
                        backgroundColor:
                        const Color(
                          0xFF00695C,
                        ),
                        foregroundColor:
                        Colors.white,

                        shape:
                        RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(
                            16,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding:
                    const EdgeInsets.all(16),

                    decoration: BoxDecoration(
                      color:
                      const Color(0xFFE8F1FF),
                      borderRadius:
                      BorderRadius.circular(16),
                    ),

                    child: const Row(
                      mainAxisAlignment:
                      MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child:
                          CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        ),

                        SizedBox(width: 12),

                        Text(
                          'Waiting for host to start...',
                          style: TextStyle(
                            fontWeight:
                            FontWeight.bold,
                            color:
                            Color(0xFF00695C),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ==================================================================
// GAME STARTING VIEW
// ==================================================================

class _GameStartingView extends StatelessWidget {
  final List<dynamic> players;
  final String roomCode;

  const _GameStartingView({
    required this.players,
    required this.roomCode,
  });

  @override
  Widget build(BuildContext context) {
    final playerNames = players.map<String>((player) {
      final data = Map<String, dynamic>.from(player);
      return data['name']?.toString() ?? 'Player';
    }).toList();

    return BusinessBoardScreen(
      playerCount: players.length,
      playerNames: playerNames,
      roomCode: roomCode,
      isRanked: false,
    );
  }
}