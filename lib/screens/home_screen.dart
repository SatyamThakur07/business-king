
import 'package:flutter/material.dart';
import '../main.dart';
import 'multiplayer_screen.dart';
import 'profile_screen.dart';
import 'player_search_screen.dart';
import 'friend_requests_screen.dart';
import 'friends_list_screen.dart';
import 'chat_inbox_screen.dart';

const Color bg = Color(0xFF04121B);
const Color panel = Color(0xFF0B2530);
const Color neon = Color(0xFF39F5B5);
const Color cyan = Color(0xFF31D9F4);
const Color gold = Color(0xFFFFC85A);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedTab = 0;

  void _openOffline() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PlayerSelectionScreen(),
      ),
    );
  }

  void _openMultiplayer() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MultiplayerScreen(),
      ),
    );
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProfileScreen(),
      ),
    );
  }

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature feature is coming soon!'),
        backgroundColor: panel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHome(),
      _buildGames(),
      _buildFriends(),
      _buildChat(),
      _buildProfileTab(),
    ];

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: IndexedStack(
          index: selectedTab,
          children: pages,
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    final items = [
      (Icons.home_rounded, 'Home'),
      (Icons.sports_esports_rounded, 'Games'),
      (Icons.people_alt_rounded, 'Friends'),
      (Icons.chat_bubble_rounded, 'Chat'),
      (Icons.person_rounded, 'Profile'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF071923),
        border: Border(
          top: BorderSide(
            color: neon.withOpacity(0.18),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 9,
          ),
          child: Row(
            children: List.generate(items.length, (index) {
              final active = selectedTab == index;

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedTab = index;
                    });
                    setState(() {
                      selectedTab = index;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? neon.withOpacity(0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          items[index].$1,
                          color: active
                              ? neon
                              : Colors.white54,
                          size: 23,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[index].$2,
                          style: TextStyle(
                            color: active
                                ? neon
                                : Colors.white54,
                            fontSize: 10,
                            fontWeight: active
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildHome() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [neon, cyan],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: neon.withOpacity(0.25),
                          blurRadius: 15,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.person,
                      color: bg,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BUSINESS KING',
                          style: TextStyle(
                            color: neon,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Welcome back, King 👑',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _comingSoon('Notifications'),
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _comingSoon('Settings'),
                    icon: const Icon(
                      Icons.settings_outlined,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              _buildPlayerCard(),

              const SizedBox(height: 24),

              _sectionTitle('START PLAYING', 'Choose your battlefield'),

              const SizedBox(height: 14),

              _buildHeroBanner(),

              const SizedBox(height: 25),

              _sectionTitle('QUICK ACCESS', 'Your game modes'),

              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: _quickCard(
                      icon: Icons.casino_rounded,
                      title: 'Play Offline',
                      subtitle: '2–6 Players',
                      color: neon,
                      onTap: _openOffline,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: _quickCard(
                      icon: Icons.smart_toy_rounded,
                      title: 'Play With AI',
                      subtitle: 'Smart Bots',
                      color: const Color(0xFF8B82FF),
                      onTap: () => _comingSoon('AI Battle'),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: _quickCard(
                      icon: Icons.groups_rounded,
                      title: 'Multiplayer',
                      subtitle: 'Play Online',
                      color: gold,
                      onTap: _openMultiplayer,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 27),

              _sectionTitle('DISCOVER', 'Explore Business King'),

              const SizedBox(height: 14),

              _buildDiscoverCard(
                Icons.public,
                'World Business',
                'Explore international markets',
                cyan,
              ),

              const SizedBox(height: 12),

              _buildDiscoverCard(
                Icons.emoji_events_rounded,
                'Kingdom Leaderboard',
                'Compete with other players',
                gold,
              ),

              const SizedBox(height: 12),

              _buildDiscoverCard(
                Icons.menu_book_rounded,
                'How To Play',
                'Learn the rules and strategies',
                neon,
                onTap: _showHowToPlay,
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
    );
  }

  Widget _buildPlayerCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF164C4A),
            Color(0xFF0A2732),
            Color(0xFF102039),
          ],
        ),
        border: Border.all(
          color: neon.withOpacity(0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: neon.withOpacity(0.08),
            blurRadius: 25,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 25,
                backgroundColor: Color(0xFF1E6A65),
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR PLAYER IDENTITY',
                      style: TextStyle(
                        color: neon,
                        fontSize: 10,
                        letterSpacing: 1,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Business Tycoon 👑',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _openProfile,
                icon: const Icon(
                  Icons.arrow_forward_ios,
                  color: neon,
                  size: 17,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              const Text(
                'LEVEL 1',
                style: TextStyle(
                  color: gold,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              const Text(
                '0 / 1000 XP',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: const LinearProgressIndicator(
              value: 0,
              minHeight: 9,
              backgroundColor: Color(0xFF31504F),
              valueColor: AlwaysStoppedAnimation(neon),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      height: 205,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF175F59),
            Color(0xFF102C43),
            Color(0xFF111A37),
          ],
        ),
        border: Border.all(
          color: cyan.withOpacity(0.45),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -15,
            top: 8,
            child: Icon(
              Icons.public,
              size: 190,
              color: cyan.withOpacity(0.09),
            ),
          ),
          Positioned(
            right: 20,
            top: 22,
            child: Icon(
              Icons.business,
              size: 105,
              color: neon.withOpacity(0.65),
            ),
          ),
          Positioned(
            right: 42,
            bottom: 20,
            child: Icon(
              Icons.diamond_rounded,
              size: 45,
              color: gold.withOpacity(0.85),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: neon.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'YOUR EMPIRE AWAITS',
                    style: TextStyle(
                      color: neon,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Build Your\nBusiness Empire',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Trade. Compete. Become the King.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedTab = 1;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: neon,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: neon.withOpacity(0.25),
                          blurRadius: 15,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sports_esports,
                          color: bg,
                          size: 17,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'EXPLORE GAMES',
                          style: TextStyle(
                            color: bg,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 145,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withOpacity(0.22),
              const Color(0xFF0A202B),
            ],
          ),
          border: Border.all(
            color: color.withOpacity(0.55),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: color,
              size: 30,
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 8),
            Icon(
              Icons.arrow_forward_rounded,
              color: color,
              size: 17,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildDiscoverCard(
      IconData icon,
      String title,
      String subtitle,
      Color color, {
        VoidCallback? onTap,
      }) {
    return GestureDetector(
      onTap: onTap ?? () => _comingSoon(title),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: Colors.white10,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.13),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white54,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGames() {
    return _simplePage(
      title: 'GAMES',
      subtitle: 'Choose how you want to play',
      children: [
        _modeCard(
          Icons.people_alt_rounded,
          'PLAY OFFLINE',
          'Play locally with 2–6 players',
          neon,
          _openOffline,
        ),
        _modeCard(
          Icons.smart_toy_rounded,
          'PLAY WITH AI',
          'Challenge intelligent opponents',
          const Color(0xFF9384FF),
              () => _comingSoon('AI Battle'),
        ),
        _modeCard(
          Icons.public_rounded,
          'ONLINE MULTIPLAYER',
          'Create or join an online room',
          gold,
          _openMultiplayer,
        ),
      ],
    );
  }


  Widget _buildFriends() {
    return _simplePage(
      title: 'FRIENDS',
      subtitle: 'Your Business King social circle',
      children: [
        _modeCard(
          Icons.person_add_alt_1,
          'FIND PLAYERS',
          'Search and discover new players',
          neon,
              () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PlayerSearchScreen(),
              ),
            );
          },
        ),

        _modeCard(
          Icons.group_add_rounded,
          'FRIEND REQUESTS',
          'View and manage incoming requests',
          cyan,
              () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const FriendRequestsScreen(),
              ),
            );
          },
        ),

        _modeCard(
          Icons.people_alt_rounded,
          'MY FRIENDS',
          'View your accepted friends and profiles',
          neon,
              () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const FriendsListScreen(),
              ),
            );
          },
        ),

        _modeCard(
          Icons.circle,
          'ONLINE PLAYERS',
          'See who is currently online',
          gold,
              () => _comingSoon('Online Friends'),
        ),
      ],
    );
  }


  Widget _buildChat() {
    return _simplePage(
      title: 'CHAT',
      subtitle: 'Connect with your gaming community',
      children: [
        _modeCard(
          Icons.chat_rounded,
          'PERSONAL CHATS',
          'Chat privately with friends',
          neon,
              () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ChatInboxScreen(),
              ),
            );
          },
        ),
        _modeCard(
          Icons.groups_rounded,
          'MY GROUPS',
          'Create and manage group conversations',
          cyan,
              () => _comingSoon('Group Chat'),
        ),
        _modeCard(
          Icons.add_comment_rounded,
          'CREATE NEW GROUP',
          'Bring your gaming friends together',
          gold,
              () => _comingSoon('Create Group'),
        ),
      ],
    );
  }

  Widget _buildProfileTab() {
    return _simplePage(
      title: 'PLAYER PROFILE',
      subtitle: 'Your identity. Your empire.',
      children: [
        _modeCard(
          Icons.account_circle_rounded,
          'MY PLAYER PROFILE',
          'View stats, player ID and achievements',
          neon,
          _openProfile,
        ),
      ],
    );
  }

  Widget _simplePage({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 30),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 28),
              ...children,
            ]),
          ),
        ),
      ],
    );
  }

  Widget _modeCard(
      IconData icon,
      String title,
      String subtitle,
      Color color,
      VoidCallback onTap,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: color.withOpacity(0.4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 29,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white54,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHowToPlay() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        title: const Text(
          'HOW TO PLAY',
          style: TextStyle(color: neon),
        ),
        content: const Text(
          'Roll the dice, move around the board, buy properties, collect rent and build your business empire.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'GOT IT',
              style: TextStyle(color: neon),
            ),
          ),
        ],
      ),
    );
  }
}