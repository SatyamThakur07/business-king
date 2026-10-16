
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AvatarShopScreen extends StatefulWidget {
  final bool embedded;
  const AvatarShopScreen({super.key, this.embedded = false});

  @override
  State<AvatarShopScreen> createState() => _AvatarShopScreenState();
}

class _AvatarShopScreenState extends State<AvatarShopScreen> {
  static const Color gold = Color(0xFFFFC928);
  static const Color darkBlue = Color(0xFF123B78);
  static const Color shopBlue = Color(0xFF0EA5FF);
  static const Color successGreen = Color(0xFF19B86B);

  final List<_AvatarProduct> _avatars = const [
    _AvatarProduct(
      id: 'avatar_1',
      title: 'Avatar 1',
      description: 'Premium Business King avatar',
      price: 1000,
      imagePath: 'assets/avatars/avatar_1.png',
    ),
    _AvatarProduct(
      id: 'avatar_2',
      title: 'Avatar 2',
      description: 'Premium Business King avatar',
      price: 3000,
      imagePath: 'assets/avatars/avatar_2.png',
    ),
    _AvatarProduct(
      id: 'avatar_3',
      title: 'Avatar 3',
      description: 'Premium Business King avatar',
      price: 2000,
      imagePath: 'assets/avatars/avatar_3.png',
    ),
    _AvatarProduct(
      id: 'avatar_4',
      title: 'Avatar 4',
      description: 'Premium Business King avatar',
      price: 5000,
      imagePath: 'assets/avatars/avatar_4.png',
    ),
    _AvatarProduct(
      id: 'avatar_5',
      title: 'Avatar 5',
      description: 'Premium Business King avatar',
      price: 8000,
      imagePath: 'assets/avatars/avatar_5.png',
    ),
    _AvatarProduct(
      id: 'avatar_6',
      title: 'Avatar 6',
      description: 'Premium Business King avatar',
      price: 10000,
      imagePath: 'assets/avatars/avatar_6.png',
    ),
  ];

  DocumentReference<Map<String, dynamic>>? get _playerRef {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return FirebaseFirestore.instance.collection('players').doc(user.uid);
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _playerStream() {
    final ref = _playerRef;
    if (ref == null) return const Stream.empty();
    return ref.snapshots();
  }

  bool _isOwned(Map<String, dynamic> data, String id) {
    final raw = data['purchasedAvatars'];
    if (raw is Iterable) {
      return raw.map((e) => e.toString()).contains(id);
    }
    return false;
  }

  String? _equippedAvatar(Map<String, dynamic> data) {
    final equipped = data['equippedAvatar']?.toString();
    if (equipped != null && equipped.isNotEmpty) return equipped;

    final avatarPath = data['avatarPath']?.toString();
    if (avatarPath != null && avatarPath.isNotEmpty) {
      for (final avatar in _avatars) {
        if (avatar.imagePath == avatarPath) return avatar.id;
      }
    }
    return null;
  }

  Future<void> _buyAvatar(_AvatarProduct avatar) async {
    final ref = _playerRef;
    if (ref == null) return;

    try {
      final result = await FirebaseFirestore.instance.runTransaction(
            (transaction) async {
          final snapshot = await transaction.get(ref);
          final data = snapshot.data() ?? <String, dynamic>{};

          final coins = (data['coins'] as num?)?.toInt() ?? 0;
          final rawOwned = data['purchasedAvatars'];
          final owned = rawOwned is Iterable
              ? rawOwned.map((e) => e.toString()).toSet()
              : <String>{};

          if (owned.contains(avatar.id)) {
            return 'already_owned';
          }

          if (coins < avatar.price) {
            return 'insufficient';
          }

          transaction.set(
            ref,
            {
              'coins': coins - avatar.price,
              'purchasedAvatars': FieldValue.arrayUnion([avatar.id]),
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );

          return 'purchased';
        },
      );

      if (!mounted) return;

      if (result == 'insufficient') {
        _showMessage(
          'Not enough coins. You need ${avatar.price} coins to buy this avatar.',
        );
        return;
      }

      if (result == 'already_owned') {
        _showMessage('You already own this avatar.');
        return;
      }

      _showPurchaseSuccess(avatar);
    } catch (e) {
      if (mounted) {
        _showMessage('Purchase failed. Please try again.');
      }
    }
  }

  Future<void> _equipAvatar(_AvatarProduct avatar) async {
    final ref = _playerRef;
    if (ref == null) return;

    try {
      final snapshot = await ref.get();
      final data = snapshot.data() ?? <String, dynamic>{};

      if (!_isOwned(data, avatar.id)) {
        _showMessage('Purchase this avatar businessking.');
        return;
      }

      await ref.set(
        {
          'equippedAvatar': avatar.id,
          'avatarPath': avatar.imagePath,
          'localPhotoName': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (!mounted) return;
      _showMessage('${avatar.title} equipped as your profile image!');
    } catch (e) {
      if (mounted) {
        _showMessage('Could not equip avatar. Please try again.');
      }
    }
  }

  void _showPurchaseSuccess(_AvatarProduct avatar) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: successGreen,
                size: 30,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'PURCHASE SUCCESSFUL',
                  style: TextStyle(
                    color: darkBlue,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            '${avatar.title} has been added to your collection.',
            style: const TextStyle(
              color: Color(0xFF4C6688),
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('LATER'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _equipAvatar(avatar);
              },
              icon: const Icon(Icons.person_rounded, size: 19),
              label: const Text(
                'EQUIP',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: successGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: darkBlue,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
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
              errorBuilder: (_, __, ___) => Container(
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
              ),
            ),
          ),
          SafeArea(
            top: !widget.embedded,
            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _playerStream(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() ?? <String, dynamic>{};
                final equipped = _equippedAvatar(data);

                return Column(
                  children: [
                    if (!widget.embedded) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 7),
                        child: Row(
                          children: [
                            _roundButton(
                              Icons.arrow_back_rounded,
                                  () => Navigator.pop(context),
                            ),
                            const SizedBox(width: 9),
                            const Expanded(
                              child: Text(
                                'AVATAR',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 5,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            _currencyPill(
                              Icons.monetization_on_rounded,
                              '${(data['coins'] as num?)?.toInt() ?? 0}',
                              gold,
                            ),
                            const SizedBox(width: 6),
                            _currencyPill(
                              Icons.diamond_rounded,
                              '${(data['diamonds'] as num?)?.toInt() ?? 0}',
                              const Color(0xFF55C8FF),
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
                            border: Border.all(
                              color: Colors.white,
                              width: 1.5,
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.person_rounded,
                                color: darkBlue,
                                size: 30,
                              ),
                              SizedBox(width: 9),
                              Text(
                                'AVATAR COLLECTION',
                                style: TextStyle(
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
                    ],
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                        itemCount: _avatars.length,
                        gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 9,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.76,
                        ),
                        itemBuilder: (_, i) => _avatarCard(
                          _avatars[i],
                          data,
                          equipped,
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

  Widget _avatarCard(
      _AvatarProduct avatar,
      Map<String, dynamic> data,
      String? equipped,
      ) {
    final owned = _isOwned(data, avatar.id);
    final isEquipped = equipped == avatar.id;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.93),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: isEquipped
              ? successGreen
              : const Color(0xFFD4E8F7),
          width: isEquipped ? 2.2 : 1.3,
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
            avatar.title,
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
                  colors: [
                    Color(0xFFBFEAFF),
                    Colors.white,
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Image.asset(
                    avatar.imagePath,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.person_rounded,
                      color: darkBlue,
                      size: 65,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            avatar.description,
            maxLines: 1,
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
              onPressed: isEquipped
                  ? null
                  : owned
                  ? () => _equipAvatar(avatar)
                  : () => _buyAvatar(avatar),
              style: ElevatedButton.styleFrom(
                backgroundColor: isEquipped
                    ? successGreen
                    : owned
                    ? shopBlue
                    : const Color(0xFF1264B8),
                disabledBackgroundColor: successGreen,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isEquipped)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 19,
                    )
                  else if (owned)
                    const Icon(
                      Icons.person_rounded,
                      size: 19,
                    )
                  else
                    const Icon(
                      Icons.monetization_on_rounded,
                      size: 20,
                      color: gold,
                    ),
                  const SizedBox(width: 5),
                  Text(
                    isEquipped
                        ? 'EQUIPPED'
                        : owned
                        ? 'EQUIP'
                        : '${avatar.price}',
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
          child: Icon(
            icon,
            color: Colors.white,
            size: 28,
          ),
        ),
      ),
    );
  }

  Widget _currencyPill(
      IconData icon,
      String value,
      Color iconColor,
      ) {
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
          Icon(
            icon,
            color: iconColor,
            size: 25,
          ),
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

class _AvatarProduct {
  final String id;
  final String title;
  final String description;
  final int price;
  final String imagePath;

  const _AvatarProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.imagePath,
  });
}

