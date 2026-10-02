
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PrivateChatScreen extends StatefulWidget {
  final String friendUid;
  final String friendName;

  const PrivateChatScreen({
    super.key,
    required this.friendUid,
    required this.friendName,
  });

  @override
  State<PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final TextEditingController _messageController =
  TextEditingController();

  final ScrollController _scrollController = ScrollController();

  final String myUid = FirebaseAuth.instance.currentUser!.uid;

  late final String chatId;

  @override
  void initState() {
    super.initState();

    chatId = myUid.compareTo(widget.friendUid) < 0
        ? '${myUid}_${widget.friendUid}'
        : '${widget.friendUid}_$myUid';
  }

  CollectionReference<Map<String, dynamic>> get _messages =>
      FirebaseFirestore.instance
          .collection('privateChats')
          .doc(chatId)
          .collection('messages');

  // MARK RECEIVED MESSAGES AS READ
  Future<void> _markMessagesAsRead(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> messages,
      ) async {
    final batch = FirebaseFirestore.instance.batch();

    bool hasUnreadMessages = false;

    for (final message in messages) {
      final data = message.data();

      if (data['senderUid'] == myUid) continue;

      final readBy = List<String>.from(data['readBy'] ?? []);

      if (!readBy.contains(myUid)) {
        batch.update(message.reference, {
          'readBy': FieldValue.arrayUnion([myUid]),
        });

        hasUnreadMessages = true;
      }
    }

    if (hasUnreadMessages) {
      try {
        await batch.commit();
      } catch (e) {
        debugPrint('Read status update failed: $e');
      }
    }
  }

  // SEND MESSAGE
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();

    if (text.isEmpty) return;

    _messageController.clear();

    try {
      await _messages.add({
        'senderUid': myUid,
        'receiverUid': widget.friendUid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
        'readBy': [myUid],
      });

      await FirebaseFirestore.instance
          .collection('privateChats')
          .doc(chatId)
          .set({
        'participants': [myUid, widget.friendUid],
        'lastMessage': text,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Message failed: $e')),
      );
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF04121B);
    const panel = Color(0xFF0B2530);
    const neon = Color(0xFF39F5B5);
    const cyan = Color(0xFF31D9F4);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: panel,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.friendName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const Text(
              'Business King Private Chat',
              style: TextStyle(
                fontSize: 11,
                color: neon,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _messages
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: const TextStyle(
                        color: Colors.redAccent,
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: neon),
                  );
                }

                final messages = snapshot.data?.docs ?? [];

                // Mark incoming messages as read
                _markMessagesAsRead(messages);

                if (messages.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.forum_rounded,
                          size: 55,
                          color: neon,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Start your conversation!',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();

                    final isMe = data['senderUid'] == myUid;
                    final messageText = data['text'] ?? '';

                    final timestamp =
                    data['createdAt'] as Timestamp?;

                    final time = timestamp == null
                        ? 'Sending...'
                        : TimeOfDay.fromDateTime(
                      timestamp.toDate(),
                    ).format(context);

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth:
                          MediaQuery.of(context).size.width * 0.75,
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isMe
                              ? const Color(0xFF124A3B)
                              : panel,
                          border: Border.all(
                            color: isMe
                                ? neon
                                : cyan.withValues(alpha: 0.3),
                          ),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft:
                            Radius.circular(isMe ? 16 : 3),
                            bottomRight:
                            Radius.circular(isMe ? 3 : 16),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              messageText.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              time,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
            decoration: const BoxDecoration(
              color: panel,
              border: Border(
                top: BorderSide(color: Color(0xFF17414C)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 4,
                    style: const TextStyle(color: Colors.white),
                    textCapitalization:
                    TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      hintStyle:
                      const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: bg,
                      contentPadding:
                      const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 9),
                IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(
                    Icons.send_rounded,
                    color: neon,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF124A3B),
                    padding: const EdgeInsets.all(13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}