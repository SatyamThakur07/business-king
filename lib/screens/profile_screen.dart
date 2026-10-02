import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _aboutController = TextEditingController();

  bool _isSaving = false;
  String _aboutMe =
      'Welcome to my Business King profile!\n'
      'Ready to build, trade and become the King.';
  static const Color bg = Color(0xFF030B1D);
  static const Color panel = Color(0xFF0B1B38);
  static const Color blue = Color(0xFF078BFF);
  static const Color cyan = Color(0xFF16D7FF);
  static const Color gold = Color(0xFFFFC65C);
  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _aboutController.dispose();
    super.dispose();
  }
  String get playerName {
    return user?.displayName?.isNotEmpty == true
        ? user!.displayName!
        : 'Business King Player';
  }

  String _playerId = 'Loading...';
  Future<void> _copyPlayerId() async {
    if (!_playerId.startsWith('BK-')) {
      _showMessage('Player ID is not available yet.');
      return;
    }

    await Clipboard.setData(
      ClipboardData(text: _playerId),
    );

    if (!mounted) return;

    _showMessage('Player ID copied successfully!');
  }
  Future<void> _loadProfile() async {
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('players')
          .doc(user!.uid)
          .get();

      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data()!;

        setState(() {
          _aboutMe = data['about'] ?? _aboutMe;
          _playerId = data['playerId'] ?? 'ID not available';
        });
      } else {
        setState(() {
          _playerId = 'ID not available';
        });
      }
    } catch (e) {
      debugPrint('Profile load error: $e');

      if (mounted) {
        setState(() {
          _playerId = 'Unable to load ID';
        });
      }
    }
  }

  Future<void> _editProfile() async {
    if (user == null) return;

    _nameController.text = playerName;
    _aboutController.text = _aboutMe;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text(
            'EDIT PROFILE',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                maxLength: 20,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Player Name',
                  labelStyle: TextStyle(color: cyan),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _aboutController,
                maxLines: 3,
                maxLength: 150,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'About Me',
                  labelStyle: TextStyle(color: cyan),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: _isSaving
                  ? null
                  : () async {
                final newName = _nameController.text.trim();
                final newAbout = _aboutController.text.trim();

                if (newName.isEmpty) return;

                setState(() => _isSaving = true);

                try {
                  await user!.updateDisplayName(newName);

                  await FirebaseFirestore.instance
                      .collection('players')
                      .doc(user!.uid)
                      .set({
                    'uid': user!.uid,
                    'playerName': newName,
                    'about': newAbout,
                    'email': user!.email,
                    'updatedAt': FieldValue.serverTimestamp(),
                  }, SetOptions(merge: true));

                  await user!.reload();

                  if (!mounted) return;

                  setState(() {
                    _aboutMe = newAbout;
                    _isSaving = false;
                  });

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }

                  _showMessage('Profile updated successfully!');
                } catch (e) {
                  if (mounted) {
                    setState(() => _isSaving = false);
                    _showMessage('Error: $e');
                  }
                }
              },
              child: Text(_isSaving ? 'SAVING...' : 'SAVE'),
            ),
          ],
        );
      },
    );
  }
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        title: const Text(
          'Logout?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'LOGOUT',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const AuthScreen(),
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF102B58),
              Color(0xFF030B1D),
              Color(0xFF080F27),
            ],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: Colors.transparent,
                pinned: true,
                expandedHeight: 90,
                leading: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  'PLAYER PROFILE',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontSize: 17,
                  ),
                ),
                centerTitle: true,
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHero(),

                    const SizedBox(height: 18),

                    _buildLevelCard(),

                    const SizedBox(height: 18),

                    _buildStats(),

                    const SizedBox(height: 18),

                    _buildSocial(),

                    const SizedBox(height: 18),

                    _buildAbout(),

                    const SizedBox(height: 20),

                    _buildAction(
                      Icons.edit,
                      'EDIT PROFILE',
                      blue,
                      _editProfile,
                    ),

                    const SizedBox(height: 12),

                    _buildAction(
                      Icons.settings,
                      'ACCOUNT SETTINGS',
                      const Color(0xFF263F68),
                          () {
                        _showMessage('Account settings coming next!');
                      },
                    ),

                    const SizedBox(height: 12),

                    _buildAction(
                      Icons.logout,
                      'LOGOUT',
                      const Color(0xFF7D2034),
                      _logout,
                    ),

                    const SizedBox(height: 25),

                    const Center(
                      child: Text(
                        'BUILD • TRADE • BECOME THE KING',
                        style: TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: gold.withOpacity(0.55),
        ),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF183968),
            Color(0xFF09162F),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: blue.withOpacity(0.15),
            blurRadius: 25,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: gold,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: gold.withOpacity(0.25),
                  blurRadius: 22,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 55,
              backgroundColor: const Color(0xFF23436F),
              backgroundImage: user?.photoURL != null
                  ? NetworkImage(user!.photoURL!)
                  : null,
              child: user?.photoURL == null
                  ? const Icon(
                Icons.person,
                size: 65,
                color: Colors.white,
              )
                  : null,
            ),
          ),

          const SizedBox(height: 17),

          Text(
            playerName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: blue.withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: blue.withOpacity(0.6),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'PLAYER ID: $_playerId',
                    style: const TextStyle(
                      color: cyan,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                IconButton(
                  onPressed: _copyPlayerId,
                  tooltip: 'Copy Player ID',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: cyan,
                    size: 17,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          const Text(
            '♛  Future Business Tycoon  ♛',
            style: TextStyle(
              color: gold,
              fontStyle: FontStyle.italic,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: blue.withOpacity(0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.workspace_premium,
                color: gold,
                size: 28,
              ),
              SizedBox(width: 10),
              Text(
                'LEVEL 1',
                style: TextStyle(
                  color: gold,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
              Spacer(),
              Text(
                '0 / 1000 XP',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: const LinearProgressIndicator(
              value: 0,
              minHeight: 11,
              backgroundColor: Color(0xFF263B5C),
              valueColor: AlwaysStoppedAnimation(cyan),
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Play games to unlock your next level.',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white12,
        ),
      ),
      child: const Row(
        children: [
          Expanded(
            child: _StatItem(
              icon: Icons.monetization_on,
              value: '0',
              label: 'Coins',
              color: gold,
            ),
          ),
          _VerticalDivider(),
          Expanded(
            child: _StatItem(
              icon: Icons.emoji_events,
              value: '0',
              label: 'Wins',
              color: gold,
            ),
          ),
          _VerticalDivider(),
          Expanded(
            child: _StatItem(
              icon: Icons.close,
              value: '0',
              label: 'Losses',
              color: Colors.redAccent,
            ),
          ),
          _VerticalDivider(),
          Expanded(
            child: _StatItem(
              icon: Icons.sports_esports,
              value: '0',
              label: 'Games',
              color: cyan,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocial() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white12,
        ),
      ),
      child: const Row(
        children: [
          Expanded(
            child: _StatItem(
              icon: Icons.people,
              value: '0',
              label: 'Friends',
              color: cyan,
            ),
          ),
          Expanded(
            child: _StatItem(
              icon: Icons.favorite,
              value: '0',
              label: 'Followers',
              color: Colors.pinkAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAbout() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_circle,
                color: cyan,
              ),
              SizedBox(width: 9),
              Text(
                'ABOUT ME',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          Text(
            _aboutMe,
            style: const TextStyle(
              color: Colors.white70,
              height: 1.7,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAction(
      IconData icon,
      String title,
      Color color,
      VoidCallback onTap,
      ) {
    return SizedBox(
      height: 58,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: color.withOpacity(0.12),
          side: BorderSide(
            color: color.withOpacity(0.8),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF173B70),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 9),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 65,
      width: 1,
      color: Colors.white12,
    );
  }
}