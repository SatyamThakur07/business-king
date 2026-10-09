
import 'package:audioplayers/audioplayers.dart';
import 'dart:math';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';
import '../models/property.dart';
import '../game/game_data.dart';

class BusinessBoardScreen extends StatefulWidget {
  final int playerCount;
  final List<String> playerNames;
  final String roomCode;
  final bool isRanked;
  const BusinessBoardScreen({
    super.key,
    required this.playerCount,
    required this.playerNames,
    required this.roomCode,
    required this.isRanked,
  });

  @override
  State<BusinessBoardScreen> createState() =>
      _BusinessBoardScreenState();
}

class _BusinessBoardScreenState
    extends State<BusinessBoardScreen> {

  Stream<int> _coinsStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(0);

    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots()
        .map((snapshot) => (snapshot.data()?['coins'] as num?)?.toInt() ?? 0);
  }

  Stream<int> _diamondsStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(0);

    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots()
        .map((snapshot) => (snapshot.data()?['diamonds'] as num?)?.toInt() ?? 0);
  }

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

  Timer? _rankedTimer;
  Timer? _notificationTimer;
  int _rankedSecondsRemaining = 900;
  bool _rankedTimeOver = false;
  bool _soundEnabled = true;
  String? _gameNotification;

  List<int> _rankedEliminatedPlayers = [];
  bool _rankedRewardsGiven = false;
  // =======================================================
  // CURRENT PLAYER
  // =======================================================

  int currentPlayer = 0;

  // =======================================================
  // DICE
  // =======================================================

  int dice1 = 1;
  bool rolling = false;
  bool _isBotPlayer(int playerIndex) {
    if (widget.roomCode.isNotEmpty) return false;

    return playerIndex > 0 &&
        widget.playerNames[playerIndex].startsWith('Rival Bot');
  }
  final AudioPlayer _dicePlayer = AudioPlayer();
  final AudioPlayer _movePlayer = AudioPlayer();
  final AudioPlayer _bgPlayer = AudioPlayer();
  final TextEditingController _chatController =
  TextEditingController();

  bool _isSendingMessage = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _gameSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _boardThemeSubscription;
  final String currentUserId =
      FirebaseAuth.instance.currentUser?.uid ?? '';
  String currentTurnUid = '';
  String? _localProfileImagePath;
  String? _selectedAvatarPath;
  List<Map<String, dynamic>> _roomPlayerData = [];

  // The board shop stores the selected skin in players/{uid}.equippedBoard.
  // Classic is the exact original board and is the safe fallback.
  String _equippedBoardId = 'classic';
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
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ));

    _loadSoundPreference();
    _loadCurrentProfileImage();
    _listenToEquippedBoard();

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
    if (widget.isRanked) {
      _startRankedTimer();
    }
  }
  Future<void> _loadCurrentProfileImage() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('players')
          .doc(user.uid)
          .get();

      final data = doc.data();
      String? localPath;
      final localPhotoName = data?['localPhotoName']?.toString();

      if (localPhotoName != null && localPhotoName.isNotEmpty) {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$localPhotoName');
        if (await file.exists()) {
          localPath = file.path;
        }
      }

      if (!mounted) return;
      setState(() {
        _localProfileImagePath = localPath;
        _selectedAvatarPath = data?['avatarPath']?.toString();
      });
    } catch (e) {
      debugPrint('Board profile image load error: $e');
    }
  }

  void _listenToEquippedBoard() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _boardThemeSubscription = FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots()
        .listen((snapshot) {
      final data = snapshot.data();
      final equipped = data?['equippedBoard']?.toString();

      // If the field does not exist, or contains an unknown value,
      // keep the original Classic board.
      final nextBoard = const {
        'classic',
        'emerald',
        'royal_purple',
        'ruby',
      }.contains(equipped)
          ? equipped!
          : 'classic';

      if (!mounted || nextBoard == _equippedBoardId) return;

      setState(() {
        _equippedBoardId = nextBoard;
      });
    });
  }

  Color _boardPrimaryColor() {
    switch (_equippedBoardId) {
      case 'emerald':
        return const Color(0xFF087A58);
      case 'royal_purple':
        return const Color(0xFF6934B8);
      case 'ruby':
        return const Color(0xFF9B1831);
      case 'classic':
      default:
        return const Color(0xFF0A4D9C);
    }
  }

  Color _boardSecondaryColor() {
    switch (_equippedBoardId) {
      case 'emerald':
        return const Color(0xFF033D2D);
      case 'royal_purple':
        return const Color(0xFF281052);
      case 'ruby':
        return const Color(0xFF4A0714);
      case 'classic':
      default:
        return const Color(0xFF062B59);
    }
  }

  Color _boardAccentColor() {
    switch (_equippedBoardId) {
      case 'emerald':
        return const Color(0xFF42F5B5);
      case 'royal_purple':
        return const Color(0xFFD19CFF);
      case 'ruby':
        return const Color(0xFFFF7182);
      case 'classic':
      default:
        return const Color(0xFF0A65C8);
    }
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

      _roomPlayerData = players
          .whereType<Map>()
          .map((player) => Map<String, dynamic>.from(player))
          .toList();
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
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _gameSubscription?.cancel();
    _boardThemeSubscription?.cancel();

    _bgPlayer.stop();
    _chatController.dispose();
    _dicePlayer.dispose();
    _movePlayer.dispose();
    _bgPlayer.dispose();
    _rankedTimer?.cancel();
    _notificationTimer?.cancel();
    super.dispose();
  }
  Future<void> _loadSoundPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('business_king_sound_enabled') ?? true;
    if (!mounted) return;
    setState(() => _soundEnabled = enabled);
    if (enabled) {
      await _startBackgroundMusic();
    }
  }

  Future<void> _setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('business_king_sound_enabled', enabled);
    if (!mounted) return;
    setState(() => _soundEnabled = enabled);
    if (enabled) {
      await _startBackgroundMusic();
    } else {
      await _bgPlayer.stop();
      await _dicePlayer.stop();
      await _movePlayer.stop();
    }
  }

  Future<void> _startBackgroundMusic() async {
    if (!_soundEnabled) return;
    await _bgPlayer.setReleaseMode(ReleaseMode.loop);
    await _bgPlayer.play(
      AssetSource('sounds/background.mp3'),
    );
  }

  void _showGameNotification(String message) {
    if (!mounted) return;
    _notificationTimer?.cancel();
    setState(() => _gameNotification = message);
    _notificationTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _gameNotification = null);
    });
  }

  Widget _gameTimerBadge() {
    final total = _rankedSecondsRemaining.clamp(0, 5999);
    final minutes = total ~/ 60;
    final seconds = total % 60;
    final text = widget.isRanked
        ? '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
        : 'FREE';
    return Container(
      width: 61,
      height: 43,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          colors: [Color(0xFF0E71C6), Color(0xFF062F68)],
        ),
        border: Border.all(color: const Color(0xFF20B5FF), width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.timer_rounded, color: Color(0xFFFFD166), size: 16),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
              decoration: const BoxDecoration(
                color: Color(0xFF082A66),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 45, height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white30,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.settings_rounded, color: Color(0xFFFFD166), size: 26),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text('SETTINGS', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.08),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: SwitchListTile(
                      value: _soundEnabled,
                      onChanged: (value) async {
                        await _setSoundEnabled(value);
                        setSheetState(() {});
                      },
                      activeColor: const Color(0xFFFFD166),
                      secondary: Icon(
                        _soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                        color: const Color(0xFFFFD166),
                      ),
                      title: const Text('GAME SOUND', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                      subtitle: Text(
                        _soundEnabled ? 'Music and game sound are ON' : 'Music and game sound are OFF',
                        style: const TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  void _startRankedTimer() {
    _rankedTimer?.cancel();

    _rankedTimer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {

        if (!mounted || !widget.isRanked) {
          timer.cancel();
          return;
        }

        if (_rankedSecondsRemaining <= 1) {
          timer.cancel();

          setState(() {
            _rankedSecondsRemaining = 0;
            _rankedTimeOver = true;
          });

          _finishRankedByTime();
          return;
        }

        setState(() {
          _rankedSecondsRemaining--;
        });
      },
    );
  }
  Future<void> _finishRankedByTime() async {
    if (!widget.isRanked) return;

    _rankedTimer?.cancel();

    final finishOrder = _getRankedWealthOrder();

    await _showRankedResults(
      customFinishOrder: finishOrder,
    );
  }

  Future<void> _sendGameMessage() async {
    final message = _chatController.text.trim();

    if (message.isEmpty || _isSendingMessage) return;

    if (widget.roomCode.isEmpty) {
      _showGameNotification('Chat is available in online games only.');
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
        _showGameNotification('Message failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSendingMessage = false);
      }
    }
  }

  void _openGameChat() {
    if (widget.roomCode.isEmpty) {
      _showGameNotification('Start an online room to use chat.');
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
  // MAIN UI - PREMIUM BUSINESS KING BOARD
  // =======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFF0B6FBD),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              _buildPremiumTopBar(),
              _currentPlayerBar(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 2, 5, 2),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 0.70,
                      child: _buildBoard(),
                    ),
                  ),
                ),
              ),
              _diceArea(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPremiumTopBar() {
    return Container(
      height: 62,
      padding: const EdgeInsets.fromLTRB(7, 5, 7, 5),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF138BE6), Color(0xFF0754A4)],
        ),
      ),
      child: Row(
        children: [
          _headerIconButton(
            icon: Icons.arrow_back_rounded,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0D6BC0), Color(0xFF032F6C)],
                ),
                border: Border.all(
                  color: const Color(0xFF16B9FF),
                  width: 1.3,
                ),
              ),
              child: Image.asset(
                'assets/images/board_header_logo.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'BUSINESS KING',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          StreamBuilder<int>(
            stream: _coinsStream(),
            builder: (context, snapshot) => _compactCurrency(
              Icons.monetization_on_rounded,
              snapshot.data ?? 0,
              const Color(0xFFFFD166),
            ),
          ),
          const SizedBox(width: 4),
          StreamBuilder<int>(
            stream: _diamondsStream(),
            builder: (context, snapshot) => _compactCurrency(
              Icons.diamond_rounded,
              snapshot.data ?? 0,
              const Color(0xFF40C4FF),
            ),
          ),
          const SizedBox(width: 4),
          _gameTimerBadge(),
          const SizedBox(width: 4),
          _headerIconButton(
            icon: Icons.settings_rounded,
            onPressed: _showSettings,
          ),
        ],
      ),
    );
  }

  Widget _headerIconButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 43,
          height: 49,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF167ED2), Color(0xFF053E86)],
            ),
            border: Border.all(
              color: const Color(0xFF25B8FF),
              width: 1.3,
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 27),
        ),
      ),
    );
  }

  Widget _compactCurrency(IconData icon, int value, Color color) {
    return Container(
      constraints: const BoxConstraints(minWidth: 48, maxWidth: 76),
      height: 43,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [Color(0xFF0E71C6), Color(0xFF062F68)],
        ),
        border: Border.all(color: const Color(0xFF20B5FF), width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 3),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$value',
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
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
  // CURRENT PLAYER BAR
  // =======================================================
  int _getPlayerPropertyValue(int playerIndex) {
    int total = 0;

    for (int position = 0; position < propertyOwners.length; position++) {
      if (propertyOwners[position] != playerIndex) continue;

      final property = gameProperties.firstWhere(
            (p) => p.position == position,
      );

      total += property.price;

      // Include the value of upgrades in the player's total wealth,
      // matching the same wealth calculation used by ranked results.
      if (propertyLevels[position] == 2) {
        total += 500;
      } else if (propertyLevels[position] == 3) {
        total += 1300;
      }
    }

    return total;
  }

  int _getPlayerTotalWealth(int playerIndex) {
    return playerMoney[playerIndex] + _getPlayerPropertyValue(playerIndex);
  }

  void _showPlayerDetails([int? playerIndex]) {
    final selectedPlayer = playerIndex ?? currentPlayer;

    if (selectedPlayer < 0 || selectedPlayer >= playerMoney.length) {
      return;
    }

    final properties = gameProperties.where(
          (property) => propertyOwners[property.position] == selectedPlayer,
    ).toList();

    final cash = playerMoney[selectedPlayer];
    final propertyValue = _getPlayerPropertyValue(selectedPlayer);
    final totalWealth = _getPlayerTotalWealth(selectedPlayer);
    final playerName = selectedPlayer < widget.playerNames.length
        ? widget.playerNames[selectedPlayer]
        : 'Player ${selectedPlayer + 1}';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF7FAFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          title: Row(
            children: [
              _playerAvatar(selectedPlayer, size: 46),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: Color(0xFF082F63),
                      ),
                    ),
                    Text(
                      'PLAYER ${selectedPlayer + 1}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.62,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0D73C9), Color(0xFF06396F)],
                      ),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'TOTAL WEALTH',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '\$$totalWealth',
                          style: const TextStyle(
                            color: Color(0xFF36F58E),
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _playerDetailStat(
                                'CASH',
                                '\$$cash',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _playerDetailStat(
                                'PROPERTY',
                                '\$$propertyValue',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'PURCHASED PROPERTIES',
                    style: TextStyle(
                      color: Color(0xFF082F63),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (properties.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'No properties purchased yet.',
                        style: TextStyle(
                          color: Colors.black54,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    ...properties.map((property) {
                      final level = propertyLevels[property.position];
                      final upgradeText = level >= 3
                          ? 'LEVEL 3'
                          : level == 2
                          ? 'LEVEL 2'
                          : 'LEVEL 1';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 7),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF4FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFB7D8F5),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.business_rounded,
                              color: Color(0xFF0A65B4),
                              size: 23,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    property.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF082F63),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    upgradeText,
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '\$${property.price}',
                              style: const TextStyle(
                                color: Color(0xFF0A65B4),
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'CLOSE',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _playerDetailStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _currentPlayerBar() {
    final count = widget.playerCount >= 2 ? 2 : widget.playerCount;
    return Container(
      margin: const EdgeInsets.fromLTRB(6, 2, 6, 2),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B64B5), Color(0xFF063D82)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1AAFFF), width: 1.2),
      ),
      child: Row(
        children: [
          ...List.generate(count, (index) {
            return Expanded(
              child: _playerTurnCard(index),
            );
          }),
          const SizedBox(width: 4),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openGameChat,
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: 48,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF063D82),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: const Color(0xFF238FD1),
                    width: 1.2,
                  ),
                ),
                child: const Icon(
                  Icons.chat_bubble_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _playerTurnCard(int playerIndex) {
    final isTurn = currentPlayer == playerIndex;
    final name = playerIndex < widget.playerNames.length
        ? widget.playerNames[playerIndex]
        : 'Player ${playerIndex + 1}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showPlayerDetails(playerIndex),
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: isTurn ? const Color(0xFF0E78D1) : const Color(0xFF052F67),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: isTurn ? const Color(0xFFFFD52F) : const Color(0xFF238FD1),
              width: isTurn ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              _playerAvatar(playerIndex, size: 42),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isTurn ? 'CURRENT TURN' : 'PLAYER ${playerIndex + 1}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isTurn ? const Color(0xFFFFD52F) : Colors.white60,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '\$${playerMoney[playerIndex]}',
                      maxLines: 1,
                      style: const TextStyle(
                        color: Color(0xFF36F58E),
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              if (isTurn)
                const Icon(
                  Icons.play_arrow_rounded,
                  color: Color(0xFFFFD52F),
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _playerAvatar(int playerIndex, {double size = 43}) {
    String? avatarPath;
    if (playerIndex == 0) {
      avatarPath = _selectedAvatarPath;
    }
    if (playerIndex < _roomPlayerData.length) {
      avatarPath ??= _roomPlayerData[playerIndex]['avatarPath']?.toString();
    }

    Widget child;
    if (playerIndex == 0 && _localProfileImagePath != null) {
      child = Image.file(
        File(_localProfileImagePath!),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    } else if (avatarPath != null && avatarPath.isNotEmpty) {
      child = Image.asset(
        avatarPath,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          'assets/images/bunny.png',
          fit: BoxFit.cover,
        ),
      );
    } else {
      child = Image.asset(
        'assets/images/bunny.png',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.person,
          color: Colors.white,
          size: 28,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  // =======================================================
  // BOARD
  // =======================================================

  Widget _buildBoard() {
    return Container(
      decoration: BoxDecoration(
        color: _boardPrimaryColor(),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _boardSecondaryColor(), width: 5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // TOP: 9 TILES (0 - 8)
          Expanded(
            flex: 11,
            child: Row(
              children: [
                _boardTile(0, 'START', Icons.flag, const Color(0xFFFFD54F)),
                _boardTile(1, 'JAPAN', Icons.location_city, Colors.red.shade100),
                _boardTile(2, 'USA', Icons.location_city, Colors.blue.shade100),
                _boardTile(3, 'UNO', Icons.casino, Colors.orange.shade100),
                _boardTile(4, 'MEXICO', Icons.location_city, Colors.green.shade100),
                _boardTile(5, 'CHANCE', Icons.help, Colors.purple.shade100),
                _boardTile(6, 'CANADA', Icons.location_city, Colors.teal.shade100),
                _boardTile(7, 'AUSTRALIA', Icons.location_city, Colors.orange.shade100),
                _boardTile(8, 'INDIA', Icons.location_city, Colors.amber.shade100),
              ],
            ),
          ),

          // MIDDLE: 8 LEFT + CENTER + 8 RIGHT
          Expanded(
            flex: 60,
            child: Row(
              children: [
                // LEFT: 8 TILES (33 - 26)
                Expanded(
                  flex: 11,
                  child: Column(
                    children: [
                      _sideTile(33, 'RAILWAYS', Colors.blue.shade100),
                      _sideTile(32, 'NETHERLANDS', Colors.green.shade100),
                      _sideTile(31, 'SATELLITE', Colors.blue.shade100),
                      _sideTile(30, 'SOUTH AFRICA', Colors.orange.shade100),
                      _sideTile(29, 'SINGAPORE', Colors.teal.shade100),
                      _sideTile(28, 'UAE', Colors.amber.shade100),
                      _sideTile(27, 'WATERWAYS', Colors.purple.shade100),
                      _sideTile(26, 'SOUTH KOREA', Colors.blue.shade100),
                    ],
                  ),
                ),

                // CENTER BOARD ART
                Expanded(
                  flex: 60,
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _boardAccentColor(),
                        width: 3,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/business_board_bg.png',
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                        ),
                        if (_gameNotification != null)
                          Center(
                            child: IgnorePointer(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                constraints: const BoxConstraints(maxWidth: 280),
                                margin: const EdgeInsets.symmetric(horizontal: 18),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xEE032F6C),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFF69D5FF),
                                    width: 1.4,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black54,
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  _gameNotification!,
                                  textAlign: TextAlign.center,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // RIGHT: 8 TILES (9 - 16)
                Expanded(
                  flex: 11,
                  child: Column(
                    children: [
                      _sideTile(9, 'CHANCE', Colors.purple.shade100),
                      _sideTile(10, 'GERMANY', Colors.grey.shade300),
                      _sideTile(11, 'PARTY HOUSE', Colors.pink.shade100),
                      _sideTile(12, 'GO', const Color(0xFFFFE13B)),
                      _sideTile(13, 'ROADWAYS', Colors.grey.shade300),
                      _sideTile(14, 'MALAYSIA', Colors.amber.shade100),
                      _sideTile(15, 'UNO', Colors.orange.shade100),
                      _sideTile(16, 'UK', Colors.blue.shade100),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // BOTTOM: 9 TILES (25 - 17)
          Expanded(
            flex: 11,
            child: Row(
              children: [
                _boardTile(25, 'CHINA', Icons.location_city, Colors.red.shade100),
                _boardTile(24, 'FRANCE', Icons.location_city, Colors.indigo.shade100),
                _boardTile(23, 'BRAZIL', Icons.location_city, Colors.green.shade100),
                _boardTile(22, 'ITALY', Icons.location_city, Colors.red.shade100),
                _boardTile(21, 'AIRWAYS', Icons.flight, Colors.grey.shade300),
                _boardTile(20, 'SWITZERLAND', Icons.location_city, Colors.blue.shade100),
                _boardTile(19, 'JAIL', Icons.local_police, Colors.orange.shade100),
                _boardTile(18, 'TRAVEL LINE', Icons.flight, Colors.lightBlue.shade100),
                _boardTile(17, 'HONG KONG', Icons.location_city, Colors.pink.shade100),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =======================================================
  // PREMIUM TILES
  // =======================================================

  Widget _boardTile(
      int position,
      String title,
      IconData icon,
      Color color,
      ) {
    return Expanded(
      child: _tileContainer(
        position: position,
        title: title,
        icon: icon,
        color: color,
      ),
    );
  }

  Widget _tileContainer({
    required int position,
    required String title,
    required IconData icon,
    required Color color,
  }) {
    final imagePath = _fullTileImagePath(position);

    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: _boardSecondaryColor(),
          width: 2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imagePath != null)
            Image.asset(
              imagePath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _tileFallback(position, title, icon),
            )
          else
            _tileFallback(position, title, icon),
          if (position != 3 && position != 5 && position != 9 && position != 15)
            _tileNameRentOverlay(position, title),
          _tokensOnTile(position),
          _propertyOwnerBadge(position),
        ],
      ),
    );
  }

  Widget _tileNameRentOverlay(int position, String title) {
    PropertyData? property;
    for (final item in gameProperties) {
      if (item.position == position) {
        property = item;
        break;
      }
    }

    // START, JAIL, CHANCE and UNO stay clean.
    if (property == null) {
      return const SizedBox.shrink();
    }

    final price = _getPropertyRent(position);

    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            // COUNTRY NAME: only a small background exactly around the text.
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 2, left: 2, right: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.38),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                    child: Text(
                      title,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                        shadows: [
                          Shadow(
                            color: Colors.black,
                            blurRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // PRICE: only a small background exactly around the text.
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 2, left: 2, right: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF001B35).withOpacity(0.42),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                    child: Text(
                      'PRICE \$${price}',
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFFE36E),
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                        shadows: [
                          Shadow(
                            color: Colors.black,
                            blurRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _fullTileImagePath(int position) {
    if (position == 1) return 'assets/board/japan.png';
    if (position == 3 || position == 15) return 'assets/board/uno.png';
    if (position == 5 || position == 9) return 'assets/board/chance.png';
    if (position == 0) return 'assets/board/start.jpg';
    if (position == 19) return 'assets/board/jail.jpg';

    final property = gameProperties.cast<PropertyData?>().firstWhere(
          (p) => p!.position == position,
      orElse: () => null,
    );

    if (property != null && property.image.isNotEmpty) {
      return property.image;
    }

    return null;
  }

  Widget _tileFallback(int position, String title, IconData icon) {
    return Container(
      color: Colors.white.withOpacity(0.75),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Icon(iconForPosition(position), size: 22, color: Colors.black87),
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

    String imagePath = '';
    if (position == 0) {
      imagePath = 'assets/board/start.jpg';
    } else if (position == 3 || position == 15) {
      imagePath = 'assets/board/uno.png';
    } else if (position == 5 || position == 9) {
      imagePath = 'assets/board/chance.png';
    }else if (position == 19) {
      imagePath = 'assets/board/jail.jpg';
    }

    if (property == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w900,
              height: 0.95,
            ),
          ),
          const SizedBox(height: 3),
          if (imagePath.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Image.asset(
                imagePath,
                width: 46,
                height: 32,
                fit: BoxFit.cover,
              ),
            )
          else
            Icon(iconForPosition(position), size: 25, color: Colors.black87),
        ],
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 7.5,
            fontWeight: FontWeight.w900,
            height: 0.95,
          ),
        ),
        const SizedBox(height: 3),
        if (property.image.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Image.asset(
              property.image,
              width: 46,
              height: 32,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 46,
                height: 32,
                color: Colors.black12,
                child: Icon(
                  iconForPosition(position),
                  size: 23,
                  color: Colors.black54,
                ),
              ),
            ),
          ),
        const SizedBox(height: 3),
        Text(
          '\$${property.price}',
          style: const TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.w900,
            height: 0.9,
          ),
        ),
        Text(
          'R \$${_getPropertyRent(position)}',
          style: const TextStyle(
            fontSize: 5.8,
            color: Colors.black54,
            fontWeight: FontWeight.bold,
            height: 0.9,
          ),
        ),
      ],
    );
  }

  IconData iconForPosition(int position) {
    if (position == 0) return Icons.flag_rounded;
    if (position == 3 || position == 15) return Icons.casino_rounded;
    if (position == 5 || position == 9) return Icons.help_rounded;
    if (position == 19) return Icons.lock_rounded;
    if (position == 18 || position == 21) return Icons.flight_rounded;
    return Icons.location_city_rounded;
  }

  Widget _sideTile(
      int position,
      String title,
      Color color,
      ) {
    return Expanded(
      child: _tileContainer(
        position: position,
        title: title,
        icon: iconForPosition(position),
        color: color,
      ),
    );
  }

  Widget _propertyOwnerBadge(int position) {
    final owner = propertyOwners[position];
    if (owner == -1) return const SizedBox();

    return Positioned(
      top: 3,
      right: 3,
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: playerColors[owner % playerColors.length],
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: const [
            BoxShadow(color: Colors.black45, blurRadius: 3),
          ],
        ),
        child: Center(
          child: Text(
            'P${owner + 1}\nL${propertyLevels[position]}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 5.7,
              fontWeight: FontWeight.w900,
              height: 0.9,
            ),
          ),
        ),
      ),
    );
  }

  int _getPropertyRent(int position) {
    final property = gameProperties.firstWhere((p) => p.position == position);
    final level = propertyLevels[position];
    if (level == 1) return property.rent;
    if (level == 2) return property.rent * 2;
    return property.rent * 3;
  }

  void _checkBankruptcy(int player) {
    if (playerMoney[player] <= -800 &&
        !playerBankrupt[player]) {
      playerBankrupt[player] = true;
      if (widget.isRanked &&
          !_rankedEliminatedPlayers.contains(player)) {
        _rankedEliminatedPlayers.add(player);
      }
      for (int i = 0; i < propertyOwners.length; i++) {
        if (propertyOwners[i] == player) {
          propertyOwners[i] = -1;
          propertyLevels[i] = 1;
        }
      }
    }
  }
  List<int> _getRankedFinishOrder() {
    final activePlayers = <int>[];

    for (int i = 0; i < widget.playerCount; i++) {
      if (!playerBankrupt[i]) {
        activePlayers.add(i);
      }
    }

    final finishOrder = <int>[];

    // Winner / last remaining player
    if (activePlayers.isNotEmpty) {
      finishOrder.add(activePlayers.first);
    }

    // Eliminated players: last eliminated = higher position
    for (final player in _rankedEliminatedPlayers.reversed) {
      if (!finishOrder.contains(player)) {
        finishOrder.add(player);
      }
    }

    return finishOrder;
  }
  List<int> _getRankedWealthOrder() {
    final wealth = <int, int>{};

    for (int player = 0; player < widget.playerCount; player++) {
      int total = playerMoney[player];

      for (int position = 0; position < propertyOwners.length; position++) {
        if (propertyOwners[position] == player) {
          final property = gameProperties.firstWhere(
                (p) => p.position == position,
          );

          total += property.price;

          if (propertyLevels[position] == 2) {
            total += 500;
          } else if (propertyLevels[position] == 3) {
            total += 1300;
          }
        }
      }

      wealth[player] = total;
    }

    final order = List<int>.generate(
      widget.playerCount,
          (index) => index,
    );

    order.sort(
          (a, b) => wealth[b]!.compareTo(wealth[a]!),
    );

    return order;
  }
  Future<void> _showRankedResults({
    List<int>? customFinishOrder,
  }) async {
    if (_rankedRewardsGiven) return;
    if (!widget.isRanked) return;
    _rankedRewardsGiven = true;

    final finishOrder =
        customFinishOrder ?? _getRankedFinishOrder();

    // ============================================================
    // GIVE RANKED COINS TO CURRENT PLAYER ONLY
    // ============================================================

    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser != null && finishOrder.isNotEmpty) {

      // Current logged-in player is always Player 1 in Ranked Match
      // so reward is based on Player 1's finishing position.
      final myPlayerIndex = 0;
      final myPosition = finishOrder.indexOf(myPlayerIndex);

      int reward = 0;

      if (myPosition == 0) {
        reward = 200;
      } else if (myPosition == 1 && widget.playerCount >= 3) {
        reward = 100;
      } else if (myPosition == 2 && widget.playerCount >= 3) {
        reward = 50;
      }

      if (reward > 0) {
        await FirebaseFirestore.instance
            .collection('players')
            .doc(currentUser.uid)
            .update({
          'coins': FieldValue.increment(reward),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    if (!mounted) return;

    final topPlayers = <Widget>[];

    for (int i = 0; i < finishOrder.length; i++) {
      final player = finishOrder[i];

      String positionText;
      int reward = 0;

      if (i == 0) {
        positionText = '🏆 WINNER';
        reward = 200;
      } else if (i == 1 && widget.playerCount >= 3) {
        positionText = '🥈 RUNNER UP';
        reward = 100;
      } else if (i == 2 && widget.playerCount >= 3) {
        positionText = '🥉 3RD PLACE';
        reward = 50;
      } else {
        positionText = '${i + 1}TH PLACE';
        reward = 0;
      }

      topPlayers.add(
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${i + 1}. ${widget.playerNames[player]}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    positionText,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (reward > 0)
                    Text(
                      '+$reward 🪙',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else
                    const Text(
                      'Do your best in next game champ!',
                      style: TextStyle(
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.right,
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            '🏆 RANKED RESULTS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w900,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: topPlayers,
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('CONTINUE'),
              ),
            ),
          ],
        );
      },
    );
  }
  void _moveToNextPlayer() {
    int nextPlayer =
        (currentPlayer + 1) % widget.playerCount;

    while (playerBankrupt[nextPlayer]) {
      nextPlayer =
          (nextPlayer + 1) % widget.playerCount;
    }

    currentPlayer = nextPlayer;

    if (_isBotPlayer(currentPlayer)) {
      Future.delayed(
        const Duration(milliseconds: 900),
            () {
          if (!mounted) return;

          if (!rolling &&
              !playerBankrupt[currentPlayer] &&
              _isBotPlayer(currentPlayer)) {
            _rollDice();
          }
        },
      );
    }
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
    _showGameNotification('${property.name} sold for \$${sellPrice}');
  }


  // =======================================================
  // PLAYER TOKENS
  // =======================================================

  Widget _tokensOnTile(int position) {
    final playersHere = <int>[];
    for (int i = 0; i < playerPositions.length; i++) {
      if (playerPositions[i] == position) playersHere.add(i);
    }

    if (playersHere.isEmpty) return const SizedBox();

    return Positioned(
      left: 3,
      bottom: 3,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: playersHere.map((playerIndex) {
          return Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(
              color: playerColors[playerIndex % playerColors.length],
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: const [
                BoxShadow(color: Colors.black45, blurRadius: 3),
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
    final isMyTurn = widget.roomCode.isEmpty || currentUserId == currentTurnUid;
    final isBotTurn = _isBotPlayer(currentPlayer);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 7),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2D83B8), Color(0xFF063D75)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // DICE + QUICK INFO BUTTONS
          SizedBox(
            height: 58,
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _diceInfoButton(
                      icon: Icons.price_check_rounded,
                      label: 'PRICE LIST',
                      onPressed: _showPriceList,
                    ),
                  ),
                ),
                _diceWidget(dice1),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _diceInfoButton(
                      icon: Icons.menu_book_rounded,
                      label: 'RULES',
                      onPressed: _showGameRules,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFE33B), Color(0xFFFFA600)],
                ),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 7,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed:
                rolling ||
                    _rankedTimeOver ||
                    playerBankrupt[currentPlayer] ||
                    !isMyTurn ||
                    isBotTurn
                    ? null
                    : _rollDice,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  disabledBackgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: const Color(0xFF121212),
                  disabledForegroundColor: const Color(0xFF555555),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: EdgeInsets.zero,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.chevron_left_rounded, size: 28),
                      const SizedBox(width: 7),
                      Text(
                        _rankedTimeOver
                            ? 'TIME OVER'
                            : isBotTurn
                            ? 'BOT IS PLAYING...'
                            : rolling
                            ? 'ROLLING...'
                            : 'ROLL DICE',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Icon(Icons.chevron_right_rounded, size: 28),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _diceInfoButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 112,
      height: 48,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0F86D7),
                  Color(0xFF064A8D),
                ],
              ),
              border: Border.all(
                color: Color(0xFF69D5FF),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black38,
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      color: Colors.white,
                      size: 19,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _money(int value) => '\$$value';

  Future<void> _showPriceList() async {
    final properties = [...gameProperties]
      ..sort((a, b) => a.position.compareTo(b.position));

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final maxHeight = MediaQuery.of(dialogContext).size.height * 0.72;

        return AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titlePadding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
          contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          title: Row(
            children: [
              const Icon(
                Icons.price_check_rounded,
                color: Color(0xFF0875C9),
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'PRICE LIST',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            height: maxHeight,
            width: double.maxFinite,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Level 1 rent = base rent • Level 2 = ×2 • Level 3 = ×3\n'
                        'Upgrade: Level 1 → 2 = \$500 • Level 2 → 3 = \$800',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF174B70),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Scrollbar(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          for (int i = 0; i < properties.length; i++)
                            _priceListRow(
                              serial: i + 1,
                              property: properties[i],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0B6FBD),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                child: const Text(
                  'CLOSE',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _priceListRow({
    required int serial,
    required PropertyData property,
  }) {
    final baseRent = property.rent;
    final level2Rent = baseRent * 2;
    final level3Rent = baseRent * 3;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
      decoration: BoxDecoration(
        color: serial.isOdd ? Colors.white : const Color(0xFFF3F8FC),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFD4E6F2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 25,
                height: 25,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFF0B6FBD),
                  shape: BoxShape.circle,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$serial',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  property.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF123B59),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'PRICE ${_money(property.price)}',
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0875C9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              _miniInfoChip('L1 ${_money(baseRent)}'),
              _miniInfoChip('L2 ${_money(level2Rent)}'),
              _miniInfoChip('L3 ${_money(level3Rent)}'),
              if (baseRent > 0) _miniInfoChip('UP 500 / 800'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniInfoChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F5FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF164A6B),
        ),
      ),
    );
  }

  Future<void> _showGameRules() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final maxHeight = MediaQuery.of(dialogContext).size.height * 0.74;

        return AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titlePadding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
          contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          title: Row(
            children: [
              const Icon(
                Icons.menu_book_rounded,
                color: Color(0xFF0875C9),
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'GAME RULES',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            height: maxHeight,
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ruleSection(
                    '🎲 DICE & TURN',
                    [
                      'On your turn, press ROLL DICE to move.',
                      'After movement and any tile action, the turn passes to the next active player.',
                    ],
                  ),
                  _ruleSection(
                    '🏠 PROPERTY',
                    [
                      'When you land on an unowned property, you can buy it if you have enough money.',
                      'Owned properties charge rent to players who land on them.',
                      'Property levels are 1, 2 and 3. Upgrade Level 1 → 2 for \$500 and Level 2 → 3 for \$800.',
                      'Rent increases to ×2 at Level 2 and ×3 at Level 3.',
                    ],
                  ),
                  _ruleSection(
                    '💰 GO',
                    [
                      'Landing on GO gives the current player a \$1000 bonus.',
                    ],
                  ),
                  _ruleSection(
                    '🃏 CHANCE — ALL OUTCOMES',
                    [
                      'BUSINESS BONUS: Collect \$1000.',
                      'TAX NOTICE: Pay \$500.',
                      'LUCKY INVESTMENT: Collect \$750.',
                      'MARKET CRASH: Lose \$800.',
                      'TRADE DEAL: Collect \$1200.',
                      'TRAVEL EXPENSE: Pay \$400.',
                      'BANK REWARD: Collect \$600.',
                      'BUSINESS FINE: Pay \$700.',
                      'NEW INVESTOR: Collect \$1500.',
                      'EMERGENCY EXPENSE: Pay \$1000.',
                    ],
                  ),
                  _ruleSection(
                    '🌈 UNO — ALL OUTCOMES',
                    [
                      'UNO BONUS: Collect \$1000.',
                      'UNO TAX: Pay \$500.',
                      'UNO REWARD: Collect \$800.',
                      'UNO LOSS: Lose \$700.',
                      'LUCKY UNO: Collect \$1500.',
                      'UNO FINE: Pay \$600.',
                      'INVESTOR BONUS: Collect \$1200.',
                      'MARKET LOSS: Lose \$900.',
                      'BANK BONUS: Collect \$700.',
                      'UNO JACKPOT: Collect \$2000.',
                    ],
                  ),
                  _ruleSection(
                    '🚔 JAIL',
                    [
                      'Landing on JAIL puts the player in jail for 3 turns.',
                      'You can pay a \$2500 fine if you have enough money, or miss 3 turns.',
                    ],
                  ),
                  _ruleSection(
                    '🛂 TRAVEL LINE',
                    [
                      'Landing on the TRAVEL LINE / TRAVELLING tile charges \$1500 Custom Duty.',
                      'The amount is deducted immediately from the player balance.',
                    ],
                  ),
                  _ruleSection(
                    '💸 BANKRUPTCY',
                    [
                      'A player is marked bankrupt when their money reaches \$-800 or below.',
                      'Bankrupt players are removed from active play and their properties become available again.',
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0B6FBD),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                child: const Text(
                  'CLOSE',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _ruleSection(String title, List<String> rules) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5FAFE),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFFD4E6F2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: Color(0xFF075A98),
            ),
          ),
          const SizedBox(height: 5),
          for (final rule in rules)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '• $rule',
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF203B4D),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _diceWidget(int value) {
    return Container(
      width: 62,
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF0A4D8E),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF8EDBFF), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: _singleDiceFace(value),
    );
  }

  Widget _singleDiceFace(int value) {
    return Container(
      width: 43,
      height: 43,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black26, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          '$value',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  // =======================================================
  // ROLL DICE
  // =======================================================

  Future<void> _rollDice() async {
    if (widget.isRanked && _rankedTimeOver) {
      return;
    }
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

      _showGameNotification('${widget.playerNames[currentPlayer]} is in JAIL! Turn skipped. $remaining turns remaining.');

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
      final owner = propertyOwners[newPosition];

      // RENT
      if (owner != -1 &&
          owner != movingPlayer) {
        final rent = _getPropertyRent(newPosition);

        playerMoney[movingPlayer] -= rent;
        playerMoney[owner] += rent;

        _checkBankruptcy(movingPlayer);

        if (playerBankrupt[movingPlayer]) {
          _showGameNotification('${widget.playerNames[movingPlayer]} is BANKRUPT!');
        }
      }

      // BOT
      if (_isBotPlayer(movingPlayer)) {
        await _handleBotProperty(
          newPosition,
          movingPlayer,
        );
      } else {
        // HUMAN
        await _showPropertyPopup(
          newPosition,
          movingPlayer,
        );
      }
    }
    // ===================================================
    // CHANCE
    // ===================================================

    if (newPosition == 5 ||
        newPosition == 9) {

      if (_isBotPlayer(movingPlayer)) {
        await _handleBotChance(movingPlayer);
      } else {
        await _showChanceCard(movingPlayer);
      }
    }

    // ===================================================
    // UNO
    // ===================================================

    if (newPosition == 3 ||
        newPosition == 15) {

      if (_isBotPlayer(movingPlayer)) {
        await _handleBotUno(movingPlayer);
      } else {
        await _showUnoCard(movingPlayer);
      }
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

      if (_isBotPlayer(movingPlayer)) {
        await _handleBotJail(movingPlayer);
      } else {
        await _showJailDialog(movingPlayer);
      }
    }
    // =====================================================
// TRAVELLING - CUSTOM DUTY
// =====================================================

    if (newPosition == 18) {
      playerMoney[movingPlayer] -= 1500;

      _checkBankruptcy(movingPlayer);

      _showGameNotification(
        playerBankrupt[movingPlayer]
            ? '${widget.playerNames[movingPlayer]} is BANKRUPT!'
            : '🛂 TRAVELLING: ₹1,500 Custom Duty paid!',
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
      if (widget.isRanked) {
        await _showRankedResults();
      } else {
        int winner =
        playerBankrupt.indexWhere((bankrupt) => !bankrupt);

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
      }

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

    _showGameNotification('${widget.playerNames[previousPlayer]} moved $total spaces');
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
                  _showGameNotification('Please enter a valid trade price.');
                  return;
                }

                if (playerMoney[buyer] < price) {
                  _showGameNotification('Buyer does not have enough money.');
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
                _showGameNotification('${property.name} traded to ${widget.playerNames[buyer]} for \$${price}');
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
  Future<void> _handleBotProperty(
      int position,
      int player,
      ) async {
    final property = gameProperties.firstWhere(
          (p) => p.position == position,
    );

    // Property already owned
    if (propertyOwners[position] != -1) {
      return;
    }

    // Bot doesn't have enough money
    if (playerMoney[player] < property.price) {
      return;
    }

    // Buy property automatically
    setState(() {
      playerMoney[player] -= property.price;
      propertyOwners[position] = player;
      propertyLevels[position] = 1;
    });

    await _syncGameState();

    if (!mounted) return;

    _showGameNotification('${widget.playerNames[player]} bought ${property.name} for \$${property.price}');
  }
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
  Future<void> _handleBotChance(int player) async {
    final random = Random().nextInt(4);

    int amount = 0;
    String message = '';

    if (random == 0) {
      amount = 1000;
      message =
      '${widget.playerNames[player]} received \$1000 from CHANCE!';
    } else if (random == 1) {
      amount = -1000;
      message =
      '${widget.playerNames[player]} paid \$1000 CHANCE penalty!';
    } else if (random == 2) {
      amount = 2000;
      message =
      '${widget.playerNames[player]} received \$2000 bonus!';
    } else {
      amount = -500;
      message =
      '${widget.playerNames[player]} paid \$500 CHANCE penalty!';
    }

    setState(() {
      playerMoney[player] += amount;
    });

    _checkBankruptcy(player);

    await _syncGameState();

    if (!mounted) return;

    _showGameNotification(message);

    await Future.delayed(
      const Duration(milliseconds: 500),
    );
  }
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
  Future<void> _handleBotUno(int player) async {
    final random = Random().nextInt(3);

    int amount = 0;
    String message = '';

    if (random == 0) {
      amount = 1500;
      message =
      '${widget.playerNames[player]} received \$1500 from UNO!';
    } else if (random == 1) {
      amount = -1000;
      message =
      '${widget.playerNames[player]} paid \$1000 UNO penalty!';
    } else {
      amount = 500;
      message =
      '${widget.playerNames[player]} received \$500 UNO bonus!';
    }

    setState(() {
      playerMoney[player] += amount;
    });

    _checkBankruptcy(player);

    await _syncGameState();

    if (!mounted) return;

    _showGameNotification(message);

    await Future.delayed(
      const Duration(milliseconds: 500),
    );
  }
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
  Future<void> _handleBotJail(int player) async {
    // Bot automatically chooses to miss 3 turns.
    jailTurns[player] = 3;

    await _syncGameState();

    if (!mounted) return;

    _showGameNotification('${widget.playerNames[player]} is in JAIL! ⏳ Misses 3 turns.');

    await Future.delayed(
      const Duration(milliseconds: 500),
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

                  _showGameNotification('🚔 Jail fine of \$2500 paid.');
                },
                child: const Text('PAY \$2500'),
              ),

            // MISS 3 TURNS
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);

                _showGameNotification('⏳ You must miss 3 turns.');
              },
              child: const Text('MISS 3 TURNS'),
            ),
          ],
        );
      },
    );
  }
}
