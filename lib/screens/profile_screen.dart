
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_screen.dart';
import 'home_screen.dart';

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
static const Color blue = Color(0xFF078BFF);
static const Color cyan = Color(0xFF16D7FF);
static const Color gold = Color(0xFFFFC65C);
static const Color navy = Color(0xFF071B3A);
static const Color navy2 = Color(0xFF0C2C5D);
static const Color panel = Color(0xFF0B1B38);

static const List<String> _avatarOptions = [
'assets/avatars/avatar_1.png',
'assets/avatars/avatar_2.png',
'assets/avatars/avatar_3.png',
'assets/avatars/avatar_4.png',
'assets/avatars/avatar_5.png',
'assets/avatars/avatar_6.png',
];

final User? user = FirebaseAuth.instance.currentUser;
final ImagePicker _imagePicker = ImagePicker();

final TextEditingController _nameController =
TextEditingController();

final TextEditingController _aboutController =
TextEditingController();

String _playerId = 'Loading...';
String _aboutMe =
'Ready to build, trade and become the King!';

String? _selectedAvatar;
String? _localImagePath;

String? _pendingAvatar;
String? _pendingGalleryPath;

bool _savingImage = false;
bool _savingProfile = false;
bool _soundEnabled = true;

DocumentReference<Map<String, dynamic>>? get _playerRef {
final uid = user?.uid;

if (uid == null) return null;

return FirebaseFirestore.instance
    .collection('players')
    .doc(uid);
}

String get playerName {
final name = user?.displayName?.trim() ?? '';

return name.isEmpty
? 'Business King Player'
    : name;
}

@override
void initState() {
super.initState();

_loadProfile();
_loadSoundPreference();
}

@override
void dispose() {
_nameController.dispose();
_aboutController.dispose();

super.dispose();
}

// ============================================================
// PROFILE LOAD
// ============================================================

Future<void> _loadProfile() async {
final ref = _playerRef;

if (ref == null) return;

try {
final doc = await ref.get();

if (!mounted) return;

final data =
doc.data() ?? <String, dynamic>{};

String? localPath;

final localPhotoName =
data['localPhotoName']?.toString();

if (localPhotoName != null &&
localPhotoName.isNotEmpty) {
final directory =
await getApplicationDocumentsDirectory();

final candidate =
File('${directory.path}/$localPhotoName');

if (await candidate.exists()) {
localPath = candidate.path;
}
}

setState(() {
_aboutMe =
(data['about']
    ?.toString()
    .trim()
    .isNotEmpty ??
false)
? data['about'].toString()
    : _aboutMe;

_playerId =
data['playerId']?.toString() ??
'ID not available';

_selectedAvatar =
data['avatarPath']?.toString();

_localImagePath = localPath;
});
} catch (e) {
debugPrint(
'Profile load error: $e',
);

if (mounted) {
setState(() {
_playerId = 'Unable to load ID';
});
}
}
}

// ============================================================
// PLAYER ID
// ============================================================

Future<void> _copyPlayerId() async {
if (!_playerId.startsWith('BK-')) {
_showMessage(
'Player ID is not available yet.',
);
return;
}

await Clipboard.setData(
ClipboardData(text: _playerId),
);

if (mounted) {
_showMessage(
'Player ID copied!',
);
}
}

// ============================================================
// PROFILE IMAGE
// ============================================================

Future<void> _pickGalleryImage() async {
final picked =
await _imagePicker.pickImage(
source: ImageSource.gallery,
imageQuality: 85,
maxWidth: 1000,
maxHeight: 1000,
);

if (picked == null || !mounted) return;

setState(() {
_pendingGalleryPath = picked.path;
_pendingAvatar = null;
});
}

void _selectPendingAvatar(String path) {
setState(() {
_pendingAvatar = path;
_pendingGalleryPath = null;
});
}

Future<void> _saveSelectedImage(
BuildContext sheetContext,
) async {
final ref = _playerRef;

if (ref == null) return;

if (_pendingAvatar == null &&
_pendingGalleryPath == null) {
_showMessage(
'First choose a profile image.',
);
return;
}

setState(() {
_savingImage = true;
});

try {
final directory =
await getApplicationDocumentsDirectory();

if (_pendingGalleryPath != null) {
final source =
File(_pendingGalleryPath!);

final extension =
_pendingGalleryPath!
    .split('.')
    .last
    .toLowerCase();

final fileName =
'profile_${user!.uid}_${DateTime.now().millisecondsSinceEpoch}.$extension';

final saved =
await source.copy(
'${directory.path}/$fileName',
);

await ref.set(
{
'localPhotoName': fileName,
'avatarPath':
FieldValue.delete(),
'updatedAt':
FieldValue.serverTimestamp(),
},
SetOptions(merge: true),
);

if (!mounted) return;

setState(() {
_localImagePath = saved.path;
_selectedAvatar = null;
_pendingGalleryPath = null;
_pendingAvatar = null;
});
} else {
final avatar =
_pendingAvatar!;

await ref.set(
{
'avatarPath': avatar,
'localPhotoName':
FieldValue.delete(),
'updatedAt':
FieldValue.serverTimestamp(),
},
SetOptions(merge: true),
);

if (!mounted) return;

setState(() {
_selectedAvatar = avatar;
_localImagePath = null;
_pendingGalleryPath = null;
_pendingAvatar = null;
});
}

if (sheetContext.mounted) {
Navigator.of(sheetContext).pop();
}

_showMessage(
'Profile image saved permanently.',
);
} catch (e) {
if (mounted) {
_showMessage(
'Could not save image: $e',
);
}
} finally {
if (mounted) {
setState(() {
_savingImage = false;
});
}
}
}

void _showAvatarPicker() {
_pendingAvatar = null;
_pendingGalleryPath = null;

showModalBottomSheet(
context: context,
backgroundColor:
Colors.transparent,
isScrollControlled: true,
builder: (sheetContext) {
return StatefulBuilder(
builder:
(context, setSheetState) {
final hasPending =
_pendingAvatar != null ||
_pendingGalleryPath != null;

Widget preview() {
if (_pendingGalleryPath !=
null) {
return Image.file(
File(
_pendingGalleryPath!,
),
fit: BoxFit.cover,
);
}

if (_pendingAvatar != null) {
return Image.asset(
_pendingAvatar!,
fit: BoxFit.cover,
);
}

return _profileImage();
}

return SafeArea(
child: Container(
constraints:
const BoxConstraints(
maxHeight: 620,
),
decoration:
const BoxDecoration(
color: panel,
borderRadius:
BorderRadius.vertical(
top: Radius.circular(28),
),
),
child:
SingleChildScrollView(
padding:
const EdgeInsets.fromLTRB(
18,
12,
18,
18,
),
child: Column(
children: [
Container(
width: 48,
height: 5,
decoration:
BoxDecoration(
color: Colors.white30,
borderRadius:
BorderRadius.circular(
20,
),
),
),
const SizedBox(
height: 12,
),
const Text(
'PROFILE IMAGE',
style: TextStyle(
color: Colors.white,
fontSize: 20,
fontWeight:
FontWeight.w900,
),
),
const SizedBox(
height: 12,
),
Container(
width: 86,
height: 86,
padding:
const EdgeInsets.all(
3,
),
decoration:
BoxDecoration(
shape: BoxShape.circle,
gradient:
const LinearGradient(
colors: [
blue,
cyan,
],
),
boxShadow: const [
BoxShadow(
color:
Color(0x6616D7FF),
blurRadius: 18,
),
],
),
child: ClipOval(
child: preview(),
),
),
const SizedBox(
height: 14,
),
const Align(
alignment:
Alignment.centerLeft,
child: Text(
'Choose an avatar',
style: TextStyle(
color: Colors.white,
fontWeight:
FontWeight.w800,
),
),
),
const SizedBox(
height: 9,
),
GridView.builder(
shrinkWrap: true,
physics:
const NeverScrollableScrollPhysics(),
itemCount:
_avatarOptions.length,
gridDelegate:
const SliverGridDelegateWithFixedCrossAxisCount(
crossAxisCount: 6,
mainAxisSpacing: 8,
crossAxisSpacing: 8,
),
itemBuilder:
(_, index) {
final path =
_avatarOptions[
index];

final selected =
_pendingAvatar ==
path;

return GestureDetector(
onTap: () {
_selectPendingAvatar(
path,
);

setSheetState(
() {},
);
},
child: Container(
padding:
const EdgeInsets
    .all(
2,
),
decoration:
BoxDecoration(
shape:
BoxShape.circle,
border:
Border.all(
color: selected
? cyan
    : Colors
    .white24,
width: selected
? 3
    : 1,
),
),
child: ClipOval(
child:
Image.asset(
path,
fit: BoxFit.cover,
),
),
),
);
},
),
const SizedBox(
height: 12,
),
SizedBox(
width: double.infinity,
height: 44,
child:
OutlinedButton.icon(
onPressed: () async {
await _pickGalleryImage();

setSheetState(
() {},
);
},
icon: const Icon(
Icons
    .photo_library_rounded,
),
label: const Text(
'CHOOSE FROM GALLERY',
),
style:
OutlinedButton.styleFrom(
foregroundColor:
cyan,
side:
const BorderSide(
color: cyan,
),
shape:
RoundedRectangleBorder(
borderRadius:
BorderRadius
    .circular(
14,
),
),
),
),
),
const SizedBox(
height: 9,
),
SizedBox(
width: double.infinity,
height: 46,
child:
ElevatedButton.icon(
onPressed:
hasPending &&
!_savingImage
? () =>
_saveSelectedImage(
sheetContext,
)
    : null,
icon: _savingImage
? const SizedBox(
width: 18,
height: 18,
child:
CircularProgressIndicator(
strokeWidth: 2,
),
)
    : const Icon(
Icons
    .save_rounded,
),
label: Text(
_savingImage
? 'SAVING...'
    : 'SAVE PROFILE IMAGE',
),
style:
ElevatedButton
    .styleFrom(
backgroundColor:
blue,
foregroundColor:
Colors.white,
disabledBackgroundColor:
Colors.white12,
disabledForegroundColor:
Colors.white38,
shape:
RoundedRectangleBorder(
borderRadius:
BorderRadius
    .circular(
14,
),
),
),
),
),
],
),
),
),
);
},
);
},
).whenComplete(() {
_pendingAvatar = null;
_pendingGalleryPath = null;
});
}

Widget _profileImage() {
if (_localImagePath != null) {
return Image.file(
File(_localImagePath!),
fit: BoxFit.cover,
width: double.infinity,
height: double.infinity,
errorBuilder:
(_, __, ___) =>
_defaultAvatar(),
);
}

if (_selectedAvatar != null &&
_selectedAvatar!.isNotEmpty) {
return Image.asset(
_selectedAvatar!,
fit: BoxFit.cover,
width: double.infinity,
height: double.infinity,
errorBuilder:
(_, __, ___) =>
_defaultAvatar(),
);
}

if (user?.photoURL != null) {
return Image.network(
user!.photoURL!,
fit: BoxFit.cover,
width: double.infinity,
height: double.infinity,
errorBuilder:
(_, __, ___) =>
_defaultAvatar(),
);
}

return _defaultAvatar();
}

Widget _defaultAvatar() {
return const ColoredBox(
color: Color(0xFF23436F),
child: Center(
child: Icon(
Icons.person_rounded,
color: Colors.white,
size: 60,
),
),
);
}

// ============================================================
// EDIT PROFILE
// ============================================================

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
style: TextStyle(
color: Colors.white,
fontWeight:
FontWeight.w900,
),
),
content:
SingleChildScrollView(
child: Column(
mainAxisSize:
MainAxisSize.min,
children: [
TextField(
controller:
_nameController,
maxLength: 20,
style:
const TextStyle(
color: Colors.white,
),
decoration:
const InputDecoration(
labelText:
'Player Name',
labelStyle:
TextStyle(
color: cyan,
),
),
),
const SizedBox(
height: 8,
),
TextField(
controller:
_aboutController,
maxLines: 3,
maxLength: 150,
style:
const TextStyle(
color: Colors.white,
),
decoration:
const InputDecoration(
labelText:
'About Me',
labelStyle:
TextStyle(
color: cyan,
),
),
),
],
),
),
actions: [
TextButton(
onPressed: () =>
Navigator.pop(
dialogContext,
),
child:
const Text('CANCEL'),
),
ElevatedButton(
onPressed:
_savingProfile
? null
    : () =>
_saveProfile(
dialogContext,
),
child: Text(
_savingProfile
? 'SAVING...'
    : 'SAVE',
),
),
],
);
},
);
}

Future<void> _saveProfile(
BuildContext dialogContext,
) async {
final name =
_nameController.text.trim();

final about =
_aboutController.text.trim();

if (name.isEmpty ||
user == null) {
return;
}

setState(() {
_savingProfile = true;
});

try {
await user!.updateDisplayName(
name,
);

await _playerRef!.set(
{
'uid': user!.uid,
'playerName': name,
'about': about,
'email': user!.email,
'updatedAt':
FieldValue.serverTimestamp(),
},
SetOptions(merge: true),
);

await user!.reload();

if (!mounted) return;

setState(() {
_aboutMe = about;
_savingProfile = false;
});

if (dialogContext.mounted) {
Navigator.pop(dialogContext);
}

_showMessage(
'Profile updated successfully!',
);
} catch (e) {
if (mounted) {
setState(() {
_savingProfile = false;
});

_showMessage(
'Could not update profile: $e',
);
}
}
}

// ============================================================
// STREAMS
// ============================================================

Stream<DocumentSnapshot<
Map<String, dynamic>>> _playerStream() {
final ref = _playerRef;

if (ref == null) {
return const Stream.empty();
}

return ref.snapshots();
}

Stream<int> _friendsCountStream() {
final uid = user?.uid;

if (uid == null) {
return Stream.value(0);
}

return FirebaseFirestore.instance
    .collection('players')
    .doc(uid)
    .collection('friends')
    .snapshots()
    .map(
(snapshot) =>
snapshot.docs.length,
);
}

int _number(dynamic value) {
return value is num
? value.toInt()
    : 0;
}

Map<String, int> _stats(
Map<String, dynamic> data,
) {
final wins = _number(
data['wins'] ??
data['totalWins'],
);

final losses = _number(
data['losses'] ??
data['totalLosses'],
);

final storedGames = _number(
data['gamesPlayed'] ??
data['games'] ??
data['totalGames'],
);

final games =
storedGames > wins + losses
? storedGames
    : wins + losses;

return {
'wins': wins,
'losses': losses,
'games': games,
};
}

void _showStatDetails(
String title,
int value,
String description,
) {
showDialog(
context: context,
builder: (dialogContext) =>
AlertDialog(
backgroundColor: panel,
title: Text(
title,
style: const TextStyle(
color: Colors.white,
fontWeight:
FontWeight.w900,
),
),
content: Text(
'$value\n\n$description',
style:
const TextStyle(
color: Colors.white70,
height: 1.5,
fontSize: 15,
),
),
actions: [
TextButton(
onPressed: () =>
Navigator.pop(
dialogContext,
),
child:
const Text('CLOSE'),
),
],
),
);
}

// ============================================================
// STAT CARD
// ============================================================

Widget _statCard({
required IconData icon,
required String label,
required int value,
required Color color,
required VoidCallback onTap,
}) {
return Material(
color:
Colors.white.withOpacity(.94),
borderRadius:
BorderRadius.circular(17),
child: InkWell(
onTap: onTap,
borderRadius:
BorderRadius.circular(17),
child: Container(
padding:
const EdgeInsets.symmetric(
horizontal: 5,
vertical: 5,
),
decoration:
BoxDecoration(
borderRadius:
BorderRadius.circular(17),
border: Border.all(
color:
color.withOpacity(.28),
width: 1.2,
),
),
child: Column(
mainAxisAlignment:
MainAxisAlignment.center,
children: [
Icon(
icon,
color: color,
size: 20,
),
const SizedBox(
height: 1,
),
FittedBox(
fit:
BoxFit.scaleDown,
child: Text(
'$value',
style:
const TextStyle(
color:
Color(0xFF102C5C),
fontSize: 18,
fontWeight:
FontWeight.w900,
),
),
),
Text(
label,
maxLines: 1,
overflow:
TextOverflow.ellipsis,
style:
const TextStyle(
color:
Color(0xFF24477D),
fontSize: 8,
fontWeight:
FontWeight.w900,
),
),
],
),
),
),
);
}

// ============================================================
// SECTION CARD
// ============================================================

Widget _sectionCard({
required Widget child,
EdgeInsets padding =
const EdgeInsets.all(12),
}) {
return Container(
width: double.infinity,
padding: padding,
decoration:
BoxDecoration(
color:
Colors.white.withOpacity(.93),
borderRadius:
BorderRadius.circular(20),
border: Border.all(
color:
Colors.white.withOpacity(.9),
),
boxShadow: const [
BoxShadow(
color:
Color(0x44000000),
blurRadius: 12,
offset: Offset(0, 5),
),
],
),
child: child,
);
}

// ============================================================
// CURRENCY PILL
// ============================================================

Widget _currencyPill({
required IconData icon,
required String value,
required Color color,
}) {
return Container(
constraints:
const BoxConstraints(
minWidth: 58,
),
padding:
const EdgeInsets.symmetric(
horizontal: 8,
vertical: 6,
),
decoration:
BoxDecoration(
color:
Colors.white.withOpacity(.92),
borderRadius:
BorderRadius.circular(13),
border: Border.all(
color:
color.withOpacity(.55),
),
),
child: Row(
mainAxisSize:
MainAxisSize.min,
children: [
Icon(
icon,
color: color,
size: 17,
),
const SizedBox(
width: 4,
),
ConstrainedBox(
constraints:
const BoxConstraints(
maxWidth: 62,
),
child: FittedBox(
fit:
BoxFit.scaleDown,
child: Text(
value,
style:
const TextStyle(
color:
Color(0xFF173B70),
fontWeight:
FontWeight.w900,
fontSize: 12,
),
),
),
),
],
),
);
}

// ============================================================
// MAIN ACTION BUTTON
// ALL THREE BUTTONS SAME SIZE
// ============================================================

Widget _actionButton({
required IconData icon,
required String title,
required VoidCallback onTap,
Color color = blue,
}) {
return SizedBox(
width: double.infinity,

// BIGGER EQUALLY SIZED BUTTON
height: 61,

child:
ElevatedButton.icon(
onPressed: onTap,

icon: Icon(
icon,
size: 25,
),

label: Text(
title,
style:
const TextStyle(
fontWeight:
FontWeight.w900,
fontSize: 15,
),
),

style:
ElevatedButton.styleFrom(
backgroundColor:
color,
foregroundColor:
Colors.white,
elevation: 4,

minimumSize:
Size.zero,

tapTargetSize:
MaterialTapTargetSize
    .shrinkWrap,

padding:
EdgeInsets.zero,

shape:
RoundedRectangleBorder(
borderRadius:
BorderRadius.circular(
14,
),
),
),
),
);
}

// ============================================================
// HEADER BUTTON
// ============================================================

Widget _headerButton(
IconData icon,
VoidCallback onTap,
) {
return Material(
color:
Colors.white.withOpacity(.94),
borderRadius:
BorderRadius.circular(14),
child: InkWell(
onTap: onTap,
borderRadius:
BorderRadius.circular(14),
child: const SizedBox(
width: 48,
height: 48,
child: Icon(
Icons.arrow_back_rounded,
color:
Color(0xFF173B70),
size: 28,
),
),
),
);
}

Future<void> _goBack() async {
if (!mounted) return;

Navigator.of(context)
    .pushAndRemoveUntil(
MaterialPageRoute(
builder: (_) =>
const HomeScreen(),
),
(route) => false,
);
}

// ============================================================
// BOTTOM NAVIGATION
// BIGGER + EQUAL TABS + TRANSPARENT
// ============================================================

Widget _buildBottomNav() {
const icons = [
Icons.home_rounded,
Icons.sports_esports_rounded,
Icons.people_alt_rounded,
Icons.shopping_cart_rounded,
Icons.person_rounded,
];

const labels = [
'HOME',
'GAMES',
'FRIENDS',
'SHOP',
'PROFILE',
];

return SizedBox(
height: 72,
child: DecoratedBox(
decoration:
BoxDecoration(
// TRANSPARENT PANEL
color:
Colors.black.withOpacity(
0.10,
),

border:
const Border(
top:
BorderSide(
color: cyan,
width: 1.0,
),
),
),
child: SafeArea(
top: false,
child: Row(
children:
List.generate(
5,
(index) {
final active =
index == 4;

return Expanded(
child: InkWell(
onTap: () {
if (!active &&
Navigator.of(
context,
).canPop()) {
Navigator.of(
context,
).pop();
}
},
child: SizedBox(
height:
double.infinity,
child: Column(
mainAxisAlignment:
MainAxisAlignment
    .center,
children: [
Icon(
icons[index],
color: active
? gold
    : const Color(
0xFF9CDEFF,
),

// ALL ICONS SAME SIZE
size: 25,
),

const SizedBox(
height: 2,
),

Text(
labels[index],
style:
TextStyle(
color: active
? gold
    : Colors.white,

// ALL TEXT SAME SIZE
fontSize: 10,

fontWeight:
FontWeight
    .w900,
),
),
],
),
),
),
);
},
),
),
),
),
);
}

// ============================================================
// SETTINGS
// ============================================================

Future<void>
_loadSoundPreference() async {
final prefs =
await SharedPreferences
    .getInstance();

if (mounted) {
setState(() {
_soundEnabled =
prefs.getBool(
'business_king_sound_enabled',
) ??
true;
});
}
}

Future<void> _setSound(
bool value,
) async {
final prefs =
await SharedPreferences
    .getInstance();

await prefs.setBool(
'business_king_sound_enabled',
value,
);

if (mounted) {
setState(() {
_soundEnabled = value;
});
}
}

void _openAccountSettings() {
showModalBottomSheet(
context: context,
backgroundColor:
Colors.transparent,
isScrollControlled: true,
builder: (sheetContext) {
return SafeArea(
child: Container(
padding:
const EdgeInsets.fromLTRB(
16,
12,
16,
18,
),
decoration:
const BoxDecoration(
color: panel,
borderRadius:
BorderRadius.vertical(
top: Radius.circular(26),
),
),
child: Column(
mainAxisSize:
MainAxisSize.min,
children: [
Container(
width: 44,
height: 5,
decoration:
BoxDecoration(
color:
Colors.white24,
borderRadius:
BorderRadius.circular(
20,
),
),
),
const SizedBox(
height: 12,
),
Row(
children: [
IconButton(
onPressed: () =>
Navigator.pop(
sheetContext,
),
icon:
const Icon(
Icons
    .arrow_back_rounded,
color:
Colors.white,
),
),
const Icon(
Icons
    .settings_rounded,
color: gold,
size: 25,
),
const SizedBox(
width: 8,
),
const Text(
'ACCOUNT SETTINGS',
style:
TextStyle(
color:
Colors.white,
fontSize: 18,
fontWeight:
FontWeight
    .w900,
),
),
],
),
const SizedBox(
height: 5,
),
_settingTile(
Icons
    .volume_up_rounded,
'Sound',
_soundEnabled
? 'Game sound is ON'
    : 'Game sound is OFF',
trailing: Switch(
value:
_soundEnabled,
activeColor:
gold,
onChanged:
_setSound,
),
),
_settingTile(
Icons
    .privacy_tip_rounded,
'Privacy Policy',
'Business King privacy information',
onTap: () =>
_showInfoDialog(
'PRIVACY POLICY',
'Business King uses Firebase Authentication and Firestore for account and game features. Your profile and game information is stored for the features you use.',
),
),
_settingTile(
Icons.info_rounded,
'About Us',
'About Business King',
onTap: () =>
_showInfoDialog(
'ABOUT BUSINESS KING',
'Build your business empire, trade properties, compete with friends and become the ultimate Business King.',
),
),
_settingTile(
Icons
    .logout_rounded,
'Log Out',
'Sign out from this account',
color:
Colors.redAccent,
onTap: () {
Navigator.pop(
sheetContext,
);

_logout();
},
),
],
),
),
);
},
);
}

Widget _settingTile(
IconData icon,
String title,
String subtitle, {
VoidCallback? onTap,
Widget? trailing,
Color color = gold,
}) {
return Padding(
padding:
const EdgeInsets.only(
bottom: 5,
),
child: Material(
color:
Colors.white.withOpacity(
.05,
),
borderRadius:
BorderRadius.circular(14),
child: ListTile(
dense: true,
onTap: onTap,
leading: Container(
width: 38,
height: 38,
decoration:
BoxDecoration(
color:
color.withOpacity(.12),
borderRadius:
BorderRadius.circular(
10,
),
),
child: Icon(
icon,
color: color,
size: 21,
),
),
title: Text(
title,
style:
const TextStyle(
color: Colors.white,
fontWeight:
FontWeight.w900,
fontSize: 14,
),
),
subtitle: Text(
subtitle,
style:
const TextStyle(
color:
Colors.white54,
fontSize: 10,
),
),
trailing:
trailing ??
const Icon(
Icons
    .arrow_forward_ios_rounded,
color:
Colors.white38,
size: 14,
),
),
),
);
}

void _showInfoDialog(
String title,
String text,
) {
showDialog(
context: context,
builder:
(dialogContext) =>
AlertDialog(
backgroundColor:
panel,
title: Text(
title,
style:
const TextStyle(
color:
Colors.white,
fontWeight:
FontWeight.w900,
),
),
content: Text(
text,
style:
const TextStyle(
color:
Colors.white70,
height: 1.5,
),
),
actions: [
TextButton(
onPressed: () =>
Navigator.pop(
dialogContext,
),
child:
const Text(
'CLOSE',
),
),
],
),
);
}

// ============================================================
// LOGOUT
// ============================================================

Future<void> _logout() async {
final confirm =
await showDialog<bool>(
context: context,
builder:
(dialogContext) =>
AlertDialog(
backgroundColor:
panel,
title:
const Text(
'Logout?',
style:
TextStyle(
color:
Colors.white,
fontWeight:
FontWeight.w900,
),
),
content:
const Text(
'Are you sure you want to logout?',
style:
TextStyle(
color:
Colors.white70,
),
),
actions: [
TextButton(
onPressed: () =>
Navigator.pop(
dialogContext,
false,
),
child:
const Text(
'CANCEL',
),
),
TextButton(
onPressed: () =>
Navigator.pop(
dialogContext,
true,
),
child:
const Text(
'LOGOUT',
style:
TextStyle(
color:
Colors.redAccent,
),
),
),
],
),
);

if (confirm != true) {
return;
}

await FirebaseAuth
    .instance
    .signOut();

if (!mounted) return;

Navigator.pushAndRemoveUntil(
context,
MaterialPageRoute(
builder: (_) =>
const AuthScreen(),
),
(route) => false,
);
}

void _showMessage(
String message,
) {
if (!mounted) return;

ScaffoldMessenger.of(
context,
).showSnackBar(
SnackBar(
content:
Text(message),
behavior:
SnackBarBehavior
    .floating,
backgroundColor:
navy2,
),
);
}

// ============================================================
// HERO
// ============================================================

Widget _hero({
required Map<String, dynamic> data,
}) {
return _sectionCard(
padding:
const EdgeInsets.all(10),
child: Row(
children: [
GestureDetector(
onTap:
_showAvatarPicker,
child: Container(
width: 72,
height: 72,
padding:
const EdgeInsets.all(
3,
),
decoration:
BoxDecoration(
gradient:
const LinearGradient(
colors: [
blue,
cyan,
],
),
borderRadius:
BorderRadius.circular(
21,
),
boxShadow: const [
BoxShadow(
color:
Color(0x5516D7FF),
blurRadius: 12,
),
],
),
child: ClipRRect(
borderRadius:
BorderRadius.circular(
18,
),
child:
SizedBox.expand(
child:
_profileImage(),
),
),
),
),
const SizedBox(
width: 10,
),
Expanded(
child: Column(
crossAxisAlignment:
CrossAxisAlignment
    .start,
mainAxisAlignment:
MainAxisAlignment
    .center,
children: [
Text(
playerName,
maxLines: 1,
overflow:
TextOverflow
    .ellipsis,
style:
const TextStyle(
color:
Color(
0xFF102C5C,
),
fontSize: 20,
fontWeight:
FontWeight
    .w900,
),
),
const SizedBox(
height: 3,
),
Text(
_playerId,
maxLines: 1,
overflow:
TextOverflow
    .ellipsis,
style:
const TextStyle(
color: blue,
fontSize: 10,
fontWeight:
FontWeight
    .w900,
),
),
const SizedBox(
height: 7,
),
SizedBox(
height: 26,
child:
OutlinedButton
    .icon(
onPressed:
_showAvatarPicker,
icon:
const Icon(
Icons
    .photo_camera_rounded,
size: 14,
),
label:
const Text(
'CHANGE PHOTO',
style:
TextStyle(
fontSize: 8,
fontWeight:
FontWeight
    .w900,
),
),
style:
OutlinedButton
    .styleFrom(
foregroundColor:
blue,
side:
const BorderSide(
color: blue,
),
padding:
const EdgeInsets
    .symmetric(
horizontal: 8,
),
minimumSize:
Size.zero,
tapTargetSize:
MaterialTapTargetSize
    .shrinkWrap,
visualDensity:
const VisualDensity(
horizontal: -3,
vertical: -3,
),
shape:
RoundedRectangleBorder(
borderRadius:
BorderRadius
    .circular(
10,
),
),
),
),
),
],
),
),
const SizedBox(
width: 6,
),
IconButton(
onPressed:
_editProfile,
padding:
EdgeInsets.zero,
constraints:
const BoxConstraints(
minWidth: 42,
minHeight: 42,
),
icon:
const Icon(
Icons.edit_rounded,
color: blue,
size: 25,
),
),
],
),
);
}

// ============================================================
// ABOUT
// ============================================================

Widget _about() {
return _sectionCard(
padding:
const EdgeInsets.symmetric(
horizontal: 12,
vertical: 8,
),
child: Row(
children: [
const Icon(
Icons
    .person_pin_rounded,
color: blue,
size: 22,
),
const SizedBox(
width: 8,
),
Expanded(
child: Text(
_aboutMe,
maxLines: 2,
overflow:
TextOverflow
    .ellipsis,
style:
const TextStyle(
color:
Color(
0xFF355783,
),
fontSize: 11,
height: 1.25,
fontWeight:
FontWeight
    .w700,
),
),
),
IconButton(
onPressed:
_editProfile,
padding:
EdgeInsets.zero,
constraints:
const BoxConstraints(
minWidth: 40,
minHeight: 40,
),
icon:
const Icon(
Icons.edit_rounded,
color: blue,
size: 23,
),
),
],
),
);
}

// ============================================================
// PLAYER ID CARD
// ============================================================

Widget _idCard() {
return _sectionCard(
padding:
const EdgeInsets.symmetric(
horizontal: 12,
vertical: 6,
),
child: Row(
children: [
const Icon(
Icons.badge_rounded,
color: blue,
size: 21,
),
const SizedBox(
width: 7,
),
const Text(
'PLAYER ID',
style:
TextStyle(
color:
Color(
0xFF4B6E9F,
),
fontSize: 9,
fontWeight:
FontWeight
    .w900,
),
),
const SizedBox(
width: 7,
),
Expanded(
child: Text(
_playerId,
maxLines: 1,
overflow:
TextOverflow
    .ellipsis,
style:
const TextStyle(
color:
Color(
0xFF173B70,
),
fontWeight:
FontWeight
    .w900,
fontSize: 12,
),
),
),
IconButton(
onPressed:
_copyPlayerId,
padding:
EdgeInsets.zero,
constraints:
const BoxConstraints(
minWidth: 40,
minHeight: 40,
),
icon:
const Icon(
Icons.copy_rounded,
color: cyan,
size: 23,
),
),
],
),
);
}

// ============================================================
// FRIENDS
// ============================================================

Widget _socialCard(
int friends,
) {
return _sectionCard(
padding:
const EdgeInsets.symmetric(
horizontal: 12,
vertical: 8,
),
child: Row(
children: [
Container(
width: 38,
height: 38,
decoration:
BoxDecoration(
color:
blue.withOpacity(.10),
borderRadius:
BorderRadius.circular(
12,
),
),
child:
const Icon(
Icons
    .people_alt_rounded,
color: blue,
size: 22,
),
),
const SizedBox(
width: 9,
),
const Expanded(
child: Column(
crossAxisAlignment:
CrossAxisAlignment
    .start,
children: [
Text(
'FRIENDS',
style:
TextStyle(
color:
Color(
0xFF4B6E9F,
),
fontSize: 9,
fontWeight:
FontWeight
    .w900,
),
),
SizedBox(
height: 2,
),
Text(
'Your current friends',
style:
TextStyle(
color:
Color(
0xFF173B70,
),
fontSize: 11,
fontWeight:
FontWeight
    .w800,
),
),
],
),
),
Text(
'$friends',
style:
const TextStyle(
color: blue,
fontSize: 24,
fontWeight:
FontWeight
    .w900,
),
),
const SizedBox(
width: 3,
),
const Text(
'FRIENDS',
style:
TextStyle(
color:
Color(
0xFF4B6E9F,
),
fontSize: 8,
fontWeight:
FontWeight
    .w900,
),
),
],
),
);
}

// ============================================================
// BUILD
// ============================================================

@override
Widget build(
BuildContext context,
) {
final media =
MediaQuery.of(context);

final bottomSpace =
widget.showBottomNav
? 72.0
    : 0.0;

final availableHeight =
media.size.height -
media.padding.top -
media.padding.bottom -
bottomSpace;

return Scaffold(
backgroundColor:
Colors.transparent,

resizeToAvoidBottomInset:
false,

bottomNavigationBar:
widget.showBottomNav
? _buildBottomNav()
    : null,

body: Stack(
fit: StackFit.expand,
children: [
// ========================================================
// FULL SCREEN BACKGROUND
// ========================================================

Positioned.fill(
child: Image.asset(
'assets/images/profile_bg.png',
fit: BoxFit.cover,
alignment:
Alignment.center,
width:
double.infinity,
height:
double.infinity,
),
),

// ========================================================
// VERY LIGHT OVERLAY
// ========================================================

Positioned.fill(
child: IgnorePointer(
child: DecoratedBox(
decoration:
BoxDecoration(
gradient:
LinearGradient(
begin:
Alignment.topCenter,
end:
Alignment.bottomCenter,
colors: [
Colors.black
    .withOpacity(
.04,
),
Colors.transparent,
Colors.black
    .withOpacity(
.10,
),
],
),
),
),
),
),

// ========================================================
// CONTENT
// ========================================================

SafeArea(
bottom: false,
child: SizedBox(
height:
availableHeight,
child:
StreamBuilder<
DocumentSnapshot<
Map<String,
dynamic>>>(
stream:
_playerStream(),
builder:
(
context,
snapshot,
) {
final data =
snapshot.data
    ?.data() ??
<String,
dynamic>{};

final stats =
_stats(data);

final coins =
_number(
data['coins'],
);

final diamonds =
_number(
data['diamonds'],
);

return LayoutBuilder(
builder:
(
context,
constraints,
) {
// ==================================================
// DESIGN HEIGHT
// ==================================================

const designHeight =
730.0;

// Allow more scaling on smaller screens.
final scale =
(constraints
    .maxHeight /
designHeight)
    .clamp(
0.68,
1.0,
);

final designWidth =
constraints
    .maxWidth /
scale;

return Align(
alignment:
Alignment
    .topCenter,
child:
SizedBox(
width:
constraints
    .maxWidth,
height:
constraints
    .maxHeight,
child:
Transform.scale(
scale:
scale,
alignment:
Alignment
    .topCenter,
child:
SizedBox(
width:
designWidth,
height:
designHeight,
child:
Column(
children: [
// ==================================================
// HEADER
// ==================================================

Padding(
padding:
const EdgeInsets
    .fromLTRB(
10,
6,
10,
6,
),
child:
Row(
children: [
_headerButton(
Icons
    .arrow_back_rounded,
_goBack,
),

const SizedBox(
width: 8,
),

const Expanded(
child:
Text(
'MY PROFILE',
style:
TextStyle(
color:
Colors.white,
fontSize:
20,
fontWeight:
FontWeight
    .w900,
letterSpacing:
.7,
),
),
),

_currencyPill(
icon:
Icons
    .monetization_on_rounded,
value:
'$coins',
color:
const Color(
0xFFFFB52E,
),
),

const SizedBox(
width: 5,
),

_currencyPill(
icon:
Icons
    .diamond_rounded,
value:
'$diamonds',
color:
cyan,
),
],
),
),

// ==================================================
// HERO
// ==================================================

SizedBox(
height: 106,
child:
_hero(
data:
data,
),
),

const SizedBox(
height: 5,
),

// ==================================================
// ID
// ==================================================

SizedBox(
height: 54,
child:
_idCard(),
),

const SizedBox(
height: 5,
),

// ==================================================
// ABOUT
// ==================================================

SizedBox(
height: 60,
child:
_about(),
),

const SizedBox(
height: 5,
),

// ==================================================
// GAME RECORD
// ==================================================

SizedBox(
height: 126,
child:
_sectionCard(
padding:
const EdgeInsets
    .all(
8,
),
child:
Column(
crossAxisAlignment:
CrossAxisAlignment
    .start,
children: [
const Padding(
padding:
EdgeInsets
    .only(
left:
3,
bottom:
5,
),
child:
Text(
'GAME RECORD',
style:
TextStyle(
color:
Color(
0xFF173B70,
),
fontSize:
15,
fontWeight:
FontWeight
    .w900,
),
),
),
Expanded(
child:
Row(
children: [
Expanded(
child:
_statCard(
icon:
Icons
    .sports_esports_rounded,
label:
'GAMES',
value:
stats['games']!,
color:
blue,
onTap:
() =>
_showStatDetails(
'TOTAL GAMES',
stats['games']!,
'Lifetime matches recorded for this player.',
),
),
),
const SizedBox(
width:
6,
),
Expanded(
child:
_statCard(
icon:
Icons
    .emoji_events_rounded,
label:
'WINS',
value:
stats['wins']!,
color:
const Color(
0xFFFFA800,
),
onTap:
() =>
_showStatDetails(
'WINS',
stats['wins']!,
'Lifetime matches won by this player.',
),
),
),
const SizedBox(
width:
6,
),
Expanded(
child:
_statCard(
icon:
Icons
    .close_rounded,
label:
'LOSSES',
value:
stats['losses']!,
color:
const Color(
0xFFE83A50,
),
onTap:
() =>
_showStatDetails(
'LOSSES',
stats['losses']!,
'Lifetime matches lost by this player.',
),
),
),
],
),
),
],
),
),
),

const SizedBox(
height: 5,
),

// ==================================================
// FRIENDS
// ==================================================

StreamBuilder<
int>(
stream:
_friendsCountStream(),
builder:
(
context,
friendSnapshot,
) {
return SizedBox(
height:
92,
child:
_socialCard(
friendSnapshot
    .data ??
0,
),
);
},
),

const SizedBox(
height: 3,
),

// ==================================================
// BIGGER BUTTONS
//
// NO GAP BETWEEN THEM
// ==================================================

_actionButton(
icon:
Icons
    .edit_rounded,
title:
'EDIT PROFILE',
onTap:
_editProfile,
),

_actionButton(
icon:
Icons
    .settings_rounded,
title:
'ACCOUNT SETTINGS',
onTap:
_openAccountSettings,
color:
navy2,
),

_actionButton(
icon:
Icons
    .logout_rounded,
title:
'LOG OUT',
onTap:
_logout,
color:
const Color(
0xFFE92E4D,
),
),

// IMPORTANT:
// NO GAP AFTER LOG OUT
],
),
),
),
),
);
},
);
},
),
),
),
],
),
);
}
}
