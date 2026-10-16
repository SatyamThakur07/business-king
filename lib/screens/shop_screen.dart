import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'avatar_shop_screen.dart';
import 'board_shop_screen.dart';
import 'dice_shop_screen.dart';
import 'special_item_shop_screen.dart';

class ShopScreen extends StatefulWidget {
  final VoidCallback? onHomeTap;
  const ShopScreen({super.key, this.onHomeTap});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  int _selectedCategory = 0;

  static const Color darkBlue = Color(0xFF123B78);
  static const Color gold = Color(0xFFFFC928);

  static const List<String> _categories = [
    'AVATAR',
    'BOARD',
    'DICE',
    'SPECIAL ITEM',
  ];

  static const List<IconData> _icons = [
    Icons.person_rounded,
    Icons.location_city_rounded,
    Icons.casino_rounded,
    Icons.auto_awesome_rounded,
  ];

  Stream<int> _balanceStream(String field) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(0);
    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots()
        .map((s) => (s.data()?[field] as num?)?.toInt() ?? 0);
  }

  void _goHome() {
    // Shop is opened from HomeScreen, so return directly to it.
    if (widget.onHomeTap != null) {
      widget.onHomeTap!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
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
              errorBuilder: (_, __, ___) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF65C8FF), Color(0xFFBDEBFF)],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 7, 10, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'SHOP',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                            shadows: [
                              Shadow(color: Colors.black45, blurRadius: 5),
                            ],
                          ),
                        ),
                      ),
                      StreamBuilder<int>(
                        stream: _balanceStream('coins'),
                        builder: (_, s) => _currencyPill(
                          Icons.monetization_on_rounded,
                          '${s.data ?? 0}',
                          gold,
                        ),
                      ),
                      const SizedBox(width: 5),
                      StreamBuilder<int>(
                        stream: _balanceStream('diamonds'),
                        builder: (_, s) => _currencyPill(
                          Icons.diamond_rounded,
                          '${s.data ?? 0}',
                          const Color(0xFF55C8FF),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Material(
                        color: const Color(0xFF082B61),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _goHome,
                          child: const SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              Icons.home_rounded,
                              color: Colors.white,
                              size: 23,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildCategoryTabs(),
                const SizedBox(height: 5),
                Expanded(
                  child: IndexedStack(
                    index: _selectedCategory,
                    children: const [
                      AvatarShopScreen(embedded: true),
                      BoardShopScreen(embedded: true),
                      DiceShopScreen(embedded: true),
                      SpecialItemShopScreen(embedded: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 5),
      child: Row(
        children: List.generate(_categories.length, (index) {
          final selected = _selectedCategory == index;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: GestureDetector(
                onTap: () => setState(() => _selectedCategory = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 61,
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF0C4E9B)
                        : const Color(0xFFEAF7FF),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: selected
                          ? Colors.white
                          : const Color(0xFFB4D8F2),
                      width: selected ? 2 : 1.3,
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
                        _icons[index],
                        size: 24,
                        color: selected ? Colors.white : darkBlue,
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _categories[index],
                          style: TextStyle(
                            color: selected ? Colors.white : darkBlue,
                            fontWeight: FontWeight.w900,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _currencyPill(IconData icon, String value, Color iconColor) {
    return Container(
      height: 35,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF082B61),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Colors.white.withOpacity(.8), width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
