
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FriendRequestsScreen extends StatelessWidget {
  const FriendRequestsScreen({super.key});

  Future<void> _handleRequest(
      BuildContext context,
      String requestId,
      Map<String, dynamic> data,
      bool accept,
      ) async {
    final currentUid = FirebaseAuth.instance.currentUser!.uid;

    final senderUid = data['senderUid'] as String;
    final receiverUid = data['receiverUid'] as String;

    if (receiverUid != currentUid) return;

    final firestore = FirebaseFirestore.instance;
    final requestRef =
    firestore.collection('friendRequests').doc(requestId);

    final senderFriendRef = firestore
        .collection('players')
        .doc(senderUid)
        .collection('friends')
        .doc(receiverUid);

    final receiverFriendRef = firestore
        .collection('players')
        .doc(receiverUid)
        .collection('friends')
        .doc(senderUid);

    try {
      await firestore.runTransaction((transaction) async {
        final requestSnapshot =
        await transaction.get(requestRef);

        if (!requestSnapshot.exists) {
          throw Exception('Request no longer exists.');
        }

        final requestData = requestSnapshot.data()!;

        if (requestData['status'] != 'pending' ||
            requestData['receiverUid'] != currentUid) {
          throw Exception('Request is no longer pending.');
        }

        if (accept) {
          transaction.set(senderFriendRef, {
            'uid': receiverUid,
            'playerName':
            requestData['receiverName'] ?? 'Business King Player',
            'createdAt': FieldValue.serverTimestamp(),
          });

          transaction.set(receiverFriendRef, {
            'uid': senderUid,
            'playerName':
            requestData['senderName'] ?? 'Business King Player',
            'createdAt': FieldValue.serverTimestamp(),
          });

          transaction.update(requestRef, {
            'status': 'accepted',
            'acceptedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.update(requestRef, {
            'status': 'rejected',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Friend request accepted!'
                : 'Friend request rejected.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Action failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF04121B);
    const panel = Color(0xFF0B2530);
    const neon = Color(0xFF39F5B5);
    const cyan = Color(0xFF31D9F4);

    final currentUid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        title: const Text(
          'FRIEND REQUESTS',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('friendRequests')
            .where('receiverUid', isEqualTo: currentUid)
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load requests. Check Firestore permissions.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: neon),
            );
          }

          final requests = snapshot.data?.docs ?? [];

          if (requests.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.people_outline_rounded,
                      color: neon,
                      size: 70,
                    ),
                    SizedBox(height: 18),
                    Text(
                      'No Friend Requests Yet',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'When someone sends you a request, it will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              final data = request.data();

              final senderName =
                  data['senderName'] ?? 'Business King Player';

              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: cyan.withOpacity(0.25),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 27,
                          backgroundColor: Color(0xFF164C4A),
                          child: Icon(
                            Icons.person,
                            color: neon,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                senderName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Wants to be your friend',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.person_add_alt_1,
                          color: cyan,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _handleRequest(
                              context,
                              request.id,
                              data,
                              false,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white70,
                              side: const BorderSide(
                                color: Colors.white24,
                              ),
                            ),
                            child: const Text('REJECT'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _handleRequest(
                              context,
                              request.id,
                              data,
                              true,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: neon,
                              foregroundColor: bg,
                            ),
                            child: const Text(
                              'ACCEPT',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}