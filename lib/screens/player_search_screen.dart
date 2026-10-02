
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PlayerSearchScreen extends StatefulWidget {
  const PlayerSearchScreen({super.key});

  @override
  State<PlayerSearchScreen> createState() =>
      _PlayerSearchScreenState();
}

class _PlayerSearchScreenState extends State<PlayerSearchScreen> {
  final TextEditingController _searchController =
  TextEditingController();

  bool _isSearching = false;
  bool _isSendingRequest = false;

  Map<String, dynamic>? _player;
  String? _playerUid;
  String? _errorMessage;

  String _requestStatus = 'none';

  String get _myUid =>
      FirebaseAuth.instance.currentUser!.uid;

  static const Color bgColor = Color(0xFF04121B);
  static const Color panelColor = Color(0xFF0B2530);
  static const Color neonColor = Color(0xFF39F5B5);
  static const Color cyanColor = Color(0xFF31D9F4);

  Future<void> _searchPlayer() async {
    final playerId =
    _searchController.text.trim().toUpperCase();

    if (playerId.isEmpty) {
      setState(() {
        _player = null;
        _playerUid = null;
        _errorMessage = 'Please enter a Player ID.';
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _player = null;
      _playerUid = null;
      _errorMessage = null;
      _requestStatus = 'none';
    });

    try {
      final result = await FirebaseFirestore.instance
          .collection('players')
          .where('playerId', isEqualTo: playerId)
          .limit(1)
          .get();

      if (!mounted) return;

      if (result.docs.isEmpty) {
        setState(() {
          _errorMessage = 'Player not found. Check the ID.';
        });
      } else {
        final doc = result.docs.first;

        if (doc.id == _myUid) {
          setState(() {
            _errorMessage = 'This is your own Player ID.';
          });
        } else {
          setState(() {
            _player = doc.data();
            _playerUid = doc.id;
          });

          await _loadRequestStatus(doc.id);
        }
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
        'Search failed. Please check your connection and Firebase permissions.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  Future<void> _loadRequestStatus(String targetUid) async {
    final firestore = FirebaseFirestore.instance;

    final outgoingId = '${_myUid}_$targetUid';
    final incomingId = '${targetUid}_$_myUid';

    try {
      final outgoing = await firestore
          .collection('friendRequests')
          .doc(outgoingId)
          .get();

      final incoming = await firestore
          .collection('friendRequests')
          .doc(incomingId)
          .get();

      if (!mounted) return;

      String status = 'none';

      if (outgoing.exists) {
        status = outgoing.data()?['status'] ?? 'none';
      } else if (incoming.exists) {
        final incomingStatus =
            incoming.data()?['status'] ?? 'none';

        status = incomingStatus == 'pending'
            ? 'received'
            : incomingStatus;
      }

      setState(() {
        _requestStatus = status;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _requestStatus = 'unavailable';
      });
    }
  }

  Future<void> _sendFriendRequest() async {
    if (_playerUid == null || _player == null) return;

    final targetUid = _playerUid!;

    if (targetUid == _myUid) return;

    setState(() {
      _isSendingRequest = true;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final requestRef = firestore
          .collection('friendRequests')
          .doc('${_myUid}_$targetUid');

      final reverseRef = firestore
          .collection('friendRequests')
          .doc('${targetUid}_$_myUid');

      final outgoing = await requestRef.get();
      final incoming = await reverseRef.get();

      if (outgoing.exists) {
        final status = outgoing.data()?['status'];

        if (status == 'pending' || status == 'accepted') {
          if (mounted) {
            setState(() {
              _requestStatus = status;
            });
          }
          return;
        }
      }

      if (incoming.exists) {
        final status = incoming.data()?['status'];

        if (status == 'pending') {
          if (mounted) {
            setState(() {
              _requestStatus = 'received';
            });
          }
          return;
        }

        if (status == 'accepted') {
          if (mounted) {
            setState(() {
              _requestStatus = 'accepted';
            });
          }
          return;
        }
      }

      final currentUser = FirebaseAuth.instance.currentUser!;

      await requestRef.set({
        'senderUid': _myUid,
        'receiverUid': targetUid,
        'senderName':
        currentUser.displayName ?? 'Business King Player',
        'receiverName':
        _player!['playerName'] ?? 'Business King Player',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        _requestStatus = 'pending';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Friend request sent successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not send request. Check Firebase permissions.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSendingRequest = false;
        });
      }
    }
  }

  Widget _buildRequestButton() {
    String label;
    IconData icon;
    VoidCallback? action;

    switch (_requestStatus) {
      case 'pending':
        label = 'REQUEST SENT';
        icon = Icons.hourglass_top_rounded;
        action = null;
        break;

      case 'accepted':
        label = 'ALREADY FRIENDS';
        icon = Icons.check_circle_rounded;
        action = null;
        break;

      case 'received':
        label = 'REQUEST RECEIVED';
        icon = Icons.mail_rounded;
        action = null;
        break;

      case 'unavailable':
        label = 'RETRY STATUS';
        icon = Icons.refresh_rounded;
        action = _playerUid == null
            ? null
            : () => _loadRequestStatus(_playerUid!);
        break;

      default:
        label = 'ADD FRIEND';
        icon = Icons.person_add_alt_1_rounded;
        action = _sendFriendRequest;
    }

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed:
        (_isSendingRequest || _isSearching) ? null : action,
        icon: _isSendingRequest
            ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: bgColor,
          ),
        )
            : Icon(icon),
        label: Text(
          _isSendingRequest ? 'SENDING...' : label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: neonColor,
          foregroundColor: bgColor,
          disabledBackgroundColor:
          neonColor.withOpacity(0.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        foregroundColor: Colors.white,
        title: const Text(
          'FIND PLAYERS',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Icon(
              Icons.person_search_rounded,
              color: neonColor,
              size: 75,
            ),

            const SizedBox(height: 15),

            const Text(
              'Discover Players',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Enter a player’s unique Business King ID.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60),
            ),

            const SizedBox(height: 30),

            TextField(
              controller: _searchController,
              textCapitalization:
              TextCapitalization.characters,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'BK-XXXXXXXX',
                hintStyle:
                const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(
                  Icons.search,
                  color: neonColor,
                ),
                filled: true,
                fillColor: panelColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _searchPlayer(),
            ),

            const SizedBox(height: 15),

            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed:
                _isSearching ? null : _searchPlayer,
                icon: const Icon(Icons.search),
                label: Text(
                  _isSearching
                      ? 'SEARCHING...'
                      : 'SEARCH PLAYER',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: neonColor,
                  foregroundColor: bgColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            if (_isSearching)
              const Center(
                child: CircularProgressIndicator(
                  color: neonColor,
                ),
              ),

            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: panelColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style:
                  const TextStyle(color: Colors.white70),
                ),
              ),

            if (_player != null)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: panelColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: neonColor.withOpacity(0.5),
                  ),
                ),
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 35,
                      backgroundColor: Color(0xFF164C4A),
                      child: Icon(
                        Icons.person,
                        size: 38,
                        color: neonColor,
                      ),
                    ),

                    const SizedBox(height: 15),

                    Text(
                      _player!['playerName'] ??
                          'Business King Player',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      _player!['playerId'] ?? '',
                      style: const TextStyle(
                        color: cyanColor,
                        letterSpacing: 1,
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Player found successfully!',
                      style: TextStyle(color: neonColor),
                    ),

                    const SizedBox(height: 20),

                    _buildRequestButton(),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}