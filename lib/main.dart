import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

const String supabaseUrl = '';
const String supabaseAnonKey = '';
const int zegoAppId = 0;
const String zegoAppSign = '';

bool get isSupabaseReady => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PlayvirseApp());
  unawaited(_initServices());
}

Future<void> _initServices() async {
  try {
    await MobileAds.instance.initialize();
  } catch (e) {
    debugPrint('MobileAds init error: $e');
  }
  if (isSupabaseReady) {
    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    } catch (e) {
      debugPrint('Supabase init error: $e');
    }
  }
}

class PlayvirseApp extends StatelessWidget {
  const PlayvirseApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Playvirse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const LobbyScreen(),
    );
  }
}

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});
  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  int coins = 100;
  late String playerName = 'Player_${1000 + Random().nextInt(9000)}';
  late final String playerId = 'pv_${playerName.toLowerCase()}';
  bool syncing = false;
  RewardedAd? rewardedAd;
  bool loadingAd = false;
  static const String testAdId = 'ca-app-pub-3940256099942544/5224354917';

  @override
  void initState() {
    super.initState();
    loadAd();
    syncCloud();
  }

  Future<void> syncCloud() async {
    if (!isSupabaseReady) return;
    if (mounted) setState(() => syncing = true);
    try {
      final db = Supabase.instance.client;
      final row = await db.from('profiles').select('coins, display_name').eq('id', playerId).maybeSingle();
      if (row == null) {
        await db.from('profiles').insert({'id': playerId, 'display_name': playerName, 'coins': coins});
      } else if (mounted) {
        setState(() {
          coins = (row['coins'] as int?) ?? coins;
          playerName = (row['display_name'] as String?) ?? playerName;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  Future<void> saveCoins(int nextCoins) async {
    final safeCoins = nextCoins < 0 ? 0 : nextCoins;
    if (mounted) setState(() => coins = safeCoins);
    if (!isSupabaseReady) return;
    try {
      await Supabase.instance.client.from('profiles').upsert({'id': playerId, 'display_name': playerName, 'coins': safeCoins});
    } catch (_) {}
  }

  void loadAd() {
    if (loadingAd) return;
    loadingAd = true;
    RewardedAd.load(
      adUnitId: testAdId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          rewardedAd = ad;
          loadingAd = false;
        },
        onAdFailedToLoad: (_) {
          rewardedAd = null;
          loadingAd = false;
        },
      ),
    );
  }

  void watchAd() {
    final ad = rewardedAd;
    if (ad == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ad load ho raha hai, thodi der baad try karein.')));
      loadAd();
      return;
    }
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        rewardedAd = null;
        loadAd();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        rewardedAd = null;
        loadAd();
      },
    );
    ad.show(onUserEarnedReward: (_, __) => saveCoins(coins + 50));
  }

  void editName() {
    final ctrl = TextEditingController(text: playerName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apna Naam Badlein'),
        content: TextField(controller: ctrl, maxLength: 18),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = ctrl.text.trim();
              if (v.isNotEmpty) {
                setState(() => playerName = v);
                saveCoins(coins);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  @override
  void dispose() {
    rewardedAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const rooms = [
      ('room_gk_1', 'GK Rapid Fire #1', '3/6 Seats'),
      ('room_bolly_2', 'Bollywood Quiz Room', '2/6 Seats'),
      ('room_chill_3', 'Chill Voice & Trivia', '1/6 Seats'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Playvirse'),
        actions: [
          IconButton(onPressed: editName, icon: const Icon(Icons.person_outline)),
          Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: Text(syncing ? 'Sync...' : 'Coins: $coins'))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Player: $playerName • ${isSupabaseReady ? "Cloud Sync ON" : "Local Test Mode"}'),
          const SizedBox(height: 10),
          FilledButton.icon(onPressed: watchAd, icon: const Icon(Icons.play_circle_outline), label: const Text('Watch Ad (+50 Virtual Coins)')),
          const SizedBox(height: 16),
          for (final r in rooms)
            Card(
              child: ListTile(
                leading: const Icon(Icons.mic),
                title: Text(r.$2),
                subtitle: Text('${r.$3} • Entertainment Only (No Cash-out)'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () async {
                  final next = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => QuizRoomScreen(roomId: r.$1, roomName: r.$2, playerId: playerId, playerName: playerName, initialCoins: coins)));
                  if (next != null) await saveCoins(next);
                },
              ),
            ),
        ],
      ),
    );
  }
}
class QuizRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final String playerId;
  final String playerName;
  final int initialCoins;
  const QuizRoomScreen({super.key, required this.roomId, required this.roomName, required this.playerId, required this.playerName, required this.initialCoins});
  @override
  State<QuizRoomScreen> createState() => _QuizRoomScreenState();
}

class _QuizRoomScreenState extends State<QuizRoomScreen> {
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
    if (feed.length > 6) feed.removeLast();
  }

  void startTimer() {
    timer?.cancel();
    timeLeft = 15;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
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
      coins += picked == q.$3 ? 10 : 0;
      addFeed(picked == q.$3 ? '${widget.playerName}: Sahi jawab! +10 coins' : '${widget.playerName}: Galat jawab, agla try karein.');
      qIndex = (qIndex + 1) % questions.length;
    });
    startTimer();
  }

  void sendGift(String name, int cost) {
    setState(() {
      if (coins < cost) {
        addFeed('$name ke liye $cost coins chahiye.');
      } else {
        coins -= cost;
        addFeed('${widget.playerName} ne $name bheja (-$cost coins)');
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
    if (zegoAppId == 0 || zegoAppSign.isEmpty) {
      setState(() => addFeed('Live voice ke liye ZEGOCLOUD App ID/Sign dalna hoga.'));
      return;
    }
    final cfg = asHost ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host() : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ZegoUIKitPrebuiltLiveAudioRoom(appID: zegoAppId, appSign: zegoAppSign, userID: widget.playerId, userName: widget.playerName, roomID: widget.roomId, config: cfg)));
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
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, coins);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.roomName),
          actions: [
            IconButton(onPressed: () => openVoice(true), icon: const Icon(Icons.mic)),
            IconButton(onPressed: () => openVoice(false), icon: const Icon(Icons.headphones)),
            Padding(padding: const EdgeInsets.only(right: 12), child: Center(child: Text('Coins: $coins'))),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [CircleAvatar(radius: 20, child: Text('S1')), CircleAvatar(radius: 20, child: Text('S2')), CircleAvatar(radius: 20, child: Text('S3')), CircleAvatar(radius: 20, child: Text('S4')), CircleAvatar(radius: 20, child: Icon(Icons.mic_none))]),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: timeLeft / 15),
              const SizedBox(height: 6),
              Text('Sawal ${qIndex + 1}/${questions.length} • ${timeLeft}s baki'),
              const SizedBox(height: 8),
              Text(q.$1, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (var i = 0; i < q.$2.length; i++) Padding(padding: const EdgeInsets.only(bottom: 6), child: OutlinedButton(onPressed: () => answer(i), child: Text(q.$2[i]))),
              Row(children: [Expanded(child: FilledButton.tonal(onPressed: () => sendGift('Rose', 20), child: const Text('Rose (20)'))), const SizedBox(width: 8), Expanded(child: FilledButton.tonal(onPressed: () => sendGift('Crown', 50), child: const Text('Crown (50)')))]),
              const SizedBox(height: 8),
              Expanded(child: ListView.builder(reverse: true, itemCount: feed.length, itemBuilder: (_, i) => Text(feed[i], style: Theme.of(context).textTheme.bodySmall))),
              Row(children: [Expanded(child: TextField(controller: chatCtrl, decoration: const InputDecoration(hintText: 'Room chat likhein...', isDense: true), onSubmitted: (_) => sendChat())), IconButton(onPressed: sendChat, icon: const Icon(Icons.send))]),
            ],
          ),
        ),
      ),
    );
  }
}
