
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SpecialItemShopScreen extends StatefulWidget {
  final bool embedded;
  const SpecialItemShopScreen({super.key, this.embedded = false});

  @override
  State<SpecialItemShopScreen> createState() => _SpecialItemShopScreenState();
}

class _SpecialItemShopScreenState extends State<SpecialItemShopScreen> {
  static const Color gold = Color(0xFFFFC928);
  static const Color darkBlue = Color(0xFF123B78);

  final List<_ShopProduct> _products = [
    _ShopProduct(
      id: 'classic_pawn',
      title: 'Classic Pawn',
      description: 'Simple 3D classic pawn',
      price: 0,
      currency: 'coins',
      pawnType: _PawnType.classic,
    ),
    _ShopProduct(
      id: 'metallic_pawn',
      title: 'Metallic Pawn',
      description: 'Premium metallic finish',
      price: 500,
      currency: 'coins',
      pawnType: _PawnType.metallic,
    ),
    _ShopProduct(
      id: 'golden_pawn',
      title: 'Golden Pawn',
      description: 'Luxury golden pawn',
      price: 1500,
      currency: 'coins',
      pawnType: _PawnType.golden,
    ),
    _ShopProduct(
      id: 'crystal_pawn',
      title: 'Crystal Pawn',
      description: 'Diamond crystal design',
      price: 500,
      currency: 'coins',
      pawnType: _PawnType.crystal,
    ),
    _ShopProduct(
      id: 'animated_pawn',
      title: 'Glow Pawn',
      description: 'Premium glowing pawn',
      price: 1000,
      currency: 'diamonds',
      pawnType: _PawnType.glow,
    ),
    _ShopProduct(
      id: 'king_pawn',
      title: 'King Pawn',
      description: 'Exclusive crown design',
      price: 3000,
      currency: 'diamonds',
      pawnType: _PawnType.king,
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

  Stream<DocumentSnapshot<Map<String, dynamic>>> _playerStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Stream.empty();
    }
    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots();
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
                          'SPECIAL ITEM',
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
                          Icons.auto_awesome_rounded,
                          color: darkBlue,
                          size: 30,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          'SPECIAL ITEM COLLECTION',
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
                  child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: _playerStream(),
                    builder: (context, snapshot) {
                      final data = snapshot.data?.data() ?? {};
                      final owned = List<dynamic>.from(
                        data['ownedPawns'] ?? const [],
                      ).map((e) => e.toString()).toSet();
                      owned.add('classic_pawn');

                      final equipped =
                      (data['equippedPawn'] ?? 'classic_pawn').toString();

                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                        itemCount: _products.length,
                        gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 9,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.72,
                        ),
                        itemBuilder: (_, i) => _productCard(
                          _products[i],
                          owned: owned.contains(_products[i].id),
                          equipped: equipped == _products[i].id,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(
      _ShopProduct item, {
        required bool owned,
        required bool equipped,
      }) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: equipped
              ? const Color(0xFF1565C0)
              : const Color(0xFFD4E8F7),
          width: equipped ? 2.2 : 1.3,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: darkBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (equipped)
                const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF1565C0),
                  size: 18,
                ),
            ],
          ),

          const SizedBox(height: 5),

          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFBFEAFF), Colors.white],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE0EEF8),
                ),
              ),
              child: Center(
                child: CustomPaint(
                  size: const Size(100, 100),
                  painter: _PawnPainter(
                    type: item.pawnType,
                    playerColor: _pawnColor(item.pawnType),
                  ),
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
              onPressed: () => _handlePawnAction(item, owned, equipped),
              style: ElevatedButton.styleFrom(
                backgroundColor: equipped
                    ? const Color(0xFF0D47A1)
                    : const Color(0xFF1565C0),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: Text(
                equipped
                    ? 'EQUIPPED'
                    : owned
                    ? 'EQUIP'
                    : item.price == 0
                    ? 'GET FREE'
                    : '${item.price} ${item.currency == 'coins' ? 'COINS' : '💎'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _pawnColor(_PawnType type) {
    switch (type) {
      case _PawnType.classic:
        return const Color(0xFF1565C0);
      case _PawnType.metallic:
        return const Color(0xFF455A64);
      case _PawnType.golden:
        return const Color(0xFFFFB300);
      case _PawnType.crystal:
        return const Color(0xFF00A8FF);
      case _PawnType.glow:
        return const Color(0xFF7C4DFF);
      case _PawnType.king:
        return const Color(0xFFE53935);
    }
  }

  Future<void> _handlePawnAction(
      _ShopProduct item,
      bool owned,
      bool equipped,
      ) async {
    if (equipped) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ref = FirebaseFirestore.instance.collection('players').doc(user.uid);

    try {
      if (!owned) {
        if (item.price == 0) {
          await ref.set({
            'ownedPawns': FieldValue.arrayUnion([item.id]),
            'equippedPawn': item.id,
          }, SetOptions(merge: true));
          return;
        }

        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final snapshot = await transaction.get(ref);
          final data = snapshot.data() ?? {};

          final currentBalance =
              (data[item.currency] as num?)?.toInt() ?? 0;

          if (currentBalance < item.price) {
            throw _NotEnoughCurrencyException(
              item.currency,
              item.price,
              currentBalance,
            );
          }

          final ownedPawns = List<dynamic>.from(
            data['ownedPawns'] ?? const [],
          );

          if (!ownedPawns.contains(item.id)) {
            ownedPawns.add(item.id);
          }

          transaction.update(ref, {
            item.currency: currentBalance - item.price,
            'ownedPawns': ownedPawns,
            'equippedPawn': item.id,
          });
        });

        return;
      }

      await ref.set({
        'equippedPawn': item.id,
      }, SetOptions(merge: true));
    } on _NotEnoughCurrencyException catch (e) {
      if (!mounted) return;
      final currencyName =
      e.currency == 'coins' ? 'coins' : 'diamonds';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Not enough $currencyName. You need ${e.required - e.available} more.',
          ),
          backgroundColor: const Color(0xFF0D47A1),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pawn update failed: $e'),
        ),
      );
    }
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

enum _PawnType {
  classic,
  metallic,
  golden,
  crystal,
  glow,
  king,
}

class _ShopProduct {
  final String id;
  final String title;
  final String description;
  final int price;
  final String currency;
  final _PawnType pawnType;

  const _ShopProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.currency,
    required this.pawnType,
  });
}

class _NotEnoughCurrencyException implements Exception {
  final String currency;
  final int required;
  final int available;

  const _NotEnoughCurrencyException(
      this.currency,
      this.required,
      this.available,
      );
}

class _PawnPainter extends CustomPainter {
  final _PawnType type;
  final Color playerColor;

  const _PawnPainter({
    required this.type,
    required this.playerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final baseY = size.height * 0.84;

    final shadow = Paint()
      ..color = Colors.black.withOpacity(0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, baseY + 3),
        width: size.width * 0.56,
        height: size.height * 0.11,
      ),
      shadow,
    );

    switch (type) {
      case _PawnType.classic:
        _drawClassic(canvas, size, playerColor);
        break;
      case _PawnType.metallic:
        _drawMetallic(canvas, size);
        break;
      case _PawnType.golden:
        _drawGolden(canvas, size);
        break;
      case _PawnType.crystal:
        _drawCrystal(canvas, size);
        break;
      case _PawnType.glow:
        _drawGlow(canvas, size);
        break;
      case _PawnType.king:
        _drawKing(canvas, size);
        break;
    }
  }

  void _drawClassic(Canvas canvas, Size s, Color color) {
    final paint = Paint()..color = color;
    _drawStandardBody(canvas, s, paint);
  }

  void _drawMetallic(Canvas canvas, Size s) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFECEFF1),
          Color(0xFF78909C),
          Color(0xFF263238),
          Color(0xFFB0BEC5),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, s.width, s.height));

    _drawStandardBody(canvas, s, paint);
  }

  void _drawGolden(Canvas canvas, Size s) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFFF59D),
          Color(0xFFFFC107),
          Color(0xFFFF8F00),
          Color(0xFFFFD54F),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, s.width, s.height));

    _drawStandardBody(canvas, s, paint);
  }

  void _drawCrystal(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(s.width * .50, s.height * .10)
      ..lineTo(s.width * .66, s.height * .28)
      ..lineTo(s.width * .61, s.height * .45)
      ..lineTo(s.width * .72, s.height * .66)
      ..lineTo(s.width * .84, s.height * .82)
      ..lineTo(s.width * .16, s.height * .82)
      ..lineTo(s.width * .28, s.height * .66)
      ..lineTo(s.width * .39, s.height * .45)
      ..lineTo(s.width * .34, s.height * .28)
      ..close();

    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFE1F5FE),
          Color(0xFF29B6F6),
          Color(0xFF1565C0),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, s.width, s.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);

    final line = Paint()
      ..color = Colors.white.withOpacity(.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawLine(
      Offset(s.width * .50, s.height * .10),
      Offset(s.width * .50, s.height * .82),
      line,
    );
    canvas.drawLine(
      Offset(s.width * .34, s.height * .28),
      Offset(s.width * .66, s.height * .28),
      line,
    );
    canvas.drawLine(
      Offset(s.width * .28, s.height * .66),
      Offset(s.width * .72, s.height * .66),
      line,
    );
  }

  void _drawGlow(Canvas canvas, Size s) {
    final glow = Paint()
      ..color = const Color(0xFF7C4DFF).withOpacity(.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    canvas.drawCircle(
      Offset(s.width / 2, s.height * .42),
      s.width * .34,
      glow,
    );

    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFB388FF),
          Color(0xFF7C4DFF),
          Color(0xFF311B92),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, s.width, s.height));

    _drawStandardBody(canvas, s, paint);

    final ring = Paint()
      ..color = const Color(0xFFB388FF).withOpacity(.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s.width / 2, s.height * .84),
        width: s.width * .68,
        height: s.height * .13,
      ),
      ring,
    );
  }

  void _drawKing(Canvas canvas, Size s) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFFCDD2),
          Color(0xFFE53935),
          Color(0xFF8E0000),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, s.width, s.height));

    _drawStandardBody(canvas, s, paint);

    final crown = Paint()
      ..color = const Color(0xFFFFC928)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(s.width * .34, s.height * .24)
      ..lineTo(s.width * .39, s.height * .08)
      ..lineTo(s.width * .50, s.height * .20)
      ..lineTo(s.width * .61, s.height * .08)
      ..lineTo(s.width * .66, s.height * .24)
      ..close();

    canvas.drawPath(path, crown);

    final dot = Paint()..color = const Color(0xFFFFF3A6);
    canvas.drawCircle(
      Offset(s.width * .39, s.height * .08),
      2.5,
      dot,
    );
    canvas.drawCircle(
      Offset(s.width * .61, s.height * .08),
      2.5,
      dot,
    );
  }

  void _drawStandardBody(Canvas canvas, Size s, Paint paint) {
    final cx = s.width / 2;

    final base = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, s.height * .80),
        width: s.width * .66,
        height: s.height * .17,
      ),
      Radius.circular(s.width * .08),
    );
    canvas.drawRRect(base, paint);

    final body = Path()
      ..moveTo(cx - s.width * .12, s.height * .68)
      ..cubicTo(
        cx - s.width * .18,
        s.height * .59,
        cx - s.width * .16,
        s.height * .47,
        cx - s.width * .08,
        s.height * .39,
      )
      ..lineTo(cx - s.width * .13, s.height * .30)
      ..quadraticBezierTo(
        cx,
        s.height * .23,
        cx + s.width * .13,
        s.height * .30,
      )
      ..lineTo(cx + s.width * .08, s.height * .39)
      ..cubicTo(
        cx + s.width * .16,
        s.height * .47,
        cx + s.width * .18,
        s.height * .59,
        cx + s.width * .12,
        s.height * .68,
      )
      ..close();

    canvas.drawPath(body, paint);

    final head = Paint()
      ..shader = paint.shader
      ..color = paint.color;

    canvas.drawCircle(
      Offset(cx, s.height * .22),
      s.width * .13,
      head,
    );

    final highlight = Paint()
      ..color = Colors.white.withOpacity(.30)
      ..style = PaintingStyle.fill;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          cx - s.width * .05,
          s.height * .18,
        ),
        width: s.width * .07,
        height: s.height * .18,
      ),
      highlight,
    );

    final baseHighlight = Paint()
      ..color = Colors.white.withOpacity(.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawRRect(base, baseHighlight);
  }

  @override
  bool shouldRepaint(covariant _PawnPainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.playerColor != playerColor;
  }
}


