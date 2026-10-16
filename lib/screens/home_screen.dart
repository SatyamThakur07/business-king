import 'dart:async';
import 'dart:math';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'shop_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../main.dart';
import 'multiplayer_screen.dart';
import 'indian_business_king_screen.dart';
import 'profile_screen.dart';
import 'auth_screen.dart';
import 'player_search_screen.dart';
import 'friend_requests_screen.dart';
import 'friends_list_screen.dart';
import 'chat_inbox_screen.dart';
import 'ranked_match_screen.dart';
import 'ludo_king_screen.dart';
import '../utils/game_sound.dart';
import 'game_setup_screen.dart';
import '../l10n/generated/app_localizations.dart';
// BUSINESS KING - DARK ORANGE THEME

const Color bg = Color(0xFF100A06);
const Color panel = Color(0xFF0B1F4A);
const Color neon = Color(0xFF1E88FF);
const Color cyan = Color(0xFF40C4FF);
const Color gold = Color(0xFFFFD166);
const Color darkBlack = Color(0xFF080604);
const Color burntOrange = Color(0xFF1565C0);
const Color glowingGold = Color(0xFFFFC107);

/// Global game sound state. Other game screens can listen to this notifier
/// and mute/unmute their audio immediately.
final ValueNotifier<bool> appSoundEnabled = ValueNotifier<bool>(true);

const String _kSoundEnabledKey = 'business_king_sound_enabled';

// Replace these with the game's real official social URLs when they are ready.
// They are intentionally not invented here.
const String kInstagramUrl = 'https://www.instagram.com/';
const String kFacebookUrl = 'https://www.facebook.com/';
const String kYouTubeUrl = 'https://www.youtube.com/';

// ASSET PATHS (add these images to assets/images/ and list them in pubspec.yaml)
// If an image is missing, a fallback icon is shown so the app never crashes.
const String kLogoAsset = 'assets/images/business_king_logo.png'; // optional
const String kBgAsset = 'assets/images/home_bg_new.png'; // optional

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Stream<int> _coinsStream() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();

      if (data == null) {
        return 0;
      }

      return (data['coins'] as num?)?.toInt() ?? 0;
    });
  }
  Stream<int> _diamondsStream() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data();

      if (data == null) {
        return 0;
      }

      return (data['diamonds'] as num?)?.toInt() ?? 0;
    });
  }
  Future<void> _loadSpinData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          _spinDataLoading = false;
        });
      }
      return;
    }

    final doc = await FirebaseFirestore.instance
        .collection('players')
        .doc(user.uid)
        .get();

    final data = doc.data();

    if (!mounted) return;

    setState(() {
      _lastSpinAt = data?['lastSpinAt'] as Timestamp?;
      _spinLeft = _calculateSpinLeft();
      _spinDataLoading = false;
    });
  }
  Duration _calculateSpinLeft() {
    if (_lastSpinAt == null) {
      return Duration.zero;
    }

    final lastSpin = _lastSpinAt!.toDate();
    final nextSpin = lastSpin.add(const Duration(hours: 24));
    final remaining = nextSpin.difference(DateTime.now());

    if (remaining.isNegative) {
      return Duration.zero;
    }

    return remaining;
  }
  Future<void> _claimSpinReward() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || _selectedRewardIndex == null) {
      return;
    }

    final reward = _spinRewards[_selectedRewardIndex!];
    final type = reward['type'] as String;
    final amount = (reward['amount'] as num).toInt();

    try {
      final playerRef = FirebaseFirestore.instance
          .collection('players')
          .doc(user.uid);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(playerRef);
        final data = snapshot.data();

        if (data == null) {
          throw Exception('Player not found');
        }

        final claimed = data['pendingSpinClaimed'] == true;

        if (claimed) {
          throw Exception('Reward already claimed');
        }

        final pendingIndex =
        (data['pendingSpinRewardIndex'] as num?)?.toInt();

        if (pendingIndex == null ||
            pendingIndex != _selectedRewardIndex) {
          throw Exception('Invalid reward');
        }

        transaction.update(playerRef, {
          type: FieldValue.increment(amount),
          'pendingSpinClaimed': true,
          'pendingSpinRewardIndex': FieldValue.delete(),
        });
      });

      if (!mounted) return;

      Navigator.of(context).pop();

      setState(() {
        _showSpinResult = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'You received $amount ${type == 'coins' ? 'coins' : 'diamonds'}!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reward already claimed or claim failed.'),
        ),
      );
    }
  }
  int selectedTab = 0;
// DAILY SPIN WHEEL
  final List<Map<String, dynamic>> _spinRewards = [
    {'type': 'coins', 'amount': 10},
    {'type': 'coins', 'amount': 20},
    {'type': 'coins', 'amount': 300},
    {'type': 'coins', 'amount': 50},
    {'type': 'diamonds', 'amount': 1},
    {'type': 'diamonds', 'amount': 5},
    {'type': 'coins', 'amount': 500},
    {'type': 'coins', 'amount': 1000},
    {'type': 'diamonds', 'amount': 9},
    {'type': 'coins', 'amount': 1},
  ];

  bool _isSpinning = false;
  bool _showSpinResult = false;
  int? _selectedRewardIndex;
  double _wheelRotation = 0;
  late AnimationController _wheelController;
  Animation<double>? _wheelAnimation;
// Spin wheel countdown
  Timer? _spinTimer;
  Duration _spinLeft = const Duration(minutes: 56, seconds: 35);
  Timestamp? _lastSpinAt;
  bool _spinDataLoading = true;
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

// Home screen uses the entire phone display: hide the Android status
// and navigation bars while this screen is active.
    _restoreHomeFullscreen();

    _wheelController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _loadSpinData();
    _loadSoundPreference().then((_) {
      if (appSoundEnabled.value) {
        GameSound.backgroundMusic();
      }
    });
    GameSound.backgroundMusic();
    _spinTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      setState(() {
        if (_spinLeft.inSeconds > 0) {
          _spinLeft -= const Duration(seconds: 1);
        }
      });
    });
  }

  void _restoreHomeFullscreen() {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.immersiveSticky,
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _restoreHomeFullscreen();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _spinTimer?.cancel();
    _wheelController.dispose();
    super.dispose();
  }

  String get _spinText {
    if (_spinLeft.inSeconds <= 0) return 'Ready!';
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Next ${two(_spinLeft.inHours)}:'
        '${two(_spinLeft.inMinutes.remainder(60))}:'
        '${two(_spinLeft.inSeconds.remainder(60))}';
  }


  Future<void> _loadSoundPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_kSoundEnabledKey) ?? true;
    appSoundEnabled.value = enabled;
    if (mounted) setState(() {});
  }



  Future<void> _setSoundEnabled(bool enabled) async {
    appSoundEnabled.value = enabled;

    if (mounted) {
      setState(() {});
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSoundEnabledKey, enabled);

      if (enabled) {
        await GameSound.backgroundMusic();
      } else {
        await GameSound.stopBackgroundMusic();
      }
    } catch (e) {
      debugPrint('Music setting error: $e');
    }
  }



  Future<void> _showLanguageSettings() async {
    final currentLocale = appLocale.value;
    final selectedLanguage = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text('SELECT LANGUAGE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(currentLocale.languageCode == 'en' ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: glowingGold),
                title: const Text('English', style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(dialogContext, 'en'),
              ),
              ListTile(
                leading: Icon(currentLocale.languageCode == 'hi' ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: glowingGold),
                title: const Text('हिन्दी (Hindi)', style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(dialogContext, 'hi'),
              ),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CANCEL'))],
        );
      },
    );
    if (selectedLanguage == null || !mounted) return;
    final newLocale = Locale(selectedLanguage);
    appLocale.value = newLocale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', selectedLanguage);
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Container(
            decoration: const BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 46,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  const SizedBox(height: 14),                Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 25),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.settings_rounded, color: glowingGold, size: 28),
                      const SizedBox(width: 10),
                      const Text(
                        'SETTINGS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),


                  _settingsTile(
                    icon: Icons.language_rounded,
                    title: 'Language / भाषा',
                    subtitle: appLocale.value.languageCode == 'hi' ? 'Current language: हिन्दी' : 'Current language: English',
                    onTap: _showLanguageSettings,
                  ),

                  ValueListenableBuilder<bool>(
                    valueListenable: appSoundEnabled,
                    builder: (context, soundEnabled, _) {
                      return _settingsTile(
                        icon: soundEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        title: 'Sound',
                        subtitle: soundEnabled
                            ? 'Background music is ON'
                            : 'Background music is OFF',
                        trailing: Switch(
                          value: soundEnabled,
                          activeColor: glowingGold,
                          onChanged: (value) {
                            _setSoundEnabled(value);
                          },
                        ),
                        onTap: () {
                          _setSoundEnabled(!soundEnabled);
                        },
                      );
                    },
                  ),


                  _settingsTile(
                    icon: Icons.privacy_tip_rounded,
                    title: 'Privacy Policy',
                    subtitle: 'How Business King handles your information',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showPrivacyPolicy();
                    },
                  ),
                  _settingsTile(
                    icon: Icons.info_rounded,
                    title: 'About Us',
                    subtitle: 'About Business King',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showAboutUs();
                    },
                  ),
                  _settingsTile(
                    icon: Icons.public_rounded,
                    title: 'Find Us On',
                    subtitle: 'Follow Business King on social platforms',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showFindUsOn();
                    },
                  ),
                  _settingsTile(
                    icon: Icons.share_rounded,
                    title: 'Share',
                    subtitle: 'Share Business King with your friends',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _shareGame();
                    },
                  ),
                  _settingsTile(
                    icon: Icons.logout_rounded,
                    title: 'Log Out',
                    subtitle: 'Sign out from this account',
                    iconColor: Colors.redAccent,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _confirmLogout();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
    Color iconColor = glowingGold,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              color: darkBlack.withOpacity(0.72),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.10)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 3),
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
                trailing ??
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Colors.white38,
                      size: 15,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Row(
            children: [
              Icon(Icons.privacy_tip_rounded, color: glowingGold),
              SizedBox(width: 8),
              Text(
                'PRIVACY POLICY',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 19,
                ),
              ),
            ],
          ),
          content: const SingleChildScrollView(
            child: Text(
              'Business King respects your privacy.\n\n'
                  'We may use account information required to provide game features '
                  'such as authentication, player profiles, multiplayer rooms, '
                  'friends and game progress.\n\n'
                  'Game-related information may be stored securely using the services '
                  'configured for the application. We do not ask for information that '
                  'is not required for the game experience.\n\n'
                  'If the application uses third-party services such as Firebase, '
                  'their own privacy terms may also apply.\n\n'
                  'This in-app policy is a basic version and should be replaced with '
                  'the final legally reviewed privacy policy before public release.',
              style: TextStyle(color: Colors.white70, height: 1.5),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'CLOSE',
                style: TextStyle(color: glowingGold, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAboutUs() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Row(
            children: [
              Icon(Icons.workspace_premium_rounded, color: glowingGold),
              SizedBox(width: 8),
              Text(
                'ABOUT US',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          content: const Text(
            'BUSINESS KING\n\n'
                'Build your business empire, compete with friends, '
                'buy properties and become the ultimate Business King.\n\n'
                'Version 1.0',
            style: TextStyle(color: Colors.white70, height: 1.55),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'CLOSE',
                style: TextStyle(color: glowingGold, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showFindUsOn() {
    showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'FIND US ON',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),
                _socialLinkTile(
                  icon: Icons.camera_alt_rounded,
                  title: 'Instagram',
                  url: kInstagramUrl,
                ),
                _socialLinkTile(
                  icon: Icons.facebook,
                  title: 'Facebook',
                  url: kFacebookUrl,
                ),
                _socialLinkTile(
                  icon: Icons.play_circle_fill_rounded,
                  title: 'YouTube',
                  url: kYouTubeUrl,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Official social links can be added when your pages are ready.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _socialLinkTile({
    required IconData icon,
    required String title,
    required String url,
  }) {
    final available = url.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        tileColor: darkBlack.withOpacity(0.65),
        leading: Icon(icon, color: glowingGold),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        trailing: Icon(
          available ? Icons.open_in_new_rounded : Icons.schedule_rounded,
          color: available ? glowingGold : Colors.white38,
        ),
        onTap: available
            ? () async {
          final uri = Uri.parse(url);
          if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Could not open $title.'),
                backgroundColor: panel,
              ),
            );
          }
        }
            : () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$title link will be added soon.'),
              backgroundColor: panel,
            ),
          );
        },
      ),
    );
  }

  Future<void> _shareGame() async {
    await SharePlus.instance.share(
      ShareParams(
        title: 'Business King',
        text:
        'Play Business King with me! 🎮\\n\\n'
            'Build your empire, buy properties and become the Business King!',
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text(
            'LOG OUT?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
          ),
          content: const Text(
            'Are you sure you want to log out of your Business King account?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'CANCEL',
                style: TextStyle(color: Colors.white60),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);
                await FirebaseAuth.instance.signOut();

                if (!mounted) return;

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                      (route) => false,
                );
              },
              child: const Text(
                'LOG OUT',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openOffline() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const GameSetupScreen(playerCount: 2),
      ),
    );

    _restoreHomeFullscreen();
  }

  Future<void> _openMultiplayer() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MultiplayerScreen(),
      ),
    );
    _restoreHomeFullscreen();
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProfileScreen(),
      ),
    );
    _restoreHomeFullscreen();
  }


  DateTime? _historyDate(Map<String, dynamic> data) {
    final value =
        data['playedAt'] ??
            data['endedAt'] ??
            data['completedAt'] ??
            data['timestamp'] ??
            data['createdAt'];

    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) {
// Supports either milliseconds or seconds since epoch.
      return DateTime.fromMillisecondsSinceEpoch(
        value < 100000000000 ? value * 1000 : value,
      );
    }
    return null;
  }

  String _timeAgo(DateTime? date) {
    if (date == null) return 'Time unavailable';

    final diff = DateTime.now().difference(date.toLocal());

    if (diff.isNegative) return 'Just now';
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) {
      final n = diff.inMinutes;
      return '$n minute${n == 1 ? '' : 's'} ago';
    }
    if (diff.inHours < 24) {
      final n = diff.inHours;
      return '$n hour${n == 1 ? '' : 's'} ago';
    }
    if (diff.inDays < 30) {
      final n = diff.inDays;
      return '$n day${n == 1 ? '' : 's'} ago';
    }
    if (diff.inDays < 365) {
      final n = (diff.inDays / 30).floor();
      return '$n month${n == 1 ? '' : 's'} ago';
    }

    final n = (diff.inDays / 365).floor();
    return '$n year${n == 1 ? '' : 's'} ago';
  }

  String _historyOpponent(Map<String, dynamic> data) {
    return (data['opponentName'] ??
        data['opponent'] ??
        data['opponentPlayerName'] ??
        data['otherPlayerName'] ??
        data['enemyName'] ??
        data['playerName'] ??
        'Unknown player')
        .toString();
  }

  String _historyResult(Map<String, dynamic> data) {
    final raw = (data['result'] ??
        data['outcome'] ??
        data['matchResult'] ??
        data['status'] ??
        'UNKNOWN')
        .toString()
        .trim()
        .toUpperCase();

    if (raw == 'LOSE') return 'LOSS';
    if (raw == 'WON') return 'WIN';
    if (raw == 'LOST') return 'LOSS';
    return raw;
  }

  String _historyMode(Map<String, dynamic> data) {
    return (data['matchType'] ??
        data['mode'] ??
        data['gameMode'] ??
        'ONLINE')
        .toString();
  }

  String _historyDateText(DateTime? date) {
    if (date == null) return 'Not available';
    final d = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}  '
        '${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _showLastPlayed() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _comingSoon('Last Played');
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
// We intentionally sort in Dart so this does not require a
// Firestore composite index.
          stream: FirebaseFirestore.instance
              .collection('players')
              .doc(user.uid)
              .collection('matchHistory')
              .limit(50)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return AlertDialog(
                backgroundColor: panel,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: const BorderSide(
                    color: burntOrange,
                    width: 2,
                  ),
                ),
                title: const Text(
                  'LAST PLAYED',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                content: const Text(
                  'Unable to load match history right now.',
                  style: TextStyle(color: Colors.white70),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text(
                      'CLOSE',
                      style: TextStyle(
                        color: glowingGold,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              );
            }

            if (!snapshot.hasData) {
              return AlertDialog(
                backgroundColor: panel,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: const BorderSide(
                    color: burntOrange,
                    width: 2,
                  ),
                ),
                content: const SizedBox(
                  height: 100,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: glowingGold,
                    ),
                  ),
                ),
              );
            }

            final matches = snapshot.data!.docs
                .map((doc) => doc.data())
                .toList();

            matches.sort((a, b) {
              final da = _historyDate(a);
              final db = _historyDate(b);
              if (da == null && db == null) return 0;
              if (da == null) return 1;
              if (db == null) return -1;
              return db.compareTo(da);
            });

            final match = matches.isEmpty ? null : matches.first;
            final playedAt = match == null ? null : _historyDate(match);
            final opponent =
            match == null ? 'No match played yet' : _historyOpponent(match);
            final result = match == null ? '—' : _historyResult(match);
            final mode = match == null ? '—' : _historyMode(match);

            final resultColor = result == 'WIN'
                ? Colors.greenAccent
                : result == 'LOSS'
                ? Colors.redAccent
                : Colors.white;

            return AlertDialog(
              backgroundColor: panel,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(
                  color: burntOrange,
                  width: 2,
                ),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    color: glowingGold,
                    size: 27,
                  ),
                  SizedBox(width: 9),
                  Text(
                    'LAST PLAYED',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
              content: match == null
                  ? const Text(
                'No completed match has been recorded yet.',
                style: TextStyle(
                  color: Colors.white70,
                  height: 1.5,
                ),
              )
                  : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _lastMatchRow(
                    Icons.person_rounded,
                    'PLAYED WITH',
                    opponent,
                  ),
                  const SizedBox(height: 13),
                  _lastMatchRow(
                    Icons.schedule_rounded,
                    'WHEN',
                    _timeAgo(playedAt),
                  ),
                  const SizedBox(height: 13),
                  _lastMatchRow(
                    Icons.calendar_month_rounded,
                    'DATE & TIME',
                    _historyDateText(playedAt),
                  ),
                  const SizedBox(height: 13),
                  _lastMatchRow(
                    result == 'WIN'
                        ? Icons.emoji_events_rounded
                        : result == 'LOSS'
                        ? Icons.sentiment_dissatisfied_rounded
                        : Icons.help_outline_rounded,
                    'RESULT',
                    result,
                    valueColor: resultColor,
                  ),
                  const SizedBox(height: 13),
                  _lastMatchRow(
                    Icons.sports_esports_rounded,
                    'MATCH',
                    mode,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'CLOSE',
                    style: TextStyle(
                      color: glowingGold,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _lastMatchRow(
      IconData icon,
      String label,
      String value, {
        Color valueColor = Colors.white,
      }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: glowingGold,
          size: 21,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: valueColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature feature is coming soon!'),
        backgroundColor: panel,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  void _showSpinWheel() {
    if (_spinLeft.inSeconds > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Spin available in $_spinText'), backgroundColor: panel, behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() {
      _isSpinning = false;
      _showSpinResult = false;
      _selectedRewardIndex = null;
      _wheelRotation = 0;
      _wheelAnimation = null;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: panel,
              title: Row(children: [
                IconButton(
                  onPressed: _isSpinning ? null : () => Navigator.pop(dialogContext),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 25),
                ),
                const Expanded(child: Center(child: Text('DAILY SPIN', style: TextStyle(color: glowingGold, fontWeight: FontWeight.w900, letterSpacing: 1)))),
                const SizedBox(width: 40),
              ]),
              content: SizedBox(
                width: 310,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Spin once every 24 hours!', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 18),
                  Stack(alignment: Alignment.center, children: [
                    AnimatedBuilder(
                      animation: _wheelController,
                      builder: (context, child) => Transform.rotate(angle: _wheelAnimation?.value ?? _wheelRotation, child: child),
                      child: CustomPaint(
                        size: const Size(260, 260),
                        painter: _SpinWheelPainter(rewards: _spinRewards, selectedIndex: _selectedRewardIndex),
                      ),
                    ),
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: darkBlack, border: Border.all(color: glowingGold, width: 3)),
                      child: const Icon(Icons.autorenew_rounded, color: glowingGold, size: 26),
                    ),
                    Positioned(top: -7, child: CustomPaint(size: const Size(34, 40), painter: _WheelPointerPainter())),
                  ]),
                  const SizedBox(height: 20),
                  if (_showSpinResult && _selectedRewardIndex != null)
                    Text(
                      'YOU WON: ${_spinRewards[_selectedRewardIndex!]['amount']} ${_spinRewards[_selectedRewardIndex!]['type']}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: glowingGold, fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSpinning ? null : _showSpinResult ? _claimSpinReward : () async {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null) return;

                        setDialogState(() { _isSpinning = true; _showSpinResult = false; });

// The reward is selected first. The final rotation is then
// calculated so the CENTER of that exact section lands at
// the fixed pointer (12 o'clock).
                        final winningIndex = Random().nextInt(_spinRewards.length);
                        final sliceAngle = (2 * pi) / _spinRewards.length;
                        final startRotation = _wheelRotation;
                        const fullTurns = 8;
                        final centerOffset = (winningIndex + 0.5) * sliceAngle;
                        final targetRotation = startRotation + (fullTurns * 2 * pi) + (2 * pi - centerOffset);

                        _wheelAnimation = Tween<double>(begin: startRotation, end: targetRotation).animate(
                          CurvedAnimation(parent: _wheelController, curve: Curves.easeOutCubic),
                        );

                        try {
                          await FirebaseFirestore.instance.collection('players').doc(user.uid).update({
                            'lastSpinAt': FieldValue.serverTimestamp(),
                            'pendingSpinRewardIndex': winningIndex,
                            'pendingSpinClaimed': false,
                          });
                        } catch (e) {
                          if (mounted) {
                            setDialogState(() => _isSpinning = false);
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Spin failed. Please try again.')));
                          }
                          return;
                        }

                        if (!mounted) return;
                        setState(() {
                          _lastSpinAt = Timestamp.now();
                          _spinLeft = const Duration(hours: 24);
                          _selectedRewardIndex = winningIndex;
                        });

                        _wheelController..reset()..duration = const Duration(seconds: 4);
                        await _wheelController.forward();
                        if (!mounted) return;

                        setState(() => _wheelRotation = targetRotation);
                        setDialogState(() { _isSpinning = false; _showSpinResult = true; });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: neon, foregroundColor: Colors.white, disabledBackgroundColor: Colors.grey.shade800,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(_isSpinning ? 'SPINNING...' : _showSpinResult ? 'CLAIM REWARD' : 'SPIN', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    ),
                  ),
                  if (_showSpinResult)
                    TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('CLOSE', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800))),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHome(),
      _buildGames(),
      _buildFriends(),
      const ShopScreen(),
      _buildProfileTab(),
    ];

    return Scaffold(
      backgroundColor: bg,
      extendBody: true,
      body: IndexedStack(
        index: selectedTab,
        children: pages,
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

// ---------------------------------------------------------------------------
// BOTTOM NAVIGATION
// ---------------------------------------------------------------------------

  Widget _buildBottomNav() {
    final icons = [
      Icons.home_rounded,
      Icons.sports_esports_rounded,
      Icons.people_alt_rounded,
      Icons.shopping_cart_rounded,
      Icons.person_rounded,
    ];

    final l10n = AppLocalizations.of(context)!;

    final labels = [
      l10n.home.toUpperCase(),
      l10n.games.toUpperCase(),
      'FRIENDS',
      l10n.shop.toUpperCase(),
      l10n.profile.toUpperCase(),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: Row(
            children: List.generate(icons.length, (index) {
              final active = selectedTab == index;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    GameSound.buttonClick();
                    setState(() => selectedTab = index);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: active
                          ? Border.all(
                        color: neon,
                        width: 1.6,
                      )
                          : null,
                      boxShadow: active
                          ? [
                        BoxShadow(
                          color: neon.withOpacity(0.30),
                          blurRadius: 10,
                        ),
                      ]
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              icons[index],
                              color: const Color(0xFF8ED8FF),
                              size: active ? 29 : 26,
                            ),
                            if (index == 3)
                              Positioned(
                                right: -3,
                                top: -2,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.transparent,
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          labels[index],
                          style: const TextStyle(
                            color: Color(0xFF8ED8FF),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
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

// ---------------------------------------------------------------------------
// HOME PAGE
// ---------------------------------------------------------------------------

  Widget _buildHome() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Positioned.fill(child: _buildHomeBackground()),

// TOP BAR — unchanged functionality.
            Positioned(
              top: 6,
              left: 8,
              right: 8,
              child: _buildGameTopBar(),
            ),

// ONLY THREE HOME GAME-MODE BUTTONS.
// Their original functionality is unchanged:
// PASS N PLAY -> _openOffline
// COMPUTER -> RankedMatchScreen
// MULTIPLAYER -> _openMultiplayer
//
// Kept above the bottom navigation bar so there is no overlap.
            Positioned(
              left: 12,
              right: 12,
              bottom: 78,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _gameModeCard(
                    label: 'PASS N PLAY',
                    icon: const Icon(
                      Icons.people_alt_rounded,
                      color: glowingGold,
                      size: 30,
                    ),
                    onTap: () {
                      GameSound.buttonClick();
                      _openOffline();
                    },
                  ),
                  const SizedBox(height: 7),
                  _gameModeCard(
                    label: 'COMPUTER',
                    icon: const Icon(
                      Icons.desktop_windows_rounded,
                      color: glowingGold,
                      size: 30,
                    ),

                    onTap: () async {
                      GameSound.buttonClick();
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RankedMatchScreen(),
                        ),
                      );
                      _restoreHomeFullscreen();
                    },
                  ),
                  const SizedBox(height: 7),
                  _gameModeCard(
                    label: 'MULTIPLAYER',
                    icon: const Icon(
                      Icons.groups_rounded,
                      color: Color(0xFF90A4AE),
                      size: 30,
                    ),
                    onTap: () {
                      GameSound.buttonClick();
                      _openMultiplayer();
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHomeBackground() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          kBgAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ],
    );
  }

// TOP BAR: profile, settings, coins, diamonds, cart, spin and help.

  Widget _buildGameTopBar() {
    return SizedBox(
      height: 58,
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              GameSound.buttonClick();
              _openProfile();
            },
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: darkBlack,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: neon, width: 2),
                boxShadow: [
                  BoxShadow(color: neon.withOpacity(0.35), blurRadius: 8),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: _buildSavedProfileAvatar(),
              ),
            ),
          ),
          const SizedBox(width: 2),
          _topIconButton(
            icon: Icons.question_mark_rounded,
            color: Colors.white,
            onTap: () {
              GameSound.buttonClick();
              _showHowToPlay();
            },
          ),
          const SizedBox(width: 2),
          Expanded(
            child: StreamBuilder<int>(
              stream: _coinsStream(),
              builder: (context, snapshot) {
                return _buildCurrencyBox(
                  Icons.monetization_on_rounded,
                  (snapshot.data ?? 0).toString(),
                  glowingGold,
                );
              },
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: StreamBuilder<int>(
              stream: _diamondsStream(),
              builder: (context, snapshot) {
                return _buildCurrencyBox(
                  Icons.diamond_rounded,
                  (snapshot.data ?? 0).toString(),
                  const Color(0xFF40C4FF),
                );
              },
            ),
          ),
          const SizedBox(width: 5),
          _topIconButton(
            icon: Icons.shopping_cart_outlined,
            color: glowingGold,
            onTap: () {
              GameSound.buttonClick();
              setState(() => selectedTab = 3);
            },
          ),
          const SizedBox(width: 4),
          _topIconButton(
            icon: Icons.autorenew_rounded,
            color: glowingGold,
            onTap: () {
              GameSound.buttonClick();
              _showSpinWheel();
            },
          ),
          const SizedBox(width: 4),
          _topIconButton(
            icon: Icons.settings_rounded,
            color: Colors.white70,
            onTap: () {
              GameSound.buttonClick();
              _showSettings();
            },
          ),
        ],
      ),
    );
  }

  Widget _topIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool circular = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: darkBlack,
          shape: circular ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circular ? null : BorderRadius.circular(10),
          border: Border.all(color: neon.withOpacity(0.7), width: 1.2),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }

  Widget _buildCurrencyBox(
      IconData icon,
      String amount,
      Color color,
      ) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: darkBlack,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: neon.withOpacity(0.55), width: 1.2),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 3),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                amount,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gameModeCard({
    required String label,
    required Widget icon,
    required VoidCallback onTap,
  }) {
    // Premium illustrated game-mode panels. Existing labels and callbacks stay unchanged.
    final Color accent;
    final List<Color> gradientColors;
    final IconData secondaryIcon;

    switch (label) {
      case 'PASS N PLAY':
        accent = const Color(0xFF16BFFF);
        gradientColors = const [
          Color(0xFF063B89), Color(0xFF0878D7), Color(0xFF031A4A),
        ];
        secondaryIcon = Icons.casino_rounded;
        break;
      case 'COMPUTER':
        accent = const Color(0xFFFFC247);
        gradientColors = const [
          Color(0xFF8C3D00), Color(0xFFFFB51B), Color(0xFF3A1600),
        ];
        secondaryIcon = Icons.smart_toy_rounded;
        break;
      default:
        accent = const Color(0xFF19F5D0);
        gradientColors = const [
          Color(0xFF00685F), Color(0xFF00BFA5), Color(0xFF003A45),
        ];
        secondaryIcon = Icons.groups_rounded;
    }

    final double cardHeight =
    (MediaQuery.sizeOf(context).height * 0.108).clamp(82.0, 104.0);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(23),
        child: Container(
          height: cardHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            border: Border.all(color: accent, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(0.40),
                blurRadius: 15,
                spreadRadius: 1,
                offset: const Offset(0, 3),
              ),
              const BoxShadow(
                color: Colors.black54,
                blurRadius: 8,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withOpacity(0.18),
                          Colors.transparent,
                          Colors.black.withOpacity(0.24),
                        ],
                        stops: const [0.0, 0.42, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -13,
                  bottom: -27,
                  child: Transform.rotate(
                    angle: -0.20,
                    child: Container(
                      width: 150,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.22),
                        border: Border.all(
                          color: accent.withOpacity(0.60),
                          width: 1.4,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: List.generate(
                          5,
                              (index) => Expanded(
                            child: Container(
                              margin: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: index.isEven
                                    ? accent.withOpacity(0.22)
                                    : Colors.white.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.16),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 5, 4, 5),
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: cardHeight * 0.78,
                              height: cardHeight * 0.78,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: accent.withOpacity(0.16),
                                border: Border.all(
                                  color: accent.withOpacity(0.65),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withOpacity(0.24),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 3,
                              bottom: 3,
                              child: Transform.rotate(
                                angle: -0.16,
                                child: Icon(
                                  secondaryIcon,
                                  size: cardHeight * 0.37,
                                  color: accent,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black87,
                                      blurRadius: 7,
                                      offset: Offset(2, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              right: 0,
                              top: 1,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF07152E),
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(color: accent, width: 1.2),
                                ),
                                child: Icon(
                                  Icons.casino_rounded,
                                  color: Colors.white,
                                  size: cardHeight * 0.20,
                                ),
                              ),
                            ),
                            Transform.translate(
                              offset: const Offset(8, 2),
                              child: IconTheme(
                                data: IconThemeData(
                                  color: Colors.white,
                                  size: cardHeight * 0.47,
                                  shadows: [
                                    Shadow(
                                      color: accent.withOpacity(0.85),
                                      blurRadius: 12,
                                    ),
                                    const Shadow(
                                      color: Colors.black87,
                                      blurRadius: 5,
                                      offset: Offset(2, 3),
                                    ),
                                  ],
                                ),
                                child: icon,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 6,
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(0, 10, 10, 10),
                        decoration: BoxDecoration(
                          color: const Color(0xE8071027),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: accent.withOpacity(0.95),
                            width: 1.6,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 7,
                              offset: const Offset(0, 3),
                            ),
                            BoxShadow(
                              color: accent.withOpacity(0.13),
                              blurRadius: 9,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: label == 'MULTIPLAYER' ? 19 : 22,
                              letterSpacing: 0.7,
                              fontWeight: FontWeight.w900,
                              shadows: [
                                Shadow(
                                  color: accent.withOpacity(0.9),
                                  blurRadius: 8,
                                ),
                                const Shadow(
                                  color: Colors.black,
                                  blurRadius: 4,
                                  offset: Offset(1, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  top: 2,
                  child: Container(
                    height: 1.4,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white.withOpacity(0.72),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGames() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/games_bg.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF512A83), Color(0xFF170B32)],
                  ),
                ),
              ),
            ),
            Container(color: Colors.black.withOpacity(0.10)),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: SizedBox(
                height: 58,
                child: Row(
                  children: [
                    const Spacer(),
                    SizedBox(
                      width: 112,
                      child: StreamBuilder<int>(
                        stream: _coinsStream(),
                        builder: (context, snapshot) => _buildCompactCurrencyBox(
                          Icons.monetization_on_rounded,
                          (snapshot.data ?? 0).toString(),
                          glowingGold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    SizedBox(
                      width: 100,
                      child: StreamBuilder<int>(
                        stream: _diamondsStream(),
                        builder: (context, snapshot) => _buildCompactCurrencyBox(
                          Icons.diamond_rounded,
                          (snapshot.data ?? 0).toString(),
                          const Color(0xFF40C4FF),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    _topIconButton(
                      icon: Icons.settings_rounded,
                      color: Colors.white,
                      onTap: _showSettings,
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              top: 82,
              bottom: 8,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'CHOOSE YOUR GAME',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        shadows: [
                          Shadow(color: Colors.black87, blurRadius: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Select a world to start playing',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _gameSelectionCard(
                      title: 'INDIAN BUSINESS KING',
                      subtitle: 'BUILD YOUR EMPIRE',
                      icon: Icons.account_balance_rounded,
                      accent: const Color(0xFFFF304F),
                      onTap: () {
                        GameSound.buttonClick();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const IndianBusinessKingScreen(),
                          ),
                        ).then((_) => _restoreHomeFullscreen());
                      },
                    ),
                    const SizedBox(height: 14),
                    _gameSelectionCard(
                      title: 'LUDO KING',
                      subtitle: 'CLASSIC BOARD GAME',
                      icon: Icons.casino_rounded,
                      accent: const Color(0xFF39FF88),
                      onTap: () {
                        GameSound.buttonClick();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LudoKingScreen(),
                          ),
                        ).then((_) => _restoreHomeFullscreen());
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _gameSelectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SizedBox(
          height: 112,
          width: double.infinity,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(19),
              child: Ink(
                decoration: BoxDecoration(
                  color: const Color(0x99040A12),
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(color: accent.withOpacity(0.95), width: 1.7),
                  boxShadow: [
                    BoxShadow(color: accent.withOpacity(0.20), blurRadius: 15, spreadRadius: 1),
                    BoxShadow(color: accent.withOpacity(0.08), blurRadius: 24),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: accent.withOpacity(0.55), width: 1),
                        ),
                        child: Icon(icon, color: accent, size: 32),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white, fontSize: 15,
                                    fontWeight: FontWeight.w900, letterSpacing: 0.45,
                                    shadows: [Shadow(color: accent.withOpacity(0.45), blurRadius: 8)])),
                            const SizedBox(height: 5),
                            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: accent.withOpacity(0.95), fontSize: 9,
                                    fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                          ],
                        ),
                      ),
                      Icon(Icons.play_circle_outline_rounded, color: accent, size: 29),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactCurrencyBox(IconData icon, String amount, Color color) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: const Color(0xAA050811),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.65), width: 1),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(amount, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedProfileAvatar() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Icon(Icons.person_rounded, color: Colors.white, size: 26);
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('players').doc(user.uid).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final avatarPath = data?['avatarPath']?.toString();
        final localPhotoName = data?['localPhotoName']?.toString();
        if (localPhotoName != null && localPhotoName.isNotEmpty) {
          return FutureBuilder<Directory>(
            future: getApplicationDocumentsDirectory(),
            builder: (context, directorySnapshot) {
              final directory = directorySnapshot.data;
              if (directory == null) return _profileFallbackIcon();
              final file = File('${directory.path}/$localPhotoName');
              return FutureBuilder<bool>(
                future: file.exists(),
                builder: (context, existsSnapshot) {
                  if (existsSnapshot.data == true) {
                    return Image.file(file, fit: BoxFit.cover, width: 42, height: 42,
                        errorBuilder: (_, __, ___) => _profileFallbackIcon());
                  }
                  return _profileFallbackIcon();
                },
              );
            },
          );
        }
        if (avatarPath != null && avatarPath.isNotEmpty) {
          return Image.asset(avatarPath, fit: BoxFit.cover, width: 42, height: 42,
              errorBuilder: (_, __, ___) => _profileFallbackIcon());
        }
        return _profileFallbackIcon();
      },
    );
  }

  Widget _profileFallbackIcon() => const Center(
    child: Icon(Icons.person_rounded, color: Colors.white, size: 26),
  );

  void _openGameLanding(String title, IconData icon) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _GameLandingScreen(title: title, icon: icon),
      ),
    ).then((_) => _restoreHomeFullscreen());
  }

// FRIENDS TAB

// FRIENDS TAB

  Widget _buildFriends() {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/images/social_bg.jpeg',
            fit: BoxFit.cover,
          ),
        ),
// Dark orange overlay
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.orange.withOpacity(0.10),
                Colors.black.withOpacity(0.12),
              ],
            ),
          ),
        ),

        SafeArea(
          bottom: false,
          child: Column(
            children: [
// ---------------------------------------------------------
// TOP BAR
// ---------------------------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 10, 14, 8),
                child: Row(
                  children: [
// BUSINESS KING LOGO
                    Expanded(
                      child: SizedBox(
                        height: 58,
                      ),
                    ),



                    const SizedBox(width: 8),

// COINS
                    StreamBuilder<int>(
                      stream: _coinsStream(),
                      builder: (context, snapshot) {
                        final coins = snapshot.data ?? 0;

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.65),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.monetization_on_rounded,
                                color: glowingGold,
                                size: 22,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '$coins',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(width: 6),

// ADD FRIEND - PENDING REQUESTS
                    _socialTopIcon(
                      icon: Icons.person_add_alt_1_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FriendRequestsScreen(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(width: 6),

// SEARCH
                    _socialTopIcon(
                      icon: Icons.search_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PlayerSearchScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

// ---------------------------------------------------------
// TABS
// ---------------------------------------------------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    _socialTab(
                      'CHAT',
                      Icons.chat_bubble_rounded,
                          () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ChatInboxScreen(),
                          ),
                        );
                      },
                    ),
                    _socialTab(
                      'FRIENDS',
                      Icons.people_alt_rounded,
                          () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FriendsListScreen(),
                          ),
                        );
                      },
                    ),
                    _socialTab(
                      'LAST PLAYED',
                      Icons.history_rounded,
                      _showLastPlayed,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 4),

// ---------------------------------------------------------
// MAIN INVITE AREA
// ---------------------------------------------------------
// MAIN INVITE AREA
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'You have no chat messages',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(
                              color: Colors.black,
                              blurRadius: 5,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'INVITE & ADD FRIENDS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                          shadows: [
                            Shadow(
                              color: Colors.black,
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

// CHAT / TALK / PLAY
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _socialAction(
                            Icons.chat_bubble_rounded,
                            'TO CHAT',
                                () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ChatInboxScreen(),
                                ),
                              );
                            },
                          ),

                          const SizedBox(width: 22),

                          _socialAction(
                            Icons.call_rounded,
                            'TO TALK',
                                () => _comingSoon('Voice Chat'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        '& PLAY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(
                              color: Colors.black,
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

// INVITE BUTTON
                      GestureDetector(
                        onTap: () {
                          GameSound.buttonClick();
                          _shareGame();
                        },
                        child: Container(
                          width: 190,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFF20C75A),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: burntOrange,
                              width: 2.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.chat_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'INVITE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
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
    );
  }

  Widget _socialTopIcon({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.65),
          shape: BoxShape.circle,
          border: Border.all(
            color: burntOrange,
            width: 1.8,
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 22,
        ),
      ),
    );
  }
  Widget _socialTab(
      String title,
      IconData icon,
      VoidCallback onTap,
      ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.55),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: burntOrange,
              width: 1.8,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: 21,
              ),
              const SizedBox(height: 3),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _socialAction(
      IconData icon,
      String title,
      VoidCallback onTap,
      ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.55),
              shape: BoxShape.circle,
              border: Border.all(
                color: burntOrange,
                width: 1.8,
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
// CHAT TAB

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

// PROFILE TAB

  Widget _buildProfileTab() {
// Show the real Player Profile directly inside HomeScreen.
// The common HomeScreen bottom navigation remains visible.
    return const ProfileScreen(showBottomNav: false);
  }

// COMMON PAGE LAYOUT

  Widget _simplePage({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1205), Color(0xFF150A05), Color(0xFF0B0604)],
        ),
      ),
      child: CustomScrollView(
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
      ),
    );
  }

// COMMON MODE CARD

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
              color: color.withOpacity(0.40),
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
                Icons.arrow_forward_ios_rounded,
                color: Colors.white54,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

// HOW TO PLAY DIALOG

  void _showHowToPlay() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: panel,
          title: const Text(
            'HOW TO PLAY',
            style: TextStyle(
              color: neon,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Roll the dice, move around the board, buy properties, collect rent and build your business empire.',
            style: TextStyle(
              color: Colors.white70,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'GOT IT',
                style: TextStyle(
                  color: neon,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// SMALL HELPER WIDGETS
// -----------------------------------------------------------------------------

class _CrownBadge extends StatelessWidget {
  final String letter;
  const _CrownBadge({required this.letter});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.workspace_premium_rounded,
            color: glowingGold, size: 24),
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF1A0F08),
            border: Border.all(color: glowingGold, width: 2.5),
            boxShadow: [
              BoxShadow(color: glowingGold.withOpacity(0.4), blurRadius: 10),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            letter,
            style: const TextStyle(
              color: glowingGold,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 46,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.redAccent, width: 2),
          ),
          child: const Icon(Icons.play_arrow_rounded,
              color: Colors.redAccent, size: 24),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          decoration: BoxDecoration(
            color: glowingGold,
            borderRadius: BorderRadius.circular(5),
          ),
          child: const Text(
            'LIVE',
            style: TextStyle(
              color: darkBlack,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

// City skyline silhouette painted at the bottom of the background
class _SkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = neon.withOpacity(0.07);
    final heights = [
      0.10, 0.16, 0.12, 0.22, 0.14, 0.26, 0.18, 0.12, 0.24, 0.15,
      0.20, 0.13, 0.28, 0.17, 0.11, 0.23, 0.15, 0.19, 0.12, 0.21,
    ];
    final bw = size.width / heights.length;
    final baseY = size.height * 0.52;

    for (int i = 0; i < heights.length; i++) {
      final h = size.height * heights[i];
      canvas.drawRect(
        Rect.fromLTWH(i * bw + 1, baseY - h, bw - 2, h),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
class _WheelPointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(3, 5)
      ..quadraticBezierTo(size.width / 2, -2, size.width - 3, 5)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(path, Paint()..color = Colors.black87..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SpinWheelPainter extends CustomPainter {
  final List<Map<String, dynamic>> rewards;
  final int? selectedIndex;

  _SpinWheelPainter({
    required this.rewards,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final colors = [
      const Color(0xFFFF6A00),
      const Color(0xFF1E88E5),
      const Color(0xFFE53935),
      const Color(0xFF43A047),
      const Color(0xFFFFC107),
      const Color(0xFF8E24AA),
      const Color(0xFF00ACC1),
      const Color(0xFFF4511E),
      const Color(0xFF3949AB),
      const Color(0xFF7CB342),
    ];

    final sliceAngle = 2 * pi / rewards.length;

    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < rewards.length; i++) {
      paint.color = colors[i % colors.length];

      final startAngle = -pi / 2 + (i * sliceAngle);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sliceAngle,
        true,
        paint,
      );

// Slice border
      final borderPaint = Paint()
        ..color = Colors.white.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sliceAngle,
        true,
        borderPaint,
      );

// Reward text
      final reward = rewards[i];
      final amount = reward['amount'];
      final type = reward['type'];

      final label = type == 'coins'
          ? '$amount'
          : '💎$amount';

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black,
                blurRadius: 3,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();

      final textAngle = startAngle + sliceAngle / 2;

      final textRadius = radius * 0.68;

      final textPosition = Offset(
        center.dx + cos(textAngle) * textRadius,
        center.dy + sin(textAngle) * textRadius,
      );

      textPainter.paint(
        canvas,
        Offset(
          textPosition.dx - textPainter.width / 2,
          textPosition.dy - textPainter.height / 2,
        ),
      );
    }

// Outer ring
    final outerPaint = Paint()
      ..color = glowingGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    canvas.drawCircle(
      center,
      radius - 2,
      outerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SpinWheelPainter oldDelegate) {
    return oldDelegate.rewards != rewards ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}



class _GameLandingScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const _GameLandingScreen({
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF170B32),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/games_bg.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          Container(color: const Color(0xAA170B32)),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 118,
                  height: 118,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
                    ),
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: Colors.white70, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Color(0x778E2DE2), blurRadius: 24),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 68),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    title.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 30),
                  child: Text(
                    'Your game screen is ready for the next step.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Text(
                    'COMING SOON',
                    style: TextStyle(
                      color: Color(0xFFFFD166),
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
