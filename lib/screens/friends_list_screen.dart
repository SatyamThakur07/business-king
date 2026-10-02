
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'private_chat_screen.dart';

class FriendsListScreen extends StatelessWidget {
  const FriendsListScreen({super.key});

  static const Color bgColor = Color(0xFF04121B);
  static const Color panelColor = Color(0xFF0B2530);
  static const Color neonColor = Color(0xFF39F5B5);
  static const Color cyanColor = Color(0xFF31D9F4);

  String get currentUid =>
      FirebaseAuth.instance.currentUser!.uid;

  void _showFriendProfile(
      BuildContext context,
      Map<String, dynamic> friend,
      ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: panelColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xFF164C4A),
                child: Icon(
                  Icons.person,
                  size: 45,
                  color: neonColor,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                friend['playerName'] ?? 'Business King Player',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                friend['playerId'] ?? 'Player ID unavailable',
                style: const TextStyle(
                  color: cyanColor,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                friend['about'] ?? 'No bio available.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: neonColor,
                    foregroundColor: bgColor,
                  ),
                  child: const Text('CLOSE'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openPrivateChat(
      BuildContext context,
      Map<String, dynamic> friend,
      String friendUid,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PrivateChatScreen(
          friendUid: friendUid,
          friendName:
          friend['playerName'] ?? 'Business King Player',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        foregroundColor: Colors.white,
        title: const Text(
          'MY FRIENDS',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('players')
              .doc(currentUid)
              .collection('friends')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(25),
                  child: Text(
                    'Unable to load friends. Check Firebase permissions.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: neonColor),
              );
            }

            final friends = snapshot.data?.docs ?? [];

            if (friends.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.people_outline_rounded,
                        size: 75,
                        color: neonColor,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'No Friends Yet',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Search players and send friend requests to build your Business King network.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              color: neonColor,
              backgroundColor: panelColor,
              onRefresh: () async {
                await FirebaseFirestore.instance
                    .collection('players')
                    .doc(currentUid)
                    .collection('friends')
                    .get(
                  const GetOptions(source: Source.server),
                );
              },
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Text(
                    'YOUR NETWORK  •  ${friends.length} FRIENDS',
                    style: const TextStyle(
                      color: neonColor,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 18),

                  ...friends.map((doc) {
                    final friend = doc.data();
                    final friendUid =
                        friend['uid']?.toString() ?? doc.id;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 13),
                      decoration: BoxDecoration(
                        color: panelColor,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          color: neonColor.withOpacity(0.18),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            ListTile(
                              contentPadding:
                              const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 4,
                              ),
                              leading: const CircleAvatar(
                                radius: 25,
                                backgroundColor: Color(0xFF164C4A),
                                child: Icon(
                                  Icons.person,
                                  color: neonColor,
                                ),
                              ),
                              title: Text(
                                friend['playerName'] ??
                                    'Business King Player',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                friend['playerId'] ??
                                    'Player ID unavailable',
                                style: const TextStyle(
                                  color: cyanColor,
                                  fontSize: 12,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: neonColor,
                                size: 17,
                              ),
                              onTap: () {
                                _showFriendProfile(context, friend);
                              },
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  _openPrivateChat(
                                    context,
                                    friend,
                                    friendUid,
                                  );
                                },
                                icon: const Icon(
                                  Icons.chat_bubble_rounded,
                                  size: 18,
                                ),
                                label: const Text('MESSAGE'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: neonColor,
                                  foregroundColor: bgColor,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}