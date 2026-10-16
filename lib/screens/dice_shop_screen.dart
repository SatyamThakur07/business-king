import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class DiceShopScreen extends StatefulWidget {
  final bool embedded;
  const DiceShopScreen({super.key, this.embedded = false});

  @override
  State<DiceShopScreen> createState() => _DiceShopScreenState();
}

class _DiceShopScreenState extends State<DiceShopScreen> {
  static const Color gold = Color(0xFFFFC928);
  static const Color darkBlue = Color(0xFF123B78);

  final List<_ShopProduct> _products = [
    _ShopProduct(
      id: 'classic_dice',
      title: 'Classic Dice',
      description: 'Original dice',
      price: 0,
      currency: 'coins',
      emoji: '⚄',
    ),
    _ShopProduct(
      id: 'ruby_dice',
      title: 'Ruby Dice',
      description: 'Red premium 3D dice',
      price: 500,
      currency: 'coins',
      emoji: '🎲',
    ),
    _ShopProduct(
      id: 'royal_blue',
      title: 'Royal Blue',
      description: 'Deep blue premium dice',
      price: 750,
      currency: 'coins',
      emoji: '🎲',
    ),
    _ShopProduct(
      id: 'emerald_dice',
      title: 'Emerald Dice',
      description: 'Green premium dice',
      price: 1000,
      currency: 'coins',
      emoji: '🎲',
    ),
    _ShopProduct(
      id: 'golden_king',
      title: 'Golden King',
      description: 'Luxury gold dice',
      price: 1500,
      currency: 'coins',
      emoji: '🎲',
    ),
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
              errorBuilder: (_, __, ___) => Container(
                decoration: const BoxDecoration(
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
            top: !widget.embedded,
            child: Column(
              children: [
                if (!widget.embedded) Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 7),
                  child: Row(
                    children: [
                      _roundButton(
                        Icons.arrow_back_rounded,
                            () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'DICE',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(color: Colors.black54, blurRadius: 5),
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
                      const SizedBox(width: 6),
                      StreamBuilder<int>(
                        stream: _balanceStream('diamonds'),
                        builder: (_, s) => _currencyPill(
                          Icons.diamond_rounded,
                          '${s.data ?? 0}',
                          const Color(0xFF55C8FF),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xEAF0FAFF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.casino_rounded,
                          color: darkBlue,
                          size: 30,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          'DICE COLLECTION',
                          style: const TextStyle(
                            color: darkBlue,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                    itemCount: _products.length,
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 9,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.76,
                    ),
                    itemBuilder: (_, i) => _productCard(_products[i]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(_ShopProduct item) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.90),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFD4E8F7),
          width: 1.3,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 7,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: darkBlue,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFBFEAFF), Colors.white],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  item.emoji,
                  style: const TextStyle(fontSize: 54),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            item.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF5D789C),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: double.infinity,
            height: 37,
            child: ElevatedButton(
              onPressed: () => _showProduct(item),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0EA5FF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    item.currency == 'coins'
                        ? Icons.monetization_on_rounded
                        : Icons.diamond_rounded,
                    size: 20,
                    color: item.currency == 'coins'
                        ? gold
                        : const Color(0xFFBFEAFF),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    item.price == 0 ? 'FREE' : '${item.price}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showProduct(_ShopProduct item) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(item.title),
        content: Text(
          item.price == 0
              ? 'This item is free.'
              : 'Purchase and equip functionality will be connected in the next step.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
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
              color: Colors.white.withOpacity(0.75),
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
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF082B61),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withOpacity(0.75),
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

class _ShopProduct {
  final String id;
  final String title;
  final String description;
  final int price;
  final String currency;
  final String emoji;

  const _ShopProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.currency,
    required this.emoji,
  });
}

