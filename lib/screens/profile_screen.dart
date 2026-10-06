
import 'dart:io';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'auth_screen.dart';

class ProfileScreen extends StatefulWidget {
final bool showBottomNav;

const ProfileScreen({
super.key,
this.showBottomNav = true,
});

@override
State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
final User? user = FirebaseAuth.instance.currentUser;
final TextEditingController _nameController = TextEditingController();
final TextEditingController _aboutController = TextEditingController();

final ImagePicker _imagePicker = ImagePicker();

bool _isSaving = false;
bool _isUploadingPhoto = false;

String? _selectedAvatar;
String? _localImagePath;

String _aboutMe =
'Welcome to my Business King profile!\n'
'Ready to build, trade and become the King.';

String _playerId = 'Loading...';

static const Color blue = Color(0xFF078BFF);
static const Color cyan = Color(0xFF16D7FF);
static const Color gold = Color(0xFFFFC65C);
static const Color panel = Color(0xFF0B1B38);

static const List<String> _avatarOptions = [
'assets/avatars/avatar_1.png',
'assets/avatars/avatar_2.png',
'assets/avatars/avatar_3.png',
'assets/avatars/avatar_4.png',
'assets/avatars/avatar_5.png',
'assets/avatars/avatar_6.png',
];

@override
void initState() {
super.initState();
SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
_loadProfile();
}

@override
void dispose() {
SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
_nameController.dispose();
_aboutController.dispose();
super.dispose();
}

String get playerName {
return user?.displayName?.isNotEmpty == true
? user!.displayName!
    : 'Business King Player';
}

Future<void> _copyPlayerId() async {
if (!_playerId.startsWith('BK-')) {
_showMessage('Player ID is not available yet.');
return;
}

await Clipboard.setData(ClipboardData(text: _playerId));

if (!mounted) return;
_showMessage('Player ID copied successfully!');
}

Future<void> _pickGalleryImage() async {
if (user == null) return;

try {
setState(() => _isUploadingPhoto = true);

final XFile? pickedFile = await _imagePicker.pickImage(
source: ImageSource.gallery,
imageQuality: 80,
maxWidth: 800,
maxHeight: 800,
);

if (pickedFile == null) {
if (mounted) setState(() => _isUploadingPhoto = false);
return;
}

final directory = await getApplicationDocumentsDirectory();
final String extension = pickedFile.path.split('.').last;
final String fileName = 'profile_${user!.uid}.$extension';
final String savedPath = '${directory.path}/$fileName';
final File savedImage = await File(pickedFile.path).copy(savedPath);

if (!mounted) return;

setState(() {
_localImagePath = savedImage.path;
_selectedAvatar = null;
_isUploadingPhoto = false;
});

await FirebaseFirestore.instance
    .collection('players')
    .doc(user!.uid)
    .set({
'localPhotoName': fileName,
'updatedAt': FieldValue.serverTimestamp(),
}, SetOptions(merge: true));

if (!mounted) return;
_showMessage('Profile photo saved successfully!');
} catch (e) {
if (!mounted) return;
setState(() => _isUploadingPhoto = false);
_showMessage('Photo save failed: $e');
}
}

Future<void> _selectAvatar(String avatarPath) async {
if (user == null) return;

setState(() {
_selectedAvatar = avatarPath;
_localImagePath = null;
});

try {
await FirebaseFirestore.instance
    .collection('players')
    .doc(user!.uid)
    .set({
'avatarPath': avatarPath,
'localPhotoName': FieldValue.delete(),
'updatedAt': FieldValue.serverTimestamp(),
}, SetOptions(merge: true));

if (mounted) {
_showMessage('Avatar selected successfully!');
}
} catch (e) {
if (mounted) {
_showMessage('Avatar save failed: $e');
}
}
}

void _showAvatarPicker() {
showModalBottomSheet(
context: context,
backgroundColor: panel,
isScrollControlled: true,
shape: const RoundedRectangleBorder(
borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
),
builder: (sheetContext) {
return SafeArea(
child: Padding(
padding: const EdgeInsets.all(20),
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Container(
width: 45,
height: 5,
decoration: BoxDecoration(
color: Colors.white30,
borderRadius: BorderRadius.circular(10),
),
),
const SizedBox(height: 20),
const Text(
'CHOOSE YOUR AVATAR',
style: TextStyle(
color: Colors.white,
fontSize: 18,
fontWeight: FontWeight.w900,
),
),
const SizedBox(height: 20),
GridView.builder(
shrinkWrap: true,
physics: const NeverScrollableScrollPhysics(),
itemCount: _avatarOptions.length,
gridDelegate:
const SliverGridDelegateWithFixedCrossAxisCount(
crossAxisCount: 3,
mainAxisSpacing: 15,
crossAxisSpacing: 15,
),
itemBuilder: (context, index) {
final avatar = _avatarOptions[index];
return GestureDetector(
onTap: () {
Navigator.pop(sheetContext);
_selectAvatar(avatar);
},
child: Container(
decoration: BoxDecoration(
color: const Color(0xFF23436F),
shape: BoxShape.circle,
border: Border.all(color: gold, width: 2),
),
padding: const EdgeInsets.all(5),
child: Image.asset(
avatar,
fit: BoxFit.contain,
errorBuilder: (_, __, ___) => const Icon(
Icons.person,
color: Colors.white,
size: 45,
),
),
),
);
},
),
const SizedBox(height: 20),
SizedBox(
width: double.infinity,
child: ElevatedButton.icon(
onPressed: () {
Navigator.pop(sheetContext);
_pickGalleryImage();
},
icon: const Icon(Icons.photo_library),
label: const Text('CHOOSE FROM GALLERY'),
style: ElevatedButton.styleFrom(
backgroundColor: blue,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(vertical: 15),
),
),
),
const SizedBox(height: 10),
],
),
),
);
},
);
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
final localPhotoName = data['localPhotoName'] as String?;
String? localPath;

if (localPhotoName != null && localPhotoName.isNotEmpty) {
final directory = await getApplicationDocumentsDirectory();
final candidate = File('${directory.path}/$localPhotoName');
if (await candidate.exists()) {
localPath = candidate.path;
}
}

if (!mounted) return;

setState(() {
_aboutMe = data['about'] ?? _aboutMe;
_playerId = data['playerId'] ?? 'ID not available';
_selectedAvatar = data['avatarPath'];
_localImagePath = localPath;
});
} else {
setState(() => _playerId = 'ID not available');
}
} catch (e) {
debugPrint('Profile load error: $e');
if (mounted) {
setState(() => _playerId = 'Unable to load ID');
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
builder: (dialogContext) => AlertDialog(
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
onPressed: () => Navigator.pop(dialogContext, false),
child: const Text('CANCEL'),
),
TextButton(
onPressed: () => Navigator.pop(dialogContext, true),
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
MaterialPageRoute(builder: (_) => const AuthScreen()),
(route) => false,
);
}

@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: Colors.black,
body: SafeArea(
bottom: false,
child: LayoutBuilder(
builder: (context, constraints) {
final double width = constraints.maxWidth;
final double height = constraints.maxHeight;

// The artwork is 720 x 1600.  We use the available BODY height
// (the bottom navigation is outside the body) so the artwork and
// all profile controls stay above the navigation panel.
final double scale = math.min(
width / 720.0,
height / 1600.0,
);

final double artworkWidth = 720.0 * scale;
final double artworkHeight = 1600.0 * scale;
final double left = (width - artworkWidth) / 2;
final double top = (height - artworkHeight) / 2;

return Stack(
children: [
Positioned.fill(
child: Image.asset(
'assets/images/profile_bg.png',
fit: BoxFit.fill,
),
),
Positioned(
left: left,
top: top,
width: artworkWidth,
height: artworkHeight,
child: _buildFixedProfile(scale),
),
],
);
},
),
),
bottomNavigationBar:
widget.showBottomNav ? _buildProfileBottomNav() : null,
);
}

Widget _buildFixedProfile(double scale) {
return Stack(
clipBehavior: Clip.none,
children: [
// Profile photo box.
_positioned(
scale,
left: 0,
top: 455,
width: 155,
height: 200,
child: _buildAvatarBox(),
),

// Player name + edit icon.
_positioned(
scale,
left: 155,
top: 390,
width: 565,
height: 68,
child: _buildPlayerName(),
),

// Player ID + copy.
_positioned(
scale,
left: 155,
top: 465,
width: 430,
height: 105,
child: _buildPlayerId(),
),

// About Me.
_positioned(
scale,
left: 48,
top: 850,
width: 510,
height: 175,
child: _buildAboutOverlay(),
),

// Coins / Wins / Losses / Games.
_positioned(
scale,
left: 0,
top: 1030,
width: 720,
height: 185,
child: _buildStatsOverlay(),
),

// Friends / Followers.
_positioned(
scale,
left: 0,
top: 1218,
width: 720,
height: 225,
child: _buildSocialOverlay(),
),

// Edit Profile.
_positioned(
scale,
left: 50,
top: 1450,
width: 670,
height: 48,
child: _buildActionButton(
Icons.edit,
'EDIT PROFILE',
blue,
_editProfile,
),
),

// Account Settings.
_positioned(
scale,
left: 50,
top: 1503,
width: 670,
height: 48,
child: _buildActionButton(
Icons.settings,
'ACCOUNT SETTINGS',
const Color(0xFF263F68),
_openAccountSettings,
),
),

// Logout.
_positioned(
scale,
left: 50,
top: 1556,
width: 670,
height: 44,
child: _buildActionButton(
Icons.logout,
'LOGOUT',
const Color(0xFF7D2034),
_logout,
),
),

// Top currency / shop bar. This is inside the artwork area and never
// covers the bottom navigation panel.
Positioned(
left: 0,
right: 0,
top: 0,
child: _buildProfileTopBar(),
),
],
);
}

Stream<int> _coinsStream() {
final currentUser = FirebaseAuth.instance.currentUser;
if (currentUser == null) return Stream.value(0);

return FirebaseFirestore.instance
    .collection('players')
    .doc(currentUser.uid)
    .snapshots()
    .map((snapshot) {
final data = snapshot.data();
return (data?['coins'] as num?)?.toInt() ?? 0;
});
}

Stream<int> _diamondsStream() {
final currentUser = FirebaseAuth.instance.currentUser;
if (currentUser == null) return Stream.value(0);

return FirebaseFirestore.instance
    .collection('players')
    .doc(currentUser.uid)
    .snapshots()
    .map((snapshot) {
final data = snapshot.data();
return (data?['diamonds'] as num?)?.toInt() ?? 0;
});
}

Widget _buildProfileTopBar() {
return SafeArea(
bottom: false,
child: Padding(
padding: const EdgeInsets.fromLTRB(8, 7, 8, 5),
child: SizedBox(
height: 50,
child: Row(
children: [
GestureDetector(
onTap: _showAvatarPicker,
child: Container(
width: 42,
height: 42,
padding: const EdgeInsets.all(2),
decoration: BoxDecoration(
color: Colors.white.withOpacity(0.88),
borderRadius: BorderRadius.circular(12),
border: Border.all(color: blue, width: 2),
boxShadow: const [
BoxShadow(
color: Color(0x550078FF),
blurRadius: 8,
),
],
),
child: ClipRRect(
borderRadius: BorderRadius.circular(9),
child: _profileImage(),
),
),
),
const SizedBox(width: 5),
IconButton(
onPressed: () => _showMessage('Account settings coming next!'),
padding: EdgeInsets.zero,
constraints: const BoxConstraints(
minWidth: 38,
minHeight: 38,
),
icon: const Icon(
Icons.settings_rounded,
color: Color(0xFF173B70),
size: 25,
),
),
const Spacer(),
StreamBuilder<int>(
stream: _coinsStream(),
builder: (context, snapshot) {
return _buildTopCurrency(
Icons.monetization_on_rounded,
'${snapshot.data ?? 0}',
const Color(0xFFFFB52E),
);
},
),
const SizedBox(width: 5),
StreamBuilder<int>(
stream: _diamondsStream(),
builder: (context, snapshot) {
return _buildTopCurrency(
Icons.diamond_rounded,
'${snapshot.data ?? 0}',
const Color(0xFF20BFFF),
);
},
),
const SizedBox(width: 5),
GestureDetector(
onTap: () => _showMessage('Shop coming next!'),
child: Container(
width: 43,
height: 43,
decoration: BoxDecoration(
color: Colors.white.withOpacity(0.84),
borderRadius: BorderRadius.circular(12),
border: Border.all(
color: const Color(0xFF173B70).withOpacity(0.35),
),
),
child: const Icon(
Icons.shopping_cart_rounded,
color: Color(0xFF173B70),
size: 24,
),
),
),
],
),
),
),
);
}

Widget _buildTopCurrency(IconData icon, String value, Color color) {
return Container(
height: 40,
constraints: const BoxConstraints(minWidth: 67),
padding: const EdgeInsets.symmetric(horizontal: 7),
decoration: BoxDecoration(
color: Colors.white.withOpacity(0.82),
borderRadius: BorderRadius.circular(13),
border: Border.all(color: color.withOpacity(0.75), width: 1.3),
),
child: Row(
mainAxisSize: MainAxisSize.min,
children: [
Icon(icon, color: color, size: 19),
const SizedBox(width: 4),
Text(
value,
style: const TextStyle(
color: Color(0xFF173B70),
fontSize: 12,
fontWeight: FontWeight.w900,
),
),
],
),
);
}

Widget _buildProfileBottomNav() {
const icons = [
Icons.home_rounded,
Icons.sports_esports_rounded,
Icons.people_alt_rounded,
Icons.chat_bubble_rounded,
Icons.person_rounded,
];
const labels = ['HOME', 'GAMES', 'FRIENDS', 'CHAT', 'PROFILE'];

return Container(
height: 76,
decoration: const BoxDecoration(
color: Color(0xFF08224A),
border: Border(
top: BorderSide(
color: Color(0xFF16D7FF),
width: 1.2,
),
),
boxShadow: [
BoxShadow(
color: Color(0x6616D7FF),
blurRadius: 14,
),
],
),
child: SafeArea(
top: false,
child: Row(
children: List.generate(icons.length, (index) {
final bool active = index == 4;

return Expanded(
child: Material(
color: Colors.transparent,
child: InkWell(
onTap: () => _handleBottomNavigation(index),
child: Padding(
padding: const EdgeInsets.symmetric(vertical: 7),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(
icons[index],
color: active
? const Color(0xFFFFC65C)
    : const Color(0xFF8EDCFF),
size: active ? 28 : 25,
),
const SizedBox(height: 3),
Text(
labels[index],
style: TextStyle(
color: active
? const Color(0xFFFFC65C)
    : Colors.white,
fontSize: 10,
fontWeight: FontWeight.w900,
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
),
);
}

void _handleBottomNavigation(int index) {
if (index == 4) return;

// The profile screen is opened on top of HomeScreen. Returning to the
// previous route keeps the existing HomeScreen and its working navigation
// state intact.
Navigator.of(context).pop();
}

void _openAccountSettings() {
_showMessage('Account settings coming next!');
}

Widget _positioned(
double scale, {
required double left,
required double top,
required double width,
required double height,
required Widget child,
}) {
return Positioned(
left: left * scale,
top: top * scale,
width: width * scale,
height: height * scale,
child: child,
);
}

Widget _buildAvatarBox() {
return Center(
child: GestureDetector(
onTap: _showAvatarPicker,
child: Stack(
alignment: Alignment.bottomRight,
children: [
Container(
width: 140,
height: 185,
alignment: Alignment.center,
padding: const EdgeInsets.all(8),
child: ClipRRect(
borderRadius: BorderRadius.circular(18),
child: _profileImage(),
),
),
if (_isUploadingPhoto)
const Positioned.fill(
child: ColoredBox(
color: Color(0x66000000),
child: Center(
child: CircularProgressIndicator(),
),
),
),
Container(
margin: const EdgeInsets.only(right: 3, bottom: 5),
padding: const EdgeInsets.all(8),
decoration: const BoxDecoration(
color: Color(0xFF00D4FF),
shape: BoxShape.circle,
),
child: const Icon(
Icons.camera_alt,
size: 18,
color: Colors.black,
),
),
],
),
),
);
}

Widget _profileImage() {
if (_localImagePath != null) {
return Image.file(
File(_localImagePath!),
fit: BoxFit.cover,
width: double.infinity,
height: double.infinity,
);
}

if (_selectedAvatar != null && _selectedAvatar!.isNotEmpty) {
return Image.asset(
_selectedAvatar!,
fit: BoxFit.cover,
width: double.infinity,
height: double.infinity,
errorBuilder: (_, __, ___) => _defaultAvatar(),
);
}

if (user?.photoURL != null) {
return Image.network(
user!.photoURL!,
fit: BoxFit.cover,
width: double.infinity,
height: double.infinity,
errorBuilder: (_, __, ___) => _defaultAvatar(),
);
}

return _defaultAvatar();
}

Widget _defaultAvatar() {
return const ColoredBox(
color: Color(0xFF23436F),
child: Center(
child: Icon(
Icons.person,
size: 65,
color: Colors.white,
),
),
);
}

Widget _buildPlayerName() {
return Row(
mainAxisAlignment: MainAxisAlignment.center,
crossAxisAlignment: CrossAxisAlignment.center,
children: [
Flexible(
child: FittedBox(
fit: BoxFit.scaleDown,
child: Text(
playerName,
maxLines: 1,
style: const TextStyle(
color: Colors.white,
fontSize: 31,
fontWeight: FontWeight.w900,
shadows: [
Shadow(
color: Colors.black26,
blurRadius: 4,
offset: Offset(1, 2),
),
],
),
),
),
),
const SizedBox(width: 10),
GestureDetector(
onTap: _editProfile,
child: const Icon(
Icons.edit,
color: Colors.white,
size: 24,
),
),
],
);
}

Widget _buildPlayerId() {
return Center(
child: Container(
width: double.infinity,
height: 86,
alignment: Alignment.center,
padding: const EdgeInsets.symmetric(horizontal: 12),
child: Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Flexible(
child: FittedBox(
fit: BoxFit.scaleDown,
child: Text(
'PLAYER ID: $_playerId',
maxLines: 1,
style: const TextStyle(
color: cyan,
fontWeight: FontWeight.w900,
fontSize: 18,
),
),
),
),
const SizedBox(width: 10),
GestureDetector(
onTap: _copyPlayerId,
child: const Icon(
Icons.copy_rounded,
color: cyan,
size: 25,
),
),
],
),
),
);
}

Widget _buildAboutOverlay() {
return Center(
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
child: Text(
_aboutMe,
maxLines: 4,
overflow: TextOverflow.ellipsis,
textAlign: TextAlign.center,
style: const TextStyle(
color: Colors.white,
fontSize: 13,
height: 1.35,
fontWeight: FontWeight.w600,
),
),
),
);
}

Widget _buildStatsOverlay() {
return Row(
children: const [
Expanded(
child: _StatItem(
icon: Icons.monetization_on,
value: '0',
label: 'Coins',
color: gold,
),
),
Expanded(
child: _StatItem(
icon: Icons.emoji_events,
value: '0',
label: 'Wins',
color: gold,
),
),
Expanded(
child: _StatItem(
icon: Icons.close,
value: '0',
label: 'Losses',
color: Colors.redAccent,
),
),
Expanded(
child: _StatItem(
icon: Icons.sports_esports,
value: '0',
label: 'Games',
color: cyan,
),
),
],
);
}

Widget _buildSocialOverlay() {
return Row(
children: const [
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
);
}

Widget _buildActionButton(
IconData icon,
String title,
Color color,
VoidCallback onTap,
) {
return Material(
color: Colors.transparent,
child: InkWell(
onTap: onTap,
borderRadius: BorderRadius.circular(16),
child: Container(
alignment: Alignment.center,
decoration: BoxDecoration(
color: color.withOpacity(0.08),
borderRadius: BorderRadius.circular(16),
),
child: Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(icon, color: color, size: 24),
const SizedBox(width: 10),
FittedBox(
fit: BoxFit.scaleDown,
child: Text(
title,
style: const TextStyle(
color: Colors.white,
fontSize: 16,
fontWeight: FontWeight.w900,
letterSpacing: 0.8,
),
),
),
],
),
),
),
);
}

void _showMessage(String message) {
// Snackbars still work without changing the fixed profile layout.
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
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(icon, color: color, size: 26),
const SizedBox(height: 8),
Text(
value,
style: const TextStyle(
color: Colors.white,
fontSize: 20,
fontWeight: FontWeight.w900,
),
),
const SizedBox(height: 3),
Text(
label,
style: const TextStyle(
color: Colors.white,
fontSize: 11,
fontWeight: FontWeight.w700,
),
),
],
);
}
}
