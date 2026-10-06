

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'shop_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../main.dart';
import 'multiplayer_screen.dart';
import 'profile_screen.dart';
import 'player_search_screen.dart';
import 'friend_requests_screen.dart';
import 'friends_list_screen.dart';
import 'chat_inbox_screen.dart';
import 'ranked_match_screen.dart';

// BUSINESS KING - DARK ORANGE THEME

const Color bg = Color(0xFF100A06);
const Color panel = Color(0xFF21140D);
const Color neon = Color(0xFFFF6A00);
const Color cyan = Color(0xFFFFA726);
const Color gold = Color(0xFFFFD166);
const Color darkBlack = Color(0xFF080604);
const Color burntOrange = Color(0xFFE85D04);
const Color glowingGold = Color(0xFFFFC107);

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
with SingleTickerProviderStateMixin {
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

_wheelController = AnimationController(
vsync: this,
duration: const Duration(seconds: 4),
);

_loadSpinData();

_spinTimer = Timer.periodic(const Duration(seconds: 1), (_) {
if (!mounted) return;

setState(() {
if (_spinLeft.inSeconds > 0) {
_spinLeft -= const Duration(seconds: 1);
}
});
});
}

@override
void dispose() {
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
behavior: SnackBarBehavior.floating,
),
);
}
void _showSpinWheel() {
if (_spinLeft.inSeconds > 0) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text(
'Spin available in $_spinText',
),
backgroundColor: panel,
behavior: SnackBarBehavior.floating,
),
);
return;
}

setState(() {
_isSpinning = false;
_showSpinResult = false;
_selectedRewardIndex = null;
_wheelRotation = 0;
});

showDialog(
context: context,
barrierDismissible: false,
builder: (dialogContext) {
return StatefulBuilder(
builder: (context, setDialogState) {
return AlertDialog(
backgroundColor: panel,
title: const Center(
child: Text(
'DAILY SPIN',
style: TextStyle(
color: glowingGold,
fontWeight: FontWeight.w900,
letterSpacing: 1,
),
),
),
content: SizedBox(
width: 310,
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
const Text(
'Spin once every 24 hours!',
style: TextStyle(
color: Colors.white70,
fontSize: 13,
),
),
const SizedBox(height: 18),

// WHEEL
Stack(
alignment: Alignment.center,
children: [
Transform.rotate(
angle: _wheelRotation,
child: CustomPaint(
size: const Size(260, 260),
painter: _SpinWheelPainter(
rewards: _spinRewards,
selectedIndex: _selectedRewardIndex,
),
),
),

// CENTER
Container(
width: 48,
height: 48,
decoration: BoxDecoration(
shape: BoxShape.circle,
color: darkBlack,
border: Border.all(
color: glowingGold,
width: 3,
),
),
child: const Icon(
Icons.casino_rounded,
color: glowingGold,
size: 26,
),
),

// POINTER
Positioned(
top: -4,
child: Icon(
Icons.arrow_drop_down_rounded,
color: Colors.white,
size: 42,
shadows: const [
Shadow(
color: Colors.black,
blurRadius: 5,
),
],
),
),
],
),

const SizedBox(height: 20),

if (_showSpinResult &&
_selectedRewardIndex != null)
Text(
'YOU WON: ${_spinRewards[_selectedRewardIndex!]['amount']} '
'${_spinRewards[_selectedRewardIndex!]['type']}',
textAlign: TextAlign.center,
style: const TextStyle(
color: glowingGold,
fontSize: 18,
fontWeight: FontWeight.w900,
),
),

const SizedBox(height: 14),

SizedBox(
width: double.infinity,
child: ElevatedButton(
onPressed: _isSpinning
? null
    : _showSpinResult
? _claimSpinReward
    : () async {
setDialogState(() {
_isSpinning = true;
_showSpinResult = false;
});

final user = FirebaseAuth.instance.currentUser;

if (user == null) {
return;
}

final random =
DateTime.now().millisecondsSinceEpoch %
_spinRewards.length;

await FirebaseFirestore.instance
    .collection('players')
    .doc(user.uid)
    .update({
'lastSpinAt': FieldValue.serverTimestamp(),
'pendingSpinRewardIndex': random,
'pendingSpinClaimed': false,
});
setState(() {
_lastSpinAt = Timestamp.now();
_spinLeft = const Duration(hours: 24);
});
final startRotation = _wheelRotation;
final targetRotation = startRotation +
(8 * 2 * pi) +
(2 * pi / _spinRewards.length) * random;

_wheelAnimation = Tween<double>(
begin: startRotation,
end: targetRotation,
).animate(
CurvedAnimation(
parent: _wheelController,
curve: Curves.easeOutCubic,
),
);

_wheelController
..reset()
..duration = const Duration(seconds: 4);

_wheelAnimation!.addListener(() {
if (!mounted) return;

setState(() {
_wheelRotation = _wheelAnimation!.value;
});
});

setState(() {
_selectedRewardIndex = random;
});

_wheelController.forward();

await Future.delayed(
const Duration(seconds: 4),
);

if (!mounted) return;

setDialogState(() {
_isSpinning = false;
_showSpinResult = true;
});
},
style: ElevatedButton.styleFrom(
backgroundColor: neon,
foregroundColor: Colors.white,
disabledBackgroundColor:
Colors.grey.shade800,
padding: const EdgeInsets.symmetric(
vertical: 13,
),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(14),
),
),
child: Text(
_isSpinning
? 'SPINNING...'
    : _showSpinResult
? 'CLAIM REWARD'
    : 'SPIN',
style: const TextStyle(
fontWeight: FontWeight.w900,
fontSize: 16,
),
),
),
),

if (_showSpinResult)
TextButton(
onPressed: () {
Navigator.pop(dialogContext);
},
child: const Text(
'CLOSE',
style: TextStyle(
color: Colors.white70,
fontWeight: FontWeight.w800,
),
),
),
],
),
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
body: SafeArea(
bottom: false,
child: IndexedStack(
index: selectedTab,
children: pages,
),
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

  final labels = [
    'HOME',
    'GAMES',
    'FRIENDS',
    'SHOP',
    'PROFILE',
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
onTap: () => setState(() => selectedTab = index),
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
final w = constraints.maxWidth;

return Stack(
children: [
Positioned.fill(child: _buildHomeBackground()),
Padding(
padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
child: Column(
children: [
_buildGameTopBar(),
Expanded(
child: const SizedBox.expand(),
),
_buildModeRowOne(w),
const SizedBox(height: 8),
_buildModeRowTwo(w),
const SizedBox(height: 8),
_buildHomeBottomBanner(),
const SizedBox(height: 4),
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
onTap: _openProfile,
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
child: const Icon(
Icons.person_rounded,
color: Colors.white,
size: 26,
),
),
),
const SizedBox(width: 2),
IconButton(
padding: EdgeInsets.zero,
constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
onPressed: () => _comingSoon('Settings'),
icon: const Icon(
Icons.settings_rounded,
color: Colors.white70,
size: 24,
),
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
onTap: () => _comingSoon('Shop'),
),
const SizedBox(width: 4),
_topIconButton(
icon: Icons.casino_rounded,
color: glowingGold,
onTap: _showSpinWheel,
),
const SizedBox(width: 4),
_topIconButton(
icon: Icons.question_mark_rounded,
color: Colors.white,
onTap: _showHowToPlay,
),
],
),
);
}

Widget _topIconButton({
required IconData icon,
required Color color,
required VoidCallback onTap,
}) {
return GestureDetector(
onTap: onTap,
child: Container(
width: 38,
height: 38,
decoration: BoxDecoration(
color: darkBlack,
borderRadius: BorderRadius.circular(10),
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

// GAME MODE BUTTONS: all five buttons use exactly the same size.

Widget _buildModeRowOne(double w) {
return Row(
children: [
Expanded(
child: _gameModeCard(
label: 'ONLINE',
icon: const Icon(
Icons.public_rounded,
color: Color(0xFF4CAF50),
size: 38,
),
onTap: _openMultiplayer,
),
),
const SizedBox(width: 8),
Expanded(
child: _gameModeCard(
label: 'MULTIPLAYER',
icon: const Icon(
Icons.groups_rounded,
color: Color(0xFF90A4AE),
size: 38,
),
onTap: _openMultiplayer,
),
),
const SizedBox(width: 8),
Expanded(
child: _gameModeCard(
label: 'FRIENDS',
icon: const Icon(
Icons.favorite_rounded,
color: Colors.redAccent,
size: 38,
),
onTap: () => setState(() => selectedTab = 2),
),
),
],
);
}

Widget _buildModeRowTwo(double w) {
return Row(
children: [
Expanded(
child: _gameModeCard(
label: 'COMPUTER',
icon: const Icon(
Icons.desktop_windows_rounded,
color: glowingGold,
size: 38,
),
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (context) => const RankedMatchScreen(),
),
);
},
),
),
const SizedBox(width: 8),
Expanded(
child: _gameModeCard(
label: 'PASS N PLAY',
icon: const Icon(
Icons.people_alt_rounded,
color: glowingGold,
size: 38,
),
onTap: _openOffline,
),
),
],
);
}

Widget _gameModeCard({
required String label,
required Widget icon,
required VoidCallback onTap,
}) {
return GestureDetector(
onTap: onTap,
child: SizedBox(
height: 86,
child: Container(
decoration: BoxDecoration(
borderRadius: BorderRadius.circular(14),
border: Border.all(color: burntOrange, width: 2.2),
boxShadow: [
BoxShadow(color: neon.withOpacity(0.30), blurRadius: 10),
],
),
child: ClipRRect(
borderRadius: BorderRadius.circular(11),
child: Column(
children: [
Expanded(
child: Container(
width: double.infinity,
color: const Color(0xFF1A0F08),
alignment: Alignment.center,
child: icon,
),
),
Container(
width: double.infinity,
height: 29,
decoration: const BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [
Color(0xFFFF9A2E),
Color(0xFFE85D04),
],
),
),
alignment: Alignment.center,
child: FittedBox(
fit: BoxFit.scaleDown,
child: Text(
label,
style: const TextStyle(
color: Colors.white,
fontWeight: FontWeight.w900,
fontSize: 14,
shadows: [
Shadow(color: Colors.black, blurRadius: 3),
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

// Bottom banner kept; all other old Home-screen side/coming-soon widgets removed.

Widget _buildHomeBottomBanner() {
return GestureDetector(
onTap: () => _comingSoon('Season Reward'),
child: Container(
height: 54,
width: double.infinity,
decoration: BoxDecoration(
borderRadius: BorderRadius.circular(14),
gradient: const LinearGradient(
colors: [Color(0xFFFFC107), Color(0xFFFF6A00)],
),
boxShadow: [
BoxShadow(color: neon.withOpacity(0.35), blurRadius: 12),
],
),
child: Row(
children: [
Container(
width: 62,
margin: const EdgeInsets.all(3),
decoration: BoxDecoration(
color: const Color(0xFF1A0F08),
borderRadius: BorderRadius.circular(11),
border: Border.all(color: glowingGold, width: 1.8),
),
child: const Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Text(
'SEASON',
style: TextStyle(
color: Colors.white,
fontSize: 9,
fontWeight: FontWeight.w900,
),
),
Text(
'27',
style: TextStyle(
color: glowingGold,
fontSize: 24,
fontWeight: FontWeight.w900,
height: 1.0,
),
),
],
),
),
const Expanded(
child: Center(
child: Text(
'CLAIM',
style: TextStyle(
color: Color(0xFF3A1500),
fontSize: 25,
fontWeight: FontWeight.w900,
letterSpacing: 1,
),
),
),
),
const Icon(
Icons.keyboard_double_arrow_right_rounded,
color: Color(0xFF3A1500),
size: 30,
),
const SizedBox(width: 8),
],
),
),
);
}

// ---------------------------------------------------------------------------
// GAMES TAB
// ---------------------------------------------------------------------------

Widget _buildGames() {
return LayoutBuilder(
builder: (context, constraints) {
final w = constraints.maxWidth;
final h = constraints.maxHeight;

return Stack(
fit: StackFit.expand,
children: [
// FULL SCREEN BACKGROUND
Image.asset(
'assets/images/games_bg.png',
fit: BoxFit.cover,
),
// GAME TOP BAR
Positioned(
top: 8,
left: 8,
right: 8,
child: _buildGameTopBar(),
),
// RANKED MATCH
Positioned(
left: w * 0.40,
top: h * 0.385,
width: w * 0.57,
height: h * 0.095,
child: Material(
color: Colors.transparent,
child: InkWell(
borderRadius: BorderRadius.circular(18),
splashColor: Colors.white.withOpacity(0.30),
highlightColor: Colors.white.withOpacity(0.12),
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => const RankedMatchScreen(),
),
);
},
child: const SizedBox.expand(),
),
),
),

// MULTIPLAYER
Positioned(
left: w * 0.40,
top: h * 0.478,
width: w * 0.57,
height: h * 0.095,
child: Material(
color: Colors.transparent,
child: InkWell(
borderRadius: BorderRadius.circular(18),
splashColor: Colors.white.withOpacity(0.30),
highlightColor: Colors.white.withOpacity(0.12),
onTap: _openMultiplayer,
child: const SizedBox.expand(),
),
),
),

// PASS AND PLAY
Positioned(
left: w * 0.40,
top: h * 0.569,
width: w * 0.57,
height: h * 0.095,
child: Material(
color: Colors.transparent,
child: InkWell(
borderRadius: BorderRadius.circular(18),
splashColor: Colors.white.withOpacity(0.30),
highlightColor: Colors.white.withOpacity(0.12),
onTap: _openOffline,
child: const SizedBox.expand(),
),
),
),

// PLAY WITH AI
Positioned(
left: w * 0.40,
top: h * 0.667,
width: w * 0.57,
height: h * 0.095,
child: Material(
color: Colors.transparent,
child: InkWell(
borderRadius: BorderRadius.circular(18),
splashColor: Colors.white.withOpacity(0.30),
highlightColor: Colors.white.withOpacity(0.12),
onTap: () => _comingSoon('AI Battle'),
child: const SizedBox.expand(),
),
),
),
],
);
},
);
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
padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
child: Row(
children: [
// BUSINESS KING LOGO
Expanded(
child: SizedBox(
height: 58,
child: Image.asset(
kLogoAsset,
fit: BoxFit.contain,
alignment: Alignment.centerLeft,
errorBuilder: (_, __, ___) {
return const Text(
'BUSINESS\nKING',
style: TextStyle(
color: Colors.white,
fontSize: 21,
fontWeight: FontWeight.w900,
height: 0.9,
),
);
},
),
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

// ADD FRIEND
_socialTopIcon(
icon: Icons.person_add_alt_1_rounded,
onTap: () {
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => const PlayerSearchScreen(),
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
() => _comingSoon('Last Played'),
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
onTap: () => _comingSoon('Invite Friends'),
child: Container(
width: 190,
height: 56,
decoration: BoxDecoration(
color: const Color(0xFF20C75A),
borderRadius: BorderRadius.circular(14),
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
color: Colors.white.withOpacity(0.45),
width: 1.2,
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
color: Colors.white.withOpacity(0.25),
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
color: Colors.white.withOpacity(0.5),
width: 1.5,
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

