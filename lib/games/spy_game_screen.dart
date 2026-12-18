import 'dart:math';
import 'package:flutter/material.dart';

class SpyGameScreen extends StatefulWidget {
  final String playerName;
  final int initialCoins;

  const SpyGameScreen({
    super.key,
    required this.playerName,
    required this.initialCoins,
  });

  @override
  State<SpyGameScreen> createState() => _SpyGameScreenState();
}

class _SpyGameScreenState extends State<SpyGameScreen> {
  static const List<(String, String)> _wordPairs = [
    ('Chai', 'Coffee'),
    ('Cricket', 'Football'),
    ('Samosa', 'Kachori'),
    ('Train', 'Metro'),
    ('Mango', 'Papaya'),
    ('Guitar', 'Sitar'),
  ];

  final Random _rng = Random();
  late int _coins = widget.initialCoins;
  late List<String> _players = [widget.playerName, 'Aarav', 'Meera', 'Rohan'];
  late int _spyIndex;
  late (String, String) _pair;
  bool _wordVisible = false;
  int? _votedIndex;

  @override
  void initState() {
    super.initState();
    _players = [widget.playerName, 'Aarav', 'Meera', 'Rohan'];
    _startRound();
  }

  void _startRound() {
    setState(() {
      _pair = _wordPairs[_rng.nextInt(_wordPairs.length)];
      _spyIndex = 1 + _rng.nextInt(_players.length - 1);
      _wordVisible = false;
      _votedIndex = null;
    });
  }

  void _vote(int index) {
    if (_votedIndex != null || index == 0) return;
    setState(() {
      _votedIndex = index;
      if (index == _spyIndex) {
        _coins += 25;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final caught = _votedIndex != null && _votedIndex == _spyIndex;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _coins);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF23184A),
          title: const Text("Who's the Spy"),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Text('Coins: $_coins', style: const TextStyle(color: Colors.amber)),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5B21B6), Color(0xFFDB2777)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Text('Aapka Secret Word', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  Text(
                    _wordVisible ? _pair.$1 : '••••••',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonal(
                    onPressed: () => setState(() => _wordVisible = !_wordVisible),
                    child: Text(_wordVisible ? 'Word Chhupayein' : 'Word Dekhein'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Sabne 1-line hint diya. Ab Spy par vote karein:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            for (var i = 1; i < _players.length; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF211A44),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _votedIndex == i
                        ? (i == _spyIndex ? Colors.greenAccent : Colors.redAccent)
                        : Colors.white12,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(child: Text(_players[i][0])),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_players[i], style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            i == _spyIndex
                                ? 'Hint: "Yeh thoda alag taste/style ka hota hai."'
                                : 'Hint: "Yeh India me roz pasand kiya jata hai."',
                            style: const TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: _votedIndex == null ? () => _vote(i) : null,
                      child: const Text('Vote'),
                    ),
                  ],
                ),
              ),
            if (_votedIndex != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: caught ? const Color(0xFF064E3B) : const Color(0xFF7F1D1D),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      caught
                          ? 'Sahi pakda! ${_players[_spyIndex]} hi Spy tha (+25 Coins)'
                          : 'Galat vote! Asli Spy ${_players[_spyIndex]} tha (Word: ${_pair.$2})',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(onPressed: _startRound, child: const Text('Naya Round')),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
