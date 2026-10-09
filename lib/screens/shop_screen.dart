import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'avatar_shop_screen.dart';
import 'board_shop_screen.dart';
import 'dice_shop_screen.dart';
import 'special_item_shop_screen.dart';


class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  int _selectedCategory = 0;

  static const Color blue = Color(0xFF0B5FC6);
  static const Color lightBlue = Color(0xFFBFEAFF);
  static const Color gold = Color(0xFFFFC928);
  static const Color darkBlue = Color(0xFF123B78);

  final List<String> _categories = [
    'AVATAR',
    'BOARD',
    'DICE',
    'SPECIAL ITEM',
  ];

  Stream<int> _coinsStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(0);

    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();
      return (data?['coins'] as num?)?.toInt() ?? 0;
    });
  }

  Stream<int> _diamondsStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(0);

    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();
      return (data?['diamonds'] as num?)?.toInt() ?? 0;
    });
  }

  void _notReady(String item) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$item purchase system will be connected next.'),
        backgroundColor: darkBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF8FD9FF),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/shop_bg.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF65C8FF),
                        Color(0xFFBDEBFF),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  children: [
                    SizedBox(
                      height: constraints.maxHeight * 0.31,
                      child: _buildHeader(),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                        child: Column(
                          children: [
                            _buildCategoryTabs(),
                            const SizedBox(height: 6),
                            Expanded(
                              child: _buildSelectedCategory(),
                            ),
                          ],
                        ),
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

  Widget _buildHeader() {
    return SizedBox(
      height: 350,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/shop_header.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, __, ___) {
              return const SizedBox.shrink();
            },
          ),

// Dark gradient at the top so the back button and balances remain clear.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.10),
                    Colors.transparent,
                    Colors.black.withOpacity(0.05),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            top: 14,
            right: 14,
            child: Row(
              children: [
                StreamBuilder<int>(
                  stream: _coinsStream(),
                  builder: (_, snapshot) {
                    return _currencyPill(
                      icon: Icons.monetization_on_rounded,
                      value: '${snapshot.data ?? 0}',
                      iconColor: gold,
                    );
                  },
                ),
                const SizedBox(width: 8),
                StreamBuilder<int>(
                  stream: _diamondsStream(),
                  builder: (_, snapshot) {
                    return _currencyPill(
                      icon: Icons.diamond_rounded,
                      value: '${snapshot.data ?? 0}',
                      iconColor: const Color(0xFF55C8FF),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: const Color(0xFF1264B8),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.white.withOpacity(0.75),
              width: 2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 37,
          ),
        ),
      ),
    );
  }

  Widget _currencyPill({
    required IconData icon,
    required String value,
    required Color iconColor,
  }) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF082B61),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: Colors.white.withOpacity(0.75),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 7,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 31),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 5),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF20C96B),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.white.withOpacity(0.65),
              ),
            ),
            child: const Icon(
              Icons.add,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      child: Row(
        children: List.generate(
          _categories.length,
              (index) {
            return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () {
                      switch (index) {
                        case 0:
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AvatarShopScreen(),
                            ),
                          );
                          break;
                        case 1:
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const BoardShopScreen(),
                            ),
                          );
                          break;
                        case 2:
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DiceShopScreen(),
                            ),
                          );
                          break;
                        case 3:
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SpecialItemShopScreen(),
                            ),
                          );
                          break;
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 67,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF7FF),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFB4D8F2),
                          width: 1.3,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 5,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _categoryIcon(index),
                            size: 27,
                            color: darkBlue,
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _categories[index],
                              style: const TextStyle(
                                color: darkBlue,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ) );
            },
        ),
      ),
    );
  }

  IconData _categoryIcon(int index) {
    switch (index) {
      case 0:
        return Icons.person_rounded;
      case 1:
        return Icons.location_city_rounded;
      case 2:
        return Icons.casino_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  Widget _buildSelectedCategory() {
    const titles = ['AVATAR', 'BOARD', 'DICE', 'SPECIAL ITEM'];
    const icons = [
      Icons.person_rounded,
      Icons.location_city_rounded,
      Icons.casino_rounded,
      Icons.auto_awesome_rounded,
    ];

    return _emptyCategorySection(
      title: titles[_selectedCategory],
      icon: icons[_selectedCategory],
    );
  }

  Widget _emptyCategorySection({
    required String title,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xDDF0FAFF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withOpacity(0.90),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 9,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: darkBlue, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: darkBlue,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Icon(
            icon,
            color: const Color(0xFF8BCBEE),
            size: 64,
          ),
          const SizedBox(height: 10),
          const Text(
            'ITEMS WILL BE ADDED HERE',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: darkBlue,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'This category is ready for shop items.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF5D789C),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required List<_ShopItem> items,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
        decoration: BoxDecoration(
          color: const Color(0xDDF0FAFF),
          borderRadius: BorderRadius.circular(23),
          border: Border.all(
            color: Colors.white.withOpacity(0.90),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 9,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, color: darkBlue, size: 30),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: darkBlue,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2788D8),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    'View All  ›',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 9,
                childAspectRatio: 0.83,
              ),
              itemBuilder: (context, index) {
                final item = items[index];

                return _itemCard(item);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(_ShopItem item) {
    return GestureDetector(
      onTap: () => _notReady(item.title),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.80),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFD4E8F7),
            width: 1.3,
          ),
        ),
        child: Column(
          children: [
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF123B78),
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      item.accent,
                      Colors.white,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  item.icon,
                  color: darkBlue,
                  size: 54,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 38,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFFFD52E),
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: Colors.white,
                  width: 1.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    item.currency == 'coins'
                        ? Icons.monetization_on_rounded
                        : Icons.diamond_rounded,
                    color: item.currency == 'coins'
                        ? const Color(0xFFE19A00)
                        : const Color(0xFF1D9DDB),
                    size: 24,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${item.price}',
                    style: const TextStyle(
                      color: Color(0xFF132F5D),
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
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
}

class _ShopItem {
  final String title;
  final int price;
  final String currency;
  final IconData icon;
  final Color accent;

  const _ShopItem({
    required this.title,
    required this.price,
    required this.currency,
    required this.icon,
    required this.accent,
  });
}



