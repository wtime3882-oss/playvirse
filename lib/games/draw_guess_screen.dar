import 'dart:math';
import 'package:flutter/material.dart';

class DrawGuessScreen extends StatefulWidget {
  final String playerName;
  final int initialCoins;

  const DrawGuessScreen({
    super.key,
    required this.playerName,
    required this.initialCoins,
  });

  @override
  State<DrawGuessScreen> createState() => DrawGuessScreenState();
}

class DrawGuessScreenState extends State<DrawGuessScreen> {
  static const List<(String, String)> words = [
    ('Mango', 'Phalon ka raja'),
    ('Umbrella', 'Barish me kaam aata hai'),
    ('Rocket', 'Space me jata hai'),
    ('House', 'Isme log rehte hain'),
    ('Star', 'Raat ko aasman me chamakta hai'),
    ('Tree', 'Chhaya aur oxygen deta hai'),
  ];

  static const List<Color> palette = [
    Colors.white,
    Colors.amber,
    Colors.pinkAccent,
    Colors.cyanAccent,
    Colors.lightGreenAccent,
  ];

  final Random rng = Random();
  late int coins = widget.initialCoins;
  late (String, String) target;
  final List<(Offset?, Color)> points = [];
  Color selectedColor = Colors.white;
  String statusText = 'Upar diye word ko draw karein!';
  bool solved = false;

  @override
  void initState() {
    super.initState();
    nextRound();
  }

  void nextRound() {
    setState(() {
      target = words[rng.nextInt(words.length)];
      points.clear();
      solved = false;
      statusText = 'Hint: ${target.$2}';
    });
  }

  void submitDrawing() {
    final strokeCount = points.where((p) => p.$1 != null).length;
    if (strokeCount < 12) {
      setState(() => statusText = 'Thoda aur draw karein, phir Check dabayein!');
      return;
    }
    if (solved) return;
    setState(() {
      solved = true;
      coins += 20;
      statusText = 'Meera ne sahi guess kiya: "${target.$1}"! (+20 Coins)';
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, coins);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF23184A),
          title: const Text('Draw & Guess'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Text('Coins: $coins', style: const TextStyle(color: Colors.amber)),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF0284C7), Color(0xFF2DD4BF)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Draw: ${target.$1}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    TextButton(
                      onPressed: nextRound,
                      child: const Text('Skip', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(statusText, style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1D163B),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: GestureDetector(
                      onPanUpdate: (details) {
                        setState(() {
                          points.add((details.localPosition, selectedColor));
                        });
                      },
                      onPanEnd: (details) {
                        setState(() {
                          points.add((null, selectedColor));
                        });
                      },
                      child: CustomPaint(
                        painter: DrawCanvasPainter(points),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final c in palette)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => selectedColor = c),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedColor == c ? Colors.deepPurpleAccent : Colors.white24,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(points.clear),
                    child: const Text('Clear'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: solved ? nextRound : submitDrawing,
                      child: Text(solved ? 'Naya Word' : 'Guess Check (+20)'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DrawCanvasPainter extends CustomPainter {
  final List<(Offset?, Color)> points;

  const DrawCanvasPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < points.length - 1; i++) {
      final p1 = points[i].$1;
      final p2 = points[i + 1].$1;
      if (p1 != null && p2 != null) {
        final paint = Paint()
          ..color = points[i].$2
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(p1, p2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DrawCanvasPainter oldDelegate) => true;
}
