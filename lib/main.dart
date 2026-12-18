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

bool get isSupabaseReady =>
    supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  if (isSupabaseReady) {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }
  runApp(const PlayvirseApp());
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
  late final String playerId =
      'pv_${playerName.toLowerCase().replaceAll(' ', '_')}';
  bool _syncing = false;
  RewardedAd? _rewardedAd;
  bool _loadingAd = false;

  static const String _testRewardedUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  @override
  void initState() {
    super.initState();
    _loadRewardedAd();
    _syncCoinsFromCloud();
  }

  Future<void> _syncCoinsFromCloud() async {
    if (!isSupabaseReady) return;
    setState(() => _syncing = true);
    try {
      final client = Supabase.instance.client;
      final row = await client
          .from('profiles')
          .select('coins, display_name')
          .eq('id', playerId)
          .maybeSingle();

      if (row == null) {
        await client.from('profiles').insert({
          'id': playerId,
          'display_name': playerName,
          'coins': coins,
        });
      } else {
        setState(() {
          coins = (row['coins'] as int?) ?? coins;
          playerName = (row['display_name'] as String?) ?? playerName;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _saveCoinsToCloud(int updatedCoins) async {
    setState(() => coins = updatedCoins);
    if (!isSupabaseReady) return;
    try {
      await Supabase.instance.client.from('profiles').upsert({
        'id': playerId,
        'display_name': playerName,
        'coins': updatedCoins,
      });
    } catch (_) {}
  }

  void _loadRewardedAd() {
    if (_loadingAd) return;
    _loadingAd = true;
    RewardedAd.load(
      adUnitId: _testRewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _loadingAd = false;
        },
        onAdFailedToLoad: (_) {
          _rewardedAd = null;
          _loadingAd = false;
        },
      ),
    );
  }

  void _watchAdForCoins() {
    final ad = _rewardedAd;
    if (ad == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ad load ho raha hai, thodi der baad try karein.'),
        ),
      );
      _loadRewardedAd();
      return;
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd();
      },
    );

    ad.show(
      onUserEarnedReward: (_, __) {
        _saveCoinsToCloud(coins + 50);
      },
    );
  }

  void _editNickname() {
    final controller = TextEditingController(text: playerName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apna Naam Badlein'),
        content: TextField(
          controller: controller,
          maxLength: 18,
          decoration: const InputDecoration(hintText: 'Player nickname'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final cleaned = controller.text.trim();
              if (cleaned.isNotEmpty) {
                setState(() => playerName = cleaned);
                _saveCoinsToCloud(coins);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rooms = [
      ('room_gk_1', 'GK Rapid Fire #1', '3/6 Seats'),
      ('room_bolly_2', 'Bollywood Quiz Room', '2/6 Seats'),
      ('room_chill_3', 'Chill Voice & Trivia', '1/6 Seats'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playvirse'),
        actions: [
          IconButton(
            onPressed: _editNickname,
            icon: const Icon(Icons.person_outline),
            tooltip: playerName,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                _syncing ? 'Sync...' : 'Coins: $coins',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Player: $playerName • ${isSupabaseReady ? "Cloud Sync ON" : "Local Test Mode"}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _watchAdForCoins,
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Watch Ad (+50 Virtual Coins)'),
          ),
          const SizedBox(height: 16),
          ...rooms.map(
            (room) => Card(
              child: ListTile(
                leading: const Icon(Icons.mic),
                title: Text(room.$2),
                subtitle: Text('${room.$3} • Entertainment Only (No Cash-out)'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () async {
                  final updatedCoins = await Navigator.push<int>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => QuizRoomScreen(
                        roomId: room.$1,
                        roomName: room.$2,
                        playerId: playerId,
                        playerName: playerName,
                        initialCoins: coins,
                      ),
                    ),
                  );
                  if (updatedCoins != null) {
                    await _saveCoinsToCloud(updatedCoins);
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuizQuestion {
  final String text;
  final List<String> options;
  final int correctIndex;

  const QuizQuestion(this.text, this.options, this.correctIndex);
}

class QuizRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final String playerId;
  final String playerName;
  final int initialCoins;

  const QuizRoomScreen({
    super.key,
    required this.roomId,
    required this.roomName,
    required this.playerId,
    required this.playerName,
    required this.initialCoins,
  });

  @override
  State<QuizRoomScreen> createState() => _QuizRoomScreenState();
}

class _QuizRoomScreenState extends State<QuizRoomScreen> {
  static const int _roundSeconds = 15;
  late int coins = widget.initialCoins;
  int qIndex = 0;
  int timeLeft = _roundSeconds;
  Timer? _timer;
  final TextEditingController _chatController = TextEditingController();
  final List<String> _feed = [
    'Room open! Sahi jawab par +10 virtual coins (entertainment only).',
  ];

  final List<QuizQuestion> questions = const [
    QuizQuestion(
      'Bharat ki rajdhani kya hai?',
      ['Mumbai', 'New Delhi', 'Jaipur', 'Bhopal'],
      1,
    ),
    QuizQuestion(
      'Sabse bada grah (planet) kaunsa hai?',
      ['Mars', 'Earth', 'Jupiter', 'Venus'],
      2,
    ),
    QuizQuestion(
      'Bharat ka rashtriya khel aam taur par kaunsa mana jata hai?',
      ['Hockey', 'Tennis', 'Golf', 'Rugby'],
      0,
    ),
    QuizQuestion(
      'Suraj ke sabse kareeb kaunsa grah hai?',
      ['Venus', 'Mercury', 'Mars', 'Saturn'],
      1,
    ),
    QuizQuestion(
      'ISRO ka mukhyalaya (headquarters) kahan hai?',
      ['Hyderabad', 'Bengaluru', 'Pune', 'Chennai'],
      1,
    ),
    QuizQuestion(
      'Computer ka dimaag (brain) kise kaha jata hai?',
      ['RAM', 'CPU', 'Monitor', 'Mouse'],
      1,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startRoundTimer();
  }

  void _startRoundTimer() {
    _timer?.cancel();
    timeLeft = _roundSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (timeLeft <= 1) {
        setState(() {
          _addFeed('Time up! Agla sawal shuru.');
          qIndex = (qIndex + 1) % questions.length;
          timeLeft = _roundSeconds;
        });
      } else {
        setState(() => timeLeft -= 1);
      }
    });
  }

    
