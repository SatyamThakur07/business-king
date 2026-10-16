
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'private_chat_screen.dart';

class ChatInboxScreen extends StatelessWidget {
  const ChatInboxScreen({super.key});

  static const Color bgColor = Color(0xFF04121B);
  static const Color panelColor = Color(0xFF0B2530);
  static const Color neonColor = Color(0xFF39F5B5);
  static const Color cyanColor = Color(0xFF31D9F4);

  String get currentUid =>
      FirebaseAuth.instance.currentUser!.uid;

  String _chatId(String a, String b) {
    return a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';
  }

  String _formatTime(dynamic value) {
    if (value == null) return '';

    if (value is! Timestamp) return '';

    final date = value.toDate();
    final now = DateTime.now();

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '$hour:$minute $period';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        foregroundColor: Colors.white,
        title: const Text(
          'CHAT INBOX',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('privateChats')
              .where('participants', arrayContains: currentUid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  'Unable to load chats. Check Firebase permissions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              );
            }

            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: neonColor,
                ),
              );
            }

            final chats = snapshot.data?.docs.toList() ?? [];

            chats.sort((a, b) {
              final aTime = a.data()['lastMessageAt'];
              final bTime = b.data()['lastMessageAt'];

              final aDate = aTime is Timestamp
                  ? aTime.toDate()
                  : DateTime.fromMillisecondsSinceEpoch(0);

              final bDate = bTime is Timestamp
                  ? bTime.toDate()
                  : DateTime.fromMillisecondsSinceEpoch(0);

              return bDate.compareTo(aDate);
            });

            if (chats.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.mark_unread_chat_alt_rounded,
                        size: 75,
                        color: neonColor,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'No Conversations Yet',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Open your Friends List and send your businessking message!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: chats.length,
              itemBuilder: (context, index) {
                final doc = chats[index];
                final data = doc.data();

                final participants =
                List<String>.from(data['participants'] ?? []);

                final friendUid = participants.firstWhere(
                      (uid) => uid != currentUid,
                  orElse: () => '',
                );

                if (friendUid.isEmpty) {
                  return const SizedBox.shrink();
                }

                final lastMessage =
                    data['lastMessage']?.toString() ??
                        'Start chatting';

                final lastMessageAt = data['lastMessageAt'];

                return FutureBuilder<
                    DocumentSnapshot<Map<String, dynamic>>>(
                  future: FirebaseFirestore.instance
                      .collection('players')
                      .doc(friendUid)
                      .get(),
                  builder: (context, playerSnapshot) {
                    final player =
                    playerSnapshot.data?.data();

                    final friendName =
                        player?['playerName'] ??
                            'Business King Player';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: panelColor,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          color: neonColor.withOpacity(0.18),
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 9,
                        ),
                        leading: const CircleAvatar(
                          radius: 27,
                          backgroundColor: Color(0xFF164C4A),
                          child: Icon(
                            Icons.person,
                            color: neonColor,
                            size: 27,
                          ),
                        ),
                        title: Text(
                          friendName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _formatTime(lastMessageAt),
                              style: const TextStyle(
                                color: cyanColor,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 7),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: neonColor,
                              size: 15,
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PrivateChatScreen(
                                friendUid: friendUid,
                                friendName: friendName,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}