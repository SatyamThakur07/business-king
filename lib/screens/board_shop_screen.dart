
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../game/game_data.dart';

class BoardShopScreen extends StatefulWidget {
  final bool embedded;
  const BoardShopScreen({super.key, this.embedded = false});

  @override
  State<BoardShopScreen> createState() => _BoardShopScreenState();
}

class _BoardShopScreenState extends State<BoardShopScreen> {
  static const Color gold = Color(0xFFFFC928);
  static const Color darkBlue = Color(0xFF123B78);

  final List<_BoardSkin> _boards = const [
    _BoardSkin(
      id: 'classic',
      name: 'CLASSIC',
      description: 'Original Business King board',
      price: 0,
      primary: Color(0xFF0A4D9C),
      secondary: Color(0xFF062B59),
      center1: Color(0xFF0B6FBD),
      center2: Color(0xFF06396F),
      accent: Color(0xFF20B5FF),
    ),
    _BoardSkin(
      id: 'emerald',
      name: 'EMERALD KING',
      description: 'Premium emerald business board',
      price: 300,
      primary: Color(0xFF087A58),
      secondary: Color(0xFF033D2D),
      center1: Color(0xFF13B87E),
      center2: Color(0xFF034B38),
      accent: Color(0xFF42F5B5),
    ),
    _BoardSkin(
      id: 'royal_purple',
      name: 'ROYAL PURPLE',
      description: 'Luxury royal purple board',
      price: 2000,
      primary: Color(0xFF6934B8),
      secondary: Color(0xFF281052),
      center1: Color(0xFF9A5BEA),
      center2: Color(0xFF32115E),
      accent: Color(0xFFD19CFF),
    ),
    _BoardSkin(
      id: 'ruby',
      name: 'RUBY KING',
      description: 'Premium ruby red board',
      price: 5000,
      primary: Color(0xFF9B1831),
      secondary: Color(0xFF4A0714),
      center1: Color(0xFFE2384F),
      center2: Color(0xFF5B0717),
      accent: Color(0xFFFF7182),
    ),
  ];

  Stream<DocumentSnapshot<Map<String, dynamic>>> _playerStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.empty();
    }
    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots();
  }

  Future<void> _buyOrEquip(_BoardSkin board, Map<String, dynamic> data) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ref = FirebaseFirestore.instance.collection('players').doc(user.uid);
    final coins = (data['coins'] as num?)?.toInt() ?? 0;
    final owned = List<String>.from(data['ownedBoards'] ?? const <String>[]);

    if (owned.contains(board.id)) {
      await ref.update({'equippedBoard': board.id});
      if (mounted) _success('Board equipped successfully!');
      return;
    }

    if (board.price == 0) {
      await ref.set({
        'ownedBoards': FieldValue.arrayUnion([board.id]),
        'equippedBoard': board.id,
      }, SetOptions(merge: true));
      if (mounted) _success('Classic board equipped!');
      return;
    }

    if (coins < board.price) {
      if (mounted) {
        _message(
          'Not enough coins',
          'You need ${board.price - coins} more coins to purchase ${board.name}.',
        );
      }
      return;
    }

    final confirmed = await _confirmPurchase(board);
    if (!confirmed) return;

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snap = await transaction.get(ref);
        final current = snap.data() ?? {};
        final currentCoins = (current['coins'] as num?)?.toInt() ?? 0;
        final currentOwned =
        List<String>.from(current['ownedBoards'] ?? const <String>[]);

        if (currentOwned.contains(board.id)) {
          transaction.update(ref, {'equippedBoard': board.id});
          return;
        }

        if (currentCoins < board.price) {
          throw StateError('NOT_ENOUGH_COINS');
        }

        transaction.set(
          ref,
          {
            'coins': currentCoins - board.price,
            'ownedBoards': FieldValue.arrayUnion([board.id]),
            'equippedBoard': board.id,
          },
          SetOptions(merge: true),
        );
      });

      if (mounted) _success('Purchased successfully!');
    } catch (e) {
      if (mounted) {
        _message(
          'Purchase failed',
          e.toString().contains('NOT_ENOUGH_COINS')
              ? 'You do not have enough coins.'
              : 'Please try again.',
        );
      }
    }
  }

  Future<bool> _confirmPurchase(_BoardSkin board) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(board.name),
        content: Text('Purchase this premium board for ${board.price} coins?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('BUY'),
          ),
        ],
      ),
    );
    return result == true;
  }

  void _success(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF087A58),
      ),
    );
  }

  void _message(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.embedded ? Colors.transparent : const Color(0xFF8FD9FF),
      body: Stack(
        children: [
          if (!widget.embedded) Positioned.fill(
            child: Image.asset(
              'assets/images/shop_bg.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF65C8FF), Color(0xFFBDEBFF)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: !widget.embedded,
            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _playerStream(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() ?? {};
                final coins = (data['coins'] as num?)?.toInt() ?? 0;
                final owned = List<String>.from(
                  data['ownedBoards'] ?? const <String>[],
                );
                final equipped = data['equippedBoard']?.toString() ?? 'classic';

                return Column(
                  children: [
                    if (!widget.embedded) ...[
                      _topBar(coins),
                      const SizedBox(height: 6),
                      _sectionHeader(),
                      const SizedBox(height: 10),
                    ],
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 18),
                        itemCount: _boards.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, index) {
                          final board = _boards[index];
                          final isOwned =
                              board.id == 'classic' || owned.contains(board.id);
                          final isEquipped = equipped == board.id;

                          return _boardCard(
                            board,
                            coins: coins,
                            isOwned: isOwned,
                            isEquipped: isEquipped,
                            data: data,
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(int coins) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      child: Row(
        children: [
          _roundButton(
            Icons.arrow_back_rounded,
                () => Navigator.pop(context),
          ),
          const SizedBox(width: 9),
          const Expanded(
            child: Text(
              'BOARD',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: Colors.black54, blurRadius: 5)],
              ),
            ),
          ),
          _currencyPill(
            Icons.monetization_on_rounded,
            '$coins',
            gold,
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xEAF0FAFF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: const Row(
          children: [
            Icon(Icons.location_city_rounded, color: darkBlue, size: 30),
            SizedBox(width: 9),
            Text(
              'BOARD COLLECTION',
              style: TextStyle(
                color: darkBlue,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _boardCard(
      _BoardSkin board, {
        required int coins,
        required bool isOwned,
        required bool isEquipped,
        required Map<String, dynamic> data,
      }) {
    final canBuy = coins >= board.price;

    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.92),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: isEquipped ? board.accent : const Color(0xFFD4E8F7),
          width: isEquipped ? 2.2 : 1.3,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: _BoardPreview(board: board),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  board.name,
                  style: const TextStyle(
                    color: darkBlue,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (isEquipped)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: board.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'EQUIPPED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              board.description,
              style: const TextStyle(
                color: Color(0xFF5D789C),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: isEquipped
                  ? null
                  : (isOwned || canBuy
                  ? () => _buyOrEquip(board, data)
                  : () => _message(
                'Not enough coins',
                'You need ${board.price - coins} more coins.',
              )),
              style: ElevatedButton.styleFrom(
                backgroundColor: isEquipped
                    ? const Color(0xFF7E8B99)
                    : isOwned
                    ? board.primary
                    : canBuy
                    ? const Color(0xFF0EA5FF)
                    : const Color(0xFF9AA6B2),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFF7E8B99),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(19),
                ),
                elevation: 2,
              ),
              child: Text(
                isEquipped
                    ? 'EQUIPPED'
                    : isOwned
                    ? 'EQUIP'
                    : board.price == 0
                    ? 'FREE'
                    : '${board.price} COINS  •  BUY',
                style: const TextStyle(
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

  Widget _roundButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFF1264B8),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.white.withOpacity(.75),
              width: 2,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  Widget _currencyPill(IconData icon, String value, Color iconColor) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF082B61),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withOpacity(.75),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 25),
          const SizedBox(width: 5),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardSkin {
  final String id;
  final String name;
  final String description;
  final int price;
  final Color primary;
  final Color secondary;
  final Color center1;
  final Color center2;
  final Color accent;

  const _BoardSkin({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.primary,
    required this.secondary,
    required this.center1,
    required this.center2,
    required this.accent,
  });
}

class _BoardPreview extends StatelessWidget {
  final _BoardSkin board;

  const _BoardPreview({required this.board});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: board.primary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: board.secondary, width: 5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x44000000),
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            // EXACT GAME BOARD STRUCTURE: TOP 9 TILES
            Expanded(
              flex: 11,
              child: Row(
                children: [
                  _topTile(0, 'START', Icons.flag, const Color(0xFFFFD54F)),
                  _topTile(1, 'JAPAN', Icons.location_city, Colors.red.shade100),
                  _topTile(2, 'USA', Icons.location_city, Colors.blue.shade100),
                  _topTile(3, 'UNO', Icons.casino, Colors.orange.shade100),
                  _topTile(4, 'MEXICO', Icons.location_city, Colors.green.shade100),
                  _topTile(5, 'CHANCE', Icons.help, Colors.purple.shade100),
                  _topTile(6, 'CANADA', Icons.location_city, Colors.teal.shade100),
                  _topTile(7, 'AUSTRALIA', Icons.location_city, Colors.orange.shade100),
                  _topTile(8, 'INDIA', Icons.location_city, Colors.amber.shade100),
                ],
              ),
            ),

            // EXACT GAME BOARD STRUCTURE: SIDES + CENTER
            Expanded(
              flex: 60,
              child: Row(
                children: [
                  Expanded(
                    flex: 11,
                    child: Column(
                      children: [
                        _sideTile(33, 'RAILWAYS', Colors.blue.shade100),
                        _sideTile(32, 'NETHERLANDS', Colors.green.shade100),
                        _sideTile(31, 'SATELLITE', Colors.blue.shade100),
                        _sideTile(30, 'SOUTH AFRICA', Colors.red.shade100),
                        _sideTile(29, 'SINGAPORE', Colors.orange.shade100),
                        _sideTile(28, 'UAE', Colors.amber.shade100),
                        _sideTile(27, 'WATERWAYS', Colors.purple.shade100),
                        _sideTile(26, 'SOUTH KOREA', Colors.blue.shade100),
                      ],
                    ),
                  ),

                  Expanded(
                    flex: 60,
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: board.accent, width: 3),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/images/business_board_bg.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [board.center1, board.center2],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                          ),
                          // Subtle premium color wash over the ORIGINAL art.
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  board.primary.withOpacity(.10),
                                  board.center2.withOpacity(.16),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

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

            // EXACT GAME BOARD STRUCTURE: BOTTOM 9 TILES
            Expanded(
              flex: 11,
              child: Row(
                children: [
                  _topTile(25, 'CHINA', Icons.location_city, Colors.red.shade100),
                  _topTile(24, 'FRANCE', Icons.location_city, Colors.indigo.shade100),
                  _topTile(23, 'BRAZIL', Icons.location_city, Colors.green.shade100),
                  _topTile(22, 'ITALY', Icons.location_city, Colors.red.shade100),
                  _topTile(21, 'AIRWAYS', Icons.flight, Colors.grey.shade300),
                  _topTile(20, 'SWITZERLAND', Icons.location_city, Colors.blue.shade100),
                  _topTile(19, 'JAIL', Icons.local_police, Colors.orange.shade100),
                  _topTile(18, 'TRAVEL LINE', Icons.flight, Colors.lightBlue.shade100),
                  _topTile(17, 'HONG KONG', Icons.location_city, Colors.pink.shade100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topTile(int position, String title, IconData icon, Color fallbackColor) {
    return Expanded(
      child: _tile(position, title, icon, fallbackColor),
    );
  }

  Widget _sideTile(int position, String title, Color fallbackColor) {
    return Expanded(
      child: _tile(position, title, Icons.location_city, fallbackColor),
    );
  }

  Widget _tile(
      int position,
      String title,
      IconData icon,
      Color fallbackColor,
      ) {
    final imagePath = _imagePath(position);

    return Container(
      margin: const EdgeInsets.all(1.2),
      decoration: BoxDecoration(
        color: fallbackColor,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: board.secondary, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 2,
            offset: Offset(0, 1),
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
              errorBuilder: (_, __, ___) => _fallback(title, icon),
            )
          else
            _fallback(title, icon),

          // Same country/UNO/Chance artwork, with only a very light theme wash.
          Container(color: board.primary.withOpacity(.035)),

          if (position != 3 && position != 5 && position != 9 && position != 15)
            Positioned(
              top: 1,
              left: 1,
              right: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                color: Colors.black.withOpacity(.42),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 6,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),

          if (_isProperty(position))
            Positioned(
              left: 1,
              right: 1,
              bottom: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                color: const Color(0xCC001B35),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'PRICE \$${_price(position)}',
                    maxLines: 1,
                    style: const TextStyle(
                      color: Color(0xFFFFE36E),
                      fontSize: 5.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _fallback(String title, IconData icon) {
    return Container(
      color: Colors.white.withOpacity(.86),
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
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 6,
                fontWeight: FontWeight.w900,
              ),
            ),
            Icon(icon, color: Colors.black87, size: 15),
          ],
        ),
      ),
    );
  }

  String? _imagePath(int position) {
    switch (position) {
      case 0:
        return 'assets/board/start.jpg';
      case 3:
      case 15:
        return 'assets/board/uno.png';
      case 5:
      case 9:
        return 'assets/board/chance.png';
      case 19:
        return 'assets/board/jail.jpg';
    }

    for (final property in gameProperties) {
      if (property.position == position && property.image.isNotEmpty) {
        return property.image;
      }
    }
    return null;
  }

  bool _isProperty(int position) {
    for (final property in gameProperties) {
      if (property.position == position) return true;
    }
    return false;
  }

  int _price(int position) {
    for (final property in gameProperties) {
      if (property.position == position) {
        return property.price;
      }
    }
    return 0;
  }
}

