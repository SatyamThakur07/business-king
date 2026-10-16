import 'package:flutter/material.dart';
import 'multiplayer_screen.dart';
import 'indian_business_board_screen.dart';

class IndianBusinessKingScreen extends StatefulWidget {
  const IndianBusinessKingScreen({super.key});
  @override
  State<IndianBusinessKingScreen> createState() => _IndianBusinessKingScreenState();
}

class _IndianBusinessKingScreenState extends State<IndianBusinessKingScreen> {
  static const navy = Color(0xFF071A3D);
  static const gold = Color(0xFFFFD166);
  String _mode = 'computer';
  int _players = 2;
  final _names = List.generate(7, (_) => TextEditingController());

  @override
  void dispose() {
    for (final c in _names) {
      c.dispose();
    }
    super.dispose();
  }

  void _start() {
    if (_mode == 'online') {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const MultiplayerScreen()));
      return;
    }
    final count = _mode == 'computer' ? 2 : _players;
    final names = List.generate(count, (i) {
      final value = _names[i].text.trim();
      if (value.isNotEmpty) return value;
      if (_mode == 'computer' && i == 1) return 'Computer';
      return 'Player ${i + 1}';
    });
    Navigator.push(context, MaterialPageRoute(builder: (_) =>
        IndianBusinessBoardScreen(
          playerCount: count,
          playerNames: names,
          roomCode: '',
          isRanked: false,
        )
        ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: navy,
    body: Stack(fit: StackFit.expand, children: [
      Image.asset('assets/images/games_bg.png', fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF20113B))),
      Container(color: const Color(0xAA071A3D)),
      SafeArea(child: ListView(padding: const EdgeInsets.all(18), children: [
        Row(children: [
          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: Colors.white)),
          const Expanded(child: Text('INDIAN BUSINESS KING', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18))),
          const SizedBox(width: 48),
        ]),
        const SizedBox(height: 18),
        const Icon(Icons.account_balance_rounded, size: 72, color: gold),
        const SizedBox(height: 8),
        const Text('HOW DO YOU WANT TO PLAY?', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
        const SizedBox(height: 20),
        _modeCard('computer', 'PLAY WITH COMPUTER', 'Play offline against computer', Icons.smart_toy_rounded),
        const SizedBox(height: 10),
        _modeCard('pass', 'PASS & PLAY', 'Play on the same device', Icons.people_alt_rounded),
        const SizedBox(height: 10),
        _modeCard('online', 'MULTIPLAYER ONLINE', 'Create a room or join friends', Icons.public_rounded),
        if (_mode == 'pass') ...[
          const SizedBox(height: 18),
          const Text('SELECT PLAYERS', style: TextStyle(color: gold, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: List.generate(6, (i) => ChoiceChip(
            label: Text('${i + 2}'), selected: _players == i + 2,
            onSelected: (_) => setState(() => _players = i + 2),
            selectedColor: gold, backgroundColor: Colors.white12,
          ))),
          const SizedBox(height: 12),
          ...List.generate(_players, (i) => _nameField(i, 'Player ${i + 1}')),
        ],
        if (_mode == 'computer') ...[
          const SizedBox(height: 14),
          _nameField(0, 'Your name'),
        ],
        const SizedBox(height: 22),
        SizedBox(height: 56, child: ElevatedButton(
          onPressed: _start,
          style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: navy),
          child: Text(_mode == 'online' ? 'CONTINUE TO MULTIPLAYER' : 'START INDIAN GAME',
              style: const TextStyle(fontWeight: FontWeight.w900)),
        )),
      ])),
    ]),
  );

  Widget _nameField(int index, String hint) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(controller: _names[index], style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.white60),
            filled: true, fillColor: Colors.white12, border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
  );

  Widget _modeCard(String value, String title, String subtitle, IconData icon) {
    final selected = _mode == value;
    return InkWell(onTap: () => setState(() => _mode = value), borderRadius: BorderRadius.circular(16),
      child: Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(
          color: selected ? const Color(0xFF5B2BBF) : Colors.white10,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? gold : Colors.white24, width: selected ? 2 : 1)),
        child: Row(children: [
          Icon(icon, color: gold, size: 30), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ])),
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: gold),
        ]),
      ),
    );
  }
}
