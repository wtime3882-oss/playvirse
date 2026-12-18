import 'dart:async';
import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';
import '../models/playvirse_models.dart';
import '../widgets/avatar_badge.dart';

class PartyRoomScreen extends StatefulWidget {
  final VoiceRoomItem room;
  final String playerId;
  final String playerName;
  final AvatarStyle avatar;
  final int initialCoins;
  final int zegoAppId;
  final String zegoAppSign;

  const PartyRoomScreen({
    super.key,
    required this.room,
    required this.playerId,
    required this.playerName,
    required this.avatar,
    required this.initialCoins,
    required this.zegoAppId,
    required this.zegoAppSign,
  });

  @override
  State<PartyRoomScreen> createState() => PartyRoomScreenState();
}

class PartyRoomScreenState extends State<PartyRoomScreen> {
  late int coins = widget.initialCoins;
  int qIndex = 0;
  int timeLeft = 15;
  Timer? timer;
  final TextEditingController chatCtrl = TextEditingController();
  final List<String> feed = ['Room open! Sahi jawab par +10 virtual coins.'];

  static const List<(String, List<String>, int)> questions = [
    ('Bharat ki rajdhani kya hai?', ['Mumbai', 'New Delhi', 'Jaipur', 'Bhopal'], 1),
    ('Sabse bada grah kaunsa hai?', ['Mars', 'Earth', 'Jupiter', 'Venus'], 2),
    ('Hockey kis desh ka prasiddh khel hai?', ['India', 'Brazil', 'Norway', 'Egypt'], 0),
    ('Suraj ke sabse kareeb kaunsa grah hai?', ['Venus', 'Mercury', 'Mars', 'Saturn'], 1),
    ('ISRO ka mukhyalaya kahan hai?', ['Hyderabad', 'Bengaluru', 'Pune', 'Chennai'], 1),
    ('Computer ka brain kise kehte hain?', ['RAM', 'CPU', 'Monitor', 'Mouse'], 1),
  ];

  @override
  void initState() {
    super.initState();
    startTimer();
  }

  void addFeed(String msg) {
    feed.insert(0, msg);
    if (feed.length > 8) feed.removeLast();
  }

  void startTimer() {
    timer?.cancel();
    timeLeft = 15;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (timeLeft <= 1) {
          addFeed('Time up! Agla sawal shuru.');
          qIndex = (qIndex + 1) % questions.length;
          timeLeft = 15;
        } else {
          timeLeft -= 1;
        }
      });
    });
  }

  void answer(int picked) {
    final q = questions[qIndex];
    setState(() {
      if (picked == q.$3) {
        coins += 10;
        addFeed('${widget.playerName}: Sahi jawab! +10 coins');
      } else {
        addFeed('${widget.playerName}: Galat jawab, agla try karein.');
      }
      qIndex = (qIndex + 1) % questions.length;
    });
    startTimer();
  }

  void sendGift(GiftCatalogItem gift) {
    setState(() {
      if (coins < gift.coinCost) {
        addFeed('${gift.name} ke liye ${gift.coinCost} coins chahiye.');
      } else {
        coins -= gift.coinCost;
        addFeed('${widget.playerName} ne ${gift.name} bheja (-${gift.coinCost} coins)');
      }
    });
  }

  void sendChat() {
    final msg = chatCtrl.text.trim();
    if (msg.isEmpty) return;
    chatCtrl.clear();
    setState(() => addFeed('${widget.playerName}: $msg'));
  }

  void openVoice(bool asHost) {
    if (widget.zegoAppId == 0 || widget.zegoAppSign.isEmpty) {
      setState(() => addFeed('Live voice ke liye ZEGOCLOUD App ID/Sign dalna hoga.'));
      return;
    }
    final cfg = asHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (ctx) => ZegoUIKitPrebuiltLiveAudioRoom(
          appID: widget.zegoAppId,
          appSign: widget.zegoAppSign,
          userID: widget.playerId,
          userName: widget.playerName,
          roomID: widget.room.id,
          config: cfg,
        ),
      ),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    chatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = questions[qIndex];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, coins);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF23184A),
          title: Text(widget.room.title),
          actions: [
            IconButton(onPressed: () => openVoice(true), icon: const Icon(Icons.mic)),
            IconButton(onPressed: () => openVoice(false), icon: const Icon(Icons.headphones)),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(child: Text('Coins: $coins', style: const TextStyle(color: Colors.amber))),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFF211A44), borderRadius: BorderRadius.circular(18)),
                child: GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.15,
                  children: [
                    for (var i = 0; i < 8; i++)
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (i == 0)
                            AvatarBadge(style: widget.avatar, radius: 13)
                          else
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: i < widget.room.activeSeats ? const Color(0xFF7C3AED) : Colors.white12,
                              child: Icon(i < widget.room.activeSeats ? Icons.mic : Icons.add, size: 14, color: Colors.white),
                            ),
                          const SizedBox(height: 2),
                          Text(i == 0 ? 'You' : 'S${i + 1}', style: const TextStyle(fontSize: 10, color: Colors.white70)),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: timeLeft / 15, color: const Color(0xFFEC4899)),
              const SizedBox(height: 6),
              Text('Sawal ${qIndex + 1}/${questions.length} • ${timeLeft}s baki'),
              const SizedBox(height: 6),
              Text(q.$1, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              for (var i = 0; i < q.$2.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: OutlinedButton(onPressed: () => answer(i), child: Text(q.$2[i])),
                ),
              Row(
                children: [
                  for (final g in kGiftCatalog)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FilledButton.tonal(
                          onPressed: () => sendGift(g),
                          child: Text('${g.name} (${g.coinCost})', style: const TextStyle(fontSize: 11)),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ListView.builder(
                  reverse: true,
                  itemCount: feed.length,
                  itemBuilder: (ctx, i) => Text(feed[i], style: Theme.of(context).textTheme.bodySmall),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: chatCtrl,
                      decoration: const InputDecoration(hintText: 'Room chat likhein...', isDense: true),
                      onSubmitted: (v) => sendChat(),
                    ),
                  ),
                  IconButton(onPressed: sendChat, icon: const Icon(Icons.send)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
